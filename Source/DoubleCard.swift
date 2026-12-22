import Foundation
import simd

// The print, both sides. The light's always over your left shoulder, so anything pressed in is
// dark along the top left and anything raised is the other way about.
//
// The back's drawn the way you'd read it, so whatever's on the left of the front is on the right
// here. A corner that's bent on one side is bent on the other.

extension DoublePrint {
    // The card is what you see while it's moving. The grain and the dust are for when it stops.
    // Over and dust go on top of your picture.
    struct Face {
        var card=Plate()
        var grain=Plate()
        var words=Writing()
        var over=Plate()
        var dust=Plate()
    }
    struct Kind:Hashable {
        let card:Card
        let side:Side
        let wear:Wear
    }
    // Cut once and kept. Only ever used from the thread that draws.
    final class Drawer:@unchecked Sendable {
        private var faces:[Kind:Face]=[:]
        func face(_ kind:Kind)->Face {
            if let f=faces[kind] {return f}
            let f=kind.side == .front ? DoublePrint.front(kind):DoublePrint.back(kind)
            faces[kind]=f
            return f
        }
    }
    static let drawer=Drawer()

    // MARK: - Card

    static func paper(_ side:Side,_ x:Float,_ y:Float)->V4 {
        let u:Float=x/wide
        let v:Float=y/tall
        let p=V2(x,y)
        if side == .front {
            let patch:Float=0.018*(tooth(p,170)-0.5)
            return toned(tint(0xf5f0e4,1),1-0.030*u-0.055*v+patch)
        }
        let patch:Float=0.055*(tooth(p,130)-0.5)
        return toned(tint(0xdfd2b6,1),1-0.040*u-0.060*v+patch)
    }
    // How far in the edge is at this column, for the rounded corners.
    private static func nip(_ x:Float)->Float {
        let d:Float=min(x,wide-x)
        if d>=corner {return 0}
        let g:Float=corner-d
        let up:Float=max(0,corner*corner-g*g)
        return corner-up.squareRoot()
    }
    private static func board(_ plate:inout Plate,_ side:Side) {
        var xs:[Float]=[0,2,6,13,24]
        if side == .front {
            xs.append(contentsOf:[68,110,150,190])
            for i in 1...10 {xs.append(holeX+Float(i)*100)}
        } else {
            for i in 1...11 {xs.append(24+Float(i)*99.3)}
        }
        xs.append(contentsOf:[1216,1227,1234,1238,1240])
        for i in 1..<xs.count {
            let a:Float=xs[i-1]
            let b:Float=xs[i]
            if side == .front && a>=holeX && b<=holeX+holeW {
                piece(&plate,side,V2(a,0),V2(b,0),V2(b,holeY),V2(a,holeY))
                let low:Float=holeY+holeH
                piece(&plate,side,V2(a,low),V2(b,low),V2(b,tall),V2(a,tall))
                continue
            }
            let na:Float=nip(a)
            let nb:Float=nip(b)
            let ha:Float=tall-2*na
            let hb:Float=tall-2*nb
            for r in 0..<3 {
                let u:Float=Float(r)/3
                let w:Float=Float(r+1)/3
                piece(&plate,side,V2(a,na+ha*u),V2(b,nb+hb*u),V2(b,nb+hb*w),V2(a,na+ha*w))
            }
        }
    }
    private static func piece(_ plate:inout Plate,_ side:Side,_ a:V2,_ b:V2,_ c:V2,_ d:V2) {
        plate.quad(a,b,c,d,paper(side,a.x,a.y),paper(side,b.x,b.y),paper(side,c.x,c.y),paper(side,d.x,d.y))
    }
    private static let dark=tint(0x5f4f36,1)
    private static let light=tint(0xffffff,1)

    // A bit of roundness to the edge, and a hair of softness outside it.
    private static func rim(_ plate:inout Plate,_ side:Side) {
        let edge=outline(0)
        let inner=outline(12)
        let outer=outline(-1.5)
        var a:[V4]=[]
        var b:[V4]=[]
        var c:[V4]=[]
        var d:[V4]=[]
        for i in 0..<edge.count {
            let n:V2=edge[i]-inner[i]
            let long:Float=max((n.x*n.x+n.y*n.y).squareRoot(),0.001)
            let lit:Float=(0-n.x*0.6-n.y*0.8)/long
            let t:V4=lit>0 ? thin(light,0.60*lit):thin(dark,-0.34*lit)
            a.append(t)
            b.append(thin(t,0))
            let s:V4=paper(side,edge[i].x,edge[i].y)
            c.append(thin(s,0))
            d.append(s)
        }
        plate.band(outer,edge,c,d)
        plate.band(edge,inner,a,b)
    }

