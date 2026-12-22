import Foundation
import simd

enum MeridianSentries {
    typealias Portal=MultiStorey.Portal

    static func inward(_ portal:Portal)->V2 {unit(MultiStorey.opening(portal)-MultiStorey.roadLip(portal))}
    static func side(_ portal:Portal)->V2 {right(inward(portal))}

    // Leave the other half of each apron open to an exiting car. Both
    // turn-ins follow the left-hand lane on the adjacent public street.
    struct Post {
        let portal:Portal
        let line:[RoadSample]
        let turnAt:Float
        var stop:RoadSample {line.last!}

        init(_ portal:Portal) {
            self.portal=portal
            let lip=MultiStorey.roadLip(portal)
            let enter=MeridianSentries.inward(portal),along=right(enter)
            let laneInset=Surface.urban.width*0.5-Surface.urban.lane
            let start=lip-enter*laneInset-along*8.27
            let bend=lip+enter*2.45-along*3.03
            let park=lip+enter*11.55-along*3.03
            let approach=start-along*73
            var route=[RoadSample(p:approach,f:along,s:0),RoadSample(p:start,f:along,s:73)]
            JunctionTurn.appendCurve(&route,to:RoadSample(p:bend,f:enter,s:0),handles:V2(repeating:2.886))
            route.append(RoadSample(p:park,f:enter,s:route.last!.s+distance(bend,park)))
            line=route
            turnAt=73
        }

        func station(_ p:V2)->(s:Float,space:Float) {
            var nearest:Float = .infinity
            var s:Float=0
            for i in 1..<line.count {
                let a=line[i-1],b=line[i],t=nearestT(p,a.p,b.p)
                let d=distance_squared(p,lerp(a.p,b.p,t))
                if d<nearest {nearest=d;s=mix(a.s,b.s,t)}
            }
            return (s,sqrt(nearest))
        }

        func sample(_ s:Float)->RoadSample {
            for i in 1..<line.count where s<line[i].s {
                let a=line[i-1],b=line[i],t=sat((s-a.s)/(b.s-a.s))
                return RoadSample(p:lerp(a.p,b.p,t),f:unit(lerp(a.f,b.f,t)),s:s)
            }
            return stop
        }

        func approach(_ car:Police)->(aim:V2,speed:Float,held:Bool) {
            let track=station(car.p)
            let remaining=stop.s-track.s
            let gap=distance(car.p,stop.p)
            if gap<0.56 && abs(angle(yawOf(stop.f)-car.yaw))<0.18 {return (stop.p,0,true)}
            let corner=track.s<turnAt+10
            let aim=sample(track.s+clamp(car.speed*0.53,1.84,4)).p
            let lead:Float=corner ? 5.1:6.3
            let speed=min(Float(10.5),sqrt(2*7*max(gap-0.32,0)))
            let planned=min(speed,sqrt(sq(lead)+2*7*max(track.s<turnAt ? turnAt-track.s-1:0,0)))
            return (remaining<1.9 ? stop.p:aim,max(0.44,planned),false)
        }
    }
    static let posts=Portal.allCases.map(Post.init)
    static func post(_ portal:Portal)->Post {posts[portal == .east ? 0:1]}

    // A few multiplies in the public-street broad phase, no garage
    // triangle iteration outside its local x/z interval.
    @inline(__always) static func enters(_ p:V2,radius:Float)->Bool {
        MultiStorey.near(p,radius) && MultiStorey.footprint.box.distanceTo(p)<radius
    }

    @inline(__always) static func enters(_ body:OBB)->Bool {
        MultiStorey.near(body.p,body.half.x+body.half.y) && MultiStorey.footprint.box.penetration(body)>0
    }

    static func crosses(_ p:V2,_ q:V2)->Bool {
        let r=MultiStorey.footprint
        let lo=simd_min(p,q),hi=simd_max(p,q)
        if any(hi .< r.lo) || any(lo .> r.hi) {return false}
        let step=q-p
        var begin:Float=0,end:Float=1
        for i in 0..<2 {
            if abs(step[i])<0.00001 {continue}
            let a=(r.lo[i]-p[i])/step[i],b=(r.hi[i]-p[i])/step[i]
            begin=max(begin,min(a,b));end=min(end,max(a,b))
            if begin>end {return false}
        }
        return true
    }

    static func clear(_ c:Catalog,_ p:V2,_ q:V2,eye:Float,target:Float,aerial:Bool=false)->Bool {
        if crosses(p,q),MultiStorey.obstructsCamera(from:v3(p,eye),to:v3(q,target)) {return false}
        return c.clearSight(p,q,eye,target,aerial:aerial)
    }

    // A report in a deck or entering the turning-in throat justifies
    // covering both doors. Once the report is moving away, give chase on
    // the public road again. Nothing here reads an unseen actor.
    static func covers(_ report:TracePoint,speed:Float=0)->Bool {
        guard MultiStorey.near(report.p,3) else {return false}
        if report.storey?.inside==true {return true}
        let heading=dir(report.yaw)*(speed < -0.5 ? -1:1)
        for portal in Portal.allCases where MultiStorey.apron(portal).contains(report.p) {
            let depth=dot(report.p-MultiStorey.opening(portal),-inward(portal))
            if depth<7.8 && dot(heading,inward(portal))>0.32 {return true}
        }
        return false
    }

    static func clearingApron(_ p:V2)->Bool {
        guard MultiStorey.near(p,14) else {return false}
        return Portal.allCases.contains { portal in
            let delta=p-MultiStorey.roadLip(portal)
            return abs(dot(delta,side(portal)))<5.2 && (-7.8...25.2).contains(dot(delta,inward(portal)))
        }
    }

