import Foundation
import simd

// The cut in the rail, the sloping pedestrian bridge and the mooring
// share a frame. X points outboard and Z runs along the pontoon.
struct Jetty {
    enum Port:String,Codable {case penryn,hugh,tresco}
    let port:Port,point:V2,axis:V2
    let reach:Float,rise:Float
    static let station:Float=38,edge:Float=17.2,level:Float=0.93,half:Float=1.45
    static let gap:ClosedRange<Float>=36.48...39.52
    var outward:V2 {right(axis)}
    var yaw:Float {yawOf(axis)}
    var ahead:V2 {port == .penryn ? -axis:axis}
    var boat:V2 {point+outward*3.57}
    var step:V2 {point+outward*0.73}
    var inletName:String {port == .penryn ? "Carrick Roads":port == .tresco ? "Tresco":"St Mary’s"}
    var title:String {port == .penryn ? "Penryn":port == .tresco ? "Tresco":"Hugh Town"}
    var inScilly:Bool {port != .penryn}
    init?(_ ramp:Linkspan) {
        guard let side=ramp.launchSide else {return nil}
        port=side<0 ? .penryn:.hugh
        axis=ramp.bow*side
        point=ramp.center(Self.station)+right(axis)*Self.edge
        reach=Self.edge-4.25;rise=ramp.height(Self.station)
    }
    init() {
        port = .tresco
        axis=V2(1,0);point=SoundWatch.jetty
        reach=74;rise=SoundWatch.quay
    }
    func local(_ p:V2)->V2 {let d=p-point;return V2(dot(d,outward),dot(d,axis))}
    func world(_ x:Float,_ z:Float=0)->V2 {point+outward*x+axis*z}
    func deck(_ x:Float)->Float {mix(Self.level,rise,sat((-x-1.68)/(reach-1.68)))}
    func at(_ x:Float,_ z:Float=0,_ y:Float=0)->V3 {v3(world(x,z),deck(x)+y)}
    func walkway(_ q:V2)->Bool {
        (abs(q.x)<1.76 && abs(q.y)<6.88) ||
        (q.x >= -reach-0.25 && q.x < -1.5 && abs(q.y)<Self.half+0.06)
    }
    func onDeck(_ p:V2)->Bool {let q=local(p);return abs(q.x)<1.78 && abs(q.y)<6.81}
    func cable(_ p:V2)->Bool {let q=local(p);return q.x>1.89 && q.x<7.15 && abs(q.y)<6.6}
    func obstacles(_ add:(OBB,Float,Float)->Void) {
        for s:Float in [-1,1] {
            add(OBB(world(-0.5*(reach+1.66),s*Self.half),V2(reach-1.6,0.12),yaw),1.08,Self.level)
            add(OBB(world(0,s*6.74),V2(3.42,0.11),yaw),0.2,Self.level)
            add(OBB(world(-1.68,s*4.1),V2(0.12,5.32),yaw),0.25,Self.level)
        }
        add(OBB(world(1.66),V2(0.09,13.42),yaw),0.15,Self.level)
        add(OBB(world(-1.22,-5.69),V2(0.29,0.29),yaw),2.6,Self.level)
    }
}
extension Linkspan {
    var launchSide:Float? {site=="scillyHome" ? 1:site=="scilly" ? -1:nil}
    func railGap(_ side:Float,_ d:Float)->Bool {launchSide==side && Jetty.gap.contains(d)}
    func joints(_ end:Float,_ step:Float,_ regular:Bool)->[Float] {
        let n=Int(ceil((end-Self.toe)/step))
        var a=(0...n).map{i in regular ? mix(Self.toe,end,Float(i)/Float(n)):min(end,Self.toe+Float(i)*step)}
        if launchSide != nil {
            let lo=Jetty.gap.lowerBound,hi=Jetty.gap.upperBound
            a.removeAll{ $0>lo-0.1 && $0<hi+0.1 }
            a.append(contentsOf:[lo,hi]);a.sort()
        }
        return a
    }
}

// The apron meets the last metre of the pier at the beach and climbs
// gently to a flat yard at the old lifeboat house.
enum SoundWatch {
    static let jetty=Scilly.centre+V2(-294,1122)
    static let centre=Scilly.centre+V2(-294,1246)
    static let quay:Float=5.24,level:Float=7.19
    static let room=OBB(centre,V2(9,12),pi)
    static let cabinet=centre+V2(0,2.77)
    static let controls=cabinet-V2(0,1.56)
    static let east=Scilly.centre+V2(121,561)
    static let west=Scilly.centre+V2(-548,626)
    static func inside(_ p:V2)->Bool {
        abs(p.x-centre.x)<4.45 && abs(p.y-centre.y)<6.09
    }
    static func onIsland(_ p:V2)->Bool {
        let q=p-Scilly.centre
        return q.x < 150 && q.y>1094 && q.y<2660 && q.x > -845
    }
    static func install(_ c:Catalog) {
        if let j=c.world.jetty(.hugh) {
            c.mark("scilly/sound",.job,"Soundings",j.world(-6),j.yaw,13)
            c.addWall(OBB(j.world(-6,0.954),V2(0.51,0.50),j.yaw),1.84,j.deck(-6))
        }
        c.reserve(OBB(centre-V2(0,23),V2(29,83)))
        c.reserve(OBB(jetty+V2(0,49),V2(10,87)))
        for s:Float in [-1,1] {
            c.addWall(OBB(centre+V2(s*4.35,0),V2(0.325,12)),5.3,level)
            c.addWall(OBB(centre+V2(s*3.375,-5.85),V2(2.25,0.33)),5.3,level)
        }
        c.addWall(OBB(centre+V2(0,5.85),V2(9,0.33)),5.3,level)
        for p in grove {c.addWall(OBB(p,V2(0.4,0.4)),2.85,c.groundMesh(p),2)}
        c.addWall(OBB(cabinet,V2(3.23,1.14)),1.82,level)
        for s:Float in [-1,1] {
            c.addWall(OBB(centre+V2(s*3.76,1),V2(0.87,6.48)),1.53,level)
        }
    }
    static func ground(_ p:V2,_ existing:Float)->Float {
        let q=p-jetty
        if abs(q.x)>121 || q.y<8 || q.y>247 {return existing}
        let pad=(1-ease(22,119,abs(q.x)))*ease(8,67,q.y)*(1-ease(155,246,q.y))
        let base=(quay-0.04)+(level-quay)*ease(76,112,q.y)
        let grade=mix(existing,base,pad)
        let h=mix(Jetty.level,quay,sat(q.y/74))-0.53
        let trim=(1-ease(2,13,abs(q.x)))*(1-ease(70,74,q.y))
        return mix(grade,min(grade,h),trim)
    }
}
extension Network {
    @inline(__always) func walkway(_ p:V2)->Float? {
        if p.y<840 || p.y>2340 || p.x>640 || (p.x<420 && p.x > -22060) {return nil}
        for item in landings where abs(item.point.y-p.y)<item.reach+8 && abs(item.point.x-p.x)<item.reach+8 {
            let q=item.local(p)
            if item.walkway(q) {return item.deck(q.x)}
        }
        return nil
    }
    func jetty(_ port:Jetty.Port)->Jetty? {landings.first{$0.port==port}}
}

