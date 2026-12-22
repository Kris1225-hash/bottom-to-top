import Foundation
import simd

// Door indices correspond to PennyBank.doorway. The two entries never
// close on a customer and the back door unlatches from the inside.
final class BankRoom {
    var bank=SafeHarbour()
    var entry:HarbourDrive?
    var unlocked=false
    var posture:Float=0
    var viewing=false
    var lastKnock:Float=0
    var doorLift:Float=1
    var front:Bool {entry == .motor}
    var powerCut=false
    var event=0,serial=0,count=1
    var coinX:Float=0
    var nextStep:Float=0
    var hover:Float=0
    var recoil:Float=0
    var foley:Float=0
    var winAlighted:Float?
    var current:Bool {front && !powerCut}
    func shut(_ i:Int)->Bool {
        if i==2 {return !unlocked}
        return (i==0 ? !front : entry != .hand) || doorLift<0.94
    }
    func obstacle(_ p:V2,_ r:Float)->V2 {
        if distance_squared(PennyBank.centre,p)>sq(6) {return .zero}
        var q=p
        for i in 0...2 where shut(i) {q+=PennyBank.doorway(i).push(q,radius:r)}
        return q-p
    }
}

enum OpeStage:Int,Codable {
    case doors, cabinet, telephone, safe, ledger, keys, escape, yard, driving, delivery, ending
}
struct PennyDiary:Codable {
    var paid=0 // 1 is the money, 2 is the visit
    var last=0
    var best:Int?
    var intro=false,sign=false
    var choice:String {paid==0 ? "pitch":paid==3 ? "drill":paid==1 ? "again/money":"again/win"}
    var valid:Bool {(0...3).contains(paid) && (0...4096).contains(last) && best.map{(1...4096).contains($0)} != false}
}
struct ChangeRun:Codable {
    var stage:OpeStage = .doors
    var hand:Bool?
    var played=false,playing=false
    var page:Int?
    var board:HarbourSave?
    var seen=Set<String>()
    var mainsOff=false
    var bangs=0
    var called=false
    var waited:Float=0
    var gap:Float=0
    var curtain:Float=0
    var crossingWait:Float?
    var journey:Float=0
    var jolts=0
    var wonByHand=false
    var tagSeen=false
    var courtesy=0
    var money:Bool?
    var missed=0
    var cabinetBeat:Float=0
    var prior:PennyDiary
    var lockedOut:Bool {stage.rawValue>=OpeStage.escape.rawValue}
    var inTransit:Bool {lockedOut && stage != .ending}
    var moving:Bool {playing || page != nil || stage == .ending}
    var goals:[String] {
        typealias P=PennyBank
        switch stage {
        case .doors:return [P.main,P.crank]
        case .cabinet:return [P.push]
        case .telephone:return [P.call]
        case .safe,.ledger:return [P.vault]
        case .keys:return [P.key]
        case .escape:return [P.exit]
        case .yard:return prior.paid==1 ? [P.second]:prior.paid==2 ? [P.first]:[P.first,P.second]
        case .driving:return [P.bay]
        case .delivery,.ending:return [P.gate]
        }
    }
    func task(_ hot:Bool)->String {
        switch stage {
        case .doors:return "Switch on the front or open the side door"
        case .cabinet:return played ? "Win the key on Safe Harbour":"Try the middle machine"
        case .telephone:return "Answer the red phone in the booth"
        case .safe:return "Use the key on the strongroom"
        case .ledger:return "Read the little book on the shelf"
        case .keys:return "Lift the keys from the nail"
        case .escape:return "Take the yard door behind the machines"
        case .yard:return prior.paid==1 ? "Take Win in the Kestrel":prior.paid==2 ? "Take the money in the van":"Choose the van or take Win in the Kestrel"
        case .driving:return hot ? "Lose the patrol before you stop":"Park opposite the blue gate in Penryn"
        case .delivery:return hot ? "Keep them away from the house":money==true ? "Take the book across to Mr Keast":"Open the gate for Win"
        case .ending:return "Wait at the crossing"
        }
    }
}

