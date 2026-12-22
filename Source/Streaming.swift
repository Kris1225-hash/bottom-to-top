import Foundation
import Metal
import simd

struct Quality {
    let name:String
    let width:Int
    let height:Int
    let shadows:Int
    let near:Float
    let middle:Float
    let far:Float
    let ray:Bool
    static let all=[
        Quality(name:"Cruise",width:1280,height:720,shadows:1536,near:180,middle:364,far:693,ray:false),
        Quality(name:"Touring",width:1920,height:1080,shadows:2048,near:230,middle:486,far:980,ray:false),
        Quality(name:"Grand tour",width:2560,height:1440,shadows:3072,near:279,middle:570,far:1180,ray:false),
        Quality(name:"Metal RT",width:1920,height:1080,shadows:2048,near:250,middle:520,far:1024,ray:true)
    ]
}
final class Batch {
    let buffer:MTLBuffer
    let count:Int
    let labels:[Label3D]
    let lamps:[V3]
    let fittings:[TurningPart]
    let flock:[PastureAnimal]
    let origin:V3
    // Anchor each group to a nearby whole 32 m cell. Power-of-two
    // translations keep local vertices small even near Dunnet Head.
    static func anchor(_ point:V3)->V3 {
        V3((point.x/32).rounded(),(point.y/32).rounded(),(point.z/32).rounded())*32
    }
    var blas:MTLAccelerationStructure?
    init?(_ d:MTLDevice,_ m:Mesh) {
        guard m.count>0,let b=d.makeBuffer(bytes:m.v,length:m.count*MemoryLayout<Vertex>.stride,options:.storageModeShared) else {return nil}
        count=m.count;buffer=b;labels=m.labels;lamps=m.lamps;fittings=m.fittings;flock=m.flock;origin=Self.anchor(m.v[0].pos)
    }
    init(_ b:MTLBuffer,_ n:Int,_ l:[Label3D],_ first:V3){
        buffer=b;count=n;labels=l;lamps=[];fittings=[];flock=[];origin=Self.anchor(first)
    }
    func geometry(_ transforms:MTLBuffer,_ offset:Int)->MTLPrimitiveAccelerationStructureDescriptor {
        let triangles=MTLAccelerationStructureTriangleGeometryDescriptor()
        triangles.vertexBuffer=buffer
        triangles.vertexFormat = .float3
        triangles.vertexStride=MemoryLayout<Vertex>.stride
        triangles.triangleCount=count/3
        triangles.opaque=true
        triangles.transformationMatrixBuffer=transforms
        triangles.transformationMatrixBufferOffset=offset
        let spec=MTLPrimitiveAccelerationStructureDescriptor()
        spec.geometryDescriptors=[triangles]
        return spec
    }
}
struct StreamKey:Hashable {
    var tile:Tile
    var level:Int
}
struct StreamItem {
    let key:StreamKey
    let batch:Batch
    let poles:Batch?
    let ms:Double
}
struct PoleRenderState {
    var settled=[Tile:Batch]()
    var moving=[Tile:Int]()
}

