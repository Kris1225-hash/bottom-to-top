import Foundation
import simd

/// Public lane choices and the last metres of each Lot 47 doorway. Path
/// points are only targets for the pilot. Traffic and tyre motion remain
/// on the game's existing network and physics.
enum LotWay {
    enum Course {
        case truro(FishQuay.End)
        case trunk
        case paradeAfter(Stop)
        case scenic
        case quay
        case halfBoard
        case halfBoardFromQuay
    }
    enum Stop:String {case parade, clayVerge, cathedralVerge, quayPocket, quayBay, camp, turn}
    enum Destination {case harbourParade, halfBoard}
    struct Point {let p:V2,s:Float;var pace:Float}
    struct GiveWay {
        let hold,clear:Float
        var shared=false
        var turnaround=false
        var entry:Float?
    }
    struct Leg {
        var line=[Point]()
        var giveWay=[GiveWay]()
        var backwards=false
        var stop:Stop?
        var wait=false
        var finalYaw:Float?
        var end:V2 {line.last!.p}
        var length:Float {line.last?.s ?? 0}
        var sign:Float {backwards ? -1:1}

        mutating func mark(_ p:V2,_ pace:Float) {
            guard let a=line.last else {line.append(Point(p:p,s:0,pace:pace));return}
            let d=distance(p,a.p)
            guard d>0.007 else {return}
            let n=max(1,Int(ceil(d/0.47)))
            for i in 1...n {
                let t=Float(i)/Float(n)
                line.append(Point(p:lerp(a.p,p,t),s:a.s+d*t,pace:pace))
            }
        }
        mutating func bend(_ to:V2,_ a:V2,_ b:V2,_ handles:V2,_ pace:Float) {
            let p=end,q=p+a*handles.x,r=to-b*handles.y
            for i in 1...34 {
                let u=Float(i)/34,v=1-u
                mark(p*(v*v*v)+q*(3*v*v*u)+r*(3*v*u*u)+to*(u*u*u),pace)
            }
        }
        mutating func cap() {
            let last=line.count-1
            if stop != nil {line[last].pace=0}
            for i in (0..<last).reversed() {
                let a=line[max(0,i-5)],m=line[i],b=line[min(last,i+5)],n=line[i+1]
                if a.s<m.s && m.s<b.s {
                    let curve=abs(angle(yawOf(b.p-m.p)-yawOf(m.p-a.p)))/max(0.43,(b.s-a.s)*0.50)
                    line[i].pace=min(m.pace,sqrt(3.7/max(0.003,curve)))
                }
                line[i].pace=min(line[i].pace,sqrt(sq(n.pace)+7.9*(n.s-m.s)))
            }
        }

        func sample(_ s:Float)->(p:V2,f:V2,pace:Float) {
            let t=clamp(s,0,length)
            var a=0,b=line.count-1
            while a+1<b {
                let m=(a+b)/2
                if line[m].s>t {b=m} else {a=m}
            }
            let p=line[a],q=line[b]
            let u=sat((t-p.s)/max(0.0001,q.s-p.s))
            return (lerp(p.p,q.p,u),unit(q.p-p.p),mix(p.pace,q.pace,u))
        }
    }

    struct Route {
        let legs:[Leg]
        let roads:[String]
        let firstPublicMetres:Float
        var metres:Float {legs.reduce(0){$0+$1.length}}
        var points:[V2] {legs.flatMap{$0.line.map(\.p)}}
    }

    private static let clayStation:Float=109.5
    private static let circleRadius:Float=5.95
    private static let cathedralStation:Float=35
    private static let cathedralOffset:Float = -7.88
    private static let tinGuide:[V2]=[V2(-1.72,-13.75),V2(-2.67,-11.18)]
    private static let quarryBayYaw:Float=pi/2
    private static let fishReverse=V2(470.93,998.30)

