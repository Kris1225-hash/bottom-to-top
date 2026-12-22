import Foundation
import simd

/// The first Helston departure. The story supplies cues and passenger rigs.
/// This actor owns the bus, its door, geometry, and yielding on the A3083.
struct PipBus:Codable {
    enum Phase:String,Codable {case waiting,boarding,closing,ready,rolling,gone}
    enum Event:Equatable {case doorsOpen,boards,doorsShut,pip(Int),pullsAway,gone}
    enum Load:String,Codable {case loveday,lovedayAndLady}
    struct Obstacle {
        let box:OBB
        var velocity=V2.zero
        var walking=false

        static func foot(_ p:V2,_ velocity:V2 = .zero,_ radius:Float=0.39)->Self {
            Self(box:OBB(p,V2(repeating:radius*2)),velocity:velocity,walking:true)
        }
        static func car(_ p:V2,_ yaw:Float,_ vehicle:Vehicle,_ velocity:V2 = .zero)->Self {
            Self(box:OBB(p,V2(vehicle.width,vehicle.length),yaw),velocity:velocity)
        }
    }

    struct Route {
        struct Mark {
            let p:V2
            let distance:Float
        }
        private let marks:[Mark]
        static let wait=V2(-3.42,43)
        static let earliestExit:Float=128
        var length:Float {marks.last!.distance}

        init?(_ w:Network) {
            let names=["lizard","green","field","cove"]
            var lanes=[LaneRef]()
            for (name,next) in zip(names,names.dropFirst()) {
                guard let lane=w.links[name]?.first(where:{w.head($0)==next}) else {return nil}
                lanes.append(lane)
            }
            let initial=w.nearest(Self.wait)
            guard initial.id==lanes.first?.id else {return nil}
            var line=[Mark(p:Self.wait,distance:0)]
            for (i,lane) in lanes.enumerated() {
                let road=w.roads[lane.id]
                let from=i==0 ? (lane.reverse ? road.meters-initial.along:initial.along):0
                let offset = -road.style.lane
                let first=road.sample(from,reverse:lane.reverse,offset:offset)
                let setback=i==0 ? Self.wait-first.p:.zero
                let count=max(1,Int(ceil((road.meters-from)/0.42)))
                for n in (i==0 ? 1:0)...count {
                    let s=mix(from,road.meters,Float(n)/Float(count))
                    let q=road.sample(s,reverse:lane.reverse,offset:offset)
                    let p=q.p+setback*(1-ease(0,14,s-from))
                    let prior=line.last!,length=distance(prior.p,p)
                    if length>0.004 {line.append(Mark(p:p,distance:prior.distance+length))}
                }
            }
            guard line.count>2,line.last!.distance>Self.earliestExit+50 else {return nil}
            marks=line
        }

        private func point(_ s:Float)->V2 {
            let s=clamp(s,0,length)
            var lo=0,hi=marks.count-1
            while hi-lo>1 {
                let mid=(lo+hi)/2
                if marks[mid].distance<=s {lo=mid} else {hi=mid}
            }
            let a=marks[lo],b=marks[hi]
            return lerp(a.p,b.p,sat((s-a.distance)/(b.distance-a.distance)))
        }

        private func tangent(_ s:Float)->V2 {
            unit(point(s+1.3)-point(s-1.3))
        }

        /// Pure, random-access chassis pose and road curvature.
        func sample(_ s:Float)->(p:V2,yaw:Float,bend:Float) {
            let yaw=yawOf(tangent(s))
            let lo=max(0,s-1.65),hi=min(length,s+1.65)
            let bend=angle(yawOf(tangent(hi))-yawOf(tangent(lo)))/max(0.12,hi-lo)
            return (point(s),yaw,bend)
        }
    }

    struct Pose {
        let p:V2
        let yaw,speed,steer,pitch,roll,travel:Float
        var box:OBB {OBB(p,PipBus.size,yaw)}
        var direction:V2 {dir(yaw)}
    }

    static let size=V2(Vehicle.wren.width,Vehicle.wren.length)
    static let threshold=WrenCab.threshold
    static let stepOutside=V3(-2.18,0,2.597)
    static let boardSize=V2(1.90,0.80)
    static let rearWindow=V2(1.60,0.89)
    static let rearBoard=V3(0,1.57,-3.48)
    static let titleSafeWidth:Float=1.38

    private(set) var phase:Phase = .waiting
    private(set) var load:Load?
    private(set) var engine=false
    private(set) var travel:Float=0
    private(set) var speed:Float=0
    private(set) var pitch:Float=0
    private(set) var roll:Float=0
    private(set) var brakeLights=false
    private(set) var age:Float=0
    private(set) var boardAge:Float=0
    private var departure=false
    private var pips=0
    private var started=false
    private var boardingBlocked=false

