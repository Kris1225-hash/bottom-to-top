import Foundation
import simd

func busTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
    let bank=SaveBank(URL(fileURLWithPath:"Build/WrenRoadBook"))
    let g=Game(c,bank)
    g.automatic=false;g.weather = .staged
    let service=c.steel
    guard let bay=c.vehicles.first(where:{$0.model == .wren}) else {throw JobTestError.fail("missing bus")}
    check(bay.id==c.vehicles.count-1 && bay.p==service.bay && service.depot.lane.id != service.terminal.lane.id,
          "Append the Wren without changing any other fleet ID")
    let key=c.site(SteelEnd.dispatchID)
    check(key.fixture==nil && key.interaction==SteelEnd.release && !c.clearForFoot(SteelEnd.staffBox,0.35) &&
          c.clearForFoot(key.interaction,0.45),"No duplicate relay between the guard and the platform bell")
    let road=c.world.roads[service.depot.lane.id]
    check(road.code=="RIVER ST" && c.paved(bay.p) && c.world.nearest(bay.p,extended:true).edge>bay.model.width,
          "Depot is clear of both lanes")
    check(distance(service.punch,SteelValley.clockAnchor)<0.4,"Clock save anchor on the depot mat")
    let d=service.depot
    for east in [false,true] {
        let order=SteelValley.order(east)
        var prev=d
        for id in order {
            let s=service.stops[id]
            var nav=NavPath()
            nav.update(c.world,prev.key=="wren" ? service.bay:prev.dock,s.dock,s.key,0.03,stand:s,heading:prev.forward)
            let aligned=nav.points.dropLast().last{distance($0,s.dock)>6}
            check(aligned.map{dot(unit(s.dock-$0),s.forward)>0.96}==true && nav.distance<995,
                  "Follow the service in the correct direction to "+s.title)
            prev=s
        }
        check(order.prefix(2)==[0,1] && order.last==7 && order.count==Set(order).count,"Both services share the works and terminus")
    }
    for s in service.stops {
        let dock=OBB(s.dock,V2(bay.model.width,bay.model.length),s.yaw)
        let walls=c.walls[Tile(s.dock,32)] ?? []
        let road=c.world.roads[s.lane.id]
        let crossing=c.zebras[road.id]?.at(road,s.lane.reverse)
        check(walls.allSatisfy{$0.shape.penetration(dock) < -0.35} && abs((crossing ?? -100)-s.distance)>30,
              s.title+" door landing clear of furniture and crossings")
        check((-12...12).allSatisfy{c.clearForFoot(s.point(-1.59,Float($0)*0.42),0.405)},
              s.title+" continuous footway and room for passengers")
        check(c.clearForFoot(s.point(-3.11,0.28),0.34) && !c.clearForFoot(s.point(-3.95,0.28),0.34) &&
              !c.clearForFoot(s.flag,0.19),s.title+" accessible shelter, solid bench and post")
        check(c.paved(s.shelter) && c.paved(s.point(-3.34,1.17)),s.title+" apron under the canopy")
    }
    // A saved journey and its retry can be on different sides of town.
    // Relocate all three kinds of object independently without losing IDs.
    let fittings=c.millStock.values.flatMap{$0}.sorted{$0.base.x<$1.base.x}
    var stockSave=Run(c)
    func fixture(_ kind:MillLoad)throws->V2 {
        xz(try require(fittings.first{$0.name==kind.rawValue},"Missing "+kind.rawValue).base)
    }
    stockSave.pos=try fixture(.toolstore)
    stockSave.cash=1146;stockSave.revision=19
    stockSave.bike=Bicycle()
    stockSave.bike?.stand=try fixture(.stripcoil)
    stockSave.parked[0].p=try fixture(.barrack)
    var retry=stockSave
    retry.car=retry.parked.removeFirst();retry.pos=retry.car!.p
    retry.car?.hp=56;retry.speed=3.4
    try bank.save(stockSave,retry)
    g.load()
    let recovered=try require(g.checkpoint,"V19 retry")
    let shifted=try require(recovered.car,"V19 driving")
    let rackBike=try require(g.state.plover.box,"V19 bicycle")
    func free(_ b:OBB)->Bool {
        (c.walls[Tile(b.p,32)] ?? []).allSatisfy{$0.shape.penetration(b) < -0.02}
    }
    check(g.state.revision==Run.currentRevision && recovered.revision==Run.currentRevision &&
          g.state.pos != stockSave.pos && c.clearForFoot(g.state.pos,0.38) && g.state.cash==1146,
          "Saved walker leaves the new tool store")
    check(free(rackBike) && g.state.bike?.stand != stockSave.bike?.stand && free(g.state.parked[0].box) &&
          g.state.parked[0].id==stockSave.parked[0].id,"Recover both parked vehicles from the steel yards")
    check(shifted.id==retry.car?.id && shifted.hp==56 && shifted.p==recovered.pos && recovered.speed==0 &&
          shifted.p != retry.pos && free(shifted.box),"Retry rolls clear of the new bar rack with health intact")
    let migrated=g.state
    g.store();g.load()
    check(g.state.pos==migrated.pos && g.state.parked[0].p==migrated.parked[0].p &&
          g.state.bike?.stand==migrated.bike?.stand && g.checkpoint?.pos==shifted.p,
          "No second relocation when saving in the steel yards")
    var walk=Run(c)
    walk.pos=service.stops[2].flag;walk.revision=17;walk.cash=332
    walk.bike=Bicycle()
    walk.bike?.stand=service.stops[1].shelter
    var parkedCar=walk
    parkedCar.pos=service.office
    parkedCar.car=parkedCar.parked.removeFirst()
    parkedCar.car?.p=service.office;parkedCar.car?.hp=77
    g.restore(Archive(run:walk,checkpoint:parkedCar,saved:Date()))
    check(c.clearForFoot(g.state.pos,0.39) && g.state.cash==332 && g.state.pos != walk.pos,
          "Move a V17 saved walker out of a flagpole")
    let before=try require(g.checkpoint,"V17 retry")
    check(before.pos != service.office && before.car?.p==before.pos && before.car?.hp==77,"Move a V17 driven car outside the time office")
    if let bike=g.state.plover.box {
        check((c.walls[Tile(bike.p,32)] ?? []).allSatisfy{$0.shape.penetration(bike)<0},"V17 parked bike clears the new bench")
    } else {check(false,"Preserve V17 parked bike")}
    for x:Float in [-10.45,-8.6,-7,-5.5,-3.71] {
        let clear=(-10...10).allSatisfy{z in
            let p=d.point(x,Float(z))
            return c.paved(p) && c.groundMesh(p)<grade(p.y)+0.176
        }
        check(clear,"Depot paving above the terrain on cross section "+String(x))
    }
    var foot=Run(c)
    foot.pos=bay.p;foot.revision=16;foot.cash=714
    foot.parked.removeAll{$0.id==bay.id}
    var car=foot
    car.car=car.parked.removeFirst();car.car?.p=bay.p;car.car?.yaw=bay.yaw;car.car?.hp=64
    car.yaw=bay.yaw
    try bank.save(foot,car)
    g.load()
    let parked=g.state.parked.filter{$0.id==bay.id}
    check(g.state.revision==Run.currentRevision && g.state.pos==foot.pos && g.state.cash==714 &&
          parked.count==1 && parked[0].box.distanceTo(foot.pos)>0.9,"Saved walker has room at the new depot")
    let checkpoint=try require(g.checkpoint,"Depot retry point")
    let vehicle=try require(checkpoint.car,"Occupied depot")
    let extra=checkpoint.parked.filter{$0.id==bay.id}
    check(checkpoint.revision==Run.currentRevision && checkpoint.pos==car.pos && vehicle.hp==64 && extra.count==1 &&
          vehicle.box.penetration(extra[0].box)<(-0.52),"V16 checkpoint retains the player's parked-up car")
    g.store();g.load()
    check(g.state.parked.filter{$0.id==bay.id}.count==1 && g.checkpoint?.parked.filter{$0.id==bay.id}.count==1,
          "Wren migration is idempotent in both save slots")
    var drive=Run(c)
    drive.pos=d.point(-2.66,2.53);drive.yaw=d.yaw-0.65
    g.restore(Archive(run:drive,checkpoint:nil,saved:Date()))
    g.toggleVehicle()
    check(g.state.car?.id==bay.id && g.transfer?.side==1 && !g.state.parked.contains(where:{$0.id==bay.id}),
          "Approach the Wren at the offside service door")
    drive.pos=d.point(-6.49,2.60)
    g.restore(Archive(run:drive,checkpoint:nil,saved:Date()))
    g.toggleVehicle()
    check(g.state.car?.id==bay.id && g.transfer?.sliding==true && g.state.vehicleIDs==[8],
          "Approach the Wren through the nearside plug doors")
    for _ in 0..<170 {g.step(1/60,Control())}
    check(g.transfer==nil && g.state.driving && g.state.contacts==0 && length(g.state.pos-bay.p)<0.01,
          "Wren stationary after boarding, clear of parked cars and pavement")
    g.store();g.toggleVehicle()
    check(g.state.parked.filter{$0.id==bay.id}.count==1 && !g.state.driving && bay.box.distanceTo(g.state.pos)>0.7,
          "Exit the Wren onto a clear slab")
    let driverStep=g.state.pos
    check(g.transfer?.walk.total==0 && g.transfer?.side==1 && c.paved(driverStep) &&
          abs(d.local(driverStep).y-1.784)<0.01,"Driver lands beside the hinged door")
    g.load()
    g.state.bike=Bicycle()
    g.state.bike?.stand=driverStep
    g.toggleVehicle()
    let nearStep=g.state.pos
    check(g.transfer?.walk.total==0 && g.transfer?.sliding==true && c.paved(nearStep) &&
          abs(d.local(nearStep).y-2.597)<0.01 && bay.box.distanceTo(nearStep)>0.79,
          "Blocked driver door uses front passenger step with clear pavement")
    g.load()
    check(g.state.driving && g.state.car?.model == .wren && g.state.car?.id==bay.id && g.state.parked.allSatisfy{$0.id != bay.id},
          "Road book restores a driven Wren by ID")
}

func shiftTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
    let bank=SaveBank(URL(fileURLWithPath:"Build/ShiftRoadBook"))
    let g=Game(c,bank)
    g.automatic=false;g.weather = .staged
    let line=c.steel
    func fixture(_ east:Bool) {
        g.fresh();g.state.pos=line.punch;g.state.yaw=line.depot.streetYaw+pi
        g.refresh();g.action()
        check(g.mode == .brief(BusShift.job),"Clock is a real contract")
        g.viaWicker=east;g.action()
        check(g.state.validShift && g.state.shift?.east==east && g.goal?.id==BusShift.bus,"Sign on with the chosen destination")
    }
    func station(_ s:BusStand) {
        g.state.pos=s.dock;g.state.yaw=s.yaw
        g.state.speed=0;g.state.steer=0;g.state.slide=0
        g.state.car?.p=s.dock;g.state.car?.yaw=s.yaw
        g.traffic=[];g.people=[];g.refresh()
    }
    func roll(_ n:Int,_ full:Bool=false) {
        for _ in 0..<n {g.step(1/60,Control(gas:full ? 1:0))}
    }
    func enter() {
        g.state.pos=line.depot.point(-6.58,2.36);g.toggleVehicle();roll(180)
        check(g.state.validShift && g.state.car?.model == .wren && g.state.job?.stage==1 && g.transfer==nil,"Board the sign-on Wren")
    }
    for east in [false,true] {
        fixture(east);enter()
        g.target(nil)
        check(g.state.shift?.east != east,"Switch route before the fork")
        g.target(nil)
        var seen=0
        let order=SteelValley.order(east)
        let passengers=east ? 10:8
        for (k,idx) in order.enumerated() {
            let stop=line.stops[idx]
            station(stop)
            let shift=try require(g.state.shift,"Live duty at "+stop.title)
            check(shift.aboard==seen && shift.index==k && g.goal?.id==shift.stopID && shift.stop==idx,
                  shift.code+" assigned "+stop.title)
            if k>=2 {g.target(nil);check(g.state.shift?.east==east,"Locked branch at "+stop.title)}
            g.state.yaw=angle(stop.yaw+pi);g.action()
            let backwards=g.state.busLocked
            g.state.yaw=stop.yaw;g.state.speed=1.05;g.action()
            let moving=g.state.busLocked
            g.state.speed=0.35;g.action()
            check(!g.state.busLocked && g.fit?.tip=="Come to a stop" && g.state.mph==1,"No door release while the speedometer still shows 1 mph")
            g.state.speed=0;g.state.pos=stop.point(3.47,0);g.action()
            check(!backwards && !moving && !g.state.busLocked,"Reject opposite direction, motion and a large gap")
            station(stop);g.action()
            guard g.state.busLocked else {throw JobTestError.fail("Door did not release at "+stop.title+" • "+g.notice)}
            roll(37,true)
            g.toggleVehicle();g.action()
            check(g.state.driving && g.state.busLocked && g.state.speed==0 && g.state.pos==stop.dock && g.state.shift?.opening==1,
                  stop.title+" holds the vehicle and door interlock")
            roll(114,true)
            let before=try require(g.state.shift,"Boarding save")
            g.store()
            let a=try bank.load()
            g.restore(a)
            check(g.state.shift?.riders==before.riders && g.state.shift?.dwell==before.dwell && g.state.validShift,
                  "Resume the exact passenger sequence at "+stop.title)
            var stuck=0
            while g.state.busLocked && stuck<1080 {roll(1);stuck+=1}
            seen+=shift.waiting
            check(stuck<1080 && g.state.shift?.riders==(shift.final ? 0:seen) && g.state.shift?.beats==k+1 && g.state.speed==0,
                  stop.title+" closes with the correct ticket total")
        }
        check(seen==passengers && g.state.job?.stage==2,"Everyone alights at Steel End")
        g.toggleVehicle();roll(130)
        check(!g.state.driving && g.state.validShift,"Leave the same bus at the terminus")
        g.state.pos=SteelEnd.release
        g.state.lift=0.2;g.action()
        check(g.state.job?.stage==2,"No platform insert in the air")
        g.state.lift=0
        g.action();g.action()
        check(g.state.job?.stage==3 && g.state.shift?.insert==0 && g.state.shift?.firstTap==nil,"Reserve the slot before the bell")
        roll(31,true)
        let held=try require(g.state.shift?.insert,"Staff insert")
        check(held<BusShift.detent && g.state.pos==SteelEnd.release && g.state.validShift,"A steady hand placing the brass staff")
        var damaged=g.state
        damaged.job?.shift?.insert=BusShift.handOff
        check(!damaged.validShift,"No insert beyond the end of the animation")
        damaged=g.state;damaged.pos=line.punch
        check(!damaged.validShift,"No fitting a staff from across town")
        damaged=g.state;damaged.job?.shift?.walk=69;damaged.job?.shift?.firstTap=0.1
        check(!damaged.validShift,"No bell during the close-up even after everyone boarded")
        g.store();g.load()
        check(g.state.shift?.insert==held,"Resume the same hand position")
        roll(14);g.action()
        check((g.state.shift?.insert ?? 0)>BusShift.detent && g.state.shift?.firstTap==nil,"Staff in, fingers still withdrawing")
        roll(26);g.action()
        check(g.state.shift?.insert==nil && g.state.shift?.firstTap==nil,"Wait for the walkers before the first bell")
        roll(1120)
        check(g.state.shift?.railReady==true,"Guard has all ticket holders")
        g.action();g.action()
        check(g.state.shift?.firstTap != nil && g.state.railAge==nil,"No double trigger on a single frame")
        roll(124)
        check(g.state.shift?.firstTap==nil,"A missed second bell resets the pair")
        g.action();roll(24);g.store();g.load();g.action()
        let expected=1560+order.count*40+(east ? 470:0)+240
        check(g.mode == .summary(BusShift.job,expected) && g.state.cash==350+expected && g.state.railAge==0,
              "Second bell after a save pays once • "+String(expected))
        g.action();roll(189);g.store();g.load()
        let train=BranchTrain(g.state.railAge)
        check(g.state.job==nil && train.offset>0 && train.opening==0,"Doors close before the train moves, including after a reload")
    }
    fixture(true);enter()
    station(line.stops[0]);g.action();roll(75)
    g.impact(44,"Test contact");roll(1)
    if case .failed=g.mode {check(true,"Large impact ends the shift")} else {check(false,"No damage failure")}
    g.retry()
    check(g.state.shift?.east==true && g.state.shift?.riders==0 && g.state.validShift && !g.state.driving,
          "Retry restores the eastern branch, passengers and Wren")
    g.abandon()
    check(g.state.job==nil && g.state.hours==16.5 && g.state.pos==line.punch,"Abandon restores pre-shift time and position")
    fixture(false);enter();g.wanted(1,"Test patrol");roll(2)
    if case .failed=g.mode {check(true,"A patrol ends a passenger shift")} else {check(false,"No pursuit failure")}
    g.retry()
    var bad=g.state
    bad.job?.shift?.beats=1
    check(!bad.validShift,"Reject a clean stop before the bus moves")
    bad=g.state;bad.job?.shift?.insert=0.6
    check(!bad.validShift,"Reject an insert before Steel End")
    bad=g.state;bad.job?.shift?.firstTap=0.6
    check(!bad.validShift,"Reject a bell outside the platform stage")
    bad=g.state;bad.job?.shift?.walk=1
    check(!bad.validShift,"Reject passengers on the platform before the final stop")
    bad=g.state;bad.job?.shift?.dwell=0.23
    check(!bad.validShift,"Reject boarding before the driver has entered")
    bad=g.state;bad.job?.carID=15
    check(!bad.validShift,"Reject another vehicle on the duty roster")
    g.state.job?.shift?.index=99
    check(!g.state.validShift,"Reject an impossible stop index")
}

