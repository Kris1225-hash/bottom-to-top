import Foundation
import simd

private struct LampObstacle {
    let box:OBB
    let base,top:Float

    func hits(_ p:V3,_ radius:Float)->Bool {
        p.y+radius>base && p.y-radius<top && box.distanceTo(xz(p))<radius
    }
}

extension Run {
    var lampStreet:Bool {job==nil && trial==nil && cabJump==nil}
    var roadLampFalls:[Int:LampFall]? {lampStreet ? lampFalls:nil}

    var validLampFalls:Bool {
        guard let poles=lampFalls else {return true}
        return clock.isFinite && clock>=0 && poles.count<=LampFall.maxSaved && poles.allSatisfy{
            MiltonLamp.validPoleID($0.key) && $0.value.valid(at:clock)
        }
    }

    func roadLampOn(_ id:Int)->Bool {roadLampFalls?[id]==nil}
}

extension Game {
    // The renderer can also read the historical/interpolated view via Run.
    func roadLampOn(_ lamp:MiltonLamp)->Bool {visible.roadLampOn(lamp.poleID)}

    private func lampY(_ p:V2)->Float {max(catalog.contactY(p),catalog.groundMesh(p))}

    func knockLamp(_ contact:LampStrike,_ velocity:V2,_ deliberate:Bool) {
        guard state.lampStreet,state.clock.isFinite,let lamp=catalog.breakawayPoles[contact.id],
              state.lampFalls?[contact.id]==nil,
              (state.lampFalls?.count ?? 0)<LampFall.maxSaved else {return}
        let out=unit(unit(velocity)*0.29-contact.normal*0.71)
        let (heading,stop)=lampLanding(lamp,yawOf(out))
        let repeated=state.lampFalls?.values.contains(where:{state.clock-$0.start<42}) ?? false
        let incident=LampFall(start:state.clock,yaw:heading,stop:stop)
        if state.lampFalls==nil {state.lampFalls=[:]}
        state.lampFalls?[contact.id]=incident
        if state.hours<5.25 || state.hours>20.2 {state.makeNews("blackout")}

        // Independent effect seed: a street fitting never perturbs the
        // particles or event streams subsequently used by missions.
        var rng=RNG(contact.id ^ Int(state.clock.truncatingRemainder(dividingBy:100_000)*60))
        let lateral=right(out),origin=v3(lamp.p,lampY(lamp.p)+0.37)
        for n in 0..<11 where dust.count<96 {
            let motion=out*rng.range(0.63,2.3)+lateral*rng.range(-1.72,1.72)
            dust.append(Fleck(p:origin+v3(lateral*rng.range(-0.09,0.09),0),
                              v:v3(motion,rng.range(0.82,3.34)),life:rng.range(0.10,0.31),
                              color:rgb(n%3==0 ? 0xfff3c5:0xffaa56),size:rng.range(0.019,0.041),luminous:true))
        }
        emit("boulevard lamp down \(contact.id)")
        if state.law.level==0 && (repeated || deliberate) {wanted(1,"Street lamp struck")}
        sound?(.lampDrop)
    }