    static func plan(_ g:Game,_ course:Course,pauses:Set<Stop> = [])->Route? {
        guard let parade=g.catalog.harbourStop,let camp=g.catalog.halfBoard else {return nil}
        let w=g.world
        func via(_ nodes:[String])->[LaneRef]? {
            var out=[LaneRef]()
            for (a,b) in zip(nodes,nodes.dropFirst()) {
                guard let lane=w.links[a]?.first(where:{w.head($0)==b}) else {return nil}
                out.append(lane)
            }
            return out
        }
        func leg(_ at:V2,_ pace:Float=6.4)->Leg {
            var l=Leg();l.mark(at,pace);return l
        }
        func finish(_ path:inout Leg,_ stop:Stop,_ yaw:Float) {
            path.stop=stop;path.finalYaw=yaw;path.wait=pauses.contains(stop)
        }
        var out=[Leg](),used=[LaneRef]()
        var firstPublic:Float=0
        switch course {
        case .trunk:
            return plan(g,.truro(.west),pauses:pauses)
        case let .paradeAfter(stop):
            guard let mark=verge(g.catalog,stop) else {return nil}
            var a=leg(mark.pose.p,4.5)
            let lanes:[LaneRef]?,start:Float
            if stop == .clayVerge {
                lanes=via(["clay0","truroe","truros","trurow","truron","truroe","clay0"])
                start=turningBay(g,mark.lane,mark.pose,&a)
            } else {
                lanes=via(["carland","truron","truroe","clay0"])
                pullOut(g,mark.lane,mark.pose.s,mark.pose,&a)
                start=mark.pose.s+21
            }
            guard let lanes else {return nil}
            firstPublic=a.length
            publicRoads(g,lanes,start,parade.vanStation-23.9,&a)
            paradeArrival(g,parade,&a)
            finish(&a,.parade,parade.van.yaw);out=[a];used=lanes
        case let .truro(end):
            let east=end == .east
            let names=east ? ["quay0","quay1","quay2","quay3","truroe","clay0"]:
                ["quay1","quay0","penryn","truros","trurow","truron","truroe","clay0"]
            guard let lanes=via(names) else {return nil}
            let (l,s)=fishDeparture(g,end,lanes[0])
            var a=l
            firstPublic=a.length
            publicRoads(g,lanes,s,parade.vanStation-23.9,&a)
            paradeArrival(g,parade,&a)
            finish(&a,.parade,parade.van.yaw);out=[a];used=lanes
        case .scenic:
            guard let lanes=via(["truroe","clay0","clay1","clay2","bodmin","carland","truron","truroe","clay0"]) else {return nil}
            var a=leg(parade.van.p,4.65)
            paradeDeparture(g,parade,&a)
            firstPublic=a.length
            let clay=w.roads[parade.road.id]
            let clayAt=clay.sample(clayStation,offset:clay.style.lane-2*circleRadius)
            var start=parade.vanStation+21
            if pauses.contains(.clayVerge) {
                publicRoads(g,[parade.road],start,clayStation-21,&a)
                pullIn(g,parade.road,clayStation,clayAt,&a)
                finish(&a,.clayVerge,yawOf(clayAt.f));out.append(a)
                a=leg(clayAt.p,4.7)
                pullOut(g,parade.road,clayStation,clayAt,&a)
                start=clayStation+21
            }
            if pauses.contains(.cathedralVerge) {
                publicRoads(g,Array(lanes.prefix(6)),start,cathedralStation-21,&a)
                let ref=lanes[5],r=w.roads[ref.id],at=r.sample(cathedralStation,reverse:ref.reverse,offset:cathedralOffset)
                pullIn(g,ref,cathedralStation,at,&a)
                finish(&a,.cathedralVerge,yawOf(at.f));out.append(a)
                a=leg(at.p,4.7)
                pullOut(g,ref,cathedralStation,at,&a)
                publicRoads(g,Array(lanes.suffix(3)),cathedralStation+21,parade.vanStation-23.9,&a)
            } else {
                publicRoads(g,lanes,start,parade.vanStation-23.9,&a)
            }
            paradeArrival(g,parade,&a)
            finish(&a,.parade,parade.van.yaw);out.append(a);used=lanes
        case .quay,.halfBoard:
            let clay=w.roads[parade.road.id],ref=parade.road
            var a=leg(parade.van.p,4.7)
            paradeDeparture(g,parade,&a)
            firstPublic=a.length
            publicRoads(g,[ref],parade.vanStation+21,clayStation-21,&a)
            let at=clay.sample(clayStation,reverse:ref.reverse,offset:clay.style.lane-2*circleRadius)
            pullIn(g,ref,clayStation,at,&a)
            finish(&a,.turn,yawOf(at.f));out.append(a)
            let isQuay:Bool
            if case .quay=course {isQuay=true} else {isQuay=false}
            let names=isQuay ? ["clay0","truroe","truros","penryn","quay0","quay1"]:
                ["clay0","truroe","truros","penryn","helstonn","helstone","helstons","downs","tin0"]
            guard let arms=via(names) else {return nil}
            a=leg(at.p,3.6)
            let start=turningBay(g,ref,at,&a)
            if isQuay {
                let branch=FishQuay.west
                let s=branch.mouth.station-9
                publicRoads(g,arms,start,s,&a)
                fishArrival(g,branch,arms.last!,s,&a)
                finish(&a,.quayPocket,quarryBayYaw);out.append(a)
                var park=leg(fishReverse,1.94)
                park.backwards=true
                for i in 1...23 {park.mark(lerp(fishReverse,FishQuay.bays[1],Float(i)/23),1.94)}
                finish(&park,.quayBay,quarryBayYaw);out.append(park)
            } else {
                publicRoads(g,arms,start,camp.approach.roadDistance-31,&a)
                campArrival(g,camp,&a)
                finish(&a,.camp,camp.vanBay.yaw);out.append(a)
            }
            used=[ref]+arms
        case .halfBoardFromQuay:
            guard let roads=via(["quay1","quay0","penryn","helstonn","helstone","helstons","downs","tin0"]) else {return nil}
            let (line,s)=fishDeparture(g,.west,roads[0])
            var a=line
            firstPublic=a.length
            publicRoads(g,roads,s,camp.approach.roadDistance-31,&a)
            campArrival(g,camp,&a)
            finish(&a,.camp,camp.vanBay.yaw);out=[a];used=roads
        }
        for i in out.indices {
            out[i]=aroundParked(g,out[i])
            out[i].cap()
        }
        return Route(legs:out,roads:used.map{w.roads[$0.id].code},firstPublicMetres:firstPublic)
    }

