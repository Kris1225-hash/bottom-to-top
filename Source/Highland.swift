import Foundation
import simd

// A string of broad, glaciated shoulders around the A9. Each ridge is in
// metres relative to the road datum, so the compressed road and its cuttings
// still share one height field with the surrounding ground.
enum Upland {
    struct Massif {
        let centre:V2,across:V2,along:V2
        let rise:Float
        let reach:Float
        init(_ x:Float,_ z:Float,_ width:Float,_ depth:Float,_ bearing:Float,_ h:Float) {
            centre=V2(x,z);rise=h
            let f=dir(bearing)
            across=right(f)/width;along=f/depth
            reach=max(width,depth)*1.18+125
        }
        func profile(_ p:V2)->Float {
            let d=p-centre
            let u=dot(d,across),v=dot(d,along)
            let ledge=sqrt(u*u+0.006)*0.68+sqrt(v*v+0.047)*0.34
            let radius=sqrt(u*u+v*v)
            let cone=0.63*radius+0.37*ledge
            let crown=1-ease(0.03,1.06,cone)
            let edge=max(0,1.05-cone)
            return rise*(0.56*crown+0.44*edge)
        }
    }
    static let ridges:[Massif]=[
        // A66 high fells. Make the alternate summit a saddle.
        Massif(3920,18064,285,602,-1.15,84), Massif(3375,17564,332,712,-0.86,78),
        // Highland Line, west and east of the Garry.
        Massif(1696,25450,296,541,-0.49,83), Massif(2550,25642,488,640,0.12,146),
        Massif(2275,26466,386,536,-0.64,178), Massif(1845,26771,320,532,-1.24,98),
        Massif(1305,26351,381,653,-0.46,154), Massif(857,26680,266,481,-0.36,115),
        Massif(1912,27151,446,767,-0.8,223), Massif(1343,26940,189,378,0.62,73),
        // Drumochter and the old road. The high crags sit to either side
        // of the watershed, with a lower tongue between the two passes.
        Massif(690,27121,460,778,-0.36,220), Massif(1157,27290,162,310,0.5,94),
        Massif(763,27604,308,726,-0.28,246), Massif(481,27782,437,602,0.24,208),
        Massif(1632,27732,323,620,-0.84,227), Massif(1445,27889,279,471,-0.21,155),
        Massif(730,28190,277,661,-0.13,163), Massif(556,28509,364,536,0.38,208),
        Massif(1613,28328,357,723,0.12,218), Massif(1509,28745,361,522,-0.58,183),
        Massif(1113,28722,163,310,0.35,87),
        // The Spey valley and the north side of Slochd.
        Massif(709,29260,337,752,0.22,221), Massif(1632,29045,430,625,0.67,177),
        Massif(1882,29579,446,780,-0.53,211), Massif(1379,29888,224,389,-0.44,119),
        Massif(843,30199,323,638,-0.84,190), Massif(1724,30418,440,712,-0.33,187),
        Massif(884,30615,353,495,-0.82,113), Massif(540,30626,473,412,-0.23,123),
        // The Black Isle and its three firths. Lower ridges and softer
        // profiles leave a continuous view of the water from the bridges.
        Massif(235,31323,354,386,0.2,93), Massif(1455,30920,416,565,0.56,116),
        Massif(456,31671,337,552,0.97,96), Massif(919,31782,252,513,1.11,135),
        Massif(1267,31643,279,474,0.96,106), Massif(181,32133,341,510,0.45,134),
        Massif(990,32377,270,431,0.94,88), Massif(1457,32519,359,655,-0.83,91),
        Massif(611,32804,462,688,-0.32,110), Massif(1007,33380,299,519,1.17,125),
        Massif(1485,33943,370,665,0.7,137), Massif(1789,34492,393,605,0.86,89)
    ]
    // A terrain query shouldn't have to visit the other end of Britain.
    static let bands:[[Massif]]=(0..<70).map { k in
        ridges.filter { abs($0.centre.y-Float(k*512+256)) < $0.reach+256 }
    }
    static func relief(_ p:V2,_ edge:Float,_ coast:Float)->Float {
        guard edge>34,p.x>0,p.x<5060,coast>14,p.y>16384,p.y<35840 else {return 0}
        let group=bands[Int(p.y/512)]
        guard !group.isEmpty else {return 0}
        let warp=V2(noise(p*0.0054),noise(p*0.0049+V2(40.6,19.9)))-V2(repeating:0.5)
        let q=p+warp*63
        var top:Float=0,lower:Float=0
        for ridge in group where distance_squared(q,ridge.centre)<sq(ridge.reach) {
            let h=ridge.profile(q)
            lower=max(lower,min(h,top));top=max(top,h)
        }
        guard top>0 else {return 0}
        let folds=V2(q.x+q.y*0.39,q.y-q.x*0.39)
        let ribs=abs(noise(folds*V2(0.023,0.007))-0.5)
        let corrie=abs(noise(folds*V2(0.053,0.014)+V2(2.4,5.8))-0.5)
        let shape=top*(0.89+0.24*ribs+0.19*corrie)+min(20,lower*0.14)
        let cutting=edge-34
        let gradeCap=cutting*0.71*ease(0,94,cutting)
        return min(shape,gradeCap)*ease(14,164,coast)*ease(0,230,p.x)
    }
    static func exposed(_ p:V2,_ height:Float,_ rise:Float,_ raw:V3)->V3 {
        let band=V2(p.x+p.y*0.61,p.y-p.x*0.6)
        let quartz=noise(band*0.018)
        let streak=noise(band*V2(0.062,0.022))
        let seam=noise(V2(band.y*0.027,height*0.105+band.x*0.012))
        let rock=lerp(rgb(0x3d4851),rgb(0xa79991),0.30*quartz+0.39*seam+0.31*streak)
        let peat=lerp(rgb(0x786033),rgb(0x775767),ease(0.28,0.74,quartz))
        let ground=lerp(raw,peat,ease(17,66,rise)*0.61)
        var face=lerp(ground,rock,ease(40,149,rise+(streak-0.5)*69+(seam-0.5)*24))
        let pass=ease(26120,26900,p.y)*(1-ease(30100,30850,p.y))
        let snow=ease(215,271,height+42*(0.5-seam)+86*(streak-0.5)+40*(0.5-quartz))
        face=lerp(face,rgb(0xe7e7df),pass*snow)
        return face
    }
}

