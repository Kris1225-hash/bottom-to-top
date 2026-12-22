import Foundation
import Metal
import simd

// Offline capture of the actual back buffer and the game's 48 kHz stereo
// mixer. Only CLI recordings start an encoder. No screen or audio permissions.
final class ReelWriter {
    let encoder=Process()
    let pipe=Pipe()
    let synth=Synth()
    let directory:URL,video:URL,sound:URL,final:URL
    let audio:FileHandle
    let fps:Int
    var ticks=0,count=0
    var cue:Sound?
    let ffmpeg:URL
    init(_ qa:QA,_ name:String) throws {
        let opt=qa.opt,fm=FileManager.default
        let candidates=["/opt/homebrew/bin/ffmpeg","/usr/local/bin/ffmpeg","/usr/bin/ffmpeg"]
        ffmpeg=URL(fileURLWithPath:try require(candidates.first(where:{fm.isExecutableFile(atPath:$0)}),"Install ffmpeg with libx264 to export video"))
        directory=qa.out
        fps=opt.int("--fps",60)==30 ? 30:60
        video=directory.appendingPathComponent(name+"-video.mp4")
        sound=directory.appendingPathComponent(name+"-audio.f32")
        final=directory.appendingPathComponent(name+".mp4")
        try Data().write(to:sound)
        audio=try FileHandle(forWritingTo:sound)
        let q=qa.s.ui.preset
        let size="\(opt.int("--width",q.width))x\(opt.int("--height",q.height))"
        encoder.executableURL=ffmpeg
        encoder.arguments=["-y","-hide_banner","-loglevel","error","-f","rawvideo","-pix_fmt","bgra","-s",size,
            "-r",String(fps),"-i","pipe:0","-an","-vf","scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p",
            "-c:v","libx264","-crf",opt.read("--crf","18"),"-preset","veryfast","-threads","8","-g",String(fps*2),
            "-color_primaries","bt709","-color_trc","bt709","-colorspace","bt709",video.path]
        encoder.standardInput=pipe
        try encoder.run()
        qa.g.sound={ [weak self] event in self?.cue=event}
    }
    func push(_ qa:QA,_ newCut:Bool=false,clean:Bool=false)throws {
        if ticks%(60/fps)==0 {
            let page=qa.s.ui.page,guide=qa.s.ui.photoGuide
            defer {qa.s.ui.page=page;qa.s.ui.photoGuide=guide}
            if clean {qa.s.ui.page = .photo;qa.s.ui.photoGuide=false}
            _=try qa.frame(sync:newCut || count==0)
            let data=pixels(qa.s.composer.frame)
            try pipe.fileHandleForWriting.write(contentsOf:data)
            count+=1
        }
        qa.s.syncHallClock(nil)
        var mix=Mix(qa.g,qa.s.ui,qa.s.view)
        mix.cue=cue;cue=nil;synth.set(mix)
        var chunk=[V2](repeating:.zero,count:800)
        for j in chunk.indices {chunk[j]=synth.sample()}
        qa.s.syncHallClock(synth.slipwayPosition)
        try chunk.withUnsafeBytes{try audio.write(contentsOf:Data($0))}
        ticks+=1
    }
    func close()throws {
        try pipe.fileHandleForWriting.close()
        try audio.close()
        encoder.waitUntilExit()
        guard encoder.terminationStatus==0 else {throw GameError.message("Video export failed")}
        let mux=Process()
        let end=Double(count)/Double(fps)
        let af="volume=1.3,afade=t=in:d=0.22,afade=t=out:st=\(max(0,end-0.8)):d=0.8"
        mux.executableURL=ffmpeg
        mux.standardInput=FileHandle.nullDevice
        mux.arguments=["-nostdin","-y","-hide_banner","-loglevel","error","-i",video.path,"-f","f32le","-ar","48000","-ac","2","-i",sound.path,
                       "-map","0:v:0","-map","1:a:0","-c:v","copy","-c:a","aac","-af",af,"-b:a","192k","-movflags","+faststart",
                       "-metadata","title="+final.deletingPathExtension().lastPathComponent,final.path]
        try mux.run();mux.waitUntilExit()
        guard mux.terminationStatus==0 else {throw GameError.message("Mux failed")}
        try FileManager.default.removeItem(at:video)
        try FileManager.default.removeItem(at:sound)
    }
}

