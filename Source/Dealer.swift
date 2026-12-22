import Foundation
import simd

extension DemoRun {
    func task(_ hot:Bool)->String {
        switch stage {
        case .mugs:return "Watch the quick key under the mugs"
        case .approach:return loan != nil && !borrowed ? "Take the loan car or go your own way":"Reach Car Park 4   /   V8 or H6"
        case .inspect:
            if route == .show {return "Take the driver’s seat in the roof car"}
            if route == .roll {return "Open the blue car on the roof with the plipper"}
            return readBook ? "Match the mileage   /   Level 1 or roof":"Check the book or try the cars upstairs"
        case .descent:
            if silent {return "Roll quietly   /   Use the handbrake"}
            if passenger {return "Stop beside the H6 slot or take the V8 truck"}
            return "H6 barrier or V8 truck   /   Hit the ramps at 28–36 mph"
        case .getaway:return hot ? "Shake the patrol and keep the car intact":"Stay out of sight in the Cairn"
        case .choice:
            if hot {return "Lose the patrol before the handover"}
            if wrong {return "Put Nan’s car back on level 1 or take it to Comfort"}
            if passenger {return "Take Imogen to Comfort or to Reg"}
            return "Choose a buyer, or drive out of town"
        case .settle:return "Listen to the last word"
        }
    }
    var mid:Bool {taking==Z.Car.floor.rawValue}
}

extension Game {
    typealias Dealer=ComfortZone
    typealias DeckPlan=MultiStorey

    func demoTarget(_ site:Site)->Site {
        let d=state.demo
        let id:Int?
        switch site.id {
        case Dealer.borrow:id=d?.loan
        case Dealer.lost:id=d?.taking
        case Dealer.top:id=Dealer.Car.rooftop.rawValue
        case Dealer.mid:id=(d?.wrong==true && d?.stage == .choice) ? nil:Dealer.Car.floor.rawValue
        default:return site
        }
        guard let id,let car=state.parked.first(where:{$0.id==id}) else {return site}
        return Site(id:site.id,type:site.type,title:site.id==Dealer.borrow ? car.model.name:site.title,p:car.p,yaw:car.yaw,story:site.story)
    }

