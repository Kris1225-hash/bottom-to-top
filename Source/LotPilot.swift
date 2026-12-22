import Foundation
import simd

/// A real input replay for Lot 47. A caller may pause a take on a verge
/// or add the two rival bodies as obstacles. No Run or Game writes.
struct LotPilot {
    struct Hazard {
        let box:OBB
        let velocity:V2
        var foot=false
        var roadCar:Traffic?
        static func vehicle(_ p:V2,_ yaw:Float,_ model:Vehicle,_ speed:Float)->Self {
            Self(box:OBB(p,V2(model.width,model.length),yaw),velocity:dir(yaw)*speed)
        }
        func projected(_ g:Game,_ seconds:Float)->OBB {
            guard var traffic=roadCar,traffic.speed>0.24 else {
                var result=box;result.p+=velocity*seconds;return result
            }
            let pose=g.advanceTraffic(&traffic,traffic.speed*seconds)
            let p=pose.p-right(pose.f)*traffic.shoulder
            return OBB(p,box.half*2,yawOf(pose.f))
        }
    }

    private struct Pass {
        let from,peak,merge,end,shift:Float
        var first:Float=0
        func side(_ s:Float)->Float {mix(first,shift,ease(from,peak,s))*(1-ease(merge,end,s))}
    }

    let route:LotWay.Route
    private let trunk:Bool
    private(set) var reached=[LotWay.Stop]()
    private(set) var waiting:LotWay.Stop?
    private(set) var issue:String?
    private(set) var frames=0
    private(set) var speedTarget:Float=0
    private(set) var roadElapsed:Float=0
    private(set) var passes=0
    var paceScale:Float=1
    private(set) var leg=0
    private(set) var station:Float=0
    private var row=0,gate=0
    private var committed=false
    private var side:Pass?
    private var idle:Float=0
    private var retreatTo:Float?
    private var retryDelay:Float=0
    private var travelBefore:Float=0
    var done:Bool {leg>=route.legs.count}
    var travelled:Float {travelBefore+station}
    var hasReachedRoad:Bool {travelled>=route.firstPublicMetres}
    var diagnostic:String {
        waiting?.rawValue ?? (done ? "parked":
            "\(leg+1)/\(route.legs.count) \(Int(station))/\(Int(route.legs[leg].length)) m")
    }

    init?(_ g:Game,_ course:LotWay.Course,pauses:Set<LotWay.Stop> = []) {
        guard let track=LotWay.plan(g,course,pauses:pauses),
              !track.legs.isEmpty,track.legs.allSatisfy({$0.line.count>2}) else {return nil}
        route=track
        if case .trunk=course {trunk=true;paceScale=0.75} else {trunk=false}
    }

    mutating func resume() {waiting=nil}

    private func pose(_ line:LotWay.Leg,_ s:Float)->(p:V2,f:V2,pace:Float) {
        let a=line.sample(s)
        return (a.p+right(a.f)*(side?.side(s) ?? 0),a.f,a.pace)
    }

    private static func hazards(_ g:Game)->[Hazard] {
        let p=g.state.pos
        func close(_ q:V2)->Bool {distance_squared(q,p)<sq(104)}
        var all=g.traffic.filter{close($0.p)}.map{car in
            Hazard(box:car.box,velocity:dir(car.yaw)*car.speed,roadCar:car)
        }
        all+=g.state.parked.filter{$0.onStreet && close($0.p)}.map{Hazard(box:$0.box,velocity:.zero)}
        all+=g.people.filter{close($0.p)}.map{
            Hazard(box:OBB($0.p,V2(1.04,1.04)),velocity:dir($0.yaw)*$0.strideSpeed,foot:true)
        }
        all+=g.state.law.cops.filter{close($0.p)}.map{Hazard.vehicle($0.p,$0.yaw,.patrol,$0.speed)}
        return all
    }

