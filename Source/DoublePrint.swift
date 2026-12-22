import Foundation
import simd

// The two prints from the false Wick morning. Exact calls are in CALLS.md.
//
// This file has the sizes, where the picture goes, how a card is held, the flip and the lens.
// DoubleHand.swift is the handwriting, DoubleCard.swift is the print, front and back,
// DoubleDraw.swift puts it on the canvas, DoubleAlbum.swift is the album and the envelope, and
// DoubleSheet.swift is the contact sheet and the check.
//
// Every shape is worked out once, the first time it's wanted, and kept. Drawing only moves the
// points and inks them. There's no picture in any of it, only a hole for yours.

enum DoublePrint {
    // A card is 1240 by 870 of its own units, y down, with a wide strip down the left to hold it
    // by. The hole is 1000 by 750, so the picture's exactly 4:3.
    static let wide:Float=1240
    static let tall:Float=870
    static let holeX:Float=190
    static let holeY:Float=60
    static let holeW:Float=1000
    static let holeH:Float=750
    static let corner:Float=24

    // Loveday's using up card from her school days, so the back's a form: NAME, CLASS, TO PAY.
    // Set this to false for plain card with nothing on it but her pencil.
    static let schoolForm=true

    // The names are the ends of the keys in PilotLines: read/back/theirs, yours and ladder.
    enum Card:String,CaseIterable {
        case theirs
        case yours
        case ladder

        // Exactly what's in PilotLines, a line at a time.
        var words:[String] {
            switch self {
            case .theirs:return ["WICK","£640"]
            case .yours:return ["FEBRUARY"]
            case .ladder:return ["FEBRUARY","HELD THE LADDER"]
            }
        }
        // Hers was first out of the camera and Jo's was second, and the pips say so.
        var pips:Int {self == .theirs ? 1:2}
    }

    enum Wear:String,CaseIterable {
        case fresh    // straight out of the camera
        case kept     // it's been in Jo's pocket, and Jo didn't mind their thumbs
        case wiper    // it spent a while under one
        case posted   // it's been to Wick and back
        case desk     // Nel's, with a paperclip and a mug
    }

    enum Side {
        case front
        case back
    }

    // Where your picture goes when the card's flat and square to the screen. x and y are the
    // card's top left corner.
    static func hole(_ x:Float,_ y:Float,_ width:Float)->(x:Float,y:Float,w:Float,h:Float) {
        let k:Float=width/wide
        return (x+holeX*k,y+holeY*k,holeW*k,holeH*k)
    }

    // MARK: - Holding it

    struct Pose {
        var at:V2          // the middle of the card
        var width:Float    // how wide the whole card is, lying flat
        var turn:Float     // half turns: 0 is the picture, 1 is the pencil
        var lean:Float     // degrees, plus is clockwise
        var bend:Float     // -1 to 1. Plus bows the picture side towards you
        var lift:Float     // 0 is lying on something, 1 is up in a hand. Only moves the shadow

        // x and y are the top left corner, the same as everything else on the canvas.
        init(_ x:Float,_ y:Float,_ width:Float,turn:Float=0,lean:Float=0,bend:Float=0,lift:Float=0) {
            let half:Float=width*0.5
            let drop:Float=half*DoublePrint.tall/DoublePrint.wide
            at=V2(x+half,y+drop)
            self.width=width
            self.turn=turn
            self.lean=lean
            self.bend=bend
            self.lift=lift
        }

        var height:Float {width*DoublePrint.tall/DoublePrint.wide}
        var side:Side {
            let c:Float=cos(turn*Float.pi)
            return c>=0 ? .front:.back
        }

        // t goes 0 to 1 in about 0.55 s and turns the card over. Start from turn 0 for the
        // pencil, or from turn 1 to come round to the picture again.
        func flipped(_ t:Float)->Pose {
            let m:V4=DoublePrint.flip(t)
            var p=self
            p.turn=turn+m.x
            p.lean=lean+m.y
            p.bend=bend+m.z
            p.lift=lift+m.w*(1-lift)
            p.width=width*(1+0.06*m.w)
            p.at.y=at.y-0.02*width*m.w
            return p
        }

        // From one place to another, off the page and down again. Album to hand, hand to album.
        func toward(_ end:Pose,_ t:Float)->Pose {
            let u:Float=min(max(t,0),1)
            let s:Float=u*u*(3-2*u)
            let hop:Float=4*s*(1-s)
            var p=self
            p.at=at+(end.at-at)*s
            p.width=width+(end.width-width)*s
            p.turn=turn+(end.turn-turn)*s
            p.lean=lean+(end.lean-lean)*s
            p.bend=bend+(end.bend-bend)*s+0.35*hop
            let flat:Float=lift+(end.lift-lift)*s
            p.lift=min(1,flat+0.7*hop)
            return p
        }

