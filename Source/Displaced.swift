import Foundation
import simd

struct DisplacedDriverPose {
    let p:V2
    let yaw,phase,pace,glance:Float
    let driverID:Int
    let model:Vehicle
}

// Keep the traffic driver alive in scene state after their car changes hands.
struct DisplacedDriver {
    let car:Parked
    let lane:LaneRef
    let along:Float
    let driverID:Int
    var exitTransfer:VehicleTransfer?
    var p:V2
    var yaw:Float
    var phase:Float=0
    var pace:Float=0
    var glance:Float=0
    var onFoot:Float=0
    var waypoints=[V2]()
    var reconsider:Float=0

    init(_ car:Parked,_ driver:Traffic,_ landing:V2) {
        self.car=car;lane=driver.ref;along=driver.s;driverID=Int((driver.wanted-0.8)*1300)+530
        p=landing;yaw=yawOf(car.p-landing)
        exitTransfer=VehicleTransfer(car,landing,yaw,false)
    }

    var pose:DisplacedDriverPose? {
        guard exitTransfer==nil else {return nil}
        return DisplacedDriverPose(p:p,yaw:yaw,phase:phase,pace:pace,glance:glance,driverID:driverID,model:car.model)
    }

    var bark:String {
        ["Hey! That’s my car!","Oi! Where are you going?","What are you doing?","Hey! Stop!"][abs(driverID)%4]
    }
}

extension Game {
    // Reserve a landing behind the right-hand door, outside its sweep.
    // The reverse seat animation takes the driver the rest of the way.
    func displacedDriver(for driver:Traffic,car:Parked)->DisplacedDriver? {
        let shape=DoorShape(car.model),f=dir(car.yaw),r=right(f)
        let foot=car.p+f*(shape.back-0.283)
        let sill=foot+r*(shape.x+0.20)
        let across=max(shape.x+0.57,car.model.width*0.5+0.42)
        for retreat:Float in [0.53,0.29,0,-0.21] {
            let landing=foot+r*across-f*retreat
            guard distance_squared(landing,state.pos)>=sq(0.56),
                  abs(catalog.contactY(landing)-catalog.contactY(car.p))<0.30,
                  displacedPathClear(sill,landing,omitting:car.id),
                  displacedTrafficClear(landing,omitting:driver) else {continue}
            return DisplacedDriver(car,driver,landing)
        }
        return nil
    }

    var displacementBlocksEntry:Bool {
        guard let id=state.car?.id else {return false}
        // The next body at the right door waits for the previous one to
        // step back. A blocked pavement must never deadlock the controls.
        let sameSide=transfer?.side==1
        return displacedDrivers.contains {$0.car.id==id && ($0.exitTransfer != nil || (sameSide && $0.onFoot<0.54))}
    }

    func stepDisplacedDrivers(_ dt:Float) {
        if displacedDrivers.isEmpty {return}
        displacedDrivers.removeAll {distance_squared($0.p,state.pos)>sq(183)}
        for i in displacedDrivers.indices {
            var driver=displacedDrivers[i]
            if var exit=driver.exitTransfer {
                let before=exit.age
                exit.age+=dt
                if before<exit.opening && exit.age>=exit.opening {sound?(.latch)}
                if before<exit.shutting && exit.age>=exit.shutting {
                    sound?(DoorShape(exit.car.model).tall ? .vanDoor:.door)
                }
                driver.exitTransfer=exit.age<exit.duration ? exit:nil
            } else {
                walkDisplacedDriver(&driver,dt)
            }
            displacedDrivers[i]=driver
        }
    }

    // Give pedestrians a space to clear the lane, even if their stolen
    // car has already pulled out. Use the same braking law as queued cars.
    func displacedDriverTrafficLimit(_ car:Traffic)->Float? {
        displacedDriverTrafficLimit(car.p,car.yaw,car.model,car.speed)
    }

    func displacedDriverTrafficLimit(_ p:V2,_ yaw:Float,_ model:Vehicle,_ speed:Float)->Float? {
        let f=dir(yaw),r=right(f)
        let look=max(11,sq(speed)/19+7)
        var limit:Float?
        for driver in displacedDrivers {
            let direction=driver.waypoints.first.map{unit($0-driver.p)} ?? .zero
            for step:Float in [0,0.82] {
                let relative=driver.p+direction*step-p
                let along=dot(relative,f)
                guard along>0,along<look,abs(dot(relative,r))<model.width*0.5+0.91 else {continue}
                let gap=along-model.length*0.5-0.40
                let cap=Traffic.following(gap,0,speed)
                limit=min(limit ?? cap,cap)
            }
        }
        return limit
    }