    static func verge(_ c:Catalog,_ stop:Stop)->(lane:LaneRef,pose:RoadSample)? {
        let w=c.world
        switch stop {
        case .clayVerge:
            guard let ref=c.harbourStop?.road else {return nil}
            let r=w.roads[ref.id]
            return (ref,r.sample(clayStation,reverse:ref.reverse,offset:r.style.lane-2*circleRadius))
        case .cathedralVerge:
            guard let ref=w.links["carland"]?.first(where:{w.head($0)=="truron"}) else {return nil}
            return (ref,w.roads[ref.id].sample(cathedralStation,reverse:ref.reverse,offset:cathedralOffset))
        default:return nil
        }
    }

    /// Kept clear between the bumper and the stage marks for the tailgate
    /// scene. This is a testable area behind any stopped Parcel.
    static func rearStage(_ p:V2,_ yaw:Float)->OBB {
        let centre=p-dir(yaw)*(Vehicle.van.length*0.5+1.48)
        return OBB(centre,V2(2.50,2.70),yaw)
    }

    static func rearClear(_ g:Game)->Bool {
        let stage=rearStage(g.state.pos,g.state.yaw)
        let c=g.catalog,w=g.world
        let horizontal=stage.r*stage.half.x,long = -right(stage.r)*stage.half.y
        let probes=[stage.p,stage.p-horizontal-long,stage.p+horizontal-long,stage.p-horizontal+long,stage.p+horizontal+long]
        guard probes.allSatisfy({
            w.edgeDistance($0)>0.24 && !g.floorHazard($0) &&
                c.clearForFoot($0,0.31) && length_squared(c.countryCollision($0,0.31))<0.001
        }) else {return false}
        let height=probes.map{c.contactY($0)}
        guard height.max()!-height.min()!<0.50 else {return false}
        if let coach=c.harbourStop?.coach.box,stage.penetration(coach)>0.015 {return false}
        return !g.state.parked.contains{$0.onStreet && stage.penetration($0.box)>0.015}
    }

