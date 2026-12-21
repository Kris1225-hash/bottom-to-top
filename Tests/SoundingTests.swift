import Foundation
import simd

func soundingTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
    let bank=SaveBank(URL(fileURLWithPath:"Build/SoundTestProfile",isDirectory:true))
    let g=Game(c,bank)
    guard let base=g.world.jetty(.hugh) else {throw JobTestError.fail("Hugh Town pier unavailable")}
    let id=Sounding.job
    guard let pen=c.world.jetty(.penryn),let tresco=c.world.jetty(.tresco) else {throw JobTestError.fail("missing chart")}
    let outer=Fairway.sound(base,tresco,west:true)
    let inner=Fairway.sound(base,tresco,west:false)
    let charts=[Fairway.cornwall(pen),inner.0,inner.1,outer.0,outer.1]
    for (i,chain) in charts.enumerated() {
        var worst=Float.infinity,whereAt=V2.zero,marks=0
        for (a,b) in zip(chain,chain.dropFirst()) {
            let count=Int(ceil(distance(a,b)*3))
            let f=unit(b-a)
            for k in 0...count {
                let p=lerp(a,b,Float(k)/Float(count))
                let d=min(c.world.hullRoom(p,f),c.world.hullRoom(p,-f))
                if d<worst {worst=d;whereAt=p}
                marks+=1
            }
        }
        check(worst>0 && marks>260,"chart \(i) clear in both directions, \(marks) positions, minimum \(worst) at \(whereAt)")
    }
    g.automatic=false
    for dock in [base,pen] {
        g.fresh();g.state.pos=dock.step
        let goal=dock.inScilly ? Sounding.start:"end"
        g.target(goal)
        g.toggleVehicle();g.target(nil)
        let expected=dock.inScilly ? Fairway.pier(.tresco):Fairway.archID
        check(g.state.aboard && g.goal?.id==expected && g.nav.points.count>=6 &&
              g.nav.distance>950 && g.nav.next>12,"\(dock.title) opens a course from the berth")
        g.store();let page=try bank.load();g.fresh();g.restore(page);g.refresh()
        check(g.state.helm?.landGoal==goal && g.goal?.id==expected,"\(dock.title) chart and road directions survive reload")
        g.target(nil)
        check(g.goal?.id==Fairway.pier(dock.port),"\(dock.title) chart selects return course")
        g.target(nil)
        check(g.goal==nil && g.nav.points.isEmpty,"\(dock.title) free sailing hides course")
        g.toggleVehicle()
        check(g.goal?.id==goal && !g.state.aboard,"\(dock.title) restores shore destination")
    }
    for west in [false,true] {
        let pilot=SeaTest(g,.hugh)
        pilot.soundings(west)
        let label=west ? "Western":"Inner"
        var valid=true
        var tested=false
        while !pilot.finished && pilot.issue==nil && pilot.frames<21000 {
            try pilot.tick()
            let s=g.state
            if !s.validSounding || !s.vesselOK {valid=false}
            if !tested && s.sounds?.samples==1 {
                g.target(nil)
                check(g.state.sounds?.west==west && g.state.sounds?.reading==true,label+" • can’t change a half-recorded log")
                tested=true
            }
        }
        let fee=west ? 2705:2080
        check(pilot.finished && pilot.issue==nil && pilot.closest>0 && pilot.maxStep<0.55 && g.state.contacts==0,
              label+" • "+(pilot.issue ?? "\(pilot.frames) input frames, two berths and no contacts"))
        check(valid && pilot.changes==2 && g.state.vesselAt(.hugh) && !g.state.motoring,
              label+" • valid journey, manual reload mid-recording and between bands")
        check(g.mode == .summary(id,fee) && g.state.cash==350+fee && g.state.done==[id] && g.state.deliveries==1,
              label+" • exact fee +£\(fee) once, back on foot")
    }
    let pilot=SeaTest(g,.hugh)
    pilot.soundings(false)
    while pilot.label != "14-copy" && !pilot.finished && pilot.issue==nil {try pilot.tick()}
    guard let start=g.checkpoint,g.state.sounds?.reading==true else {throw JobTestError.fail("No sounding checkpoint")}
    let reading=g.state
    var invalid=reading
    invalid.job?.survey?.samples=3
    check(!invalid.validSounding,"reject recovered buoy samples with an unstarted tape")
    invalid=reading;invalid.job?.survey?.console=true
    check(!invalid.validSounding,"reject desk controls out at sea")
    invalid=reading;invalid.job?.survey?.errors=3
    check(!invalid.validSounding,"reject a lost recorder")
    invalid=reading;invalid.job?.survey=nil
    check(!invalid.validSounding,"reject a log without receiver data")
    g.step(1/60,Control(gas:1))
    for _ in 0..<30 {g.step(1/60,Control(gas:1))}
    check(g.state.sounds?.reading==false && g.state.job?.stage==0,"opening the throttle disconnects the receiver")
    g.state=reading
    for i in 0...2 {
        g.action()
        if i==0 {
            g.action()
            check(g.state.sounds?.errors==1,"a double tap during mute counts once")
        }
        if i<2 {
            for _ in 0..<124 {g.step(1/60,Control())}
        }
    }
    if case .failed=g.mode {check(true,"three off-beat readings fail the job")}
    else {check(false,"three off-beat readings must fail the job")}
    g.retry()
    check(g.mode == .street && g.state.pos==start.pos && g.state.sounds?.errors==0 && !g.state.aboard &&
        g.state.cash==start.cash && g.state.job?.time==contracts[id].seconds,"retry resets the boat, recorder, money and clock")
    g.state.pos=base.step;g.toggleVehicle();g.recover()
    if case .failed=g.mode {check(true,"tow cannot shortcut a survey")}
    else {check(false,"coastguard must stop active survey")}
    g.abandon()
    check(g.state.pos==start.pos && g.state.sounds==nil && g.state.vesselAt(.hugh) && !g.state.aboard,
          "abandon returns launch and crew to the first pier")
    g.state.done=[FlowerBox.job]
    g.refresh()
    check(g.goal?.id==Sounding.start,"island guidance offers Soundings after the flower flight")
}
