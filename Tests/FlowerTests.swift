import Foundation
import simd

extension Jobs {
    static func flowerTests(_ c:Catalog,_ fixture:(Int)->Game,_ check:(Bool,String)->Void)throws {
        let id=FlowerBox.job
        let g=fixture(id),dt:Float=1/60
        let start=g.state.pos
        let island=c.vehicles.filter{Scilly.owns($0.p)}
        var earlier=Run(c)
        earlier.parked.removeAll{Scilly.owns($0.p)}
        earlier.revision=6
        earlier.parked[21].hp=23
        let ids=earlier.parked.map(\.id)
        let bank=SaveBank(URL(fileURLWithPath:"Build/QAProfile/FlowerUpgrade",isDirectory:true))
        try bank.save(earlier,earlier)
        let copy=Game(c,bank)
        copy.automatic=false
        copy.restore(try bank.load())
        func intact(_ r:Run)->Bool {
            r.revision==Run.currentRevision && r.parked.count==c.initialFleet.count &&
            r.parked.prefix(ids.count).map(\.id)==ids && r.parked[21].hp==23 &&
            r.parked.filter{Scilly.owns($0.p)}.map(\.id)==island.map(\.id) &&
            Set(r.parked.map(\.id)).count==c.initialFleet.count
        }
        check(island.count==16 && intact(copy.state) && copy.checkpoint.map(intact)==true,
              "Scilly adds 16 cars once to active and retry saves, preserving old IDs and damage")
        try bank.save(copy.state,copy.checkpoint)
        copy.restore(try bank.load())
        check(intact(copy.state),"second restore cannot duplicate island cars")
        let farm=c.site("scilly/B").p
        g.action();g.action()
        g.target("scilly/B")
        check(g.goal?.id=="scilly/B" && g.state.job?.stage==0,"Pelistry is a selectable alternate harvest")
        g.state.pos=c.site("scilly/end").p;g.action()
        check(g.state.cash==350 && g.state.job?.stage==0,"empty hands cannot cash in at the airport")
        let car=g.state.parked.min{distance_squared($0.p,farm)<distance_squared($1.p,farm)}!
        g.state.pos=car.p;g.toggleVehicle()
        g.state.pos=farm;g.action()
        check(g.state.driving && g.state.job?.flowers==nil,"harvest requires walking to the counter")
        g.state.pos=car.p;g.toggleVehicle()
        g.state.pos=farm;g.action();g.action()
        check(!g.state.driving && g.state.job?.flowers==FlowerBox(east:true) && g.state.job?.bonus==485 &&
              g.state.job?.goals==["scilly/end"],"Pelistry harvest pays its premium just once")
        g.state.pos=car.p;g.toggleVehicle()
        check(g.securingFlowers && g.state.job?.flowers?.travelling==true,"vehicle entry mounts the crate")
        g.action();let jam=g.state.job!.flowers!.jam
        g.action()
        check(jam>0.46 && g.state.job?.flowers?.jam==jam && g.state.job?.flowers?.straps==0,"early tug locks the cleat against repeated taps")
        func catchLine() {
            for _ in 0..<190 where g.state.job?.flowers?.green != true {g.step(dt,Control())}
            g.action()
        }
        catchLine()
        check(g.state.job?.flowers?.straps==1,"catch the first band")
        g.jostle(dt,5.5,-1.7,0)
        let one=g.state.job!.flowers!
        g.store()
        g.restore(try g.saves.load())
        check(g.state.job?.flowers==one && one.lean != .zero && g.securingFlowers && g.checkpoint?.pos==start,
              "one strap, spring velocity, lean and retry point round-trip through the road book")
        g.state.speed=3
        for _ in 0..<40 {g.jostle(dt,0,0,0)}
        g.action()
        check(!g.securingFlowers && g.state.job?.flowers?.timer==one.timer && g.state.job?.flowers?.straps==1,
              "cleats lock while moving")
        g.state.speed=0;catchLine()
        let both=g.state.job!.flowers!
        check(both.secure && !g.securingFlowers,"second band releases interaction back to the street")
        let t=g.state.job!.time
        g.recover()
        check(g.state.job?.time==t-8 && g.state.job?.flowers==both,"roadside recovery keeps straps and charges eight seconds")
        var free=FlowerBox(east:true)
        free.mount()
        func damage(_ x:FlowerBox,_ load:V2)->Float {
            var box=x
            return (0..<360).reduce(0){a,_ in a+box.update(dt,load,21,0.1)}
        }
        let lat=V2(10,0),brake=V2(0,14)
        check(damage(free,lat)>damage(one,lat)*4 && damage(one,brake)>damage(both,brake)+8 &&
              damage(both,lat)<0.05,"straps resist lateral roll and fore-aft slip independently")
        g.state.pos=c.site("scilly/end").p;g.action()
        check(g.state.cash==350 && g.state.job?.id==id,"airfreight requires dismount")
        g.state.pos=car.p;g.toggleVehicle()
        check(g.state.job?.flowers==FlowerBox(east:true),"leaving the car puts the crate back in both hands")
        g.state.pos=car.p;g.toggleVehicle()
        g.damageClock=0;g.impact(23,"box test");g.step(dt,Control())
        check(g.mode == .failed("The blooms are too badly bruised"),"a large unrestrained impact destroys the load")
        g.action()
        check(g.state.pos==start && g.state.job?.quality==100 && g.state.job?.flowers==nil &&
              g.state.cash==350 && g.state.job?.bonus==0 && g.state.job?.time==contracts[id].seconds,
              "flower retry rewinds the clock, payment, car and picking")
        g.state.pos=c.site("scilly/A").p;g.action()
        g.state.job?.quality=73
        g.state.pos=c.site("scilly/end").p;g.action()
        check(g.mode == .summary(id,2108) && g.state.cash==2458 && g.state.done==[id],
              "flower counter pays £1670 plus £6 per remaining point on the short route")
        g.action();g.action()
        check(g.state.cash==2458 && g.state.deliveries==1,"one shipment produces one payment")
    }
}