    var exists:Bool {phase != .gone}
    func valid(on route:Route)->Bool {valid(limit:route.length)}
    func valid(limit:Float)->Bool {
        [travel,speed,pitch,roll,age,boardAge].allSatisfy(\.isFinite) &&
            (0...limit).contains(travel) && (0...12).contains(speed) &&
            abs(pitch)<0.14 && abs(roll)<0.13 && (0...1048576).contains(age) &&
            (0...Self.boardingDuration).contains(boardAge) && (0...2).contains(pips)
    }

    var opening:Float {
        switch phase {
        case .boarding:return ease(0.04,0.76,boardAge)
        case .closing:return 1-ease(0.06,0.78,age)
        default:return 0
        }
    }

    @discardableResult mutating func ignite()->Bool {
        guard exists,!engine else {return false}
        engine=true;return true
    }

    @discardableResult mutating func board(_ load:Load)->Bool {
        guard phase == .waiting,self.load==nil else {return false}
        self.load=load;advance(to:.boarding)
        return true
    }

    /// Can be requested early. The bus always finishes boarding and
    /// shutting its door before it can acknowledge the pull-away cue.
    mutating func release() {departure=true}

    func pose(on route:Route)->Pose {
        let q=route.sample(travel)
        let steer=clamp(atan(3.513*q.bend)/0.41,-0.88,0.88)*ease(0,1.8,speed)
        return Pose(p:q.p,yaw:q.yaw,speed:speed,steer:steer,pitch:pitch,roll:roll,travel:travel)
    }

    func doorSpace(on route:Route)->OBB {
        let q=pose(on:route),f=q.direction
        return OBB(q.p+right(f)*(-1.81)+f*Self.threshold.z,V2(1.38,1.68),q.yaw)
    }

    /// For the existing player/traffic movement pipeline. Test their move
    /// against the previous committed bus pose before updating our actor.
    func stop(_ motion:PavementContact.Motion,on route:Route)->Float? {
        guard exists else {return nil}
        let body=pose(on:route).box
        guard distance_squared(body.p,motion.from)<sq(8+motion.travel) else {return nil}
        return PavementContact.stop(motion.travel,{-motion.box($0).penetration(body)})
    }

    func footObstacle(near p:V2,on route:Route)->PavementContact.Obstacle? {
        let body=pose(on:route).box
        return exists && body.distanceTo(p)<5 ? .vehicle(body):nil
    }

    /// Driver and props use this same state after each ordinary street tick.
    /// canRetire is evaluated by the scene using the real camera/player.
    mutating func step(_ delta:Float,on route:Route,obstacles:[Obstacle]=[],
                       canRetire:Bool=false)->[Event] {
        guard exists,delta.isFinite,delta>0 else {return []}
        let dt=min(delta,1/12)
        let parts=max(1,Int(ceil(dt*60-0.00001)))
        var events=[Event]()
        for _ in 0..<parts {tick(dt/Float(parts),route,obstacles,canRetire,&events)}
        return events
    }

    private mutating func advance(to next:Phase) {phase=next;age=0}

    private mutating func tick(_ dt:Float,_ route:Route,_ obstacles:[Obstacle],_ canRetire:Bool,
                               _ events:inout [Event]) {
        age+=dt
        switch phase {
        case .waiting:
            if departure && engine {advance(to:.ready)}
        case .boarding:
            let space=doorSpace(on:route)
            boardingBlocked=obstacles.contains(where:{space.penetration($0.box)>0.016})
            guard !boardingBlocked else {return}
            let before=boardAge
            boardAge=min(Self.boardingDuration,boardAge+dt)
            if before<0.76 && boardAge>=0.76 {events.append(.doorsOpen)}
            if boardAge>=Self.boardingDuration {
                advance(to:.closing);events.append(.boards)
            }
        case .closing:
            let space=doorSpace(on:route)
            if obstacles.contains(where:{space.penetration($0.box)>0.016}) {
                // Hold the sliding leaves while somebody is on the step.
                age=max(0,age-dt)
            } else if age>=0.80 {
                advance(to:.ready);events.append(.doorsShut)
            }
        case .ready:
            guard departure && engine else {return}
            if pips==0 && speedLimit(on:route,obstacles)>1.35 {
                pips=1;age=0;events.append(.pip(1))
            }
            if pips==1 && age>=0.62 {pips=2;events.append(.pip(2))}
            if pips==2 && age>=0.87 && speedLimit(on:route,obstacles)>1.35 {advance(to:.rolling)}
        case .rolling:
            drive(dt,route,obstacles,&events)
            if travel>=Route.earliestExit && canRetire {
                speed=0;advance(to:.gone);events.append(.gone)
            }
        case .gone:break
        }
    }

