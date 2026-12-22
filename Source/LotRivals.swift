import Foundation
import simd

/// Half Board's two drivers. All motion stays on the public road atlas.
/// The caller owns the hero's controls, cargo, mission clock and dialogue.
struct LotRivals:Codable {
    enum Role:Int,Codable,CaseIterable {case pursuer,cutoff}
    enum Phase:String,Codable {case waiting,chase,clearing,spent}
    enum Event:Equatable {
        case arrived(Role), warned(Role), contact(Role), released, gone
    }

    struct Player {
        var p:V2
        var yaw:Float
        var velocity:V2
        var size=V2(Vehicle.van.width,Vehicle.van.length)
        var driving=true
        var supported=true
        var direction:V2 {dir(yaw)}
        var speed:Float {max(0,dot(direction,velocity))}
        var box:OBB {OBB(p,size,yaw)}
    }

    /// In the caller, include nearby moving traffic/law and walkers, and
    /// any stopped body absent from Catalog (including the player's bike).
    /// An occupied parking pose and a walking stride need the same sweep.
    struct Obstacle {
        var box:OBB
        var velocity=V2.zero
        static func vehicle(_ p:V2,_ yaw:Float,_ model:Vehicle,_ speed:Float)->Self {
            Self(box:OBB(p,V2(model.width,model.length),yaw),velocity:dir(yaw)*speed)
        }
        static func pedestrian(_ p:V2,_ velocity:V2)->Self {
            Self(box:OBB(p,V2(0.96,0.96)),velocity:velocity)
        }
    }

    struct Scene {
        let catalog:Catalog
        var obstacles:[Obstacle]=[]
        /// Optional rejection from the real camera. Spawn slots also have
        /// physical separation rules when the CPU sim has no camera.
        var visible:((V2)->Bool)?
        var wet:Float=0
        var release=false
        var world:Network {catalog.world}
    }

    struct Contact {
        let role:Role
        let outward:V2
        /// Apply at most once, in world units. Reproject on the hero's axes
        /// and feed bodyDamage through the existing Game impact method.
        let deltaVelocity:V2
        let separation:V2
        let bodyDamage:Float
        /// Normalized jolt to the tub. The mission sets thresholds/effects.
        let cargoShock:Float
    }

    struct Response {
        var events:[Event]=[]
        var contact:Contact?
    }

    struct TurnPoint:Codable {
        let p,f:V2
        let s:Float
    }

    struct Turn:Codable {
        let to:LaneRef
        let start,finish,limit:Float
        let points:[TurnPoint]
        var length:Float {points.last!.s}
        func sample(_ distance:Float)->RoadSample {
            let s=clamp(distance,0,length)
            var lo=0,hi=points.count-1
            while hi-lo>1 {
                let m=(lo+hi)/2
                if points[m].s>s {hi=m} else {lo=m}
            }
            let a=points[lo],b=points[hi],u=sat((s-a.s)/max(0.0001,b.s-a.s))
            return RoadSample(p:lerp(a.p,b.p,u),f:unit(lerp(a.f,b.f,u)),s:s)
        }
    }

    struct Pass:Codable {
        let obstacle:V2
        let offset:Float
    }

    struct Actor:Codable {
        let role:Role
        fileprivate(set) var lane:LaneRef
        fileprivate(set) var station:Float
        fileprivate(set) var p:V2
        fileprivate(set) var yaw:Float
        fileprivate(set) var speed:Float
        fileprivate(set) var steering:Float=0
        fileprivate(set) var brakeLights=false
        fileprivate(set) var throttle:Float=0
        fileprivate(set) var travelled:Float=0
        fileprivate var offset:Float=0
        fileprivate var sideways:Float=0
        fileprivate var turn:Turn?
        fileprivate var windup:Float=0
        fileprivate var play:Float=0
        fileprivate var yield:Float=0
        fileprivate var struck=false
        fileprivate var warned=false
        fileprivate var merge:LaneRef?
        fileprivate var passing:Pass?
        fileprivate var screened=false
        var box:OBB {OBB(p,LotRivals.body,yaw)}
        var forward:V2 {dir(yaw)}
        var id:Int {role.rawValue}

