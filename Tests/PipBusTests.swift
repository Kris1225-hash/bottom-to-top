import Foundation
import simd

enum PipBusTests {
    static let step:Float=1/60
    struct Checks {
        var n=0,failed=0
        mutating func test(_ result:Bool,_ name:String) {
            n+=1
            if !result {failed+=1;print("FAIL •",name)}
        }
    }

    static func atlas(_ c:Catalog,_ road:PipBus.Route,_ checks:inout Checks) {
        let w=c.world,wait=road.sample(0)
        checks.test(distance(wait.p,V2(-3.42,43))<0.001 && abs(wait.yaw)<0.08,"the bus starts at its near-side stop")
        let p=wait.p+right(dir(wait.yaw))*PipBus.stepOutside.x+dir(wait.yaw)*PipBus.stepOutside.z
        checks.test(LizardYard.contains(p) && c.clearForFoot(p,0.37),"the actual boarding approach is paved and clear")
        checks.test(c.clearForFoot(V2(-6.788,15.028),0.37),"jo's wake point has normal foot clearance")
        let midge=c.vehicles.first(where:{$0.p==V2(-5.38,15.5)})
        checks.test((midge?.box.distanceTo(V2(-6.788,15.028)) ?? 0)>0.47,
                    "jo's wake point clears the parked midge")
        checks.test(c.clearForFoot(V2(-8.75,22.60),0.33) && !c.clearForFoot(V2(-8.30,22.60),0.33),
                    "measured new tripod socket clears the original street prop")
        var worstEdge:Float = -.infinity,parked:Float = -.infinity,collider:Float=0
        var curve:Float=0
        for distance in stride(from:Float(0),through:road.length-0.05,by:0.33) {
            let q=road.sample(distance),f=dir(q.yaw),r=right(f),body=OBB(q.p,PipBus.size,q.yaw)
            for reach:Float in [-3.68,-1.84,0,1.84,3.68] {
                let p=q.p+f*reach
                worstEdge=max(worstEdge,w.edgeDistance(p+r*1.18),w.edgeDistance(p-r*1.18))
                collider=max(collider,length(c.obstruction(p,1.18)))
            }
            for parkedCar in c.vehicles where distance_squared(parkedCar.p,q.p)<sq(18) {
                parked=max(parked,parkedCar.box.penetration(body))
            }
            curve=max(curve,abs(q.bend))
        }
        print("ATLAS",road.length,"edge",worstEdge,"obstruction",collider,"parked",parked,"bend",curve)
        checks.test(worstEdge < -0.25,"the swept footprint stays on the public carriageway")
        checks.test(parked < -0.3 && collider<0.004,"the real road has space around every parked body and wall")
        checks.test(curve<0.09,"the full course is within the Wren's steering range")
    }

    static func show(_ road:PipBus.Route,_ checks:inout Checks) {
        var bus=PipBus(),events=[(Float,PipBus.Event)]()
        checks.test(bus.ignite() && !bus.ignite(),"starter cue is idempotent")
        checks.test(bus.board(.lovedayAndLady) && !bus.board(.loveday),"only one passenger party boards")
        bus.release()
        var maxSpeed:Float=0,maxLean:Float=0,prior:Float=0
        var continuous=true
        var steered=false
        for i in 0..<4500 where bus.exists {
            for e in bus.step(step,on:road,canRetire:i>=1200) {events.append((Float(i)*step,e))}
            let pose=bus.pose(on:road)
            if pose.travel<prior || pose.travel-prior>0.197 {continuous=false}
            prior=pose.travel
            maxSpeed=max(maxSpeed,pose.speed)
            maxLean=max(maxLean,abs(pose.roll))
            steered=steered || abs(pose.steer)>0.02
        }
        let names=events.map(\.1)
        let times=events.filter{if case .pip = $0.1 {return true};return false}.map(\.0)
        print("SHOW",events,"speed",maxSpeed,"lean",maxLean,"retire",bus.travel)
        checks.test(names==[.doorsOpen,.boards,.doorsShut,.pip(1),.pip(2),.pullsAway,.gone],
                    "service events occur once, in order")
        checks.test(times.count==2 && abs(times[1]-times[0]-0.62)<0.027,"paired pips keep their cadence")
        checks.test(continuous && bus.valid(on:road) && bus.travel>=PipBus.Route.earliestExit,
                    "departing bus drives the route and retires beyond the set")
        checks.test(maxSpeed>10 && maxSpeed<12 && maxLean>0.003 && maxLean<0.09 && steered,
                    "the turn uses actual steering, wheel travel, and mild lean")
        checks.test(!bus.exists && bus.footObstacle(near:bus.pose(on:road).p,on:road)==nil,
                    "the retired bus leaves the street clear")
    }

