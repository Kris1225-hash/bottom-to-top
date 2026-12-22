import Foundation
import simd

/// A continuous Day Ticket 19 performance. The script uses the same
/// action and vehicle inputs as the player plus ordinary 60 Hz controls.
final class DemoDrive {
    enum Variant:String {case show,straight,roll}
    private typealias D=MultiStorey
    private typealias Z=ComfortZone
    private enum Beat {
        case hold(Float),quiet,walk(V2,Bool),offer,accept,mugs,borrow,board(Int),leave,doors
        case street(DemoStreet.Leg),ledger,readBook,detail(String),invite,answer,hide,unlock,garage,machine,h6Gap,escape,deal,settle,receipt
    }
    private let variant:Variant
    private var score=[Beat](),at=0,age:Float=0
    private var road:DemoStreet?
    private var h6Choices:[DemoStreet]=[]
    private var wheel:DemoWheel?
    private var loops=0
    private var pickedCup=false
    private(set) var frames=0,issue:String?,loan:Int?,peak=0,contacts=0
    private(set) var patrol=false,sighted=false,payment:Int?,remaining:Float=0
    private(set) var rollFrames=0,rollPeak:Float=0,rollCleared=false
    private(set) var chapter="Comfort Zone"
    var onEvent:((String)->Void)?
    var finished:Bool {at==score.count}

    init(_ game:Game, variant:Variant = .show) {
        self.variant=variant
        game.dayOut(Z.job)
        func walk(_ x:Float,_ z:Float,_ run:Bool=false)->Beat {.walk(D.at(x,z),run)}
        score=[.hold(1.04),.offer,.hold(2.52),.accept,.mugs,.quiet,.borrow,
               .street(.loan),.leave,.doors,
               walk(1.02,22.10),walk(5.7,22.1),walk(8.73,27.28),.ledger,.hold(3.7),.quiet,.readBook,.quiet,
               walk(5.65,24.7),walk(1.9,18.15),walk(1.9,-20.6,true),walk(-30.4,-20.6,true),
               walk(-30.4,-7.23),walk(-27.55,-7.23),walk(-27.55,-20.63),walk(-30.4,-20.63),
               walk(-30.4,-7.17),.quiet]
        if variant == .roll {score += [.hide,.quiet]}
        score += [walk(-13.4,-6.67,true),walk(-7.3,0.89),walk(8.32,11.95,true),walk(13.03,13.76)]
        if variant == .roll {score += [.unlock,.quiet]}
        score += [.detail("tired/seat"),.quiet,.detail("tired/door"),.quiet,.detail("tired/miles"),.quiet]
        if variant == .show {
            let invite=Z.reveal+V2(1.52,0.82)
            score += [walk(16.1,13.74),walk(16.1,18.25),.walk(invite,false),.invite,.hold(2.35),.quiet,.answer,.quiet,
                      walk(16.1,18.25),walk(16.1,13.72),walk(13.03,13.76)]
        }
        score += [.board(Z.Car.rooftop.rawValue),.doors,.hold(0.32),
               .garage,.quiet,.machine,.hold(1.22),.street(.h6Apron),.h6Gap,.escape,.street(.comfort),.quiet,.deal,.doors,
               .hold(2.15),.quiet,.settle,.receipt,.quiet]
    }

    private func next(_ caption:String="") {
        if !caption.isEmpty {
            chapter=caption
            onEvent?("\(frames)   \(caption)")
        }
        at+=1;age=0
    }
    private func failure(_ g:Game,_ description:String) {
        let pos=g.state.pos
        issue="\(frames) • \(description) • \(score[at]) • \(pos), yaw \(g.state.yaw) at \(g.state.speed) m/s • \(g.state.storey?.label ?? "street") • \(g.notice)"
    }

    /// Wait at the machine if a pedestrian is using the ramp. This pause
    /// happens before Reg sees the car leave and starts his report clock.
    private func apronWalkClear(_ g:Game)->Bool {
        let start=g.state.pos,end=V2(VisitorPass.idealStop.x,8611.60)
        let corridor=OBB((start+end)*0.5,V2(2.25,distance(start,end)))
        for walker in g.people where abs(walker.p.x-start.x)<11 && abs(walker.p.y-8605)<21 {
            let velocity=dir(walker.yaw)*walker.strideSpeed
            for t:Float in stride(from:0,through:4.6,by:0.25) {
                if corridor.distanceTo(walker.p+velocity*t)<0.54 {return false}
            }
        }
        return true
    }

