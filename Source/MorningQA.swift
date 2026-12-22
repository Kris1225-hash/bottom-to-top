import Foundation
import simd

extension QA {
    func morningJourney()throws {
        let which=opt.read("--take","stood")
        let list=MorningTake.Choice.allCases.filter{which=="all" || which==$0.rawValue}
        guard !list.isEmpty else {throw GameError.message("Unknown Wick take")}
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        for choice in list {
            s.start(morning:true);g.automatic=false
            let dt:Float=1/60
            var run=MorningTake(choice)
            run.reload=opt.has("--reload") || which=="all"
            let script:[(Float,String)]=[(0.5,"wick"),(3.6,"sleep"),(5.94,"glove"),(8.97,"title"),(9.86,"boot"),(10.26,"out"),(10.83,"feet"),(11.32,"wobble"),(12.31,"over"),(14.88,"seat"),(19.22,"rain"),(25.76,"please")]
            let after:[(Float,String)]=[(-0.63,"ready"),(0.24,"flash"),(1.68,"again"),(4.7,"down"),(9.7,"trailer"),(11.27,"boat"),(18.68,"prints"),(26.58,"quiet"),(32.84,"comb"),(35.7,"photo"),(44.32,"sign"),(49.56,"run"),(52.65,"service"),(60.19,"fare"),(63.97,"signoff"),(64.8,"pips"),(70.08,"away")]
            var seen=Set<String>()
            let film=opt.has("--clip") ? try ReelWriter(self,"Wick in February"):nil
            while !run.finished && run.issue==nil {
                let input=run.input(g)
                g.step(dt,input);s.ui.seconds+=dt;s.view=s.camera.update(g,dt)
                guard let p=g.state.morning else {break}
                if let film {
                    if p.f<74 {try autoreleasepool {try film.push(self,run.tick==1)}}
                } else if !opt.has("--fast") && (which != "all" || choice == .stood) {
                    let events=p.clock<26 ? script:after
                    let local=p.clock<26 ? p.clock:p.f
                    for (mark,name) in events where abs(local-mark)<dt && seen.insert(name).inserted {
                        try autoreleasepool {try snap(choice.rawValue+"-"+name)}
                    }
                }
            }
            try film?.close()
            guard run.finished,run.issue==nil,let record=g.state.february else {
                throw GameError.message("Wick • "+choice.rawValue+" • "+(run.issue ?? "lost scene"))
            }
            log("PASS • "+choice.rawValue+" • "+record.shot.rawValue+" • \(run.tick) ticks, \(run.saves) resumes, \(g.state.contacts) contacts")
            try saveLog("february.txt")
        }
    }
}