    static func card(_ checks:inout Checks) {
        var staysInside=true
        let half=PipBus.boardSize*0.5
        for s:Float in stride(from:Float(1.53),through:PipBus.boardingDuration,by:Float(0.015)) {
            let pose=PipBus.sockets(s,takingLady:true)
            for side:Float in [-1,1] {
                for up:Float in [-1,1] {
                    let p=pose.board.at(V3(side*half.x,up*half.y,0))
                    if abs(p.x)>1.102 || p.z < -3.58 || p.z>3.33 || p.y>2.49 || p.y<0.33 {staysInside=false}
                }
            }
        }
        let before=PipBus.sockets(1.05,takingLady:true)
        let finish=PipBus.sockets(5.60,takingLady:true)
        checks.test(staysInside,"the board turns inside the actual cabin dimension")
        checks.test(!before.behindGlass && finish.behindGlass && finish.sit==1 && finish.lady != nil,
                    "the card and two passengers settle at the rear")
        checks.test(finish.board.z.z < -0.99 && distance(finish.board.p,PipBus.rearBoard)<0.002,
                    "the final title faces out through the rear glass")
        checks.test(PipBus.sockets(5.60,takingLady:false).lady==nil,"the photographer can board on her own")
    }

    static func blocked(_ c:Catalog,_ road:PipBus.Route,_ checks:inout Checks)throws {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/PipSave",isDirectory:true)))
        g.fresh();g.automatic=false;g.state.car=nil
        var bus=PipBus()
        bus.ignite();bus.board(.loveday);bus.release()
        g.state.pos=bus.doorSpace(on:road).p
        let obstacles=g.pipBusObstacles(near:bus.pose(on:road).p)
        checks.test(obstacles.contains(where:{ $0.walking && distance_squared($0.box.p,g.state.pos)<0.004 }),
                    "the ordinary game snapshot includes jo standing at the door")
        var events=[PipBus.Event]()
        for _ in 0..<155 {events+=bus.step(step,on:road,obstacles:obstacles)}
        checks.test(events.isEmpty && bus.boardAge==0 && bus.opening==0,"boarding waits for an occupied threshold")
        for _ in 0..<69 {events+=bus.step(step,on:road)}
        let middle=bus.boardAge
        checks.test((bus.boarding?.pace ?? 0)>0.5,"the raised step has a usable walking pace")
        for _ in 0..<48 {events+=bus.step(step,on:road,obstacles:obstacles)}
        checks.test(bus.boardAge==middle && bus.boarding?.pace==0,"a held passenger freezes their step without walking in place")
        for _ in 0..<211 {events+=bus.step(step,on:road)}
        checks.test(bus.phase == .closing && bus.opening>0.98,"the passengers finish and the door starts open")
        for _ in 0..<155 {events+=bus.step(step,on:road,obstacles:obstacles)}
        checks.test(bus.phase == .closing && bus.opening>0.98,"the door holds while jo blocks it")
        let replica=try JSONDecoder().decode(PipBus.self,from:JSONEncoder().encode(bus))
        checks.test(replica.valid(on:road) && replica.phase==bus.phase && replica.opening==bus.opening,
                    "boarding save preserves the held door")
        let at=road.sample(25)
        let foot=PipBus.Obstacle.foot(at.p)
        var replay=replica,maximum:Float = -.infinity
        for _ in 0..<550 {
            let a=bus.step(step,on:road,obstacles:[foot])
            let b=replay.step(step,on:road,obstacles:[foot])
            if a != b || bus.travel != replay.travel || bus.speed != replay.speed {
                checks.test(false,"save diverged");return
            }
            maximum=max(maximum,bus.pose(on:road).box.penetration(foot.box))
        }
        print("STOP","travel",bus.travel,"speed",bus.speed,"foot penetration",maximum)
        checks.test(bus.travel>17 && bus.travel<22 && bus.speed<0.12 && maximum<0.009,
                    "the moving bus brakes before a person in the lane")
        let held=bus.travel
        for _ in 0..<160 {events+=bus.step(step,on:road)}
        checks.test(bus.travel>held+2.5,"the driver resumes when the lane clears")
    }

