import Foundation
import simd

extension Jobs {
    static func demonstratorTests(_ c:Catalog,_ check:@escaping (Bool,String)->Void)throws {
        let a=DemonstratorAudit(c,check)
        defer {try? FileManager.default.removeItem(at:a.root)}
        for (name,test) in [
            ("accept, mugs and loan",a.mugs),
            ("fee, ledger and lifetime pass",a.fee),
            ("plipper, handbrake and foot brake",a.roll),
            ("passenger window and step-out",a.passengers),
            ("H6 dispatch delay and last sighting",a.headStart),
            ("wrong car returned",a.returnNan),
            ("timeout, wreck and retry",a.retry),
            ("invalid and backup archives",a.archives),
            ("Comfort’s sale traffic",a.traffic)
        ] {
            do {try test()}
            catch {check(false,"Demonstrator • "+name+" • "+String(describing:error))}
        }
        for deal in DemoDeal.allCases {
            do {try a.reward(deal)}
            catch {check(false,"Demonstrator • "+deal.rawValue+" reward • "+String(describing:error))}
        }
        for title in [false,true] {
            do {try a.refuseTin(titleAlreadyOwned:title)}
            catch {check(false,"Demonstrator • tin refusal, previous title \(title) • "+String(describing:error))}
        }
    }
}

private struct DemonstratorAudit {
    typealias Z=ComfortZone
    typealias S=MultiStorey
    typealias Car=CairnSix.Demonstrator
    let c:Catalog
    let check:(Bool,String)->Void
    let root=URL(fileURLWithPath:"Build/DemonstratorRoadBooks",isDirectory:true).appendingPathComponent(UUID().uuidString)
    let dt:Float=1/60

    init(_ catalog:Catalog,_ check:@escaping(Bool,String)->Void) {
        c=catalog;self.check=check
    }
    private func expect(_ value:@autoclosure()->Bool,_ message:String)throws {
        if !value() {throw JobTestError.fail(message)}
    }
    private func ok(_ message:String) {check(true,"Demonstrator • "+message)}

    private func fixture(_ name:String,_ initial:(inout Run)->Void={_ in})->Game {
        let bank=SaveBank(root.appendingPathComponent(name))
        let g=Game(c,bank)
        g.automatic=false;g.routeEnabled=false;g.weather = .fixed;g.crowdClock=3600
        g.state.pos=Z.meet;g.state.yaw=0
        initial(&g.state)
        g.refresh()
        return g
    }

    private func accept(_ name:String,_ initial:(inout Run)->Void={_ in})throws->Game {
        let g=fixture(name,initial)
        try start(g)
        return g
    }

    private func start(_ g:Game)throws {
        g.action()
        try expect(g.mode == .brief(Z.job),"the real sales counter did not open the brief")
        g.action()
        try expect(g.mode == .street && g.state.job?.id==Z.job && g.state.demoPage == .cups &&
                   g.state.demonstratorValid,"acceptance did not stage a valid mug scene")
        try expect(g.state.station==Z.dial && g.state.availableStations.contains(Z.dial),
                   "acceptance did not tune the Demonstrator dial")
        try expect(g.checkpoint?.job==nil && g.checkpoint?.pos==Z.meet &&
                   g.state.parked.filter{Car(rawValue:$0.id) != nil}.map(\.id).sorted()==[Car.floor.rawValue,Car.rooftop.rawValue],
                   "acceptance lost its checkpoint or staged the wrong blue cars")
    }

