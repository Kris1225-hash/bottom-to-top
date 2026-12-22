import Foundation
import simd

// The front of Jo's postcard album, open at the inside of the cover, and the envelope for when
// she has to post it.
//
// The album's 2000 by 1300 of its own units. The cover's lined with a page out of Jo's road
// atlas, with a ring round the Lizard, so the picture that says WICK gets stuck to a map of
// Cornwall. The other page is dark sugar paper, for white pencil. It's tied together with the
// bit of string off the parcel shelf.

extension DoublePrint {
    static let spread:Float=2000
    static let depth:Float=1300

    enum Leaf {
        case left    // on the map: theirs, or the envelope Jo's came in
        case right   // on the sugar paper: Jo's
    }
    // What Jo's written underneath, once they've held it up beside the real sign. Same words as
    // wick/dry and wick/wet.
    enum Caption:String,CaseIterable {
        case bare
        case dry
        case wet
        var words:String {
            switch self {
            case .bare:return ""
            case .dry:return "It’s not even raining."
            case .wet:return "She got the rain right."
            }
        }
    }

    // Where a print sits in an album drawn at x, y and this wide.
    static func slot(_ leaf:Leaf,_ x:Float,_ y:Float,_ width:Float)->Pose {
        let k:Float=width/spread
        switch leaf {
        case .left:return Pose(x+112*k,y+206*k,800*k,lean:-2.2,lift:0.03)
        case .right:return Pose(x+1088*k,y+192*k,800*k,lean:1.4,lift:0.03)
        }
    }

    // The base is there all the time. The fine work can go while something's flying about.
    struct Book {
        var base=Plate()
        var fine=Plate()
    }
    static let book=stitch()
    static let captions:[Writing]=inscribe()
    static let mail=address()

    // In the order of the cases.
    private static func inscribe()->[Writing] {
        var all:[Writing]=[]
        var seed:UInt32=301
        for c in Caption.allCases {
            var w=Writing()
            if c != .bare {
                let strokes=lay(c.words,jo,V2(1146,902),64,-1.7,0.20,seed)
                pencil(&w,strokes,3.7,0.98,chalk,seed+30)
            }
            all.append(w)
            seed+=1
        }
        return all
    }

    // MARK: - The book

    private static func stitch()->Book {
        var b=Book()
        var dice=Dice(401)
        boards(&b,&dice)
        contents(&b.base)
        atlas(&b,&dice)
        sugar(&b,&dice)
        gutter(&b.base)
        feather(&b)
        string(&b)
        return b
    }
    private static func level(_ plate:inout Plate,_ x0:Float,_ y0:Float,_ x1:Float,_ y1:Float,_ t:V4) {
        plate.quad(V2(x0,y0),V2(x1,y0),V2(x1,y1),V2(x0,y1),t)
    }

    // Orange cloth, gone at the corners.
    private static func boards(_ b:inout Book,_ dice:inout Dice) {
        let a:V4=tint(0xb9512f,1)
        let c:V4=tint(0x96391f,1)
        let r:Float=20
        b.base.slab(r,0,spread-r,depth,1,a,a,c,c)
        b.base.slab(0,r,r,depth-r,1,a,a,c,c)
        b.base.slab(spread-r,r,spread,depth-r,1,a,a,c,c)
        let mids:[V2]=[V2(r,r),V2(spread-r,r),V2(spread-r,depth-r),V2(r,depth-r)]
        for q in 0..<4 {
            let cloth:V4=q<2 ? a:c
            var last:V2=mids[q]+corner4(q,0)*r
            for j in 1...4 {
                let next:V2=mids[q]+corner4(q,Float(j)/4)*r
                b.base.tri(mids[q],last,next,cloth)
                last=next
            }
            // Down to the grey board, with threads round it.
            let o:V2=mids[q]+corner4(q,0.5)*(-6)
            b.base.blot(o,23,21,Float(q),7,tint(0xc9bda4,0.95),tint(0xc9bda4,0.12))
            for _ in 0..<7 {
                let spin:Float=dice.from(0,6.28)
                let p:V2=o+V2(cos(spin),sin(spin))*dice.from(12,26)
                b.fine.speck(p,dice.from(2,5),spin,tint(0xe0d6bf,0.70))
            }
        }
        // Weave. It only shows round the outside.
        for i in 0..<190 {
            let along:Float=dice.roll()
            let into:Float=dice.from(5,38)
            var p=V2(along*spread,into)
            if i%4==1 {p.y=depth-into}
            if i%4==2 {p=V2(into,along*depth)}
            if i%4==3 {p=V2(spread-into,along*depth)}
            if p.x<26 || p.x>spread-26 || p.y<5 || p.y>depth-5 {continue}
            let half:Float=dice.from(4,11)
            let run:V2=i%2==0 ? V2(half,0):V2(0,half)
            let t:V4=i%3==0 ? tint(0xe08a5f,0.45):tint(0x6a2411,0.40)
            b.fine.line(p-run,p+run,0.9,t,t)
        }
    }
    private static func corner4(_ q:Int,_ u:Float)->V2 {
        let a:Float=Float.pi*(1+0.5*Float(q)+0.5*u)
        return V2(cos(a),sin(a))
    }