    static func yielding(_ c:Catalog,_ road:PipBus.Route,_ checks:inout Checks)throws {
        var bus=PipBus()
        bus.ignite();bus.release()
        let before=bus.pose(on:road)
        let front=PipBus.Obstacle.car(before.p+before.direction*6.55,before.yaw,.van)
        var events=[PipBus.Event]()
        for _ in 0..<160 {events+=bus.step(step,on:road,obstacles:[front])}
        checks.test(bus.phase == .ready && bus.travel==0 && events.isEmpty,
                    "a van at the bumper holds the departure and neither pip sounds")
        for _ in 0..<80 where events.isEmpty {events+=bus.step(step,on:road)}
        let saved=try JSONEncoder().encode(bus)
        var copy=try JSONDecoder().decode(PipBus.self,from:saved)
        events=[]
        // A second arrival after the first pip should not make the bus
        // repeat it or move through the waiting car.
        for _ in 0..<120 {events+=copy.step(step,on:road,obstacles:[front])}
        checks.test(events==[.pip(2)] && copy.travel==0 && copy.phase == .ready,
                    "a saved pip remains one event when a late car holds the bus")

        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/PipCross",isDirectory:true)))
        g.fresh();g.automatic=false
        var moving=PipBus()
        moving.ignite();moving.release()
        for _ in 0..<900 where moving.speed<6 {_=moving.step(step,on:road)}
        let crossing=road.sample(moving.travel+13)
        let side=right(dir(crossing.yaw))
        g.state.car=nil
        g.state.pos=crossing.p-side*2.55
        g.state.velocity = .zero
        let cruise=moving.speed
        var gap=Float.infinity,minimum=cruise
        for i in 0..<235 {
            let start=g.state.pos
            g.step(step,Control(movement:i<104 ? side:.zero))
            if let obstacle=moving.footObstacle(near:start,on:road) {
                g.state.pos=PavementContact.step(from:start,to:g.state.pos,radius:PavementContact.joRadius,
                    around:[obstacle],viable:{!g.floorHazard($0)})
            }
            _=moving.step(step,on:road,obstacles:g.pipBusObstacles(near:moving.pose(on:road).p))
            gap=min(gap,moving.pose(on:road).box.distanceTo(g.state.pos))
            minimum=min(minimum,moving.speed)
        }
        print("CROSSING","gap",gap,"minimum speed",minimum,"progress",moving.travel)
        checks.test(gap>=PavementContact.joRadius-0.010 && minimum<cruise-1.8,
                    "the moving bus yields to jo crossing with normal walking controls")

        var visible=PipBus()
        visible.ignite();visible.release()
        for _ in 0..<4200 {_=visible.step(step,on:road,canRetire:false)}
        checks.test(visible.exists && visible.travel>road.length-0.15 && visible.speed<0.05,
                    "a chased bus remains physically present at the far end of the scene")
        let gone=visible.step(step,on:road,canRetire:true)
        checks.test(gone==[.gone] && !visible.exists,"the distant vehicle retires only when the scene releases it")
    }

    static func reciprocal(_ c:Catalog,_ road:PipBus.Route,_ checks:inout Checks) {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/PipFoot",isDirectory:true)))
        g.fresh();g.automatic=false
        let bus=PipBus(),pose=bus.pose(on:road),r=right(pose.direction)
        let from=pose.p-r*5,to=pose.p+r*5
        let foot=PavementContact.step(from:from,to:to,radius:0.37,
            around:bus.footObstacle(near:from,on:road).map {[$0]} ?? [],viable:{_ in true})
        checks.test(pose.box.distanceTo(foot)>0.363 && distance(from,foot)<5.1,
                    "foot sweep clips a full crossing at the stopped bus")
        let axis=pose.direction
        g.enter(Parked(id:0,p:pose.p-axis*6.18,yaw:pose.yaw,model:.hatch,color:0xef492d))
        g.state.speed=11
        var mostOverlap:Float = -.infinity
        for _ in 0..<16 {
            let p=g.state.pos,yaw=g.state.yaw
            g.step(step,Control(gas:0.85))
            let q=g.state.pos
            g.state.pos=g.pipBusDriverClear(from:p,yaw:yaw,to:q,model:.hatch,bus:bus,route:road)
            mostOverlap=max(mostOverlap,pose.box.penetration(OBB(g.state.pos,V2(1.85,3.94),g.state.yaw)))
        }
        let stopped=g.state.pos
        checks.test(mostOverlap<0.009 && abs(g.state.speed)<0.35 && g.state.contacts==0,
                    "real driving controls stop at the bus without an impact charge")
        for _ in 0..<75 {
            let p=g.state.pos,yaw=g.state.yaw
            g.step(step,Control(gas:-1))
            let q=g.state.pos
            g.state.pos=g.pipBusDriverClear(from:p,yaw:yaw,to:q,model:.hatch,bus:bus,route:road)
        }
        checks.test(dot(g.state.pos-stopped,axis)<(-1.25),"jo can reverse away from the bus")
    }

    static func run()throws {
        let c=Catalog(Network())
        guard let road=PipBus.Route(c.world) else {fatalError("Lizard A3083 is missing")}
        var checks=Checks()
        atlas(c,road,&checks)
        show(road,&checks)
        card(&checks)
        try blocked(c,road,&checks)
        try yielding(c,road,&checks)
        reciprocal(c,road,&checks)
        print("Pip Bus \(checks.n-checks.failed)/\(checks.n)")
        guard checks.failed==0 else {throw GameError.message("Bus failed the A3083 run")}
    }
}
