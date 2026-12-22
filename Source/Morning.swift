import Foundation
import simd

/// Two exposures of the first morning. Nothing here reads a camera or the
/// player's desktop. We save the poses that the tripod saw, so the picture
/// can be rendered again at any resolution, even on another Mac.
struct February:Codable {
    enum Shot:String,Codable {case gone,asleep,legs,moved,looked,stood}
    enum Delivery:String,Codable {case developing,hand,wiper,post,album}
    struct Exposure:Codable,Equatable {
        var pos:V2,yaw:Float,step:Float,speed:Float
        var car:Bool,asleep:Bool,holding:Bool,seated:Bool
        var seconds:Float
        var woke:Float?
        var slide:Bool?
        var left:Float?
        var closed:Float?
        var wear:RigOut?
        var distanceUp:Float?
        var lightHour:Float?
        var time:Float?
        var valid:Bool {
            pos.x.isFinite && pos.y.isFinite && abs(pos).max()<200000 && yaw.isFinite &&
            abs(yaw)<100000 && abs(step)<1e10 && (0...200).contains(speed) && (0...2000).contains(seconds) &&
            (-2...60).contains(woke ?? 0) && (0...2000).contains(left ?? 0) &&
            (0...2000).contains(closed ?? 0) && (-2...100).contains(distanceUp ?? 0) &&
            (0...24).contains(lightHour ?? 0) && (0...3600).contains(time ?? 0)
        }
    }
    var shot:Shot
    var first:Exposure
    var second:Exposure?
    var held:Bool
    var delivery:Delivery = .developing
    var seen:Bool=false
    var nel:Bool=false
    var wick:Bool=false
    var damp:Bool?
    var posted:Bool?
    var wasWet:Bool?
    var visit:WickVisit?
    var home:Bool?
    var arrived:Bool?
    var ownPrint:Bool {delivery == .hand || delivery == .album}
    var printable:Bool {second != nil && (ownPrint || nel)}
    var valid:Bool {first.valid && second?.valid != false && visit?.valid != false}
}

/// Only new journeys visit this set. Day trips, old saves and journeys
/// already in the north don't acquire an extra street or a second Midge.
struct Morning:Codable {
    static let stand=PipCar.boardFeet
    static let board=V2(-7.10,9)
    static let brace=V2(-5.70,11.586)
    static let ladder=V2(-5.70,12.30)
    static let lens=V2(-8.75,22.60)
    static let busStop=V2(-3.42,43)
    static let propFoot=OBB(ladder,V2(0.53,0.94))
    static let signFoot=OBB(board,V2(1.92,0.50))
    let midge:Int
    var clock:Float=0
    var woke:Float?
    var slid=false
    var handedOver=false
    var blink:Float=26
    var firstFlash=false
    var surprise=false
    var taken=false
    var left:Float?
    var doorClosed:Float?
    var holding=false
    var kindly=false
    var support:Float=0
    var hornAt:Float?
    var nearSign:Float=0
    var bump:Float?
    var openedHUD=false
    var nel=false
    var skipTitle=false
    var elapsed:Float {woke.map{clock-$0} ?? 0}
    var f:Float {clock-blink}
    var boardingAt:Float=58
    var boarding:Bool {bus.load != nil}
    var attention:PipComb.Attention?
    var march=PipMarch()
    var bus=PipBus()
    var boat=PipTow()
    var towPassed:Float?
    var quiet:Bool {f>=26 && f<35}
    var canHold:Bool {handedOver && f<6.34 && !slid}
    var drivingAway:Bool {left != nil}
    var hasLady:Bool {woke != nil && !slid && elapsed>=PipCar.caughtAt}
    var title:Bool {woke==nil}
    var waking:Bool {!handedOver}
    var cut:Bool {skipTitle==false && !handedOver}
    var sfx=0
    var sfxAt:Float = -1
    var sfxID=0
    mutating func foley(_ bits:Int) {
        if sfxAt==clock {sfx |= bits;return}
        sfxAt=clock;sfx=bits;sfxID &+= 1
    }
    mutating func cues(_ dt:Float,_ nearHead:Bool) {
        func passed(_ event:Float,_ t:Float)->Bool {t>=event && t-dt<event}
        if woke != nil && !slid && !skipTitle {
            if passed(PipCar.hitAt,elapsed) {foley(2)}
            if passed(0.80,elapsed) {foley(1)}
        }
        if passed(-1.8,f) {foley(4)}
        if passed(0,f) {foley(8|16)}
        if passed(1.6,f) {foley(8)}
        if passed(2,f) {foley(32)}
        if passed(13.71,f) {foley(64)}
        if passed(18.1,f) {foley(128)}
        if !taken && passed(26.51,f) {foley(256)}
        if nearHead && !taken && passed(32.30,f) {foley(512)}
    }
    var speaking:[AirLine]=[]
    var remaining:Float=0
    var said:Set<String>=[]
    var caption:AirLine? {quiet ? nil:speaking.first}

