import Foundation
import simd

// Driving at 60 Hz: contact with traffic and walls, leaving the road, the
// brake pedal, the water's edge, the gearbox, the handbrake and hills. Cars
// are put in place by hand, then the normal step and a player's controls
// take over.
private func inMph(_ speed:Float)->Int {Int((speed*2.23694).rounded())}
private func inDegrees(_ turn:Float)->Int {Int((turn*180/pi).rounded())}

// A clear run along the left-hand lane of a road.
private struct HandlingLane {
    let road:Road
    let ref:LaneRef
    let from:Float
    func at(_ metres:Float)->RoadSample {
        road.sample(from+metres,reverse:ref.reverse,offset:-road.style.lane)
    }
    func middle(_ metres:Float)->RoadSample {road.sample(from+metres,reverse:ref.reverse)}
}

private struct HandlingRig {
    let c:Catalog
    let root:URL
    let dt:Float=1/60
    var w:Network {c.world}

    func game()->Game {
        let folder=root.appendingPathComponent(UUID().uuidString,isDirectory:true)
        let g=Game(c,SaveBank(folder))
        g.fresh()
        g.automatic=false;g.routeEnabled=false;g.crowdClock=600
        g.traffic=[];g.people=[]
        return g
    }
    func car(_ id:Int,_ model:Vehicle,_ p:V2,_ yaw:Float)->Parked {
        Parked(id:id,p:p,yaw:yaw,model:model,color:model.paint)
    }
    // Jo at the wheel, already moving, with nobody else about.
    func drive(_ model:Vehicle,_ at:RoadSample,_ speed:Float=0)->Game {
        let g=game()
        g.state.parked.removeAll {distance_squared($0.p,at.p)<sq(220)}
        g.enter(car(18000,model,at.p,yawOf(at.f)))
        g.state.speed=speed
        return g
    }
    // Another driver in the same lane, happy to stay at this speed.
    func other(_ lane:HandlingLane,_ metres:Float,_ speed:Float)->Traffic {
        let at=lane.at(metres)
        return Traffic(ref:lane.ref,s:lane.from+metres,speed:speed,wanted:speed/lane.road.style.limit,
                       p:at.p,yaw:yawOf(at.f),model:.hatch,color:Vehicle.hatch.paint,lane:0)
    }
    // A row of parked lorries on Jo's left, its face this far from the line
    // Jo starts on. drive() pushes back from walls and hedges the same way.
    func wall(_ g:Game,_ at:RoadSample,_ clear:Float) {
        let lorry=Vehicle.truck
        let line=at.p-right(at.f)*(clear+lorry.width*0.5)
        for k in -1...4 {
            let p=line+at.f*(Float(k)*lorry.length)
            g.state.parked.append(car(18010+k,lorry,p,yawOf(at.f)))
        }
    }

    // Stay in lane as a player would, looking a little way ahead.
    func follow(_ g:Game,_ lane:HandlingLane)->Float {
        let p=g.state.pos,along=w.nearest(p).along
        let s=(lane.ref.reverse ? lane.road.meters-along:along)+max(9,g.state.speed*0.7)
        let aim=lane.road.sample(s,reverse:lane.ref.reverse,offset:-lane.road.style.lane).p
        return clamp(angle(yawOf(aim-p)-g.state.yaw)*2.2,-1,1)
    }
    // Space between Jo's car and the first one in traffic. Negative when
    // they overlap.
    func gap(_ g:Game)->Float {
        guard let model=g.state.car?.model,let other=g.traffic.first else {return 99}
        let hull=OBB(g.state.pos,V2(model.width,model.length),g.state.yaw)
        return -hull.penetration(other.box)
    }
    // Hold the lane on a steady throttle. Returns Jo's lowest speed and the
    // smallest gap to the other car.
    func roll(_ g:Game,_ lane:HandlingLane,_ ticks:Int,_ gas:Float)->(slowest:Float,closest:Float) {
        var slowest=g.state.speed,closest:Float=99
        for _ in 0..<ticks where g.mode == .street {
            g.step(dt,Control(gas:gas,steer:follow(g,lane)))
            slowest=min(slowest,g.state.speed)
            closest=min(closest,gap(g))
        }
        return (slowest,closest)
    }
    // The hardest Jo's car slows down in any one tick, in m/s².
    func hardest(_ g:Game,_ ticks:Int,_ controls:(Game)->Control)->Float {
        var most:Float=0
        for _ in 0..<ticks where g.mode == .street {
            let before=g.state.speed
            g.step(dt,controls(g))
            most=max(most,(before-g.state.speed)/dt)
        }
        return most
    }