extension Run {
    var penny:ChangeRun? {job?.change}
    var atBank:Bool {penny?.moving==true}
    var validChange:Bool {
        if pennyBook?.valid==false {return false}
        guard let j=job,j.id==PennyBank.job else {return penny==nil}
        guard let b=j.change,b.prior.valid,j.stage==b.stage.rawValue,!cycling,!aboard,ride==nil,blackbird?.order==nil,
              j.flowers==nil,j.shift==nil,j.tail==nil,j.survey==nil,j.film==nil,j.pressing==nil,
              (0...3).contains(b.bangs),b.seen.count<=128,b.seen.allSatisfy({$0.utf8.count<=90}),
              b.page.map({(0...2).contains($0)}) != false,
              b.page==nil || b.stage == .ledger, !b.playing || b.stage == .cabinet || b.stage == .telephone,
              b.crossingWait.map({$0.isFinite && $0>=0 && $0<=KeastCrossing.giveUpAfter}) != false,
              [b.waited,b.gap,b.curtain,b.journey,b.cabinetBeat].allSatisfy({$0.isFinite && $0>=0 && $0<=100000}),
              (0...4096).contains(b.missed),(0...3).contains(b.courtesy),(0...2).contains(b.jolts),
              (0...203).contains(j.time),(!motoring || b.stage == .driving),!projecting,trial==nil else {return false}
        if let h=b.hand {
            guard let board=b.board,board.valid,board.byHand==h,b.stage != .doors,
                  board.paidOut==(b.stage.rawValue>OpeStage.cabinet.rawValue) else {return false}
        } else if b.stage != .doors || b.board != nil {return false}
        if let money=b.money {
            guard b.stage.rawValue>=OpeStage.driving.rawValue,
                  j.carID==(money ? PennyBank.van:PennyBank.car),car?.id==nil || car?.id==j.carID else {return false}
        } else if b.stage.rawValue>=OpeStage.driving.rawValue {return false}
        if b.lockedOut {
            for id in [PennyBank.van,PennyBank.car] {
                let fleet=parked.filter{$0.id==id}+(car?.id==id ? [car!]:[])
                guard fleet.count==1,fleet[0].model==(id==PennyBank.van ? .van:.classic) else {return false}
            }
        }
        return true
    }
    func pennyPitch()->AirScene {
        let key=pennyBook?.choice ?? "pitch"
        let all=SmallChangeLines.scenes
        func say(_ who:String)->AirReply {
            let pair=all[key+"/"+who]!
            return AirReply(pair[0].1,pair[1].1)
        }
        return AirScene("win",all[key]![0].1,say("a"),say("b"))
    }
    func pennyReceipt(_ j:ActiveJob)->[AirLine] {
        let b=j.change,prior=b?.prior.paid ?? 0
        let money=b?.money==true
        let last=prior==3 ? "drill":prior != 0 ? "both":money ? "money":"win"
        return (SmallChangeLines.scenes["receipt/"+last] ?? []).map{AirLine($0.0,$0.1)}
    }
}

extension Game {
    func resetBank() {
        change=BankRoom()
        if let b=state.penny {
            if let board=b.board,let sea=try? SafeHarbour(restoring:board) {change.bank=sea}
            change.entry=b.hand.map{$0 ? .hand:.motor}
            change.unlocked=b.lockedOut;change.powerCut=b.mainsOff
            change.viewing=b.moving
        }
    }
    func bankSpeech(_ id:String,_ interrupt:Bool=false,_ onlyIfQuiet:Bool=false) {
        if onlyIfQuiet && state.story?.queue.isEmpty==false {return}
        let front=change.current && PennyBank.inside(state.pos)
        let met=state.done.contains(1)
        let suffixes=(front ? (met ? ["/front/met","/front"]:["/front"]):[])+(met ? ["/met"]:[])+[""]
        let deck=SmallChangeLines.scenes
        guard let line=suffixes.lazy.compactMap({deck[id+$0]}).first else {return}
        let total=String(change.bank.coinsIn)
        let lines=line.filter{$0.0 != "print"}.map{AirLine($0.0,$0.1.replacingOccurrences(of:"{coins}",with:total))}
        var k=0
        while k<lines.count {
            let group=Array(lines[k..<min(lines.count,k+6)])
            logCut("Small change   /   "+group[0].name,group,interrupt:k==0 && interrupt)
            k+=group.count
        }
    }
    func beforeBank() {
        let p=state.pos
        guard state.job==nil,state.ride==nil,state.blackbird?.order==nil,state.law.level==0,
              !state.cycling,!state.aboard,state.trial==nil,state.story?.queue.isEmpty != false,
              state.pennyBook?.paid ?? 0 == 0,distance_squared(PennyBank.centre,p)<sq(375) else {return}
        var diary=state.pennyBook ?? PennyDiary()
        if state.driving && !diary.intro {
            diary.intro=true;bankSpeech("ring");state.pennyBook=diary
        } else if !state.driving && distance_squared(PennyBank.meet,p)<sq(8.5) && !diary.sign {
            diary.sign=true;diary.intro=true;bankSpeech("sign");state.pennyBook=diary
        }
    }