    private func step(_ g:Game,_ input:Control=Control(),_ count:Int=1,d:Float=1/60) {
        for _ in 0..<count {g.step(d,input)}
    }
    private func park(_ g:Game,_ p:V2,_ storey:S.Support?,yaw:Float=0,speed:Float=0) {
        g.state.pos=p;g.state.storey=storey;g.state.yaw=yaw
        if var current=g.state.car {
            current.p=p;current.storey=storey;current.yaw=yaw
            g.state.car=current
        }
        g.state.speed=speed;g.state.slide=0;g.state.steer=0;g.state.velocity = .zero
        g.transfer=nil
        g.refresh()
    }
    private func atBooth(_ g:Game)throws {
        if g.state.demoPage == .cups {g.demoOwnCar()}
        park(g,Z.book,.deck(0))
        step(g)
        try expect(g.state.demo?.stage == .inspect && g.demoByBooth,
                   "arriving at the real booth did not open inspection")
    }
    private func enter(_ id:Int,_ g:Game)throws {
        guard let stored=g.state.parked.first(where:{$0.id==id}) else {
            throw JobTestError.fail("the expected car \(id) is not parked")
        }
        try expect(g.state.car==nil,"fixture attempted entry with another car active")
        park(g,stored.p+right(dir(stored.yaw))*1.75,stored.storey,yaw:stored.yaw)
        g.toggleVehicle()
        try expect(g.state.car?.id==id && g.transfer?.entering==true,
                   "the real door handler did not enter \(id), near \(g.nearbyCar as Any), notice \(g.notice)")
    }
    private func archive(_ g:Game)throws->Archive {
        try g.saves.save(g.state,g.checkpoint)
        return try g.saves.load()
    }
    private func reload(_ g:Game)throws {
        let a=try archive(g)
        g.restore(a)
        g.crowdClock=3600
        try expect(g.state.pos==a.run.pos && g.state.storey==a.run.storey &&
                   g.state.job?.time==a.run.job?.time && g.state.demo?.stage==a.run.demo?.stage &&
                   g.state.demoPage==a.run.demoPage && g.state.demonstratorValid && g.mode == .street,
                   "road book changed the stage, page, position or timer")
    }

    func mugs()throws {
        let g=try accept("mugs")
        let time=g.state.job!.time
        step(g,Control(),35,d:1/30)
        try expect(g.state.job?.time==time && g.state.demo?.mugs.chosen==nil,
                   "the briefing clock runs before Jo picks")
        g.action()
        try expect(g.state.demo?.mugs.chosen==nil,"the mugs accept a click before they are ready")
        let before=g.state.demo!.mugs
        try reload(g)
        try expect(g.state.demo?.mugs==before,"an in-flight shuffle reset after saving")
        for _ in 0..<1500 where g.state.demo?.mugs.ready==false {step(g,d:1/30)}
        try expect(g.state.demo?.mugs.ready==true && g.state.job?.time==time,
                   "the mug shuffle never became ready or spent job time")
        let slot=g.state.demo!.mugs.cursor
        g.demoBrowse(1)
        try expect(g.state.demo?.mugs.cursor != slot,"moving the mug cursor had no effect")
        g.action()
        let picked=g.state.demo!.mugs.chosen
        try expect(picked != nil,"the ready mug scene did not register selection")
        g.demoBrowse(1);g.action()
        try expect(g.state.demo?.mugs.chosen==picked,"mug selection changed once committed")
        try reload(g)
        try expect(g.state.demo?.mugs.chosen==picked,"mug choice disappeared on reload")
        for _ in 0..<1500 where g.state.demo?.mugs.finished==false {step(g,d:1/30)}
        guard let loanSlot=g.state.demo?.mugs.loan,Z.loanIDs.indices.contains(loanSlot) else {
            throw JobTestError.fail("the chosen mug did not produce a real loan slot")
        }
        g.action()
        let loan=Z.loanIDs[loanSlot]
        try expect(g.state.demo?.stage == .approach && g.state.demo?.loan==loan &&
                   g.state.demo?.goals.first==Z.borrow,"mug handover did not stage the selected dealer car")
        let other=g.state.parked.first{Z.loanIDs.contains($0.id) && $0.id != loan}!
        park(g,other.p+right(dir(other.yaw))*1.75,other.storey,yaw:other.yaw)
        g.toggleVehicle()
        try expect(g.state.car==nil,"an unselected dealer loan can be taken")
        try enter(loan,g)
        try expect(g.state.demo?.borrowed==true && g.state.demo?.goals==[Z.approach],
                   "borrowing did not move the route to Meridian")
        if loan==Z.chairCar {try expect(g.state.visitor?.chair == .strapped,"chair loan omitted its load")}
        try reload(g)
        try expect(g.state.car?.id==loan && g.state.demo?.borrowed==true,"a driving loan snapshot was lost")
        ok("mug readiness and final choice survive saves, and the correct car accepts the key")
    }

