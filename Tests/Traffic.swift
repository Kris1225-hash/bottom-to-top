import Foundation
import simd

// Exercise the real traffic simulation without running the input driver.
// Each setup is local to the test. Only updateTraffic moves the AI.
enum TrafficTest {
    static func fixtures(_ c:Catalog) {
        let w=c.world
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/LaneTests",isDirectory:true)))
        let dt:Float=1/60
        var checks=0,failed=0
        func expect(_ value:Bool,_ label:String) {
            checks+=1
            if !value {print("FAIL • "+label);failed+=1}
        }
        func lane(_ a:String,_ b:String)->LaneRef {w.links[a]!.first(where:{w.head($0)==b})!}
        func car(_ ref:LaneRef,_ x:Float,_ speed:Float,_ model:Vehicle = .hatch,_ band:Int=0)->Traffic {
            let t=g.carSample(ref,x,band)
            return Traffic(ref:ref,s:x,speed:speed,wanted:1,p:t.p,yaw:yawOf(t.f),model:model,color:0,lane:band)
        }
        func setup(_ player:Traffic) {
            g.fresh();g.automatic=false;g.crowdClock=300
            g.state.parked.removeAll()
            g.enter(Parked(id:0,p:player.p,yaw:player.yaw,model:player.model,color:0))
        }
        func waitTicks(_ count:Int) {
            for _ in 0..<count {g.updateTraffic(dt)}
        }
        exits(c,false,expect);exits(c,true,expect);busExit(c,expect)
        // Check signs, priority and trajectory selection independently of
        // the road-trip test driver. Kynance is a T on two local roads.
        do {
            let inshore=lane("surf0","surf1"),north=lane("surf1","surf2"),quay=lane("jetty0","surf1")
            expect(w.priorityRoads["surf1"]==Set([inshore.id,north.id]),"Kynance through road before the slipway")
            expect(!g.junction(car(inshore,1,9),north).yields,"through driver has priority at Kynance")
            expect(g.junction(car(quay,1,7),north).yields,"arriving from the slipway gives way")
            let gretna=lane("solway0","gretna"),m6=lane("gretna","esk")
            expect(g.junction(car(gretna,1,18,.truck),m6).yields,"A75 feeder gives way at Gretna")
            // A52 branches to the east of the M1. Heading north, neither
            // lane should turn right across the reserve. Heading south,
            // only the nearside lane should be able to take that exit.
            let m1=lane("leicester","soar"),oncoming=lane("nottingham","soar")
            for (ref,side,exit) in [(m1,0,false),(m1,1,false),(oncoming,1,false),(oncoming,0,true)] {
                let ai=car(ref,w.roads[ref.id].meters-48,27,.hatch,side)
                let turns=(0..<256).compactMap{_ in g.chooseNext(ai)}
                expect(turns.count==256 && turns.contains(where:{!w.roads[$0.id].trunk})==exit,
                       "M1 exit selection near Nottingham · \(w.head(ref.flipped)) lane \(side)")
            }
            let a5=lane("mkExit","newport"),m1North=lane("newport","northampton")
            for side in [0,1] {
                let ai=car(a5,w.roads[a5.id].meters-48,21,.hatch,side)
                let paths=(0..<256).compactMap{_ in g.chooseNext(ai)}
                expect(paths.count==256 && paths.contains(m1North) &&
                       paths.contains(where:{$0 != m1North})==(side==1),
                       "A5 • only the offside lane takes the right turn at Newport Pagnell")
            }
        }
        // A late merger and the circulating car can disagree on order
        // in world space for the final metre of the turn. They must clear.
        do {
            let ref=lane("penrithw","penrithn")
            let leader=car(ref,3.11,0),follow=car(ref,2.86,0)
            setup(leader)
            g.state.pos+=V2(88,-88)
            g.traffic=[leader,follow]
            g.traffic[0].p=follow.p
            g.traffic[1].p=leader.p
            waitTicks(255)
            expect(g.traffic.allSatisfy{$0.speed>2},"arc order breaks a contested merge deadlock")
        }
        do {
            let ref=lane("surf2","surf3")
            let player=car(ref,2,0)
            setup(player)
            var other=car(ref,1.2,0)
            other.p=player.p+dir(player.yaw)*2.6
            g.traffic=[other]
            waitTicks(195)
            expect(g.traffic[0].speed>1,"recover after contact from behind on a turn")
        }
        let m1=lane("northampton","watford"),curve=lane("gleneagles","perths")
        for ref in [m1,m1.flipped,curve,curve.flipped] {
            let road=w.roads[ref.id]
            let speed=road.style.limit
            let stop:Float=road.meters*0.62
            for type in [Vehicle.hatch,.truck] {
                for parked in [false,true] {
                    let player=car(ref,stop,0,.van)
                    setup(player)
                    if parked {
                        g.state.parked=[g.state.car!];g.state.car=nil;g.state.pos+=right(dir(player.yaw))*8
                    }
                    g.traffic=[car(ref,stop-94,speed,type),car(ref,stop-153,speed,.van)]
                    var gap=Float.infinity,second=gap
                    for _ in 0..<720 {
                        g.updateTraffic(dt)
                        gap=min(gap,-player.box.penetration(g.traffic[0].box))
                        second=min(second,-g.traffic[0].box.penetration(g.traffic[1].box))
                    }
                    let tag="\(road.a) \(ref.reverse) \(type) parked \(parked)"
                    expect(gap>0.25 && second>0.25,"queue clearance • \(tag) • \(gap), \(second)")
                    expect(g.traffic[0].speed<0.2 && g.traffic[1].speed<0.2,"queue at rest • \(tag) • \(g.traffic.map{$0.speed})")
                    expect(stop-g.traffic[0].s<12 && stop-g.traffic[0].s>4,"driver stops near the tail • \(tag)")
                    g.state.parked=[];g.state.pos+=right(dir(player.yaw))*13
                    waitTicks(180)
                    expect(g.traffic[0].speed>7 && g.traffic[1].speed>3,"queue restarts • \(tag)")
                }
            }
        }
        setup(car(m1,186,0,.truck));g.traffic=[car(m1,115,31,.coupe,1)]
        waitTicks(210)
        expect(g.traffic[0].s>204 && g.state.contacts==0,"passing lane stays clear beside a stopped lorry")
        // A car drifting towards a lane has to be recognised before
        // its centre crosses the lane line. Parallel traffic can pass.
        for ref in [m1,m1.flipped] {
            let road=w.roads[ref.id]
            for lane in [0,1] {
                let place=road.meters*0.5
                let approaching=car(ref,place-18,30,.coupe,lane)
                let player=car(ref,place,16,.van,1-lane)
                setup(player)
                g.state.speed=16
                g.traffic=[approaching]
                g.updateTraffic(dt)
                expect(!g.traffic[0].braking,"no braking for a parallel driver • \(lane) reversed \(ref.reverse)")
                g.state.slide=lane==0 ? -2.27:2.27
                g.updateTraffic(dt)
                expect(g.traffic[0].braking,"merging car recognised before encroachment • \(lane) reversed \(ref.reverse)")
                g.state.slide *= -1
                g.updateTraffic(dt)
                expect(!g.traffic[0].braking,"brakes released when diverging • \(lane) reversed \(ref.reverse)")
            }
        }
        do {
            // A late entrant on V6 arrives as the side-road driver has
            // barely a car length in which to stop. Replay its actual brake.
            let ref=lane("v5h4e","h4w"),ring=lane("h4w","h4n")
            let approach=lane("h4s","h4w")
            let circulating=car(approach,w.roads[approach.id].meters-12,15)
            setup(circulating)
            g.state.speed=15
            var other=car(ref,w.roads[ref.id].meters-10.2,8,.hatch,1)
            other.turn=g.junction(other,ring)
            g.traffic=[other]
            waitTicks(85)
            expect(g.traffic[0].speed<0.05 && g.traffic[0].yielding,
                   "braking across a give-way line still yields to the circulating driver")
            g.state.pos=w.nodes["mkExit"]!
            waitTicks(105)
            expect(g.traffic[0].speed>3.5 && !g.traffic[0].yielding,"entry opens again when ring is clear")
        }
        do {
            let near=lane("newport","northampton")
            let feeder=w.links["northampton"]!.first{w.roads[$0.id].code=="A5199"}!.flipped
            let arm=w.roads[feeder.id]
            for model in [Vehicle.hatch,.coupe,.truck] {
                let hero=car(near,w.roads[near.id].meters-94,33)
                setup(hero);g.state.speed=33
                var other=car(feeder,arm.meters-26.01,27,model)
                let line=g.junction(other,near.flipped)
                other.speed=g.approachSpeed(other)
                other.turn=line
                g.traffic=[other]
                waitTicks(204)
                let held=g.traffic[0]
                expect(held.yielding && held.speed<0.1 && arm.meters-held.s>=line.hold-0.12,
                       "A5199 • hold short of the M1 from initial stream speed • "+model.name)
                let p=g.carSample(near,w.roads[near.id].meters-1)
                g.state.pos=p.p;g.state.yaw=yawOf(p.f)
                waitTicks(12)
                expect(g.traffic[0].yielding && g.traffic[0].speed<0.1,
                       "Through car has priority across the feeder centreline")
                g.state.pos=w.nodes["newport"]!
                waitTicks(120)
                expect(g.traffic[0].speed>3 && !g.traffic[0].yielding,"Side road clears after the through car")
            }
        }
        let primary=lane("carland","bodmin")
        setup(car(primary,180,0))
        g.traffic=[car(primary,216,23)]
        g.hornClock=0.5;waitTicks(49)
        let a=g.traffic[0]
        expect(a.shoulder>1 && w.edgeDistance(a.p) < -a.model.width/2,"horn gives space within the kerb")
        g.hornClock=0;waitTicks(300)
        expect(g.traffic[0].shoulder<0.01,"driver centres after the horn")
        setup(car(primary,130,0));g.traffic=[car(primary,173,23)]
        g.state.law.cops=[Police(p:g.state.pos,yaw:g.state.yaw,speed:15)]
        waitTicks(60)
        expect(g.traffic[0].shoulder>1,"move over for a patrol")
        for (a,b,crossing) in [("wendron","helstonw","helstonn"),("croft3","trurow","truron"),
                               ("valeN","scotchs","scotchw"),("mkEntry","h8s","h8w")] {
            let ref=lane(a,b),exit=lane(b,crossing)
            let d=w.roads[ref.id].meters
            let player=car(exit,0,0)
            setup(player)
            var ai=car(ref,d-58,18,.truck)
            ai.turn=g.junction(ai,exit)
            let hold=ai.turn!.hold
            g.traffic=[ai];waitTicks(510)
            expect(g.traffic[0].ref==ref && g.traffic[0].speed<0.15 && d-g.traffic[0].s>hold-0.4,
                   "yield at \(b) • speed \(g.traffic[0].speed) • stop \(hold) actual \(d-g.traffic[0].s)")
            expect(player.box.penetration(g.traffic[0].box) < -1,"outside the live lane at \(b)")
            g.state.pos+=V2(95,0)
            var crossed=false
            for _ in 0..<660 {g.updateTraffic(dt);if g.traffic[0].ref==exit {crossed=true;break}}
            expect(crossed,"resume at \(b)")
        }
        // Run the actual vehicle solver through the oblique B3297 entry
        // in both grip conditions. Include the corners of the bodywork
        // in the clearance check, even outside the collision capsules.
        let circle=w.circles.first{$0.id=="helston"}!
        var enter=Trail("Helston west",19)
        enter.roads(w,["croft0","wendron","helstonw","helstonn","helstone","helstons"])
        enter.plan()
        var minimum:Float=100
        for car in Vehicle.allCases {
            for wet:Float in [0,1] {
                g.fresh();g.automatic=false;g.routeEnabled=false
                g.state.parked.removeAll{$0.id==0}
                let origin=enter.path[0],yaw=yawOf(enter.path[2]-origin)
                g.enter(Parked(id:0,p:origin,yaw:yaw,model:car,color:car.paint))
                g.state.wet=wet
                let pilot=RoadTest(g,part:"intro")
                pilot.actions=[.drive(enter)]
                var gap:Float=100
                while !pilot.finished && pilot.issue==nil && pilot.frames<3600 {
                    let input=pilot.tick(g)
                    if pilot.finished {break}
                    g.drive(dt,input)
                    let body=OBB(g.state.pos,V2(car.width,car.length),g.state.yaw)
                    gap=min(gap,body.distanceTo(circle.center)-circle.island)
                }
                minimum=min(minimum,gap)
                expect(pilot.finished && g.state.contacts==0 && gap>0.05,
                       "\(car.name) at Helston • wet \(wet) • gap \(gap) • hits \(g.state.contacts)")
            }
        }
        print("B3297 • all 8 bodies dry and wet • tightest clearance \(minimum) m")
        // Walk normally, then jump the same stile from a real running
        // approach. No invulnerability or collision exclusions.
        var jumps=0
        for tile in w.drawing.keys.sorted() {
            for q in c.fields(tile).pieces where q.kind == .stile {
                for sign:Float in [-1,1] {
                    g.state.car=nil;g.state.velocity = .zero
                    g.state.lift=0;g.state.airborne=0
                    let across=dir(q.yaw)*sign
                    g.state.pos=q.center-across*1.65
                    for _ in 0..<28 {g.walk(dt,Control(movement:across))}
                    expect(dot(g.state.pos-q.center,across)<0,"stile blocks straight walking")
                    for tick in 0..<46 {
                        g.walk(dt,Control(run:true,jump:tick==0,movement:across))
                    }
                    expect(dot(g.state.pos-q.center,across)>0.75,"crossing stile at "+String(describing:q.center))
                    jumps+=1
                }
            }
        }
        print("Stiles • "+String(jumps)+" running jumps from both directions")
        // All legal exit pairs including both ferry districts. A join
        // must start and finish at the exact lane pose with finite tangents.
        var junctions=0,samples=0,maxOffset:Float=0
        for road in w.roads where road.style != .trail {
            for reverse in [false,true] where !reverse || !road.ring {
                let ref=LaneRef(id:road.id,reverse:reverse)
                let exits=(w.links[w.head(ref)] ?? []).filter{$0.id != ref.id && w.roads[$0.id].style != .trail}
                for end in exits.isEmpty ? [ref.flipped] : exits {
                    for lane in 0...(road.style.dual ? 1:0) {
                        let ai=car(ref,0,0,.hatch,lane)
                        var turn=g.junction(ai,end)
                        let start=g.carSample(ref,turn.start,lane),finish=g.carSample(end,turn.finish,lane)
                        let a=turn.sample()
                        turn.progress=turn.length
                        let b=turn.sample()
                        let join=distance(start.p,a.p)+distance(finish.p,b.p)
                        maxOffset=max(maxOffset,join)
                        expect(join<0.01 && dot(a.f,start.f)>0.999 && dot(b.f,finish.f)>0.999,
                               "junction endpoints \(road.a) \(road.b) → \(w.head(end))")
                        var good=true,last:Float = -1
                        for step in turn.line {
                            if !(step.s>last && step.p.x.isFinite && step.p.y.isFinite && length(step.f)>0.98) {good=false}
                            samples+=1;last=step.s
                        }
                        expect(good,"continuous turn at \(w.head(ref)) → \(w.head(end))")
                        junctions+=1
                    }
                }
            }
        }
        print("\(junctions) junction paths • \(samples) poses • greatest endpoint error \(maxOffset) m")
        zebras(c,expect)
        print("\(checks) traffic checks • \(failed) failed")
        if failed != 0 {exit(1)}
    }