        fileprivate init(_ role:Role,_ lane:LaneRef,_ s:RoadSample,_ v:Float,merge:LaneRef?=nil) {
            self.role=role
            self.lane=lane
            station=s.s
            p=s.p;yaw=yawOf(s.f);speed=v
            self.merge=merge
        }
    }

    private struct Anchor {
        let lane:LaneRef
        let s:Float
        let gap:Float
        let lateral:Float
    }

    static let body=V2(Vehicle.van.width,Vehicle.van.length)
    private(set) var phase:Phase = .waiting
    private(set) var actors:[Actor]=[]
    private var clock:Float=0
    private var clearClock:Float=0
    private var offRoad:Float=0
    private var stayedClear:Float=0
    private var touchCooldown:Float=0
    private var spawned=UInt8(0)
    private var entryPoint:V2?
    private var touched=false

    /// At load, drop a stale encounter if its catalogue or lane refs do
    /// not match the installed world. Ordinary chase saves round-trip.
    func valid(in w:Network)->Bool {
        let timers=[clock,clearClock,offRoad,stayedClear,touchCooldown]
        guard actors.count<=2,Set(actors.map(\.id)).count==actors.count,spawned<=3,
              timers.allSatisfy({$0.isFinite && $0>=0}) else {return false}
        return actors.allSatisfy{car in
            guard w.roads.indices.contains(car.lane.id),car.station.isFinite,car.station>=0,
                  car.speed>=0,car.speed<50,car.yaw.isFinite,length_squared(car.p).isFinite,
                  car.offset.isFinite,abs(car.offset)<3 else {return false}
            if let merge=car.merge,!w.roads.indices.contains(merge.id) {return false}
            guard let turn=car.turn else {return true}
            return w.roads.indices.contains(turn.to.id) && (2...32).contains(turn.points.count) &&
                turn.start.isFinite && turn.finish.isFinite && turn.limit>0 &&
                zip(turn.points,turn.points.dropFirst()).allSatisfy{
                    $0.s.isFinite && $1.s>$0.s && length_squared($0.p).isFinite && length_squared($1.p).isFinite
                }
        }
    }

    /// Let ordinary cars give way to the white Parcels in the existing
    /// swept-car collision hook, without inserting duplicate traffic.
    func stop(_ motion:PavementContact.Motion)->Float? {
        var first:Float?
        for car in actors where distance_squared(car.p,motion.from)<sq(9+motion.travel) {
            if let t=PavementContact.stop(motion.travel,{-motion.box($0).penetration(car.box)}),
               t<(first ?? 1) {first=t}
        }
        return first
    }

    private mutating func release() {
        if phase == .waiting || phase == .chase {phase = .clearing;clearClock=0}
    }

    mutating func step(_ delta:Float,player:Player,in scene:Scene)->Response {
        var output=Response()
        guard phase != .spent,delta.isFinite,delta>0 else {return output}
        let dt=min(delta,1/15)
        let pieces=max(1,Int(ceil(dt*60-0.00001)))
        for _ in 0..<pieces {
            tick(dt/Float(pieces),player,scene,&output)
        }
        return output
    }

