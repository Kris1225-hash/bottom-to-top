import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers

enum CompareError: Error {case invalid(String)}
let args=CommandLine.arguments
func guardFile(_ root:URL,_ file:String)throws->URL {
    let u=root.appendingPathComponent(file)
    guard FileManager.default.fileExists(atPath:u.path) else {throw CompareError.invalid("Missing \(u.lastPathComponent)")}
    return u
}
func camera(_ dir:URL)throws->[String:Substring] {
    let list=try String(contentsOf:guardFile(dir,"cameras.csv"),encoding:.utf8).split(separator:"\n")
    return Dictionary(uniqueKeysWithValues:list.dropFirst().map{(String($0.prefix(while:{$0 != ","})),$0)})
}
func image(_ url:URL)throws->CGImage {
    guard let src=CGImageSourceCreateWithURL(url as CFURL,nil),let shot=CGImageSourceCreateImageAtIndex(src,0,nil) else {
        throw CompareError.invalid("Invalid capture \(url.lastPathComponent)")
    }
    return shot
}
func tint(_ value:Int)->CGColor {
    CGColor(red:CGFloat((value>>16)&255)/255,green:CGFloat((value>>8)&255)/255,blue:CGFloat(value&255)/255,alpha:1)
}
func label(_ c:CGContext,_ text:String,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat,_ color:Int,_ right:Bool=false,_ font:String="AvenirNext-Bold",_ kerning:CGFloat=0) {
    let face=CTFontCreateWithName(font as CFString,size,nil)
    let attr=[NSAttributedString.Key(kCTFontAttributeName as String):face,
              NSAttributedString.Key(kCTForegroundColorAttributeName as String):tint(color),
              NSAttributedString.Key(kCTKernAttributeName as String):NSNumber(value:Double(kerning))] as [NSAttributedString.Key:Any]
    let line=CTLineCreateWithAttributedString(NSAttributedString(string:text,attributes:attr))
    let len=CGFloat(CTLineGetTypographicBounds(line,nil,nil,nil))
    c.textPosition=CGPoint(x:right ? x-len:x,y:y)
    CTLineDraw(line,c)
}
func run()throws {
    guard args.count>=4 else {throw CompareError.invalid("Compare OLD NEW OUT [name ...]")}
    let root=args[1...3].map{URL(fileURLWithPath:$0,isDirectory:true)}
    let old=try camera(root[0]),new=try camera(root[1])
    let selected=args.count>4 ? Array(args.dropFirst(4)):new.keys.sorted()
    try FileManager.default.createDirectory(at:root[2],withIntermediateDirectories:true)
    let names=["wet-truro":"Wet Truro","ferry":"Northline ferry","night-milton-keynes":"Night in Milton Keynes","a9-bridge":"A9  /  Kessock Bridge","a9-firth":"Across the firth","tide-fm":"Tide FM","lizard-light":"The Lizard","dunnet-light":"Dunnet Head","antrim":"Belfast","courier":"The courier","rucksack":"Courier pack","stern":"Vehicle deck","car-ramp":"Loading ramp"]
    let cars=["Midge GT","Vesper S","Parcel 83","Marten RX","Harbour Cab","Kestrel ’71","Division 6","Atlas Freight"]
    var rows="name,matched_camera_time_weather_clock,width,height\n"
    for name in selected {
        try autoreleasepool {
            guard let record=new[name],old[name]==record else {throw CompareError.invalid("Camera / weather mismatch for \(name)")}
            let first=try image(guardFile(root[0],name+".png"))
            let second=try image(guardFile(root[1],name+".png"))
            guard first.width==second.width,first.height==second.height,first.width*9==first.height*16 else {
                throw CompareError.invalid("Mismatched aspect or resolution \(name)")
            }
            let width=CGFloat(first.width),height=CGFloat(first.height)
            let banner:CGFloat=130,margin:CGFloat=24,gap:CGFloat=14
            let full=width*2+margin*2+gap,high=height+banner+margin
            let space=CGColorSpace(name:CGColorSpace.sRGB)!
            guard let c=CGContext(data:nil,width:Int(full),height:Int(high),bitsPerComponent:8,bytesPerRow:0,space:space,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue) else {throw CompareError.invalid("Unable to allocate sheet")}
            let ink=0x10232a,lemon=0xffc650,mint=0x80ebc7,cream=0xfff6e3
            c.setFillColor(tint(ink));c.fill(CGRect(x:0,y:0,width:full,height:high))
            var title=names[name] ?? name.replacingOccurrences(of:"-",with:" ").capitalized
            if name.hasPrefix("car-"),let n=Int(name.split(separator:"-")[1]),n<cars.count {
                title=cars[n]+(name.hasSuffix("front") ? "  /  front":"  /  rear")
            }
            let mid=margin+width+gap
            label(c,"BEFORE",margin,height+margin+44,40,lemon,false,"AvenirNext-Heavy",3)
            label(c,"AFTER",mid,height+margin+44,40,mint,false,"AvenirNext-Heavy",3)
            label(c,title,margin+260,height+margin+41,55,cream,false,"AvenirNext-DemiBold",-0.55)
            label(c,"BOTTOM TO TOP",full-margin,height+margin+42,42,cream,true,"AvenirNext-Heavy",2.8)
            for (i,frame) in [first,second].enumerated() {
                let x=i==0 ? margin:mid
                c.draw(frame,in:CGRect(x:x,y:margin,width:width,height:height))
                c.setFillColor(tint(i==0 ? lemon:mint))
                c.fill(CGRect(x:x,y:height+margin,width:176,height:6))
            }
            let output=root[2].appendingPathComponent(name+".jpg")
            guard let plate=c.makeImage(),let dest=CGImageDestinationCreateWithURL(output as CFURL,UTType.jpeg.identifier as CFString,1,nil) else {
                throw CompareError.invalid("JPEG output")
            }
            CGImageDestinationAddImage(dest,plate,[kCGImageDestinationLossyCompressionQuality:0.94] as CFDictionary)
            if !CGImageDestinationFinalize(dest) {throw CompareError.invalid("JPEG write")}
            rows+="\(name),true,\(first.width),\(first.height)\n"
        }
    }
    try rows.write(to:root[2].appendingPathComponent("matched.csv"),atomically:true,encoding:.utf8)
    print("PASS • \(selected.count) pairs at identical resolution, eye, target, field of view, clock and rain")
}
do {try run()} catch {fputs("Comparison failed • \(error)\n",stderr);exit(1)}