    // An empty stretch of country road: nothing parked or built by the lane,
    // and a clear view of the next 58 m from every point.
    func stretch(_ metres:Float)->HandlingLane? {
        let g=game()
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
                return HandlingLane(road:road,ref:LaneRef(id:road.id),from:from)
            }
        }
        return nil
    }
    // A straight run over open grass with no road, wall, tree or water on it.
    func field(_ metres:Float)->RoadSample? {
        let g=game(),steps=Int(metres/2)
        func clear(_ a:V2,_ f:V2)->Bool {
            for k in 0...steps {
                let q=a+f*(Float(k)*2)
                if w.nearest(q).id>=0 || g.floorHazard(q) || w.floorY(q)<1 || !c.clearForFoot(q,2) {return false}
            }
            for k in 0...steps {
                let q=a+f*(Float(k)*2)
                if length_squared(c.countryCollision(q,2))>0 {return false}
            }
            return true
        }
        // Field boundaries run about 72 degrees east of north, so start with
        // headings that stay inside one field.
        for y in stride(from:Float(4500),through:30000,by:130) {
            for x:Float in [-820,-640,-480,-340,340,480,640,820] {
                let a=V2(w.centerX(y)+x,y)
                for yaw:Float in [1.26,1.05,1.47,0.25,2.3] {
                    let f=dir(yaw)
                    if clear(a,f) {return RoadSample(p:a,f:f,s:0)}
                }
            }
        }
        return nil
    }
    // Somewhere a car can roll straight up to the water or a cliff edge with
    // nothing in its way. The first point out of bounds, facing it.
    func shore()->RoadSample? {
        let g=game()
        func open(_ p:V2)->Bool {
            if length_squared(c.obstruction(p,1.3))>0 || length_squared(c.countryCollision(p,1.3))>0 {return false}
            return !g.state.parked.contains(where:{$0.box.distanceTo(p)<2})
        }
        let cornwall=Array(stride(from:Float(60),through:480,by:20))
        let solway=Array(stride(from:Float(19900),through:20700,by:50))
        for y in cornwall+solway {
            for f in [V2(-1,0),V2(1,0)] {
                let road=V2(w.centerX(y),y)
                var d:Float=12
                while d<620 && !g.floorHazard(road+f*d) {d+=0.25}
                guard d<620 else {continue}
                let edge=road+f*d
                var clear=true
                for back in stride(from:Float(-3),through:12,by:0.5) where clear {clear=open(edge-f*back)}
                if clear {return RoadSample(p:edge,f:f,s:0)}
            }
        }
        return nil
    }
    // The steepest 60 m of road, facing uphill.
    func steepest()->HandlingLane? {
        var best:HandlingLane?,rise:Float=0
        for road in w.roads where !road.ring && road.style != .trail && road.meters>220 {
            for s in stride(from:Float(40),to:road.meters-170,by:20) {
                let climb=grade(road.sample(s+60).p.y)-grade(road.sample(s).p.y)
                guard abs(climb)>rise else {continue}
                rise=abs(climb)
                let back=climb<0
                best=HandlingLane(road:road,ref:LaneRef(id:road.id,reverse:back),from:back ? road.meters-s-60:s)
            }
        }
        return best
    }
}

