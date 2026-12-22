import Foundation
import Metal
import simd

func sourceURL(_ name:String)->URL {
    if let loc=Bundle.main.resourceURL?.appendingPathComponent(name), FileManager.default.fileExists(atPath:loc.path){return loc}
    return URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent("Shaders/"+name)
}
func library(_ d:MTLDevice,_ name:String,_ rt:Bool=false)throws->MTLLibrary {
    let key=String(name.dropLast(".metal".count))+(rt ? "RT":"")
    let strict=CommandLine.arguments.contains("--require-metallibs")
    if !CommandLine.arguments.contains("--source-shaders"),
       let file=Bundle.main.url(forResource:key,withExtension:"metallib") {
        do {
            let product=try d.makeLibrary(URL:file)
            if strict {print("Loaded "+key+".metallib")}
            return product
        } catch {
            if strict {throw error}
            // A newer compiler may emit an archive the local OS cannot read.
            // In that case compile the identical variant from the bundle.
        }
    } else if strict {throw GameError.message("Missing "+key+".metallib")}
    let options=MTLCompileOptions()
    options.preprocessorMacros=["ENABLE_RT":NSNumber(value:rt)]
    let code=try String(contentsOf:sourceURL(name),encoding:.utf8)
    return try d.makeLibrary(source:code,options:options)
}
func pipeline(_ d:MTLDevice,_ l:MTLLibrary,_ vs:String,_ fs:String?,depth:Bool=true,blend:Bool=false,colorWrite:Bool=true)throws->MTLRenderPipelineState {
    let desc=MTLRenderPipelineDescriptor()
    desc.label=fs ?? vs
    desc.vertexFunction=try require(l.makeFunction(name:vs),"missing "+vs)
    if let fs {
        desc.fragmentFunction=try require(l.makeFunction(name:fs),"missing "+fs)
        let target=desc.colorAttachments[0]!
        target.pixelFormat = .bgra8Unorm
        if !colorWrite {target.writeMask=[]}
        if blend {
            target.isBlendingEnabled=true
            target.sourceRGBBlendFactor = .sourceAlpha
            target.destinationRGBBlendFactor = .oneMinusSourceAlpha
            target.sourceAlphaBlendFactor = .one
            target.destinationAlphaBlendFactor = .oneMinusSourceAlpha
        }
    }
    if depth {desc.depthAttachmentPixelFormat = .depth32Float}
    return try d.makeRenderPipelineState(descriptor:desc)
}
func depthState(_ d:MTLDevice,_ funcName:MTLCompareFunction,_ write:Bool)->MTLDepthStencilState {
    let desc=MTLDepthStencilDescriptor()
    desc.depthCompareFunction=funcName;desc.isDepthWriteEnabled=write
    return d.makeDepthStencilState(descriptor:desc)!
}
func depthTexture(_ d:MTLDevice,_ w:Int,_ h:Int,_ sample:Bool=false)throws->MTLTexture {
    let t=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:w,height:h,mipmapped:false)
    t.storageMode = .private;t.usage=sample ? [.renderTarget,.shaderRead]:.renderTarget
    return try require(d.makeTexture(descriptor:t),"no depth buffer")
}
final class UploadRing {
    var buffers=[MTLBuffer?](repeating:nil,count:3)
    func upload<T>(_ d:MTLDevice,_ slot:Int,_ data:[T])->MTLBuffer? {
        if data.isEmpty {return nil}
        let size=data.count*MemoryLayout<T>.stride
        if (buffers[slot]?.length ?? 0)<size {buffers[slot]=d.makeBuffer(length:max(32768,size*4/3),options:.storageModeShared)}
        guard let b=buffers[slot] else {return nil}
        data.withUnsafeBytes {raw in b.contents().copyMemory(from:raw.baseAddress!,byteCount:size)}
        return b
    }
}
struct DrawStats {
    var triangles:Int=0
    var rtTriangles:Int=0
    var rtBLAS:Int=0
    var batches:Int=0
    var loaded:Int=0
    var uploaded:Int=0
    var bytes:Int=0
}
final class Renderer {
    let device:MTLDevice
    let queue:MTLCommandQueue
    let raster,sky,shadow:MTLRenderPipelineState
    let ray,glassRay,bayRay,bayGlassRay:MTLRenderPipelineState?
    let bayRaster,bayGlass:MTLRenderPipelineState
    let cabinPipeline,mirrorPipeline:MTLRenderPipelineState
    let projection:MTLRenderPipelineState
    let film=PicturePlane(),filmUpload=UploadRing()
    let dash=Mesh(28000),dashUpload=UploadRing()
    let mirror,mirrorDepth,nearside,offside,wingDepth:MTLTexture
    let flank=Mesh(26000),flankUpload=UploadRing()
    var wingCount=0
    var dashLabels=[Label3D]()
    var insertCamera:Viewpoint?
    let glass:MTLRenderPipelineState
    let glassDepth:MTLDepthStencilState
    let windows:[(V2,Batch)]
    let arcadeLights:(V4,V4,V4)
    let bladeLights:(V4,V4,V4)
    let less,greater,always:MTLDepthStencilState
    let builder:RTBuilder
    let stream:WorldStream
    let current=Mesh(150000)
    private let hallFloor=HallFloor()
    private let morningWater=PipWater()
    private var serviceRoom:(title:String,mesh:Batch)?
    private func workshopMap(_ title:String)throws->(world:[Batch],casters:[Batch],fittings:[TurningPart],flock:[PastureAnimal]) {
        if serviceRoom?.title != title {
            let shell=Mesh(34000)
            shell.box(V3(0,-0.08,0),V3(20.12,0.16,20.12),rgb(0x626d70),.millFloor)
            shell.serviceBay(title)
            let batch=try require(Batch(device,shell),"Could not upload service bay")
            serviceRoom=(title,batch)
        }
        let room=try require(serviceRoom?.mesh,"No service bay mesh")
        return ([room],[room],[],[])
    }
    let dynamic=UploadRing()
    let carPanes=Mesh(12000),paneUpload=UploadRing()
    let ghost=Mesh(12000),ghostUpload=UploadRing()
    let ghostPipeline,ghostPrepass:MTLRenderPipelineState
    let equal:MTLDepthStencilState
    var showGhost=true
    let spray=RoadSpray(),mistUpload=UploadRing()
    let sprayPipeline:MTLRenderPipelineState
    var showSpray=true
    var shadowMap:MTLTexture
    var depth:MTLTexture
    var stats=DrawStats()
    var phases:FrameProbe?
    var warning=""
    var worldLabels=[Label3D]()
    init(_ atlas:Catalog)throws {
        _=try ArtLibrary.bundled.get()
        _=BodySkin.fleet
        let d=try require(MTLCreateSystemDefaultDevice(),"No Metal GPU available")
        device=d
        queue=try require(d.makeCommandQueue(),"no command queue")
        let canRT=d.supportsRaytracing && d.supportsRaytracingFromRender
        var lib:MTLLibrary
        do {lib=try library(d,"World.metal",canRT)}
        catch {
            warning="RT compilation: "+error.localizedDescription
            lib=try library(d,"World.metal")
        }
        raster=try pipeline(d,lib,"world_vertex","raster_fragment")
        bayRaster=try pipeline(d,lib,"world_vertex","bay_fragment")
        bayGlass=try pipeline(d,lib,"world_vertex","bay_glass_fragment",blend:true)
        projection=try pipeline(d,lib,"picture_vertex","picture_fragment",blend:true)
        cabinPipeline=try pipeline(d,lib,"world_vertex","cabin_fragment")
        mirrorPipeline=try pipeline(d,lib,"world_vertex","rear_fragment")
        mirror=try bgraTexture(d,440,116);mirrorDepth=try depthTexture(d,440,116)
        nearside=try bgraTexture(d,232,136);offside=try bgraTexture(d,232,136)
        wingDepth=try depthTexture(d,232,136)
        sky=try pipeline(d,lib,"sky_vertex","sky_fragment")
        shadow=try pipeline(d,lib,"depth_vertex",nil)
        glass=try pipeline(d,lib,"world_vertex","glass_fragment",blend:true)
        glassDepth=depthState(d,.greater,false)
        ghostPrepass=try pipeline(d,lib,"world_vertex","ghost_depth",colorWrite:false)
        ghostPipeline=try pipeline(d,lib,"world_vertex","ghost_fragment",blend:true)
        equal=depthState(d,.equal,false)
        sprayPipeline=try pipeline(d,lib,"spray_vertex","spray_fragment",blend:true)
        var glazing=try atlas.studios.map { room in
            let mesh=Mesh(6)
            mesh.t=Basis(v3(room.origin,room.level),room.yaw).scaled(V3(room.scale.x,1,room.scale.y))
            let z:Float=4.53
            mesh.panel(V3(-4.60,1,z),V3(1.40,1,z),V3(1.40,3.70,z),V3(-4.60,3.70,z),rgb(0xc6e8ed))
            return (room.origin,try require(Batch(d,mesh),"window allocation failed"))
        }
        let pub=Mesh(18)
        pub.t=Basis(v3(OldFerry.centre,OldFerry.base),OldFerry.yaw)
        for (l,r) in OldFerry.glass {
            let z:Float=4.116
            pub.panel(V3(l,0.95,z),V3(r,0.95,z),V3(r,2.45,z),V3(l,2.45,z),rgb(0xd0ecec))
        }
        glazing.append((OldFerry.centre,try require(Batch(d,pub),"Old Ferry glass allocation")))
        let shops=atlas.tiles.values.flatMap{$0}.flatMap{ArcadeWindow.inLot($0)}
        func trader(_ type:ArcadeShop)throws->ArcadeWindow {
            try require(shops.first{$0.shop==type},"Missing shop on V6")
        }
        let coffee=try trader(.lastcup),bike=try trader(.freehub),records=try trader(.secondspin)
        arcadeLights=(coffee.lamp,bike.lamp,records.lamp)
        bladeLights=(coffee.bulb,bike.bulb,records.bulb)
        for display in shops {
            let pane=Mesh(6)
            display.glass(pane)
            glazing.append((xz(display.root.p),try require(Batch(d,pane),"Arcade pane allocation")))
        }
        windows=glazing
        if canRT && warning.isEmpty {
            do {
                let opaque=try pipeline(d,lib,"world_vertex","ray_fragment")
                let transparent=try pipeline(d,lib,"world_vertex","glass_ray_fragment",blend:true)
                let surface=try pipeline(d,lib,"world_vertex","bay_ray_fragment")
                let panes=try pipeline(d,lib,"world_vertex","bay_glass_ray_fragment",blend:true)
                ray=opaque;glassRay=transparent;bayRay=surface;bayGlassRay=panes
            } catch {warning="RT pipeline: "+error.localizedDescription;ray=nil;glassRay=nil;bayRay=nil;bayGlassRay=nil}
        } else {ray=nil;glassRay=nil;bayRay=nil;bayGlassRay=nil}
        less=depthState(d,.less,true);greater=depthState(d,.greater,true);always=depthState(d,.always,false)
        stream=WorldStream(atlas,d);builder=RTBuilder(d)
        depth=try depthTexture(d,8,8,true);shadowMap=try depthTexture(d,8,8,true)
        precondition(MemoryLayout<Vertex>.stride==32)
    }
    func draw(_ game:Game,_ view:Viewpoint,_ quality:Quality,_ target:MTLTexture,_ cb:MTLCommandBuffer,slot:Int=0,sync:Bool=false,test:Float=0)throws {
        if target.width != depth.width || target.height != depth.height {depth=try depthTexture(device,target.width,target.height,true)}
        if quality.shadows != shadowMap.width {shadowMap=try depthTexture(device,quality.shadows,quality.shadows,true)}
        stream.schedule(game.chartPosition,quality,sync)
        // Keep the actual junction resident while viewing an isolated indoor bay.
        let indoors=game.mode == .shop
        let time=game.visible
        let poles=indoors ? PoleRenderState():stream.poleState(time)
        let map=indoors ? try workshopMap(game.workshop.title):stream.batches(view,quality,poles)
        phases?.mark(.stream)
        var frame=FrameUniforms(game,view,quality,Float(target.width)/Float(target.height),test)
        carPanes.reset()
        if indoors,let car=game.state.car {
            let preview=game.workshop.preview(car)
            let model=car.model
            frame.studio=V4(model.width,model.height,model.length,-4)
            frame.sun=V4(0,1,0,0.81);frame.weather=V4(0,1,12,test)
            frame.storm = .zero;frame.lantern = .zero
            current.reset()
            let cab=BodySkin.fleet[model.rawValue].map{CarTrim($0,carPanes,game.state,nil,false,false,car.id)}
            current.motor(model,preview.color,.identity,hp:car.hp,number:car.id,cab:cab,rim:preview.rimID,wear:preview.wear)
        } else {
            current.animated(game,view,&frame,carPanes,hallFloor,morningWater)
        }
        for part in map.fittings {
            if part.part.name==SlipwayScenery.fitting {
                current.slipwayJib(part,SlipwayScenery(time),time.clock)
            } else {
                current.drawPart(part.part,part.pose(time.hours,time.clock,game.recorder?.pose),part.paint)
            }
        }
        if !indoors {current.wildlife(game,view,time.clock)}
        for sheep in map.flock {
            let eye=distance(sheep.root.p,view.eye)
            let near=distance(xz(sheep.root.p),time.pos)
            let focus=1-ease(7,14,near)
            current.browse(sheep,eye,focus,time.clock)
        }
        let ambient=current.lamps.count
        for tile in poles.moving.keys.sorted() {
            if let level=poles.moving[tile],let lamps=game.catalog.miltonBoulevards.tiles[tile]?.lamps {
                current.boulevardPoles(lamps,atlas:game.catalog,tile:tile,lod:level,run:time)
            }
        }
        let movingBulbs=current.lamps.dropFirst(ambient)
        var dynamicBatch:Batch?
        if let b=dynamic.upload(device,slot,current.v) {dynamicBatch=Batch(b,current.count,current.labels,current.v[0].pos)}
        let glazing=paneUpload.upload(device,slot,carPanes.v)
        let visible=map.world+(dynamicBatch.map{[$0]} ?? [])
        worldLabels=current.labels
        for b in map.world where !b.labels.isEmpty {worldLabels+=b.labels}
        stats=DrawStats()
        stats.triangles=visible.reduce(0){$0+$1.count/3}
        stats.batches=visible.count
        stats.loaded=stream.active;stats.uploaded=stream.uploads
        frame.lightStreet(map.casters,game,movingBulbs)
        if distance_squared(xz(view.eye),V2(5430,8574))<sq(205) {
            frame.arcade=arcadeLights;frame.blades=bladeLights
        }
        let size=MemoryLayout<FrameUniforms>.stride
        phases?.mark(.actors)
        var scene:ShadowSet?
        if quality.ray {
            guard ray != nil else {throw GameError.message("RT not enabled: "+warning)}
            let rt=try builder.encode(cb,map.casters,dynamicBatch)
            stats.rtTriangles=rt.primitives;stats.rtBLAS=rt.resources.count
            scene=rt
        } else if !indoors {
            let pass=MTLRenderPassDescriptor()
            pass.depthAttachment.texture=shadowMap
            pass.depthAttachment.clearDepth=1
            pass.depthAttachment.loadAction = .clear;pass.depthAttachment.storeAction = .store
            let enc=try require(cb.makeRenderCommandEncoder(descriptor:pass),"no shadow pass")
            enc.label="Sun • raster depth"
            enc.setRenderPipelineState(shadow);enc.setDepthStencilState(less)
            enc.setDepthBias(0.000014,slopeScale:1.3,clamp:0.002)
            enc.setVertexBytes(&frame,length:size,index:1)
            for b in map.casters {issue(enc,b)}
            if let b=dynamicBatch {issue(enc,b)}
            enc.endEncoding()
        }
        phases?.mark(.shadow)
        dashLabels.removeAll(keepingCapacity:true)
        wingCount=0
        let parcelPose=view.skipper?.id==time.car?.id ? view.skipper?.pose:time.car?.id==SaleRoom.vanID ? time.deliveryPose:nil
        let parcel=view.seat?.model == .van && parcelPose?.cab != nil
        if let seat=view.seat {
            try mirrors(game,seat,quality,frame,dynamicBatch,glazing,cb,slot,poles,movingBulbs,parcel:parcel)
        }
        let desc=MTLRenderPassDescriptor()
        desc.colorAttachments[0].texture=target
        desc.colorAttachments[0].loadAction = .dontCare
        desc.colorAttachments[0].storeAction = .store
        desc.depthAttachment.texture=depth
        desc.depthAttachment.clearDepth=0
        desc.depthAttachment.loadAction = .clear;desc.depthAttachment.storeAction = .store
        let enc=try require(cb.makeRenderCommandEncoder(descriptor:desc),"no world pass")
        enc.label=quality.ray ? "Metal • shadow + reflection rays":"Mainland • shadow mapped"
        enc.setRenderPipelineState(sky)
        enc.setDepthStencilState(always)
        enc.setFragmentBytes(&frame,length:size,index:1)
        enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        enc.setVertexBytes(&frame,length:size,index:1)
        enc.setDepthStencilState(greater)
        if let scene,let selected=indoors ? bayRay:ray {
            enc.setRenderPipelineState(selected)
            enc.setFragmentAccelerationStructure(scene.scene,bufferIndex:2)
            for g in scene.resources {enc.useResource(g,usage:.read,stages:.fragment)}
            // Same order as TLAS instances. A closest hit fetches three packed
            // vertices directly from the hit tile (including off-camera tiles).
            let addresses=scene.buffers.map{$0.gpuAddress}
            for b in scene.buffers {enc.useResource(b,usage:.read,stages:.fragment)}
            addresses.withUnsafeBufferPointer {refs in
                enc.setFragmentBytes(refs.baseAddress!,length:refs.count*MemoryLayout<UInt64>.stride,index:3)
            }
        } else if indoors {enc.setRenderPipelineState(bayRaster)}
        else {enc.setRenderPipelineState(raster);enc.setFragmentTexture(shadowMap,index:0)}
        for b in visible {issue(enc,b)}
        if PicturePlane.inView(view) {
            film.compose(time)
            if let reel=filmUpload.upload(device,slot,film.v) {
                var gate=V4(v3(Redway.screen,Redway.hall+3.30)+V3(0,0,0.024),film.frame)
                enc.setDepthStencilState(glassDepth)
                enc.setRenderPipelineState(projection)
                enc.setVertexBuffer(reel,offset:0,index:0)
                enc.setVertexBytes(&gate,length:MemoryLayout<V4>.stride,index:2)
                enc.setFragmentBytes(&gate,length:MemoryLayout<V4>.stride,index:5)
                enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:film.v.count)
                stats.triangles+=film.v.count/3;stats.batches+=1
            }
        }
        // The station panes transmit primary rays, so they stay out of the
        // opaque TLAS and the shadow map. Glass only reads the scene depth.
        for (p,b) in windows where !indoors && distance_squared(p,xz(view.eye))<sq(135) {
            enc.setDepthStencilState(glassDepth)
            enc.setRenderPipelineState(scene != nil ? (glassRay ?? glass):glass)
            issue(enc,b)
            stats.triangles+=b.count/3;stats.batches+=1
        }
        if let b=glazing {
            enc.setDepthStencilState(glassDepth)
            let plain=indoors ? bayGlass:glass,reflected=indoors ? bayGlassRay:glassRay
            enc.setRenderPipelineState(scene != nil ? (reflected ?? plain):plain)
            enc.setVertexBuffer(b,offset:0,index:0)
            enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:carPanes.count)
            stats.triangles+=carPanes.count/3;stats.batches+=1
        }
        ghost.reset()
        if !indoors && showGhost && time.trial != nil {
            ghost.timeCar(game,view)
            if let buffer=ghostUpload.upload(device,slot,ghost.v) {
                // Select just the nearest surface before alpha blending. This
                // prevents the far door, chassis and tyres showing through it.
                enc.setVertexBuffer(buffer,offset:0,index:0)
                enc.setRenderPipelineState(ghostPrepass);enc.setDepthStencilState(greater)
                enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:ghost.count)
                enc.setRenderPipelineState(ghostPipeline);enc.setDepthStencilState(equal)
                enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:ghost.count)
                stats.batches+=2;stats.triangles+=2*ghost.count/3
            }
        }
        // Scene depth clips the droplets. Translucency never writes to
        // a shadow map and these tiny effects do not enter the TLAS.
        if !indoors {spray.prepare(game,view)}
        if !indoors && showSpray,let buffer=mistUpload.upload(device,slot,spray.particles) {
            enc.setDepthStencilState(glassDepth)
            enc.setRenderPipelineState(sprayPipeline)
            enc.setVertexBuffer(buffer,offset:0,index:0)
            enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:6,instanceCount:spray.particles.count)
            stats.batches+=1
            stats.triangles+=2*spray.particles.count
        }
        insertCamera=nil
        if let seat=view.seat {
            try cab(enc,seat,time,frame,slot,parcel:parcel)
        } else if view.streetInsert,let post=game.catalog.wickPost,
                  let roll=time.february,let v=roll.visit,v.kind != .home {
            // A few millimetres of paper are below Float precision at the
            // A99. Keep the insert eye-relative like the dashboard. Draw it
            // with the same scene depth, sun and weather as the road.
            dash.reset()
            let sample=WickPost.sample(post,clock:v.age,opened:ease(0.17,1.93,v.age),compare:v.rise,
                                       turned:v.turn,anchor:WickPost.exposureAnchor(game.catalog),origin:view.eye)
            if v.kind == .mail {dash.wickEnvelope(sample)}
            else {dash.wickPhoto(sample,heldLadder:roll.held)}
            var localView=view
            localView.target-=localView.eye
            localView.eye = .zero
            var local=frame
            local.vp=localView.vp(frame.viewX.w)
            local.eyeTime=V4(0,0,0,time.clock)
            insertCamera=localView
            try drawNear(enc,&local,slot)
        }
        enc.endEncoding()
        stats.bytes=device.currentAllocatedSize
    }
    private func issue(_ enc:MTLRenderCommandEncoder,_ b:Batch){
        enc.setVertexBuffer(b.buffer,offset:0,index:0)
        enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:b.count)
    }
}

