import Foundation
import simd

// Getting it on to the canvas. doublePrint does the whole thing in one go. If you'd rather put
// the picture in yourself, it's doubleCard, then your photo, then doubleGlaze.
//
// grain is the paper, the pencil dust and the scratches. Hold it at 0 while the card's moving
// and bring it up to 1 over about 0.2 s once it's stopped. The big shapes don't change, so
// there's nothing to see it happen.

extension DoublePrint {
    // Cut the ones you're going to want while something else is loading.
    static func warm(_ wears:[Wear]=[.fresh,.kept]) {
        for card in Card.allCases {
            for wear in wears {
                _=drawer.face(Kind(card:card,side:.front,wear:wear))
                _=drawer.face(Kind(card:card,side:.back,wear:wear))
            }
        }
    }

    // Where the end of her pencil is on the screen, for the same `written` you're drawing with.
    static func tip(_ card:Card,_ pose:Pose,_ written:Float)->V2? {
        let lens=Lens(pose)
        if pose.side == .front || !lens.seen {return nil}
        let ink=drawer.face(Kind(card:card,side:.back,wear:.fresh)).words.line.ink
        let steps=ink.count/6
        if steps<1 {return nil}
        let i=min(steps-1,max(0,Int(Float(steps)*written)))*6
        let p:V2=(ink[i+1].p+ink[i+2].p)*0.5
        return lens.map(p)
    }

    // How far off square it is, -1 to 1, whichever side's showing.
    static func off(_ turn:Float,_ side:Side)->Float {
        let t:Float=side == .front ? turn:turn-1
        return t-2*(t*0.5).rounded()
    }
    // The light's to the left. The picture goes dim as it turns away and the back comes round
    // into it.
    static func shade(_ pose:Pose)->Float {
        let a:Float=pose.turn*Float.pi
        let way:Float=pose.side == .front ? 1:-1
        let lit:Float=(cos(a)-0.506*sin(a))*way
        return 0.55+0.45*min(max(lit,0),1.12)
    }

    // Enough of the outline for a shadow.
    static let hem:[V2]=trim()
    private static func trim()->[V2] {
        let all=outline(0)
        let keep:[Int]=[0,2,4,6,8,10,12,14,16,17,19,21,23,25,27,29,31,33]
        var some:[V2]=[]
        for i in keep {some.append(all[i])}
        return some
    }
}

extension Canvas {
    // MARK: - All of it

    // Everything, in order. Leave photo out and the hole stays a hole.
    // part is which bit of the texture to use, as u0 v0 u1 v1, if both pictures share one.
    func doublePrint(_ card:DoublePrint.Card,_ pose:DoublePrint.Pose,photo:String?=nil,
                     part:V4=V4(0,0,1,1),wear:DoublePrint.Wear = .fresh,develop:Float=1,
                     written:Float=1,grain:Float=1) {
        doubleCard(card,pose,wear:wear,written:written,grain:grain)
        if let name=photo {doublePhoto(name,pose,part:part)}
        doubleGlaze(card,pose,wear:wear,develop:develop,grain:grain)
    }

    // MARK: - In three goes

    // The shadow, the edge and whichever side's showing.
    // written is how much of the pencil she's done, 0 to 1. Keep grain at 0 until she's finished.
    func doubleCard(_ card:DoublePrint.Card,_ pose:DoublePrint.Pose,wear:DoublePrint.Wear = .fresh,
                    written:Float=1,grain:Float=1,shadow:Bool=true) {
        let side=pose.side
        let lens=DoublePrint.Lens(pose)
        if shadow {doubleShadow(pose)}
        doubleEdge(lens)
        // Dead edge on, that's all of it.
        if !lens.seen {return}
        let face=DoublePrint.drawer.face(DoublePrint.Kind(card:card,side:side,wear:wear))
        let lit:Float=DoublePrint.shade(pose)
        doublePress(face.card,lens,lit,1)
        doublePress(face.grain,lens,lit,grain)
        if side == .back {
            let off:Float=DoublePrint.off(pose.turn,.back)
            doubleLead(face.words.line,lens,lit,off,written,1)
            if written>=1 {doubleLead(face.words.grain,lens,lit,off,1,grain)}
        }
    }

