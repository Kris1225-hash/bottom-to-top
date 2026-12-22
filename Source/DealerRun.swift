import Foundation
import simd

extension Game {
    /// Derive the visual and physical state of the covers from the same
    /// saved run after a load, a restart, or a trip to the title screen.
    func resetDemoWorld() {
        pitchSounds.clear()
        sheetMotion=CairnSheets.Motion()
        if let d=state.demo {
            sheetScene=CairnSheets.Scene(mode:d.city==nil ? .covered:.alarm,
                                         elapsed:d.city ?? 0,source:Dealer.readyCars[1].p)
            return
        }
        switch state.demoBook?.deal {
        case .pitch:sheetScene=CairnSheets.Scene(mode:.comfort,elapsed:132)
        case .marina:sheetScene=CairnSheets.Scene(mode:.reg)
        case .sell:sheetScene=CairnSheets.Scene(mode:.imogen,elapsed:132)
        default:sheetScene=CairnSheets.Scene()
        }
    }

    func demoWorld(_ dt:Float) {
        if let d=state.demo {
            if d.passenger && d.riding<1 || d.letOut && d.riding>0 {
                let rate=dt*(0.82+2.3*ease(0.15,2.9,abs(state.speed)))
                state.job?.demo?.riding=sat(d.riding+(d.passenger ? rate:-rate))
            }
            if let time=d.city {
                sheetScene.mode = .alarm;sheetScene.source=Dealer.readyCars[1].p
                sheetScene.elapsed=min(180,time+dt)
                state.job?.demo?.city=sheetScene.elapsed
            }
        } else if sheetScene.mode == .imogen || sheetScene.mode == .comfort || sheetScene.mode == .alarm {
            sheetScene.elapsed=min(180,sheetScene.elapsed+dt)
        }
    }

    func alertDemo(_ why:String) {
        guard let d=state.demo else {return}
        state.job?.demo?.silent=false
        state.job?.demo?.lawDelay=nil
        if state.law.level==0 {
            wanted(d.stoleTin || d.route == .direct ? 2:1,why)
            demoOnce("police/cairn",true)
        }
    }

    private func demoGate(_ d:DemoRun) {
        let here=state.pos-DeckPlan.centre
        if d.stage == .approach {
            let door=(abs(here.x)<5.3 && here.y>23 && here.y<40.9) ||
                     (abs(here.y)<5.35 && here.x>19 && here.x<38)
            if door || state.storey?.inside==true {
                demoStage(.inspect)
                demoLine(state.motoring ? "gate":"gate/foot")
                if d.prior.freePass {state.job?.demo?.feePaid=true}
                else {say("Reg wants a pound   /   stop and press E or carry on",4.4)}
            }
            return
        }
        if state.visitor?.chairKnocked==true && demoOnce("gate/chair",true) {
            say("Height restriction   /   Reg’s got himself a chair",4.2)
        }
        if d.feePaid==nil {
            let passed=demoLevel>=1 || (abs(here.x)<16.8 && here.y<16.66 && here.y > -29)
            if passed || state.storey == .stair(0) || d.age>=28 {
                state.job?.demo?.feePaid=false
                demoOnce("gate/dodge",true)
            }
        } else if d.age>3 && demoLevel==0 {demoOnce("gate/up")}
        if state.storey == .deck(1) {demoOnce("plip/look")}
        if demoDoor || state.storey == .deck(2) {demoOnce("roof")}
    }

