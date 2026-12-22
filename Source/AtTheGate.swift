import Foundation
import simd

extension LotDeal {
    /// Find a person, or the phone, rather than picking an ending in a menu.
    func at(_ van:Parked)->V2 {
        let f=dir(van.yaw),r=right(f)
        switch self {
        case .away:return van.p-f*3.34+r*0.55
        case .saw:return van.p-f*3.88-r*0.91
        case .clock:return van.p-r*1.38+f*0.52
        }
    }
}

extension LotRun {
    var trafficMode:LotTraffic.Mode {
        switch stage {
        case .van,.count,.speaker:
            if sold>=290 || (sold>=180 && journey>=40) {return .pair}
            if sold>=60 && journey>=60 {return .rearOnly}
            return .waiting
        case .run:
            if deal == .clock && !bagBack {return .pair}
            return .release
        default:return .release
        }
    }
    var hidden:Bool {watchingCoach || ling != nil || mount || hammers || stage == .darkness || stage == .strapping && age<=3.52}
    var nearsideWindow:Float {
        if birds.usesWindow {return 1}
        if stage == .van {return bung ? ease(1.9,2.75,age):ease(296,312,distance)}
        return stage == .loaded ? ease(0.15,1.08,age):1
    }
    var ticking:Bool {stage == .run || stage == .bell || stage == .coach || stage == .entrance}
    var lowRoad:Bool {slow && deal == .saw && !refused}
    var shown:Bool {stage.rawValue>=LotStage.open.rawValue}
    var answer:Bool {stage == .count || (stage == .van && call>=2 && !bung)}
    var countdown:Float {22+Float(sold)*0.17}
    var tone:Int {min(96,max(22,sold==0 ? 22:sold))}
    var gates:Bool {stage == .choice || stage == .loaded}
    func nextTo(_ p:V2,_ van:Parked)->LotDeal? {
        var limit:Float=sq(1.46)
        var found:LotDeal?
        for option in LotDeal.allCases {
            let dist=distance_squared(p,option.at(van))
            if dist<limit {found=option;limit=dist}
        }
        return found
    }
    static let scatter=[V2(0.48,-4.63),V2(-0.65,-3.66),V2(0.97,-3.89)]
    static func spill(_ i:Int,_ car:Parked)->V2 {
        let f=dir(car.yaw),a=scatter[i]
        return car.p+right(f)*a.x+f*a.y
    }
    func pick(_ p:V2,_ car:Parked)->Int? {
        guard carrying==nil else {return nil}
        return (0..<3).filter{pulled & (1 << $0)==0 && distance_squared(p,Self.spill($0,car))<sq(1.28)}
            .min{distance_squared(p,Self.spill($0,car))<distance_squared(p,Self.spill($1,car))}
    }
    func tailPoint(_ van:Parked)->V2 {van.p-dir(van.yaw)*3.57}
}

