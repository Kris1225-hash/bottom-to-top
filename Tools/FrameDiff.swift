import Foundation
import CoreGraphics
import ImageIO

// Compare raw RGB channels in two lookbooks. A floating point edge can move
// by one sample after a coordinate transform. Count it rather than hiding it
// with resampling, screenshots of the UI, a JPEG stage or a blur.
enum Difference:Error {case failed(String)}
func rgba(_ url:URL)throws->([UInt8],Int,Int) {
    guard let source=CGImageSourceCreateWithURL(url as CFURL,nil),
          let image=CGImageSourceCreateImageAtIndex(source,0,nil) else {throw Difference.failed(url.lastPathComponent)}
    let w=image.width,h=image.height
    var bytes=[UInt8](repeating:0,count:w*h*4)
    try bytes.withUnsafeMutableBytes {buffer in
        guard let ctx=CGContext(data:buffer.baseAddress,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,
                                space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else {
            throw Difference.failed("image allocation")
        }
        ctx.draw(image,in:CGRect(x:0,y:0,width:w,height:h))
    }
    return (bytes,w,h)
}
// A standard lookbook carries a camera log. Scripted drives and activities
// instead name PNGs when an event occurs. In that mode the separate gameplay
// checks must establish that both tests used the same scenario.
func names(_ left:URL,_ right:URL,events:Bool)throws->[String] {
    if events {
        func inventory(_ folder:URL)throws->[String] {
            let files=try FileManager.default.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil)
            return files.filter{$0.pathExtension=="png"}.map{$0.deletingPathExtension().lastPathComponent}.sorted()
        }
        let first=try inventory(left),second=try inventory(right)
        guard !first.isEmpty,first==second else {throw Difference.failed("empty or different PNG inventories")}
        return first
    }
    let a=try String(contentsOf:left.appendingPathComponent("cameras.csv"),encoding:.utf8)
    let b=try String(contentsOf:right.appendingPathComponent("cameras.csv"),encoding:.utf8)
    guard a==b else {throw Difference.failed("camera logs differ")}
    return a.split(separator:"\n").dropFirst().map{String($0.prefix{$0 != ","})}
}
func compare(_ left:URL,_ right:URL,events:Bool)throws {
    let shots=try names(left,right,events:events)
    var all=0,exact=0,changed=0,visible=0,total=0
    var mismatch=[String]()
    print("view,changed_pixels,over_8_in_any_channel,max_delta,mean_abs_delta_rgb")
    for name in shots {
        try autoreleasepool {
            let (x,w,h)=try rgba(left.appendingPathComponent(name+".png"))
            let (y,c,r)=try rgba(right.appendingPathComponent(name+".png"))
            guard c==w && r==h else {throw Difference.failed("resolution differs")}
            var n=0,high=0,peak=0,sum=0
            for i in stride(from:0,to:x.count,by:4) {
                let u=abs(Int(x[i])-Int(y[i])),v=abs(Int(x[i+1])-Int(y[i+1])),t=abs(Int(x[i+2])-Int(y[i+2]))
                let largest=max(u,max(v,t))
                if largest>0 {n+=1}
                if largest>8 {high+=1}
                sum+=u+v+t
                peak=max(peak,largest)
            }
            let mean=Double(sum)/Double(w*h*3)
            print("\(name),\(n),\(high),\(peak),"+String(format:"%.6f",mean))
            all+=1;changed+=n;visible+=high;total+=w*h
            if n==0 {exact+=1}
            if high>w*h/1000 || mean>0.05 {mismatch.append(name)}
        }
    }
    print("\(all) matched views • \(exact) pixel identical • \(changed) of \(total) pixels differ • \(visible) over 8")
    guard all>0,mismatch.isEmpty else {throw Difference.failed("review "+mismatch.joined(separator:", "))}
}
do {
    let events=CommandLine.arguments.dropFirst().first=="--captures"
    let dirs=CommandLine.arguments.dropFirst(events ? 2:1).map{URL(fileURLWithPath:$0,isDirectory:true)}
    guard dirs.count==2 else {throw Difference.failed("FrameDiff [--captures] LEFT RIGHT")}
    try compare(dirs[0],dirs[1],events:events)
} catch {fputs("FAIL • \(error)\n",stderr);exit(1)}
