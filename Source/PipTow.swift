import Foundation
import simd

/// Physical tow through the opening's quiet A3083. The van follows the
/// street spline. The trailer follows only the van's moving hitch.
struct PipTow:Codable {
    enum Phase:String,Codable {case waiting,rolling,gone}
    enum Event:Equatable {case pullsAway,passes,pastBus,gone}

    static let van=Vehicle.van
    static let vanSize=V2(van.width,van.length)
    static let trailerSize=V2(2.23,4.14)
    static let axleFromHitch:Float=3.26
    static let vanBall:Float = -2.92
    static let ballHeight:Float=0.427
    static let wheelRadius:Float=0.328
    static let track:Float=1.816
    static let startStation:Float=10.40

    struct Obstacle {
        var box:OBB
        var velocity=V2.zero
        var walking=false
        var southboundStation:Float?
        static func foot(_ p:V2,_ velocity:V2 = .zero,_ radius:Float=0.38)->Self {
            Self(box:OBB(p,V2(repeating:radius*2)),velocity:velocity,walking:true)
        }
        static func car(_ box:OBB,_ speed:Float)->Self {
            Self(box:box,velocity:-right(box.r)*speed)
        }
    }

    struct Route {
        private struct Mark {
            let p:V2
            let s:Float
        }
        private let marks:[Mark]
        static let gate:Float=16.40
        static let crossing:Float=22.55
        static let passEnd:Float=82.1
        static let earliestExit:Float=145
        var length:Float {marks.last!.s}
        private let approachStarts:[LaneRef:Float]

        init?(_ world:Network) {
            let towns=["lizard","green","field","cove"]
            let lanes=zip(towns,towns.dropFirst()).compactMap { from,to in
                world.links[from]?.first{world.head($0)==to}
            }
            guard lanes.count==towns.count-1 else {return nil}
            var points=[Mark](),starts=[LaneRef:Float]()
            for lane in lanes {
                starts[lane.flipped]=points.last?.s ?? 0
                let road=world.roads[lane.id]
                let n=max(1,Int(ceil(road.meters/0.43)))
                for i in 0...n {
                    let m=road.meters*Float(i)/Float(n)
                    let p=road.sample(m,reverse:lane.reverse,offset:-road.style.lane).p
                    let prior=points.last
                    let step=prior.map{distance($0.p,p)} ?? 0
                    if prior==nil || step>0.003 {points.append(Mark(p:p,s:(prior?.s ?? 0)+step))}
                }
            }
            guard points.count>2,points.last!.s>Self.earliestExit+100 else {return nil}
            marks=points;approachStarts=starts
        }

        func southbound(_ car:Traffic,in world:Network)->Float? {
            guard let start=approachStarts[car.ref],!car.yielding else {return nil}
            return start+world.roads[car.ref.id].meters-car.s
        }

        private func left(_ s:Float)->V2 {
            let s=clamp(s,0,length)
            var lo=0,hi=marks.count-1
            while hi-lo>1 {
                let m=(lo+hi)/2
                if marks[m].s>s {hi=m} else {lo=m}
            }
            let a=marks[lo],b=marks[hi]
            return lerp(a.p,b.p,(s-a.s)/max(0.001,b.s-a.s))
        }

        private func p(_ s:Float,_ pass:Bool)->V2 {
            let left=left(s)
            guard pass,s>17.1,s<Self.passEnd else {return left}
            let side=right(unit(self.left(s+1.05)-self.left(s-1.05)))
            return left+side*(3.42*ease(17.1,36.4,s)*(1-ease(61.8,Self.passEnd,s)))
        }

        private func direction(_ s:Float,_ pass:Bool)->V2 {unit(p(s+0.92,pass)-p(s-0.92,pass))}

        func sample(_ s:Float,_ pass:Bool)->(p:V2,yaw:Float,bend:Float,stretch:Float) {
            let first=max(0,s-1.3),last=min(length,s+1.3)
            let r=max(0.1,last-first)
            let bend=angle(yawOf(direction(last,pass))-yawOf(direction(first,pass)))/r
            let stretch=clamp(distance(p(last,pass),p(first,pass))/r,0.83,1.19)
            return (p(s,pass),yawOf(direction(s,pass)),bend,stretch)
        }
    }