extension Game {
    // Vehicle transitions still use the ordinary door clearance, animation,
    // steering and transmission. No position changes on a moving road.
    func saleWheel()->Bool {
        guard var b=state.sale,let car=state.parcel else {return false}
        if b.stage == .locate || (b.stage == .admitted && b.routeIn) {
            if distance_squared(state.pos,b.fork.p)<sq(2.65) {saleAction()}
            else {say("Find Gently in the cold store")}
            return true
        }
        if b.stage == .lift {say("Load bay two first   /   R to go back to the tubs");return true}
        if state.driving {
            if b.stage == .run || b.stage == .van || b.stage == .count || b.stage == .speaker || b.stage == .stop {
                if abs(state.speed)>2.58 {say("Pull up before opening the door",2);return true}
                if b.canStop || b.stage == .stop {
                    if !LotWay.rearClear(self) {say("Leave room for Dace to pull the rack out",2.3);return true}
                    if state.law.level>0 {say("Lose the patrol first");return true}
                } else if b.stage != .run {say("Dace needs you at the wheel",2);return true}
                return false
            }
        } else if b.stage == .keys || b.gates || b.stage == .run || b.stage == .bell || b.stage == .coach || b.stage == .camp || b.stage == .entrance {
            refresh()
            guard let index=nearbyCar,state.parked[index].id==SaleRoom.vanID,car.box.distanceTo(state.pos)<2.23 else {
                say("Use the green van");return true
            }
            if b.gates && b.deal==nil {missLot("open",&b);return true}
            return false
        }
        if b.stage == .open {say("Open the back first")}
        return true
    }
    func saleBoarded(_ car:Parked) {
        guard var b=state.sale,car.id==SaleRoom.vanID else {return}
        if b.stage == .keys {
            goLot(&b,.van)
            if b.sold==0 {wanted(1,"Theft from Penryn Fish Market");b.once("road/police")}
            b.queue("road/thumb","road/bits")
            say("Harbour Parade   /   Truro",3.44)
        } else if b.stage == .loaded || b.stage == .choice {
            goLot(&b,.run)
            b.time=b.deal == .away ? 184:b.deal == .clock ? 247:370
            b.journey=0;b.stopAt=nil
            b.met=false;b.nosed=false;b.tail=0
            b.focus=nil;b.walkedAway=0
            if b.deal == .clock {b.queue("clock/ride")}
            if b.deal == .saw {b.queue("saw/hear")}
            if b.deal == .away {b.queue("away/sign")}
            state.hours=7.15
            say(b.task,3.1)
        } else if b.stage != .run {goLot(&b,.run)}
        setLot(b)
    }
    func saleParked(_ car:Parked) {
        guard var b=state.sale,car.id==SaleRoom.vanID else {return}
        if b.canStop || b.stage == .stop {
            b.stopAt=car.p
            if b.stage == .van || b.stage == .count {
                b.earlyStop=true
                sayLot(b.bung ? "air/plan":"stop/early",&b,cut:true)
            }
            goLot(&b,.open)
            sound?(.latch)
            noticeClock=0
        } else if b.stage == .run {checkDestination(&b,car)}
        setLot(b)
    }
    func checkDestination(_ b:inout LotRun,_ car:Parked) {
        switch b.deal {
        case .away:
            guard let h=catalog.harbourStop,distance_squared(car.p,h.van.p)<sq(41) else {return}
            goLot(&b,.coach)
            if b.time>80 {b.once("away/early")}
        case .saw:
            guard let h=catalog.halfBoard,distance_squared(car.p,h.vanBay.p)<sq(33) else {return}
            goLot(&b,.camp)
        case .clock:
            guard distance_squared(car.p,FishQuay.market)<sq(67) else {return}
            goLot(&b,.entrance);sayLot("clock/door",&b,cut:true)
            b.queue("clock/number")
            if b.bagBack {b.once("clock/phone/given")} else {b.once("clock/phone")}
        case nil:break
        }
    }
    func cargoTest(_ b:inout LotRun,_ dt:Float,_ input:Control,_ metres:Float) {
        guard var van=state.car else {return}
        van.p=state.pos;van.yaw=state.yaw
        b.distance+=metres
        b.journey=min(3500,b.journey+dt)
        b.knock=max(0,b.knock-dt)
        let previous=b.lastHealth
        b.lastHealth=van.hp
        let violent=abs(state.slide)>7.7 || (abs(state.speed)>17 && abs(state.steer)>0.74)
        let jolted=damageClock>0.025 && van.hp<previous
        let road=world.nearest(state.pos,extended:true)
        let rough=road.edge>1.3 && abs(state.speed)>17
        let onTin=b.stage == .run && b.deal == .saw
        if (violent || rough || jolted) && b.knock==0 {
            let amount:Float=onTin ? 14.2:6.4
            b.haul=max(0,b.haul-amount)
            b.knock=1.45
            b.drips=min(18,b.drips+1)
            lotAside(onTin ? "saw/rough":"road/bump",&b)
            sound?(.boardHit)
        }
        if onTin && road.id>=0 && world.roads[road.id].code=="B3297" && road.dist<15 {b.slow=true}
        if b.haul<=0 {missLot("split",&b);return}
        var flock=LotGulls.Input(position:v3(van.p,catalog.standingY(van.p,state.storey)),yaw:van.yaw)
        flock.speed=state.speed;flock.brake=input.brake;flock.horn=input.horn;flock.slide=state.slide
        flock.pitch=pitch;flock.roll=lean
        flock.jolt=b.knock>1.4 ? 0.64:0
        flock.fish=max(0,b.drips-Int(b.drop))
        b.drop=Float(b.drips)
        flock.windowOpen=b.nearsideWindow>=0.86
        flock.mode=b.stage == .run ? .leave:.road
        let before=b.birds.count
        _=b.birds.step(dt,flock)
        if b.birds.count>before {
            let n=b.birds.count
            if n>1 {lotAside(n>6 ? "road/gull/tower":n>=4 ? "road/gull/four":"road/gull",&b)}
        }
        if b.birds.usesWindow {lotAside("road/gull/cab",&b)}
        if b.stage == .van && b.bung && b.distance>Float(b.drips+1)*90 && b.drips<7 {b.drips+=1}
    }