    // Pips are pressed in from the front, so they stand up on the back.
    private static func pip(_ plate:inout Plate,_ o:V2,_ r:Float,_ pressed:Bool,_ deep:Float) {
        let n=14
        let up:Float=pressed ? 1:-1
        var near:[V2]=[]
        var far:[V2]=[]
        var wall:[V4]=[]
        var lip:[V4]=[]
        var none:[V4]=[]
        for i in 0..<n {
            let a:Float=Float(i)*2*Float.pi/Float(n)
            let d=V2(cos(a),sin(a))
            let shade:Float=(0-d.x*0.6-d.y*0.8)*up
            near.append(o+d*r)
            far.append(o+d*(r+5))
            wall.append(shade>0 ? thin(dark,0.66*shade*deep):thin(light,-0.90*shade*deep))
            let l:V4=shade>0 ? thin(light,0.50*shade*deep):thin(dark,-0.30*shade*deep)
            lip.append(l)
            none.append(thin(l,0))
        }
        let mid:V4=thin(dark,0.13*deep)
        for i in 0..<n {
            let j=(i+1)%n
            plate.tri(o,near[i],near[j],mid,wall[i],wall[j])
        }
        plate.band(far,near,none,lip)
    }
    private static func pips(_ plate:inout Plate,_ card:Card,_ x:Float,_ pressed:Bool,_ deep:Float) {
        if card.pips==1 {
            pip(&plate,V2(x,236),21,pressed,deep)
        } else {
            pip(&plate,V2(x,196),21,pressed,deep)
            pip(&plate,V2(x,276),21,pressed,deep)
        }
    }
    // Somewhere to put your thumb, for people who mind them.
    private static func ribs(_ plate:inout Plate,_ x:Float,_ tilt:Float,_ up:Float,_ deep:Float) {
        for i in 0..<12 {
            let v:Float=(Float(i)+0.5)/6-1
            let y:Float=636+v*96
            let w:Float=56*(1-v*v).squareRoot()
            let a=V2(x-w,y+w*tilt)
            let b=V2(x+w,y-w*tilt)
            let drop=V2(0,4.2*up)
            sliver(&plate,a,b,2.7,thin(dark,0.36*deep))
            sliver(&plate,a+drop,b+drop,2.2,thin(light,0.85*deep))
        }
    }
    private static func sliver(_ plate:inout Plate,_ a:V2,_ b:V2,_ half:Float,_ t:V4) {
        let m:V2=(a+b)*0.5
        let up:V2=across(b-a)*half
        plate.tri(a,m-up,b,t)
        plate.tri(a,b,m+up,t)
    }

    // MARK: - The front

