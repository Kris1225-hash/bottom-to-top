import Foundation
import simd

enum LotRivalsTests {
    typealias Rival=LotRivals
    static let harbourWest=V2(370.34158,1043.4733)
    static let harbourEast=V2(433.22552,1063.2421)
    static let truroBay=V2(450.795,1319.836)
    static let halfBoardTurnoff=V2(-227.78,714)
    static let step:Float=1/60

    struct Checks {
        var checks=0,failures=0
        mutating func check(_ value:Bool,_ label:String) {
            checks+=1
            if !value {print("FAIL •",label);failures+=1}
        }
    }

    private struct Line {
        struct Mark {let p:V2,len:Float;var v:Float}
        var pts=[Mark]()
        var end:V2 {pts.last!.p}
        var length:Float {pts.last!.len}
        mutating func add(_ p:V2,_ pace:Float) {
            guard let last=pts.last else {pts.append(.init(p:p,len:0,v:pace));return}
            let gap=distance(last.p,p)
            if gap<0.012 {return}
            let count=max(1,Int(ceil(gap/0.38)))
            for j in 1...count {
                let k=Float(j)/Float(count)
                pts.append(.init(p:lerp(last.p,p,k),len:last.len+gap*k,v:pace))
            }
        }
        mutating func bend(_ q:V2,_ f:V2,_ h:V2,_ a:Float,_ b:Float,_ v:Float) {
            let p=end
            let a=p+f*a,b=q-h*b
            for j in 1...28 {
                let t=Float(j)/28,k=1-t
                add(p*k*k*k+a*3*k*k*t+b*3*k*t*t+q*t*t*t,v)
            }
        }
        mutating func speeds() {
            let last=pts.count-1
            pts[last].v=0
            for i in (1..<last).reversed() {
                let a=pts[max(0,i-5)],p=pts[i],b=pts[min(last,i+5)]
                let turn=abs(angle(yawOf(b.p-p.p)-yawOf(p.p-a.p)))
                let curve=turn/max(0.45,0.5*(b.len-a.len))
                let cap=sqrt(4.4/max(0.007,curve)),next=pts[i+1]
                pts[i].v=min(p.v,cap,sqrt(sq(next.v)+7.9*(next.len-p.len)))
            }
        }
        func pose(_ d:Float)->(V2,V2,Float) {
            let d=clamp(d,0,length)
            var a=0,b=pts.count-1
            while b-a>1 {
                let m=(a+b)/2
                if pts[m].len>d {b=m} else {a=m}
            }
            let lo=pts[a],hi=pts[b],k=sat((d-lo.len)/max(0.0001,hi.len-lo.len))
            return (lerp(lo.p,hi.p,k),unit(hi.p-lo.p),mix(lo.v,hi.v,k))
        }
    }

    private static func trip(_ g:Game,_ end:FishQuay.End,_ parking:V2)->Line? {
        let w=g.world,road=w.roads[211],access=end == .west ? FishQuay.west:FishQuay.east
        let east=end == .east,ref=LaneRef(id:road.id,reverse:!east)
        let hit=w.nearest(parking,extended:true)
        guard hit.id>=0 else {return nil}
        let last=w.roads[hit.id]
        let options=[false,true].compactMap{ rev -> ([LaneRef],Float,Float)? in
            if rev && last.ring {return nil}
            let target=LaneRef(id:hit.id,reverse:rev),s=rev ? last.meters-hit.along:hit.along
            if let via=w.route(w.head(ref),w.tail(target),avoid:[ref.id,target.id]) {
                return ([ref]+via.lanes+[target],s,via.meters+s)
            }
            return nil
        }
        guard let (lanes,lastS,_)=options.min(by:{$0.2<$1.2}) else {return nil}

        let branch=Array(access.track.dropFirst(2).reversed())
        func rising(_ q:RoadSample)->V2 {q.p+right(q.f)*1.30}
        var line=Line()
        if east {
            let bay=FishQuay.bays[1]
            line.add(bay,5.8);line.add(bay+V2(1.42,0),5.8)
            line.bend(rising(branch[0]),V2(1,0),-branch[0].f,4.82,3.75,5.8)
        }
        for q in branch {line.add(rising(q),7.2)}
        let station=(east ? access.mouth.station:road.meters-access.mouth.station)+8.65
        let lane=g.carSample(ref,station)
        line.bend(lane.p,-branch.last!.f,lane.f,7.55,6.90,7.2)
        var start=station
        for (i,lane) in lanes.enumerated() {
            let segment=w.roads[lane.id]
            let q=g.carSample(lane,start)
            let data=Traffic(ref:lane,s:start,speed:11,wanted:0.90,p:q.p,yaw:yawOf(q.f),model:.van,color:0,lane:0)
            let turn=i+1<lanes.count ? g.junction(data,lanes[i+1]):nil
            // Give the long Parcel a full steering arc into the coach-side bay.
            let leave=turn?.start ?? max(start,lastS-(east ? 19.8:9.6))
            let request:Float=segment.style == .quay ? 16.8:segment.style == .lane ? 15.6:19.2
            for s in stride(from:start,to:max(start,leave),by:0.52) {line.add(g.carSample(lane,s).p,request)}
            line.add(g.carSample(lane,leave).p,request)
            if let turn {
                if turn.start<start {
                    print("REPLAY narrow merge",segment.a,segment.b,start,turn.start)
                }
                for p in turn.line {line.add(p.p,max(5.7,turn.cap))}
                start=turn.finish
            } else {
                let a=g.carSample(lane,leave)
                let b=g.carSample(lane,lastS)
                line.bend(parking,a.f,b.f,east ? 9.3:5.4,east ? 7.4:4.1,5.4)
            }
        }
        line=avoidParked(g,line)
        line.speeds()
        return line
    }

