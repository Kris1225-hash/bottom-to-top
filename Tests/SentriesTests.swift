import Foundation
import simd

enum SentriesTests {
    static func run(_ c:Catalog)throws {
        var failures=0,runs=0
        func check(_ ok:Bool,_ why:String) {
            runs+=1
            if !ok {failures+=1}
            print((ok ? "ok    ":"FAIL  ")+why)
        }
        let save=SaveBank(URL(fileURLWithPath:"Build/SentriesFixture"))
        let g=Game(c,save)
        let dt:Float=1/60

        func reset(_ point:V2,_ support:MultiStorey.Support?,level:Int=0,driver:Bool=false) {
            g.fresh();g.automatic=false;g.routeEnabled=false;g.crowdClock=900
            g.traffic=[];g.people=[]
            if driver {g.enter(Parked(id:9176,p:point,yaw:0,model:.cairn,color:0x253c56,storey:support))}
            g.state.pos=point;g.state.storey=support
            if level>0 {g.wanted(level,"Fixture alarm")}
        }

        for post in MeridianSentries.posts {
            let gate=post.portal
            let into=MeridianSentries.inward(gate),behind=MeridianSentries.side(gate)
            let house=MultiStorey.opening(gate)
            let name=gate.rawValue
            let incoming=post.sample(post.turnAt-35)
            let road=c.world.nearest(incoming.p)
            check(road.id>=0 && c.world.roads[road.id].code==(gate == .east ? "V8":"H6") &&
                  abs(abs(road.side)-Surface.urban.lane)<0.15,"\(name) response enters from the real left-hand lane")
            let clear=(0...340).allSatisfy { i in
                let sample=post.sample(post.stop.s*Float(i)/340)
                let box=OBB(sample.p,V2(Vehicle.patrol.width,Vehicle.patrol.length),yawOf(sample.f))
                return !MeridianSentries.enters(box) && c.clearForFoot(sample.p,1)
            }
            check(clear && MultiStorey.apron(gate).contains(post.stop.p),"\(name) turnout follows clear exterior pavement")
            let held=OBB(post.stop.p,V2(Vehicle.patrol.width,Vehicle.patrol.length),yawOf(post.stop.f))
            let leaving=Vehicle.cairn
            let receiving=held.p+behind*6.06
            let pass=OBB(receiving,V2(leaving.width,leaving.length),yawOf(-into))
            check(abs(held.local(pass.p).x)-held.half.x-pass.half.x>3.5 &&
                  MultiStorey.apron(gate).contains(receiving),
                  "\(name) guard leaves a separate full-width outward lane")

            let cop=Police(p:MultiStorey.roadLip(gate)-into*2,yaw:yawOf(into),speed:0)
            let inner=house+into*3.4
            check(g.patrolView(cop,inner,2,storey:.deck(0)),"\(name) opening permits a real line of sight into the throat")
            check(!g.patrolView(cop,inner,2,storey:.deck(1)) &&
                  !g.patrolView(cop,inner,2,storey:.deck(2)),
                  "\(name) patrol view stops at the upper wall and does not see an overlapping deck")
            let wrong=inner+behind*8.5
            check(!g.patrolView(cop,wrong,2,storey:.deck(0)),"\(name) wall occludes ground-level figures beside the opening")
            let mouth=house-into*4.5
            check(MeridianSentries.covers(TracePoint(p:mouth,yaw:yawOf(into),storey:.apron(gate))) &&
                  !MeridianSentries.covers(TracePoint(p:mouth,yaw:yawOf(-into),storey:.apron(gate))),
                  "\(name) guard order follows the last reported direction, not a hidden car")

            // Follow a real solved path through the occupied threshold.
            var pose=MultiStorey.Pose(p:house+into*3.35+behind*3.03,support:.deck(0))
            let body=MultiStorey.Body.vehicle(width:leaving.width,length:leaving.length,height:leaving.height,yaw:yawOf(-into))
            var full=true
            for _ in 0..<118 {
                let next=MultiStorey.step(pose,toward:pose.p-into*0.26,body:body)
                full = full && next.reached && body.box(next.pose.p).penetration(held)<0
                pose=next.pose
            }
            check(full && pose.support == .outside,"\(name) real garage solver clears the car parked on the inbound half")
        }

        let centre=MultiStorey.at(1.4,8)
        let top=MultiStorey.level(2),bottom=MultiStorey.level(0)
        let air=Kite(base:v3(centre+V2(0,-2),top+49),velocity:.zero,yaw:0,focus:v3(centre,top+1.3),age:2.5)
        check(air.sees(c,v3(centre,top+1.3)),"the kite sees the exposed roof")
        for n in [0,1] {
            var craft=air
            craft.focus=v3(centre,MultiStorey.level(n)+1.3)
            check(!craft.sees(c,craft.focus),"the kite cannot light a car through the concrete above deck \(n)")
        }
        let reported=TracePoint(p:centre,yaw:0,storey:.deck(2))
        let inbound=Kite.inbound(c,reported)
        check(abs(inbound.focus.y-top)<0.01 &&
              abs(MeridianSentries.reportHeight(c,centre+V2(0.8,1.4),reported)-top)<0.01,
              "the flight and beam inherit the deck elevation on a roof report")
        var ledger=Law()
        ledger.sighting(centre,0,0,storey:.deck(0))
        ledger.sighting(centre,0,0,storey:.deck(2))
        let watch=MeridianSentries.post(.east).stop
        ledger.cops=[Police(p:watch.p,yaw:yawOf(watch.f),speed:0,sentry:.east,reserveSentry:true)]
        let bytes=try JSONEncoder().encode(ledger)
        let restored=try JSONDecoder().decode(Law.self,from:bytes)
        check(restored.report?.storey == .deck(2) && restored.path.count==2 && restored.path.first?.storey == .deck(0),
              "vertically stacked rumours survive normal save coding without collapsing to one point")
        let old=try JSONDecoder().decode(TracePoint.self,from:Data("{\"p\":[3,4],\"yaw\":0}".utf8))
        check(old.storey==nil && restored.cops.first?.sentry == .east && restored.cops.first?.reserveSentry==true,
              "old reports retain ordinary coordinates and new gate duties round-trip")
        reset(centre,.deck(2),level:3,driver:true)
        var roofLaw=g.state.law
        roofLaw.elapsed=3;roofLaw.seen=false;roofLaw.getaway?.kite=air
        let roofPause=g.airSearch(&roofLaw,dt)
        check(roofPause>0 && roofLaw.getaway?.kite?.onBeam==true,
              "the real free-roam search expends beam time on a reported roof car")
        g.state.storey = .deck(1)
        var coverLaw=g.state.law
        coverLaw.elapsed=3;coverLaw.seen=false;coverLaw.getaway?.kite=air
        check(g.airSearch(&coverLaw,dt)==0 && coverLaw.getaway?.kite?.onBeam==false &&
              coverLaw.getaway?.kite?.reserve==air.reserve,
              "the same observation preserves beam time for a car beneath the slab")

        // Real dispatch, steering, arch exclusion and arrest at 60 Hz.
        // The new garage physics owns the support, so this fixture seats
        // Jo at a valid deck point before running the actual law tick.
        for level in [1,2,3] {
            reset(centre,.deck(1),level:level,driver:true)
            var reached=Set<MultiStorey.Portal>(),allAssignments=Set<MultiStorey.Portal>()
            var dry=true,first:Float?
            var neverSeen=true
            var closest=[MultiStorey.Portal:Float]()
            for tick in 0..<1040 where g.state.law.level>0 {
                g.updateLaw(dt)
                neverSeen = neverSeen && !g.state.law.seen && g.state.law.arrest==0
                for cop in g.state.law.cops {
                    dry = dry && !MeridianSentries.enters(cop.hull)
                    if let at=cop.sentry {
                        allAssignments.insert(at)
                        let post=MeridianSentries.post(at)
                        let gap=distance(cop.p,post.stop.p)
                        closest[at]=min(gap,closest[at] ?? .infinity)
                        if gap<1.1 && cop.speed<1.25 {reached.insert(at);if first==nil {first=Float(tick)*dt}}
                    }
                }
            }
            print("  alert \(level) • duties \(allAssignments.map(\.rawValue).sorted()) • closest \(closest) • first post \(first ?? -1)")
            check(reached==Set(MultiStorey.Portal.allCases),"alert \(level) physically mans both entrance posts")
            check(dry && neverSeen && g.state.pos==centre && g.state.law.level==0 && g.state.escapes==1,
                  "alert \(level) has no through-floor shove, sighting or arrest and clears normally")
        }
        for post in MeridianSentries.posts {
            let gate=post.portal,house=MultiStorey.opening(gate)
            let outward = -MeridianSentries.inward(gate),side=MeridianSentries.side(gate)
            let bay=house-outward*4+side*3.0,yaw=yawOf(outward)
            reset(bay,.deck(0),level:2,driver:true)
            g.state.yaw=yaw;g.state.car?.yaw=yaw
            g.state.law.sighting(centre,0,0,storey:.deck(1))
            g.state.law.cops=MeridianSentries.posts.map {
                Police(p:$0.stop.p,yaw:yawOf($0.stop.f),speed:0,sentry:$0.portal,reserveSentry:true)
            }
            var apron=false,exit=false,events=[String]()
            g.event={events.append($0)}
            for _ in 0..<380 where g.mode == .street {
                let gas=clamp((6.1-g.state.speed)*0.18+0.04,0,0.48)
                g.step(dt,Control(gas:gas))
                apron = apron || g.state.storey == .apron(gate)
                exit = exit || (apron && g.state.storey==nil)
                if exit {break}
            }
            g.event=nil
            print("  \(gate.rawValue) live exit • \(g.state.pos-house), \(g.state.speed) m/s, \(g.state.contacts) contacts • \(events)")
            check(apron && exit && g.mode == .street && g.state.contacts==0 && g.state.storey==nil,
                  "\(gate.rawValue) Jo drives through the outward lane of a staffed garage under normal controls")
        }

        // Full existing pursuit, without an empty dispatch slot. Two
        // specialised cars can arrive without becoming extra chasers.
        reset(centre,.deck(1),level:2,driver:true)
        g.state.law.cops=[
            Police(p:MultiStorey.at(-2.42,63),yaw:pi/2,speed:5),
            Police(p:MultiStorey.at(55,-10),yaw:pi,speed:6)
        ]
        var duty=Set<MultiStorey.Portal>(),busyClosest=[MultiStorey.Portal:Float]()
        for _ in 0..<525 {
            g.updateLaw(dt)
            for cop in g.state.law.cops where cop.sentry != nil {
                let portal=cop.sentry!
                let gap=distance(cop.p,MeridianSentries.post(portal).stop.p)
                busyClosest[portal]=min(gap,busyClosest[portal] ?? .infinity)
                if gap<1.1 && cop.speed<1.25 {
                    duty.insert(portal)
                }
            }
        }
        print("  occupied dispatch • closest \(busyClosest) • crew \(g.state.law.cops.map{($0.p-MultiStorey.centre,$0.speed,$0.sentry?.rawValue ?? "road")})")
        check(duty==Set(MultiStorey.Portal.allCases),"east and north are manned even when every pursuit slot was occupied")
        let outward=MultiStorey.roadLip(.east)+V2(20,-18)
        g.state.pos=outward;g.state.storey=nil
        g.state.law.sighting(outward,-pi/2,10)
        g.updateLaw(dt)
        check(g.state.law.cops.filter{$0.sentry==nil}.count<=2 && g.state.law.cops.contains{$0.reserveSentry==true},
              "the added local reserves hold their posts after a confirmed exit without increasing the chase quota")

        reset(centre,.deck(2),driver:false)
        let path=PavementContact.Motion(from:centre+V2(-4.7,0),to:centre,yaw:pi/2,endYaw:pi/2,model:.taxi)
        check(g.streetVehicleStop(path,includeJo:true)==nil && g.onPublicStreet==false,
              "ground vehicle cannot contact Jo on the roof")
        reset(centre,.deck(2),driver:true)
        let road=c.world.nearest(MultiStorey.roadLip(.east),extended:true)
        let walker=Walker(ref:LaneRef(id:road.id),s:road.along,p:centre,yaw:0,phase:0,pace:1.2,timer:2,
                          clothing:0,side:0,height:1)
        g.people=[walker]
        g.state.speed=15
        let desired=centre+V2(0,3.8)
        check(g.keepDriverClear(from:centre-V2(0,2.8),yaw:0,to:desired,model:.cairn)==desired &&
              g.state.speed==15 && g.people.first?.panic==0,
              "upper-deck car transfers zero collision, honk or panic to a projected walker")
        let from=MultiStorey.at(33,7),to=MultiStorey.at(31.9,7)
        check(g.keepWalkerOnFoot(from:from,to:to)==from,
              "an outside pedestrian cannot step through the wall or into the garage")
        var plover=g.state.plover
        let streetBike=MultiStorey.roadLip(.east)+V2(2,0)
        plover.stand=streetBike;plover.storey=nil
        g.state.bike=plover
        check(g.state.streetCycleObstacle(streetBike) != nil,
              "exterior actors still see a parked bicycle while Jo is upstairs")
        plover.stand=centre;plover.storey = .deck(2)
        g.state.bike=plover
        check(g.state.streetCycleObstacle(centre)==nil,"the bicycle upstairs has no phantom street footprint")
        let motion=MultiStorey.Pose(p:centre,support:.deck(2))
        check(abs((MultiStorey.height(at:motion) ?? 0)-bottom-2*MultiStorey.rise)<0.002,
              "fixture places Jo on the actual multi-storey support")

        reset(centre,.deck(2),driver:true)
        g.crowdClock=0
        var strayed=false,maxCars=0,maxWalkers=0
        for _ in 0..<2400 {
            g.updateTraffic(dt)
            maxCars=max(maxCars,g.traffic.count);maxWalkers=max(maxWalkers,g.people.count)
            strayed = strayed || g.traffic.contains{MeridianSentries.enters($0.box)} ||
                g.people.contains{MeridianSentries.enters($0.p,radius:0.30)}
        }
        print("  outside stream • \(maxCars) cars • \(maxWalkers) walkers")
        check(!strayed && maxCars>4 && maxWalkers>8 &&
              g.state.pos==centre && g.state.contacts==0,
              "busy exterior traffic and footways stream while Jo stays on the roof")
        print("\(runs) sentry checks • \(failures) failed")
        if failures>0 {throw GameError.message("Sentry fixture failed")}
    }
}