extension QA {
    func clip()throws {
        if opt.has("--lot") {try lotTicket();return}
        if opt.has("--six") {try sixReel();return}
        if opt.has("--box") {try boxReel();return}
        if opt.has("--doo") {try dooReel();return}
        if opt.has("--penny") {try changeReel();return}
        if opt.has("--double") {try recoveryReel();return}
        if opt.has("--home") {try homeReel();return}
        if opt.has("--first-fare") {try firstFare();return}
        let island=opt.has("--islands"),live=opt.has("--live") && !island
        s.ui.latest=nil;s.ui.hasSave=false;s.ui.quality=clamp(opt.int("--quality",r.ray==nil ? 1:3),0,3)
        let name=island ? "Ferry trips":live ? "Reverse charges":"Hard Shoulder FM"
        let writer=try ReelWriter(self,name)
        log("Hard Shoulder FM • native gameplay export • \(r.device.name) • \(s.ui.preset.name) • \(writer.fps) fps, 60 Hz game ticks • cuts at original speed")
        let initial=ProcessInfo.processInfo.systemUptime
        func time()->Double {Double(writer.ticks)/60}
        func mark(_ label:String,_ frame:Int) {
            log(String(format:"%6.2fs    ",time())+"\(label)   |   source tick \(frame)  |  \(g.world.area(g.state.pos))")
        }
        if !island {
            mark("Title",0)
            for _ in 0..<144 {
                try autoreleasepool {s.update(1/60);try writer.push(self)}
            }
        }
        let passes=island ? ["antrim","orkney"]:["mainland"]
        for region in passes {
            s.start();g.automatic=false;s.camera.cam=0
            let tester:RoadTest
            if island {
                let plan=try require(g.world.districts.first{$0.id==region},"missing baked district")
                tester=RoadTest.fromDock(g,plan)
            } else {tester=RoadTest(g,part:live ? "live":"full")}
            // The same T action as the player uses, preserving the radio on reload.
            s.press("t")
            var driving=false,remaining=0,age=0,shot="",cut=false
            var shown=Set<String>(),read=Set<String>()
            func record(_ section:String,_ seconds:Float,_ camera:Int=0) {
                if remaining>0 || !shown.insert(section).inserted {return}
                shot=section;age=0;remaining=Int((seconds*60).rounded())
                s.camera.cam=camera
                mark(section,tester.frames);cut=true
            }
            while !tester.finished && tester.issue==nil && tester.frames<260000 {
                try autoreleasepool {
                    let input=tester.tick(g)
                    if !tester.finished && tester.issue==nil {g.step(1/60,input)}
                    let state=g.state
                    if state.driving != driving {driving=state.driving;s.camera.recenter(g)}
                    let z=state.pos.y
                    if island {
                        if let trip=g.passage,!trip.returning {
                            if trip.elapsed>0.17 && trip.elapsed<1 {record("Loading lane",3.57)}
                            if trip.progress>0.11 && trip.progress<0.38 {record("Outbound",2.5)}
                            if trip.progress>0.62 {record("Deck",2.35)}
                        }
                        if let d=g.world.district(state.pos) {
                            let local=z-d.origin.y
                            if local<85 && state.speed>3 {record(d.localName,3.4)}
                            if d.id=="antrim" && local>745 && local<967 {record("Carrickfergus",4.4,1)}
                            if d.id=="orkney" && local>1410 && local<1770 {record("The barriers",5.0)}
                            if local>2680 && local<2890 {record("Harbour road",2.9)}
                        }
                    } else {
                        if tester.frames==1 {record(live ? "Call Mags and take the tape":"Take the tape & get a car",live ? 15.25:9.25)}
                        if live && g.mode == .brief(7) {record("Wick • choose the line",2.6)}
                        if state.job?.id==0 && distance(state.pos,g.catalog.site("westTape").p)<40 && tester.frames>870 {record("Kynance",5.95)}
                        if state.job?.id==1 && state.driving {record("Ledger pursuit",9.85)}
                        if state.escapes>0 && state.job?.id==1 {record("Get clear",2.75,1)}
                        if z>8138 && z<8350 {record("Milton Keynes",8.25,1)}
                        if z>13265 && z<13550 {record("Steel Valley",3.75)}
                        if z>17500 && z<17900 {record("Rain in the Dales",3.3)}
                        if z>27365 && z<27700 {record("The pass",4.35,1)}
                        if z>31302 && z<31500 {record("Kessock Bridge",5.85)}
                        if state.job?.id==7 && z>35112 && z<35190 {record("North coast fuse",5.9)}
                        if z>36246 {record("Dunnet Head",14.5)}
                    }
                    s.camera.back=shot=="Ledger pursuit" && age>93 && age<293
                    s.view=s.camera.update(g,1/60)
                    s.ui.seconds+=1/60
                    if remaining>0 {
                        try writer.push(self,cut)
                        cut=false;remaining-=1;age+=1
                        // Leave the conversation open for a viewer to read it.
                        // Session.update keeps the road simulation paused here.
                        let line:String
                        switch g.mode {
                        case .brief(0):line="Nel"
                        case .brief(7) where live && g.airChoice != 0:line="Wick"
                        case .call:line="Mags"
                        case .summary(7,_):line="Dunnet"
                        default:line=""
                        }
                        if !line.isEmpty && read.insert(line).inserted {
                            mark(line,tester.frames)
                            for _ in 0..<(line=="Dunnet" ? 345:306) {
                                try autoreleasepool {s.update(1/60);try writer.push(self)}
                            }
                        }
                    } else {writer.cue=nil}
                }
            }
            if let problem=tester.issue {throw GameError.message(problem)}
            guard tester.finished && (island ? g.state.ferries.count>=2:g.state.reached && tester.reloaded && g.state.escapes>0)
                else {throw GameError.message("Recording input did not finish")}
            if live && g.state.story?.ending != .collect {throw GameError.message("The call-in did not air")}
            if !island {
                mark("Coast book signed",tester.frames)
                for _ in 0..<144 {
                    try autoreleasepool {s.update(1/60);try writer.push(self)}
                }
            }
        }
        try writer.close()
        log("Wrote \(writer.count) frames • \(writer.ticks*800) stereo frames • \(String(format:"%.2f",time())) s in \(String(format:"%.2f",ProcessInfo.processInfo.systemUptime-initial)) s")
        try saveLog(island ? "ferry-reel.txt":live ? "live-reel.txt":"gameplay-reel.txt")
    }
}