    private static func avoidParked(_ g:Game,_ source:Line)->Line {
        var route=source
        let w=g.world
        let boxes=g.state.parked.filter(\.onStreet).map(\.box)
        for near in boxes where (-280...590).contains(near.p.x) && (690...1360).contains(near.p.y) {
            guard let centre=route.pts.min(by:{distance_squared($0.p,near.p)<distance_squared($1.p,near.p)}),
                  distance_squared(centre.p,near.p)<sq(3.65) else {continue}
            let d=centre.len,f=route.pose(d).1
            guard OBB(centre.p,V2(2.49,6.04),yawOf(f)).penetration(near)>0 else {continue}
            func blend(_ s:Float)->Float {
                ease(d-16.4,d-5.0,s)*(1-ease(d+5.0,d+17.9,s))
            }
            var pick:Float?
            for shift:Float in [1.8,2.8,3.65,4.45,-1.8,-2.55] {
                let clear=stride(from:d-14,through:d+16,by:0.60).allSatisfy {s in
                    let (p,f,_)=route.pose(s),q=p+right(f)*shift*blend(s)
                    let body=OBB(q,V2(2.38,5.94),yawOf(f))
                    return w.edgeDistance(q)<(-0.91) && !boxes.contains{$0.penetration(body)>0}
                }
                if clear {pick=shift;break}
            }
            if let pick {
                var detour=Line()
                for row in route.pts {
                    let f=route.pose(row.len).1
                    detour.add(row.p+right(f)*pick*blend(row.len),min(row.v,blend(row.len)>0 ? 12.4:30))
                }
                print("REPLAY parked clearance",near.p,pick)
                route=detour
            } else {print("REPLAY no stationary detour",near.p)}
        }
        return route
    }

    private struct Pass {
        let from,peak,merge,end,shift:Float
        var starting:Float=0
        func side(_ s:Float)->Float {mix(starting,shift,ease(from,peak,s))*(1-ease(merge,end,s))}
    }

    private struct Driver {
        let line:Line
        var at:Float=0,index=0
        var passing:Pass?
        var passes=0
        var idle:Float=0

        func pose(_ s:Float)->(V2,V2,Float) {
            let (p,f,v)=line.pose(s)
            return (p+right(f)*(passing?.side(s) ?? 0),f,v)
        }

