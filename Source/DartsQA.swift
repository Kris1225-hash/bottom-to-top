import Foundation
import Metal
import simd

extension QA {
    // Drive the A9, leave the car at the fish quay and play one leg
    // through the game's actual controls, with no score or aim edits.
    func lastOrders()throws {
        typealias P=OldFerry
        let every=opt.has("--every"),lose=opt.has("--lose"),short=opt.has("--bar-only")
        let keyboard=opt.has("--keyboard"),bust=opt.has("--bust")
        let car=try require(Vehicle(rawValue:opt.int("--vehicle",1)),"Use --vehicle 0 through \(Vehicle.allCases.count-1)")
        s.start();g.fresh();g.showIntro=0
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        g.weather = .staged
        g.overrideHour=opt.has("--night") ? 21.5:16.22
        g.state.hours=g.overrideHour!
        g.state.wet=opt.has("--rain") ? 0.91:0
        g.state.precipitation=g.state.wet
        let pilot:RoadTest?
        if short {
            pilot=nil
            g.state.pos=P.point(0,9.57);g.state.yaw=P.yaw+pi
        } else {pilot=RoadTest.northKessock(g,car)}
        let movie=opt.has("--movie") ? try ReelWriter(self,"Last orders"):nil
        defer {g.event=nil;g.sound=nil}
        s.camera.recenter(g);g.refresh()
        var hazards=0,ticks=0,cut=true,travel:Float=0
        var cpu=[Double](),gpu=[Double](),peak:UInt64=0
        var pictures=Set<String>()
        let tracing=opt.has("--trace")
        var trace="step,x,z,phase,sync,cpuMs,gpuMs,triangles,blas,uploads,metalBytes\n"
        var worstCPU=(0,0.0),worstGPU=(0,0.0)
        var hitches=0
        let moneyBefore=g.state.cash
        g.event={if $0.hasPrefix("hazard near") {hazards+=1};self.log($0)}
        pilot?.onEvent={self.log($0)}
        log("\(r.device.name) • \(s.ui.preset.name) • Last orders • \(keyboard ? "keyboard":"simulated DualSense") • \(short ? "quay":"A9 and back")")
        func check(_ condition:Bool,_ message:String)throws {
            if !condition {
                throw GameError.message("Last orders • \(message) • \(P.local(g.state.pos)) • \(String(describing:g.state.darts)) • \(s.ui.page) • \(g.mode)")
            }
        }
        func snapOnce(_ name:String,_ condition:Bool=true)throws {
            if condition && pictures.insert(name).inserted {try snap(name)}
        }
        func frameStep(_ record:Bool=true)throws {
            ticks+=1
            if ticks%120==0 {peak=max(peak,footprint())}
            try check(g.state.validDarts,"invalid ledger after frame \(ticks)")
            try autoreleasepool {
                if let movie,record {
                    if cut {log("Cut in • \(movie.ticks) / 60 s • source step \(ticks)")}
                    try movie.push(self,cut)
                } else if every || ticks%12==0 || (cut && record) {
                    let (a,b)=try frame(sync:cut && record)
                    cpu.append(a);gpu.append(b)
                    if a>worstCPU.1 {worstCPU=(ticks,a)}
                    if b>worstGPU.1 {worstGPU=(ticks,b)}
                    let phase=g.state.darts?.phase.rawValue ?? (g.state.driving ? "drive":"walk")
                    if tracing {
                        trace+="\(ticks),\(g.state.pos.x),\(g.state.pos.y),\(phase),\(cut && record),\(a),\(b),\(r.stats.triangles),\(r.stats.rtBLAS),\(r.stats.uploaded),\(r.device.currentAllocatedSize)\n"
                    }
                    if max(a,b)>1000/60 {
                        hitches+=1
                        if hitches<=10 {log("Above budget • step \(ticks) • \(phase) • \(r.stats.uploaded) new tiles • CPU \(a) GPU \(b) ms")}
                    }
                }
                cut = !record
            }
        }
        func road(_ inbound:Bool)throws {
            guard let pilot else {return}
            while !pilot.finished && pilot.issue==nil && pilot.frames<12000 && (!inbound || !pilot.reloaded) {
                let before=g.state.pos,drove=g.state.driving
                let controls=pilot.tick(g)
                if pilot.issue != nil {break}
                g.step(1/60,controls)
                let step=distance(before,g.state.pos)
                travel+=step
                try check(step<4.8,"jump of \(step) m")
                if drove != g.state.driving {s.camera.recenter(g)}
                if !g.state.driving && length(g.state.velocity)>0.4 {
                    s.camera.yaw=angle(s.camera.yaw+0.095*angle(yawOf(g.state.velocity)-s.camera.yaw))
                }
                s.ui.seconds+=1/60;s.view=s.camera.update(g,1/60)
                let n=pilot.frames,b=FirthBank.local(g.state.pos)
                let keep=inbound ? n<285 || abs(b.y)<13 && b.x > -45 && b.x<20:
                        g.state.driving && (b.x < -66 || (b.x > 43 && b.y<36))
                try frameStep(keep)
                try snapOnce("00-a9",inbound && n==210)
                try snapOnce("01-stop",inbound && !g.state.driving && abs(b.x+26)<0.32)
                try snapOnce("25-return",!inbound && g.state.driving && b.x < -76)
            }
            try check(pilot.issue==nil,pilot.issue ?? "drive")
            if inbound {try check(pilot.reloaded && !g.state.driving,"no arrival on foot")}
            else {try check(pilot.finished && g.state.driving && g.state.car?.model==car && g.state.pos.y>31680,"A9 exit")}
        }
        func pad(_ buttons:Set<PadButton>=[],_ stick:V2 = .zero,_ record:Bool=true)throws {
            if keyboard {
                if buttons.contains(.south) {s.press("e")}
                if buttons.contains(.east) {s.press("escape")}
                if buttons.contains(.north) {s.press("f")}
                if buttons.contains(.menu) {s.press("pause")}
                if buttons.contains(.west) {s.press("r")}
                if buttons.contains(.right) {s.press("right")}
                s.held.removeAll()
                if buttons.contains(.r1) {s.held.insert("shift")}
                if stick.x>0 {s.held.insert("d")}
                if stick.x<0 {s.held.insert("a")}
                if stick.y>0 {s.held.insert("w")}
                if stick.y<0 {s.held.insert("s")}
            } else {s.pollPad(PadSample(kind:"DualSense",left:stick,held:buttons),1/60)}
            s.update(1/60);try frameStep(record)
        }
        func hold(_ frames:Int,_ record:Bool=true)throws {
            for _ in 0..<frames {try pad([],.zero,record)}
        }
        func walk(_ target:V2)throws {
            var n=0
            while distance(target,g.state.pos)>0.086 && n<290 {
                n+=1
                let d=target-g.state.pos,old=g.state.pos
                var input=Control()
                input.movement=unit(d)*min(0.754,length(d)/0.684)
                g.step(1/60,input)
                travel+=distance(old,g.state.pos)
                s.camera.yaw=angle(s.camera.yaw+angle(yawOf(d)-s.camera.yaw)*0.093)
                s.ui.seconds+=1/60;s.view=s.camera.update(g,1/60)
                try frameStep()
                try snapOnce("02-entrance",P.local(g.state.pos).y<4.11)
                try snapOnce("03-room",P.local(g.state.pos).y<1.1)
                try snapOnce("04-oche",g.closest?.id==P.id)
            }
            try check(n<290,"cannot walk to \(P.local(target))")
        }
        func leg()throws->DartLeg {try require(g.state.darts,"no match in progress")}
        var shot=0
        func play(_ bed:DartBed,_ record:Bool=true)throws {
            shot+=1
            var left=660
            while left>0 {
                let d=try leg()
                if d.ready {break}
                try check(!d.over,"game ended before throw \(shot)")
                left-=1
                try pad([],.zero,record)
                try snapOnce("11-isla",d.away && d.phase == .landed)
                try snapOnce("11-aim",d.away && d.phase == .aim && d.elapsed>d.windupTime-0.26)
                try snapOnce("11-throw",d.away && d.phase == .flight && d.elapsed>0.078)
                try snapOnce("11-behind",d.away && d.phase == .aim && d.elapsed<0.064)
            }
            try check(left>0,"opponent took too long")
            var attempts=0
            while attempts<222 {
                attempts+=1
                let error=bed.point-(try leg()).aim
                if length(error)<0.00087 {break}
                let fine=length(error)<0.012
                let d=keyboard ? V2(abs(error.x)>0.00048 ? error.x:0,abs(error.y)>0.00048 ? error.y:0):unit(error)
                try pad(fine ? [.r1]:[],d,record)
            }
            try check(attempts<222,"aim failed at \(bed.name)")
            try hold(9,record)
            try snapOnce("07-aim")
            try pad([.south],.zero,record)
            try hold(18,record)
            try snapOnce("08-draw")
            try hold(10,record)
            let line=try leg()
            try check(line.phase == .draw && Board.read(line.cross)==bed,"misaligned \(line.cross), wanted \(bed.name)")
            try pad([.south],.zero,record)
            try hold(6,record)
            try snapOnce("09-flight")
            if shot==2 {
                let frozen=try leg()
                try check(frozen.phase == .flight,"nothing in the air")
                s.press("k")
                try hold(17,false)
                s.press("l")
                try check(g.state.darts==frozen && g.state.cash==moneyBefore,"mid-flight save")
                log("Restored \(frozen.elapsed) s into flight \(shot) on \(frozen.chalk) remaining")
            }
            try hold(9,record)
            let changed=try leg()
            try check(changed.marks.last==line.cross && Board.read(changed.landing)==bed,"incorrect hit at \(shot)")
            try snapOnce("10-hit")
            try snapOnce("12-maximum",changed.visit==180)
            try snapOnce("13-bust",changed.bust)
            try snapOnce("14-double",!changed.bust && changed.player==16)
            if changed.bust {try check(changed.player==121,"bust failed to undo the full visit")}
        }
        if !short {g.target(P.id)}
        try road(true)
        try walk(P.door)
        try walk(P.point(0,0.69))
        try walk(P.stand)
        try hold(45)
        try check(g.closest?.id==P.id,"no interaction")
        try pad([.south]);try hold(83)
        try snapOnce("05-invite")
        try check(g.state.atOche && g.state.darts?.phase == .invite,"invitation")
        try pad([.right],.zero,false);try hold(5,false)
        try pad([.south],.zero,false);try hold(4,false)
        try check(g.state.darts?.practice==true,"no practice")
        try play(DartBed(25,2),false)
        try snapOnce("06-bull")
        try pad([.west],.zero,false);try hold(7,false)
        try check(g.state.darts?.phase == .invite && g.state.cash==moneyBefore,"practice exit")
        shot=0
        try pad([.south]);try hold(18)
        try check(g.state.darts?.ready==true && g.state.darts?.practice==false,"no 301 leg")
        if !keyboard && movie==nil {
            s.pollPad(nil,1/60);s.update(1/60)
            try check(s.ui.page == .pause,"unplug did not pause")
            try hold(8,false);try pad([.east],.zero,false);try hold(1,false)
            try check(s.ui.page == .play && g.state.darts?.ready==true,"resume after reconnect")
        }
        try pad([.west],.zero,false);try hold(4,false)
        try snapOnce("07-restart")
        try check(g.state.darts?.restarting==true,"restart without confirmation")
        try pad([.east],.zero,false);try hold(3,false)
        if lose {
            while g.state.darts?.over != true && shot<80 {
                if g.state.darts?.ready==true {try play(DartBed(0))}
                else {try pad()}
            }
            try check(g.state.darts?.phase == .lost && g.state.cash==moneyBefore && g.state.pubWins==nil,"loss")
        } else {
            try play(DartBed(20,3))
            try hold(43)
            let part=try leg()
            try pad([.north],.zero,false);try hold(6,false)
            try check(!g.state.atOche && g.state.darts?.player==241,"suspending the match")
            try snapOnce("12-stepback")
            try pad([.south],.zero,false);try hold(5,false)
            try check(g.state.atOche && g.state.darts?.marks==part.marks && g.state.darts?.player==part.player,"returning to the board")
            try play(DartBed(20,3))
            try play(DartBed(20,3))
            if bust {try play(DartBed(20,3));try play(DartBed(20,3))}
            try play(DartBed(20,3));try play(DartBed(15,3));try play(DartBed(8,2))
            try check(g.state.darts?.phase == .won && g.state.cash==moneyBefore+301 && g.state.pubWins==1 &&
                      g.state.bestLeg==(bust ? 8:6),"checkout")
        }
        try hold(91);try snapOnce("15-end")
        let reward=g.state.cash
        s.press("k");s.press("l");try hold(16,false)
        try check(g.state.cash==reward && g.state.playedLegs==1,"result after reload")
        try pad([.south],.zero,false);try hold(3,false)
        try check(g.state.darts?.phase == .invite,"rematch unavailable")
        try pad([.east],.zero,false);try hold(3,false)
        try check(!g.state.atOche && g.state.darts==nil,"match did not close")
        if !short {try check(g.pin(g.world.place("black",40).p),"A9 destination")}
        try walk(P.point(0,0.69));try walk(P.door)
        try snapOnce("16-leaving")
        try road(false)
        if !short {try snapOnce("26-north")}
        try check(hazards==0 && g.state.contacts==0 && g.state.law.level==0 && g.state.integrity==100,"collision on the way home")
        try movie?.close()
        log("PASS • \(ticks) ticks • \(Int(travel)) m • \(shot) throws • \(g.state.pubWins ?? 0) wins • £\(reward-moneyBefore) • 0 contacts • 0 pedestrian hazards")
        log("Rendered \(cpu.count) timed steps • peak sampled footprint \(peak) B • final Metal allocation \(r.device.currentAllocatedSize) B")
        log("Encode CPU • "+describe(cpu))
        log("GPU • "+describe(gpu))
        if tracing {try trace.write(to:out.appendingPathComponent("darts.csv"),atomically:true,encoding:.utf8)}
        if !cpu.isEmpty {log("Above 16.67 ms on either stage • \(hitches) of \(cpu.count) samples • max CPU at step \(worstCPU.0) • max GPU at step \(worstGPU.0)")}
        try saveLog("darts.txt")
    }
}