        // Dead edge on, when there's only the side of the card to see.
        var edgeOn:Bool {
            return !Lens(self).seen
        }

        // The hole's four corners on the screen, clockwise from the top left. Nil if the back's
        // towards you, or if it's dead edge on.
        var corners:[V2]? {
            let lens=Lens(self)
            if side == .back || !lens.seen {return nil}
            let r:Float=DoublePrint.holeX+DoublePrint.holeW
            let b:Float=DoublePrint.holeY+DoublePrint.holeH
            return [lens.map(DoublePrint.holeX,DoublePrint.holeY),lens.map(r,DoublePrint.holeY),
                    lens.map(r,b),lens.map(DoublePrint.holeX,b)]
        }
    }

    // MARK: - Turning it over

    // The places a hand goes through. Pose the card at any of them, or let flipped(t) run
    // through the lot without stopping.
    struct Stop {
        let name:String
        let t:Float
        let move:V4    // turn, lean, bend, lift

        init(_ name:String,_ t:Float,_ turn:Float,_ lean:Float,_ bend:Float,_ lift:Float) {
            self.name=name
            self.t=t
            move=V4(turn,lean,bend,lift)
        }
    }
    static let stops:[Stop]=[
        Stop("flat", 0.00, 0.000, 0.0, 0.00,0.00),
        Stop("thumb",0.14,-0.030,-1.5, 0.30,0.35),   // under the edge, a hair the wrong way
        Stop("open", 0.36, 0.270,-3.0, 0.85,0.95),   // the shine goes across the picture
        Stop("edge", 0.50, 0.500,-1.0, 0.00,1.00),   // nothing to see but the side of it
        Stop("over", 0.64, 0.750, 2.0,-0.70,0.90),   // and now it goes across the pencil
        Stop("past", 0.86, 1.035, 1.0,-0.20,0.30),   // a bit too far
        Stop("back", 1.00, 1.000, 0.0, 0.00,0.00)
    ]
    static func flip(_ t:Float)->V4 {
        let u:Float=min(max(t,0),1)
        var i=0
        while i<stops.count-2 && u>stops[i+1].t {i+=1}
        let a:Stop=stops[i]
        let b:Stop=stops[i+1]
        let span:Float=b.t-a.t
        let s:Float=(u-a.t)/span
        let s2:Float=s*s
        let s3:Float=s2*s
        let keepA:Float=2*s3-3*s2+1
        let keepB:Float=3*s2-2*s3
        let pushA:Float=(s3-2*s2+s)*span
        let pushB:Float=(s3-s2)*span
        var m:V4=a.move*keepA
        m+=b.move*keepB
        m+=pace(i)*pushA
        m+=pace(i+1)*pushB
        return m
    }
    private static func pace(_ i:Int)->V4 {
        if i<=0 || i>=stops.count-1 {return V4(0,0,0,0)}
        let gap:Float=stops[i+1].t-stops[i-1].t
        let far:V4=stops[i+1].move-stops[i-1].move
        return far*(1/gap)
    }

    // MARK: - The lens

    // Card units to the screen. It turns about the card's upright middle, bows like stiff paper,
    // and the near edge comes out bigger. Flat and square, it only scales.
    struct Lens {
        static let far:Float=4200      // how far off your eye is, in card units
        static let thick:Float=4.5     // half the thickness of the card
        let at:V2
        let k:Float
        let turnC,turnS,leanC,leanS:Float
        let bow:Float
        let way:Float                  // 1 for the picture side, -1 for the back
        let seen:Bool                  // false when it's so edge on that you can't see either

