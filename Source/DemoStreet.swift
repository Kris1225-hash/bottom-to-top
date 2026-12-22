import Foundation
import simd

/// The Day Ticket replay driver's public-road legs. Every turn uses a
/// sampled lane or a continuous curve through a real driveway.
struct DemoStreet {
    enum Leg {case loan,h6Apron,escape,escapeWest,anotherBlock,comfort}
    private struct Point {
        let p:V2
        let s:Float
        var cap:Float
    }
    private struct Route {
        var points=[Point]()
        var end:V2 {points.last!.p}
        var length:Float {points.last!.s}
        mutating func add(_ p:V2,_ pace:Float) {
            guard let prior=points.last else {points.append(Point(p:p,s:0,cap:pace));return}
            let length=distance(prior.p,p)
            guard length>0.012 else {return}
            let n=max(1,Int(ceil(length/0.46)))
            for i in 1...n {
                let u=Float(i)/Float(n)
                points.append(Point(p:lerp(prior.p,p,u),s:prior.s+length*u,cap:pace))
            }
        }
        mutating func bend(_ end:V2,_ a:V2,_ b:V2,_ reach:V2,_ pace:Float) {
            let from=self.end,first=from+a*reach.x,last=end-b*reach.y
            for i in 1...30 {
                let u=Float(i)/30,v=1-u
                add(from*(v*v*v)+first*(3*v*v*u)+last*(3*v*u*u)+end*(u*u*u),pace)
            }
        }
        mutating func speeds(_ stop:Bool) {
            if stop {points[points.count-1].cap=0}
            for i in (0..<points.count-1).reversed() {
                let a=points[max(0,i-3)],p=points[i],b=points[min(points.count-1,i+3)]
                let spacing=(distance(p.p,a.p)+distance(p.p,b.p))*0.5
                if spacing>0.16,a.s<p.s,p.s<b.s {
                    let turn=abs(angle(yawOf(b.p-p.p)-yawOf(p.p-a.p)))/max(0.42,spacing)
                    points[i].cap=min(points[i].cap,sqrt(4.3/max(0.002,turn)))
                }
                let next=points[i+1]
                points[i].cap=min(points[i].cap,sqrt(sq(next.cap)+8.8*(next.s-p.s)))
            }
        }
    }
    let leg:Leg
    private let route:Route
    private let stop:Bool
    private let h6Merge:Float?
    private struct TurnGate {let start,end:Float}
    private let northGate:TurnGate?
    private var northCommitted=false
    private var index=0,wait:Float=0
    private struct Pass {
        let start,merge,end,width:Float
        func offset(_ station:Float)->Float {width*ease(start,start+16,station)*(1-ease(merge,end,station))}
    }
    private var passing:Pass?
    private(set) var station:Float=0,finished=false,issue:String?
    var remaining:Float {route.length-station}
    var diagnostic:String {"\(leg) \(Int(station))/\(Int(route.length)) m"}