    func fee()throws {
        let g=try accept("fee")
        let cash=g.state.cash
        try atBooth(g)
        try expect(g.canPayReg,"fee prompt is missing on the ground")
        g.action()
        try expect(g.state.cash==cash-1 && g.state.demo?.feePaid==true &&
                   g.state.demoPage == .ledger && g.state.demo?.readBook==true,"a pound did not buy admission and open the ledger")
        try reload(g)
        let time=g.state.job?.time
        step(g,Control(),29)
        try expect(g.state.job?.time==time && g.state.cash==cash-1,"the open ledger runs the clock or pays twice")
        g.demoBrowse(1);g.action()
        try expect(g.state.demo?.stoleTin==true && g.state.cash==cash+311,"the tin branch did not add £312")
        g.action();g.demoBrowse(1);g.action()
        try expect(g.state.cash==cash+311 && g.state.demoPage==nil,"the tin paid twice")
        try reload(g)
        try expect(g.state.demo?.feePaid==true && g.state.demo?.stoleTin==true && g.state.cash==cash+311,
                   "admission and the tin did not round-trip")

        let bypass=try accept("fee-dodge")
        try atBooth(bypass)
        park(bypass,S.at(3.1,9.2),.deck(0))
        step(bypass)
        try expect(bypass.state.demo?.feePaid==false && !bypass.canPayReg,"passing the booth did not record unpaid entry")

        let replay=try accept("free-pass") {run in
            var d=DemoDiary();d.routes=[.marina];d.deal = .marina;d.freePass=true
            run.demoBook=d;run.cash=0
        }
        try atBooth(replay)
        replay.action()
        try expect(replay.state.demo?.feePaid==true && replay.state.cash==0 &&
                   replay.state.demoPage == .ledger,"lifetime entry did not work with no cash")
        ok("paid, dodged and complimentary entry behave differently, with one saved tin withdrawal")
    }

    func roll()throws {
        let g=try accept("silent")
        try atBooth(g)
        g.action();g.action()
        park(g,Z.roofDoor,.deck(2))
        try expect(g.demoDoor,"starting position is outside the plipper stair door")
        step(g,Control(horn:true))
        try expect(g.state.demo?.route == .roll && g.state.demo?.unlock==false &&
                   g.state.demo?.city==nil,"the stair-door plipper should start the concealed route without waking the city")
        step(g,Control(),20)
        let car=g.state.parked.first{$0.id==Car.rooftop.rawValue}!
        park(g,car.p+right(dir(car.yaw))*1.75,.deck(2),yaw:car.yaw)
        g.toggleVehicle()
        try expect(g.state.car==nil,"the roof car opened without the plipper")
        step(g,Control(horn:true),25)
        try expect(g.state.demo?.unlock==true && g.state.demo?.cityCount==1 &&
                   g.state.demo?.city != nil && g.sheetScene.mode == .alarm,
                   "the roof plipper did not unlock the car and wake the city once")
        try reload(g)
        try expect(g.sheetScene.mode == .alarm && g.sheetScene.elapsed==g.state.demo?.city &&
                   g.state.demo?.cityCount==1,"the alarm phase was lost on load or fired again")
        try enter(Car.rooftop.rawValue,g)
        try expect(g.state.quietCairn && g.state.law.level==0,"the silent route started the engine or raised the law")
        park(g,S.at(0,8),.deck(1),speed:3)
        step(g,Control(brake:true),3)
        try expect(g.state.speed<3 && g.state.quietCairn && !g.brakeLights && g.state.law.level==0,
                   "handbrake does not slow without telling Reg")
        try reload(g)
        try expect(g.state.quietCairn,"loading the silent car starts the engine")
        park(g,S.at(0,8),.deck(1),speed:3)
        step(g,Control(gas:-0.8))
        try expect(g.brakeLights && !g.state.quietCairn && g.state.demo?.seenBrake==true &&
                   g.state.law.level>0,"foot-brake lights on level one did not end the silent roll")
        ok("the stair diversion and single city pulse persist, handbrake is quiet, foot brake raises the law")
    }

    private func show(_ name:String,fee:Bool?=nil)throws->Game {
        let g=try accept(name)
        try atBooth(g)
        if fee==true {g.action();g.action()}
        if fee==false {park(g,S.at(3.1,9.2),.deck(0));step(g)}
        park(g,Z.reveal,.deck(2))
        g.action()
        try expect(g.state.demoPage == .invitation,"Imogen did not offer the roof test drive")
        try reload(g)
        g.demoBrowse(1);g.action()
        try expect(g.state.demo?.route == .show && g.state.demo?.talk==1 && g.state.demo?.unlock==true,
                   "the roof conversation did not select the accompanied route")
        try enter(Car.rooftop.rawValue,g)
        try expect(g.state.demo?.passenger==true && g.state.law.level==0,
                   "Imogen did not enter the passenger seat")
        return g
    }