    struct Pose {
        let p,axle,hitch:V2
        let yaw,trailerYaw:Float
        let speed,turn,travel,trailerTravel:Float
        let pitch,roll,loadRoll:Float
        let brakes:Bool
        var vanBox:OBB {OBB(p,vanSize,yaw)}
        var trailerBox:OBB {OBB(axle-dir(trailerYaw)*0.045,trailerSize,trailerYaw)}
        var hitchBox:OBB {
            // The accessible waist of the A-frame, between its two ends.
            let behind=hitch-dir(trailerYaw)*0.60
            return OBB(behind,V2(0.91,1.24),trailerYaw)
        }
        var hulls:[OBB] {[vanBox,trailerBox,hitchBox]}
        var cut:V2 {axle-dir(trailerYaw)*1.95}
    }

    private(set) var phase:Phase = .waiting
    private(set) var station=startStation
    private(set) var speed:Float=0
    private(set) var travel:Float=0
    private(set) var trailerTravel:Float=0
    private(set) var passing=false
    private var trailerYaw:Float?
    private var pitch:Float=0
    private var roll:Float=0
    private var loadRoll:Float=0
    private var enabled=false
    private var admitted=false
    private var recheck:Float=0
    private var retire=false
    private var atPub=false
    private var pastBus=false
    private var brakes=false

    var exists:Bool {admitted && phase != .gone}
    mutating func start() {enabled=true}
    mutating func retireWhenClear() {retire=true}

    func valid(on route:Route)->Bool {valid(limit:route.length)}
    func valid(limit:Float)->Bool {
        [station,speed,travel,trailerTravel,pitch,roll,loadRoll,recheck,trailerYaw ?? 0].allSatisfy(\.isFinite) &&
            (Self.startStation...limit).contains(station) && (0...12).contains(speed) &&
            (0...4096).contains(travel) && (0...4096).contains(trailerTravel) && abs(trailerYaw ?? 0)<64 && abs(pitch)<0.15 && abs(roll)<0.15 && abs(loadRoll)<0.15 &&
            (0...0.38).contains(recheck) && (!admitted || enabled)
    }

    func pose(on route:Route)->Pose {
        let q=route.sample(station,passing)
        let yaw=trailerYaw ?? q.yaw,ball=q.p+dir(q.yaw)*Self.vanBall
        return Pose(p:q.p,axle:ball-dir(yaw)*Self.axleFromHitch,hitch:ball,
                    yaw:q.yaw,trailerYaw:yaw,speed:speed,turn:clamp(atan(3.12*q.bend)/0.41,-0.83,0.83),
                    travel:travel,trailerTravel:trailerTravel,pitch:pitch,roll:roll,loadRoll:loadRoll,brakes:brakes)
    }

    private func preview(_ at:Float,_ from:Pose,_ route:Route,_ pass:Bool)->Pose {
        let q=route.sample(at,pass),ball=q.p+dir(q.yaw)*Self.vanBall
        // Pull the previous axle towards the moved hitch, then restore
        // the fixed drawbar length. This leaves a freely trailing axle.
        let yaw=yawOf(ball-from.axle)
        let axle=ball-dir(yaw)*Self.axleFromHitch
        return Pose(p:q.p,axle:axle,hitch:ball,yaw:q.yaw,trailerYaw:yaw,speed:speed,
                    turn:from.turn,travel:from.travel+distance(q.p,from.p),
                    trailerTravel:from.trailerTravel+distance(axle,from.axle),
                    pitch:pitch,roll:roll,loadRoll:loadRoll,brakes:brakes)
    }

    func footObstacles(near p:V2,on route:Route,range:Float=6)->[PavementContact.Obstacle] {
        guard exists else {return []}
        return pose(on:route).hulls.filter{$0.distanceTo(p)<range}.map(PavementContact.Obstacle.vehicle)
    }

    func spawnClear(_ p:V2,_ radius:Float,on route:Route)->Bool {
        !exists || pose(on:route).hulls.allSatisfy{$0.distanceTo(p)>radius}
    }

