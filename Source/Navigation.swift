import Foundation
import simd

struct NavPath {
    var water:[V2]=[]
    var points:[V2]=[]
    var distance:Float=0
    var choice:String=""
    var target=V2.zero
    var code:String=""
    var tip:String=""
    var turn:Float=0
    var next:Float=0
    var lastStart=V2(repeating: .infinity)
    var cooldown:Float=0
    mutating func update(_ world:Network,_ from:V2,_ at:V2,_ name:String,_ delta:Float,stand:BusStand?=nil,heading:V2?=nil) {
        cooldown-=delta
        if name==choice && length_squared(target-at)<1 && (cooldown>0 || distance_squared(lastStart,from)<7){return}
        choice=name;lastStart=from;target=at;cooldown=0.45;points=[from];next=0;turn=0
        if stand==nil && fishQuay(world,from,at,name) {return}
        let facing=stand.map{dot($0.forward,heading ?? $0.forward)>0.3} ?? true
        if simd_distance(from,at)<28 && facing {
            points.append(at);distance=simd_distance(from,at);next=distance
            tip="Destination";code="ON SITE";return
        }
        if village(world,from,at,name) {return}
        let a=world.nearest(from,extended:true),b=world.nearest(at,extended:true)
        guard a.id>=0 && b.id>=0 else {points.append(at);return}
        var best=Float.infinity, route=[(LaneRef,Float,Float)]()
        let first=world.roads[a.id],last=world.roads[b.id]
        // A service must approach its final flag with the doors on the
        // nearside. Reversing an ordinary civilian route can miss the stop.
        let entry=stand.flatMap{stop in stop.lane.id==b.id ? stop.lane:nil}
        let forward=heading.map{dot(a.f,$0)}
        let leaving=forward.flatMap{abs($0)>0.45 && !first.ring ? $0<0:nil}
        let direct=entry.map{$0.reverse==(b.along<a.along) && facing} ?? true
        if direct && a.id==b.id && (a.along<=b.along || !first.ring) {
            let rev=b.along<a.along
            best=abs(b.along-a.along)/first.style.limit
            route=[(LaneRef(id:a.id,reverse:rev),rev ? first.meters-a.along:a.along,rev ? first.meters-b.along:b.along)]
        } else {
            for ra in (first.ring ? [false]:[false,true]) where leaving==nil || ra==leaving {
                for rb in (last.ring ? [false]:[false,true]) where entry==nil || rb==entry?.reverse {
                    let f=LaneRef(id:a.id,reverse:ra),l=LaneRef(id:b.id,reverse:rb)
                    let fs=ra ? first.meters-a.along:a.along,ls=rb ? last.meters-b.along:b.along
                    var cost=(first.meters-fs)/first.style.limit+ls/last.style.limit
                    guard cost<best else {continue}
                    let start=world.head(f),end=world.tail(l)
                    let constrained=entry==nil ? nil:world.route(start,end,avoid:[a.id,b.id])
                    guard let r=constrained ?? world.route(start,end) else {continue}
                    var test=[(f,fs,first.meters)]
                    for edge in r.lanes {
                        let road=world.roads[edge.id]
                        cost+=road.meters/road.style.limit
                        test.append((edge,0,road.meters))
                    }
                    test.append((l,0,ls))
                    if cost<best {best=cost;route=test}
                }
            }
        }
        code=first.code
        tip="Continue"
        distance=a.dist+b.dist
        var along=a.dist,roundStart:Float?,before:V2?
        var prev:V2?
        for (ref,s,e) in route {
            let road=world.roads[ref.id]
            if road.ring && roundStart==nil {roundStart=along;before=prev}
            if !road.ring && next<=0 {
                let f=road.sample(s,reverse:ref.reverse).f
                if let start=roundStart {
                    let a=angle(yawOf(f)-yawOf(before ?? f))
                    next=max(0.01,start);turn=a
                    tip=abs(a)<0.69 ? "At circle, straight":a>0 ? "At circle, right":"At circle, left"
                    code=road.code
                } else if let prev,along>3 {
                    let a=angle(yawOf(f)-yawOf(prev))
                    if abs(a)>0.66 {tip=a>0 ? "Turn right":"Turn left";next=along;turn=a;code=road.code}
                }
                prev=road.sample(e,reverse:ref.reverse).f
            }
            distance+=max(0,e-s)
            if along<10000 {
                let pitch:Float=road.ring ? 3:along<280 ? 6:along<900 ? 14:52
                let qty=max(1,Int(ceil((e-s)/pitch)))
                for i in 0...qty {
                    let t=mix(s,e,Float(i)/Float(qty))
                    let left:Float
                    if ref==entry,let stand {left=mix(stand.edge-1.58,road.style.lane,ease(4,33,e-t))}
                    else {left=road.style.lane}
                    let pt=road.sample(t,reverse:ref.reverse,offset:-left).p
                    if distance_squared(pt,points.last!)>0.3 {points.append(pt)}
                }
            }
            along+=e-s
        }
        if distance<10000 {points.append(at)}
        if next<=0 || distance<next {next=distance;tip="Destination";turn=0}
    }
    private mutating func village(_ world:Network,_ from:V2,_ at:V2,_ name:String)->Bool {
        typealias B=FirthBank
        let start=B.onDrive(from),end=B.onDrive(at)
        if start==nil && end==nil {return false}
        var trunk=NavPath()
        if let start,let end {
            points+=B.lane(start.along,end.along)+[at]
            distance=abs(end.along-start.along)+simd_distance(end.centre,at)
            next=distance;tip="Destination";code="FERRY ROAD"
        } else if let end {
            trunk.update(world,from,B.mouth,name,0)
            if trunk.distance<10000 {points=trunk.points+B.lane(0,end.along)+[at]}
            else {points=trunk.points}
            distance=trunk.distance+end.along+simd_distance(at,end.centre)
            if trunk.tip=="Destination" || trunk.distance<65 {
                let along=trunk.points.last(where:{distance_squared($0,B.mouth)>sq(4)}) ?? from
                turn=angle(yawOf(B.bank[0].f)-yawOf(B.mouth-along))
                next=max(1,trunk.distance);tip=turn>0 ? "Turn right":"Turn left";code="FERRY ROAD"
            } else {tip=trunk.tip;next=trunk.next;turn=trunk.turn;code=trunk.code}
        } else if let start {
            trunk.update(world,B.mouth,at,name,0)
            points+=B.lane(start.along,0)+trunk.points
            distance=start.along+trunk.distance
            let leaving=trunk.points.first(where:{distance_squared($0,B.mouth)>sq(4)}) ?? at
            turn=angle(yawOf(leaving-B.mouth)-yawOf(-B.bank[0].f))
            next=start.along;tip=turn>0 ? "Turn right":"Turn left";code="A9"
        }
        return true
    }
}
func metric(_ dist:Float)->String {
    if !dist.isFinite {return "—"}
    return dist>=1000 ? String(format:"%.1f km",dist/1000):"\(Int(max(0,dist))) m"
}
func duration(_ t:Float)->String {String(format:"%d:%02d",Int(t)/60,Int(t)%60)}

extension Game {
    func pin(_ p:V2) -> Bool {
        guard state.job==nil,state.ride==nil,state.blackbird?.order==nil else {return false}
        let hit=world.nearest(p,extended:true)
        guard hit.id>=0,world.sameLand(hit.pos,state.pos),hit.dist<1200 else {return false}
        state.pin=FirthBank.onDrive(p)?.centre ?? hit.pos
        target("@pin")
        return true
    }
}