    static func lines(_ key:String)->[AirLine] {
        (PilotLines.scenes[key] ?? []).compactMap { who,words in
            AirLine.cast.contains(who) ? AirLine(who,words):nil
        }
    }
    mutating func cue(_ key:String,interrupt:Bool=false,short:Bool=false) {
        guard !said.contains(key),!quiet else {return}
        said.insert(key)
        var next=Self.lines(key)
        if short && key=="ask" && next.count==3 {next.remove(at:1)}
        if interrupt {silence()}
        if speaking.isEmpty {remaining=next.first?.seconds ?? 0}
        speaking+=next
    }
    mutating func silence() {speaking=[];remaining=0}
    mutating func wake(_ drive:Bool,instant:Bool=false) {
        guard woke==nil else {return}
        woke=clock;slid=drive;skipTitle=instant
        if !firstFlash {blink=clock+26}
        silence()
    }
    mutating func sayThanks() {
        kindly=true;holding=true
        cue("ladder",interrupt:true)
    }
    mutating func captions(_ dt:Float,_ r:Run) {
        let close=distance_squared(r.pos,PipCar.bay)<sq(11.6)
        if !speaking.isEmpty {
            remaining-=dt
            if remaining<=0 {speaking.removeFirst();remaining=speaking.first?.seconds ?? 0}
        }
        if quiet || r.job != nil {silence();return}
        if !close && f<boardingAt-0.5 {silence();return}
        if title,clock>21 {cue("asleep")}
        if !slid && !drivingAway {
            if (1.4..<2).contains(elapsed) {cue("knock")}
            if (8..<9).contains(elapsed) && f<0 {cue("rain")}
            if (13..<14).contains(elapsed) && f<0 {
                cue("ask",short:holding || distance_squared(r.pos,Self.stand)<sq(0.43))
            }
            if (-9.1..<0).contains(f),let second=PilotLines.scenes["ask"]?.dropFirst().first?.1,
               distance_squared(r.pos,Self.stand)<sq(0.41),speaking.count>=2 {
                speaking.removeAll{$0.words==second}
            }
        }
        if (2..<3).contains(f),let shot=r.february?.shot,!surprise {cue("shot/"+shot.rawValue)}
        if (4.9..<5.4).contains(f) && !surprise {cue("second")}
        if (11..<11.5).contains(f) {cue("what")}
        if (18..<18.5).contains(f) {cue("sum")}
        if (35..<36).contains(f) {cue("print")}
        if (39..<40).contains(f) {cue("leave")}
        if (43..<44).contains(f) {cue("board")}
        if boarding && f>=boardingAt && f<boardingAt+0.6 && distance_squared(r.pos,Self.busStop)<sq(42) {
            cue(taken ? "bus/one":"bus",interrupt:true)
        }
    }
    func exposure(_ r:Run)->February.Exposure {
        .init(pos:r.pos,yaw:r.yaw,step:r.stepPhase,speed:length(r.velocity),
              car:left==nil,asleep:title,holding:holding,seated:r.driving,seconds:clock,
              woke:woke,slide:slid,left:left,closed:doorClosed,wear:r.wardrobe?.wearing,
              distanceUp:r.lift,lightHour:r.hours,time:r.clock)
    }
    func classify(_ e:February.Exposure)->February.Shot {
        if !e.car {return .gone}
        if e.asleep {return .asleep}
        let delta=e.pos-Self.lens
        let lens=unit(Self.stand-Self.lens)
        if e.holding || e.seated || dot(delta,lens)<1 || dot(delta,lens)>13 ||
            abs(dot(delta,right(lens)))>0.44*dot(delta,lens) {return .legs}
        if e.speed>0.15 || distance_squared(e.pos,Self.stand)>sq(0.45) {return .moved}
        return dot(dir(e.yaw),Self.lens-e.pos)>0 ? .looked:.stood
    }
}

