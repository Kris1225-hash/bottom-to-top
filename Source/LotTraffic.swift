import simd

/// Street-side adapter for the Half Board vans. The sale owns only the
/// encounter state, when to arm it and what a reported jolt does to its load.
enum LotTraffic {
    enum Mode {
        case waiting, pair, rearOnly, release
    }

    /// Capture before the ordinary movement step. Supplying this lets a
    /// player's forward or reversing car hit the rival's solid footprint.
    struct Pose {
        let p:V2
        let yaw:Float
    }

    static func dot(_ a:V2,_ b:V2)->Float {a.x*b.x+a.y*b.y}
    static func near(_ a:V2,_ b:V2,_ radius:Float)->Bool {dot(a-b,a-b)<radius*radius}
}

extension Game {
    var lotTrafficPose:LotTraffic.Pose {LotTraffic.Pose(p:state.pos,yaw:state.yaw)}

    /// Call once per street tick, after ordinary movement and traffic.
    /// Body response is applied here. Consume contact.cargoShock and
    /// events once from the returned value.
    func lotTraffic(_ convoy:inout LotRivals,_ dt:Float,_ encounter:LotTraffic.Mode,
                    parcelID:Int,from before:LotTraffic.Pose?=nil,
                    visible:((V2)->Bool)?=nil)->LotRivals.Response {
        guard mode == .street,dt>0,dt.isFinite,convoy.phase != .spent else {return .init()}
        if encounter == .waiting && convoy.phase == .waiting {return .init()}
        let releasing=encounter == .release || encounter == .waiting
        let driving=onPublicStreet && !state.aboard && state.lift<0.12
        let parcel=driving && state.car?.id==parcelID && state.car?.model == .van
        if !convoy.valid(in:world) {
            convoy=LotRivals()
            return convoy.step(dt,player:.init(p:state.pos,yaw:state.yaw,velocity:.zero,driving:false),
                               in:.init(catalog:catalog,release:true))
        }
        if !parcel && !releasing && convoy.phase == .waiting {return .init()}

        let ram=driving ? before.flatMap{lotDriverSweep($0,convoy.actors,parcelID:parcelID)}:nil
        let foot=driving && !state.motoring
        let who=LotRivals.Player(p:state.pos,yaw:state.yaw,
                                 velocity:parcel ? lotCarVelocity:state.velocity,
                                 driving:parcel,supported:parcel || foot)
        let obstructions=lotRivalObstacles(near:who.p,actors:convoy.actors,otherCar:driving && !parcel)
        let hide:((V2)->Bool)?
        if encounter == .rearOnly && convoy.phase != .clearing {
            // The stock spawn gate tests opposite half-planes for the
            // two roles. Screen the ahead slots while staging this take.
            hide={candidate in
                LotTraffic.dot(candidate-who.p,who.direction)>0 || visible?(candidate)==true
            }
        } else {hide=visible}
        var response=convoy.step(dt,player:who,in:.init(catalog:catalog,obstacles:obstructions,
                                                        visible:hide,wet:state.wet,release:releasing))
        if let nudge=response.contact {
            lotApplyNudge(nudge,model:.van,obstacles:obstructions,actors:convoy.actors,dt:dt)
        }
        if let ram,(response.contact?.bodyDamage ?? 0)<ram.bodyDamage {
            response.contact=ram
            response.events.removeAll{if case .contact = $0 {return true};return false}
            response.events.append(.contact(ram.role))
        }
        if let contact=response.contact,contact.bodyDamage>0.05 {
            impact(contact.bodyDamage,"Half Board",from:-contact.outward)
        }
        return response
    }

    /// Reciprocal stop for ordinary and police traffic. They use their
    /// normal braking/spline rewind with this additional stop fraction.
    func lotStreetStop(_ motion:PavementContact.Motion,convoy:LotRivals?)->Float? {
        guard let convoy,!convoy.actors.isEmpty,mode == .street else {return nil}
        return lotFirstStop(motion,convoy.actors)?.t
    }

    /// Follow a van in our direction. Let the street's right-of-way
    /// rules and the full swept stop arbitrate crossing turns.
    func lotStreetLimit(_ p:V2,_ yaw:Float,_ model:Vehicle,_ speed:Float,convoy:LotRivals?)->Float? {
        guard let convoy,!convoy.actors.isEmpty,mode == .street else {return nil}
        let f=dir(yaw),across=right(f)
        let look=max(24,speed*speed/14+13)
        var cap:Float?
        for actor in convoy.actors where LotTraffic.near(p,actor.p,look) && lotSameLevel(p,actor.p) {
            let d=actor.p-p,along=LotTraffic.dot(f,d)
            let alignment=LotTraffic.dot(f,actor.forward)
            let lateralReach=actor.box.half.x*abs(alignment)
                + actor.box.half.y*abs(LotTraffic.dot(across,actor.forward))
            let side=abs(LotTraffic.dot(across,d))
            guard alignment>0.70,along>0,side<model.width*0.5+lateralReach+0.22 else {continue}
            let reach=actor.box.half.y*abs(alignment)
                + actor.box.half.x*abs(LotTraffic.dot(f,right(actor.forward)))
            let gap=along-model.length*0.5-reach
            cap=min(cap ?? .infinity,Traffic.following(gap,actor.speed*max(0,alignment),speed))
        }
        return cap
    }

