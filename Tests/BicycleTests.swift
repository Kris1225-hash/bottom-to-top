import Foundation
import simd

func bicycleTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
    let bank=SaveBank(URL(fileURLWithPath:"Build/PloverRoadBook"))
    let g=Game(c,bank)
    g.automatic=false
    let initial=Run(c)
    check(!initial.cycling && !initial.motoring && initial.plover.stand==Bicycle.depot,"One Plover at Freehub in a pre-cycle road book")
    g.state.pos=Bicycle.depot-V2(1,0)
    g.resetScene();g.refresh()
    check(g.bikeInReach && !g.state.driving,"Walk up on the pavement side")
    g.toggleVehicle()
    check(g.state.cycling && !g.state.driving && g.state.motoring && !g.bikeInReach && g.state.plover.stand==nil,"Mount once without consuming a car")
    let m=g.state
    var control=Control()
    control.gas=1
    func ride(_ n:Int) {for _ in 0..<n {g.ride(1/60,control)}}
    ride(54)
    let plain=g.state
    g.state=m;control.boost=true;ride(54)
    let sprint=g.state
    check(plain.plover.energy==1 && sprint.plover.energy<1 && sprint.speed>plain.speed && sprint.speed>3,"Sprinting draws energy and accelerates")
    g.toggleVehicle()
    check(g.state.cycling,"Park request declined at speed")
    try bank.save(sprint,nil);let slot=try bank.load()
    g.restore(slot)
    check(g.state.cycling && g.state.speed==sprint.speed && g.state.plover.wheel==sprint.plover.wheel &&
          g.state.plover.crank==sprint.plover.crank && g.state.plover.odometer==sprint.plover.odometer,
          "Moving bicycle round trip keeps crank, wheel and distance")
    control=Control();ride(23)
    check(g.state.speed>0 && g.state.speed<sprint.speed && g.state.plover.crank==sprint.plover.crank &&
          g.state.plover.wheel != sprint.plover.wheel && g.state.plover.energy>sprint.plover.energy,
          "Freewheel keeps shoes level while slowing and recharging")
    control.brake=true;ride(48)
    check(g.state.speed==0 && g.state.velocity == .zero,"Bicycle brake stops without reversing")
    let whereParked=g.state.pos
    g.toggleVehicle()
    check(!g.state.motoring && g.state.plover.stand==whereParked && g.bikeInReach &&
          c.clearForFoot(g.state.pos,0.41) && distance(whereParked,g.state.pos)>0.74,"Step off the parked frame onto clear ground")
    try bank.save(g.state,nil);let loaded=try bank.load()
    g.state=initial;g.restore(loaded)
    check(g.state.plover.stand==whereParked && !g.state.motoring,"Parked stand round trip")
    g.toggleVehicle();g.recover()
    check(g.state.cycling && !g.floorHazard(g.state.pos) && g.state.speed==0 && g.state.plover.stand==nil,"Road recovery keeps bicycle attached")
    for side:Float in [-1,1] {
        g.state=m
        g.state.pos=V2(5427,8269)
        g.state.speed=11
        control=Control();control.steer=side;ride(8)
        check(side*g.state.yaw>0 && side*g.state.plover.lean<0 && abs(g.state.yaw)<0.13,
              "High speed steering caps curvature and leans in \(side)")
        let dry=abs(g.state.yaw)
        g.state=m;g.state.pos=V2(5427,8269);g.state.speed=11;g.state.wet=1;ride(8)
        check(abs(g.state.yaw)<dry,"Lower available cornering force in rain \(side)")
    }
    g.state=initial;g.traffic=[];g.state.pos=Bicycle.depot-V2(1.55,0)
    control=Control();control.movement=V2(1,0)
    for _ in 0..<60 {g.walk(1/60,control)}
    check((g.state.plover.box?.distanceTo(g.state.pos) ?? 0)>0.366 && g.bikeInReach,
        "Walk up to the stand without going through the frame")
    g.state=initial;g.state.pos=Bicycle.depot
    c.fitPlover(&g.state)
    check(g.state.pos==Bicycle.depot && (g.state.plover.box?.distanceTo(g.state.pos) ?? 0)>0.47,
        "An old save at the rack gets a nearby bike without moving the player")
    g.state=initial
    let start=Bicycle.depot-V2(4.65,0)
    var driver=g.state.parked.removeFirst();driver.p=start;driver.yaw=pi/2
    g.enter(driver);control=Control();control.gas=0.38
    for _ in 0..<85 {g.drive(1/60,control)}
    let gap=(g.state.plover.box?.distanceTo(g.state.pos) ?? 0)
    check(g.state.pos.x>start.x && gap>driver.model.length*0.42 && g.state.pos.x<Bicycle.depot.x,
          "A car cannot park through the bike")
    var blocked=initial
    blocked.parked[0].p=Bicycle.depot
    c.fitPlover(&blocked)
    check(blocked.parked[0].p==Bicycle.depot && (blocked.plover.box?.penetration(blocked.parked[0].box) ?? 1)<0,
          "A vehicle in the old rack position is left alone")
    for foot:V2 in [V2(-0.92,0),V2(0.79,0),V2(-0.21,-1.92),V2(0.11,1.85)] {
        g.state=initial;g.state.pos=Bicycle.depot+foot;g.resetScene()
        g.toggleVehicle()
        let change=g.mounting
        check((change.map{distance($0.ground,foot)<0.001 && $0.entering} ?? false),
              "Approach starts at the player’s feet from \(foot)")
        if let change {
            var walking=change,room=Float.infinity
            for i in 0..<60 {
                walking.age=change.approach*Float(i)/60
                room=min(room,OBB(.zero,V2(0.69,1.78)).distanceTo(walking.ground))
            }
            check(room>0.25,"Step around the handlebars and rack \(foot) • \(room)")
        }
        for _ in 0..<20 {g.stepMount(1/60)}
        try bank.save(g.state,nil);g.restore(try bank.load())
        check(g.state.cycling && g.mounting==nil && g.state.plover.stand==nil,"Mid-swing save restores one mounted rider")
        g.toggleVehicle()
        check(g.mounting?.entering==false && !g.state.cycling,"Step back down from the restored ride")
        for _ in 0..<106 {g.stepMount(1/60)}
        check(g.mounting==nil,"End the transition on foot")
    }
    var broken=m
    broken.bike?.energy=2
    check(!broken.validBike,"Impossible energy rejected")
    broken=m;broken.car=broken.parked.removeFirst()
    check(!broken.validBike,"Driver cannot also pedal")
    broken=m;broken.bike?.lean = .nan
    check(!broken.validBike,"Invalid cycle pose rejected")
}
