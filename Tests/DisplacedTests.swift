import Foundation
import simd

extension Jobs {
    static func displacedTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let w=c.world,dt:Float=1/60
        let model=Vehicle.hatch
        let bank=SaveBank(URL(fileURLWithPath:"Build/DisplacedCheck",isDirectory:true))
        let g=Game(c,bank)
        g.automatic=false;g.routeEnabled=false

        // Use a stretch of the real atlas with room to walk around the
        // rear bumper. Keep unrelated road furniture out of the fixture.
        var scene:(Traffic,V2)?
        for road in w.roads where road.trunk && road.meters>160 && [.lane,.primary,.urban].contains(road.style) {
            for fraction:Float in [0.5,0.4,0.6] {
                let along=road.meters*fraction
                let frame=road.sample(along,offset:-road.style.lane)
                let f=frame.f,r=right(f)
                let verge=road.sample(along-3.12,offset:-(road.style.width*0.5+0.68)).p
                let landing=frame.p+r*1.45-f*0.61
                let corner=frame.p+r*1.57-f*2.77
                guard frame.p.y>350,w.nearest(frame.p).id==road.id,w.pedestrianEdge(verge)>0.60 else {continue}
                func clear(_ from:V2,_ to:V2)->Bool {
                    var last=c.contactY(from)
                    for step in 0...20 {
                        let p=lerp(from,to,Float(step)/20),y=c.contactY(p)
                        if g.floorHazard(p) || !c.clearForFoot(p,0.52) || abs(y-last)>0.14 ||
                            length_squared(c.countryCollision(p,0.52))>0.0001 {return false}
                        last=y
                    }
                    return true
                }
                guard clear(frame.p,landing),clear(landing,corner),clear(corner,verge) else {continue}
                let traffic=Traffic(ref:LaneRef(id:road.id),s:along,speed:2.5,wanted:0.94,
                                    p:frame.p,yaw:yawOf(f),model:model,color:model.paint,lane:0)
                scene=(traffic,frame.p+r*2.42+f*0.51)
                break
            }
            if scene != nil {break}
        }
        check(scene != nil,"clear live road fixture for a driver-side handoff")
        guard let (driver,jo)=scene else {return}
        let f=dir(driver.yaw),r=right(f)
        func stage(_ traffic:[Traffic]) {
            g.fresh()
            g.crowdClock=600
            g.state.parked=[]
            g.state.pos=jo;g.state.yaw=yawOf(-r)
            g.traffic=traffic
        }

        var fast=driver
        fast.speed=6.1
        stage([fast]);g.toggleVehicle()
        check(!g.state.driving && g.traffic.count==1 && g.displacedDrivers.isEmpty,"fast traffic is outside vehicle interaction")

        var blocker=driver
        blocker.p=driver.p+r*1.47-f*0.66
        blocker.speed=0;blocker.model = .van
        stage([driver,blocker]);g.toggleVehicle()
        check(!g.state.driving && g.traffic.count==2 && g.state.law.level==0 && g.displacedDrivers.isEmpty,
              "a vehicle across the landing blocks theft without removing either driver")

        stage([driver]);g.toggleVehicle()
        guard let taken=g.state.car,let displaced=g.displacedDrivers.first else {
            check(false,"F transfers the slow vehicle and keeps its driver");return
        }
        let expectedDriverID=Int((driver.wanted-0.8)*1300)+530
        check(g.traffic.isEmpty && taken.model==model && taken.color==driver.color &&
              displaced.driverID==expectedDriverID && displaced.car.id==taken.id &&
              displaced.exitTransfer?.side==1 && displaced.exitTransfer?.entering==false && displaced.pose==nil,
              "F transfers the car while its original driver starts the right-hand exit")
        check(g.state.law.level==2 && g.state.law.getaway?.reported == .driver(taken.id,model),
              "the vehicle theft dispatch identifies the stolen car")
        let archive=Archive(run:g.state,checkpoint:nil,saved:Date(timeIntervalSince1970:0))