    func demoReady()->Bool {
        func stop(_ reason:String)->Bool {mode = .street;say(reason,4.5);return false}
        guard Dealer.atDesk(state.pos),!state.motoring,state.law.level==0,transfer==nil else {
            return stop("Meet Comfort on foot at the sales counter")
        }
        for spot in Dealer.readyCars {
            if let other=state.parked.first(where:{$0.storey==spot.storey && $0.box.penetration(spot.box) > -0.5}) {
                return stop("Move the "+other.model.name+" out of the blue bay at Meridian")
            }
        }
        return true
    }
    func startDemo() {
        let book=state.demoBook ?? DemoDiary()
        let seed=(Int(state.clock.truncatingRemainder(dividingBy:113)*100)+book.ticket*19)%97
        state.job?.demo=DemoRun(prior:book,mugs:MugGame(seed:max(0,seed)))
        state.station=Dealer.dial
        state.visitor=VisitorPass()
        state.parked.removeAll{Dealer.Car(rawValue:$0.id) != nil}
        state.parked.append(contentsOf:Dealer.readyCars)
        state.yaw=0;state.velocity = .zero
        sheetScene=CairnSheets.Scene()
        sheetMotion=CairnSheets.Motion()
    }
    func demoLine(_ key:String,_ interrupt:Bool=true) {
        guard let part=CairnLines.scenes[key] else {return}
        let m=Int(state.hours*60)
        let miles=211304+Int(min(1000,(state.demo?.journey ?? 0)/76))
        let time=String(format:"%d.%02d",m/60,m%60)
        let script=part.compactMap { pair -> AirLine? in
            if pair.0=="print" || pair.0=="ui" {return nil}
            return AirLine(pair.0,pair.1.replacingOccurrences(of:"{miles}",with:"211,"+String(miles-211000))
                .replacingOccurrences(of:"{time}",with:time))
        }
        for i in stride(from:0,to:script.count,by:6) {
            let slice=Array(script[i..<min(i+6,script.count)])
            logCut("Demonstrator   /   "+slice[0].name,slice,interrupt:i==0 && interrupt)
        }
        if state.demo != nil {state.job?.demo?.seen.insert(key)}
    }
    @discardableResult func demoOnce(_ key:String,_ insist:Bool=false)->Bool {
        guard state.demo?.seen.contains(key)==false,insist || boxQuiet else {return false}
        demoLine(key,insist)
        return true
    }
    func demoStage(_ stage:DemoStage) {
        state.job?.demo?.stage=stage
        state.job?.demo?.age=0
        state.job?.demo?.page=nil
        state.job?.demo?.cursor=0
        state.job?.stage=stage.rawValue
        state.job?.plan=0;jobChoice=0;nav=NavPath()
        emit("Demonstrator • "+String(describing:stage))
        refresh()
    }
    func demoPage(_ page:DemoPage?) {
        state.job?.demo?.page=page
        state.job?.demo?.cursor=0
        if page != nil {state.velocity = .zero;state.speed=0;state.slide=0}
    }
    func demoBrowse(_ step:Int) {
        guard let d=state.demo,let page=d.page else {return}
        if page == .cups {
            guard d.mugs.ready else {return}
            state.job?.demo?.mugs.move(step)
        }
        else {state.job?.demo?.cursor=1-d.cursor}
        sound?(.blip)
    }
    func demoBack() {
        guard let d=state.demo else {return}
        switch d.page {
        case .cups:demoOwnCar()
        case .offer:
            if d.challenge == .sell {demoLine("sell/no")}
            state.job?.demo?.challenge=nil
            demoPage(nil)
        case .ledger,.invitation:demoPage(nil)
        case nil:break
        }
    }
    func demoOwnCar() {
        guard state.demoPage == .cups else {return}
        demoLine("mugs/skip");demoStage(.approach)
        say("Take your own transport   /   Meridian, Car Park 4",3)
    }
    func demoAcceptLoan(_ n:Int) {
        guard Dealer.loanIDs.indices.contains(n) else {demoOwnCar();return}
        let id=Dealer.loanIDs[n]
        if !state.parked.contains(where:{$0.id==id}) {demoOwnCar();return}
        state.job?.demo?.loan=id
        if id==Dealer.chairCar {state.visitor?.chair = .strapped}
        demoStage(.approach)
        demoLine(["mugs/quick","mugs/brown","mugs/chair"][n])
        demoLine("leave",false)
        sound?(.accept)
        say("Keys to the "+(state.parked.first{$0.id==id}?.model.name ?? "loan car")+"   /   F to drive",3)
    }

    var demoByBooth:Bool {
        !state.motoring && state.storey == .deck(0) && distance_squared(state.pos,Dealer.book)<sq(2.28)
    }
    var demoDoor:Bool {
        guard let floor=state.storey else {return false}
        if floor != .deck(2) && floor != .stair(1) {return false}
        return distance_squared(state.pos,Dealer.roofDoor)<sq(3.65)
    }
    var demoLevel:Int {
        switch state.storey {
        case .deck(let level):return level
        case .ramp(let flight):return flight.lower
        case .stair(let level):return level
        default:return -1
        }
    }
    var candidate:Parked? {
        guard let i=nearbyCar,state.parked.indices.contains(i) else {return nil}
        let car=state.parked[i]
        return Dealer.Car(rawValue:car.id) != nil ? car:nil
    }
    var demoBesideImogen:Bool {
        !state.motoring && state.storey == .deck(2) && distance_squared(state.pos,Dealer.reveal)<sq(2.67) &&
        (candidate.map{distance_squared(state.pos,$0.p)>sq(1.97)} ?? true)
    }

    func demoLock()->Bool {
        guard let d=state.demo else {return false}
        if d.page != nil {demoBack();return true}
        if state.carrierSeatLocked {say("Roll off the ramps first");return true}
        if state.law.level>0 && d.taking != nil && state.driving && abs(state.speed)>1.3 {say("Slow down first");return true}
        if !state.driving {
            refresh()
            if let i=nearbyCar {
                let id=state.parked[i].id
                if let taken=d.taking,taken != id {
                    say("Take the Cairn back to level 1 before switching cars");return true
                }
                if Dealer.loanIDs.contains(id),d.loan != id {say("No key for that one. Try your own car.");return true}
                if d.route == .roll && id==Dealer.Car.rooftop.rawValue && !d.unlock {
                    say("Press the plipper to open the roof car");return true
                }
            }
        }
        return false
    }

