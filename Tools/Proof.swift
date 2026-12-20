import Foundation
import Metal
import simd

@main enum Proof {
    static func main() throws {
        let d = try require(MTLCreateSystemDefaultDevice(), "no Metal device")
        print("device=\(d.name) supportsRaytracing=\(d.supportsRaytracing) supportsRaytracingFromRender=\(d.supportsRaytracingFromRender) apple9+=\(d.supportsFamily(.apple9))")
        guard d.supportsRaytracing else {throw GameError.message("No Metal ray tracing")}
        let q = d.makeCommandQueue()!
        let lib = try d.makeLibrary(source:String(contentsOfFile:"Shaders/Proof.metal", encoding:.utf8), options:nil)
        let pso = try d.makeComputePipelineState(function:lib.makeFunction(name:"trace")!)
        typealias V = SIMD3<Float>
        var v = [V](), c = [V]()
        func box(_ center:V,_ size:V,_ color:V) {
            let s = size * 0.5
            let p = (0..<8).map { i -> V in
                let corner = V(i&1==0 ? -1:1,i&2==0 ? -1:1,i&4==0 ? -1:1)
                return center + corner*s
            }
            for (a,b,g,h) in [(0,2,3,1),(4,5,7,6),(0,4,6,2),(1,3,7,5),(0,1,5,4),(2,6,7,3)] {
                v += [p[a],p[b],p[g],p[a],p[g],p[h]]
                c += [color,color]
            }
        }
        let white=V(1,0.93,0.75), red=V(0.93,0.086,0.052), navy=V(0.026,0.053,0.085)
        box(V(0,-1.6,0),V(250,0.3,250),V(0.04,0.41,0.52))
        box(V(0,-0.8,0),V(17,1.6,10),V(.init(0.86),0.63,0.4))
        box(V(-2,2.6,1),V(2,5.2,2),white)
        for y:Float in [1.8,3.7] {box(V(-2,y,1),V(2.02,0.69,2.02),red)}
        box(V(-2,5.2,1),V(2.6,0.21,2.6),navy)
        box(V(-2,5.7,1),V(1.56,1,1.56),V(1,0.8,0.17))
        box(V(-2,6.26,1),V(1.95,0.25,1.95),red)
        box(V(-2,0.7,0),V(0.8,1.4,0.1),navy)
        for j in 0..<8 {
            let x=Float(j)*2-7
            box(V(x,0.6,4),V(0.2,1.2,0.2),navy)
            box(V(x,1.23,4),V(0.23,0.16,0.23),white)
        }
        for j in 0..<3 { box(V(Float(j)*1.35+1,0.5,-2),V(1,1,1),j==0 ? red:white) }
        let cmd=q.makeCommandBuffer()!
        let scene=try ShadowGeometry(d,v,cmd)
        try finish(cmd)
        print("AS build \(scene.triangles) triangles, \(scene.structure.size) bytes, \((cmd.gpuEndTime-cmd.gpuStartTime)*1000) ms GPU")
        let colors = d.makeBuffer(bytes:c,length:c.count*MemoryLayout<V>.stride)!
        let t = try bgraTexture(d,1280,720)
        var prior = Data()
        for toggle:UInt32 in [0,1] {
            var mode=toggle
            let cb=q.makeCommandBuffer()!, enc=cb.makeComputeCommandEncoder()!
            enc.setComputePipelineState(pso)
            enc.setTexture(t,index:0)
            enc.setAccelerationStructure(scene.structure, bufferIndex:0)
            enc.setBuffer(scene.positions,offset:0,index:1)
            enc.setBuffer(colors,offset:0,index:2)
            enc.setBytes(&mode,length:4,index:3)
            enc.dispatchThreads(MTLSize(width:t.width,height:t.height,depth:1), threadsPerThreadgroup:MTLSize(width:8,height:8,depth:1))
            enc.endEncoding()
            try finish(cb)
            let data = pixels(t)
            let file="Evidence/probe-\(toggle==0 ? "unshadowed":"raytraced").png"
            try writePNG(data,t.width,t.height,URL(fileURLWithPath:file))
            print("\(file) 1280x720 primary triangle rays, shadow rays=\(toggle), GPU ms=\((cb.gpuEndTime-cb.gpuStartTime)*1000)")
            if !prior.isEmpty {
                var dark=0
                for i in stride(from:0,to:data.count,by:4) { if Int(prior[i+1])-Int(data[i+1])>8 {dark+=1} }
                print("pixels darkened >8 green values by secondary ray occlusion: \(dark)")
                if dark < 1000 {throw GameError.message("shadow comparison failed")}
            }
            prior=data
        }
    }
}