    private func demoDescent(_ d:DemoRun,_ dt:Float) {
        let h=state.pos-DeckPlan.centre
        let service=state.visitor
        let jumping=state.cabJump
        if d.wrong && d.age>12 {demoOnce("wrong/reg")}
        if d.silent {
            if demoLevel==1 && brakeLights {
                state.job?.demo?.seenBrake=true
                demoLine("roll/brake")
                alertDemo("Brake lights on level 1")
            } else if d.rattleWait<=0 && abs(state.speed)>6.85 && abs(state.steer)>0.457 {
                state.job?.demo?.rattleWait=2.08
                state.job?.demo?.rattles=min(2,d.rattles+1)
                pitchSounds.trigger(64,at:state.clock,strength:sat(abs(state.speed)*0.092))
                demoLine(d.rattles>0 ? "seen":"roll/rattle")
                if d.rattles>0 {alertDemo("Stones in the door")}
            } else if demoLevel==1 && d.rattles==0 {demoOnce("roll/pass")}
        }
        if demoLevel==0 && h.x>0 {demoOnce(d.passenger ? "machine":"truck")}
        let justBroke=(service?.exit.broken==true || service?.entry.broken==true)
        if justBroke && !d.seen.contains("police/stolen") {
            demoOnce("police/stolen",true)
            alertDemo("Broken barrier on H6")
        }
        if let result=jumping?.result {
            if result == .clean && !d.seen.contains("truck/good") {state.makeNews("v8")}
            demoOnce(result == .clean ? "truck/good":"truck/bad",true)
        }
        if jumping?.active==true {return}
        guard state.storey?.inside != true,abs(h.x)>39.5 || abs(h.y)>41.43 else {return}
        state.job?.demo?.silent=false
        state.job?.demo?.offRamp=true
        if d.wrong {
            demoStage(.choice)
            return
        }
        demoStage(.getaway)
        if state.law.level>0 {return}
        let departure=state.pos,bearing=state.yaw,pace=state.speed
        state.job?.demo?.sighting=departure
        state.job?.demo?.bearing=bearing
        state.job?.demo?.pace=pace
        if d.feePaid==true && !justBroke {
            state.job?.demo?.lawDelay=8
            demoOnce("police/pound",true)
            say("Reg’s holding the patrol   /   8 seconds",3.5)
        } else {
            state.job?.demo?.lawDelay=1.15
            demoOnce("police/dodged")
        }
    }

    private func demoRoad(_ d:DemoRun,_ dt:Float) {
        if let delay=d.lawDelay {
            if delay>dt {state.job?.demo?.lawDelay=delay-dt}
            else if state.law.level==0 {
                alertDemo("Twenty-nine car alarms")
                if let p=d.sighting {
                    // Dispatch on Reg’s report. A real sighting is still
                    // needed for a unit to learn Jo’s current position.
                    state.law.path=[]
                    state.law.sighting(p,d.bearing,d.pace)
                    state.law.seen=false
                }
            } else {state.job?.demo?.lawDelay=nil}
            return
        }
        if state.law.level>0 {
            if d.stage == .choice {demoStage(.getaway)}
            if d.passenger && d.age>5 {demoOnce("ride/police")}
            if d.age>12 {demoOnce("police/stolen")}
            if d.age>23 {demoOnce("police/two")}
            if d.age>34 {demoOnce("kit")}
            if d.age>55 {demoOnce("police/four")}
        } else if d.stage == .getaway {
            demoStage(.choice)
            demoOnce("police/off",true)
            demoLine(d.passenger ? "choice/ride":"choice",false)
            say("The choice is yours   /   G changes the route",4)
        } else if !d.wrong {
            if d.age>4 {demoOnce("call/comfort")}
            if d.age>11 {demoOnce("call/reg")}
            if d.age>20 && !d.passenger {demoOnce("call/imogen")}
            if d.age>30 && boxQuiet {
                let place=goal?.id
                demoOnce(place==Dealer.home ? "plea/reg":place==Dealer.coast ? "plea/comfort":"plea/kit")
            }
        }
    }