    func passengers()throws {
        let close=try show("window")
        park(close,VisitorPass.idealStop,.apron(.north),speed:0.8)
        try expect(close.visitorReach==nil,"ticket machine accepted a moving car")
        close.action()
        try expect(close.state.visitor?.exit.hold==0,"the barrier opened while Jo was moving")
        park(close,S.at(-1.35,34.2),.apron(.north))
        try expect(close.visitorReach == .tooFar,"the starting spot is no longer the too-far test case")
        close.action()
        try expect(close.state.demo?.passenger==true && close.state.visitor?.exit.hold==0,
                   "out-of-range passenger was dropped off or opened the barrier")
        park(close,VisitorPass.idealStop,.apron(.north))
        try expect(close.visitorReach == .window,"the designated stop does not permit window payment")
        close.action()
        try expect(close.state.demo?.passenger==true && close.state.visitor?.exit.hold==8,
                   "window payment failed or lost the passenger")
        try reload(close)
        step(close,Control(),85)
        try expect((close.state.visitor?.exit.lift ?? 0)>0.9 && close.state.demo?.passenger==true,
                   "a saved open request did not raise the arm or keep Imogen aboard")
        try toChoice(close)
        park(close,Z.collector,nil)
        try expect(close.showOffer==nil,"Imogen can buy the car from herself while still aboard")

        let wide=try show("step-out")
        park(wide,S.at(-1.35,37.35),.apron(.north))
        try expect(wide.visitorReach == .stepOut,"wide stall no longer requires Imogen to step out")
        wide.action()
        try expect(wide.state.demo?.passenger==false && wide.state.demo?.letOut==true &&
                   wide.state.visitor?.exit.hold==8,"wide payment did not open the barrier and put the passenger down")
        try reload(wide)
        try toChoice(wide)
        park(wide,Z.collector,nil)
        try expect(wide.showOffer == .sell,"collector route did not return after the passenger got out")
        ok("moving, far, window and step-out stops affect the arm, Imogen and the collector route")
    }

    func headStart()throws {
        for paid in [true,false] {
            let g=try show("dispatch-\(paid)",fee:paid)
            try expect(g.state.demo?.feePaid==paid,"the H6 fixture did not record the fee decision")
            park(g,VisitorPass.idealStop,.apron(.north))
            g.action()
            step(g,Control(),85)
            try expect((g.state.visitor?.exit.lift ?? 0)>0.9 && g.state.visitor?.exit.broken==false,
                       "dispatch fixture needs an opened, intact H6 barrier")
            park(g,S.at(-2.49,43.2),nil,yaw:0,speed:4.3)
            step(g)
            let seconds:Float=paid ? 8:1.15
            let exit=g.state.pos
            try expect(g.state.demo?.stage == .getaway &&
                       abs((g.state.demo?.lawDelay ?? 0)-seconds)<0.03 && g.state.law.level==0 &&
                       g.state.law.report==nil,"H6 did not grant the \(seconds)-second head start")

            park(g,S.at(-28,154),nil)
            step(g,Control(),Int((seconds-0.20)/dt))
            try expect(g.state.law.level==0 && g.state.law.report==nil &&
                       (g.state.demo?.lawDelay ?? 0)>0.10,"Reg reported Jo earlier than \(seconds) seconds")
            try reload(g)
            step(g,Control(),20)
            try expect(g.state.demo?.lawDelay==nil && g.state.law.level>0 && g.state.law.seen==false &&
                       (g.state.law.report.map{distance_squared($0.p,exit)} ?? 10)<0.01 &&
                       distance_squared(g.state.pos,exit)>sq(70),
                       "dispatch should report the H6 departure, not Jo’s later hiding place")
        }
        ok("H6 gives eight seconds when paid and 1.15 when dodged, with the saved exit sighting")
    }

    func returnNan()throws {
        let g=try accept("return")
        let cash=g.state.cash
        try atBooth(g)
        try enter(Car.floor.rawValue,g)
        try expect(g.state.demo?.wrong==true && g.state.demo?.stage == .descent &&
                   g.state.law.level==0 && g.canReturnNan,"level-one car is not returnable at its bay")
        try reload(g)
        g.action()
        try expect(g.state.demo?.stage == .inspect && g.state.demo?.taking==nil && g.state.cabJump==nil &&
                   g.state.car==nil && g.state.parked.first(where:{$0.id==Car.floor.rawValue})?.storey == .deck(1) &&
                   g.state.cash==cash && g.state.demoBook?.deal==nil,
                   "returning Dilys’s car should reset inspection without a payment")
        try reload(g)
        ok("Dilys’s car can be returned and saves retain both demonstrators")
    }

