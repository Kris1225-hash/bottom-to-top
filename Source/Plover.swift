import Foundation
import simd

// Transient animation. Contact and saves switch immediately, as they do
// at a car door. Walk to the near side before taking hold of the bars.
struct Mounting {
    let entering:Bool
    let start,bend,wait:V2
    let yaw,side,first,walk:Float
    var age:Float=0
    static let swing:Float=0.99
    init(_ foot:V2,_ face:Float,_ hub:V2,_ heading:Float,_ on:Bool) {
        entering=on
        let f=dir(heading),d=foot-hub
        let local=V2(dot(d,right(f)),dot(d,f))
        side=local.x>0.055 ? 1:-1
        yaw=angle(face-heading)
        start=local
        wait=V2(side*0.677,-0.23)
        bend=abs(local.y)>1.1 && abs(local.x)<0.69 ? V2(side*0.763,local.y):local
        first=distance(start,bend)
        walk=first+distance(bend,wait)
    }
    var approach:Float {walk/3.4}
    var duration:Float {approach+Self.swing}
    var time:Float {sat(age/duration)}
    var towards:Float {entering ? age:duration-age}
    var seated:Float {sat((towards-approach)/Self.swing)}
    var approaching:Bool {towards<approach}
    var ground:V2 {
        let m=sat(towards/max(0.001,approach))*walk
        if m<first {return lerp(start,bend,m/first)}
        return lerp(bend,wait,sat((m-first)/max(0.0001,walk-first)))
    }
}

// There is one bicycle. Before it is borrowed it stands at Freehub.
// Mounted bikes use the player's position. Parking stores a separate
// contact mid-point, so loading an old car save cannot clone a bike.
struct Bicycle:Codable {
    static let depot=Redway.rack
    static let wheelbase:Float=1.07
    static let radius:Float=0.345
    static let fullLock:Float=0.55
    static let color=0x1bad98
    var stand:V2?=Self.depot
    var storey:MultiStorey.Support?
    var parkedYaw:Float=0
    var wheel:Float=0
    var crank:Float=0
    var lean:Float=0
    var energy:Float=1
    var effort:Float=0
    var odometer:Double=0
    var mounted:Bool {stand==nil}
    var box:OBB? {stand.map{OBB($0,V2(0.69,1.78),parkedYaw)}}
    var valid:Bool {
        let position=stand ?? .zero
        return position.x.isFinite && position.y.isFinite && abs(position).max()<50000 && abs(parkedYaw)<=tau && abs(wheel)<=tau && abs(crank)<=tau &&
               abs(lean)<0.69 && (0...1).contains(energy) && (0...1).contains(effort) &&
               odometer>=0 && odometer<1e10
    }
}
extension Run {
    var cycling:Bool {bike?.mounted == true}
    var plover:Bicycle {bike ?? Bicycle()}
    // Broad phase keeps cycling costs away from the rest of the map.
    func cycleObstacle(_ p:V2,_ range:Float=5)->OBB? {
        let cycle=plover
        guard let q=cycle.stand,abs(p-q).max()<range,
              (cycle.storey==nil && storey==nil) || canReach(q,on:cycle.storey) else {return nil}
        return cycle.box
    }
    var validBike:Bool {
        guard let b=bike else {return true}
        guard b.valid else {return false}
        if b.mounted {
            return !driving && !aboard && !atDeck && !atScope && !atOche && trial==nil &&
                   sounds==nil && (job==nil || job?.id==Redway.job) && show==nil && abs(speed)<30 && abs(steer)<1.01
        }
        return true
    }
}
extension Catalog {
    // If the player stopped at the window in an older save, move the
    // bicycle along the pavement. Never move, replace or repaint a car.
    func freeStand(_ run:Run,_ yaw:Float=0)->V2? {
        for offset:Float in [0,2.35,4.65,6.96,-2.35,-4.7,-6.98] {
            for shift:Float in [0,-1.35] {
                let place=Bicycle.depot+V2(shift,offset)
                let box=OBB(place,V2(0.69,1.78),yaw)
                guard (run.car.map{box.penetration($0.box) < -0.12} ?? (box.distanceTo(run.pos)>0.48)),
                      !run.parked.contains(where:{distance_squared(place,$0.p)<49 && box.penetration($0.box) > -0.16}),
                      (walls[Tile(place,32)] ?? []).allSatisfy({box.penetration($0.shape) < -0.16}),
                      clearForFoot(place-V2(0.94,0),0.41) || clearForFoot(place+V2(0.94,0),0.41) else {continue}
                return place
            }
        }
        return nil
    }
    func fitPlover(_ run:inout Run) {
        guard run.bike==nil,let at=freeStand(run),at != Bicycle.depot else {return}
        var cycle=Bicycle()
        cycle.stand=at;run.bike=cycle
    }
}
extension Game {
    var bikeInReach:Bool {
        guard !state.motoring,state.show==nil,state.job==nil || state.job?.id==Redway.job,state.lift<0.25,let box=state.cycleObstacle(state.pos,3) else {return false}
        let p=state.pos
        if abs(p-box.p).max() > 3 || box.distanceTo(p)>1.42 {return false}
        // A bike leaning against glass cannot be collected through a wall.
        for step in 1...4 where !catalog.clearForFoot(lerp(p,box.p,0.2*Float(step)),0.24) {return false}
        return true
    }
    func mountPlover() {
        var cycle=state.plover
        guard bikeInReach,let at=cycle.stand,let box=cycle.box else {return}
        if state.parked.contains(where:{distance_squared($0.p,at)<49 && state.canReach($0.p,on:$0.storey) && $0.box.penetration(box)>0.01}) {
            say("Move the car away from the bike");return
        }
        if traffic.contains(where:{distance_squared($0.p,at)<25 && $0.box.penetration(box) > -0.18}) {
            say("Wait for traffic to pass");return
        }
        transfer=nil
        mounting=Mounting(state.pos,state.yaw,at,cycle.parkedYaw,true)
        state.pos=at;state.yaw=cycle.parkedYaw;state.storey=cycle.storey
        cycle.stand=nil;state.bike=cycle
        state.velocity = .zero;state.slide=0;state.steer=0;state.speed=0;state.lift=0;state.airborne=0
        brakeLights=false;lean=0;pitch=0;drift=0
        sound?(.latch);emit("mounted Plover");refresh()
    }
    func parkPlover() {
        guard state.cycling,var b=state.bike else {return}
        guard abs(state.speed)<2.25 else {say("Slow below 5 mph to step off");return}
        let f=state.direction,side=right(f)
        let rack=OBB(state.pos,V2(0.69,1.78),state.yaw)
        if state.parked.contains(where:{distance_squared($0.p,rack.p)<49 && state.canReach($0.p,on:$0.storey) && rack.penetration($0.box)>0.01}) ||
           (catalog.walls[Tile(rack.p,32)] ?? []).contains(where:{$0.type != 3 && rack.penetration($0.shape)>0.024}) {
            say("Make room for the handlebars");return
        }
        // Test both sides, then the ends. A rider must not step into
        // traffic, a shop wall, or a gap between two parked vehicles.
        for d:V2 in [-side,side,-f,f] {
            let q=state.pos+d*(abs(dot(d,f))>0.5 ? 1.56:0.96)
            guard catalog.clearForFoot(q,0.43),catalog.clearForFoot(lerp(q,state.pos,0.5),0.29),
                  abs(catalog.contactY(q)-catalog.contactY(state.pos))<0.4,!floorHazard(q),
                  length_squared(catalog.countryCollision(q,0.44))<0.00001,
                  !state.parked.contains(where:{$0.box.distanceTo(q)<0.51 && state.canReach($0.p,on:$0.storey)}),
                  let landing=deckExit(q),
                  !traffic.contains(where:{distance_squared(q,$0.p)<sq(4)}) else {continue}
            b.stand=state.pos;b.parkedYaw=angle(state.yaw);b.effort=0;b.lean=0
            mounting=Mounting(q,state.yaw,state.pos,state.yaw,false)
            state.bike=b;state.pos=q;state.storey=landing.support.saved;state.steer=0;state.slide=0;state.speed=0
            state.velocity = .zero;state.lift=0;state.airborne=0
            sound?(.latch);emit("parked Plover");refresh()
            return
        }
        say("Find room to step off")
    }
}

