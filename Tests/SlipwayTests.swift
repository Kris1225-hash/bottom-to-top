import Foundation
import simd

extension Assemblies {
    static func slipway(_ c:Catalog)throws {
        func check(_ condition:Bool,_ label:String)throws {
            if !condition {throw GameError.message("Slipway • "+label)}
        }

        let folder=URL(fileURLWithPath:"Build/SlipwayQA-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:folder)}
        let bank=SaveBank(folder)
        let g=Game(c,bank)
        let dial=SlipwayRadio.dial
        try check(dial==9 && PoliceBand.dial==8 && stations[dial]=="Slipway 98.5",
                  "dial follows the police receiver and has a cabin label")
        let oldRun=try JSONDecoder().decode(Run.self,from:JSONEncoder().encode(g.state))
        try check(oldRun.slipwayOpen==nil && oldRun.availableStations.last==PoliceBand.dial,
                  "an older road book leaves the station locked")
        g.state.station=PoliceBand.dial
        g.state.cycleRadioStation()
        try check(g.state.station==0,"locked dial wraps straight to off")
        g.state.station=dial
        try bank.save(g.state,nil)
        try check((try? bank.load())==nil,"locked station is rejected by road-book validation")
        g.state.slipwayOpen=true
        g.state.station=PoliceBand.dial
        g.state.cycleRadioStation()
        try check(g.state.station==dial,"normal radio input tunes the unlocked station")
        try bank.save(g.state,nil)
        let saved=try bank.load()
        try check(saved.run.slipwayOpen==true && saved.run.station==dial,"station and unlock round trip")
        g.state.cycleRadioStation()
        try check(g.state.station==0,"unlocked dial wraps to off after Slipway")
        g.restore(saved)

        var ui=Panels()
        ui.page = .play;ui.audio=true;ui.showHUD=false
        let rehearsal=Game(c,bank)
        rehearsal.state.station=dial
        rehearsal.startSlipwaySet()
        let lockedMix=Mix(rehearsal,ui)
        try check(lockedMix.station==0 && lockedMix.slipwaySet?.startBeat==0,
                  "story can run the live set before the radio unlock")
        let selected=Mix(g,ui)
        try check(selected.station==dial && selected.slipwaySet==nil,"station works with the HUD hidden")
        let radio=Synth(),off=Synth()
        var quiet=selected
        quiet.station=0
        radio.set(selected);off.set(quiet)
        var tunedEnergy:Float=0
        var stereoEnergy:Float=0
        for _ in 0..<9_600 {
            let pair=radio.sample(),unselected=off.sample()
            tunedEnergy+=length_squared(pair-unselected)
            stereoEnergy+=sq(pair.x-pair.y)
        }
        try check(radio.slipwayRadio.beat>0 && tunedEnergy>0.03 && stereoEnergy>0.001,
                  "car mixer advances and adds the stereo programme")
        let beforeConcert=radio.slipwayRadio.beat

        g.startSlipwaySet(at:32.17,channels:0)
        let active=Mix(g,ui)
        g.state.car=Parked(id:0,p:g.state.pos,yaw:g.state.yaw,model:.hatch,color:0x444444)
        let driving=Mix(g,ui)
        g.state.car=nil
        try check(driving.slipwaySet==nil && driving.station==dial,"getting into a car keeps its radio available")
        radio.set(active)
        guard let start=radio.slipwayPosition else {throw GameError.message("Slipway • live set never entered the mixer")}
        try check(start.beat==32.17 && radio.station==dial,"live seek starts at the exact beat and keeps the selected dial")
        var band:Float=0,stems:Float=0
        for _ in 0..<48_000 {
            _=radio.sample()
            if let level=radio.slipwayPosition?.stems {
                band+=sq(level.x)
                stems+=sq(level.y)+sq(level.z)+sq(level.w)
            }
        }
        try check(band>0.1 && stems==0 && radio.slipwayRadio.beat==beforeConcert,
                  "zero mask, kit \(band), muted \(stems), car beat \(radio.slipwayRadio.beat) from \(beforeConcert)")
        let liveBeat=radio.slipwayPosition?.beat
        g.slipwaySet?.channels=7
        radio.set(Mix(g,ui))
        try check(radio.slipwayPosition?.beat==liveBeat,"changing the desk mask does not seek")
        for _ in 0..<500 {_ = radio.sample()}

        ui.page = .pause
        radio.set(Mix(g,ui))
        let frozen=radio.slipwayPosition?.beat
        for _ in 0..<2_000 {_ = radio.sample()}
        try check(radio.slipwayPosition?.beat==frozen && radio.slipwayPosition?.stems==V4.zero,
                  "pause freezes the concert transport and clears the desk meters")
        ui.page = .play;ui.audio=false
        radio.set(Mix(g,ui))
        for _ in 0..<600 {_ = radio.sample()}
        try check(radio.slipwayPosition?.beat==frozen,"mute holds the concert transport")
        ui.audio=true
        radio.set(Mix(g,ui))
        for _ in 0..<2_000 {_ = radio.sample()}
        try check((radio.slipwayPosition?.beat ?? 0)>(frozen ?? 0),"unpause resumes the same transport")

        g.slipwaySet?.paused=true
        g.seekSlipwaySet(to:-0.25)
        radio.set(Mix(g,ui))
        let wrapped=Double(Clyde.bars*4)-0.25
        try check(radio.slipwayPosition?.beat==wrapped && radio.slipwayPosition?.ticket != start.ticket,
                  "a paused seek wraps safely and invalidates the previous playback")
        for _ in 0..<600 {_ = radio.sample()}
        try check(radio.slipwayPosition?.beat==wrapped,"seek preserves the paused state")
        g.stopSlipwaySet()
        radio.set(Mix(g,ui))
        try check(radio.slipwayPosition==nil && radio.station==dial && radio.slipwayRadio.beat==beforeConcert,
                  "stopping the show keeps the independent car radio memory")
        for _ in 0..<200 {_ = radio.sample()}
        try check(radio.slipwayRadio.beat>beforeConcert,"the car radio resumes after the show")
        var isolated=Mix()
        isolated.slipwaySet=SlipwaySet(ticket:1,startBeat:32,channels:7,paused:false)
        let console=Synth()
        console.set(isolated)
        var sung:Float=0
        for _ in 0..<20_000 {sung+=length_squared(console.sample())}
        isolated.slipwaySet?.paused=true
        console.set(isolated)
        for _ in 0..<256 {_=console.sample()}
        try check(sung>0.01 && console.sample()==V2.zero,"pause releases to exact silence without a second source")
        g.startSlipwaySet()
        g.restore(saved)
        try check(g.slipwaySet==nil && g.state.station==dial,"restoring a road book clears only the unsaved live set")
        print("PASS • Slipway • dial and legacy saves, HUD-hidden radio, separate live set, mask, pause, seek and resume")
    }
}
