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
        var listener=Panels();listener.page = .play
        try check(Mix(g,listener).station != dial,"unlock flag alone cannot bypass the ticket window")
        g.state.done.append(Platers.job)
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
        var slot=SlipwayStory(loud:true),m=selected
        slot.playhead=32.625
        let origin=Double(slot.playhead)*BeatSync.beatsPerSecond
        m.deck=SlipwayDeck(slot,8,false)
        radio.set(m)
        try check(abs(radio.slipwayRadio.beat-origin)<1e-5,"tuning to a saved record position")
        for _ in 0..<12_000 {_=radio.sample()}
        try check(radio.slipwayRadio.beat>origin+0.1,"record moves under programme")
        let held=radio.slipwayRadio.beat
        slot.breakLinks=[.hello];slot.active = .hello
        m.deck=SlipwayDeck(slot,8,false);radio.set(m)
        for _ in 0..<4_800 {_=radio.sample()}
        try check(radio.slipwayRadio.beat==held && radio.radio==0,"spoken break stops record")
        slot.active=nil;slot.breakLinks=[];slot.restart=1;slot.playhead=0
        m.deck=SlipwayDeck(slot,8,false);radio.set(m)
        try check(radio.slipwayRadio.beat==0,"end of break restarts record even for a short break")
        for _ in 0..<4_800 {_=radio.sample()}
        m.deck=SlipwayDeck(slot,9,false);radio.set(m)
        try check(radio.slipwayRadio.beat==0,"load re-cues even within a beat")
        slot.active = .caller;slot.line=1
        m.deck=SlipwayDeck(slot,9,false);radio.set(m)
        for _ in 0..<24_000 {_=radio.sample()}
        try check(abs(radio.radio-0.18)<0.01,"caller ducks instead of stopping the deck")
        try hallMixer(c,bank,ui)
        print("PASS • Slipway • dial and legacy saves, HUD-hidden radio, separate live set, mask, pause, seek and resume")
    }

    private static func hallMixer(_ c:Catalog,_ bank:SaveBank,_ ui:Panels)throws {
        func check(_ okay:Bool,_ label:String)throws {
            if !okay {throw GameError.message("Hall mixer • "+label)}
        }
        let game=Game(c,bank)
        game.automatic=false
        game.state.pos=Platers.mix
        game.state.job=ActiveJob(id:Platers.job,time:contracts[Platers.job].seconds,carID:Platers.cabID)
        game.state.job?.boxOffice=BoxRun(prior:HallDiary())
        game.rollSong(false)
        var flags=[game.hallBits]
        var serial=game.hallSerial
        while game.state.boxOffice?.panel.countDown==true {
            game.advanceGig(1/60)
            if serial != game.hallSerial {serial=game.hallSerial;flags.append(game.hallBits)}
        }
        try check(flags==[1,1,1,2,8],"three soft ticks, one strong tick and one entrance (\(flags))")
        let on=Mix(game,ui)
        try check(on.slipwayEnd==128 && on.slipwaySet?.startBeat==0 && on.hall.playing && on.hall.events==8 && on.hall.audience>0.8,
                  "opening act owns the hall and the 128 cutoff")
        let first=game.slipwaySet!.ticket
        var link=HallAudioLink()
        link.update(game,audible:false)
        for _ in 0..<30 {game.advanceGig(1/60)}
        let restored=game.state.boxOffice!.panel.beat
        link.update(game,audible:true,at:(first,0))
        try check(game.slipwaySet?.ticket != first && game.slipwaySet?.startBeat==restored,
                  "unmute seeks to the exact CPU-scored beat on a fresh ticket")
        let unmutedTicket=game.slipwaySet?.ticket
        link.update(game,audible:true)
        try check(game.slipwaySet?.ticket==unmutedTicket,"holding unmute does not repeat the seek")
        link.update(game,audible:false)
        game.breakForEncore(game.state.boxOffice!.panel)
        try check(game.slipwaySet != nil && game.state.boxOffice?.stage == .breaktime,
                  "a scoring transition leaves the exact audio cutoff to the synth")
        link.update(game,audible:true)
        try check(game.slipwaySet==nil,"unmuting after a CPU ending cannot replay the old band")
        game.rollSong(true)
        while game.state.boxOffice?.panel.countDown==true {game.advanceGig(1/60)}
        let encore=Mix(game,ui)
        try check(encore.slipwayEnd==384 && encore.slipwaySet?.startBeat==288,
                  "encore starts on its downbeat with a separately bounded ending")

        let radio=Synth()
        var m=Mix()
        m.station=SlipwayRadio.dial
        radio.set(m)
        for _ in 0..<800 {_ = radio.sample()}
        let radioBefore=radio.slipwayRadio.beat
        for (ticket,target) in [(UInt64(1),128.0),(UInt64(2),384.0)] {
            let start=target-0.0187
            m.slipwaySet=SlipwaySet(ticket:ticket,startBeat:start,channels:7,paused:false)
            m.slipwayEnd=target
            radio.set(m)
            let step=Double(Float(1)/radio.sampleRate)*BeatSync.beatsPerSecond
            let expected=Int(ceil((target-start)/step))
            var rendered=0
            while radio.slipwayPosition?.beat != target && rendered<2048 {
                _ = radio.sample();rendered+=1
            }
            try check(rendered==expected && radio.slipwayPosition?.stems==V4.zero,
                      "cutoff \(target) lands on the exact terminal sample (\(rendered) vs \(expected))")
            let terminal=radio.slipwayPosition?.beat
            radio.set(m)
            for _ in 0..<800 {
                try check(radio.sample()==V2.zero,"sample after the live ending")
            }
            try check(radio.slipwayPosition?.beat==terminal && radio.slipwayRadio.beat==radioBefore,
                      "repeating a terminal packet cannot loop the stage or move the radio")
        }

        let deferred=Synth(), control=Synth()
        var ending=Mix()
        ending.slipwaySet=SlipwaySet(ticket:1,startBeat:127.92,channels:0,paused:false)
        ending.slipwayEnd=128
        ending.hall=Encore.Field(audience:1,stage:V2(1,0),energy:1,beat:128,playing:false,events:32,id:1)
        deferred.set(ending);control.set(ending)
        for _ in 0..<2_400 {_=deferred.sample();_=control.sample()}
        var response:Float=0
        for _ in 0..<36_000 {response=max(response,abs(deferred.sample()).max());_=control.sample()}
        try check(deferred.slipwayPosition?.beat==128 && response>0.01,
                  "a breaktime finale waits for the real audio cutoff and then reaches the hall")
        var silent=ending
        silent.hall=Encore.Field(id:1)
        deferred.set(silent);control.set(silent)
        for _ in 0..<72_000 {_=deferred.sample();_=control.sample()}
        deferred.set(ending)
        ending.hall.events=0
        control.set(ending)
        for _ in 0..<36_000 {
            try check(deferred.sample()==control.sample(),"a consumed finale does not replay on reopening the hall")
        }
        print("PASS • Hall mixer • single entrance, exact live cutoffs, radio isolation and deferred crowd")
    }
}