    func demoWheel(_ car:Parked) {
        guard let d=state.demo else {return}
        if d.stage == .approach {
            state.job?.demo?.borrowed=true
            jobChoice=0;nav=NavPath()
            if let loan=d.loan,car.id==loan {
                demoOnce(loan==Dealer.chairCar ? "out/chair":loan==Dealer.estate ? "out/brown":"out/quick",true)
            } else {demoOnce("out/why",true)}
        }
        guard let type=Dealer.Car(rawValue:car.id),d.taking==nil else {return}
        let correct=type == .rooftop
        state.job?.carID=car.id
        state.job?.demo?.taking=car.id
        state.job?.demo?.away=0
        state.cabJump=CabJump(carID:car.id)
        demoStage(.descent)
        if !correct {
            state.job?.demo?.route = .direct
            state.job?.demo?.passenger=false
            demoLine("wrong/door");demoLine("wrong/kit",false)
            say("Dilys’s car   /   Put it back or take it to Comfort",4)
            return
        }
        switch d.route {
        case .direct:
            demoLine("police/stolen")
            wanted(2,"Reported stolen   /   Car Park 4")
        case .roll:
            state.job?.demo?.silent=true
            demoLine("roll")
            say("Engine off   /   coast down   /   handbrake to slow",4)
        case .show:
            state.job?.demo?.passenger=true
            demoLine("show/in")
            demoLine("show/plan",false)
        }
        if d.city==nil {demoWake(false)}
    }

    func demoWake(_ announce:Bool) {
        guard state.demo != nil else {return}
        let first=state.demo?.city==nil
        state.job?.demo?.city=0
        state.job?.demo?.chime=2.6
        let count=state.demo?.cityCount ?? 0
        state.job?.demo?.cityCount=min(999,count+1)
        if announce {demoLine(first ? "city":"plip/play")}
        state.job?.demo?.flash=nil
        pitchSounds.trigger(1|2|4,at:state.clock)
        emit("Meridian • 29 owners hear the plipper")
    }
    func demoPlip() {
        guard let d=state.demo,d.stage == .inspect,d.page==nil,!state.motoring else {return}
        // A second press outside the stairwell must unlock the roof car
        // even if its distant first reply hasn't reached the listener yet.
        if d.chime>1.9 && d.flash==nil {return}
        guard state.storey != nil else {say("The plipper won’t reach from here");return}
        state.job?.demo?.chime=2.08
        state.job?.demo?.flash=nil
        pitchSounds.trigger(1|2|4,at:state.clock)
        if demoDoor && d.route != .show {
            state.job?.demo?.route = .roll
            state.job?.demo?.unlock=false
            demoLine("hide")
            say("Imogen went downstairs   /   Open the roof car",3.7)
        } else if state.storey == .deck(2) {
            state.job?.demo?.unlock=true
            demoWake(true)
        } else {
            state.job?.demo?.unlock=true
            demoLine(d.seen.contains("plip/both") ? "plip/inside":"plip/both")
            say("Two replies   /   One above you",3.2)
        }
    }
}

