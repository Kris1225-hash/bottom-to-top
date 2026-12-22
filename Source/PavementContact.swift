import simd

enum PavementContact {
    static let joRadius:Float=0.37
    static let walkerRadius:Float=0.29
    static let tolerance:Float=0.004

    enum Obstacle {
        case walker(V2,Float)
        case vehicle(OBB)
        func clearance(_ p:V2,_ radius:Float)->Float {
            switch self {
            case let .walker(centre,other): return distance(p,centre)-other-radius
            case let .vehicle(box): return box.distanceTo(p)-radius
            }
        }
        func normal(_ p:V2,_ radius:Float)->V2 {
            switch self {
            case let .walker(centre,_): return unit(p-centre)
            case let .vehicle(box): return unit(box.push(p,radius:radius+tolerance))
            }
        }
    }

    struct Motion {
        let from,to:V2
        let yaw,endYaw:Float
        let model:Vehicle

        var size:V2 {V2(model.width,model.length)}
        var spin:Float {angle(endYaw-yaw)}
        func box(_ t:Float)->OBB {OBB(lerp(from,to,t),size,yaw+spin*t)}
        var travel:Float {distance(from,to)+length(size)*0.5*abs(spin)}

        func stop(near p:V2,radius:Float)->Float? {
            guard distance_squared(p,from)<sq(travel+length(size)*0.5+radius) else {return nil}
            return PavementContact.stop(travel) {box($0).distanceTo(p)-radius}
        }
    }

    // Sample by the maximum travel of a bumper or a foot, including
    // angular travel. Refine the first contact, even when the far end
    // of the proposed move is clear. A pre-existing overlap may unwind.
    static func stop(_ travel:Float,_ clearance:(Float)->Float)->Float? {
        guard travel>0.0001 else {return nil}
        let slices=max(1,Int(ceil(travel/0.095)))
        var safe:Float=0
        var threshold=min(-tolerance,clearance(0))
        for i in 1...slices {
            let t=Float(i)/Float(slices)
            let gap=clearance(t)
            if gap<threshold {
                var blocked=t
                for _ in 0..<7 {
                    let middle=(safe+blocked)*0.5
                    if clearance(middle)<threshold {blocked=middle} else {safe=middle}
                }
                return safe
            }
            threshold=max(threshold,min(-tolerance,gap))
            safe=t
        }
        return nil
    }

    static func step(from:V2,to:V2,radius:Float,around obstacles:[Obstacle],sidestep:Bool=false,
                     viable:(V2)->Bool)->V2 {
        let move=to-from,travel=length(move)
        guard travel>0.0001 else {return to}
        func firstStop(_ p:V2,_ q:V2)->(Float,Obstacle)? {
            var first:(Float,Obstacle)?
            for obstacle in obstacles {
                if obstacle.clearance(p,radius)>distance(p,q) {continue}
                if let t=stop(distance(p,q),{obstacle.clearance(lerp(p,q,$0),radius)}),
                   t<(first?.0 ?? 1) {first=(t,obstacle)}
            }
            return first
        }
        guard let (t,obstacle)=firstStop(from,to) else {return to}
        let at=lerp(from,to,t)
        let contact=lerp(from,to,min(1,t+0.006/travel))
        let normal=obstacle.normal(contact,radius)
        let along=(move-normal*min(0,dot(move,normal)))*(1-t)
        let side=right(length_squared(normal)>0.5 ? normal:unit(move))*travel
        let choices=sidestep ? [along,side,-side] : [along]
        for option in choices {
            guard length_squared(option)>0.000001 else {continue}
            let end=at+option
            let slid=lerp(at,end,firstStop(at,end)?.0 ?? 1)
            if distance_squared(at,slid)>0.000001 && viable(slid) {return slid}
        }
        return viable(at) ? at:from
    }
}

extension Game {
    private var streetOnFoot:Bool {
        onPublicStreet && !state.motoring && !state.atDeck && !state.atScope && !state.atOche && !state.projecting
    }

    private func sameStreetLevel(_ a:V2,_ b:V2)->Bool {
        abs(catalog.contactY(a)-catalog.contactY(b))<1.1
    }

