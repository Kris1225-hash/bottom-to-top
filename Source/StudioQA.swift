import Foundation
import simd

extension QA {
    // Spawn outside only. From the approach to the exit the courier uses
    // ordinary stick input, camera, door collision and live menu dispatch.
    func studios()throws {
        let level=clamp(opt.int("--quality",1),0,3)
        guard g.catalog.studios.count==2 else {throw GameError.message("Studio inventory")}
        guard level != 3 || r.glassRay != nil else {throw GameError.message("Glass RT unavailable")}
        s.start()
        s.ui.quality=level
        if opt.has("--clip") {try studioClip();return}
        let startCash=g.state.cash
        var steps=0
        func advance(_ left:V2 = .zero,_ held:Set<PadButton>=[])throws {
            s.pollPad(PadSample(kind:"DualSense",left:left,held:held),1/60)
            s.update(1/60)
            if steps%3==0 {_=try frame()}
            steps+=1
        }
        func tap(_ button:PadButton)throws {try advance(.zero,[button]);try advance()}
        // A new save has neither bonus station. A desk recording and
        // the market record unlock independently. Check actual tuning on
        // each keypress, including the wrap through Radio off.
        func cycle(_ expected:[Int])throws {
            for id in expected {
                s.press("t")
                guard g.state.station==id else {
                    throw GameError.message("Radio tuned to \(g.state.station), expected \(id) • mix \(g.state.cut != nil), Flip Side \(g.state.flipUnlocked==true)")
                }
            }
        }
        g.state.station=0
        try cycle([1,2,3,8,0])
        for (k,room) in g.catalog.studios.enumerated() {
            let name=room.id
            let activePad=k==1
            g.state.pos=room.point(-6.18,8.32)
            g.state.velocity = .zero;g.state.yaw=room.yaw+pi
            g.state.wet=k==0 ? 0.73:0
            g.state.hours=k==0 ? 19.62:12.75
            g.target(room.id)
            g.resetScene();g.showIntro=0;s.lastPose=nil;s.time=0
            s.camera.recenter(g);s.ui.showHUD=true
            try advance()
            try snap(name+"-door")
            func walk(_ x:Float,_ z:Float)throws {
                let target=room.point(x,z)
                let distanceTo={distance(self.g.state.pos,target)}
                for _ in 0..<294 where distanceTo()>0.105 {
                    let d=target-g.state.pos
                    let f=dir(s.camera.yaw)
                    let aim=unit(d)*min(1,length(d)*1.74)
                    try advance(V2(dot(right(f),aim),dot(f,aim)))
                }
                for _ in 0..<9 {try advance()}
                guard distanceTo()<0.22 else {
                    throw GameError.message("\(name) blocked at \(room.local(g.state.pos)), heading to \(x),\(z). heights \(g.catalog.contactY(g.state.pos)), \(room.level)")
                }
            }
            try walk(-6.18,3.3)
            guard room.inside(g.state.pos) else {throw GameError.message("Missed door")}
            s.camera.yaw=room.yaw+2.15
            try advance()
            try snap(name+"-entry")
            s.camera.yaw=room.yaw+pi
            try walk(-6.18,-0.98)
            s.camera.yaw=room.yaw+pi*0.5
            try walk(-1.3,-0.98)
            s.camera.yaw=room.yaw
            try advance()
            guard g.closest?.id==name else {throw GameError.message("Missing record prompt")}
            try snap(name+"-desk")
            for j in 0..<36 {
                s.camera.yaw=room.yaw+Float(j)*tau/36
                try advance()
                let p=s.view.eye
                guard p.y<room.level+4.1 && room.inside(xz(p)) else {throw GameError.message("Camera outside shell at \(j) \(p)")}
            }
            s.camera.yaw=room.yaw
            s.press("p")
            for j in 0..<18 {
                s.camera.photoYaw=room.yaw+Float(j)*tau/18
                s.camera.photoDist=25
                s.camera.photoLift=0.7
                try advance()
                let p=s.view.eye
                guard p.y<room.level+4.1 && room.inside(xz(p)) else {throw GameError.message("Photo camera outside booth")}
            }
            s.press("escape")
            // A return to the street waits for the sticks and buttons to
            // be released. Model that input sample before pressing Cross.
            try advance()
            let old=g.state.cut
            let cash=g.state.cash
            if activePad {try tap(.south)} else {s.press("e")}
            guard g.mode == .desk,let original=g.desk?.notes else {throw GameError.message("No desk interaction")}
            if old==nil {
                s.press("return")
                guard g.desk?.error.isEmpty==false && g.state.cash==cash else {throw GameError.message("Unchanged track submitted")}
            }
            for _ in 0..<3 {s.press("x");s.press("down")}
            s.press("return")
            guard g.desk?.notes.active==1 && g.desk?.error.isEmpty==false else {throw GameError.message("Solo track submitted")}
            try tap(.east)
            guard g.desk==nil,g.state.cut==old,g.state.cash==cash else {throw GameError.message("Cancel mutated road book")}
            if activePad {
                try tap(.south);try tap(.down);try tap(.right);try tap(.south);try tap(.r1)
            } else {
                s.press("e");s.hover(RadioDesk.grid+V2(28,31)+RadioDesk.stride*V2(5,2),true)
                s.press("q")
            }
            for _ in 0..<45 {try advance()}
            guard let notes=g.desk?.notes,notes != original else {throw GameError.message("No edit")}
            try snap(name+"-console")
            if activePad {try tap(.north)} else {s.hover(V2(1220,668),true)}
            try advance()
            guard g.mode == .street,g.desk==nil,g.state.station==4,g.state.cut==notes,g.state.cash==startCash+250 else {
                throw GameError.message("Payout, tuning, or repeat error")
            }
            try snap(name+"-broadcast")
            s.press("k")
            g.state.cut=nil;g.state.station=0
            s.press("l")
            guard g.state.cut==notes,g.state.station==4,room.inside(g.state.pos) else {throw GameError.message("Resume lost recording")}
            try cycle([8,0,1,2,3,4])
            guard g.state.cut==notes else {throw GameError.message("Changing station lost the mix")}
            s.camera.yaw=room.yaw-pi/2
            try walk(-6.18,-1.0)
            s.camera.yaw=room.yaw
            try walk(-6.18,6.82)
            guard !room.inside(g.state.pos) else {throw GameError.message("Exit blocked")}
            try snap(name+"-exit")
            log("PASS • \(room.name) • walked in and out, 36 gameplay and 18 photo angles, cancel, reject solo, \(activePad ? "pad":"keyboard + mouse") edit, air, save, load and radio cycle")
        }
        // Model a completed market job on this isolated profile. The
        // actual award and chase are tested end to end by --market.
        g.state.flipUnlocked=true
        try cycle([5,8,0,1,2,3,4])
        g.state.cut=nil
        g.state.station=5
        try cycle([8,0,1,2,3,5])
        log("PASS • station order and wrap checked with neither, either and both bonus stations")
        log("PASS • \(steps) input frames • one £250 payment across the two studios • test profile only")
        try saveLog("studios.txt")
    }
}

