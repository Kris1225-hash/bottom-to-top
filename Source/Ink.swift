import Foundation
import CoreGraphics
import CoreText
import Metal
import simd

enum Face:Int,CaseIterable {case plain,bold,black,mono,news,headline}
enum Align {case left,center,right}
struct Glyph {
    let uv0,uv1:V2
    let offset,size:V2
    let advance:Float
}
final class Letterpress {
    let texture:MTLTexture
    private var chars=[[Character:Glyph]]()
    private var scoreboard=[Character:Glyph]()
    init(_ device:MTLDevice,_ queue:MTLCommandQueue)throws {
        let extent=2560,pitch=80,rows=extent/pitch
        let gray=CGColorSpaceCreateDeviceGray()
        let ctx=try require(CGContext(data:nil,width:extent,height:extent,bitsPerComponent:8,bytesPerRow:extent,space:gray,bitmapInfo:CGImageAlphaInfo.none.rawValue),"no glyph context")
        ctx.setFillColor(gray:0,alpha:1);ctx.fill(CGRect(x:0,y:0,width:extent,height:extent))
        ctx.setFillColor(gray:1,alpha:1);ctx.setShouldAntialias(true)
        let strings=String((32...126).compactMap{UnicodeScalar($0)}.map(Character.init))+"£·•–—’‘“”↑↓→←↔×º…−éÉàø▸★✓⌘°»"
        var index=0
        for name in ["HelveticaNeue-Medium","HelveticaNeue-Bold","AvenirNext-Heavy","Menlo-Bold","Georgia","AvenirNextCondensed-HeavyItalic"] {
            let f=CTFontCreateWithName(name as CFString,52,nil)
            let cap=Float(CTFontGetCapHeight(f))
            var table=[Character:Glyph]()
            for ch in strings {
                guard let scalar=ch.utf16.first else {continue}
                var code=scalar,gl:CGGlyph=0
                var font=f
                if !CTFontGetGlyphsForCharacters(font,&code,&gl,1) {
                    font=CTFontCreateForString(f,String(ch) as CFString,CFRange(location:0,length:1))
                    _=CTFontGetGlyphsForCharacters(font,&code,&gl,1)
                }
                var adv=CGSize.zero
                CTFontGetAdvancesForGlyphs(font,.horizontal,&gl,&adv,1)
                let x=(index%rows)*pitch,y=(index/rows)*pitch
                let base=56,margin=9
                var origin=CGPoint(x:x+margin,y:extent-y-base)
                CTFontDrawGlyphs(font,&gl,&origin,1,ctx)
                let uv=V2(Float(x+2),Float(y+2)),sz=V2(repeating:Float(pitch-4))
                table[ch]=Glyph(uv0:uv/Float(extent),uv1:(uv+sz)/Float(extent),offset:V2(Float(2-margin),cap-Float(base-2))/cap,size:sz/cap,advance:Float(adv.width)/cap)
                index+=1
            }
            chars.append(table)
        }
        // Two rows below the ordinary text. Large physical numerals
        // need more samples when the player is looking along the oche.
        let board=CTFontCreateWithName("AvenirNext-Heavy" as CFString,130,nil)
        let cap=Float(CTFontGetCapHeight(board))
        let y0=((index+rows-1)/rows)*pitch
        guard y0+400<=extent else {throw GameError.message("Letterpress atlas is full")}
        for (i,ch) in "0123456789YOUISLAT£–".enumerated() {
            var scalar=ch.utf16.first!,glyph:CGGlyph=0
            guard CTFontGetGlyphsForCharacters(board,&scalar,&glyph,1) else {continue}
            let x=(i%10)*200,y=y0+(i/10)*200
            var at=CGPoint(x:x+22,y:extent-y-140)
            CTFontDrawGlyphs(board,&glyph,&at,1,ctx)
            let uv=V2(Float(x+5),Float(y+5)),size=V2(repeating:Float(190))
            let advance=chars[Face.black.rawValue][ch]!.advance
            scoreboard[ch]=Glyph(uv0:uv/Float(extent),uv1:(uv+size)/Float(extent),
                offset:V2(-17,cap-135)/cap,size:size/cap,advance:advance)
        }
        let desc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.r8Unorm,width:extent,height:extent,mipmapped:true)
        desc.storageMode = .shared;desc.usage = .shaderRead
        texture=try require(device.makeTexture(descriptor:desc),"no glyph texture")
        texture.replace(region:MTLRegionMake2D(0,0,extent,extent),mipmapLevel:0,withBytes:ctx.data!,bytesPerRow:extent)
        let cmd=queue.makeCommandBuffer()!
        let blit=cmd.makeBlitCommandEncoder()!;blit.generateMipmaps(for:texture);blit.endEncoding();try finish(cmd)
    }
    @inline(__always) func glyph(_ ch:Character,_ f:Face)->Glyph {chars[f.rawValue][ch] ?? chars[f.rawValue]["?"]!}
    func number(_ ch:Character)->Glyph {scoreboard[ch] ?? glyph(ch,.black)}
    func width(_ s:String,_ size:Float,_ f:Face,_ spacing:Float=0)->Float {
        var w:Float=0
        for ch in s {w+=glyph(ch,f).advance*size+spacing}
        return max(0,w-spacing)
    }
}
struct Ink {
    var pos:V4
    var color:V4
    var st:V4
    @inline(__always) init(_ p:V2,_ c:V4,_ uv:V2,_ clip:Float){
        pos=V4(p.x,p.y,0,1);color=c;st=V4(uv.x,uv.y,clip,0)
    }
    @inline(__always) init(_ p:V3,_ c:V4,_ uv:V2){pos=V4(p,1);color=c;st=V4(uv.x,uv.y,0,0)}
}
let noUV=V2(-1,-1)
let parchment=0xfaf5e3,orange=0xff7948,mint=0x68efc4,tar=0x0c1721,grayText=0xa4b8bd,lemon=0xffce55,skyBlue=0x71bdf5,coral=0xff604d
final class Canvas {
    let font:Letterpress
    var v=[Ink]()
    var clip:Float=0
    var printName:String?
    var unavailable=Set<String>()
    var patrolFans=[PatrolFan?]()
    init(_ font:Letterpress){self.font=font;v.reserveCapacity(35000)}
    func clear(){v.removeAll(keepingCapacity:true);clip=0;printName=nil}
    func photo(_ name:String,_ x:Float,_ y:Float,_ w:Float,_ h:Float){
        printName=name
        let start=v.count
        box(x,y,w,h,0xffffff)
        for i in start..<v.count {
            let p=v[i].pos
            v[i].st=V4((p.x-x)/w,(p.y-y)/h,0,name.hasPrefix("press-") ? 3:1)
        }
    }
    func tri(_ a:V2,_ b:V2,_ c:V2,_ color:Int,_ opacity:Float=1) {
        let tint=V4(rgb(color),opacity)
        v.append(Ink(a,tint,noUV,clip));v.append(Ink(b,tint,noUV,clip));v.append(Ink(c,tint,noUV,clip))
    }
    func quad(_ a:V2,_ b:V2,_ c:V2,_ d:V2,_ color:Int,_ opacity:Float=1){
        let tint=V4(rgb(color),opacity)
        let m=Ink(a,tint,noUV,clip),n=Ink(c,tint,noUV,clip)
        v.append(m);v.append(Ink(b,tint,noUV,clip));v.append(n)
        v.append(m);v.append(n);v.append(Ink(d,tint,noUV,clip))
    }
    func box(_ x:Float,_ y:Float,_ w:Float,_ h:Float,_ c:Int,_ alpha:Float=1,_ slant:Float=0) {
        quad(V2(x+slant,y),V2(x+w+slant,y),V2(x+w,y+h),V2(x,y+h),c,alpha)
    }
    func fade(_ x:Float,_ y:Float,_ w:Float,_ h:Float,_ c:Int,_ a:Float,_ b:Float,_ vertical:Bool=true){
        let s=V4(rgb(c),a),e=V4(rgb(c),b)
        let p=Ink(V2(x,y),s,noUV,0),q=Ink(V2(x+w,y),vertical ? s:e,noUV,0)
        let r=Ink(V2(x+w,y+h),e,noUV,0),u=Ink(V2(x,y+h),vertical ? e:s,noUV,0)
        v += [p,q,r,p,r,u]
    }
    func line(_ a:V2,_ b:V2,_ width:Float,_ c:Int,_ alpha:Float=1) {
        let off=right(unit(b-a))*(width*0.5)
        quad(a+off,b+off,b-off,a-off,c,alpha)
    }
    func disc(_ p:V2,_ rad:Float,_ c:Int,_ alpha:Float=1,_ n:Int=22) {
        let color=V4(rgb(c),alpha),o=Ink(p,color,noUV,clip)
        var last=Ink(p+V2(rad,0),color,noUV,clip)
        for j in 1...n {
            let a=Float(j)*tau/Float(n)
            let next=Ink(p+V2(cos(a),sin(a))*rad,color,noUV,clip)
            v.append(o);v.append(last);v.append(next);last=next
        }
    }
    func arc(_ p:V2,_ radius:Float,_ width:Float,_ from:Float,_ to:Float,_ color:Int,_ opacity:Float=1,steps:Int=42) {
        var d=V2(cos(from),sin(from))
        let inner=radius-width*0.5,outer=radius+width*0.5
        for i in 1...steps {
            let a=mix(from,to,Float(i)/Float(steps))
            let e=V2(cos(a),sin(a))
            quad(p+d*inner,p+d*outer,p+e*outer,p+e*inner,color,opacity)
            d=e
        }
    }
    func ring(_ p:V2,_ rad:Float,_ w:Float,_ c:Int,_ a:Float=1,_ segments:Int=42) {arc(p,rad,w,0,tau,c,a,steps:segments)}
    func panel(_ x:Float,_ y:Float,_ w:Float,_ h:Float,_ r:Float,_ c:Int,_ alpha:Float=1){
        box(x+r,y,w-2*r,h,c,alpha)
        box(x,y+r,r,h-2*r,c,alpha)
        box(x+w-r,y+r,r,h-2*r,c,alpha)
        for (i,p) in [V2(x+r,y+r),V2(x+w-r,y+r),V2(x+w-r,y+h-r),V2(x+r,y+h-r)].enumerated() {
            let a=pi+Float(i)*pi/2
            var start=p+V2(cos(a),sin(a))*r
            for j in 1...6 {let angle=a+pi*Float(j)/12;let end=p+V2(cos(angle),sin(angle))*r;tri(p,start,end,c,alpha);start=end}
        }
    }
    func text(_ s:String,_ x:Float,_ y:Float,_ size:Float,_ c:Int=parchment,_ face:Face = .bold,_ align:Align = .left,_ alpha:Float=1,_ spacing:Float=0,_ slant:Float=0,_ maxWidth:Float=4000) {
        let width=font.width(s,size,face,spacing)
        let scale=min(1,maxWidth/max(width,1))
        var px=x-(align == .left ? 0:align == .center ? width*scale*0.5:width*scale)
        let color=V4(rgb(c),alpha)
        for ch in s {
            let g=font.glyph(ch,face)
            if ch != " " {
                let u=g.uv0,vv=g.uv1
                let y1=y+g.offset.y*size,y2=y1+g.size.y*size
                let a=px+g.offset.x*size*scale,b=a+g.size.x*size*scale
                let top=(y+size-y1)*slant,lower=(y+size-y2)*slant
                let p=Ink(V2(a+top,y1),color,u,clip),q=Ink(V2(b+top,y1),color,V2(vv.x,u.y),clip)
                let r=Ink(V2(b+lower,y2),color,vv,clip),k=Ink(V2(a+lower,y2),color,V2(u.x,vv.y),clip)
                v.append(p);v.append(q);v.append(r);v.append(p);v.append(r);v.append(k)
            }
            px+=(g.advance*size+spacing)*scale
        }
    }
    @discardableResult func paragraph(_ s:String,_ x:Float,_ y:Float,_ h:Float,_ width:Float,_ color:Int=parchment,_ f:Face = .plain)->Float {
        var line="",top=y
        for word in s.split(separator:" ") {
            if font.width(line+" "+word,h,f)>width && !line.isEmpty {
                text(line,x,top,h,color,f);top+=h*1.85;line=""
            }
            line+=line.isEmpty ? String(word):" "+word
        }
        if !line.isEmpty {text(line,x,top,h,color,f)}
        return top+h*1.85
    }
    func key(_ name:String,_ x:Float,_ y:Float,_ c:Int=parchment,_ h:Float=28)->Float {
        let w=max(h,font.width(name,h*0.43,.black)+14)
        panel(x,y,w,h,4,c)
        text(name,x+w/2,y+h*0.285,h*0.43,tar,.black,.center)
        return w
    }
    func pin(_ p:V2,_ color:Int,_ r:Float=9) {
        disc(p,r+2,tar);disc(p,r,color);disc(p,r*0.38,tar,1,12)
    }
    func label(_ l:Label3D,_ camera:Viewpoint) {
        let p=l.pos,f=l.f,toEye=camera.eye-p
        let d=dot(-toEye,camera.forward)
        if d<0.41 || d>137 || dot(toEye,f)<0.04 || l.size.y*900/d<4 {return}
        let up=l.top,right=unit(cross(f,l.top))
        let face:Face=l.highway ? .bold:.black
        let h=min(l.size.y,l.size.x/max(0.01,font.width(l.text,1,face)))
        let w=font.width(l.text,h,face)
        let col=V4(rgb(l.color),1)
        var pen=p-right*w*0.5+up*h*0.5+f*0.007
        let close=h*450>d*42*tan(camera.fov*0.5)
        for ch in l.text {
            let g=close && !l.highway ? font.number(ch):font.glyph(ch,face)
            if ch != " " {
                let a=pen+right*(g.offset.x*h)-up*(g.offset.y*h)
                let b=a+right*g.size.x*h,c=b-up*g.size.y*h,d=c-right*g.size.x*h
                let u=g.uv0,e=g.uv1
                let i=Ink(a,col,u),k=Ink(c,col,e)
                v.append(i);v.append(Ink(b,col,V2(e.x,u.y)));v.append(k)
                v.append(i);v.append(k);v.append(Ink(d,col,V2(u.x,e.y)))
            }
            pen+=right*h*g.advance
        }
    }
}