    static func front(_ kind:Kind)->Face {
        var f=Face()
        board(&f.card,.front)
        rim(&f.card,.front)
        mould(&f.card)
        pips(&f.card,kind.card,95,true,1)
        ribs(&f.card,95,0.16,1,0.9)

        var dice=Dice(kind.card == .theirs ? 11:12)
        flecks(&f.grain,.front,150,&dice)
        lip(&f.over)
        scratches(&f.dust,&dice)
        frontWear(&f,kind.wear)
        return f
    }
    // The card dips a little on its way into the hole.
    private static func mould(_ plate:inout Plate) {
        let x0:Float=holeX
        let y0:Float=holeY
        let x1:Float=holeX+holeW
        let y1:Float=holeY+holeH
        let d:V4=thin(dark,0.20)
        let n:V4=thin(dark,0)
        let w:V4=thin(light,0.75)
        let z:V4=thin(light,0)
        plate.slab(x0-8,y0-8,x1+8,y0,8,n,n,d,d)
        plate.slab(x0-8,y0,x0,y1,1,n,d,d,n)
        plate.slab(x1,y0,x1+8,y1,1,w,z,z,w)
        plate.slab(x0-8,y1,x1+8,y1+8,8,w,w,z,z)
    }
    // The hole's cut through real card, so the top and left throw a shadow on the picture and
    // the bottom and right catch the light. This is what stops it looking stuck on.
    private static func lip(_ plate:inout Plate) {
        let x0:Float=holeX
        let y0:Float=holeY
        let x1:Float=holeX+holeW
        let y1:Float=holeY+holeH
        let d:V4=tint(0x120d08,0.46)
        let m:V4=tint(0x120d08,0.13)
        let n:V4=tint(0x120d08,0)
        plate.slab(x0,y0,x1,y0+7,8,d,d,m,m)
        plate.slab(x0,y0+7,x1,y0+24,8,m,m,n,n)
        plate.slab(x0,y0,x0+6,y1,1,d,m,m,d)
        plate.slab(x0+6,y0,x0+20,y1,1,m,n,n,m)
        let a:V4=tint(0xfffaf0,0.50)
        let b:V4=tint(0xfffaf0,0.95)
        plate.slab(x0,y1-4.5,x1,y1,8,a,a,b,b)
        plate.slab(x1-4,y0,x1,y1,1,a,b,b,a)
        // The corners aren't quite square.
        let r:Float=10
        let spots:[V4]=[V4(x0,y0,1,1),V4(x1,y0,-1,1),V4(x1,y1,-1,-1),V4(x0,y1,1,-1)]
        for s in spots {
            let c=V2(s.x,s.y)
            let mid=V2(s.x+s.z*r,s.y+s.w*r)
            let t:V4=paper(.front,s.x,s.y)
            var last=V2(s.x,s.y+s.w*r)
            for j in 1...3 {
                let q:Float=Float(j)*Float.pi/6
                let next=V2(mid.x-s.z*r*cos(q),mid.y-s.w*r*sin(q))
                plate.tri(c,last,next,t)
                last=next
            }
        }
    }
    private static func inHole(_ p:V2,_ margin:Float)->Bool {
        if p.x<holeX-margin || p.x>holeX+holeW+margin {return false}
        return p.y>holeY-margin && p.y<holeY+holeH+margin
    }
    private static func flecks(_ plate:inout Plate,_ side:Side,_ count:Int,_ dice:inout Dice) {
        var left=count
        var goes=0
        while left>0 && goes<count*8 {
            goes+=1
            let p=V2(dice.from(12,wide-12),dice.from(12,tall-12))
            let r:Float=dice.from(1.2,3.4)
            let spin:Float=dice.from(0,6.28)
            let pick:Float=dice.roll()
            if side == .front && inHole(p,6) {continue}
            left-=1
            if side == .front {
                plate.speck(p,r,spin,pick<0.55 ? tint(0x8c7b5c,0.20):tint(0xffffff,0.70))
            } else if pick<0.50 {
                plate.speck(p,r,spin,tint(0x6e5738,0.30))
            } else if pick<0.90 {
                plate.speck(p,r,spin,tint(0xfbf3e0,0.55))
            } else {
                plate.speck(p,r*1.1,spin,tint(0x3f5f73,0.38))
            }
        }
    }
    // Hairlines and dust. You only notice them when the light's on them.
    private static func scratches(_ plate:inout Plate,_ dice:inout Dice) {
        for _ in 0..<7 {
            let a=V2(dice.from(230,1100),dice.from(100,740))
            let angle:Float=dice.from(-0.7,0.5)
            let long:Float=dice.from(50,190)
            let sag:Float=dice.from(-7,7)
            let d=V2(cos(angle),sin(angle))
            let up=across(d)
            var path:[V2]=[]
            var tints:[V4]=[]
            for i in 0...4 {
                let u:Float=Float(i)/4
                let hump:Float=4*u*(1-u)
                let p:V2=a+d*(long*u)+up*(sag*hump)
                let x:Float=min(max(p.x,holeX+8),holeX+holeW-8)
                let y:Float=min(max(p.y,holeY+8),holeY+holeH-8)
                path.append(V2(x,y))
                tints.append(tint(0xffffff,0.20*hump))
            }
            plate.ribbon(path,[Float](repeating:0.9,count:5),tints)
        }
        for _ in 0..<26 {
            let p=V2(dice.from(holeX+10,holeX+holeW-10),dice.from(holeY+10,holeY+holeH-10))
            let r:Float=dice.from(1.0,2.3)
            let spin:Float=dice.from(0,6.28)
            plate.speck(p,r,spin,tint(0xffffff,dice.from(0.12,0.34)))
        }
    }

    // MARK: - The back

