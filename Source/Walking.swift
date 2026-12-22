import Foundation
import simd

struct Kerb {
    let sign:Float
    var crossing=false
    var wait:Float=0
    var returned=false
}
extension Walker {
    var strideSpeed:Float {
        if garden != nil {return timer>0 ? 0:pace}
        if let kerb {return kerb.crossing ? panic>0 ? 4.4:max(1.36,pace):0}
        return panic>0 ? 4.4:timer<0 ? 0:pace
    }
}

extension Game {
    // Someone at the kerb stays back when they hear a nearby pursuit.
    // Anyone already crossing finishes at a run or returns to the near side.
    private func sirenNear(_ z:Zebra)->Bool {
        state.law.cops.contains {distance_squared($0.p,z.p)<sq(101)}
    }

    // A person on the stripes, or waiting at the dropped kerb, claims
    // both directions. AI can commit to a stop before the first footfall.
    func claimed(_ z:Zebra)->Bool {
        if onPublicStreet && !state.driving && z.contains(state.pos) {return true}
        return people.contains{$0.kerb != nil && $0.ref.id==z.id}
    }

    func zebraLimit(_ car:Traffic,_ road:Road)->Float? {
        guard let z=catalog.zebras[road.id] else {return nil}
        let gap=z.at(road,car.ref.reverse)-car.s-car.model.length*0.5
        guard gap>2.3 && gap<max(34,sq(car.speed)/14+18),claimed(z) else {return nil}
        let stop=gap-Zebra.stop
        if stop<0.22 {return 0}
        return min(sqrt(14*stop),1.78*stop)
    }

    // Do not step out in front of a player who may be racing down the
    // through road. Treat parked vehicles and stalled traffic separately.
    private func safeToCross(_ z:Zebra,_ sign:Float)->Bool {
        func danger(_ p:V2,_ heading:Float,_ speed:Float,_ halfLength:Float)->Bool {
            let q=z.offset(p)
            let approach=dot(dir(heading),z.f)*speed
            let margin=abs(q.y)-halfLength
            if abs(q.x)<z.half+1.4 && margin<Zebra.paint+0.65 {return true}
            if q.y*approach>=0 || abs(approach)<0.45 {return false}
            if abs(q.x)>z.half+5 && margin>20 {return false}
            // Cars travelling along the stored direction use the left half.
            let near=sign*approach<0
            return margin<abs(approach)*(near ? 4.1:7.4)+3.4
        }
        if onPublicStreet,let car=state.car,danger(state.pos,state.yaw,state.speed,car.model.length*0.5) {return false}
        if state.law.cops.contains(where:{danger($0.p,$0.yaw,$0.speed,2.5)}) {return false}
        if state.parked.contains(where:{$0.onStreet && z.blocks($0)}) {return false}
        for car in traffic where car.ref.id==z.id {
            let along=z.offset(car.p).y
            let gap=(car.ref.reverse ? along:-along)-car.model.length*0.5
            if abs(along)<Zebra.paint+0.36+car.model.length*0.5 {return false}
            if gap>0 && gap<sq(car.speed)/19+Zebra.stop+0.88 && car.speed>0.3 {return false}
        }
        return true
    }