extension Game {
    func beginMorning() {
        guard let car=state.parked.first(where:{$0.model == .hatch && distance_squared($0.p,PipCar.bay)<0.01}),
              pipRoad != nil,pipTowRoad != nil else {return}
        state.morning=Morning(midge:car.id)
        // Reserve the narrow side of the street before the first frame.
        people.removeAll{PipMarch.onSet($0.p)}
        state.hours=5.9;state.wet=0.09;state.precipitation=0
        showIntro=0;regionClock=0
    }
    var morningPrompt:(String,String)? {
        guard let p=state.morning,!p.quiet,state.job==nil else {return nil}
        if p.title {return ("F","Drive     •     Move to get out")}
        if p.holding {return ("E","Let go")}
        if !state.motoring && p.canHold && distance_squared(state.pos,Morning.brace)<sq(1.31) {
            return ("E","Steady the ladder")
        }
        if p.f>=37.83 && state.february?.delivery == .wiper && !state.motoring,
           let parked=state.parked.first(where:{$0.id==p.midge}),distance_squared(state.pos,parked.p)<sq(3.0) {
            return ("E","Take the photograph")
        }
        return nil
    }
    @discardableResult func wakeJo(drive:Bool=false,instant:Bool=false)->Bool {
        guard mode == .street,var p=state.morning,!p.handedOver else {return false}
        if p.title {p.wake(drive,instant:instant)}
        if instant {
            p.skipTitle=true;p.slid=false
            p.woke=min(p.woke ?? p.clock,p.clock-PipCar.joHandoff)
        }
        state.morning=p
        return true
    }
    func morningAction()->Bool {
        if wakeJo() {return true}
        guard !state.motoring,var p=state.morning,!p.quiet,state.job==nil else {return false}
        if p.holding {state.morning?.holding=false;return true}
        if p.canHold && distance_squared(state.pos,Morning.brace)<sq(1.31) {
            p.sayThanks();state.morning=p
            return true
        }
        if p.f>=37.83 && state.february?.delivery == .wiper,
           let car=state.parked.first(where:{$0.id==p.midge}),distance_squared(state.pos,car.p)<sq(3) {
            state.february?.delivery = .hand
            state.february?.wasWet=true
            say("February   /   Photograph collected")
            return true
        }
        return false
    }
    func enterTitleCar(_ car:Parked) {
        guard var p=state.morning,p.midge==car.id else {return}
        if p.hasLady && p.f<26 && !p.taken {
            p.taken=true;state.ladyCar=car.id
            p.cue("car/lady",interrupt:true)
        }
        p.holding=false;p.doorClosed=p.clock
        if state.february?.delivery == .wiper {
            state.february?.delivery = .album;state.february?.wasWet=true
            say("Photograph in your postcards   /   O",4)
        }
        state.morning=p
    }
    private func handover(_ p:inout Morning) {
        p.handedOver=true
        if p.slid,let i=state.parked.firstIndex(where:{$0.id==p.midge}) {
            let car=state.parked.remove(at:i)
            enter(car);transfer=nil
            p.openedHUD=true;p.doorClosed=p.clock
        } else {
            state.pos=PipCar.bay+V2(PipCar.endFeet.x,PipCar.endFeet.z)
            state.yaw=PipCar.endYaw;state.velocity = .zero
            state.stepPhase=0
        }
        refresh()
    }
    func controlMorning(_ dt:Float,_ i:Control)->Bool {
        guard var p=state.morning else {return false}
        let movement=abs(i.gas)+abs(i.steer)>0.14 || length_squared(i.movement ?? .zero)>0.02 || i.jump
        p.clock+=dt
        if p.title && (movement || i.run || i.horn) {p.wake(false)}
        if p.waking && !p.title && p.elapsed >= (p.slid ? PipCar.slideHandoff:PipCar.joHandoff) {
            handover(&p)
        }
        if movement || !p.canHold || state.motoring {p.holding=false}
        p.support=clamp(p.support+(p.holding ? 3.32:-4.7)*dt,0,1)
        if p.holding {
            let step=min(1,dt*9)
            state.pos=lerp(state.pos,Morning.brace,step)
            state.yaw=angle(state.yaw+angle(-state.yaw)*step)
        }
        if i.horn && !heldBell,let age=p.hornAt,p.clock-age<1.55,p.clock-age>0.16 {p.cue("pips",interrupt:true)}
        if i.horn && !heldBell {p.hornAt=p.clock}
        state.morning=p
        return p.waking || p.holding
    }
}