    func retry()throws {
        let g=try accept("retry")
        let cash=g.state.cash
        g.state.job?.time=dt/2
        step(g,Control(),10)
        try expect(g.mode == .street && g.state.job?.time==dt/2,"sitting at the mugs cost job time")
        g.toggleVehicle()
        step(g)
        guard case .failed=g.mode else {throw JobTestError.fail("countdown did not fail when leaving the table")}
        g.action()
        try expect(g.mode == .street && g.state.demoPage == .cups &&
                   g.state.cash==cash && (g.state.job?.time ?? 0)>dt,
                   "E did not restore the start with a full time allowance")

        try atBooth(g)
        g.action();g.demoBrowse(1);g.action()
        try enter(Car.rooftop.rawValue,g)
        try reload(g)
        g.state.car?.hp=8
        step(g)
        guard case let .failed(reason)=g.mode,reason.contains("one piece") else {
            throw JobTestError.fail("demonstrator damage did not fail the job: \(g.mode)")
        }
        g.retry()
        try expect(g.state.demoPage == .cups && g.state.cash==cash && g.state.law.level==0 &&
                   g.state.demo?.stoleTin==false && g.state.cabJump==nil,
                   "retry kept the stolen cash, law, truck state or wrong page")
        g.abandon()
        try expect(g.state.job==nil && g.checkpoint==nil && g.state.cash==cash &&
                   !g.state.availableStations.contains(Z.dial) && g.state.parked.allSatisfy{Car(rawValue:$0.id)==nil},
                   "cancellation left the shift, station or staged cars behind")
        ok("mugs pause the timer, timeout and damage fail, retry and abandon restore the checkpoint")
    }

    func archives()throws {
        let g=try accept("archive")
        let valid=try archive(g)
        let cases:[(String,(inout Archive)->Void)]=[
            ("missing checkpoint",{$0.checkpoint=nil}),
            ("moving checkpoint",{$0.checkpoint?.pos=Z.handover}),
            ("old diary mismatch",{a in
                var diary=DemoDiary();diary.tea=true
                a.run.demoBook=diary;a.run.job?.demo?.prior=diary
            }),
            ("job stage mismatch",{$0.run.job?.stage=DemoStage.descent.rawValue}),
            ("extra loan display car",{a in
                if let car=a.run.parked.first(where:{$0.id==Car.floor.rawValue}) {a.run.parked.append(car)}
            }),
            ("replaced demonstrator",{a in
                if let i=a.run.parked.firstIndex(where:{$0.id==Car.rooftop.rawValue}) {a.run.parked[i].model = .hatch}
            }),
            ("missing barriers",{$0.run.visitor=nil}),
            ("impossible passenger",{$0.run.job?.demo?.passenger=true}),
            ("huge alarm phase",{$0.run.job?.demo?.city=86400}),
            ("huge traffic claim",{$0.run.cairnSaleClaims=UInt32.max})
        ]
        for (n,alter) in cases {
            var bad=valid
            alter(&bad)
            let bank=SaveBank(root.appendingPathComponent(n))
            try bank.save(bad.run,bad.checkpoint)
            try expect((try? bank.load())==nil,"accepted \(n)")
        }

        // Mutate the serialized field so the test can also run with a read-only mug API.
        let bad=SaveBank(root.appendingPathComponent("mug-index"))
        try bad.save(valid.run,valid.checkpoint)
        let data=try Data(contentsOf:bad.manual)
        guard var json=try JSONSerialization.jsonObject(with:data) as? [String:Any],
              var run=json["run"] as? [String:Any],var job=run["job"] as? [String:Any],
              var demo=job["demo"] as? [String:Any],var mugs=demo["mugs"] as? [String:Any] else {
            throw JobTestError.fail("road book has no mug payload")
        }
        mugs["chosen"]=Int.max
        demo["mugs"]=mugs;job["demo"]=demo;run["job"]=job;json["run"]=run
        try JSONSerialization.data(withJSONObject:json).write(to:bad.manual,options:.atomic)
        try expect((try? bad.load())==nil,"accepted a ledger with an out-of-range mug")

        let backup=SaveBank(root.appendingPathComponent("backup"))
        try backup.save(valid.run,valid.checkpoint)
        var newer=valid.run;newer.cash+=9
        try backup.save(newer,valid.checkpoint)
        try Data("{".utf8).write(to:backup.manual,options:.atomic)
        let recovered=try backup.load()
        try expect(recovered.run.cash==valid.run.cash && recovered.run.demo?.mugs==valid.run.demo?.mugs,
                   "shadow archive did not recover the last valid mug state")
        try atBooth(g)
        try enter(Car.rooftop.rawValue,g)
        try toChoice(g)
        try stagedOffer(.sell,g)
        let offer=try archive(g)
        var badOffer=offer.run
        badOffer.job?.stage=DemoStage.descent.rawValue
        badOffer.job?.demo?.stage = .descent
        let misplaced=SaveBank(root.appendingPathComponent("offer-during-descent"))
        try misplaced.save(badOffer,offer.checkpoint)
        try expect((try? misplaced.load())==nil,"accepted a buyer’s offer during the garage descent")

        g.action()
        let signed=try archive(g)
        try expect(signed.run.demo?.deal == .sell,"receipt fixture did not record the agreed sale")
        var wrongReceipt=signed.run
        wrongReceipt.job?.demo?.deal = .marina
        let conflicting=SaveBank(root.appendingPathComponent("conflicting-receipt"))
        try conflicting.save(wrongReceipt,signed.checkpoint)
        try expect((try? conflicting.load())==nil,"accepted a signed receipt for a different buyer")
        ok("invalid road books, offers, receipts and mug slots are rejected, backup recovers torn JSON")
    }

