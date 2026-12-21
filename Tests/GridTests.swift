import Foundation
import simd

func gridTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
    let folder=URL(fileURLWithPath:"Build/ClubProfile",isDirectory:true)
    let bank=SaveBank(folder)
    let g=Game(c,bank)
    let line=c.grid[0].start
    g.automatic=false;g.state.pos=line.p
    g.action()
    check(g.mode == .street && g.state.job==nil,"V6 requires a car")
    var old=Run(c)
    old.revision=5
    old.parked[68].p=GridCourse.oldBay
    old.parked[68].hp=82;old.parked[68].color=0x123456
    var changed=old
    changed.parked[68].p=c.site("wire").p
    g.restore(Archive(run:old,checkpoint:changed,saved:Date()))
    let post=c.grid[0].gantry-V2(GridCourse.halfSpan,0)
    check(g.state.parked[68].p==GridCourse.bay && g.state.parked[68].hp==82 && g.state.parked[68].color==0x123456 &&
          g.checkpoint?.parked[68].p==changed.parked[68].p && g.state.revision==Run.currentRevision,"old V6 bay moved, player changes preserved")
    check(c.vehicles.allSatisfy{$0.box.distanceTo(post)>3.5} && length(c.obstruction(post,0.3))>0.3,"arch clears all parked cars, post is solid")
    let changedStands=c.stands.values.flatMap{$0}.filter{distance_squared($0.p,V2(5430,8574.3))<sq(17)}
    guard changedStands.count==2,let cart=changedStands.first(where:{$0.kind == .barrow}),
          let bench=changedStands.first(where:{$0.kind == .bench}) else {
        check(false,"V6 fixtures on their own sides of the street");return
    }
    check(cart.p.x>5430 && cart.p.y>8577 && bench.p.x<5430 && bench.p.y<8566,
          "V6 stock, bench and fruit barrow leave the entrances and windows clear")
    for stand in changedStands {
        let other=stand.kind == .barrow ? bench:cart
        var old=Run(c)
        old.revision=12;old.cash=312
        var driven=old.parked.removeFirst()
        driven.p=stand.p;driven.hp=58;driven.color=0x4567ab
        old.car=driven;old.pos=stand.p;old.speed=9
        old.parked[1].p=other.p
        var foot=old
        foot.car=nil;foot.speed=0;foot.parked.append(driven)
        g.restore(Archive(run:old,checkpoint:foot,saved:Date()))
        guard let car=g.state.car,let saved=g.checkpoint else {check(false,"V12 archive lost its car");return}
        let idle=g.state.parked[1]
        func clear(_ vehicle:Parked)->Bool {
            let box=vehicle.box
            return (c.walls[Tile(box.p,32)] ?? []).allSatisfy{$0.shape.penetration(box)<0} &&
                   changedStands.allSatisfy{$0.body.penetration(box)<0}
        }
        check(g.state.revision==Run.currentRevision && car.p==g.state.pos && g.state.speed==0 &&
            g.state.cash==312 && car.id==driven.id && car.hp==58 && car.color==0x4567ab &&
            clear(car) && clear(idle) && car.box.penetration(idle.box)<0 && g.state.parked[2].p==old.parked[2].p,
            "V12 driver and parked vehicle clear the \(stand.kind) with unrelated bays intact")
        check(saved.revision==Run.currentRevision && !saved.motoring && c.paved(saved.pos) &&
              distance(stand.p,saved.pos)<2 && length(c.obstruction(saved.pos,0.45))<0.001 &&
              saved.parked.allSatisfy{$0.box.distanceTo(saved.pos)>0.6} && clear(saved.parked.last!),
              "V12 checkpoint pedestrian steps out of the \(stand.kind) onto a valid flagstone")
        let again=Archive(run:g.state,checkpoint:saved,saved:Date())
        g.restore(again)
        check(g.state.pos==car.p && g.checkpoint?.pos==saved.pos && g.state.parked[1].p==idle.p,
              "Current road books do not migrate twice")
    }
    // Exercise both slots of a pre-yard road book. Loading in a garden
    // must preserve car identity, damage, cash and all unaffected bays.
    let homes=c.household.keys.sorted().flatMap{c.household[$0]!}
    for kind in YardKind.allCases {
        guard let a=homes.first(where:{$0.kind==kind && $0.p.x>0 && $0.p.y>1000}),
              let b=homes.last(where:{$0.kind==kind && $0.p.x>0 && $0.p.y<33000}) else {
            check(false,"Missing yard prop \(kind)");return
        }
        var old=Run(c)
        old.revision=13;old.cash=317
        var car=old.parked.removeFirst()
        car.p=a.p;car.hp=67;car.color=0x112233
        old.pos=car.p;old.car=car;old.speed=1.8;old.parked[4].p=b.p
        var foot=old
        foot.pos=b.p;foot.car=nil;foot.parked.append(car);foot.speed=0
        g.restore(Archive(run:old,checkpoint:foot,saved:Date()))
        guard let driver=g.state.car,let saved=g.checkpoint else {check(false,"V13 yard slots");return}
        func free(_ m:Parked)->Bool {
            (c.walls[Tile(m.p,32)] ?? []).allSatisfy{$0.shape.penetration(m.box)<0}
        }
        check(g.state.revision==Run.currentRevision && g.state.pos==driver.p && g.state.speed==0 &&
              driver.id==car.id && driver.hp==67 && driver.color==0x112233 && g.state.cash==317 &&
              free(driver) && free(g.state.parked[4]) && g.state.parked[5].p==old.parked[5].p,
              "V13 occupied and parked vehicles clear the \(kind)")
        check(saved.revision==Run.currentRevision && !saved.motoring && distance(saved.pos,b.p)<2.5 &&
              c.clearForFoot(saved.pos,0.46) && length(c.obstruction(saved.pos,0.45))<0.001 &&
              free(saved.parked.last!) &&
              free(saved.parked[4]) && saved.parked.allSatisfy{$0.box.distanceTo(saved.pos)>0.6},
              "V13 retry moves off the \(kind), clear of walls and vehicles")
    }
    yardRecovery(c,homes,check)
    let original=Run(c)
    let legacy=try JSONEncoder().encode(original)
    let prior=try JSONDecoder().decode(Run.self,from:legacy)
    check(prior.validGridArchive && prior.eastTime==nil && prior.westTime==nil,"pre-club road books open with empty bests")
    for east in [false,true] {
        let course=c.course(east)
        let name=course.title
        let first=course.gates[0]
        let n=dir(first.yaw),r=right(n)
        let a=first.p-n*6,b=first.p+n*6
        check(course.crosses(0,a,b,n) && !course.crosses(0,b,a,-n) && !course.crosses(0,a,b,-n) &&
              !course.crosses(0,a+r*6,b+r*6,n) && !course.crosses(1,a,b,n),name+" • forward, sideways, reverse and out-of-order sweeps")
        check(course.calls.count==16 && course.calls.filter{$0.shared}.count==1 &&
              course.calls.allSatisfy{(1...3).contains($0.exit)},name+" • count only signed arms, H6 free on return")
        let car=Vehicle.rally
        _=RoadTest.gridLap(g,east,car)
        var input=Control()
        input.gas=1
        for _ in 0..<171 {g.step(1/60,input)}
        check(g.state.pos==line.p && g.state.trial?.waiting==true && g.state.speed==0 && g.traffic.isEmpty,name+" • red lights hold car, closed course")
        g.toggleVehicle()
        check(g.mode == .failed("You left the timing car"),name+" • dismount ends a run")
        g.retry()
        check(g.state.trial?.east==east && g.state.trial?.elapsed == -3,name+" • retry keeps course")
        g.recover()
        check(g.mode == .failed("Roadside rescue ends the timed lap"),name+" • no recovery shortcut")
        g.retry()
        for _ in 0..<220 {g.step(1/60,input)}
        check(g.state.speed>0 && g.state.trial?.waiting==false,name+" • off the line")
        g.abandon()
        check(g.state.trial==nil && g.state.job==nil && g.state.pos==line.p,name+" • reopen traffic and restore car")
        let src=URL(fileURLWithPath:"Artwork/Times/"+(east ? "KitEast":"KitWest")+".json")
        let kit=try JSONDecoder().decode(GridLap.self,from:Data(contentsOf:src))
        check(kit.valid && kit.east==east && kit.complete && kit.model == .coupe && kit.marks.last==kit.elapsed &&
              kit.pose(-1)==nil && kit.pose(kit.elapsed+0.1)==nil,name+" • bundled Vesper recording")
        var bad=kit;bad.track.removeLast()
        check(!bad.valid,name+" • reject truncated ghost")
        bad=kit;bad.marks[2]=bad.marks[1]
        check(!bad.valid,name+" • reject duplicate beam")
        bad=kit;bad.track[67].x=Float.nan
        check(!bad.valid,name+" • reject invalid position")
        bad=kit;bad.track[0].z=pi-0.03;bad.track[1].z = -pi+0.03
        check(abs(bad.pose(0.05)!.z-pi)<0.0001,name+" • short way around north/south rotation wrap")
        let pilot=RoadTest.gridLap(g,east,car)
        var restored=false,closed=true,recovery=0,shared=false
        while !pilot.finished && pilot.issue==nil && pilot.frames<27080 && g.mode == .street && g.state.trial != nil {
            if !restored && g.state.job?.stage==7 {
                let whereFrom=g.state.pos
                let old=g.state.trial!
                g.store()
                let book=try bank.load()
                g.fresh();g.restore(book)
                restored=g.state.pos==whereFrom && g.state.trial?.track==old.track && g.state.trial?.marks==old.marks &&
                         g.state.job?.stage==7 && g.checkpoint?.trial==nil && g.checkpoint?.pos==line.p
                if !restored {break}
            }
            let control=pilot.tick(g)
            if !pilot.finished && pilot.issue==nil {g.step(1/60,control)}
            if !g.traffic.isEmpty || g.people.contains(where:{$0.kerb != nil}) {closed=false}
            if g.nav.choice.hasPrefix("missed/") {recovery+=1}
            if g.nav.code.contains("AGAIN") {shared=true}
        }
        check(restored && closed && shared && recovery<30,name+" • mid-lap save, H6 return and closure, \(recovery) recovery ticks")
        guard let score=g.gridResult else {check(false,"no finish on "+name);continue}
        check(score.best && score.lap.complete && score.lap.medal=="Gold" && score.lap.valid && g.state.contacts==0 &&
              g.state.cash==2800 && g.state.trial==nil && g.state.rival(east)?.elapsed==score.lap.elapsed,name+" • all gates, bonus and personal ghost")
        try bank.save(g.state,nil)
        let book=try bank.load()
        let saved=book.run.gridBest(east)
        check(saved?.track==score.lap.track && saved?.marks==score.lap.marks,name+" • personal best persists")
        // Replay the same path with the new best already stored. A tie
        // or a slower run must not erase it or award the record bonus.
        let second=RoadTest.gridLap(g,east,.van,22)
        if east {g.state.eastTime=saved} else {g.state.westTime=saved}
        while !second.finished && second.issue==nil && second.frames<27080 && g.mode == .street && g.state.trial != nil {
            let control=second.tick(g)
            if !second.finished && second.issue==nil {g.step(1/60,control)}
        }
        check(g.gridResult?.best==false && g.gridResult?.oldTime==score.lap.elapsed &&
              g.state.gridBest(east)?.track==saved?.track && (g.gridResult?.margin ?? 0)>0,name+" • slower van keeps the rally ghost")
    }
}

