import Foundation
import simd

extension Jobs {
    static func airTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let bank=SaveBank(URL(fileURLWithPath:"Build/AirCheck",isDirectory:true))
        func make()->Game {
            let g=Game(c,bank)
            g.automatic=false
            return g
        }
        func use(_ g:Game,_ id:String) {
            let place=c.site(id)
            g.state.pos=place.interaction
            g.state.yaw=place.yaw
            g.action()
        }
        let booths=c.markers.filter{$0.callBox}
        print("Wick line •",booths.map(\.id).joined(separator:", "))
        check(booths.count==Catalog.phoneStops.count+1 && c.lookup["call/broadcast"] != nil,
              "all eleven red boxes exist including Wick")
        for site in booths {
            let g=make()
            use(g,site.id)
            check(g.mode == .call && c.clearForFoot(site.p,0.46) && g.closest?.id==site.id,"phone on foot at "+site.title)
            g.action()
            check(g.state.story?.consent==true && !g.state.liveLine && g.state.story?.tape.count==1,"the call at "+site.id+" needs corroboration")
            g.state.done=[4]
            check(g.state.liveLine && g.state.pitch(7).replies.count==3,"plates back up the caller at "+site.id)
            g.action();g.replyBy(1);g.action()
            check(!g.state.liveLine && g.state.story?.consent==false && g.state.pitch(7).replies.count==2,"privacy changes the available broadcast")
        }
        for c in contracts {
            let g=make(),scene=g.state.pitch(c.id)
            let job=ActiveJob(id:c.id,time:c.seconds)
            let lines=scene.replies.flatMap{[AirLine("jo",$0.jo),AirLine(scene.first.voice,$0.answer)]}
            let wrap=g.state.signOff(job,0)
            check(TapeCut(title:c.name,lines:[scene.first]+lines).valid && TapeCut(title:c.name,lines:wrap).valid &&
                  scene.replies.count==2 && Set(scene.replies.map(\.jo)).count==2,
                  "both replies and the receipt fit a saved conversation in "+c.name)
            for route in scene.replies.compactMap(\.via) {
                check(job.goals.contains(route),"dialogue selects a real first stop "+route)
            }
        }
        do {
            let g=make()
            use(g,"reel")
            g.replyBy(1);g.action()
            check(g.goal?.id=="eastTape" && g.state.job?.reply==1 && g.checkpoint?.story==nil,"the cliff reply plots the cliff route after taking a clean checkpoint")
            g.target(nil)
            let before=g.state.story?.remaining
            g.step(1/60,Control())
            check(g.state.story?.remaining != before && g.goal?.id=="westTape","changing the route preserves dialogue and advances the caption")
            try bank.save(g.state,g.checkpoint)
            let resumed=make();resumed.restore(try bank.load())
            check(resumed.state.story?.queue==g.state.story?.queue && resumed.goal?.id=="westTape" &&
                  resumed.state.story?.remaining==g.state.story?.remaining,"manual load resumes both a cut and a changed route")
            resumed.state.job?.time=0.001
            resumed.step(1/60,Control())
            check(resumed.mode == .failed("The clock ran out"),"a live dialogue never masks job failure")
            resumed.action()
            check(resumed.state.job?.reply==1 && resumed.goal?.id=="eastTape" && resumed.state.story?.tape.count==1,"retry keeps Jo’s reply without duplicating the cut")
            resumed.abandon()
            check(resumed.state.story==nil && resumed.state.job==nil && resumed.goal?.id=="reel","abandonment rolls back the conversation")
        }
        do {
            let g=make()
            use(g,"reel");g.action()
            use(g,"eastTape")
            check(g.mode == .summary(0,720) && g.state.done==[0] && g.state.story?.tape.last?.lines.count==3,"an unplanned alternate still gets the right fee and sign-off")
            g.action()
            let car=g.state.parked.removeFirst()
            g.enter(car)
            func beep(_ pressed:Bool,_ frames:Int) {
                var u=Control();u.horn=pressed
                for _ in 0..<frames {g.step(1/60,u)}
            }
            beep(true,95)
            check(g.state.story?.pips==0,"holding the horn never counts as two pips")
            beep(false,55);beep(true,1);beep(false,45);beep(true,1)
            check(g.state.story?.pips==1,"two deliberate pips when parked check in with the show")
        }
        for ending in Broadcast.allCases {
            let g=make()
            if ending == .collect {
                g.state.done=[8];use(g,"call/lizard");g.action()
            }
            use(g,"broadcast")
            g.replyBy(ending.rawValue);g.action()
            check(g.state.job?.reply==ending.rawValue && g.state.story?.ending==nil,"ending stays open until broadcast for "+ending.title)
            use(g,"fuse")
            try bank.save(g.state,g.checkpoint)
            let done=make();done.restore(try bank.load())
            use(done,"dial");use(done,"air")
            check(done.mode == .summary(7,2800) && done.state.story?.ending==ending &&
                  done.state.availableStations.contains(6) && done.state.station==0,"broadcast unlock and radio-off preference • "+ending.title)
            done.action();use(done,"end")
            check(done.state.reached && done.state.story?.tape.last?.lines.first==ending.coda,"coast book reflects "+ending.title)
            done.action();use(done,"call/lizard");done.replyBy(1);done.action()
            check(done.state.story?.ending==ending && done.state.validStory,"later calls preserve the original broadcast")
        }
        do {
            let g=make()
            var old=g.state
            old.revision=20;old.story=nil
            let booth=booths.first{$0.id != "call/lizard"}!
            old.pos=booth.p+dir(booth.yaw)*1.44
            try bank.save(old,old)
            g.restore(try bank.load())
            check(g.state.revision==Run.currentRevision && c.clearForFoot(g.state.pos,0.43) &&
                  g.checkpoint?.pos==g.state.pos,"rev 20 player and checkpoint both clear a new phone box")
            g.state.story=AirStory()
            g.state.job=ActiveJob(id:7,time:100,reply:2)
            check(!g.state.validStory,"forged live ending needs both the call and independent proof")
            g.state.job=nil
            for i in 0..<121 {g.logCut("Test \(i)",[AirLine("jo","Home safe \(i)")])}
            check(g.state.story?.tape.count==96 && g.state.story?.queue.count==10 && g.state.validStory,"playback and transcript have independent bounded sizes")
            g.state.story?.queue=[AirLine("missing","Invalid")]
            check(!g.state.validStory,"unknown speakers rejected by the road book reader")
        }
    }
}