    // Begin with a shoulder check. People wait on the footway, then walk
    // across the stripes and continue on the opposite side of the same road.
    func visitZebra(_ w:inout Walker,_ dt:Float)->Bool {
        w.nextCross=max(0,w.nextCross-dt)
        if state.trial != nil {return false}
        guard let z=catalog.zebras[w.ref.id] else {return false}
        let road=world.roads[z.id]
        let along=z.at(road,w.ref.reverse)
        if w.kerb==nil {
            guard w.nextCross==0,w.panic==0,w.clothing%3 != 0,
                  abs(w.s-along)<0.12,abs(z.offset(w.p).y)<0.45,!sirenNear(z),
                  !people.contains(where:{$0.ref.id==z.id && $0.kerb != nil}) else {return false}
            w.kerb=Kerb(sign:sign(z.offset(w.p).x))
        }
        guard var phase=w.kerb else {return false}
        let transverse = (phase.returned ? phase.sign:-phase.sign)*right(z.f)
        let look=phase.crossing ? Float(0):sin(phase.wait*5)*0.74
        w.yaw+=clamp(angle(yawOf(transverse)+look-w.yaw),-dt*6,dt*6)
        phase.wait+=dt
        w.s=along
        if !phase.crossing {
            if phase.wait>5 || w.panic>0 || sirenNear(z) {
                w.kerb=nil
                w.nextCross=21
                w.timer=7
            } else {
                phase.crossing=phase.wait>0.78 && safeToCross(z,phase.sign)
                w.kerb=phase
            }
            return true
        }
        let local=z.offset(w.p)
        if sirenNear(z) {w.panic=max(w.panic,1.6)}
        if !phase.returned && phase.sign*local.x>0.5 {
            let obstruction=state.parked.contains{$0.onStreet && z.blocks($0)}
            let playerCar=onPublicStreet && state.driving && z.contains(state.pos) && abs(state.speed)<1
            let risk=w.panic>0 && abs(local.x)>z.half*0.6
            if obstruction || playerCar || risk {phase.returned=true;w.kerb=phase}
        }
        let to=phase.sign*(phase.returned ? 1:-1)
        let goal=z.point(to*(z.half+1.27))
        let step=goal-w.p
        let distance=min(length(step),w.strideSpeed*dt)
        w.p+=unit(step)*distance
        w.phase+=Gait(w.strideSpeed).advance(distance,w.height)
        if length_squared(w.p-goal)<0.00016 {
            w.side=to*(z.half+1.27)*(w.ref.reverse ? -1:1)
            w.kerb=nil
            w.timer=8
            w.nextCross=12
        }
        return true
    }
}

// A crew member alternates between two tasks. Each pauses to face the
// gear, the water or the windows before walking back the other way.
struct QuayShift {
    let start,end,side,base,speed,scale,rest:Float
    let coat:Int
    static let routes=[
        QuayShift(start:-61.8,end:-43.65,side:-7.04,base:-54.23,speed:1.06,scale:1.02,rest:5.44,coat:4),
        QuayShift(start:-34.9,end:-14.72,side:-4.33,base:-28.5,speed:1.32,scale:0.96,rest:4.72,coat:6),
        QuayShift(start:-11.82,end:7.75,side:-7.02,base:-5.12,speed:0.96,scale:1.03,rest:6.8,coat:10),
        QuayShift(start:19.35,end:42,side:-4.37,base:25.35,speed:1.53,scale:1,rest:4.88,coat:13),
        QuayShift(start:-65.11,end:-43,side:6.37,base:-49.8,speed:1.42,scale:0.99,rest:3.63,coat:11),
        QuayShift(start:14.3,end:45.67,side:6.26,base:26.5,speed:1.11,scale:0.95,rest:4.21,coat:18)
    ]
}
extension Game {
    func startQuayShift() {
        let p=state.pos
        guard distance_squared(p,FirthBank.centre)<sq(204) else {return}
        let a=world.nearest(FirthBank.mouth)
        guard a.id>=0 else {return}
        let ref=LaneRef(id:a.id)
        let night=state.hours<5.25 || state.hours>20.2
        for (i,shift) in QuayShift.routes.enumerated() {
            if night && i != 2 && i != 5 {continue}
            if people.contains(where:{$0.quay==i}) {continue}
            let u=FirthBank.point(shift.base,shift.side)
            if distance_squared(u,p)>sq(159) || distance_squared(u,p)<sq(1.8) || quayBlocked(u) {continue}
            let sense:Float=i%2==1 ? 1:-1
            let facing=FirthBank.yaw+pi*0.5*sense
            people.append(Walker(ref:ref,s:shift.base,p:u,yaw:facing,phase:Float(i),pace:shift.speed,
                                 timer:0,clothing:shift.coat,side:sense,height:shift.scale,quay:i))
        }
    }
    func quayBlocked(_ p:V2)->Bool {
        if length_squared(catalog.obstruction(p,0.34))>0.000001 {return true}
        if let car=state.car {
            let hull=OBB(state.pos,V2(car.model.width,car.model.length),state.yaw)
            if hull.distanceTo(p)<0.6 {return true}
        } else if distance_squared(state.pos,p)<sq(0.77) {return true}
        return state.parked.contains{abs($0.p.y-p.y)<6 && abs($0.p.x-p.x)<6 && $0.box.distanceTo(p)<0.55}
    }
    func workQuay(_ w:inout Walker,_ shift:QuayShift,_ dt:Float) {
        let running=w.panic>0
        let s=FirthBank.local(w.p)
        if running {
            w.timer=0
            let away=dot(w.p-state.pos,FirthBank.east)
            if abs(away)>0.09 {w.side=sign(away)}
        } else {w.timer=min(0,w.timer+dt)}
        let goal=w.side>0 ? shift.end:shift.start
        let pace=w.strideSpeed
        let step=clamp(goal-s.x,-pace*dt,pace*dt)
        var aim=FirthBank.yaw+pi*0.5*w.side
        if w.timer<0 {
            aim=FirthBank.yaw+(shift.side < -6 && w.side>0 ? 0:pi)
        } else {
            let next=V2(s.x+step,s.y+clamp(shift.side-s.y,-dt,dt))
            let dest=FirthBank.point(next.x,next.y)
            let blocked=quayBlocked(dest)
            if !blocked {
                w.phase+=Gait(pace).advance(distance(w.p,dest),w.height)
                w.p=dest;w.s=next.x
            }
            if blocked || abs(next.x-goal)<0.04 {
                w.side = -w.side
                w.timer=blocked ? -1.2:-shift.rest
            }
        }
        w.yaw+=clamp(angle(aim-w.yaw),-dt*4.7,dt*4.7)
    }
}

