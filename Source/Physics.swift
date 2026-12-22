import Foundation
import simd

extension Vehicle {
    func steeringLimit(_ speed:Float,_ steer:Float=1)->Float {
        let rack:Float=self == .cairn ? 1.03-0.13*ease(13,57,abs(speed)):1
        return steer*turn*rack*(1.74/(1+0.00079*speed*speed)+0.11)
    }
}

extension Game {
    func step(_ d:Float,_ input:Control) {
        // Interpolation is a view of the previous tick. Replay drivers can
        // hand control straight from Session.update to this fixed step.
        displayed=nil
        if mode == .sailing {advancePassage(d);return}
        if mode == .relay {tickRelay(d);return}
        if mode == .desk {tickDesk(d);return}
        if mode == .field {tickRecorder(d);return}
        if mode == .crane {tickCrane(d,V2(input.steer,input.gas));return}
        guard mode == .street,state.tow?.page==nil else {return}
        let dt=clamp(d,0.001,1/30)
        if reader != nil {readPaper(dt);return}
        demoWorld(dt)
        advanceCairnSheetMotion(dt)
        if littleLight != nil {holdCoast(input,dt)}
        state.clock+=dt
        if state.lampFalls != nil {repairStreetLamps()}
        if let age=state.railAge {
            state.railAge=age+dt>=BranchTrain.finish ? nil:age+dt
            if state.railAge==nil {state.railViaWicker=nil}
        }
        if flightView {trackFlight(input)}
        if mounting != nil {stepMount(dt)}
        stepDisplacedDrivers(dt)
        let handingOver=displacementBlocksEntry
        if !handingOver,var pose=transfer {
            let motion=pose.entering ? abs(state.speed):length(state.velocity)
            let before=pose.age
            let stride=pose.walking ? ease(0.14,2.97,motion)*3.95:0
            pose.age+=dt*(1+stride+ease(0.19,3.6,motion)*1.8)
            if before<pose.opening && pose.age>=pose.opening {sound?(.latch)}
            if before<pose.shutting && pose.age>=pose.shutting {
                sound?(DoorShape(pose.car.model).tall ? .vanDoor:.door)
            }
            transfer=pose.age>=pose.duration || state.driving != pose.entering ? nil:pose
        }
        // A short night keeps a continuous run from spending most of Scotland in darkness.
        let dayFactor=ease(5.7,7.1,state.hours)*(1-ease(17.9,19.6,state.hours))
        let hourLength:Float=state.sale != nil ? 354:state.boxOffice != nil ? 360:mix(37,205,dayFactor)
        state.hours=(state.hours+dt/hourLength).truncatingRemainder(dividingBy:24)
        weather.advance(&state,dt)
        if let t=overrideHour {state.hours=t}
        showIntro-=dt;noticeClock-=dt;regionClock-=dt;saveClock+=dt
        flash=max(0,flash-dt*2.8);damageClock-=dt;camShake=max(0,camShake-dt*2.4);hornClock-=dt
        if state.visitor != nil {stepVisitor(dt)}
        let lotBefore=state.sale==nil ? nil:lotTrafficPose
        let pausedOpening=state.morning != nil && controlMorning(dt,input)
        let before=state.pos,beforeSpeed=state.speed,beforeFloor=state.storey,beforeYaw=state.yaw
        if pausedOpening || state.sale?.locked==true || state.demoPage != nil || atLoft || state.atGig || state.atBank || state.atDeck || state.atScope || state.atOche || state.projecting || state.shift?.insert != nil || state.tow?.step == .lower {state.velocity = .zero}
        else if state.aboard {pilot(dt,input)}
        else if littleLight != nil || handingOver || state.ride?.stopping==true || state.busLocked || state.driving && state.shift?.finished==true {
            state.speed=0;state.velocity = .zero;state.slide=0;brakeLights=true
            pitch*=max(0,1-dt*7);lean*=max(0,1-dt*7)
        } else if state.trial?.waiting == true {
            state.speed=0;state.slide=0;brakeLights=true
        } else if state.cycling {ride(dt,input)}
        else if state.driving {if state.boxOffice==nil || !tramControls(dt,input) {drive(dt,input)}}
        else {walk(dt,input)}
        if state.morning != nil {fromMorning(before,yaw:beforeYaw)}
        if !state.driving || brakeLights {throttle=0}
        let moved=distance(before,state.pos)
        if moved>0 && moved<6 && (state.driving || state.cycling) {state.paperMile(before)}
        if state.driving && moved<6 {state.miles+=Double(moved)*0.000621371}
        if !state.motoring && moved<1 {state.foot+=moved}
        if state.pos.x > -3500 {state.maxZ=max(state.maxZ,state.pos.y)}
        if state.driving {state.record=max(state.record,abs(state.speed))}
        let plipper=state.demo != nil && !state.motoring
        if input.horn && !heldBell && plipper {demoPlip()}
        if input.horn && !heldBell && state.sale != nil {ringLot()}
        if !state.projecting && state.sale?.canCall != true && !plipper && input.horn && hornClock<0 && (!(deliveringFilm || atSmallLight) || !heldBell) {
            hornClock=deliveringFilm ? 0.29:0.55;sound?(state.cycling ? .cycleBell:.beep)
            if deliveringFilm {ringArchive()}
            if !heldBell {
                cornerHorn()
                if state.boxOffice != nil {ringBox()}
            }
        }
        heldBell=input.horn
        if !state.aboard && floorHazard(state.pos) {
            state.pos=before;state.storey=beforeFloor
            if state.driving {
                let speed=length(V2(state.speed,state.slide))
                state.slide=0
                if speed>5.2 {
                    state.speed *= -0.18
                    // Keep the usual four-point strand impact up to
                    // about 38 mph. A motorway-speed hit costs extra.
                    impact(min(18,4+sq(max(0,speed-17))*0.006),"Waterline")
                } else {state.speed=0}
            }
            else {state.velocity = .zero}
            if noticeClock<0 {say(Headland.reach(before)>0.25 ? "Cliff edge • turn back":"Too deep • turn back")}
        }
        if mode != .street {return}
        if !state.aboard || world.edgeDistance(state.pos)<160 {updateTraffic(dt)}
        if !state.aboard {updateLaw(dt,footTravel:distance(state.pos,before))}
        if state.driving {
            var box=state.gearbox ?? Automatic()
            box.step(dt,state,throttle,brakeLights)
            state.gearbox=box
        }
        updateWildlife(dt)
        gulls.step(self,dt)
        if atLoft || Canting.near(state.pos,192) {quayLife(dt,input)} else {loft.lastHour=nil}
        if state.projecting || deliveringFilm {tickCinema(dt,input)}
        if mode != .street {return}
        if state.atDeck {advanceDeck(dt)}
        if state.atOche {advanceDarts(dt,input)}
        if state.penny != nil {advanceBankRoom(dt,input)}
        if state.sounds != nil {stepSounding(dt,input)}
        if state.sale != nil {advanceSale(dt,input,moved,from:lotBefore)}
        else if state.trial != nil {updateGrid(dt,before)}
        else {updateJob(dt)}
        if mode != .street {return}
        if state.car != nil {
            let p=state.pos,yaw=state.yaw,floor=state.storey
            state.car?.p=p;state.car?.yaw=yaw;state.car?.storey=floor
        }
        for k in dust.indices {
            dust[k].life-=dt;dust[k].p+=dust[k].v*dt
            dust[k].v.y-=dt*1.5
        }
        dust.removeAll{$0.life<0}
        if state.goal=="@pin",let p=state.pin,distance_squared(p,state.pos)<81 {
            state.pin=nil;state.goal=nil;say("Pin reached  /  "+world.area(p));sound?(.scan)
        }
        updateBlackbird()
        liftStep(dt,moved)
        if state.morning != nil {morningWorld(dt)}
        if state.february != nil {wickStep(dt)}
        tickAir(dt,input)
        if state.station==PoliceBand.dial || band.exchange != nil {band.advance(dt,self)}
        advanceCorners(before,beforeSpeed)
        if biscuitVisit != nil || state.biscuits != nil {stepBiscuits(dt)}
        refresh()
        if let lap=state.trial {guideLap(lap,dt)}
        else if deliveringFilm && routeEnabled {guideRedway(dt)}
        else if routeEnabled,let j=state.job,j.shift != nil,j.stage>=2 {guidePlatform()}
        else if let target=goal,routeEnabled,!needsTow,state.sounds==nil {
            if state.sale==nil || !lotGuidance(target.id,dt) {
                let stop=state.job?.stage==1 ? nextStand:nil
                nav.update(world,state.pos,target.interaction,target.id,dt,stand:stop,heading:stop==nil ? nil:state.direction)
            }
        }
        let area=state.aboard ? SailingGround.zone(state.pos):world.area(state.pos)
        if area != lastArea {lastArea=area;regionClock=3.7}
        if state.pos.x > -3500 && state.pos.y>36290 && !state.arrival {
            state.arrival=true;emit("reached north coast")
            say("Dunnet Head  /  sign the book on foot",6)
        }
        if saveClock>100 && state.law.level==0 && state.integrity>25 {store(true);saveClock=0}
    }
    func updateWildlife(_ dt:Float) {
        let p=state.pos
        if p.x<0 || p.y<26200 || p.y>34750 {return}
        let noise:Float
        if state.driving {
            let siren=state.law.level>0 && state.law.seen
            noise=hornClock>0 ? 84:siren ? 71:state.mph>52 ? 53:11.2
        } else {noise=length_squared(state.velocity)>26 ? 16.2:7.6}
        for i in herds.indices where abs(p.y-herds[i].origin.y)<300 {
            if distance_squared(p,herds[i].origin)>sq(220) {herds[i].settle();continue}
            if herds[i].advance(dt,p,noise,max(47,noise+12)) {emit("Herd scattered • \(i+1)")}
        }
    }
    func floorHazard(_ p:V2)->Bool {
        if p.y < -120 || p.y>36450 {return true}
        if p.x < -3500 {return world.district(p)==nil || (inlet(p)<20 && world.floorY(p)<0.78)}
        let x=world.centerX(p.y)
        if abs(p.x-x)>1530 {return true}
        let shore=inlet(p)
        if shore<31 && Headland.lip(p,shore) && world.edgeDistance(p)>6 {return true}
        if shore<20 && world.floorY(p)<0.78 {return true}
        if HillLoch.contains(p) && catalog.groundMesh(p)<HillLoch.level-0.095 {return true}
        return false
    }
    func walk(_ dt:Float,_ i:Control){
        let cam=dir(i.camera)
        let input=i.movement ?? (cam*i.gas+right(cam)*i.steer)
        let carrying=state.job?.flowers != nil
        let pace:Float=carrying ? (i.run ? 4.62:2.68):(i.run ? (state.hotChips ? 8.82:7.4):3.95)
        let v=unit(input)*min(1,length(input))*pace
        state.velocity=lerp(state.velocity,v,min(1,dt*(state.lift>0 ? 5:15)))
        if length_squared(v)>0.02 {
            state.yaw+=angle(yawOf(v)-state.yaw)*min(1,dt*15)
        }
        if i.jump && state.lift<=0.001 {
            if carrying {if noticeClock<=0 {say("Keep the crate level",1.3)}} else {state.airborne=5.4}
        }
        state.airborne-=dt*13.6
        state.lift=max(0,state.lift+state.airborne*dt)
        if state.lift==0 {state.airborne=max(0,state.airborne)}
        let old=state.pos
        var p=old+state.velocity*dt
        if state.lift>0.41 && distance_squared(OldFerry.centre,p)<sq(8.25) {
            let q=OldFerry.local(p)
            if abs(q.x)<6.83 && q.y > -3.99 && q.y<4.5 {
                let ceiling:Float=q.y>3.6 ? 0.42:0.63
                if state.lift>=ceiling {state.airborne=min(0,state.airborne);state.lift=ceiling}
            }
        }
        if state.tow != nil {p+=haulingObstacle(p,0.39)}
        if let onBoard=LongStay.step(old,p) {p=onBoard}
        else {p+=catalog.obstruction(p,0.37,absent:state.roadLampFalls)}
        if state.lampFalls != nil {p+=fallingLampPush(p,0.37,1.72)}
        p+=cairnSheetPush(p,0.37)
        if TramWorks.near(p,2) {p+=TramWorks.pushes(state.boxOffice,p,0.37)}
        if SaleRoom.inBay(p) {p+=SaleRoom.stockPush(state,p,0.37)}
        if distance_squared(PennyBank.centre,p)<sq(5.8) {
            p+=change.obstacle(p,0.37)
            let q=abs(PennyBank.local(p))
            let ceiling:Float=(q.y>2.36 || q.x>2.86) ? 0.30:0.54
            if q.x<3.96 && q.y<3.6 && state.lift>ceiling {state.lift=ceiling;state.airborne=min(0,state.airborne)}
        }
        p+=catalog.countryCollision(p,0.37,state.lift)
        if state.cabJump != nil {p+=CabJump.footPush(p,0.37)}
        if state.visitor != nil {p+=visitorFoot(p,0.37)}
        let deck=state.storey != nil || MultiStorey.near(old,8)
        if !deck,let coach=coachOnStreet {p+=coach.vehicleBox.push(p,radius:0.38)}
        if !deck,let bike=state.cycleObstacle(p),state.lift<1.1 {p+=bike.push(p,radius:0.37)}
        for e in state.parked where !deck && abs(e.p.y-p.y)<5 && distance_squared(e.p,p)<25 {
            p+=e.box.push(p,radius:0.39)
        }
        if catalog.contactY(p)-catalog.contactY(old)>0.52 && state.lift<0.5 {p=old}
        if state.storey?.aboveGround != true {p=keepJoOnFoot(from:old,to:p)}
        if deck {p=onDeck(from:old,to:p)}
        if LongStay.near(p),LongStay.walkHeight(p) != nil,dt>0 {
            // A runner meets the taffrail well before their requested stride
            // is spent. Stop the gait where their feet actually stopped.
            let realised=(p-old)/dt
            if length_squared(realised)<length_squared(state.velocity) {state.velocity=realised}
        }
        state.pos=p
        state.stepPhase+=Gait(length(state.velocity)).advance(distance(p,old),1.02)
        state.speed=0;drift=0;lean=0;pitch=0;brakeLights=false
    }
    // A patrol and the same model driven by Jo get the same speed cap.
    // A gap in the road index is open ground unless a paved area says otherwise.
    func tyreSurface(_ p:V2,_ hit:RoadHit)->(dirt:Bool,grass:Bool) {
        let trail=hit.id<0 || world.roads[hit.id].style == .trail
        if !trail && hit.edge<=0.38 {return (false,false)}
        if catalog.halfBoard?.surface(p) != nil {return (true,false)}
        let paved=MultiStorey.approach(p) != nil || world.span(p) != nil || LizardYard.contains(p) || (hit.edge>0.38 && catalog.driveway(p))
        return (!paved,!paved && hit.edge>2.6)
    }
    func roadGrip(_ model:Vehicle,_ dirt:Bool,_ grass:Bool)->Float {
        if model == .rally {return grass ? 0.79:1}
        return grass ? 0.44:dirt ? 0.78:1
    }

