import Foundation
import simd

// Free-roam pursuits, beyond GetawayTests, MarketTests and DisplacedTests:
// running from a patrol, where backup appears, crossing open country, a
// chase that outlives a job, and the roadblock at level three. Jo and the
// patrols are put in place by hand, then the normal 60 Hz step takes over.
//
private func tenths(_ x:Float)->String {String(format:"%.1f",x)}

private struct ChaseRig {
    let c:Catalog
    let root:URL
    let dt:Float=1/60
    var w:Network {c.world}

    func folder()->URL {root.appendingPathComponent(UUID().uuidString,isDirectory:true)}
    // A load brings the traffic back. Call this after each.
    func quiet(_ g:Game) {
        g.automatic=false;g.routeEnabled=false;g.crowdClock=600
        g.traffic=[];g.people=[]
    }
    func game()->Game {
        let g=Game(c,SaveBank(folder()))
        g.fresh();quiet(g)
        return g
    }
    // K, quit, relaunch, L. SaveBank falls back to a .bak without a word, so
    // use an empty folder.
    func reopened(_ g:Game)throws->Game {
        let bank=SaveBank(folder())
        try bank.save(g.state,g.checkpoint)
        let book=try bank.load()
        let next=Game(c,bank)
        next.restore(book);quiet(next)
        return next
    }
    func tick(_ g:Game,_ count:Int) {
        for _ in 0..<count where g.mode == .street {g.step(dt,Control())}
    }
    func walk(_ g:Game,_ p:V2) {
        g.state.pos=p;g.state.velocity = .zero;g.refresh()
    }
    func park(_ g:Game,_ p:V2,_ yaw:Float) {
        g.state.pos=p;g.state.yaw=yaw
        g.state.car?.p=p;g.state.car?.yaw=yaw
        g.state.speed=0;g.state.slide=0;g.state.steer=0;g.state.velocity = .zero
        g.refresh()
    }
    func car(_ id:Int,_ model:Vehicle,_ p:V2,_ f:V2)->Parked {
        Parked(id:id,p:p,yaw:yawOf(f),model:model,color:model.paint)
    }
    // One patrol on Jo and no more on the way.
    func tail(_ g:Game,_ p:V2,_ f:V2,_ speed:Float) {
        g.state.law.cops=[Police(p:p,yaw:yawOf(f),speed:speed)]
        g.state.law.spawn=600
    }
    // Jo driving along a road at a steady speed. A patrol only sees a
    // position, a heading and a speed, so this stands in for the steering.
    func cruise(_ g:Game,_ road:Road,_ s:Float,_ speed:Float,_ across:(Float)->Float) {
        let a=road.sample(s,offset:across(s)).p
        let b=road.sample(s+0.6,offset:across(s+0.6)).p
        g.state.pos=a;g.state.yaw=yawOf(b-a);g.state.speed=speed
        g.state.slide=0;g.state.steer=0;g.state.velocity = .zero
        g.step(dt,Control())
    }
    // How long Jo has before a patrol that has just appeared in front of
    // them arrives. Nil if it's behind, off to one side or out of sight.
    func warning(_ g:Game,_ cop:Police)->(metres:Float,seconds:Float)? {
        let d=cop.p-g.state.pos,metres=length(d),f=unit(d)
        guard dot(g.state.direction,f)>0.7,c.clear(g.state.pos,cop.p) else {return nil}
        let closing=g.state.speed*dot(g.state.direction,f)-cop.speed*dot(dir(cop.yaw),f)
        return (metres,metres/max(closing,0.1))
    }