        mutating func input(_ g:Game,_ rivals:Rival,_ obstacles:[Rival.Obstacle])->Control {
            let pos=g.state.pos,v=max(0,g.state.speed)
            let rows=line.pts
            var best=Float.infinity,new=index,newS:Float=at
            for i in max(0,index-8)..<min(rows.count-1,index+72) {
                let a=rows[i].len,b=rows[i+1].len,p=pose(a).0,q=pose(b).0
                let d=q-p,u=sat(dot(pos-p,d)/max(0.00001,length_squared(d)))
                let error=distance_squared(pos,lerp(p,q,u))
                if error<best {best=error;new=i;newS=mix(a,b,u)}
            }
            at=max(at-0.05,newS);index=new
            if let pass=passing,at>=pass.end {passing=nil}
            let base=pose(at),hit=g.world.nearest(pos)
            idle=v<0.55 ? idle+step:0
            let rivalsAhead=rivals.actors.map{Rival.Obstacle.vehicle($0.p,$0.yaw,.van,$0.speed)}
            let all=obstacles+rivalsAhead
            let stopped=all.filter{length_squared($0.velocity)<sq(max(2.0,v-2.8))}.map(\.box)
            let nearby=stopped.filter{body in
                let d=body.p-pos,a=dot(d,base.1)
                let lateral=abs(dot(d,right(base.1)))
                return a>4.2 && a<34 && lateral<2.6
            }.min{distance_squared($0.p,pos)<distance_squared($1.p,pos)}
            func clear(_ pass:Pass)->Bool {
                let horizon=min(line.length-at,pass.end-at)
                let f=line.pose(at).1
                if horizon<4.8 {return false}
                return (1...max(6,Int(ceil(horizon/1.6)))).allSatisfy{i in
                    let s=Float(i)*horizon/Float(max(6,Int(ceil(horizon/1.6))))
                    let a=line.pose(at+s),b=line.pose(at+s+0.6)
                    let q=a.0+right(a.1)*pass.side(at+s)
                    let next=b.0+right(b.1)*pass.side(at+s+0.6)
                    let yaw=distance_squared(next,q)>0.002 ? yawOf(next-q):yawOf(a.1)
                    let own=OBB(q,V2(2.25,5.55),yaw)
                    if g.world.edgeDistance(q)>(-0.91) || dot(a.1,f)<0.66 ||
                        !g.catalog.clearForFoot(q,0.95) {return false}
                    let t=s/max(4.8,min(12,v*0.80+3.5))
                    return !all.contains { other in
                        if distance_squared(other.box.p,q)>sq(54) {return false}
                        var future=other.box;future.p+=other.velocity*t
                        if own.penetration(future)>0.075 {return true}
                        if dot(other.velocity,a.1)<(-1.2) {
                            future.p-=other.velocity*0.6
                            if own.penetration(future)>0.045 {return true}
                            future.p+=other.velocity*1.2
                            if own.penetration(future)>0.045 {return true}
                        }
                        return false
                    }
                }
            }
            if let active=passing,idle>0.82 {
                let p=Pass(from:at,peak:at+9,merge:at+9,end:at+15,shift:0,starting:active.side(at))
                if clear(p) {passing=p;idle=0}
            }
            if passing==nil,let ahead=nearby,hit.id>=0 {
                let road=g.world.roads[hit.id],d=dot(ahead.p-pos,base.1)
                if road.style.width>=8.9 {
                    for side:Float in [1.75,2.42,2.98,3.44,-2.45,4.25] {
                        let peak=at+clamp(d*0.54,4.85,11.4)
                        let p=Pass(from:at,peak:peak,merge:at+d+6.5,end:at+d+17.8,shift:side)
                        if clear(p) {passing=p;passes+=1;break}
                    }
                }
            }
            let next=pose(at+max(1.40,v*0.31)),far=pose(at+max(3.2,v*0.59))
            let past=pose(max(0,at-0.24)),turn=angle(yawOf(far.0-next.0)-yawOf(next.0-past.0))
            let aim=angle(yawOf(next.0-pos)-g.state.yaw)
            let steering=clamp((2.40*aim+0.46*turn)/(Vehicle.van.steeringLimit(v)*max(0.19,min(1,v/7.5))),-1,1)
            let left=line.length-at
            let cap=pose(at+min(0.40,max(0,left-0.22))).2
            var target=min(cap,sqrt(max(0,6.3*(left-0.18))))
            for block in all where distance_squared(block.box.p,pos)<sq(40) {
                let delta=block.box.p-pos
                let forward=dot(delta,base.1),wide=abs(dot(delta,right(base.1)))
                // At the bend off the circle a car waiting the other way can
                // project onto our tangent. Follow the lane through the bend
                // instead of treating it as a queue in front of us. The five
                // swept-body checks below still include the oncoming car.
                let yielding=dot(-right(block.box.r),base.1) < -0.7 &&
                    length_squared(block.velocity)<0.16 &&
                    block.box.distanceTo(pose(at+forward).0)>1.28
                if forward>0 && forward<34 && wide<2.05 && passing==nil && !yielding {
                    let a=max(0,dot(block.velocity,base.1))
                    let gap=forward-Vehicle.van.length*0.5-block.box.half.y
                    target=min(target,max(0,a+max(0,gap-2.9)*0.85))
                }
                for i in 1...5 {
                    let s=Float(i)*max(1.4,v*0.21)
                    let sample=pose(at+s)
                    let body=OBB(sample.0,V2(2.23,5.80),yawOf(sample.1))
                    let time=s/max(4,v)
                    var o=block.box;o.p+=block.velocity*time
                    if body.penetration(o)>0.03 {
                        target=min(target,sqrt(9.6*max(0,s-2.38)))
                        break
                    }
                }
            }
            let gas=clamp((target-v)*0.42,0,0.67)
            let horn=target<3.6 && v<5.5 && Int(g.state.clock*60)%120<18
            return Control(gas:gas,steer:steering,brake:v>target+0.68,horn:horn)
        }
    }