    private func streetVehicles(near p:V2,range:Float,includeJo:Bool)->[PavementContact.Obstacle] {
        var obstacles=[PavementContact.Obstacle]()
        if includeJo,onPublicStreet,let car=state.car,abs(state.pos-p).max()<range,sameStreetLevel(p,state.pos) {
            obstacles.append(.vehicle(OBB(state.pos,V2(car.model.width,car.model.length),state.yaw)))
        }
        for car in traffic where abs(car.p-p).max()<range && sameStreetLevel(p,car.p) {
            obstacles.append(.vehicle(car.box))
        }
        for cop in state.law.cops where abs(cop.p-p).max()<range && sameStreetLevel(p,cop.p) {
            obstacles.append(.vehicle(cop.hull))
        }
        if let coach=coachOnStreet?.vehicleBox,distance_squared(p,coach.p)<sq(range+6) {
            obstacles.append(.vehicle(coach))
        }
        if let pips=state.morning {obstacles+=morningBodies(pips,near:p,range:range)}
        if let vans=state.sale?.chase,!vans.actors.isEmpty {
            obstacles+=lotFootObstacles(near:p,range:range,convoy:vans)
        }
        return obstacles
    }

    private func streetFooting(_ from:V2,_ p:V2,_ radius:Float,_ lift:Float=0)->Bool {
        guard !floorHazard(p),catalog.clearForFoot(p,radius-0.006,absent:state.roadLampFalls),
              length_squared(fallingLampPush(p,radius-0.006,1.72))<0.0001,
              length_squared(catalog.countryCollision(p,radius,lift))<0.0001,
              catalog.contactY(p)-catalog.contactY(from)<0.51 else {return false}
        if state.tow != nil && length_squared(haulingObstacle(p,radius))>0.0001 {return false}
        if distance_squared(p,PennyBank.centre)<sq(5.8) && length_squared(change.obstacle(p,radius))>0.0001 {return false}
        if let bicycle=state.streetCycleObstacle(p),lift<1.1,bicycle.distanceTo(p)<radius-0.004 {return false}
        return !state.parked.contains{$0.onStreet && abs($0.p-p).max()<6 && $0.box.distanceTo(p)<radius-0.004}
    }

    func keepJoOnFoot(from:V2,to:V2)->V2 {
        guard onPublicStreet else {return to}
        let move=length(to-from)
        var obstacles=streetVehicles(near:from,range:6+move,includeJo:false)
        for w in people where distance_squared(from,w.p)<sq(1+move) && sameStreetLevel(from,w.p) {
            obstacles.append(.walker(w.p,PavementContact.walkerRadius))
        }
        let radius=PavementContact.joRadius
        let made=PavementContact.step(from:from,to:to,radius:radius,around:obstacles) {
            streetFooting(from,$0,radius,state.lift)
        }
        cornerFootStep(from,to,made)
        return made
    }

    func keepWalkerOnFoot(from:V2,to:V2,sidestep:Bool=false)->V2 {
        guard !MeridianSentries.enters(to,radius:PavementContact.walkerRadius) else {return from}
        let move=length(to-from)
        var obstacles=streetVehicles(near:from,range:6+move,includeJo:true)
        if streetOnFoot,distance_squared(from,state.pos)<sq(1+move),sameStreetLevel(from,state.pos) {
            obstacles.append(.walker(state.pos,PavementContact.joRadius))
        }
        let radius=PavementContact.walkerRadius
        return PavementContact.step(from:from,to:to,radius:radius,around:obstacles,sidestep:sidestep) {
            !MeridianSentries.enters($0,radius:radius) && streetFooting(from,$0,radius) &&
                (!sidestep || world.pedestrianEdge($0)>=0.31)
        }
    }

    // Scripted paths keep their phase, station and route when a step
    // into Jo or a vehicle can't be taken. Their own waiting rules remain.
    func keepScriptedWalker(_ before:Walker,_ next:inout Walker) {
        guard before.p != next.p,keepWalkerOnFoot(from:before.p,to:next.p) != next.p else {return}
        let yaw=next.yaw,panic=next.panic
        next=before
        next.yaw=yaw;next.panic=panic
    }

