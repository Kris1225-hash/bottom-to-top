import Foundation
import simd

/// A full day ticket, including the road legs, every stair, both
/// conversations, and the entire pursuit. No simulation ticks are spliced
/// out. --contact-sheet keeps just the slate frames for faster review.
extension QA {
    func sixReel()throws {
        s.start()
        g.automatic=false;g.routeEnabled=true
        s.ui.showHUD=true;s.ui.sony=false;s.ui.padActive=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        let sampled=opt.has("--contact-sheet")
        let silent=opt.has("--roll"),straight=opt.has("--straight")
        let run=DemoDrive(g,variant:silent ? .roll:straight ? .straight:.show)
        let normal = !silent && !straight
        let name=silent ? "Quiet on one":straight ? "No appointment":"Only two left"
        let writer=sampled ? nil:try ReelWriter(self,name)
        let dt:Float=1/60
        var driving=false,stills=0,subtitles=0,music=Set<Int>()
        var age=0,door=0,chair=0,talk=0,hand=0,seen=0
        var lastPage:DemoPage?,underCover=false
        var inspection=Set<Int>()
        var album=Set<String>()
        let begin=ProcessInfo.processInfo.systemUptime
        s.camera.cam=0;s.camera.recenter(g)
        log(name+" • "+r.device.name+" • "+s.ui.preset.name+" • 60 Hz controls")
        log("Continuous from the counter to the receipt. Views cut on the same game clock.")
        run.onEvent={ [weak self] line in self?.log(line) }
        g.event={ [weak self] line in
            if line.contains("chair caught") {chair=run.frames}
            self?.log("event \(run.frames) • "+line)
        }
        defer {g.event=nil;run.onEvent=nil}
        while !run.finished,run.issue==nil,run.frames<26000 {
            try autoreleasepool {
                let input=run.tick(g,dt)
                g.step(dt,input)
                let play=g.state
                let n=run.frames
                if driving != play.driving {
                    driving=play.driving;s.camera.recenter(g)
                    if play.car?.id==ComfortZone.Car.rooftop.rawValue {door=n}
                }
                if play.demoPage != lastPage {
                    lastPage=play.demoPage;age=0
                    if lastPage == .invitation {talk=n}
                    if lastPage == .offer {hand=n}
                } else {age+=1}
                if play.law.seen && !play.law.cops.isEmpty {seen+=1}
                if !driving && length_squared(play.velocity)>0.12 {
                    let turn=angle(play.yaw-s.camera.yaw)
                    s.camera.yaw=angle(s.camera.yaw+clamp(turn*0.147,-0.122,0.122))
                }
                let cabin=normal && ((3280...3670).contains(n) ||
                    door>0 && ((135...293).contains(n-door) || (898...1110).contains(n-door) || (1550...1837).contains(n-door)))
                let next=cabin ? 3:0
                if s.camera.cam != next {s.camera.cam=next;s.camera.recenter(g)}
                if cabin && door>0 && n-door<=293 {
                    let pan=Float(n-door-135)/158
                    let goal = -1.105 * ease(0,0.29,pan)*(1-ease(0.536,1,pan))
                    s.camera.spin(goal-s.camera.orbit,0,true)
                }
                s.ui.seconds+=dt
                let view=s.camera.update(g,dt)
                s.view=view
                if play.story?.nextLine != nil {subtitles+=1}
                if !sampled || n%15==0 {
                    let track=Mix(g,s.ui,s.view)
                    if track.keyGain>0 {music.insert(track.keyScene)}
                }
                if view.salesInsert,let d=play.demo,d.page==nil,d.stage != .settle {inspection.insert(Int(d.attention))}
                let chairClose=normal && (4850...5006).contains(n)
                if chairClose {
                    let p=MultiStorey.at(4.80,26.66)
                    let a=v3(p,MultiStorey.datum+1.396)
                    let aim=lerp(MultiStorey.at(2.1,32.7),play.pos,0.34)
                    s.view=Viewpoint(eye:a,target:v3(aim,MultiStorey.datum+1.751),fov:0.802)
                }
                let cover=chairClose || cabin
                let cut=cover != underCover || age==0
                underCover=cover
                if let writer {
                    try writer.push(self,cut,clean:chairClose)
                    if n%3000==0 {
                        log(String(format:"%d ticks • %.2f seconds on the Mac",n,ProcessInfo.processInfo.systemUptime-begin))
                    }
                } else {
                    let key:String?
                    if n==32 {key="counter"}
                    else if g.mode == .brief(ComfortZone.job) && n==111 {key="terms"}
                    else if play.demoPage == .cups {
                        switch age {
                        case 35:key="quick"
                        case 153:key="shuffle"
                        case 289:key="hands"
                        default:
                            if play.demo?.mugs.ready==true {key="guess"}
                            else if play.demo?.mugs.finished==true {key="keys"}
                            else {key=nil}
                        }
                    }
                    else if n==1795 {key="forecourt"}
                    else if n==2628 {key="loan"}
                    else if n==3470 {key="towards-h6"}
                    else if n==4640 {key="ticket"}
                    else if n==4882 {key="bar"}
                    else if chair>0 && n==chair+28 {key="flight"}
                    else if play.demoPage == .ledger && age==66 {key="tin"}
                    else if n==6020 {key="gate"}
                    else if n==6980 {key="stairs"}
                    else if n==8200 {key="roof"}
                    else if view.salesInsert,let d=play.demo,d.page==nil,d.stage != .settle,d.chime<1.43 {key="clue-"+String(Int(d.attention))}
                    else if talk>0 && n==talk+44 {key="invitation"}
                    else if door>0 && n==door+46 {key="cairn"}
                    else if door>0 && n==door+196 {key="passenger"}
                    else if door>0 && n==door+439 {key="descent"}
                    else if door>0 && n==door+978 {key="middle"}
                    else if door>0 && n==door+1662 {key="ground"}
                    else if run.chapter.hasPrefix("Imogen pays") {key="paid"}
                    else if g.state.law.level>0 && !g.state.law.cops.isEmpty {key="wanted"}
                    else if seen>55 && play.law.seen {key="spotted"}
                    else if play.demo?.stage == .choice && g.state.driving {key="lost"}
                    else if hand>0 && n==hand+42 {key="answer"}
                    else if hand>0 && n==hand+172 {key="answer-close"}
                    else if play.demo?.stage == .settle && (play.demo?.age ?? 0)>5.36 {key="parting"}
                    else if play.demo?.stage == .settle && (play.demo?.age ?? 0)>0.66 {key="signed"}
                    else if case .summary=g.mode {key="receipt"}
                    else {key=nil}
                    if let key,album.insert(key).inserted {
                        try snap("six-"+key)
                        stills+=1
                    }
                }
            }
        }
        if let issue=run.issue {throw GameError.message(issue)}
        guard run.finished,run.contacts==0,run.payment==1800,run.peak>0,run.patrol,
              g.state.escapes>0,g.state.demoBook?.deal == .pitch,g.state.demoBook?.tea==true,
              g.state.done.contains(19),g.state.law.level==0,chair>0,door>0,hand>0,
              inspection.isSuperset(of:[1,2,3]),!normal || (talk>0 && seen>0),
              !silent || (run.rollCleared && run.rollPeak<6.85),
              sampled || writer?.ticks==run.frames else {
            throw GameError.message("Incomplete continuous drive at \(run.frames) • \(run.contacts) contacts • inspection \(inspection) • chair \(chair) • \(seen) seen")
        }
        try writer?.close()
        log("PASS • \(run.frames) ticks • £1800 • Long Stay • \(run.peak) alerts • \(seen) ticks seen • \(run.contacts) contacts • \(run.remaining)s left")
        log("Proof • chair \(chair) • Imogen \(talk) • Cairn \(door) • handover \(hand) • \(subtitles) caption ticks • score modes \(music.sorted())")
        log("Media • \(stills) frames sampled • \(writer?.count ?? 0) movie frames • \((writer?.ticks ?? 0)*800) samples per channel")
        try saveLog("six.txt")
    }
}