    func bankNear(_ site:Site,_ p:V2)->Bool {
        guard site.story==PennyBank.job else {return true}
        let q=PennyBank.local(p)
        switch site.id {
        case PennyBank.start:return q.y>2.95 && distance_squared(site.p,p)<sq(2.64)
        case PennyBank.crank:return q.x>3.36 && distance_squared(site.p,p)<sq(1.29)
        case PennyBank.main:return q.y>2.84 && distance_squared(site.p,p)<sq(1.41)
        case PennyBank.call,PennyBank.vault,PennyBank.key,PennyBank.push,PennyBank.exit:
            return PennyBank.inside(p) && distance_squared(site.p,p)<sq(1.19)
        case PennyBank.bay:return distance_squared(site.p,p)<sq(3.06)
        case PennyBank.gate:return distance_squared(site.p,p)<sq(KeastLane.deliveryRadius)
        default:return true
        }
    }
    func bankStage(_ next:OpeStage) {
        if next == .delivery && state.penny?.stage == .driving {
            // A nearside exit uses the same door. Win waits for Jo's
            // visual transfer to finish before she opens it again.
            let delay=transfer.flatMap { $0.side<0 ? $0.duration-$0.age:nil } ?? 0
            change.winAlighted=state.clock+max(0,delay)
        }
        if next == .driving {change.winAlighted=nil}
        state.job?.change?.stage=next;state.job?.stage=next.rawValue
        state.job?.change?.waited=0;jobChoice=0;state.job?.plan=0;nav=NavPath()
        change.viewing=state.atBank
        refresh()
        emit("Small change  /  "+String(describing:next))
    }

    func useBank()->Bool {
        guard let job=state.job,let b=job.change else {return false}
        if b.stage == .ending {
            if let money=b.money,b.curtain>=KeastCrossing.finishAt(money) {finishChange(job)}
            return true
        }
        if b.playing {
            if b.stage == .telephone {stepBackFromBank()}
            else {releaseCoin()}
            return true
        }
        if let page=b.page {
            if page==0 && change.current {
                change.powerCut=true;state.job?.change?.mainsOff=true;bankCue(7)
            }
            if page<2 {
                state.job?.change?.page=page+1
                bankSpeech(page==0 ? "book/two":"book/last",true)
                sound?(.scan)
            } else {
                state.job?.change?.page=nil
                bankStage(.keys);bankSpeech("strong/stop",true);sound?(.pickup)
            }
            return true
        }
        guard let here=closest,b.goals.contains(here.id) else {
            if b.stage == .yard || b.stage == .driving {say(state.driving ? b.task(state.law.level>0):"Use the vehicle door  /  F",2)}
            else {say(b.task(state.law.level>0),2)}
            return true
        }
        guard !state.driving else {say("Stop and step out first");return true}
        switch b.stage {
        case .doors:
            let side=here.id==PennyBank.crank
            change.entry=side ? .hand:.motor
            change.bank=SafeHarbour(drive:side ? .hand:.motor)
            change.bank.crankEngaged = !side
            change.bank.aim(0.042)
            change.doorLift=0
            state.job?.change?.hand=side
            state.job?.change?.board=change.bank.snapshot()
            bankSpeech(side ? "door/side":"door/front",true)
            if side && job.reply==1 {
                state.job?.change?.bangs=1;bankSpeech("door/coat");bankSpeech("bang/one")
            } else if !side {bankCue(7)}
            sound?(.latch)
            bankStage(.cabinet)
        case .cabinet:
            state.pos=PennyBank.play;state.yaw=angle(PennyBank.yaw+pi)
            state.lift=0;state.airborne=0;state.velocity = .zero
            state.job?.change?.playing=true;state.job?.change?.played=true
            change.viewing=true;change.bank.crankEngaged=true
            state.job?.change?.board=change.bank.snapshot()
            bankSpeech(b.played ? "push/back":"push/first",true)
            noticeClock=0;regionClock=0;showIntro=0
        case .telephone:
            bankCue(9);sound?(.pickup)
            bankStage(.safe)
            let replay=b.prior.paid>0
            bankSpeech(replay ? (b.prior.paid==3 ? "drill/phone":"again/phone"):"phone/hello",true)
            if replay && b.prior.paid != 3 {
                let n=change.bank.coinsIn
                bankSpeech(n==b.prior.last ? "again/same":n<b.prior.last ? "again/better":"again/worse")
            } else if !replay {bankSpeech("phone/many")}
        case .safe:
            sound?(.latch)
            if b.prior.paid>0 {
                bankStage(.keys)
                bankSpeech(b.prior.paid==3 ? "drill/strong":b.prior.choice+"/nail",true)
                change.powerCut=true;state.job?.change?.mainsOff=true
            } else {
                bankStage(.ledger);bankSpeech("strong/empty",true);bankSpeech("strong/book")
            }
        case .ledger:
            state.job?.change?.page=0;change.viewing=true
            state.velocity = .zero;state.airborne=0;state.lift=0
            bankSpeech("book/one",true)
            if change.current {bankSpeech("book/off")}
            noticeClock=0;sound?(.scan)
        case .keys:liftBankKeys()
        case .escape:
            bankStage(.yard);sound?(.latch)
        case .delivery:
            if state.law.level>0 {say("Keep them away from the house");return true}
            if let lane=catalog.keastLane,let money=b.money,
               let parked=state.parked.first(where:{$0.id==job.carID}),
               KeastCrossing(lane:lane,protected:false).parkedBlocks(parked.box,money) {
                say(keastParkingHint);return true
            }
            if b.money==false && !b.seen.contains("face") && b.prior.paid != 3 {
                state.job?.change?.seen.insert("face")
                bankSpeech("win/face",true)
            }
            state.job?.change?.curtain=0
            state.job?.change?.crossingWait=nil
            bankStage(.ending)
            bankSpeech(b.money==true ? "end/money":"end/win",true)
            noticeClock=0
        default:say("Use the vehicle door  /  F")
        }
        refresh()
        store(true)
        return true
    }
}

