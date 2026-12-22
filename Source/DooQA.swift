import Foundation
import simd

extension QA {
    func dooProof() throws {
        let step:Float=1/60
        var keys=Set<PadButton>(),stick=V2.zero,shots=Set<String>()
        func tick(_ ticks:Int=1) {
            for _ in 0..<ticks {
                s.pollPad(PadSample(kind:"DualSense",left:stick,held:keys),1/60)
                s.update(1/60)
            }
        }
        func tap(_ b:PadButton) {
            keys=[b];tick(4);keys=[];tick(3)
        }
        func take(_ key:String,_ yes:Bool=true)throws {
            guard yes,!shots.contains(key) else {return}
            try snap("loft-"+key);shots.insert(key)
        }
        func expect(_ condition:Bool,_ name:String)throws {
            if !condition {throw GameError.message("FAIL • "+name+" • "+String(describing:g.closest?.id)+" "+g.notice)}
            log("ok  "+name)
        }
        s.start();g.automatic=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        log("Hard Shoulder FM • Canting Basin • Flying a Doo • "+r.device.name+" • "+s.ui.preset.name)
        for trial in 0...2 {
            g.fresh()
            g.state.pos=Doocot.mark;g.state.hours=15.03;g.state.wet=0.37;g.state.precipitation=0
            g.state.clock=58.741;g.traffic=[];g.people=[];g.crowdClock=600
            g.showIntro=0;g.regionClock=0;g.noticeClock=0;g.refresh()
            s.camera.recenter(g);s.lastPose=nil;tick(9)
            try expect(g.closest?.id==Doocot.south,"E is reachable from the chalk mark")
            tap(.south);tick(9)
            try expect(g.atLoft && !g.loft.started,"one press cannot launch past the instructions")
            try take("01-rusty")
            if trial==0 {
                tap(.east)
                try expect(!g.atLoft && g.state.loftBook==nil,"return to the quay without spending a turn")
                tap(.south);tick(9)
            }
            tap(.south)
            try expect(g.loft.started,"second press launches both birds")
            var pilot=DooPilot(),steps=0,visible=0,marked=0
            while let d=g.loft.round,d.stage != .over && steps<4200 {
                let move=pilot.input(d.cue,step)
                stick=trial==0 ? V2(move.steer,move.pitch):V2.zero
                let call=trial==0 ? move.call:trial==1 && d.stage == .circling
                keys=call ? [.south]:[]
                tick();steps+=1
                if trial==0 {
                    try take("02-lift",d.clock>0.644)
                    try take("03-chase",d.stage == .circling && d.clock>6.2)
                    try take("04-over",d.stage == .circling && d.bond>0.31)
                    try take("05-pair",d.stage == .inStep && d.together>0.42)
                    try take("06-fold",d.stage == .landing && d.first.p.z < -24.84 && d.first.p.y>2.64)
                    if d.stage == .circling || d.stage == .inStep {
                        for b in [d.first,d.second] {
                            marked+=1
                            if let p=s.view.project(b.position+up*0.11),abs(p.x)<0.972,abs(p.y)<0.94 {visible+=1}
                        }
                    }
                }
            }
            keys=[];stick = .zero;tick(50)
            let result:Doo.Outcome=trial==0 ? .won:trial==1 ? .alone:.lost
            try expect(g.loft.round?.stage == .over && g.loft.round?.outcome==result,"\(result) in \(steps) frames")
            try take(["07-home","08-early","09-away"][trial])
            if trial==0 {
                try expect(visible==marked && visible>0,"\(visible) / \(marked) circling bird centres in frame")
            }
            let paid=g.state.cash
            tick(25)
            try expect(paid==g.state.cash && g.state.loftBook?.starts==1,"no repeated prize")
            tap(.south)
            if trial==1 {
                try expect(g.atLoft && !g.loft.started,"retry from one bird each")
                tap(.east);continue
            }
            try expect(!g.atLoft && g.state.goal==Doocot.north,"north loft errand")
            g.store();g.fresh();g.load()
            try expect(g.state.loftBook?.errand != nil && g.state.cash==paid,"errand and payment survive disk resume")
            // Jog around the basin, along the seaward setts, all on foot.
            let path=[V2(4,-33.14),V2(79.45,-33.14),V2(79.45,33.31),V2(4,33.31),V2(0,32.13)]
            for corner in path {
                let target=Canting.centre+corner
                var frames=0
                while distance(target,g.state.pos)>0.45 && frames<1050 {
                    s.camera.yaw=yawOf(target-g.state.pos)
                    keys=[.r1];stick=V2(0,1)
                    tick();frames+=1
                    if !Canting.here(g.state.pos) {break}
                }
                keys=[];stick = .zero;tick(26)
                try expect(distance(target,g.state.pos)<1.19,"jog to \(corner) • actual \(g.state.pos-Canting.centre)")
            }
            try expect(g.closest?.id==Doocot.north,"north loft on foot")
            tap(.south)
            try expect(g.state.loftBook?.errand==nil && g.state.cash==paid+(trial==0 ? 45:0),"settle once with Tam")
            tap(.south)
            try expect(g.state.cash==paid+(trial==0 ? 45:0),"no repeat fee")
        }
        log("PASS • three real-time control routes, staged DualSense inputs, disk resumes and two 225 m runs")
        try saveLog("loft.txt")
    }
}