    /// The timer starts in earnest only once there's a voice on the line.
    /// Taking the bung out changes the acting, score and calls, and entirely
    /// removes the rush. A stop before the third call is a valid way through.
    func roadCalls(_ b:inout LotRun,_ dt:Float) {
        guard state.driving else {return}
        let free=saleClear && b.talk.isEmpty
        switch b.stage {
        case .van:
            if b.distance>85 && b.journey>37 && b.call==0 {
                b.call=1
                let first=b.bung ? "air/one":"call/one"
                b.queue(first)
                if b.bung {b.queue("air/one/after","air/drip","air/laugh")} else {b.queue("road/plan")}
            }
            if b.journey>64 && b.call==1 && free && b.talk.isEmpty {
                b.call=2
                if b.bung {b.queue("air/plan")} else {b.queue("call/two","call/two/on")}
            }
            if b.journey>83 && b.call==2 && free && b.talk.isEmpty {
                if b.bung {
                    goLot(&b,.stop)
                    say("Pull up somewhere level   /   Leave room behind you",4)
                } else {
                    b.call=3;b.air=b.countdown;b.n=b.tone
                    goLot(&b,.count)
                    sayLot("call/three",&b,cut:true)
                    rememberLot(b)
                }
            }
        case .count:
            b.air=max(0,b.air-dt)
            b.n=max(1,Int(ceil(b.air/b.countdown*Float(b.tone))))
            if b.air<=0 {missLot("count",&b)}
        case .speaker:
            if free && b.age>2.5 {
                goLot(&b,.stop)
                say("Pull up and let Dace out",3.2)
            }
        default:break
        }
    }

    func loadCompanion(_ b:inout LotRun,_ contact:LotDeal) {
        guard !state.driving else {return}
        goLot(&b,.loaded)
        b.deal=contact
        let line=contact == .saw && b.bung ? "gate/halves/air":"gate/"+contact.actor+"/yes"
        sayLot(line,&b,cut:true)
        b.focus=contact
        sound?(.vanDoor);say("Passenger   /   "+(contact == .saw ? "Half Board":contact == .clock ? "Dace":"Hedley"))
    }
    func lastCall(_ b:inout LotRun,_ names:[String]) {
        goLot(&b,.curtain)
        quietLot(&b)
        for key in names {b.queue(key)}
        nextLotLine(&b)
    }