    private func walkDisplacedDriver(_ driver:inout DisplacedDriver,_ dt:Float) {
        driver.onFoot+=dt
        let onPavement=world.pedestrianEdge(driver.p)>0.49
        let watch=state.car?.id==driver.car.id ? state.pos:driver.car.p
        let regard=yawOf(watch-driver.p)
        if driver.waypoints.isEmpty && !onPavement && driver.reconsider<=0 {
            driver.waypoints=displacedRoute(driver)
            driver.reconsider=0.9
        }
        var aim=regard
        var pace:Float=0
        // A small pause at the door reads as a reaction before they hurry off.
        if let target=driver.waypoints.first,driver.onFoot>0.22 {
            let span=distance(driver.p,target)
            let landing=driver.waypoints.count==1
            aim=yawOf(target-driver.p)
            let stride=mix(1.10,2.24,ease(0.20,0.71,driver.onFoot))
                * (landing ? mix(0.44,1,ease(0.03,0.82,span)):1)
            let step=min(stride*dt,span)
            let next=driver.p+dir(aim)*step
            if displacedFootClear(next), abs(catalog.contactY(next)-catalog.contactY(driver.p))<0.30,
               displacedTrafficClear(next) {
                pace=step/dt
                driver.p=next
                driver.phase+=Gait(pace).advance(step,1)
                if span<0.05 {driver.waypoints.removeFirst()}
                driver.reconsider=0.64
            } else if driver.reconsider<=0 {
                driver.waypoints.removeAll(keepingCapacity:true)
            }
        }
        driver.reconsider-=dt
        driver.pace=mix(driver.pace,pace,min(1,dt*15))
        driver.yaw+=clamp(angle(aim-driver.yaw),-dt*5,dt*5)
        let lookBack=clamp(angle(regard-driver.yaw),-0.73,0.73)*(1-ease(2.5,6.5,driver.onFoot))
        driver.glance=mix(driver.glance,lookBack,min(1,dt*7))
    }

    // British traffic keeps left. Reach the nearside verge by going around
    // the car, so the driver never sets a course through opposing traffic.
    private func displacedRoute(_ driver:DisplacedDriver)->[V2] {
        guard world.roads.indices.contains(driver.lane.id) else {return []}
        let road=world.roads[driver.lane.id],car=driver.car
        let f=dir(car.yaw),r=right(f)
        let halfLength=car.model.length*0.5,halfWidth=car.model.width*0.5
        var best=[V2]()
        var shortest=Float.greatestFiniteMagnitude
        for sign:Float in [-1,1] {
            let around=car.p+f*(sign*(halfLength+0.80))
            let corner=around+r*(halfWidth+0.64)
            for depth:Float in [0.68,1.24,2.0] {
                let verge=road.sample(driver.along+sign*(halfLength+1.15),reverse:driver.lane.reverse,
                                       offset:-(road.style.width*0.5+depth)).p
                guard distance_squared(verge,driver.p)<sq(15),world.pedestrianEdge(verge)>0.49 else {continue}
                let paths=[[verge],[corner,verge]]
                for path in paths {
                    var from=driver.p,total:Float=0
                    for to in path {
                        if !displacedPathClear(from,to) {total = .infinity;break}
                        total+=distance(from,to)
                        from=to
                    }
                    if total<shortest {shortest=total;best=path}
                }
            }
        }
        return best
    }

    private func displacedPathClear(_ from:V2,_ to:V2,omitting id:Int?=nil)->Bool {
        let samples=max(1,Int(ceil(distance(from,to)/0.27)))
        var level=catalog.contactY(from)
        for sample in 1...samples {
            let p=lerp(from,to,Float(sample)/Float(samples))
            guard displacedFootClear(p,omitting:id) else {return false}
            let floor=catalog.contactY(p)
            if abs(floor-level)>0.31 {return false}
            level=floor
        }
        return true
    }

    private func displacedFootClear(_ p:V2,omitting id:Int?=nil)->Bool {
        let radius:Float=0.36
        guard !MeridianSentries.enters(p,radius:radius),!floorHazard(p),catalog.clearForFoot(p,radius),
              length_squared(catalog.countryCollision(p,radius))<0.0001,
              (state.streetCycleObstacle(p)?.distanceTo(p) ?? 2)>radius else {return false}
        if onPublicStreet,let car=state.car,car.id != id,
           OBB(state.pos,V2(car.model.width,car.model.length),state.yaw).distanceTo(p)<radius {return false}
        return !state.parked.contains {car in
            car.onStreet && car.id != id && distance_squared(car.p,p)<sq(6) && car.box.distanceTo(p)<radius
        }
    }

    private func displacedTrafficClear(_ p:V2,omitting source:Traffic?=nil)->Bool {
        func blocks(_ box:OBB,_ speed:Float)->Bool {
            let q=box.local(p)
            if box.distanceTo(p)<0.49 {return true}
            // A stationary queue leaves a usable gap. A rolling car
            // needs enough space to stop before this footstep.
            let clearance=q.y-box.half.y
            return speed>0.28 && clearance>0 && clearance<speed*0.42+sq(speed)/27
                && abs(q.x)<box.half.x+0.66
        }
        for car in traffic where distance_squared(car.p,p)<sq(86) {
            if let source,source.ref==car.ref && source.p==car.p {continue}
            if blocks(car.box,car.speed) {return false}
        }
        for cop in state.law.cops where distance_squared(cop.p,p)<sq(86) {
            if blocks(OBB(cop.p,V2(Vehicle.patrol.width,Vehicle.patrol.length),cop.yaw),cop.speed) {return false}
        }
        if onPublicStreet,source==nil,let car=state.car {
            let yaw=state.yaw+(state.speed<0 ? pi:0)
            if blocks(OBB(state.pos,V2(car.model.width,car.model.length),yaw),abs(state.speed)) {return false}
        }
        return true
    }
}