    func streetThreat(_ p:V2)->Bool {
        func approaching(_ centre:V2,_ yaw:Float,_ motion:V2,_ model:Vehicle,_ horn:Bool=false)->Bool {
            let d=p-centre
            guard length_squared(d)<sq(32) else {return false}
            let speed=length(motion),f=dir(yaw)
            if horn && dot(d,f)>0 && dot(d,f)<9 && length_squared(d)<sq(10) && abs(dot(d,right(f)))<1.3+dot(d,f)*0.64 &&
               sameStreetLevel(centre,p) {return true}
            guard speed>2.35 else {return false}
            let dir=motion/speed,r=right(dir)
            let across=dot(d,r),ahead=dot(d,dir)
            let width=(model.width*abs(dot(r,right(f)))+model.length*abs(dot(r,f)))*0.5
            let nose=(model.width*abs(dot(dir,right(f)))+model.length*abs(dot(dir,f)))*0.5
            return ahead>0 && ahead<nose+min(28,2+0.87*speed) && abs(across)<width+0.48 && sameStreetLevel(centre,p)
        }
        if onPublicStreet,let car=state.car,approaching(state.pos,state.yaw,state.direction*state.speed+right(state.direction)*state.slide,
                                         car.model,hornClock>0) {return true}
        for car in traffic where approaching(car.p,car.yaw,dir(car.yaw)*car.speed,car.model) {return true}
        for car in state.law.cops where approaching(car.p,car.yaw,dir(car.yaw)*car.speed,.patrol) {return true}
        return false
    }

    struct StreetVehicleStop {
        var t:Float
        let person:V2
        let radius:Float
        let jo:Bool
        let walker:Int?

        func normal(_ path:PavementContact.Motion)->V2 {
            let after=min(1,t+0.009/max(0.009,path.travel))
            return unit(path.box(after).push(person,radius:radius+0.009))
        }
    }

    func streetVehicleStop(_ path:PavementContact.Motion,includeJo:Bool)->StreetVehicleStop? {
        var stop:StreetVehicleStop?
        if includeJo,streetOnFoot,let t=path.stop(near:state.pos,radius:PavementContact.joRadius),
           sameStreetLevel(path.from,state.pos) {
            stop=StreetVehicleStop(t:t,person:state.pos,radius:PavementContact.joRadius,jo:true,walker:nil)
        }
        for i in people.indices {
            let p=people[i].p
            if let t=path.stop(near:p,radius:PavementContact.walkerRadius),t<(stop?.t ?? 1),sameStreetLevel(path.from,p) {
                stop=StreetVehicleStop(t:t,person:p,radius:PavementContact.walkerRadius,jo:false,walker:i)
            }
        }
        return stop
    }

    func streetVehicleReaction(_ stop:StreetVehicleStop,_ normal:V2,_ speed:Float,joDriving:Bool) {
        if let i=stop.walker {
            people[i].panic=max(people[i].panic,speed>2.35 ? 1.75:0.55)
            if joDriving && speed>1.5 {cornerReaction(.car,i)}
        }
        guard speed>2.35 && (stop.jo || joDriving),state.clock>=streetContactDue else {return}
        streetContactDue=state.clock+0.65
        camShake=max(camShake,min(0.28,0.033*speed))
        if stop.jo {
            // A short balance step uses the ordinary foot solver next
            // tick, so a wall, kerb or second vehicle still contains it.
            state.velocity=state.velocity*0.48+normal*min(1.35,speed*0.15)
        }
        emit(stop.jo ? "Street contact • on foot":"Street contact • pedestrian")
    }

    func keepDriverClear(from:V2,yaw:Float,to:V2,model:Vehicle)->V2 {
        guard onPublicStreet else {return to}
        let path=PavementContact.Motion(from:from,to:to,yaw:yaw,endYaw:state.yaw,model:model)
        guard let stop=streetVehicleStop(path,includeJo:false) else {return to}
        let n=stop.normal(path)
        let forward=state.direction
        let motion=forward*state.speed+right(forward)*state.slide
        let speed=max(0,dot(motion,n))
        streetVehicleReaction(stop,n,speed,joDriving:true)
        // Brake the movement that reached the pedestrian. Jo can
        // immediately reverse or drive past when the path is clear.
        state.yaw=angle(yaw+path.spin*stop.t)
        if speed>0 {
            let remaining=motion-n*speed
            state.speed=dot(state.direction,remaining)
            state.slide=dot(right(state.direction),remaining)
        } else if stop.t<0.001 {
            state.speed*=0.45;state.slide*=0.45
        }
        return lerp(from,to,stop.t)
    }