extension Game {
    var demoCar:Parked? {
        guard let id=state.demo?.taking else {return nil}
        if state.car?.id==id {return state.car}
        return state.parked.first(where:{$0.id==id})
    }
    var canPayReg:Bool {
        guard let d=state.demo,d.stage == .inspect,d.feePaid==nil else {return false}
        let local=state.pos-DeckPlan.centre
        return demoLevel<1 && abs(state.speed)<2.49 &&
            ((local.y>16.85 && local.y<40.85 && local.x > -5.07 && local.x<13.61) ||
             (local.x>19.9 && local.x<36.94 && abs(local.y)<5.33))
    }
    var isNearMachine:Bool {
        guard state.demo?.stage == .descent,state.car != nil,demoLevel<=0 else {return false}
        let q=state.pos-Dealer.ticket
        return abs(q.x)<6.9 && q.y > -5.41 && q.y<2.42
    }
    var showOffer:DemoDeal? {
        guard let d=state.demo,d.stage == .choice,let car=demoCar,state.law.level==0,
              abs(state.speed)<1.4,distance_squared(car.p,state.pos)<sq(8.62),car.storey?.aboveGround != true else {return nil}
        if distance_squared(car.p,Dealer.delivery)<sq(5.16) {return d.wrong ? .wrong:.pitch}
        if d.wrong {return nil}
        if distance_squared(car.p,Dealer.handover)<sq(6.15) {return .marina}
        if !d.passenger && distance_squared(car.p,Dealer.collector)<sq(7.25) {return .sell}
        if distance_squared(car.p,DeckPlan.centre)>sq(1060) {return .keep}
        return nil
    }
    var canReturnNan:Bool {
        guard state.demo?.wrong==true,let car=demoCar,car.storey == .deck(1),state.law.level==0 else {return false}
        return distance_squared(car.p,Dealer.readyCars[0].p)<sq(3.52) &&
            distance_squared(car.p,state.pos)<sq(5.34) && abs(state.speed)<1.23
    }
    var demoPrompt:(String,String)? {
        guard let d=state.demo,d.page==nil else {return nil}
        if d.stage == .settle {return ("E","Collect the receipt")}
        if canPayReg {return ("E",demoByBooth ? "Pay Reg £1 and open the book":"Pay Reg £1   /   drive on to dodge")}
        if canReturnNan {return ("E","Put Dilys’s car back")}
        if isNearMachine {
            if state.visitor?.exit.broken==true {return nil}
            if d.passenger {
                switch visitorReach {
                case .window:return ("E","Imogen can reach   /   keep her aboard")
                case .stepOut:return ("E","Ask Imogen to step out to pay")
                case .tooFar:return ("E","Closer to the machine   /   reverse and try again")
                case nil:return ("S","Stop with the passenger window by the slot")
                }
            }
            return ("E",d.feePaid==true ? "Use Reg’s ticket":"No ticket   /   ram it or try V8")
        }
        if let deal=showOffer {
            return ("E",deal == .marina ? "Sign the book with Reg":deal == .sell ? "Hear Imogen’s offer":deal == .keep ? "Keep the car":"Talk to Comfort")
        }
        if d.stage == .inspect && !state.motoring {
            if demoByBooth {return ("E",d.stoleTin ? "Read the ledger":"Reg’s book and tin")}
            if demoDoor {return ("E","Call them downstairs   /   plipper")}
            if demoBesideImogen && d.route == .direct {return ("E","Offer Imogen a test drive")}
            if let car=candidate {
                if d.route == .roll && !d.unlock && car.id==Dealer.Car.rooftop.rawValue {return ("E","Open the car   /   plipper")}
                let tag=car.id==Dealer.Car.rooftop.rawValue ? "tired":"clean"
                if d.seen.contains(tag+"/miles") {return ("F","Drive   /   E to look again")}
                return ("E","Inspect   /   F to take it")
            }
            if demoLevel>=0 {return ("B","Plipper   /   Listen for the second car")}
        }
        if d.stage == .descent && d.silent && state.driving {return ("E","Start engine   /   give up the silent roll")}
        if d.taking != nil && !state.motoring {return ("F","Get back in the Cairn")}
        if d.stage == .choice && d.real && !d.passenger && distance_squared(state.pos,Dealer.collector)<sq(18) {return ("E","Stop by Imogen")}
        return nil
    }
    private func demoPay() {
        guard let d=state.demo,d.feePaid==nil else {return}
        if state.cash<1 {say("Not even a pound. Go on through.");return}
        let free=d.prior.freePass
        if !free {state.cash-=1}
        state.job?.demo?.feePaid=true
        demoLine("gate/pay");sound?(.accept)
        say(free ? "Reg honours your lifetime pass":"£1 paid   •   Keep the ticket",3)
    }

