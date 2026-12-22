import Foundation
import simd

enum JobTestError:Error {case fail(String)}
@main struct Jobs {
    static func main()throws{
        let w=Network(), c=Catalog(w)
        let bank=SaveBank(URL(fileURLWithPath:"Build/QAProfile",isDirectory:true))
        var failed=0,passes=0
        func check(_ condition:Bool,_ name:String) {
            if !condition {print("FAIL",name);failed+=1}
            else {print("ok    "+name);passes+=1}
        }
        if CommandLine.arguments.contains("--knockdown") {
            try knockdownChecks(c,check)
            print("\(passes) lamp checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        if CommandLine.arguments.contains("--harbour-stop") {
            try harbourStopChecks(c,check)
            print("\(passes) Harbour Parade gameplay checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        if CommandLine.arguments.contains("--demonstrator") {
            try demonstratorTests(c,check)
            print("\(passes) Demonstrator checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        if CommandLine.arguments.contains("--cairn") {
            try cairnTests(c,check)
            print("\(passes) Cairn checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        if CommandLine.arguments.contains("--slipway") {
            try SlipwayStoriesTests.run(c,check)
            print("\(passes) Slipway checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        if CommandLine.arguments.contains("--ferry-traffic") {
            try bankTraffic(c)
            return
        }
        try handlingTests(c,check)
        if CommandLine.arguments.contains("--handling") {
            print("\(passes) handling checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        try bandChecks(c,check)
        if CommandLine.arguments.contains("--control") {
            print("\(passes) Control checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        try FittingTests.run(c,check)
        try BiscuitTests.run(c,check)
        PaperRouteTests.run(c,check)
        try ShortCutTests.run(check)
        try PressOfficeTests.run(c,check)
        clearanceChecks(c,check)
        try kiteChecks(c,check)
        try chaseEdgeTests(c,check)
        if CommandLine.arguments.contains("--patrols") {
            print("\(passes) patrol checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        QuayFlowTests.run(c,check)
        try coastBook(c,check)
        if CommandLine.arguments.contains("--home") {
            print("\(passes) coast book checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        try towEdgeTests(c,check)
        if CommandLine.arguments.contains("--replays") {
            print("\(passes) coast book and replay checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        try convoyTests(c,check)
        if CommandLine.arguments.contains("--convoy") {
            print("\(passes) crossover checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        try recoveryTests(c,check)
        if CommandLine.arguments.contains("--double") {
            print("\(passes) crossover and recovery checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        try busTests(c,check)
        try shiftTests(c,check)
        dutyRoadTests(c,check)
        if CommandLine.arguments.contains("--bus") {
            print("\(passes) bus checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        try airTests(c,check)
        if CommandLine.arguments.contains("--story") {
            print("\(passes) story and bus checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        try getawayTests(c,check)
        try displacedTests(c,check)
        try liftTests(c,check)
        try workshopTests(c,check)
        try blackbirdTests(c,check)
        try cinemaTests(c,check)
        if CommandLine.arguments.contains("--redway") {
            print("\(passes) cinema checks • \(failed) failed")
            if failed>0 {exit(1)}
            return
        }
        beforeFerryRoad(c,check)
        quayWorkers(c,check)
        innDoor(c,check)
        try bicycleTests(c,check)
        try dartsTests(c,check)
        try marketTests(c,check)
        for car in Vehicle.allCases {
            let g=Game(c,bank)
            g.automatic=false
            let route=RoadTest.northKessock(g,car)
            var events=[String]()
            route.onEvent={events.append($0)}
            g.event={events.append($0)}
            let place=FirthBank.point(-38,5.4)
            check(g.pin(place) && distance(g.state.pin ?? .zero,FirthBank.point(-38,0))<0.06,"\(car.name) atlas pin lands on Ferry Road")
            var down=NavPath(),up=NavPath()
            down.update(w,g.state.pos,place,"Old Ferry",0.1)
            up.update(w,place,w.place("black",20).p,"Black Isle",0.1)
            check(down.tip=="Turn left" && down.code=="FERRY ROAD" && up.tip=="Turn left" && up.code=="A9" &&
                  down.points.contains(where:{distance($0,FirthBank.bank[28].p)<3}) && up.points.contains(where:{distance($0,FirthBank.bank[28].p)<3}),
                  "\(car.name) satnav takes the exit and returns to the A9")
            while !route.finished && route.issue==nil && route.frames<12000 {
                let controls=route.tick(g)
                g.step(1/60,controls)
            }
            check(!events.contains(where:{$0.hasPrefix("hazard near") || $0.hasPrefix("wanted")}),"\(car.name) keeps clear of walkers at the Ferry Road turn")
            let clear=route.finished && route.issue==nil && route.reloaded && g.state.car?.model==car && g.state.contacts==0 && g.state.pos.y>31680
            if !clear {print(events.suffix(14).joined(separator:"\n"),g.state.pos,g.state.contacts,route.diagnostic,down.tip,up.tip)}
            check(clear,"\(car.name) A9 to net loft turn and back, save and reload at the inn")
        }
        try weatherTests(c,check)
        try harbourTests(c,check)
        try soundingTests(c,check)
        func fixture(_ id:Int)->Game {
            let g=Game(c,bank)
            g.automatic=false
            let p=c.site(contracts[id].start).p
            let hit=w.nearest(p,extended:true)
            let frame=w.district(p)==nil ? w.sample(w.main,w.progress(p)):w.roads[hit.id].sample(hit.along,offset:-w.roads[hit.id].style.lane)
            let model:Vehicle = [2,5,6].contains(id) ? .rally:.hatch
            g.state.parked.removeAll{distance_squared($0.p,frame.p)<16}
            g.state.parked.removeAll{$0.id==0}
            let car=Parked(id:0,p:frame.p,yaw:yawOf(frame.f),model:model,color:model.paint)
            g.state.parked.append(car)
            g.state.pos=p
            if id==2 || id==GridCourse.job {g.state.pos=frame.p;g.toggleVehicle()}
            g.refresh()
            return g
        }
        for id in contracts.indices {
            let g=fixture(id)
            g.action()
            check(g.mode == .brief(id),"\(id) interaction reaches brief")
            g.action()
            check(g.state.job?.id==id,"\(id) accept")
            let p=g.state.pos, cash=g.state.cash
            g.state.job?.time=0.01
            if id==SaleRoom.job, var b=g.state.sale {
                // The public job timer mirrors LotRun. Idle auction time
                // doesn't drain a passenger's later deadline.
                b.time=0.01;g.setLot(b)
                g.step(1/60,Control())
                check(g.state.sale?.time==0.01 && g.mode == .street,"Lot 47 waits for a passenger")
                b.stage = .run;b.deal = .saw
                g.lotTime(&b,1)
                check(b.time==0.01 && g.mode == .street,"Half Board has no coach deadline")
                b.deal = .clock
                for stall in 1...3 {
                    b.time=0.01;g.lotTime(&b,1/60)
                    check(b.time==15 && b.stalls==stall && b.invalid==nil && g.mode == .street,
                          "Jory can hold the auction for fifteen seconds, call \(stall)")
                }
                b.time=0.01;g.lotTime(&b,1/60)
                if case .failed=g.mode {check(b.invalid=="eight","Fourth missed call loses the boat")}
                else {check(false,"Jory held a fourth call")}
                g.retry()
                check(g.mode == .street && g.state.sale?.stage == .phone && g.state.sale?.stalls==0,
                      "A fresh auction removes Jory's time allowances")
                if var drive=g.state.sale {
                    drive.stage = .coach;drive.deal = .away;drive.time=0.01
                    g.setLot(drive)
                }
            }
            if id==GridCourse.job {g.state.trial?.elapsed=449.99}
            if id==ComfortZone.job {
                g.step(1/60,Control())
                check(g.state.job?.time==0.01 && g.mode == .street,"Demonstrator clock waits while Comfort deals")
                g.demoOwnCar()
            }
            if id==Platers.job {
                g.step(1/60,Control())
                check(g.state.job?.time==0.01 && g.mode == .street,"Box office waits for the axle to move")
                g.state.job?.boxOffice?.wheelClock=true
            }
            if id==PennyBank.job {
                g.step(1/60,Control())
                check(g.state.job?.time==0.01 && g.mode == .street,"Small change waits for the alarm")
                g.liftBankKeys()
            }
            g.step(1/60,Control())
            if id==SaleRoom.job {check(g.state.sale?.invalid=="coach","The 07:55 waits for nobody")}
            if case .failed=g.mode {check(true,"\(id) timeout")} else {check(false,"\(id) missing fail")}
            g.retry()
            check(g.mode == .street && g.state.pos==p && g.state.job?.time==contracts[id].seconds && cash==g.state.cash,"\(id) retry restores vehicle, cash, timer and position")
            g.abandon()
            check(g.state.job==nil && g.state.pos==p && g.state.law.level==0,"\(id) abandon returns clean state")
        }
        boxSurvey(c,check)
        try boxTests(c,fixture,check)
        try changeTests(c,fixture,check)
        try demonstratorTests(c,check)
        highlandTests(c,fixture,check)
        try craneTests(c,fixture,check)
        try gridTests(c,check)
        try flowerTests(c,fixture,check)
        try flightTests(c,fixture,check)
        check(contracts.enumerated().allSatisfy{$0.offset==$0.element.id && !$0.element.outcome($0.element.payment).isEmpty},"all job IDs match the ledger and have a receipt")
        try fieldTests(c,fixture,check)
        func run(_ id:Int,_ suffix:String,_ plan:(Game,inout [DriveAction])->Void) {
            let g=fixture(id)
            var log=[String]()
            g.event={log.append($0)}
            let pilot=RoadTest(g,part:"intro")
            var moves=[DriveAction.action,.action]
            if id != 2 {moves += [.walk(V2(repeating:.infinity),2.6),.car]}
            plan(g,&moves)
            pilot.actions=moves
            pilot.onEvent={log.append($0)}
            while !pilot.finished && pilot.issue==nil && pilot.frames<25000 && !g.state.done.contains(id) {
                let input=pilot.tick(g)
                if pilot.issue==nil && !pilot.finished {g.step(1/60,input)}
            }
            let pass=(pilot.issue==nil && g.state.done.contains(id) && g.state.cash>=350+contracts[id].payment)
            check(pass,"\(id) \(suffix) \(Int(pilot.elapsed))s • £\(g.state.cash-350)")
            if !pass {print(log.suffix(48).joined(separator:"\n"),"mode",g.mode,"pos",g.state.pos,"state",g.state.job as Any)}
        }
        func drive(_ t:Trail)->DriveAction {var planned=t;planned.plan();return .drive(planned)}
        func main(_ key:String,_ offset:Float=0)->Float {w.place(key,offset).s}
        func walk(_ id:String)->DriveAction {.walk(c.site(id).p,1.65)}
        for alt in [false,true] {
            run(2,alt ? "forest split":"river split"){g,a in
                var t=Trail("timed run",40)
                let first=w.progress(c.site("dash").p)
                if alt {
                    t.follow(w,first,main("bourne"))
                    let forest=w.branches.first{$0.first=="bourne" && $0.last=="swindon"}!
                    t.roads(w,forest);t.follow(w,main("swindon"),main("vale",77))
                } else {t.follow(w,first,main("vale",77))}
                a+=[drive(t)]
            }
            run(5,alt ? "ridge split":"summit split"){g,a in
                var t=Trail("Eden rescue",32)
                if alt {
                    t.follow(w,w.progress(c.site("passJob").p),main("bowes"))
                    t.roads(w,["bowes","ridge0","ridge1","ridge2","ridge3","ridge4","ridge5","eden"])
                    t.follow(w,main("eden"),main("eden",60))
                } else {t.follow(w,w.progress(c.site("passJob").p),main("eden",60))}
                a+=[drive(t),.car,walk("passDrop"),.action]
            }
        }
        run(0,"east studio detour"){g,a in
            var t=Trail("Cliff studio",23)
            t.follow(w,main("lizard",12),main("field"))
            t.roads(w,["field","east0","east1"])
            a += [drive(t),.car,walk("eastTape"),.action]
        }
        run(6,"quiet mile"){g,a in
            var t=Trail("forest",21.7)
            t.follow(w,w.progress(c.site("listen").p),w.progress(c.site("ridgeLine").p))
            a+=[drive(t),.car,walk("ridgeLine"),.action]
        }
        run(6,"quiet mile by the Old A9"){g,a in
            var t=Trail("Old A9",21.7)
            t.follow(w,w.progress(c.site("listen").p),w.place("glen").s)
            t.roads(w,["glen","old0","old1","old2","old3","pass"])
            t.follow(w,w.place("pass").s,w.progress(c.site("ridgeLine").p))
            a+=[drive(t),.car,walk("ridgeLine"),.action]
        }
        run(3,"grid west first"){g,a in
            var t=Trail("west",24)
            t.follow(w,main("h8n",55),main("h7s"))
            t.roads(w,["h7s","h7w","v5h7e","v5h7s","v5h7w","v5h7n"])
            t.append(V2(5185,8554))
            a += [drive(t),.car,walk("gridWest"),.action,.keys(["e","w","q","s","d","e","e","s","a","e","space"]),.walk(V2(repeating:.infinity),2.64),.car]
            t=Trail("east",23)
            t.append(V2(5185,8554));t.append(V2(5185,8600))
            t.roads(w,["v5h6s","v5h6w","v5h6n","v5h6e","h6w","h6n","h6e","v7h6w","v7h6n"])
            t.append(V2(5665,8771))
            a += [drive(t),.car,walk("gridEast"),.action,.keys(["w","e","d","e","a","s","a","e","e","s","d","e","space"]),.walk(V2(repeating:.infinity),2.64),.car]
            t=Trail("finish",23);t.append(V2(5665,8771));t.append(V2(5665,8810))
            t.roads(w,["v7h5s","v7h5w","h5e","h5s","h5w","h5n"])
            t.follow(w,main("h5n"),main("h4n",55));a += [drive(t),.car,walk("gridFinish"),.action]
        }
        run(3,"grid east first"){g,a in
            var t=Trail("first east",20)
            t.follow(w,main("h8n",55),main("h6s"))
            t.roads(w,["h6s","h6w","h6n","h6e","v7h6w","v7h6n"])
            t.append(V2(5665,8771))
            a += [drive(t),.car,walk("gridEast"),.action,.keys(["w","e","d","e","a","s","a","e","e","s","d","e","space"]),.walk(V2(repeating:.infinity),2.64),.car]
            t=Trail("down the west",20)
            t.append(V2(5665,8771));t.append(V2(5665,8810))
            t.roads(w,["v7h5s","v7h5w","h5e","h5s","h5w","v5h5e","v5h5s","v5h6n","v5h6e","v5h6s"])
            t.append(V2(5195,8554))
            a += [drive(t),.car,walk("gridWest"),.action,.keys(["e","w","q","s","d","e","e","s","a","e","space"]),.walk(V2(repeating:.infinity),2.64),.car]
            t=Trail("around H7",21)
            t.append(V2(5195,8554))
            t.roads(w,["v5h7n","v5h7e","v5h7s","v5h7w","v5h7n","v5h6s","v5h6w","v5h6n","v5h5s","v5h5w","v5h5n","v5h4s","v5h4w","v5h4n","v5h4e","h4w","h4n"])
            t.follow(w,main("h4n"),main("h4n",55))
            a += [drive(t),.car,walk("gridFinish"),.action]
        }
        for precise in [false,true] {
            run(4,precise ? "dispatch and A629 escape":"receiving and M1 escape"){g,a in
                a+=RoadTest.kelhamRun(g,precise,precise)
            }
        }
        let faults=fixture(3)
        faults.action();faults.action()
        faults.state.pos=c.site("gridEast").p;faults.action()
        check(faults.mode == .relay && faults.relay?.complete==false,"east relay opens unsolved")
        faults.relayInput("space");faults.relayInput("escape");faults.action()
        check(faults.state.job?.fuses==1 && faults.mode == .relay,"a blown fuse persists across backing out")
        faults.relayInput("return");faults.relayInput("return")
        check(faults.mode == .failed("Three blown fuses"),"third bad test fails the job")
        faults.retry()
        check(faults.state.job?.fuses==nil && faults.state.job?.bits==0,"retry resets switches and spares")
        faults.state.pos=c.site("gridWest").p;faults.action()
        faults.state.job?.time=0.001;faults.step(1/60,Control())
        check(faults.mode == .failed("Out of time at the relay"),"clock runs while patching")
        let arrested=fixture(1)
        arrested.action();arrested.action()
        for _ in 0..<1200 where arrested.mode == .street {arrested.step(1/60,Control())}
        check(arrested.mode == .failed("Caught by the patrol"),"standing still during a pursuit leads to arrest")
        arrested.retry()
        check(arrested.state.law.level==1 && arrested.state.job?.id==1 && arrested.mode == .street,"arrest retry restores alarm and ledger")
        let fragile=fixture(0)
        fragile.action();fragile.action()
        fragile.enter(fragile.state.parked.removeLast())
        fragile.impact(48,"Test crash");fragile.step(1/60,Control())
        check(fragile.mode == .failed("Cargo damaged beyond repair"),"fragile cargo fails before total vehicle loss")
        let racer=fixture(2)
        racer.action();racer.action();racer.toggleVehicle();racer.step(1/60,Control())
        check(racer.mode == .failed("You left the race car"),"race fails when abandoning the car")
        let temp=fixture(1)
        temp.action();temp.action()
        temp.state.speed=6
        temp.state.cash=801
        temp.store()
        let next=Game(c,bank)
        next.load()
        check(next.state.job?.id==1 && next.state.law.level==1 && next.state.cash==801 && next.checkpoint != nil,"load with wanted level and checkpoint")
        next.retry()
        check(next.state.cash==350 && next.state.job?.time==contracts[1].seconds,"retry after load")
        next.abandon();next.store()
        try Data("{".utf8).write(to:bank.manual)
        next.load()
        check(next.state.cash==801,"recover readable backup on invalid primary")
        let testFolder=bank.dir.appendingPathComponent("migration-"+UUID().uuidString)
        let previous=SaveBank(testFolder)
        // Enter every repair lot from the road using full player vehicle
        // collision. Leave parked cars in place, including on ferry districts.
        var workshops=0
        for lane in c.driveways {
            let g=Game(c,bank)
            g.automatic=false;g.routeEnabled=false
            let car=Parked(id:0,p:lane.at+lane.forward*(lane.length+0.12),yaw:yawOf(-lane.forward),
                           model:.van,color:0xe4ece8,hp:70)
            g.state.parked.removeAll{$0.id==car.id};g.enter(car)
            g.state.cash=500
            for _ in 0..<1280 {
                let left=dot(g.state.pos-lane.at,lane.forward)
                if left<1.6 && abs(g.state.speed)<0.20 {break}
                let slow=left<max(1.34,sq(g.state.speed)/22+0.7)
                g.drive(1/60,Control(gas:slow ? 0:g.state.speed>10 ? 0.08:0.70,brake:slow))
            }
            g.refresh()
            guard g.closest?.id==lane.id && distance(g.state.pos,lane.at)<1.85 && g.state.car?.hp==70 else {
                check(false,"driving into "+lane.id+" from the road • \(g.state.pos)");continue
            }
            g.action();g.spray();g.tune();g.tune();g.action()
            guard g.state.car?.hp==100 && g.state.car?.color != car.color && g.state.tuned==[0] &&
                    g.state.cash==65 && g.mode == .street else {check(false,"repair receipt at "+lane.id);continue}
            workshops+=1
        }
        check(workshops==c.driveways.count && workshops>=13,"all \(workshops) garage approaches, paint, one tune charge and repairs")
        let walkIn=Game(c,bank)
        walkIn.automatic=false
        let cards=c.markers.filter{$0.type == .postcard}
        for card in cards {
            walkIn.state.pos=card.interaction
            walkIn.refresh()
            guard walkIn.closest?.id==card.id else {check(false,"unreachable "+card.id);continue}
            walkIn.action();walkIn.refresh()
        }
        check(Set(walkIn.state.collected).count==cards.count && walkIn.state.cash==350+150*cards.count,
              "all \(cards.count) enamel boards available on foot with a single reward")
        var preview=Run(c)
        preview.parked.removeAll{$0.p.x < -3500}
        preview.revision=3;preview.cash=772
        try previous.save(preview,preview)
        let bytes=try Data(contentsOf:previous.manual)
        let migrated=Game(c,SaveBank(testFolder.appendingPathComponent("Journeys"),previous:testFolder))
        migrated.load()
        check(migrated.state.revision==Run.currentRevision && migrated.state.parked.count==c.initialFleet.count && migrated.checkpoint?.parked.count==c.initialFleet.count && migrated.state.cash==772,"preview read migrates parked vehicles and checkpoint")
        migrated.state.cash=333;migrated.store()
        let untouched=try Data(contentsOf:previous.manual)
        check(bytes==untouched && previous.manual != migrated.saves.manual,"new version leaves preview save untouched")
        migrated.load();check(migrated.state.cash==333,"native save takes precedence over imported preview")
        var garage=Run(c)
        garage.revision=4
        let old=[V2(-129.96925,953.04474),V2(-103.37816,1010.30945),V2(-125.646126,1046.8217)]
        for i in old.indices {garage.parked[163+i].p=old[i]}
        var drive=garage
        drive.parked[163].color=0x149b67;drive.parked[163].hp=61
        drive.parked[164].p=c.site("fuse").p
        drive.car=drive.parked.remove(at:165);drive.pos=c.site("eastTape").p
        migrated.restore(Archive(run:drive,checkpoint:garage,saved:Date()))
        let loaded=migrated.state
        check(loaded.parked[163].p==c.vehicles[163].p && loaded.parked[163].hp==61 && loaded.parked[163].color==0x149b67 &&
              loaded.parked[164].p==drive.parked[164].p && loaded.car?.id==165 && !loaded.parked.contains{$0.id==165},
              "Wendron relocates unchanged parking positions while retaining paint, condition and moved cars")
        check((163...165).allSatisfy{migrated.checkpoint?.parked[$0].p==c.vehicles[$0].p},
              "Wendron migration updates the retry point independently")
        print("\(passes) passed • \(failed) failed")
        if failed != 0 {exit(1)}
    }
}
