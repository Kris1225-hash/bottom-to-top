import Foundation
import simd

extension OBB {
    // A candidate direction clips the four separating-axis intervals
    // of a moving footprint. This is used only for a squeezed patrol
    // when successive pushes would bounce between the same two cars.
    func escapeDistance(_ body:OBB,_ direction:V2,_ start:Float)->Float {
        var near:Float = -.infinity,far:Float = .infinity
        for n in [r,right(r),body.r,right(body.r)] {
            let u=dot(direction,n)
            let span=abs(dot(r,n))*half.x+abs(dot(right(r),n))*half.y
                     + abs(dot(body.r,n))*body.half.x+abs(dot(right(body.r),n))*body.half.y+0.002
            let c=dot(body.p-p,n)
            if abs(u)<0.00001 {
                if abs(c)>=span {return start}
            } else {
                let a=(c-span)/u,b=(c+span)/u
                near=max(near,min(a,b));far=min(far,max(a,b))
            }
        }
        return near<=start && start<far ? far+0.005:start
    }
    // Smallest translation separating two oriented car footprints. The
    // normal points away from the leading body even for reversing vehicles.
    func separate(_ leader:OBB)->V2 {
        let extent=half.x+half.y+leader.half.x+leader.half.y
        if distance_squared(p,leader.p)>extent*extent {return .zero}
        func radius(_ b:OBB,_ n:V2)->Float {abs(dot(b.r,n))*b.half.x+abs(dot(right(b.r),n))*b.half.y}
        var least=Float.infinity,normal=V2.zero
        for n in [r,right(r),leader.r,right(leader.r)] {
            let d=dot(n,p-leader.p)
            let depth=radius(self,n)+radius(leader,n)-abs(d)
            if depth<=0 {return .zero}
            if depth<least {least=depth;normal=d<0 ? -n:n}
        }
        return normal*(least+0.006)
    }
}
extension Police {
    var hull:OBB {OBB(p,V2(Vehicle.patrol.width,Vehicle.patrol.length),yaw)}
    // Leave room for a team-mate on the same line. A trailing unit can
    // approach a different flank once it gets to the end of the trace.
    func shadow(_ team:[Police],_ index:Int,_ goal:V2,_ wish:Float)->(V2,Float) {
        guard index>0 else {return (goal,wish)}
        let f=dir(yaw),side=right(f)
        var aim=goal,speed=wish
        for other in team.prefix(index) {
            let separation=other.p-p
            let z=dot(f,separation)
            if z < -1 || z>21 || abs(dot(side,separation))>3.16 {continue}
            let flank:Float=index==1 ? -1:1
            let fade=1-ease(5,21,z)
            if z<12 {aim+=side*flank*(3.5*fade)}
            if abs(dot(side,separation))<2.38 {
                let ahead=max(0,dot(f,dir(other.yaw))*other.speed)
                speed=min(speed,max(0.6,ahead+(z-5.24)*1.48))
            }
        }
        return (aim,speed)
    }
}
extension Game {
    func roomForPatrol(_ pos:V2,_ law:Law)->Bool {
        if !lotSpawnClear(pos,radius:4,convoy:state.sale?.chase) {return false}
        if MeridianSentries.enters(pos,radius:2.65) {return false}
        if law.cops.contains(where:{distance_squared($0.p,pos)<sq(7.6)}) {return false}
        if traffic.contains(where:{distance_squared($0.p,pos)<sq(7.6)}) {return false}
        return !state.parked.contains(where:{$0.onStreet && abs($0.p.y-pos.y)<7 && $0.box.distanceTo(pos)<2.55})
    }
    // Approach on the correct side. If the reported car has just crossed
    // a node, dispatch down the most nearly aligned incoming street. Never
    // flip a short approach into a close head-on spawn in the same lane.
    func dispatchPatrol(_ law:Law,_ alert:TracePoint)->Police? {
        let hit=world.nearest(alert.p,extended:true)
        guard hit.id>=0 else {return nil}
        let street=world.roads[hit.id]
        let ref=LaneRef(id:street.id,reverse:dot(hit.f,dir(alert.yaw))<0 && !street.ring)
        let from=ref.reverse ? street.meters-hit.along:hit.along
        let recorded=abs(law.reportedSpeed ?? 0)
        let speed=min(20,max(9,recorded*0.68))
        let velocity=state.motoring ? state.direction*state.speed:state.velocity
        func response(_ lane:LaneRef,_ s:Float)->Police? {
            let road=world.roads[lane.id]
            guard s>1 && s<road.meters-1 else {return nil}
            let loc=road.sample(s,reverse:lane.reverse,offset:-road.style.lane)
            let delta=loc.p-state.pos,range=length(delta)
            guard range>15,roomForPatrol(loc.p,law),!floorHazard(loc.p),
                  catalog.clearForFoot(loc.p,1.25) else {return nil}
            let closing=dot(velocity-loc.f*speed,delta/range)
            // Leave two seconds plus bumper clearance even before the
            // observer's first visibility check. This also covers reversing.
            guard range>closing*2.29+6.6 else {return nil}
            let lost:Float=law.getaway==nil ? 0:0.01
            return Police(p:loc.p,yaw:yawOf(loc.f),speed:speed,lost:lost)
        }
        let count=law.cops.count
        let front=max(72,(recorded+speed)*2.54+9)
        if count==1 && !street.ring,
           let car=response(ref.flipped,street.meters-from-front) {return car}
        let reach=36+Float(count)*12
        if let car=response(ref,from-reach) {return car}
        let vf=street.sample(0,reverse:ref.reverse).f
        let incoming=(world.links[world.tail(ref)] ?? []).filter{$0.id != ref.id && !world.roads[$0.id].ring}
        func alignment(_ exit:LaneRef)->Float {
            -dot(world.roads[exit.id].sample(0,reverse:exit.reverse).f,vf)
        }
        for exit in incoming.sorted(by:{alignment($0)>alignment($1)}) {
            let end=world.roads[exit.id].meters
            let s=max(1.25,end-max(11,reach-from))
            if let car=response(exit.flipped,s) {return car}
        }
        // A terminal or one-way loop with no usable incoming approach.
        if !street.ring,let car=response(ref.flipped,street.meters-from-front) {return car}
        for gap:Float in [reach+19,reach+42,26] {
            if let car=response(ref,from-gap) {return car}
        }
        return nil
    }