    static func back(_ kind:Kind)->Face {
        var f=Face()
        board(&f.card,.back)
        rim(&f.card,.back)
        pouch(&f.card)
        pips(&f.card,kind.card,1145,false,0.85)
        ribs(&f.card,1145,-0.16,-1,0.55)
        if schoolForm {
            form(&f.card)
            maker(&f.card)
        }
        var dice=Dice(kind.card == .theirs ? 21:22)
        clouds(&f.grain,&dice)
        flecks(&f.grain,.back,230,&dice)
        fibres(&f.grain,84,&dice)
        backWear(&f,kind.wear)

        var seed:UInt32=kind.card == .theirs ? 31:41
        for l in lines(kind.card) {
            let strokes=lay(l.text,loveday,l.at,l.cap,l.climb,-0.02,seed)
            pencil(&f.words,strokes,l.half,0.98,graphite,seed+7)
            smudge(&f.grain,l)
            seed+=13
        }
        return f
    }
    // You can feel where the picture is from behind.
    private static func pouch(_ plate:inout Plate) {
        let x0:Float=wide-holeX-holeW
        let x1:Float=wide-holeX
        let y0:Float=holeY
        let y1:Float=holeY+holeH
        let d:V4=thin(dark,0.17)
        let n:V4=thin(dark,0)
        let w:V4=thin(light,0.34)
        let z:V4=thin(light,0)
        plate.slab(x0,y0,x1,y0+5,6,w,w,z,z)
        plate.slab(x0,y0,x0+5,y1,1,w,z,z,w)
        plate.slab(x1,y0,x1+9,y1,1,d,n,n,d)
        plate.slab(x0,y1,x1+9,y1+9,6,d,d,n,n)
    }
    // Under the pencil. Violet ink, a school stamp, and not put on straight.
    private static func form(_ plate:inout Plate) {
        let ink:V4=tint(0x57478f,0.62)
        let rows:[(String,Float)]=[("NAME",292),("CLASS",460),("TO PAY",632)]
        var seed:UInt32=61
        for row in rows {
            let y:Float=row.1
            stamped(&plate,row.0,V2(74,y+3),27,-0.4,ink,seed)
            seed+=3
            var path:[V2]=[]
            var tints:[V4]=[]
            for i in 0...14 {
                let x:Float=204+Float(i)*60
                let p=V2(x,y+6-(x-74)*0.006)
                path.append(p)
                let worn:Float=0.30+0.75*tooth(p,47)
                tints.append(thin(ink,ink.w*worn))
            }
            plate.ribbon(path,[Float](repeating:1.7,count:15),tints)
        }
    }
    // Whoever made the card. She had it out in the rain, even if it was only her rain.
    private static func maker(_ plate:inout Plate) {
        let ink:V4=tint(0x6d6351,0.50)
        let o=V2(96,790)
        var last=V2(o.x-11,o.y)
        for j in 1...6 {
            let a:Float=Float.pi*(1+Float(j)/6)
            let next=V2(o.x+11*cos(a),o.y+11*sin(a))
            plate.tri(o,last,next,ink)
            last=next
        }
        for j in 0..<5 {
            let a:Float=Float.pi*(1.1+Float(j)*0.2)
            let d=V2(cos(a),sin(a))
            plate.line(o+d*15,o+d*22,1.3,ink,ink)
        }
        plate.line(V2(o.x-23,o.y+3),V2(o.x+23,o.y+3),1.2,ink,ink)
        stamped(&plate,"KEEP DRY",V2(132,794),17,0,ink,71)
    }
    private static func clouds(_ plate:inout Plate,_ dice:inout Dice) {
        for i in 0..<12 {
            let o=V2(dice.from(170,wide-170),dice.from(130,tall-130))
            let rx:Float=dice.from(70,150)
            let ry:Float=dice.from(50,118)
            let t:V4=i%2==0 ? tint(0x8a7248,0.10):tint(0xfff8e8,0.20)
            plate.blot(o,rx,ry,0,9,t,thin(t,0))
        }
    }
    // Cheap card's mostly hair.
    static func fibres(_ plate:inout Plate,_ count:Int,_ dice:inout Dice) {
        for i in 0..<count {
            let a=V2(dice.from(30,wide-60),dice.from(26,tall-26))
            let angle:Float=dice.from(-1.5,1.5)
            let long:Float=dice.from(14,40)
            let curl:Float=dice.from(-0.35,0.35)*long
            let d=V2(cos(angle),sin(angle))
            let up=across(d)
            let m:V2=a+d*(long*0.5)+up*curl
            let b:V2=a+d*long
            if b.x<12 || b.x>wide-12 || b.y<12 || b.y>tall-12 {continue}
            if m.y<12 || m.y>tall-12 {continue}
            let t:V4=i%3==0 ? tint(0xfff9ea,0.62):tint(0x7d6642,0.34)
            plate.ribbon([a,m,b],[0.5,1.1,0.4],[t,t,t])
        }
    }
    // The side of her hand, following the pencil along.
    private static func smudge(_ plate:inout Plate,_ l:Line) {
        let w:Float=measure(l.text,loveday,l.cap)
        let t:V4=thin(graphite.mark,0.085)
        for i in 0..<3 {
            let u:Float=0.30+0.27*Float(i)
            let o=V2(l.at.x+w*u,l.at.y+14+Float(i)*3)
            plate.blot(o,w*0.17,15,-0.03,10,t,thin(t,0))
        }
    }