    private func toChoice(_ g:Game)throws {
        park(g,S.at(50,10),nil)
        step(g)
        try expect(g.state.demo?.offRamp==true,"clearing the garage did not finish descent")
        if g.state.demo?.stage == .getaway {
            // The encounter tests keep the real law and barrier transitions.
            // Start this handover segment after the pursuit and any grace period.
            g.state.law=Law()
            g.state.job?.demo?.lawDelay=nil
            step(g)
        }
        try expect(g.state.demo?.stage == .choice,"a clear driver cannot choose an ending")
    }

    private func stagedOffer(_ deal:DemoDeal,_ g:Game)throws {
        switch deal {
        case .pitch,.wrong:park(g,Z.delivery,nil,yaw:pi)
        case .marina:park(g,Z.handover,nil,yaw:LongStay.yaw)
        case .sell:park(g,Z.collector,nil)
        case .keep:
            let far=c.world.place("bicester",35)
            park(g,far.p,nil,yaw:yawOf(far.f))
        }
        try expect(g.showOffer==deal,"the handoff location offered \(String(describing:g.showOffer)) instead of \(deal)")
        g.action()
        try expect(g.state.demoPage == .offer && g.state.demo?.challenge==deal && g.state.car==nil,
                   "E did not park the loan car and open the actual offer")
    }

    private func tin(_ g:Game)throws {
        try atBooth(g)
        g.action();g.demoBrowse(1);g.action()
        try expect(g.state.demo?.feePaid==true && g.state.demo?.stoleTin==true,"fixture could not obtain the booth tin")
    }

    private func settle(_ g:Game,_ deal:DemoDeal,answer:Int=0)throws {
        if answer != 0 {g.demoBrowse(answer)}
        g.action()
        try expect(g.state.demo?.stage == .settle && g.state.demo?.deal==deal &&
                   g.state.demo?.answer==answer,"selected offer did not reach the signed stage")
        try reload(g)
        g.action()
        try expect(g.mode == .summary(Z.job,deal.fee) && g.state.job==nil && g.checkpoint==nil &&
                   g.state.visitor==nil && g.state.cabJump==nil && g.state.demoBook?.deal==deal,
                   "receipt, summary or job cleanup is wrong for \(deal)")
    }

