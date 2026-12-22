import Foundation
import simd

/// Every solid that moves on the job has the same dimensions and phase
/// in the dynamic mesh, walking test and the car's three swept probes.
extension TramWorks {
    static func pushes(_ b:BoxRun?,_ at:V2,_ radius:Float)->V2 {
        if !near(at,radius+0.5) {return .zero}
        var q=at
        if (b?.shutters ?? 0)<0.88 {
            q+=side.push(q,radius:radius)
            q+=roll.push(q,radius:radius)
        }
        for end in [true,false] {
            let gap=b?.front==end ? b!.entry:0
            if gap>=1 {continue}
            let closed=end ? south:north
            let centre=closed.p+V2((end ? -3.07:3.07)*gap,0)
            let leaf=OBB(centre,closed.half*2)
            q+=leaf.push(q,radius:radius)
        }
        return q-at
    }
}

extension Game {
    func ticketTalk(_ key:String,_ cut:Bool=false) {
        guard let part=BoxLines.scenes[key] else {return}
        if key=="again/quiet/pen" {
            prepareSlipway()
            state.story?.slipway?.quietReprise()
        }
        let script=part.filter{$0.0 != "print"}.map {AirLine($0.0,$0.1)}
        for index in stride(from:0,to:script.count,by:6) {
            let lines=Array(script[index..<min(script.count,index+6)])
            logCut("Box office   /   "+lines[0].name,lines,interrupt:index==0 && cut)
        }
        if state.boxOffice != nil && state.boxOffice?.seen.contains(key)==false {
            state.job?.boxOffice?.seen.insert(key)
        }
    }
    var boxQuiet:Bool {state.story?.queue.isEmpty != false}
    @discardableResult func boxOnce(_ key:String,_ cut:Bool=false)->Bool {
        guard cut || boxQuiet,let b=state.boxOffice,!b.seen.contains(key),BoxLines.scenes[key] != nil else {return false}
        ticketTalk(key,cut)
        return true
    }
    func beforeHall() {
        guard state.job==nil,state.ride==nil,state.blackbird?.order==nil,state.law.level==0,boxQuiet,
              !state.cycling,!state.aboard,state.trial==nil,!atLoft,
              distance_squared(Platers.centre,state.pos)<sq(462) else {return}
        var book=state.hallBook ?? HallDiary()
        if state.driving && !book.intro {
            book.intro=true
            ticketTalk(book.loud==nil ? "ring":book.reprise+"/ring")
        } else if !state.motoring && !book.met && distance_squared(Platers.meet,state.pos)<sq(19.4) {
            book.met=true;book.intro=true
            if book.loud==nil {ticketTalk("near")}
        } else {return}
        state.hallBook=book
    }
    func boxChange(_ stage:BoxStage) {
        state.job?.stage=stage.rawValue
        state.job?.boxOffice?.stage=stage
        state.job?.boxOffice?.age=0
        jobChoice=0;state.job?.plan=0;nav=NavPath()
    }
    func boxTarget(_ m:Site)->Site {
        guard m.id==Platers.seat,let car=state.redCab else {return m}
        return Site(id:m.id,type:.board,title:m.title,p:Platers.rearDoor(car.p,car.yaw),yaw:car.yaw,story:m.story)
    }
    func boxNear(_ m:Site,_ p:V2)->Bool {
        if m.story != Platers.job {return true}
        let delta=distance_squared(m.p,p)
        switch m.id {
        case Platers.start,Platers.window:return Platers.local(p).y>9.11 && delta<sq(2.547)
        case Platers.front:return p.y<TramWorks.south.p.y-0.216 && delta<sq(1.61)
        case Platers.arch:return p.y>TramWorks.north.p.y+0.216 && delta<sq(1.76)
        case Platers.seat:
            guard let cab=state.redCab else {return false}
            let f=dir(cab.yaw),r=right(f)
            return dot(p-cab.p,r) < -1.186 && delta<sq(1.19)
        case Platers.desk:return Platers.inside(p) && Platers.local(p).y>4.21 && delta<sq(1.156)
        default:return true
        }
    }
    func hallReady()->Bool {
        guard !state.motoring,state.law.level==0,boxNear(catalog.site(Platers.start),state.pos) else {
            mode = .street;say("Meet Senga outside Platers’ Hall, on foot");return false
        }
        if state.parked.contains(where:{$0.id != Platers.cabID && $0.id != Platers.truckID &&
            $0.box.penetration(TramWorks.yard) > -0.47}) {
            mode = .street;say("Move the parked vehicle clear of the tram works");return false
        }
        return true
    }
    func stageBox() {
        typealias P=Platers
        let prior=state.hallBook ?? HallDiary()
        state.job?.boxOffice=BoxRun(prior:prior)
        state.job?.carID=P.cabID
        state.parked.removeAll{$0.id==P.cabID || $0.id==P.truckID}
        state.parked.append(Parked(id:P.cabID,p:TramWorks.axle,yaw:pi,model:.taxi,color:0xb92128,rim:1))
        state.parked.append(Parked(id:P.truckID,p:TramWorks.van,yaw:pi/2,model:.van,color:0x285592))
        let loan=Parked(id:P.loanID,p:P.loan,yaw:pi,model:.hatch,color:0x288781)
        // The first time through, Senga lends Jo her car. On return
        // visits leave it wherever the player last put it.
        if !state.parked.contains(where:{$0.id==loan.id || $0.box.penetration(loan.box) > -0.54}) {
            state.parked.append(loan)
        }
        nav=NavPath()
    }
    func afterBoxOffer() {
        guard let b=state.boxOffice else {return}
        ticketTalk(b.reunion ? b.prior.reprise+"/out":"terms")
        say("Tram works   /   Ferry Road north",3.3)
    }
    func boxCarLocked(_ parked:Parked)->Bool {
        guard let b=state.boxOffice else {return false}
        if parked.id==Platers.truckID {say("Van on a cross slide   /   No keys");return true}
        if parked.id==Platers.cabID {
            guard b.stage == .inside,TramWorks.near(state.pos),distance_squared(state.pos,parked.p)<sq(3.74) else {
                say("Try the rail arch or the front buzzer");return true
            }
        } else if b.stage != .yard && b.stage != .inside {
            say("Leave the cab here for Mrs Rafferty");return true
        }
        return false
    }
    func inTape(_ car:Parked)->Bool {
        let f=dir(car.yaw),r=right(f)
        for a:Float in [-1,1] {for z:Float in [-1,1] {
            if Platers.tape.distanceTo(car.p+r*(a*0.989)+f*(z*2.342))>0.02 {return false}
        }}
        let at=Platers.rearDoor(car.p,car.yaw)
        guard catalog.clearForFoot(at,0.438),!state.parked.contains(where:{$0.id != car.id && $0.box.distanceTo(at)<0.553}) else {return false}
        return true
    }
    // Return true to claim the button. Getting out in a normal spot
    // uses the common transfer and door animation.
    func boxVehicle()->Bool {
        guard let b=state.boxOffice else {return false}
        if b.locked || b.returning {say("The cab is back on the door");return true}
        if state.driving && state.car?.id==Platers.cabID {
            if b.stage == .cab {say(b.task(false));return true}
            guard state.law.level==0 else {say("Lose the patrol first");return true}
            guard let car=state.car,inTape(car) else {say("Park inside the tape   /   Leave the left door clear");return true}
            if abs(state.speed)>1.92 {say("Stop in the bay");return true}
        }
        return false
    }
    func boxBoarded(_ cab:Parked) {
        guard let b=state.boxOffice,cab.id==Platers.cabID,b.stage == .inside else {return}
        boxChange(.cab)
        tramSound(512)
        ticketTalk("cab/in",true);ticketTalk("exit/two")
        say("Accelerate to shunt   /   E turns the table",5)
    }
    func boxParked(_ cab:Parked) {
        guard let b=state.boxOffice,cab.id==Platers.cabID,b.stage == .run else {return}
        boxChange(.passenger)
        if cab.hp>98 {state.job?.bonus+=200}
        state.job?.boxOffice?.startHP=cab.hp
        ticketTalk(cab.hp>98 ? "park/clean":cab.hp>43 ? "park/dents":"park/wreck",true)
        ticketTalk(b.reunion ? b.prior.reprise+"/door":"door")
        say("Open the left rear door on foot",4.2)
        emit("parked ticket cab   /   \(Int(cab.hp)) condition")
        refresh();store(true)
    }
    func retryCab()->Bool {
        guard let b=state.boxOffice,let last=state.job,b.wheelClock,b.front != nil,!b.returning,
              let opening=checkpoint else {return false}
        // Recover at the turntable, preserving the chosen entry and all
        // conversation up to that point. The original checkpoint still
        // restores the complete pre-mission world on abandonment.
        let retry=b.retries+1
        state.law=Law()
        state.cash=opening.cash
        state.job=ActiveJob(id:Platers.job,time:last.contract.seconds,carID:Platers.cabID)
        state.job?.reply=last.reply
        state.job?.boxOffice=BoxRun(prior:b.prior,stage:.cab,front:b.front,entry:1,retries:min(9999,retry))
        state.job?.stage=BoxStage.cab.rawValue
        state.parked.removeAll{$0.id==Platers.cabID || $0.id==Platers.truckID}
        state.parked.append(Parked(id:Platers.truckID,p:TramWorks.van,yaw:pi/2,model:.van,color:0x285592))
        enter(Parked(id:Platers.cabID,p:TramWorks.axle,yaw:pi,model:.taxi,color:0xb92128,rim:1))
        resetScene()
        ticketTalk(retry==1 ? "retry/one":retry==2 ? "retry/two":"retry/three",true)
        say("Fresh cab   /   Shunt or turn",3)
        refresh();store(true)
        return true
    }
}