    // An empty stretch of country road: nothing parked or built by the lane,
    // and a clear view of the next 58 m from every point.
    func stretch(_ g:Game,_ metres:Float)->(road:Road,from:Float)? {
        func empty(_ road:Road,_ from:Float)->Bool {
            let lane = -road.style.lane
            let mid=road.sample(from+metres*0.5,offset:lane).p
            let cars=g.state.parked.filter {distance_squared($0.p,mid)<sq(metres)}
            for s in stride(from:from-38,through:from+metres,by:4) {
                let p=road.sample(s,offset:lane).p
                if w.nearest(p).id != road.id || g.floorHazard(p) || !c.clearForFoot(p,1.6) {return false}
                if cars.contains(where:{$0.box.distanceTo(p)<3}) {return false}
            }
            for s in stride(from:from,through:from+metres-58,by:8) {
                let p=road.sample(s,offset:lane).p,next=road.sample(s+58,offset:lane).p
                if !c.clear(p,next) {return false}
            }
            return true
        }
        for road in w.roads where road.style == .primary || road.style == .lane {
            let start=road.points[0].p
            guard start.x > -3500,start.y>1200,start.y<30000 else {continue}
            for from in stride(from:Float(40),to:road.meters-metres-10,by:60) where empty(road,from) {
                return (road,from)
            }
        }
        return nil
    }

    // A straight run over open country with no road, wall, tree or water on
    // it, a clear view, and the nearest road a long way off.
    func openGround(_ g:Game,_ metres:Float)->(p:V2,f:V2)? {
        let steps=Int(metres/2)
        func clear(_ a:V2,_ f:V2)->Bool {
            for k in 0...steps {
                let q=a+f*(Float(k)*2)
                if w.nearest(q).id>=0 || g.floorHazard(q) || w.floorY(q)<1 || !c.clearForFoot(q,2) {return false}
            }
            for k in 0...steps {
                let q=a+f*(Float(k)*2)
                if length_squared(c.countryCollision(q,2))>0 {return false}
            }
            for s in stride(from:Float(0),through:metres-46,by:8) {
                let q=a+f*s
                if !c.clear(q,q+f*46) || !c.clear(q,q+f*23) {return false}
            }
            return w.nearest(a+f*(metres*0.5),extended:true).dist>130
        }
        // Field boundaries run about 72 degrees east of north, so start with
        // headings that stay inside one field.
        for y in stride(from:Float(4500),through:30000,by:130) {
            for x:Float in [-820,-640,-480,-340,340,480,640,820] {
                let a=V2(w.centerX(y)+x,y)
                for yaw:Float in [1.26,1.05,1.47,0.25,2.3] {
                    let f=dir(yaw)
                    if clear(a,f) {return (a,f)}
                }
            }
        }
        return nil
    }

    // On the start line of job 2 in the Marten, as in Jobs.swift.
    func race(_ g:Game)->Bool {
        let line=w.sample(w.main,w.progress(c.site("dash").p))
        g.state.parked.removeAll {$0.id==0 || distance_squared($0.p,line.p)<16}
        g.state.parked.append(car(0,.rally,line.p,line.f))
        g.state.pos=line.p
        g.toggleVehicle();g.action();g.action()
        return g.state.job?.id==2 && g.mode == .street
    }
    // F beside slow traffic, on the first trunk road where the driver has
    // room to get out.
    func steal(_ g:Game)->Bool {
        for road in w.roads where road.trunk && road.meters>160 && [.lane,.primary,.urban].contains(road.style) {
            let s=road.meters*0.5
            let at=road.sample(s,offset:-road.style.lane),r=right(at.f)
            guard at.p.y>350,w.nearest(at.p).id==road.id else {continue}
            g.traffic=[Traffic(ref:LaneRef(id:road.id),s:s,speed:2.5,wanted:0.94,p:at.p,yaw:yawOf(at.f),
                               model:.hatch,color:Vehicle.hatch.paint,lane:0)]
            walk(g,at.p+r*2.42+at.f*0.51)
            g.state.yaw=yawOf(-r)
            guard g.nearbyCar==nil else {continue}
            g.toggleVehicle()
            if g.state.driving {return true}
        }
        g.traffic=[]
        return false
    }