    private mutating func tick(_ dt:Float,_ who:Player,_ scene:Scene,_ out:inout Response) {
        let w=scene.world
        let road=Self.anchor(w,who)
        let active=who.driving && who.supported
        if phase == .waiting {
            guard !scene.release,active else {
                if scene.release {phase = .spent;out.events.append(.gone)}
                return
            }
            guard let road,road.gap<=0.3,who.speed>2.75 else {return}
            phase = .chase;entryPoint=who.p
        }
        clock+=dt
        touchCooldown=max(0,touchCooldown-dt)
        if phase == .chase {
            let nearRoad=road.map{$0.gap<2.55} ?? false
            offRoad=nearRoad && active ? 0:offRoad+dt
            let distant = !actors.isEmpty && actors.allSatisfy{distance_squared($0.p,who.p)>sq(115)}
            stayedClear=distant && spawned==3 ? stayedClear+dt:0
            if scene.release || offRoad>3.4 || stayedClear>4.5 || clock>56 {
                release();out.events.append(.released)
            } else if active,let road,who.speed>2.5,road.gap<0.4,clock<15 {
                introduce(who,road,scene,&out)
            }
        }
        clearClock += phase == .clearing ? dt:0
        let previous=actors
        let clearing=phase == .clearing
        let engaged=active && !clearing && (road?.gap ?? 20)<1.55
        for i in actors.indices {
            var car=actors[i]
            let other=previous.first{$0.role != car.role}
            let didHit=Self.drive(&car,dt,who,road,scene,other,engaged,!touched,&out)
            if let contact=didHit,out.contact==nil {
                if touchCooldown<=0 && contact.cargoShock>0 {
                    out.contact=contact
                    touchCooldown=1.32
                    out.events.append(.contact(car.role));touched=true
                } else {
                    out.contact=Contact(role:contact.role,outward:contact.outward,
                                        deltaVelocity:contact.cargoShock==0 ? contact.deltaVelocity:contact.deltaVelocity*0.55,
                                        separation:contact.separation,bodyDamage:0,cargoShock:0)
                }
            }
            actors[i]=car
        }
        if clearing {
            actors.removeAll{car in
                clearClock>3.5 && distance_squared(who.p,car.p)>sq(128) &&
                    scene.visible?(car.p) != true
            }
            if actors.isEmpty {
                phase = .spent;out.events.append(.gone)
            }
        }
    }

    private mutating func introduce(_ who:Player,_ road:Anchor,_ scene:Scene,_ out:inout Response) {
        guard clock>0.92 else {return}
        let w=scene.world
        if spawned&1==0 {
            let gap=max(60,who.speed*2.4+24)
            for more:Float in [0,14,33,58] {
                guard let place=Self.trace(w,road.lane,road.s,-gap-more),
                      let car=Self.spawn(.pursuer,place.0,place.1,who,scene,nil) else {continue}
                actors.append(car);spawned|=1;out.events.append(.arrived(.pursuer))
                break
            }
        }
        if spawned&2==0 && clock>1.64 && distance_squared(who.p,entryPoint ?? who.p)>sq(13) {
            let lead=max(105,who.speed*3.1+70)
            // Prefer an intersecting feeder just ahead. Its driver passes
            // through the same fitted junction curve as ordinary traffic.
            for extra:Float in [0,24,43] {
                guard let at=Self.trace(w,road.lane,road.s,lead+extra),
                      at.0 != road.lane else {continue}
                let key=w.tail(at.0)
                let outlet=at.0
                let legs=(w.links[key] ?? []).map(\.flipped).filter{
                    $0.id != outlet.id && !w.roads[$0.id].ring &&
                        w.roads[$0.id].code != w.roads[outlet.id].code
                }
                for ref in legs {
                    let length=w.roads[ref.id].meters
                    let s=length-clamp(length*0.38,29,48)
                    let mergeGap=distance(w.nodes[key] ?? who.p,who.p)
                    if s>9,mergeGap>83 && mergeGap<164,
                       let car=Self.spawn(.cutoff,ref,s,who,scene,outlet) {
                        actors.append(car);spawned|=2;out.events.append(.arrived(.cutoff));return
                    }
                }
            }
            for extra:Float in [0,24,48] {
                guard let at=Self.trace(w,road.lane,road.s,lead+extra),
                      let car=Self.spawn(.cutoff,at.0,at.1,who,scene,nil) else {continue}
                actors.append(car);spawned|=2;out.events.append(.arrived(.cutoff));return
            }
        }
    }

