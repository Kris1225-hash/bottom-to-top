import Foundation
import simd

extension Game {
    func canAnswerLot()->Bool {
        guard !state.motoring,state.law.level==0,distance_squared(state.pos,FishQuay.phoneStand)<sq(3.3) else {
            mode = .street;say("Answer on foot at the harbour office");return false
        }
        if state.parked.contains(where:{$0.id != SaleRoom.vanID && $0.box.penetration(Gently.vanBody) > -0.92}) {
            mode = .street;say("Bay two’s blocked. Move the car first.");return false
        }
        return true
    }
    func marketCall() {
        let morning=UInt32((state.clock.truncatingRemainder(dividingBy:1_000_000)*1000).rounded())
        let seed=morning &* 747796405 &+ UInt32(truncatingIfNeeded:state.deliveries) &* 2891336453 &+ 47
        var b=LotRun(seed:seed)
        b.time=contracts[SaleRoom.job].seconds
        if state.lotBook==nil {b.queue("terms","terms/two","terms/coach","terms/bung","terms/name")}
        else {b.queue("again/terms","terms/coach","terms/bung")}
        state.parked.removeAll{$0.id==SaleRoom.vanID}
        state.parked.append(Parked(id:SaleRoom.vanID,p:FishQuay.bays[1],yaw:FishQuay.bayYaw,model:.van,color:0x244c3c))
        state.job?.carID=SaleRoom.vanID
        state.hours=5.75
        state.job?.sale=b
        nav=NavPath();heldBell=false
    }
    func goLot(_ b:inout LotRun,_ to:LotStage) {
        if b.stage != to {emit("PQ 64 • \(b.stage) → \(to)")}
        b.stage=to;b.age=0
        state.job?.stage=to.rawValue
        jobChoice=0;state.job?.plan=0
        nav=NavPath();showIntro=0
    }
    func rememberLot() {
        guard let b=state.sale else {return}
        let safe=LotRecovery(state,b)
        state.job?.hammer=safe
    }
    func rememberLot(_ b:LotRun) {
        // Capture only the small active scene. No archived game within a game.
        let snap=LotRecovery(state,b)
        state.job?.hammer=snap
    }
    func setLot(_ b:LotRun) {
        state.job?.time=b.time
        state.job?.quality=b.haul
        state.job?.stage=b.stage.rawValue
        state.job?.sale=b
    }
    @discardableResult func repeatLot()->Bool {
        guard let j=state.job,let saved=j.hammer,let attempt=j.sale,saved.valid else {return false}
        var b=saved.lot
        if !b.chase.valid(in:world) {b.chase=LotRivals()}
        let last=attempt.invalid ?? (mode == .busted ? "arrest":mode == .wrecked ? "van":"")
        b.restart=min(50000,attempt.restart+1)
        state.story=saved.story;state.hours=saved.hour;state.cash=saved.cash;state.law=saved.law
        state.parked.removeAll{$0.id==SaleRoom.vanID}
        state.car=nil;state.storey=nil;state.gearbox=nil
        state.pos=saved.pos;state.yaw=saved.yaw
        if var car=saved.van {
            if saved.driving {
                car.p=saved.pos;car.yaw=saved.yaw
                state.car=car
            } else {state.parked.append(car)}
        }
        state.speed=0;state.steer=0;state.slide=0;state.velocity = .zero;state.lift=0;state.airborne=0
        setLot(b)
        state.job?.plan=0
        resetScene()
        switch last {
        case "treve":sayLot("retry/sale",&b,cut:true)
        case "dock":sayLot("retry/bay",&b,cut:true)
        case "count":sayLot("retry/count",&b,cut:true)
        case "open","coach","eight":sayLot("retry/"+last,&b,cut:true)
        case "van","split","arrest":sayLot("retry/road",&b,cut:true)
        default:break
        }
        setLot(b);refresh()
        say("Lot 47   /   "+b.task,2.75);emit("PQ 64 • retry \(last) from \(b.stage)")
        return true
    }
    func missLot(_ key:String,_ b:inout LotRun) {
        guard b.invalid==nil else {return}
        b.invalid=key
        sayLot("fail/"+key,&b,cut:true)
        setLot(b)
        let reason=LotSpeech.ink("ui/fail/"+key)
        fail(reason.isEmpty ? "Try that last part again":reason)
    }