    /// Keep an approaching car before its junction curve while a van is
    /// already committing across it. A car past that line clears first.
    func lotJunctionLimit(_ car:Traffic,_ turn:JunctionTurn,_ stationLeft:Float,
                          convoy:LotRivals?)->Float? {
        guard let convoy,!convoy.actors.isEmpty,mode == .street,turn.from==car.ref else {return nil}
        let start=world.roads[turn.from.id].meters-turn.start
        let line=max(13,start+2.8,turn.hold+3)
        guard stationLeft>=line-0.20,stationLeft<line+max(18,car.speed*2) else {return nil}
        let competing=convoy.actors.contains{van in
            let offset=turn.node-van.p,forward=LotTraffic.dot(offset,van.forward)
            return lotSameLevel(car.p,van.p) && (
                LotTraffic.near(turn.node,van.p,8.6) ||
                (van.speed>1.0 && LotTraffic.near(turn.node,van.p,max(18,van.speed*1.85)) &&
                 forward>0 && LotTraffic.dot(offset,offset)-forward*forward<36))
        }
        guard competing else {return nil}
        let distance=max(0,stationLeft-line)
        return min(distance*1.4,(14*distance).squareRoot())
    }

    /// Append these to the usual street-vehicle foot obstacles.
    func lotFootObstacles(near p:V2,range:Float,convoy:LotRivals?)->[PavementContact.Obstacle] {
        guard let convoy,!convoy.actors.isEmpty,mode == .street else {return []}
        return convoy.actors.compactMap{car in
            guard LotTraffic.near(p,car.p,range),lotSameLevel(p,car.p) else {return nil}
            return .vehicle(car.box)
        }
    }

    /// Reserve room for newly streamed vehicles and people. An actor
    /// already advancing on the street must instead use its swept stop.
    func lotSpawnClear(_ p:V2,radius:Float,convoy:LotRivals?)->Bool {
        if let coach=coachOnStreet,coach.vehicleBox.distanceTo(p)<radius {return false}
        guard let convoy,!convoy.actors.isEmpty,mode == .street else {return true}
        return !convoy.actors.contains{car in
            LotTraffic.near(p,car.p,radius+4) && lotSameLevel(p,car.p) && car.box.distanceTo(p)<radius
        }
    }

    private var lotCarVelocity:V2 {
        state.direction*state.speed+right(state.direction)*state.slide
    }

    private func lotCarVelocity(_ v:V2) {
        state.speed=LotTraffic.dot(v,state.direction)
        state.slide=LotTraffic.dot(v,right(state.direction))
    }

    private func lotSameLevel(_ a:V2,_ b:V2)->Bool {
        abs(catalog.contactY(a)-catalog.contactY(b))<1.1
    }

    private func lotRivalObstacles(near p:V2,actors:[LotRivals.Actor],otherCar:Bool)->[LotRivals.Obstacle] {
        func near(_ at:V2)->Bool {
            LotTraffic.near(p,at,252) || actors.contains{LotTraffic.near(at,$0.p,80)}
        }
        var result=[LotRivals.Obstacle]()
        for car in traffic where near(car.p) {
            result.append(.vehicle(car.p,car.yaw,car.model,car.speed))
        }
        for cop in state.law.cops where near(cop.p) {
            result.append(.init(box:cop.hull,velocity:dir(cop.yaw)*cop.speed))
        }
        for car in state.parked where car.onStreet && near(car.p) {
            result.append(.init(box:car.box))
        }
        for walker in people where near(walker.p) {
            result.append(.pedestrian(walker.p,dir(walker.yaw)*walker.strideSpeed))
        }
        if let stand=state.plover.stand,near(stand),let box=state.streetCycleObstacle(stand) {
            result.append(.init(box:box))
        }
        if state.cycling && onPublicStreet {
            result.append(.init(box:OBB(p,V2(0.84,1.82),state.yaw),velocity:state.direction*state.speed))
        }
        if otherCar,let car=state.car {
            result.append(.init(box:OBB(state.pos,V2(car.model.width,car.model.length),state.yaw),
                                velocity:lotCarVelocity))
        }
        return result
    }

    private func lotFirstStop(_ motion:PavementContact.Motion,_ actors:[LotRivals.Actor])
        ->(t:Float,actor:LotRivals.Actor)? {
        let travel=motion.travel
        var hit:(t:Float,actor:LotRivals.Actor)?
        for actor in actors where LotTraffic.near(actor.p,motion.from,9+travel) &&
            lotSameLevel(actor.p,motion.from) {
            if let t=PavementContact.stop(travel,{-motion.box($0).penetration(actor.box)}),t<(hit?.t ?? 1) {
                hit=(t,actor)
            }
        }
        return hit
    }