extension Game {
    /// Signalling before the wheels move is free. It is the yard's
    /// collector circuit on the axle, not entering the cab, that starts it.
    func tripMeter() {
        guard state.boxOffice?.wheelClock==false else {return}
        state.job?.boxOffice?.wheelClock=true
        emit("plate moved   /   gig clock running")
    }
    func tableSwitch() {
        guard let b=state.boxOffice,b.stage == .cab,!b.shoved,!b.sliding else {return}
        if b.spinning {
            if abs(b.turn-pi/2)<0.361 {
                state.job?.boxOffice?.rotating=true
                sound?(.latch)
            } else {
                say("Missed the notch   /   Catch the gold sector",1.4)
                tramSound(4);boxOnce("table/again")
            }
            return
        }
        if b.turned {say("Drive straight through the alley");return}
        guard length(state.pos-TramWorks.axle)<0.448,abs(state.speed)<0.66 else {
            say("Back onto the circle and stop");return
        }
        tripMeter()
        state.job?.boxOffice?.spinning=true
        state.job?.boxOffice?.turn=0
        state.job?.plan=1;jobChoice=1
        tramSound(1);ticketTalk("table/on",true);sound?(.accept)
        say("Catch the gold notch as you face the alley",3.23)
    }
    func holdCab() {
        state.speed=0;state.slide=0;state.steer=0;state.velocity = .zero;throttle=0
        brakeLights=true;lean=0;pitch=0
    }
    /// Run before the normal tyres. The table has two detents. A missed
    /// button goes round again, and the catch eases into its final bearing.
    func tramControls(_ dt:Float,_ i:Control)->Bool {
        guard let b=state.boxOffice,b.stage == .cab else {return false}
        if b.spinning {
            holdCab()
            var z=b.turn
            if b.rotating {
                z=mix(z,pi/2,min(1,dt*12.8))
                if abs(z-pi/2)<0.002 {
                    z=pi/2
                    state.job?.boxOffice?.spinning=false
                    state.job?.boxOffice?.rotating=false
                    state.job?.boxOffice?.turned=true
                    state.job?.plan=0;jobChoice=0
                    say("Straight on   /   Slip road",2.8);sound?(.latch)
                    tramSound(2);emit("caught the east notch")
                }
            } else {
                let speed:Float=0.69+0.48*ease(0.21,0.81,abs(z-pi/2))
                z=(z+dt*speed).truncatingRemainder(dividingBy:tau)
            }
            state.pos=lerp(state.pos,TramWorks.axle,min(1,dt*7.82))
            state.yaw=angle(pi-z);state.job?.boxOffice?.turn=z
            return true
        }
        if b.sliding {
            holdCab()
            let fraction=min(1,b.travel+dt/1.938)
            state.job?.boxOffice?.travel=fraction
            let moved=TramWorks.open*ease(0,1,fraction)
            if let slot=state.parked.firstIndex(where:{$0.id==Platers.truckID}) {
                state.parked[slot].p=TramWorks.van+V2(moved,0)
            }
            if fraction>=1 {
                state.job?.boxOffice?.sliding=false
                state.job?.boxOffice?.shoved=true
                tramSound(16);ticketTalk("shunt/two")
                say("Front gate   /   Foot down",2.2)
                emit("cross carriage latched")
            }
            return true
        }
        if !b.turned && !b.shoved {
            let q=state.pos-TramWorks.axle
            // A rounded bumper touching the plate sends the cross slide
            // sideways. The taxi stays against the buffer until it clears.
            let hit=q.y-state.speed*dt <= -5.116 && q.y > -6.48 &&
                abs(q.x)<2.01 && state.direction.y < -0.892 &&
                (i.gas>0.091 || state.speed>0.512)
            if hit {
                tripMeter()
                let shove=max(0,state.speed-4.23)
                state.job?.boxOffice?.sliding=true
                state.job?.boxOffice?.travel=0
                state.pos.y=TramWorks.axle.y-5.125
                holdCab();camShake=0.279
                if shove>0.001 {impact(min(6,shove*0.64),"Cross slide",from:state.direction)}
                ticketTalk("shunt/one",true);tramSound(8)
                return true
            }
        }
        if abs(state.speed)>0.2 || distance_squared(state.pos,TramWorks.axle)>sq(0.065) {tripMeter()}
        return false
    }
    func useBox()->Bool {
        guard let b=state.boxOffice else {return false}
        switch b.stage {
        case .yard:
            guard !state.motoring,let m=closest,b.goals.contains(m.id),boxNear(m,state.pos) else {
                say(state.motoring ? "Step out at the gate":"Find the buzzer or the rail arch");return true
            }
            let front=m.id==Platers.front
            state.job?.boxOffice?.front=front
            boxChange(.inside)
            ticketTalk(b.reunion ? b.prior.reprise+(front ? "/front":"/back"):front ? "front/row":"back/bolt",true)
            tramSound(front ? 32|64:128)
            say(front ? "Get in while she’s on the line":"In under the old railway",3.2)
            emit(front ? "at the intercom":"back bolt lifted")
            refresh();store(true)
        case .inside:
            say("Take the driver’s seat   /   F")
        case .cab:tableSwitch()
        case .run:
            if state.law.level>0 {say("Lose the patrol before you go back")}
            else if let cab=state.car,inTape(cab) {say("Park and get out  /  F")}
            else {say("Park in the yellow tape next to the hall")}
        case .passenger:
            guard closest?.id==Platers.seat,!state.motoring,transfer==nil else {
                say("Stand at the left rear door");return true
            }
            boxChange(.pages)
            state.job?.boxOffice?.seatTurn=0
            state.velocity = .zero
            tramSound(256);ticketTalk(b.reunion ? b.prior.reprise+"/docket":"door/seat",true)
        case .pages:readTicket()
        case .hall,.desk:
            if closest?.id==Platers.desk || boxNear(catalog.site(Platers.desk),state.pos) {
                openGig()
            } else {say("Stand at the desk, facing the band")}
        case .window:
            if closest?.id==Platers.window {finishBox()}
            else {say("See Mrs Rafferty outside")}
        default:deskButton("e")
        }
        return true
    }
    func readTicket() {
        guard let b=state.boxOffice,b.stage == .pages,b.age>0.321 else {return}
        let next=b.page+1
        if next>(b.reunion ? 1:3) {
            boxChange(.hall);sound?(.door)
            if b.reunion {ticketTalk(b.prior.loud==false ? "again/quiet/pen":"again/door",true)}
            else {ticketTalk("book/called",true);ticketTalk("book/gordon")}
            say("Inside   /   Take the sound desk",3.73)
            refresh();store(true)
        } else {
            state.job?.boxOffice?.page=next
            state.job?.boxOffice?.age=0
            let back=b.front==false
            let key=next==1 ? (back ? "book/one/back":"book/one"):next==2 ? "book/two":back ? "book/last/back":"book/last"
            ticketTalk(b.reunion ? b.prior.reprise+"/door":key,true)
            tramSound(1024)
        }
    }
    func startTaxiChase(_ b:BoxRun) {
        boxChange(.run)
        let heat=(b.shoved ? 1:0)+(b.front==true ? 1:0)+1
        if b.turned {state.job?.bonus+=160}
        if b.front==false {state.job?.bonus+=90}
        wanted(heat,"Red cab   /   Tram Works")
        state.law.spawn=1.43
        if b.reunion {ticketTalk("again/police",true)}
        else {
            ticketTalk(b.front==true ? "police/call/front":"police/call",true)
            if b.shoved {ticketTalk("police/shunt")}
        }
        emit("cab out   /   \(heat) alerts")
        refresh();store(true)
    }
    func advanceBox(_ dt:Float) {
        guard let b=state.boxOffice else {return}
        state.job?.boxOffice?.age=min(86399,b.age+dt)
        let p=state.pos
        if b.stage == .pages {state.job?.boxOffice?.seatTurn=min(0.70,b.seatTurn+dt)}
        let home=distance_squared(Platers.parked,p)
        let yard=distance_squared(TramWorks.axle,p)
        if b.timed {
            let left=max(0,(state.job?.time ?? 0)-dt)
            state.job?.time=left
            if state.job?.time==0 {fail("Empty house   /   They went home one at a time.");return}
            if state.car?.id != Platers.cabID {fail("They took the cab back");return}
        }
        if b.front != nil && b.entry<1 {state.job?.boxOffice?.entry=min(1,b.entry+dt*0.765)}
        if b.gates && b.shutters<1 {state.job?.boxOffice?.shutters=min(1,b.shutters+dt*0.447)}
        switch b.stage {
        case .yard:
            if b.reunion {return}
            if yard<sq(68) {
                if !b.seen.contains("yard/two") {ticketTalk("yard/two",true)}
                else if distance_squared(p,TramWorks.buzzer)<sq(9) {boxOnce("front/buzz")}
                else if b.age>68 {boxOnce("yard/wait")}
            } else if boxQuiet {
                let choices=[state.job?.reply==0 ? "out/what":"out/who","out/coat","out/speed","out/tin","out/nel","out/rafferty"]
                if let key=choices.first(where:{!b.seen.contains($0)}) {ticketTalk(key)}
            }
        case .inside:
            if state.motoring {return}
            if yard<sq(8.5) {
                boxOnce(b.reunion ? "again/found":"cab/found")
            } else if TramWorks.near(p,-2),b.front==true {
                if !b.reunion && !boxOnce("front/in") && !boxOnce("front/list") {boxOnce("front/quiet")}
            } else if TramWorks.near(p,-2) {
                boxOnce(b.reunion ? b.prior.reprise+"/wall":"back/names")
            }
        case .cab:
            guard b.wheelClock else {return}
            let q=p-TramWorks.axle
            if q.x>46.95 && b.turned || q.y < -32.9 && b.shoved {startTaxiChase(b);return}
            if !TramWorks.near(p,2.7) {fail("Off the tracks   /   Take the cab through the gate");return}
            if b.turned && q.x>8 {boxOnce("table/off")}
            if b.age>12 {boxOnce(b.reunion ? "again/clock":"clock")}
        case .run:
            let hot=state.law.level>0
            if home<sq(18.26) && hot {
                if home<sq(6.8) && state.law.seen {fail("Full house   /   The patrol haven’t got tickets");return}
                boxOnce("home/tail",true)
            }
            if b.age>5.31 && !b.seen.contains("docket") {
                let key=b.reunion ? b.prior.reprise+"/docket":"docket"
                if boxOnce(key) {state.job?.boxOffice?.seen.insert("docket")}
            }
            if hot && b.canRing {
                if b.interval>0 {
                    let remaining=max(0,b.interval-dt)
                    state.job?.boxOffice?.interval=remaining
                    if remaining==0 {state.job?.boxOffice?.calls=0}
                }
                if boxOnce("queue/signal",true) {return}
                if b.age>57 {return}
            }
            if b.reunion || hot && b.confirmed {return}
            let remaining=state.job?.time ?? 0
            if remaining<12 {boxOnce("clock/last")}
            else if remaining<33 {boxOnce("clock/low")}
            else if home<sq(66) && !hot {
                if home<sq(14) {boxOnce("park/stop")} else {boxOnce("home/near")}
            }
            else if !hot && boxOnce("lost") {return}
            else if b.age>13 && boxOnce("stolen") {return}
            else if remaining<85 && boxOnce("clock/half") {return}
            else if b.age>22 && boxOnce("queue/six") {return}
            else if b.age>34 && boxOnce("queue/music") {return}
            else if b.age>53 {boxOnce("queue/two")}
        case .passenger,.pages:break
        case .hall:
            if Platers.inside(p) {
                boxChange(.desk)
                if !b.reunion {boxOnce("hall/coat")}
            }
        case .desk:
            if !Platers.inside(p) {boxChange(.hall)}
            else if b.age>13 {boxOnce("desk/wait")}
        case .window:break
        default:advanceGig(dt)
        }
    }
}