final class WorldStream {
    let atlas:Catalog
    let device:MTLDevice
    let pool=OperationQueue()
    private var ready=[StreamItem]()
    private var waiting=Set<StreamKey>()
    private var live=[Tile:StreamItem]()
    private let lock=NSLock()
    private var needed=[Tile:Int]()
    private var poleCache=[Tile:(lod:Int,damage:[Int:LampFall],batch:Batch)]()
    private var last:Tile?
    private var radius:Float=0
    var generated=0, buildsMs:Double=0
    var uploads=0, seenFrames=0, missingCentre=0
    var peakBytes=0
    var inflight:Int {waiting.count}
    var active:Int {live.count}
    init(_ a:Catalog,_ d:MTLDevice){
        atlas=a;device=d
        pool.name="BTT terrain and prop streaming"
        pool.maxConcurrentOperationCount=max(3,min(10,ProcessInfo.processInfo.activeProcessorCount-3))
        pool.qualityOfService = .userInitiated
    }
    func schedule(_ p:V2,_ q:Quality,_ sync:Bool=false){
        let snap=Tile(p,32)
        let jump = last.map {abs(snap.x-$0.x)>10 || abs(snap.z-$0.z)>10} ?? true
        if snap != last || q.far != radius {
            let center=Tile(p)
            let spread=Int(ceil((q.far+140)/Tile.side))
            var targets=[Tile:Int]()
            var work=[(Float,StreamKey)]()
            for j in -spread...spread {for i in -spread...spread {
                let tile=center.offset(i,j)
                let d=distance(tile.mid,p)
                if d>q.far+113 {continue}
                var level=d<q.near ? 0:d<q.middle ? 1:2
                if let item=live[tile] {
                    if item.key.level==0 && d<q.near+42 {level=0}
                    if item.key.level==1 && level==2 && d<q.middle+48 {level=1}
                }
                targets[tile]=level
                let key=StreamKey(tile:tile,level:level)
                if live[tile]?.key != key && !waiting.contains(key) {work.append((d,key))}
            }}
            needed=targets
            live=live.filter{targets[$0.key] != nil}
            last=snap;radius=q.far
            for (_,key) in work.sorted(by:{$0.0<$1.0}) {
                waiting.insert(key)
                pool.addOperation { [weak self] in
                    guard let self else{return}
                    autoreleasepool {
                        let start=ProcessInfo.processInfo.systemUptime
                        let builder=TileBuilder(self.atlas,key.tile,key.level)
                        builder.separatesMiltonPoles=true
                        let mesh=builder.build()
                        if let batch=Batch(self.device,mesh) {
                            var poles:Batch?
                            if let placements=self.atlas.miltonBoulevards.tiles[key.tile]?.lamps,!placements.isEmpty {
                                let poleMesh=Mesh(placements.count*312)
                                poleMesh.boulevardPoles(placements,atlas:self.atlas,tile:key.tile,lod:key.level)
                                poles=Batch(self.device,poleMesh)
                            }
                            let ms=(ProcessInfo.processInfo.systemUptime-start)*1000
                            self.lock.lock()
                            self.ready.append(StreamItem(key:key,batch:batch,poles:poles,ms:ms))
                            self.lock.unlock()
                        }
                    }
                }
            }
        }
        if sync || jump {pool.waitUntilAllOperationsAreFinished()}
        lock.lock()
        let list=ready;ready.removeAll(keepingCapacity:true)
        lock.unlock()
        uploads=list.count
        var bytes=0
        for s in list {
            let key=s.key
            waiting.remove(key);generated+=1;buildsMs+=s.ms
            if let requested=needed[key.tile],requested==key.level || live[key.tile]==nil {live[key.tile]=s}
        }
        if uploads>0 {
            for tile in live.values {bytes+=tile.batch.buffer.length+(tile.poles?.buffer.length ?? 0)}
            peakBytes=max(peakBytes,bytes)
        }
        seenFrames+=1
        if live[Tile(p)]==nil {missingCentre+=1}
    }
    // Original poses use their streamed batch. During the drop, only
    // affected tiles contribute to the moving mesh. Cache a settled variant
    // so a pole waiting for repairs has a reusable local BLAS.
    func poleState(_ run:Run)->PoleRenderState {
        guard let damage=run.roadLampFalls,!damage.isEmpty else {
            if !poleCache.isEmpty {poleCache.removeAll(keepingCapacity:true)}
            return PoleRenderState()
        }
        var events=[Tile:[Int:LampFall]]()
        for (id,fall) in damage {
            if let lamp=atlas.breakawayPoles[id] {
                let tile=Tile(lamp.p)
                if live[tile] != nil {events[tile,default:[:]][id]=fall}
            }
        }
        if !poleCache.isEmpty {poleCache=poleCache.filter{events[$0.key] != nil}}
        var result=PoleRenderState()
        for (tile,falls) in events {
            guard let level=live[tile]?.key.level,
                  let poles=atlas.miltonBoulevards.tiles[tile]?.lamps,!poles.isEmpty else {continue}
            if falls.values.contains(where:{$0.falling(run.clock)}) {
                result.moving[tile]=level
                continue
            }
            if let cached=poleCache[tile],cached.lod==level,cached.damage==falls {
                result.settled[tile]=cached.batch
                continue
            }
            let mesh=Mesh(poles.count*312)
            mesh.boulevardPoles(poles,atlas:atlas,tile:tile,lod:level,run:run)
            if let batch=Batch(device,mesh) {
                poleCache[tile]=(level,falls,batch)
                result.settled[tile]=batch
            } else {result.moving[tile]=level}
        }
        return result
    }