    func tick(_ g:Game,_ dt:Float=1/60)->Control {
        guard !finished,issue==nil else {return Control()}
        age+=dt;frames+=1
        let s=g.state
        peak=max(peak,s.law.level);contacts=max(contacts,s.contacts)
        patrol=patrol || !s.law.cops.isEmpty
        sighted=sighted || (s.law.seen && !s.law.cops.isEmpty)
        if case .failed(let text)=g.mode {failure(g,text);return Control()}
        if g.mode == .wrecked || g.mode == .busted {failure(g,"lost the car");return Control()}
        switch score[at] {
        case .hold(let seconds):
            if age>=seconds {next()}
        case .quiet:
            if g.boxQuiet && age>0.22 {next()}
            else if age>42 {failure(g,"dialogue did not finish")}
        case .walk(let p,let run):
            let delta=p-s.pos,d=length(delta)
            if d<0.14 {next();return Control()}
            if age>16 || s.motoring {failure(g,"blocked walk to \(p)");return Control()}
            return Control(run:run && d>4.3,movement:unit(delta)*clamp(d*1.67,0.14,1))
        case .offer:
            g.action()
            if g.mode == .brief(Z.job) {next("Comfort's offer")}
            else {failure(g,"no offer from Day Ticket 19")}
        case .accept:
            g.action()
            if g.state.demoPage == .cups {next("Keys under the mugs")}
            else {failure(g,"could not accept Demonstrator")}
        case .mugs:
            guard let cups=s.demo?.mugs,s.demoPage == .cups else {failure(g,"cups unavailable");return Control()}
            if cups.finished && g.boxQuiet {
                g.action()
                if let id=g.state.demo?.loan,g.state.demo?.stage == .approach {loan=id;next("Loan \(id)")}
                else {failure(g,"the mug game did not grant a loan")}
            } else if cups.ready && cups.chosen==nil && g.boxQuiet {
                // Follow the green key through this specific shuffle to
                // exercise the height restriction with the same controls.
                if !pickedCup {
                    if cups.reward(cups.cursor) != MugGame.armchair {
                        g.demoBrowse(cups.reward((cups.cursor+1)%3)==MugGame.armchair ? 1:-1)
                    }
                    pickedCup=true
                }
                else {g.action()}
            }
            else if age>50 {failure(g,"mug game did not resolve")}
        case .borrow:
            guard let loan,let car=s.parked.first(where:{$0.id==loan}) else {failure(g,"loan car missing");return Control()}
            let driver=right(dir(car.yaw))*1.62
            let path:[Beat]=[.walk(Z.point(0,6.46),false),.walk(car.p+driver-dir(car.yaw)*2.45,false),
                             .walk(car.p+driver+dir(car.yaw)*0.22,false),.board(loan),.doors,.quiet]
            score.insert(contentsOf:path,at:at+1);next()
        case .board(let id):
            g.toggleVehicle()
            if g.state.car?.id==id {next(id==loan ? "Drive Comfort's loan car":variant == .show ? "Imogen in the Cairn":variant == .roll ? "Cairn engine off":"Take the Cairn") }
            else {failure(g,"could not get in car \(id)")}
        case .leave:
            g.toggleVehicle()
            if !g.state.motoring {next("Meridian, on foot")}
            else {failure(g,"blocked driver's door")}
        case .doors:
            if g.transfer==nil && age>0.24 {next()}
            else if age>6 {failure(g,"transfer did not finish")}
        case .street(let leg):
            if road==nil {
                do {road=try DemoStreet(g,leg)} catch {failure(g,String(describing:error));return Control()}
            }
            let input=road!.control(g,dt)
            if let error=road!.issue {failure(g,road!.diagnostic+" • "+error)}
            else if road!.finished {
                let label:String=leg == .loan ? "H6 inbound, parked":leg == .h6Apron ? "H6 give way":
                    leg == .comfort ? "Back at Comfort Zone":"H5 after pursuit"
                road=nil;next(label)
            }
            return input
        case .ledger:
            guard s.demo?.stage == .inspect else {failure(g,"Reg has not greeted Jo");return Control()}
            if !g.demoByBooth {failure(g,"ledger outside interaction radius");return Control()}
            g.action()
            if g.state.demoPage == .ledger && g.state.demo?.feePaid==true {next("£1 and the mileage book")}
            else {failure(g,"Reg did not take payment and show the book")}
        case .readBook:
            g.action()
            if g.state.demo?.readBook==true && g.state.demo?.stoleTin==false && g.state.demoPage==nil {next("Leave the tin")}
            else {failure(g,"wrong ledger choice")}
        case .detail(let item):
            g.action()
            if g.state.demo?.seen.contains(item)==true {next(item)}
            else {failure(g,"inspect missed \(item) near \(g.candidate?.id ?? -1)")}
        case .invite:
            g.action()
            if g.state.demoPage == .invitation {next("Imogen's invitation")}
            else {failure(g,"Imogen outside interaction radius")}
        case .answer:
            g.action()
            if g.state.demo?.route == .show && g.state.demoPage==nil {next("Offer to demonstrate the car")}
            else {failure(g,"test drive wasn't offered")}
        case .hide:
            g.action()
            if g.state.demo?.route == .roll && g.state.demo?.unlock==false {next("Send Imogen downstairs")}
            else {failure(g,"the roof door cue did not choose silent roll")}
        case .unlock:
            g.action()
            if g.state.demo?.route == .roll && g.state.demo?.unlock==true {next("Unlock the roof Cairn with the plipper")}
            else {failure(g,"the plipper did not open the roof car")}
        case .garage:
            if variant == .roll {
                guard s.quietCairn,s.law.level==0,s.demo?.seenBrake==false,s.demo?.rattles==0 else {
                    failure(g,"the silent descent alerted the sentries");return Control(brake:true)
                }
                if g.demoLevel==1 {
                    rollFrames+=1;rollPeak=max(rollPeak,s.speed)
                }
            }
            if wheel==nil {wheel=DemoWheel(start:.rooftop,route:.closeTicket)}
            let input=wheel!.control(s,dt)
            if wheel!.finished {
                if g.visitorReach == .window && (s.demo?.passenger==true)==(variant == .show) {
                    if variant == .roll {
                        rollCleared=rollFrames>180 && s.demo?.seen.contains("roll/pass")==true
                        if !rollCleared {failure(g,"missed the silent Level 1 beat");return Control(brake:true)}
                    }
                    next("H6 machine, passenger window")
                } else {failure(g,"wrong H6 ticket position")}
                wheel=nil
            } else if wheel!.lineLost || age>75 {failure(g,"lost garage line")}
            return input
        case .machine:
            guard apronWalkClear(g) else {
                if age>20 {failure(g,"foot traffic did not clear the H6 apron")}
                return Control(brake:true)
            }
            g.action()
            if (g.state.visitor?.exit.hold ?? 0)>0 && (g.state.demo?.passenger==true)==(variant == .show) {
                next(variant == .show ? "Imogen pays from her seat":"Use Reg’s paid ticket")
            }
            else {failure(g,"barrier did not release")}
        case .h6Gap:
            if h6Choices.isEmpty {
                do {
                    let east=try DemoStreet(g,.escape),west=try DemoStreet(g,.escapeWest)
                    h6Choices=variant == .show ? [east,west]:[west,east]
                }
                catch {failure(g,String(describing:error));return Control(brake:true)}
            }
            if let available=h6Choices.first(where:{$0.h6Gap(g)}) {
                road=available
                score.insert(.street(available.leg),at:at+1)
                next(available.leg == .escape ? "Turn east onto H6":"Turn west onto H6")
            } else if age>18 {failure(g,"no traffic gap at H6")}
            return Control(brake:true)
        case .escape:
            if s.demo?.stage == .choice && s.law.level==0 && s.escapes>0 {
                next("Patrol lost, Comfort ahead")
            } else if loops<2 {
                loops+=1;score.insert(contentsOf:[.street(.anotherBlock),.escape],at:at+1)
                next("Another block to lose the patrol")
            } else {failure(g,"patrol still present after two additional blocks")}
        case .deal:
            guard g.showOffer == .pitch,s.law.level==0,(s.demo?.passenger==true)==(variant == .show) else {
                failure(g,"Comfort handover unavailable");return Control()
            }
            remaining=s.job?.time ?? 0
            g.action()
            if g.state.demoPage == .offer {next("Tell Comfort what Reg did")}
            else {failure(g,"no handoff conversation")}
        case .settle:
            g.action()
            if g.state.demo?.stage == .settle {next("Comfort takes the keys")}
            else {failure(g,"no deal")}
        case .receipt:
            if case .summary(let id,let amount)=g.mode,id==Z.job {
                if payment==nil {payment=amount;age=0;onEvent?("\(frames)   Demonstrator receipt £\(amount)")}
                if age>3.7 {g.action();next("Long Stay is yours")}
            } else if age>39 {failure(g,"no receipt after the handoff")}
        }
        return Control()
    }
}