extension QA {
    // An ordinary new journey, through the workshop menu and two forecourts.
    // Only the camera and the decision about which frames to encode are staged.
    func firstFare()throws {
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.start();g.automatic=false;s.camera.cam=0
        let writer=try ReelWriter(self,"Two pips")
        let driver=RoadTest(g,part:"lift")
        let first=g.catalog.site("shop0"),last=g.catalog.site("shop1")
        let dt:Float=1/60
        var shot="",driving=false,visited=false
        log("Two pips • \(r.device.name) • \(s.ui.preset.name) • 60 Hz source • \(writer.fps) fps • cuts at original speed")
        func mark(_ name:String){
            log(String(format:"%6.2fs    ",Double(writer.ticks)/60)+"\(name)  |  tick \(driver.frames)  |  \(g.world.area(g.state.pos))")
        }
        func service()throws {
            mark("Tin Can • buy paint and wheels")
            let paid=g.state.cash
            s.press("e")
            guard g.mode == .shop else {throw GameError.message("Missed Tin Can • "+g.notice)}
            func hold(_ frames:Int,_ key:String="",_ turn:Float=0)throws {
                if !key.isEmpty {s.press(key)}
                for i in 0..<frames {
                    try autoreleasepool {
                        if turn != 0 {g.workshop.turn(turn/Float(frames),0)}
                        s.update(1/60)
                        try writer.push(self,i==0 && key.isEmpty)
                    }
                }
            }
            try hold(52)
            try hold(39,"down")
            // Reach Custard from either the factory or a palette swatch.
            for _ in 0..<g.workshop.chips.count where g.workshop.colour != 1 {
                try hold(25,"right")
            }
            try hold(68,"e",0.28)
            try hold(33,"down")
            try hold(43,"c")
            try hold(48,"right")
            try hold(49,"right")
            try hold(52,"e")
            try hold(91,"c",-0.55)
            s.press("escape")
            guard g.mode == .street,g.state.cash==paid-Workshop.paintPrice-Workshop.wheelPrice,
                  g.state.car?.color==paints[1],g.state.car?.rimID==2 else {
                throw GameError.message("Unconfirmed respray or wheels")
            }
        }
        s.press("t")
        while !driver.finished && driver.issue==nil && driver.frames<36000 {
            try autoreleasepool {
                let action=driver.actions[driver.index]
                if case .pips(false)=action,!visited {try service();visited=true}
                let input=driver.tick(g)
                if !driver.finished && driver.issue==nil {g.step(dt,input)}
                let run=g.state
                var next="",cam=0,stop:Site?
                switch action {
                case .pips(let home):
                    next=home ? "Exeter • two pips":"Tin Can • two pips"
                    stop=home ? last:first
                case .drive where driver.elapsedAction>0:
                    if !visited && distance(run.pos,first.p)<52 {next="Pull off the A3083"}
                    else if !visited && driver.frames<466 {next="The Lizard"}
                    else if run.ride != nil && !driver.reloaded {
                        if driver.elapsedAction<2.2 {next="Back on the road"}
                        else if driver.elapsedAction<6.5 {next="Maz • passenger seat";cam=3}
                        else if driver.elapsedAction<10.4 {next="Through the windscreen";cam=3}
                        else if (1300...1378).contains(run.pos.y) {next="Truro";cam=1}
                    } else if driver.reloaded && distance(run.pos,last.p)<58 {next="Red Soil"}
                case .hold where visited:next="Home";stop=last
                default:if !visited && driver.frames<466 {next="The Lizard"}
                }
                let cut=next != shot
                if cut || driving != run.driving {
                    driving=run.driving;s.camera.cam=cam;s.camera.recenter(g)
                    if !next.isEmpty {mark(next)}
                    shot=next
                }
                if next=="Maz • passenger seat" {
                    let t=ease(0,1.12,driver.elapsedAction-2.2)
                    s.camera.recent=3;s.camera.orbit = -1.255*t;s.camera.lift=0.047*t
                }
                s.view=s.camera.update(g,dt);s.ui.seconds+=dt
                if let site=stop {
                    let f=dir(run.yaw),side=right(f),base=run.pos
                    let p=site.id==last.id ? base-f*4.3:base+f*4.7
                    s.view=Viewpoint(eye:g.world.groundPoint(p-side*5.28,1.59),
                                     target:g.world.groundPoint(base-side*0.97,0.98),fov:0.68)
                }
                if !next.isEmpty {try writer.push(self,cut)}
                else {writer.cue=nil}
            }
        }
        if let problem=driver.issue {throw GameError.message(problem)}
        guard visited,driver.finished,driver.reloaded,g.state.ride==nil,g.state.lifts?.credits==1,
              g.state.car?.color==paints[1],g.state.car?.rimID==2,g.state.contacts==0 else {
            throw GameError.message("Missing passenger, vehicle or repair credit after reload")
        }
        try writer.close()
        log("PASS • \(driver.frames) input ticks • manual save and reload • 0 contacts • Maz home • 1 repair credit • \(writer.count) video frames • \(writer.ticks*800) stereo samples per channel")
        try saveLog("two-pips-reel.txt")
    }
}

