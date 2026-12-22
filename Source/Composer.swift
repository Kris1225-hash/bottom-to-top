import Foundation
import Metal
import MetalKit
import simd

final class Composer {
    let renderer:Renderer
    let bloom:NightBloom
    let d:MTLDevice
    let letterpress:Letterpress
    let cast:MTLTexture
    let signs,hud:Canvas
    let typePS,signPS,postPS,copyPS:MTLRenderPipelineState
    let signDepth:MTLDepthStencilState
    let signRing=UploadRing(),hudRing=UploadRing(),dashRing=UploadRing()
    // Keep one photo resident. A committed command buffer retains its
    // previous texture until that page has finished on the GPU.
    let february=FebruaryLab()
    private var lastPrint:(name:String,texture:MTLTexture)?
    private func picture(_ name:String?)->MTLTexture {
        guard let name else {return letterpress.texture}
        if name==FebruaryLab.name {return february.image ?? letterpress.texture}
        if let lastPrint,lastPrint.name==name {return lastPrint.texture}
        if hud.unavailable.contains(name) {return letterpress.texture}
        let root=Bundle.main.resourceURL ?? Bundle.main.bundleURL
        let file=name.hasPrefix("press-") ? "Press/"+String(name.dropFirst(6)):"Postcards/"+name
        let url=root.appendingPathComponent(file+".jpg")
        do {
            let image=try MTKTextureLoader(device:d).newTexture(URL:url,options:[
                .SRGB:false,.generateMipmaps:false,.origin:MTKTextureLoader.Origin.topLeft
            ])
            image.label="Print • "+name
            lastPrint=(name,image)
            return image
        } catch {
            print("Could not load postcard \(name) • \(error.localizedDescription)")
            hud.unavailable.insert(name)
            return letterpress.texture
        }
    }
    func printReady(_ name:String)->Bool {
        guard let p=lastPrint else {return false}
        return p.name==name && p.texture.width==1024 && p.texture.height==576
    }
    var color:MTLTexture
    var frame:MTLTexture
    init(_ atlas:Catalog)throws {
        let r=try Renderer(atlas);renderer=r
        d=r.device
        let l=try library(d,"Finish.metal")
        bloom=try NightBloom(d,l)
        letterpress=try Letterpress(d,r.queue)
        let cover=(Bundle.main.resourceURL ?? Bundle.main.bundleURL).appendingPathComponent("Cast.png")
        cast=try MTKTextureLoader(device:d).newTexture(URL:cover,options:[
            .SRGB:false,.generateMipmaps:true,.origin:MTKTextureLoader.Origin.topLeft
        ])
        cast.label="Radio • 16 callers"
        signs=Canvas(letterpress);hud=Canvas(letterpress)
        typePS=try pipeline(d,l,"inkVS","inkFS",depth:false,blend:true)
        signPS=try pipeline(d,l,"signVS","inkFS",depth:true,blend:true)
        postPS=try pipeline(d,l,"displayVS","gradeFS",depth:false)
        copyPS=try pipeline(d,l,"displayVS","copyFS",depth:false)
        signDepth=depthState(d,.greaterEqual,false)
        color=try bgraTexture(d,2,2);frame=try bgraTexture(d,2,2)
    }
    func fit(_ width:Int,_ height:Int)throws {
        if color.width==width && color.height==height {return}
        color=try bgraTexture(d,width,height)
        frame=try bgraTexture(d,width,height)
    }
    func render(_ game:Game,_ cam:Viewpoint,_ quality:Quality,_ cb:MTLCommandBuffer,_ slot:Int=0,sync:Bool=false,test:Float=0,overlay:((Canvas)->Void)?=nil)throws {
        if color.width==2 {try fit(quality.width,quality.height)}
        try renderer.draw(game,cam,quality,color,cb,slot:slot,sync:sync,test:test)
        renderer.phases?.mark(.world)
        if game.state.february != nil || february.active {
            try february.expose(game,self,cb,slot,sync)
        }
        try lettering(renderer.worldLabels,cam,signRing,slot,cb,"Road signs, storefronts and number plates",street:true)
        if let seat=cam.seat {
            try lettering(renderer.dashLabels,seat.local,dashRing,slot,cb,"Instruments • station and dials")
        } else if let eye=renderer.insertCamera {
            try lettering(renderer.dash.labels,eye,dashRing,slot,cb,"Wick • hand print",insert:true)
        }
        try compose(game,cam,cb,slot,overlay)
    }
    func lettering(_ labels:[Label3D],_ cam:Viewpoint,_ ring:UploadRing,_ slot:Int,_ cb:MTLCommandBuffer,_ message:String,
                   street:Bool=false,insert:Bool=false,into:MTLTexture?=nil,against:MTLTexture?=nil)throws {
        let color=into ?? self.color
        signs.clear()
        for tag in labels {signs.label(tag,cam)}
        if (street || insert),february.image != nil {
            for card in (insert ? renderer.dash:renderer.current).wetPrints {
                signs.negative(card.face,card.index,card.develop,cam)
            }
        }
        if let buffer=ring.upload(d,slot,signs.v) {
            let pass=MTLRenderPassDescriptor()
            pass.colorAttachments[0].texture=color;pass.colorAttachments[0].loadAction = .load;pass.colorAttachments[0].storeAction = .store
            pass.depthAttachment.texture=against ?? renderer.depth;pass.depthAttachment.loadAction = .load;pass.depthAttachment.storeAction = .store
            let sign=try require(cb.makeRenderCommandEncoder(descriptor:pass),"no world type")
            var vp=cam.vp(Float(color.width)/Float(color.height))
            sign.label=message
            sign.setRenderPipelineState(signPS);sign.setDepthStencilState(signDepth)
            sign.setVertexBuffer(buffer,offset:0,index:0);sign.setVertexBytes(&vp,length:MemoryLayout<simd_float4x4>.stride,index:1)
            sign.setFragmentTexture(letterpress.texture,index:0)
            sign.setFragmentTexture((street || insert) ? (february.image ?? letterpress.texture):letterpress.texture,index:1)
            sign.setFragmentTexture(cast,index:2)
            sign.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:signs.v.count)
            sign.endEncoding()
        }
    }
    private func compose(_ game:Game,_ cam:Viewpoint,_ cb:MTLCommandBuffer,_ slot:Int,_ overlay:((Canvas)->Void)?)throws {
        let diffusion=try bloom.build(cb,color,game.visible)
        hud.clear()
        overlay?(hud)
        if hud.printName==FebruaryLab.name {
            for i in hud.v.indices where hud.v[i].st.w==1 {
                if february.image != nil {hud.v[i].st.w=4}
                else {hud.v[i].st=V4(-1,-1,0,0);hud.v[i].color=V4(0.19,0.23,0.25,1)}
            }
        }
        let paper=picture(hud.printName)
        if let name=hud.printName,hud.unavailable.contains(name) {
            // The first failing decode must also show the map. Never
            // display a sample of the font atlas in the photograph slot.
            hud.clear()
            overlay?(hud)
        }
        let pass=MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture=frame;pass.colorAttachments[0].loadAction = .dontCare;pass.colorAttachments[0].storeAction = .store
        let final=try require(cb.makeRenderCommandEncoder(descriptor:pass),"no colour pass")
        final.label="Colour, contact, anti-aliasing & HUD"
        final.setRenderPipelineState(postPS)
        final.setFragmentTexture(color,index:0)
        final.setFragmentTexture(renderer.depth,index:1)
        bloom.bind(final,color,diffusion)
        let p=xz(cam.eye)
        let room=game.catalog.studio(p)
        let sheltered=game.marketRoof(cam.eye) || CodShop.shelter(cam.eye) || ComfortZone.sheltered(cam.eye) || MultiStorey.underCover(cam.eye) || game.mode == .shop || game.state.boxOffice?.stage == .pages || OldFerry.sheltered(cam.eye) || PennyBank.sheltered(cam.eye) || Platers.sheltered(cam.eye) || (Coinage.underRoof(p) && cam.eye.y<Coinage.level+5.3) ||
                      (SoundWatch.inside(p) && cam.eye.y<SoundWatch.level+3.5) ||
                      (room.map{$0.inside(p) && cam.eye.y < $0.level+4.10} ?? false) || (MeltShop.inside(p) && cam.eye.y<game.catalog.kelham.level+10.1)
        var cfg=V4(game.visible.clock,sheltered ? 0:game.visible.rain,game.flash,diffusion)
        final.setFragmentBytes(&cfg,length:MemoryLayout<V4>.stride,index:0)
        var glass=Glass(cam.seat,Float(color.width)/Float(color.height),game.visible.speed)
        if let p=game.visible.morning,p.title && p.clock<5.4 {
            glass.lizard=V4(p.clock<3 ? 1:2,p.clock,Float(color.width)/Float(color.height),0)
        }
        final.setFragmentBytes(&glass,length:MemoryLayout<Glass>.stride,index:1)
        final.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        if let text=hudRing.upload(d,slot,hud.v) {
            final.setRenderPipelineState(typePS)
            final.setVertexBuffer(text,offset:0,index:0)
            final.setFragmentTexture(letterpress.texture,index:0)
            final.setFragmentTexture(paper,index:1)
            final.setFragmentTexture(cast,index:2)
            final.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:hud.v.count)
        }
        final.endEncoding()
    }
    func present(_ cb:MTLCommandBuffer,_ display:MTLTexture)throws {
        let pass=MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture=display
        pass.colorAttachments[0].loadAction = .clear;pass.colorAttachments[0].clearColor=MTLClearColorMake(0.012,0.024,0.035,1)
        pass.colorAttachments[0].storeAction = .store
        let enc=try require(cb.makeRenderCommandEncoder(descriptor:pass),"no display")
        enc.label="Present"
        let w=Double(display.width),h=Double(display.height),s=min(w/1600,h/900)
        enc.setViewport(MTLViewport(originX:(w-1600*s)*0.5,originY:(h-900*s)*0.5,width:1600*s,height:900*s,znear:0,zfar:1))
        enc.setRenderPipelineState(copyPS);enc.setFragmentTexture(frame,index:0)
        enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        enc.endEncoding()
    }
}