struct SeaMark {
    enum Kind {case light,can,coble}
    let p:V2
    let kind:Kind
    let colour:Int
    let yaw:Float
    var radius:Float {kind == .light ? 1.55:kind == .can ? 0.59:2.42}
    var flash:V3 {rgb(colour==0x148968 ? 0x44ffbc:0xff4a36)}
    func bright(_ t:Float)->Bool {
        let f=(t+abs(p.y*0.024)).truncatingRemainder(dividingBy:3.5)
        return f<0.42 || (kind == .light && f>0.73 && f<1.08)
    }
    static let fixtures:[SeaMark] = {
        var result=[SeaMark]()
        func row(_ origin:V2,_ types:Kind,_ coords:[(Float,Float)],_ col:Int,_ yaw:Float=0) {
            for (i,xy) in coords.enumerated() {
                result.append(SeaMark(p:origin+V2(xy.0,xy.1),kind:types,colour:col,yaw:yaw+Float(i)*0.53))
            }
        }
        let red=0xd84531,green=0x148968
        row(.zero,.light,[(590,744),(536,968)],red)
        row(.zero,.light,[(774,548),(620,873)],green)
        row(.zero,.can,[(547,925),(587,818),(642,701),(672,568),(800,340)],green)
        row(.zero,.can,[(495,911),(541,819),(598,685),(616,524),(540,251)],red)
        row(.zero,.coble,[(556,957),(603,854),(685,774)],0x38618b,0.65)
        row(.zero,.coble,[(559,951),(673,748),(662,419)],0xbd4735,-0.45)
        row(Scilly.centre,.light,[(-74,177),(-363,1054)],green)
        row(Scilly.centre,.light,[(114,342),(-176,1087)],red)
        row(Scilly.centre,.can,[(57,181),(118,437),(86,664),(21,913),(-223,1093)],green)
        row(Scilly.centre,.can,[(-37,205),(-395,416),(-450,734),(-418,961),(-327,1097)],red)
        row(Scilly.centre,.coble,[(53,120),(64,151),(-156,339),(-327,1109)],0x328970,0.73)
        row(Scilly.centre,.coble,[(60,118),(-144,347),(-138,312),(-236,1086)],0xc0492f,-0.82)
        row(Scilly.centre,.coble,[(-54,160),(-418,824),(-204,1094)],0x30426b,0.11)
        return result
    }()
    static let byTile:[Tile:[SeaMark]] = {
        var grouped=[Tile:[SeaMark]]()
        for m in fixtures {
            let t=Tile(m.p)
            for z in -1...1 {for x in -1...1 {grouped[t.offset(x,z),default:[]].append(m)}}
        }
        return grouped
    }()
}

extension SoundWatch {
    // Keep the middle five metres of the slip clear all the way to sea.
    // The grove and its tree collision share one deterministic planting.
    static let borders:[OBB] = {
        var beds=[OBB]()
        for side:Float in [-1,1] {
            for limits in [0...4,6...11,13...15] {
                let z = -9.26-Float(limits.lowerBound+limits.upperBound+1)*1.13
                beds.append(OBB(centre+V2(3.52*side,z),V2(0.45,Float(limits.count)*2.26)))
            }
        }
        return beds
    }()
    static func stonework(_ p:V2,_ radius:Float,_ jump:Float)->V2 {
        guard jump<0.365,abs(p.x-centre.x)<6,abs(p.y-centre.y+27)<22 else {return .zero}
        var shift=V2.zero
        for slab in borders {shift+=slab.push(p+shift,radius:radius)}
        return shift
    }
    static let grove:[V2] = {
        var positions=[V2]()
        for side:Float in [-1,1] {
            var rng=RNG(side<0 ? 7122:9072)
            for n in 0...6 {
                let x=rng.range(6.7,10.7)
                let z=3.95-Float(n)*7.87
                positions.append(centre+V2(side*x,z+rng.range(-2.4,2.4)))
                if n%2==1 {positions.append(centre+V2(side*(x+3.39),z+rng.range(-2.4,2.4)))}
            }
        }
        return positions
    }()
}