    func reward(_ deal:DemoDeal)throws {
        let g=try accept("award-"+deal.rawValue)
        let cash=g.state.cash
        if deal == .marina {try tin(g)} else {try atBooth(g)}
        let id=deal == .wrong ? Car.floor.rawValue:Car.rooftop.rawValue
        try enter(id,g)
        g.state.car?.hp=67;g.state.car?.color=0x517a8d;g.state.tuned.append(id)
        try toChoice(g)
        if [.wrong,.keep,.sell].contains(deal) {
            try stagedOffer(deal,g)
            g.demoBrowse(1);g.action()
            try expect(g.state.demo?.stage == .choice && g.state.demoPage==nil && g.state.demoBook?.deal==nil,
                       "declining \(deal) paid or ended the attempt")
            guard let stored=g.demoCar else {throw JobTestError.fail("declined offer lost the car")}
            park(g,stored.p+right(dir(stored.yaw))*1.75,stored.storey,yaw:stored.yaw)
            try stagedOffer(deal,g)
        } else {try stagedOffer(deal,g)}
        try reload(g)
        let answer=deal == .pitch ? 1:0
        let retained=deal == .keep || deal == .marina
        try settle(g,deal,answer:answer)
        let expected=cash+deal.fee+(deal == .pitch ? 500:0)-(deal == .marina ? 1:0)
        try expect(g.state.cash==expected && g.state.demoBook?.routes==[deal] && g.state.demoBook?.ticket==1 &&
                   g.state.demoBook?.tea==(deal == .pitch) && g.state.demoBook?.freePass==(deal == .marina),
                   "wrong payout, first receipt or bonus: received £\(g.state.cash-cash)")
        try expect(g.state.availableStations.contains(Z.dial) && g.state.station==Z.dial &&
                   g.state.parked.allSatisfy{Car(rawValue:$0.id)==nil} && !g.state.tuned.contains(id),
                   "temporary cars or paid tuning survived under a loan ID, or the dial disappeared")
        try expect((g.state.cairnOwned==true)==retained && (g.state.ownedCairn != nil)==retained,
                   "wrong ownership result")
        if retained {
            try expect(g.state.ownedCairn?.hp==67 && g.state.ownedCairn?.color==0x517a8d &&
                       g.state.tuned.contains(CairnSix.ownedID),"signed Cairn lost condition, paint or paid tuning")
        }
        g.action()
        try expect(g.mode == .street && g.state.cash==expected && g.state.demoBook?.ticket==1,
                   "leaving the summary paid or signed twice")
        try reload(g)
        if deal == .marina {try recall(g)}
        if deal == .pitch {
            park(g,LongStay.stern,nil)
            try expect(g.atLongStay,"aft deck did not offer the earned tea stop")
            g.state.hours=12
            g.action()
            try expect(g.state.hours==18,"pressing E on the aft deck did not wait for tea")
            try replayPitchToSell(g)
        }
        ok("\(deal.label) pays £\(deal.fee) and persists its actual rights and receipt")
    }

    private func replayPitchToSell(_ g:Game)throws {
        let cash=g.state.cash
        park(g,Z.meet,nil)
        try start(g)
        try expect(g.state.demo?.prior.routes==[.pitch] && g.state.demo?.prior.tea==true,
                   "accepting a replay lost Comfort’s saved ending")
        try atBooth(g)
        try enter(Car.rooftop.rawValue,g)
        try toChoice(g)
        try stagedOffer(.sell,g)
        try settle(g,.sell)
        try reload(g)
        try expect(g.state.cash==cash+DemoDeal.sell.fee && g.state.demoBook?.routes==[.pitch,.sell] &&
                   g.state.demoBook?.ticket==2 && g.state.demoBook?.tea==true && g.sheetScene.mode == .imogen,
                   "a different ending on replay overwrote previously earned rights or failed to replace the active scene")
        ok("a live replay changes the ending to Imogen and keeps Comfort’s earned tea")
    }

    private func recall(_ g:Game)throws {
        guard let original=g.state.ownedCairn else {throw JobTestError.fail("no signed title to recall")}
        for lane in g.catalog.driveways {
            let f=lane.forward
            park(g,lane.at+right(f)*5.55,nil,yaw:yawOf(f))
            if g.recallCairn(),let car=g.state.ownedCairn,car.p != original.p {
                try expect(car.hp==original.hp && car.color==original.color &&
                           g.state.parked.filter{$0.id==CairnSix.ownedID}.count==1 &&
                           lane.footprint.distanceTo(car.p)<0.01,
                           "dealer recall duplicated, reset or misplaced the title")
                try reload(g)
                try expect(g.state.ownedCairn?.p==car.p,"recalled workshop bay did not round-trip")
                return
            }
        }
        throw JobTestError.fail("no unobstructed workshop could recall the title")
    }

