import Foundation
import simd

// Double parked, beyond the route itself: replays, Jo's own cars, the story,
// Bev's orders, and every way out of the job. Like ConvoyTests, Jo and the
// cars are put in place by hand and the patrol clock is run down. The lorry
// is followed on its real route.
private struct TowRig {
    let c:Catalog
    let root:URL
    let dt:Float=1/60
    var w:Network {c.world}
    var gate:V2 {c.site(Vane.start).p}

    func folder()->URL {root.appendingPathComponent(UUID().uuidString,isDirectory:true)}
    // A load, retry or abandon brings the traffic back. Call this after each.
    func quiet(_ g:Game) {
        g.automatic=false;g.routeEnabled=false;g.crowdClock=600
        g.traffic=[];g.people=[]
    }
    func game()->Game {
        let g=Game(c,SaveBank(folder()))
        g.fresh();quiet(g)
        return g
    }
    // K, quit, relaunch, L. SaveBank falls back to a .bak without a word, so
    // use an empty folder. A road book that can't be read back throws here.
    func reopened(_ g:Game)throws->Game {
        let bank=SaveBank(folder())
        try bank.save(g.state,g.checkpoint)
        let book=try bank.load()
        let next=Game(c,bank)
        next.restore(book);quiet(next)
        return next
    }
    func tick(_ g:Game,_ count:Int) {
        for _ in 0..<count where g.mode == .street {g.step(dt,Control())}
    }
    func walk(_ g:Game,_ p:V2) {
        g.state.pos=p;g.state.velocity = .zero;g.refresh()
    }
    func park(_ g:Game,_ p:V2,_ yaw:Float) {
        g.state.pos=p;g.state.yaw=yaw
        g.state.car?.p=p;g.state.car?.yaw=yaw
        g.state.speed=0;g.state.slide=0;g.state.steer=0;g.state.velocity = .zero
        g.refresh()
    }

    // Every car in the world, driven or parked. Each id belongs here once.
    func fleet(_ run:Run)->[Int] {
        var ids=run.parked.map {$0.id}
        if let car=run.car {ids.append(car.id)}
        return ids.sorted()
    }
    func car(_ run:Run,_ id:Int)->Parked? {
        run.car?.id==id ? run.car:run.parked.first(where:{$0.id==id})
    }
    // Condition, paint and wheels. Position is separate.
    func same(_ a:Parked?,_ b:Parked?)->Bool {
        guard let a,let b else {return false}
        return a.id==b.id && a.model==b.model && a.hp==b.hp && a.color==b.color && a.rim==b.rim && a.wear==b.wear
    }
    func apart(_ a:Parked?,_ b:Parked?)->Float {
        guard let a,let b else {return 999}
        return distance(a.p,b.p)
    }