extension Jobs {
    static func handlingTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let root=FileManager.default.temporaryDirectory
            .appendingPathComponent("HardShoulderHandling-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:root)}
        let rig=HandlingRig(c:c,root:root)
        if let lane=rig.stretch(150) {
            handlingTraffic(rig,lane,check)
            trafficSweeps(rig,lane,check)
            handlingWalls(rig,lane,check)
            handlingDamage(rig,lane,check)
            handlingBrakes(rig,lane,check)
            handlingGears(rig,lane,check)
        } else {check(false,"handling fixture: 150 m of empty country road")}
        handlingGrass(rig,check)
        handlingWater(rig,check)
        handlingHill(rig,check)
    }

    // Jo and a Midge in the same lane. Distances along the lane are between
    // the middles of the cars, so take off a car's length for the gap.
    private static func handlingTraffic(_ rig:HandlingRig,_ lane:HandlingLane,_ check:(Bool,String)->Void) {
        let size=Vehicle.hatch.length
        // Catch a slightly slower car and touch its back bumper.
        let nudge=rig.drive(.hatch,lane.at(20),27)
        nudge.traffic=[rig.other(lane,20.5+size,24)]
        let bump=rig.roll(nudge,lane,30,0.25)
        // The driver behind can't stop in time and runs into the back of Jo.
        let shunt=rig.drive(.hatch,lane.at(30),10)
        shunt.traffic=[rig.other(lane,29.6-size,18)]
        let shove=rig.roll(shunt,lane,30,0.4)
        // Hit a slow car hard, then keep the throttle down.
        let crash=rig.drive(.hatch,lane.at(20),22)
        crash.traffic=[rig.other(lane,22+size,8)]
        let after=rig.roll(crash,lane,90,1)
        guard bump.closest<0.06,shove.closest<0.06,crash.state.contacts>0 else {
            check(false,"handling fixture: Jo touches the other car in all three scenes");return
        }
        let depth=String(format:"%.1f",max(0,-after.closest))
        check(after.closest > -0.08,"Jo can't drive through a car they've just hit (got \(depth) m into it)")
        check(bump.slowest>22 && bump.slowest<26.5,"a nudge at 60 mph doesn't take most of Jo's speed (\(inMph(bump.slowest)) mph left, behind a car doing 54)")
        check(shove.slowest>9.8 && shunt.state.speed>10.4,"a hit from behind doesn't slow Jo down (from 22 mph to \(inMph(shove.slowest)))")
        check(crash.state.integrity<98 && after.slowest<19,"a real crash into traffic costs speed and condition")
    }

    private static func trafficSweeps(_ rig:HandlingRig,_ lane:HandlingLane,_ check:(Bool,String)->Void) {
        let limit:Float=0.10
        // Alternate the sign of the angle, so the rear corners on both
        // sides are checked while Jo is reversing.
        for yaw:Float in [-0.27,0.27] {
            let reverse=rig.drive(.classic,lane.at(28),-9)
            reverse.state.yaw+=yaw
            var parked=rig.other(lane,23.5,0)
            parked.yaw+=yaw*0.7
            reverse.traffic=[parked]
            var closest:Float=99
            for _ in 0..<50 {
                reverse.step(rig.dt,Control(gas:-0.4))
                closest=min(closest,rig.gap(reverse))
            }
            check(closest > -limit && reverse.state.contacts>0 && reverse.state.speed > -8,
                  "angled reversing hit \(yaw) resolves with \(closest) m clearance")
        }
        let at=lane.at(30)
        for model in [Vehicle.hatch,.classic,.truck,.wren] {
            let offset=(model.width+Vehicle.hatch.width)*0.5-0.04
            let own=RoadSample(p:at.p+right(at.f)*offset,f:at.f,s:at.s)
            let coasting=rig.drive(model,own,22)
            coasting.traffic=[rig.other(lane,30,22)]
            var closest:Float=99
            for _ in 0..<24 {
                let station=rig.w.nearest(coasting.state.pos).along
                let ahead=lane.road.sample(station+14,offset:offset-lane.road.style.lane).p
                let steer=clamp(angle(yawOf(ahead-coasting.state.pos)-coasting.state.yaw)*2.2,-1,1)
                coasting.step(rig.dt,Control(steer:steer))
                closest=min(closest,rig.gap(coasting))
            }
            check(closest > -limit && coasting.state.speed>19.5 && coasting.state.contacts==0,
                  "parallel body contact preserves coasting for the \(model.name)")
        }

        // Slow traffic must stay solid for the whole follow-through, even
        // with the temporary NPC stop used around a parked bicycle.
        let follow=rig.drive(.van,lane.at(20),18)
        var stopped=rig.other(lane,25,0)
        stopped.stun=2
        follow.traffic=[stopped,rig.other(lane,34,3),rig.other(lane,43,3)]
        var closest:Float=99
        for _ in 0..<120 {
            follow.step(rig.dt,Control(gas:1,steer:rig.follow(follow,lane)))
            let hero=OBB(follow.state.pos,V2(Vehicle.van.width,Vehicle.van.length),follow.state.yaw)
            for car in follow.traffic {closest=min(closest,-hero.penetration(car.box))}
        }
        check(closest > -limit && follow.state.contacts>0,
              "held throttle stays outside a dense queue with \(closest) m clearance")

        let turned=rig.drive(.hatch,at,3)
        var swinging=rig.other(lane,30,3)
        swinging.p+=right(at.f)*(Vehicle.hatch.width-0.035)
        // Route translation continues forward while the hull is pointing
        // back and recovering its heading.
        swinging.yaw=angle(swinging.yaw+pi)
        turned.traffic=[swinging]
        turned.step(rig.dt,Control(gas:0.23))
        check(rig.gap(turned) > -limit && turned.state.contacts==0 && turned.state.speed>2.8,
              "a turning hull stays solid without inventing a head-on impact")
    }