extension Game {
    /// The flash is a point in simulation time, independent of frame rate.
    /// Advance the convoy before the bus so the latter sees the trailer.
    func morningWorld(_ dt:Float) {
        guard var p=state.morning,let road=pipRoad,let towRoad=pipTowRoad else {return}
        if !p.firstFlash {
            state.hours=5.9
            state.precipitation=0
        }
        let fromBay=distance_squared(state.pos,PipCar.bay)
        if state.motoring && !p.openedHUD {p.openedHUD=true}
        if p.left==nil,state.car?.id==p.midge,fromBay>sq(4.8) {
            p.left=p.clock
            if !p.firstFlash {
                p.blink=min(p.clock+4,p.blink)
                p.cue("car/off",interrupt:true)
            }
        }
        if !p.firstFlash && p.f>=0 {
            p.firstFlash=true
            let capture=p.exposure(state)
            let shot=p.classify(capture)
            state.february=February(shot:shot,first:capture,held:p.kindly)
            if p.title {p.surprise=true;p.wake(false)}
            emit("February • "+shot.rawValue)
        }
        if p.f>=1.60 && state.february?.second==nil {
            let next=p.exposure(state)
            state.february?.second=next
        }
        if p.kindly {state.february?.held=true}
        if p.f>=35 && state.february?.delivery == .developing {
            let near=distance_squared(state.pos,PipCar.bay+V2(-2.26,-0.98))<9
            let atBay=state.parked.contains{$0.id==p.midge && distance_squared($0.p,PipCar.bay)<0.04}
            let delivery:February.Delivery=near && !state.motoring ? .hand:p.drivingAway || !atBay ? .post:.wiper
            state.february?.delivery=delivery
            if delivery == .post {state.february?.posted=true}
        }
        if p.f>=48 && p.f<48+dt && state.february?.delivery == .hand && state.job==nil {
            say("February   /   Kept with your postcards",4.6)
        }
        if p.f<0 && distance_squared(state.pos,Morning.board)<sq(2.38) && !state.motoring && p.handedOver {
            p.nearSign+=dt
            if p.nearSign>1.81 {p.cue("front")}
        } else {p.nearSign=0}
        if state.job != nil {p.openedHUD=true;p.nel=true}
        if !p.openedHUD && (fromBay>sq(12) || p.f>=48) {p.openedHUD=true}
        p.captions(dt,state)
        if !p.nel && p.openedHUD && (p.f>47 || fromBay>sq(12)) && p.speaking.isEmpty {
            p.nel=true
            if state.job==nil && !state.done.contains(0) {morningCall()}
        }
        if (31.5...34.8).contains(p.f) {
            var attention=p.attention ?? PipComb.Attention()
            let subject=p.subject(state,catalog)
            attention.follow(subject?.head,sinceFlash:p.f,dt:dt,ground:p.forecourt(catalog))
            p.attention=attention
        }
        p.cues(dt,p.attention?.inReach==true)
        if p.f>=39 {p.bus.ignite()}
        if p.f>=PipMarch.begin && !p.boarding,let walk=pipWalk {
            let a=p.march.frame(on:walk,takingLady:!p.taken)
            let blocking=pipMarchObstacles(near:xz(a.feet.p))
            let events=p.march.step(dt,secondsFromFlash:p.f,on:walk,takingLady:!p.taken,obstacles:blocking)
            if events.contains(.raisesBoard) {p.foley(1024)}
            if p.march.waiting && distance_squared(xz(a.feet.p),state.pos)<sq(3.4) {
                p.cue("way")
            }
            p.boardingAt=max(p.boardingAt,p.f)
            if events.contains(.atDoor) || p.march.atDoor {p.bus.board(p.taken ? .loveday:.lovedayAndLady)}
        }
        if p.boarding && p.f>=p.boardingAt+4 {p.bus.release()}
        if p.f>=7.80 && p.boat.phase != .gone {
            p.boat.start()
            let before=p.boat.pose(on:towRoad)
            let bus=p.bus.exists ? PipTow.Obstacle.car(p.bus.pose(on:road).box,p.bus.speed):nil
            let here=distance_squared(state.pos,before.p)
            let block=pipTowObstacles(near:before.p,on:towRoad)
            if p.f>38 {p.boat.retireWhenClear()}
            let events=p.boat.step(dt,on:towRoad,obstacles:block,bus:bus,canRetire:here>sq(90))
            if events.contains(.passes) {p.towPassed=p.clock}
        }
        if p.bus.load != nil && p.bus.exists {
            let here=p.bus.pose(on:road).p
            var block=pipBusObstacles(near:here)
            if p.boat.exists {
                let a=p.boat.pose(on:towRoad)
                block.append(.init(box:a.vanBox))
                block.append(.init(box:a.trailerBox))
            }
            let events=p.bus.step(dt,on:road,obstacles:block,canRetire:distance_squared(here,state.pos)>sq(95))
            for event in events {
                if event == .pip(1) {p.foley(2048)}
                if event == .pullsAway {emit("Two to Helston • away")}
            }
        }
        if p.f>73 && !p.bus.exists && !p.boat.exists && fromBay>sq(130) {
            if state.february?.delivery == .wiper {state.february?.delivery = .post;state.february?.posted=true}
            state.morning=nil
        } else {state.morning=p}
    }

