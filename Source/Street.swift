import Foundation
import simd

extension Network {
    // The old ferry road has no through traffic. Its junction still
    // cuts the A9 footway, including the wider apron near the stop line.
    func pedestrianEdge(_ p:V2)->Float {
        let d=edgeDistance(p)
        guard FirthBank.near(p) else {return d}
        return min(d,FirthBank.nearest(p).edge)
    }
}

struct Traffic {
    var ref:LaneRef
    var s:Float
    var speed:Float
    var wanted:Float
    var p:V2
    var yaw:Float
    var model:Vehicle
    var color:Int
    var lane:Int
    var wait:Float=0
    var footHornDue:Float=0
    var time:Float=0
    var stun:Float=0
    var braking=false
    var yielding=false
    var turn:JunctionTurn?
    var shoulder:Float=0
    var alerted:Float=0
    var travelled:Float=0
    var wheelTurn:Float=0
    var cairnSaleID:Int?
    var box:OBB {OBB(p,V2(model.width,model.length),yaw)}

    // Work in metres from the rear bumper. A driver must be able to
    // stop even when approaching the tail of a queue at motorway speed.
    static func following(_ gap:Float,_ leader:Float,_ speed:Float)->Float {
        let space=max(0,gap-2.15),v=max(0,leader)
        let braking=sqrt(sq(v)*0.64+20*space)
        if v<0.2 && space<0.28 {return 0}
        // Close the last few metres at walking speed, then hold the
        // brakes. Otherwise queues can creep forward for many seconds.
        let town=1-ease(2,11,speed)
        let cruise=v+(space-speed*(0.83-town*0.59))*(0.68+town*0.43)
        return max(0,min(braking,cruise))
    }
}
// Keep a turn decision until the rear wheels clear the junction. Sampling
// by arc length stops a short corner from making the car jump or crawl.
struct JunctionTurn {
    let from,to:LaneRef
    let start,finish,cap,hold:Float
    let node:V2
    let yields,roundabout:Bool
    let line:[RoadSample]
    var progress:Float=0
    var length:Float {line.last!.s}

    static func appendCurve(_ line:inout [RoadSample],to b:RoadSample,handles:V2) {
        let a=line.last!,c=a.p+a.f*handles.x,e=b.p-b.f*handles.y
        for k in 1...20 {
            let u=Float(k)/20,v=1-u
            let p=a.p*(v*v*v)+c*(3*v*v*u)+e*(3*v*u*u)+b.p*(u*u*u)
            let f=unit((c-a.p)*(v*v)+(e-c)*(2*v*u)+(b.p-e)*(u*u))
            let last=line.last!
            line.append(RoadSample(p:p,f:f,s:last.s+distance(last.p,p)))
        }
    }

    func sample()->RoadSample {
        let t=clamp(progress,0,length)
        var low=0,high=line.count-1
        while low+1<high {
            let mid=(low+high)/2
            if t<line[mid].s {high=mid} else {low=mid}
        }
        let a=line[low],b=line[high]
        let u=(t-a.s)/max(0.0001,b.s-a.s)
        return RoadSample(p:lerp(a.p,b.p,u),f:unit(lerp(a.f,b.f,u)),s:t)
    }
}

extension Game {
    func junction(_ car:Traffic,_ next:LaneRef)->JunctionTurn {
        let r=world.roads[car.ref.id],end=world.roads[next.id]
        let key=world.head(car.ref),node=world.nodes[key]!
        if key=="head",next==car.ref.flipped {
            let reach:Float=13.5
            let a=carSample(car.ref,r.meters-reach,car.lane)
            let b=carSample(next,reach,car.lane)
            return catalog.keeper.turnaround(car.ref,node,a,b)
        }
        let incoming=r.sample(r.meters,reverse:car.ref.reverse).f
        let outgoing=end.sample(0,reverse:next.reverse).f
        let turns=dot(incoming,outgoing)
        let arm=world.links[key] ?? []
        let roundabout = !r.ring && arm.contains{world.roads[$0.id].ring}
        let priority=world.priorityRoads[key] ?? []
        let turnAcross = !r.ring && priority.contains(r.id) && !priority.contains(end.id) && dot(right(incoming),outgoing)>0.04
        let crosses=turnAcross || (!r.ring && !priority.isEmpty && !priority.contains(r.id))
        let wide = (r.style.dual || end.style.dual) && turns>0.8
        let reach:Float=wide ? 21:(turns<0.85 ? 8.1:3.4)
        let before=min(reach,r.meters*0.37),after=min(reach,end.meters*0.37)
        let a=carSample(car.ref,r.meters-before,car.lane)
        let b=carSample(next,after,car.lane)
        let d=distance(a.p,b.p)
        let h=min(0.86*(before+after),max(1.7,d*(0.34+0.22*sat(1-turns))))
        var samples=[RoadSample(p:a.p,f:a.f,s:0)]
        JunctionTurn.appendCurve(&samples,to:b,handles:V2(h,h))
        let limit:Float=turns>0.95 ? end.style.limit*car.wanted:(turns>0.7 ? 14:(turns>0 ? 9:6.8))
        // On a skew approach the oncoming lane may be well before the
        // graph node. Protect the swept width of the priority carriageway.
        var hold=before+0.8
        if roundabout || crosses {
            let half=car.model.length*0.5
            if roundabout,let circle=world.circles.first(where:{abs(distance(node,$0.center)-$0.radius)<0.1}) {
                while hold<min(36,r.meters*0.56) {
                    let q=carSample(car.ref,r.meters-hold,car.lane)
                    if distance(q.p,circle.center)>circle.radius+half+2.95 {break}
                    hold+=0.65
                }
            } else if !turnAcross,let main=arm.first(where:{priority.contains($0.id)}) {
                let major=world.roads[main.id]
                let axis=right(major.sample(0,reverse:main.reverse).f)
                while hold<min(38,r.meters*0.56) {
                    let q=carSample(car.ref,r.meters-hold,car.lane)
                    if abs(dot(q.p-node,axis))>major.style.width*0.5+half+0.7 {break}
                    hold+=0.65
                }
            }
        }
        // At Penryn the harbour arm turns across both directions of the
        // A39 in a very short throat. Keep its queue clear of the left turn.
        if crosses && key=="penryn" && r.style == .quay {hold=max(hold,13.9)}
        return JunctionTurn(from:car.ref,to:next,start:r.meters-before,finish:after,
                            cap:min(end.style.limit*car.wanted,limit),hold:hold,node:node,
                            yields:roundabout || crosses,roundabout:roundabout,line:samples)
    }

