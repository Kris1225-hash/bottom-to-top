import Foundation
import simd

enum KeastCrossingTests {
    static func run(_ c:Catalog) {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/KeastCrossingTests",isDirectory:true)))
        var failed=0,passed=0
        func check(_ yes:Bool,_ name:String) {
            print((yes ? "ok   ":"FAIL ")+name)
            if yes {passed+=1} else {failed+=1}
        }
        guard let lane=c.keastLane,let road=c.world.roads.first(where:{$0.a=="croft0" && $0.b=="croft1"}) else {
            check(false,"Penryn lane");exit(1)
        }
        let open=KeastCrossing(lane:lane,protected:false)
        let closed=KeastCrossing(lane:lane,protected:true)
        let wait=KeastCrossing.holdAt
        let held=open.pose(wait,4,false)
        let inRoad=open.pose(5.5,4,false)
        let greeting=open.pose(17.1,4,false)
        check(held.keast.p==lane.frame.point(KeastCrossing.keastVerge) && held.keast.signal>0.99 &&
              held.win?.p==lane.frame.point(KeastCrossing.winVerge) &&
              inRoad.keast.p==lane.frame.point(KeastCrossing.keastRoad) &&
              inRoad.win?.p==held.win?.p,"Keast signals from the verge and steps into the road before Win")
        check(open.sweep.distanceTo(held.keast.p)>0.29 &&
              open.sweep.distanceTo(held.win!.p)>0.29,"both waiting refuges are outside the sweep")
        check(greeting.greeting && greeting.win?.p==lane.frame.point(KeastCrossing.winGate) &&
              greeting.keast.p==lane.frame.point(KeastCrossing.keastGate) &&
              distance(greeting.keast.p,greeting.win!.p)<1.1 &&
              open.pose(8.5,0,true).win==nil,"both visit actors return to greet at the gate and the van leaves Win absent")

        let dt:Float=1/60
        func start(_ money:Bool,_ stage:OpeStage = .ending,_ clock:Float=0) {
            g.fresh();g.automatic=false;g.crowdClock=450;g.showIntro=0
            g.state.parked=[];g.state.pos=lane.footGate
            let change=ChangeRun(stage:stage,called:true,curtain:clock,money:money,prior:PennyDiary())
            g.state.job=ActiveJob(id:PennyBank.job,time:100,stage:stage.rawValue,
                                  change:change,carID:money ? PennyBank.van:PennyBank.car)
        }
        func car(_ reverse:Bool,_ metres:Float,_ speed:Float,_ model:Vehicle = .hatch)->Traffic {
            let base=reverse ? road.meters-KeastLane.roadStation:KeastLane.roadStation
            let ref=LaneRef(id:road.id,reverse:reverse)
            let at=g.carSample(ref,base+metres)
            return Traffic(ref:ref,s:at.s,speed:speed,wanted:1,p:at.p,yaw:yawOf(at.f),model:model,color:0,lane:0)
        }
        for money in [true,false] {
            start(money,.ending,wait-0.01)
            g.traffic=[car(false,0,8)]
            check(!g.keastSweepClear(open,money:money),"occupied road blocks the "+(money ? "van":"visit")+" ending")
            g.advanceSmallChange(dt)
            check(g.state.penny?.curtain==wait && g.state.penny?.crossingWait != nil,
                  "late car holds both actors at the refuge")
            for _ in 0..<200 where (g.state.penny?.curtain ?? 0)<=wait {g.step(dt,Control())}
            check((g.state.penny?.curtain ?? 0)>wait,"the car already within the sweep leaves before the crossing starts")
        }

        start(false,.ending,wait+0.4)
        g.traffic=[car(false,-27,14,.truck),car(true,-25,14,.van)]
        var intruded=false,stopped=false
        for _ in 0..<315 {
            g.step(dt,Control())
            if g.traffic.contains(where:{$0.box.penetration(closed.sweep)>0.01}) {intruded=true}
            if g.traffic.count==2 && g.traffic.allSatisfy({$0.speed<0.25 && $0.braking}) {stopped=true}
        }
        check(stopped && !intruded,"both directions queue outside the sweep while Win crosses")
        g.state.job?.change?.curtain=KeastCrossing.clearAt(false)+0.1
        for _ in 0..<60 where g.mode == .street {g.step(dt,Control())}
        check(g.traffic.allSatisfy{$0.speed>1.5},"traffic resumes after Keast returns to the gate")

        let fast=car(true,-4.5,21)
        let f=dir(fast.yaw)
        var old=Police(p:fast.p,yaw:fast.yaw,speed:fast.speed)
        // Position a proposed patrol pose outside each end of a broad
        // movement to ensure the continuous crossing barrier catches it.
        old.p-=f*3
        var moved=old
        moved.p+=f*13
        check(closed.entry(old.hull,f) != nil && open.yieldLimit(old.hull,f,30)==nil &&
              closed.yieldLimit(old.hull,f,30) != nil,"an unavoidable late approach can clear before commitment only")
        start(false,.ending,wait+0.3)
        g.keepPatrolClear(&moved,old,keast:closed)
        check(moved.speed==0 && moved.hull.penetration(closed.sweep)<=0.006,
              "the swept patrol stop holds even a late turning or overspeed approach")
        let patrolApproach=car(false,-20,11)
        g.state.law.level=1
        g.state.law.spawn=600
        g.state.law.cops=[Police(p:patrolApproach.p,yaw:patrolApproach.yaw,speed:patrolApproach.speed)]
        var policeEntered=false,hadPatrol=false
        for _ in 0..<180 {
            g.step(dt,Control())
            hadPatrol=hadPatrol || !g.state.law.cops.isEmpty
            if g.state.law.cops.contains(where:{$0.hull.penetration(closed.sweep)>0.01}) {policeEntered=true}
        }
        check(hadPatrol && !policeEntered,"the live patrol update honours the scene reservation")

        start(true,.delivery)
        g.state.pos=lane.frame.point(V2(-4.07,0))
        g.traffic=[car(false,-25,12),car(true,-25,12)]
        for _ in 0..<195 {g.step(dt,Control())}
        check(g.traffic.count==2 && g.traffic.allSatisfy{$0.speed<0.25},"both directions yield while Jo waits at the verge in the van ending")

        // A badly parked vehicle can be inside the broad traffic sweep
        // without touching either pedestrian trajectory.
        let side=OBB(lane.frame.point(V2(-3,3.45)),V2(Vehicle.hatch.width,Vehicle.hatch.length),lane.frame.yaw)
        check(side.penetration(open.sweep)>0 && !open.parkedBlocks(side,false),
              "static clearance checks the actual walked paths rather than the traffic envelope")
        start(false,.driving)
        let bad=lane.frame.point(V2(-5.22,0.1))
        let sideways=lane.bayYaw+pi*0.5
        g.enter(Parked(id:PennyBank.car,p:bad,yaw:sideways,model:.classic,color:0))
        g.toggleVehicle()
        check(g.state.driving && g.notice==g.keastParkingHint,"F keeps Jo in a car blocking Win's refuge and explains how to clear it")
        g.state.pos=lane.frame.point(V2(-7.7,0.1))
        check(!g.bankWheel(),"the same sideways heading is accepted farther into the lay-by")
        g.state.pos=lane.bay;g.state.yaw=lane.bayYaw
        g.toggleVehicle()
        check(!g.state.driving,"a corrected landing can complete the ordinary door exit")

        start(false,.delivery)
        g.state.parked=[Parked(id:PennyBank.car,p:bad,yaw:sideways,model:.classic,color:0)]
        g.action()
        check(g.state.penny?.stage == .delivery && g.notice==g.keastParkingHint,
              "an older save with its own car in the way gets immediate re-parking guidance at the gate")
        g.state.parked[0].p=lane.bay;g.state.parked[0].yaw=lane.bayYaw
        g.action()
        check(g.state.penny?.stage == .ending,"re-parking releases the gate without a reset")

        start(false,.ending,wait-0.001)
        g.state.parked=[Parked(id:24999,p:lane.frame.point(.zero),yaw:lane.frame.yaw,model:.van,color:0)]
        for _ in 0..<1100 where g.state.penny?.stage == .ending {g.step(dt,Control())}
        check(g.state.penny?.stage == .delivery && !g.state.atBank && g.state.pennyBook?.paid != 2,
              "a permanent obstruction returns control without walking Win through a parked van or granting success")
        print("\(passed) Penryn checks • \(failed) failed")
        if failed>0 {exit(1)}
    }
}