    private static func publicRoads(_ g:Game,_ lanes:[LaneRef],_ from:Float,_ to:Float,_ path:inout Leg) {
        let w=g.world
        var start=from
        for (i,ref) in lanes.enumerated() {
            let road=w.roads[ref.id],sample=g.carSample(ref,start)
            let actor=Traffic(ref:ref,s:start,speed:9,wanted:0.9,p:sample.p,yaw:yawOf(sample.f),model:.van,color:0,lane:0)
            let after=i+1<lanes.count ? g.junction(actor,lanes[i+1]):nil
            let end=after?.start ?? to
            let pace:Float
            switch road.style {
            case .quay:pace=16.8
            case .ring:pace=8.35
            case .trail:pace=12.2
            case .urban:pace=15.0
            case .lane:pace=16.0
            default:pace=20.3
            }
            // The A390's westbound lane crosses the outgoing harbour
            // lane before either road reaches Truro's roundabout node.
            let sharedApproach=w.head(ref)=="truroe" && road.style == .primary
            var hold:Float?,sharedStart:Float?,sharedEnd:Float?
            for s in stride(from:start,to:max(start,end),by:0.66) {
                path.mark(g.carSample(ref,s).p,pace)
                let remaining=road.meters-s
                if let after,after.yields,hold==nil,remaining<=after.hold+0.45 {hold=path.length}
                if sharedApproach {
                    if sharedStart==nil,remaining<=46 {sharedStart=path.length}
                    if sharedEnd==nil,remaining<=10.5 {sharedEnd=path.length}
                }
            }
            path.mark(g.carSample(ref,end).p,pace)
            if let after {
                let lineStart=path.length
                for p in after.line {path.mark(p.p,max(4.5,min(pace,after.cap)))}
                let arms=w.links[w.head(ref),default:[]].count
                let bends=dot(after.line.first!.f,after.line.last!.f)<0.84
                if let sharedStart,let sharedEnd {
                    path.giveWay.append(GiveWay(hold:sharedStart,clear:sharedEnd,shared:true,entry:sharedStart+6.7))
                }
                if after.roundabout || (arms>2 && (after.yields || bends)) {
                    let setback:Float=after.roundabout ? 0.45:2.85
                    let wait=hold ?? max(0,lineStart-setback)
                    path.giveWay.append(GiveWay(hold:wait,clear:path.length+3.6,
                                                entry:max(wait,lineStart-0.8)))
                }
                start=after.finish
            }
        }
    }

    private static func fishDeparture(_ g:Game,_ end:FishQuay.End,_ ref:LaneRef)->(Leg,Float) {
        let east=end == .east,access=east ? FishQuay.east:FishQuay.west
        let exit=Array(access.track.dropFirst(2).reversed())
        func uphill(_ q:RoadSample)->V2 {q.p+right(q.f)*1.30}
        var l=Leg(),bay=FishQuay.bays[1]
        l.mark(bay,5.65);bay+=V2(1.42,0);l.mark(bay,5.65)
        let eastHead=FishQuay.east.track.last!
        l.bend(uphill(eastHead),V2(1,0),-eastHead.f,V2(4.82,3.75),5.8)
        if !east {
            // Across the north apron, with the net loft to the west and
            // the shed to the south of the swing.
            l.bend(V2(453.55,1011.60),-eastHead.f,V2(-1,0),V2(6.1,5.4),6.1)
            l.mark(V2(417.15,1011.6),8.9)
            l.bend(V2(403.54,1005.24),V2(-1,0),V2(-0.28,-0.96),V2(6.35,6.2),6.0)
            l.bend(uphill(exit[0]),V2(-0.28,-0.96),-exit[0].f,V2(5.8,5.4),5.8)
        }
        for q in exit {l.mark(uphill(q),7.1)}
        let road=g.world.roads[ref.id],s=east ? access.mouth.station:road.meters-access.mouth.station
        let merge=g.carSample(ref,s+8.65)
        let start=l.length
        l.bend(merge.p,-exit.last!.f,merge.f,V2(7.55,6.90),6.7)
        l.giveWay.append(GiveWay(hold:start+1.90,clear:l.length+3.8))
        return (l,merge.s)
    }

    private static func fishArrival(_ g:Game,_ access:FishQuay.Access,_ ref:LaneRef,_ start:Float,_ path:inout Leg) {
        let q=access.track[2],on=g.carSample(ref,start)
        func down(_ s:RoadSample)->V2 {s.p-right(s.f)*1.30}
        path.bend(down(q),on.f,q.f,V2(6.95,7.6),6.35)
        // Return via Penryn A39 and the west drive. The two public arms
        // east of Truro's circle run side by side, which is a poor place
        // to ask a returning Parcel to swing through the waiting traffic.
        let deckEntry=access.track.dropFirst(3).dropLast()
        for x in deckEntry {path.mark(down(x),7.0)}
        let last=deckEntry.last!
        let arc=V2(403.63,path.end.y+5.38)
        path.bend(arc,last.f,V2(0,1),V2(2.95,3.15),5.35)
        path.mark(V2(arc.x,1005.55),5.65)
        path.bend(V2(416.67,1012.22),V2(0,1),V2(1,0),V2(7.25,5.1),6.15)
        path.mark(V2(453.65,1012.22),8.5)
        path.bend(V2(465.55,1003.68),V2(1,0),V2(0,-1),V2(5.6,6.0),5.3)
        path.bend(fishReverse,V2(0,-1),V2(1,0),V2(2.97,2.97),4.35)
    }