    // Truro's two eastern arms run side by side before converging onto
    // the same roundabout lane. Hold a second arrival before its curve
    // so the first vehicle clears instead of both stopping at one nose.
    func truroMergeLimit(_ car:Traffic,_ turn:JunctionTurn)->Float? {
        guard turn.roundabout,turn.from==car.ref,world.head(turn.from)=="truroe",
              car.s<turn.start else {return nil}
        let distance=turn.start-car.s
        guard distance<max(21,car.speed*1.95) else {return nil}
        let lowerPriority=world.roads[turn.from.id].style == .quay
        let claimed=traffic.contains{other in
            guard let enter=other.turn,enter.to==turn.to,enter.from != turn.from else {return false}
            if other.ref==enter.to || (other.ref==enter.from && other.s>=enter.start) {return true}
            let approach=enter.start-other.s,style=world.roads[enter.from.id].style
            if world.roads[enter.from.id].ring {return approach>=0 && approach<max(18,other.speed*2)}
            return lowerPriority && style != .quay && approach>=0 && approach<max(5.5,other.speed*1.1)
        }
        let circling=state.sale?.chase.actors.contains{van in
            world.roads.indices.contains(van.lane.id) && world.roads[van.lane.id].ring &&
                world.head(van.lane)=="truroe" &&
                distance_squared(van.p,turn.node)<sq(max(20,van.speed*2))
        } ?? false
        guard claimed || circling else {return nil}
        let beforeMerge=max(0,distance-1.85)
        return min(beforeMerge*1.4,sqrt(beforeMerge*12))
    }

    // The straight sight lines used on the road extend into adjacent
    // bays here. Brake for footprints along the gravel turn instead.
    func headTurnLimit(_ car:Traffic,_ turn:JunctionTurn,_ index:Int)->Float {
        let look:Float=8
        func nearby(_ box:OBB)->Bool {distance_squared(box.p,car.p)<sq(13)}
        var obstacles=state.parked.filter(\.onStreet).map(\.box).filter(nearby)
        for other in traffic.indices where index != other && nearby(traffic[other].box) {
            obstacles.append(traffic[other].box)
        }
        let size=state.car.map{V2($0.model.width,$0.model.length)} ?? V2(0.84,0.84)
        let player=OBB(state.pos,size,state.yaw)
        if onPublicStreet && nearby(player) {obstacles.append(player)}
        if let cycle=state.streetCycleObstacle(car.p,13) {obstacles.append(cycle)}
        if obstacles.isEmpty {return turn.cap}
        var probe=car
        for step in 1...Int(look*4) {
            var pose=advanceTraffic(&probe,0.25)
            pose.p-=right(pose.f)*car.shoulder
            let body=OBB(pose.p,V2(car.model.width+0.25,car.model.length+0.25),yawOf(pose.f))
            if obstacles.contains(where:{body.penetration($0)>0}) {
                return sqrt(12*max(0,Float(step)*0.25-0.8))
            }
        }
        return turn.cap
    }

    func advanceTraffic(_ car:inout Traffic,_ step:Float)->RoadSample {
        if var turn=car.turn,car.ref==turn.to || car.s+step>=turn.start {
            if car.ref==turn.from && car.s<turn.start {
                turn.progress=car.s+step-turn.start
            } else {turn.progress+=step}
            if turn.progress>=turn.length {
                car.ref=turn.to
                car.s=turn.finish+turn.progress-turn.length
                car.turn=nil
            } else {
                let u=turn.progress/max(0.01,turn.length)
                if u>=0.5 {
                    car.ref=turn.to;car.s=turn.finish*(2*u-1)
                } else {
                    car.s=mix(turn.start,world.roads[turn.from.id].meters,2*u)
                }
                car.turn=turn
                return turn.sample()
            }
        } else {
            car.s+=step
        }
        return carSample(car.ref,car.s,car.lane)
    }
}