    // All the postcards, further in. Nothing's counted here either.
    private static func contents(_ plate:inout Plate) {
        let shade:V4=tint(0x1a0c06,0.45)
        level(&plate,36,38,994,1268,shade)
        level(&plate,1006,38,1980,1268,shade)
        let edges:[(Float,Float,Float,Int)]=[
            (1990,96,470,0xf1e7cf),(1984,430,812,0x8fc3e0),(1993,760,1010,0xf3b28e),(1986,968,1206,0xb9d8c4)
        ]
        for e in edges {
            let t:V4=tint(e.3,1)
            plate.quad(V2(1940,e.1),V2(e.0,e.1+4),V2(e.0-3,e.2),V2(1940,e.2-3),t)
            plate.line(V2(e.0,e.1+4),V2(e.0-3,e.2),1.2,tint(0x3a2a18,0.45),tint(0x3a2a18,0.45))
        }
        plate.quad(V2(1230,1230),V2(1560,1230),V2(1556,1289),V2(1226,1284),tint(0xf3e9d2,1))
        plate.quad(V2(1600,1230),V2(1850,1230),V2(1852,1280),V2(1602,1286),tint(0xf0c65e,1))
        // The rest of the pages, under the top one.
        for i in 0..<4 {
            let step:Float=Float(4-i)*3
            let t:V4=i%2==0 ? tint(0x222b31,1):tint(0x4a5861,1)
            level(&plate,1010,46+step,1958+step,1254+step,t)
        }
    }

    // MARK: - The map