    mutating func control(_ g:Game,_ dt:Float=1/60,obstacles extra:[Hazard]=[])->Control {
        guard !done,waiting==nil,issue==nil else {return Control(brake:true)}
        guard g.state.driving,let model=g.state.car?.model,model == .van else {
            issue="the green Parcel is not the vehicle in use";return Control(brake:true)
        }
        frames+=1
        if hasReachedRoad {roadElapsed+=dt}
        let line=route.legs[leg],position=g.state.pos,speed=abs(g.state.speed),span=line.line
        var best=Float.infinity,nearest=row,found=station
        let direction=g.state.direction*line.sign
        for i in max(0,row-9)..<min(span.count-1,row+66) {
            let a=span[i].s,b=span[i+1].s,p=pose(line,a).p,q=pose(line,b).p
            let d=q-p,t=sat(dot(position-p,d)/max(0.00001,length_squared(d)))
            let e=distance_squared(position,lerp(p,q,t))+0.30*(1-dot(direction,unit(d)))
            if e<best {best=e;nearest=i;found=mix(a,b,t)}
        }
        if best>sq(6.7) {
            issue="left the replay route near \(position)";return Control(brake:true)
        }
        station=max(found,station-0.065);row=nearest
        let left=line.length-station
        let base=pose(line,station),head=line.sample(line.length-0.02).f
        let finalYaw=line.finalYaw ?? angle(yawOf(head)+(line.backwards ? pi:0))
        let parking=distance(position,line.end)
        let pocket=line.stop == .quayPocket
        if left<0.72 && parking<(pocket ? 1.22:0.70) && speed<0.37 && abs(angle(finalYaw-g.state.yaw))<0.222,
           let stop=line.stop {
            reached.append(stop)
            if line.wait {waiting=stop}
            travelBefore+=line.length;leg+=1;row=0;station=0;gate=0;committed=false;side=nil;idle=0
            retreatTo=nil;retryDelay=0
            return Control(brake:true)
        }

        idle=speed<0.45 ? idle+dt:0
        if let side,station>=side.end {self.side=nil}
        let objects=Self.hazards(g)+extra
        if gate<line.giveWay.count,station>line.giveWay[gate].clear {
            gate+=1;committed=false
        }
        retryDelay=max(0,retryDelay-dt)
        if retreatTo != nil {return backAway(g,line,objects)}
        var waitingAt:Float?
        if gate<line.giveWay.count {
            let joint=line.giveWay[gate],entry=joint.entry ?? joint.hold
            // An early forecast is provisional until the van reaches
            // the turn. Recheck a changing gap before occupying it.
            if (!committed || station<entry-0.25) && station>=joint.hold-(joint.shared ? 1.30:3.15) {
                committed=goodGap(g,line,joint,objects,speed)
            }
            if station+max(12,sq(speed)/11+1.5)>=joint.hold && !committed {
                waitingAt=station>joint.hold ? max(joint.hold,entry-0.22):joint.hold
            }
        }
        let shouldWait=waitingAt != nil
        let crossing=gate<line.giveWay.count &&
            station>=line.giveWay[gate].hold-6 && station<line.giveWay[gate].clear
        if !line.backwards && !crossing && left>24 {
            if let active=side,idle>0.83 {
                let leave=Pass(from:station,peak:station+8,merge:station+8,end:station+15,
                               shift:0,first:active.side(station))
                if passRoom(g,line,leave,objects,speed) {side=leave;idle=0}
            }
            if side==nil {side=choosePass(g,line,base,objects,speed);if side != nil {passes+=1}}
        }

        let pathPoint=pose(line,station+max(0.31,speed*0.13))
        let look=pose(line,min(line.length,station+max(1.55,speed*0.42)))
        let a=pose(line,station+max(0.26,speed*0.14)-0.45)
        let b=pose(line,station+max(0.26,speed*0.14)+0.67)
        let curve=angle(yawOf(b.f)-yawOf(a.f))/max(0.68,length(b.p-a.p))
        let lateral=dot(position-pathPoint.p,right(pathPoint.f))
        let desired=line.backwards ? angle(yawOf(pathPoint.f)+pi):yawOf(pathPoint.f)
        let correction=angle(desired-g.state.yaw-atan2(g.state.slide*line.sign,max(1.4,speed)) +
                             atan2(-lateral,max(1.48,speed*0.47)))
        let point=left<1.9 ? line.end+head*0.68:look.p
        let facing=angle(yawOf(point-position)+(line.backwards ? pi:0))
        let closeTurn=angle(facing-g.state.yaw)
        let turn=mix(correction,closeTurn,1-ease(1.45,2.5,left))
        let steerRate=speed*curve+turn*2.85
        let control=model.steeringLimit(speed)*max(0.135,min(1,speed/7.5))*mix(0.86,1,1-g.state.wet*0.12)
        let steer=clamp(steerRate*line.sign/max(0.12,control),-1,1)

        let speedSample=pose(line,station+min(0.42,max(0,left-0.20))).pace
        let paceFactor=trunk && !hasReachedRoad ? 1:clamp(paceScale,0.40,1)
        var target=min(speedSample*paceFactor,sqrt(6.7*max(0,left-0.12)))
        if line.backwards {target=min(target,2.45)}
        if side != nil {target=min(target,12.8)}
        if let hold=waitingAt {target=min(target,sqrt(7.8*max(0,hold-station-0.12)))}
        target=pace(g,line,objects,target,speed,merging:crossing && committed)
        if target<0.19 && left>14 && !shouldWait && !line.backwards &&
            speed<1.25 && creepClear(g,line,steer,objects) {
            // Re-probe at walking pace as the bonnet moves past a queue.
            // A far-ahead collision forecast alone cannot get Jo round a
            // van when the steering has only taken the first little bite.
            target=0.64
        }
        if !line.backwards,crossing,target<0.24,idle>3.4,retryDelay<=0,
           let entry=line.giveWay[gate].entry,station>entry+0.8 {
            // If the intersection closes after we have entered it,
            // give it back to the other driver by reversing a few metres.
            // This is a swept, ordinary gear change, with rear clearance.
            retreatTo=max(line.giveWay[gate].hold-1.1,station-4.9)
            return backAway(g,line,objects)
        }
        speedTarget=target
        let stopped=target<0.06 && speed<0.55
        let launch = !line.backwards && (target-speed)>0.10 && speed<0.26 && target<0.42 &&
            creepClear(g,line,steer,objects) ? Float(0.13):0
        let gas=stopped ? 0:clamp((target-speed)*0.44+max(launch,target>0.3 ? 0.09:0),0,0.85)*line.sign
        let shared=gate<line.giveWay.count && line.giveWay[gate].shared &&
            station>line.giveWay[gate].hold-10
        let horn=target<3.4 && speed<5.5 && !shouldWait && !line.backwards && !shared &&
            left>8 && Int(g.state.clock*60)%120<14
        return Control(gas:gas,steer:steer,brake:stopped || speed>target+0.62,horn:horn)
    }