    static func yieldForPost(_ car:Traffic,_ cop:Police,_ distanceAhead:Float)->Float? {
        let delta=cop.p-car.p,f=dir(car.yaw),along=dot(delta,f)
        guard along>0 && along<distanceAhead && abs(dot(delta,right(f)))<2.38 else {return nil}
        let alignment=abs(dot(f,dir(cop.yaw)))
        let fore=(Vehicle.patrol.length*alignment+Vehicle.patrol.width*sqrt(max(0,1-sq(alignment))))*0.5
        return Traffic.following(along-car.model.length*0.5-fore,max(0,dot(dir(cop.yaw),f)*cop.speed),car.speed)
    }

    static func reportHeight(_ c:Catalog,_ point:V2,_ mark:TracePoint)->Float {
        if let support=mark.storey,let height=MultiStorey.contactHeight(at:point,from:.init(p:mark.p,support:support)) {
            return height
        }
        return c.contactY(point)
    }
}

extension Run {
    func streetCycleObstacle(_ p:V2,_ range:Float=5)->OBB? {
        let cycle=plover
        guard cycle.storey?.inside != true,let stand=cycle.stand,abs(stand-p).max()<range else {return nil}
        return cycle.box
    }
}

extension Game {
    var onPublicStreet:Bool {state.storey?.inside != true && !state.carrierElevated}

    func meridianPatrolSight(_ car:Police,_ p:V2,_ support:MultiStorey.Support?)->Bool {
        if !MeridianSentries.crosses(car.p,p) && support==nil {return catalog.clear(car.p,p)}
        let eye=catalog.contactY(car.p)+1.34
        let target=catalog.standingY(p,support)+1.34
        return MeridianSentries.clear(catalog,car.p,p,eye:eye,target:target)
    }

    func prepareSentries(_ law:inout Law,_ alert:TracePoint)->Bool {
        let covering=MeridianSentries.covers(alert,speed:law.reportedSpeed ?? 0)
        let departing=law.cops.contains{$0.sentry != nil} && MeridianSentries.clearingApron(alert.p)
        guard covering || departing else {
            for i in law.cops.indices where law.cops[i].sentry != nil && law.cops[i].reserveSentry != true {
                law.cops[i].sentry=nil
            }
            // Hand the pursuit back to the existing crew. If the response
            // began with only sentries, free the closest one. The extra
            // officers watch their posts until the marked car is clear.
            if !law.cops.contains(where:{$0.sentry==nil}),
               let i=law.cops.indices.min(by:{distance_squared(law.cops[$0].p,alert.p)<distance_squared(law.cops[$1].p,alert.p)}) {
                law.cops[i].sentry=nil;law.cops[i].reserveSentry=nil
            }
            return false
        }
        for post in MeridianSentries.posts {
            if law.cops.contains(where:{$0.sentry==post.portal}) {continue}
            let eligible=law.cops.indices.filter { i in
                let car=law.cops[i]
                guard car.sentry==nil,law.getaway?.roadblock != car.p else {return false}
                let line=post.station(car.p)
                return line.space<5.5 && dot(post.sample(line.s).f,dir(car.yaw))>0.62
            }
            if let i=eligible.min(by:{distance_squared(law.cops[$0].p,post.stop.p)<distance_squared(law.cops[$1].p,post.stop.p)}) {
                law.cops[i].sentry=post.portal
                emit("Meridian response • "+post.portal.rawValue+" apron")
            }
        }
        return true
    }

    func sendSentry(_ law:Law)->Police? {
        let velocity=state.motoring ? state.direction*state.speed:state.velocity
        for post in MeridianSentries.posts where !law.cops.contains(where:{$0.sentry==post.portal}) {
            for metres:Float in [35,48,61,72] {
                let at=post.sample(post.turnAt-metres)
                let yaw=yawOf(at.f)
                let delta=at.p-state.pos,range=length(delta)
                let closing=dot(velocity-at.f*8.9,delta/max(1,range))
                guard range>max(26,closing*2.24+8),roomForPatrol(at.p,law),catalog.clearForFoot(at.p,1.21),
                      !floorHazard(at.p),!MeridianSentries.enters(OBB(at.p,V2(Vehicle.patrol.width,Vehicle.patrol.length),yaw))
                      else {continue}
                emit("Meridian response • "+post.portal.rawValue+" apron")
                return Police(p:at.p,yaw:yaw,speed:8.9,lost:0.01,sentry:post.portal,reserveSentry:true)
            }
        }
        return nil
    }

    /// While the entrances are assigned, the original pursuit units
    /// keep moving on the public road. A third car must not try to park
    /// in the same apron as the crew answering the door.
    func meridianSweepAim(_ car:Police)->V2? {
        guard MultiStorey.near(car.p,93) else {return nil}
        let hit=world.nearest(car.p,extended:true)
        guard hit.id>=0 else {return nil}
        let road=world.roads[hit.id]
        let reverse=dot(dir(car.yaw),hit.f)<0 && !road.ring
        let lane=LaneRef(id:hit.id,reverse:reverse)
        let station=reverse ? road.meters-hit.along:hit.along
        let remaining=road.meters-station
        if remaining<17 {
            let heading=road.sample(road.meters,reverse:reverse).f
            let exits=world.links[world.head(lane)] ?? []
            if let exit=exits.filter({$0.id != lane.id}).max(by:{
                dot(world.roads[$0.id].sample(0,reverse:$0.reverse).f,heading) <
                dot(world.roads[$1.id].sample(0,reverse:$1.reverse).f,heading)
            }) {
                return carSample(exit,17-remaining).p
            }
        }
        return carSample(lane,station+17).p
    }

    func meridianChaseAim(_ car:Police,_ goal:V2)->V2 {
        guard MeridianSentries.crosses(car.p,goal) else {return goal}
        return meridianSweepAim(car) ?? goal
    }
}
