import Foundation
import simd

extension Jobs {
    /// Use the normal action and car controls. Fixture moves only replace
    /// the long walks, the pursuit escape and the approaches to the hall.
    static func boxTests(_ c:Catalog,_ fixture:(Int)->Game,_ check:(Bool,String)->Void)throws {
        typealias P=Platers
        typealias T=TramWorks
        let dt:Float=1/60
        let duration=contracts[P.job].seconds
        let directory=URL(fileURLWithPath:"Build/BoxQA-"+UUID().uuidString,isDirectory:true)
        defer { try? FileManager.default.removeItem(at:directory) }

        func archive(_ g:Game,_ key:String)throws->Archive {
            let bank=SaveBank(directory.appendingPathComponent(key,isDirectory:true))
            try bank.save(g.state,g.checkpoint)
            do {return try bank.load()}
            catch {print("Box office archive rejected at fixture:",key);throw error}
        }
        func reject(_ run:Run,_ checkpoint:Run?,_ name:String)throws {
            let bank=SaveBank(directory.appendingPathComponent(name,isDirectory:true))
            try bank.save(run,checkpoint)
            check((try? bank.load())==nil,"Box office rejects "+name)
        }
        func place(_ g:Game,_ p:V2,yaw:Float?=nil) {
            g.state.pos=p;g.state.speed=0;g.state.slide=0;g.state.velocity = .zero
            let heading=yaw ?? g.state.yaw
            g.state.yaw=heading
            g.state.car?.p=p;g.state.car?.yaw=heading
            g.refresh()
        }
        func walkUp(_ g:Game,_ site:String) { place(g,c.site(site).p);g.action() }
        func start(_ g:Game,reply:Int=0) {
            place(g,P.meet);g.action()
            check(g.mode == .brief(P.job) && g.conversation?.replies.count==2,"Box office Senga offers two replies")
            if reply != 0 { g.replyBy(reply) }
            g.action()
            check(g.state.boxOffice?.stage == .yard && g.state.job?.reply==reply &&
                  g.checkpoint?.job==nil && g.state.job?.time==duration,
                  "Box office accepts with checkpoint, chosen reply and full clock")
        }
        func ticks(_ g:Game,_ count:Int,_ input:Control=Control()) {
            for _ in 0..<count {g.step(dt,input)}
        }
        @discardableResult
        func until(_ g:Game,_ max:Int,_ goal:()->Bool,_ input:()->Control={Control()}) -> Bool {
            for _ in 0..<max {
                if goal() {return true}
                if g.mode != .street {break}
                g.step(dt,input())
            }
            return goal()
        }
        // Song-clock ticks call the same job update and dialogue functions
        // as Game.step. There is no audio device in the CPU harness.
        func gigUntil(_ g:Game,_ max:Int,_ goal:()->Bool) -> Bool {
            for _ in 0..<max {
                if goal() {return true}
                if g.mode != .street {break}
                g.updateJob(dt);g.tickAir(dt,Control())
            }
            return goal()
        }
        func enterYard(_ g:Game,front:Bool)throws {
            let leaf=front ? T.south:T.north
            let other=front ? T.north:T.south
            let inside=front ? T.at(-18.48,-30.7):T.at(21.74,30.5)
            let slit=leaf.p+V2(0.73,0)
            check(length(T.pushes(g.state.boxOffice,slit,0.37))>0.30 &&
                  length(T.pushes(g.state.boxOffice,T.roll.p,0.93))>0.9 &&
                  length(T.pushes(g.state.boxOffice,T.side.p,0.93))>0.9,
                  "Box office starts with all vehicle shutters and the selected wicket shut")
            place(g,inside);g.action()
            check(g.state.boxOffice?.stage == .yard,"Box office wrong side of wicket cannot operate the release")
            place(g,T.axle+V2(1.8,0));g.toggleVehicle()
            check(!g.state.driving && g.state.boxOffice?.stage == .yard,"Box office taxi stays locked before the release")
            walkUp(g,front ? P.front:P.arch)
            ticks(g,30)
            check(g.state.boxOffice?.front==front && g.state.boxOffice?.stage == .inside &&
                  (g.state.boxOffice?.entry ?? 0)>0 && (g.state.boxOffice?.entry ?? 1)<1,
                  "Box office selected wicket animates after the outside interaction")
            let stage=try archive(g,"moving wicket \(front)-\(g.state.boxOffice?.reunion==true)")
            check(stage.run.boxOffice?.entry==g.state.boxOffice?.entry &&
                  stage.run.boxOffice?.front==front && stage.run.boxOffice?.stage == .inside,
                  "Box office partially open wicket is saved with its direction and progress")
            ticks(g,58)
            check(g.state.boxOffice?.entry==1 && length(T.pushes(g.state.boxOffice,slit,0.37))<0.02 &&
                  length(T.pushes(g.state.boxOffice,other.p+V2(0.73,0),0.37))>0.30 &&
                  g.state.boxOffice?.shutters==0 && g.state.job?.time==duration,
                  "Box office only the chosen wicket clears and the clock holds")
            place(g,T.van+V2(0,1.6));g.toggleVehicle()
            check(!g.state.driving && g.state.boxOffice?.stage == .inside,"Box office van on the cross slide has no keys")
            place(g,T.axle+V2(1.8,0));g.toggleVehicle()
            ticks(g,145,Control(horn:true))
            check(g.state.car?.id==P.cabID && g.state.boxOffice?.stage == .cab &&
                  g.state.boxOffice?.shutters==1 && g.state.job?.time==duration &&
                  length(T.pushes(g.state.boxOffice,T.side.p,0.93))<0.02 &&
                  length(T.pushes(g.state.boxOffice,T.roll.p,0.93))<0.02,
                  "Box office boarding opens both vehicle shutters; stationary cab and horn leave clock stopped")
        }
        func escape(_ g:Game,front:Bool,shunt:Bool)throws {
            let key="\(front)-\(shunt)-\(g.state.boxOffice?.reunion==true)"
            if shunt {
                let hit=until(g,500,{g.state.boxOffice?.sliding==true}) {
                    Control(gas:clamp((2.85-g.state.speed)*0.65,0,0.8))
                }
                let hitPose=g.state.pos
                check(hit && abs(hitPose.y-T.axle.y+5.125)<0.012 && g.state.boxOffice?.wheelClock==true,
                      "Box office real pedal and bumper contact start the cross slide and clock")
                ticks(g,48)
                let travel=g.state.boxOffice?.travel ?? -1
                let van=g.state.parked.first{$0.id==P.truckID}
                check(travel>0.25 && travel<0.65 &&
                      abs((van?.p.x ?? 0)-T.van.x-T.open*ease(0,1,travel))<0.004 &&
                      distance(hitPose,g.state.pos)<0.01,"Box office Parcel translates on the cross slide while cab is held")
                let resume=fixture(P.job)
                resume.restore(try archive(g,"moving cross slide "+key))
                ticks(g,12);ticks(resume,12)
                check(resume.state.boxOffice?.travel==g.state.boxOffice?.travel &&
                      resume.state.parked.first{$0.id==P.truckID}?.p==g.state.parked.first{$0.id==P.truckID}?.p,
                      "Box office cross slide resumes at the exact saved phase")
                let cleared=until(g,130,{g.state.boxOffice?.shoved==true})
                check(cleared && g.state.parked.first{$0.id==P.truckID}?.p==T.van+V2(T.open,0),
                      "Box office cross slide latches at full travel")
            } else {
                g.action();g.action()
                check(g.state.boxOffice?.spinning==true && g.state.boxOffice?.rotating==false &&
                      g.state.boxOffice?.wheelClock==true,"Box office turntable starts clock and rejects an early notch press")
                let ready=until(g,200,{abs((g.state.boxOffice?.turn ?? 0)-pi/2)<0.115})
                g.action();ticks(g,1)
                let resume=fixture(P.job)
                resume.restore(try archive(g,"moving turntable "+key))
                ticks(g,12);ticks(resume,12)
                check(resume.state.boxOffice?.turn==g.state.boxOffice?.turn &&
                      resume.state.yaw==g.state.yaw && resume.state.pos==g.state.pos,
                      "Box office turntable resumes at the exact saved angle")
                let settled=until(g,80,{g.state.boxOffice?.turned==true})
                check(ready && settled && g.state.pos==T.axle && abs(angle(g.state.yaw-pi/2))<0.005 &&
                      g.state.parked.first{$0.id==P.truckID}?.p==T.van,
                      "Box office notch settles east and leaves Parcel unmoved")
            }
            let out=until(g,1500,{g.state.boxOffice?.stage == .run}) {
                Control(gas:clamp((5-g.state.speed)*0.55,0,0.86))
            }
            let heat=(shunt ? 1:0)+(front ? 1:0)+1
            let bonus=(shunt ? 0:160)+(front ? 0:90)
            check(out && g.state.law.level==heat && g.state.job?.bonus==bonus &&
                  (g.state.job?.time ?? duration)<duration,
                  "Box office actual yard exit starts route-specific pursuit and bonus")
        }
        func parkAndRead(_ g:Game,reunion:Bool) {
            place(g,P.parked,yaw:pi);g.toggleVehicle()
            check(g.state.driving && g.state.boxOffice?.stage == .run,"Box office refuses a hot delivery inside the tape")
            g.state.law=Law()
            place(g,P.parked+V2(0,9),yaw:pi);g.toggleVehicle()
            check(g.state.driving,"Box office refuses parking outside the tape")
            place(g,P.parked,yaw:pi);g.toggleVehicle()
            let deliveryTime=g.state.job?.time
            check(!g.state.driving && g.state.boxOffice?.stage == .passenger &&
                  g.state.redCab?.p==P.parked,"Box office clean, stopped cab parks in tape and keeps rear-door objective")
            ticks(g,142)
            place(g,P.parked+V2(-1.60,0.815));g.action()
            check(g.state.boxOffice?.stage == .passenger,"Box office excludes the wrong side of the rear seat")
            place(g,P.rearDoor(P.parked,pi));g.action()
            check(g.state.boxOffice?.stage == .pages && g.state.job?.time==deliveryTime,
                  "Box office left rear door opens ledger and getaway clock stops")
            g.action()
            check(g.state.boxOffice?.page==0,"Box office ledger ignores immediate double press")
            for page in 1...(reunion ? 1:3) {
                ticks(g,23);g.action()
                check(g.state.boxOffice?.page==page,"Box office reads docket page \(page)")
            }
            ticks(g,23);g.action()
            check(g.state.boxOffice?.stage == .hall,"Box office leaves the ledger to enter the hall")
            place(g,P.mix);ticks(g,1);g.action()
            let desk=g.state.pos
            ticks(g,5,Control(gas:1,movement:V2(1,1)))
            check(g.state.boxOffice?.stage == .check && g.state.atGig && g.state.pos==desk,
                  "Box office enters soundcheck and locks movement at the desk")
        }

        func song(_ g:Game,encore:Bool,hits:Int,inspectSave:Bool=false)throws {
            g.deskButton("return")
            check(g.state.boxOffice?.panel.encore==encore && g.state.boxOffice?.stage == .song,
                  "Box office \(encore ? "encore":"song") starts on the active desk")
            let chart=encore ? HallDesk.extra:HallDesk.song
            g.deskButton("1")
            check(g.state.boxOffice?.panel.hits==0,"Box office punches cannot skip count-in")
            for (index,cue) in chart.prefix(hits).enumerated() {
                let ready=gigUntil(g,12_000){(g.state.boxOffice?.panel.beat ?? -9)>=cue.beat-0.08}
                let before=g.state.boxOffice?.panel.channels ?? -1
                if index==0 {
                    g.deskButton("left")
                    g.deskButton("right")
                    let cursor=g.state.boxOffice?.panel.cursor ?? 0
                    for _ in 0..<((cue.lane-cursor+4)%4) {g.deskButton("right")}
                    g.action()
                } else {g.deskButton(String(cue.lane+1))}
                let after=cue.up ? before | cue.mask:before & ~cue.mask
                check(ready && g.state.boxOffice?.panel.hits==index+1 &&
                      g.state.boxOffice?.panel.onBeat==index+1 &&
                      g.state.boxOffice?.panel.channels==after && g.slipwaySet?.channels==after,
                      "Box office on-time cue \(index+1) changes the actual mix")
                if inspectSave && index==1 {
                    let resume=fixture(P.job)
                    let saved=try archive(g,"mid song \(encore)")
                    resume.restore(saved)
                    check(resume.state.boxOffice?.panel==g.state.boxOffice?.panel &&
                          resume.slipwaySet?.channels==after &&
                          resume.slipwaySet?.startBeat==g.state.boxOffice?.panel.beat,
                          "Box office song disk restore seeks to the saved beat and track state")
                    for _ in 0..<35 {
                        g.updateJob(dt);g.tickAir(dt,Control())
                        resume.updateJob(dt);resume.tickAir(dt,Control())
                    }
                    check(g.state.boxOffice?.panel==resume.state.boxOffice?.panel,
                          "Box office resumed beat advances exactly like uninterrupted playback")
                }
            }
            let end=gigUntil(g,12_000){g.state.boxOffice?.stage == .breaktime}
            // Leave a finished ticket with the mixer until it has rendered
            // the last allowed sample, even when the game clock runs ahead.
            check(end && g.state.boxOffice?.panel.hits==hits && g.state.boxOffice?.panel.end==true && g.slipwaySet != nil,
                  "Box office finishes the set with exact player-hit count")
            _=gigUntil(g,33){(g.state.boxOffice?.age ?? 0)>0.47}
        }
        func receipt(_ g:Game,loud:Bool,reunion:Bool,score:Int,payout:Int)throws {
            let choiceArrived=gigUntil(g,9500){
                g.state.boxOffice?.stage == (reunion ? .answer:.decision)
            }
            check(choiceArrived,"Box office reaches "+(reunion ? "the returning announcement":"the first announcement choice"))
            if !reunion {
                if loud {
                    let quiet=fixture(P.job)
                    quiet.restore(try archive(g,"unanswered choice"))
                    let settled=gigUntil(quiet,850){quiet.state.boxOffice?.stage == .answer}
                    check(settled && quiet.state.boxOffice?.loud==false,
                          "Box office expires an unanswered announcement choice to quiet")
                }
                g.deskButton(loud ? "left":"right")
                g.deskButton("return")
                check(g.state.boxOffice?.stage == .decision,"Box office decision has a short input debounce")
                _=gigUntil(g,23){(g.state.boxOffice?.age ?? 0)>0.24}
                g.action()
            }
            check(g.state.boxOffice?.loud==loud && g.state.boxOffice?.stage == .answer,
                  "Box office confirms the authored "+(loud ? "loud":"quiet")+" outcome")
            let done=gigUntil(g,9500){g.state.boxOffice?.stage == .window}
            let cash=g.state.cash
            walkUp(g,P.window)
            check(done && g.mode == .summary(P.job,payout) && g.state.cash-cash==payout &&
                  g.state.done.filter{$0==P.job}.count==1 &&
                  g.state.hallBook?.hits==score && g.state.hallBook?.loud==loud &&
                  g.state.parked.contains{$0.id==P.cabID} && !g.state.parked.contains{$0.id==P.truckID} &&
                  g.state.slipwayOpen==true && g.state.station==SlipwayRadio.dial,
                  "Box office pays £\(payout), keeps the cab and unlocks Slipway 98.5")
            let disk=try archive(g,reunion ? "reunion settlement \(loud)":"settlement \(loud)")
            check(disk.run.hallBook==g.state.hallBook && disk.run.cash==g.state.cash &&
                  disk.run.job==nil && disk.checkpoint==nil,"Box office settlement survives archive reload")
        }

        var pedal=HallDesk()
        _=pedal.advance(to:5,dt:dt)
        check(!pedal.punch(0) && pedal.feedback=="Wait for the count" && pedal.hits==0,
              "Box office an early punch asks the player to wait without scoring")
        _=pedal.advance(to:16,dt:dt)
        check(!pedal.punch(1) && pedal.mistakes==1 && pedal.channels==2 &&
              pedal.feedback=="Other channel","Box office a wrong lane changes its track, records a mistake and scores no hit")
        _=pedal.advance(to:20.1,dt:dt)
        check(pedal.hits==0 && pedal.channels==3 && pedal.feedback=="Covered by the band",
              "Box office missed entrance is covered after one bar without being scored")

        let blocked=fixture(P.job)
        blocked.state.parked.append(Parked(id:9801,p:T.axle,yaw:0,model:.hatch,color:0x951734))
        place(blocked,P.meet);blocked.action();blocked.action()
        check(blocked.state.boxOffice==nil && blocked.checkpoint==nil &&
              blocked.state.parked.contains{$0.id==9801},"Box office acceptance preserves a conflicting player car")

        let front=fixture(P.job)
        start(front,reply:1)
        let yard=try archive(front,"outside before entry")
        check(yard.run.boxOffice?.stage == .yard && yard.run.redCab?.p==T.axle,
              "Box office initial yard and vehicles are readable from disk")
        try reject(yard.run,nil,"missing Senga checkpoint")
        var bad=yard.run
        bad.job?.stage=BoxStage.pages.rawValue
        try reject(bad,yard.checkpoint,"contradictory live stage")
        bad=yard.run;bad.job?.time=duration+1
        try reject(bad,yard.checkpoint,"oversized getaway timer")
        bad=yard.run;bad.job?.boxOffice?.front=false
        try reject(bad,yard.checkpoint,"selected wicket before release")
        bad=yard.run;bad.parked.removeAll{$0.id==P.truckID}
        try reject(bad,yard.checkpoint,"missing Parcel")
        bad=yard.run;bad.parked.append(yard.run.redCab!)
        try reject(bad,yard.checkpoint,"duplicate cab")
        bad=yard.run;bad.job?.boxOffice?.turned=true;bad.job?.boxOffice?.shoved=true
        try reject(bad,yard.checkpoint,"simultaneous shunt and turn")
        bad=yard.run;bad.job?.boxOffice?.panel.cursor=8
        try reject(bad,yard.checkpoint,"out-of-range desk cursor")
        bad=yard.run;bad.job?.plan = -1
        try reject(bad,yard.checkpoint,"negative objective plan")
        bad=yard.run;bad.job?.reply=2
        try reject(bad,yard.checkpoint,"invalid Senga reply")

        try enterYard(front,front:true)
        try escape(front,front:true,shunt:true)
        let escapeDisk=try archive(front,"front getaway")
        check(escapeDisk.run.boxOffice?.shoved==true && escapeDisk.run.law.level==3,
              "Box office getaway archive remembers shunt and pursuit")
        let failed=fixture(P.job);failed.restore(escapeDisk)
        failed.state.job?.time=0.01
        ticks(failed,1)
        if case .failed(let reason)=failed.mode {
            check(reason.contains("Empty house"),"Box office real getaway timeout fails with the empty-house line")
        } else {check(false,"Box office getaway timeout")}
        failed.action()
        check(failed.mode == .street && failed.state.pos==T.axle && failed.state.boxOffice?.stage == .cab &&
              failed.state.boxOffice?.retries==1 && failed.state.boxOffice?.front==true &&
              failed.state.boxOffice?.wheelClock==false && failed.state.job?.time==duration &&
              failed.state.car?.hp==100 && failed.state.law.level==0 &&
              failed.state.parked.first{$0.id==P.truckID}?.p==T.van,
              "Box office retry restages a fresh cab and retains selected approach")
        failed.abandon()
        check(failed.state.job==nil && failed.state.redCab==nil && failed.state.pos==P.meet &&
              failed.state.cash==yard.checkpoint?.cash && failed.state.law.level==0 && failed.checkpoint==nil,
              "Box office abandon restores the original meeting and removes staged vehicles")

        parkAndRead(front,reunion:false)
        try song(front,encore:false,hits:7,inspectSave:true)
        try song(front,encore:true,hits:4,inspectSave:true)
        try receipt(front,loud:true,reunion:false,score:11,payout:1865)

        let loudRepeat=fixture(P.job)
        loudRepeat.restore(try archive(front,"loud return"))
        start(loudRepeat)
        check(loudRepeat.state.boxOffice?.prior.loud==true,"Box office loud return uses the persisted diary")
        try enterYard(loudRepeat,front:true)
        try escape(loudRepeat,front:true,shunt:false)
        parkAndRead(loudRepeat,reunion:true)
        try song(loudRepeat,encore:false,hits:5)
        try song(loudRepeat,encore:true,hits:4)
        try receipt(loudRepeat,loud:true,reunion:true,score:9,payout:1955)
        check(loudRepeat.state.hallBook?.gigs==2 && loudRepeat.state.hallBook?.best==11 &&
              loudRepeat.state.hallBook?.hits==9,
              "Box office lower reprise score updates last score without reducing the personal best")

        let back=fixture(P.job)
        start(back);try enterYard(back,front:false);try escape(back,front:false,shunt:false)
        parkAndRead(back,reunion:false)
        for failures in 1...3 {
            try song(back,encore:false,hits:0)
            check(back.state.boxOffice?.attempts==failures &&
                  back.state.boxOffice?.needed==(failures<3 ? 5:3) &&
                  back.state.boxOffice?.firstHits==0 &&
                  back.state.boxOffice?.seen.contains(failures==1 ? "mix/again":failures==2 ? "mix/again/two":"mix/again/three")==true,
                  "Box office band failure \(failures) has distinct dialogue and correct retry threshold")
        }
        check(back.state.boxOffice?.seen.contains("mix/mercy")==true,"Box office third failure explains the easier set")
        try song(back,encore:false,hits:3)
        try song(back,encore:true,hits:4)
        try receipt(back,loud:false,reunion:false,score:7,payout:1975)

        back.action()
        let loanPosition=P.loan+V2(-1.7,5.7)
        if let i=back.state.parked.firstIndex(where:{$0.id==P.loanID}) {
            back.state.parked[i].p=loanPosition
            back.state.parked[i].hp=74
            back.state.parked[i].color=0x3b4296
        }
        start(back,reply:1)
        let loans=back.state.parked.filter{$0.id==P.loanID}
        check(back.state.boxOffice?.reunion==true && back.state.boxOffice?.prior.loud==false &&
              loans.count==1 && loans.first?.p==loanPosition && loans.first?.hp==74 &&
              loans.first?.color==0x3b4296,
              "Box office quieter return uses the diary and does not clone the loan Midge")
        try enterYard(back,front:false);try escape(back,front:false,shunt:true)
        parkAndRead(back,reunion:true)
        try song(back,encore:false,hits:7)
        try song(back,encore:true,hits:4)
        try receipt(back,loud:false,reunion:true,score:11,payout:1955)
        check(back.state.hallBook?.gigs==2 && back.state.hallBook?.best==11 &&
              back.state.hallBook?.loud==false,"Box office repeat increments gigs and best without changing the first choice")
    }
}
