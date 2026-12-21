import Foundation
import simd

extension Jobs {
    static func recoveryTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let w=c.world,bay=c.haul
        check(!c.clear(bay.at(-8.86,-1.49),bay.at(-8.86,5.48)),"The day office blocks a sighting through its walls")
        check(c.clear(bay.at(-6.54,-1.49),bay.at(-6.54,5.48)),"The path past the hatch is in view")
        let root=URL(fileURLWithPath:"Build/Double-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:root)}
        var older=Run(c)
        older.revision=21
        older.pos=bay.at(-8.84,2.32)
        let visitor=Game(c,SaveBank(root))
        visitor.restore(Archive(run:older,checkpoint:older,saved:Date()))
        check(distance(visitor.state.pos,older.pos)>1 && visitor.state.pos==visitor.checkpoint?.pos &&
              c.clearForFoot(visitor.state.pos,0.4),"Previous saves and checkpoints can no longer open inside the day office")
        func setup()->Game {
            let g=Game(c,SaveBank(root.appendingPathComponent(UUID().uuidString,isDirectory:true)))
            g.fresh();g.automatic=false;g.state.pos=c.site(Vane.start).p;g.refresh()
            return g
        }
        func roll(_ g:Game,_ count:Int=1) {
            for _ in 0..<count where g.mode == .street {g.step(1/60,Control())}
        }
        func there(_ g:Game,_ p:V2) {g.state.pos=p;g.state.velocity = .zero;g.refresh()}
        func failed(_ g:Game)->Bool {if case .failed=g.mode {return true};return false}
        func yard()->Game {
            let g=setup()
            g.startJob(Vane.job)
            g.state.job?.tail=Tail(step:.choose,metres:bay.metres,followed:38)
            there(g,c.site(Vane.winch).p)
            return g
        }
        // Positive tests drive actual controls, door transfers and patrols.
        for (i,via) in [[],["v5h8s","park0","park3"],[],["v7h8s","canal0","canal3"]].enumerated() {
            let g=setup(),loud=i>0,cash=g.state.cash
            let road=RoadTest.doubleParked(g,loud,via:via)
            let description=["dispatch copy","Midge via Saxon and V4","Midge via V6","Midge via V7 and canal"][i]
            var steps=Set<Int>(),pages=Set<Int>(),seen=0,exposure:Float=0,furthest:Float=0
            var previous=g.state.pos,tailLocked=true,loads=0,solid=true
            g.event={if $0=="resumed" {loads+=1}}
            while !road.finished && road.issue==nil && road.frames<19000 {
                let move=road.tick(g)
                if road.finished || road.issue != nil {break}
                let before=g.state.pos,time=g.state.job?.time,page=g.state.tow?.page
                g.step(1/60,move)
                if let t=g.state.tow {
                    steps.insert(t.step.rawValue);exposure=max(exposure,t.exposure)
                    if let page {
                        pages.insert(page)
                        tailLocked=tailLocked && before==g.state.pos && g.state.job?.time==time
                    }
                    if t.unloaded && g.state.doubleCar?.id != Vane.clone {solid=false}
                    if let truck=g.transporter {
                        if length_squared(g.haulingObstacle(truck.p,0.4))<0.01 {solid=false}
                    }
                }
                seen=max(seen,g.state.law.level)
                furthest=max(furthest,distance(g.state.pos,previous));previous=g.state.pos
            }
            let label=description+" • "+String(road.frames)+" ticks"
            check(road.finished && road.issue==nil && g.mode == .street && g.state.done.contains(Vane.job),
                  label+" • delivered "+(road.issue ?? ""))
            check(g.state.proof && g.state.validStory && g.state.hasBreakers && g.state.cash==cash+Vane.fee+(loud ? Vane.reward:0),
                  description+" • earns the correct fee, evidence and station")
            check(pages.count==Vane.slipText.count && tailLocked && solid && furthest<5 && exposure<1,
                  description+" • one continuous trip, solid truck, inspection holds the clock")
            check(g.state.car==nil && g.state.doubleCar==nil && g.state.parked.filter{$0.id==0}.count==1 &&
                  steps.count==(loud ? 6:4) && seen==(loud ? 1:0) && g.state.escapes==(loud ? 1:0),
                  description+" • parked original survives, patrol consequence sticks")
            check(loads==(loud ? 2:1),description+" • cable and gate state reloaded")
            let old=g.state.cash
            g.state.station=7;g.store();g.load()
            check(g.state.station==7 && g.state.cash==old && g.state.job==nil && g.checkpoint==nil,
                  description+" • saved Blackbird frequency, no repeat payment")
        }

        let gate=setup()
        let meeting=gate.state.pos
        gate.state.parked.removeAll{distance_squared($0.p,meeting)<sq(35)}
        gate.refresh();gate.action()
        check(gate.mode == .brief(Vane.job),"Bev offers the job on foot in Bicester")
        gate.replyBy(1);gate.action()
        check(gate.state.tow?.step == .findRoad && gate.state.parked.filter{$0.id==Vane.pool}.count==1,
              "a spare car appears when all the local parking has been cleared")
        gate.state.job?.time=0.001;roll(gate)
        check(failed(gate),"the 282 second job clock can run out")
        gate.action()
        check(gate.state.job?.reply==1 && gate.state.tow?.step == .findRoad && gate.state.parked.filter{$0.id==Vane.pool}.count==1,
              "retry retains the answer and never clones the pool car")
        gate.abandon()
        check(gate.state.tow==nil && gate.state.parked.allSatisfy{$0.id != Vane.pool},"abandon restores the pre-job fleet")

        func tail(_ offset:Float)->Game {
            let g=setup()
            g.startJob(Vane.job)
            let m:Float=200,p=bay.pose(w,m)
            g.state.job?.tail=Tail(step:.follow,metres:m,speed:13,exposure:0.9997)
            g.enter(Parked(id:9873,p:p.p-p.f*offset,yaw:p.yaw,model:.hatch,color:Vehicle.hatch.paint))
            g.refresh()
            return g
        }
        for gap:Float in [0.4,11,175,70] {
            let g=tail(gap)
            g.state.job?.tail?.exposure=gap<1 ? 0:0.9997
            g.updateJob(1/60)
            if gap==70 {
                check(!failed(g) && (g.state.tow?.exposure ?? 1)<0.998,"the driver calms down at a sensible gap")
                let prior=g.state.tow
                g.store();g.load()
                check(g.state.tow==prior && g.goal?.id==Vane.target && g.goal?.p==g.transporter?.p,"moving target, exposure and trajectory survive K and L")
            } else {
                check(failed(g),gap<1 ? "direct contact alerts Vane":gap<18 ? "too close loses the tail":"a lost sighting ends the tail")
                g.retry()
                check(g.state.tow?.step == .findRoad && g.state.car==nil,"failed tail returns to Bev")
            }
        }

        let box=yard()
        box.target(Vane.slip);box.store();box.load()
        check(box.goal?.id==Vane.slip,"dispatch route selected by G survives a load")
        box.target(nil)
        check(box.goal?.id==Vane.winch,"G highlights the mechanical route without committing")
        box.action();box.action()
        let page=box.state.tow?.page
        box.store();box.load()
        check(page==1 && box.state.tow?.page==1 && box.state.validStory,"inspection can be saved mid-conversation")
        box.toggleVehicle()
        check(box.state.tow?.inspected==true && box.state.tow?.page==nil && !box.state.driving,"skip stays beside the vehicle")
        let van=Parked(id:9657,p:bay.at(0,-6),yaw:yawOf(bay.f),model:.van,color:0xeeeeee)
        box.state.parked.append(van)
        box.action()
        check(box.state.tow?.step == .choose && box.notice.contains("behind"),"an occupied unloading zone blocks the winch")
        box.state.parked.removeAll{$0.id==van.id};box.action();roll(box,95)
        check(box.state.tow?.latched==true && box.state.tow?.ramp==1,"ramps lock before release")
        let needle=box.state.tow
        box.store();roll(box,11);box.load()
        check(box.state.tow==needle,"the ratchet needle and payout restore exactly")
        for _ in 0..<3 {
            box.state.job?.tail?.pulse=0
            box.action()
        }
        check(failed(box) && box.state.doubleCar==nil,"three misses jam the cable without spawning a duplicate")
        box.retry()
        check(box.state.tow==Tail() && box.state.cash==350 && box.state.law.level==0 && box.state.doubleCar==nil,
              "jam retry clears the deck, patrol and reward")
        let noisy=yard()
        noisy.action();noisy.toggleVehicle();noisy.action()
        for _ in 0..<650 {
            if let t=noisy.state.tow,t.latched,(!t.inBand && t.misses==0 || t.inBand && t.misses==1) {noisy.action()}
            roll(noisy)
            if noisy.state.tow?.step == .collect {break}
        }
        guard let copy=noisy.state.doubleCar else {check(false,"noisy winch lowers the duplicate");return}
        check(copy.id==Vane.clone && copy.wear==Vane.dent && copy.p==bay.release && noisy.state.tow?.misses==1,
              "one bad catch still lands Pam’s exact damaged Midge")
        there(noisy,bay.at(1.62,-10.32));noisy.toggleVehicle()
        check(noisy.state.car?.id==Vane.clone && noisy.state.law.level==2,"a slipped ratchet calls in a second unit")
        noisy.target(Vane.finish);noisy.store();noisy.load()
        check(noisy.state.goodTow && noisy.goal?.id==Vane.finish && noisy.state.car?.id==Vane.clone && noisy.state.law.level==2,
              "a saved pursuit keeps the car, patrol and direct route")
        noisy.toggleVehicle();noisy.refresh()
        check(noisy.goal?.p==bay.release && noisy.goal?.id==Vane.car,"getting out mid-delivery points back to the actual duplicate")
        there(noisy,bay.at(131,-10));noisy.updateJob(1/60)
        check(failed(noisy),"the duplicate must stay within reach")
        noisy.abandon()
        check(noisy.state.tow==nil && noisy.state.doubleCar==nil && noisy.state.law.level==0 && noisy.state.parked.contains{$0.id==0},
              "abandon restores the real fleet and clears pursuit")

        func listening() -> Game {
            let g=setup()
            let pos=c.site(Vane.finish).p
            g.enter(Parked(id:9991,p:pos,yaw:0,model:.van,color:0xabcdef))
            g.state.done=[Vane.job]
            g.state.station=7;g.state.speed=17;g.state.story=AirStory()
            return g
        }
        let dial=listening()
        dial.state.blackbird=BlackbirdBook(delivered:1)
        dial.state.law.level=1;dial.broadcastFromYard()
        check(dial.state.story?.tape.isEmpty==true,"no local radio cuts during a pursuit")
        dial.state.law.level=0;dial.broadcastFromYard()
        let latest=dial.state.story?.tape.last
        check(latest?.title.contains("Boot lid")==true && latest?.lines.count==3 && dial.state.validStory,
              "the first order gets a call sign from Bev’s yard")
        dial.store();dial.load()
        dial.state.story?.stop();dial.state.done.append(1)
        there(dial,c.site(contracts[1].start).p);dial.broadcastFromYard()
        check(dial.state.story?.tape.count==1,"music gets its full break across a save")
        dial.state.clock+=86;dial.broadcastFromYard()
        check(dial.state.story?.tape.count==2 && dial.state.story?.tape.last?.title.contains("The books")==true,
              "Finn comes in on a return to Truro")
        dial.state.story?.stop();dial.state.clock+=89;dial.broadcastFromYard()
        check(dial.state.story?.tape.count==2,"no repeat after the next break")
        let late=listening()
        late.state.lifts=LiftBook(home:[0,2],clean:[2]);late.state.hours=23.63;late.broadcastFromYard()
        check(late.state.story?.heard.contains("breakers/letters")==true,"Sal’s clean ride unlocks the late-night crossword")
        late.state.story?.stop();late.state.clock+=91
        there(late,c.site(Lift.line[0].finish).p);late.broadcastFromYard()
        check(late.state.story?.heard.contains("breakers/taxi")==true,"Maz’s taxi turns up at her next stop")
        if let d=w.districts.first(where:{$0.id=="orkney"}) {
            let mast=listening();mast.state.done.append(3)
            mast.state.ferries=[d.localPier,d.port]
            there(mast,c.site(d.port).p);mast.broadcastFromYard()
            check(mast.state.story?.heard.contains("breakers/mast")==true,"a mast made of aerials after the Orkney return")
        } else {check(false,"Orkney radio fixture")}
        for consent in [true,false] {
            let latest=listening();latest.state.done.append(7)
            latest.state.story=AirStory(consent:consent,ending:.collect,editions:[.collect])
            latest.broadcastFromYard()
            let voice=latest.state.story?.tape.last?.lines[1].voice
            check(voice==(consent ? "mags":"jo") && latest.state.validStory,
                  "Breakers respects the decision on line one • consent "+String(consent))
            latest.pamOnLineTwo();latest.pamOnLineTwo()
            check(latest.state.story?.tape.count==2 && latest.state.story?.tape.last?.title.contains("Wick")==true,
                  "one call from Pam after the show")
        }
        var corrupt=yard().state
        corrupt.job?.tail?.page=9
        check(!corrupt.goodTow,"reject an out-of-range inspection index")
        corrupt.job?.tail?.page=nil;corrupt.job?.tail?.step = .lower;corrupt.job?.tail?.locks=2
        check(!corrupt.goodTow,"reject a mid-air release without two catches")
        corrupt.job?.tail?.step = .deliver;corrupt.job?.tail?.payout=7.35
        check(!corrupt.goodTow,"a missing double cannot reappear on load")
        corrupt.parked += [copy,copy]
        check(!corrupt.goodTow,"reject duplicate ownership on the same plate")
        corrupt.parked.removeAll{$0.id==Vane.clone}
        corrupt.job=nil
        check(corrupt.goodTow,"old saves without a tail record are valid")
    }
}
