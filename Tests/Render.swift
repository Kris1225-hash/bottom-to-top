import Foundation
import Metal
import simd
@main struct RenderTest {
    static func main() {
        do {try run()} catch {print(error);exit(1)}
    }
    static func run()throws{
        if CommandLine.arguments.contains("--half-board") {try HalfBoardArtTests.run(Catalog(Network()));return}
        if CommandLine.arguments.contains("--parade-coach") {try ParadeCoachTests.run();try HedleyBoardingTests.run();return}
        if CommandLine.arguments.contains("--two-pips") {
            let art=try ArtLibrary.bundled.get()
            let errorsInPrint=DoublePrint.check(PilotLines.scenes)
            if !errorsInPrint.isEmpty {throw GameError.message(errorsInPrint.joined(separator:" / "))}
            try Assemblies.pipCarChecks(art)
            try Assemblies.pipRainChecks(art)
            try Assemblies.pipLadderChecks(art)
            let yard=Catalog(Network())
            try Assemblies.pipTripodChecks(art,height:yard.contactY)
            try Assemblies.pipCombChecks(art,catalog:yard)
            try PipBusTests.run()
            try Assemblies.pipRearChecks(art,catalog:yard)
            try Assemblies.wickPostChecks(yard)
            var errors=[String]()
            try pipTitleTests {if !$0 {errors.append($1)}}
            try pipPassingTests(yard) {if !$0 {errors.append($1)}}
            try pipMarchTests(yard) {if !$0 {errors.append($1)}}
            try pipTowTests(Catalog(Network())) {if !$0 {errors.append($1)}}
            guard errors.isEmpty else {throw GameError.message(errors.joined(separator:" / "))}
            return
        }
        if CommandLine.arguments.contains("--pilot-sound") {
            let issues=PilotChecks.all()
            if !issues.isEmpty {throw GameError.message(issues.joined(separator:" • "))}
            print("PASS • first radio and two pips • 44.1, 48 and 96 kHz")
            return
        }
        if CommandLine.arguments.contains("--price") {
            let issues=PriceChecks.all()
            if !issues.isEmpty {throw GameError.message(issues.joined(separator:" • "))}
            print("PASS • Lot 47 • Tide Price and mobile • 44.1, 48 and 96 kHz")
            return
        }
        if CommandLine.arguments.contains("--skipper") {
            guard RingPoseTests.run()==0 else {throw GameError.message("Bidding ring poses")}
            try DownClockTests.run()
            try LingTests.play()
            try LingTests.art(ArtLibrary.bundled.get())
            try GentlySeatTests.run()
            try SkipperTests.run()
            try SkipperCabTests.run(ArtLibrary.bundled.get())
            try LotGullTests.flight()
            try LotGullTests.art(ArtLibrary.bundled.get())
            return
        }
        if CommandLine.arguments.contains("--fish-quay") {try FishQuayArtTests.run();return}
        if CommandLine.arguments.contains("--folds") {
            guard MugTests.run()==0 else {throw GameError.message("Mug motion")}
            let issues=FolioChecks.all()
            if !issues.isEmpty {throw GameError.message(issues.joined(separator:" • "))}
            for line in FolioChecks.speed() {print(line)}
            print("PASS • mugs, flips, ink and wet newsprint")
            return
        }
        if CommandLine.arguments.contains("--biscuits") {
            var ok=true
            BiscuitArtTests.run(Catalog(Network())) {result,reason in
                print(result ? "ok":"FAIL",reason)
                ok=ok && result
            }
            guard ok else {throw GameError.message("Biscuit model regression")}
            return
        }
        if CommandLine.arguments.contains("--paper-sellers") {try SellerArtTests.run();return}
        if CommandLine.arguments.contains("--knockdown") {try Assemblies.knockdownMeshes();return}
        if CommandLine.arguments.contains("--harbour-stop") {try Assemblies.harbourStopArt();return}
        if CommandLine.arguments.contains("--mk-returns") {try MKReturnsArtTests.run(Catalog(Network()));return}
        if CommandLine.arguments.contains("--boulevards") {try Assemblies.miltonBoulevards();return}
        if CommandLine.arguments.contains("--rag-market") {try Assemblies.ragMarket();return}
        if CommandLine.arguments.contains("--mooring-garden") {try Assemblies.mooringGarden();return}
        if CommandLine.arguments.contains("--meridian-way-in") {
            try Assemblies.meridianSigns()
            try Assemblies.miltonParkingDirections()
            return
        }
        if CommandLine.arguments.contains("--vehicle-cpu") || CommandLine.arguments.contains("--cairn-art") {
            let c=Catalog(Network()),book=try ArtLibrary.bundled.get()
            try Assemblies.check()
        try Assemblies.floorTests()
        guard DanceTests.run()==0 else {throw GameError.message("Dance motion checks")}
            try Assemblies.cockpit(c)
            try Assemblies.hinges(c)
            if CommandLine.arguments.contains("--cairn-art") || book[Vehicle.cairn.asset,0] != nil {
                try Assemblies.cairnArt(c,book)
            }
            return
        }
        if CommandLine.arguments.contains("--visitor-pass") {
            try VisitorArtTests.run(Catalog(Network()))
            return
        }
        if CommandLine.arguments.contains("--cab-jump") {
            try CabJumpArtTests.run(Catalog(Network()))
            return
        }
        if CommandLine.arguments.contains("--marina") {
            try MarinaArtChecks.run(Catalog(Network()))
            return
        }
        if CommandLine.arguments.contains("--cairn-sheets") {
            try CairnSheetArtChecks.run(Catalog(Network()))
            return
        }
        if CommandLine.arguments.contains("--bus-door") {try Assemblies.busCamera(Catalog(Network()));return}
        if CommandLine.arguments.contains("--gulls") {try Assemblies.roosts(Catalog(Network()),try ArtLibrary.bundled.get());return}
        if CommandLine.arguments.contains("--bank-riders") {try BankPassengersCheck.run();return}
        if CommandLine.arguments.contains("--riders") {try Assemblies.transfer(Catalog(Network()));return}
        if CommandLine.arguments.contains("--works") {try Assemblies.worksTest(Catalog(Network()));return}
        if CommandLine.arguments.contains("--rail") {try Assemblies.railway(Catalog(Network()));return}
        if CommandLine.arguments.contains("--saloon") {try Assemblies.saloon();return}
        if CommandLine.arguments.contains("--signs") {
            try SignSight.audit(Catalog(Network()),verbose:true)
            return
        }
        if CommandLine.arguments.contains("--dance") {
            try Assemblies.floorTests()
            guard DanceTests.run()==0 else {throw GameError.message("Dance motion checks")}
            return
        }
        if CommandLine.arguments.contains("--alarms") {
            try PlipTests.test()
            try Assemblies.pitchEar(Catalog(Network()))
            return
        }
        if CommandLine.arguments.contains("--audio") {
            try Assemblies.radio()
            let c=Catalog(Network())
            try Assemblies.cairnSound();try Assemblies.cairnMix(c)
            try Assemblies.clyde()
            try Assemblies.slipway(c)
            try Assemblies.stage()
            try Assemblies.floorTests()
            guard DanceTests.run()==0 else {throw GameError.message("Dance motion checks")}
            try WheelhouseChecks.run(c)
            try Assemblies.boxSeat(c)
            try Assemblies.turntable()
            try Assemblies.quay()
            try Assemblies.encore()
            try Assemblies.beatSync()
            try Assemblies.acoustics(c)
            try Assemblies.kite()
            try Assemblies.scanner();try Assemblies.backChannel();try Assemblies.gulls();try Assemblies.mills();try Assemblies.pier()
            return
        }
        let samples=PresentationSamples([1:3.00,2:3.01,3:0,4:3.03,6:3.02,7:3.05],1..<8)
        precondition(samples.missing==1 && samples.dropped==1 && samples.skips==1)
        precondition(samples.intervals.count==3 && abs(samples.cadence-60)<0.00001)
        let noFrames=PresentationSamples([:],5..<7)
        precondition(noFrames.cadence==0 && noFrames.intervals.isEmpty && noFrames.missing==2)
        print("PASS • presentation gaps, zero stamps, out-of-order and unavailable samples")
        try Assemblies.check()
        try BankPassengersCheck.run()
        try Assemblies.kiteChecks(try ArtLibrary.bundled.get())
        try Assemblies.saloon()
        for p in [V3(4167.3174,59.902092,17349.502),V3(-15431,5.93,35750),V3(1411.54,9.51,36313.90),V3(16,-48,0)] {
            let local=Batch.anchor(p)
            precondition(abs(p-local).max()<=16 && (p-local)+local==p)
        }
        print("PASS • local ray origins and translations at large positive and negative coordinates")
        let start=ProcessInfo.processInfo.systemUptime
        let w=Network(),c=Catalog(w)
        try SignSight.audit(c,verbose:false)
        try Assemblies.carrier(c)
        try Assemblies.cockpit(c)
        try Assemblies.busCamera(c)
        try Assemblies.railway(c)
        try Assemblies.worksTest(c)
        try Assemblies.transfer(c)
        try Assemblies.hinges(c)
        try Assemblies.deer(c)
        try Assemblies.roosts(c,try ArtLibrary.bundled.get())
        try Assemblies.woodGround(c)
        try Assemblies.kitchens(c)
        try Assemblies.household(c)
        try Assemblies.bicycle(c)
        try Assemblies.retail(c)
        try Assemblies.avenues(c)
        try Assemblies.streets(c)
        try Assemblies.coast(c)
        try Assemblies.fishing(c)
        try Assemblies.airfreight(c)
        try Assemblies.monuments(c)
        try Assemblies.meridianSigns()
        try Assemblies.acoustics(c)
        try Assemblies.industrial(c)
        try Assemblies.cornwall(c)
        try Assemblies.radio()
        try Assemblies.cairnSound();try Assemblies.cairnMix(c)
        try Assemblies.clyde()
        try Assemblies.slipway(c)
        try Assemblies.quay()
        try Assemblies.kite()
        try Assemblies.scanner();try Assemblies.backChannel();try Assemblies.gulls();try Assemblies.mills();try Assemblies.pier()
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/TestSaves")))
        let r=try Renderer(c)
        print("GPU",r.device.name,"ray",r.ray != nil,"warning",r.warning,"startup",ProcessInfo.processInfo.systemUptime-start)
        let t=try bgraTexture(r.device,1280,720)
        let camera=Camera()
        let q=Quality.all[0]
        g.step(1/60,Control())
        func snap(_ name:String,_ v:Viewpoint,_ quality:Quality,_ test:Float=0)throws {
            let now=ProcessInfo.processInfo.systemUptime
            let cb=r.queue.makeCommandBuffer()!
            try r.draw(g,v,quality,t,cb,sync:true,test:test)
            let encode=ProcessInfo.processInfo.systemUptime-now
            try finish(cb)
            print(name,r.stats,"cpu",encode*1000,"gpu",(cb.gpuEndTime-cb.gpuStartTime)*1000)
            try writePNG(pixels(t),t.width,t.height,URL(fileURLWithPath:"Build/"+name+".png"))
        }
        let v=camera.update(g,1/60)
        try snap("foot",v,q)
        try snap("lizard",Viewpoint(eye:V3(-29,24,-42),target:V3(-2,15,10),fov:0.85),q)
        g.enter(g.state.parked.removeFirst())
        camera.recenter(g)
        let rear=camera.update(g,1/60)
        try snap("car",rear,q)
        if r.ray != nil {
            try snap("shadowOff",rear,Quality.all[3],1)
            try snap("ray",rear,Quality.all[3])
        }
        for (key,a) in [("h6s",Float(-45)),("don",-87),("pass",-110),("head",-58)] {
            let sample=w.sample(w.main,w.place(key,a).s)
            g.state.pos=sample.p;g.state.yaw=yawOf(sample.f);g.resetScene();g.step(1/60,Control())
            camera.recenter(g);try snap(key,camera.update(g,1/60),q)
        }
    }
}