    // From the top right, along the north coast to Land's End, round the Lizard and up past Falmouth.
    private static let coast:[V2]=[
        V2(990,300),V2(934,330),V2(884,392),V2(848,470),V2(792,520),V2(744,596),V2(690,640),
        V2(642,716),V2(588,742),V2(540,800),V2(470,826),V2(420,870),V2(372,862),V2(334,886),
        V2(300,918),V2(262,900),V2(214,926),V2(160,962),V2(140,1010),V2(178,1040),V2(236,1036),
        V2(280,1008),V2(330,1000),V2(374,1018),V2(410,1056),V2(440,1112),V2(478,1148),V2(520,1170),
        V2(560,1148),V2(588,1098),V2(580,1056),V2(618,1030),V2(664,1008),V2(694,954),V2(742,932),
        V2(790,900),V2(850,862),V2(906,822),V2(950,772),V2(990,752)
    ]
    private static func atlas(_ b:inout Book,_ dice:inout Dice) {
        let sea:V4=tint(0xb4cbca,1)
        let deep:V4=tint(0x9fbcc0,1)
        b.base.slab(44,44,990,1256,1,sea,sea,deep,sea)
        let grid:V4=tint(0x5f8691,0.26)
        for i in 1..<5 {
            let x:Float=44+Float(i)*189
            level(&b.base,x-0.7,44,x+0.7,1256,grid)
        }
        for i in 1..<7 {
            let y:Float=44+Float(i)*189
            level(&b.base,44,y-0.7,990,y+0.7,grid)
        }
        let shore=walk(coast,30)
        fill(&b.base,shore,tint(0xebdfbf,1))
        // Old maps shade the sea in lines that follow the land. So does this one.
        for ring in 1...3 {
            let away:Float=Float(ring)*11
            let far=walk(coast,46)
            var path:[V2]=[]
            for i in 0..<far.count {
                let d:V2=far[min(i+1,far.count-1)]-far[max(i-1,0)]
                let p:V2=far[i]+across(d)*away
                path.append(V2(min(max(p.x,46),989),min(max(p.y,46),1254)))
            }
            let t:V4=tint(0x4d8492,0.50-0.12*Float(ring))
            b.fine.ribbon(path,[Float](repeating:1.1,count:path.count),[V4](repeating:t,count:path.count))
        }
        b.base.ribbon(shore,[Float](repeating:1.8,count:shore.count),
                      [V4](repeating:tint(0x4a7d8a,0.95),count:shore.count))

        let lanes:[[V2]]=[
            [V2(330,968),V2(404,990),V2(500,1002),V2(590,972),V2(684,938)],
            [V2(684,930),V2(690,850),V2(664,776)],
            [V2(500,1002),V2(486,930),V2(500,858)],
            [V2(192,994),V2(236,950),V2(318,926)],
            [V2(900,596),V2(886,690),V2(854,800)],
            [V2(780,672),V2(800,760),V2(790,850)],
            [V2(744,700),V2(760,640),V2(800,560)]
        ]
        for l in lanes {road(&b.base,l,2.4,nil,0xd9a13c)}
        road(&b.base,[V2(500,1002),V2(512,1050),V2(508,1100),V2(518,1146)],3.0,0x7d5a2a,0xe8b04a)
        road(&b.base,[V2(990,520),V2(900,596),V2(800,654),V2(704,730),V2(604,800),V2(500,858),
                      V2(410,914),V2(330,956),V2(250,984),V2(190,998)],4.4,0x2f5b46,0x6fa884)
        let towns:[V2]=[V2(330,962),V2(500,1002),V2(684,934),V2(664,776),V2(320,926),V2(500,858),
                        V2(900,596),V2(790,852),V2(518,1148)]
        for p in towns {
            b.base.blot(p,7.5,7.5,0,8,tint(0xfdf8ea,1),tint(0x4b3a26,1))
        }
        // Where it's been folded, and where the sun's had it.
        b.base.slab(516,44,519,1256,1,tint(0x5a4a30,0.30),tint(0x5a4a30,0.10),tint(0x5a4a30,0.10),tint(0x5a4a30,0.30))
        b.base.slab(519,44,540,1256,1,tint(0xffffff,0.28),tint(0xffffff,0),tint(0xffffff,0),tint(0xffffff,0.28))
        b.base.slab(44,44,990,1256,1,tint(0xb98a45,0.30),tint(0xb98a45,0.10),tint(0xb98a45,0.14),tint(0xb98a45,0.26))
        for i in 0..<130 {
            let p=V2(dice.from(50,984),dice.from(50,1250))
            let t:V4=i%3==0 ? tint(0xffffff,0.45):tint(0x6d5530,0.26)
            b.fine.speck(p,dice.from(1.4,3.6),dice.from(0,6.28),t)
        }
        // Jo's ring. It starts here.
        var ring:[V2]=[]
        for i in 0...13 {
            let a:Float=2.4+Float(i)*0.53
            let r:Float=1+0.012*Float(i)
            ring.append(V2(519+58*r*cos(a),1152+47*r*sin(a)))
        }
        var red=Writing()
        let lead=Lead(mark:tint(0xc42f1c,1),lip:tint(0xffffff,1),gap:tint(0xe6dcc0,1))
        pencil(&red,[ring],4.4,0.95,lead,411)
        b.base.ink.append(contentsOf:red.line.ink)
        b.fine.ink.append(contentsOf:red.grain.ink)
    }
    private static func road(_ plate:inout Plate,_ path:[V2],_ half:Float,_ casing:Int?,_ c:Int) {
        let p=walk(path,42)
        let n=p.count
        if let edge=casing {
            plate.ribbon(p,[Float](repeating:half+1.7,count:n),[V4](repeating:tint(edge,1),count:n))
        }
        plate.ribbon(p,[Float](repeating:half,count:n),[V4](repeating:tint(c,1),count:n))
    }

    // Any outline that doesn't cross itself. Ears come off one at a time.
    private static func fill(_ plate:inout Plate,_ outline:[V2],_ t:V4) {
        var ring=outline
        var area:Float=0
        for i in 0..<ring.count {area+=wedge(ring[i],ring[(i+1)%ring.count])}
        if area<0 {ring.reverse()}
        while ring.count>2 {
            let n=ring.count
            var ear=0
            for i in 0..<n where isEar(ring,i) {
                ear=i
                break
            }
            plate.tri(ring[(ear+n-1)%n],ring[ear],ring[(ear+1)%n],t)
            ring.remove(at:ear)
        }
    }
    private static func wedge(_ a:V2,_ b:V2)->Float {
        return a.x*b.y-a.y*b.x
    }
    private static func isEar(_ ring:[V2],_ i:Int)->Bool {
        let n=ring.count
        let a:V2=ring[(i+n-1)%n]
        let b:V2=ring[i]
        let c:V2=ring[(i+1)%n]
        let ab:V2=b-a
        let bc:V2=c-b
        let ca:V2=a-c
        if wedge(ab,bc)<=0 {return false}
        for q in ring {
            if q==a || q==b || q==c {continue}
            let u:Float=wedge(ab,q-a)
            let v:Float=wedge(bc,q-b)
            let w:Float=wedge(ca,q-c)
            if u>=0 && v>=0 && w>=0 {return false}
        }
        return true
    }