    // Your picture, in the hole, at whatever angle the card's at. It does what photo() does, only
    // in ten upright strips. One texture a frame, the same as photo(). False if there's no picture
    // to see from here, because it's the back or it's dead edge on.
    @discardableResult
    func doublePhoto(_ name:String,_ pose:DoublePrint.Pose,part:V4=V4(0,0,1,1))->Bool {
        let lens=DoublePrint.Lens(pose)
        if pose.side == .back || !lens.seen {return false}
        printName=name
        let top:Float=DoublePrint.holeY
        let low:Float=top+DoublePrint.holeH
        let white=V4(1,1,1,1)
        var a=Ink(lens.map(DoublePrint.holeX,top),white,noUV,0)
        var d=Ink(lens.map(DoublePrint.holeX,low),white,noUV,0)
        a.st=V4(part.x,part.y,0,1)
        d.st=V4(part.x,part.w,0,1)
        for i in 1...10 {
            let x:Float=DoublePrint.holeX+Float(i)*100
            let u:Float=part.x+(part.z-part.x)*Float(i)/10
            var b=Ink(lens.map(x,top),white,noUV,0)
            var c=Ink(lens.map(x,low),white,noUV,0)
            b.st=V4(u,part.y,0,1)
            c.st=V4(u,part.w,0,1)
            v.append(a)
            v.append(b)
            v.append(c)
            v.append(a)
            v.append(c)
            v.append(d)
            a=b
            d=c
        }
        return true
    }

    // What goes over the picture: the developer clearing, the shadow of the hole, the wear and
    // the shine. develop is 0 for a blank grey print and 1 for a finished one.
    func doubleGlaze(_ card:DoublePrint.Card,_ pose:DoublePrint.Pose,wear:DoublePrint.Wear = .fresh,
                     develop:Float=1,grain:Float=1) {
        let lens=DoublePrint.Lens(pose)
        if pose.side == .back || !lens.seen {return}
        let face=DoublePrint.drawer.face(DoublePrint.Kind(card:card,side:.front,wear:wear))
        let lit:Float=DoublePrint.shade(pose)
        if lit<0.995 {doubleFill(lens,V4(0,0,0,1-lit))}
        if develop<1 {doubleVeil(lens,develop,min(lit,1))}
        doublePress(face.over,lens,lit,1)
        doublePress(face.dust,lens,1,grain)
        doubleSheen(lens,pose)
    }

    // MARK: - The bits

    // It softens and slides away as the card comes up.
    func doubleShadow(_ pose:DoublePrint.Pose,_ strength:Float=1) {
        let lens=DoublePrint.Lens(pose)
        let up:Float=min(max(pose.lift,0),1)
        let w:Float=pose.width
        var flat:[V2]=[]
        flat.reserveCapacity(18)
        for p in DoublePrint.hem {flat.append(lens.map(p))}
        let n=flat.count
        var out:[V2]=[]
        out.reserveCapacity(n)
        for i in 0..<n {
            let d:V2=flat[(i+1)%n]-flat[(i+n-1)%n]
            out.append(DoublePrint.across(d)*(-1))
        }
        if up<0.6 {
            let near:Float=(0.30-0.50*up)*strength
            doublePool(flat,out,V2(w*0.002,w*0.004),w*0.009,near)
        }
        let slide=V2(w*(0.006+0.022*up),w*(0.012+0.042*up))
        doublePool(flat,out,slide,w*(0.024+0.052*up),(0.36-0.14*up)*strength)
    }
    func doublePool(_ ring:[V2],_ out:[V2],_ slide:V2,_ soft:Float,_ dark:Float) {
        let ink=V4(0.03,0.04,0.06,dark)
        let half=V4(0.03,0.04,0.06,dark*0.34)
        let none=V4(0.03,0.04,0.06,0)
        let n=ring.count
        var mid=V2(0,0)
        for p in ring {mid+=p}
        mid=mid*(1/Float(n))+slide
        for i in 0..<n {
            let j=(i+1)%n
            let a:V2=ring[i]+slide
            let b:V2=ring[j]+slide
            let c:V2=a+out[i]*(soft*0.42)
            let d:V2=b+out[j]*(soft*0.42)
            let e:V2=a+out[i]*soft
            let f:V2=b+out[j]*soft
            doubleTri(mid,a,b,ink,ink,ink)
            doubleTri(a,c,d,ink,half,half)
            doubleTri(a,d,b,ink,half,ink)
            doubleTri(c,e,f,half,none,none)
            doubleTri(c,f,d,half,none,half)
        }
    }
    private func doubleTri(_ a:V2,_ b:V2,_ c:V2,_ ta:V4,_ tb:V4,_ tc:V4) {
        v.append(Ink(a,ta,noUV,clip))
        v.append(Ink(b,tb,noUV,clip))
        v.append(Ink(c,tc,noUV,clip))
    }

    // Edge on, it's a sandwich: glossy side, black middle, card.
    private func doubleEdge(_ lens:DoublePrint.Lens) {
        guard let u=lens.near else {return}
        let cuts:[Float]=[4.5,2.6,-2.0,-4.5]
        let inks:[Int]=[0xf3ecdd,0x2b2c30,0xb9a580]
        for i in 0..<3 {
            let a=lens.place(u,23,cuts[i])
            let b=lens.place(u,23,cuts[i+1])
            let c=lens.place(u,847,cuts[i+1])
            let d=lens.place(u,847,cuts[i])
            quad(a,b,c,d,inks[i],1)
        }
    }