extension Game {
    func stepMount(_ dt:Float) {
        guard var change=mounting else {return}
        let speed=change.entering ? abs(state.speed):length(state.velocity)
        let boost=ease(0.24,2.5,speed)
        change.age+=dt*(1+boost*(change.approaching ? 4.6:2.32))
        if change.age>=change.duration || state.cycling != change.entering ||
           state.driving || state.atDeck || state.atScope || state.atOche || state.aboard ||
           (!state.cycling && distance_squared(state.pos,state.plover.stand ?? state.pos)>sq(2.75)) {
            mounting=nil
        } else {mounting=change}
    }
    // Bicycle model with the steering limit set by available cornering
    // acceleration. Crank, wheel and accumulated distance are independent:
    // the cassette freewheels as soon as the player releases the trigger.
    func ride(_ dt:Float,_ control:Control) {
        guard var bike=state.bike,bike.mounted else {return}
        let p=state.pos,f=state.direction
        let deck=state.storey != nil || MultiStorey.near(p,7)
        let paving=state.storey != nil || world.edgeDistance(p)<2.3 || catalog.paved(p)
        let wet=sat(state.wet)
        let rise=clamp((catalog.floorProbe(p+f*0.75,p,state.storey)-catalog.floorProbe(p-f*0.75,p,state.storey))/1.5,-0.15,0.15)
        let v=state.speed
        let throttle=control.brake ? 0:sat(control.gas)
        let pushing=control.boost && throttle>0.15
        let surge:Float=pushing ? ease(0,0.17,bike.energy):0
        bike.energy=sat(bike.energy+dt*(pushing ? -0.084*throttle:throttle>0 ? 0.026:0.075))
        let effort=throttle*(0.63+0.37*surge)
        bike.effort=mix(bike.effort,effort,1-exp(-dt*8))
        let brake=control.brake || (control.gas<0 && v>0)
        let roll:Float=paving ? 0.24:0.91
        let drag=roll+v*v*(paving ? 0.026:0.052)
        var velocity=v
        if brake {
            let deceleration=(control.brake ? Float(8.5):max(1,-control.gas*6.7))*(1-wet*0.25)
            velocity=sign(v)*max(0,abs(v)-deceleration*dt)
        } else if control.gas < -0.1 {
            velocity=max(-1.66,v+control.gas*dt*2.4)
        } else {
            let traction=throttle*(2.83+surge*2.23)
            if v<0 {velocity=min(0,v+(1.45+traction)*dt)}
            else {velocity=clamp(v+(traction-drag-8.1*rise*ease(0,1,v))*dt,0,16.1)}
        }
        let grip=(paving ? Float(6.55):4.78)*(1-0.24*wet)
        let limit=min(Bicycle.fullLock,atan(grip*Bicycle.wheelbase/max(1,sq(velocity))))
        let steerTarget=clamp(control.steer,-1,1)*(limit/Bicycle.fullLock)
        let steer=mix(state.steer,steerTarget,1-exp(-dt*(abs(steerTarget)<0.06 ? 18:12)))
        let omega=velocity*tan(steer*Bicycle.fullLock)/Bicycle.wheelbase
        let turn=omega*dt
        var yaw=angle(state.yaw+turn)
        let forward=dir(yaw),heading=dir(state.yaw+turn*0.5)
        var dest=p+heading*(velocity*dt)
        var strike:Float=0
        // Probe front, frame and rear at the new angle. Move the whole
        // bicycle, never the rider and frame independently.
        for along:Float in [0.54,0,-0.54] {
            let probe=dest+forward*along
            var correction=catalog.obstruction(probe,0.35,absent:state.roadLampFalls)
            if state.lampFalls != nil {correction+=fallingLampPush(probe+correction,0.35,1.68)}
            correction+=cairnSheetPush(probe+correction,0.35)
            correction+=catalog.countryCollision(probe+correction,0.35)
            for parked in state.parked where !deck && abs(parked.p.y-probe.y)<5 && distance_squared(parked.p,probe)<25 {
                correction+=parked.box.push(probe+correction,radius:0.4)
            }
            for i in traffic.indices where state.storey?.aboveGround != true && distance_squared(traffic[i].p,probe)<sq(5) {
                let c=traffic[i]
                let body=OBB(c.p,V2(c.model.width,c.model.length),c.yaw)
                let step=body.push(probe+correction,radius:0.39)
                if length_squared(step)>0.00001 {
                    traffic[i].speed=0;traffic[i].stun=max(traffic[i].stun,0.67)
                    correction+=step
                }
            }
            for walker in people where state.storey?.aboveGround != true && distance_squared(probe,walker.p)<1.5 {
                let away=probe+correction-walker.p
                if length_squared(away)<sq(0.64) {correction+=unit(away)*(0.64-length(away))}
            }
            if length_squared(correction)>0.0000002 {
                strike=max(strike,abs(dot(unit(correction),heading))*abs(velocity))
                dest+=correction
            }
        }
        if distance_squared(p,dest)>sq(abs(velocity)*dt+0.28) ||
           abs(catalog.contactY(dest)-catalog.contactY(p))>0.35 || floorHazard(dest) {
            strike=abs(velocity);dest=p;yaw=state.yaw;velocity=0
        }
        if deck {
            let body=MultiStorey.Body.vehicle(width:0.69,length:1.78,height:1.85,yaw:yaw)
            let motion=MultiStorey.step(state.atMeridian,toward:dest,body:body,fromYaw:state.yaw,
                                       exteriorY:catalog.contactY(dest),occupied:state.deckObstacles(p))
            if !motion.reached {
                strike=max(strike,abs(velocity));velocity=0
                yaw=angle(state.yaw+angle(yaw-state.yaw)*motion.fraction)
            }
            dest=motion.pose.p;bike.storey=motion.pose.support.saved;state.storey=bike.storey
        }
        if strike>0.25 {
            velocity=sign(velocity)*max(0,abs(velocity)-strike*1.25)
            if damageClock<=0 && strike>2.75 {
                damageClock=0.64;camShake=min(0.41,strike*0.047)
                state.contacts+=1;sound?(.crash)
            }
        }
        let travel=dot(dest-p,heading)
        bike.odometer+=Double(abs(travel))
        bike.wheel=angle(bike.wheel+travel/Bicycle.radius)
        let gear=mix(1.65,3.61,ease(1,10,abs(v)))
        if throttle>0.02 && travel>0 {bike.crank=angle(bike.crank+travel/(Bicycle.radius*gear))}
        let rollTarget = -atan(velocity*omega/9.81)
        bike.lean=clamp(mix(bike.lean,rollTarget,1-exp(-dt*9)),-0.61,0.61)
        state.pos=dest;state.yaw=yaw;state.speed=velocity;state.steer=steer
        state.velocity=dir(yaw)*velocity;state.bike=bike
        brakeLights=brake
    }
}