    // MARK: - The other page

    private static func sugar(_ b:inout Book,_ dice:inout Dice) {
        let xs:[Float]=[1010,1050,1130,1420,1700,1890,1958]
        let ys:[Float]=[44,360,700,1010,1256]
        let base:V4=tint(0x3a4851,1)
        for i in 1..<xs.count {
            for j in 1..<ys.count {
                let a=V2(xs[i-1],ys[j-1])
                let c=V2(xs[i],ys[j])
                let p=V2(c.x,a.y)
                let q=V2(a.x,c.y)
                b.base.quad(a,p,c,q,sweet(base,a),sweet(base,p),sweet(base,c),sweet(base,q))
            }
        }
        for i in 0..<170 {
            let a=V2(dice.from(1022,1910),dice.from(56,1240))
            let angle:Float=dice.from(-1.5,1.5)
            let long:Float=dice.from(16,46)
            let d=V2(cos(angle),sin(angle))
            let m:V2=a+d*(long*0.5)+across(d)*(long*dice.from(-0.3,0.3))
            let e:V2=a+d*long
            if e.x>1950 || e.y<50 || e.y>1250 || m.y<50 || m.y>1250 {continue}
            let t:V4=i%4==0 ? tint(0x11181d,0.50):tint(0x9fb2b8,0.24)
            b.fine.ribbon([a,m,e],[0.5,1.1,0.4],[t,t,t])
        }
        for i in 0..<120 {
            let p=V2(dice.from(1018,1950),dice.from(52,1248))
            let t:V4=i%5==0 ? tint(0xe6d6b2,0.34):tint(0x8ea3ab,0.28)
            b.fine.speck(p,dice.from(1.2,3.0),dice.from(0,6.28),t)
        }
        let edge:V4=tint(0x8fa3ab,0.60)
        b.base.line(V2(1012,45),V2(1957,45),1.1,edge,edge)
        b.base.line(V2(1957,45),V2(1957,1255),1.1,edge,thin(edge,0.25))
    }
    private static func sweet(_ c:V4,_ p:V2)->V4 {
        let s:Float=0.94+0.16*tooth(p,310)-0.05*(p.y/depth)
        return toned(c,s)
    }
    // It doesn't open quite flat.
    private static func gutter(_ plate:inout Plate) {
        let d:V4=tint(0x0a0806,0.55)
        let m:V4=tint(0x0a0806,0.18)
        let n:V4=tint(0x0a0806,0)
        plate.slab(1010,44,1046,1256,1,d,m,m,d)
        plate.slab(1046,44,1150,1256,1,m,n,n,m)
        plate.slab(958,44,990,1256,1,m,d,d,m)
        plate.slab(870,44,958,1256,1,n,m,m,n)
        level(&plate,990,40,1010,1260,tint(0x140d09,1))
    }

    // MARK: - The feather