    func stop(_ motion:PavementContact.Motion,on route:Route)->Float? {
        firstContact(motion,on:route)?.0
    }

    fileprivate func firstContact(_ motion:PavementContact.Motion,on route:Route)->(Float,OBB)? {
        guard exists else {return nil}
        let distance=motion.travel
        var result:(Float,OBB)?
        for box in pose(on:route).hulls where box.distanceTo(motion.from)<distance+5.3 {
            if let t=PavementContact.stop(distance,{-motion.box($0).penetration(box)}),
               t<(result?.0 ?? 1) {result=(t,box)}
        }
        return result
    }

    /// Ambient braking for the whole combination, including parked
    /// hold points. The reciprocal swept hulls handle crossing angles.
    func trafficLimit(_ car:Traffic,on route:Route)->Float? {
        guard exists else {return nil}
        let p=pose(on:route),f=dir(car.yaw)
        let reach=max(17,car.speed*1.41+9)
        var limit:Float?
        for hull in p.hulls where distance_squared(hull.p,car.p)<sq(reach+1) {
            let d=hull.p-car.p,ahead=dot(d,f)
            let lateral=abs(dot(d,right(f)))
            let hw=hull.half.x*abs(dot(hull.r,right(f)))+hull.half.y*abs(dot(hull.r,f))
            if ahead>0 && lateral<hw+car.model.width*0.53+0.16 {
                let hz=hull.half.x*abs(dot(hull.r,f))+hull.half.y*abs(dot(right(hull.r),f))
                let leader=max(0,dot(f,dir(p.yaw)))*speed
                let cap=Traffic.following(ahead-hz-car.model.length*0.5,leader,car.speed)
                limit=min(limit ?? .infinity,cap)
            }
        }
        return limit
    }

    /// The real bus is a separate obstacle so the runner can plan one
    /// overtake before it reaches the stopped service at the pub.
    mutating func step(_ delta:Float,on route:Route,obstacles:[Obstacle]=[],bus:Obstacle?=nil,
                       locked:Bool=false,canEnter:Bool=true,canRetire:Bool=false)->[Event] {
        guard phase != .gone,delta.isFinite,delta>0,enabled || retire else {return []}
        if canRetire && (retire || station>=Route.earliestExit) {
            phase = .gone;speed=0;return [.gone]
        }
        guard enabled else {return []}
        let dt=min(delta,1/12)
        let steps=max(1,Int(ceil(dt*60-0.00001)))
        var nearby=obstacles
        if let bus {nearby.append(bus)}
        if !admitted {
            let body=pose(on:route).hulls
            guard canEnter,!nearby.contains(where:{ other in
                body.contains{$0.penetration(other.box) > -0.17}
            }) else {return []}
            admitted=true
        }
        var events=[Event]()
        for _ in 0..<steps {tick(dt/Float(steps),route,nearby,bus,locked,&events)}
        return events
    }

    private func needsPassing(_ bus:Obstacle?,_ route:Route)->Bool {
        guard let bus,station<Route.gate+0.4,length_squared(bus.velocity)<sq(2.2) else {return false}
        let v=route.sample(42.3,false)
        return distance_squared(v.p,bus.box.p)<sq(10) &&
            abs(dot(bus.box.p-v.p,right(dir(v.yaw))))<1.7
    }