    // Level three on a long trunk road. Jo is 106 m along it in the given
    // car with two patrols behind. Control decides where the roadblock goes.
    func roadblock(_ g:Game,_ model:Vehicle)->(road:Road,at:Float)? {
        for road in w.roads where road.trunk && road.meters>420 && [.primary,.lane,.urban].contains(road.style) {
            let lane = -road.style.lane
            let jo=road.sample(106,offset:lane)
            guard jo.p.y>350 else {continue}
            g.enter(car(17400,model,jo.p,jo.f))
            g.state.law=Law()
            g.wanted(3,"Dangerous driving")
            var law=g.state.law
            for s:Float in [78,51] {
                let back=road.sample(s,offset:lane)
                law.cops.append(Police(p:back.p,yaw:yawOf(back.f),speed:18))
            }
            guard g.deployRoadblock(&law,TracePoint(p:jo.p,yaw:yawOf(jo.f))),
                  let p=law.getaway?.roadblock,w.nearest(p).id==road.id else {continue}
            law.spawn=600
            g.state.law=law
            return (road,w.nearest(p).along)
        }
        return nil
    }
    // Is there a straight line past the block for the widest thing Jo can
    // drive? The motorway has a barrier down the middle.
    func wayPast(_ g:Game,_ road:Road,_ block:Police)->Bool {
        let s=w.nearest(block.p).along
        let half=road.style.width*0.5,side=Vehicle.wren.width*0.5+0.05
        let last=road.style == .motorway ? -0.3-side:half-side
        let cars=g.state.parked.filter {distance_squared($0.p,block.p)<sq(20)}
        func open(_ q:V2)->Bool {
            block.hull.distanceTo(q)>=side && c.clearForFoot(q,side) && !g.floorHazard(q) &&
            !cars.contains(where:{$0.box.distanceTo(q)<side})
        }
        for x in stride(from:side-half,through:last,by:0.2) {
            var through=true
            for z in stride(from:Float(-9),through:9,by:1.5) where through {
                through=open(road.sample(s+z,offset:x).p)
            }
            if through {return true}
        }
        return false
    }
}

extension Jobs {
    static func chaseEdgeTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let root=FileManager.default.temporaryDirectory
            .appendingPathComponent("HardShoulderChase-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:root)}
        let rig=ChaseRig(c:c,root:root)
        chaseOnFoot(rig,check)
        chaseBackup(rig,check)
        chaseCorners(rig,check)
        chaseCountry(rig,check)
        chaseAfterJob(rig,check)
        chaseAdvice(rig,check)
        chaseActivities(rig,check)
        try chaseRoadblock(rig,check)
    }

    // Jo is on foot in the road with a patrol 10 m behind. The pause menu
    // says the police can arrest them if they hold still.
    private static func chaseOnFoot(_ rig:ChaseRig,_ check:(Bool,String)->Void) {
        guard let (road,from)=rig.stretch(rig.game(),150) else {
            check(false,"chase fixture: 150 m of empty country road");return
        }
        let lane = -road.style.lane
        func chased()->Game {
            let g=rig.game()
            let at=road.sample(from,offset:lane),back=road.sample(from-10,offset:lane)
            rig.walk(g,at.p);g.state.yaw=yawOf(at.f)
            g.wanted(1,"Dangerous driving")
            rig.tail(g,back.p,back.f,8)
            return g
        }
        let still=chased()
        rig.tick(still,600)
        check(still.mode == .busted,"a patrol arrests Jo if they stand still in the road")

        let runner=chased()
        var along=from,metres:Float=0,seconds:Float=0,hold:Float=0
        while runner.mode == .street && seconds<11 {
            let p=runner.state.pos,hit=rig.w.nearest(p)
            if hit.id==road.id {along=hit.along}
            let aim=road.sample(along+6,offset:lane).p
            runner.step(rig.dt,Control(run:true,movement:unit(aim-p)))
            metres+=distance(p,runner.state.pos)
            seconds+=rig.dt
            hold=max(hold,runner.state.law.arrest)
        }
        guard metres>seconds*6.5 else {
            check(false,"chase fixture: nothing in the way of Jo's run");return
        }
        let end=runner.mode == .busted ? "arrested after \(Int(metres)) m":"arrest timer at \(tenths(hold)) s"
        check(runner.mode == .street && hold<1,"Jo isn't arrested while sprinting flat out (\(end))")
    }