    private static func pullPath(_ g:Game,_ ref:LaneRef,_ at:Float,_ spot:RoadSample,
                                 _ extent:Float,_ leaving:Bool,_ path:inout Leg) {
        let n=Int(ceil(extent/0.36))
        for i in 0...n {
            let d=extent*Float(leaving ? i:i-n)/Float(n)
            let lane=g.carSample(ref,at+d)
            let p=lerp(spot.p+spot.f*d,lane.p,ease(0,extent,abs(d)))
            path.mark(p,mix(4.8,9.1,ease(0,extent,abs(d))))
        }
    }

    private static func pullIn(_ g:Game,_ ref:LaneRef,_ at:Float,_ spot:RoadSample,_ path:inout Leg) {
        pullPath(g,ref,at,spot,21,false,&path)
    }

    private static func pullOut(_ g:Game,_ ref:LaneRef,_ at:Float,_ spot:RoadSample,_ path:inout Leg) {
        let start=path.length
        pullPath(g,ref,at,spot,21,true,&path)
        path.giveWay.append(GiveWay(hold:start+6.10,clear:path.length+2.4))
    }

    private static func paradeArrival(_ g:Game,_ stop:HarbourStop,_ path:inout Leg) {
        let at=RoadSample(p:stop.van.p,f:dir(stop.van.yaw),s:stop.vanStation)
        pullPath(g,stop.road,stop.vanStation,at,23.9,false,&path)
    }

    private static func paradeDeparture(_ g:Game,_ stop:HarbourStop,_ path:inout Leg) {
        pullOut(g,stop.road,stop.vanStation,RoadSample(p:stop.van.p,f:dir(stop.van.yaw),s:stop.vanStation),&path)
    }

    private static func turningBay(_ g:Game,_ ref:LaneRef,_ at:RoadSample,_ path:inout Leg)->Float {
        let rightward=right(at.f),start=path.length
        for i in 1...32 {
            let turn=Float(i)*pi/32
            let p=at.p+(at.f*sin(turn)+rightward*(1-cos(turn)))*circleRadius
            path.mark(p,4.5)
        }
        let r=g.world.roads[ref.id]
        let s=r.meters-clayStation+7.6
        let line=g.carSample(ref.flipped,s)
        path.bend(line.p,-at.f,line.f,V2(2.4,2.4),5.35)
        path.giveWay.append(GiveWay(hold:start,clear:path.length+4.1,turnaround:true,entry:start+3.2))
        return s
    }

    private static func campArrival(_ g:Game,_ camp:HalfBoard,_ path:inout Leg) {
        let points=camp.approach.points
        // Use the measured Old Tin Road sweep published by Half Board.
        for p in points {path.mark(p,5.25)}
        for x in tinGuide {path.mark(camp.point(x.x,x.y),4.3)}
        path.mark(camp.vanBay.p,3.5)
    }

    /// Keep the lane where we can. Some original lay-bys contain a car
    /// close to a curve. A shallow offset through the available asphalt
    /// is enough for the Parcel without moving those saved vehicles.
    private static func aroundParked(_ g:Game,_ source:Leg)->Leg {
        let w=g.world
        var route=source
        let boxes=g.state.parked.filter(\.onStreet).map(\.box)
        for park in boxes where (990...1600).contains(park.p.y) && (-280...540).contains(park.p.x) {
            guard let near=route.line.min(by:{distance_squared($0.p,park.p)<distance_squared($1.p,park.p)}),
                  distance_squared(near.p,park.p)<sq(3.7),w.edgeDistance(near.p)<(-0.78) else {continue}
            let d=near.s,pose=route.sample(d)
            guard OBB(near.p,V2(2.44,5.90),yawOf(pose.f)).penetration(park)>0 else {continue}
            guard d>18 && d<route.length-20 && !route.giveWay.contains(where:{($0.hold-7...$0.clear+5).contains(d)}) else {continue}
            func amplitude(_ s:Float)->Float {ease(d-20.0,d-7.5,s)*(1-ease(d+6.6,d+20.0,s))}
            var choice:Float?
            for shift:Float in [2.78,2.28,1.8,3.45,-2.6] {
                let free=stride(from:d-15.9,through:d+17.35,by:0.6).allSatisfy { s in
                    let q=route.sample(s),p=q.p+right(q.f)*(shift*amplitude(s))
                    let b=OBB(p,V2(2.35,5.88),yawOf(q.f))
                    return w.edgeDistance(p)<(-0.91) && !boxes.contains{$0.penetration(b)>0} &&
                        g.catalog.clearForFoot(p,1.02)
                }
                if free {choice=shift;break}
            }
            guard let choice else {continue}
            var changed=Leg(backwards:route.backwards,stop:route.stop,wait:route.wait,finalYaw:route.finalYaw)
            var mapped=[Float]()
            for q in route.line {
                let a=amplitude(q.s),f=route.sample(q.s).f
                changed.mark(q.p+right(f)*(a*choice),a>0 ? min(q.pace,8.3):q.pace)
                mapped.append(changed.length)
            }
            changed.giveWay=route.giveWay.map {old in
                func move(_ s:Float)->Float {
                    let i=route.line.firstIndex(where:{$0.s>=s}) ?? mapped.count-1
                    if i==0 {return mapped[0]}
                    return mix(mapped[i-1],mapped[i],sat((s-route.line[i-1].s)/(route.line[i].s-route.line[i-1].s)))
                }
                return GiveWay(hold:move(old.hold),clear:move(old.clear),shared:old.shared,
                               turnaround:old.turnaround,entry:old.entry.map(move))
            }
            route=changed
        }
        return route
    }
}