    // Anything that's lying on a side goes when the side does, paper corners and envelopes too.
    func doublePress(_ plate:DoublePrint.Plate,_ lens:DoublePrint.Lens,_ lit:Float,_ alpha:Float) {
        if alpha<0.004 || !lens.seen {return}
        let dye=V4(lit,lit,lit,min(alpha,1))
        for d in plate.ink {
            v.append(Ink(lens.map(d.p),d.tint*dye,noUV,clip))
        }
    }

    // Pencil's shiny if you catch it right, so it goes silver from one side to the other as the
    // card comes round, and black again when it settles.
    private func doubleLead(_ plate:DoublePrint.Plate,_ lens:DoublePrint.Lens,_ lit:Float,
                            _ off:Float,_ written:Float,_ alpha:Float) {
        if alpha<0.004 {return}
        let all=plate.ink.count/3
        let some=min(all,max(0,Int(Float(all)*written)))*3
        let fade:Float=min(alpha,1)
        let strong:Float=min(1,abs(off)*9)*0.80
        let at:Float=620-(off+0.14)*4200
        for i in 0..<some {
            let d=plate.ink[i]
            let far:Float=(d.p.x-at)/230
            let near:Float=1/(1+far*far)
            let g:Float=strong*near*near
            let r:Float=d.tint.x*lit*(1-g)+0.83*g
            let q:Float=d.tint.y*lit*(1-g)+0.85*g
            let b:Float=d.tint.z*lit*(1-g)+0.89*g
            v.append(Ink(lens.map(d.p),V4(r,q,b,d.tint.w*fade),noUV,clip))
        }
    }

    // One flat tint across the hole.
    func doubleFill(_ lens:DoublePrint.Lens,_ t:V4) {
        doubleLattice(lens,10,1) {_,_ in t}
    }

    // A grid over the hole, with a tint for every crossing.
    private func doubleLattice(_ lens:DoublePrint.Lens,_ columns:Int,_ rows:Int,_ tint:(Float,Float)->V4) {
        var above:[Ink]=[]
        for r in 0...rows {
            let w:Float=Float(r)/Float(rows)
            let y:Float=DoublePrint.holeY+DoublePrint.holeH*w
            var row:[Ink]=[]
            row.reserveCapacity(columns+1)
            for c in 0...columns {
                let u:Float=Float(c)/Float(columns)
                let x:Float=DoublePrint.holeX+DoublePrint.holeW*u
                row.append(Ink(lens.map(x,y),tint(u,w),noUV,clip))
            }
            if r>0 {
                for c in 0..<columns {
                    let a=above[c]
                    let b=above[c+1]
                    let d=row[c]
                    let e=row[c+1]
                    let seen:Float=a.color.w+b.color.w+d.color.w+e.color.w
                    if seen<0.012 {continue}
                    v.append(a)
                    v.append(b)
                    v.append(e)
                    v.append(a)
                    v.append(e)
                    v.append(d)
                }
            }
            above=row
        }
    }

    // It comes up from the strip across, in patches, green first and then too warm.
    private func doubleVeil(_ lens:DoublePrint.Lens,_ develop:Float,_ lit:Float) {
        let milk:V4=DoublePrint.tint(0xa7b09b,1)
        let cold:V4=DoublePrint.tint(0x98b0b3,1)
        let warm:V4=DoublePrint.tint(0xdcc598,1)
        let t:Float=max(develop,0)*1.62
        doubleLattice(lens,16,12) {u,w in
            let p=V2(DoublePrint.holeX+u*DoublePrint.holeW,DoublePrint.holeY+w*DoublePrint.holeH)
            let late:Float=0.30*u+0.22*DoublePrint.tooth(p,230)+0.10*DoublePrint.tooth(p,75)
            let q:Float=min(max((t-late)/0.72,0),1)
            let first:V4=milk+(cold-milk)*min(q*2,1)
            let c:V4=first+(warm-first)*max(q*2-1,0)
            let gone:Float=q*q*(3-2*q)
            return V4(c.x*lit,c.y*lit,c.z*lit,1-gone)
        }
    }

    // A faint bar of light across the top corner when it's still. Turn it and the whole thing
    // goes across the picture.
    private func doubleSheen(_ lens:DoublePrint.Lens,_ pose:DoublePrint.Pose) {
        let off:Float=DoublePrint.off(pose.turn,.front)
        let strong:Float=0.12+0.62*abs(sin(off*Float.pi))
        let at:Float=0.16+2.7*off+0.12*pose.bend
        doubleLattice(lens,14,4) {u,w in
            let x:Float=u+0.5*w-at
            let a:Float=x/0.20
            let b:Float=(x-0.38)/0.08
            let wide:Float=1/(1+a*a)
            let slim:Float=1/(1+b*b)
            let s:Float=strong*(wide*wide+0.36*slim*slim)
            return V4(1,1,1,min(s,0.86))
        }
    }
}