    // The gulls went up when the flash went off. This is the one that came down.
    private static func feather(_ b:inout Book) {
        let q0=V2(1566,1196)
        let q1=V2(1884,1046)
        let run:V2=q1-q0
        let long:Float=(run.x*run.x+run.y*run.y).squareRoot()
        let along:V2=run*(1/long)
        let up:V2=across(run)*(-1)
        let n=22
        var shaft:[V2]=[]
        var near:[V2]=[]
        var far:[V2]=[]
        var inks:[V4]=[]
        for i in 0...n {
            let t:Float=Float(i)/Float(n)
            let sag:Float=4*t*(1-t)*20
            let p:V2=q0+run*t+up*sag
            shaft.append(p)
            let s:Float=max(0,(t-0.20)/0.80)
            var w:Float=0
            if s>0 && s<1 {w=1.6*pow(s,0.35)*pow(1-s,0.55)}
            let lean:V2=along*(26*w)
            let split:Float=(i==9 || i==15) ? 0.60:1
            near.append(p+up*(50*w*split)+lean)
            far.append(p-up*(25*w)+lean)
            inks.append(plume(s))
        }
        let shade:V4=tint(0x05080a,0.34)
        let none:V4=tint(0x05080a,0)
        let drop=V2(7,11)
        for i in 4..<n {
            let a:V2=near[i]+drop
            let c:V2=near[i+1]+drop
            let d:V2=far[i+1]+drop
            let e:V2=far[i]+drop
            b.base.quad(a,c,d,e,none,none,shade,shade)
        }
        for i in 4..<n {
            let a:V4=inks[i]
            let c:V4=inks[i+1]
            b.base.quad(shaft[i],shaft[i+1],near[i+1],near[i],toned(a,0.90),toned(c,0.90),c,a)
            b.base.quad(shaft[i],shaft[i+1],far[i+1],far[i],toned(a,0.74),toned(c,0.74),toned(c,0.86),toned(a,0.86))
            for j in 0..<3 {
                let u:Float=Float(j)/3
                let r:V2=shaft[i]+(shaft[i+1]-shaft[i])*u
                let x:V2=near[i]+(near[i+1]-near[i])*u
                let y:V2=far[i]+(far[i+1]-far[i])*u
                let line:V4=j==1 ? tint(0xffffff,0.24):tint(0x20282d,0.26)
                b.fine.line(r,x,0.7,line,thin(line,0.10))
                if j==0 {b.fine.line(r,y,0.7,line,thin(line,0.10))}
            }
        }
        var half:[Float]=[]
        for i in 0...n {half.append(3.6-2.9*Float(i)/Float(n))}
        b.base.ribbon(shaft,half,[V4](repeating:tint(0xf4eedd,1),count:n+1))
        tape(&b.base,V2(1602,1182),0.42)
    }
    // Grey, then black, then the white spot near the end that they've all got.
    private static func plume(_ s:Float)->V4 {
        if s<0.10 {return tint(0xf3f1ea,1)}
        if s<0.58 {return tint(0xb9c2c7,1)}
        if s<0.70 {return tint(0x6d767c,1)}
        if s>0.80 && s<0.90 {return tint(0xf5f4ee,1)}
        return tint(0x15191d,1)
    }
    private static func tape(_ plate:inout Plate,_ o:V2,_ turn:Float) {
        let d=V2(cos(turn),sin(turn))
        let up=across(d)
        let t:V4=tint(0xf0e3b8,0.46)
        let a:V2=o-d*56
        let c:V2=o+d*56
        plate.quad(a-up*21,c-up*21,c+up*21,a+up*21,t,tint(0xf6ecca,0.36),t,tint(0xe6d49c,0.52))
        for i in 0..<5 {
            let y:Float = -21+Float(i)*8.4
            let p:V2=a+up*y
            let q:V2=a+up*(y+8.4)
            plate.tri(p,q,(p+q)*0.5-d*6,t)
            let r:V2=c+up*y
            let s:V2=c+up*(y+8.4)
            plate.tri(r,s,(r+s)*0.5+d*6,t)
        }
    }

    // MARK: - The bit of string

    private static func string(_ b:inout Book) {
        for y in [62,1238] as [Float] {
            b.base.blot(V2(1000,y),11,9,0,8,tint(0x000000,1),tint(0x2a1a10,1))
        }
        cord(&b,[V2(1000,64),V2(998,210),V2(1002,420),V2(999,640),V2(1002,880),V2(998,1080),V2(1000,1236)])
        cord(&b,[V2(1000,642),V2(972,694),V2(956,748),V2(962,806)])
        cord(&b,[V2(1000,642),V2(1024,690),V2(1046,752),V2(1038,818)])
        cord(&b,[V2(1000,640),V2(964,596),V2(930,604),V2(928,646),V2(962,660),V2(1000,640)])
        cord(&b,[V2(1000,640),V2(1038,590),V2(1072,602),V2(1070,648),V2(1034,662),V2(1000,640)])
        b.base.blot(V2(1000,641),14,12,0.4,9,tint(0xe0c792,1),tint(0x9c7a45,1))
        // It's come undone at the ends.
        for e in [V2(962,806),V2(1038,818)] {
            for i in 0..<5 {
                let a:Float=1.0+Float(i)*0.28
                let p:V2=e+V2(cos(a),sin(a))*20
                b.base.line(e,p,1.3,tint(0xc2a06a,1),tint(0xc2a06a,0.35))
            }
        }
    }
    private static func cord(_ b:inout Book,_ path:[V2]) {
        let half:Float=6.6
        let p=walk(path,24)
        let n=p.count
        var under:[V2]=[]
        var lit:[V2]=[]
        for q in p {
            under.append(q+V2(4,6))
            lit.append(q+V2(-1.7,-2.0))
        }
        b.base.ribbon(under,[Float](repeating:half,count:n),[V4](repeating:tint(0x080604,0.36),count:n))
        b.base.ribbon(p,[Float](repeating:half,count:n),[V4](repeating:tint(0xa27f49,1),count:n))
        b.base.ribbon(lit,[Float](repeating:half*0.52,count:n),[V4](repeating:tint(0xdcc28d,0.92),count:n))
        let twist=walk(path,11)
        for i in 1..<twist.count {
            let d:V2=twist[i]-twist[i-1]
            let up:V2=across(d)*(half*0.92)
            let q:V2=(twist[i]+twist[i-1])*0.5
            b.fine.line(q-up-d*0.42,q+up+d*0.42,1.0,tint(0x5f4522,0.75),tint(0x5f4522,0.55))
        }
    }

