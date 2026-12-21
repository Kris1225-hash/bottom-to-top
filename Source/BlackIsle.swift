import Foundation
import simd

// The old ferry road is a local turning off the A9. Its longitudinal
// grade descends towards the village independently of the bridge deck.
// The chart, camera probes and the actual pavement use the same curve.
enum FirthBank {
    static let centre=V2(610,31527)
    static let yaw:Float=atan(0.135)
    static let inland=dir(yaw),east=right(inland)
    static let level:Float=3.82
    static let mouth=V2(746,31589)
    static let frontage=OBB(point(-18,4.45),V2(153,26.7),yaw)
    static let seawall:Float = -8.9
    static let half:Float=3.53
    static let postXs:[Float]=[-90,-59,-35,-7,13,37,55]
    static func point(_ x:Float,_ z:Float)->V2 {centre+east*x+inland*z}
    static func local(_ p:V2)->V2 {let d=p-centre;return V2(dot(east,d),dot(inland,d))}
    static func near(_ p:V2,_ pad:Float=0)->Bool {
        abs(p.x-630)<178+pad && abs(p.y-31555)<111+pad
    }
    struct Plot {
        let name:String
        let x,z:Float
        let colour,door:Int
        var inn:Bool {name=="ferryinn"}
        var shed:Bool {name=="netloft"}
        var p:V2 {point(x,z)}
        var facing:Float {yaw+pi}
        var footprint:OBB {OBB(p,V2(inn ? 14:shed ? 7.6:9,inn ? 8.4:6.8),facing)}
        var height:Float {inn ? 10.28:shed ? 6.12:7.68}
        init(_ asset:String,_ u:Float,_ v:Float,_ wall:Int,_ paint:Int) {
            name=asset;x=u;z=v;colour=wall;door=paint
        }
    }
    static let plots=[
        Plot("netloft",-76,14.15,0xa78569,0x91382b),
        Plot("firthhome",-62,10.68,0xe8e1c7,0x184b52),
        Plot("firthhome",-51.25,11.41,0xacc6c8,0x863325),
        Plot("firthhome",-40.86,11.28,0xf2e5ce,0x176e76),
        Plot("netloft",-30.50,11.47,0xb5a37f,0x9b4130),
        Plot("firthhome",-19.10,10.62,0xe4dfcf,0xb97229),
        Plot("ferryinn",0,11.37,0xe2dbc0,0x245662),
        Plot("firthhome",14.60,11.88,0xb8cec9,0x8b3929),
        Plot("firthhome",24.86,10.69,0xf1e7d2,0x1d6365),
        Plot("firthhome",35.14,10.81,0xd3caac,0x375268),
        Plot("firthhome",47.38,10.62,0xf0e9d4,0x973e27)
    ]

    // Keep the working strip between two continuous footways.
    enum Gear:String {
        case pots,fishboxes,drying,lifering,bench,bin
        var size:V3 {
            switch self {
            case .pots:return V3(1.99,0.77,1.11)
            case .fishboxes:return V3(1.76,1.08,1.02)
            case .drying:return V3(2.17,1.86,0.91)
            case .lifering:return V3(0.95,1.87,0.41)
            case .bench:return StreetItem.bench.size
            case .bin:return StreetItem.bin.size
            }
        }
    }
    struct Fitting {
        let kind:Gear
        let box:OBB
        let yaw:Float
        let colour:Int
        init(_ type:Gear,_ x:Float,_ turn:Float=0,_ tint:Int=0x244e4b) {
            kind=type;colour=tint
            yaw=FirthBank.yaw+turn
            let d=type.size
            box=OBB(point(x,-5.76),V2(d.x,d.z),yaw)
        }
    }
    static let fittings=[
        Fitting(.lifering,-62.2),Fitting(.fishboxes,-56.8,0.076),Fitting(.pots,-54.61,-0.12),
        Fitting(.bin,-42.3),Fitting(.bench,-40.7,pi),
        Fitting(.drying,-30.8,0.014),Fitting(.pots,-27.52,0.119),
        Fitting(.fishboxes,-16.92,-0.113),Fitting(.pots,-14.51,-0.032),Fitting(.lifering,-10.61),
        Fitting(.bin,1.95),Fitting(.bench,4.08,pi,0x633a30),Fitting(.bench,7.48,pi,0x633a30),
        Fitting(.pots,19.8,0.142),Fitting(.drying,22.41,-0.055),Fitting(.lifering,29.15),
        Fitting(.fishboxes,35.4,-0.18),Fitting(.fishboxes,37.69,0.062),Fitting(.pots,40.05,0.075),
        Fitting(.bin,49.15),Fitting(.bench,50.94,pi)
    ]