    init(_ g:Game,_ leg:Leg)throws {
        self.leg=leg
        let w=g.world,p=g.state.pos,f=g.state.direction
        var track=Route(),stop=false
        var mergeEnd:Float?
        var northTurn:TurnGate?
        func link(_ a:String,_ b:String)throws->LaneRef {
            guard let ref=w.links[a]?.first(where:{w.head($0)==b}) else {throw GameError.message("No replay road from \(a) to \(b)")}
            return ref
        }
        func walk(_ names:[String])throws->[LaneRef] {try zip(names,names.dropFirst()).map{try link($0,$1)}}
        func lane(_ ref:LaneRef,_ metres:Float)->RoadSample {g.carSample(ref,metres)}
        func station(_ ref:LaneRef,_ target:V2)->Float {
            let r=w.roads[ref.id],hit=w.nearest(target,extended:true)
            if hit.id==ref.id {return ref.reverse ? r.meters-hit.along:hit.along}
            return stride(from:0,through:r.meters,by:0.25).min{
                distance_squared(lane(ref,$0).p,target)<distance_squared(lane(ref,$1).p,target)
            } ?? 0
        }
        func traffic(_ ref:LaneRef)->Traffic {
            let p=lane(ref,0)
            return Traffic(ref:ref,s:0,speed:8,wanted:0.8,p:p.p,yaw:yawOf(p.f),model:.cairn,color:0,lane:0)
        }
        func append(_ refs:[LaneRef],_ first:Float,_ last:Float,fast:Bool) {
            var start=first
            for (n,ref) in refs.enumerated() {
                let road=w.roads[ref.id]
                let following=n+1<refs.count ? g.junction(traffic(ref),refs[n+1]):nil
                let end=following?.start ?? last
                let cap:Float=road.ring ? 9.6:fast ? (road.style == .avenue || road.code=="V8" ? 32:27):13.4
                for d in stride(from:start,to:max(start,end),by:0.65) {track.add(lane(ref,d).p,cap)}
                track.add(lane(ref,end).p,cap)
                if let turn=following {
                    let alignment=dot(turn.line.first!.f,turn.line.last!.f)
                    let through=fast && !road.ring && !w.roads[turn.to.id].ring && alignment>0.96
                    let corner=through ? min(cap,28):min(cap,turn.cap*1.13)
                    let before=track.length
                    for sample in turn.line {track.add(sample.p,corner)}
                    if leg == .escape && n==0 {northTurn=TurnGate(start:before-0.38,end:track.length+3.8)}
                    start=turn.finish
                }
            }
        }
        let h5=try link("v7h5e","canal3")
        let cutoff=station(h5,V2(5776,8832.5))
        switch leg {
        case .loan:
            let roads=try walk(["v7h5e","canal3","canal2","v7h6e"])
            let merge=station(roads[0],V2(5819.7,8832.5))
            let at=lane(roads[0],merge)
            track.add(p,3.8)
            track.bend(ComfortZone.point(0,-11),f,V2(0,-1),V2(5.47,4.93),5.1)
            track.add(V2(5812,8838.9),5.6)
            track.bend(at.p,V2(0,-1),at.f,V2(3.65,4.32),5.2)
            let turn=station(roads.last!,V2(5812.15,8617.6))
            append(roads,merge,turn,fast:false)
            let match=lane(roads.last!,turn)
            track.bend(MultiStorey.at(2.25,55.01),match.f,V2(0,-1),V2(3.84,3.61),4.9)
            track.add(MultiStorey.at(2.25,25.5),6.6)
            stop=true
        case .h6Apron:
            track.add(p,4.2)
            track.add(V2(VisitorPass.idealStop.x,8611.60),7.4)
            stop=true
        case .escape,.escapeWest:
            let west=leg == .escapeWest
            let viaEast=["v7h6e","canal2","canal3","canal4","v7h4e","v7h4s","v7h5n","v7h5e","canal3"]
            let viaWest=["canal2","v7h6e","v7h6s","v7h6w","v7h6n","v7h5s","v7h5w","v7h5n","v7h5e","canal3"]
            let roads=try walk(west ? viaWest:viaEast)
            let merge=station(roads[0],west ? V2(5794.37,8617.59):V2(5809.52,8622.41)),at=lane(roads[0],merge)
            track.add(p,5.4)
            if !west {track.add(V2(VisitorPass.idealStop.x,8613.36),5.9)}
            track.bend(at.p,V2(0,1),at.f,west ? V2(3.34,3.40):V2(4.65,4.70),5.9)
            mergeEnd=track.length+4.1
            append(roads,merge,cutoff,fast:true)
        case .anotherBlock:
            let roads=try walk(["v7h5e","canal3","canal4","v7h4e","v7h4s","v7h5n","v7h5e","canal3"])
            let start=station(h5,p)
            track.add(p,15.2)
            append(roads,start+0.5,cutoff,fast:true)
        case .comfort:
            let start=station(h5,p),cut=station(h5,V2(5803.15,8832.7))
            let a=lane(h5,start),corner=lane(h5,cut)
            track.add(p,8.5)
            track.add(a.p+a.f*0.65,8.5)
            append([h5],start+1.03,cut,fast:false)
            track.bend(V2(5812,8841.42),corner.f,V2(0,1),V2(4.9,4.87),5.8)
            track.add(V2(5812,8854.56),5.3)
            track.bend(ComfortZone.delivery,V2(0,1),V2(-1,0),V2(3.72,4.76),4.0)
            stop=true
        }
        track.speeds(stop)
        route=track;self.stop=stop;h6Merge=mergeEnd;northGate=northTurn
    }

