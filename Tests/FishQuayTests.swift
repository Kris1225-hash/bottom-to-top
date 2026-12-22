import Foundation
import simd

enum FishQuayTests {
    private struct Route {
        struct Knot {let p:V2,s:Float}
        var points=[Knot]()
        var end:V2 {points.last!.p}
        var length:Float {points.last!.s}
        mutating func line(_ p:V2) {
            guard let from=points.last else {points.append(Knot(p:p,s:0));return}
            let gap=distance(from.p,p),n=max(1,Int(ceil(gap/0.24)))
            if gap<0.001 {return}
            for j in 1...n {
                let u=Float(j)/Float(n)
                points.append(Knot(p:lerp(from.p,p,u),s:from.s+u*gap))
            }
        }
        mutating func bend(_ p:V2,_ a:V2,_ b:V2,_ m:Float,_ n:Float) {
            let x=end,y=x+a*m,z=p-b*n
            for j in 1...40 {
                let t=Float(j)/40,q=1-t
                line(x*q*q*q+y*3*q*q*t+z*3*q*t*t+p*t*t*t)
            }
        }
        func pose(_ s:Float)->RoadSample {
            let s=clamp(s,0,length)
            var lo=0,hi=points.count-1
            while hi-lo>1 {
                let mid=(hi+lo)/2
                if points[mid].s>s {hi=mid} else {lo=mid}
            }
            let a=points[lo],b=points[hi],f=unit(b.p-a.p)
            return RoadSample(p:lerp(a.p,b.p,sat((s-a.s)/(b.s-a.s))),f:f,s:s)
        }
    }

    private struct Driver {
        let route:Route
        var at:Float=0,i=0,furthest:Float=0
        mutating func control(_ g:Game)->Control {
            let s=g.state,speed=max(0,s.speed)
            var best=Float.infinity,pick=i,t:Float=0
            let rows=route.points
            for j in max(0,i-6)..<min(rows.count-1,i+34) {
                let a=rows[j],b=rows[j+1],d=b.p-a.p
                let u=sat(dot(s.pos-a.p,d)/length_squared(d))
                let gap=distance_squared(s.pos,lerp(a.p,b.p,u))+0.25*(1-dot(s.direction,unit(d)))
                if gap<best {best=gap;pick=j;t=mix(a.s,b.s,u)}
            }
            at=max(t,at-0.025);i=pick;furthest=max(furthest,sqrt(best))
            let centre=route.pose(at),look=route.pose(at+max(1.3,speed*0.34))
            let next=route.pose(at+max(2.2,speed*0.69))
            let steerAngle=angle(yawOf(look.p-s.pos)-s.yaw)
            let error=angle(yawOf(look.f)-yawOf(centre.f))
            let available=Vehicle.van.steeringLimit(speed)*max(0.18,min(1,speed/7.5))
            let steer=clamp((2.05*steerAngle+0.59*error)/available,-1,1)
            let cap=min(7.0,sqrt(4.0/max(0.04,abs(angle(yawOf(next.f)-yawOf(centre.f)))/max(2.2,speed*0.69))))
            let remaining=route.length-at
            let target=min(cap,sqrt(5.6*max(0,remaining-0.16)))
            return Control(gas:clamp((target-speed)*0.49,0,0.48),steer:steer,brake:speed>target+0.5)
        }
    }

    private static func accessRoute(_ road:Road,_ branch:FishQuay.Access,_ arriving:Bool,
                                    eastbound:Bool,laneOffset:Float=1.30)->Route {
        let s=branch.mouth.station,travel:Float=eastbound ? 1:-1
        func roadPose(_ along:Float)->RoadSample {
            var q=road.sample(along,offset:-travel*road.style.lane)
            q.f *= travel
            return q
        }
        func drivePoint(_ q:RoadSample)->V2 {
            q.p+right(q.f)*(arriving ? -laneOffset:laneOffset)
        }
        var r=Route()
        if arriving {
            for i in 0...11 {r.line(roadPose(s-20*travel+Float(i)*travel).p)}
            let onRoad=roadPose(s-9*travel),throat=branch.track[2]
            r.bend(drivePoint(throat),onRoad.f,throat.f,6.95,7.6)
            for x in branch.track.dropFirst(3) {r.line(drivePoint(x))}
        } else {
            for x in branch.track.dropFirst(2).reversed() {r.line(drivePoint(x))}
            let onRoad=roadPose(s+9*travel),throat=branch.track[2]
            r.bend(onRoad.p,-throat.f,onRoad.f,7.6,6.95)
            for i in 1...17 {r.line(roadPose(s+(9+Float(i))*travel).p)}
        }
        return r
    }

