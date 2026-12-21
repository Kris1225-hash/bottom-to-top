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
// A production contact sheet contains only the game frames with
// their exact capture IDs underneath. No grading or overlays on the scene.
func sheets(_ old:URL,_ new:URL,_ out:URL,_ section:String)throws {
    let records=try camera(new),reference=try camera(old)
    let names=records.keys.sorted()
    let cols=4,rows=4,cap=cols*rows
    let w=432,h=243,margin=12
    let pitch=w+margin,step=h+37
    try FileManager.default.createDirectory(at:out,withIntermediateDirectories:true)
    for start in stride(from:0,to:names.count,by:cap) {
        let group=Array(names.dropFirst(start).prefix(cap))
        let width=cols*pitch+margin,height=((group.count+cols-1)/cols)*step+margin
        guard let c=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:0,
                              space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)
        else {throw CompareError.invalid("Contact sheet")}
        c.setFillColor(tint(0x10232a));c.fill(CGRect(x:0,y:0,width:width,height:height))
        c.interpolationQuality = .high
        for (i,name) in group.enumerated() {
            try autoreleasepool {
                guard records[name]==reference[name] else {throw CompareError.invalid("Unmatched "+name)}
                let frame=try image(guardFile(new,name+".png"))
                let x=margin+(i%cols)*pitch,y=height-margin-h-(i/cols)*step
                c.draw(frame,in:CGRect(x:x,y:y,width:w,height:h))
                label(c,name,CGFloat(x+1),CGFloat(y-21),15,0xfff5df)
            }
        }
        let file=out.appendingPathComponent("\(section)-\(start/cap+1).jpg")
        guard let pixels=c.makeImage(),let dest=CGImageDestinationCreateWithURL(file as CFURL,UTType.jpeg.identifier as CFString,1,nil) else {
            throw CompareError.invalid("Cannot write sheet")
        }
        CGImageDestinationAddImage(dest,pixels,[kCGImageDestinationLossyCompressionQuality:0.91] as CFDictionary)
        guard CGImageDestinationFinalize(dest) else {throw CompareError.invalid("Cannot finalise sheet")}
    }
    print("Review • \(names.count) \(section) frames at 432×243")
}
func run()throws {
    guard args.count>=4 else {throw CompareError.invalid("Compare OLD NEW OUT [name ...]")}
    let root=args[1...3].map{URL(fileURLWithPath:$0,isDirectory:true)}
    if args.count==6 && args[4]=="--sheets" {try sheets(root[0],root[1],root[2],args[5]);return}
    // Driver studies predate the exterior camera manifest. They have a
    // fixed vehicle, road, time, weather, gear input and view for each ID.
    let pod=args.count==5 && args[4]=="--wren"
    let cabin=pod || (args.count==5 && args[4]=="--cabins")
    let bike=args.count==5 && args[4]=="--plover"
    var old=[String:Substring](),new=[String:Substring]()
    let selected:[String]
    if bike {
        // The first fitting predates the camera CSV. These six close
        // studies have a fixed rig-relative camera and controller script.
        selected=["01-fit","02-sleeves","03-saddle","05-pedals","06-moving","07-aft"]
        for folder in root.prefix(2) {
            let log=try String(contentsOf:guardFile(folder,"plover.txt"),encoding:.utf8)
            guard log.contains("PASS • simulated DualSense • 153 ticks • 153 motion frames"),
                  log.contains("moving and parked reload • 0 contacts"),
                  selected.allSatisfy({log.contains($0+"  1920x1080  Metal RT")}) else {
                throw CompareError.invalid("Incomplete Plover fixture")
            }
        }
    } else if cabin {
        let keys=["seat","dash"]
        selected=pod ? ["seat","dash","entry","offside","radio","readout"].map{"8-"+$0}:(0..<8).flatMap {i in keys.map{"\(i)-"+$0}}
        for folder in root.prefix(2) {
            let log=try String(contentsOf:guardFile(folder,"cabins.txt"),encoding:.utf8)
            let checked=log.contains("PASS • 9 driving positions") || (!pod && log.contains("PASS • eight driving positions"))
            guard checked,selected.allSatisfy({log.contains($0+"  1920x1080  Metal RT")}) else {
                throw CompareError.invalid("Incomplete driver studies")
            }
        }
    } else {
        old=try camera(root[0]);new=try camera(root[1])
        selected=args.count>4 ? Array(args.dropFirst(4)):new.keys.sorted()
    }
    try FileManager.default.createDirectory(at:root[2],withIntermediateDirectories:true)
    let names=["wet-truro":"Wet Truro","ferry":"Northline ferry","night-milton-keynes":"Night in Milton Keynes","a9-bridge":"A9  /  Kessock Bridge","a9-firth":"Across the firth","tide-fm":"Tide FM","lizard-light":"The Lizard","dunnet-light":"Dunnet Head","antrim":"Belfast","courier":"The courier","rucksack":"Courier pack","stern":"Vehicle deck","car-ramp":"Loading ramp"]
    let cars=["Midge GT","Vesper S","Parcel 83","Marten RX","Harbour Cab","Kestrel ’71","Division 6","Atlas Freight","Wren 24"]
    var rows=bike ? "name,paired_plover_fixture,width,height\n":cabin ? "name,paired_driver_study,width,height\n":"name,matched_camera_time_weather_clock,width,height\n"
    for name in selected {
        try autoreleasepool {
            if !cabin && !bike {
                guard let record=new[name],old[name]==record else {throw CompareError.invalid("Camera / weather mismatch for \(name)")}
            }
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
            if bike {title="Freehub  /  "+name.dropFirst(3).capitalized}
            if cabin,let n=Int(name.prefix(1)) {
                title=cars[n]+"  /  "+(pod ? String(name.dropFirst(2)).capitalized:(name.hasSuffix("seat") ? "right-hand seat":"fascia"))
            }
            let mid=margin+width+gap
            label(c,"BEFORE",margin,height+margin+44,40,lemon,false,"AvenirNext-Heavy",3)
            label(c,"AFTER",mid,height+margin+44,40,mint,false,"AvenirNext-Heavy",3)
            label(c,title,margin+260,height+margin+41,55,cream,false,"AvenirNext-DemiBold",-0.55)
            label(c,"HARD SHOULDER FM",full-margin,height+margin+42,42,cream,true,"AvenirNext-Heavy",2.8)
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
    if bike {print("PASS • \(selected.count) rider studies at the same resolution and scripted inputs")}
    else if cabin {print("PASS • \(selected.count) driver studies at matching resolution, vehicle and road fixture")}
    else {print("PASS • \(selected.count) pairs at identical resolution, eye, target, field of view, clock and rain")}
}
do {try run()} catch {fputs("Comparison failed • \(error)\n",stderr);exit(1)}