    // MARK: - Corners

    // Black paper corners, to stick a print in with. In card units, so they lean with it.
    static let mounts=stick()
    private static func stick()->Plate {
        var p=Plate()
        let spots:[V4]=[V4(0,0,1,1),V4(wide,0,-1,1),V4(wide,tall,-1,-1),V4(0,tall,1,-1)]
        for (i,s) in spots.enumerated() {
            let o=V2(s.x-s.z*11,s.y-s.w*11)
            let a=V2(o.x+s.z*112,o.y)
            let b=V2(o.x,o.y+s.w*112)
            let into=V2(s.z,s.w)*0.7071
            let dark:V4=tint(0x0a0a0a,0.42)
            p.quad(a,b,b+into*13,a+into*13,dark,dark,thin(dark,0),thin(dark,0))
            let body:V4=tint(i<2 ? 0x2a3238:0x20272c,1)
            p.tri(o,a,b,toned(body,1.25),body,body)
            let lit:V4=tint(0x93a3aa,i==0 ? 0.80:0.50)
            p.line(a-into*2,b-into*2,1.6,lit,lit)
            let press:V4=tint(0x000000,0.35)
            p.line(a-into*15,b-into*15,1.0,press,press)
        }
        return p
    }
    // The paper's kept its colour where a print's been.
    static let ghost=patch()
    private static func patch()->Plate {
        var p=Plate()
        let t:V4=tint(0x15100a,0.13)
        p.quad(V2(0,0),V2(wide,0),V2(wide,tall),V2(0,tall),t)
        let e:V4=tint(0x15100a,0.30)
        p.line(V2(0,0),V2(wide,0),1.4,e,e)
        p.line(V2(wide,0),V2(wide,tall),1.4,e,e)
        p.line(V2(wide,tall),V2(0,tall),1.4,e,e)
        p.line(V2(0,tall),V2(0,0),1.4,e,e)
        return p
    }

    // MARK: - The envelope