    // A wall on Jo's left, touched with the front of the car and then with
    // the back.
    private static func handlingWalls(_ rig:HandlingRig,_ lane:HandlingLane,_ check:(Bool,String)->Void) {
        let at=lane.middle(30),yaw=yawOf(at.f),degree=pi/180
        let nose=rig.drive(.hatch,at,10),clear:Float=1.45
        nose.state.yaw=yaw-15*degree
        rig.wall(nose,at,clear)
        for _ in 0..<45 {nose.step(rig.dt,Control(gas:0.3))}
        let across=dot(nose.state.pos-at.p,right(at.f))
        check(angle(nose.state.yaw-yaw) > -0.14 && across > -clear,"a car that meets a wall nose first is turned away from it")

        // Brush it at 30 mph, one degree off parallel, without steering.
        var thrown=0,worst:Float=0
        for model in Vehicle.allCases {
            let g=rig.drive(model,at,13.4)
            g.state.yaw=yaw-degree
            rig.wall(g,at,model.width*0.5+model.length*0.5*sin(degree)+0.02)
            var turn:Float=0
            for _ in 0..<75 {
                g.step(rig.dt,Control(gas:0.3))
                turn=max(turn,angle(g.state.yaw-yaw))
            }
            if turn>0.12 {thrown+=1}
            worst=max(worst,turn)
        }
        check(thrown==0,"brushing a wall at 30 mph doesn't swing the car across the road (\(thrown) of \(Vehicle.allCases.count) cars did, by up to \(inDegrees(worst))°)")

        // Stopped right beside a parked Midge, as after a light touch. Pull
        // away on full lock, forwards then backwards, and compare it with
        // the same move on a clear road.
        var caught=0,swing:Float=0
        for model in Vehicle.allCases {
            let beside=(Vehicle.hatch.width+model.width)*0.5+0.03
            for gas:Float in [1,-1] {
                let free=rig.drive(model,at),tight=rig.drive(model,at)
                tight.state.parked.append(rig.car(18001,.hatch,at.p-right(at.f)*beside,yaw))
                var extra:Float=0
                for _ in 0..<45 {
                    free.step(rig.dt,Control(gas:gas,steer:1))
                    tight.step(rig.dt,Control(gas:gas,steer:1))
                    extra=max(extra,angle(tight.state.yaw-free.state.yaw)*gas)
                }
                if extra>0.17 {caught+=1}
                swing=max(swing,extra)
            }
        }
        check(caught==0,"pulling out from beside a parked car doesn't whip Jo's car round (\(caught) of 18 tries did, by up to \(inDegrees(swing))° too far)")
    }