private func yardRecovery(_ c:Catalog,_ homes:[HouseholdItem],_ check:(Bool,String)->Void) {
    let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/YardRetry")))
    g.automatic=false
    var reach:Float=0
    var pedestrians=0,drivers=0,attempts=0
    var original=Run(c)
    original.revision=13
    for (i,item) in homes.enumerated() {
        var foot=original
        foot.pos=item.p;foot.velocity=V2(1,1)
        c.restoreYards(&foot)
        reach=max(reach,distance(foot.pos,item.p))
        if c.clearForFoot(foot.pos,0.45) && foot.velocity == .zero &&
           length(c.countryCollision(foot.pos,0.45))<0.001 {pedestrians+=1}
        if i%5 != 0 {continue}
        attempts+=1
        var driver=original
        var car=driver.parked.removeFirst()
        car.p=item.p;car.yaw=item.yaw;driver.pos=item.p;driver.car=car
        c.restoreYards(&driver)
        guard let after=driver.car,distance(after.p,item.p)<180,
              !(c.walls[Tile(after.p,32)] ?? []).contains(where:{$0.shape.penetration(after.box)>0}) else {continue}
        g.state=driver;g.toggleVehicle()
        if !g.state.driving && c.clearForFoot(g.state.pos,0.37) {drivers+=1}
    }
    check(pedestrians==homes.count && reach<2.5,"V13 yard recovery for \(pedestrians) pedestrians, furthest step \(reach) m")
    check(drivers==attempts,"V13 recovered \(drivers) cars across regions with a clear exit at each stop")
}