extension Game {
    func stepBackFromBank() {
        guard let b=state.penny,b.playing || b.page != nil else {return}
        state.job?.change?.playing=false;state.job?.change?.page=nil
        change.viewing=false
        if b.hand==true {change.bank.crankEngaged=false}
        if b.playing {state.job?.change?.board=change.bank.snapshot()}
        refresh()
    }
    func bankCue(_ event:Int,_ count:Int=1) {
        change.serial &+= 1;change.event=event
        change.coinX=change.bank.aimX/HarbourCabinet.aimLimit
        change.count=clamp(count,1,32)
    }
    func releaseCoin() {
        let machine=change.bank
        guard state.penny?.playing==true,!machine.won else {return}
        if machine.coinsIn>=80 {
            if machine.mercyThump() {
                change.recoil=1;bankCue(6)
                state.job?.change?.board=machine.snapshot()
            }
        } else if machine.drop() {
            bankCue(1);change.hover=0.22
            collectChimes()
            state.job?.change?.board=machine.snapshot()
        }
    }
    func rapGlass() {
        guard state.penny?.playing==true else {return}
        if change.bank.coinsIn>=80 {releaseCoin();return}
        if change.bank.thump() {
            change.recoil=1;collectChimes()
            state.job?.change?.board=change.bank.snapshot()
        } else if change.bank.handThumps==3 {say("Mrs Jelbert has already called",2.1)}
    }
    func turnHandle() {
        guard state.penny?.playing==true,change.bank.drive == .hand,!change.bank.won else {return}
        change.bank.crankEngaged.toggle()
        state.job?.change?.board=change.bank.snapshot()
        if !change.bank.crankEngaged && state.job?.reply==1 {bankAside("push/wind")}
    }
    private func bankAside(_ key:String,_ force:Bool=false) {
        guard let b=state.penny,!b.seen.contains(key) else {return}
        if !force && (b.gap>0 || state.story?.queue.isEmpty==false) {return}
        state.job?.change?.seen.insert(key)
        state.job?.change?.gap=5
        bankSpeech(key,force)
    }
    private func collectChimes() {
        let m=change.bank
        var noise=0,n=0
        m.drainEvents { event in
            switch event {
            case .coinIn(let total,let lit):
                if m.drive == .hand && state.job?.reply==1 && total<=3 {
                    state.job?.change?.courtesy=total
                    if total==3,let line=SmallChangeLines.scenes["push/now"]?.last {logCut("Small change   /   WIN",[AirLine(line.0,line.1)])}
                }
                state.job?.change?.cabinetBeat=0
                let misses=lit ? 0:(state.penny?.missed ?? 0)+1
                state.job?.change?.missed=misses
                if state.penny?.tagSeen==true {break}
                if total==4 {bankAside("push/note")}
                if total==12 {bankAside("push/next")}
                if total==16 {bankAside(state.done.contains(10) ? "push/bells":state.done.contains(4) ? "push/crane":change.current ? "push/organ":"push/ever")}
                if total==23 {bankAside("push/glass")}
                if misses>=3 {bankAside("push/miss")}
            case .keyAtEdge(let shelf):
                if shelf == .upper {bankAside("push/edge")}
            case .coinOff(let shelf):
                n+=1;noise=max(noise,shelf == .upper ? 2:3)
                if shelf == .lower && state.penny?.tagSeen==false {bankAside("push/one")}
            case .sideGuard:
                if m.coinsIn>=10 && state.penny?.tagSeen==false {bankAside("push/sides")}
            case .heard:break
            case .mercyAvailable:break
            case .thump:
                noise=6
                if m.drive == .hand {
                    let bangs=min(3,(state.penny?.bangs ?? 0)+1)
                    state.job?.change?.bangs=bangs
                    bankAside(["","bang/one","bang/two","bang/three"][bangs],true)
                } else {bankAside("push/thump")}
            case .tagUp:
                state.job?.change?.tagSeen=true
                bankSpeech("push/mum",true);noise=max(noise,4)
            case .keyInCup(let assisted):
                noise=5
                state.job?.change?.wonByHand=assisted
                state.job?.change?.board=m.snapshot()
                bankStage(.telephone)
                let replay=state.penny?.prior.paid ?? 0
                bankSpeech(assisted ? "push/mercy":replay==0 ? "push/won":replay==3 ? "drill/won":"again/won",true)
            }
        }
        if noise>0 {bankCue(noise,max(1,n))}
    }
    func advanceBankRoom(_ dt:Float,_ input:Control) {
        guard let b=state.penny else {return}
        change.doorLift=min(1,change.doorLift+dt*(change.front ? 0.81:1.93))
        change.recoil=max(0,change.recoil-dt*3.75)
        change.hover=max(0,change.hover-dt)
        change.foley=max(0,change.foley-dt*1.31)
        if b.stage == .telephone && b.playing && b.waited>1.67 {stepBackFromBank()}
        if b.stage == .telephone && b.waited>1.51 {bankAside("phone/ring")}
        guard b.stage == .cabinet || (b.stage == .telephone && b.playing) else {return}
        let m=change.bank
        if b.playing {
            let inputX=abs(input.steer)>0.08 ? input.steer:0
            m.aim(m.aimX-inputX*dt*(input.run ? 0.105:0.358))
            state.job?.change?.cabinetBeat=min(60,b.cabinetBeat+dt)
            if b.cabinetBeat>14 && !b.tagSeen {bankAside("push/idle")}
        } else if !b.played && PennyBank.inside(state.pos) && state.job?.reply==0 {bankAside("door/card")}
        change.nextStep+=dt
        while change.nextStep>=SafeHarbour.stepSeconds-0.000001 {
            change.nextStep=max(0,change.nextStep-SafeHarbour.stepSeconds)
            m.tick()
        }
        collectChimes()
        state.job?.change?.board=m.snapshot()
    }
    func bankParking() -> (ShillingYard.BankParking,ShillingYard.BankParking)? {
        catalog.shillingYard?.bankParking(catalog,around:state.parked)
    }