    // A knock takes a fast car below 23 condition, which lowers its top
    // speed. Compare the slowdown with the same car's brakes.
    private static func handlingDamage(_ rig:HandlingRig,_ lane:HandlingLane,_ check:(Bool,String)->Void) {
        let sound=rig.drive(.coupe,lane.at(0),25)
        let brakes=rig.hardest(sound,10) {g in Control(gas:-1,steer:rig.follow(g,lane))}
        let hurt=rig.drive(.coupe,lane.at(0),62.6)
        hurt.state.car?.hp=22
        let drag=rig.hardest(hurt,15) {g in Control(gas:1,steer:rig.follow(g,lane))}
        check(drag<=brakes*1.15,"a damaged car loses speed no faster than it can brake (\(Int(drag)) m/s² with the throttle down, brakes \(Int(brakes)))")
    }

    // Leave the road at 90 mph with the throttle down.
    private static func handlingGrass(_ rig:HandlingRig,_ check:(Bool,String)->Void) {
        guard let field=rig.field(104) else {
            check(false,"handling fixture: 104 m of open grass");return
        }
        let brakes=rig.hardest(rig.drive(.hatch,field,17),10) {_ in Control(gas:-1)}
        let g=rig.drive(.hatch,field,40)
        let drag=rig.hardest(g,30) {_ in Control(gas:1)}
        check(drag<=brakes*1.15,"grass doesn't stop a car harder than its own brakes (\(Int(drag)) m/s² with the throttle down, brakes \(Int(brakes)))")
        for _ in 0..<400 where distance(g.state.pos,field.p)<92 {g.step(rig.dt,Control(gas:1))}
        check(g.state.speed<28,"grass still brings a fast car down (\(inMph(g.state.speed)) mph after 92 m)")
    }

    // A trigger can be pressed part of the way. A key can't.
    private static func handlingBrakes(_ rig:HandlingRig,_ lane:HandlingLane,_ check:(Bool,String)->Void) {
        let start=lane.at(20)
        // Speed lost in half a second from 56 mph.
        func shed(_ gas:Float)->Float {
            let g=rig.drive(.hatch,start,25)
            for _ in 0..<30 {g.step(rig.dt,Control(gas:gas,steer:rig.follow(g,lane)))}
            return 25-g.state.speed
        }
        let lift=shed(0),touch=shed(-0.015),light=shed(-0.1),half=shed(-0.5),full=shed(-1)
        check(half>light+0.5 && full>half+0.5,"pressing the brake harder slows the car more (in half a second a 10% press takes off \(inMph(light)) mph, a full one \(inMph(full)))")
        check(touch>lift+0.05 && touch<light && full>8,"a light press slows the car at least as much as lifting off, and a full one stops it hard")

        // The same turn at 34 mph, coasting and on the handbrake.
        let coast=rig.drive(.hatch,start,15),slide=rig.drive(.hatch,start,15)
        var fastest:Float=0
        for _ in 0..<30 {
            coast.step(rig.dt,Control(steer:1))
            slide.step(rig.dt,Control(steer:1,brake:true))
            fastest=max(fastest,length(V2(slide.state.speed,slide.state.slide)))
        }
        let wide=angle(coast.state.yaw-yawOf(start.f)),tight=angle(slide.state.yaw-yawOf(start.f))
        check(tight>wide*1.2 && fastest<15.1,"the handbrake turns the car in tighter and never adds speed")
    }