    private static func anchor(_ w:Network,_ who:Player)->Anchor? {
        let hit=w.nearest(who.p)
        guard w.roads.indices.contains(hit.id),hit.dist<17,abs(dot(hit.f,who.direction))>0.54 else {return nil}
        let reverse=dot(hit.f,who.direction)<0
        let r=w.roads[hit.id]
        if reverse && r.ring {return nil}
        let ref=LaneRef(id:hit.id,reverse:reverse),s=reverse ? r.meters-hit.along:hit.along
        return Anchor(lane:ref,s:s,gap:hit.edge,lateral:(reverse ? -hit.side:hit.side)+r.style.lane)
    }

    private static func sample(_ w:Network,_ ref:LaneRef,_ s:Float)->RoadSample {
        let road=w.roads[ref.id]
        return road.sample(s,reverse:ref.reverse,offset:-road.style.lane)
    }

    // Follow the continuous arm when staging well beyond the hero.
    // Backwards tracing is a search for a legal *incoming* lane.
    private static func trace(_ w:Network,_ lane:LaneRef,_ start:Float,_ distance:Float)->(LaneRef,Float)? {
        var ref=lane,s=start+distance
        for _ in 0..<8 {
            let r=w.roads[ref.id]
            if s>=0 && s<=r.meters {return (ref,s)}
            let following=s>r.meters
            let key=following ? w.head(ref):w.tail(ref)
            let candidates=(w.links[key] ?? []).filter{$0.id != ref.id}
            let f=r.sample(following ? r.meters:0,reverse:ref.reverse).f
            var best:LaneRef?,value:Float = -0.25
            for arm in candidates {
                let next=following ? arm:arm.flipped,road=w.roads[next.id]
                if road.ring && next.reverse {continue}
                let heading=road.sample(following ? 0:road.meters,reverse:next.reverse).f
                let score=dot(heading,f)+(road.code==r.code ? 0.45:0)
                if score>value {best=next;value=score}
            }
            guard let next=best else {return nil}
            s += following ? -r.meters:w.roads[next.id].meters
            ref=next
        }
        return nil
    }

    private static func spawn(_ role:Role,_ ref:LaneRef,_ at:Float,_ who:Player,_ scene:Scene,_ merge:LaneRef?)->Actor? {
        let w=scene.world,r=w.roads[ref.id]
        guard !r.ring,at>10,r.meters-at>12 else {return nil}
        let q=sample(w,ref,at)
        let d=distance(q.p,who.p),sense=dot(unit(q.p-who.p),who.direction)
        let minDistance:Float=role == .pursuer ? 53:86
        let correctSide=role == .pursuer ? sense < -0.28:sense>0.26
        guard d>minDistance,correctSide,scene.visible?(q.p) != true,w.span(q.p,margin:0.5)==nil else {return nil}
        let speed:Float=role == .pursuer ? clamp(who.speed+3.7,11,20):clamp(who.speed*0.67,7.2,13.6)
        let footprint=OBB(q.p,body+V2(0.85,7.9),yawOf(q.f))
        guard scene.obstacles.allSatisfy({ obstacle in
            footprint.penetration(obstacle.box)<0 &&
                distance_squared(obstacle.box.p,q.p)>sq(8.5+length(obstacle.velocity)*0.42)
        }),roadRoom(q.p,q.f,scene) else {return nil}
        return Actor(role,ref,q,speed,merge:merge)
    }

    /// Low cost bounded on local roads. Set iteration is never used to
    /// choose a junction. Endpoints behind us use a legitimate loop.
    private static func routeCost(_ w:Network,_ from:String,_ to:String,_ avoid:Int)->Float {
        if from==to {return 0}
        var costs=[from:Float(0)],open=[from]
        for _ in 0..<27 {
            guard let i=open.indices.min(by:{
                let a=costs[open[$0]]!,b=costs[open[$1]]!
                return a==b ? open[$0]<open[$1]:a<b
            }) else {break}
            let here=open.remove(at:i),cost=costs[here]!
            if here==to {return cost}
            if cost>42 {break}
            for lane in w.links[here] ?? [] where lane.id != avoid {
                let road=w.roads[lane.id],target=w.head(lane)
                let trial=cost+road.meters/max(8,road.style.limit)
                if trial<costs[target,default:.infinity] {
                    costs[target]=trial
                    if !open.contains(target) {open.append(target)}
                }
            }
        }
        return .infinity
    }

