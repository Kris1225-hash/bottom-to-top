import Foundation
import ImageIO
import CoreGraphics
import UniformTypeIdentifiers

// In-game frames to one-ink plates. The originals stay with the render proofs.
// Run from the project root with the tab-separated list of camera crops.
struct PrintError:Error {let what:String}
let root=URL(fileURLWithPath:FileManager.default.currentDirectoryPath)
let folder=root.appendingPathComponent("Artwork/Press")
let input=try String(contentsOf:root.appendingPathComponent("art/PressFrames.tsv"),encoding:.utf8)
let keys=Set(CommandLine.arguments.dropFirst())
let lines=input.split(separator:"\n").dropFirst().map{$0.split(separator:"\t",omittingEmptySubsequences:false).map(String.init)}.filter{$0.count==8 && $0[6]=="ready" && (keys.isEmpty || keys.contains($0[0]))}
guard Set(lines.map{$0[0]}).count==lines.count else {throw PrintError(what:"Repeated newspaper plate")}
guard keys.isEmpty || keys.count==lines.count else {throw PrintError(what:"Unknown plate or missing photograph")}
try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
func printPlate(_ item:[String])throws {
    let url=root.appendingPathComponent(item[1]).standardizedFileURL
    let name=item[0].replacingOccurrences(of:"/",with:"-")
    let edges=item[2...5].compactMap{Double($0)}
    guard url.path.hasPrefix(root.path+"/"),name.allSatisfy({$0.isLetter || $0.isNumber || $0=="-"}),
          edges.count==4,edges.allSatisfy({(0...1).contains($0)}),
          let src=CGImageSourceCreateWithURL(url as CFURL,nil),
          let shot=CGImageSourceCreateImageAtIndex(src,0,nil) else {throw PrintError(what:"camera "+name)}
    let x=Double(shot.width),y=Double(shot.height)
    let rect=CGRect(x:x*edges[0],y:y*edges[1],width:x*(edges[2]-edges[0]),height:y*(edges[3]-edges[1]))
    let width=1010,height=500
    guard let crop=shot.cropping(to:rect.integral),let space=CGColorSpace(name:CGColorSpace.sRGB),
          let target=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,
                               space:space,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue),
          let data=target.data?.assumingMemoryBound(to:UInt8.self) else {throw PrintError(what:name)}
    target.interpolationQuality = .high
    target.draw(crop,in:CGRect(x:0,y:0,width:width,height:height))
    // The paper cannot reproduce the road's black point. Recover the middle
    // tones in the lab before the fragment shader prints each dot in ink.
    let count=width*height
    var bins=[Int](repeating:0,count:256)
    for i in stride(from:0,to:count*4,by:4) {
        let value=(Int(data[i])*54+Int(data[i+1])*183+Int(data[i+2])*19)>>8
        data[i]=UInt8(value)
        bins[value]+=1
    }
    func percentile(_ perThousand:Int)->Int {
        var n=0
        for (i,k) in bins.enumerated() {n+=k;if n*1000>=count*perThousand {return i}}
        return 255
    }
    let black=percentile(9),white=percentile(989),span=max(45,white-black)
    let table=(0...255).map{value->UInt8 in
        let p=Double(max(0,min(value-black,span)))/Double(span)
        return UInt8(255*pow(p,0.84))
    }
    for i in stride(from:0,to:count*4,by:4) {
        let v=table[Int(data[i])]
        data[i]=v;data[i+1]=v;data[i+2]=v
    }
    let out=folder.appendingPathComponent(name+".jpg")
    guard let plate=target.makeImage(),let dest=CGImageDestinationCreateWithURL(out as CFURL,UTType.jpeg.identifier as CFString,1,nil)
    else {throw PrintError(what:name)}
    CGImageDestinationAddImage(dest,plate,[kCGImageDestinationLossyCompressionQuality:0.90] as CFDictionary)
    guard CGImageDestinationFinalize(dest) else {throw PrintError(what:name)}
}
let workers=min(6,lines.count)
DispatchQueue.concurrentPerform(iterations:workers) {n in
    for i in stride(from:n,to:lines.count,by:workers) {
        autoreleasepool {
            do {try printPlate(lines[i])} catch {fputs("Cannot print \(error)\n",stderr);exit(1)}
        }
    }
}
print("Pressed \(lines.count) photographs on \(workers) workers • 1010 × 500")