    private func lotDriverSweep(_ before:LotTraffic.Pose,_ actors:[LotRivals.Actor],
                                parcelID:Int)->LotRivals.Contact? {
        guard let car=state.car,!actors.isEmpty,LotTraffic.near(before.p,state.pos,3.2) else {return nil}
        let motion=PavementContact.Motion(from:before.p,to:state.pos,yaw:before.yaw,
                                           endYaw:state.yaw,model:car.model)
        guard let hit=lotFirstStop(motion,actors) else {return nil}
        let beyond=motion.box(min(1,hit.t+0.012/max(0.012,motion.travel)))
        let separation=beyond.separate(hit.actor.box)
        let normal=unit(LotTraffic.dot(separation,separation)>0 ? separation:beyond.p-hit.actor.p)
        let incoming=lotCarVelocity
        let closing=max(0,-LotTraffic.dot(incoming,normal))
        let safe=motion.box(hit.t).p
        state.pos=safe
        state.yaw=angle(before.yaw+motion.spin*hit.t)
        lotCarVelocity(incoming+normal*closing)
        guard closing>1.5,car.id==parcelID,car.model == .van else {return nil}
        let relative=max(0,LotTraffic.dot(hit.actor.forward*hit.actor.speed-incoming,normal))
        let damage=min(5.75,max(0,relative*0.88-0.34))
        guard damage>0.05,damageClock<=0 else {return nil}
        // A true direct impact can jolt the tub. The pose and velocity
        // changes above have already been applied, so report no impulse.
        return .init(role:hit.actor.role,outward:normal,deltaVelocity:.zero,separation:.zero,
                     bodyDamage:damage,cargoShock:min(0.62,max(0,(relative-0.24)*0.145)))
    }

    private func lotApplyNudge(_ hit:LotRivals.Contact,model:Vehicle,obstacles:[LotRivals.Obstacle],
                               actors:[LotRivals.Actor],dt:Float) {
        let p=state.pos,yaw=state.yaw,f=state.direction
        let size=V2(model.width,model.length)
        let radius=model.width*0.48,span=max(0,model.length*0.46-radius)
        let boxes=obstacles.map(\.box)+actors.map(\.box)
        func free(_ from:V2,_ at:V2)->Bool {
            guard !floorHazard(at),lotSameLevel(from,at) else {return false}
            let start=OBB(from,size,yaw),end=OBB(at,size,yaw)
            for box in boxes where LotTraffic.near(from,box.p,8) {
                if end.penetration(box)>max(0.004,start.penetration(box)+0.0005) {return false}
            }
            for pole:Float in [-1,0,1] {
                let test=at+f*(span*pole)
                let wall=catalog.obstruction(test,radius,absent:state.roadLampFalls)
                if LotTraffic.dot(wall,wall)>0.000064 {return false}
                let terrain=catalog.countryCollision(test,radius)
                if LotTraffic.dot(terrain,terrain)>0.000064 {return false}
            }
            return true
        }
        func canMove(_ from:V2,_ delta:V2)->Bool {
            LotTraffic.dot(delta,delta)<0.000001 ||
                (free(from,from+delta*0.5) && free(from,from+delta))
        }
        if canMove(p,hit.separation) {state.pos+=hit.separation}
        let impulse=hit.deltaVelocity,original=lotCarVelocity
        let horizon=min(dt,1/30)
        if canMove(state.pos,impulse*horizon) {
            lotCarVelocity(original+impulse)
        } else {
            // A kerb, worker or another car can veto the shove. Keep
            // the normal braking response so reversing away still works.
            lotCarVelocity(original-hit.outward*min(0,LotTraffic.dot(original,hit.outward)))
        }
    }
}

extension ParadeCoach.Pose {
    /// Intersect the car's lane ahead with the moving coach footprint,
    /// including oblique approaches while it pulls off the apron.
    func limit(_ car:Traffic)->Float? {
        let delta=xz(basis.p)-car.p
        let look=max(18,car.speed*car.speed/12+11)
        guard length_squared(delta)<sq(look+8) else {return nil}
        let f=dir(car.yaw),side=right(f)
        let front=dot(delta,f)
        guard front>0 else {return nil}
        let along=dot(f,xz(basis.z)),cross=abs(dot(side,xz(basis.z)))
        let wide=ParadeCoach.width*0.5*abs(along)+ParadeCoach.length*0.5*cross
        guard abs(dot(delta,side))<wide+car.model.width*0.5+0.17 else {return nil}
        let nose=ParadeCoach.length*0.5*abs(along)+ParadeCoach.width*0.5*cross
        return Traffic.following(front-nose-car.model.length*0.5,max(0,speed*along),car.speed)
    }
}