    // Roll up to the edge from a metre away and keep the throttle down.
    private static func handlingWater(_ rig:HandlingRig,_ check:(Bool,String)->Void) {
        guard let edge=rig.shore() else {
            check(false,"handling fixture: a clear way down to the water");return
        }
        let creep=rig.drive(.hatch,RoadSample(p:edge.p-edge.f,f:edge.f,s:0))
        for _ in 0..<240 where creep.mode == .street {creep.step(rig.dt,Control(gas:1))}
        let dash=rig.drive(.hatch,RoadSample(p:edge.p-edge.f*9,f:edge.f,s:0),15)
        for _ in 0..<60 where dash.mode == .street {dash.step(rig.dt,Control(gas:1))}
        guard distance(creep.state.pos,edge.p)<2.5,distance(dash.state.pos,edge.p)<6 else {
            check(false,"handling fixture: the water stops Jo's car");return
        }
        check(creep.state.integrity>=90,"rolling gently up to the water doesn't wreck the car (condition \(Int(creep.state.integrity)) after four seconds)")
        check(dash.state.integrity<=97,"driving into the water at 34 mph costs condition")
    }

    // Hold a steady speed on a keyboard: a short tap on the throttle each
    // time the car drops just below it.
    private static func handlingGears(_ rig:HandlingRig,_ lane:HandlingLane,_ check:(Bool,String)->Void) {
        let cruises:[(model:Vehicle,mph:Float)]=[(.coupe,30),(.hatch,50),(.classic,60)]
        var busy=[String]()
        for (model,mph) in cruises {
            let target=mph/2.23694
            let g=rig.drive(model,lane.at(0),target)
            var changes=0,gear=MotorReading(g.state).selection,tap=0
            for _ in 0..<300 where g.mode == .street {
                if g.state.speed<target-0.2 {tap=9}
                g.step(rig.dt,Control(gas:tap>0 ? 1:0,steer:rig.follow(g,lane)))
                tap-=1
                let now=MotorReading(g.state).selection
                if now != gear {changes+=1;gear=now}
            }
            if changes>4 {busy.append("\(model.name) \(changes) times at \(Int(mph)) mph")}
        }
        let list=busy.isEmpty ? "":" (in 5 seconds: "+busy.joined(separator:", ")+")"
        check(busy.isEmpty,"the gearbox settles at a steady speed"+list)

        // Full throttle from rest, then brake to a stop.
        let g=rig.drive(.hatch,lane.at(0))
        var up=[MotorReading(g.state).selection],down=[Int]()
        for _ in 0..<150 {
            g.step(rig.dt,Control(gas:1,steer:rig.follow(g,lane)))
            up.append(MotorReading(g.state).selection)
        }
        for _ in 0..<120 {
            g.step(rig.dt,Control(gas:g.state.speed>1 ? -1:0,steer:rig.follow(g,lane)))
            down.append(MotorReading(g.state).selection)
        }
        let rising=zip(up,up.dropFirst()).allSatisfy {$1==$0 || $1==$0+1}
        let falling=zip(down,down.dropFirst()).allSatisfy {$1<=$0}
        check(rising && falling && (up.last ?? 0)>=3 && down.last==0,"the gears go up one at a time, then back down to neutral")

        // A road dyno holds the wheels at 70 so the ratio change can
        // be measured without wind, traffic or the road's slope.
        let cruise=rig.drive(.coupe,lane.at(0),70/2.23694)
        var box=Automatic()
        func press(_ pedal:Float,_ ticks:Int,_ brake:Bool=false)->MotorReading {
            for _ in 0..<ticks {box.step(rig.dt,cruise.state,pedal,brake)}
            cruise.state.gearbox=box
            return MotorReading(cruise.state)
        }
        let easy=press(0.18,240),tap=press(1,9)
        check(easy.selection==6 && (2500...3300).contains(easy.rpm) && tap.selection==6,
              "light throttle holds sixth at 70 mph (\(Int(easy.rpm)) rpm), including a short tap")
        let kick=press(1,110),stop=press(0,140,true)
        check(kick.selection==3 && kick.rpm>6100 && stop.selection==kick.selection,
              "a sustained squeeze kicks down and the brake holds the ratio")
        cruise.state.speed=0
        let rest=press(0,90)
        cruise.state.speed=1.05
        let launch=press(1,13)
        check(rest.selection==0 && rest.rpm<900 && launch.selection==1 && launch.rpm>1900,
              "the clutch takes up at walking speed (\(Int(launch.rpm)) rpm)")
        var healthy=true
        for model in Vehicle.allCases {
            cruise.state.car?.model=model
            box=Automatic()
            for t in 0...1440 {
                let speed=0.95*sin(Float(t)*pi/1440)
                cruise.state.speed=speed*model.maxSpeed
                let m=press(t<720 ? 1:0,1,t>=720)
                if !box.valid || m.rpm>m.limit || m.rpm<640 {healthy=false}
            }
        }
        check(healthy,"all automatic shifts stay within the saved range on every car")
    }