    // A patrol that appears in front of Jo should leave them two seconds to
    // react. Try every town street in both directions, then a second unit
    // out on the open road.
    private static func chaseBackup(_ rig:ChaseRig,_ check:(Bool,String)->Void) {
        let g=rig.game()
        g.enter(rig.car(17200,.hatch,g.state.pos,V2(0,1)))
        var spots=0,ahead=0,worst=(metres:Float.infinity,seconds:Float.infinity)
        for road in rig.w.roads where road.style == .urban || road.style == .avenue {
            for s in stride(from:Float(12),to:road.meters-12,by:24) {
                for reverse in [false,true] {
                    let at=road.sample(s,reverse:reverse,offset:-road.style.lane)
                    g.state.pos=at.p;g.state.yaw=yawOf(at.f);g.state.speed=14
                    g.state.law=Law()
                    g.wanted(1,"Dangerous driving")
                    g.updateLaw(rig.dt)
                    guard let cop=g.state.law.cops.first else {continue}
                    spots+=1
                    guard let notice=rig.warning(g,cop),notice.seconds<2 else {continue}
                    ahead+=1
                    if notice.seconds<worst.seconds {worst=notice}
                }
            }
        }
        guard spots>50 else {check(false,"chase fixture: patrols answer calls in town");return}
        var detail="\(spots) places tried"
        if ahead>0 {detail="it does in \(ahead) of \(spots) places, at worst \(Int(worst.metres)) m and \(tenths(worst.seconds)) s away"}
        check(ahead==0,"the first patrol in town doesn't appear right in front of Jo (\(detail))")

        guard let (road,from)=rig.stretch(rig.game(),150) else {
            check(false,"chase fixture: 150 m of empty country road");return
        }
        let fast=rig.game(),start=road.sample(from,offset:-road.style.lane)
        fast.enter(rig.car(17201,.hatch,start.p,start.f))
        fast.state.speed=26
        fast.wanted(2,"Dangerous driving")
        var s=from,known=0,front="out of the way"
        var fair=true
        for _ in 0..<200 where fast.mode == .street {
            rig.cruise(fast,road,s,26) {_ in -road.style.lane}
            s+=26*rig.dt
            let cops=fast.state.law.cops
            if cops.count>known,let cop=cops.last,let notice=rig.warning(fast,cop),notice.seconds<2 {
                fair=false
                front="\(Int(notice.metres)) m ahead in Jo's lane, \(tenths(notice.seconds)) s away"
            }
            known=cops.count
        }
        guard known==2 else {check(false,"chase fixture: a second patrol joins at level two");return}
        check(fair,"the second patrol doesn't appear right in front of Jo (\(front))")
    }