// Run a gait cycle by the distance covered, so a walker who stops at
// a kerb, or walks uphill, doesn't carry on sliding across the ground.
struct Gait {
    let stride,run,moving:Float
    init(_ speed:Float) {
        run=ease(1.9,6.1,speed)
        moving=ease(0,0.83,speed)
        stride=clamp(1.04+speed*0.41,1.10,3.58)
    }
    func advance(_ metres:Float,_ height:Float)->Float {tau*metres/(stride*height)}
}
struct Walker {
    var ref:LaneRef
    var s:Float
    var p:V2
    var yaw:Float
    var phase:Float
    var pace:Float
    var timer:Float
    var clothing:Int
    var panic:Float=0
    var side:Float
    var height:Float
    var kerb:Kerb?
    var nextCross:Float=0
    var quay:Int?
    var garden:Int?
    var verge:Float=0
    var cornerID:UInt=0
}
extension Game {
    func carSample(_ ref:LaneRef,_ along:Float,_ lane:Int=0)->RoadSample {
        let r=world.roads[ref.id]
        let dist=r.style.dual && lane==1 ? r.style.width*0.127:r.style.lane
        return r.sample(along,reverse:ref.reverse,offset:-dist)
    }
    // A newly streamed side road can put a car just 26 metres from a
    // dual carriageway. Give it the speed it could actually have reached
    // by braking for the give-way line from farther up that same road.
    // Turning is still decided later, with an unchanged random stream.
    func approachSpeed(_ car:Traffic)->Float {
        let road=world.roads[car.ref.id],gap=road.meters-car.s
        guard gap<38+sq(car.speed)/20,
              let priority=world.priorityRoads[world.head(car.ref)],!priority.contains(road.id),
              let major=world.links[world.head(car.ref)]?.first(where:{priority.contains($0.id)}) else {return car.speed}
        let stop=junction(car,major).hold
        return min(car.speed,sqrt(20*max(0,gap-stop-0.7)))
    }
    func spawnCrowd(){
        let p=state.pos
        let town=world.town(p,margin:80)
        let mainRoad=world.nearest(p,extended:true)
        var candidates=[Int]()
        let cell=Tile(p)
        for k in -2...2 {for j in -2...2 {
            if let group=world.drawing[cell.offset(j,k)] {
                var old = -1
                for q in group where q.id != old {candidates.append(q.id);old=q.id}
            }
        }}
        if candidates.isEmpty {return}
        // First light. Let the local boat trailer get up the single lane
        // before spawning through traffic. Existing road users still move.
        let firstService=state.morning.map{$0.f<14 && distance_squared(p,PipCar.bay)<sq(39)} ?? false
        let maxCars=state.trial != nil || firstService ? 0:(town == nil ? 8:16)
        spawnCairnSale(maxCars)
        let maxPeople=town == nil ? 3:27
        let original=state.clock<0.3
        for _ in 0..<48 where traffic.count<maxCars {
            let id=random.pick(candidates),road=world.roads[id]
            if road.style == .trail || road.ring {continue}
            let ref=LaneRef(id:id,reverse:random.chance(0.5))
            if traffic.filter({$0.ref==ref}).count>=max(1,Int(road.meters/92)) {continue}
            var s=random.range(4,max(5,road.meters-5))
            if id==mainRoad.id && road.meters>260 {
                s=(ref.reverse ? road.meters-mainRoad.along:mainRoad.along)+random.range(80,238)*(random.chance(0.5) ? 1:-1)
                if s<0 || s>road.meters {continue}
            }
            if road.meters-s<min(26,road.meters*0.39) {continue}
            let band=road.style.dual && random.chance(0.26) ? 1:0
            let sample=carSample(ref,s,band)
            let d=distance_squared(sample.p,p)
            if d<sq(original ? 34:102) || d>sq(275) || sample.p.y<72 {continue}
            if traffic.contains(where:{distance_squared($0.p,sample.p)<sq(15)}) {continue}
            if (state.streetCycleObstacle(sample.p)?.distanceTo(sample.p) ?? 5)<3.6 {continue}
            if !lotSpawnClear(sample.p,radius:3.75,convoy:state.sale?.chase) {continue}
            if MeridianSentries.enters(sample.p,radius:3.75) {continue}
            if state.parked.contains(where:{$0.onStreet && abs($0.p.y-sample.p.y)<6 && distance_squared($0.p,sample.p)<sq(5)}) {continue}
            let model:Vehicle=random.pick(road.style.dual ? [.truck,.van,.coupe,.hatch,.hatch,.taxi,.classic,.rally]:[.hatch,.coupe,.van,.rally,.taxi,.classic,.hatch])
            let wanted=random.range(0.81,1.06)*(band==1 ? 1.17:1)
            let v=min(road.style.limit*wanted,model.maxSpeed*0.91)
            var car=Traffic(ref:ref,s:s,speed:v,wanted:wanted,p:sample.p,yaw:yawOf(sample.f),model:model,color:random.pick(paints),lane:band)
            car.speed=approachSpeed(car)
            traffic.append(car)
        }
        for _ in 0..<70 where people.count<maxPeople {
            let road=world.roads[walkers.pick(candidates)]
            if road.ring || road.style == .motorway || road.style == .trail || road.meters<32 {continue}
            let ref=LaneRef(id:road.id,reverse:walkers.chance(0.5))
            let s=walkers.range(12,road.meters-12)
            let side:Float=(walkers.chance(0.5) ? -1:1)*(road.style.width*0.5+walkers.range(0.68,2.15))
            let sample=road.sample(s,reverse:ref.reverse,offset:side)
            let d=distance_squared(sample.p,p)
            if d<sq(original ? 8:48) || d>sq(162) {continue}
            if !original && world.town(sample.p,margin:10)==nil && walkers.chance(0.82) {continue}
            if MeridianSentries.enters(sample.p,radius:0.43) || world.pedestrianEdge(sample.p)<0.42 ||
                length(catalog.obstruction(sample.p,0.47))>0 || sample.p.y<4 || inlet(sample.p)<14 {continue}
            if (state.streetCycleObstacle(sample.p)?.distanceTo(sample.p) ?? 5)<0.44 {continue}
            if !lotSpawnClear(sample.p,radius:0.6,convoy:state.sale?.chase) {continue}
            if let p=state.morning,!p.boarding,PipMarch.onSet(sample.p) {continue}
            if people.contains(where:{distance_squared($0.p,sample.p)<4}) {continue}
            people.append(Walker(ref:ref,s:s,p:sample.p,yaw:yawOf(sample.f),phase:walkers.f()*tau,pace:walkers.range(0.78,1.68),timer:walkers.range(3,15),clothing:walkers.int(50),side:side,height:walkers.range(0.91,1.09)))
        }
    }
    func chooseNext(_ car:Traffic)->LaneRef? {
        let start=world.head(car.ref)
        var choices=(world.links[start] ?? []).filter{$0.id != car.ref.id && world.roads[$0.id].style != .trail}
        if choices.isEmpty {return car.ref.flipped}
        if choices.count==1 {return choices[0]}
        let current=world.roads[car.ref.id]
        let f=current.sample(current.meters,reverse:car.ref.reverse).f
        if current.style == .motorway && choices.count>1 {
            // On divided roads use the slow lane to leave on the left.
            // Never cut across a through lane or the central reservation
            // to take a side road in the final few metres.
            let exits=choices.filter{ ref in
                let r=world.roads[ref.id]
                if r.trunk || r.style == .motorway {return true}
                return car.lane==0 && dot(right(f),r.sample(0,reverse:ref.reverse).f)<0.04
            }
            if !exits.isEmpty {choices=exits}
        }
        if current.style == .avenue && !choices.contains(where:{world.roads[$0.id].ring}) {
            // Kerb lane turns left, offside lane turns right. In particular
            // the A5 approach has a side arm beside a through passing lane.
            // Crossing that lane at the last minute sideswipes an overtake.
            let exits=choices.filter { ref in
                let r=world.roads[ref.id]
                if r.trunk {return true}
                let lateral=dot(right(f),r.sample(0,reverse:ref.reverse).f)
                return abs(lateral)<0.12 || (lateral>0)==(car.lane==1)
            }
            if !exits.isEmpty {choices=exits}
        }
        if current.ring {
            if let exit=choices.first(where:{!world.roads[$0.id].ring}), random.chance(0.47) {return exit}
            if let ring=choices.first(where:{world.roads[$0.id].ring}) {return ring}
        }
        if random.chance(0.2) {return random.pick(choices)}
        choices.sort{dot(carSample($0,3).f,f)>dot(carSample($1,3).f,f)}
        return choices[0]
    }
    func updateTraffic(_ dt:Float) {
        let coach=coachOnStreet
        updateCairnSaleMode()
        crowdClock-=dt
        if crowdClock<=0 {
            crowdClock=0.47
            traffic.removeAll{distance_squared($0.p,state.pos)>sq(315) || ($0.wait>25 && distance_squared($0.p,state.pos)>sq(104)) ||
                              MeridianSentries.enters($0.box)}
            people.removeAll{distance_squared($0.p,state.pos)>sq(183) || MeridianSentries.enters($0.p,radius:0.31)}
            spawnCrowd()
            if FirthBank.near(state.pos,63) {startQuayShift()}
            if Redway.near(state.pos,139) {startGardenWalks()}
        }
        let playerP=state.pos,streetPlayer=onPublicStreet
        let keast=keastReservation()
        let localRoad=world.nearest(playerP)
        var offences=false
        for idx in traffic.indices {
            var car=traffic[idx]
            let priorWait=car.wait
            let r=world.roads[car.ref.id]
            let dist=distance_squared(playerP,car.p)
            var wish=min(car.model.maxSpeed*0.88,r.style.limit*car.wanted)
            let gap=r.meters-car.s
            car.stun=max(0,car.stun-dt)
            if car.turn==nil && gap<max(50,sq(car.speed)/14+31) {
                if let next=chooseNext(car) {
                    car.turn=junction(car,next)
                }
            }
            let f=dir(car.yaw)
            // A siren or an approaching driver's horn opens a corridor
            // on a two-way road. Drivers leave room inside the kerb.
            car.alerted=max(0,car.alerted-dt)
            var pull:Float=0
            if !r.style.dual && !r.ring && r.style != .trail {
                if streetPlayer && hornClock>0 && dist<sq(74) && dot(car.p-playerP,state.direction)>0 && state.driving {
                    car.alerted=max(car.alerted,2.6)
                }
                if streetPlayer && car.ref.id==localRoad.id && state.driving && dist<sq(81) &&
                    dot(state.direction,f) < -0.7 && localRoad.side*dot(state.direction,localRoad.f) > -1.55 {
                    car.alerted=max(car.alerted,1.6)
                }
                if state.law.cops.contains(where:{distance_squared($0.p,car.p)<sq(98)}) {car.alerted=3.4}
                if car.alerted>0 {
                    let space=r.style.width*0.5-r.style.lane-car.model.width*0.5-0.38
                    // Open the centre at a queue too. Fade across the
                    // actual turn, not across the full braking approach.
                    let fade=ease(1.8,10.2,min(car.s,gap))
                    pull=min(1.26,max(0,space))*fade
                    wish*=0.79
                }
            }
            car.shoulder+=clamp(pull-car.shoulder,-dt*0.76,dt*1.83)
            let wasYielding=car.yielding
            car.yielding=false
            if let turn=car.turn {
                let approach=turn.from==car.ref
                let remaining=approach ? max(0,turn.start-car.s):0
                wish=min(wish,sqrt(sq(turn.cap)+13*remaining))
                // A late arrival on the priority road can force a stop a
                // metre beyond the painted line. Keep braking until clear
                // even if we rolled past the point where a turn commits.
                // Slow before the sight line on a blind arm. A new gap
                // judgement at 5 m/s leaves less than a metre of run-on.
                if approach && turn.yields && gap>turn.hold-0.6 {
                    wish=min(wish,sqrt(sq(5.1)+16*max(0,gap-turn.hold-1.5)))
                }
                let canWait=gap>turn.hold-0.6 || (wasYielding && gap>max(2.8,turn.hold-3.8))
                if approach && turn.yields && canWait && gap<turn.hold+max(22,sq(car.speed)/17+12) {
                    let incoming=playerP-turn.node
                    let major=world.priorityRoads[world.head(car.ref)] ?? []
                    let priority=localRoad.id>=0 && (world.roads[localRoad.id].ring || major.contains(localRoad.id))
                    // A through road with a central reserve has a second
                    // pair of lanes to clear. Include the time needed to
                    // move the rear end of a lorry past the far-side line.
                    let divided=major.contains{world.roads[$0].style.dual}
                    let window:Float=turn.roundabout ? 1.85:divided ? 3.58:2.94
                    let conflict=turn.roundabout ? Float(17):turn.hold+4
                    let approaching=dot(incoming,state.direction)<3.5 && length_squared(incoming)<sq(max(conflict,abs(state.speed)*window+9))
                    // Direct overlap takes priority at a graph node. At that
                    // point two roads can tie in the nearest-road query.
                    let inJunction=length_squared(incoming)<sq(5.25)
                    let crossing=priority && localRoad.id != r.id && approaching && (abs(state.speed)>0.5 || length_squared(incoming)<sq(7))
                    // The nearest centreline can switch to this approach
                    // as a through car passes across the mouth. Hold for
                    // its rear bumper, even in the outermost motorway lane.
                    let overlap=divided && wasYielding && localRoad.id==r.id &&
                        length_squared(incoming)<sq(12.25) && abs(state.speed)>0.5 &&
                        abs(dot(f,state.direction))<0.86
                    let nearPlayer=streetPlayer && state.driving && (inJunction || crossing || overlap)
                    let leftMerge = !r.style.dual && !turn.roundabout && world.roads[turn.to.id].style == .motorway &&
                        dot(right(turn.line[0].f),turn.line.last!.f) < -0.35
                    let axis=right(turn.line.last!.f)
                    func edge(_ p:V2,_ f:V2,_ vehicle:Vehicle,_ side:Float)->Float {
                        let reach=(abs(dot(f,axis))*vehicle.length+abs(dot(right(f),axis))*vehicle.width)*0.5
                        return dot(p-turn.node,axis)+side*reach
                    }
                    let mergeEdge=leftMerge ? turn.line.map{edge($0.p,$0.f,car.model,1)}.max() : nil
                    let occupied=traffic.contains { other in
                        guard other.ref.id != car.ref.id else {return false}
                        let priority=world.roads[other.ref.id]
                        guard priority.ring || (!turn.roundabout && major.contains(other.ref.id)) else {return false}
                        let delta=other.p-turn.node
                        let nearby=length_squared(delta)<sq(7)
                        guard nearby || (dot(delta,dir(other.yaw))<1.8 && other.speed>0.6 &&
                            length_squared(delta)<sq(max(conflict,other.speed*min(2.43,window)+6))) else {return false}
                        // Give way to any movement that can enter the merge
                        // lane. Ignore a motorway through movement only
                        // when its swept body stays beyond the turn's edge.
                        if let mergeEdge,let through=other.turn,
                           major.contains(through.from.id),major.contains(through.to.id),
                           world.roads[through.from.id].style == .motorway,world.roads[through.to.id].style == .motorway,
                           (through.to != turn.to || other.lane != car.lane) {
                            let border=mergeEdge+0.65
                            if through.line.allSatisfy({edge($0.p,$0.f,other.model,-1)>border}) {
                                let reach=(car.model.length+other.model.length)*0.5+1.4
                                let nearTurn=turn.line.contains{distance_squared($0.p,other.p)<sq(reach)}
                                if !nearTurn || edge(other.p,dir(other.yaw),other.model,-1)>border {return false}
                            }
                        }
                        return true
                    }
                    if nearPlayer || occupied {
                        car.yielding=true
                        wish=min(wish,gap-turn.hold<0.38 ? 0:(gap-turn.hold)*0.91)
                    }
                }

            }
            if let coach,let cap=coach.limit(car) {wish=min(wish,cap)}
            if let vans=state.sale?.chase,!vans.actors.isEmpty {
                if let cap=lotStreetLimit(car.p,car.yaw,car.model,car.speed,convoy:vans) {wish=min(wish,cap)}
                if let turn=car.turn,let cap=lotJunctionLimit(car,turn,gap,convoy:vans) {wish=min(wish,cap)}
            }
            if let turn=car.turn,let limit=truroMergeLimit(car,turn) {wish=min(wish,limit)}
            let look=max(13,car.speed*1.47+8,sq(car.speed)/19+13)
            let merging=r.style.dual && gap<max(52,car.speed*3.6) && car.turn.map{!world.roads[$0.to.id].style.dual}==true
            for other in traffic.indices where idx != other {
                let b=traffic[other]
                // After merging onto a shared lane, the arc distance
                // determines who leads. A turning car can still be pointing
                // across the other car's nose. Two projections can then
                // disagree and leave both drivers waiting for one another.
                if car.ref==b.ref && (!r.style.dual || b.lane==car.lane || merging) {
                    let ahead=b.s-car.s
                    if (ahead>0 || (ahead==0 && other<idx)) && ahead<look {
                        wish=min(wish,Traffic.following(ahead-(car.model.length+b.model.length)*0.5,b.speed,car.speed))
                    }
                    continue
                }
                if r.ring && !world.roads[b.ref.id].ring && (b.turn?.yields==true || dot(f,dir(b.yaw))<0.8) {continue}
                if !r.ring && b.ref.id != r.id && dot(f,dir(b.yaw))<0.43 {continue}
                let delta=b.p-car.p, along=dot(f,delta)
                if along<=0 || along>look || abs(dot(right(f),delta))>2.2 || dot(f,dir(b.yaw)) < -0.4 {continue}
                let clear=along-(car.model.length+b.model.length)*0.5
                let lead=max(0,dot(f,dir(b.yaw))*b.speed)
                wish=min(wish,Traffic.following(clear,lead,car.speed))
            }
            // On a bend the vehicle ahead can be outside the straight
            // sight line even though its braking distance is inside it.
            // During a U-turn s represents progress through the turn.
            // A person beyond the road end projects onto that synthetic
            // station. Use their physical position once the turn begins.
            let reversingLane=car.turn.map {
                $0.to==$0.from.flipped && (car.ref==$0.to || car.s >= $0.start)
            } ?? false
            if streetPlayer && !reversingLane && localRoad.id==car.ref.id && dist<sq(look+8) {
                let forward:Float=car.ref.reverse ? -1:1
                let ahead=(car.ref.reverse ? r.meters-localRoad.along:localRoad.along)-car.s
                let side=localRoad.side*forward+car.shoulder
                let offset=r.style.dual && car.lane==1 ? r.style.width*0.127:r.style.lane
                let throughTurn=car.turn?.to==car.ref || car.stun>0 || dist<sq(5)
                let clearBehind=throughTurn && dot(playerP-car.p,f) < -0.14
                // On a dual carriageway a driver can be partway through a
                // lane change long before the cars' widths overlap. Look at
                // the velocity across the local tangent, including tyre slip.
                let velocity=state.driving ? state.direction*state.speed+right(state.direction)*state.slide:state.velocity
                let lead=dot(localRoad.f,velocity)*forward
                let lateral=dot(right(localRoad.f),velocity)*forward
                let offsetNow=side+offset
                let crossingLane=r.style.dual && state.driving && lead>2 && side<0 &&
                    abs(offsetNow)<4.9 && offsetNow*lateral < -1.85 &&
                    abs(offsetNow)-abs(lateral)*0.91<2.32
                if ahead>0 && !clearBehind && (abs(offsetNow)<(state.driving ? 2.25:1.6) || crossingLane || (merging && state.driving && side<0)) {
                    let clear=ahead-(car.model.length+(state.car?.model.length ?? (state.cycling ? 1.78:0.82)))*0.5
                    wish=min(wish,Traffic.following(clear,lead,car.speed))
                }
            }
            let headTurn=reversingLane && car.turn?.node==world.nodes["head"]
            if headTurn,let turn=car.turn {wish=min(wish,headTurnLimit(car,turn,idx))}
            let delta=playerP-car.p
            if streetPlayer && !headTurn && (reversingLane || localRoad.id != car.ref.id || dist<sq(13)) && dist<sq(look+6) && dot(delta,f)>0 && abs(dot(delta,right(f)))<(state.driving ? 2.35:1.65) {
                let clearance=dot(delta,f)-(car.model.length+(state.car?.model.length ?? (state.cycling ? 1.78:0.82)))*0.5
                let lead=state.driving ? state.speed*dot(f,state.direction):dot(f,state.velocity)
                wish=min(wish,Traffic.following(clearance,lead,car.speed))
            }
            if let morning=state.morning {wish=min(wish,morningTrafficLimit(car,look,morning))}
            if state.tow != nil,let limit=haulingTrafficLimit(car,look) {wish=min(wish,limit)}
            // Keep the car you just left solid to passing AI.
            for parked in state.parked where parked.onStreet && !headTurn && abs(parked.p.y-car.p.y)<look+5 && abs(parked.p.x-car.p.x)<look+5 {
                let v=parked.p-car.p,along=dot(f,v)
                if along>0 && along<look+4 && abs(dot(right(f),v))<0.53*(parked.model.width+car.model.width) {
                    let clearance=along-(parked.model.length+car.model.length)*0.5
                    wish=min(wish,Traffic.following(clearance,0,car.speed))
                }
            }
            if let rack=state.streetCycleObstacle(car.p,look+4) {
                let v=rack.p-car.p,along=dot(f,v)
                let across=abs(dot(f,rack.r)),aligned=abs(dot(right(f),rack.r))
                let width=rack.half.x*aligned+rack.half.y*across
                if along>0 && abs(dot(right(f),v))<width+car.model.width*0.5 {
                    let gap=along-car.model.length*0.5-(rack.half.x*across+rack.half.y*aligned)
                    wish=min(wish,Traffic.following(gap,0,car.speed))
                }
            }
            if let block=state.law.getaway?.roadblock {
                let delta=block-car.p,z=dot(delta,f)
                if z>0 && z<look+7 && abs(dot(right(f),delta))<car.model.width*0.5+2.1 {
                    wish=min(wish,Traffic.following(z-car.model.length*0.5-2.1,0,car.speed))
                }
            }
            if !displacedDrivers.isEmpty,let cap=displacedDriverTrafficLimit(car) {wish=min(wish,cap)}
            if MultiStorey.near(car.p,40) {
                for cop in state.law.cops where cop.sentry != nil {
                    if let cap=MeridianSentries.yieldForPost(car,cop,look) {wish=min(wish,cap)}
                }
            }
            let zebra=zebraLimit(car,r)
            if let zebra {wish=min(wish,zebra)}
            let crossing=keast?.yieldLimit(car.box,f,car.speed)
            if let crossing {wish=min(wish,crossing)}
            if car.stun>0 {wish=0}
            car.braking=car.speed>wish+1 || ((zebra != nil || crossing != nil) && wish<0.5)
            car.speed+=clamp(wish-car.speed,-dt*14,dt*4.1)
            car.wait=car.speed<0.25 ? car.wait+dt:0
            car.time+=dt
            var before=car
            before.wait=priorWait
            var target=advanceTraffic(&car,car.speed*dt)
            target.p-=right(target.f)*car.shoulder
            let rotation=clamp(angle(yawOf(target.f)-car.yaw),-dt*3.65,dt*3.65)
            car.yaw+=rotation
            let desiredSteer=atan(rotation*car.model.length*0.65/max(0.025,dt*car.speed))
            car.wheelTurn=mix(car.wheelTurn,clamp(desiredSteer*2.3,-1,1),min(1,dt*9))
            car.travelled+=car.speed*dt
            car.p+=unit(target.p-car.p)*min(distance(target.p,car.p),dt*(car.speed+min(4,car.speed*0.6)))
            keepTrafficClear(&car,before,traffic[idx].shoulder,dt,keast:keast)
            if MeridianSentries.enters(car.box) {
                car=before;car.speed=0;car.braking=true;car.wait=priorWait+dt
            }
            maybeHonkAtJo(&car)
            if streetPlayer,let model=state.car?.model,distance_squared(state.pos,car.p)<sq(9) {
                let hero=OBB(state.pos,V2(model.width,model.length),state.yaw)
                let push=hero.separate(car.box)
                if push != .zero {
                    let normal=unit(push),forward=state.direction,lateral=right(forward)
                    let speed=state.speed,trafficSpeed=car.speed
                    let motion=forward*speed+lateral*state.slide
                    let roadAxis=target.f
                    let alignment=dot(normal,roadAxis)
                    let ratio=model.mass/car.model.mass
                    let held=state.busLocked || displacementBlocksEntry || state.ride?.stopping==true
                    // Keep the whole footprint solid, including while an
                    // interrupted driver waits to rejoin their lane.
                    let share:Float=held || MeridianSentries.enters(OBB(hero.p+push,V2(model.width,model.length),state.yaw)) ?
                        1:0.25+0.20*abs(alignment)
                    state.pos+=push*(1-share)
                    car.p-=push*share
                    if MeridianSentries.enters(car.box) {car.p+=push*share;car.speed=0}
                    // Use speed along the lane, not movement from easing
                    // back onto the spline or the mesh's lagging yaw.
                    let closing=max(0,dot(roadAxis*trafficSpeed-motion,normal))
                    if closing>0 {
                        // Transfer only closing speed along the contact
                        // normal. Traffic can accelerate along its lane,
                        // while Jo can also slide across it.
                        let impulse=held ? closing/max(0.2,sq(alignment)*ratio):closing/(1+sq(alignment)*ratio)
                        car.speed=max(0,car.speed-impulse*ratio*alignment)
                        if !held {
                            let received=closing+(car.speed-trafficSpeed)*alignment
                            state.speed+=dot(forward,normal)*received
                            state.slide+=dot(lateral,normal)*received
                        }
                    }
                    if closing>4 {
                        emit("car conflict at \(hero.p), ours \(forward) speed \(speed), theirs \(car.p) dir \(dir(car.yaw)) v \(trafficSpeed) S \(car.s) on \(r.a) - \(r.b)")
                        impact(min(17,closing*0.34),"Traffic contact",from:-normal)
                        let atFault=dot(car.p-hero.p,forward)*sign(speed)>0.4
                        if closing>23 && atFault && abs(speed)>6 &&
                            (localRoad.side*dot(localRoad.f,forward)>0 || abs(speed)*2.23694>52) {offences=true}
                    }
                }
            }
            traffic[idx]=car
        }
        for idx in people.indices {
            var w=people[idx]
            if w.quay==nil && w.garden==nil {w.timer-=dt}
            w.panic=max(0,w.panic-dt)
            if streetThreat(w.p) {w.panic=max(w.panic,1.75)}
            if streetPlayer && state.cycling && hornClock>0 && distance_squared(playerP,w.p)<sq(11) && dot(w.p-playerP,state.direction)>0 {w.panic=2.1}
            let before=w
            if let i=w.garden {
                walkGarden(&w,catalog.gardenRoutes[i],dt)
                keepScriptedWalker(before,&w)
                people[idx]=w
                continue
            }
            if let i=w.quay {
                workQuay(&w,QuayShift.routes[i],dt)
                keepScriptedWalker(before,&w)
                people[idx]=w
                continue
            }
            if visitZebra(&w,dt) {
                keepScriptedWalker(before,&w)
                people[idx]=w
                continue
            }
            let speed=w.strideSpeed
            if w.timer < -2.5 {w.timer=walkers.range(4,13)}
            let road=world.roads[w.ref.id]
            w.s+=speed*dt
            if w.s>road.meters-11 {w.ref=w.ref.flipped;w.s=11.1;w.side*=(-1)}
            let shift=w.panic>0 ? sign(w.side)*2.4:0
            let step=road.sample(w.s,reverse:w.ref.reverse,offset:w.side+shift)
            let wish=w.p+unit(step.p-w.p)*min(speed*dt,distance(step.p,w.p))
            let dest=keepWalkerOnFoot(from:w.p,to:wish,sidestep:true)
            if distance_squared(w.p,dest)<0.000001 && dest != wish {
                w.ref=before.ref;w.s=before.s;w.side=before.side
            }
            var correction=catalog.obstruction(dest,0.29,absent:state.roadLampFalls)
            if state.lampFalls != nil {correction+=fallingLampPush(dest+correction,0.29,w.height*1.74)}
            if let coach {correction+=coach.vehicleBox.push(dest,radius:0.34)}
            if let rack=state.streetCycleObstacle(dest) {correction+=rack.push(dest,radius:0.34)}
            for a in state.parked where a.onStreet && abs(a.p.y-dest.y)<5 && abs(a.p.x-dest.x)<4 {correction+=a.box.push(dest,radius:0.34)}
            let onSet=state.morning.map{!$0.boarding && PipMarch.onSet(dest) && !PipMarch.onSet(w.p)} ?? false
            if onSet || MeridianSentries.enters(wish,radius:0.34) || length_squared(correction)>0.0001 ||
                world.floorY(dest)<0.5 || world.pedestrianEdge(dest)<0.31 {
                w.ref=w.ref.flipped;w.s=road.meters-w.s;w.side*=(-1);w.timer=0
            } else {
                w.phase+=Gait(speed).advance(distance(w.p,dest),w.height)
                w.p=dest
            }
            w.yaw+=clamp(angle(yawOf(step.f)-w.yaw),-dt*5,dt*5)
            people[idx]=w
        }
        if offences && state.law.grace<=0 {wanted(min(3,state.law.level+1),"Dangerous driving")}
    }
    func wanted(_ level:Int,_ why:String) {
        if state.law.level==0 && (listeningIn || state.policeLog != nil) {band.start(self,why)}
        let escalation=state.law.level==0 || level>state.law.level
        if state.job==nil || state.tow?.step == .deliver {
            // A fresh incident (including theft from a driver) identifies the
            // current subject even if the earlier sighting was a different car.
            let subject=PatrolSubject(state)
            if state.law.getaway==nil {state.law.getaway=Getaway(reported:subject)}
            state.law.getaway?.identify(subject)
            state.law.getaway?.sweep=[]
        }
        state.law.level=max(level,state.law.level)
        if state.law.level==3 {state.law.getaway?.pursuitPace=nil}
        state.law.cold=0;state.law.grace=6;state.law.seen=true
        state.law.rewardable=true
        state.law.descriptionAtReport=PatrolSubject(state)
        state.law.sighting(state.pos,state.yaw,state.speed,storey:state.storey)
        if escalation {
            state.law.spawn=0;state.law.elapsed=0;state.law.arrest=0
            say("Wanted  /  "+why,3.3);sound?(.wrong);emit("wanted \(state.law.level): "+why)
        }
    }
    func updateLaw(_ dt:Float,footTravel:Float?=nil) {
        if outbound != nil {flyAway(dt)}
        state.law.grace=max(0,state.law.grace-dt)
        guard state.law.level>0 else {return}
        var law=state.law
        let keast=keastReservation()
        let redCab=state.boxOffice?.stage == .run
        let verified=redCab && state.boxOffice?.confirmed==true && state.law.descriptionAtReport==PatrolSubject(state)
        law.elapsed+=dt;law.spawn-=dt
        let p=state.pos
        let f=state.direction,streetPlayer=onPublicStreet
        if law.report==nil {
            law.report=law.path.last ?? TracePoint(p:p,yaw:state.yaw,storey:state.storey)
        }
        let alert=law.report!
        // Older saves or a failed separation must never leave a unit
        // physically occupying a different floor of Meridian.
        law.cops.removeAll{MultiStorey.near($0.p,3.5) && MeridianSentries.enters($0.hull)}
        let guarding = !verified && prepareSentries(&law,alert)
        if !verified && law.spawn<=0 && law.cold<3 {
            if guarding {
                if law.cops.count<law.level+2,let car=sendSentry(law) {
                    law.cops.append(car);law.spawn=1.14
                } else {law.spawn=0.28}
            } else if law.cops.filter({$0.reserveSentry != true}).count<law.level {
                if deployRoadblock(&law,alert) {
                    law.spawn=2.7
                } else if let car=sendPatrol(law,alert) {
                    law.cops.append(car)
                    law.spawn=redCab ? 3.9:2.7
                } else {law.spawn=0.2}
            }
        }
        // All units receive the same latest sighting. While no one has
        // eyes on the player, the trace freezes and a short projected
        // search fans out around the last report.
        let observed=verified ? law.cops.map{_ in false}:classifyPatrolSightings(&law,dt)
        let visible=observed.contains(true)
        if law.getaway != nil && law.seen && !visible && law.level>1 {
            law.getaway?.sweep=patrolSweep(alert)
        }
        let pace=state.motoring ? state.speed:(footTravel.map{$0/max(0.001,dt)} ?? length(state.velocity))
        if visible {
            // Foot pace is for the arrest threshold. The vehicle lead
            // calculation would aim through the runner when cornering.
            law.descriptionAtReport=PatrolSubject(state)
            law.sighting(p,state.yaw,state.speed,storey:state.storey)
            if law.getaway==nil && state.job==nil {law.getaway=Getaway(reported:PatrolSubject(state))}
        }
        let mark=law.report ?? alert
        let known=law.reportedSpeed ?? 0
        var near=false
        var hero=state.car.map{OBB(p,V2($0.model.width,$0.model.length),state.yaw)} ?? OBB(p,V2(repeating:0.82))
        for k in law.cops.indices {
            var unitCar=law.cops[k]
            let before=unitCar,v=unitCar.p
            let range=distance(v,p)
            if let block=law.getaway?.roadblock,block==v {
                law.cops[k].lost=observed[k] ? 0:unitCar.lost+dt
                if streetPlayer && range<10 {
                    if state.driving || state.cycling {roadblockContact(unitCar,hero)}
                    hero.p=state.pos
                    if observed[k] && hero.penetration(unitCar.hull) > -1.16 && abs(pace)<4.2 {near=true}
                }
                continue
            }
            if observed[k] {unitCar.lost=0} else {unitCar.lost+=dt}
            let predicted=dir(mark.yaw)
            let drift:Float=visible ? 0:ease(0,3,law.cold)
            let probeSide:Float=k==0 ? 0:(k==1 ? -1:1)
            let ahead=clamp(known*0.34,0,9)+drift*clamp(known*0.55,0,17)
            var goal=mark.p+predicted*ahead+right(predicted)*(probeSide*drift*5.8)
            var traceRange:Float=16
            if !visible && law.cold>1.8,let points=law.getaway?.sweep,!points.isEmpty {
                goal=points[k % points.count]
                traceRange=44
            }
            let separationKnown=distance(v,mark.p)
            if (redCab || state.demo != nil) && visible {traceRange=8.6}
            if separationKnown>traceRange && law.path.count>4 {
                var nearest=law.path.count-1,least=Float.infinity
                for j in law.path.indices.reversed(){
                    let cost=distance_squared(v,law.path[j].p)
                    if cost<least {nearest=j;least=cost}
                }
                let look=redCab ? max(2,Int(unitCar.speed*0.175)):max(3,Int(unitCar.speed*0.23))
                goal=law.path[min(law.path.count-1,nearest+look)].p
            }
            let order=unitCar.sentry.map{MeridianSentries.post($0).approach(unitCar)}
            let sweep=guarding && order==nil ? meridianSweepAim(unitCar):nil
            if let order {goal=order.aim}
            else if let sweep {goal=sweep}
            else {goal=meridianChaseAim(unitCar,goal)}
            var top=Float(16+law.level*6)+min(4,law.elapsed*0.21)
            if sweep != nil {top=min(top,13)}
            // Patrol saloons are quick on a trunk road. A blind single
            // carriageway, loose track or farm gate costs them speed.
            let location=world.nearest(v)
            if location.id>=0 {
                let road=world.roads[location.id]
                if road.style == .lane {top=min(top,road.style.limit+4.8)}
                if road.style == .trail {top=min(top,road.style.limit+3)}
            }
            // Reported stolen by the venue, with its box office and
            // takings aboard. Hold a line behind it down the tenements.
            if redCab && distance_squared(v,Canting.centre)<sq(560) {
                top=min(top,13.9+Float(law.level-1)*1.7)
            }
            // Keep a patrol on a pursuit line inside the shopping grid.
            // The small roundabouts and dropped kerbs cost the saloon
            // more time than the straights between them.
            if state.demo != nil && distance_squared(v,MultiStorey.centre)<sq(815) {
                top=min(top,16.9+1.7*Float(law.level-1))
            }
            let (dirt,grass)=tyreSurface(v,location)
            if dirt {top=min(top,Vehicle.patrol.maxSpeed*roadGrip(.patrol,dirt,grass))}
            if !visible {top=min(top,max(2,distance(goal,v)*0.84+4))}
            let (aim,speed)=order.map{($0.aim,$0.speed)} ?? unitCar.shadow(law.cops,k,goal,top)
            let turn=order?.held==true ? 0:angle(yawOf(aim-v)-unitCar.yaw)
            var desired=min(speed,separationKnown*1.35+abs(known)*0.81+2)*(1-sat(abs(turn)*0.59)*0.79)
            if order==nil && !visible && distance_squared(v,goal)<sq(2.8) {desired=0}
            // At the back bumper, match the subject instead of repeatedly
            // accelerating into it. The other unit can move up the flank.
            if streetPlayer && visible,let model=state.car?.model,dot(dir(unitCar.yaw),f)>0.73 {
                let d=p-v,along=dot(f,d)
                let follow=max(0,state.speed)
                let half=(model.length+Vehicle.patrol.length)*0.5
                let braking:Float=2*13.2
                // A fast approach needs more than the ordinary following
                // range when the subject has already stopped.
                let reach=max(27,(sq(unitCar.speed)-sq(follow))/braking+half+2)
                if range<reach && along>0 && abs(dot(right(f),d))<2.35 {
                    let gap=along-half
                    let margin:Float=redCab ? 0.42+3.6*ease(1.3,5,follow):0.42+min(0.65,follow*0.05)
                    let closing=max(0,gap-margin)
                    let safe=sqrt(sq(follow)+braking*closing)
                    desired=min(desired,min(safe,follow+1.58*closing))
                    // At parking speeds officers need to stay close enough
                    // for an arrest even when both cars are near stationary.
                    if follow<1 && gap>0.8 {desired=max(0.68,desired)}
                }
            }
            if !displacedDrivers.isEmpty,let cap=displacedDriverTrafficLimit(v,unitCar.yaw,.patrol,unitCar.speed) {
                desired=min(desired,cap)
            }
            if let cap=lotStreetLimit(v,unitCar.yaw,.patrol,unitCar.speed,convoy:state.sale?.chase) {desired=min(desired,cap)}
            if let cap=keast?.yieldLimit(unitCar.hull,dir(unitCar.yaw),unitCar.speed) {desired=min(desired,cap)}
            if redCab && visible {
                desired=unitCar.paceTaxi(p,f*state.speed,desired)
            }
            if verified {desired=0}
            unitCar.speed+=clamp(desired-unitCar.speed,-dt*15,dt*8.8)
            // The same steering rack as a player-driven Division 6. At
            // speed the crew can no longer pirouette at 124 degrees/sec.
            // Allow a tight manoeuvre at a crawl when boxed in.
            let rate=Vehicle.patrol.steeringLimit(unitCar.speed)
            let limit=min(rate,15/max(6,unitCar.speed))
            unitCar.yaw+=clamp(turn,-dt*limit,dt*limit)
            unitCar.lastHit-=dt
            let probe=order?.held==true ? v:v+dir(unitCar.yaw)*unitCar.speed*dt
            let collision=catalog.obstruction(probe,1.06,absent:state.roadLampFalls)+catalog.countryCollision(probe,1.06)
            unitCar.p=probe+collision
            if length_squared(collision)>0.00001 || floorHazard(probe) {
                unitCar.speed*=0.78;unitCar.stuck+=dt
                if floorHazard(probe) {unitCar.p=v}
                if unitCar.stuck>0.55 {unitCar.yaw+=dt*3.5}
            } else {unitCar.stuck=max(0,unitCar.stuck-dt*0.1)}
            if MeridianSentries.enters(unitCar.hull) {
                unitCar.p=v;unitCar.yaw=before.yaw;unitCar.speed=0
            }
            let separation=streetPlayer && range<9 ? -unitCar.hull.penetration(hero):range
            if streetPlayer && observed[k] && separation<1.16 && abs(pace)<4.2 {near=true}
            if separation<0 && unitCar.lastHit<=0 && state.driving {
                // Only motion into the contact surface transfers energy.
                // A parallel sideswipe has very little closing velocity.
                let normal=unit(hero.separate(unitCar.hull))
                let relative=unitCar.speed*dir(unitCar.yaw)-f*state.speed
                let closing=max(0,dot(relative,normal))
                if closing>0.4 {
                    let bump=clamp(closing*0.39,0,8.5)
                    state.slide+=dot(right(f),normal)*bump
                    state.speed*=max(0.81,1-closing*abs(dot(f,normal))*0.012)
                    if closing>3.9 {impact(bump,"Patrol contact",from:-normal)}
                    unitCar.speed*=max(0.15,1-abs(dot(dir(unitCar.yaw),normal)))
                    unitCar.lastHit=2.25
                }
            }
            confinePatrol(&unitCar,law.cops,k,streetPlayer && state.motoring ? hero:nil,v)
            keepPatrolClear(&unitCar,before,keast:keast)
            if MeridianSentries.enters(unitCar.hull) {
                unitCar.p=v;unitCar.yaw=before.yaw;unitCar.speed=0
            }
            unitCar.travelled=(unitCar.travelled ?? 0)+distance(unitCar.p,v)
            unitCar.wheelTurn=clamp(turn*2.1,-1,1)
            law.cops[k]=unitCar
        }
        let block=law.getaway?.roadblock
        law.cops.removeAll { car in
            let discharged = !guarding && car.reserveSentry==true && car.lost>5 && distance_squared(p,car.p)>sq(45)
            return car.p != block && (discharged || (car.sentry==nil && car.lost>14) || car.stuck>6)
        }
        law.seen=visible
        let held=airSearch(&law,dt)
        if let escape=law.getaway {
            // A confirmed new sighting restarts the search. An uncertain
            // close look pauses it until contact breaks or identity resolves.
            if visible {law.cold=0}
            else if escape.contact != .checking {law.cold+=(dt-held)*(escape.contact == .unmatched ? 1.65:1)}
        } else {law.cold=visible ? max(0,law.cold-dt*2):law.cold+dt}
        law.arrest=near ? law.arrest+dt:max(0,law.arrest-dt*1.4)
        if law.arrest>3.9 {
            state.busts+=1
            if listeningIn {band.finish(self,law,true)}
            if state.job != nil {fail("Caught by the patrol")} else {mode = .busted;sound?(.wrong);emit("busted")}
            return
        }
        if verified && law.cops.allSatisfy({distance_squared($0.p,p)>sq(35)}) {law.cold=law.searchTime}
        if law.cold>=law.searchTime {
            if let kite=law.getaway?.kite {
                if law.level>=3 {state.makeNews("helicopter")}
                outbound=kite;outbound?.leaving=0;outbound?.onBeam=false
            }
            state.escapes+=1
            if listeningIn {band.finish(self,law,false)}
            state.law=Law();state.law.grace=7
            sound?(.pickup);say(verified ? "Report withdrawn   /   Back to Platers’":"Patrol lost  /  coast clear")
            emit("evaded after \(Int(law.elapsed))s")
        } else {
            let escalate=paceBackup(&law,dt)
            if listeningIn {band.observe(self,law,dt)}
            state.law=law
            if escalate {wanted(3,"Dangerous driving")}
        }
    }
}

extension HeadKeeper {
    // Ease left onto the gravel, sweep behind the bays and return on
    // the left side of the road. The radius allows the delivery van through.
    func turnaround(_ ref:LaneRef,_ node:V2,_ a:RoadSample,_ b:RoadSample)->JunctionTurn {
        let centre=point(0,-10.5),radius:Float=3.75
        func pose(_ yaw:Float)->RoadSample {
            let f=dir(yaw)
            return RoadSample(p:centre-right(f)*radius,f:f,s:0)
        }
        var line=[RoadSample(p:a.p,f:a.f,s:0)]
        JunctionTurn.appendCurve(&line,to:pose(0),handles:V2(7.5,4.8))
        JunctionTurn.appendCurve(&line,to:pose(pi*0.5),handles:V2(repeating:radius*0.5523))
        JunctionTurn.appendCurve(&line,to:pose(pi),handles:V2(repeating:radius*0.5523))
        JunctionTurn.appendCurve(&line,to:b,handles:V2(4.8,4.2))
        return JunctionTurn(from:ref,to:ref.flipped,start:a.s,finish:b.s,cap:3,hold:0,node:node,
                            yields:false,roundabout:false,line:line)
    }
}
