import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Coast road at sunset. Draw all sizes from the same curves.
func color(_ hex:Int)->CGColor {
    CGColor(red:CGFloat((hex>>16)&255)/255,green:CGFloat((hex>>8)&255)/255,blue:CGFloat(hex&255)/255,alpha:1)
}
func icon(_ n:Int,_ name:String)throws {
    let space=CGColorSpace(name:CGColorSpace.sRGB)!
    let ctx=CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:n*4,space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    let scale=CGFloat(n)/1024
    ctx.scaleBy(x:scale,y:scale)
    func fill(_ path:CGPath,_ tint:Int){ctx.addPath(path);ctx.setFillColor(color(tint));ctx.fillPath()}
    func quad(_ pts:[CGPoint],_ tint:Int) {
        let path=CGMutablePath()
        path.addLines(between:pts);path.closeSubpath();fill(path,tint)
    }
    func line(_ path:CGPath,_ tint:Int,_ thickness:CGFloat) {
        ctx.addPath(path);ctx.setStrokeColor(color(tint));ctx.setLineWidth(thickness);ctx.strokePath()
    }
    let hull=CGPath(roundedRect:CGRect(x:59,y:59,width:906,height:906),cornerWidth:206,cornerHeight:206,transform:nil)
    ctx.saveGState()
    ctx.setShadow(offset:CGSize(width:0,height:-15),blur:25,color:CGColor(gray:0,alpha:0.36))
    fill(hull,0x102635);ctx.restoreGState()
    ctx.addPath(hull);ctx.clip()
    let grad=CGGradient(colorsSpace:space,colors:[color(0x12273a),color(0x205072),color(0x3a9eaa),color(0xff9962)] as CFArray,locations:[0,0.35,0.74,1])!
    ctx.drawLinearGradient(grad,start:CGPoint(x:512,y:970),end:CGPoint(x:512,y:360),options:[.drawsAfterEndLocation])
    fill(CGPath(ellipseIn:CGRect(x:274,y:384,width:485,height:485),transform:nil),0xffcc55)
    for i in 0..<5 {
        let w=CGFloat(6+4*i)
        ctx.fill(CGRect(x:355,y:654-CGFloat(i)*48,width:312,height:w))
    }
    quad([CGPoint(x:0,y:602),CGPoint(x:189,y:706),CGPoint(x:416,y:476),CGPoint(x:717,y:677),CGPoint(x:948,y:536),CGPoint(x:1024,y:673),CGPoint(x:1024,y:0),.zero],0x225b66)
    quad([CGPoint(x:0,y:551),CGPoint(x:205,y:582),CGPoint(x:385,y:398),CGPoint(x:577,y:481),CGPoint(x:812,y:559),CGPoint(x:1024,y:472),CGPoint(x:1024,y:0),.zero],0x133149)
    quad([.zero,CGPoint(x:0,y:432),CGPoint(x:1024,y:432),CGPoint(x:1024,y:0)],0x142739)
    let strip=CGMutablePath()
    strip.move(to:CGPoint(x:348,y:-42))
    strip.addCurve(to:CGPoint(x:690,y:355),control1:CGPoint(x:401,y:194),control2:CGPoint(x:870,y:190))
    strip.addCurve(to:CGPoint(x:426,y:557),control1:CGPoint(x:607,y:437),control2:CGPoint(x:372,y:445))
    line(strip,0xff7546,213);line(strip,0x112536,165)
    ctx.setLineDash(phase:0,lengths:[76,44])
    line(strip,0xffefd4,25);ctx.setLineDash(phase:0,lengths:[])
    quad([CGPoint(x:281,y:521),CGPoint(x:433,y:758),CGPoint(x:605,y:521),CGPoint(x:493,y:553),CGPoint(x:463,y:474),CGPoint(x:369,y:534)],0xfff2ca)
    ctx.setStrokeColor(CGColor(gray:1,alpha:0.21));ctx.setLineWidth(8);ctx.addPath(hull);ctx.strokePath()
    let url=URL(fileURLWithPath:"Build/Coast.iconset/"+name+".png")
    let dest=CGImageDestinationCreateWithURL(url as CFURL,UTType.png.identifier as CFString,1,nil)!
    CGImageDestinationAddImage(dest,ctx.makeImage()!,nil)
    if !CGImageDestinationFinalize(dest) {throw NSError(domain:"Coast",code:1)}
}
for n in [16,32,128,256,512] {
    try icon(n,"icon_\(n)x\(n)")
    try icon(n*2,"icon_\(n)x\(n)@2x")
}