extension QA {
    // One continuous shot, including the recording as heard on the street.
    // This uses the same controller mapping as the window and the same
    // sample-clocked synthesizer as the live audio device.
    func studioClip()throws {
        let room=try require(g.catalog.studios.first{$0.id=="southStudio"},"missing Southwave")
        g.state.pos=room.point(-6.18,10.7)
        g.state.yaw=room.yaw+pi
        g.state.hours=17.85;g.state.wet=0
        g.target(room.id);g.resetScene();g.showIntro=0
        s.camera.recenter(g);s.ui.audio=true
        let writer=try ReelWriter(self,"On air")
        var facing=room.yaw+pi
        func step(_ target:V2?=nil,_ press:PadButton?=nil)throws {
            let axis=dir(s.camera.yaw)
            let dx=angle(facing-s.camera.yaw)
            let pan=clamp(dx*2.9,-0.84,0.84)
            let d=(target ?? g.state.pos)-g.state.pos
            let wish=unit(d)*min(0.81,length(d)*1.73)
            let input=PadSample(kind:"DualSense",left:V2(dot(right(axis),wish),dot(axis,wish)),
                                right:V2(pan,0),held:press.map{[$0]} ?? [])
            s.pollPad(input,1/60);s.update(1/60)
            try writer.push(self)
        }
        func waitFor(_ n:Int)throws {for _ in 0..<n {try step()}}
        func walk(_ x:Float,_ z:Float)throws {
            let p=room.point(x,z)
            for _ in 0..<256 where distance(g.state.pos,p)>0.17 {try step(p)}
            guard distance(g.state.pos,p)<0.32 else {throw GameError.message("Studio shot missed \(x), \(z)")}
        }
        func tap(_ button:PadButton,_ hold:Int=12)throws {try step(nil,button);try waitFor(hold)}
        try waitFor(27)
        try walk(-6.18,3.41)
        facing=room.yaw+2.09
        try walk(-6.18,-1.12)
        facing=room.yaw+1.02
        try walk(-2.91,-1.12)
        facing=room.yaw
        try walk(-1.22,-0.81)
        try waitFor(38)
        try tap(.south,64)
        guard g.mode == .desk else {throw GameError.message("Desk unavailable")}
        try tap(.right,6);try tap(.right,10);try tap(.south,28)
        try tap(.down,14);try tap(.r1,35)
        try tap(.down,9);try tap(.right,8);try tap(.right,11)
        try tap(.south,38);try tap(.down,12);try tap(.l1,104)
        try tap(.north,87)
        guard g.state.station==4 && g.state.cut != nil else {throw GameError.message("Recording lost")}
        facing=room.yaw-pi*0.5
        try walk(-6.18,-1.07)
        facing=room.yaw
        try waitFor(26)
        try walk(-6.18,9.56)
        try waitFor(74)
        try writer.close()
        log("PASS • On air • \(writer.count) frames, \(writer.fps) fps • entered Southwave, changed four channels, broadcast on 95.7 and walked out")
        try saveLog("studio-clip.txt")
    }
}