    private func speedLimit(on route:Route,_ obstacles:[Obstacle])->Float {
        let look=max(12,speed*1.34+5)
        var cap:Float=min(11.5,sqrt(8.8*max(0,route.length-travel-0.06)))
        for i in 1...12 {
            let ahead=look*Float(i)/12
            let q=route.sample(travel+ahead)
            cap=min(cap,sqrt(2.35/max(0.004,abs(q.bend))))
            let bus=OBB(q.p,Self.size+V2(0.38,0.77),q.yaw),f=dir(q.yaw)
            for obstacle in obstacles where distance_squared(q.p,obstacle.box.p)<sq(26) {
                let arrival=min(2.65,ahead/max(4.0,speed))
                var forward=obstacle.box;forward.p+=obstacle.velocity*arrival
                if bus.penetration(forward)>0.014 ||
                    (obstacle.walking && bus.penetration(obstacle.box)>0.014) {
                    let distance=max(0,ahead-look/12-0.48)
                    let lead=max(0,dot(obstacle.velocity,f))
                    cap=min(cap,sqrt(sq(lead)+9.4*distance),lead+1.65*distance)
                }
            }
        }
        // Look-ahead samples start ahead of the centre. Cover an
        // obstruction that has just stepped in beside the actual nose.
        let current=pose(on:route)
        let f=current.direction
        let front=OBB(current.p+f*1.05,Self.size+V2(0.30,0.50),current.yaw)
        if obstacles.contains(where:{
            dot($0.box.p-current.p,f)>0.7 && front.penetration($0.box)>0.02 &&
                dot($0.velocity,f)<0.85
        }) {cap=0}
        return cap
    }

    private mutating func drive(_ dt:Float,_ route:Route,_ obstacles:[Obstacle],_ events:inout [Event]) {
        let before=speed,target=speedLimit(on:route,obstacles)
        let accel=mix(1.26,1.73,ease(0,4.5,speed))
        speed=max(0,speed+clamp(target-speed,-5.25*dt,accel*dt))
        let wish=min(route.length-travel,(speed+before)*0.5*dt)
        if wish>0.0001 {
            let start=route.sample(travel),end=route.sample(travel+wish)
            let arc=wish+Self.size.y*0.5*abs(angle(end.yaw-start.yaw))
            var stop:Float=1
            for obstacle in obstacles where distance_squared(start.p,obstacle.box.p)<sq(8+wish) {
                if let t=PavementContact.stop(arc,{u in
                    let q=route.sample(travel+wish*u)
                    var body=obstacle.box;body.p+=obstacle.velocity*(dt*u)
                    // Static and moving feet both keep their current
                    // body space for the short fixed physics step.
                    let van=OBB(q.p,Self.size,q.yaw)
                    return obstacle.walking ? min(-van.penetration(body),-van.penetration(obstacle.box))
                        : -van.penetration(body)
                }) {stop=min(stop,t)}
            }
            travel+=wish*stop
            if stop<1 {speed=0}
        }
        if !started && speed>0.34 {started=true;events.append(.pullsAway)}
        brakeLights=(before-speed)>0.26*dt || target<0.38
        let acceleration=clamp((speed-before)/dt,-6,2)
        let bend=route.sample(travel).bend
        pitch=mix(pitch,clamp(acceleration*0.022,-0.098,0.052),min(1,dt*4.2))
        roll=mix(roll,clamp(-bend*sq(speed)*0.026,-0.082,0.082),min(1,dt*3.8))
    }

    static let boardingDuration:Float=4.60

    /// Frames are in bus-local coordinates and can be sampled at any
    /// boarding time. Combine them with the same sprung frame as the bus.
    struct Boarding {
        var loveday:Basis
        var lady:Basis?
        var board:Basis
        var driver:Basis
        var sit:Float
        var carry:Float
        var metres:Float
        var pace:Float
        var behindGlass:Bool
    }

    private static func passengerPath(_ t:Float)->(p:V3,sit:Float,metres:Float) {
        let step=ease(0.79,1.52,t),fare=ease(1.49,2.03,t)
        let walk=ease(2.12,3.98,t),bench=ease(4.05,4.60,t)
        let heel=0.074*sin(pi*step)
        let crossing=lerp(stepOutside,V3(-0.42,0.329,2.597),step)+up*heel
        let aisle=V3(-0.42,0.329+0.451*ease(0.58,0.78,walk),mix(2.39,-2.91,walk))
        let p=t<2.07 ? crossing+V3(0,0,-0.207*fare):lerp(aisle,WrenCab.passengers[6],bench)
        return (p,bench,1.76*step+0.207*fare+5.30*walk+0.56*bench)
    }