    private func sample(_ metres:Float)->(p:V2,f:V2,cap:Float) {
        let pts=route.points,d=clamp(metres,0,route.length)
        var i=0,j=pts.count-1
        while i+1<j {let mid=(i+j)/2;if pts[mid].s<=d {i=mid}else{j=mid}}
        let a=pts[i],b=pts[j],u=(d-a.s)/max(0.001,b.s-a.s)
        return (lerp(a.p,b.p,u),unit(b.p-a.p),mix(a.cap,b.cap,u))
    }

    private func line(_ metres:Float)->(p:V2,f:V2,cap:Float) {
        let centre=sample(metres)
        guard let passing,metres>passing.start-0.80,metres<passing.end+0.80 else {return centre}
        let before=sample(metres-0.48),after=sample(metres+0.48)
        let a=before.p+right(before.f)*passing.offset(metres-0.48)
        let b=after.p+right(after.f)*passing.offset(metres+0.48)
        return (centre.p+right(centre.f)*passing.offset(metres),unit(b-a),centre.cap)
    }

    private func openPass(_ g:Game,_ speed:Float)->Pass? {
        let s=g.state,p=s.pos,f=s.direction,side=right(f)
        guard leg != .loan,leg != .comfort,s.law.level>0,speed>7.0 else {return nil}
        let hit=g.world.nearest(p)
        guard hit.id>=0,hit.edge < -0.4 else {return nil}
        let road=g.world.roads[hit.id]
        guard road.code=="V8",road.meters>143,!road.ring,abs(dot(hit.f,f))>0.96 else {return nil}
        let junction=dot(hit.f,f)>0 ? road.meters-hit.along:hit.along
        let traffic=g.traffic.filter{distance_squared($0.p,p)<sq(240)}
        guard let leader=traffic.compactMap({car -> (gap:Float,speed:Float)? in
            let delta=car.p-p,gap=dot(delta,f)
            guard car.ref.id==hit.id,dot(dir(car.yaw),f)>0.90,abs(dot(delta,side))<2.0,
                 gap>8,gap<44,car.speed<19.7 else {return nil}
            return (gap,car.speed)
        }).min(by:{$0.gap<$1.gap}) else {return nil}
        let cruise:Float=29.2
        let release=max(43,(leader.gap+9)*cruise/max(8,cruise-leader.speed))
        let total=release+19
        guard total<junction-15 && total<remaining-12 else {return nil}
        for car in traffic {
            let delta=car.p-p,gap=dot(delta,f),across=dot(delta,side)
            if dot(dir(car.yaw),f)<(-0.6),gap > -12,abs(across-road.style.lane*2)<4.8 &&
                gap<total+car.speed*(total/22)+28 {return nil}
        }
        for cop in s.law.cops {
            let delta=cop.p-p,across=dot(delta,side),ahead=dot(delta,f)
            if (1.5...7.8).contains(across),ahead > -12 && ahead<total+18 {return nil}
        }
        return Pass(start:station,merge:station+release,end:station+total,width:road.style.lane*2)
    }

    /// Test the whole turn from the give-way line while the bonnet is
    /// still outside either H6 lane. Once accepted the car crosses at a
    /// steady pace rather than stopping for the same traffic mid-turn.
    func h6Gap(_ g:Game)->Bool {
        guard let end=h6Merge else {return false}
        return streetGap(g,from:0,to:end)
    }