    func keepTrafficClear(_ car:inout Traffic,_ before:Traffic,_ oldShoulder:Float,_ dt:Float,keast:KeastCrossing?=nil) {
        let path=PavementContact.Motion(from:before.p,to:car.p,yaw:before.yaw,endYaw:car.yaw,model:car.model)
        let contact=streetVehicleStop(path,includeJo:true)
        let hold=keast?.stop(path)
        let t=min(contact?.t ?? 1,hold ?? 1,streetLampStop(path) ?? 1,lotStreetStop(path,convoy:state.sale?.chase) ?? 1)
        guard t<1 else {return}
        var speed:Float=0
        if let contact,contact.t<=t {
            let n=contact.normal(path)
            speed=max(0,dot(dir(car.yaw)*car.speed,n))
            streetVehicleReaction(contact,n,speed,joDriving:false)
        }
        // Rewind the spline cursor as well as the physical body, including
        // across the midpoint or final sample of a junction turn.
        var pathState=before
        let travelled=car.speed*dt*t
        if travelled>0 {_=advanceTraffic(&pathState,travelled)}
        car.ref=pathState.ref;car.s=pathState.s;car.turn=pathState.turn
        car.p=lerp(path.from,path.to,t);car.yaw=angle(path.yaw+path.spin*t)
        car.shoulder=mix(oldShoulder,car.shoulder,t)
        car.travelled=before.travelled+travelled
        car.speed=0;car.braking=true
        car.stun=max(car.stun,speed>2.35 ? 0.45:0.16)
        car.wait=before.wait+dt
    }

    private func streetLampStop(_ path:PavementContact.Motion)->Float? {
        guard state.roadLampFalls?.values.contains(where:{$0.falling(state.clock)})==true,
              MiltonBoulevards.bounds.distanceTo(path.from)<9 else {return nil}
        let radius=path.model.width*0.48
        let span=max(0,path.model.length*0.46-radius)
        func touched(_ t:Float)->Bool {
            let f=dir(path.yaw+path.spin*t),p=lerp(path.from,path.to,t)
            return ([-span,0,span] as [Float]).contains{
                length_squared(fallingLampPush(p+f*$0,radius,path.model.height))>0.000004
            }
        }
        guard touched(1),!touched(0) else {return nil}
        var safe:Float=0,blocked:Float=1
        for _ in 0..<6 {
            let mid=(safe+blocked)*0.5
            if touched(mid) {blocked=mid} else {safe=mid}
        }
        return safe
    }

    func maybeHonkAtJo(_ car:inout Traffic) {
        guard streetOnFoot,car.wait>1.2,state.clock>=car.footHornDue else {return}
        let rel=car.box.local(state.pos)
        guard rel.y>car.model.length*0.42 && rel.y<car.model.length*0.5+4.5,
              abs(rel.x)<car.model.width*0.5+0.23,sameStreetLevel(car.p,state.pos) else {return}
        car.footHornDue=state.clock+5
        sound?(.beep)
    }

    func keepPatrolClear(_ car:inout Police,_ before:Police,keast:KeastCrossing?=nil) {
        let path=PavementContact.Motion(from:before.p,to:car.p,yaw:before.yaw,endYaw:car.yaw,model:.patrol)
        let contact=streetVehicleStop(path,includeJo:true)
        let hold=keast?.stop(path)
        let t=min(contact?.t ?? 1,hold ?? 1,streetLampStop(path) ?? 1,lotStreetStop(path,convoy:state.sale?.chase) ?? 1)
        guard t<1 else {return}
        if let contact,contact.t<=t {
            let n=contact.normal(path)
            let speed=max(0,dot(dir(car.yaw)*car.speed,n))
            streetVehicleReaction(contact,n,speed,joDriving:false)
        }
        car.p=lerp(path.from,path.to,t);car.yaw=angle(path.yaw+path.spin*t);car.speed=0
    }
}