extension QA {
    // Run the full delivery with its real pressure, time limits and traffic.
    // Hold the two menus for reading and omit ordinary stretches of driving.
    func recoveryReel()throws {
        s.start();g.automatic=false;s.ui.showHUD=true
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        let writer=try ReelWriter(self,"Double parked")
        let driver=RoadTest.doubleParked(g,true)
        let cash=g.state.cash,bay=g.catalog.haul,drop=g.catalog.site(Vane.finish)
        let dt:Float=1/60
        guard driver.actions.count>5,case .hold=driver.actions[1],case .keys=driver.actions[2],
              case .hold=driver.actions[driver.actions.count-2] else {
            throw GameError.message("The Bicester menu sequence has changed")
        }
        driver.actions[1] = .hold(3.65)
        driver.actions[driver.actions.count-2] = .hold(3.95)
        driver.actions.insert(.hold(1.65),at:3)
        s.camera.cam=0;s.camera.recenter(g)
        var shot="",driving=false,hot=false,chase:Float=0,loads=0
        var page=Set<Int>()
        g.event={message in if message=="resumed" {loads+=1}}
        defer {g.event=nil}
        log("Double parked • Bicester start • "+r.device.name+" • "+s.ui.preset.name)
        log("60 Hz gameplay • \(writer.fps) fps • cuts at original speed • some exterior cameras")
        func mark(_ name:String) {
            log(String(format:"%6.2fs   ",Double(writer.ticks)/60)+name+"  |  tick \(driver.frames)")
        }
        while !driver.finished && driver.issue==nil && driver.frames<21000 {
            try autoreleasepool {
                let input=driver.tick(g)
                if !driver.finished && driver.issue==nil {g.step(dt,input)}
                let run=g.state
                var next="",view:Viewpoint?,cam=0
                if g.mode == .brief(Vane.job) {next="Bev • the pitch"}
                else if let t=run.tow {
                    switch t.step {
                    case .findRoad:next="Bicester • on foot"
                    case .follow:
                        if t.followed<6 {next="At a distance"}
                        else if t.followed>12 && t.followed<17.2,let truck=g.transporter {
                            let p=truck.p,f=truck.f,r=right(f)
                            if t.followed<14.38 {
                                next="BT 06 TOP"
                                view=Viewpoint(eye:g.world.groundPoint(p-f*8.73+r*1.74,1.87),
                                               target:g.world.groundPoint(p-f*2,1.26),fov:0.55)
                            } else {
                                next="Vane Recovery"
                                view=Viewpoint(eye:g.world.groundPoint(p+f*6.89+r*6.85,1.89),
                                               target:g.world.groundPoint(p,1.35),fov:0.68)
                            }
                        } else if distance(run.pos,bay.yard)<79 {next="Yard entrance"}
                    case .choose:
                        if let i=t.page {next="The carbon copy • \(i+1)";page.insert(i)}
                        else {next=t.inspected ? "Take the car":"On foot • port side"}
                    case .lower:
                        if t.locks==2 && t.payout<6.38 {
                            next="The skids"
                            let roll=ease(3.26,6.38,t.payout)
                            view=Viewpoint(eye:g.world.groundPoint(bay.at(10.1,-8.9-roll),2.13),
                                           target:g.world.groundPoint(bay.at(0,-2.45-3.62*roll),1.11),fov:0.77)
                        } else {next=t.locks==2 ? "Clear":"Two catches"}
                    case .collect:next="Take the wheel"
                    case .deliver:
                        if run.law.level>0 {hot=true}
                        chase+=dt
                        if chase<17 {
                            next="Duplicate vehicle"
                            if chase>7.25 && chase<10.53 {next="Behind the wheel";cam=3}
                        } else if run.pos.x<5070 && run.pos.y>8450 && run.pos.y<8550 {next="Via Saxon"}
                        else if distance(run.pos,drop.p)<66 {next="The handover"}
                    case .paper:throw GameError.message("The car stayed on the transporter")
                    }
                } else if case .summary=g.mode {next="Bev • the keys"}
                let cut=next != shot
                if cut || driving != run.driving {
                    driving=run.driving;s.camera.cam=cam;s.camera.recenter(g)
                    if !next.isEmpty {mark(next)}
                    shot=next
                }
                s.view=s.camera.update(g,dt);s.ui.seconds+=dt
                if let view {s.view=view}
                s.ui.showHUD=view==nil
                if !next.isEmpty {try writer.push(self,cut)}
                else {writer.cue=nil}
            }
        }
        if let issue=driver.issue {throw GameError.message(issue)}
        guard driver.finished,hot,loads==2,page.count==Vane.slipText.count,runOK(g,true),
              g.state.cash==cash+Vane.fee+Vane.reward else {
            throw GameError.message("Missing pursuit, dispatch page, reload or payout")
        }
        mark("Breakers 105.8 • line two")
        s.ui.showHUD=true
        for _ in 0..<9 where g.state.station != 7 {s.press("t")}
        guard g.state.station==7 else {throw GameError.message("Breakers did not unlock")}
        var quiet=0
        for i in 0..<1260 {
            try autoreleasepool {
                g.step(dt,Control());s.ui.seconds+=dt
                s.view=s.camera.update(g,dt)
                try writer.push(self,i==0)
            }
            if g.state.story?.queue.isEmpty==true {quiet+=1}
            if quiet>100 {break}
        }
        try writer.close()
        log("PASS • \(driver.frames) input ticks • 2 saves reloaded • \(g.state.contacts) contacts • £\(Vane.fee+Vane.reward) • \(writer.count) video frames • \(writer.ticks*800) stereo samples per channel")
        try saveLog("double-reel.txt")
    }
}

