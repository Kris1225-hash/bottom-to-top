import Foundation
import ImageIO
import CoreGraphics
import UniformTypeIdentifiers

// Bake the gallery at a little above screen size. The full-resolution
// evidence stays in Build. No upscaling and no call to an image service.
struct InvalidPhoto:Error {var name:String}
let args=CommandLine.arguments
guard args.count==3 else {print("usage: PrintCards CAPTURES OUTPUT");exit(2)}
let base=URL(fileURLWithPath:args[1])
let out=URL(fileURLWithPath:args[2])
let input=try String(contentsOf:base.appendingPathComponent("cameras.csv"),encoding:.utf8)
let names=input.split(separator:"\n").compactMap{$0.split(separator:",").first}.filter{$0.hasPrefix("print-")}.map{String($0.dropFirst(6))}
guard names.count==21 && Set(names).count==names.count else {throw InvalidPhoto(name:"Expected 21 different views")}
try FileManager.default.createDirectory(at:out,withIntermediateDirectories:true)
let size=(width:1024,height:576)
for name in names {
    try autoreleasepool {
        let source=base.appendingPathComponent("print-"+name+".png")
        let target=out.appendingPathComponent(name+".jpg")
        guard name.allSatisfy({$0.isLetter || $0.isNumber || $0=="-"}),
              let data=CGImageSourceCreateWithURL(source as CFURL,nil),
              let image=CGImageSourceCreateImageAtIndex(data,0,nil),
              image.width==1920,image.height==1080,
              let colorSpace=CGColorSpace(name:CGColorSpace.sRGB),
              let c=CGContext(data:nil,width:size.width,height:size.height,bitsPerComponent:8,bytesPerRow:0,
                              space:colorSpace,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)
        else {throw InvalidPhoto(name:name)}
        c.interpolationQuality = .high
        c.draw(image,in:CGRect(x:0,y:0,width:size.width,height:size.height))
        guard let print=c.makeImage(),
              let dest=CGImageDestinationCreateWithURL(target as CFURL,UTType.jpeg.identifier as CFString,1,nil)
        else {throw InvalidPhoto(name:name)}
        CGImageDestinationAddImage(dest,print,[kCGImageDestinationLossyCompressionQuality:0.91] as CFDictionary)
        guard CGImageDestinationFinalize(dest) else {throw InvalidPhoto(name:name)}
    }
}
print("Printed \(names.count) cards • 1024 × 576 • sRGB")