    func liftBankKeys() {
        guard let (van,car)=bankParking() else {
            fail("Loading yard blocked • cancel the job and clear the yard")
            return
        }
        state.parked += [van.car,car.car]
        change.unlocked=true;bankCue(8)
        let again=state.penny?.prior.paid ?? 0
        bankStage(.escape)
        bankSpeech(again==0 ? "bell":"bell/again",true)
        if again==0 {bankSpeech("fine")}
    }

    func bankWheel()->Bool {
        guard let b=state.penny else {return false}
        if b.moving {stepBackFromBank();return true}
        if state.driving {
            if let lane=catalog.keastLane,distance_squared(state.pos,lane.bay)<sq(3.42),
               abs(state.speed)<1.49,b.called,state.law.level==0 {
                if let money=b.money,keastWouldBlock(lane,money) {say(keastParkingHint);return true}
                return false
            }
            say(!b.called ? "Make it out of Truro first":state.law.level>0 ? "Lose the patrol first":"Stop in the lay-by opposite the blue gate",2.56)
            return true
        }
        guard b.stage == .yard || b.stage == .delivery else {say(b.task(false));return true}
        refresh()
        guard let i=nearbyCar else {say("Stand by the driver’s door");return true}
        let id=state.parked[i].id
        if b.stage == .delivery {return id != state.job?.carID}
        if id==PennyBank.car && b.prior.paid != 2 || id==PennyBank.van && b.prior.paid != 1 {return false}
        say(b.task(false));return true
    }
    func bankDepart(_ car:Parked) {
        guard let b=state.penny else {return}
        if b.stage == .delivery {bankStage(.driving);return}
        guard b.stage == .yard,car.id==PennyBank.car || car.id==PennyBank.van else {return}
        let money=car.id==PennyBank.van
        state.job?.carID=car.id;state.job?.change?.money=money
        bankStage(.driving)
        bankSpeech(money ? "yard/van":"yard/win",true)
        if money && b.prior.paid != 3 {bankSpeech("van/heavy")}
        say(money ? "Parcel 83    /    105,309 tuppences":"Kestrel ’71    /    A passenger",3.5)
    }

