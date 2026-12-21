import Foundation
import simd

// Street life on the mainland, mostly with Jo on foot. One driver or one
// pedestrian is put in place by hand, then the normal 60 Hz step and a
// player's controls take over.
//
// FINDING checks say what a player expects and should fail on Pass4. The
// others guard behaviour that already works. A line starting "street fixture"
// means the test couldn't find its street.
private func inCm(_ metres:Float)->Int {Int((metres*100).rounded())}

// A straight piece of two-way street with a clear footway on the left.
// `along` is metres from the middle of it. `out` is metres from the centre
// line towards that footway.
private struct StreetSpot {
    let road:Road
    let ref:LaneRef
    let mid:Float
    // People walk 1.4 m back from the kerb.
    var path:Float {road.style.width*0.5+1.4}
    func at(_ along:Float,_ out:Float)->RoadSample {
        road.sample(mid+along,reverse:ref.reverse,offset:-out)
    }
    func lane(_ along:Float)->RoadSample {at(along,road.style.lane)}
    func footway(_ along:Float)->RoadSample {at(along,path)}
}

private struct StreetRig {
    let c:Catalog
    let root:URL
    let dt:Float=1/60
    // Someone's middle can be this far inside a car before it counts. It's
    // half way to the middle of a hatchback, and further than a patrol car
    // moves in one tick at 50 mph.
    let limit:Float=0.45
    var w:Network {c.world}

    // Nobody about except the people and cars a test adds.
    func game(_ spot:StreetSpot)->Game {
        let folder=root.appendingPathComponent(UUID().uuidString,isDirectory:true)
        let g=Game(c,SaveBank(folder))
        g.fresh()
        g.automatic=false;g.routeEnabled=false;g.crowdClock=600
        g.traffic=[];g.people=[]
        let middle=spot.at(0,0).p
        g.state.parked.removeAll {distance_squared($0.p,middle)<sq(70)}
        return g
    }
    func place(_ g:Game,_ at:RoadSample,_ facing:V2) {
        g.state.pos=at.p;g.state.yaw=yawOf(facing);g.state.velocity = .zero
        g.refresh()
    }
    func hatch(_ at:RoadSample)->Parked {
        Parked(id:21000,p:at.p,yaw:yawOf(at.f),model:.hatch,color:Vehicle.hatch.paint)
    }
    func drive(_ g:Game,_ at:RoadSample,_ speed:Float) {
        g.enter(hatch(at));g.state.speed=speed
    }
    // Enough throttle to stay at one speed.
    func hold(_ g:Game,_ speed:Float)->Control {
        Control(gas:clamp(0.25+(speed-g.state.speed)*0.8,0,1))
    }
    func hull(_ g:Game)->OBB {
        OBB(g.state.pos,V2(Vehicle.hatch.width,Vehicle.hatch.length),g.state.yaw)
    }
    // How far a point is inside a car. Negative when it's outside.
    func inside(_ box:OBB,_ p:V2)->Float {-box.distanceTo(p)}

    // `stopped` holds the car where it is for that many seconds.
    func driver(_ spot:StreetSpot,_ along:Float,_ speed:Float,stopped:Float=0)->Traffic {
        let at=spot.lane(along)
        return Traffic(ref:spot.ref,s:spot.mid+along,speed:speed,wanted:speed/spot.road.style.limit,
                       p:at.p,yaw:yawOf(at.f),model:.hatch,color:Vehicle.hatch.paint,lane:0,stun:stopped)
    }
    // Walking the same way as the near lane, or paused for 2.5 s as people
    // do now and then. Coat 0 never uses a zebra.
    func person(_ spot:StreetSpot,_ along:Float,standing:Bool=false)->Walker {
        let at=spot.footway(along)
        return Walker(ref:spot.ref,s:spot.mid+along,p:at.p,yaw:yawOf(at.f),phase:0,pace:1.5,
                      timer:standing ? -0.01:20,clothing:0,side:-spot.path,height:1)
    }
    // The fastest the pedestrian moves, in m/s. Walking is 1.5, running 4.4.
    func fastest(_ g:Game,_ ticks:Int,_ controls:(Int)->Control)->Float {
        var top:Float=0
        for tick in 0..<ticks {
            let before=g.people.first?.p
            g.step(dt,controls(tick))
            if let a=before,let b=g.people.first?.p {top=max(top,distance(a,b)/dt)}
        }
        return top
    }