    private func clearPass(_ from:Pose,_ route:Route,_ blocks:[Obstacle],_ bus:Obstacle?)->Bool {
        // A slow oncoming road user can also surprise a waiting driver.
        // Reserve the whole wrong-side section, not just the nose.
        let window=(Route.passEnd-station)/6.7+1.84
        if blocks.contains(where:{ other in
            guard let s=other.southboundStation else {return false}
            let speed=length(other.velocity)
            return s>station+2 && s<Route.passEnd+max(13,speed*window)
        }) {return false}
        var pose=from
        for s in stride(from:station+1.5,through:Route.passEnd+2,by:1.5) {
            pose=preview(s,pose,route,true)
            let eta=(s-station)/7.15+0.33
            let hulls=pose.hulls
            for other in blocks {
                if let bus,other.box.p==bus.box.p,other.box.half==bus.box.half {continue}
                if other.walking {continue} // normal yield continues through the pass
                let f=dir(pose.yaw),across=dot(other.box.p-pose.p,right(f))
                guard length_squared(pose.p-other.box.p)<sq(26+length(other.velocity)*eta) else {continue}
                var forecast=other.box
                forecast.p+=other.velocity*eta
                let closing=dot(f,other.velocity)<(-1.0)
                if closing {
                    // Cover a later or earlier arrival on the actual
                    // oncoming lane; do not freeze in the passing lane.
                    let change=other.velocity*0.92
                    for p in [forecast.p-change,forecast.p,forecast.p+change] {
                        forecast.p=p
                        if hulls.contains(where:{$0.penetration(forecast) > -0.28}) {return false}
                    }
                    if abs(across)<3.5,dot(f,other.box.p-pose.p)>0,
                       distance(pose.p,other.box.p)<max(9,length(other.velocity)*1.12) {return false}
                } else if hulls.contains(where:{$0.penetration(forecast)>0.04}) {return false}
            }
        }
        return true
    }

    private func limit(_ here:Pose,_ route:Route,_ other:[Obstacle])->Float {
        let look=max(12.4,6.7+speed*1.34)
        let blocks=other.filter{distance_squared($0.box.p,here.p)<sq(look+19)}
        let remaining=max(0,route.length-station-1.3)
        let curve=abs(route.sample(station+max(4.2,0.85*speed),passing).bend)
        var cap=min(passing && station<Route.passEnd ? 8.55:10.35,sqrt(11.1*remaining),2.1*remaining,
                    sqrt(2.59/max(0.005,curve)))
        guard !blocks.isEmpty else {return cap}
        let count=10,delta=look/Float(count)
        var probe=here
        for i in 1...count {
            let ahead=Float(i)*delta,next=min(route.length,station+ahead)
            probe=preview(next,probe,route,passing)
            let eta=min(2.35,ahead/max(3.8,speed))
            let f=dir(probe.yaw),hulls=probe.hulls
            cap=min(cap,sqrt(2.59/max(0.005,abs(route.sample(next,passing).bend))))
            for block in blocks {
                var predicted=block.box
                predicted.p+=block.velocity*eta
                if hulls.contains(where:{$0.penetration(predicted)>0.025 ||
                    (block.walking && $0.penetration(block.box)>0.012)}) {
                    let space=max(0,ahead-delta-1.18),lead=max(0,dot(f,block.velocity))
                    cap=min(cap,sqrt(sq(lead)+9.4*space),lead+1.42*space)
                }
            }
        }
        return cap
    }

    private func collision(_ old:Pose,_ new:Pose,_ blocks:[Obstacle],_ dt:Float)->Float {
        var safe:Float=1
        for (a,b) in zip(old.hulls,new.hulls) {
            let yaw=angle(yawOf(-right(b.r))-yawOf(-right(a.r)))
            let stride=distance(a.p,b.p)+length(a.half)*abs(yaw)
            guard stride>0.0001 else {continue}
            for obstacle in blocks where a.distanceTo(obstacle.box.p)<length(obstacle.box.half)+stride+0.3 {
                if let t=PavementContact.stop(stride,{u in
                    let body=OBB(lerp(a.p,b.p,u),a.half*2,yawOf(-right(a.r))+yaw*u)
                    var other=obstacle.box
                    other.p+=obstacle.velocity*(u*dt)
                    return min(-body.penetration(other),obstacle.walking ? -body.penetration(obstacle.box):.infinity)
                }) {safe=min(safe,t)}
            }
        }
        return safe
    }