    struct Section {
        var p,f:V2
        var s:Float
        var u:Float
        var radius:Float {half+1.6*(1-ease(0,13,s))}
        func edge(_ d:Float=0,_ lift:Float=0)->V3 {
            let q=p+right(f)*d
            let h=mix(grade(q.y)+0.121,level,ease(0.085,0.96,u))
            return v3(q,h+lift)
        }
    }
    static let bank:[Section]={
        var chain=[V2]()
        func arc(_ a:V2,_ b:V2,_ c:V2,_ d:V2,_ n:Int) {
            for k in 0..<n {
                let t=Float(k)/Float(n),r=1-t
                let v=a*(r*r*r)+d*(t*t*t)
                chain.append(v+(b*r+c*t)*(3*r*t))
            }
        }
        let knee=V2(696,31566)
        arc(mouth,V2(733,31581.6),V2(713,31576.5),knee,25)
        arc(knee,V2(676,31553.65),point(85,0),point(58,0),32)
        chain.append(point(58,0))
        var s:Float=0,a=[Section]()
        for k in chain.indices {
            let prev=chain[max(0,k-1)],next=chain[min(k+1,chain.count-1)]
            s+=distance(chain[k],prev)
            let f=k==chain.count-1 ? -east:unit(next-prev)
            a.append(Section(p:chain[k],f:f,s:s,u:0))
        }
        for k in a.indices {a[k].u=a[k].s/s}
        return a
    }()
    static var lengthOfDrive:Float {bank.last!.s+136}
    struct Hit {
        var edge:Float=1e6
        var along:Float=0
        var h:Float=level
        var centre:V2 = .zero
        var f:V2 = -east
    }
    static func nearest(_ p:V2)->Hit {
        var best=Hit()
        if !near(p,48) {return best}
        if p.x<712 {
            let q=local(p)
            let u=clamp(q.x,-78,58)
            let d=point(u,0)
            best=Hit(edge:distance(p,d)-half,along:bank.last!.s+58-u,h:level,centre:d,f:-east)
        }
        if p.x<630 {return best}
        for k in 1..<bank.count {
            let a=bank[k-1],b=bank[k]
            if abs(a.p.x-p.x)>best.edge+8 || abs(a.p.y-p.y)>best.edge+8 {continue}
            let t=nearestT(p,a.p,b.p)
            let pos=lerp(a.p,b.p,t)
            let width=mix(a.radius,b.radius,t)
            let d=distance(p,pos)-width
            if d<best.edge {
                let h=mix(grade(p.y)+0.121,level,ease(0.085,0.96,mix(a.u,b.u,t)))
                best=Hit(edge:d,along:mix(a.s,b.s,t),h:h,centre:pos,f:unit(lerp(a.f,b.f,t)))
            }
        }
        return best
    }
    // A quay has a single connection to the trunk road. Keep its
    // distances and lane offsets independent of the through-traffic graph.
    static let centreline=bank.map{$0.p} + [point(-78,0)]
    static func station(_ s:Float)->Section {
        if let last=bank.last,s>=last.s {
            let x=58-min(s-last.s,136)
            return Section(p:point(x,0),f:-east,s:s,u:1)
        }
        var lo=0,hi=bank.count-1
        while lo+1<hi {
            let mid=(lo+hi)/2
            if bank[mid].s<=s {lo=mid} else {hi=mid}
        }
        let a=bank[lo],b=bank[hi],t=sat((s-a.s)/(b.s-a.s))
        return Section(p:lerp(a.p,b.p,t),f:unit(lerp(a.f,b.f,t)),s:s,u:mix(a.u,b.u,t))
    }
    static func onDrive(_ p:V2)->Hit? {
        guard near(p) else {return nil}
        let hit=nearest(p)
        guard hit.along>5.9 else {return nil}
        return hit.edge<4 || frontage.distanceTo(p)<3 ? hit:nil
    }
    static func lane(_ from:Float,_ to:Float)->[V2] {
        let n=max(1,Int(ceil(abs(to-from)/2)))
        let side:Float=to>from ? -1.65:1.65
        return (0...n).map {i in
            let row=station(mix(from,to,Float(i)/Float(n)))
            return row.p+right(row.f)*(side*ease(0,13,row.s))
        }
    }
    static func depth(_ p:V2,_ base:Float)->Float {
        if !near(p) {return base}
        let q=local(p)
        let flank=(1-ease(58,87,q.x))*ease(-151,-97,q.x)
        let reach=74+18*sin(q.x*0.034)+8*cos(q.x*0.133)
        let street=flank*(1-ease(20,reach,q.y))
        let landing=mix(-5.6,level-0.173,ease(-10.85,-4.62,q.y))
        let shoulder=max(0,q.y-21)
        let rise=min(max(0,base-landing),shoulder*shoulder*0.0076)
        var cut=mix(base,landing+rise,street*ease(-25,-15,q.y))
        if p.x<645 {return cut}
        let road=nearest(p)
        let mask=(1-ease(4.1,17.7,road.edge))*ease(4.4,12,road.along)
        if mask>0 && q.y > -7 {
            cut=mix(cut,road.h-0.278,mask*ease(-7,0,q.y))
        }
        return cut
    }
    static func surface(_ p:V2)->Float? {
        guard near(p) else {return nil}
        let q=local(p)
        if q.x>=(-94.5) && q.x<=58 && q.y>=seawall && q.y<=17.8 {
            let kerb=abs(q.y)>half && q.x > -69 && q.y>0
            if kerb && OldFerry.inside(p) {return OldFerry.level}
            return level+(kerb ? 0.084:0)
        }
        if p.x<661 {return nil}
        let hit=nearest(p)
        if hit.edge>0.98 || hit.along<3.4 {return nil}
        return hit.h+(hit.edge>0.024 && hit.along>7 ? 0.072:0)
    }
    static func install(_ c:Catalog) {
        c.reserve(OBB(point(-18,3),V2(163,38),yaw))
        OldFerry.install(c)
        for row in plots where !row.inn {
            c.addWall(row.footprint,row.height+0.08,level)
        }
        c.addWall(OBB(point(-18.25,seawall+0.1),V2(152.5,0.23),yaw),0.76,level,5)
        c.addWall(OBB(point(-94.3,4.43),V2(0.32,26.65),yaw),0.91,level,5)
        for gear in fittings {c.addWall(gear.box,gear.kind.size.y,level,5)}
        for x in postXs {c.addWall(OBB(point(x,-8.09),V2(repeating:0.33),yaw),4.56,level,5)}
        for k in 1..<bank.count {
            let a=bank[k-1],b=bank[k]
            if a.s>18 && b.s<108 {
                let start=xz(a.edge(-a.radius-0.76)),end=xz(b.edge(-b.radius-0.76))
                c.addWall(OBB((start+end)/2,V2(0.18,distance(start,end)+0.06),yawOf(end-start)),0.75,a.edge().y,5)
            }
            c.reserve(OBB((a.p+b.p)/2,V2(14.25,distance(a.p,b.p)+3.1),yawOf(b.p-a.p)))
        }
        // Keep the charted bed below the keel at every terrain LOD.
        // The rail, moorings and a full boat length fit inside this band.
        for i in stride(from:Float(-98),through:68,by:8) {
            for j:Float in [-20,-12,-6] {c.setDetail(point(i,j))}
        }
        for x in stride(from:Float(496),through:752,by:24) {
            for z in stride(from:Float(31502),through:31605,by:16) {c.setDetail(V2(x,z))}
        }
        c.landmarks.append(Landmark(name:"North Kessock",p:centre,level:2))
    }
}