    func morningCall() {
        onceOnAir("intro","The Lizard",AirLine("nel","Jo? It’s Nel at Tide FM. Get over to that tape by the pub. Someone’s been driving your car in Scotland."))
    }

    func morningBodies(_ p:Morning,near q:V2,range:Float)->[PavementContact.Obstacle] {
        var out=[PavementContact.Obstacle]()
        if p.bus.exists,let road=pipRoad,distance_squared(p.bus.pose(on:road).p,q)<sq(range+6) {
            out.append(.vehicle(p.bus.pose(on:road).box))
        }
        if p.boat.exists,let tow=pipTowRoad {out+=p.boat.footObstacles(near:q,on:tow,range:range)}
        if p.f>=PipMarch.begin && !p.boarding,let walk=pipWalk {
            out+=p.march.frame(on:walk,takingLady:!p.taken).footObstacles(near:q,range:range)
        }
        if distance_squared(q,PipCar.bay)<sq(range+12) {
            out.append(.vehicle(Morning.propFoot))
            if p.f<47 {out.append(.vehicle(Morning.signFoot))}
            if p.f<40 {out.append(.walker(Morning.lens,0.275))}
        }
        return out
    }

    func fromMorning(_ old:V2,yaw:Float) {
        guard let p=state.morning,let model=state.car?.model,state.lift<0.26 else {return}
        if p.bus.exists,let road=pipRoad {
            state.pos=pipBusDriverClear(from:old,yaw:yaw,to:state.pos,model:model,bus:p.bus,route:road)
        }
        if p.boat.exists,let road=pipTowRoad {
            let step=PavementContact.Motion(from:old,to:state.pos,yaw:yaw,endYaw:state.yaw,model:model)
            state.pos=pipTowDriverClear(step,p.boat,on:road)
        }
        if p.f>=PipMarch.begin && !p.boarding,let walk=pipWalk {
            let step=PavementContact.Motion(from:old,to:state.pos,yaw:yaw,endYaw:state.yaw,model:model)
            state.pos=pipMarchDriverClear(step,p.march.frame(on:walk,takingLady:!p.taken))
        }
        guard distance_squared(old,PipCar.bay)<sq(18) else {return}
        let path=PavementContact.Motion(from:old,to:state.pos,yaw:yaw,endYaw:state.yaw,model:model)
        for (centre,radius) in [(Morning.ladder,Float(0.445)),(Morning.board,p.f<47 ? 0.83:0),(Morning.lens,p.f<40 ? 0.34:0)] where radius>0 {
            if let t=path.stop(near:centre,radius:radius),
               path.box(1).distanceTo(centre)<path.box(0).distanceTo(centre) {
                state.pos=path.box(t).p
                state.yaw=angle(yaw+path.spin*t);state.speed=0;state.slide=0
                if p.f<5 && centre==Morning.ladder {
                    state.morning?.bump=p.clock
                    state.morning?.cue("reverse")
                }
                break
            }
        }
    }