extension QA {
    // One unbroken journey. Only the choice of frames and exterior angles
    // belong to the film. No passenger, vehicle, weather or clock changes.
    func homeReel()throws {
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.start();g.automatic=false;s.camera.cam=0
        let writer=try ReelWriter(self,"The small light")
        let driver=RoadTest(g,part:"keepers")
        let dt:Float=1/60
        log("The small light • \(r.device.name) • \(s.ui.preset.name) • 60 Hz drive • \(writer.fps) fps, real time cuts")
        var shot="",driving=false,north=false
        var homeFor:Float=0
        s.press("t")
        while !driver.finished && driver.issue==nil && driver.frames<210000 {
            try autoreleasepool {
                let action=driver.actions[driver.index],age=driver.elapsedAction
                let input=driver.tick(g)
                if !driver.finished && driver.issue==nil {g.step(dt,input)}
                let run=g.state
                var next="",cam=0,door:Float=0,passenger:Float=0
                if driver.frames<187 {next="The Lizard"}
                switch action {
                case .pips(false):next="Maz • Tin Can";door=1
                case .lift(let i,let home):
                    if i==1 && home && age>1.0 {next="Kit • Milton Keynes";door = -1}
                    if i==2 && !home && age>1.58 {next="Sal • the first bus";door=1}
                    if i==3 && home && age>1.17 {next="Ray • Glasgow";door = -1}
                    if i==4 && home {next="Joss • Aviemore";door=1;homeFor=2.4}
                case .hold where homeFor>0:
                    next="Joss • Aviemore";door=1;homeFor-=dt
                case .drive:
                    homeFor=0
                    if let ride=run.ride,ride.phase == .travelling {
                        if ride.index==0 && !driver.reloaded && (1.8...5.2).contains(age) {
                            next="Maz • the passenger seat";cam=3;passenger=ease(1.93,3.05,age)
                        } else if ride.index==1 && (8130...8203).contains(run.pos.y) && abs(run.speed)>4 {next="City of roundabouts"}
                        else if ride.index==2 && (14428...14522).contains(run.pos.y) {next="Northbound"}
                        else if ride.index==3 && (20233...20315).contains(run.pos.y) {next="North of the border";cam=3}
                    } else if (31296...31400).contains(run.pos.y) {next="A9 • across the water";cam=1}
                    if run.pos.y>36262 {north=true}
                case .signal:north=true
                default:break
                }
                if north {next="The last traveller"}
                let cut=next != shot
                if cut || driving != run.driving {
                    if cut && !next.isEmpty {
                        log(String(format:"%6.2fs    ",Double(writer.ticks)/60)+next+" • tick \(driver.frames) • \(g.world.area(run.pos))")
                    }
                    shot=next;driving=run.driving;s.camera.cam=cam;s.camera.recenter(g)
                }
                if passenger>0 {
                    s.camera.recent=3;s.camera.orbit = -1.255*passenger;s.camera.lift=0.047*passenger
                }
                s.view=s.camera.update(g,dt);s.ui.seconds+=dt
                if door != 0 {
                    let f=dir(run.yaw),side=right(f),base=run.pos
                    s.view=Viewpoint(eye:g.world.groundPoint(base+f*(door*4.5)-side*5.1,1.52),
                                     target:g.world.groundPoint(base-side*1.05,0.96),fov:0.681)
                }
                if !next.isEmpty {try writer.push(self,cut)} else {writer.cue=nil}
            }
        }
        if let issue=driver.issue {throw GameError.message(issue)}
        guard driver.keepersArrived(g) else {
            throw GameError.message("Five lifts, two reloads and a signature required")
        }
        for _ in 0..<320 {
            try autoreleasepool {
                s.view=s.camera.update(g,dt);s.ui.seconds+=dt
                try writer.push(self)
            }
        }
        try writer.close()
        log("PASS • \(driver.frames) source ticks, \(driver.saves) saves and \(driver.resumes) reloads, five clean lifts, zero contacts, signed on foot • \(writer.count) frames")
        try saveLog("home-reel.txt")
    }
}

