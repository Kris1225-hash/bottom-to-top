import Foundation
import simd

extension MultiStorey {
    /// Broad phase for everything that shares the H6/V8 ground plane.
    /// Leave the rest of the route on the ordinary two-dimensional solver.
    @inline(__always) static func near(_ p:V2,_ margin:Float=0)->Bool {
        abs(p.y-8569)<46+margin && abs(p.x-5812.65)<42.2+margin
    }
    static func approach(_ p:V2)->Support? {
        guard near(p,0.02) else {return nil}
        if footprint.contains(p,0) {return .deck(0)}
        if apron(.east).contains(p,0) {return .apron(.east)}
        if apron(.north).contains(p,0) {return .apron(.north)}
        return nil
    }
    static func ground(_ p:V2,_ natural:Float)->Float {
        let d=min(footprint.box.distanceTo(p),min(apron(.east).box.distanceTo(p),apron(.north).box.distanceTo(p)))
        return mix(datum-0.18,natural,ease(0.5,3.8,d))
    }
    // Retain each reservation in the original seeded layout. Locate the
    // three unlettered parcels by survey coordinates so unrelated changes
    // to the lot sequence won't clear an office on the far side of town.
    static func replaces(_ p:V2,_ kind:Feature)->Bool {
        guard kind == .office && near(p,5) else {return false}
        return distance_squared(p,V2(5767.858,8565.676))<0.1 ||
               distance_squared(p,V2(5825.733,8576.935))<0.1 ||
               distance_squared(p,V2(5815.396,8538.879))<0.1
    }
    static func install(_ c:Catalog) {
        c.reserve(footprint.box)
        for port in Portal.allCases {c.reserve(apron(port).box)}
        c.landmarks.append(Landmark(name:"Meridian",p:centre,level:2))
    }
    static let showroomBays=["L1 E2","L2 E1"]
    static let stock:[Parked]={
        let bodies:[Vehicle]=[.classic,.hatch,.taxi,.coupe,.hatch,.van,.rally,.coupe,.hatch,.hatch,.taxi,.classic,.rally,.classic]
        let paints=[0x988b76,0xd4dbcd,0x172536,0xca4538,0x206258,0xebddbb,0x8d2437,0x286782,0xe59c31,0xbfc3bb,0x283247,0x456456,0xf3cc55,0x172f3a]
        return sockets.filter{$0.kind == .parked}.enumerated().compactMap{i,slot in
            // Leave room for a player to park beside the lift and for the
            // two cars that only arrive when the collector books the job.
            if showroomBays.contains(slot.name) || slot.name=="L0 W1" || slot.name=="L1 W3" {return nil}
            return Parked(id:9840+i,p:slot.pose.p,yaw:angle(slot.yaw+(i%3==0 ? pi:0)),
                          model:bodies[i],color:paints[i],storey:slot.pose.support)
        }
    }()
}

extension MultiStorey.Support {
    var saved:Self? {self == .outside ? nil:self}
    var inside:Bool {
        switch self {
        case .deck,.stair,.ramp:return true
        case .apron,.outside:return false
        }
    }
    var aboveGround:Bool {
        switch self {
        case .deck(let n):return n>0
        case .ramp,.stair:return true
        default:return false
        }
    }
    var sheltered:Bool {inside && self != .deck(2)}
    var floorLabel:String {
        switch self {
        case .deck(let n):return n==2 ? "Roof":n==1 ? "Level 1":"Ground"
        case .ramp(let f):return f.lower==1 ? "1   /   ROOF":"G   /   1"
        case .stair(let n):return n==1 ? "Stairs   /   Roof":"Stairs   /   1"
        case .apron(let p):return p == .north ? "H6 entrance":"V8 entrance"
        case .outside:return ""
        }
    }
}

extension Catalog {
    var initialFleet:[Parked] {vehicles+MultiStorey.stock+ComfortZone.fleet}
    /// A wheel/foot probe beside a landing must inherit its owner's support,
    /// never the highest triangle under its projected point.
    func floorProbe(_ q:V2,_ p:V2,_ support:MultiStorey.Support?,walking:Bool=false)->Float {
        guard let support else {return contactY(q)}
        let at=MultiStorey.Pose(p:p,support:support)
        if let y=MultiStorey.contactHeight(at:q,from:at,walking:walking) {return y}
        if !support.inside && !MultiStorey.footprint.contains(q) {return contactY(q)}
        return MultiStorey.height(at:at) ?? contactY(q)
    }
    func standingY(_ p:V2,_ support:MultiStorey.Support?)->Float {
        if let support,let y=MultiStorey.height(at:.init(p:p,support:support)) {return y}
        return contactY(p)
    }
}

extension Parked {
    var deckPose:MultiStorey.Pose {.init(p:p,support:storey ?? .outside)}
    var occupant:MultiStorey.Occupant {
        .init(pose:deckPose,body:.vehicle(width:model.width,length:model.length,height:model.height,yaw:yaw))
    }
    /// Ground-level participants (traffic, police and footpaths) only.
    var onStreet:Bool {storey?.aboveGround != true}
}

extension MultiStorey {
    /// Clip the whole boom and its near plane against the closed solids
    /// and both faces of every tilted slab, including in the photo orbit.
    static func camera(_ pivot:V3,_ eye:V3)->V3 {
        guard near(xz(pivot),max(15,distance(pivot,eye))),
              obstructsCamera(from:pivot,to:eye,radius:0.17) else {return eye}
        var lo:Float=0,hi:Float=1
        for _ in 0..<10 {
            let mid=(lo+hi)*0.5
            if obstructsCamera(from:pivot,to:lerp(pivot,eye,mid),radius:0.17) {hi=mid}
            else {lo=mid}
        }
        return lerp(pivot,eye,lo)
    }
}

extension MultiStorey {
    /// Look straight upwards for rain cover. In particular the upper part
    /// of an open flight and the first few steps outside are in the rain.
    static func underCover(_ p:V3)->Bool {
        let q=xz(p)
        guard near(q),footprint.contains(q) else {return false}
        let local=q-centre
        if abs(local.x+30.4)<1.55 && abs(local.y+9.4)<1.61 && p.y<level(2)+2.72 {return true}
        if p.y>=level(2) {return false}
        return slabs.contains{$0.rect.contains(q) && $0.top(q)-0.01>p.y}
    }
    struct Tube {
        let centre:V3
        let sodium:Bool
        var emission:V3 {centre-up*0.166}
    }
    static let tubes:[Tube]={
        var grid=[Tube]()
        for n in 0..<2 {for ix in -3...3 {for iz in -3...3 {
            let p=at(Float(ix)*8.82,Float(iz)*8.67)
            if RampSide.allCases.contains(where:{rampOpening($0).box.distanceTo(p)<1.13}) {continue}
            grid.append(Tube(centre:v3(p,level(n)+3.004),sodium:abs(ix)>=2 || iz == -2))
        }}}
        return grid
    }()
}