    /// Returns false when an inner action already changed the live state.
    func gateAction(_ b:inout LotRun)->Bool {
        guard let van=state.parcel else {return true}
        let feet=state.pos
        switch b.stage {
        case .van,.count:
            if b.answer {
                goLot(&b,.speaker);b.n=clamp(b.n==0 ? b.tone:b.n,2,96)
                sayLot("call/speaker",&b,cut:true);b.queue("call/dead","bay/voicemail")
                sound?(.beep)
            } else if b.canStop {toggleVehicle();return false}
        case .speaker,.stop:toggleVehicle();return false
        case .open:
            if distance_squared(feet,b.tailPoint(van))>sq(1.87) {say("Walk to the back of the van");return true}
            goLot(&b,.breath)
            sayLot("stop/strap",&b,cut:true)
            b.ring=b.bung ? 0:4.86
            sound?(.vanDoor)
        case .quiet:
            if b.carrying != nil && distance_squared(feet,b.tailPoint(van))<sq(1.65) {
                b.fish+=1;b.carrying=nil;b.walkedAway=b.age
            } else if let index=b.pick(feet,van) {
                b.carrying=index;b.pulled |= 1<<index
            } else if b.bung && !b.offered && distance_squared(feet,b.tailPoint(van))<sq(1.86) {b.offered=true}
        case .choice,.loaded:
            if let who=b.nextTo(feet,van) {
                if b.focus != who {
                    b.focus=who
                    sayLot("gate/"+who.actor,&b,cut:true)
                    if who == .saw {b.queue("gate/halves/two")}
                } else if b.seen.contains("gate/"+who.actor) && (saleClear || b.walkedAway>=2.3) {
                    loadCompanion(&b,who)
                }
            } else if b.deal != nil {toggleVehicle();return false}
        case .run:
            if b.deal == .saw && b.reply>0 && abs(state.speed)<3 {
                changeCourse(&b)
            } else if b.deal == .clock && !b.bagBack && b.chase.actors.contains(where:{ distance_squared($0.p,feet)<sq(7.5) }) {
                b.bagBack=true;sayLot("clock/give",&b,cut:true);sound?(.pickup)
            } else {toggleVehicle();return false}
        case .bell,.coach:
            guard let h=catalog.harbourStop else {return true}
            if !b.met && distance_squared(feet,h.bellPress.p)<sq(1.79) {
                goLot(&b,.bell);b.met=true;b.slow=true
                // Take half a step back from the brass to let Martin
                // open the leaf. Movement remains live during the call.
                state.pos=xz(Basis(h.martin.world,h.martin.yaw).at(V3(0.881,0,0.94)))
                state.yaw=yawOf(h.martin.p-state.pos);state.velocity = .zero
                sayLot("away/house",&b,cut:true)
                b.queue("away/bell","away/step","away/ringed","away/duck","away/after")
                sound?(.beep)
            } else if distance_squared(feet,h.board.p)<sq(2.46) {
                if b.stage == .bell && (!saleClear || !b.talk.isEmpty) {say("Wait for Martin",1.6);return true}
                if b.time<=0 {missLot("coach",&b);return true}
                b.ready=false
                if let plan=boarding {
                    state.pos=xz(plan.jo.p);state.yaw=yawOf(xz(plan.jo.z));state.velocity = .zero
                    state.lift=0;state.airborne=0
                }
                lastCall(&b,["away/coach"])
            } else {say(b.task)}
        case .camp:
            guard let c=catalog.halfBoard else {return true}
            if distance_squared(feet,c.entryphoneUse.p)<sq(2.3) && b.loadIndex==0 {
                b.loadIndex=1;sayLot("saw/gate",&b,cut:true);b.queue("saw/safe")
                sound?(.beep)
            } else if b.loadIndex>0 && distance_squared(feet,c.keysafeUse.p)<sq(1.8) {
                lastCall(&b,b.refused ? ["saw/alone","saw/last"]:["saw/back","saw/lid","saw/start","saw/last"])
            } else {say(b.loadIndex==0 ? "Press for reception":"Key safe   /   Try 47 twice")}
        case .entrance:
            if distance_squared(feet,SaleRoom.buyer)<sq(1.7) {
                b.ready=false;beginBids(48,&b)
            } else {say("Take Dace to number nine")}
        case .name:
            if !saleClear || !b.talk.isEmpty {return true}
            lastCall(&b,["clock/hers",b.early>0 ? "clock/held":b.sold==0 ? "clock/change/stolen":b.credit<64 ? "clock/change/dear":"clock/change",
                         "clock/martin","clock/whip","clock/cake"])
        case .curtain:
            if b.deal == .away && b.ready && !b.turned {
                b.twice=true;b.turned=true;sayLot("twice/tell",&b,cut:true)
            }
        default:break
        }
        return true
    }
    func changeCourse(_ b:inout LotRun) {
        b.deal = .clock;b.reply=0;b.slow=true
        sayLot("saw/pull/yes",&b,cut:true);b.queue("clock/ride")
        jobChoice=0;state.job?.plan=0;nav=NavPath();say("Turn back for Penryn   /   Beat eight")
    }
    func lastRoad(_ b:inout LotRun,_ dt:Float) {
        if !state.driving,let van=state.parcel {checkDestination(&b,van);return}
        if b.journey>=7 && !b.nosed {
            b.nosed=true;b.queue("went","went/"+b.grade)
            if b.deal == .away {b.queue("away/hand","away/fork")}
            if b.deal == .saw {b.queue("saw/one","saw/one/thumb","saw/two","saw/two/thumb","saw/three","saw/long")}
        }
        if b.deal == .saw && b.slow && !b.refused && b.journey>55 {
            if b.reply<=0 && saleClear && b.talk.isEmpty && !b.seen.contains("saw/sorry") {
                b.queue("saw/sorry","saw/pull")
            }
            if b.line=="saw/pull" && b.reply==0 {b.reply=18}
            if b.reply>0 {
                if abs(state.speed)<0.7 && b.reply<16.5 {changeCourse(&b);return}
                b.reply=max(0,b.reply-dt)
                if b.reply<=0 {
                    b.refused=true;sayLot("saw/pull/no",&b,cut:true)
                }
            }
        }
        if b.deal == .clock && !b.bagBack && !b.chase.actors.isEmpty {lotAside("clock/bag",&b)}
    }
    func lotTime(_ b:inout LotRun,_ dt:Float) {
        guard b.ticking,b.deal != .saw else {return}
        b.time=max(0,b.time-dt)
        let end:Float=b.deal == .away ? 7+55/60:8
        state.hours=max(6.6,end-b.time/300)
        if b.time<=0 {
            if b.deal == .clock && b.stalls<3 {
                b.stalls+=1;b.time=15
                sayLot(["clock/stall","clock/stall/two","clock/stall/three"][b.stalls-1],&b,cut:true)
            } else {missLot(b.deal == .away ? "coach":"eight",&b)}
        }
    }
    func finishLot(_ b:LotRun) {
        guard var j=state.job,var book=b.record else {return}
        if b.deal == .clock && b.early==0 {state.hours=8.04}
        if b.deal != .away {
            state.parked.removeAll{$0.id==SaleRoom.vanID}
            if b.deal == .clock {
                state.parked.append(Parked(id:SaleRoom.vanID,p:FishQuay.bays[1],yaw:FishQuay.bayYaw,model:.van,color:0x244c3c))
            }
        }
        if b.early==0 && b.deal == .clock {book.marks=1}
        state.lotBook=book
        // The envelope is separate from commission. The player is credited
        // exactly once, after hearing the outcome.
        let kept=b.credit-(b.deal == .clock && b.early==0 ? 64:0)
        state.cash=max(0,state.cash+kept)
        j.bonus=book.cash-j.contract.payment
        j.sale=b;state.job=j
        complete(j)
    }