extension QA {
    func dooReel()throws {
        s.start()
        g.automatic=false;g.routeEnabled=false;g.weather = .staged
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        let film=try ReelWriter(self,"Flying a Doo")
        var pad=PadSample(kind:"DualSense")
        g.state.hours=16.83;g.state.clock=26.82;g.state.wet=0.43;g.state.precipitation=0
        g.state.pos=Doocot.mark;g.state.yaw=0;g.showIntro=0;g.regionClock=0;g.noticeClock=0
        g.traffic=[];g.people=[];g.crowdClock=400
        g.refresh()
        s.camera.recenter(g)
        let base=v3(Canting.centre,Canting.deck)
        log("Flying a Doo • Canting Basin • \(s.ui.preset.name) • \(film.fps) fps • game ticks at 60 Hz")
        func tick(_ cut:Bool=false,_ eye:V3?=nil,_ aim:V3=V3.zero,_ fov:Float=0.79)throws {
            try autoreleasepool {
                s.pollPad(pad,1/60)
                s.update(1/60)
                if let eye {
                    s.ui.showHUD=false
                    s.view=Viewpoint(eye:base+eye,target:base+aim,fov:fov)
                } else {s.ui.showHUD=true}
                try film.push(self,cut)
            }
        }
        for frame in 0..<282 {
            let t=Float(frame)/60
            if frame==13 {g.loft.sound(1)}
            if frame<168 {
                try tick(frame==0,V3(57.49-t*0.87,3.23-t*0.48,12.21+t*0.68),V3(71.52,2,0),0.93)
            } else {
                try tick(frame==168,V3(-4.11+0.46*(t-2.8),1.66+0.33*(t-2.8),-25.3),V3(0,2.41,-29.65),0.981)
            }
        }
        pad.held=[.south];try tick(true)
        guard g.atLoft else {throw GameError.message("No flying club at south mark")}
        pad.held=[]
        for _ in 0..<249 {try tick()}
        pad.held=[.south];try tick(true);pad.held=[]
        var pilot=DooPilot(),syncFrames=0
        while let round=g.loft.round,round.stage != .over,film.ticks<5400 {
            let cue=pilot.input(round.cue,1/60)
            if round.stage == .inStep {syncFrames+=1}
            pad.left=V2(cue.steer,cue.pitch)
            pad.held=cue.call ? [.south]:[]
            try tick()
        }
        pad.held=[];pad.left = .zero
        for _ in 0..<226 {try tick()}
        try film.close()
        guard g.loft.round?.outcome == .won,g.state.loftBook?.errand == .returnRing,syncFrames>8 else {
            throw GameError.message("No pair at the loft")
        }
        log("PASS • simulated DualSense • \(syncFrames) matched ticks • one win • \(film.count) frames • \(film.ticks*800) stereo samples per channel")
        try saveLog("loft-reel.txt")
    }
}