    private static func next(_ car:Actor,_ target:Anchor?,_ who:Player,_ w:Network)->LaneRef? {
        let r=w.roads[car.lane.id],key=w.head(car.lane)
        let options=(w.links[key] ?? []).filter{$0.id != car.lane.id}
        if let merge=car.merge,options.contains(merge) {return merge}
        if let target,car.role == .pursuer,options.contains(target.lane) {return target.lane}
        let f=r.sample(r.meters,reverse:car.lane.reverse).f
        var value:Float = -.infinity,best:LaneRef?
        for option in options {
            let segment=w.roads[option.id],h=segment.sample(0,reverse:option.reverse).f
            var score=2.0*dot(f,h)+(r.code==segment.code ? 1.45:0)
            if let target,car.role == .pursuer {
                let route=routeCost(w,w.head(option),w.tail(target.lane),r.id)
                if route.isFinite {score+=8.0-min(14,(route+segment.meters/segment.style.limit)*0.44)}
                else {score+=dot(h,unit(who.p-car.p))*1.7}
            }
            if score>value {best=option;value=score}
        }
        return best
    }

    private static func fit(_ w:Network,_ lane:LaneRef,_ to:LaneRef)->Turn {
        let a=w.roads[lane.id],b=w.roads[to.id]
        let straight=dot(a.sample(a.meters,reverse:lane.reverse).f,b.sample(0,reverse:to.reverse).f)
        let reach:Float=(a.style.dual || b.style.dual) && straight>0.8 ? 21:straight<0.85 ? 8.1:3.4
        let before=min(reach,a.meters*0.37),after=min(reach,b.meters*0.37)
        let start=a.meters-before,p=sample(w,lane,start),q=sample(w,to,after)
        let handle=min(0.86*(before+after),max(1.7,distance(p.p,q.p)*(0.34+0.22*sat(1-straight))))
        var line=[RoadSample(p:p.p,f:p.f,s:0)]
        JunctionTurn.appendCurve(&line,to:q,handles:V2(handle,handle))
        let cap:Float=straight>0.95 ? b.style.limit:straight>0.7 ? 13:straight>0 ? 8.3:6.15
        return Turn(to:to,start:start,finish:after,limit:cap,points:line.map{TurnPoint(p:$0.p,f:$0.f,s:$0.s)})
    }

    private static func pose(_ w:Network,_ car:Actor,_ ahead:Float=0)->RoadSample {
        let a=car.station+ahead
        if let t=car.turn,a>=t.start {
            let d=a-t.start
            if d<t.length {return t.sample(d)}
            return sample(w,t.to,t.finish+d-t.length)
        }
        return sample(w,car.lane,a)
    }

    private static func roadRoom(_ p:V2,_ f:V2,_ scene:Scene)->Bool {
        let w=scene.world,c=scene.catalog,r=right(f)
        // Three tyre/bumper pairs also check the atlas where a bend grazes
        // a wall or curb. The body radius matches the player's contact rig.
        for reach:Float in [-1.84,0,1.84] {
            let point=p+f*reach
            if w.edgeDistance(point+r*0.93)>0.32 || w.edgeDistance(point-r*0.93)>0.32 {
                return false
            }
            if length_squared(c.obstruction(point,0.98))>0.0016 {return false}
        }
        return true
    }

    private static func drivenSpeed(_ car:Actor,_ dt:Float,_ target:Float,_ grip:Float)->Float {
        let acceleration:Float=car.role == .pursuer ? 3.95:2.75
        return max(0,car.speed+clamp(target-car.speed,-8.8*grip*dt,acceleration*grip*dt))
    }