    // Drawn round the card, 45 units bigger each side, so a print and its envelope can share a pose.
    struct Mail {
        var paper=Plate()
        var grain=Plate()
        var words=Writing()
    }
    private static func address()->Mail {
        var m=Mail()
        var dice=Dice(501)
        let x0:Float = -45
        let x1:Float=wide+45
        let y0:Float = -40
        let y1:Float=tall+40
        let a:V4=tint(0xeadcb9,1)
        let c:V4=tint(0xd3c096,1)
        m.paper.slab(x0,y0,x1,y1,12,a,toned(a,0.98),c,toned(a,0.95))
        let e:V4=tint(0x4d3a1e,0.30)
        let n:V4=thin(e,0)
        let w:V4=tint(0xffffff,0.60)
        let z:V4=tint(0xffffff,0)
        m.paper.slab(x0,y0,x1,y0+8,8,w,w,z,z)
        m.paper.slab(x0,y0,x0+8,y1,1,w,z,z,w)
        m.paper.slab(x1-10,y0,x1,y1,1,n,e,e,n)
        m.paper.slab(x0,y1-10,x1,y1,8,n,n,e,e)
        // The flaps, from the other side.
        let mid=V2(620,470)
        let seams:[(V2,V2)]=[(V2(x0,y0),mid),(V2(x1,y0),mid),(V2(x0,y1),V2(540,430)),(V2(x1,y1),V2(700,430))]
        for s in seams {
            m.paper.line(s.0,s.1,5,tint(0x9a7f4c,0.16),tint(0x9a7f4c,0.13))
        }
        stampIt(&m)
        for i in 0..<210 {
            let p=V2(dice.from(x0+8,x1-8),dice.from(y0+8,y1-8))
            let t:V4=i%3==0 ? tint(0xfff8e6,0.55):tint(0x7a6136,0.28)
            m.grain.speck(p,dice.from(1.2,3.3),dice.from(0,6.28),t)
        }
        fibres(&m.grain,50,&dice)
        // It's been behind a road sign in Caithness.
        tide(&m.paper,V2(262,770),V2(240,92),tint(0x7a5f36,0.34))
        for _ in 0..<9 {
            let r:Float=dice.from(10,30)
            let p=V2(dice.from(40,1200),dice.from(40,830))
            drop(&m.grain,p,r,1,tint(0x7a5f36,0.34),&dice)
        }
        pencil(&m.words,lay("FEBRUARY",loveday,V2(196,520),124,-1.4,-0.02,511),5.6,0.98,graphite,512)
        pencil(&m.words,lay("WICK",loveday,V2(330,702),138,-1.0,-0.02,513),5.9,0.98,graphite,514)
        return m
    }
    // A headland with a light on it, and a postmark that's mostly missed.
    private static func stampIt(_ m:inout Mail) {
        let x0:Float=1032
        let y0:Float=26
        let w:Float=176
        let h:Float=212
        let white:V4=tint(0xf8f2e2,1)
        let under:V4=tint(0x3a2a14,0.30)
        m.paper.quad(V2(x0-4,y0-2),V2(x0+w+7,y0-2),V2(x0+w+7,y0+h+9),V2(x0-4,y0+h+9),under)
        level(&m.paper,x0,y0,x0+w,y0+h,white)
        for i in 0..<11 {
            let x:Float=x0+Float(i)*16
            m.paper.tri(V2(x+2,y0),V2(x+14,y0),V2(x+8,y0-7),white)
            m.paper.tri(V2(x+2,y0+h),V2(x+14,y0+h),V2(x+8,y0+h+7),white)
        }
        for i in 0..<13 {
            let y:Float=y0+Float(i)*16.3
            m.paper.tri(V2(x0,y+2),V2(x0,y+14),V2(x0-7,y+8),white)
            m.paper.tri(V2(x0+w,y+2),V2(x0+w,y+14),V2(x0+w+7,y+8),white)
        }
        let l:Float=x0+14
        let r:Float=x0+w-14
        let t:Float=y0+14
        let b:Float=y0+h-14
        let sky:V4=tint(0xf6a65b,1)
        let glow:V4=tint(0xf9dfa6,1)
        m.paper.slab(l,t,r,t+112,1,sky,sky,glow,glow)
        let blue:V4=tint(0x2f7f8c,1)
        let navy:V4=tint(0x174854,1)
        m.paper.slab(l,t+112,r,b,1,blue,blue,navy,navy)
        let beam:V4=tint(0xfffbe6,0.85)
        let lamp=V2(l+48,t+38)
        m.paper.tri(lamp,V2(r,t+8),V2(r,t+50),beam,thin(beam,0.10),thin(beam,0.10))
        let rock:V4=tint(0x22323a,1)
        m.paper.quad(V2(l,t+92),V2(l+78,t+94),V2(l+104,t+124),V2(l,t+136),rock)
        m.paper.tri(V2(l,t+136),V2(l+104,t+124),V2(l+64,t+146),rock)
        let wall:V4=tint(0xfdfaf0,1)
        m.paper.quad(V2(l+41,t+46),V2(l+55,t+46),V2(l+59,t+96),V2(l+37,t+96),wall,toned(wall,0.82),toned(wall,0.76),wall)
        level(&m.paper,l+42,t+32,l+54,t+46,tint(0xffce55,1))
        m.paper.tri(V2(l+39,t+32),V2(l+57,t+32),V2(l+48,t+22),tint(0xc8452a,1))
        for i in 0..<3 {
            let y:Float=t+134+Float(i)*13
            let x:Float=l+82-Float(i)*24
            m.paper.line(V2(x,y),V2(x+44,y),1.4,tint(0xbfe3e0,0.75),tint(0xbfe3e0,0.15))
        }
        // The bus went to Helston, so that's where she posted it.
        let ink:V4=tint(0x1d1f26,0.62)
        let o=V2(960,150)
        for q in [92,66] as [Float] {
            var path:[V2]=[]
            var tints:[V4]=[]
            for i in 0...30 {
                let a:Float=Float(i)*2*Float.pi/30
                let p=V2(o.x+q*cos(a),o.y+q*sin(a))
                path.append(p)
                tints.append(thin(ink,ink.w*min(1,0.10+1.2*tooth(p,46))))
            }
            m.paper.ribbon(path,[Float](repeating:2.1,count:31),tints)
        }
        var seed:UInt32=521
        var turn:Float = -72
        for ch in "HELSTON" {
            let a:Float=(turn-90)*Float.pi/180
            let p=V2(o.x+70*cos(a),o.y+70*sin(a))
            let back=V2(cos(turn*Float.pi/180),sin(turn*Float.pi/180))*(-6.5)
            stamped(&m.paper,String(ch),p+back,17,turn,ink,seed)
            seed+=1
            turn+=24
        }
        for i in 0..<4 {
            var path:[V2]=[]
            var tints:[V4]=[]
            for j in 0...16 {
                let x:Float=1050+Float(j)*13
                let y:Float=104+Float(i)*30+7*sin(Float(j)*0.95)
                let p=V2(x,y)
                path.append(p)
                tints.append(thin(ink,ink.w*min(1,0.15+1.0*tooth(p,40))))
            }
            m.paper.ribbon(path,[Float](repeating:2.0,count:17),tints)
        }
    }
}

