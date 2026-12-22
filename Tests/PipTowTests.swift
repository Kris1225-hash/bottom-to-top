import Foundation
import simd

func pipTowTests(_ map:Catalog,_ check:(Bool,String)->Void)throws {
    let w=map.world
    guard let route=PipTow.Route(w),let busRoute=PipBus.Route(w) else {
        check(false,"Pip tow • Lizard and Helston road layout");return
    }
    let dt:Float=1/60
    let waiting=PipBus()
    let originalBus=PipTow.Obstacle.car(waiting.pose(on:busRoute).box,0)
    let parked=map.vehicles.filter{$0.onStreet && distance_squared($0.p,V2(0,115))<sq(276)}
        .map{PipTow.Obstacle(box:$0.box)}
    let receive=JSONDecoder(),send=JSONEncoder()
    var tow=PipTow()
    check(!tow.exists && tow.step(dt,on:route).isEmpty,"Pip tow • dormant until the opening calls")
    tow.start()
    var state=tow.pose(on:route)
    let occupant=PipTow.Obstacle.foot(state.axle)
    check(tow.step(dt,on:route,obstacles:parked+[occupant],bus:originalBus).isEmpty && !tow.exists,
          "Pip tow • a walker on the starting footprint postpones admission")
    _=tow.step(dt,on:route,obstacles:parked,bus:originalBus,canEnter:false)
    check(!tow.exists,"Pip tow • starts only when allowed into the shot")
    for _ in 0..<60 {_=tow.step(dt,on:route,obstacles:parked,bus:originalBus,locked:true)}
    check(tow.exists && tow.station==PipTow.startStation && tow.speed==0 && tow.phase == .waiting,
          "Pip tow • camera lock holds the coupled running gear at rest")

    // Sweep Jo's proposed real chassis path across each part of the
    // combination. Test the reverse sweep on its own so escape is free.
    for (i,body) in state.hulls.enumerated() {
        let a=body.p-body.r*6,b=body.p+body.r*6,yaw=yawOf(body.r)
        let motion=PavementContact.Motion(from:a,to:b,yaw:yaw,endYaw:yaw,model:.hatch)
        let out=PavementContact.Motion(from:a,to:a-body.r*3,yaw:yaw,endYaw:yaw,model:.hatch)
        let contact=tow.stop(motion,on:route)
        check(contact.map{0<$0 && $0<1}==true && tow.stop(out,on:route)==nil,
              "Pip tow • compound sweep \(i) is solid and escape remains open")
    }
    check(tow.footObstacles(near:state.axle,on:route).count>=2 &&
          !tow.spawnClear(state.axle,0.6,on:route) &&
          tow.spawnClear(state.axle+V2(30,0),0.6,on:route),"Pip tow • authentic footprint for feet and traffic seeds")

    var events=[PipTow.Event](),passTick=0
    var minBus=Float.infinity,minPark=Float.infinity,minEdge=Float.infinity
    var sideSlip:Float=0,maxSlip:Float=0,hitchError:Float=0,top:Float=0
    var archive:PipTow?,archivePass=true
    for i in 0..<1280 {
        let e=tow.step(dt,on:route,obstacles:parked,bus:originalBus,canRetire:true)
        if e.contains(.passes) {passTick=i}
        events+=e
        let next=tow.pose(on:route)
        if i==337 {archive=try receive.decode(PipTow.self,from:send.encode(tow))}
        else if var reloaded=archive {
            let same=reloaded.step(dt,on:route,obstacles:parked,bus:originalBus,canRetire:true)
            let pose=reloaded.pose(on:route)
            archivePass = archivePass && same==e && next.axle==pose.axle && next.yaw==pose.yaw &&
                next.trailerTravel==pose.trailerTravel && reloaded.valid(on:route)
            archive=reloaded
        }
        maxSlip=max(maxSlip,abs(angle(next.yaw-next.trailerYaw)))
        sideSlip=max(sideSlip,abs(dot(next.axle-state.axle,right(dir(next.trailerYaw)))))
        hitchError=max(hitchError,abs(distance(next.hitch,next.axle)-PipTow.axleFromHitch))
        top=max(top,next.speed)
        for hull in next.hulls {
            minBus=min(minBus,-hull.penetration(originalBus.box))
            minPark=min(minPark,parked.map{-hull.penetration($0.box)}.min() ?? .infinity)
            let f = -right(hull.r)
            for x:Float in [-1,0,1] {for z:Float in [-1,0,1] {
                let p=hull.p+hull.r*hull.half.x*x+f*hull.half.y*z
                minEdge=min(minEdge,-w.edgeDistance(p))
            }}
        }
        state=next
        if tow.phase == .gone {break}
    }
    check(events==[.pullsAway,.passes,.pastBus,.gone] && (178...212).contains(passTick) && tow.passing,
          "Pip tow • continuous live take, pass at \(Float(passTick)/60) s and retire")
    check(minBus>1.05 && minPark>0.92 && minEdge>0.49,
          "Pip tow • clears waiting Wren \(minBus) m, parked cars \(minPark) m and road edge \(minEdge) m")
    check(maxSlip>0.13 && maxSlip<0.30 && sideSlip<0.00017 && hitchError<0.00007 && top<10.39,
          "Pip tow • articulates, no sideways axle slide, rigid coupling and road pace")
    check(archive != nil && archivePass,"Pip tow • exact saved resumption through the pass and retirement")

    // The oncoming van follows the existing negative direction of lane
    // zero. The trailer must wait on its own side, then take the gap.
    do {
        let road=w.roads[0]
        var crossing=PipTow(),clearance=Float.infinity,yielded=false,hasPassed=false
        crossing.start()
        for i in 0..<1080 {
            let s=max(0,110-Float(i)*dt*16)
            let q=road.sample(road.meters-s,reverse:true,offset:-road.style.lane)
            let van=PipTow.Obstacle(box:OBB(q.p,V2(2.08,5.35),yawOf(q.f)),
                                     velocity:q.f*16,southboundStation:s)
            let blocks=i<400 ? parked+[van]:parked
            let out=crossing.step(dt,on:route,obstacles:blocks,bus:originalBus)
            if crossing.station>PipTow.startStation+5 && crossing.station<PipTow.Route.gate+0.012 &&
                crossing.speed<0.33 && !crossing.passing && i<400 {yielded=true}
            if i<400 {clearance=min(clearance,crossing.pose(on:route).hulls.map{-van.box.penetration($0)}.min() ?? .infinity)}
            hasPassed = hasPassed || out.contains(.pastBus)
        }
        check(yielded && hasPassed && clearance>0.91,
              "Pip tow • oncoming A3083 arrival holds the pass, then clears with \(clearance) m between")
    }

    do {
        var off=PipTow(),movingBus=PipBus()
        off.start();movingBus.ignite();movingBus.release()
        var minGap=Float.infinity
        for _ in 0..<1110 {
            let planner=movingBus.pose(on:busRoute)
            let convoy=off.exists ? off.pose(on:route).hulls.map{PipBus.Obstacle(box:$0)}:[]
            _=movingBus.step(dt,on:busRoute,obstacles:convoy)
            let bus=movingBus.pose(on:busRoute)
            _=off.step(dt,on:route,obstacles:parked,bus:PipTow.Obstacle.car(bus.box,bus.speed))
            minGap=min(minGap,off.pose(on:route).hulls.map{-planner.box.penetration($0)}.min() ?? .infinity)
        }
        check(off.station>120 && movingBus.travel>105 && minGap>0.95,
              "Pip tow • real moving bus and full convoy remain separated by \(minGap) m")
    }

    do {
        var interrupted=PipTow()
        interrupted.start()
        let walker=PipTow.Obstacle.foot(V2(0.20,33.0))
        var clear=Float.infinity,stopped=false,restarted=false
        for i in 0..<910 {
            let foot=i>100 && i<430 ? [walker]:[]
            let previous=interrupted.pose(on:route)
            _=interrupted.step(dt,on:route,obstacles:parked+foot,bus:originalBus)
            let now=interrupted.pose(on:route)
            if !foot.isEmpty {
                clear=min(clear,now.hulls.map{-walker.box.penetration($0)}.min() ?? .infinity)
                stopped = stopped || (interrupted.station>21 && now.speed<0.32)
            } else if i>=430 && distance(previous.p,now.p)>0.055 {restarted=true}
        }
        check(clear>0.29 && stopped && restarted && interrupted.station>70,
              "Pip tow • yields for a pedestrian in the passing corridor, restarts without a place reset")
    }

    do {
        var plain=PipTow()
        plain.start()
        for _ in 0..<840 {_=plain.step(dt,on:route,obstacles:parked)}
        check(!plain.passing && plain.station>110,"Pip tow • normal left lane when no bus occupies it")
        plain.retireWhenClear()
        _=plain.step(dt,on:route,obstacles:parked)
        check(plain.exists && plain.step(dt,on:route,obstacles:parked,canRetire:true)==[.gone] &&
              !plain.exists && plain.step(dt,on:route).isEmpty,"Pip tow • early retirement respects visibility and emits once")
    }
}