    func diagnostic(_ g:Game)->String {
        let pos=g.state.pos
        let ahead=Self.hazards(g).filter{distance_squared($0.box.p,pos)<sq(14)}.map {o in
            let rel=o.box.p-pos
            return String(format:"%@ [%+.2f %+.2f] a=%.2f v=%.2f",o.foot ? "foot":"car",rel.x,rel.y,yawOf(-right(o.box.r)),length(o.velocity))
        }
        return "\(diagnostic) gate \(gate) \(committed) idle \(idle) pace \(speedTarget) • "+ahead.joined(separator:" ")
    }
    private func goodGap(_ g:Game,_ line:LotWay.Leg,_ turn:LotWay.GiveWay,_ hazards:[Hazard],_ speed:Float)->Bool {
        let start=max(station,turn.hold-1.9)
        let length=turn.clear-start
        if length<=0 {return true}
        let source=pose(line,start)
        let road=g.world.nearest(source.p)
        let reverse=dot(road.f,source.f)<0
        let rolling=clamp(speed,3.9,7.2)
        let duration=min(9.5,max(2.55,length/rolling+0.6))
        for i in 0...22 {
            let progress=Float(i)/22
            let t=duration*progress
            let distance=length*progress
            let q=pose(line,start+distance)
            let footprint=turn.shared ? V2(Vehicle.van.width+0.23,Vehicle.van.length+0.32):V2(2.45,5.97)
            let own=OBB(q.p,footprint,yawOf(q.f))
            for obstacle in hazards where distance_squared(obstacle.box.p,q.p)<sq(83) {
                if turn.shared,let leader=obstacle.roadCar,
                   leader.ref==LaneRef(id:road.id,reverse:reverse),
                   dot(leader.p-source.p,source.f)>11,
                   dot(dir(leader.yaw),source.f)>0.82 {
                    // A queue on our approach is handled by following.
                    // Only crossing movements reserve the shared lane.
                    continue
                }
                let along=dot(obstacle.velocity,q.f)
                // Parallel leaders are handled by normal following. At
                // a bend they are tested again with the turning body's yaw.
                let b=obstacle.projected(g,t)
                if own.penetration(b)>0.02 {
                    let straight=along>3 && dot(unit(obstacle.velocity),q.f)>0.87
                    if !straight || t<1.1 {return false}
                }
                if turn.entry != nil && length_squared(obstacle.velocity)>sq(0.7) && !obstacle.foot {
                    let slack:Float=turn.turnaround ? 1.15:0.73
                    // The van spends several seconds across both lanes.
                    // Reserve room for an earlier or later arrival as well.
                    if own.penetration(obstacle.projected(g,max(0,t-slack)))>0.035 ||
                        own.penetration(obstacle.projected(g,t+slack))>0.035 {return false}
                } else if along<(-1) || obstacle.foot {
                    if own.penetration(obstacle.projected(g,t+0.45))>0.045 {return false}
                }
            }
        }
        return true
    }