    // Tight turns in town, taken at 27 mph with a patrol 14 m behind. Only
    // corners with room for Jo's car all the way round count.
    private static func chaseCorners(_ rig:ChaseRig,_ check:(Bool,String)->Void) {
        let w=rig.w,speed:Float=12,streets:[Surface]=[.urban,.avenue,.primary,.lane]
        var corners=0,lost=0
        for key in w.links.keys.sorted() {
            guard let node=w.nodes[key],w.town(node) != nil,let arms=w.links[key] else {continue}
            for near in arms {
                for far in arms where far.id != near.id && corners<60 {
                    let a=w.roads[near.id],b=w.roads[far.id],entry=near.flipped
                    guard streets.contains(a.style),streets.contains(b.style),a.meters>70,b.meters>60 else {continue}
                    let arriving=a.sample(a.meters,reverse:entry.reverse).f
                    let leaving=b.sample(0,reverse:far.reverse).f
                    guard abs(dot(arriving,leaving))<0.5 else {continue}
                    // Metres before the junction are negative.
                    func line(_ s:Float)->V2 {
                        if s<0 {return a.sample(a.meters+s,reverse:entry.reverse,offset:-a.style.lane).p}
                        return b.sample(s,reverse:far.reverse,offset:-b.style.lane).p
                    }
                    var run=[(p:V2,f:V2)](),p=line(-50)
                    for k in 0..<480 {
                        let f=unit(line(Float(k)*speed*rig.dt-43)-p)
                        run.append((p:p,f:f))
                        p+=f*(speed*rig.dt)
                    }
                    guard run.allSatisfy({rig.c.clearForFoot($0.p,1.3)}) else {continue}
                    let g=rig.game(),back=line(-64)
                    g.state.parked.removeAll {distance_squared($0.p,node)<sq(110)}
                    g.enter(rig.car(17600,.hatch,run[0].p,run[0].f))
                    g.wanted(1,"Dangerous driving")
                    rig.tail(g,back,run[0].p-back,speed)
                    for at in run where g.mode == .street {
                        g.state.pos=at.p;g.state.yaw=yawOf(at.f);g.state.speed=speed
                        g.state.slide=0;g.state.steer=0;g.state.velocity = .zero
                        g.step(rig.dt,Control())
                        g.state.car?.hp=100
                    }
                    corners+=1
                    let gap=g.state.law.cops.first.map {distance($0.p,g.state.pos)} ?? 999
                    if gap>30 {lost+=1}
                }
            }
        }
        guard corners>10 else {check(false,"chase fixture: tight corners in town");return}
        check(lost*5<=corners,"a patrol 14 m behind Jo follows them round a tight corner in town (lost them at \(lost) of \(corners))")
    }

    // Leaving the road. Jo's own car slows down on grass.
    private static func chaseCountry(_ rig:ChaseRig,_ check:(Bool,String)->Void) {
        guard let (a,f)=rig.openGround(rig.game(),104) else {
            check(false,"chase fixture: 104 m of open ground well away from the roads");return
        }
        let g=rig.game()
        g.enter(rig.car(17300,.hatch,a+f*45,f))
        g.state.speed=18
        g.wanted(3,"Dangerous driving")
        rig.tail(g,a,f,18)
        var patrol:Float=0
        for _ in 0..<150 where g.mode == .street {
            g.step(rig.dt,Control(gas:1))
            if let cop=g.state.law.cops.first,rig.w.nearest(cop.p).id<0 {patrol=max(patrol,cop.speed)}
        }
        // The same field in the same Division 6, with Jo at the wheel. They
        // arrive fast and hold the throttle down.
        let own=rig.game()
        own.enter(rig.car(17301,.patrol,a,f))
        own.state.speed=40
        for _ in 0..<130 where own.mode == .street {own.step(rig.dt,Control(gas:1))}
        let best=own.state.speed
        if patrol>18 && best>18 {
            check(patrol<best+4,"grass slows a patrol as it slows the same car with Jo driving (patrol \(Int(patrol)) m/s, Jo \(Int(best)) m/s)")
        } else {check(false,"chase fixture: both cars cross the field")}

        // R in the middle of a field, with a patrol 12 m behind.
        let jo=a+f*52
        let lost=rig.game()
        lost.enter(rig.car(17302,.hatch,jo,f))
        lost.wanted(1,"Dangerous driving")
        rig.tail(lost,jo-f*12,f,0)
        rig.tick(lost,2)
        guard lost.state.law.seen else {check(false,"chase fixture: the patrol can see Jo in the field");return}
        let before=lost.state.pos
        lost.recover()
        rig.tick(lost,1)
        let moved=distance(before,lost.state.pos)
        let report=lost.state.law.report?.p ?? before
        check(moved<20 || lost.state.law.seen || distance(report,lost.state.pos)<20,
              "a roadside recovery reports the new position (moved \(Int(moved)) m, report within \(tenths(distance(report,lost.state.pos))) m)")
    }