    private mutating func tick(_ dt:Float,_ route:Route,_ blocks:[Obstacle],_ bus:Obstacle?,
                               _ locked:Bool,_ events:inout [Event]) {
        let old=pose(on:route)
        let attempt=needsPassing(bus,route)
        recheck=max(0,recheck-dt)
        if !passing && attempt && !locked && station>=14.1 && recheck<=0 {
            passing=clearPass(old,route,blocks,bus)
            recheck=0.34
        }
        var wish=locked ? 0:limit(old,route,blocks)
        if attempt && !passing {
            let stop=max(0,Route.gate-station)
            wish=min(wish,sqrt(stop*10.7),2.06*stop)
        }
        let previous=speed
        var next=max(0,previous+clamp(wish-previous,-dt*6.65,dt*2.42))
        let step=(previous+next)*0.5*dt/route.sample(station,passing).stretch
        let desired=min(route.length,station+step)
        let ready=preview(desired,old,route,passing)
        let allowed=collision(old,ready,blocks,dt)
        let at=mix(station,desired,allowed)
        let committed=allowed>=1 ? ready:preview(at,old,route,passing)
        if allowed<1 {next=0}
        station=at;speed=next
        travel=committed.travel;trailerTravel=committed.trailerTravel
        trailerYaw=committed.trailerYaw
        let a=(next-previous)/dt,b=route.sample(at,passing).bend
        pitch=mix(pitch,clamp(0.0092*a,-0.063,0.031),dt*5.1)
        roll=mix(roll,clamp(-b*sq(next)*0.010,-0.091,0.091),dt*4.8)
        let articulation=angle(committed.trailerYaw-old.trailerYaw)/dt
        loadRoll=mix(loadRoll,clamp(-0.013*articulation*next,-0.087,0.087),dt*3.6)
        brakes=wish<0.33 || next<previous-0.42*dt
        if phase == .waiting && speed>0.95 {phase = .rolling;events.append(.pullsAway)}
        if !atPub && station>Route.crossing {atPub=true;events.append(.passes)}
        if passing && !pastBus && station>=59 {
            pastBus=true;events.append(.pastBus)
        }
    }
}

extension Game {
    /// Use the previous committed tow pose for reciprocal contact during
    /// the ordinary simulation, then build a snapshot for the next step.
    func pipTowObstacles(near p:V2,on route:PipTow.Route)->[PipTow.Obstacle] {
        func local(_ q:V2,_ reach:Float)->Bool {distance_squared(p,q)<sq(reach)}
        var list=[PipTow.Obstacle]()
        for car in traffic where local(car.p,271) {
            var obstacle=PipTow.Obstacle.car(car.box,car.speed)
            obstacle.southboundStation=route.southbound(car,in:world)
            list.append(obstacle)
        }
        for car in state.law.cops where local(car.p,128) {list.append(.car(car.hull,car.speed))}
        for car in state.parked where car.onStreet && local(car.p,95) {list.append(.init(box:car.box))}
        for walker in people where local(walker.p,48) {
            list.append(.foot(walker.p,dir(walker.yaw)*walker.strideSpeed))
        }
        if onPublicStreet && !state.aboard && state.lift<0.31 {
            if let car=state.car,local(state.pos,145) {
                list.append(.init(box:OBB(state.pos,V2(car.model.width,car.model.length),state.yaw),
                                  velocity:state.direction*state.speed+right(state.direction)*state.slide))
            } else if local(state.pos,48) {
                if state.cycling {
                    list.append(.init(box:OBB(state.pos,V2(0.85,1.88),state.yaw),
                                      velocity:state.direction*state.speed,walking:true))
                } else {list.append(.foot(state.pos,state.velocity,PavementContact.joRadius))}
            }
        }
        return list
    }

    func pipTowDriverClear(_ path:PavementContact.Motion,_ tow:PipTow,on route:PipTow.Route)->V2 {
        guard onPublicStreet,state.lift<0.31,let (t,hull)=tow.firstContact(path,on:route) else {return path.to}
        let next=path.box(min(1,t+0.013/max(0.013,path.travel)))
        let correction=next.separate(hull)
        let normal=unit(length_squared(correction)>0.0000001 ? correction:next.p-hull.p)
        let velocity=state.direction*state.speed+right(state.direction)*state.slide
        let slide=velocity-normal*min(0,dot(velocity,normal))
        state.yaw=angle(path.yaw+path.spin*t)
        state.speed=dot(slide,state.direction)
        state.slide=dot(slide,right(state.direction))
        return path.box(t).p
    }
}