    // A deterministic order keeps a following unit behind the leader in
    // narrow lanes. The player and road traffic retain control of their cars.
    func confinePatrol(_ car:inout Police,_ team:[Police],_ index:Int,_ player:OBB?,_ prev:V2) {
        let f=dir(car.yaw)
        let nearTraffic=traffic.filter{distance_squared($0.p,car.p)<sq(10)}
        let parked=state.parked.filter{$0.onStreet && abs($0.p.y-car.p.y)<9 && abs($0.p.x-car.p.x)<9}
        for _ in 0..<9 {
            let start=car.p
            func resolve(_ body:OBB,_ following:Float) {
                let offset=car.hull.separate(body)
                if offset == .zero {return}
                car.p+=offset
                if dot(f,unit(offset)) < -0.39 {car.speed=min(car.speed,following)}
            }
            for a in parked {resolve(a.box,0)}
            for a in nearTraffic {resolve(a.box,a.speed*max(0,dot(f,dir(a.yaw))))}
            for other in team.prefix(index) {resolve(other.hull,other.speed)}
            if let player {resolve(player,abs(state.speed))}
            if distance_squared(car.p,start)<0.000001 {break}
            if floorHazard(car.p) || MeridianSentries.enters(car.hull) {car.p=prev;car.speed=0;break}
            let hit=catalog.obstruction(car.p,1.01,absent:state.roadLampFalls)
            if hit != .zero {car.p+=hit}
        }
        if (player?.penetration(car.hull) ?? 0)<0.001 && !team.prefix(index).contains(where:{$0.hull.penetration(car.hull)>0.001}) {return}
        let hard=(player.map{[$0]} ?? [])+team.prefix(index).map{$0.hull}
        let bodies=hard+nearTraffic.map{$0.box}+parked.map{$0.box}
        var correction=V2.zero,cost=Float.infinity
        let hull=car.hull
        for i in 0..<32 {
            let axis=dir(Float(i)*pi/16)
            var reach:Float=0
            for _ in bodies.indices {
                let initial=reach
                for body in bodies {reach=hull.escapeDistance(body,axis,reach)}
                if initial==reach {break}
            }
            if reach>=cost || reach<0.0001 {continue}
            let target=car.p+axis*reach
            if MeridianSentries.enters(OBB(target,V2(Vehicle.patrol.width,Vehicle.patrol.length),car.yaw)) {continue}
            let blocked=length(catalog.obstruction(target,1.02,absent:state.roadLampFalls))+length(catalog.countryCollision(target,1.02))
            let penalty=reach+blocked*6+(floorHazard(target) ? 100:0)+0.22*distance(target,prev)
            if penalty<cost {cost=penalty;correction=axis*reach}
        }
        car.p+=correction
        if length_squared(correction)>0.05 {car.speed*=0.56}
    }
}