    // Finish the race with a patrol on the way, then take a car from traffic.
    // In free roam the police get a description of it.
    private static func chaseAfterJob(_ rig:ChaseRig,_ check:(Bool,String)->Void) {
        let g=rig.game()
        guard rig.race(g) else {check(false,"chase fixture: the race starts");return}
        rig.tick(g,1)
        g.wanted(1,"Dangerous driving")
        for id in ["gateA","timing"] {
            rig.park(g,rig.c.site(id).p,g.state.yaw)
            rig.tick(g,2)
        }
        guard case .summary=g.mode else {check(false,"chase fixture: the race can be won while wanted");return}
        g.action()
        rig.tick(g,1)
        guard g.mode == .street,g.state.job==nil,g.state.law.level==1 else {
            check(false,"chase fixture: the patrol is still after Jo once the race is over");return
        }
        g.toggleVehicle()
        rig.tick(g,1)
        guard !g.state.driving,rig.steal(g),let taken=g.state.car,g.state.law.level==2 else {
            check(false,"chase fixture: Jo takes a car from slow traffic");return
        }
        check(g.state.law.getaway?.reported == .driver(taken.id,taken.model),
              "a car stolen after a job is reported, so changing cars can lose the patrol")
    }

    // Follow the HUD's advice at Coinage Market, on the same marks as
    // GetawayTests. The patrol has already seen Jo in both cars and on foot.
    private static func chaseAdvice(_ rig:ChaseRig,_ check:(Bool,String)->Void) {
        let outside=Coinage.point(4.4,9.47),hidden=Coinage.point(4.54,6.72)
        let watcher=Coinage.point(4.7,12.35),arch=Coinage.point(0.2,6.2)
        let south=V2(0,-1),coupe=rig.car(17501,.coupe,outside,south)
        let g=rig.game()
        func stand(_ p:V2) {g.state.pos=p;g.updateLaw(rig.dt)}
        g.enter(rig.car(17500,.van,outside,south))
        g.wanted(2,"Vehicle theft")
        rig.tail(g,watcher,south,0)
        stand(outside)
        g.state.car=nil;stand(outside)
        g.enter(coupe);stand(outside)
        let known=g.state.law.seen && g.state.law.getaway?.reported == .driver(coupe.id,.coupe)
        stand(hidden)
        guard known,!g.state.law.seen,let advice=g.state.law.getaway?.hint else {
            check(false,"chase fixture: the patrol sees Jo change cars, then loses them");return
        }
        g.state.car=nil;stand(hidden)
        stand(arch)
        check(!(advice.contains("foot") && g.state.law.seen),
              "the hint avoids a disguise already seen by the patrol (\"\(advice)\")")
    }

    // Everything else that starts with E makes Jo lose the patrol first.
    private static func chaseActivities(_ rig:ChaseRig,_ check:(Bool,String)->Void) {
        var opened=[String]()
        for site in rig.c.markers where site.id != Redway.finish {
            let g=rig.game()
            rig.walk(g,site.p)
            g.wanted(1,"Dangerous driving")
            g.action()
            let s=g.state
            let busy=s.projecting || s.atDeck || s.atOche || s.atScope || s.aboard
            if g.mode != .street || busy || s.job != nil || s.trial != nil || s.ride != nil {opened.append(site.id)}
        }
        let list=opened.isEmpty ? "":" (opened: "+opened.prefix(5).joined(separator:", ")+")"
        check(opened.isEmpty,"E starts no job, crossing or game while Jo is wanted"+list)

        func projector(_ hot:Bool)->Bool {
            let g=rig.game()
            g.state.done.append(Redway.job);g.state.prints=1
            rig.walk(g,Redway.console)
            if hot {g.wanted(1,"Dangerous driving")}
            g.action()
            return g.state.projecting
        }
        guard projector(false) else {check(false,"chase fixture: E replays a film at the courtyard");return}
        check(!projector(true),"the courtyard projector waits until Jo has lost the patrol")
    }