extension QA {
    /// One continuous run of the quiet entrance and the Kestrel. Keep the
    /// simulation running between edits. The only hold is the player's
    /// decision on the job card and the receipt, both paused game screens.
    func changeReel()throws {
        s.start();g.automatic=false
        s.ui.showHUD=true;s.ui.sony=true;s.ui.padActive=true
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        let writer=try ReelWriter(self,"Small change"),dt:Float=1/60
        let ride=try OpeRide(g,.sideKestrel)
        s.camera.cam=0;s.camera.recenter(g);g.routeEnabled=true
        var previous="",motoring=false
        var pursuit=0,pages=0,ending=0
        var cuts=Set<String>()
        log("Small change  •  Little Ope to Penryn  •  "+r.device.name+"  •  "+s.ui.preset.name)
        log("60 Hz gameplay • \(writer.fps) fps • real time excerpts including vehicle-mounted cameras")
        func put(_ name:String,_ view:Viewpoint?=nil)throws {
            let cut=name != previous
            if cut {
                cuts.insert(name)
                log(String(format:"%6.2fs   ",Double(writer.ticks)/60)+name+"  |  tick \(ride.frames)")
            }
            previous=name
            let old=s.view
            if let view {s.ui.showHUD=false;s.view=view}
            defer {s.ui.showHUD=true;s.view=old}
            try writer.push(self,cut)
        }
        while !ride.finished && ride.issue==nil && ride.frames<40000 {
            try autoreleasepool {
                g.step(dt,ride.tick(g,dt))
                if motoring != g.state.driving {motoring=g.state.driving;s.camera.recenter(g)}
                s.ui.seconds+=dt
                s.view=s.camera.update(g,dt)
                let t=ride.elapsed
                if g.mode == .brief(PennyBank.job) {
                    for _ in 0..<171 {try put("Win has a bank wants robbing")}
                    return
                }
                func book(_ name:String)throws {
                    if let b=g.state.penny,b.page != nil {pages+=1}
                    try put(name)
                }
                func car(_ name:String,_ eye:V3,_ aim:V3,_ fov:Float)throws {
                    guard let ride=g.state.car else {throw GameError.message("Lost the Kestrel in "+name)}
                    let body=Chassis.frame(g.catalog,ride.p,ride.yaw,ride.model,true)
                    try put(name,Viewpoint(eye:body.at(eye),target:body.at(aim),fov:fov))
                }
                if t<1.81 {
                    try put("Little Ope",PennyBank.view(V3(4.63-t*0.12,1.82,12.7-t*1.32),V3(0.802,2.68,3.407),0.837))
                } else if t<3.48 {
                    try put("Winifred Hocking",PennyBank.view(V3(2.36,1.461,5.59-(t-1.81)*0.151),V3(2.884,1.289,3.81),0.76))
                } else if t>=21.44 && t<25.01 {try put("A quieter entrance")}
                else if t>=39.02 && t<42.8 {try put("The side door")}
                else if t>=46.31 && t<55.56 {try put("Watch the lamps")}
                else if t>=128.37 && t<137.01 {try put("The last penny")}
                else if t>=137.18 && t<142.62 {try put("The red telephone")}
                else if t>=172.78 && t<177.18 {try put("The strongroom")}
                else if t>=208.26 && t<212.79 {try book("Account 0001")}
                else if t>=258.4 && t<263.04 {try put("The alarm")}
                else if t>=271.27 && t<274.76 {try put("Win or the money")}
                else if t>=274.76 && t<276.75 {
                    try car("The left door",V3(-3.71,1.47,-0.92),V3(-0.887,0.84,-0.44),0.798)
                } else if t>=283.6 && t<290.13 {try put("Carland")}
                else if t>=290.13 && t<292.66 {
                    try car("Two up",V3(-0.62,1.471,3.24),V3(0,1.012,-0.43),0.474)
                } else if t>=292.66 && t<302.67 {try put("Past the patrol")}
                else if t>=315.56 && t<320.57 {try put("Heading for the coast")}
                else if t>=337.17 && t<342.56 {try put("The blue gate")}
                else if g.state.penny?.stage == .ending {try put("Mr Keast");ending+=1}
                else {writer.cue=nil}
                if g.state.law.level>0 && g.state.law.seen && writer.ticks>0 &&
                    t>=283.6 && t<302.67 {pursuit+=1}
            }
        }
        if let reason=ride.issue {throw GameError.message(reason)}
        guard ride.finished,g.state.pennyBook?.paid==2,g.state.escapes>0,g.state.contacts==0,
              ride.pages==[0,1,2],ride.coins>0,ride.litDrops==ride.coins,
              pursuit>60,pages>120,ending>900,cuts.contains("The left door") else {
            throw GameError.message("Missing Small change scene, photo, chase or payout • \(pursuit), \(pages), \(ending)")
        }
        for _ in 0..<188 {try autoreleasepool {try put("The receipt")}}
        try writer.close()
        log("PASS • \(ride.frames) input ticks • \(ride.litDrops) lit drops • pursuit and escape • \(g.state.contacts) contacts • \(writer.count) video frames • \(writer.ticks*800) stereo samples per channel")
        try saveLog("penny-reel.txt")
    }
}
