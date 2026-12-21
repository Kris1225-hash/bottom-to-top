import Foundation
import simd

extension QA {
    // A short edit with explicit cuts between locations. The uncut
    // input-driver runs for both route choices live in the job tests.
    func fieldRecording()throws {
        s.start()
        s.ui.quality=clamp(opt.int("--quality",3),0,s.ui.supportsRT ? 3:2)
        let writer=opt.has("--movie") ? try ReelWriter(self,"Iron and bronze"):nil
        let saved=g.state.cash
        var ticks=0,cut=true
        func tick(_ held:Set<PadButton>=[],_ input:V2 = .zero)throws {
            s.pollPad(PadSample(kind:"DualSense",left:input,held:held),1/60)
            s.update(1/60)
            if let writer {try writer.push(self,cut)}
            else if cut || ticks%4==0 {_=try frame(sync:cut)}
            ticks+=1;cut=false
        }
        func hold(_ count:Int)throws {for _ in 0..<count {try tick()}}
        func tap(_ key:PadButton,_ count:Int=1,_ pause:Int=2)throws {
            for _ in 0..<count {try tick([key]);try hold(pause)}
        }
        func location(_ p:V2,_ yaw:Float,_ hour:Float)throws {
            g.state.pos=p;g.state.velocity = .zero;g.state.yaw=yaw
            g.state.hours=hour;g.resetScene();g.showIntro=0;s.lastPose=nil;s.time=0
            s.camera.recenter(g);cut=true
            try tick()
        }
        func check(_ pass:Bool,_ note:String)throws {
            if !pass {throw GameError.message("Location QA • \(note) at \(g.state.pos) • \(g.mode) • \(g.notice)")}
        }
        let contact=g.catalog.site("fieldwork")
        try location(contact.interaction,contact.yaw,15.6)
        try hold(22);try tap(.south)
        try check(g.mode == .brief(10),"acceptance")
        try snap("00-brief")
        try hold(130);try tap(.south);try hold(34)
        try check(g.state.job?.id==10,"job")
        for (i,id) in ["iron","bronze"].enumerated() {
            let m=g.catalog.site(id),iron=i==0
            try location(m.interaction,m.yaw,iron ? 13.61:16.74)
            try hold(38)
            try snap(id+"-street")
            try tap(.south);try hold(27)
            try check(g.mode == .field && g.recorder?.site.id==id,"open \(id)")
            try snap(id+"-monitor")
            try tap(iron ? .left:.right,iron ? 10:12,4)
            try tap(iron ? .up:.down,2,8);try hold(26)
            try check(g.recorder?.centered==true && g.recorder?.balanced==true,"aim and level \(id)")
            try tap(.south);try hold(79)
            try snap(id+"-take")
            if iron && writer==nil {
                // A disconnected active pad must not ruin a good take.
                let time=g.state.job?.time,elapsed=g.recorder?.elapsed
                s.pollPad(nil,1/60)
                try check(s.ui.page == .pause && !s.ui.pauseItems(g).contains("Return to road"),"monitor paused")
                s.press("m");s.press("o")
                for _ in 0..<28 {s.update(0.1)}
                try check(s.ui.page == .pause && g.state.job?.time==time && g.recorder?.elapsed==elapsed &&
                          Mix(g,s.ui).held,"frozen take and contract")
                try tap(.south)
                try check(s.ui.page == .play && g.recorder?.rolling==true,"resume recording")
            }
            try hold(133)
            try check(g.recorder==nil && g.state.job?.bits==(iron ? 1:3),"save \(id)")
            if iron && writer==nil {
                s.press("k")
                let a=try g.saves.load()
                s.start(a)
                try check(g.goal?.id=="bronze" && g.checkpoint != nil,"restore part way through")
            }
            let hits=iron ? g.state.job?.iron:g.state.job?.bronze
            try check((hits?.count ?? 0)>=2,"usable hits")
            log("Captured \(id) • £\(g.state.job?.bonus ?? 0) bonus at \(ticks)")
        }
        let room=try require(g.catalog.studios.first{$0.id=="tideStudio"},"No studio")
        try location(room.point(-6.18,7.5),room.yaw+pi,17.13)
        func walk(_ x:Float,_ z:Float)throws {
            let dest=room.point(x,z)
            for _ in 0..<250 where distance(g.state.pos,dest)>0.08 {
                let d=dest-g.state.pos,f=dir(s.camera.yaw)
                let stick=unit(d)*min(1,length(d)*1.89)
                try tick([],V2(dot(stick,right(f)),dot(stick,f)))
            }
            try hold(9)
            try check(distance(g.state.pos,dest)<0.23,"studio entry")
        }
        try walk(-6.18,-0.99)
        s.camera.yaw=room.yaw+pi/2
        try walk(-1.3,-0.99)
        s.camera.yaw=room.yaw
        try hold(21);try tap(.south);try hold(24)
        try check(g.cuttingIdent,"mix")
        if writer==nil {
            let notes=g.desk?.notes
            try tap(.menu)
            let time=g.state.job?.time,beat=g.desk?.time
            try hold(64)
            try check(s.ui.page == .pause && g.state.job?.time==time && g.desk?.time==beat && Mix(g,s.ui).held,
                      "paused mix and timer")
            try tap(.south)
            try check(g.desk?.notes==notes && g.cuttingIdent && s.ui.page == .play,"resume in place")
            try tap(.north)
            try check(g.cuttingIdent && g.desk?.error.isEmpty==false,"empty edit rejected")
        }
        try tap(.down);try tap(.right,2,6);try tap(.south);try hold(52)
        try tap(.down,2,7);try tap(.right,4,6);try tap(.south)
        try hold(68);try snap("tide-mix");try hold(65)
        try tap(.north);try hold(43)
        try check(g.state.done.contains(10) && g.state.station==4 && g.state.cut?.field==true,"broadcast")
        try check(g.state.cash-saved==2260,"£1650 job + £360 clean takes + £250 first track")
        try snap("on-air")
        try hold(55);try tap(.south);try hold(60)
        try writer?.close()
        if writer==nil {
            s.press("k")
            let archive=try g.saves.load()
            s.start(archive);try tick();try tap(.south)
            try check(g.desk?.unlocked==true && g.desk?.notes.field==true,"restore new kit")
            try tap(.r3);try check(g.desk?.notes.field != true,"standard kit")
            try tap(.r3);try check(g.desk?.notes.field==true,"found kit")
            try tap(.east);try check(g.mode == .street && g.state.cut?.field==true,"discard")
        }
        log("PASS • \(ticks) simulated DualSense frames • location cuts • desk reached on foot • \(g.state.cash-saved) paid")
        try saveLog("fieldwork.txt")
    }
}