extension Canvas {
    // The empty book. It leaves both sets of corners off, so put your prints in and then call
    // doubleMounts with the same poses. Or use doubleSpread, which does it for you.
    func doubleAlbum(_ x:Float,_ y:Float,_ width:Float,caption:DoublePrint.Caption = .bare,grain:Float=1) {
        let k:Float=width/DoublePrint.spread
        let w:Float=width
        let h:Float=DoublePrint.depth*k
        let ring:[V2]=[V2(x+20*k,y),V2(x+w*0.5,y),V2(x+w-20*k,y),V2(x+w,y+20*k),V2(x+w,y+h*0.5),
                       V2(x+w,y+h-20*k),V2(x+w-20*k,y+h),V2(x+w*0.5,y+h),V2(x+20*k,y+h),
                       V2(x,y+h-20*k),V2(x,y+h*0.5),V2(x,y+20*k)]
        var out:[V2]=[]
        for i in 0..<12 {
            let d:V2=ring[(i+1)%12]-ring[(i+11)%12]
            out.append(DoublePrint.across(d)*(-1))
        }
        doublePool(ring,out,V2(w*0.004,w*0.010),w*0.030,0.46)
        let book=DoublePrint.book
        doubleLay(book.base,x,y,k,1)
        doubleLay(book.fine,x,y,k,grain)
        let at=DoublePrint.Caption.allCases.firstIndex(of:caption) ?? 0
        let words=DoublePrint.captions[at]
        doubleLay(words.line,x,y,k,1)
        doubleLay(words.grain,x,y,k,grain)
    }
    func doubleLay(_ plate:DoublePrint.Plate,_ x:Float,_ y:Float,_ k:Float,_ alpha:Float) {
        if alpha<0.004 {return}
        let o=V2(x,y)
        let dye=V4(1,1,1,min(alpha,1))
        for d in plate.ink {
            v.append(Ink(o+d.p*k,d.tint*dye,noUV,clip))
        }
    }

    // The paper corners. They go on top, so call this after the print.
    func doubleMounts(_ pose:DoublePrint.Pose) {
        doublePress(DoublePrint.mounts,DoublePrint.Lens(pose),1,1)
    }
    // Corners with nothing in them, and the patch where it was.
    func doubleGap(_ pose:DoublePrint.Pose) {
        doublePress(DoublePrint.ghost,DoublePrint.Lens(pose),1,1)
        doubleMounts(pose)
    }

    // Give it the same pose as a print and it's the envelope that print came in.
    func doubleEnvelope(_ pose:DoublePrint.Pose,grain:Float=1) {
        let lens=DoublePrint.Lens(pose)
        let mail=DoublePrint.mail
        doubleShadow(pose)
        doublePress(mail.paper,lens,1,1)
        doublePress(mail.grain,lens,1,grain)
        doublePress(mail.words.line,lens,1,1)
        doublePress(mail.words.grain,lens,1,grain)
    }

    // The whole page, everything in it. yours is nil until Jo's got it. The left page is theirs
    // if you say so, or the envelope if it was posted, or just the corners.
    // Both pictures have to be in the one texture. part and theirPart say which bit is which.
    func doubleSpread(_ x:Float,_ y:Float,_ width:Float,yours:DoublePrint.Card?,photo:String?,
                      part:V4=V4(0,0,1,1),theirs:Bool=false,theirPart:V4=V4(0,0,1,1),
                      posted:Bool=false,caption:DoublePrint.Caption = .bare,grain:Float=1) {
        doubleAlbum(x,y,width,caption:caption,grain:grain)
        var left=DoublePrint.slot(.left,x,y,width)
        if theirs {
            doublePrint(.theirs,left,photo:photo,part:theirPart,wear:.desk,grain:grain)
            doubleMounts(left)
        } else if posted {
            left.lean = -3.4
            left.width=left.width*0.94
            doubleEnvelope(left,grain:grain)
        } else {
            doubleGap(left)
        }
        let right=DoublePrint.slot(.right,x,y,width)
        if let card=yours {
            doublePrint(card,right,photo:photo,part:part,wear:posted ? .posted:.kept,grain:grain)
            doubleMounts(right)
        } else {
            doubleGap(right)
        }
    }
}