    func climbIn(_ g:Game,_ id:Int)->Bool {
        guard !g.state.driving,let car=g.state.parked.first(where:{$0.id==id}) else {return false}
        let f=dir(car.yaw),r=right(f)
        let side=car.model.width/2+1.1,end=car.model.length/2+1.1
        let spots:[V2]=[r*side,r*(-side),f*end,f*(-end)]
        for spot in spots {
            g.state.yaw=car.yaw
            walk(g,car.p+spot)
            guard let i=g.nearbyCar,g.state.parked[i].id==id else {continue}
            g.toggleVehicle()
            if g.state.car?.id==id {return true}
        }
        return false
    }
    // Walk up to Bev in Bicester and take the job. The second reply asks for
    // the winch.
    func meet(_ g:Game,loud:Bool=false)->Bool {
        walk(g,gate);g.action()
        guard g.mode == .brief(Vane.job) else {return false}
        if loud {g.replyBy(1)}
        g.action()
        return g.mode == .street && g.state.tow?.step == .findRoad
    }
    // The car parked nearest Bev, using the game's own 32 m.
    func local(_ g:Game)->Int? {
        g.state.parked.filter {distance($0.p,gate)<32}
            .min {distance($0.p,gate)<distance($1.p,gate)}?.id
    }
    // Follow the lorry from a legal 45 m back in its own lane, pulling out
    // round anything parked there. False if the job ends, or the lorry stands
    // still for half a minute.
    func shadow(_ g:Game,_ gap:Float=45)->Bool {
        var still=0,last:Float = -1
        for _ in 0..<17000 {
            guard g.mode == .street,let t=g.state.tow else {return false}
            if t.step == .choose {return true}
            guard t.step == .findRoad || t.step == .follow else {return false}
            let at=w.sample(w.main,c.haul.from+t.metres-gap)
            var p=at.p
            if g.state.parked.contains(where:{$0.box.distanceTo(p)<1.8}) {p+=right(at.f)*3.5}
            g.state.pos=p;g.state.yaw=yawOf(at.f);g.state.speed=t.speed
            g.state.slide=0;g.state.steer=0;g.state.velocity = .zero
            g.step(dt,Control())
            still=t.step == .follow && abs(t.metres-last)<0.0005 ? still+1:0
            last=t.metres
            if still>1800 {return false}
        }
        return false
    }
    // Stand at a marker behind the lorry and read all of Bev's pages.
    func inspect(_ g:Game,_ id:String)->Bool {
        walk(g,c.site(id).p);g.action()
        for _ in Vane.slipText.indices where g.state.tow?.page != nil {g.action()}
        return g.state.tow?.inspected==true
    }
    // Release both catches, missing the green band this many times first.
    func winch(_ g:Game,misses:Int=0)->Bool {
        guard inspect(g,Vane.winch) else {return false}
        g.action()
        for _ in 0..<1500 {
            guard g.mode == .street,let t=g.state.tow else {return false}
            if t.step == .collect {return t.misses==misses}
            guard t.step == .lower else {return false}
            if t.latched && t.inBand != (t.misses<misses) {g.action()}
            g.step(dt,Control())
        }
        return false
    }
    // Nobody in sight and the search about to lapse. The next tick ends it.
    func shake(_ g:Game)->Bool {
        g.state.law.cops=[];g.state.law.spawn=3
        g.state.law.cold=g.state.law.searchTime-0.008
        g.step(dt,Control())
        return g.state.law.level==0
    }
    // Park whatever Jo is driving beside Bev at V6, get out and press E.
    func visitBev(_ g:Game) {
        let bev=c.site(Vane.finish)
        park(g,bev.p,bev.yaw);g.toggleVehicle();g.action()
    }
    func paid(_ g:Game)->Int? {
        guard case .summary(_,let pay)=g.mode else {return nil}
        return pay
    }
    // The dispatch slip, start to finish, in the car named or the nearest one.
    func quietRun(_ g:Game,_ id:Int?=nil)->Int? {
        guard meet(g),let ride=id ?? local(g),climbIn(g,ride),shadow(g) else {return nil}
        g.toggleVehicle()
        guard !g.state.driving,inspect(g,Vane.slip) else {return nil}
        g.action()
        guard g.state.tow?.step == .paper,climbIn(g,ride) else {return nil}
        visitBev(g)
        return paid(g)
    }
    // An order from Bev, a workshop and another job. Returns whichever of
    // them won't open, or nil.
    func carryOn(_ g:Game)->String? {
        let depot=c.site(Blackbird.depots[0]),shop=c.site("shop2"),bay=w.place("bicester",-7,-7.34)
        walk(g,depot.p);g.action()
        guard g.state.blackbird?.order != nil else {return "an order at "+depot.title}
        g.cancelBlackbird()
        guard climbIn(g,c.carID) else {return "the door of the Midge"}
        park(g,shop.p,shop.yaw);g.action()
        guard g.mode == .shop else {return "the workshop at "+shop.title}
        g.shopKey("escape")
        park(g,bay.p,yawOf(bay.f));g.toggleVehicle()
        guard !g.state.driving else {return "getting out beside Bev"}
        walk(g,c.site(contracts[3].start).p);g.action()
        guard g.mode == .brief(3) else {return "the brief for "+contracts[3].name}
        g.action()
        guard g.state.job?.id==3 else {return "starting "+contracts[3].name}
        g.abandon();quiet(g)
        return nil
    }
}