        // Suppress fresh patrol spawning during the isolated animation and
        // walking assertions. The report was verified before this override.
        g.state.law.spawn=600
        var cues=[Sound]()
        g.sound={cues.append($0)}
        for _ in 0..<30 {g.step(dt,Control(gas:1))}
        check(g.displacementBlocksEntry && (g.displacedDrivers.first?.exitTransfer?.angle ?? 0)>0.5 &&
              g.transfer?.age==0 && g.state.speed==0 && distance_squared(g.state.pos,taken.p)<0.001 && cues.contains(.latch),
              "the right-hand door opens and Jo waits even with the accelerator held")
        g.toggleVehicle()
        check(g.state.car?.id==taken.id && g.displacementBlocksEntry,"pressing F again leaves the handoff in progress")

        for _ in 0..<90 where g.displacedDrivers.first?.pose==nil {g.step(dt,Control())}
        guard let firstPose=g.displacedDrivers.first?.pose else {check(false,"driver reaches a standing pose");return}
        check(g.transfer?.entering==true &&
              distance_squared(firstPose.p,displaced.p)<0.001 && taken.box.distanceTo(firstPose.p)>0.35 && cues.contains(.door),
              "the driver-door exit ends at a standing pose outside the body")

        for _ in 0..<21 {g.step(dt,Control())}
        if let before=g.displacedDrivers.first,let target=before.waypoints.first {
            let move=unit(target-before.p)
            blocker.p=before.p+move*(blocker.model.width*0.5+0.495)
            blocker.yaw=yawOf(right(move))
            g.traffic=[blocker]
            g.stepDisplacedDrivers(dt)
            check(g.displacedDrivers.first?.p==before.p,"driver waits when a stopped vehicle cuts across the next step")
            g.traffic=[]
        } else {check(false,"driver plans a path towards the nearside verge")}

        var traversed=false,clear=true
        for _ in 0..<540 {
            g.step(dt,Control())
            guard let pose=g.displacedDrivers.first?.pose else {clear=false;break}
            traversed=traversed || pose.pace>0.8 && pose.phase>0.3
            clear=clear && taken.box.distanceTo(pose.p)>0.35 && c.clearForFoot(pose.p,0.35) && !g.floorHazard(pose.p)
        }
        if let verge=g.displacedDrivers.first?.pose {
            check(traversed && clear && w.pedestrianEdge(verge.p)>0.49 && dot(verge.p-taken.p,r)<0 && verge.pace<0.10,
                  "driver walks around the car and settles on the nearside verge without clipping")
            for _ in 0..<18 {g.step(dt,Control(gas:1))}
            check(g.transfer==nil && !g.displacementBlocksEntry && g.state.speed>1.2,
                  "Jo can drive away after the driver clears the door")
            g.state.pos=verge.p+r*40;g.stepDisplacedDrivers(dt)
            check(g.displacedDrivers.count==1,"the former driver remains after Jo leaves the immediate scene")
            g.state.pos=verge.p+r*184;g.stepDisplacedDrivers(dt)
            check(g.displacedDrivers.isEmpty,"the displaced driver culls at pedestrian distance")
        } else {check(false,"driver remains present throughout the walk")}

        stage([driver]);g.toggleVehicle()
        if let former=g.displacedDrivers.first {
            let follower=Traffic(ref:driver.ref,s:driver.s-7,speed:10,wanted:1,
                                 p:former.p-f*7,yaw:driver.yaw,model:model,color:0,lane:0)
            g.state.car=nil;g.state.pos=driver.p-r*18
            g.traffic=[follower];g.updateTraffic(dt)
            let slowed=g.traffic.first?.speed ?? 0
            g.displacedDrivers=[];g.traffic=[follower];g.updateTraffic(dt)
            check(slowed<follower.speed && (g.traffic.first?.speed ?? 0)>slowed,
                  "an approaching traffic car brakes for the reserved landing")
        } else {check(false,"driver is present for the traffic yielding check")}

        stage([driver]);g.toggleVehicle()
        let bytes=try JSONEncoder().encode(archive)
        g.restore(try JSONDecoder().decode(Archive.self,from:bytes))
        check(g.displacedDrivers.isEmpty && g.transfer==nil && !g.displacementBlocksEntry &&
              g.state.car?.id==taken.id && g.state.law.getaway?.reported == .driver(taken.id,model),
              "restoring keeps the stolen car and pursuit without replaying the handoff")
    }
}