    func morningTrafficLimit(_ car:Traffic,_ look:Float,_ p:Morning)->Float {
        var cap:Float=100
        let forward=dir(car.yaw)
        func follow(_ box:OBB,_ speed:Float) {
            let d=box.p-car.p,ahead=dot(d,forward)
            guard ahead>0 && ahead<look+8 && abs(dot(right(forward),d))<2.18 else {return}
            let gap=ahead-car.model.length*0.5-box.half.y
            cap=min(cap,Traffic.following(gap,max(0,dot(-right(box.r),forward)*speed),car.speed))
        }
        if p.bus.exists,let road=pipRoad {follow(p.bus.pose(on:road).box,p.bus.speed)}
        if p.boat.exists,let road=pipTowRoad {
            let a=p.boat.pose(on:road)
            follow(a.vanBox,p.boat.speed);follow(a.trailerBox,p.boat.speed)
        }
        return cap
    }
}

extension Run {
    var validMorning:Bool {
        guard february?.valid != false,ladyCar.map({$0>=0 && $0<1000000}) ?? true else {return false}
        guard let p=morning else {return true}
        guard (0...1048576).contains(p.clock),(0...55).contains(p.blink),
              p.midge>=0,p.midge<1000000,p.firstFlash==(february != nil),
              p.march.valid,p.bus.valid(limit:1024),p.boat.valid(limit:1024),
              (0...1).contains(p.support),(0...1048576).contains(p.boardingAt),
              (0...1048576).contains(p.nearSign),p.attention?.valid != false,
              p.said.count<=80,p.speaking.count<=48,(-1...120).contains(p.remaining),
              p.speaking.allSatisfy({$0.validUnit && $0.voice.count<64 && $0.words.count<1024}),
              (0...4095).contains(p.sfx),(-1...p.clock).contains(p.sfxAt),
              [p.woke,p.left,p.doorClosed,p.hornAt,p.bump,p.towPassed].compactMap({$0}).allSatisfy({(-2...p.clock).contains($0)}),
              p.woke.map({$0<=26.2}) ?? !p.handedOver,!p.taken || ladyCar==p.midge
        else {return false}
        return true
    }
}