    func saleAction() {
        guard var b=state.sale else {return}
        let here=state.pos
        func near(_ mark:V2,_ r:Float=1.85)->Bool {distance_squared(here,mark)<sq(r)}
        switch b.stage {
        case .phone:
            guard near(FishQuay.phoneStand,3.15) else {say("The money’s behind the payphone");return}
            goLot(&b,.yard);sound?(.pickup);say("£300 in the envelope   /   Choose a way in",3.65)
        case .yard:
            if near(SaleRoom.bath,3.14) || near(SaleRoom.threshold,1.7) {
                state.pos=SaleRoom.bath;state.yaw=pi;state.velocity = .zero
                b.ling=Ling(seed:b.seed &+ UInt32(b.lost),assisted:b.lost>0)
                goLot(&b,.holding);sayLot(b.lost==0 ? "door":"retry/door",&b,cut:true)
                sound?(.pickup);noticeClock=0
            } else if near(SaleRoom.nance,3.25) || near(SaleRoom.rear,2.18) || SaleRoom.byStock(here) {
                goLot(&b,.admitted);b.routeIn=true
                sayLot("quay/heard",&b,cut:true);b.queue("cold/tickets")
                say("The back way   /   Bid at nine or lift it yourself",4)
                rememberLot(b)
            } else if near(SaleRoom.cake,2.28) {
                sayLot("quay/cake/touch",&b,cut:true)
            }
            else if near(SaleRoom.buyer,2) {say("You need a number. Find Nance or slip in by the water.")}
            else {say(b.task)}
        case .admitted:
            if near(SaleRoom.buyer,1.65) {
                beginBids(44,&b)
            } else if b.routeIn && near(b.fork.p,2.65) {
                b.sold=0;goLot(&b,.locate)
                sayLot("sale/gone",&b,cut:true);b.queue("bay/stolen","bay/gently")
                rememberLot(b)
                climbAboard(&b)
            } else if b.routeIn && SaleRoom.byStock(here) {
                lotPhone(&b)
            } else {say(b.task)}
        case .bidding,.lastSale:
            if b.dial.buy() {sound?(.latch)} else if b.dial.stage == .quiet {say("Wait for the hand to move",1)}
        case .locate:
            if near(b.fork.p,2.65) {climbAboard(&b)}
            else {lotPhone(&b)}
        case .lift:lotPhone(&b)
        case .chance:
            if near(SaleRoom.tail,1.46) && !b.bung {
                b.bung=true;flourishLot(&b,"air/pull");sound?(.uncouple)
            } else {say("Dace is coming round to the cab",1.2)}
        case .keys:toggleVehicle();return
        case .holding,.bait,.strapping,.darkness:break
        default:
            if !gateAction(&b) {return}
        }
        if state.job != nil {setLot(b)}
        refresh()
    }
    private func flourishLot(_ b:inout LotRun,_ line:String) {
        sayLot(line,&b,cut:true);b.once("bay/ride")
    }