    private func demoLedger() {
        state.job?.demo?.readBook=true
        demoPage(.ledger)
        demoLine("book/miles")
        jobChoice=0;state.job?.plan=0;refresh()
    }
    private func demoBookChoice(_ d:DemoRun) {
        if d.cursor==1 && !d.stoleTin {
            state.job?.demo?.stoleTin=true
            state.cash+=312
            sound?(.accept);demoLine("tin/take")
            say("£312   /   Theft from Reg’s booth",4)
        } else {demoOnce("book/after",true)}
        demoPage(nil)
    }
    private func demoCheck(_ car:Parked) {
        guard let d=state.demo else {return}
        let tag=car.id==Dealer.Car.rooftop.rawValue ? "tired":"clean"
        let details=["seat","door","miles","back"]
        let item=details.first(where:{!d.seen.contains(tag+"/"+$0)}) ?? "see"
        let index=details.firstIndex(of:item) ?? 0
        demoLine(tag+"/"+item)
        if item=="miles" {
            let label=tag=="clean" ? "14,206   /   Service record clean":"211,304   /   No. 1   /   Pebbles in the door"
            say(label,4.3)
            if d.readBook {demoLine(tag=="clean" ? "book/miles":"found",false)}
        }
        if tag=="tired" && item=="door" {
            pitchSounds.trigger(64,at:state.clock,strength:0.91)
        }
        state.job?.demo?.flash=car.id
        state.job?.demo?.chime=1.92
        state.job?.demo?.attention=Float(index+1)
        emit("Cairn • "+tag+" "+item)
    }
    private func demoReturn() {
        if state.driving {toggleVehicle()}
        guard !state.driving else {return}
        if let i=state.parked.firstIndex(where:{$0.id==Dealer.Car.floor.rawValue}) {
            state.parked[i].storey = .deck(1)
        }
        state.job?.carID = -1
        state.job?.demo?.taking=nil
        state.job?.demo?.route = .direct
        state.job?.demo?.passenger=false
        state.job?.demo?.offRamp=false
        state.job?.demo?.lawDelay=nil
        state.job?.demo?.away=0
        state.job?.demo?.unlock=false
        state.cabJump=nil
        demoStage(.inspect)
        demoLine("wrong/back")
        say("Dilys’s car returned   •   Try the roof",3.8)
    }
    private func demoMachine(_ d:DemoRun) {
        if state.visitor?.exit.broken==true {say("The exit’s open");return}
        guard let range=visitorReach else {say("Stop facing H6 with the passenger window beside the slot");return}
        guard range != .tooFar else {demoOnce("machine/far",true);say("Move nearer the slot");return}
        if d.passenger {
            if range == .stepOut {
                state.job?.demo?.passenger=false
                let out=state.pos-right(state.direction)*1.46-state.direction*0.21
                state.job?.demo?.letOut=true
                state.job?.demo?.lastKerb=out
                demoLine("machine/gone")
                say("Imogen’s out. Go.",2.8)
            } else {
                demoLine("machine/near")
                say("Imogen has paid. She’s coming with you.",3)
            }
        } else if d.feePaid != true {
            demoOnce("roll/barrier",true);say("No ticket. Ram it or turn back for V8.");return
        } else {demoOnce("roll/ticket",true)}
        state.visitor?.openExit()
        sound?(.accept)
    }
    func demoAction() {
        guard let d=state.demo else {return}
        if d.stage == .settle {finishDemo();return}
        if let page=d.page {
            switch page {
            case .cups:
                if d.mugs.finished,let n=d.mugs.loan {demoAcceptLoan(n)}
                else if d.mugs.ready && d.mugs.chosen==nil {
                    state.job?.demo?.mugs.choose()
                    sound?(.beep)
                } else {say("Watch the middle key",1)}
            case .ledger:demoBookChoice(d)
            case .invitation:
                state.job?.demo?.talk=d.cursor
                state.job?.demo?.age=0
                state.job?.demo?.route = .show
                state.job?.demo?.unlock=true
                demoPage(nil);demoLine(d.cursor==0 ? "show/a":"show/b")
                demoLine("show/offer",false)
                say("Take the driver’s seat. Imogen’s coming.",3.2)
            case .offer:acceptDemoOffer(d)
            }
            return
        }
        if canPayReg {
            demoPay()
            if demoByBooth {demoLedger()}
            return
        }
        if canReturnNan {demoReturn();return}
        if isNearMachine {demoMachine(d);return}
        if let deal=showOffer {openDemoOffer(deal);return}
        if d.stage == .inspect && !state.motoring {
            if demoByBooth {demoLedger();return}
            if demoDoor {demoPlip();return}
            if demoBesideImogen && d.route == .direct {demoPage(.invitation);demoLine("show");return}
            if let car=candidate {
                if d.route == .roll && !d.unlock {demoPlip()} else {demoCheck(car)}
                return
            }
            if state.storey != nil {demoPlip();return}
        }
        if d.silent && state.driving {
            state.job?.demo?.silent=false
            alertDemo("Engine in the garage");return
        }
        say(d.task(state.law.level>0),3.1)
    }
}
