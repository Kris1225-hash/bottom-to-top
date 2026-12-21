import Foundation
import Metal
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

enum GameError: LocalizedError {
    case message(String)
    var errorDescription: String? { switch self {case .message(let s): return s} }
}
func require<T>(_ v:T?, _ s:String) throws -> T {
    guard let v else { throw GameError.message(s) }
    return v
}
func finish(_ cb:MTLCommandBuffer) throws {
    cb.commit()
    try waitForGPU(cb)
}
func waitForGPU(_ cb:MTLCommandBuffer) throws {
    cb.waitUntilCompleted()
    if let e = cb.error {throw e}
    guard cb.status == .completed else {throw GameError.message("GPU command buffer did not complete")}
}
struct ShadowGeometry {
    let structure: MTLAccelerationStructure
    let triangles: Int
    let scratch: MTLBuffer
    let positions: MTLBuffer
    init(_ d: MTLDevice, _ vertices: [SIMD3<Float>], _ cb: MTLCommandBuffer, refit:Bool = false) throws {
        triangles = vertices.count/3
        positions = try require(d.makeBuffer(bytes: vertices, length: vertices.count*MemoryLayout<SIMD3<Float>>.stride, options: .storageModeShared), "no triangle buffer")
        let desc = MTLAccelerationStructureTriangleGeometryDescriptor()
        desc.vertexBuffer = positions
        desc.vertexStride = MemoryLayout<SIMD3<Float>>.stride
        desc.vertexFormat = .float3
        desc.triangleCount = triangles
        desc.opaque = true
        let spec = MTLPrimitiveAccelerationStructureDescriptor()
        spec.geometryDescriptors = [desc]
        if refit {spec.usage = [.refit, .preferFastBuild]}
        let sizes = d.accelerationStructureSizes(descriptor: spec)
        structure = try require(d.makeAccelerationStructure(size: sizes.accelerationStructureSize), "no acceleration structure")
        scratch = try require(d.makeBuffer(length: max(256,sizes.buildScratchBufferSize), options: .storageModePrivate),"no scratch")
        let encoder = try require(cb.makeAccelerationStructureCommandEncoder(),"no AS encoder")
        encoder.label = "Hard Shoulder FM • Build shadow triangles"
        encoder.build(accelerationStructure: structure, descriptor: spec, scratchBuffer: scratch, scratchBufferOffset: 0)
        encoder.endEncoding()
    }
}
func bgraTexture(_ d: MTLDevice, _ w: Int, _ h: Int) throws -> MTLTexture {
    let t = MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm, width:w,height:h,mipmapped:false)
    t.usage = [.shaderWrite,.shaderRead,.renderTarget]
    t.storageMode = .shared
    return try require(d.makeTexture(descriptor:t),"no BGRA target")
}
func pixels(_ t: MTLTexture) -> Data {
    var data = Data(count:t.width*t.height*4)
    data.withUnsafeMutableBytes { t.getBytes($0.baseAddress!, bytesPerRow:t.width*4, from:MTLRegionMake2D(0,0,t.width,t.height), mipmapLevel:0) }
    return data
}
func writePNG(_ bytes: Data, _ w:Int, _ h:Int, _ file:URL) throws {
    let info = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
    let cg = try require(CGImage(width:w,height:h,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:w*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGBitmapInfo(rawValue:info), provider: CGDataProvider(data:bytes as CFData)!, decode:nil,shouldInterpolate:false,intent:.defaultIntent),"CGImage")
    let dest = try require(CGImageDestinationCreateWithURL(file as CFURL,UTType.png.identifier as CFString,1,nil),"PNG writer")
    CGImageDestinationAddImage(dest,cg,nil)
    if !CGImageDestinationFinalize(dest) {throw GameError.message("failed writing \(file.path)")}
}