    private func streetGap(_ g:Game,from entry:Float,to end:Float)->Bool {
        guard let car=g.state.car else {return false}
        let start=sample(entry).p
        let cars=g.traffic.filter{distance_squared($0.p,start)<sq(122)}
        var probes=cars
        let heading=sample(entry).f
        let patrols=g.state.law.cops.filter{distance_squared($0.p,start)<sq(54) &&
            dot($0.p-start,heading)>2 && dot(dir($0.yaw),heading)<0.55}
        let walkers=g.people.filter{distance_squared($0.p,start)<sq(23)}
        let shape=V2(car.model.width+0.66,car.model.length+0.86)
        let dt:Float=0.22,v=clamp(g.state.speed,0,6)
        func advance(_ time:Float,_ acceleration:Float,_ cruise:Float)->Float {
            let ramp=min(time,max(0,cruise-v)/acceleration)
            return v*ramp+0.5*acceleration*sq(ramp)+cruise*(time-ramp)
        }
        for i in 1...25 {
            let time=Float(i)*dt
            // Bracket normal and damp pull-away and allow room for the
            // rear bumper until it has finished clearing the junction.
            let fast=entry+advance(time,5.2,6.15)+0.65
            let slow=max(entry,entry+advance(time,3.62,5.28)-0.48)
            if slow>end {break}
            let marks=stride(from:slow,through:min(end,fast),by:0.61).map { at -> OBB in
                let own=sample(at)
                return OBB(own.p,shape,yawOf(own.f))
            }
            for n in probes.indices {
                let traffic=cars[n]
                let speed=max(0,traffic.speed)
                let vehicle=g.advanceTraffic(&probes[n],dt*speed)
                let predicted=vehicle.p-right(vehicle.f)*traffic.shoulder
                let box=OBB(predicted,V2(traffic.model.width+0.76,traffic.model.length+1.25+time*0.38),yawOf(vehicle.f))
                if marks.contains(where:{$0.penetration(box)>0}) {return false}
            }
            for police in patrols {
                let at=police.p+dir(police.yaw)*police.speed*time
                let box=OBB(at,V2(Vehicle.patrol.width+0.70,Vehicle.patrol.length+1.08),police.yaw)
                if marks.contains(where:{$0.penetration(box)>0}) {return false}
            }
            for person in walkers {
                let at=person.p+dir(person.yaw)*person.strideSpeed*time
                if marks.contains(where:{$0.distanceTo(at)<0.57}) {return false}
            }
        }
        return true
    }

    /// Brake before a real leading car or a crossing vehicle. The cap is
    /// on input only; NPCs, patrols and traction run normally.
    private func trafficCap(_ g:Game,_ model:Vehicle,_ speed:Float,_ request:Float)->Float {
        let p=g.state.pos,horizon=max(9,speed*1.52+8)
        let cars=g.traffic.filter{distance_squared($0.p,p)<sq(horizon+22)}
        var cap=request
        let walkers=g.people.filter{distance_squared($0.p,p)<sq(horizon+11)}
        let playerSize=V2(model.width+0.43,model.length+0.52)
        for candidate in cars {
            var probe=candidate
            for i in 1...9 {
                let t=Float(i)*0.24,step=min(horizon,t*max(3,speed,request))
                let own=line(station+step)
                let latest=g.advanceTraffic(&probe,candidate.speed*0.24)
                let predicted=latest.p-right(latest.f)*candidate.shoulder
                let npc=OBB(predicted,V2(candidate.model.width+0.55,candidate.model.length+0.82),yawOf(latest.f))
                let box=OBB(own.p,playerSize,yawOf(own.f))
                // A leader moving between poses still occupies the same
                // wheel lane. Use the ordinary follow gap on straight roads.
                let ahead=dot(candidate.p-p,own.f)
                let same=dot(dir(candidate.yaw),own.f)>0.86 && abs(dot(candidate.p-own.p,right(own.f)))<2.25
                if same && ahead>0 && ahead<horizon+6 {
                    let gap=ahead-(candidate.model.length+model.length)*0.5
                    cap=min(cap,Traffic.following(gap,candidate.speed,speed))
                }
                if box.penetration(npc)>0.01 {
                    cap=min(cap,sqrt(12*max(0,step-2.20)))
                    break
                }
            }
        }
        for walker in walkers {
            let velocity=dir(walker.yaw)*walker.strideSpeed
            for i in 1...12 {
                let t=Float(i)*0.20,step=min(horizon,t*max(3,speed,request))
                let own=line(station+step)
                let body=OBB(own.p,playerSize,yawOf(own.f))
                if body.distanceTo(walker.p)<0.63 || body.distanceTo(walker.p+velocity*t)<0.68 {
                    cap=min(cap,sqrt(14*max(0,step-2.30)))
                    break
                }
            }
        }
        return cap
    }

