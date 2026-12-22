import Foundation
import simd

/// Campaign excerpt followed by an uninterrupted first set. Cutaways
/// switch the viewpoint, never the simulation clock or audio transport.
extension QA {
    func boxReel()throws {
        s.start();g.automatic=false;g.routeEnabled=true
        s.ui.showHUD=true;s.ui.sony=false;s.ui.padActive=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        let proof=opt.has("--contact-sheet"),extra=opt.has("--second-set")
        let trip=BoxRide(g,.arch)
        trip.reloadDuringSong=false
        trip.consoleKey={ [unowned self] key in self.s.press(key) }
        let writer=proof ? nil:try ReelWriter(self,"Just the Wan")
        let dt:Float=1/60
        var driver=false,previous="",shots=0,video=0
        var first=0,last=0,cueSet=Set<String>(),worst=0.0
        var bars=[Double](),firstBeat=0.0
        s.camera.cam=0;s.camera.recenter(g)
        log("Just the Wan • Box office • "+r.device.name+" • "+s.ui.preset.name)
        log("60 Hz game • original speed • road excerpts and uninterrupted music • live and clean views")
        func record(_ name:String,_ view:Viewpoint?=nil)throws {
            let cut=previous != name
            if cut {
                shots+=1
                log(String(format:"%6.2fs   ",Double(video)/60)+name+"  |  tick \(trip.frames)")
            }
            previous=name;cueSet.insert(name)
            let old=s.view
            defer {s.view=old}
            if let view {s.view=view}
            if let writer {try writer.push(self,cut,clean:view != nil)}
            else if cut {
                let page=s.ui.page,guide=s.ui.photoGuide
                defer {s.ui.page=page;s.ui.photoGuide=guide}
                if view != nil {s.ui.page = .photo;s.ui.photoGuide=false}
                try snap(String(format:"take-%02d",shots))
            }
            video+=1
        }
        func show(_ b:BoxRun)throws {
            let beat=Float(b.panel.beat)
            let bar=beat/4
            let shot=Int(max(0,bar))
            func player(_ role:PlayerRole,_ pan:Float,_ zoom:Float=1)throws {
                let base=role.stand,drum=role == .drums
                let at=V3(0,drum ? 0.862:1.267,drum ? 0.29:0.153)
                let eye=drum ? V3(1.385+pan*0.328,1.68,1.87):V3(-0.68+pan*0.469,1.45+pan*0.04,1.683)
                try record(role.name,Viewpoint(eye:base.at(eye),target:base.at(at),fov:0.946*zoom))
            }
            if !b.panel.countDown && !b.panel.end {
                if bars.isEmpty {firstBeat=b.panel.beat}
                bars.append(b.panel.beat)
            }
            switch shot {
            case 1,2:
                try player(.drums,sin(bar*0.78),0.994)
            case 5,6:
                try player(.bass,sin(bar*0.72))
            case 9,10:
                try player(.horn,cos(bar*0.81))
            case 13,14:
                try player(.rhythm,sin(bar*0.49))
            case 17:
                try record("At the board",Platers.frame(V3(1.62,1.914,2.18),V3(-0.16,1.39,4.096),0.843))
            case 18:
                try record("Faders",Platers.frame(V3(0.14,1.728,4.4),V3(0,1.039,3.515),0.846))
            case 25,26:
                try record("The raffle",Platers.frame(V3(-3.82+0.32*(bar-25),2.36,-3.12),V3(1.78,1.419,4.09),1.111))
            case 27,28:
                try player(.fiddle,cos(bar*0.91))
            case 29,30:
                try record("The whole floor",Platers.frame(V3(1.83-0.777*(bar-29),4.17,7.203),V3(0,1.523,-2.463),1.17))
            case 31:
                try record("Last line",Platers.frame(V3(0,2.217,1.19),V3(0,2.187,-5.3),1.034))
            case 78,79,82,83:
                try record("Across the boards",Platers.frame(V3(-5.32,2.397,-2.135),V3(1.119,2.34,-4.894),0.991))
            case 92,93,94,95:
                try record("Last dance",Platers.frame(V3(1.067,3.63,6.347),V3(-1.68+0.61*(bar-92),1.623,-1.944),1.21))
            default:try record(b.panel.countDown ? "Count in":b.panel.encore ? "Encore":"Sound desk")
            }
            if let position=writer?.synth.slipwayPosition,!b.panel.end,!position.paused {
                // The frame boundary is the start of this 800-sample block.
                let observed=position.beat-b.panel.beat-BeatSync.beatsPerSecond/60
                worst=max(worst,abs(observed)/BeatSync.beatsPerSecond)
            }
        }
        while !trip.finished && trip.issue==nil && trip.frames<41000 {
            try autoreleasepool {
                let input=trip.tick(g,dt)
                if !trip.finished && trip.issue==nil {g.step(dt,input)}
                if driver != g.state.driving {driver=g.state.driving;s.camera.recenter(g)}
                s.ui.seconds+=dt;s.view=s.camera.update(g,dt)
                let before=video
                defer {if video==before {writer?.cue=nil}}
                if g.mode == .brief(Platers.job) {try record("Senga needs a driver");return}
                if trip.frames<64 {
                    let t=Float(trip.frames)/60
                    try record("Platers’ Hall",Platers.frame(V3(9.75-t,2.536,18.87),V3(1.32,3.299,7.61),0.932))
                    return
                }
                guard let b=g.state.boxOffice else {return}
                let age=b.age
                switch b.stage {
                case .yard:
                    if age<3.94 {try record("On loan")}
                    else if age>6.47 && age<11.27 {try record("The Midge")}
                    else if age>24.05 && age<28.772 {try record("Gantry Street")}
                    else if age>93.8 {try record("The arch")}
                case .inside:
                    if age<3.63 {try record("Tram works")}
                    else if age>8.27 {try record("The red taxi")}
                case .cab:
                    if age<2.38 {
                        let car=Basis(TramWorks.xyz(0,0.105,0),b.angle)
                        try record("Tickets",Viewpoint(eye:car.at(V3(3.48-age*0.36,2.014,3.765)),target:car.at(V3(0,1.11,0)),fov:0.782))
                    } else if age<9.61 {try record("Turntable")}
                    else if age>14.12 {try record("Through the shutter")}
                case .run:
                    if age<3.22 {try record("Roll out")}
                    else if age>7.18 && age<13.72 {try record("Followed")}
                    else if age>59.63 && age<64.91 && g.state.law.level>0 {try record("Ring three times")}
                    else if age>132.139 {try record("Out of sight")}
                case .passenger:try record("Rear seat")
                case .pages:
                    if b.page==0 && age<3.4 {try record("Under the cushion")}
                    else if b.page==3 && age>1.27 && age<4.83 {try record("Docket")}
                case .hall:
                    if Platers.local(g.state.pos).x > -4.461 {try record("Back to Platers’")}
                case .desk:try record("The console")
                case .check:
                    if age<4.75 {try record("Check")}
                case .song:
                    if !b.panel.encore || extra {
                        if !b.panel.encore {
                            if first==0 {first=trip.frames}
                            guard last==0 || last+1==trip.frames else {throw GameError.message("Gap in song")}
                            last=trip.frames
                        }
                        try show(b)
                    }
                case .breaktime:
                    if age<3.17 && (!b.panel.encore || extra) {try record("One more",Platers.frame(V3(-3.683,2.671,-3.061),V3(1.81,1.318,4.544),1.025))}
                    else if extra && !b.panel.encore {try record("More")}
                case .decision,.answer,.window:break
                }
            }
        }
        if let issue=trip.issue {throw GameError.message(issue)}
        guard trip.finished,trip.hits==11,trip.saved==1,trip.contacts==0,trip.patrol,trip.seen,
              last-first>=4018,last-first<4080,firstBeat<0.055,bars.count>3895,
              cueSet.contains("Followed"),cueSet.contains("Faders"),cueSet.contains("Last line") else {
            throw GameError.message("Incomplete cut • \(trip.frames) inputs • \(first)...\(last) • \(firstBeat) • \(bars.count) played")
        }
        try writer?.close()
        log("PASS • \(trip.frames) ticks • road book restored • 0 hits on road • 11/11 music cues • \(last-first+1) first-set ticks, uncut")
        log("Film • \(shots) shots • \(video) ticks • \(writer?.count ?? 0) saved frames")
        if writer != nil {log(String(format:"Max transport offset at rendered boundary %.3f ms",worst*1000))}
        try saveLog("just-the-wan.txt")
    }
}
