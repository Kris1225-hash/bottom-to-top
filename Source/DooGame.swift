import Foundation
import simd

extension Game {
    var atLoft:Bool {loft.round != nil}
    var loftVisible:Bool {
        !atLoft && state.trial==nil && state.job==nil && state.ride==nil && !state.projecting &&
            !state.atDeck && state.tow==nil && state.blackbird?.order==nil && state.shift==nil
    }
    var loftTask:String {
        if state.loftBook?.errand == .returnRing {return "Carry Tam’s brass ring to the north loft  /  £45"}
        if state.loftBook?.errand == .fetch {return "Pick up Rusty at Tam’s loft"}
        return "Fly Rusty with Senga"
    }
    func loftPrompt(_ site:Site)->String {
        if site.id==Doocot.north {return state.loftBook?.errand == .fetch ? "Collect Rusty":"Give Tam his ring"}
        if state.loftBook?.errand != nil {return "Find Tam on the north quay"}
        return "Flying a Doo  /  Play with Senga"
    }
    func dooButton() {
        guard mode == .street else {return}
        if let play=loft.round {
            if !loft.started {
                loft.started=true
                loft.sound(8)
            } else if play.stage == .over {
                if loft.linger>0.31 {
                    if state.loftBook?.errand != nil {leaveLoft()}
                    else {startLoft()}
                }
            } else if play.stage == .inStep || play.stage == .circling {loft.press=true}
            return
        }
        guard let site=closest,Doocot.isLoft(site.id),loftVisible,!state.motoring,state.lift<=0,
              Doocot.approach(state.pos,site.id==Doocot.north) else {return}
        guard state.law.level==0 else {say("Bring the birds back when it’s quiet");return}
        var ledger=state.loftBook ?? DooBook()
        if site.id==Doocot.north {
            guard let task=ledger.errand else {return}
            ledger.errand=nil
            if task == .returnRing {
                state.cash+=45;ledger.matched+=1
                say("Tam  /  That’s my best ring. £45 for your trouble.",4)
            } else {say("Tam  /  She’s eaten all my peas. Take her back.",4)}
            state.loftBook=ledger
            loft.sound(128)
            state.goal=Doocot.south;nav.choice=""
            refresh();store(true);return
        }
        if ledger.errand != nil {
            state.goal=Doocot.north;nav.choice="";say(loftTask,5)
            refresh();return
        }
        startLoft()
    }
    func startLoft() {
        guard !state.motoring,state.law.level==0,state.lift<=0,state.job==nil,
              Doocot.approach(state.pos,false) else {return}
        let approach=Doocot.mark
        if state.parked.contains(where:{$0.box.distanceTo(approach)<0.5}) {
            say("Move the car off Senga’s chalk mark");return
        }
        let ledger=state.loftBook ?? DooBook()
        loft.close()
        loft.round=Doo(wins:ledger.wins)
        loft.rival=ledger.opponent
        state.pos=approach;state.yaw=0;state.velocity = .zero
        if state.goal==Doocot.south {state.goal=nil;nav.choice=""}
        noticeClock=0;flightView=false
        sound?(.blip)
    }
    func leaveLoft() {
        guard atLoft else {return}
        loft.close()
        if state.loftBook?.errand != nil {
            state.goal=Doocot.north;nav.choice="";say(loftTask,5.8)
        }
        refresh();store(true)
    }
    func quayLife(_ dt:Float,_ input:Control) {
        let hour=Int(state.hours)
        if let old=loft.lastHour,old != hour,hour%6==0,!atLoft,
           distance_squared(state.pos,Canting.centre+Canting.berth)<sq(86),slipwaySet==nil {
            loft.sound(1)
        }
        loft.lastHour=hour
        guard var play=loft.round else {return}
        if state.law.level>0 || state.motoring || state.job != nil {
            loft.close();refresh();return
        }
        loft.lead+=dt;loft.flash=max(0,loft.flash-dt)
        if !loft.started {return}
        if play.stage == .over {loft.linger+=dt;return}
        let before=play.stage,upA=play.first.perched,upB=play.second.perched,scares=play.shoos
        let called=loft.press
        loft.press=false
        let restless=abs(input.steer)+abs(input.gas)>0.37 || input.run
        play.step(dt,input.steer,input.gas,called,state.pos-Canting.centre,restless)
        var sounds=called ? 2:0
        if before == .circling && play.stage == .inStep {loft.flash=0.77}
        if before != .landing && play.stage == .landing && play.outcome == .lost {sounds |= 4}
        if play.shoos != scares {
            sounds |= 16;loft.flash=2;loft.scold=true
        }
        if !upA && play.first.perched {sounds |= play.first.p.z<0 ? 32:64}
        if !upB && play.second.perched {sounds |= play.second.p.z<0 ? 32:64}
        loft.round=play
        if play.stage == .over {
            var book=state.loftBook ?? DooBook()
            if book.starts<10_000_000 {book.starts+=1}
            if play.outcome == .won {
                loft.award=book.wins<6 ? 110+book.wins*15:75
                state.cash+=loft.award
                if book.wins<book.starts {book.wins+=1}
                book.best=min(book.best ?? play.clock,play.clock)
                book.errand = .returnRing
                sounds |= 256
            } else if play.outcome == .lost {
                book.errand = .fetch
            }
            state.loftBook=book
            emit("Flying a Doo • \(play.outcome?.rawValue ?? "none") • \(loft.rival)")
            store(true)
        }
        if sounds != 0 {loft.sound(sounds)}
    }
}