extension Morning {
    // Simulation and drawing share this exact neck socket. Pressing a
    // direction, jumping, or picking something up releases the gesture.
    struct Subject {
        let feet:Basis
        let neck:Basis
        let head:PipComb.Head
        let drop:Float
        let imprint:Float
    }
    func forecourt(_ c:Catalog)->Float {
        c.contactY(PipCar.bay+xz(PipComb.exit))-c.contactY(PipCar.bay)
    }
    func subject(_ s:Run,_ c:Catalog)->Subject? {
        guard (25.9..<39).contains(f),!s.motoring,!s.atDeck,!s.cycling,s.job==nil,
              s.lift<=0.001,s.storey==nil,
              distance_squared(s.pos,PipCar.bay)<sq(5.5),length_squared(s.velocity)<0.003 else {return nil}
        let point=v3(s.pos,c.contactY(s.pos)+0.008)
        let base=Basis(v3(PipCar.bay,c.contactY(PipCar.bay)))
        let facing=Basis(point,PipComb.joYaw)
        let wanted=PipComb.Head(world:facing.moved(V3(0,1.53,-0.0051)),in:base)
        let canTurn = !taken && PipComb.canOfferTurn(to:wanted,ground:forecourt(c))
        let nod=canTurn ? PipComb.stillTurn(at:f):0
        let yaw=s.yaw+angle(PipComb.joYaw-s.yaw)*nod
        let root=Basis(point,yaw).scaled(V3(repeating:1.02))
        let drop=PipComb.joDip*nod/1.02
        let neck=root.moved(V3(0,1.50-drop,-0.005),0,0.046*nod)
        return Subject(feet:root,neck:neck,head:PipComb.Head(world:neck,in:base,still:canTurn ? 1:0),
                       drop:drop,imprint:attention?.imprint ?? 1)
    }
}

extension Game {
    /// Optional radio replies cannot interrupt a job, a ringing phone,
    /// or the first exchange with Nel. Tape playback remains available
    /// even if speech is turned off.
    func februaryRadio() {
        guard let paper=state.february,state.story?.queue.isEmpty != false,
              state.penny==nil,state.boxOffice==nil,state.trial==nil,state.driving,
              state.morning?.caption==nil else {return}
        let occupied=state.ladyCar != nil && state.ladyCar==state.car?.id
        if state.law.level>0 {
            if occupied,state.story?.heard.contains("feb/wanted") != true {
                logCut("Two in the Midge",Morning.lines("lady/police"))
                state.story?.heard.insert("feb/wanted")
            }
            return
        }
        guard state.job==nil,state.mph>11,state.clock>8 else {return}
        if !paper.nel && state.done.contains(0) && paper.second != nil {
            var lines=Morning.lines("nel/photo/"+paper.shot.rawValue)
            if paper.held {lines+=Morning.lines("nel/ladder")}
            logCut("Wick in February",lines)
            state.february?.nel=true
            emit("February • on air • "+paper.shot.rawValue)
        } else if occupied,state.morning==nil,let id=state.ladyCar,
                  distance_squared(state.pos,PipCar.bay)>sq(240) {
            let stage=min(3,Int(distance(state.pos,PipCar.bay)/6000))
            let lines=Morning.lines("lady/road")
            if lines.indices.contains(stage) {
                onceOnAir("feb/seat/\(id)/\(stage)","Passenger side",lines[stage])
            }
        }
    }
}