extension Game {
    func gardenBlocked(_ p:V2)->Bool {
        if (state.cycleObstacle(p)?.distanceTo(p) ?? 3)<0.42 {return true}
        if !catalog.clearForFoot(p,0.352) {return true}
        if state.parked.contains(where:{abs($0.p-p).max()<4 && $0.box.distanceTo(p)<0.411}) {return true}
        return false
    }

    func startGardenWalks() {
        let p=state.pos
        guard Redway.near(p,139) else {return}
        let late=state.hours<5.21 || state.hours>23.38
        let road=world.nearest(Redway.shop)
        guard road.id>=0 else {return}
        for (i,path) in catalog.gardenRoutes.enumerated() {
            if late && i%3 != 1 || people.contains(where:{$0.garden==i}) {continue}
            let t=(0.67+Float(i)*0.618+state.clock*path.speed/path.distance).truncatingRemainder(dividingBy:2)
            let sign:Float=t<1 ? 1:-1
            let along=path.distance*(1-abs(t-1))
            let at=path.sample(along)
            let d=distance_squared(at,p)
            if d>sq(158) || d<sq(2.8) || gardenBlocked(at) {continue}
            if people.contains(where:{distance_squared($0.p,at)<1.56}) {continue}
            let aim=(path.sample(along+0.5)-path.sample(along-0.5))*sign
            people.append(Walker(ref:LaneRef(id:road.id),s:along,p:at,yaw:yawOf(aim),phase:Float(i),
                          pace:path.speed,timer:0,clothing:path.coat,side:sign,height:path.height,garden:i))
        }
    }

    func walkGarden(_ w:inout Walker,_ path:Redway.GardenRoute,_ dt:Float) {
        guard dt>0 else {return}
        let give=w.panic>0 && state.cycling
        let away:Float=give ? 0.417:0
        w.verge+=clamp(away-w.verge,-dt*0.626,dt*1.32)
        let next=clamp(w.s+w.side*w.pace*dt,0,path.distance)
        let wish=path.sample(next,w.verge)
        // A halted walker can still hear a bell. Ease back onto
        // the route if a vehicle had displaced them.
        let dst=w.p+unit(wish-w.p)*min(distance(wish,w.p),dt*2.17)
        let aim=path.sample(w.s+w.side*0.69,w.verge)-w.p
        if w.timer>0 {
            w.timer=max(0,w.timer-dt)
            if w.timer<0.56 {w.yaw+=clamp(angle(yawOf(aim)-w.yaw),-dt*5.6,dt*5.6)}
            return
        }
        let visit=state.pos
        let hero=distance_squared(visit,dst)<sq(0.75) && distance_squared(visit,dst)<distance_squared(visit,w.p)
        if hero {w.timer=0.37;return}
        if gardenBlocked(dst) {
            w.timer=1.24;w.side *= -1
            return
        }
        let stride=distance(dst,w.p)
        w.phase+=Gait(stride/dt).advance(stride,w.height)
        w.p=dst
        if distance_squared(wish,dst)>0.001 {return}
        w.s=next
        if length_squared(aim)>0.0001 {w.yaw+=clamp(angle(yawOf(aim)-w.yaw),-dt*4.5,dt*4.5)}
        if next<=0 || next>=path.distance {
            w.timer=2.56+Float(w.clothing%5)*0.467
            w.side *= -1
        }
    }
}