    // MARK: - Wear

    private static func frontWear(_ f:inout Face,_ wear:Wear) {
        var dice=Dice(91)
        switch wear {
        case .fresh:
            break
        case .kept:
            chips(&f.over,.front,1,&dice)
            crease(&f.over,V2(1124,1),V2(1239,98))
            let grease:V4=tint(0xffffff,0.055)
            f.over.blot(V2(1040,628),70,92,-0.3,12,grease,thin(grease,0))
            thumb(&f.dust,V2(1040,628),92,-0.3,tint(0xffffff,0.42),&dice)
        case .wiper:
            chips(&f.over,.front,0.6,&dice)
            squeak(&f.over)
            for i in 0..<15 {
                let r:Float=dice.from(9,34)
                let p=V2(dice.from(r+10,wide-r-10),dice.from(r+10,tall-r-10))
                let on=inHole(p,0)
                drop(&f.dust,p,r,i%5==0 ? 0.5:1,on ? tint(0xf0ede0,0.38):tint(0x857c68,0.40),&dice)
            }
        case .posted:
            chips(&f.over,.front,0.8,&dice)
            dogEar(&f.over,false)
            frank(&f.dust,V2(985,176),false)
        case .desk:
            chips(&f.over,.front,0.5,&dice)
            clip(&f.over,[V2(118,3),V2(118,60),V2(118,120),V2(124,143),V2(140,152),V2(156,143),
                          V2(162,120),V2(162,70),V2(162,34)])
        }
    }
    private static func backWear(_ f:inout Face,_ wear:Wear) {
        var dice=Dice(92)
        switch wear {
        case .fresh:
            break
        case .kept:
            chips(&f.card,.back,1,&dice)
            crease(&f.card,V2(1,98),V2(116,1))
            crease(&f.grain,V2(700,868),V2(1238,690))
        case .wiper:
            chips(&f.card,.back,0.6,&dice)
            tide(&f.card,V2(330,716),V2(250,112),tint(0x7a5f36,0.36))
            tide(&f.grain,V2(886,120),V2(92,58),tint(0x7a5f36,0.24))
            for _ in 0..<7 {
                let r:Float=dice.from(10,26)
                let p=V2(dice.from(r+10,wide-r-10),dice.from(r+10,tall-r-10))
                drop(&f.grain,p,r,1,tint(0x7a5f36,0.30),&dice)
            }
        case .posted:
            chips(&f.card,.back,0.8,&dice)
            dogEar(&f.card,true)
            frank(&f.grain,V2(255,176),true)
        case .desk:
            chips(&f.card,.back,0.5,&dice)
            mug(&f.card,V2(704,652),204)
            clip(&f.card,[V2(1122,3),V2(1122,60),V2(1118,84),V2(1104,94),V2(1088,84),V2(1084,60),V2(1084,22)])
        }
    }
    // Nicks out of the edge, down to whatever the card's made of.
    private static func chips(_ plate:inout Plate,_ side:Side,_ deep:Float,_ dice:inout Dice) {
        let edge=outline(0)
        let core:V4=side == .front ? tint(0xb3a07c,0.80):tint(0xf6eddb,0.85)
        for i in 0..<edge.count {
            let a:V2=edge[i]
            let b:V2=edge[(i+1)%edge.count]
            let run:V2=b-a
            let long:Float=(run.x*run.x+run.y*run.y).squareRoot()
            let bent=long<14
            let u:Float=dice.from(0.2,0.8)
            let size:Float=dice.from(5,14)
            let bite:Float=dice.from(3,9)*deep
            let keep:Float=dice.roll()
            if long<0.01 || (!bent && keep>0.55) {continue}
            let along:V2=run*(1/long)
            let w:Float=bent ? long*0.62:size
            let m:V2=a+run*(bent ? 0.5:u)
            let into:Float=bent ? bite*1.15:bite*0.6
            let p:V2=m-along*w
            let q:V2=m+along*w
            let r:V2=m+across(run)*into
            plate.tri(p,q,r,core)
        }
    }
    private static func crease(_ plate:inout Plate,_ a:V2,_ b:V2) {
        let up:V2=across(b-a)
        var path:[V2]=[]
        var lit:[V2]=[]
        for i in 0...6 {
            let u:Float=Float(i)/6
            let p:V2=a+(b-a)*u
            let jog:Float=(tooth(p*3,37)-0.5)*5
            let keep:Float=(i==0 || i==6) ? 0:1
            let q:V2=p+up*(jog*keep)
            path.append(q)
            lit.append(q+up*2.1)
        }
        let half=[Float](repeating:1.2,count:7)
        plate.ribbon(path,half,[V4](repeating:thin(dark,0.44),count:7))
        plate.ribbon(lit,half,[V4](repeating:thin(light,0.62),count:7))
    }
    // A thumb. Loops inside loops, patchy, and lower as they get smaller.
    private static func thumb(_ plate:inout Plate,_ o:V2,_ size:Float,_ lean:Float,_ t:V4,_ dice:inout Dice) {
        let c:Float=cos(lean)
        let s:Float=sin(lean)
        for k in 0..<9 {
            let f:Float=(Float(k)+0.7)/9
            let n=7+k
            let start:Float=dice.from(0,6.28)
            let sweep:Float=dice.from(4.4,6.1)
            let low:Float=(1-f)*0.20
            var path:[V2]=[]
            var tints:[V4]=[]
            for i in 0...n {
                let a:Float=start+sweep*Float(i)/Float(n)
                let ca:Float=cos(a)
                let sa:Float=sin(a)
                let wander:Float=tooth(V2(ca*40+Float(k)*9+90,sa*40+90),13)-0.5
                let r:Float=f*(1+0.10*wander)
                let x:Float=ca*r*0.74
                let y:Float=sa*r+low*0.8-0.08
                let p:V2=o+V2(x*c-y*s,x*s+y*c)*size
                path.append(p)
                let ends:Float=(i==0 || i==n) ? 0:1
                tints.append(thin(t,t.w*ends*(0.18+0.95*tooth(p,25))))
            }
            plate.ribbon(path,[Float](repeating:size*0.025,count:n+1),tints)
        }
    }
    // Dried rain. Hard round the outside and nothing in the middle.
    static func drop(_ plate:inout Plate,_ o:V2,_ r:Float,_ much:Float,_ t:V4,_ dice:inout Dice) {
        var rim:[V2]=[]
        var inner:[V2]=[]
        var a:[V4]=[]
        var b:[V4]=[]
        for i in 0..<10 {
            let q:Float=Float(i)*Float.pi/5
            let w:Float=r*dice.from(0.90,1.08)
            let d=V2(cos(q),sin(q))
            rim.append(o+d*w)
            inner.append(o+d*(w*0.68))
            a.append(thin(t,t.w*much*dice.from(0.6,1.1)))
            b.append(thin(t,0))
        }
        plate.band(rim,inner,a,b)
    }
    // Where the wiper sat.
    private static func squeak(_ plate:inout Plate) {
        var path:[V2]=[]
        for i in 0...12 {
            let u:Float=Float(i)/12
            let bowed:Float=4*u*(1-u)
            path.append(V2(70+1100*u,790-640*u-46*bowed))
        }
        let rubber:V4=tint(0x2a2a2c,0.17)
        let gone:V4=thin(rubber,0)
        for i in 1..<path.count {
            let a:V2=path[i-1]
            let b:V2=path[i]
            let up:V2=across(b-a)*15
            plate.quad(a-up,b-up,b,a,gone,gone,rubber,rubber)
            plate.quad(a,b,b+up,a+up,rubber,rubber,gone,gone)
        }
        var shine:[V2]=[]
        for p in path {shine.append(p+V2(-9,-13))}
        plate.ribbon(shine,[Float](repeating:1.1,count:13),[V4](repeating:tint(0xffffff,0.30),count:13))
    }
    // It went in the envelope flat. Bottom right from the front, bottom left from the back.
    private static func dogEar(_ plate:inout Plate,_ back:Bool) {
        let edge=outline(0)
        var ring:[V2]=[V2(1239,742)]
        for i in 17...21 {ring.append(edge[i])}
        ring.append(V2(1120,869))
        if back {ring=ring.map{V2(wide-$0.x,$0.y)}}
        let last=ring.count-1
        let near:V4=back ? thin(dark,0.30):thin(light,0.55)
        let tip:V4=back ? thin(light,0.30):thin(dark,0.34)
        for i in 1..<last {
            // The light's along the fold. The tip's bent out of it.
            let end:V4=i+1==last ? near:tip
            plate.tri(ring[0],ring[i],ring[i+1],near,tip,end)
        }
        crease(&plate,ring[last],ring[0])
    }
    // The postmark's come through the envelope. You can only see it in the shine.
    private static func frank(_ plate:inout Plate,_ o:V2,_ back:Bool) {
        let rows:[Float]=[88,70]
        let t:V4=back ? thin(dark,0.24):tint(0xffffff,0.26)
        for r in rows {
            var path:[V2]=[]
            var tints:[V4]=[]
            for i in 0...20 {
                let a:Float=0.5+Float(i)*0.27
                let p=V2(o.x+r*cos(a),o.y+r*sin(a))
                path.append(p)
                tints.append(thin(t,t.w*(0.15+1.1*tooth(p,31))))
            }
            plate.ribbon(path,[Float](repeating:1.6,count:21),tints)
        }
    }
    private static func clip(_ plate:inout Plate,_ path:[V2]) {
        let fine=walk(path,12)
        var tints:[V4]=[]
        var under:[V2]=[]
        for p in fine {
            tints.append(tint(0x8a4418,0.22+0.44*tooth(p,19)))
            under.append(p+V2(1.8,2.0))
        }
        let n=fine.count
        plate.ribbon(under,[Float](repeating:1.5,count:n),[V4](repeating:thin(light,0.60),count:n))
        plate.ribbon(fine,[Float](repeating:2.0,count:n),tints)
    }
    static func tide(_ plate:inout Plate,_ o:V2,_ r:V2,_ t:V4) {
        let n=26
        var rim:[V2]=[]
        var inner:[V2]=[]
        var a:[V4]=[]
        var b:[V4]=[]
        for i in 0..<n {
            let q:Float=Float(i)*2*Float.pi/Float(n)
            let d=V2(cos(q)*r.x,sin(q)*r.y)
            let w:Float=0.86+0.24*tooth(V2(d.x+400,d.y+400),64)
            let p:V2=o+d*w
            rim.append(V2(min(max(p.x,3),wide-3),min(max(p.y,3),tall-3)))
            inner.append(o+d*(w*0.86))
            a.append(thin(t,t.w*(0.35+0.8*tooth(p,53))))
            b.append(thin(t,t.w*0.16))
        }
        plate.band(rim,inner,a,b)
        for i in 0..<n {
            let j=(i+1)%n
            plate.tri(o,inner[i],inner[j],thin(t,t.w*0.05),b[i],b[j])
        }
    }
    // Nel's tea. She put it down on £640 and didn't notice.
    private static func mug(_ plate:inout Plate,_ o:V2,_ r:Float) {
        let tea:V4=tint(0x7d4a1d,0.52)
        for ring in 0..<2 {
            let rr:Float=ring==0 ? r:r-13
            let strong:Float=ring==0 ? 1:0.42
            let n=46
            for i in 0..<n {
                let a:Float=Float(i)*2*Float.pi/Float(n)
                let b:Float=Float(i+1)*2*Float.pi/Float(n)
                let p=V2(o.x+rr*cos(a),o.y+rr*sin(a))
                let q=V2(o.x+rr*cos(b),o.y+rr*sin(b))
                if p.y>tall-9 || q.y>tall-9 || p.x>wide-9 || q.x>wide-9 {continue}
                let ta:Float=strong*(0.10+0.95*tooth(p,72))
                let tb:Float=strong*(0.10+0.95*tooth(q,72))
                let half:Float=ring==0 ? 5.2:2.4
                plate.line(p,q,half,thin(tea,tea.w*ta),thin(tea,tea.w*tb))
            }
        }
    }
}