    private static func obstructionPace(_ car:Actor,_ offset:Float,_ intent:Float,_ blocks:[Obstacle],
                                        _ scene:Scene)->Float {
        if blocks.isEmpty {return intent}
        let f=car.forward
        let limit=max(8,car.speed*1.31+4)
        let w=scene.world
        var cap=intent
        for block in blocks where distance_squared(car.p,block.box.p)<sq(limit+25) {
            let delta=block.box.p-car.p
            let along=dot(delta,f),side=abs(dot(delta,right(f))-(offset-car.offset))
            if along>0 && side<2.1 && abs(dot(-right(block.box.r),f))>0.78 {
                let gap=along-0.5*(body.y+block.box.half.y*2)
                cap=min(cap,Traffic.following(gap,max(0,dot(f,block.velocity)),car.speed))
            }
            for j in 1...7 {
                let d=limit*Float(j)/7
                let q=pose(w,car,d),r=right(q.f)
                let u=sat(d/max(5,car.speed))
                let at=q.p+r*mix(car.offset,offset,u)
                let own=OBB(at,body+V2(0.42,0.68),yawOf(q.f))
                var obstacle=block.box
                obstacle.p+=block.velocity*min(1.15,d/max(4,car.speed,intent))
                if own.penetration(block.box)>0 || own.penetration(obstacle)>0 {
                    let closest=max(0,d-limit/7-0.50)
                    cap=min(cap,sqrt(16*closest));break
                }
            }
        }
        return cap
    }