    // Straight for 60 m, away from junctions and zebras, with room to drive
    // along the footway and to jump clear behind it.
    private func clear(_ spot:StreetSpot)->Bool {
        let start=spot.at(-30,0).p,end=spot.at(30,0).p
        let side=right(unit(end-start))
        for along in stride(from:Float(-30),through:30,by:5) {
            if abs(dot(spot.at(along,0).p-start,side))>0.3 {return false}
        }
        if let z=c.zebras[spot.road.id],abs(z.at(spot.road,spot.ref.reverse)-spot.mid)<40 {return false}
        for along in stride(from:Float(-30),through:30,by:1) {
            let walk=spot.footway(along).p,lane=spot.lane(along).p
            if length_squared(c.obstruction(walk,1.1))>0 || !c.clearForFoot(lane,1.3) {return false}
            if w.nearest(walk).id != spot.road.id || w.nearest(lane).id != spot.road.id {return false}
            if w.pedestrianEdge(walk)<1.3 || w.floorY(walk)<1 || isBridge(walk) {return false}
        }
        for along in stride(from:Float(-30),through:30,by:1) {
            for back:Float in [1.2,2.4] {
                let p=spot.at(along,spot.path+back).p
                if length_squared(c.obstruction(p,0.45))>0 {return false}
                if length_squared(c.countryCollision(p,0.45))>0 {return false}
            }
        }
        return true
    }
    // Town streets first, then any road through a town, then a country road
    // with a wide enough verge.
    func street()->StreetSpot? {
        for pass in 0..<3 {
            for road in w.roads {
                let style=road.style
                if style != .urban && (pass==0 || (style != .primary && style != .lane)) {continue}
                if road.points[0].p.x < -3500 {continue}
                for reverse in [false,true] {
                    let ref=LaneRef(id:road.id,reverse:reverse)
                    for mid in stride(from:Float(40),to:road.meters-80,by:5) {
                        let spot=StreetSpot(road:road,ref:ref,mid:mid)
                        let inTown=w.town(spot.at(0,0).p,margin:-25) != nil
                        if (inTown || pass==2) && clear(spot) {return spot}
                    }
                }
            }
        }
        return nil
    }
}

enum StreetLifeTests {
    static func streetLifeTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let root=FileManager.default.temporaryDirectory
            .appendingPathComponent("HardShoulderStreet-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:root)}
        let rig=StreetRig(c:c,root:root)
        guard let spot=rig.street() else {
            check(false,"street fixture: 60 m of straight street with a clear footway");return
        }
        print("street life on \(spot.road.code), \(c.world.area(spot.at(0,0).p))")
        streetTraffic(rig,spot,check)
        streetPeople(rig,spot,check)
        streetFear(rig,spot,check)
    }

    // 1. Jo on foot and the cars in the road.
    private static func streetTraffic(_ rig:StreetRig,_ spot:StreetSpot,_ check:(Bool,String)->Void) {
        let ahead=spot.at(0,0).f,across=right(ahead)

        // Walk straight across the road where a car is standing.
        func cross(_ parked:Bool)->Float {
            let g=rig.game(spot),car=rig.hatch(spot.lane(0))
            rig.place(g,spot.footway(0),across)
            if parked {g.state.parked.append(car)}
            else {g.traffic=[rig.driver(spot,0,0,stopped:600)]}
            var depth:Float=0
            for _ in 0..<100 {
                g.step(rig.dt,Control(movement:across))
                let box=parked ? car.box:(g.traffic.first?.box ?? car.box)
                depth=max(depth,rig.inside(box,g.state.pos))
            }
            return depth
        }
        let parked=cross(true),queued=cross(false)
        check(parked<rig.limit,"Jo can't walk through a parked car")
        check(queued<rig.limit,"FINDING 1: Jo can't walk through a car stopped in traffic (\(inCm(queued)) cm inside)")

        // Step off the kerb in front of a car doing 29 mph and stop in the
        // middle of its lane. Some of these gaps are too short to brake in.
        var worst:Float=0,from:Float=0
        for gap in stride(from:Float(6),through:16,by:1) {
            let g=rig.game(spot),line=spot.lane(0).p
            rig.place(g,spot.footway(0),across)
            g.traffic=[rig.driver(spot,-gap-Vehicle.hatch.length*0.5,13)]
            for _ in 0..<180 {
                let there=dot(line-g.state.pos,across)<=0
                g.step(rig.dt,Control(movement:there ? nil:across))
                guard let car=g.traffic.first else {continue}
                let depth=rig.inside(car.box,g.state.pos)
                if depth>worst {worst=depth;from=gap}
            }
        }
        check(worst<rig.limit,"FINDING 1: a car that can't stop doesn't drive through Jo (\(inCm(worst)) cm inside, from \(Int(from)) m away)")

        // Stand in the lane for 12 s, with and without a driver behind. The
        // empty road leaves out any sound that would have played anyway.
        func blocking(_ car:Bool)->(cues:Int,past:Bool) {
            let g=rig.game(spot)
            rig.place(g,spot.lane(0),across)
            if car {g.traffic=[rig.driver(spot,-24,8)]}
            var cues=0,past=false
            g.sound={_ in cues+=1}
            for _ in 0..<720 {
                g.step(rig.dt,Control())
                if let other=g.traffic.first,dot(other.p-g.state.pos,ahead)>3 {past=true}
            }
            g.sound=nil
            return (cues,past)
        }
        let empty=blocking(false),held=blocking(true)
        check(held.cues>empty.cues || held.past,"FINDING 1: a driver stuck behind Jo sounds the horn or finds a way round")
    }

