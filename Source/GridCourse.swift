import Foundation
import simd

// Both courses start northbound on V6. Mirroring a circuit swaps the two
// outer verticals, but cars still take every island clockwise. The gates lie
// on the first arc, leaving time to read the direction of the next exit.
struct GridCall {
    let enter,depart:Float
    let exit:Int            // counted clockwise from the arm used for entry
    let road:String
    let compass:String
    let shared:Bool
    var label:String {["","First exit","Second exit","Third exit","Go round"][exit]}
}
struct GridCourse {
    static let job=11, count=15
    static let key="fifteen"
    static let startAt:Float=78
    // Preserve the procedural population order. The old car 68 used to
    // project through the west leg of the start line by 12 cm.
    static let oldBay=V2(5420.9,8511.012)
    static let bay=oldBay-V2(0,7)
    static func clearArch(_ cars:inout [Parked],_ player:V2?=nil) {
        guard let i=cars.firstIndex(where:{$0.id==68 && $0.model == .rally}),
              distance_squared(cars[i].p,oldBay)<0.0001 else {return}
        var next=cars[i]
        for shift:Float in [0,-7,-14,-21] {
            next.p=bay+V2(0,shift)
            if let player,next.box.distanceTo(player)<4 {continue}
            if cars.contains(where:{$0.id != next.id && $0.box.penetration(next.box) > -0.85}) {continue}
            cars[i]=next;return
        }
    }
    let east:Bool
    let start:Site
    let gantry:V2
    static let halfSpan:Float=4.20
    let gates:[Site]       // one per island, then the finish beam
    let roundabouts:[String]
    let centres:[V2]
    let route:Route
    let distances:[Float]
    let length:Float
    let trace:[V2]
    let calls:[GridCall]
    var title:String {east ? "East first":"West first"}

    static func gateID(_ index:Int,_ east:Bool)->String {
        "fifteen/"+(east ? "E":"W")+String(index+1)
    }
    init(_ w:Network,_ east:Bool) {
        self.east=east
        let v=east ? "v7":"v5",far=east ? "v5":"v7"
        let out=east ? "e":"w",over=east ? "w":"e"
        // H6 is also the crossing between the two loops of the figure eight.
        // Its second passage is free and does not earn a second split.
        let visits=[
            ("h6",out),(v+"h6","n"),(v+"h5","n"),(v+"h4",over),
            ("h4",over),(far+"h4","s"),(far+"h5",out),("h5","s"),
            ("h6",over),(far+"h6","s"),(far+"h7","s"),(far+"h8",out),
            ("h8",out),(v+"h8","n"),(v+"h7",over),("h7","n")]
        var trip=Route()
        var sites=[Site](),marks=[Float](),rings=[String]()
        func leg(_ a:String,_ b:String)->Road {
            let lane=w.links[a]!.first{w.head($0)==b}!
            let road=w.roads[lane.id]
            trip.add(lane,road)
            return road
        }
        var turns=[GridCall]()
        var tail="h7n"
        var entry="s"
        let compass=["s","w","n","e"]
        for (id,exit) in visits {
            _=leg(tail,id+entry)
            let at=trip.meters-Self.startAt
            let shared=rings.contains(id)
            var arm=entry,exits=0
            repeat {
                let next=compass[(compass.firstIndex(of:arm)!+1)%4]
                let road=leg(id+arm,id+next)
                if arm==entry && !rings.contains(id) {
                    let m=road.sample(road.meters*0.5)
                    let highway=id.count==2 ? "V6":id.prefix(2).uppercased()
                    let horizontal=id.suffix(2).uppercased()
                    let name=String(format:"%02d",sites.count+1)+"  "+highway+" / "+horizontal
                    let key=Self.gateID(sites.count,east)
                    sites.append(Site(id:key,type:.record,title:name,p:m.p,yaw:yawOf(m.f),story:Self.job))
                    marks.append(trip.meters-road.meters*0.5-Self.startAt)
                    rings.append(id)
                }
                let junction=id+next
                if w.links[junction]?.contains(where:{!w.roads[$0.id].ring})==true {exits+=1}
                arm=next
            } while arm != exit
            let label=exit=="w" || exit=="e" ? id.suffix(2).uppercased():(id.count==2 ? "V6":id.prefix(2).uppercased())
            let name=["n":"North","e":"East","s":"South","w":"West"][exit]!
            turns.append(GridCall(enter:at,depart:trip.meters-Self.startAt,exit:exits,road:label,compass:name,shared:shared))
            tail=id+exit
            entry=compass[(compass.firstIndex(of:exit)!+2)%4]
        }
        precondition(tail=="h7n" && sites.count==Self.count && Set(rings).count==Self.count)
        let total=trip.meters
        let last=leg(tail,"h6s")
        let line=last.sample(Self.startAt,offset:-last.style.lane)
        gantry=line.p+right(line.f)*(last.style.lane-Self.halfSpan)
        start=Site(id:Self.key,type:.sprint,title:"Grid fifteen",p:line.p,yaw:yawOf(line.f),story:Self.job)
        sites.append(Site(id:Self.gateID(Self.count,east),type:.record,title:"V6  /  Finish",p:line.p,yaw:yawOf(line.f),story:Self.job))
        marks.append(total)
        var linework=[V2]()
        for d in stride(from:Float(0),to:total,by:3) {
            linework.append(w.sample(trip,Self.startAt+d).p)
        }
        linework.append(line.p)
        trace=linework;calls=turns
        centres=rings.map { id in w.circles.first(where:{$0.id==id})!.center }
        route=trip;gates=sites;roundabouts=rings;distances=marks;length=total
    }
    // Search only the leg currently being run. Two different arcs cross H6
    // and the second visit must never drag the player back to the first.
    func progress(_ p:V2,_ beam:Int)->(index:Int,miss:Float) {
        let start=beam==0 ? 0:max(0,Int(distances[beam-1]/3)-2)
        let end=min(trace.count-1,Int(distances[beam]/3)+1)
        var best=Float.infinity,pick=start
        for i in start...end {
            let d=distance_squared(trace[i],p)
            if d<best {best=d;pick=i}
        }
        return (pick,sqrt(best))
    }
    // A plane sweep catches a fast crossing between two simulation ticks.
    // Only the named, forward-facing gate can count. Taking a different
    // entrance or missing an exit costs time but never locks the player out.
    func crosses(_ index:Int,_ a:V2,_ b:V2,_ facing:V2)->Bool {
        guard gates.indices.contains(index) else {return false}
        let gate=gates[index]
        let axis=dir(gate.yaw)
        let before=dot(a-gate.p,axis),after=dot(b-gate.p,axis)
        guard before<0,after>=0,dot(axis,facing)>0.35 else {return false}
        let crossing=lerp(a,b,-before/(after-before))
        let side=dot(crossing-gate.p,right(axis))
        return index==Self.count ? (-3.1...4.6).contains(side):abs(side)<5.3
    }
}
extension Catalog {
    func course(_ east:Bool)->GridCourse {grid[east ? 1:0]}
    func timeBeams() {
        // Keep the timing line out of the procedural lot reservation order.
        grid=[GridCourse(world,false),GridCourse(world,true)]
        GridCourse.clearArch(&vehicles)
        for side:Float in [-1,1] {
            let p=grid[0].gantry+V2(GridCourse.halfSpan*side,0)
            addWall(OBB(p,V2(0.69,0.92)),5.15,contactY(p))
        }
        for m in [grid[0].start]+grid[0].gates+grid[1].gates {
            lookup[m.id]=markers.count
            markers.append(m)
        }
    }
}