    private func pace(_ g:Game,_ track:LotWay.Leg,_ hazards:[Hazard],_ requested:Float,
                      _ speed:Float,merging:Bool)->Float {
        let p=g.state.pos,at=pose(track,station),forward=g.state.direction*track.sign
        let across=right(forward),reach=max(10,speed*1.43+8)
        var result=requested
        for o in hazards where distance_squared(o.box.p,p)<sq(reach+23) {
            let d=o.box.p-p,a=dot(d,at.f),lat=abs(dot(o.box.p-at.p,right(at.f)))
            // The nominal overtake line may have room before the actual
            // steering has taken Jo out from behind a stopped body.
            let bodyF = -right(o.box.r)
            let along=dot(d,forward)
            let later=abs(dot(d,across)-g.state.slide*track.sign*0.24)
            let width=Vehicle.van.width*0.5+abs(dot(o.box.r,across))*o.box.half.x
                + abs(dot(bodyF,across))*o.box.half.y
            let clearance=along-Vehicle.van.length*0.5-abs(dot(o.box.r,forward))*o.box.half.x
                - abs(dot(bodyF,forward))*o.box.half.y
            let followingLane=dot(bodyF,forward)>0.55
            if along>0 && along<17 && later<width+0.39 && clearance<10.6 &&
                (!merging || followingLane || clearance<0.85) {
                let lead=max(0,dot(o.velocity,forward))
                let target=Traffic.following(clearance,lead,speed)
                result=min(result,target)
            }

            let v=dot(o.velocity,at.f)
            if !o.foot && a>0 && a<reach+6 && lat<2.04 && side==nil && !merging {
                let gap=a-o.box.half.y-Vehicle.van.length*0.5
                let lead=max(0,v)
                result=min(result,min(sqrt(sq(lead)+15*max(0,gap-1.8)),lead+0.80*max(0,gap-2.35)))
            }
            for i in 1...8 {
                let d=reach*Float(i)/8
                if station+d>track.length+0.18 {break}
                let q=pose(track,station+d)
                let f=unit(pose(track,station+d+0.42).p-pose(track,station+d-0.42).p)
                // On a tight turn the front of the van follows the
                // live steering before it settles onto the guide line.
                let correction=merging ? (1-ease(0,4.8,d)):0
                let actual=q.p+(p-at.p)*correction
                let heading=unit(lerp(f,forward,correction))
                let body=OBB(actual,V2(2.24,5.82),yawOf(heading))
                let other=o.projected(g,d/max(4.1,speed,requested*0.83))
                let ahead=body.penetration(other)>0.02
                let foot=o.foot && body.penetration(o.box)>0.05
                if ahead || foot {
                    result=min(result,sqrt(10.5*max(0,d-reach/8-0.95)))
                    break
                }
            }
        }
        return result
    }

    private mutating func backAway(_ g:Game,_ line:LotWay.Leg,_ hazards:[Hazard])->Control {
        let s=g.state
        let aim=pose(line,station-1.7).p
        let error=angle(yawOf(s.pos-aim)-s.yaw)
        let steer=clamp(-3.0*error,-1,1)
        if station<=(retreatTo ?? station)+0.13 || !creepClear(g,line,steer,hazards,direction:-1) {
            retreatTo=nil;committed=false;retryDelay=4.5;idle=0;speedTarget=0
            return Control(brake:true)
        }
        speedTarget=1.20
        if s.speed>0.12 || s.speed < -1.28 {return Control(steer:steer,brake:true)}
        return Control(gas:-clamp(0.14+0.41*(1.20+s.speed),0.06,0.58),steer:steer)
    }