    func batches(_ cam:Viewpoint,_ q:Quality,_ poles:PoleRenderState=PoleRenderState())
        ->(world:[Batch],casters:[Batch],fittings:[TurningPart],flock:[PastureAnimal]) {
        var fittings=[TurningPart](),flock=[PastureAnimal]()
        var visible=[(Float,Batch)](),casters=[Batch]()
        let origin=xz(cam.eye),f=unit(xz(cam.forward))
        for (tile,item) in live {
            let vector=tile.mid-origin,dist=length(vector)
            let facing=dot(f,vector)
            let seen=dist<q.far+70 && (facing>0.56*dist-125 || dist<122 || cam.forward.y < -0.66)
            let casts=dist<(q.ray ? 238:188)
            if seen {visible.append((dist,item.batch))}
            if casts {casters.append(item.batch)}
            if let batch=poles.settled[tile] ?? item.poles,poles.moving[tile]==nil {
                if seen {visible.append((dist,batch))}
                if casts {casters.append(batch)}
                if !q.ray {batch.blas=nil}
            }
            if (seen || casts) && !item.batch.fittings.isEmpty {fittings+=item.batch.fittings}
            if (seen || casts) && !item.batch.flock.isEmpty {flock+=item.batch.flock}
            if !q.ray {item.batch.blas=nil}
        }
        visible.sort{$0.0<$1.0}
        return (visible.map{$0.1},casters,fittings,flock)
    }
}
struct ShadowSet {
    let scene:MTLAccelerationStructure
    let resources:[MTLAccelerationStructure]
    let primitives:Int
    let buffers:[MTLBuffer]
}
final class RTBuilder {
    let d:MTLDevice
    init(_ device:MTLDevice){d=device}
    private func build(_ spec:MTLAccelerationStructureDescriptor,_ encoder:MTLAccelerationStructureCommandEncoder) throws ->MTLAccelerationStructure {
        let sizes=d.accelerationStructureSizes(descriptor:spec)
        let dest=try require(d.makeAccelerationStructure(size:sizes.accelerationStructureSize),"no Metal acceleration storage")
        let scratch=try require(d.makeBuffer(length:max(256,sizes.buildScratchBufferSize),options:.storageModePrivate),"no Metal scratch")
        encoder.build(accelerationStructure:dest,descriptor:spec,scratchBuffer:scratch,scratchBufferOffset:0)
        return dest
    }
    private func translation(_ t:V3)->MTLPackedFloat4x3 {
        var matrix=MTLPackedFloat4x3()
        matrix.columns=(MTLPackedFloat3Make(1,0,0),MTLPackedFloat3Make(0,1,0),
                        MTLPackedFloat3Make(0,0,1),MTLPackedFloat3Make(t.x,t.y,t.z))
        return matrix
    }
    func encode(_ cb:MTLCommandBuffer,_ staticTiles:[Batch],_ moving:Batch?)throws->ShadowSet {
        var inputs=staticTiles
        if let moving {inputs.append(moving)}
        guard !inputs.isEmpty else {throw GameError.message("Empty ray scene")}
        var all=[MTLAccelerationStructure](),count=0,buffers=[MTLBuffer]()
        // A single immutable upload for the command buffer. First the
        // instance records, then the inverse transforms used by BLAS builds.
        let stride=MemoryLayout<MTLAccelerationStructureInstanceDescriptor>.stride
        let base=inputs.count*stride
        let inverseSize=MemoryLayout<MTLPackedFloat4x3>.stride
        let data=try require(d.makeBuffer(length:base+inputs.count*inverseSize,options:.storageModeShared),"no Metal instances")
        var pending=[(Batch,Int)]()
        for (i,b) in inputs.enumerated() {
            var instance=MTLAccelerationStructureInstanceDescriptor()
            instance.transformationMatrix=translation(b.origin)
            instance.options = .opaque;instance.mask=255;instance.accelerationStructureIndex=UInt32(i)
            data.contents().storeBytes(of:instance,toByteOffset:i*stride,as:MTLAccelerationStructureInstanceDescriptor.self)
            if b.blas==nil {
                let offset=base+i*inverseSize
                data.contents().storeBytes(of:translation(-b.origin),toByteOffset:offset,as:MTLPackedFloat4x3.self)
                pending.append((b,offset))
            }
        }
        // The source vertex buffers retain world-space positions. The GPU
        // subtracts the batch anchor only when building a local structure.
        // A translated instance restores the world transform for all rays.
        // Closest-hit IDs still address the original packed mesh and colours.
        if !pending.isEmpty {
            let encoder=try require(cb.makeAccelerationStructureCommandEncoder(),"no RT encoder")
            encoder.label="Metal RT • local tile and actor BLAS"
            defer {encoder.endEncoding()}
            for (b,offset) in pending {
                let spec=b.geometry(data,offset)
                if b === moving {spec.usage = .preferFastBuild}
                b.blas=try build(spec,encoder)
            }
        }
        for b in inputs {
            all.append(try require(b.blas,"missing instance geometry"))
            count+=b.count/3;buffers.append(b.buffer)
        }
        let tlas=MTLInstanceAccelerationStructureDescriptor()
        tlas.instanceCount=all.count
        tlas.instancedAccelerationStructures=all
        tlas.usage = .preferFastBuild
        tlas.instanceDescriptorBuffer=data
        let top=try require(cb.makeAccelerationStructureCommandEncoder(),"no scene encoder")
        top.label="Metal RT • local scene TLAS"
        let asTop=try build(tlas,top)
        top.endEncoding()
        return ShadowSet(scene:asTop,resources:all,primitives:count,buffers:buffers)
    }
}