    func bankImpact(_ amount:Float) {
        guard amount>2,let b=state.penny,b.stage == .driving,let money=b.money else {return}
        change.foley=1
        guard b.jolts<2 else {return}
        state.job?.change?.jolts=b.jolts+1
        let line=money ? (b.jolts==0 && amount<11 ? "van/shift":"van/spill"):(b.jolts==0 ? "win/bump":"win/bump/two")
        if (state.story?.queue.count ?? 0)<4 {bankSpeech(line)}
    }

    func advanceSmallChange(_ dt:Float) {
        guard let job=state.job,let b=job.change else {return}
        state.job?.change?.waited=min(86400,b.waited+dt)
        state.job?.change?.gap=max(0,b.gap-dt)
        if b.stage == .ending {
            if advanceKeastEnding(b,dt) {finishChange(job)}
            return
        }
        if b.stage == .keys && b.waited>=2 {change.powerCut=true;state.job?.change?.mainsOff=true}
        if !b.inTransit {return}
        if job.time<=dt {fail("Number six remembered the police station");return}
        state.job?.time=job.time-dt
        guard let lane=catalog.keastLane,let yard=catalog.shillingYard else {fail("No route to Penryn");return}
        if b.stage == .escape && !PennyBank.inside(state.pos) {bankStage(.yard)}
        if b.stage == .yard && distance_squared(state.pos,yard.van)<sq(15) {bankAside("yard")}
        let noisy=b.bangs==3
        let time=job.contract.seconds-job.time
        let delay:Float=job.reply==0 ? 8:0
        let inCar=b.stage == .driving
        let escaped=inCar && (b.waited>delay+(noisy ? 0.5:4.25) || distance_squared(state.pos,yard.van)>sq(310))
        if !b.called && (escaped || time>=60+delay) {
            state.job?.change?.called=true
            wanted(noisy || b.hand==false ? 2:1,noisy ? "Mrs Jelbert rang in":"Penny Bank alarm")
            bankSpeech(b.prior.paid==3 ? "drill/police":b.money==true ? "van/police":"win/police",true)
        }
        if b.stage == .delivery {
            if state.law.level>0 {bankAside(b.money==true ? "van/wait":"win/wait")}
            return
        }
        guard inCar,let money=b.money else {return}
        if !state.driving {
            if distance_squared(state.pos,lane.bay)<sq(9.7),state.parked.contains(where:{$0.id==job.carID && distance_squared($0.p,lane.bay)<sq(3.59)}) {
                bankStage(.delivery);say(money ? "Walk the book across":"Open the blue gate")
            } else {fail("Left the car on the road")}
            return
        }
        if state.car?.id != job.carID {fail("Wrong car for the crossing");return}
        let d=distance(state.pos,lane.bay)
        if state.integrity<28 {fail(money ? "The last sack split":"Win asked to get out");return}
        if state.law.level>0 && d<87 {bankAside(money ? "van/wait":"win/wait")}
        if d<6 && state.law.level==0 && abs(state.speed)<3.6 && b.called {
            if noticeClock<0 {
                say(keastWouldBlock(lane,money) ? keastParkingHint:"Step out and cross on foot",2)
            }
        }
        if b.prior.paid==3 {bankAside(money ? "drill/van":"drill/win");return}
        let name=money ? "van/":"win/"
        if state.law.level==0 {
            state.job?.change?.journey=b.journey+dt
            if b.called && d<285 {
                bankAside(name+"verge")
                if !money && d<194 && !b.seen.contains("face") && state.story?.queue.isEmpty != false && b.gap==0 {
                    state.job?.change?.seen.insert("face");bankSpeech("win/face")
                }
            } else if b.journey>8 {bankAside(name+"boat")}
            if b.called && d>=285 {bankAside(name+"lost")}
        } else if !money && state.mph>65 {bankAside("win/fast")}
        if distance_squared(state.pos,catalog.site("toll").p)<sq(85) {bankAside(name+"finn")}
    }
    private func finishChange(_ j:ActiveJob) {
        guard mode == .street,let b=j.change,b.stage == .ending else {return}
        var diary=b.prior
        diary.paid |= b.money==true ? 1:2
        diary.last=change.bank.coinsIn
        if !b.wonByHand {diary.best=min(diary.best ?? diary.last,diary.last)}
        state.pennyBook=diary
        state.parked.removeAll{$0.id==PennyBank.van || $0.id==PennyBank.car}
        change=BankRoom()
        complete(j)
    }
}