    func ringLot() {
        guard var b=state.sale,b.canCall else {return}
        lotPhone(&b);setLot(b)
    }
    func lotPhone(_ b:inout LotRun) {
        guard b.ring<0.18 else {return}
        b.rang=true;b.ring=7.3
        let key=b.stage == .bidding ? "sale/ringing":b.stage == .admitted ? "cold/ring":"bay/ringing"
        if !b.seen.contains(key) {
            sayLot(key,&b,cut:true)
            if key=="bay/ringing" {b.queue("bay/voicemail")}
        }
        sound?(.blip)
    }
    func beginBids(_ number:Int,_ b:inout LotRun,pounds:Bool=false) {
        let last=number==48
        let bid=b.seed &+ UInt32(b.restart) &* 29
        b.dial=DownClock(number,seed:bid,pounds:pounds)
        let key=last ? (pounds ? "clock/owe":"clock/start"):"sale/"+String(number)
        goLot(&b,last ? .lastSale:.bidding)
        state.velocity = .zero;state.lift=0;state.airborne=0
        state.pos=last ? SaleRoom.buyer:SaleRoom.nine
        state.yaw = -pi/2;noticeClock=0
        sayLot(key,&b,cut:true)
        if number==44 {b.queue("sale/how")}
        if number==45 {b.queue("sale/treve")}
        if last && !pounds {b.queue("clock/hands")}
        if number==46 || (last && !pounds) {rememberLot(b)}
    }
    func saleHand(_ b:inout LotRun,_ dt:Float) {
        let stage=b.dial.stage
        if b.dial.advance(dt) {sound?(.guardBell)}
        let d=b.dial
        if d.card && d.quote<=47 && d.result==nil {lotAside("clock/cold",&b)}
        if d.number==47 && d.result==nil {
            if stage == .quiet && d.stage == .falling {sound?(.latch)}
            if (195...200).contains(d.quote) {lotAside("sale/two",&b)}
            if (95...100).contains(d.quote) {lotAside("sale/one",&b)}
            if d.lot.bare(d.now) {lotAside("sale/low",&b)}
        }
        guard d.settled,let result=d.result else {return}
        if d.number<47 {
            if !b.ready,case let .paid(price)=result {
                b.ready=true;b.wrong+=1;b.spent+=price
                sayLot(b.wrong==1 ? "sale/wrong":"sale/wrong/two",&b,cut:true)
                say("Bought Lot \(d.number)   /   £\(price)",2.8)
            }
            guard !b.ready || (saleClear && b.talk.isEmpty) else {return}
            b.ready=false
            beginBids(d.number+1,&b)
        } else if d.number==47 {
            switch result {
            case .paid(let price):
                b.sold=price
                state.pos=SaleRoom.buyer;state.yaw=pi/2
                goLot(&b,.locate)
                sayLot("sold/"+b.grade,&b,cut:true)
                b.queue("sold/next","bay","bay/gently")
                if !b.rang {b.queue("bay/which")}
                say("Lot 47    /    £\(price)    /    Bay two",4.15)
                rememberLot(b)
            default:
                missLot("treve",&b)
            }
        } else if result == .passed {
            if !b.ready {
                b.ready=true;sayLot("clock/nothing",&b,cut:true)
                return
            }
            guard saleClear else {return}
            b.ready=false;beginBids(48,&b,pounds:true)
        } else if case let .paid(price)=result {
            if d.card && price>64 {missLot("dear",&b);return}
            if d.card {b.early=price}
            goLot(&b,.name)
            if b.early>0 {
                sayLot("clock/early",&b,cut:true);b.queue("clock/early/two")
            } else {sayLot("clock/sold",&b,cut:true)}
        }
    }