    private static func hazards(_ g:Game)->[Rival.Obstacle] {
        let p=g.state.pos
        func close(_ q:V2)->Bool {distance_squared(q,p)<sq(256)}
        var result=g.traffic.filter{close($0.p)}.map{Rival.Obstacle.vehicle($0.p,$0.yaw,$0.model,$0.speed)}
        result+=g.state.parked.filter{$0.onStreet && close($0.p)}.map{Rival.Obstacle(box:$0.box)}
        result+=g.people.filter{close($0.p)}.map{Rival.Obstacle.pedestrian($0.p,dir($0.yaw)*$0.strideSpeed)}
        result+=g.state.law.cops.filter{close($0.p)}.map{Rival.Obstacle.vehicle($0.p,$0.yaw,.patrol,$0.speed)}
        return result
    }

    private static func replay(_ g:Game,_ end:FishQuay.End,_ parking:V2,_ live:Bool,_ c:inout Checks)throws {
        g.fresh();g.automatic=false;g.showIntro=0
        if !live {g.crowdClock=300}
        guard let line=trip(g,end,parking) else {
            c.check(false,"a public route to \(parking)");return
        }
        let (start,forward,_)=line.pose(0)
        g.enter(Parked(id:9748,p:start,yaw:yawOf(forward),model:.van,color:6))
        var driver=Driver(line:line),rivals=Rival(),before=[Int:V2](),events=[Rival.Event]()
        var maxHop:Float=0,maxEdge:Float = -.infinity,damaged:Float=0,maxShock:Float=0
        var stopped=0,done=false,resumed=false,frames=0
        while frames<10500 {
            let blocks=hazards(g)
            g.step(step,driver.input(g,rivals,blocks))
            let state=g.state
            let direction=state.direction
            let motion=direction*state.speed+right(direction)*state.slide
            let who=Rival.Player(p:state.pos,yaw:state.yaw,velocity:motion)
            let finish=distance(state.pos,parking)<16 && driver.at>line.length-27
            let response=rivals.step(step,player:who,in:.init(catalog:g.catalog,obstacles:blocks,wet:state.wet,release:finish))
            for event in response.events {
                if !events.contains(event) {
                    print("EVENT",end,live,round(Float(frames)*step*100)/100,event,state.pos)
                }
                events.append(event)
            }
            if let contact=response.contact {
                g.state.pos+=contact.separation
                g.state.speed+=dot(direction,contact.deltaVelocity)
                g.state.slide+=dot(right(direction),contact.deltaVelocity)
                if contact.bodyDamage>0.05 {g.impact(contact.bodyDamage,"Half Board",from:-contact.outward)}
                damaged+=contact.bodyDamage;maxShock=max(maxShock,contact.cargoShock)
            }
            for car in rivals.actors {
                if let old=before[car.id] {maxHop=max(maxHop,distance(old,car.p))}
                before[car.id]=car.p
                maxEdge=max(maxEdge,g.world.edgeDistance(car.p))
            }
            if !resumed && rivals.actors.count==2 && frames%45==0 {
                let saved=try JSONEncoder().encode(rivals)
                let restored=try JSONDecoder().decode(Rival.self,from:saved)
                c.check(restored.valid(in:g.world) && restored.actors.map(\.p)==rivals.actors.map(\.p),
                        "both active van poses survive save/resume")
                rivals=restored;resumed=true
            }
            if abs(g.state.speed)<0.52 && !finish {stopped+=1} else {stopped=0}
            if stopped>1180 || g.mode != .street {
                let nearest=g.world.nearest(g.state.pos)
                let blockers=blocks.filter{distance_squared($0.box.p,g.state.pos)<sq(17)}
                print("STALL",nearest.id,nearest.along,nearest.edge,"route",line.pose(driver.at),blockers.map(\.box.p),
                      rivals.actors.map{($0.role,$0.p,$0.speed)})
                break
            }
            if distance(g.state.pos,parking)<1.28 && abs(g.state.speed)<0.54 {
                done=true;break
            }
            frames+=1
        }
        print("DRIVE",end,live,"frames",frames,"distance",round(driver.at),"/",round(line.length),
              "finish",g.state.pos,"speed",g.state.speed,"pass",driver.passes,"hit",g.state.contacts,
              "rivalDamage",damaged,"hop",maxHop,"edge",maxEdge,"phase",rivals.phase)
        c.check(g.state.contacts==0,"van clears the whole drive without impact")
        c.check(done,"control-only van reaches \(parking) from \(end) with live traffic \(live)")
        c.check(events.contains(.arrived(.pursuer)) && events.contains(.arrived(.cutoff)),
                "both real vans enter the road-based chase")
        c.check(events.contains(.released),"cinematic release at parking approach")
        c.check(maxHop<0.58 && maxEdge<(-0.48),"actors remain on the drivable road, frame by frame")
        c.check(damaged<10 && maxShock<=0.62,"nudge and cargo limits")
    }