    func advanceGate(_ b:inout LotRun,_ dt:Float,_ input:Control,_ metres:Float) {
        if b.deal == .away {
            if b.approach==nil,b.stage == .run,let stop=catalog.harbourStop,
               distance_squared(state.pos,stop.coach.p)<sq(103) {b.approach=0}
            if let t=b.approach {b.approach=min(4.30,t+dt)}
            if b.stage == .curtain,b.boarding != nil {advanceCoach(&b,dt)}
        }
        if state.driving {cargoTest(&b,dt,input,metres)}
        if b.invalid != nil {return}
        lotTime(&b,dt)
        if b.invalid != nil {return}
        switch b.stage {
        case .van,.count,.speaker:roadCalls(&b,dt)
        case .stop:break
        case .open:break
        case .breath:
            // Door, rack, strap, lid. Four long seconds of stillness.
            if b.age>10.6 {
                goLot(&b,.truth)
                sayLot(b.bung ? "air/lid":"stop/lid",&b,cut:true)
                b.queue(b.bung ? "air/why":"stop/why","stop/bag","stop/twice")
                if !b.bung {b.queue("stop/borrowed")}
                b.queue("stop/door","stop/share","stop/right")
            }
        case .truth:
            if saleClear && b.talk.isEmpty {
                goLot(&b,.quiet)
                quietLot(&b);noticeClock=0;regionClock=0
                b.walkedAway=0
            }
        case .quiet:
            if b.age>=21.4 {
                goLot(&b,.choice)
                b.walkedAway=0;b.carrying=nil
                if b.chase.actors.isEmpty {b.chase=LotRivals()}
                rememberLot(b)
            }
        case .choice,.loaded:
            guard let van=state.parcel else {return}
            let current=b.nextTo(state.pos,van)
            if b.focus != current {
                b.focus=current;b.walkedAway=0
                if let who=current {
                    sayLot("gate/"+who.actor,&b,cut:true)
                    if who == .saw {b.queue("gate/halves/two")}
                }
            } else {b.walkedAway+=dt}
        case .run:lastRoad(&b,dt)
        case .bell:
            if saleClear && b.talk.isEmpty {goLot(&b,.coach)}
        case .curtain:
            if saleClear && b.talk.isEmpty {
                if b.deal == .away && !b.turned {
                    if b.boarding==nil && !b.ready {b.boarding=0;return}
                    if (b.boarding ?? 45)<LotRun.whitingTime {return}
                    if !b.ready {b.ready=true;b.reply=8.8}
                    b.reply=max(0,b.reply-dt)
                    if b.reply<=0 {b.turned=true;sayLot("twice/no",&b,cut:true)}
                } else {finishLot(b)}
            }
        default:break
        }
    }
}