    private func lampLanding(_ lamp:MiltonLamp,_ heading:Float)->(Float,Float) {
        let base=lampY(lamp.p),r=lamp.height+1.3
        var obstacles=[LampObstacle]()
        let nearby=catalog.walls[Tile(lamp.p,32)] ?? []
        for w in nearby where w.lampID != lamp.poleID && w.shape.distanceTo(lamp.p)<r &&
            (w.lampID == nil || state.roadLampOn(w.lampID!)) {
            obstacles.append(LampObstacle(box:w.shape,base:w.base,top:w.base+w.maxHeight))
        }
        for car in state.parked where distance_squared(lamp.p,car.p)<sq(r+4) {
            let y=lampY(car.p)
            obstacles.append(LampObstacle(box:car.box,base:y,top:y+car.model.height))
        }
        for car in traffic where distance_squared(lamp.p,car.p)<sq(r+4) {
            let y=lampY(car.p)
            obstacles.append(LampObstacle(box:car.box,base:y,top:y+car.model.height))
        }
        for cop in state.law.cops where distance_squared(lamp.p,cop.p)<sq(r+4) {
            let y=lampY(cop.p)
            obstacles.append(LampObstacle(box:cop.hull,base:y,top:y+Vehicle.patrol.height))
        }
        for w in people where distance_squared(lamp.p,w.p)<sq(r+1) {
            let y=lampY(w.p)
            obstacles.append(LampObstacle(box:OBB(w.p,V2(0.69,0.69)),base:y,top:y+w.height*1.74))
        }

        // The shaft and head envelope are sampled through the drop.
        // Check intermediate poses so a lamp cannot land clear on the
        // far side of a pedestrian, vehicle, or nearby wall.
        var samples=[(V3,Float)]()
        for i in 0...9 {
            samples.append((V3(0,mix(0.31,lamp.height,Float(i)/9),0),i==0 ? 0.135:0.091))
        }
        for z:Float in [0.29,0.53,0.78,0.92] {
            samples.append((V3(0,lamp.height-0.018,z),lamp.kind == .sodium ? 0.155:0.186))
        }
        func limit(_ yaw:Float)->Float {
            func clear(_ tilt:Float)->Bool {
                let hinge=LampHinge(lamp,base,yaw:yaw,tilt:tilt)
                for (point,radius) in samples {
                    let q=hinge.at(point)
                    if q.y-radius<lampY(xz(q))+0.012 ||
                       obstacles.contains(where:{$0.hits(q,radius+0.028)}) {return false}
                }
                return true
            }

            var safe:Float=0,blocked=LampFall.limit
            let maxTilt=LampFall.limit
            for i in 1...16 {
                let theta=maxTilt*Float(i)/16
                if clear(theta) {safe=theta}
                else {blocked=theta;break}
            }
            if safe==maxTilt {return safe}
            for _ in 0..<8 {
                let middle=(safe+blocked)*0.5
                if clear(middle) {safe=middle} else {blocked=middle}
            }
            return max(0.025,safe)
        }

        var best=(angle(heading),limit(heading)),score=best.1
        if best.1>=1.49 {return best}
        // Bend around a nearby obstruction only as far as needed, keeping
        // the initial compression direction as the preferred landing.
        for offset:Float in [0.24,-0.24,0.47,-0.47,0.63,-0.63] {
            let yaw=angle(heading+offset),stop=limit(yaw)
            let merit=stop-abs(offset)*0.17
            if merit>score {best=(yaw,stop);score=merit}
            if best.1>=1.49 {break}
        }
        return best
    }

    func repairStreetLamps() {
        guard let damaged=state.lampFalls,!damaged.isEmpty else {return}
        for (id,fall) in damaged where state.clock-fall.start>=LampFall.repairDelay {
            guard let lamp=catalog.breakawayPoles[id] else {state.lampFalls?.removeValue(forKey:id);continue}
            let pole=lamp.p
            let open=OBB(pole,V2(repeating:0.62))
            let occupied:Bool
            if let car=state.car {
                occupied=OBB(state.pos,V2(car.model.width,car.model.length),state.yaw).penetration(open)>0
            } else if state.cycling {
                occupied=OBB(state.pos,V2(0.69,1.78),state.yaw).penetration(open)>0
            } else {occupied=distance_squared(state.pos,pole)<sq(0.71)}
            if occupied || (state.cycleObstacle(pole)?.penetration(open) ?? -1)>0 ||
                state.parked.contains(where:{abs($0.p-pole).max()<5 && $0.box.penetration(open)>0}) ||
                traffic.contains(where:{abs($0.p-pole).max()<5 && $0.box.penetration(open)>0}) ||
                state.law.cops.contains(where:{abs($0.p-pole).max()<5 && $0.hull.penetration(open)>0}) ||
                people.contains(where:{distance_squared($0.p,pole)<sq(0.71)}) {continue}
            state.lampFalls?.removeValue(forKey:id)
        }
        if state.lampFalls?.isEmpty==true {state.lampFalls=nil}
    }

    // A live falling shaft occupies the part of its segment between ankle
    // and head height. Once seated, it has no street collision.
    func fallingLampPush(_ p:V2,_ radius:Float,_ height:Float)->V2 {
        guard let falls=state.roadLampFalls,!falls.isEmpty else {return .zero}
        var push=V2.zero
        for (id,fall) in falls where fall.falling(state.clock) {
            guard let lamp=catalog.breakawayPoles[id],distance_squared(lamp.p,p)<sq(6+radius) else {continue}
            let root=lampY(lamp.p),hinge=fall.pose(lamp,root,state.clock)
            let a=hinge.at(V3(0,LampFall.hingeY,0)),b=hinge.at(V3(0,lamp.height,0))
            let base=lampY(p),low=base+0.22,high=base+height
            let dy=b.y-a.y
            let lo:Float,hi:Float
            if abs(dy)<0.001 {
                guard a.y>=low && a.y<=high else {continue}
                lo=0;hi=1
            } else {
                let u=(low-a.y)/dy,v=(high-a.y)/dy
                lo=max(0,min(u,v));hi=min(1,max(u,v))
            }
            guard lo<=hi else {continue}
            let tail=xz(lerp(a,b,lo)),tip=xz(lerp(a,b,hi))
            let origin=lerp(tail,tip,nearestT(p+push,tail,tip))
            let gap=p+push-origin
            let span=length(gap),need=radius+0.091-span
            if need>0 {
                let out=span>0.001 ? gap/span:right(dir(fall.yaw))
                push+=out*need
            }
        }
        return push
    }
}