    static func sockets(_ time:Float,takingLady:Bool)->Boarding {
        let t=clamp(time,0,boardingDuration)
        let path=passengerPath(t),bench=path.sit
        let step=ease(0.79,1.52,t)
        let turnIn=ease(1.84,2.39,t),face=mix(Float.pi*0.5,pi,turnIn)-pi*bench
        let loveday=Basis(path.p,face)
        let pace=(passengerPath(t+0.035).metres-passengerPath(t-0.035).metres)/0.07
        let carry=1-ease(4.00,4.44,t)
        let lady=takingLady ? Basis(lerp(loveday.at(V3(-0.36,0.056,0.27)),WrenCab.passengers[9],bench),
                                    mix(face+0.24,0,bench)):nil
        let hand=loveday.at(V3(0.31,1.12,0.19))
        let atDoor=V3(mix(-2.40,-0.08,step),mix(1.12,1.48,step),2.60)
        let carryCentre=lerp(atDoor,hand,ease(1.84,2.39,t))
        let turnBoard=ease(4.00,4.42,t)
        let boardYaw=mix(0,pi*0.5,turnIn)+pi*0.5*turnBoard
        var centre=lerp(carryCentre,rearBoard,turnBoard)
        if t>=1.52 {
            // Once inside, keep both ends clear of the lining even
            // while the board turns across the rear engine deck.
            let xReach=abs(cos(boardYaw))*0.95+abs(sin(boardYaw))*0.026
            let zReach=abs(sin(boardYaw))*0.95+abs(cos(boardYaw))*0.026
            centre.x=clamp(centre.x,-1.065+xReach,1.065-xReach)
            centre.z=clamp(centre.z,-3.54+zReach,3.29-zReach)
        }
        let board=Basis(centre,boardYaw,-0.05*sin(pi*turnBoard))
        return Boarding(loveday:loveday,lady:lady,board:board,
                        driver:Basis(V3(0.546,0.329,2.12)),sit:bench,carry:carry,
                        metres:path.metres,pace:pace,behindGlass:t>=4.43)
    }

    var boarding:Boarding? {
        load.map{party in
            var pose=Self.sockets(boardAge,takingLady:party == .lovedayAndLady)
            if boardingBlocked {pose.pace=0}
            return pose
        }
    }
}

extension Game {
    /// The bus remains separate from parked cars and ordinary traffic.
    /// The scene owns when those streams begin around the prologue.
    func pipBusObstacles(near p:V2)->[PipBus.Obstacle] {
        func near(_ q:V2)->Bool {distance_squared(p,q)<sq(47)}
        var bodies=[PipBus.Obstacle]()
        for car in state.parked where car.onStreet && near(car.p) {
            bodies.append(.init(box:car.box))
        }
        for car in traffic where near(car.p) {
            bodies.append(.car(car.p,car.yaw,car.model,dir(car.yaw)*car.speed))
        }
        for car in state.law.cops where near(car.p) {
            bodies.append(.car(car.p,car.yaw,.patrol,dir(car.yaw)*car.speed))
        }
        for walker in people where near(walker.p) {
            bodies.append(.foot(walker.p,dir(walker.yaw)*walker.strideSpeed))
        }
        if onPublicStreet,!state.aboard,state.lift<0.24,near(state.pos) {
            if let car=state.car {
                let v=state.direction*state.speed+right(state.direction)*state.slide
                bodies.append(.car(state.pos,state.yaw,car.model,v))
            } else if state.cycling {
                bodies.append(.init(box:OBB(state.pos,V2(0.89,1.95),state.yaw),
                                    velocity:state.direction*state.speed,walking:true))
            } else {
                bodies.append(.foot(state.pos,state.velocity,PavementContact.joRadius))
            }
        }
        return bodies
    }

    /// Sweep Jo's car as well as the scripted bus. A stopped bus has
    /// the same solid hull, and a car already touching can back away.
    func pipBusDriverClear(from p:V2,yaw:Float,to q:V2,model:Vehicle,bus:PipBus,route:PipBus.Route)->V2 {
        guard onPublicStreet,state.lift<0.24 else {return q}
        let path=PavementContact.Motion(from:p,to:q,yaw:yaw,endYaw:state.yaw,model:model)
        guard let t=bus.stop(path,on:route) else {return q}
        let busBox=bus.pose(on:route).box
        let test=path.box(min(1,t+0.014/max(0.014,path.travel)))
        let overlap=test.separate(busBox)
        let normal=unit(length_squared(overlap)>0 ? overlap:test.p-busBox.p)
        let velocity=state.direction*state.speed+right(state.direction)*state.slide
        state.yaw=angle(path.yaw+path.spin*t)
        let slide=velocity-normal*min(0,dot(velocity,normal))
        state.speed=dot(slide,state.direction)
        state.slide=dot(slide,right(state.direction))
        return path.box(t).p
    }
}