extension LotRun {
    static let whitingTime:Float=17.31
    var watchingCoach:Bool {deal == .away && stage == .curtain}
    var coachPresent:Bool {
        deal == .away && (stage == .run || stage == .bell || stage == .coach ||
            stage == .curtain && (boarding ?? 0)<HedleyBoarding.departure+11)
    }
}

extension Game {
    func parade(_ b:LotRun)->ParadeCoach.Pose? {
        guard b.coachPresent,let stop=catalog.harbourStop,let plan=boarding else {return nil}
        if let t=b.approach,t<4.3,!b.watchingCoach {
            return ParadeCoach.moving(stop,catalog,ParadeCoach.arrival,elapsed:t)
        }
        if b.boarding==nil {return ParadeCoach.Pose(basis:plan.parked,distance:ParadeCoach.arrival.length)}
        return plan.coach(stop,catalog,elapsed:b.boarding)
    }

    var coachOnStreet:ParadeCoach.Pose? {
        guard let b=state.sale,b.coachPresent,let stop=catalog.harbourStop,
              distance_squared(state.pos,stop.coach.p)<sq(280) else {return nil}
        return parade(b)
    }

    func advanceCoach(_ b:inout LotRun,_ dt:Float) {
        guard let old=b.boarding else {return}
        let t=min(45,old+dt)
        b.boarding=t
        func crosses(_ point:Float)->Bool {old<point && t>=point}
        if crosses(HedleyBoarding.doorOpens) || crosses(HedleyBoarding.seatedAt) {sound?(.door)}
        if crosses(HedleyBoarding.latch) {sound?(.pickup)}
        if crosses(LotRun.whitingTime) {
            b.queue("away/last","twice/offer")
        }
    }
}