// The loch has a single horizontal water surface. Keep a dry ring of
// ground around it and an irregular, submerged bed for the coves.
enum HillLoch {
    static let center=V2(1165,28400)
    static let level=grade(28400)-13.5
    static let half=V2(100,215)
    static func vicinity(_ p:V2)->Bool {abs(p.y-center.y)<470 && abs(p.x-center.x)<444}
    static func bank(_ p:V2)->Float {
        let q=p-center
        let bend=q.x+7*cos(q.y*0.032)+8*sin(0.011*q.y)
        let ripple=(noise(p*0.041)-0.5)*8
        let broad=length(V2(bend,q.y*0.368))-68+10*sin(q.y*0.057)+ripple
        let cove=length((q-V2(-37,-87))*V2(1,0.69))-41
        let shore=min(broad,cove+0.74*ripple)
        return max(shore,abs(q.x)-87,(abs(q.y)-196)*0.51)
    }
    // Descend from each road to the same shore. Using the ratio of the
    // two distances keeps the near bank low in a driver's line of sight,
    // even where the loch widens or a lane climbs away from it.
    static func floor(_ p:V2,_ edge:Float,_ natural:Float)->Float {
        let q=abs(p-center)
        let basin=(1-ease(270,470,q.y))*(1-ease(238,444,q.x))
        if basin<=0 {return natural}
        let d=bank(p)
        if d<=0 {return level+d*0.24}
        let shore=max(0.08,d/(d+max(0,edge-4)*1.15))
        let crown=max(1.74,grade(p.y)-level)
        let lip=min(0.94,d*0.21)
        let ripple=(noise(p*0.044)-0.52)*0.88*ease(1,16,d)
        let rim=level+max(lip,max(0,crown-0.55)*min(shore,d*0.05)+ripple)
        return mix(natural,rim,basin*ease(4,10,edge))
    }
    static func contains(_ p:V2,_ margin:Float=0)->Bool {
        abs(p.y-center.y)<half.y+margin && abs(p.x-center.x)<half.x+margin
    }
}

// edgeDistance is deliberately local and saturates at 30 m. Bake a second
// field for landforms with a wider reach, leaving the per-frame road query
// and the street generation sequence alone. A sample every ~12 m of road
// is enough for the valleys, which only start to rise after 34 m.
struct ValleyFloor {
    private static let spacing:Float=12
    private static let origin=V2(0,16000)
    private static let cols=449,rows=1697
    private var cells=[Float]()
    init() {}
    init(_ roads:[Road]) {
        let width=Self.cols,height=Self.rows,s=Self.spacing
        let radius=36
        struct Pin {let x,y,r:Float}
        var stripe=[[Pin]](repeating:[],count:54)
        for road in roads {
            for (i,point) in road.points.enumerated() where i%3==0 || i+1==road.points.count {
                let q=(point.p-Self.origin)/s
                guard q.x >= -36 && q.x<Float(width+36),q.y >= -36 && q.y<Float(height+36) else {continue}
                let first=max(0,(Int(q.y)-radius)/32),last=min(stripe.count-1,(Int(q.y)+radius)/32)
                if first<=last {
                    let pin=Pin(x:q.x,y:q.y,r:road.style.width*0.5)
                    for band in first...last {stripe[band].append(pin)}
                }
            }
        }
        let frozen=stripe
        cells=[Float](repeating:398,count:width*height)
        cells.withUnsafeMutableBufferPointer { buffer in
            guard let base=buffer.baseAddress else {return}
            // Bands own disjoint sets of 32 rows, including their end caps.
            DispatchQueue.concurrentPerform(iterations:frozen.count) { b in
                let lo=b*32,hi=min(height,lo+32)
                for pin in frozen[b] {
                    let x0=max(0,Int(pin.x)-radius),x1=min(width,Int(pin.x)+radius)
                    let z0=max(lo,Int(pin.y)-radius),z1=min(hi,Int(pin.y)+radius)
                    if z0>=z1 || x0>=x1 {continue}
                    for j in z0..<z1 {
                        let offset=base.advanced(by:width*j)
                        let y2=sq(Float(j)-pin.y)
                        for i in x0..<x1 {
                            let dist=sqrt(y2+sq(Float(i)-pin.x))*s-pin.r
                            offset[i]=min(offset[i],dist)
                        }
                    }
                }
            }
        }
    }
    @inline(__always) func clearance(_ p:V2)->Float {
        let q=(p-Self.origin)/Self.spacing
        let i=Int(q.x),j=Int(q.y)
        guard i>=0 && j>=0 && i<Self.cols-1 && j<Self.rows-1 && !cells.isEmpty else {return 398}
        let k=j*Self.cols+i,d=k+Self.cols
        let u=q.x-Float(i),v=q.y-Float(j)
        return mix(mix(cells[k],cells[k+1],u),mix(cells[d],cells[d+1],u),v)
    }
}
