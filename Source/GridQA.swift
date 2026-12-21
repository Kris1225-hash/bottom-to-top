import Foundation
import simd
import Metal

extension QA {
    // A controller-shaped replay feeds the live session. Only the initial
    // parked car and the hour are fixtures. There is no move-to-next-gate.
    func gridSession() throws {
        let east=opt.has("--east"),course=g.catalog.course(east)
        let driver=east ? Vehicle.rally:Vehicle.hatch
        s.start()
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        let movie=opt.has("--movie") ? try ReelWriter(self,"Grid fifteen"):nil
        let every=opt.has("--every")
        var ticks=0,draws=0,cut=true
        let pilot=RoadTest.gridPilot(g,east,42)
        func check(_ condition:Bool,_ name:String)throws {
            if !condition {throw GameError.message("Grid test • \(name) • \(g.mode) • \(g.state.pos) • \(pilot.diagnostic)")}
        }
        func tick(_ held:Set<PadButton>=[],_ drive:Control=Control(),record:Bool=true)throws {
            // Undo the response curve. The game still sees raw stick and
            // trigger values and runs its dead-zone and input router.
            let x=drive.steer
            let extent=(sqrt(0.73*0.73+4*0.27*abs(x))-0.73)/0.54
            let raw:Float=abs(x)<0.0001 ? 0:sign(x)*(0.145+0.855*extent)
            var pad=PadSample(kind:"DualSense",left:V2(raw,0),throttle:max(0,drive.gas),reverse:max(0,-drive.gas),held:held)
            if drive.brake {pad.held.insert(.west)}
            s.pollPad(pad,1/60);s.update(1/60)
            ticks+=1
            if let movie,record {
                try movie.push(self,cut)
                draws+=1
            } else if every || ticks%12==0 || (cut && record) {
                _=try frame(sync:cut && record);draws+=1
            }
            cut = !record
        }
        func tap(_ button:PadButton)throws {try tick([button]);try tick()}
        func hold(_ n:Int)throws {for _ in 0..<n {try tick()}}
        g.state.parked.removeAll{$0.id==0}
        g.enter(Parked(id:0,p:course.start.p,yaw:course.start.yaw,model:driver,color:driver.paint))
        g.state.hours=east ? 20.41:15.83
        g.state.wet=east ? 0.35:0
        g.resetScene();g.showIntro=0;g.refresh()
        defer {g.event=nil}
        g.event={ self.log($0) }
        s.camera.recenter(g);s.lastPose=nil;s.time=0
        try hold(3)
        try check(g.closest?.story==GridCourse.job,"start line buried")
        try tap(.south)
        try check(g.mode == .brief(GridCourse.job),"open the course book")
        try snap("00-west")
        try hold(movie==nil ? 2:60)
        try tap(.right)
        try check(g.startEast,"choose the east course")
        try snap("01-east")
        if !east {try tap(.left)}
        try hold(movie==nil ? 2:86);try tap(.south)
        try check(g.state.trial?.east==east,"stage at the correct lights")
        if movie==nil {
            try tap(.north)
            try check(g.mode == .failed("You left the timing car"),"reject a dismount")
            try snap("02-failure")
            try tap(.south)
            try check(g.state.trial?.waiting==true && g.state.trial?.east==east,"retry the same course")
        }
        try hold(33);try snap("03-lights")
        // A short delay makes the reference car visible from the chase view.
        try hold(183)
        var seenGhost=false,saved=false,back=false,last=0,nextSplit=0,offCourse=0
        var shared=false,flyby=false
        var count=0
        while let lap=g.state.trial,g.mode == .street,pilot.issue==nil,!pilot.finished,pilot.frames<28000 {
            let elapsed=lap.elapsed,stage=lap.marks.count
            let onCamera=elapsed<10.4 || (stage==7 && elapsed-(lap.marks.last ?? 0)<3.3) ||
                         (stage==8 && g.nav.code.contains("AGAIN") && g.nav.next<41) ||
                         stage==15 || (stage==14 && g.nav.next<27)
            if stage != last {
                last=stage;nextSplit=ticks+27
            }
            let input=pilot.tick(g)
            try tick([],input,record:onCamera)
            if stage==7 && !saved && movie==nil {
                let start=g.state.pos,recorded=g.state.trial!.track
                s.press("k")
                let archive=try g.saves.load()
                saved=archive.run.pos==start && archive.run.trial?.track==recorded
                s.press("l")
                back=g.state.pos==start && g.state.trial?.track==recorded && g.checkpoint?.pos==course.start.p
                try check(saved && back,"save and reload after gate seven")
                s.lastPose=nil
            }
            if g.nav.choice.hasPrefix("missed/") {offCourse+=1}
            if !seenGhost,elapsed>1.66,elapsed<3.5,count%8==0 {
                try snap("04-ghost")
                let yes=pixels(s.composer.frame),baseline=r.stats.rtTriangles
                if r.ghost.count>0 {
                    r.showGhost=false;try snap("04-clean")
                    let no=pixels(s.composer.frame)
                    r.showGhost=true
                    let changes=yes.withUnsafeBytes { (a:UnsafeRawBufferPointer)->Int in
                        no.withUnsafeBytes { (b:UnsafeRawBufferPointer)->Int in
                            let src=a.bindMemory(to:UInt32.self),dst=b.bindMemory(to:UInt32.self)
                            var different=0
                            for i in src.indices where src[i] != dst[i] {different+=1}
                            return different
                        }
                    }
                    try check(baseline==r.stats.rtTriangles,"ghost entered the TLAS")
                    if changes>120 {
                        log("A/B • \(changes) changed pixels when drawing rival • same \(baseline) RT triangles")
                        seenGhost=true
                    }
                }
            }
            if ticks==nextSplit && [1,7,10,15].contains(stage) {try snap("split-\(stage)")}
            if !shared && stage==8 && g.nav.code.contains("AGAIN") && g.nav.next<44 {
                shared=true;try snap("05-crossing")
            }
            if !flyby && stage==15 && distance(g.state.pos,course.start.p)<43 {
                flyby=true;try snap("06-finish")
            }
            count+=1
        }
        try check(pilot.issue==nil && seenGhost && flyby && shared && (movie != nil || saved && back),"ghost, H6, save or finish missing")
        guard case .summary(GridCourse.job,let cash)=g.mode,let score=g.gridResult else {
            throw GameError.message("Missing finish • \(g.mode) • \(pilot.issue ?? "")")
        }
        try hold(movie==nil ? 3:172);try snap("07-result")
        try movie?.close()
        try check(score.lap.complete && score.lap.valid && score.best && score.lap.east==east,"result invalid")
        try check(g.state.contacts==0 && offCourse<25,"\(g.state.contacts) contacts, \(offCourse) ticks off course")
        s.press("return");s.press("k")
        let savedLap=try g.saves.load().run.gridBest(east)
        try check(savedLap?.track==score.lap.track && savedLap?.marks==score.lap.marks,"result did not persist")
        log("PASS • \(course.title) • \(driver.name) • \(GridLap.clock(score.lap.elapsed)) • \(score.lap.medal) • £\(cash) • \(count) driving ticks • \(draws) render steps • simulated DualSense • \(g.state.contacts) contacts • \(offCourse) off-course ticks")
        try saveLog("grid.txt")
    }
}