    private static func narrow(_ g:Game,_ c:inout Checks)throws {
        let w=g.world,road=w.roads.filter{
            $0.style == .lane && $0.meters>200 && (400...3000).contains($0.points[0].p.y)
        }.min {distance_squared($0.points[0].p,harbourWest)<distance_squared($1.points[0].p,harbourWest)}!
        let ref=LaneRef(id:road.id)
        print("NARROW",road.id,road.a,road.b,road.meters)
        var run=Rival(),t:Float=0
        var events=[Rival.Event](),shock:Float=0,overlap:Float=0
        let root=road.meters*0.26
        let hazard=road.sample(root+78,offset:road.style.lane)
        let blocked=Rival.Obstacle.vehicle(hazard.p,yawOf(-hazard.f),.van,0)
        for i in 0..<2950 {
            let speed:Float=i<1500 ? 11.1:0
            t+=step*speed
            let a=g.carSample(ref,min(road.meters-2,root+t))
            let h=Rival.Player(p:a.p,yaw:yawOf(a.f),velocity:a.f*speed)
            let res=run.step(step,player:h,in:.init(catalog:g.catalog,obstacles:[blocked],wet:0.9,release:i>1870))
            events+=res.events
            shock=max(shock,res.contact?.cargoShock ?? 0)
            for van in run.actors {overlap=max(overlap,van.box.penetration(blocked.box))}
        }
        print("NARROW EVENTS",events,"shock",shock,"overlap",overlap)
        c.check(overlap<0.018,"no vans hit a stopped oncoming van on the wet narrow road")
        c.check(events.contains(.released),"manual chase disengagement works even in a tight lane")
        c.check(shock<=0.62,"wet-road impulses remain bounded")
    }

    static func main()throws {
        let w=Network(),atlas=Catalog(w)
        let g=Game(atlas,SaveBank(URL(fileURLWithPath:"Build/RivalSaves",isDirectory:true)))
        if CommandLine.arguments.contains("--survey") {
            for p in [truroBay,halfBoardTurnoff] {
                let h=w.nearest(p,extended:true),r=w.roads[h.id]
                print("GOAL",p,r.id,r.a,r.b,h.along,r.meters,h.side,h.edge,
                      atlas.clearForFoot(p,1.28),w.floorY(p))
            }
            return
        }
        var c=Checks()
        if CommandLine.arguments.contains("--pressure-only") {
            try pressure(g,&c)
            exit(c.failures==0 ? 0:1)
        }
        try replay(g,.east,truroBay,false,&c)
        try replay(g,.west,halfBoardTurnoff,false,&c)
        if !CommandLine.arguments.contains("--quiet") {
            try replay(g,.east,truroBay,true,&c)
            try replay(g,.west,halfBoardTurnoff,true,&c)
        }
        try narrow(g,&c)
        try pressure(g,&c)
        print("Half Board rivals \(c.checks-c.failures)/\(c.checks)")
        exit(c.failures==0 ? 0:1)
    }
}