    private func climbAboard(_ b:inout LotRun) {
        goLot(&b,.lift)
        b.lifting=0;b.ready=false
        state.pos=b.fork.p;state.yaw=b.fork.yaw;state.velocity = .zero;state.lift=0
        sound?(.latch);noticeClock=0
    }
    func holdLing(_ b:inout LotRun,_ dt:Float,_ steer:Float) {
        guard var hold=b.ling else {return}
        let event=hold.step(dt,steer:steer)
        b.ling=hold
        if event == .landing {sound?(.boardHit)}
        if event == .snatched || event == .slipped {sound?(.wrong)}
        if event == .miss {sound?(.blip)}
        guard event == .held || event == .lost else {return}
        state.pos=V2(428.96,1000.84);state.yaw=pi
        let grant=state.inOilskins && b.lost==0
        b.ling=nil
        if event == .held || grant {
            b.assisted=event == .lost;goLot(&b,.admitted)
            sayLot(b.assisted ? "door/jacket":"door/held",&b,cut:true)
            sound?(.accept);rememberLot(b)
        } else {
            b.lost=min(10000,b.lost+1);goLot(&b,.yard)
            sayLot("door/lost",&b,cut:true)
            state.pos=V2(428.9,1003.88)
            say("Queue again   /   Nance will give you a hand",3.6)
        }
    }
    func stepTruck(_ b:inout LotRun,_ dt:Float,_ input:Control) {
        if b.age<0.66 {return}
        let effort=input.run || b.fork.battery<=0.001 ? input.gas:0
        b.lifting=input.forks
        let wheel=Gently.Input(throttle:input.gas,steering:input.steer,lift:input.forks,brake:input.brake,push:effort)
        let out=b.fork.step(dt,wheel,in:Gently.Scene(southOpen:true,autoRecover:false))
        state.pos=b.fork.p;state.yaw=b.fork.yaw
        for e in out.events {
            switch e {
            case .picked(let n):
                sound?(.couple)
                if n==b.fork.correct {lotAside("bay/good",&b)} else {lotAside("bay/wrong",&b)}
            case .loading:sound?(.latch)
            case .loaded:sound?(.vanDoor)
            case .batteryEmpty:lotAside("bay/flat",&b)
            case .wrong:sayLot("bay/wrong",&b,cut:true);sound?(.wrong)
            case .hit(_,let speed):
                if speed>0.66 {sound?(.boardHit)}
                if speed>0.62 && b.fork.carried==b.fork.correct {
                    b.haul=max(0,b.haul-speed*2.3)
                    lotAside("bay/ow",&b)
                }
            case .dockFall:break
            default:break
            }
        }
        if b.fork.phase == .falling && b.fork.truckY < -1.75 {missLot("dock",&b);return}
        if b.haul<=0 {missLot("split",&b);return}
        if b.fork.parcelLoaded {
            goLot(&b,.strapping)
            state.pos=V2(456.08,999.73);state.yaw=pi
            sayLot("bay/strap",&b,cut:true)
        }
    }
    func advanceSale(_ dt:Float,_ input:Control,_ moved:Float,from before:LotTraffic.Pose?) {
        guard var b=state.sale,b.invalid==nil else {return}
        if state.driving || !b.chase.actors.isEmpty {
            let cars=lotTraffic(&b.chase,dt,b.trafficMode,parcelID:SaleRoom.vanID,from:before)
            guard mode == .street,state.job?.id==SaleRoom.job else {return}
            if let hit=cars.contact {
                b.haul=max(0,b.haul-hit.cargoShock*12)
                b.drips=min(18,b.drips+1);b.knock=1.55
            }
            for event in cars.events {
                switch event {
                case .arrived(.pursuer):b.once(b.stage == .run ? "clock/bag":"road/half")
                case .arrived(.cutoff):b.once("road/half/two")
                case .released:lotAside("road/half/lost",&b)
                default:break
                }
            }
        }
        b.age+=dt;b.clock+=dt
        b.ring=max(0,b.ring-dt)
        if b.clock<1.8 && b.clock-dt<1.34 && b.clock>=1.34 {sound?(.beep)}
        if b.stage.rawValue<=LotStage.keys.rawValue && state.hours>6.41 {state.hours=6.41}
        switch b.stage {
        case .holding:holdLing(&b,dt,input.steer)
        case .bidding,.lastSale:saleHand(&b,dt)
        case .lift:stepTruck(&b,dt,input)
        case .strapping:
            // Reverse off the runners on the same collision solver. Only
            // lower the empty blades once they are clear of the sill.
            if b.age<4.3 {
                let back=b.fork.p.x>452.23 && b.age<3.15
                let down=b.fork.p.x<454.38 && b.fork.lift>0.04
                let controls=Gently.Input(throttle:back ? -0.78:0,steering:0,lift:down ? -0.83:0,brake:!back,push:back ? -0.98:0)
                _=b.fork.step(dt,controls,in:Gently.Scene(southOpen:true,autoRecover:false))
            }
            if b.age>=6.1 && saleClear {goLot(&b,.darkness)}
        case .darkness:
            if b.age>=3.86 && b.age-dt<3.86 {
                sayLot("bay/dark",&b,cut:true);sound?(.uncouple)
            }
            if b.age>=6.28 {
                goLot(&b,.chance)
                state.pos=V2(456.25,999.38);state.yaw=pi
                quietLot(&b)
                rememberLot(b)
            }
        case .chance:
            if b.age>=6.18 {
                goLot(&b,.keys);b.once("bay/ride")
            }
        case .yard:
            if distance_squared(state.pos,SaleRoom.cakeStand)<sq(2.24) {lotAside("quay/cake",&b)}
            if distance_squared(state.pos,SaleRoom.tail)<sq(4.32) {lotAside("quay/paper",&b)}
        case .phone,.admitted,.bait,.locate,.keys:break
        default:advanceGate(&b,dt,input,moved)
        }
        guard state.job != nil,mode == .street else {return}
        nextLotLine(&b)
        setLot(b)
    }
}

extension SaleRoom {
    static func byStock(_ p:V2)->Bool {
        (432.1...452.6).contains(p.x) && (983.1...998.7).contains(p.y)
    }
}

extension SaleRoom {
    static func inBay(_ p:V2)->Bool {p.x>430.8 && p.x<465 && p.y>966 && p.y<1007}
    static func stockPush(_ s:Run,_ p:V2,_ radius:Float)->V2 {
        let lift=s.sale?.fork ?? openingStock
        var off=V2.zero
        if s.lift<2.04 && lift.truckY > -1.5 {
            off+=lift.body.push(p+off,radius:radius)
            if s.lift<lift.lift+0.11 {off+=lift.forks.push(p+off,radius:radius)}
        }
        for tub in lift.tubs where tub.support != .parcel && s.lift<tub.elevation+0.85 {
            if distance_squared(p,tub.p)<sq(2.1) {off+=tub.box.push(p+off,radius:radius)}
        }
        if s.sale==nil && s.lotBook==nil {
            off+=Gently.vanBody.push(p+off,radius:radius)
        }
        return off
    }
}