enum PatrolSight {
    static let sideLimit:Float = -0.14
    static let mirrors:Float=13
    static let halfAngle=acos(sideLimit)
    static func radius(_ level:Int)->Float {62+Float(level)*13}
}

extension Game {
    // At the edge of its range a crew sees movement through its windscreen.
    // At close quarters the side windows and mirrors count too. The same
    // wall and terrain intersection still applies even bumper-to-bumper.
    func patrolView(_ car:Police,_ pos:V2,_ level:Int,storey:MultiStorey.Support?=nil)->Bool {
        let delta=pos-car.p,range=length_squared(delta)
        guard range<sq(PatrolSight.radius(level)),
              range<sq(PatrolSight.mirrors) || dot(dir(car.yaw),unit(delta)) > PatrolSight.sideLimit else {return false}
        return meridianPatrolSight(car,pos,storey)
    }

    func classifyPatrolSightings(_ law:inout Law,_ dt:Float)->[Bool] {
        let p=state.pos
        if state.demo != nil {
            return law.cops.map{patrolView($0,p,law.level,storey:state.storey)}
        }
        guard var getaway=law.getaway else {
            return law.cops.map {distance_squared($0.p,p)<sq(PatrolSight.radius(law.level)) && meridianPatrolSight($0,p,state.storey)}
        }
        let subject=PatrolSubject(state)
        let eyes=law.cops.map {patrolView($0,p,law.level,storey:state.storey)}
        var witnessed=false,checking=false
        if subject != getaway.reported {
            // A previous confirmed position and both ends of the change
            // must be visible to the same crew. Radio alone can't join them.
            for i in law.cops.indices where eyes[i] {
                let cop=law.cops[i]
                if law.seen && cop.lost==0,let mark=law.report,
                   distance_squared(mark.p,p)<sq(8),patrolView(cop,mark.p,law.level,storey:mark.storey) {witnessed=true}
                let movingFast=state.driving ? abs(state.speed)>14:length_squared(state.velocity)>sq(5.5)
                if distance_squared(cop.p,p)<sq(movingFast ? 30:15) {checking=true}
            }
        }
        let recognised=getaway.observe(subject,visible:eyes.contains(true),witnessed:witnessed,checking:checking,dt:dt)
        law.getaway=getaway
        return recognised ? eyes:Array(repeating:false,count:eyes.count)
    }

    // From the last report one car checks further down the road while a
    // second checks back along the other carriageway. Only update on a
    // lost sighting so hidden movement cannot steer either crew.
    func patrolSweep(_ alert:TracePoint)->[V2] {
        let hit=world.nearest(alert.p)
        guard hit.id>=0,hit.edge<9 else {return []}
        let road=world.roads[hit.id],reverse=dot(hit.f,dir(alert.yaw))<0
        let from=reverse ? road.meters-hit.along:hit.along
        return [road.sample(from+34,reverse:reverse,offset:-road.style.lane).p,
                road.sample(from-22,reverse:reverse,offset:road.style.lane).p]
    }