    // Cross both lanes at Kit's, but merge directly on the left at Glasgow.
    static func exits(_ c:Catalog,_ left:Bool,_ expect:(Bool,String)->Void) {
        let w=c.world
        let p=c.site(left ? Lift.line[3].finish : Lift.line[1].start).p,station=w.progress(p),index=w.main.index(station)
        let lane=w.main.lanes[index],road=w.roads[lane.id],local=station-w.main.starts[index]
        func traffic(_ reverse:Bool,_ gap:Float,_ speed:Float,_ model:Vehicle,_ g:Game)->Traffic {
            let ref=reverse ? lane.flipped:lane
            let at=reverse ? road.meters-local-gap : local-gap
            let pose=g.carSample(ref,at)
            return Traffic(ref:ref,s:at,speed:speed,wanted:1,p:pose.p,yaw:yawOf(pose.f),model:model,color:0,lane:0)
        }
        let conditions:[(String,Bool,[(Bool,Float,Float,Vehicle)])]=[
            ("empty",false,[]),
            ("right",false,[(true,43,19,.rally)]),
            ("left",false,[(false,44,22,.van)]),
            ("two directions",false,[(true,43,19,.taxi),(false,80,24,.coupe)]),
            ("wet",true,[(true,43,19,.van),(false,85,20,.classic)])
        ]
        for (name,wet,vehicles) in conditions {
            let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/KitProbe")))
            g.automatic=false;g.showIntro=0;g.weather = .fixed
            if wet {g.state.wet=0.74;g.state.precipitation=0.56}
            let pilot=RoadTest(g,part:"keepers")
            let legs=pilot.actions.compactMap { action -> Trail? in
                if case .drive(let trail)=action,trail.title==(left ? "Joss":"Kit") {return trail}
                return nil
            }
            guard let kit=left ? legs.first:legs.last,kit.path.count>55 else {expect(false,"Missing departure from the garage");continue}
            let start=kit.path[2]
            g.enter(Parked(id:0,p:start,yaw:yawOf(road.sample(local).f),model:.hatch,color:0))
            g.crowdClock=600
            g.traffic=vehicles.map{traffic($0.0,$0.1,$0.2,$0.3,g)}
            pilot.actions=[.drive(kit)]
            var stopped=0,firstMotion:Int?,clearance=Float.infinity,drift:Float=0
            while !pilot.finished && pilot.issue==nil && pilot.frames<1300 && pilot.point<55 {
                let input=pilot.tick(g)
                if input.brake && abs(g.state.speed)<0.05 && firstMotion==nil {
                    stopped+=1
                    drift=max(drift,distance(g.state.pos,start))
                }
                g.step(1/60,input)
                if firstMotion==nil && g.state.speed>1 {firstMotion=pilot.frames}
                if let shell=g.state.car?.box {
                    for car in g.traffic {clearance=min(clearance,-shell.penetration(car.box))}
                }
            }
            let hit=w.nearest(g.state.pos,extended:true)
            let clear = pilot.point>=55 && hit.side < -1.0 && g.state.contacts==0 && pilot.issue==nil
                && (vehicles.isEmpty ? stopped==0:((left || stopped>20) && drift<0.05 && clearance>0.35))
            expect(clear,(left ? "Near":"Far")+" side merge from the garage • "+name)
        }
    }