extension Renderer {
    // One small, live raster pass. Avoid a second TLAS build and keep
    // the forward scene's RT resources intact when selecting rear tiles.
    private func mirrors(_ game:Game,_ seat:DrivingSeat,_ quality:Quality,_ front:FrameUniforms,_ moving:Batch?,
                         _ glazing:MTLBuffer?,_ cb:MTLCommandBuffer,_ slot:Int,
                         _ poles:PoleRenderState,_ bulbs:ArraySlice<V3>,parcel:Bool=false)throws {
        let q=Quality(name:"Mirror",width:mirror.width,height:mirror.height,shadows:quality.shadows,near:125,middle:255,far:390,ray:quality.ray)
        let map=stream.batches(seat.rear,q,poles)
        var rear=FrameUniforms(game,seat.rear,q,Float(mirror.width)/Float(mirror.height))
        rear.arcade=front.arcade;rear.blades=front.blades
        rear.lightStreet(map.casters,game,bulbs)
        rear.trafficLamps=front.trafficLamps
        rear.beamL=front.beamL;rear.beamR=front.beamR
        rear.rear=front.rear;rear.across=front.across
        let batches=map.world+(moving.map{[$0]} ?? [])
        try mirrorPass(mirror,mirrorDepth,&rear,batches,glazing,cb)
        let s=game.visible
        let left=seat.wingVisible(-1,front.viewX.w,parcel:parcel)
        let right=seat.wingVisible(1,front.viewX.w,parcel:parcel)
        guard left || right,let owner=s.car else {return}
        var set=batches
        if !parcel {
            // The ordinary cockpit suppresses its body in the world batch.
            // The Parcel already has a single physical shell in that batch.
            flank.reset()
            let road=Chassis.frame(game.catalog,s.pos,s.yaw,owner.model,true,s.storey)
            flank.motor(owner.model,owner.color,road,detail:1,steer:s.steer,spin:game.tireSpin,
                        lights:front.lampPower>0.015,time:s.clock,hp:s.integrity,number:owner.id,
                        suspension:V2(game.pitch,game.lean),wear:owner.wear)
            let data=try require(flankUpload.upload(device,slot,flank.v),"mirror body upload")
            set.insert(Batch(data,flank.count,[],flank.v[0].pos),at:0)
        }
        func wing(_ side:Float,_ texture:MTLTexture)throws {
            let cam=seat.wing(side,parcel:parcel)
            let aspect=Float(texture.width)/Float(texture.height)
            var frame=rear
            frame.vp=cam.vp(aspect)
            frame.eyeTime=V4(cam.eye,s.clock)
            frame.lookFov=V4(cam.forward,tan(cam.fov/2))
            frame.viewX=V4(cam.horizontal,aspect)
            frame.viewY=V4(cam.vertical,q.far)
            frame.info.y=Float(texture.width);frame.info.z=Float(texture.height)
            try mirrorPass(texture,wingDepth,&frame,set,glazing,cb)
            wingCount+=1
        }
        if left {try wing(-1,nearside)}
        if right {try wing(1,offside)}
    }
    // The tripod and the door mirrors both use the street raster pass.
    // Only the prints retain depth for the real sign and plate lettering.
    func mirrorPass(_ mirror:MTLTexture,_ mirrorDepth:MTLTexture,_ frame:inout FrameUniforms,_ batches:[Batch],_ glazing:MTLBuffer?,_ cb:MTLCommandBuffer,exposureGlass:Int?=nil)throws {
        let size=MemoryLayout<FrameUniforms>.stride
        let pass=MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture=mirror
        pass.colorAttachments[0].loadAction = .dontCare
        pass.colorAttachments[0].storeAction = .store
        pass.depthAttachment.texture=mirrorDepth
        pass.depthAttachment.clearDepth=0
        pass.depthAttachment.loadAction = .clear
        pass.depthAttachment.storeAction = exposureGlass==nil ? .dontCare:.store
        let enc=try require(cb.makeRenderCommandEncoder(descriptor:pass),"rear glass pass")
        enc.label=exposureGlass==nil ? "Live rear-view • street and traffic":"Wick in February • through the tripod"
        enc.setRenderPipelineState(sky)
        enc.setDepthStencilState(always)
        enc.setFragmentBytes(&frame,length:size,index:1)
        enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        enc.setVertexBytes(&frame,length:size,index:1)
        enc.setDepthStencilState(greater)
        enc.setRenderPipelineState(mirrorPipeline)
        func draw(_ b:Batch){
            issue(enc,b);stats.batches+=1;stats.triangles+=b.count/3
        }
        for b in batches {draw(b)}
        // Use the same transparent geometry behind us. All three mirror
        // views are raster even when the main camera is tracing rays.
        enc.setDepthStencilState(glassDepth)
        enc.setRenderPipelineState(glass)
        let eye=V2(frame.eyeTime.x,frame.eyeTime.z)
        for (p,b) in windows where distance_squared(p,eye)<sq(135) {draw(b)}
        if let b=glazing {
            enc.setVertexBuffer(b,offset:0,index:0)
            enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:exposureGlass ?? carPanes.count)
            stats.triangles+=carPanes.count/3;stats.batches+=1
        }
        enc.endEncoding()
    }
    private func cab(_ enc:MTLRenderCommandEncoder,_ seat:DrivingSeat,_ time:Run,_ frame:FrameUniforms,_ slot:Int,parcel:Bool=false)throws {
        let interior=try require(ArtLibrary.shared?[seat.model.cabin,0],"Cabin model")
        dash.driverCabin(seat,time,interior,parcel:parcel)
        dashLabels=dash.labels
        var local=frame
        let source=V3(frame.sun.x,frame.sun.y,frame.sun.z)
        let root=seat.shell
        local.sun=V4(dot(source,root.x),dot(source,root.y),dot(source,root.z),frame.sun.w)
        local.vp=seat.local.vp(frame.viewX.w)
        local.eyeTime=V4(seat.offset,time.clock)
        try drawNear(enc,&local,slot)
    }

    private func drawNear(_ enc:MTLRenderCommandEncoder,_ local:inout FrameUniforms,_ slot:Int)throws {
        let b=try require(dashUpload.upload(device,slot,dash.v),"Near view buffer")
        let size=MemoryLayout<FrameUniforms>.stride
        enc.setDepthStencilState(greater)
        enc.setRenderPipelineState(cabinPipeline)
        enc.setVertexBytes(&local,length:size,index:1)
        enc.setFragmentBytes(&local,length:size,index:1)
        enc.setFragmentTexture(mirror,index:0)
        enc.setFragmentTexture(nearside,index:1)
        enc.setFragmentTexture(offside,index:2)
        enc.setVertexBuffer(b,offset:0,index:0)
        enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:dash.count)
        stats.triangles+=dash.count/3;stats.batches+=1
    }
}