        init(_ p:Pose) {
            let a:Float=p.turn*Float.pi
            let b:Float=p.lean*Float.pi/180
            let c:Float=cos(a)
            turnC=c
            turnS=sin(a)
            leanC=cos(b)
            leanS=sin(b)
            way=c>=0 ? 1:-1
            // The card has a thickness. So for a hair either side of dead edge on, your eye's
            // between the two faces and can't see either of them. This is how far past that it is.
            let spare:Float=abs(c)-Lens.thick/(Lens.far+Lens.thick)
            seen=spare>0
            // It straightens as it comes edge on, and it's flat by the time the side's gone, or
            // you'd see both of them at once.
            let square:Float=min(1,max(0,spare)*2.5)
            bow=min(max(p.bend,-1),1)*74*square
            k=p.width/DoublePrint.wide
            at=p.at
        }
        // Which upright edge is towards you, as a u for place. Nil if the card's too square on
        // to see the side of it.
        var near:Float? {
            if abs(turnS)<0.16 {return nil}
            let u:Float=turnS>0 ? -620:620
            return u
        }
        // u is across from the middle as you look at the picture side, z is towards you.
        func place(_ u:Float,_ y:Float,_ z:Float)->V2 {
            let px:Float=u*turnC+z*turnS
            let pz:Float=z*turnC-u*turnS
            let s:Float=k*Lens.far/(Lens.far-pz+Lens.thick)
            let sx:Float=px*s
            let sy:Float=(y-435)*s
            let ox:Float=sx*leanC-sy*leanS
            let oy:Float=sx*leanS+sy*leanC
            return V2(at.x+ox,at.y+oy)
        }
        // x and y as you'd read them on whichever side is showing.
        func map(_ x:Float,_ y:Float)->V2 {
            let u:Float=(x-620)*way
            let q:Float=u/620
            let z:Float=bow*(1-q*q)+Lens.thick*way
            return place(u,y,z)
        }
        func map(_ p:V2)->V2 {return map(p.x,p.y)}
    }

    // MARK: - Ink

    struct Dab {
        var p:V2
        var tint:V4
    }

    // A pile of triangles in card units. Every corner has its own tint, which is what makes
    // the soft edges.
    struct Plate {
        var ink:[Dab]=[]
        var triangles:Int {ink.count/3}

        mutating func tri(_ a:V2,_ b:V2,_ c:V2,_ ta:V4,_ tb:V4,_ tc:V4) {
            ink.append(Dab(p:a,tint:ta))
            ink.append(Dab(p:b,tint:tb))
            ink.append(Dab(p:c,tint:tc))
        }
        mutating func tri(_ a:V2,_ b:V2,_ c:V2,_ t:V4) {
            tri(a,b,c,t,t,t)
        }
        // Go round the edge: a, b, c, d.
        mutating func quad(_ a:V2,_ b:V2,_ c:V2,_ d:V2,_ ta:V4,_ tb:V4,_ tc:V4,_ td:V4) {
            tri(a,b,c,ta,tb,tc)
            tri(a,c,d,ta,tc,td)
        }
        mutating func quad(_ a:V2,_ b:V2,_ c:V2,_ d:V2,_ t:V4) {
            tri(a,b,c,t,t,t)
            tri(a,c,d,t,t,t)
        }
        // A level box, in columns so it can bow with the card. Tints are its four corners,
        // clockwise from the top left.
        mutating func slab(_ x0:Float,_ y0:Float,_ x1:Float,_ y1:Float,_ columns:Int,
                           _ tl:V4,_ tr:V4,_ br:V4,_ bl:V4) {
            let run:Float=x1-x0
            for i in 0..<columns {
                let u:Float=Float(i)/Float(columns)
                let w:Float=Float(i+1)/Float(columns)
                let a:Float=x0+run*u
                let b:Float=x0+run*w
                let ta:V4=tl+(tr-tl)*u
                let tb:V4=tl+(tr-tl)*w
                let tc:V4=bl+(br-bl)*w
                let td:V4=bl+(br-bl)*u
                quad(V2(a,y0),V2(b,y0),V2(b,y1),V2(a,y1),ta,tb,tc,td)
            }
        }
        mutating func line(_ a:V2,_ b:V2,_ half:Float,_ ta:V4,_ tb:V4) {
            let m:V2=DoublePrint.across(b-a)*half
            quad(a+m,b+m,b-m,a-m,ta,tb,tb,ta)
        }
        // A line through any number of points, with a half width and a tint at each.
        mutating func ribbon(_ path:[V2],_ half:[Float],_ tints:[V4]) {
            let n=path.count
            if n<2 {return}
            var left:[V2]=[]
            var right:[V2]=[]
            left.reserveCapacity(n)
            right.reserveCapacity(n)
            for i in 0..<n {
                let d:V2=path[min(i+1,n-1)]-path[max(i-1,0)]
                let m:V2=DoublePrint.across(d)*half[i]
                left.append(path[i]+m)
                right.append(path[i]-m)
            }
            for i in 1..<n {
                quad(left[i-1],left[i],right[i],right[i-1],tints[i-1],tints[i],tints[i],tints[i-1])
            }
        }
        // Between two loops with the same number of points.
        mutating func band(_ outer:[V2],_ inner:[V2],_ a:[V4],_ b:[V4]) {
            let n=outer.count
            for i in 0..<n {
                let j=(i+1)%n
                quad(outer[i],outer[j],inner[j],inner[i],a[i],a[j],b[j],b[i])
            }
        }
        // A round spot, one tint in the middle and another at the rim.
        mutating func blot(_ o:V2,_ rx:Float,_ ry:Float,_ lean:Float,_ sides:Int,_ mid:V4,_ rim:V4) {
            let c:Float=cos(lean)
            let s:Float=sin(lean)
            var last=V2(o.x+rx*c,o.y+rx*s)
            for i in 1...sides {
                let a:Float=Float(i)*2*Float.pi/Float(sides)
                let ex:Float=rx*cos(a)
                let ey:Float=ry*sin(a)
                let next=V2(o.x+ex*c-ey*s,o.y+ex*s+ey*c)
                tri(o,last,next,mid,rim,rim)
                last=next
            }
        }
        // One triangle, any way up.
        mutating func speck(_ o:V2,_ r:Float,_ turn:Float,_ t:V4) {
            let a:V2=V2(cos(turn),sin(turn))*r
            let b:V2=V2(-a.y,a.x)
            let p:V2=o+a
            let q:V2=o+b*0.7-a*0.4
            let s:V2=o-b*0.7-a*0.6
            tri(p,q,s,t)
        }
    }