extension Jobs {
    static func towEdgeTests(_ catalog:Catalog,_ check:(Bool,String)->Void)throws {
        let root=FileManager.default.temporaryDirectory.appendingPathComponent("HardShoulderTow-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:root)}
        let rig=TowRig(c:catalog,root:root)
        try towEdgeParking(rig,check)
        try towEdgeReplay(rig,check)
        try towEdgeLoud(rig,check)
        try towEdgeStory(rig,check)
        try towEdgeSpare(rig,check)
        try towEdgeOrder(rig,check)
    }

    // A row of cars left in front of the next lorry. Check the actual
    // rectangles at the bend, with the operating space at the ramp too.
    private static func towEdgeParking(_ rig:TowRig,_ check:(Bool,String)->Void)throws {
        let c=rig.c,g=rig.game(),path=c.haul,lane=TowLane(c,0)
        guard g.state.parked.count>=4 else {check(false,"need four cars for the verge");return}
        let distances:[Float]=[35,42,51,path.metres-9]
        for (i,d) in distances.enumerated() {
            let p=path.pose(c.world,d)
            g.state.parked[i].p=p.p;g.state.parked[i].yaw=p.yaw
            g.state.parked[i].hp=74+Float(i)
        }
        g.state.parked[0].rim=2;g.state.parked[0].color=0x3c7995
        let original=Array(g.state.parked.prefix(4))
        let ids=original.map{$0.id}
        func relieved(_ run:Run)->Bool {
            original.allSatisfy{old in
                guard let p=rig.car(run,old.id),rig.same(p,old),!lane.blocks(p.box),
                      distance(old.p,p.p)>1,distance(old.p,p.p)<80,c.world.edgeDistance(p.p)>0 else {return false}
                guard c.clearForFoot(p.p+right(dir(p.yaw))*(p.model.width*0.5+0.91),0.45) else {return false}
                return run.parked.allSatisfy{$0.id==p.id || p.box.penetration($0.box)<0}
            }
        }
        check(original.allSatisfy{lane.blocks($0.box)},"four parked cars occupy the lorry path and ramp")
        guard rig.meet(g),var tail=g.state.tow else {check(false,"can take the job with parked obstructions");return}
        check(relieved(g.state),"four usable parking places on the verge, no overlaps or lost modifications")
        let assigned=ids.map{rig.car(g.state,$0)?.p}
        check(g.clearTowLane() && ids.map{rig.car(g.state,$0)?.p}==assigned,"clearing an empty carriageway leaves parking alone")
        let saved=try rig.reopened(g)
        check(ids.map{rig.car(saved.state,$0)?.p}==assigned && relieved(saved.state),"parking, paint, wheels and damage after reload")
        saved.abandon()
        check(original.allSatisfy{rig.same(rig.car(saved.state,$0.id),$0) && rig.car(saved.state,$0.id)?.p==$0.p},
              "abandoning after reload returns all cars to their old spots")
        g.state.revision=22
        for old in original {
            if let i=g.state.parked.firstIndex(where:{$0.id==old.id}) {g.state.parked[i]=old}
        }
        let upgraded=try rig.reopened(g)
        check(upgraded.state.revision==Run.currentRevision && relieved(upgraded.state) &&
              upgraded.state.tow?.step == .findRoad,"an old save blocked on the way out can continue")
        tail.stationary=nil;check(tail.valid,"missing stationary clock in an earlier save")
        for bad:Float in [-0.01,13,.infinity,.nan] {
            tail.stationary=bad;check(!tail.valid,"invalid stationary clock \(bad)")
        }
    }

    // Mags agrees to speak before Jo has proof. Bev's slip is the only proof,
    // and it has to carry the live broadcast all the way to the lighthouse.
    private static func towEdgeStory(_ rig:TowRig,_ check:(Bool,String)->Void)throws {
        let g=rig.game()
        func use(_ g:Game,_ id:String) {
            let site=rig.c.site(id)
            g.state.yaw=site.yaw
            rig.walk(g,site.interaction);g.action()
        }
        use(g,"call/lizard")
        guard g.mode == .call else {check(false,"tow fixture: Mags answers the phone");return}
        g.action()
        check(g.state.story?.consent==true && !g.state.liveLine,"Mags agrees to speak, but not without proof")
        guard rig.quietRun(g)==Vane.fee else {check(false,"tow fixture: the quiet route pays");return}
        g.action();rig.quiet(g)
        check(g.state.liveLine && g.state.pitch(7).replies.count==3,"Bev’s slip on its own is proof enough for Mags")

        use(g,contracts[7].start)
        guard g.mode == .brief(7),g.conversation?.replies.count==3 else {
            check(false,"tow fixture: three replies for the last job in Wick");return
        }
        g.replyBy(2);g.action()
        for way in ["K and L","Restart job","Abandon job"] {
            let run=try rig.reopened(g)
            if way=="Restart job" {run.retry()}
            if way=="Abandon job" {run.abandon()}
            rig.quiet(run)
            let kept=way=="Abandon job" ? run.state.job==nil:run.state.job?.reply==2
            check(kept && run.state.liveLine && (try? rig.reopened(run)) != nil,
                  way+" with Mags on the line keeps her there and a readable road book")
        }
        use(g,"fuse");use(g,"dial")
        let air=try rig.reopened(g)
        use(air,"air")
        let pam=air.state.story?.tape.last
        check(rig.paid(air)==contracts[7].payment && air.state.story?.ending == .collect &&
              air.state.story?.heard.contains("twoSisters")==true,
              "Mags goes out live after K and L, and Pam rings about the double")
        air.action();rig.quiet(air);rig.tick(air,120)
        guard rig.meet(air) else {check(false,"tow fixture: Bev’s job after the broadcast");return}
        let after=try rig.reopened(air)
        after.abandon();rig.quiet(after);rig.tick(after,120)
        let calls=after.state.story?.tape.filter {$0==pam}.count
        check(after.state.job==nil && after.state.story?.ending == .collect && calls==1,
              "playing the tow again after the broadcast keeps the ending, and Pam only rings once")
    }

    // Nothing is parked near Bev, so the spare coupe turns up. Jo keeps it, has
    // it tuned, and leaves it at V6 Auto before taking the job again.
    private static func towEdgeSpare(_ rig:TowRig,_ check:(Bool,String)->Void)throws {
        let shop=rig.c.site("shop3"),g=rig.game()
        var moved:Float=0
        for i in g.state.parked.indices where distance(g.state.parked[i].p,rig.gate)<34 {
            let kerb=rig.w.place("bucks",40+moved*8,3.9);moved+=1
            g.state.parked[i].p=kerb.p;g.state.parked[i].yaw=yawOf(-kerb.f)
        }
        let owned=(rig.fleet(g.state)+[Vane.pool]).sorted()
        guard rig.quietRun(g,Vane.pool)==Vane.fee else {
            check(false,"tow fixture: the quiet route in the spare car");return
        }
        g.action();rig.quiet(g)
        check(rig.fleet(g.state)==owned,"the spare car stays in the world after the job, once")
        guard rig.climbIn(g,Vane.pool) else {check(false,"tow fixture: back into the spare car at V6");return}
        rig.park(g,shop.p,shop.yaw);g.action()
        g.shopKey("u");g.shopKey("escape");g.toggleVehicle()
        guard !g.state.driving,g.state.tuned==[Vane.pool],let coupe=rig.car(g.state,Vane.pool) else {
            check(false,"tow fixture: the spare car tuned and parked at "+shop.title);return
        }
        guard rig.meet(g) else {check(false,"tow fixture: Bev’s job a second time");return}
        check(rig.fleet(g.state)==owned && rig.same(rig.car(g.state,Vane.pool),coupe) &&
              g.state.tuned==[Vane.pool] && rig.local(g) != nil,
              "a second job never copies the spare car or strips the intake off it")
        let run=try rig.reopened(g)
        run.abandon();rig.quiet(run)
        let back=rig.car(run.state,Vane.pool)
        check(rig.fleet(run.state)==owned && rig.same(back,coupe) && rig.apart(back,coupe)<0.01 &&
              run.state.tuned==[Vane.pool],
              "K, L, then Abandon job puts the spare car back where Jo left it, intake and all")
    }

    // Bev is also the voice on Blackbird orders. One job at a time.
    private static func towEdgeOrder(_ rig:TowRig,_ check:(Bool,String)->Void)throws {
        let depot=rig.c.site(Blackbird.depots[0]),g=rig.game()
        rig.walk(g,depot.p);g.action()
        guard let order=g.state.blackbird?.order else {
            check(false,"tow fixture: Bev has work at "+depot.title);return
        }
        rig.walk(g,rig.gate);g.action()
        check(g.mode == .street && g.state.job==nil && g.state.blackbird?.order==order,
              "with a salvage order open, E by the lorry job starts neither and keeps the order")
        let run=try rig.reopened(g)
        run.cancelBlackbird()
        let opened=rig.meet(run)
        check(opened,"cancelling the order opens the lorry job on the same spot")
        guard opened else {return}
        let midway=try rig.reopened(run)
        midway.abandon();rig.quiet(midway)
        check(midway.state.job==nil && midway.state.blackbird?.order==nil && (try? rig.reopened(midway)) != nil,
              "abandoning the lorry job doesn’t bring the cancelled order back")
    }

    // Jo's own Midge, worked on and dented, goes through the loud route. One
    // run is saved mid-delivery, then paid, restarted, abandoned and replayed.
    private static func towEdgeLoud(_ rig:TowRig,_ check:(Bool,String)->Void)throws {
        let own=rig.c.carID,shop=rig.c.site("shop2"),g=rig.game()
        g.state.cash=2000
        guard rig.climbIn(g,own) else {check(false,"tow fixture: the Midge outside the pub");return}
        rig.park(g,shop.p,shop.yaw);g.action()
        // Sport intake, a respray, then down to Wheels for the first set.
        for key in ["u","y","down","down","right","e","escape"] {g.shopKey(key)}
        g.impact(9,"Kerb")
        let bay=rig.w.place("bicester",-7,-7.34)
        rig.park(g,bay.p,yawOf(bay.f));g.toggleVehicle()
        guard !g.state.driving,g.state.tuned==[own],let mine=rig.car(g.state,own),
              mine.color != Vehicle.hatch.paint,mine.rim != nil,mine.hp<100,mine.wear != nil else {
            check(false,"tow fixture: a tuned, resprayed and dented Midge beside Bev");return
        }
        let before=rig.fleet(g.state),cash=g.state.cash,full=Vane.fee+Vane.reward
        guard rig.meet(g,loud:true),rig.climbIn(g,own),rig.shadow(g) else {
            check(false,"tow fixture: Jo’s Midge follows the lorry to the yard");return
        }
        check(rig.car(g.state,Vane.pool)==nil,"no spare car turns up when Jo parks beside Bev")
        g.toggleVehicle()
        guard !g.state.driving,let left=rig.car(g.state,own),
              rig.winch(g,misses:1),rig.climbIn(g,Vane.clone) else {
            check(false,"tow fixture: the double comes off the lorry");return
        }
        check(g.state.tuning==0 && g.state.car?.rim==nil && rig.same(rig.car(g.state,own),left),
              "the double has none of the work done on Jo’s own Midge, and leaves it alone")

        // Two red Midges, one plate. Jo swaps into the real one in the yard.
        let hot=try rig.reopened(g),reported=PatrolSubject(hot.state)
        hot.toggleVehicle()
        guard !hot.state.driving,rig.climbIn(hot,own) else {
            check(false,"tow fixture: Jo swaps into their own Midge at the yard");return
        }
        let swap=try rig.reopened(hot)
        check(swap.state.law.getaway?.reported==reported && PatrolSubject(swap.state) != reported &&
              swap.state.car?.id==own && rig.car(swap.state,Vane.clone) != nil,
              "K and L after the swap keeps the patrol after the double, not Jo’s Midge")
        guard rig.shake(swap) else {
            check(false,"tow fixture: the patrol gives up after the swap");return
        }
        rig.tick(swap,30);swap.toggleVehicle()
        let again=rig.climbIn(swap,Vane.clone)
        rig.tick(swap,30)
        check(again && swap.state.law.level==0 && swap.state.escapes==1,
              "getting back into the double once the patrol has gone doesn’t start a second chase")
        rig.visitBev(swap)
        check(rig.paid(swap)==full && swap.state.cash==cash+full && rig.fleet(swap.state)==before,
              "Bev pays once after the swap, and takes the double, not Jo’s Midge")

        // Patrol lost, Jo in the double, saved on the way to V6.
        guard rig.shake(g) else {check(false,"tow fixture: the patrol loses the double");return}
        let home=try rig.reopened(g)
        rig.visitBev(home)
        check(rig.paid(home)==full && home.state.cash==cash+full && home.state.tuned==[own] &&
              rig.fleet(home.state)==before && rig.same(rig.car(home.state,own),left),
              "K, L, then a loud finish pays once and leaves every car as it was")
        home.action();rig.quiet(home)
        let dropped=try rig.reopened(g)
        for way in ["Restart job","Abandon job"] {
            let run=try way=="Restart job" ? rig.reopened(g):dropped
            if way=="Restart job" {run.retry()} else {run.abandon()}
            rig.quiet(run)
            let back=rig.car(run.state,own)
            check(rig.fleet(run.state)==before && rig.same(back,mine) && rig.apart(back,mine)<0.01 &&
                  run.state.tuned==[own] && run.state.cash==cash,
                  "K, L, then "+way+" mid-delivery puts Jo’s Midge, the work on it and the money back")
            let fresh=way=="Restart job" ? run.state.tow?.step == .findRoad:run.state.job==nil
            check(run.mode == .street && fresh && run.state.law.level==0 && (try? rig.reopened(run)) != nil,
                  "K, L, then "+way+" mid-delivery leaves the job right, no patrol and a readable road book")
        }

        // Jo stopped in the lane 45 m short of the yard and drove off in the double.
        let replay=try rig.reopened(home)
        guard rig.meet(replay),let ride=rig.local(replay),rig.climbIn(replay,ride) else {
            check(false,"tow fixture: Bev offers the job after a loud finish");return
        }
        check(rig.shadow(replay),"clear lane • Jo’s car left in the lane near the yard doesn’t stop the next lorry")

        for (run,how) in [(home,"a loud finish"),(dropped,"abandoning it")] {
            let stuck=rig.carryOn(run),detail=stuck.map {" • not "+$0} ?? ""
            check(stuck==nil,"after \(how), Bev’s orders, the workshop and other jobs all open\(detail)")
        }
    }

    // The loud ending leaves Jo at V6 and Jo's car back by the yard, in the
    // lane the next lorry has to use.
    private static func towEdgeReplay(_ rig:TowRig,_ check:(Bool,String)->Void)throws {
        let c=rig.c,g=rig.game()
        g.routeEnabled=true
        let road=RoadTest.doubleParked(g,true)
        while !road.finished && road.issue==nil && road.frames<19000 {
            let move=road.tick(g)
            if road.finished || road.issue != nil {break}
            g.step(rig.dt,move)
        }
        guard road.finished,road.issue==nil,g.state.done.contains(Vane.job),
              let left=rig.car(g.state,c.carID) else {
            check(false,"tow fixture: the loud route finishes • "+(road.issue ?? "\(road.frames) ticks"));return
        }
        rig.quiet(g)
        let before=rig.fleet(g.state)
        guard rig.meet(g,loud:true),let ride=rig.local(g),rig.climbIn(g,ride) else {
            check(false,"tow fixture: Bev offers the job again");return
        }
        check(rig.shadow(g),"clear lane • after a loud finish, the next lorry still gets to the yard")
        g.abandon();rig.quiet(g)
        let after=rig.car(g.state,c.carID)
        check(g.mode == .street && g.state.job==nil && rig.fleet(g.state)==before &&
              rig.same(after,left) && rig.apart(after,left)<0.01,
              "abandoning that replay leaves Jo’s car where it was, once, dents and all")

        // A road book from before the yard was built, with the Midge pulled
        // into the gap between the buildings. Loading it moves the car out
        // of the new fence, which must not mean into the lorry's lane.
        let old=rig.game(),lot=RecoveryLot(c,true),gap=lot.point(4,-18.1)
        guard let i=old.state.parked.firstIndex(where:{$0.id==c.carID}) else {
            check(false,"tow fixture: the Midge in a new game");return
        }
        old.state.parked[i].p=gap;old.state.parked[i].yaw=lot.yaw
        old.state.revision=21
        rig.walk(old,rig.gate)
        let now=try rig.reopened(old)
        guard let moved=rig.car(now.state,c.carID),distance(moved.p,gap)>0.5 else {
            check(false,"tow fixture: the update moves a car out of the new fence");return
        }
        guard rig.meet(now),let other=rig.local(now),rig.climbIn(now,other) else {
            check(false,"tow fixture: Bev’s job after the update");return
        }
        check(rig.shadow(now),"clear lane • a car the update moved off the new fence doesn’t stop the lorry")
        check(rig.fleet(now.state).filter {$0==c.carID}.count==1 && rig.same(rig.car(now.state,c.carID),moved),
              "the car the update moved is still there once, in the same condition")
    }
}
