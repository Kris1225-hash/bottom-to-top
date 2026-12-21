import Foundation
import simd

enum PavementContactTests {
    static func run(_ c:Catalog) {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/PavementContact",isDirectory:true)))
        var failed=0
        var passed=0
        func check(_ ok:Bool,_ label:String) {
            if ok {print("ok   "+label);passed+=1}
            else {print("FAIL "+label);failed+=1}
        }
        let dt:Float=1/30
        let jr=PavementContact.joRadius
        let wr=PavementContact.walkerRadius
        let hull=OBB(.zero,V2(2,4),0)
        let wall=PavementContact.Obstacle.vehicle(hull)
        let rush=PavementContact.step(from:V2(0,-12),to:V2(0,12),radius:jr,around:[wall]) {_ in true}
        check(rush.y < -2.36 && hull.distanceTo(rush)>=jr-0.005,"swept foot contact crosses neither bumper on a large move")
        let angle=PavementContact.Motion(from:.zero,to:.zero,yaw:0,endYaw:pi/2,model:.van)
        let corner=unit(V2(1,1))*2.16
        check(angle.box(0).distanceTo(corner)>wr && angle.box(1).distanceTo(corner)>wr &&
              angle.stop(near:corner,radius:wr) != nil,"a turning corner sweeps a point outside both end poses")
        let drive=PavementContact.Motion(from:V2(0,-10),to:V2(0,10),yaw:0,endYaw:0,model:.hatch)
        check(drive.stop(near:.zero,radius:wr).map{$0>0.25 && $0<0.48}==true,
              "swept vehicle catches a pedestrian between two clear poses")
        var hold=V2(0,-2-jr)
        for _ in 0..<300 {
            hold=PavementContact.step(from:hold,to:hold+V2(0,0.2),radius:jr,around:[wall]) {_ in true}
        }
        check(hull.distanceTo(hold)>=jr-0.005,"repeated pressure against a stationary hull never accumulates penetration")
        let leave=PavementContact.step(from:hold,to:hold+V2(0,-1),radius:jr,around:[wall]) {_ in true}
        let legacy=PavementContact.step(from:V2(0.8,0),to:V2(1.5,0),radius:jr,around:[wall]) {_ in true}
        check(leave.y<hold.y-0.9 && legacy.x>1.49,"an existing overlap or firm contact releases immediately")
        let boxed=PavementContact.step(from:V2(0,-2.5),to:V2(0.4,-2.25),radius:jr,around:[wall]) {$0.x<=0.22}
        check(boxed.x<=0.22,"a sliding correction cannot push a foot through an adjacent wall")

        var fixture:(LaneRef,Float)?
        for ref in c.world.main.lanes {
            let road=c.world.roads[ref.id]
            guard road.meters>90,!road.style.dual,c.zebras[ref.id]==nil else {continue}
            let s=road.meters*0.5
            let poses:[V2]=[-9,-3,0,3,9].flatMap { offset -> [V2] in
                ([-1,1] as [Float]).map { side in
                    road.sample(s+Float(offset),reverse:ref.reverse,offset:side*(road.style.width*0.5+1.4)).p
                }
            }
            let lane=g.carSample(ref,s)
            if lane.p.y>80 && poses.allSatisfy({c.clearForFoot($0,0.65) && !g.floorHazard($0) &&
                abs(c.contactY($0)-c.contactY(lane.p))<0.42}) {
                fixture=(ref,s);break
            }
        }
        guard let (ref,s)=fixture else {check(false,"open road fixture");exit(1)}
        let road=c.world.roads[ref.id]
        let lane=g.carSample(ref,s)
        let f=lane.f,r=right(f),yaw=yawOf(f)
        let side=road.style.width*0.5+1.3
        let verge=road.sample(s,reverse:ref.reverse,offset:side)
        func reset(_ p:V2) {
            g.fresh();g.automatic=false;g.crowdClock=600
            g.state.pos=p;g.state.parked=[];g.state.yaw=yaw
            g.event=nil;g.sound=nil
        }
        func driver(_ speed:Float=0,_ wanted:Float=0)->Traffic {
            Traffic(ref:ref,s:s,speed:speed,wanted:wanted,p:lane.p,yaw:yaw,model:.hatch,color:0,lane:0)
        }
        func walker(_ at:V2,station:Float?=nil,pace:Float=0)->Walker {
            Walker(ref:ref,s:station ?? s,p:at,yaw:yaw,phase:0,pace:pace,timer:25,clothing:0,side:side,height:1)
        }

        reset(lane.p+r*2.4)
        g.traffic=[driver()]
        for _ in 0..<45 {g.step(dt,Control(run:true,movement:-r))}
        check(g.traffic[0].box.distanceTo(g.state.pos)>=jr-0.008 && dot(g.state.pos-lane.p,r)>0,
              "Jo cannot sprint through a car stopped in traffic")
        let p=g.state.pos
        for _ in 0..<15 {g.step(dt,Control(movement:r))}
        check(dot(g.state.pos-p,r)>0.7,"Jo can back away from the stopped car")

        reset(verge.p-f*1.85)
        g.people=[walker(verge.p)]
        for _ in 0..<38 {g.step(dt,Control(run:true,movement:f))}
        check(distance(g.state.pos,g.people[0].p)>=jr+wr-0.009 &&
              dot(g.state.pos-g.people[0].p,f)<0,"Jo cannot sprint through a stationary person")
        for _ in 0..<16 {g.step(dt,Control(movement:-f))}
        check(distance(g.state.pos,g.people[0].p)>1.5,"Jo can release a close face-to-face contact")

        reset(verge.p)
        let start=road.sample(s-1.7,reverse:ref.reverse,offset:side)
        g.people=[walker(start.p,station:s-1.7,pace:1.55)]
        var minGap=Float.infinity
        for _ in 0..<150 {
            g.step(dt,Control())
            minGap=min(minGap,distance(g.state.pos,g.people[0].p))
        }
        check(minGap>=jr+wr-0.009 && dot(g.people[0].p-g.state.pos,f)>0.8,
              "an ordinary walker gives Jo room and continues past")

        let quick=driver(23,1)
        reset(lane.p+f*(quick.model.length*0.5+jr+0.12))
        g.traffic=[quick]
        var bump=0
        g.event={if $0=="Street contact • on foot" {bump+=1}}
        g.step(dt,Control())
        let stopped=g.traffic[0]
        check(stopped.box.distanceTo(g.state.pos)>=jr-0.009 && stopped.speed==0 &&
              stopped.s>quick.s && stopped.s<quick.s+0.35 && stopped.braking,
              "a late-braking car stops at Jo and rewinds its physical and lane positions")
        check(bump==1 && g.camShake>0 && g.state.law.level==0 && g.state.contacts==0,
              "a late-braking car produces one stumble cue without damage or a police report")
        for _ in 0..<24 {g.step(dt,Control(movement:r))}
        for _ in 0..<75 {g.step(dt,Control())}
        check(g.traffic[0].speed>2 && g.traffic[0].s>stopped.s+2,
              "traffic moves on after Jo escapes a bumper")
        reset(lane.p+f*5)
        g.traffic=[driver(0,1)]
        var honks=0
        g.sound={if $0 == .beep {honks+=1}}
        for _ in 0..<140 {g.step(dt,Control())}
        check(honks==1 && g.state.law.level==0 && g.hornClock<=0,
              "a held-up driver sounds one local horn without borrowing Jo's horn state")

        func enter(_ p:V2,_ speed:Float) {
            reset(p)
            g.enter(Parked(id:12001,p:p,yaw:yaw,model:.hatch,color:0))
            g.state.speed=speed
        }
        enter(lane.p,7)
        g.people=[walker(verge.p)]
        g.step(dt,Control(gas:1))
        check(g.people[0].panic==0,"normal driving beside a pavement does not startle the walkers")
        g.people=[walker(g.state.pos+f*4)]
        g.updateTraffic(dt)
        check(g.people[0].panic>0,"a walker in the projected path reacts to an approaching car")
        g.people=[walker(g.state.pos-f*4)]
        g.state.speed = -6
        g.updateTraffic(dt)
        check(g.people[0].panic>0,"reversing toward a walker is evaluated in the direction of travel")
        enter(lane.p,0)
        g.people=[walker(lane.p+f*4),walker(lane.p-f*4)]
        g.step(dt,Control(horn:true))
        check(g.people[0].panic>0 && g.people[1].panic==0,"Jo's horn warns a short cone ahead")

        enter(verge.p,0)
        let stationary=OBB(g.state.pos,V2(Vehicle.hatch.width,Vehicle.hatch.length),g.state.yaw)
        let approach=road.sample(s-4.6,reverse:ref.reverse,offset:side)
        g.people=[walker(approach.p,station:s-4.6,pace:1.52)]
        var bodyGap=Float.infinity
        for _ in 0..<150 {
            g.step(dt,Control())
            bodyGap=min(bodyGap,stationary.distanceTo(g.people[0].p))
        }
        check(bodyGap>=wr-0.009,"a walker cannot pass through Jo's occupied parked car")

        enter(lane.p,4.4)
        g.people=[walker(lane.p+f*(Vehicle.hatch.length*0.5+wr+0.08))]
        g.step(dt,Control(gas:1))
        let hero=OBB(g.state.pos,V2(Vehicle.hatch.width,Vehicle.hatch.length),g.state.yaw)
        check(hero.distanceTo(g.people[0].p)>=wr-0.009 && g.state.speed<1 &&
              g.people[0].panic>0 && g.state.law.level==0 && g.state.integrity==100,
              "a slow player-driven strike stops and startles with no damage or wanted level")

        reset(verge.p+r*5)
        let fast=driver(23,1)
        g.traffic=[fast]
        g.people=[walker(lane.p+f*(fast.model.length*0.5+wr+0.12))]
        g.step(dt,Control())
        check(g.traffic[0].speed==0 && g.traffic[0].box.distanceTo(g.people[0].p)>=wr-0.009 &&
              g.people[0].panic>0,"civilian traffic cannot run through a pedestrian")
        let patrol=Police(p:lane.p,yaw:yaw,speed:15)
        var pursuer=patrol
        pursuer.p+=f*0.5
        g.people=[walker(lane.p+f*(Vehicle.patrol.length*0.5+wr+0.15))]
        g.keepPatrolClear(&pursuer,patrol)
        check(pursuer.speed==0 && pursuer.hull.distanceTo(g.people[0].p)>=wr-0.009 && g.people[0].panic>0,
              "patrol movement respects the same pedestrian footprint")
        print("\(passed) pavement checks • \(failed) failed")
        if failed>0 {exit(1)}
    }
}