    // Hills don't affect cars yet. This is here for when they do.
    private static func handlingHill(_ rig:HandlingRig,_ check:(Bool,String)->Void) {
        guard let hill=rig.steepest() else {
            check(false,"handling fixture: a steep road");return
        }
        let mark=hill.at(30)
        let up=rig.drive(.hatch,mark,12),down=rig.drive(.hatch,mark,12)
        down.state.yaw=angle(down.state.yaw+pi)
        let rise=grade((mark.p+mark.f*2).y)-grade((mark.p-mark.f*2).y)
        let uphill=up.gravityAlong(mark.p,mark.f,false)
        let downhill=down.gravityAlong(mark.p,-mark.f,false)
        check(rise>0.02 && uphill < -0.05 && abs(uphill+downhill)<0.0001,
              "road gravity follows the measured grade in both directions")
        up.drive(rig.dt,Control());down.drive(rig.dt,Control())
        check(down.state.speed>up.state.speed+0.002 && up.state.speed<12,"coasting downhill carries more speed than climbing")
        var stuck=[String]()
        for model in Vehicle.allCases {
            let g=rig.drive(model,hill.at(0))
            for _ in 0..<180 where g.mode == .street {g.step(rig.dt,Control(gas:1,steer:rig.follow(g,hill)))}
            if g.state.speed<5 {stuck.append(model.name)}
        }
        let names=stuck.isEmpty ? "":" (not "+stuck.joined(separator:", ")+")"
        check(stuck.isEmpty,"every car can pull away on the steepest road"+names)
    }
}

