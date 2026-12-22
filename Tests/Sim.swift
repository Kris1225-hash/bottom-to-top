import Foundation
import simd
@main struct SimTest {
    static func main() {
        let w=Network(),c=Catalog(w)
        let namespace=CommandLine.arguments.contains("--lot") ? "SimSale-\(ProcessInfo.processInfo.processIdentifier)":"SimSaves"
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/"+namespace,isDirectory:true)))
        let part=CommandLine.arguments.dropFirst().first ?? "full"
        if part=="--wick" {
            g.saves=SaveBank(URL(fileURLWithPath:"Build/Opening-\(ProcessInfo.processInfo.processIdentifier)",isDirectory:true))
            var failures=0
            let requested=CommandLine.arguments.dropFirst(2).filter{!$0.hasPrefix("--")}
            let variants=MorningTake.Choice.allCases.filter {requested.isEmpty || requested.contains($0.rawValue)}
            guard !variants.isEmpty else {print("Unknown morning take");exit(1)}
            for choice in variants {
                g.fresh();g.beginMorning();g.automatic=false
                var run=MorningTake(choice)
                run.reload = !CommandLine.arguments.contains("--no-load")
                while !run.finished && run.issue==nil {let control=run.input(g);g.step(1/60,control)}
                print(run.issue==nil ? "PASS":"FAIL",choice.rawValue,run.tick,run.saves,"boards",g.state.morning?.boardingAt ?? 0,
                      "hair",g.state.morning?.attention?.imprint ?? 1,
                      g.state.morning?.bus.phase as Any,g.state.morning?.towPassed as Any,run.issue ?? "")
                if run.issue != nil {failures+=1}
            }
            exit(failures==0 ? 0:1)
        }
        if part=="--lot" {
            let requested=CommandLine.arguments.dropFirst(2).filter{!$0.hasPrefix("--")}
            let versions=LotTake.Version.allCases.filter{requested.isEmpty || requested.contains($0.rawValue)}
            if versions.isEmpty {print("Unknown Lot 47 ending");exit(1)}
            for version in versions {
                let ride=LotTake(g,version)
                ride.reload = !CommandLine.arguments.contains("--no-load")
                g.automatic=false
                ride.onEvent={print(version.rawValue+"  "+$0)}
                while !ride.finished && ride.issue==nil {
                    let input=ride.tick(g)
                    g.step(1/60,input)
                }
                if let issue=ride.issue {print("FAIL • "+issue);exit(1)}
                do {
                    g.store()
                    let a=try g.saves.load()
                    guard a.run.lotBook==g.state.lotBook,a.checkpoint==nil else {
                        print("FAIL • final book");exit(1)
                    }
                } catch {print("FAIL • record • "+String(describing:error));exit(1)}
            }
            print("PASS • Lot 47, \(versions.count) takes")
            return
        }
        if part=="--half-board" {
            do {try HalfBoardTests.run(c,saves:g.saves)}
            catch {print(error);exit(1)}
            return
        }
        if part=="--lot-rivals" {
            do {try LotRivalsTests.main()} catch {print(error);exit(1)}
            return
        }
        if part=="--fish-quay" {exit(FishQuayTests.checks(g)==0 ? 0:1)}
        if part=="--box-ride" {
            var failed=false
            // The film driver keeps the first set unbroken, while normal
            // controls also exercise one mid-song save and restore.
            let variants=BoxRide.Version.allCases.map{($0,true)}+[(.arch,false)]
            for (version,reload) in variants {
                let trip=BoxRide(g,version)
                trip.reloadDuringSong=reload
                trip.onEvent={print($0);fflush(stdout)}
                while !trip.finished && trip.issue==nil && trip.frames<41000 {
                    let input=trip.tick(g)
                    if !trip.finished && trip.issue==nil {g.step(1/60,input)}
                }
                let ok=trip.finished && trip.issue==nil && trip.contacts==0 && trip.pay>=1280 && trip.saved==(reload ? 2:1) && trip.hits==11
                print(version.rawValue,trip.frames,"frames",trip.peak,"alerts",trip.saved,"resumes",trip.contacts,"contacts",ok ? "PASS":"FAIL",trip.issue ?? "")
                failed=failed || !ok
            }
            exit(failed ? 1:0)
        }
        if part=="--doo" {
            var total=0,failed=DooTests.run()
            DooFlightQA.checks{ok,label in
                total+=1
                if !ok {failed+=1;print("FAIL • "+label)}
            }
            print("Doo • \(total) flight checks • \(failed) failures")
            exit(failed==0 ? 0:1)
        }
        if part=="--paper-sellers" {
            do {try SellerLifeTests.run(c)} catch {print(error);exit(1)}
            return
        }
        if part=="--demo-drive" {
            do {try DemoDriveTests.run(c)} catch {print(error);exit(1)}
            return
        }
        if part=="--demo-wheel" {
            do {try DemoWheelTests.run(c)} catch {print(error);exit(1)}
            return
        }
        if part=="--visitor-pass" {
            do {try VisitorPassTests.run(c)} catch {print(error);exit(1)}
            return
        }
        if part=="--cab-jump" {
            do {try CabJumpTests.run(c)} catch {print(error);exit(1)}
            return
        }
        if part=="--marina" {
            do {try LongStayChecks.run(c)} catch {print(error);exit(1)}
            return
        }
        if part=="--cairn-sheets" {
            do {try CairnSheetChecks.run(c)} catch {print(error);exit(1)}
            return
        }
        if part=="--bank-parking" {
            do {try BankParkingTest.run(c)} catch {print(error);exit(1)}
            return
        }
        if part=="--day-tickets" {
            do {try DayOutChecks.run(c)} catch {print(error);exit(1)}
            return
        }
        if part=="--sentries" {
            do {try SentriesTests.run(c)} catch {print(error);exit(1)}
            return
        }
        if part=="--meridian" {
            let trace=CommandLine.arguments.contains("--trace")
            do {
                try MeridianParkingChecks.run(c)
                try RampCrawlChecks.run(c,trace:trace)
                try RampDriveChecks.run(c,writeTrace:trace)
                try RampDriveChecks.run(c,writeTrace:trace,wet:0.72)
            } catch {print(error);exit(1)}
            return
        }
        if part=="--keast-crossing" {KeastCrossingTests.run(c);return}
        if part=="--ope-ride" {
            for version in OpeRide.Version.allCases {
                do {
                    let ride=try OpeRide(g,version)
                    ride.onEvent={print($0);fflush(stdout)}
                    while !ride.finished && ride.issue==nil && ride.frames<56000 {
                        let input=ride.tick(g)
                        if !ride.finished && ride.issue==nil {g.step(1/60,input)}
                    }
                    print(version.rawValue,ride.frames,"frames",ride.finished ? "PASS":"FAIL",ride.issue ?? "")
                    if !ride.finished || ride.issue != nil {exit(1)}
                } catch {print(error);exit(1)}
            }
            return
        }
        if part=="--corner-life" {CornerLifeTests.run(c);return}
        if part=="--street-contact" {
            PavementContactTests.run(c)
            var failed=0
            try! StreetLifeTests.streetLifeTests(c) {ok,name in
                print((ok ? "ok   ":"FAIL ")+name)
                if !ok {failed+=1}
            }
            if failed>0 {exit(1)}
            return
        }
        if part=="--grid" || part=="--kit" {
            var failed=0
            let exporting=part=="--kit"
            for east in [false,true] {
                let course=c.course(east)
                print(course.title,course.length,"m •",course.start.p)
                for vehicle in (exporting ? [Vehicle.coupe] : Vehicle.allCases) {
                    let test=RoadTest.gridLap(g,east,vehicle,exporting ? 23:42)
                    while !test.finished && test.issue==nil && test.frames<28000 && g.mode == .street && g.state.trial != nil {
                        let input=test.tick(g)
                        if !test.finished && test.issue==nil {g.step(1/60,input)}
                    }
                    guard let result=g.gridResult,result.lap.valid,result.lap.complete,result.lap.east==east else {
                        let m=g.state.trial?.marks.count ?? 0
                        print("FAILED",vehicle,g.mode,test.diagnostic,g.state.pos,m,course.gates[min(15,m)].title,test.issue ?? "",g.gridResult?.lap.elapsed as Any,g.state.contacts)
                        failed+=1;continue
                    }
                    let lap=result.lap
                    print(vehicle,GridLap.clock(lap.elapsed),"•",lap.medal,"• contacts",g.state.contacts,"• deviation",test.maxDeviation)
                    if exporting {
                        let path=URL(fileURLWithPath:"Artwork/Times",isDirectory:true)
                        try! FileManager.default.createDirectory(at:path,withIntermediateDirectories:true)
                        let encoder=JSONEncoder()
                        encoder.outputFormatting=[.sortedKeys]
                        try! encoder.encode(lap).write(to:path.appendingPathComponent(east ? "KitEast.json":"KitWest.json"),options:.atomic)
                    }
                    fflush(stdout)
                }
            }
            if failed>0 {exit(1)}
            return
        }
        if part=="--junctions" {TrafficTest.fixtures(c);return}
        if part=="--seed",let seed=Int(CommandLine.arguments.last ?? "") {TrafficTest.trip(c,seed);return}
        let session=part=="--bells" || part=="--wheel"
        // Match Session.start, including the first idle tick and its
        // spawning of road traffic before the player can give input.
        if part=="keepers" {g.fresh();g.step(1/60,Control())}
        let test=session ? RoadTest.fieldSession(g,bellsFirst:part=="--bells"):RoadTest(g,part:part)
        test.onEvent={print($0);fflush(stdout)}
        g.event={test.note($0)}
        g.automatic=false
        let start=Date()
        while !test.finished && test.issue==nil && test.frames<240000 {
            let contacts=g.state.contacts,point=g.state.pos,before=g.state.speed
            let input=test.tick(g)
            if !test.finished && test.issue==nil {g.step(1/60,input)}
            if g.state.contacts>contacts {
                let road=w.nearest(g.state.pos,extended:true)
                print("Contact at \(point), \(before) m/s • now \(g.state.pos) • \(road) • \(test.diagnostic)")
            }
        }
        print("end • \(test.frames) simulation frames, max path deviation \(test.maxDeviation), \(g.state.miles) miles, deliveries \(g.state.done), escapes \(g.state.escapes), contacts \(g.state.contacts), runtime \(-start.timeIntervalSinceNow)s")
        if part=="keepers" && !test.keepersArrived(g) {exit(1)}
        if part=="live" && (!test.reloaded || !g.state.reached || g.state.story?.ending != .collect) {exit(1)}
        if part=="lift" && (!test.reloaded || g.state.lifts?.home != [0] || g.state.ride != nil) {exit(1)}
        if session && (!g.state.done.contains(10) || !test.reloaded || g.state.cut?.field != true) {exit(1)}
        if test.issue != nil || !test.finished || (part=="full" && (!test.reloaded || !g.state.reached || g.state.done.count<3 || g.state.escapes<1)){exit(1)}
    }
}