    func drive(_ dt:Float,_ i:Control){
        guard let car=state.car else{return}
        if driveOverCab(dt,i) {return}
        let model=car.model
        let old=state.pos,oldYaw=state.yaw,f=state.direction
        let surface=world.nearest(old)
        let (dirt,grass)=tyreSurface(old,surface)
        let traction:Float=dirt ? (model == .rally ? 0.91:0.65):(1-state.wet*0.12)
        let tune=state.tuning>0 ? Float(1.14):Float(1)
        let cap=model.maxSpeed*tune*roadGrip(model,dirt,grass)*(car.hp<23 ? 0.72:1)
        var v=state.speed
        var str=i.steer
        if abs(str)<0.06 {str=0}
        let response:Float=abs(str)<0.01 ? 10.5:mix(7,4.25,sat(abs(v)/41))
        state.steer=mix(state.steer,str,min(1,dt*response))
        let decel=(v>0.5 && i.gas<0)||(v < -0.5 && i.gas>0)
        let quiet=state.quietCairn
        brakeLights=decel || (i.brake && !quiet)
        let bags=car.id==PennyBank.van && state.penny?.money==true
        let footbrake:Float=decel ? (bags ? 15.5:model == .cairn ? 20:18.5)*sat(abs(i.gas)):0
        let brake=max(footbrake,i.brake ? 12.2:0)
        let gas:Float=i.brake ? 0:decel ? 0:i.gas
        throttle=quiet ? 0:sat(abs(gas))
        var accel=quiet ? gas*2.48:gas*model.power*tune*traction
        if bags {accel*=0.79}
        if gas<0 {accel*=0.62}
        if gas>0 {
            accel*=max(0.12,1-sq(sat(abs(v)/cap))*0.84)
            if model == .cairn && !quiet {accel*=CairnSix.thrust(abs(v),state.gearbox?.demand ?? throttle)}
        }
        let resistance:Float=quiet ? 0.3:abs(gas)<0.01 ? 3.35:0.5
        let excess=min(8,max(abs(v)-cap,0)*2.4)
        let loss=(brake*max(traction,0.72)+resistance+(dirt ? 1.25:0)+excess)*dt
        let deck=state.storey != nil || MultiStorey.near(old,10)
        let grade=carrierGrade(f) ?? (state.storey != nil ? deckGrade(old,f):gravityAlong(old,f,dirt))
        let hill=grade*ease(0.4,4,abs(v))
        v+=(accel+hill)*dt
        v=sign(v)*max(0,abs(v)-loss)
        v=clamp(v,-12,max(abs(state.speed),cap))
        if v>cap {v=max(cap,v-dt*4.1)}
        let av=abs(v)
        let turnRate=model.steeringLimit(av,state.steer)*min(1,av/7.5)*sign(v)*(i.brake ? 1.45:1)*mix(0.84,1,traction)
        let delta=turnRate*dt
        state.yaw=angle(state.yaw+delta)
        let yawForward=state.direction
        var slip=state.slide-v*sin(delta)
        let lateralGrip=model.grip*(i.brake ? 2.35:10.7)*traction
        slip*=exp(-lateralGrip*dt)
        slip=clamp(slip,-av*0.7,av*0.7)
        v*=1-min(0.13,abs(delta)*(0.04+abs(slip)*0.003))
        state.slide=slip
        let braking=(v-state.speed)/dt
        state.speed=v
        if state.penny != nil {change.foley=max(change.foley,ease(3.75,13.5,max(abs(turnRate*v),abs(braking))))}
        if state.shift != nil {dutyRide(dt,turnRate*v,braking,dirt)}
        if state.job?.flowers != nil {
            jostle(dt,turnRate*v,braking,(dirt ? ease(6,18,av):0)+abs(slip)*0.035)
        }
        let bodySettle:Float=model == .cairn ? 0.79:1
        lean=mix(lean,clamp(-turnRate*v*0.0036,-0.115,0.115)*bodySettle,dt*7)
        pitch=mix(pitch,clamp((accel-footbrake*sign(v))*0.003,-0.06,0.044)*bodySettle,dt*6)
        drift=sat(abs(slip)*0.24+(i.brake && av>6 ? 0.75:0))
        tireSpin+=v*dt/0.35
        let motion=yawForward*v+right(yawForward)*slip
        var p=old+motion*dt
        let radius=model.width*0.48
        let span=max(0,model.length*0.46-radius)
        var push=V2.zero
        var moment:Float=0
        let across=right(yawForward)
        let rack=deck ? nil:state.cycleObstacle(old,7)
        let coach=deck ? nil:coachOnStreet?.vehicleBox
        let striking=length_squared(motion)>=sq(LampStrike.minimum-1.2) && state.lampStreet &&
            !deck && MiltonBoulevards.bounds.distanceTo(old)<9
        let turn=striking ? (yawForward-dir(oldYaw))*(span/dt):.zero
        var lamp=LampContact(absent:state.roadLampFalls)
        for ray:Float in [sign(v),-sign(v),0] {
            let probe=p+yawForward*(span*ray)
            if striking {lamp.velocity=motion+turn*ray}
            var contact=catalog.obstruction(probe,radius,&lamp)
            contact+=cairnSheetPush(probe+contact,radius)
            if surface.edge>0 || surface.id<0 {contact+=catalog.countryCollision(probe+contact,radius)}
            if TramWorks.near(probe,3) {contact+=TramWorks.pushes(state.boxOffice,probe+contact,radius)}
            if let rack {contact+=rack.push(probe+contact,radius:radius)}
            if let coach {contact+=coach.push(probe+contact,radius:radius)}
            if state.tow != nil {contact+=haulingObstacle(probe+contact,radius)}
            p+=contact;push+=contact
            moment+=ray*dot(across,contact)
            for parked in state.parked where !deck && abs(parked.p.y-probe.y)<6 && abs(parked.p.x-probe.x)<6 {
                let b=parked.box.push(probe+contact,radius:radius)
                p+=b;push+=b
                moment+=ray*dot(across,b)
            }
        }
        if length_squared(push)>0.000002 {
            let normal=unit(push)
            let velocity=yawForward*v+across*slip
            let severity=max(0,-dot(velocity,normal))
            let ratio=abs(dot(yawForward,normal))
            // A scrape pushes the end that actually made contact. Reversing
            // changes which axle leads. Two simultaneous taps can cancel.
            if ratio<=0.69 {
                let lever=max(0.88,span)
                let correction=clamp(moment*1.48/lever,-0.065,0.065)
                state.yaw=angle(state.yaw+correction)
            }
            let bounce=ratio>0.69 ? 0.19*ease(1.4,5.2,severity):0
            let result=velocity+normal*severity*(1+bounce)
            state.speed=dot(result,state.direction)
            state.slide=dot(result,right(state.direction))
            if severity>3.0 {
                impact(severity*0.79/model.mass,lamp.strike==nil ? "Impact":"Lamp strike",from:-normal)
            }
        }
        if let missed=lamp.absent,!missed.isEmpty,!deck {
            // A falling shaft can nudge a bumper while it is still above
            // the road. The post's collision never issues a second impact.
            var settle=V2.zero
            for ray:Float in [-1,0,1] {
                let location=p+settle+yawForward*(span*ray)
                settle+=fallingLampPush(location,radius,model.height)
            }
            p+=settle
            let size=length(settle)
            if size>0.001 {
                let normal=settle/size
                let velocity=state.direction*state.speed+right(state.direction)*state.slide
                let response=velocity-normal*min(0,dot(velocity,normal))
                state.speed=dot(response,state.direction)
                state.slide=dot(response,right(state.direction))
            }
        }
        let approach=p
        if state.storey?.aboveGround != true {p=keepDriverClear(from:old,yaw:oldYaw,to:p,model:model)}
        if let hit=lamp.strike,distance_squared(p,approach)<sq(0.025),mode == .street {
            let deliberate=hit.speed>9.5 && abs(i.gas)>0.58
            knockLamp(hit,motion,deliberate)
        }
        if state.visitor != nil {p=visitorDrive(from:old,yaw:oldYaw,to:p,model:model)}
        if deck && !state.carrierElevated {p=constrainCar(old,p,oldYaw,model)}
        if state.cabJump != nil {p=carrierGround(old,oldYaw,p,dt,model)}
        if state.visitor != nil {visitorHeightBar(old,oldYaw,p)}
        state.pos=p
        if (drift>0.47 || (dirt && av>6)) && dust.count<96 && effects.chance(0.72) {
            let puff=p-yawForward*span+right(yawForward)*(effects.chance(0.5) ? 0.81:-0.81)
            let position=deck ? v3(puff,catalog.floorProbe(puff,p,state.storey)+0.22):world.groundPoint(puff,0.22)
            let vel=v3(-yawForward*1.8,effects.range(0.5,1.5))
            dust.append(Fleck(p:position,v:vel,life:effects.range(0.3,0.68),color:rgb(dirt ? 0xb4a78c:0xc9ccd1),size:effects.range(0.08,0.23)))
        }
    }
    func impact(_ amount:Float,_ label:String,from source:V2?=nil) {
        guard state.driving && damageClock<=0 else {return}
        damageClock=0.36;flash=sat(amount*0.045);camShake=sat(amount*0.075)
        state.contacts+=1
        let hp=max(0,state.integrity-amount)
        state.car?.hp=hp
        if state.penny != nil {bankImpact(amount)}
        let forward=state.direction
        let direction=source.map(unit) ?? (state.speed<0 ? -forward:forward)
        let local=V2(dot(direction,right(forward)),dot(direction,forward))
        var panels=state.car?.wear ?? PanelWear()
        panels.record(amount,from:local)
        if panels.worst>0 {state.car?.wear=panels}
        if let j=state.job,j.shift != nil {state.job?.quality=max(0,j.quality-amount*2.9)}
        if let j=state.job,[0,5,9].contains(j.id) {state.job?.quality=max(0,j.quality-amount*2.2)}
        if let job=state.job,let flowers=job.flowers {
            state.job?.quality=max(0,job.quality-amount*(flowers.secure ? 1.75:4.6))
        }
        sound?(.crash)
        let edge=(state.car.map{V2($0.model.width,$0.model.length)} ?? V2(1.85,3.94))*0.485
        let reach=1/max(abs(local.x)/edge.x,abs(local.y)/edge.y,0.01)
        let pos=world.groundPoint(state.pos+direction*reach,0.43)
        for _ in 0..<min(14,Int(amount)) {
            let vel=V3(effects.range(-4,4),effects.range(0.6,3.4),effects.range(-4,4))
            dust.append(Fleck(p:pos,v:vel,life:effects.range(0.16,0.58),color:rgb(0xffb348),size:0.074))
        }
        if amount>=4 {emit("\(label)  −\(Int(amount))  condition \(Int(hp))")}
        if hp<=0 {if state.job != nil {fail("Vehicle wrecked")} else {mode = .wrecked}}
    }
    func updateJob(_ dt:Float) {
        guard var j=state.job,mode == .street else {return}
        if j.demo != nil {demoTick(dt);return}
        if j.boxOffice != nil {advanceBox(dt);return}
        if j.change != nil {advanceSmallChange(dt);return}
        if j.shift != nil {updateDuty(dt);return}
        if j.film != nil && j.stage==2 {return}
        j.time-=dt
        if j.time<=0 {fail("The clock ran out");return}
        if j.tail != nil {advanceTow(dt,&j);return}
        if j.quality<=0 {fail(j.flowers != nil ? "The blooms are too badly bruised":"Cargo damaged beyond repair");return}
        if j.id==2 && (state.car?.id != j.carID) {fail("You left the race car");return}
        if j.id==4 && j.stage==2 && state.car?.id != catalog.theftID && !(state.parked.contains(where:{$0.id==catalog.theftID && distance_squared($0.p,state.pos)<6400})) {fail("You abandoned the Kestrel");return}
        if j.id==6 && j.stage==1 && state.mph>52 {
            j.over+=dt
            if j.over>5 {fail("You spooked the herd");return}
        }
        if state.driving {
            for id in j.goals {
                let m=catalog.site(id)
                if m.type == .record && distance_squared(m.p,state.pos)<sq(16) {
                    if id=="timing" {complete(j);return}
                    if id=="gateB" {j.bonus+=500}
                    if id=="passTrail" {j.bonus+=680}
                    if id=="antrim/A" {j.bonus+=460}
                    if id=="orkney/B" {j.bonus+=520}
                    j.stage+=1;jobChoice=0
                    say(id=="deer" ? "Wildlife zone  /  keep under 52 mph":(j.bonus>0 ? "Bonus split  •  +£\(j.bonus)":"Split recorded"))
                    sound?(.scan);emit("checkpoint "+id)
                    break
                }
            }
        }
        state.job=j
    }
}