    func refuseTin(titleAlreadyOwned:Bool)throws {
        let g=try accept("refuse-\(titleAlreadyOwned)") {run in
            if titleAlreadyOwned {
                var diary=DemoDiary();diary.routes=[.marina];diary.deal = .marina;diary.freePass=true;diary.ticket=1
                run.demoBook=diary;run.cairnOwned=true
                run.parked.append(Parked(id:CairnSix.ownedID,p:Z.delivery,yaw:0,model:.cairn,color:0x225581,hp:80))
            }
        }
        let cash=g.state.cash
        let oldTitle=g.state.ownedCairn
        try tin(g)
        try enter(Car.rooftop.rawValue,g)
        try toChoice(g)
        try stagedOffer(.marina,g)
        try settle(g,.marina,answer:1)
        try expect(g.state.demoBook?.keptByReg==true && g.state.cash==cash+312+(titleAlreadyOwned ? 1:0) &&
                   g.state.demoBook?.freePass==titleAlreadyOwned && (g.state.cairnOwned==true)==titleAlreadyOwned,
                   "tin refusal returned the money, gave new rights or revoked previous ones")
        try expect(g.state.demoBook?.ticket==(titleAlreadyOwned ? 2:1) &&
                   g.state.parked.filter{$0.id==CairnSix.ownedID}.count==(titleAlreadyOwned ? 1:0) &&
                   g.state.ownedCairn?.p==oldTitle?.p && g.state.ownedCairn?.color==oldTitle?.color,
                   "replay moved or cloned a previous title")
        ok("tin refusal pays the pound without granting new parking or title (prior title: \(titleAlreadyOwned))")
    }

    func traffic()throws {
        // The reward tests create the ending through E. Start from its
        // compact persisted diary here to exercise the normal crowd refill.
        let g=fixture("city-traffic") {run in
            var diary=DemoDiary();diary.deal = .pitch;diary.routes=[.pitch];diary.tea=true;diary.ticket=1
            run.demoBook=diary
        }
        try reload(g)
        try expect(g.sheetScene.mode == .comfort,"Comfort receipt did not restore the sale scene")
        var sale:Traffic?
        for seed in CairnSheets.releases {
            let lane=g.carSample(seed.lane,seed.laneDistance(in:g.world))
            park(g,lane.p+right(lane.f)*113,nil)
            g.traffic=[];g.crowdClock=0
            step(g,Control(),4)
            if let found=g.traffic.first(where:{$0.cairnSaleID != nil}) {sale=found;break}
        }
        guard let sale,let id=sale.cairnSaleID,let bit=CairnSheets.saleBit(id) else {
            throw JobTestError.fail("no released Cairn appeared during real Comfort crowd refills")
        }
        try expect(sale.model == .cairn && g.sheetPresentation.removed & bit != 0 &&
                   g.traffic.filter{$0.cairnSaleID==id}.count==1,
                   "street Cairn was duplicated or left a second car under the sheet")
        let before=sale.p
        step(g,Control(),20)
        try expect(g.traffic.contains{$0.cairnSaleID==id && distance_squared($0.p,before)>0.04},
                   "released Cairn did not move under ordinary traffic")
        guard let i=g.traffic.firstIndex(where:{$0.cairnSaleID==id}) else {
            throw JobTestError.fail("the released Cairn left before the driver could be approached")
        }
        let stopped=g.traffic[i]
        g.traffic[i].speed=0
        park(g,stopped.p+right(dir(stopped.yaw))*1.77,nil,yaw:stopped.yaw)
        g.toggleVehicle()
        try expect(g.state.car?.id==id && g.traffic.allSatisfy{$0.cairnSaleID != id} &&
                   (g.state.cairnSaleClaims ?? 0) & bit != 0,
                   "taking the stopped ex-sales car did not claim its traffic record")
        try reload(g)
        try expect(g.state.car?.id==id && (g.state.cairnSaleClaims ?? 0) & bit != 0 &&
                   g.sheetPresentation.removed & bit != 0,
                   "claimed release was lost from the road book or returned under its sheet")
        let lane=g.carSample(sale.ref,sale.s)
        for deal in [DemoDeal.pitch,.marina,.sell] {
            let other=fixture("traffic-"+deal.rawValue) {run in
                var diary=DemoDiary();diary.deal=deal;diary.routes=[deal];diary.ticket=1
                run.demoBook=diary;run.cairnSaleClaims=bit
            }
            try reload(other)
            park(other,lane.p+right(lane.f)*113,nil)
            other.crowdClock=0
            step(other,Control(),4)
            let expected:CairnSheets.Mode=deal == .pitch ? .comfort:deal == .marina ? .reg:.imogen
            try expect(other.sheetScene.mode==expected &&
                       other.traffic.allSatisfy{deal == .pitch ? $0.cairnSaleID != id:$0.cairnSaleID==nil},
                       "the wrong ending or a previous claim released traffic")
        }
        ok("Comfort’s ex-sales car enters traffic once, moves and remembers claims across all three scenes")
    }
}