    private static func drive(_ car:inout Actor,_ dt:Float,_ who:Player,_ playerRoad:Anchor?,
                              _ scene:Scene,_ other:Actor?,_ engaged:Bool,_ mayPress:Bool,
                              _ out:inout Response)->Contact? {
        let w=scene.world,segment=w.roads[car.lane.id]
        let toHero=who.p-car.p,d=length(toHero)
        let forward=car.forward,separation=dot(toHero,forward)
        let same=playerRoad?.lane==car.lane && dot(who.direction,forward)>0.76
        let beforeBend=car.turn.map{car.station+max(20,car.speed*1.65)<$0.start} ?? true
        let safePlay=engaged && same && who.speed>5.6 && who.speed<23 &&
            beforeBend && car.passing==nil && segment.meters-car.station>24 && car.station>10
        car.yield=max(0,car.yield-dt)
        if !engaged {car.windup=0;car.play=0}
        if car.turn==nil && segment.meters-car.station<46,
           let next=next(car,engaged ? playerRoad:nil,who,w) {car.turn=fit(w,car.lane,next)}
        var offset:Float=0
        let pursuitPace=segment.style.limit*1.41+2.65
        var pace=car.role == .pursuer ? clamp(pursuitPace,10,27):clamp(segment.style.limit*0.83,7.1,16.5)
        var pressure=false
        let blocksHero=who.supported
        if engaged && car.role == .pursuer,same,separation>0 {
            let speed=who.speed
            pace=min(pace,speed+max(0,0.41*(separation-8.8)))
            let clear=other.map{distance_squared($0.p,who.p)>sq(15)} != false
            let cue=safePlay && mayPress && !car.struck && car.yield==0 && d<24 && d>4.7 &&
                clear && clearRunOut(who,scene)

            if cue {
                if !car.warned {car.warned=true;out.events.append(.warned(.pursuer))}
                car.windup+=dt
                pressure=car.windup>0.91 && car.windup<7.45
                if car.windup>=7.45 {car.windup=0;car.yield=4.5}
                if pressure {
                    pace=speed+mix(1.75,3.22,ease(5.2,11.6,d))
                    offset=clamp((playerRoad?.lateral ?? 0)*0.82+0.42,-0.78,1.12)
                }
            } else {car.windup=0}
            if car.yield>0 {pace=min(pace,max(3,speed-3.1))}
        }
        if engaged && car.role == .cutoff && !car.screened && car.merge==nil && separation<0 && d>=31 {
            pace=min(pace,6.8)
        }
        if engaged && car.role == .cutoff && !car.screened,same && separation<0 && d<44 {
            if !car.warned {car.warned=true;out.events.append(.warned(.cutoff))}
            car.play+=dt
            if car.play>0.78 && car.play<4.2 {
                pace=min(pace,d<7 ? max(5.8,who.speed+1.15):max(6.2,who.speed-4.6))
                // Keep one lane open. On the lane or trail the forward
                // driver gives way near the kerb and continues rolling.
                offset=segment.style.width>=9.3 ? 0.64:-0.78
            }
            if car.play>=4.2 {car.play=0;car.screened=true}
        }
        if !engaged {pace=min(14,max(7,segment.style.limit*0.78))}
        if let turn=car.turn {
            let distance=max(0,turn.start-car.station)
            pace=min(pace,sqrt(sq(turn.limit)+11.4*distance))
            offset=0
        } else {pace=min(pace,sqrt(11.4*max(0,segment.meters-car.station-0.2)))}

        var obstacles=scene.obstacles
        if let other {
            obstacles.append(.vehicle(other.p,other.yaw,.van,other.speed))
        }
        let hero=who.driving ? Obstacle(box:who.box,velocity:who.velocity):Obstacle.pedestrian(who.p,who.velocity)
        if blocksHero && !pressure {obstacles.append(hero)}
        if !pressure && car.play==0 {
            if let pass=car.passing, dot(pass.obstacle-car.p,forward)<(-6.9) {car.passing=nil}
            if car.passing==nil {car.passing=bypass(car,scene,obstacles:obstacles)}
            if let pass=car.passing {offset=pass.offset;pace=min(pace,11.3)}
        }
        pace=obstructionPace(car,offset,pace,obstacles,scene)
        let before=car
        let grip=1-0.20*sat(scene.wet)
        let near=pose(w,car,max(0.8,car.speed*0.18)),far=pose(w,car,max(2.4,car.speed*0.51))
        let curvature=abs(angle(yawOf(far.f)-yawOf(near.f)))/max(1.6,distance(near.p,far.p))
        pace=min(pace,sqrt((4.35*grip)/max(0.004,curvature)))
        var speed=drivenSpeed(car,dt,pace,grip)
        let targetLateral=clamp((offset-car.offset)*2.6,-0.83,0.83)
        car.sideways=mix(car.sideways,targetLateral,min(1,dt*4.1))
        if speed<0.65 {car.sideways*=max(0,1-dt*12)}
        car.offset+=car.sideways*dt
        let ahead=(car.speed+speed)*0.5*dt
        let aim=pose(w,car,ahead)
        let p=aim.p+right(aim.f)*car.offset
        let change=p-car.p
        let want=length_squared(change)>0.00002 ? yawOf(change):yawOf(aim.f)
        let yaw=angle(car.yaw+clamp(angle(want-car.yaw),-1.13*dt,1.13*dt))
        let axis=dir(yaw)
        let box=OBB(p,body,yaw)

        let hitsVehicle=obstacles.contains{ item in
            if distance_squared(item.box.p,box.p)>sq(8.8) {return false}
            return item.box.penetration(box)>0.015
        }
        var contact:Contact?
        let overlap=who.supported && who.driving && d<8.2 ? who.box.separate(box):V2.zero
        let depth=length(overlap)
        if depth>0 {
            let normal=overlap/depth
            let closing=max(0,dot(axis*speed-who.velocity,normal))
            if closing>0.22 || depth>0.017 {
                let selfClosing=max(0,-dot(who.velocity,normal))
                let ram=selfClosing > 2.0 && selfClosing>closing*0.68
                // Hold a solid nose when the hero rams. A nudge coming
                // from the rivals can only add a small amount of speed.
                let nudge=ram ? min(selfClosing+0.08,closing*0.73+0.58):min(1.68,closing*0.31+0.18)
                let scaled=engaged ? ease(0.23,1.05,closing):0
                let step=normal*min(0.36,depth+0.016)
                let moved=OBB(who.p+step,who.size,who.yaw)
                let free=roadRoom(moved.p,who.direction,scene) &&
                    !scene.obstacles.contains{moved.penetration($0.box)>0.02}
                contact=Contact(role:car.role,outward:normal,
                                deltaVelocity:free || ram ? normal*nudge:.zero,
                                separation:free ? step:.zero,
                                bodyDamage:scaled*min(5.75,max(0,0.88*closing-0.34)),
                                cargoShock:scaled*min(0.62,max(0,(closing-0.24)*0.145)))
            }
            if pressure {
                car.struck=true;car.windup=0;car.yield=5.2
            }
        }
        let moved=contact==nil && !hitsVehicle && roadRoom(p,axis,scene)
        if moved {
            car.p=p;car.yaw=yaw;car.station+=ahead;car.travelled+=length(change)
            if let t=car.turn,car.station>=t.start+t.length {
                car.station=t.finish+car.station-(t.start+t.length)
                car.lane=t.to;car.turn=nil
                if car.lane==car.merge {car.merge=nil}
            }
        } else {
            car.offset=before.offset;car.sideways=0
            speed=max(0,min(speed,car.speed-12.0*dt))
        }
        let heading=angle(car.yaw-before.yaw)
        car.steering=mix(car.steering,clamp(heading/max(0.002,dt*1.16),-1,1),min(1,dt*12))
        car.brakeLights=speed<before.speed-dt*0.6 || (speed<0.25 && pace<0.4)
        car.throttle=sat((speed-before.speed)/(dt*3.95))
        car.speed=speed
        return contact
    }