// The loading pad is wide enough to keep two nose-out bays when a player
// leaves a vehicle here. Only the mission cars are assigned spaces.
extension ShillingYard {
    struct BankParking {
        let car: Parked
        let exit: [V2]

        var driverDoor: V2 {
            let door = DoorShape(car.model), f = dir(car.yaw)
            return car.p + right(f)*(door.x+0.65) + f*(door.back-0.175)
        }

        // Reserve the complete body with room for low-speed steering error.
        var corridor: [OBB] {
            let size = V2(car.model.width+0.57,car.model.length+0.57)
            return exit.indices.map { i in
                let f = exit[min(i+1,exit.count-1)]-exit[max(0,i-1)]
                return OBB(exit[i],size,i == 0 ? car.yaw:yawOf(f))
            }
        }
    }

    func bankParking(_ c: Catalog, around parked: [Parked]) -> (BankParking,BankParking)? {
        guard let road = c.world.roads.first(where: { $0.a == "carland" && $0.code == "B3274" }),
              !parked.contains(where: { $0.id == PennyBank.van || $0.id == PennyBank.car }) else {return nil}
        let nearby = parked.filter { distance_squared($0.p,gate)<sq(40) }
        let occupied = nearby.map(\.box)
        let anchor = xz(frame.origin)
        let walls = [-1,0,1].flatMap { x in
            [-1,0,1].flatMap { z in c.walls[Tile(anchor,32).offset(x,z)] ?? [] }
        }
        let fixed = walls.filter { distance_squared($0.shape.p,gate)<sq(45) || $0.shape.half.max()>18 }.map(\.shape)
        let solid = fixed+occupied

        struct Bay {
            let point: V2
            let angle: Float
            let station: Float
            let leads: [Float]
        }
        let normal = carYaw-frame.yaw
        let vanSlots = [
            Bay(point:Self.vanLocal,angle:normal,station:10,leads:[9]),
            Bay(point:V2(14.45,0.30),angle:-0.40,station:13,leads:[6,9,12]),
            Bay(point:V2(12.50,5.50),angle:-0.40,station:16,leads:[6,9,12])
        ]
        let carSlots = [
            Bay(point:Self.kestrelLocal,angle:normal,station:13,leads:[9]),
            Bay(point:V2(13.15,2.90),angle:-0.40,station:13,leads:[6,9,12]),
            Bay(point:V2(7.95,5.50),angle:-0.65,station:10,leads:[6,9,12]),
            Bay(point:V2(11.20,9.40),angle:-0.65,station:16,leads:[6,9,12])
        ]
        func options(_ model: Vehicle,_ slots: [Bay]) -> [(BankParking,[OBB])] {
            let money = model == .van
            return slots.flatMap { slot -> [(BankParking,[OBB])] in
                let car = Parked(id:money ? PennyBank.van:PennyBank.car,
                    p:frame.point(slot.point),yaw:frame.yaw+slot.angle,model:model,color:money ? 0xcebf8f:0x338c91)
                guard solid.allSatisfy({ $0.penetration(car.box)<0 }) else {return []}
                let merge = road.sample(slot.station)
                let end = merge.p+right(merge.f)*road.style.lane
                return slot.leads.compactMap { lead in
                    let a = car.p+dir(car.yaw)*lead, b = end+merge.f*8
                    let openTurn=(0...16).allSatisfy { i -> Bool in
                        let u=Float(i)/16,v=1-u
                        let d=(a-car.p)*(3*v*v)+(b-a)*(6*u*v)+(end-b)*(3*u*u)
                        let dd=(b-2*a+car.p)*(6*v)+(end-2*b+a)*(6*u)
                        return length_squared(d)>1 && length(d)*length_squared(d)>4.65*abs(cross2(d,dd))
                    }
                    guard openTurn else {return nil}
                    // Authored nose-out curves reach the left lane facing
                    // Carland. Sample the padded body through the gate.
                    var exit = (0...110).map { i -> V2 in
                        let u=Float(i)/110,v=1-u
                        return car.p*(v*v*v)+a*(3*v*v*u)+b*(3*v*u*u)+end*(u*u*u)
                    }
                    for i in 1...8 {
                        let next = road.sample(slot.station-Float(i)*0.25)
                        exit.append(next.p+right(next.f)*road.style.lane)
                    }
                    let bay = BankParking(car:car,exit:exit)
                    let hulls = bay.corridor
                    guard hulls.allSatisfy({ hull in
                        solid.allSatisfy { $0.penetration(hull)<0 } &&
                        length_squared(c.countryCollision(hull.p,model.width*0.5+0.25))<0.000001
                    }) else {return nil}
                    return (bay,hulls)
                }
            }
        }
        let vans = options(.van,vanSlots), cars = options(.classic,carSlots)
        // Consider the original pair first, then keep either original bay
        // independently where the blocking car still leaves its route clear.
        for (van,vanExit) in vans {
            for (car,carExit) in cars where vanExit.allSatisfy({ $0.penetration(car.car.box)<0 }) &&
                                           carExit.allSatisfy({ $0.penetration(van.car.box)<0 }) {
                let fleet = nearby+[van.car,car.car]
                // The standard F interaction selects the closest centre
                // among cars in reach. Leave a door where it selects the
                // intended car even if the player parked beside it.
                guard [van,car].allSatisfy({ bay in
                    let door=bay.driverDoor
                    let reach=distance_squared(door,bay.car.p)
                    return fleet.allSatisfy {
                        $0.id==bay.car.id || $0.box.distanceTo(door)>=2.4 || distance_squared(door,$0.p)>reach
                    }
                }) else {continue}
                if bankDoorAccess(c,fleet.map(\.box),[van.driverDoor,car.driverDoor]) {
                    return (van,car)
                }
            }
        }
        return nil
    }