    // Dispatch places the third free-roam unit on the reported road. Leave
    // one side open, and skip short roads and junctions without a clear site.
    func deployRoadblock(_ law:inout Law,_ alert:TracePoint)->Bool {
        guard law.getaway != nil,law.getaway?.roadblock==nil,law.level==3,law.cops.count==2,
              case .driver = law.getaway?.reported else {return false}
        let hit=world.nearest(alert.p)
        guard hit.id>=0,hit.edge<4,abs(dot(hit.f,dir(alert.yaw)))>0.55 else {return false}
        let road=world.roads[hit.id],reverse=dot(hit.f,dir(alert.yaw))<0
        guard !road.ring,road.style != .trail else {return false}
        let from=reverse ? road.meters-hit.along:hit.along
        for reach:Float in [132,103,82] where from+reach<road.meters-14 {
            let at=road.sample(from+reach,reverse:reverse,offset:-road.style.lane)
            guard distance_squared(at.p,state.pos)>sq(63),roomForPatrol(at.p,law),
                  !floorHazard(at.p),catalog.clearForFoot(at.p,2.5) else {continue}
            let across=right(at.f)*0.89-at.f*0.46
            law.cops.insert(Police(p:at.p,yaw:yawOf(across),speed:0,lost:0.01),at:0)
            law.getaway?.roadblock=at.p;law.getaway?.blockWarning=5.4
            say("Control • marked roadblock on "+road.code,4)
            emit("marked roadblock on "+road.code)
            return true
        }
        return false
    }

    func roadblockContact(_ cop:Police,_ hero:OBB) {
        let push=hero.separate(cop.hull)
        guard push != .zero else {return}
        let target=OBB(hero.p+push,hero.half*2,yawOf(-right(hero.r)))
        if !MeridianSentries.enters(target) {state.pos+=push}
        let normal=unit(push)
        if state.driving {
            let forward=state.direction,lateral=right(forward)
            let closing=max(0,-dot(forward*state.speed,normal))
            if closing>2 {
                if listeningIn {band.send(.joHitsBlock,self,state.law)}
                impact(min(24,closing*0.67),"Roadblock contact",from:-normal)
                state.speed*=1-0.95*abs(dot(forward,normal))
            } else {
                // Resting against a blocker still constrains velocity.
                // Let the car slide along the bumper without repeatedly
                // accelerating into it until the impact threshold is met.
                let inward=max(0,-dot(forward*state.speed+lateral*state.slide,normal))
                state.speed+=inward*dot(forward,normal)
                state.slide+=inward*dot(lateral,normal)
            }
        } else {
            state.velocity-=normal*min(0,dot(state.velocity,normal))
        }
    }
}

// An observed burst of speed can bring the helicopter without a collision.
// Let the first car pull away, give Jo a visible warning and cancel
// it immediately if the patrol loses sight or the driver slows down.
extension Game {
    func paceBackup(_ law:inout Law,_ dt:Float)->Bool {
        guard law.level==2,law.getaway != nil else {return false}
        guard onPublicStreet,law.seen,!law.cops.isEmpty,law.elapsed>=2.6,state.job==nil,state.driving,
              state.blackbird?.order==nil,state.speed>27 else {
            if law.getaway?.pursuitPace != nil {law.getaway?.pursuitPace=nil}
            return false
        }
        let hit=world.nearest(state.pos)
        let limit=hit.id>=0 ? world.roads[hit.id].style.limit:19
        guard state.speed>max(27,limit+10) else {
            law.getaway?.pursuitPace=nil
            return false
        }
        let time=(law.getaway?.pursuitPace ?? 0)+dt
        if time>=Getaway.paceWindow {law.getaway?.pursuitPace=nil;return true}
        law.getaway?.pursuitPace=time
        return false
    }
}