    static func tint(_ c:Int,_ alpha:Float)->V4 {
        let r:Float=Float((c>>16)&255)/255
        let g:Float=Float((c>>8)&255)/255
        let b:Float=Float(c&255)/255
        return V4(r,g,b,alpha)
    }
    static func toned(_ c:V4,_ s:Float)->V4 {
        return V4(c.x*s,c.y*s,c.z*s,c.w)
    }
    static func thin(_ c:V4,_ alpha:Float)->V4 {
        return V4(c.x,c.y,c.z,alpha)
    }
    static func across(_ d:V2)->V2 {
        let long:Float=(d.x*d.x+d.y*d.y).squareRoot()
        if long<0.0001 {return V2(0,0)}
        return V2(-d.y/long,d.x/long)
    }

    // MARK: - Paper

    // The same marks every time. Nothing here is really random.
    struct Dice {
        private var n:UInt32
        init(_ seed:UInt32){n=(seed &* 2654435761) | 1}
        mutating func roll()->Float {
            n^=n<<13
            n^=n>>17
            n^=n<<5
            return Float(n>>8)/16777216
        }
        mutating func from(_ a:Float,_ b:Float)->Float {
            let r:Float=roll()
            return a+(b-a)*r
        }
    }
    private static func grit(_ x:Int,_ y:Int)->Float {
        var h:UInt32=UInt32(truncatingIfNeeded:x) &* 374761393
        h=h &+ (UInt32(truncatingIfNeeded:y) &* 668265263)
        h=(h ^ (h>>13)) &* 1274126177
        h=h ^ (h>>16)
        return Float(h & 65535)/65535
    }
    // How rough the card is at a point, 0 to 1, in bumps about this big.
    static func tooth(_ p:V2,_ size:Float)->Float {
        let x:Float=p.x/size
        let y:Float=p.y/size
        let fx:Float=x.rounded(.down)
        let fy:Float=y.rounded(.down)
        let i=Int(fx)
        let j=Int(fy)
        let u:Float=x-fx
        let v:Float=y-fy
        let a:Float=grit(i,j)
        let b:Float=grit(i+1,j)
        let c:Float=grit(i,j+1)
        let d:Float=grit(i+1,j+1)
        let top:Float=a+(b-a)*u
        let low:Float=c+(d-c)*u
        return top+(low-top)*v
    }

    // Round the card, clockwise from the top left. The long sides have extra points, for the bow.
    static func outline(_ inset:Float)->[V2] {
        let r:Float=max(corner-inset,2)
        let x0:Float=inset+r
        let y0:Float=inset+r
        let x1:Float=wide-inset-r
        let y1:Float=tall-inset-r
        let mids:[V2]=[V2(x0,y0),V2(x1,y0),V2(x1,y1),V2(x0,y1)]
        var ring:[V2]=[]
        ring.reserveCapacity(34)
        for q in 0..<4 {
            let from:Float=Float.pi*(1+Float(q)*0.5)
            for j in 0...4 {
                let a:Float=from+Float(j)*Float.pi/8
                ring.append(mids[q]+V2(cos(a),sin(a))*r)
            }
            if q==0 || q==2 {
                let y:Float=q==0 ? inset:tall-inset
                let start:Float=q==0 ? x0:x1
                let run:Float=q==0 ? x1-x0:x0-x1
                for j in 1...7 {ring.append(V2(start+run*Float(j)/8,y))}
            }
        }
        return ring
    }
}