    private static func bypass(_ car:Actor,_ scene:Scene,obstacles:[Obstacle])->Pass? {
        let w=scene.world,r=w.roads[car.lane.id]
        guard !r.ring,!r.style.dual,r.style.width>=8.9 else {return nil}
        let f=car.forward
        for obstacle in obstacles where length_squared(obstacle.velocity)<0.55 {
            let delta=obstacle.box.p-car.p,d=dot(delta,f)
            guard d>4.5,d<25,abs(dot(delta,right(f)))<2.65 else {continue}
            let centre=pose(w,car,d)
            if OBB(centre.p,body+V2(0.4,1.10),yawOf(centre.f)).penetration(obstacle.box)<0 {continue}
            // Sweep a gentle shoulder move past the parked body. Use the
            // forecast lane centre, hence a curved street needs no script.
            for offset:Float in [1.65,2.22,2.83,3.40] {
                let ok=(1...12).allSatisfy {i in
                    let at=(d+7.0)*Float(i)/12
                    let q=pose(w,car,at)
                    let lateral=mix(car.offset,offset,ease(0,max(3.2,d-4.6),at))
                    let p=q.p+right(q.f)*lateral
                    let own=OBB(p,body+V2(0.21,0.29),yawOf(q.f))
                    guard roadRoom(p,q.f,scene) else {return false}
                    return !obstacles.contains{
                        if distance_squared($0.box.p,p)>sq(25) {return false}
                        var box=$0.box;box.p+=$0.velocity*min(1.7,at/max(5,car.speed))
                        return own.penetration(box)>0.02
                    }
                }
                if ok {return Pass(obstacle:obstacle.box.p,offset:offset)}
            }
        }
        return nil
    }

    private static func clearRunOut(_ who:Player,_ scene:Scene)->Bool {
        let f=who.direction
        let runway=OBB(who.p+f*9.5,who.size+V2(1.1,12.5),who.yaw)
        return !scene.obstacles.contains {
            if distance_squared($0.box.p,who.p)>sq(36) {return false}
            var ahead=$0.box;ahead.p+=$0.velocity*0.60
            return runway.penetration($0.box)>0.01 || runway.penetration(ahead)>0.01
        }
    }
}