    // Place a fixed coupe at the roundabout exit to ensure that shifting
    // traffic timing alone cannot hide a wide turn into the opposite lane.
    static func busExit(_ c:Catalog,_ expect:(Bool,String)->Void) {
        let w=c.world,start=c.steel.stops[1],end=c.steel.stops[4]
        let ref=LaneRef(id:end.lane.id,reverse: !end.lane.reverse)
        let arm=w.roads[ref.id]
        for wet in [false,true] {
            for delta:Float in [-2,0,2] {
                let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/Probe")))
                g.automatic=false;g.routeEnabled=false;g.showIntro=0;g.weather = .fixed
                if wet {g.state.wet=0.74;g.state.precipitation=0.56}
                let pilot=RoadTest(g,part:"intro")
                let bus=Parked(id:474,p:start.dock,yaw:start.yaw,model:.wren,color:0)
                g.enter(bus)
                g.crowdClock=600
                let s=arm.meters-9.34+delta
                let pose=g.carSample(ref,s)
                let coupe=Traffic(ref:ref,s:s,speed:0,wanted:0,p:pose.p,yaw:yawOf(pose.f),model:.coupe,color:0,lane:0,stun:600)
                g.traffic=[coupe]
                pilot.actions=[.drive(Trail.duty(g,start,end,false))]
                var margin=Float.infinity
                while !pilot.finished && pilot.issue==nil && pilot.frames<3200 {
                    let input=pilot.tick(g)
                    g.step(1/60,input)
                    if let box=g.state.car?.box {margin=min(margin,-box.penetration(coupe.box))}
                }
                let fit=KerbFit(end,g.state)
                let still=distance(coupe.p,g.traffic.first?.p ?? .zero)<0.01
                expect(pilot.finished && pilot.issue==nil && g.state.contacts==0 && fit.neat && still && margin>0.5,
                       "Crown Works • "+(wet ? "wet":"dry")+" • coupe clearance "+String(margin))
            }
        }
    }