    static func checks(_ g:Game)->Int {
        let w=g.world,c=g.catalog,road=w.roads[211]
        var n=0,failed=0
        func expect(_ ok:Bool,_ note:String) {
            n+=1
            if !ok {print("FAIL • "+note);failed+=1}
        }
        func gap(_ p:V2,_ m:Float)->Bool {
            c.clearForFoot(p,m) && c.vehicles.allSatisfy{$0.box.distanceTo(p)>m}
        }
        expect(FishQuay.matches(road) && w.links["quay0"]?.count==2 && w.roads[212].a=="quay1",
               "the public graph and through movement are unchanged")
        let ramp=w.linkspans.first{$0.site=="scilly"}!
        let jetty=w.jetty(.penryn)!
        expect(distance(ramp.center(ramp.end),V2(449,1079))<0.01 && distance(jetty.point,V2(514.9942,981.6993))<0.02,
               "existing ferry and landing stayed at their original positions")
        expect(w.hullRoom(FishQuay.boat,dir(FishQuay.boatYaw))>0.65 &&
               w.seaRoom(V2(442,970))<0 && w.seaRoom(V2(462.4,964))<0,
               "free water at the boat, solid wharf and tide stair")
        for s in stride(from:Linkspan.toe+0.8,through:ramp.end-0.6,by:0.4) {
            let p=ramp.center(s)
            expect(FishQuay.surface(p)==nil && abs(w.floorY(p)-ramp.height(s))<0.01,
                   "no fish quay overlay on ferry at \(s)")
        }
        for x in stride(from:Float(407.51),through:454.49,by:0.8) {
            for z in stride(from:Float(982.51),through:1004.49,by:0.8) {
                let p=V2(x,z)
                let onSteps=x>421.95 && x<425.70 && z>985.43 && z<1001.52
                let floorOK=onSteps ? [0.145,0.290,0.435].contains{abs(c.contactY(p)-FishQuay.level-$0)<0.001}
                                    : c.contactY(p)==FishQuay.level
                let footprint=SaleRoom.panels.contains{$0.box.distanceTo(p)<0.19} ||
                              SaleRoom.furniture.contains{$0.0.distanceTo(p)<0.19}
                expect(gap(p,0.19) != footprint && w.floorY(p)==FishQuay.level && floorOK,
                       "slab and stepped aisle agree with occupied floor at \(p)")
            }
        }
        for i in 1...12 {
            expect(gap(SaleRoom.seat(i),0.37),"standing space behind button \(i)")
        }
        for p in [SaleRoom.bath,SaleRoom.checkIn,SaleRoom.side,SaleRoom.rear,SaleRoom.cakeStand,Gently.spawn] {
            expect(gap(p,0.37),"walkable auction approach at \(p)")
        }
        let publicRoute=[FishQuay.publicApproach,FishQuay.publicDoor,V2(428.9,1002.8)]
        for (a,b) in zip(publicRoute,publicRoute.dropFirst()) {
            for i in 0...24 {expect(gap(lerp(a,b,Float(i)/24),0.49),"the north door is unobstructed")}
        }
        for bay in FishQuay.bays {
            for lateral:Float in [-1.1,0,1.1] {
                for forward in stride(from:Float(-2.65),through:2.65,by:0.12) {
                    expect(gap(bay+V2(forward,lateral),0.27),"both van-sized loading bays are unobstructed")
                }
            }
        }
        expect(gap(FishQuay.phoneStand,0.48),"phone stand is walkable beside the loft")
        expect(!c.clearForFoot(FishQuay.office.p,0.37),"net loft physical footprint")
        for lane in FishQuay.drives {
            let mouth=lane.mouth,q=road.sample(mouth.station)
            expect(distance(q.p,mouth.centre)<0.003 && dot(q.f,mouth.tangent)>0.999,
                   "real Harbour Road station for \(lane.end)")
            let lip=road.sample(mouth.station,offset:6.12).p
            expect(abs(c.contactY(lip)-grade(lip.y)-0.095-road.surfaceLift)<0.014,
                   "sunk kerb centred on \(lane.end) driveway")
            expect(FishQuay.kerbScale(road,mouth.station,-1)==1 &&
                   FishQuay.kerbScale(road,mouth.station+9,1)==1,
                   "normal footway beyond \(lane.end) mouth")
            for i in 0..<lane.track.count-1 {
                let a=lane.track[i],b=lane.track[i+1],d=b.s-a.s
                expect(abs(lane.heights[i+1]-lane.heights[i])/d<0.16,"van climb is under 16%")
                for j in 0...8 {
                    let u=Float(j)/8,p=lerp(a.p,b.p,u),side=right(unit(lerp(a.f,b.f,u)))
                    for t:Float in [-2.66,-1.30,0,1.30,2.66] {
                        let x=p+side*t
                        expect(FishQuay.surface(x) != nil && w.span(x,margin:3)==nil && gap(x,0.39),
                               "clear side-by-side passage on \(lane.end) near \(x)")
                    }
                }
            }
        }
        for (branch,inbound,eastbound) in [
            (FishQuay.west,true,true),(FishQuay.west,false,false),
            (FishQuay.east,true,false),(FishQuay.east,false,true),
        ] {
            let r=accessRoute(road,branch,inbound,eastbound:eastbound),s=r.pose(0)
            g.fresh();g.automatic=false;g.showIntro=0;g.crowdClock=300
            g.enter(Parked(id:9747,p:s.p,yaw:yawOf(s.f),model:.van,color:2))
            var driver=Driver(route:r)
            for _ in 0..<2600 {
                if distance(g.state.pos,r.end)<0.65 && abs(g.state.speed)<0.48 {break}
                let u=driver.control(g)
                g.step(1/60,u)
                if g.state.contacts>0 || g.mode != .street {break}
            }
            let good=distance(g.state.pos,r.end)<0.95 && abs(g.state.speed)<0.59 && g.state.contacts==0
            print("VAN \(branch.end) \(inbound ? "in":"out") \(good ? "PASS":"FAIL")",
                  g.state.pos,"end",r.end,"m/s",g.state.speed,"contacts",g.state.contacts,"off-line",driver.furthest)
            expect(good,"control-only run at \(branch.end) \(inbound ? "entry":"exit")")
        }
        // Pull the actual Parcel forward out of bay two, turn in the
        // service yard, climb under its own power and join Harbour Road.
        do {
            let exit=accessRoute(road,FishQuay.east,false,eastbound:true)
            let bay=FishQuay.bays[1]
            var r=Route()
            r.line(bay);r.line(bay+V2(1.42,0))
            let join=exit.pose(0)
            r.bend(join.p,V2(1,0),join.f,4.82,3.75)
            for row in exit.points.dropFirst() {r.line(row.p)}
            g.fresh();g.automatic=false;g.showIntro=0;g.crowdClock=300
            g.enter(Parked(id:9747,p:bay,yaw:FishQuay.bayYaw,model:.van,color:2))
            var d=Driver(route:r)
            for _ in 0..<2600 {
                if distance(g.state.pos,r.end)<0.65 && abs(g.state.speed)<0.48 {break}
                g.step(1/60,d.control(g))
                if g.state.contacts>0 || g.mode != .street {break}
            }
            let good=distance(g.state.pos,r.end)<0.95 && abs(g.state.speed)<0.59 && g.state.contacts==0
            print("VAN bay two to Harbour",good ? "PASS":"FAIL",g.state.pos,g.state.contacts)
            expect(good,"full east escape starting on the actual bay-two parking socket")
        }
        // On foot from Harbour Road's outward pavement, past the net loft
        // to the public shed door. The path follows the level shoulder.
        do {
            let lane=FishQuay.west
            g.fresh();g.automatic=false;g.showIntro=0;g.crowdClock=300
            g.state.pos=lane.mouth.centre+lane.mouth.outward*7.50
            let route=lane.track.map{$0.p+right($0.f)*0.78}
                + [V2(402.9,1000.1),FishQuay.phoneStand,V2(407.8,1012.0),
                   FishQuay.publicApproach,FishQuay.publicDoor]
            for target in route {
                for _ in 0..<430 {
                    let d=target-g.state.pos
                    if length(d)<0.18 {break}
                    g.step(1/60,Control(movement:unit(d)*min(1,length(d)*0.96)))
                }
                expect(distance(g.state.pos,target)<0.4,"walk to the public entrance via \(target)")
            }
        }
        do {
            g.fresh();g.automatic=false;g.showIntro=0;g.crowdClock=300
            let x=(FishQuay.stairX.lowerBound+FishQuay.stairX.upperBound)*0.5
            let p=V2(x,974.0),edge=V2(x,Float(962.77))
            g.state.pos=p
            var landing=false
            for (target,goingDown) in [(edge,true),(p,false)] {
                for _ in 0..<650 {
                    let d=target-g.state.pos
                    if length(d)<0.06 {break}
                    g.step(1/60,Control(movement:unit(d)*min(1.0,length(d)*0.95)))
                }
                if goingDown {landing=distance(g.state.pos,edge)<0.1 &&
                    abs(w.floorY(g.state.pos)-FishQuay.stairLevel)<0.01}
            }
            expect(landing && distance(g.state.pos,p)<0.1,"walk down the real tide steps and back up")
        }
        for from in [road.sample(52).p,road.sample(172).p] {
            for dest in [FishQuay.bays[1],FishQuay.publicApproach] {
                var nav=NavPath()
                nav.update(w,from,dest,"Lot 47",0)
                expect(nav.distance<240 && nav.points.count>12 &&
                       distance(nav.points.last ?? .zero,dest)<0.03,"destination route reaches private quay")
                for (a,b) in zip(nav.points,nav.points.dropFirst()) where FishQuay.insideDeck(a) && FishQuay.insideDeck(b) {
                    for i in 0...20 {
                        let p=lerp(a,b,Float(i)/20)
                        expect(FishQuay.marketBody.distanceTo(p)>0.25 && gap(p,0.28),
                               "route stays outside the reserved shed at \(p)")
                    }
                }
            }
        }
        print("Fish Quay \(n-failed)/\(n)")
        return failed
    }
}
