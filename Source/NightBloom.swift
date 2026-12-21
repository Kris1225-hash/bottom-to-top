import Foundation
import Metal

// Modest lens diffusion for luminous windows and signs in the dark. The
// bright pass reads scene colour after world-space lettering, before the HUD.
// It is independent of the finite occlusion rays in the world pass.
final class NightBloom {
    let extract,spread:MTLRenderPipelineState
    private let device:MTLDevice
    private var levels=[MTLTexture]()
    private var extent=SIMD2<Int>.zero
    var enabled=true
    init(_ d:MTLDevice,_ library:MTLLibrary)throws {
        device=d
        extract=try pipeline(d,library,"displayVS","brightPass",depth:false)
        spread=try pipeline(d,library,"displayVS","scatterPass",depth:false)
    }
    func build(_ cb:MTLCommandBuffer,_ scene:MTLTexture,_ state:Run)throws->Float {
        guard enabled else {return 0}
        let dark=1-ease(-0.14,0.22,sin((state.hours-6)*pi/12))
        if dark<0.004 {return 0}
        let size=SIMD2(scene.width,scene.height)
        if extent != size {
            levels=try [4,8,16].map { step in
                let descriptor=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm,
                    width:max(1,scene.width/step),height:max(1,scene.height/step),mipmapped:false)
                descriptor.usage=[.shaderRead,.renderTarget]
                descriptor.storageMode = .private
                let tex=try require(device.makeTexture(descriptor:descriptor),"Bloom texture unavailable")
                tex.label="Light diffusion 1/\(step)"
                return tex
            }
            extent=size
        }
        for index in levels.indices {
            let pass=MTLRenderPassDescriptor()
            pass.colorAttachments[0].texture=levels[index]
            pass.colorAttachments[0].loadAction = .dontCare
            pass.colorAttachments[0].storeAction = .store
            let enc=try require(cb.makeRenderCommandEncoder(descriptor:pass),"Missing bloom pass")
            enc.label=index==0 ? "Emissive threshold":"Tent filter"
            enc.setRenderPipelineState(index==0 ? extract:spread)
            enc.setFragmentTexture(index==0 ? scene:levels[index-1],index:0)
            enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
            enc.endEncoding()
        }
        return dark*(0.82+0.36*state.rain)
    }
    func bind(_ enc:MTLRenderCommandEncoder,_ scene:MTLTexture,_ amount:Float) {
        for n in 0...2 {enc.setFragmentTexture(amount>0 ? levels[n]:scene,index:2+n)}
    }
}