    mutating func control(_ g:Game,_ dt:Float)->Control {
        let s=g.state
        guard let model=s.car?.model,!finished,issue==nil else {return Control(brake:stop)}
        let pts=route.points,last=pts.count-1
        var match:(Int,Float,Float)?
        for i in max(0,index-6)..<min(last,index+37) {
            let a=pts[i],b=pts[i+1],u=sat(dot(s.pos-a.p,b.p-a.p)/max(0.00001,length_squared(b.p-a.p)))
            let point=passing == nil ? lerp(a.p,b.p,u):line(mix(a.s,b.s,u)).p
            let error=length_squared(point-s.pos)+0.64*(1-dot(unit(b.p-a.p),s.direction))
            if error<(match?.2 ?? .infinity) {match=(i,mix(a.s,b.s,u),error)}
        }
        guard let (i,at,error)=match,error<sq(5.3) else {issue="lost the driving line";return Control(brake:true)}
        if at>station-0.38 {station=max(station,at);index=i}
        let speed=max(0,s.speed),remain=remaining
        if remain<(stop ? 0.34:1.15) && (!stop || speed<0.33) && distance(s.pos,route.end)<0.88 {
            finished=true
            return Control(brake:stop)
        }
        if let passing,station>passing.end {self.passing=nil}
        if let northGate,!northCommitted,station>northGate.start-2.2,
           streetGap(g,from:station,to:northGate.end) {northCommitted=true}
        let h6=station<(h6Merge ?? 0)
        let north=northCommitted && station<(northGate?.end ?? 0)
        let merging=h6 || north
        if passing==nil && !merging {passing=openPass(g,speed)}
        let target=line(station+0.20)
        let a=line(station+max(0.35,speed*0.17)-0.48),b=line(station+max(0.35,speed*0.17)+0.62)
        let curve=angle(yawOf(b.f)-yawOf(a.f))/max(0.70,length(b.p-a.p))
        let lateral=dot(s.pos-target.p,right(target.f))
        let yawError=angle(yawOf(target.f)-s.yaw-atan2(s.slide,max(1.6,speed))+atan2(-lateral,max(1.6,speed*0.56)))
        let want=speed*curve+3.0*yawError
        let available=model.steeringLimit(speed)*min(1,speed/7.5)*mix(0.84,1,1-s.wet*0.12)
        let steering=clamp(want/max(0.12,available),-1,1)
        var targetSpeed=sample(station+min(0.48,max(0,remain-0.22))).cap
        if stop {targetSpeed=min(targetSpeed,sqrt(8.1*max(0,remain-0.13)))}
        if let northGate,!northCommitted {targetSpeed=min(targetSpeed,sqrt(8.1*max(0,northGate.start-station-0.11)))}
        if !merging {
            let controlled=trafficCap(g,model,speed,targetSpeed)
            if speed>controlled+5.8 && controlled<targetSpeed-1.5 {
                return Control(steer:steering/1.45,brake:true)
            }
            targetSpeed=controlled
        }
        wait=speed<0.23 ? wait+dt:0
        if wait>28 {issue="stood still for 28 seconds";return Control(brake:true)}
        if targetSpeed<0.36 || stop && remain<0.24 {return Control(steer:steering,brake:true)}
        let wish=clamp((targetSpeed-speed)*2.32,-8.2,7.5)
        if wish>=(-0.4) {return Control(gas:sat((wish+0.57)/max(1,model.power)),steer:steering)}
        if speed>0.55 && wish < -2.9 {return Control(gas:-sat((-wish-2.35)/20),steer:steering)}
        return Control(steer:steering)
    }
}