extension LotWay {
    /// Vehicle navigation gets the same lane and final approach as the
    /// filmed drive. This is private guidance and creates no graph node.
    /// Call it for a Lot 47 destination, not for unrelated public traffic.
    static func navigation(_ g:Game,to destination:Destination)->NavPath? {
        let world=g.world,from=g.state.pos
        let ref:LaneRef,station:Float,title:String,code:String
        var tail=Leg()
        switch destination {
        case .harbourParade:
            guard let spot=g.catalog.harbourStop else {return nil}
            ref=spot.road;station=spot.vanStation-23.9;title=HarbourStop.address;code="A390"
            paradeArrival(g,spot,&tail)
        case .halfBoard:
            guard let spot=g.catalog.halfBoard else {return nil}
            ref=spot.approach.road;station=spot.approach.roadDistance-31;title="Half Board";code="OLD TIN RD"
            campArrival(g,spot,&tail)
        }
        guard tail.line.count>1 else {return nil}
        let mouth=g.carSample(ref,station)
        let endpoint=tail.end
        var nav=NavPath()
        let near=tail.line.indices.min {distance_squared(from,tail.line[$0].p)<distance_squared(from,tail.line[$1].p)} ?? 0
        let match=tail.sample(tail.line[near].s),nearby=distance(from,match.p)<5.4
        let heading=g.state.driving ? g.state.direction:nil
        if nearby && (heading.map {dot($0,match.f)>0.49} ?? true) {
            nav.points=[from]+tail.line[near...].map(\.p)
            nav.distance=distance(from,match.p)+tail.length-tail.line[near].s
            nav.next=nav.distance;nav.tip="Pull in";nav.code=code
        } else {
            let stand=BusStand(world,title,title,world.tail(ref),world.head(ref),station)
            // Fish Quay already has private exits, which precede the
            // directed approach when the public target is a long way off.
            let onQuay=FishQuay.surface(from) != nil
            nav.update(world,from,mouth.p,title,0,stand:onQuay ? nil:stand,heading:heading)
            guard !nav.points.isEmpty,nav.distance<10000 else {return nil}
            nav.points+=tail.line.dropFirst().map(\.p)
            if nav.tip=="Destination" {nav.tip="Pull in";nav.code=code}
            nav.distance+=tail.length
        }
        nav.target=endpoint;nav.choice=title;nav.lastStart=from
        return nav
    }
}

extension Game {
    /// Follow the signed private approach all the way to the service door.
    /// At the quay the general planner already has a pair of private exits.
    func lotGuidance(_ id:String,_ dt:Float)->Bool {
        guard let b=state.sale,state.driving,b.stage == .run || b.stage == .van || b.stage == .speaker || b.stage == .count else {return false}
        let target:LotWay.Destination
        if id == SaleRoom.bus {target = .harbourParade}
        else if id == SaleRoom.camp {target = .halfBoard}
        else {return false}
        if nav.choice==id {
            nav.cooldown-=dt
            if nav.cooldown>0 || distance_squared(nav.lastStart,state.pos)<7 {return true}
        }
        guard var path=LotWay.navigation(self,to:target) else {return false}
        path.choice=id;path.cooldown=0.45
        nav=path
        return true
    }
}