    private func bankDoorAccess(_ c:Catalog,_ occupied:[OBB],_ doors:[V2])->Bool {
        let spacing:Float=0.46, clearance:Float=0.63
        let half=36, side=half*2+1, start=half*side+half
        var open=[start], head=0, visited=Set([start]), reached=Set<Int>()
        func point(_ i:Int)->V2 {
            footEntry + frame.rightward*(Float(i%side-half)*spacing)
                      + frame.forward*(Float(i/side-half)*spacing)
        }
        func clear(_ p:V2,_ radius:Float)->Bool {
            c.clearForFoot(p,radius) && length_squared(c.countryCollision(p,radius))<0.000001 &&
            occupied.allSatisfy { $0.distanceTo(p)>radius }
        }
        guard clear(footEntry,clearance),doors.allSatisfy({clear($0,0.45)}) else {return false}
        while head<open.count {
            let i=open[head], p=point(i)
            head+=1
            for j in doors.indices where distance_squared(doors[j],p)<sq(0.33) {reached.insert(j)}
            if reached.count==doors.count {return true}
            for q in [i-1,i+1,i-side,i+side] where !visited.contains(q) {
                let x=q%side, z=q/side
                guard x>0,x<side-1,z>0,z<side-1 else {continue}
                let next=point(q),local=frame.local(v3(next))
                guard (4.0...17.7).contains(local.x),(-6.5...16.6).contains(local.z),
                      clear(next,clearance),abs(c.contactY(next)-c.contactY(p))<0.32 else {continue}
                visited.insert(q)
                open.append(q)
            }
        }
        return false
    }
}