    private func creepClear(_ g:Game,_ line:LotWay.Leg,_ steer:Float,_ hazards:[Hazard],direction:Float=1)->Bool {
        let state=g.state,f=state.direction,across=right(f)
        let model=Vehicle.van
        let rate=model.steeringLimit(0.8)/7.5*steer
        let p=state.pos,size=V2(model.width+0.10,model.length+0.12)
        let initial=OBB(p,size,state.yaw)
        let deviation=max(1.75,distance(p,pose(line,station).p)+0.14)
        for d:Float in [0.17,0.34,0.57,0.83] {
            let step=d*direction
            let a=step*rate,b=abs(rate)<0.0001 ? f*step:
                f*(sin(a)/rate)+across*((1-cos(a))/rate)
            let root=p+b,yaw=angle(state.yaw+a),axis=dir(yaw)
            let aim=pose(line,station+step).p
            let shape=OBB(root,size,yaw)
            if distance(root,aim)>deviation || g.floorHazard(root) ||
                g.world.edgeDistance(root)>max(1.1,g.world.edgeDistance(aim)+0.38) {return false}
            for reach:Float in [-1.72,0,1.72] {
                if length_squared(g.catalog.obstruction(root+axis*reach,model.width*0.48))>0.0008 {return false}
            }
            for h in hazards where distance_squared(root,h.box.p)<sq(32) {
                // Leave an existing overlap only by moving out of it.
                // A stationary obstruction or pedestrian stays solid.
                let depth=max(0.005,initial.penetration(h.box)+0.0005)
                let t=d/0.69,next=h.projected(g,t)
                if shape.penetration(next)>depth {return false}
                if (h.foot || length_squared(h.velocity)<sq(0.7)) && shape.penetration(h.box)>depth {
                    return false
                }
            }
        }
        return true
    }

    private func choosePass(_ g:Game,_ line:LotWay.Leg,_ base:(p:V2,f:V2,pace:Float),
                            _ objects:[Hazard],_ speed:Float)->Pass? {
        let position=g.state.pos,road=g.world.nearest(position)
        guard road.id>=0,
              g.world.roads[road.id].style.width>=8.9,
              !g.world.roads[road.id].ring,
              !g.world.roads[road.id].style.dual else {return nil}
        let slow=objects.filter {
            let p=$0.box.p-position,d=dot(p,base.f)
            return !$0.foot && distance_squared($0.box.p,position)<sq(38) &&
                d>4.5 && d<31 && abs(dot(p,right(base.f)))<2.58 &&
                length_squared($0.velocity)<sq(max(1.7,speed-2.85))
        }.min{distance_squared($0.box.p,position)<distance_squared($1.box.p,position)}
        guard let slow else {return nil}
        let s=dot(slow.box.p-position,base.f)
        for lateral:Float in [1.75,2.42,2.98,3.44,-2.45,4.25] {
            let peak=station+clamp(s*0.53,5.0,11.45)
            let pass=Pass(from:station,peak:peak,merge:station+s+6.6,end:station+s+17.9,shift:lateral)
            if passRoom(g,line,pass,objects,speed) {return pass}
        }
        return nil
    }

    private func passRoom(_ g:Game,_ line:LotWay.Leg,_ pass:Pass,_ objects:[Hazard],_ speed:Float)->Bool {
        let length=pass.end-station
        guard length>3.5 && pass.end<line.length-4 else {return false}
        let n=max(8,Int(ceil(length/1.35))),axis=line.sample(station).f
        func at(_ s:Float)->V2 {
            let q=line.sample(s)
            return q.p+right(q.f)*pass.side(s)
        }
        for i in 1...n {
            let d=length*Float(i)/Float(n),s=station+d
            let p=at(s),f=unit(at(s+0.5)-at(s-0.5))
            if dot(f,axis)<0.60 || g.world.edgeDistance(p)>(-0.96) ||
                !g.catalog.clearForFoot(p,1.0) {return false}
            let own=OBB(p,V2(2.33,5.84),yawOf(f))
            for o in objects where distance_squared(o.box.p,p)<sq(68) {
                let t=d/max(4.65,min(12.4,speed*0.81+3.5))
                var b=o.box;b.p+=o.velocity*t
                if own.penetration(b)>0.025 {return false}
                if dot(o.velocity,f)<(-0.8) {
                    b.p-=o.velocity*0.42
                    if own.penetration(b)>0.02 {return false}
                    b.p+=o.velocity*0.84
                    if own.penetration(b)>0.02 {return false}
                }
            }
        }
        return true
    }
}