func dutyRoadTests(_ c:Catalog,_ check:(Bool,String)->Void) {
    for (east,wet) in [(false,false),(true,false),(false,true),(true,true)] {
        let code=(east ? "24A":"24")+(wet ? " wet":"")
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/WrenRun"+code)))
        g.automatic=false;g.weather = wet ? .fixed:.staged
        if wet {g.state.wet=0.74;g.state.precipitation=0.56}
        let route=RoadTest.nightBus(g,east)
        var events=[String]()
        route.onEvent={events.append($0)}
        g.event={events.append($0)}
        while !route.finished && route.issue==nil && route.frames<18000 {
            g.step(1/60,route.tick(g))
        }
        let n=east ? 10:8
        let tickets=events.filter{$0.hasPrefix("validated ticket")}.count
        let ok=route.finished && route.issue==nil && route.reloaded && g.state.done.contains(BusShift.job)
        if !ok || g.state.contacts>0 || CommandLine.arguments.contains("--bus") {
            print(events.joined(separator:"\n"))
            print(code,route.frames,route.diagnostic,g.state.pos,"HP",g.state.integrity,"contacts",g.state.contacts,"tickets",tickets,"remaining",g.state.job?.time ?? 0)
            if let fit=g.fit {print(fit)}
        }
        if wet {check(g.state.wet==0.74 && g.state.rain==0.56,"Keep full rain through a reload on the "+code)}
        check(ok && tickets==n && g.state.railAge != nil && !g.state.driving,code+" from the clock to the bell with passengers and a mid-boarding reload")
        check(ok && g.state.contacts==0 && events.filter{$0.hasSuffix("clean stop")}.count==SteelValley.order(east).count,code+" every stop within 77 cm, no contact")
    }
}