extension Jobs {
    static func cairnHandling(_ c:Catalog,_ check:(Bool,String)->Void) {
        let root=URL(fileURLWithPath:"Build/CairnRoadBooks",isDirectory:true).appendingPathComponent(UUID().uuidString)
        defer {try? FileManager.default.removeItem(at:root)}
        let rig=HandlingRig(c:c,root:root)
        let w=c.world,from=w.place("m6",54).s
        func at(_ metres:Float)->RoadSample {w.sample(w.main,from+metres)}
        func aim(_ game:Game,_ look:Float,_ offset:Float=0)->Float {
            let progress=w.progress(game.state.pos)
            let target=w.sample(w.main,progress+look,offset:offset).p
            return clamp(angle(yawOf(target-game.state.pos)-game.state.yaw)*2.2,-1,1)
        }
        let start=at(0)
        print("  M6 performance • \(start.p) yaw \(yawOf(start.f))")

        func accelerate(_ car:Vehicle)->(mph60:Float,mph100:Float,quarter:Float,top:Float,shifts:[Int],contacts:Int) {
            let g=rig.drive(car,start)
            g.state.wet=0
            var elapsed:Float=0,travel:Float=0
            var sixty:Float=0,hundred:Float=0,quarter:Float=0
            var shifts=[Int]()
            while elapsed<23 && g.mode == .street && travel<690 {
                let before=g.state.pos
                g.step(rig.dt,Control(gas:1,steer:aim(g,max(9,g.state.speed*0.7))))
                elapsed+=rig.dt
                travel+=distance(before,g.state.pos)
                let n=MotorReading(g.state).selection
                if shifts.last != n {shifts.append(n)}
                if sixty==0 && g.state.speed>=26.8224 {sixty=elapsed}
                if hundred==0 && g.state.speed>=44.704 {hundred=elapsed}
                if quarter==0 && travel>=402.336 {quarter=elapsed}
            }
            return (sixty,hundred,quarter,g.state.record,shifts,g.state.contacts)
        }
        let six=accelerate(.cairn),vesper=accelerate(.coupe),marten=accelerate(.rally)
        func log(_ model:Vehicle,_ time:(mph60:Float,mph100:Float,quarter:Float,top:Float,shifts:[Int],contacts:Int)) {
            print(String(format:"  %@ • 0–60 %.2fs • 0–100 %.2fs • quarter %.2fs • %.2f m/s • %@ • %d contacts",
                         model.name,time.mph60,time.mph100,time.quarter,time.top,time.shifts.description,time.contacts))
        }
        log(.cairn,six);log(.coupe,vesper);log(.rally,marten)
        check(six.mph60>0 && six.mph60<vesper.mph60 && six.mph60<marten.mph60 &&
              six.mph100>0 && six.mph100<0.98*min(vesper.mph100,marten.mph100) &&
              six.quarter>0 && six.quarter<vesper.quarter,
              "Cairn pulls harder than both sports models through the quarter mile")
        check(six.top>0.97*Vehicle.cairn.maxSpeed && six.top<=Vehicle.cairn.maxSpeed+0.01 &&
              six.shifts.filter{$0>0}==[1,2,3,4,5,6] && max(six.contacts,vesper.contacts,marten.contacts)==0,
              "real road reaches sixth at top speed without a skipped gear or contact")

        let g=rig.drive(.cairn,at(286),26.8224)
        let initReading=MotorReading(g.state)
        check(initReading.cylinders==6 && initReading.limit==7350 && initReading.selection==3,
              "the six-cylinder engine exposes the matching limiter and gear at 60 mph")
        for _ in 0..<100 where g.state.speed>0.5 {
            g.step(rig.dt,Control(gas:-1,steer:aim(g,max(9,g.state.speed*0.7))))
        }
        let brakeDistance=distance(at(286).p,g.state.pos)
        print(String(format:"  Cairn 60 mph stop • %.1f m",brakeDistance))
        check(g.state.speed<=0.5 && g.brakeLights && brakeDistance>14 && brakeDistance<21 && g.state.contacts==0,
              "controlled 60 mph stop uses the footbrake with no physical contact")
        for _ in 0..<15 {g.step(rig.dt,Control())}
        check(MotorReading(g.state).selection==0 && MotorReading(g.state).rpm>=CairnSix.idle,
              "shifter returns to neutral as the car stops")
        for _ in 0..<120 {g.step(rig.dt,Control(gas:-1))}
        check(g.state.speed<0 && g.state.speed>=(-12.01) &&
              MotorReading(g.state).selection == -1 && g.state.contacts==0,
              "reverse works with the same gearbox after releasing the footbrake")

        // Gentle, progressively tighter lane changes around a real curve.
        // The steering target is inside the passing envelope of both axles.
        let curve=rig.drive(.cairn,at(381),24)
        var worst:Float=0,roll:Float=0
        for _ in 0..<450 {
            let hit=w.nearest(curve.state.pos,onlyMain:true)
            let along=w.progress(curve.state.pos)-from
            let wheel=aim(curve,12,1.25*sin(along*0.067))
            let gas=clamp((24-curve.state.speed)*0.20+0.036,-0.17,0.32)
            curve.step(rig.dt,Control(gas:gas,steer:wheel))
            worst=max(worst,abs(hit.edge+Surface.motorway.width*0.5-Surface.motorway.lane))
            roll=max(roll,abs(curve.lean))
        }
        print(String(format:"  Cairn at speed • %.2fm max nominal lane deviation • %.2f° roll • %.2f m/s out",worst,roll*180/pi,curve.state.speed))
        check(worst<2.3 && (0.006...0.067).contains(roll) && curve.state.contacts==0 && curve.state.speed>22 &&
              Vehicle.cairn.steeringLimit(55)<Vehicle.coupe.steeringLimit(55),
              "stable high-speed steering stays in lane and the lower roll still reads")
    }
}