    // The marked roadblock at level three: room to pass, a crash into it, and
    // K and L with it still ahead.
    private static func chaseRoadblock(_ rig:ChaseRig,_ check:(Bool,String)->Void)throws {
        let w=rig.w
        let atlas=rig.game()
        var placed=0,shut=[String]()
        for road in w.roads where !road.ring && road.style != .trail && road.meters>170 {
            for s in stride(from:Float(30),to:road.meters-100,by:110) {
                let at=road.sample(s,offset:-road.style.lane)
                atlas.state.pos=at.p
                var law=Law()
                law.level=3
                law.getaway=Getaway(reported:.driver(17400,.hatch))
                for gap:Float in [28,55] {
                    law.cops.append(Police(p:at.p-at.f*gap,yaw:yawOf(at.f),speed:18))
                }
                guard atlas.deployRoadblock(&law,TracePoint(p:at.p,yaw:yawOf(at.f))),
                      let block=law.cops.first,w.nearest(block.p).id==road.id else {continue}
                placed+=1
                if !rig.wayPast(atlas,road,block) {shut.append("\(road.code) at \(Int(s)) m")}
            }
        }
        let list=shut.isEmpty ? "\(placed) placed":"\(shut.count) of \(placed) shut the road: "+shut.prefix(4).joined(separator:", ")
        check(placed>20 && shut.isEmpty,"a roadblock always leaves room for a Wren ("+list+")")

        var stuck=[String]()
        for model in Vehicle.allCases {
            let g=rig.game()
            guard let (road,at)=rig.roadblock(g,model) else {
                check(false,"chase fixture: a roadblock on a long trunk road");return
            }
            let block=g.state.law.cops[0]
            g.state.law.cops=[block]
            let from=road.sample(at-45,offset:-road.style.lane).p
            rig.park(g,from,yawOf(block.p-from))
            g.state.speed=model.maxSpeed*0.8
            for _ in 0..<240 where g.mode == .street && g.state.contacts==0 {g.step(rig.dt,Control(gas:1))}
            let hit=g.state.contacts>0,crash=g.state.pos
            for _ in 0..<110 where g.mode == .street {g.step(rig.dt,Control(gas:-1))}
            let hull=OBB(g.state.pos,V2(model.width,model.length),g.state.yaw)
            let free=g.mode == .street && hull.penetration(block.hull)<0 && distance(crash,g.state.pos)>2
            if !hit || !free {stuck.append(model.name)}
        }
        let names=stuck.isEmpty ? "":" (not "+stuck.joined(separator:", ")+")"
        check(stuck.isEmpty,"every car can hit a roadblock and back away before the arrest"+names)

        // Move over in good time, pass the block and pull back in. Save with
        // it still ahead, then drive the same line from the reloaded game.
        let g=rig.game()
        guard let (road,at)=rig.roadblock(g,.hatch) else {
            check(false,"chase fixture: a roadblock on a long trunk road");return
        }
        let lane=road.style.lane,open=(road.style.width*0.5+2.6-lane)*0.5
        let mark=road.sample(at)
        func across(_ s:Float)->Float {
            mix(-lane,open,ease(at-54,at-18,s)*(1-ease(at+18,at+54,s)))
        }
        func pass(_ g:Game,_ from:Float,_ to:Float) {
            var s=from
            while s<to && g.mode == .street {
                rig.cruise(g,road,s,20,across)
                g.state.car?.hp=100
                s+=20*rig.dt
            }
        }
        pass(g,106,136)
        let loaded=try rig.reopened(g)
        pass(g,136,at+125)
        pass(loaded,136,at+125)
        let a=g.state.law,b=loaded.state.law
        let apart=zip(a.cops,b.cops).map {distance($0.p,$1.p)}.max() ?? 0
        let same=g.mode == .street && loaded.mode == .street && a.level==3 && b.level==3 && a.cops.count==b.cops.count
        check(same && apart<0.3 && a.getaway?.roadblock != nil && a.getaway?.roadblock==b.getaway?.roadblock &&
              a.getaway?.reported==b.getaway?.reported,"K and L in front of a roadblock resume the same chase")
        let past=a.cops.filter {$0.p != a.getaway?.roadblock && dot($0.p-mark.p,mark.f)>6}.count
        check(past==2,"both patrols follow Jo past their own roadblock (\(past) of 2 did)")
    }
}