    func demoTick(_ dt:Float) {
        guard let d=state.demo,let job=state.job else {return}
        state.job?.demo?.age=min(86000,d.age+dt)
        state.job?.demo?.chime=max(0,d.chime-dt)
        state.job?.demo?.rattleWait=max(0,d.rattleWait-dt)
        if d.stage == .settle {
            if d.age>3 && (boxQuiet || d.age>28) {finishDemo()}
            return
        }
        if d.page == .cups {
            var tray=d.mugs
            tray.advance(dt)
            state.job?.demo?.mugs=tray
            if tray.finished && !d.mugs.finished && tray.loan != nil {sound?(.accept)}
            if d.age>1.56 && d.age<2.86 {demoOnce("mugs",true)}
            if tray.ready && tray.chosen==nil {demoOnce("mugs/pick")}
            return
        }
        if d.page != nil {return}
        if job.time<=dt {
            state.job?.time=0
            demoLine(d.taking==nil ? "fail/point":"fail/left")
            fail(d.taking==nil ? "Reg pointed. They’ve loaded the demonstrator.":"Time’s up. The collector has the keys.")
            return
        }
        state.job?.time=job.time-dt
        if job.time>21 && job.time<=65 {demoOnce("clock/low")}
        if job.time<=21 {demoOnce("clock/last")}
        let travel=abs(state.speed)*dt
        state.job?.demo?.journey=min(86000,d.journey+travel)
        if let id=d.taking {
            if state.car?.id != id {
                if let candidate=demoCar,distance_squared(state.pos,candidate.p)<sq(11.4) {
                    state.job?.demo?.away=0
                } else {
                    state.job?.demo?.away=d.away+dt
                    if d.away>21 {demoLine("fail/left");fail("Left the Cairn behind")}
                }
                return
            }
            if state.integrity<10 {
                demoLine("fail/wreck")
                fail("They wanted the car in one piece")
                return
            }
        }
        switch d.stage {
        case .mugs,.settle:break
        case .approach,.inspect:
            demoGate(d)
            if d.stage == .approach && d.age>7 && d.borrowed {demoOnce("out/kit")}
        case .descent:demoDescent(d,dt)
        case .getaway,.choice:demoRoad(d,dt)
        }
    }

    func openDemoOffer(_ offer:DemoDeal) {
        guard let d=state.demo,d.stage == .choice,state.law.level==0,transfer==nil else {return}
        if state.driving {
            toggleVehicle()
            guard !state.motoring else {return}
        }
        state.job?.demo?.challenge=offer
        demoPage(.offer)
        switch offer {
        case .marina:demoLine("marina/miles")
        case .pitch:demoLine(d.passenger ? "pitch/ride":"pitch/seat")
        case .sell:demoLine("sell/ask")
        case .wrong:demoLine("wrong/pitch")
        case .keep:demoLine("keep")
        }
    }

    func acceptDemoOffer(_ d:DemoRun) {
        guard let result=d.challenge else {return}
        let yes=d.cursor==0
        if !yes && (result == .wrong || result == .keep || result == .sell) {
            demoBack();return
        }
        let which=yes ? "a":"b"
        state.job?.demo?.answer=d.cursor
        state.job?.demo?.deal=result
        switch result {
        case .pitch:
            demoLine("pitch/"+which)
            demoLine("pitch/real",false)
        case .marina:
            demoLine("marina/"+which)
            if d.stoleTin {demoLine(yes ? "marina/tin/back":"marina/tin/deny",false)}
            else {demoLine("marina/out",false)}
        case .wrong:demoLine("wrong/sold")
        case .keep:demoLine("keep/reg")
        case .sell:demoLine("sell/yes")
        }
        demoStage(.settle)
        sound?(.accept)
    }

    func finishDemo() {
        guard var j=state.job,let d=j.demo,let result=d.deal,transfer==nil,d.stage == .settle else {return}
        var book=d.prior
        book.deal=result;book.routes.insert(result)
        book.ticket=min(99999,book.ticket+1)
        book.chair=book.chair || state.visitor?.chairKnocked==true
        book.reply=d.answer
        let signed=result == .marina && (!d.stoleTin || d.answer==0)
        book.keptByReg=result == .marina && !signed
        book.freePass=book.freePass || signed
        book.tea=book.tea || result == .pitch
        if result == .marina && d.stoleTin && d.answer==0 {state.cash=max(0,state.cash-312)}
        if result == .pitch && d.answer==1 {state.cash+=500}
        if let id=d.taking,(signed || result == .keep),state.cairnOwned != true,
           let index=state.parked.firstIndex(where:{$0.id==id}) {
            // Commit the paid-out car and the receipt together, never an
            // intermediate autosave with one of the two loan cars missing.
            state.parked[index].id=CairnSix.ownedID
            state.cairnOwned=true
            if state.tuned.contains(id) && !state.tuned.contains(CairnSix.ownedID) {state.tuned.append(CairnSix.ownedID)}
        }
        state.parked.removeAll{Dealer.Car(rawValue:$0.id) != nil}
        state.tuned.removeAll{Dealer.Car(rawValue:$0) != nil}
        state.demoBook=book
        state.cabJump=nil;state.visitor=nil
        j.bonus=result.fee-j.contract.payment
        complete(j)
        resetDemoWorld()
        if result == .sell || result == .pitch {sheetScene.elapsed=0}
    }
}