    // 2. Pedestrians, Jo, and Jo's car at low speed.
    private static func streetPeople(_ rig:StreetRig,_ spot:StreetSpot,_ check:(Bool,String)->Void) {
        let ahead=spot.footway(0).f

        // Jo walks at someone who has stopped, then someone walks at Jo.
        // Returns the closest their middles get.
        func meet(_ g:Game,_ ticks:Int,_ input:Control)->Float {
            var near:Float=99
            for _ in 0..<ticks {
                g.step(rig.dt,input)
                if let other=g.people.first {near=min(near,distance(g.state.pos,other.p))}
            }
            return near
        }
        let walking=rig.game(spot)
        rig.place(walking,spot.footway(-3),ahead)
        walking.people=[rig.person(spot,0,standing:true)]
        let approach=meet(walking,100,Control(movement:ahead))
        check(approach>0.35,"FINDING 2: Jo can't walk through someone (\(inCm(approach)) cm apart)")

        let waiting=rig.game(spot)
        rig.place(waiting,spot.footway(0),-ahead)
        waiting.people=[rig.person(spot,-4)]
        let met=meet(waiting,300,Control())
        check(met>0.35,"FINDING 2: someone walking along doesn't pass through Jo (\(inCm(met)) cm apart)")

        // A car left on the footway, with Jo in it or standing in the road.
        func intoCar(_ occupied:Bool)->Float {
            let g=rig.game(spot),car=rig.hatch(spot.footway(0))
            if occupied {rig.drive(g,spot.footway(0),0)}
            else {
                g.state.parked.append(car)
                rig.place(g,spot.at(0,0),ahead)
            }
            g.people=[rig.person(spot,-6)]
            var depth:Float=0
            for _ in 0..<360 {
                g.step(rig.dt,Control())
                let box=occupied ? rig.hull(g):car.box
                if let who=g.people.first {depth=max(depth,rig.inside(box,who.p))}
            }
            return depth
        }
        let left=intoCar(false),occupied=intoCar(true)
        check(left<rig.limit,"people don't walk through a parked car")
        check(occupied<rig.limit,"FINDING 2: people don't walk through the car Jo is sitting in (\(inCm(occupied)) cm inside)")

        // Along the footway at 10 mph towards someone standing still.
        let slow=rig.game(spot)
        rig.drive(slow,spot.footway(-9),4.4)
        slow.people=[rig.person(spot,0,standing:true)]
        var depth:Float=0
        for _ in 0..<150 {
            slow.step(rig.dt,rig.hold(slow,4.4))
            if let who=slow.people.first {depth=max(depth,rig.inside(rig.hull(slow),who.p))}
        }
        check(depth<rig.limit,"FINDING 2: Jo can't drive through someone at 10 mph (\(inCm(depth)) cm inside)")
    }

    // 3. Who runs, and from what.
    private static func streetFear(_ rig:StreetRig,_ spot:StreetSpot,_ check:(Bool,String)->Void) {
        // Ordinary driving, in lane and under the limit.
        let passing=rig.game(spot)
        rig.drive(passing,spot.lane(-18),13)
        passing.people=[rig.person(spot,0)]
        let calm=rig.fastest(passing,150) {_ in rig.hold(passing,13)}
        check(calm<2.4,"FINDING 3: nobody runs when Jo drives past in lane at 29 mph (\(String(format:"%.1f",calm)) m/s)")

        let hooting=rig.game(spot)
        rig.drive(hooting,spot.lane(-5),3)
        hooting.people=[rig.person(spot,0)]
        let startled=rig.fastest(hooting,60) {tick in
            var input=rig.hold(hooting,3)
            input.horn=tick<6
            return input
        }
        check(startled>3,"the horn still sends people running")

        let mounting=rig.game(spot)
        rig.drive(mounting,spot.footway(-20),11)
        mounting.people=[rig.person(spot,0)]
        var struck:Float=0
        for _ in 0..<180 {
            mounting.step(rig.dt,rig.hold(mounting,11))
            if let who=mounting.people.first {struck=max(struck,rig.inside(rig.hull(mounting),who.p))}
        }
        check(struck<rig.limit,"people still get clear when Jo drives down the footway at 25 mph")

        // A patrol chases Jo along the footway with someone in between.
        let chase=rig.game(spot),behind=spot.footway(-25),ahead=spot.footway(0).f
        rig.place(chase,spot.footway(6),ahead)
        chase.people=[rig.person(spot,0)]
        chase.wanted(1,"Street test")
        chase.state.law.cops=[Police(p:behind.p,yaw:yawOf(behind.f),speed:14)]
        chase.state.law.spawn=600
        var overrun:Float=0
        for _ in 0..<120 {
            chase.step(rig.dt,Control(run:true,movement:ahead))
            guard let who=chase.people.first else {continue}
            for cop in chase.state.law.cops {overrun=max(overrun,rig.inside(cop.hull,who.p))}
        }
        check(overrun<rig.limit,"FINDING 3: people get clear of a patrol chasing Jo down the footway (\(inCm(overrun)) cm inside)")
    }
}
