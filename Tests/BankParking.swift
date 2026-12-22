import Foundation
import simd

enum BankParkingTest {
    static func run(_ c:Catalog) throws {
        let yard=try require(c.shillingYard,"Missing Penny Bank yard")
        let dt:Float=1/60
        let scratch=URL(fileURLWithPath:"Build/BankParking-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:scratch)}
        var errors=0
        func check(_ value:Bool,_ label:String) {
            print((value ? "PASS":"FAIL"),label)
            if !value {errors+=1}
        }
        func game(_ label:String) -> Game {
            let g=Game(c,SaveBank(scratch.appendingPathComponent(label,isDirectory:true)))
            g.automatic=false
            return g
        }
        func bytes(_ cars:[Parked]) throws -> Data {
            let e=JSONEncoder(); e.outputFormatting = .sortedKeys
            return try e.encode(cars)
        }
        func blocker(_ id:Int,_ p:V2,_ model:Vehicle = .classic) -> Parked {
            Parked(id:id,p:p,yaw:yard.carYaw,model:model,color:0x591731,hp:43,rim:2,
                   wear:PanelWear(frontL:38,frontR:24,backL:9,backR:11,left:7,right:3))
        }
        func run(_ g:Game,_ ride:OpeRide,until stop:()->Bool) {
            while ride.frames<56000 && !stop() && !ride.finished && ride.issue==nil {
                g.step(dt,ride.tick(g,dt))
            }
            if let problem=ride.issue {print(problem)}
        }

        let base=game("baseline")
        let front=try OpeRide(base,.frontVan)
        run(base,front,until:{base.state.penny?.stage == .keys})
        check(base.state.penny?.stage == .keys && base.state.validChange,"normal cabinet and ledger reach the keys")
        base.store()
        let atKeys=try base.saves.load()
        run(base,front,until:{false})
        check(front.finished && base.state.pennyBook?.paid==1 && base.state.escapes==1 &&
              base.state.contacts==0,"front replay delivers through the ordinary yard")
        check(!base.state.parked.contains(where:{$0.id==PennyBank.van || $0.id==PennyBank.car}),
              "delivery removes the two temporary cars")
        base.action()
        base.store()
        let completed=try base.saves.load()
        check(completed.run.pennyBook?.paid==1 && completed.run.job==nil &&
              !completed.run.parked.contains(where:{$0.id==PennyBank.van || $0.id==PennyBank.car}),
              "completed save is clear of both temporary ids")
        let side=game("baseline-side"), kestrel=try OpeRide(side,.sideKestrel)
        run(side,kestrel,until:{false})
        check(kestrel.finished && side.state.pennyBook?.paid==2 && side.state.escapes==1 &&
              side.state.contacts==0,"side replay delivers through the ordinary yard")

        let vBlock=blocker(0,yard.van), kBlock=blocker(9302,yard.kestrel)
        let road=c.world.roads.first{$0.a=="carland" && $0.code=="B3274"}!
        let setups:[(String,[Parked],Int)] = [
            ("vacant",[],0),("van blocked",[vBlock],0),
            ("kestrel blocked",[kBlock],0),("both blocked",[vBlock,kBlock],0),
            ("replay from money",[vBlock],1),("replay from win",[kBlock],2),("complete drill",[vBlock],3)
        ]
        for (i,fixture) in setups.enumerated() {
            let (name,blocked,paid)=fixture
            let g=game("block-\(i)")
            var saved=atKeys
            saved.run.job?.change?.prior.paid=paid
            let relocated = Set(blocked.map(\.id))
            saved.run.parked.removeAll { relocated.contains($0.id) }
            saved.checkpoint?.parked.removeAll { relocated.contains($0.id) }
            saved.run.parked += blocked
            saved.checkpoint?.parked += blocked
            g.restore(saved)
            let before=try bytes(g.state.parked)
            guard let (v,k)=g.bankParking() else {check(false,"allocates "+name);continue}
            g.state.pos=PennyBank.strongroom;g.action()
            check(g.state.penny?.stage == .escape && !g.change.shut(2) && g.state.validChange &&
                  g.state.parked.count==saved.run.parked.count+2,"key opens rear door and allocates "+name)
            let unchanged=try bytes(g.state.parked.filter{$0.id != v.car.id && $0.id != k.car.id})
            check(before==unchanged,"preserves parked positions, paint, rims, condition and wear "+name)
            if blocked.isEmpty {
                check(v.car.p==yard.van && k.car.p==yard.kestrel &&
                      v.car.yaw==yard.carYaw && k.car.yaw==yard.carYaw,"leaves stock placement exact")
            }

            // The walk from the arcade is already covered by OpeRide. Begin
            // at the end of that path and use the usual walk, F, and drive.
            g.state.pos=yard.footEntry
            g.step(dt,Control())
            check(g.state.penny?.stage == .yard,"reach loading yard "+name)
            g.store()
            let after=try g.saves.load()
            check(after.run.validChange && g.objective(PennyBank.first).p==v.car.p &&
                  g.objective(PennyBank.second).p==k.car.p,"yard goals follow actual cars "+name)
            for pick in [v,k] {
                let money=pick.car.id==PennyBank.van
                g.restore(after)
                if paid==(money ? 1:2) {
                    g.state.pos=pick.driverDoor;g.toggleVehicle()
                    check(!g.state.driving && g.state.penny?.stage == .yard,
                          name+" keeps the already completed route unavailable")
                    continue
                }
                var trail=Trail("B3274 departure",5.5)
                for point in pick.exit where trail.path.last.map({ distance($0,point)>0.58 }) ?? true {
                    trail.append(point)
                }
                let hit=c.world.nearest(trail.path.last!)
                for s in stride(from:Float(hit.along)-0.7,through:0,by:-0.7) {
                    let at=road.sample(s)
                    trail.append(at.p+right(at.f)*road.style.lane)
                }
                trail.plan()
                let driver=RoadTest(g,part:"intro")
                let around: [DriveAction] = pick.car.p==yard.kestrel && v.car.p==yard.van
                    ? [.walk(V2(373.4,1563),0.3)] : []
                driver.actions = around+[.walk(pick.driverDoor,0.26),.car,.drive(trail)]
                for _ in 0..<2400 where !driver.finished && driver.issue==nil && g.mode == .street {
                    g.step(dt,driver.tick(g,dt))
                }
                let departure=c.world.nearest(g.state.pos)
                let ok=driver.finished && driver.issue==nil && g.state.driving && g.state.car?.id==pick.car.id &&
                   g.state.contacts==0 && departure.edge < 0.1 &&
                   distance(g.state.pos,road.sample(3).p)<8
                check(ok,name+" walks to, boards and drives "+pick.car.model.name+" out to the B3274")
                if !ok {print(driver.issue ?? "exit off path",driver.diagnostic,g.mode,g.state.pos,g.state.contacts)}
            }
        }

        // Deliberately block the apron, as if several vans had been left
        // in the gate. The player's vehicles must never be moved by allocation.
        let jam=(0..<4).map { i -> Parked in
            var car=blocker(9350+i,yard.frame.point(V2(5.65,5.0+Float(i)*2.86)),.van)
            car.yaw=yard.frame.yaw-pi*0.5
            return car
        }
        let later=game("unavailable")
        later.state.parked+=jam
        later.state.pos=PennyBank.meet
        later.action();later.action()
        check(later.mode == .street && later.state.job==nil && later.notice.contains("Clear the loading yard"),
              "a completely blocked apron fails preflight before acceptance")
        var legacy=atKeys
        legacy.run.parked+=jam
        legacy.checkpoint?.parked+=jam
        later.restore(legacy)
        later.state.pos=PennyBank.strongroom
        later.action()
        if case .failed=later.mode {
            check(later.state.penny?.stage == .keys && !later.change.unlocked &&
                  later.state.parked.count==legacy.run.parked.count,"old blocked save has an explicit failure and intact vehicles")
            later.abandon()
            check(later.mode == .street && later.state.job==nil && later.state.parked.count==legacy.run.parked.count,
                  "old blocked save can return to free play and clear the yard")
        } else {check(false,"old blocked save exits keys without half-allocating the cars")}
        later.restore(legacy)
        later.state.pos=PennyBank.strongroom
        later.action();later.retry()
        check(later.mode == .street && later.state.job==nil && later.notice.contains("Clear the loading yard"),
              "retry from a blocked old save returns to free play with instructions")
        let clearable=jam[0]
        later.state.pos=clearable.p-right(dir(clearable.yaw))*1.7
        later.toggleVehicle()
        check(later.state.car?.id==clearable.id && later.state.car?.hp==clearable.hp &&
              later.state.car?.wear==clearable.wear,"ordinary F can now move an intact blocking car")
        if errors>0 {throw GameError.message(String(errors)+" parking failures")}
    }
}