    // No fixtures for full journeys. Only the traffic seed and save
    // directory differ. Exercise the same inputs as packaged --verify.
    static func trip(_ c:Catalog,_ seed:Int) {
        let url=URL(fileURLWithPath:"Build/TrafficProfiles/\(seed)",isDirectory:true)
        let g=Game(c,SaveBank(url))
        g.automatic=false;g.random=RNG(seed)
        g.step(1/60,Control())
        let driver=RoadTest(g)
        var cars=0,stopped=0
        let verbose=CommandLine.arguments.contains("--details")
        func report(_ text:String) {
            if verbose {print(String(format:"%08.2f",driver.elapsed),text)}
        }
        driver.onEvent={report($0)}
        g.event={text in
            if text.hasPrefix("car conflict") {cars+=1}
            report(text)
        }
        while !driver.finished && driver.issue==nil && driver.frames<210000 {
            let input=driver.tick(g)
            if driver.finished || driver.issue != nil {break}
            g.step(1/60,input)
            if g.state.driving && abs(g.state.speed)<0.4 {stopped+=1}
            if verbose && driver.frames%15==0 && g.state.driving {
                let p=g.state.pos,hit=g.world.nearest(p)
                let visible=g.traffic.filter{distance($0.p,p)<55}.map{ ai in
                    let r=c.world.roads[ai.ref.id]
                    let turn=ai.turn.map{c.world.tail($0.from)+"-"+c.world.head($0.from)+"-"+c.world.head($0.to)+($0.yields ? "Y":"")} ?? ""
                    return String(format:"%@ %@ %.0fº l%d %.1f m/s @%.1f (%.1f, %.1f) wait %.1f",c.world.tail(ai.ref),turn,ai.yaw*180/pi,ai.lane,ai.speed,r.meters-ai.s,ai.p.x,ai.p.y,ai.wait)
                }
                let walkers=g.people.filter{$0.kerb != nil && distance($0.p,p)<50}.map{String(format:"ped %d (%.1f %.1f) d%.1f wait %.1f",$0.ref.id,$0.p.x,$0.p.y,distance($0.p,p),$0.kerb?.wait ?? 0)}
                let zebra=c.zebras[hit.id].map{String(format:"z%d %.1f %.1f %@",$0.id,$0.p.x,$0.p.y,g.claimed($0) ? "CLAIM":"")} ?? ""
                report(String(format:"%.2f %.2f %.1f m/s %.1f gas %.2f side %d cops ",p.x,p.y,g.state.speed,input.gas,hit.side,g.state.law.cops.count)+zebra+" "+(walkers+visible).joined(separator:" | "))
            }
        }
        let s=g.state
        // Paired regression for opposite approach speeds at Bodmin.
        // Patrol contact is recorded separately during the escape.
        let cleanPass=(seed != 287 && seed != 462) || cars==0
        if !cleanPass {report("Civilian collision on the Bodmin overtake run")}
        let complete=cleanPass && driver.finished && driver.reloaded && s.reached && s.escapes>=1 &&
            [0,1,7].allSatisfy{s.done.contains($0)} && distance(s.pos,c.world.nodes["head"]!)<16
        let hp=Int(s.parked.first{$0.id==0}?.hp ?? 0)
        print("\(seed),\(driver.frames),\(cars),\(s.contacts),\(stopped),\(hp),\(s.escapes),\(complete && driver.issue==nil ? "PASS":"FAIL")")
        if !complete || driver.issue != nil {print(driver.issue ?? driver.diagnostic);exit(1)}
    }
}
