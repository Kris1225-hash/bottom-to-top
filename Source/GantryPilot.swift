import simd

/// Authored centre paths for the four Box Office drives. The pilot only
/// returns controls. Start it after the actor has finished the normal door
/// interaction (or after the cab has completed its gate/turntable beat).
struct GantryPilot {
    enum Leg:String,CaseIterable {
        case loanToBuzzer,loanToBolt,southCabToHall,eastCabToHall
        var returning:Bool {self == .southCabToHall || self == .eastCabToHall}
    }

    private struct Point {
        let p:V2
        let metres:Float
        var speed:Float
    }
    private struct Track {
        var points=[Point]()
        let reverse:Bool
        var end:V2 {points.last!.p}
        var extent:Float {points.last!.metres}
        mutating func add(_ p:V2,_ cap:Float) {
            guard let a=points.last else {points.append(Point(p:p,metres:0,speed:cap));return}
            let m=distance(a.p,p)
            guard m>0.012 else {return}
            let steps=max(1,Int(ceil(m/0.47)))
            for step in 1...steps {
                let u=Float(step)/Float(steps)
                points.append(Point(p:lerp(a.p,p,u),metres:a.metres+u*m,speed:cap))
            }
        }
        mutating func curve(to dst:V2,from f:V2,to q:V2,handles:V2,_ cap:Float) {
            let a=end,b=a+f*handles.x,c=dst-q*handles.y
            for step in 1...30 {
                let u=Float(step)/30,v=1-u
                add(a*(v*v*v)+b*(3*v*v*u)+c*(3*v*u*u)+dst*(u*u*u),cap)
            }
        }
        mutating func finish(lateral:Float=2.15,braking:Float=6.8) {
            let count=points.count
            guard count>2 else {return}
            points[count-1].speed=0
            for j in (0..<(count-1)).reversed() {
                let a=points[max(0,j-3)].p,b=points[j].p,c=points[min(count-1,j+3)].p
                let span=(distance(a,b)+distance(b,c))*0.5
                if a != b && b != c {
                    let curvature=abs(angle(yawOf(c-b)-yawOf(b-a)))/max(0.4,span)
                    points[j].speed=min(points[j].speed,sqrt(lateral/max(0.009,curvature)))
                }
                let gap=points[j+1].metres-points[j].metres
                points[j].speed=min(points[j].speed,sqrt(points[j+1].speed*points[j+1].speed+braking*gap))
            }
        }
    }

    let leg:Leg
    let routeName:String?
    private let fasterReturn:Bool
    private let tracks:[Track]
    private var section=0
    private var segment=0
    private var station:Float=0
    private var idle:Float=0
    private struct Pass {
        let start:Float,merge:Float,end:Float,width:Float
        func offset(_ s:Float)->Float {width*ease(start,start+17,s)*(1-ease(merge,end,s))}
    }
    private var passing:Pass?
    private(set) var finished=false
    private(set) var issue:String?
    private(set) var topSpeed:Float=0
    private(set) var routeError:Float=0
    var goal:V2 {tracks.last!.end}
    var diagnostic:String {"\(leg.rawValue) section \(section+1), station \(station), goal \(goal)"}

    init(_ g:Game,_ leg:Leg)throws {
        self.leg=leg
        let bypass=leg == .southCabToHall && g.state.boxOffice?.stage == .run
        fasterReturn=bypass
        routeName=bypass ? "Clydeside / A8 bypass":nil
        let w=g.world
        func ref(_ tail:String,_ head:String)throws->LaneRef {
            guard let road=w.links[tail]?.first(where:{w.head($0)==head}) else {
                throw GameError.message("Box Office route has no \(tail) to \(head) leg")
            }
            return road
        }
        func route(_ nodes:[String])throws->[LaneRef] {
            try zip(nodes,nodes.dropFirst()).map{try ref($0,$1)}
        }
        func lane(_ ref:LaneRef,_ s:Float)->RoadSample {g.carSample(ref,s)}
        func station(_ ref:LaneRef,_ x:Float)->Float {
            let road=w.roads[ref.id]
            return stride(from:Float(0),through:road.meters,by:0.25).min {
                abs(lane(ref,$0).p.x-x)<abs(lane(ref,$1).p.x-x)
            } ?? 0
        }
        func traffic(_ ref:LaneRef)->Traffic {
            let at=lane(ref,0)
            return Traffic(ref:ref,s:0,speed:7,wanted:0.8,p:at.p,yaw:yawOf(at.f),model:leg.returning ? .taxi:.hatch,
                           color:0,lane:0)
        }
        func roadPath(_ path:inout Track,_ refs:[LaneRef],_ from:Float,_ stop:Float) {
            var cursor=from
            for (index,ref) in refs.enumerated() {
                let following=index+1<refs.count ? g.junction(traffic(ref),refs[index+1]):nil
                let limit=following?.start ?? stop
                let style=w.roads[ref.id].style
                let cap:Float
                if bypass {
                    cap=style == .quay ? 15.4:style == .avenue ? 23:(w.roads[ref.id].code=="A8" ? 24:20.7)
                } else {
                    cap=style == .quay ? 9.4:min(14.5,style.limit*0.86)
                }
                for s in stride(from:cursor,to:max(cursor,limit),by:0.5) {path.add(lane(ref,s).p,cap)}
                path.add(lane(ref,limit).p,min(bypass ? 15.0:8.8,cap))
                if let turn=following {
                    let slow=dot(turn.line.first!.f,turn.line.last!.f)<0.82
                    let cap:Float=bypass ? (slow ? 8.4:15.2):(slow ? 5.1:8.4)
                    for sample in turn.line {path.add(sample.p,cap)}
                    cursor=turn.finish
                }
            }
        }
        guard let boulevard=w.links["west1"]?.first(where:{w.roads[$0.id].code=="CLYDESIDE"}) else {
            throw GameError.message("Missing Clydeside approach")
        }
        let cross=w.head(boulevard)
        let hallToTrams=["quay-canting5","platN","quay-ferryRd0",cross,"quay-saw0","tramS"]
        let finnies=(0...4).map{"quay-finnie"+String($0)}
        let westGate=["quay-foundry0","tramS","quay-saw0",cross]
        var result=[Track]()
        if !leg.returning {
            let graph=try route(hallToTrams+(leg == .loanToBuzzer
                ? ["quay-foundry0"]:finnies+["tramN","quay-foundry6","quay-foundry5"]))
            let entry=graph[0],s=station(entry,Platers.loan.x-6.4),merge=lane(entry,s)
            let reverseEnd=V2(Platers.loan.x,merge.p.y+6.4)
            var reverse=Track(reverse:true)
            reverse.add(Platers.loan,3.9)
            reverse.add(reverseEnd,3.9)
            reverse.finish()
            result.append(reverse)
            var drive=Track(reverse:false)
            drive.add(reverseEnd,4.0)
            drive.curve(to:merge.p,from:V2(0,-1),to:merge.f,handles:V2(3.55,3.55),4.8)
            let last=graph.last!
            if leg == .loanToBuzzer {
                let stop=station(last,TramWorks.buzzer.x-0.3)
                roadPath(&drive,graph,s,stop)
            } else {
                let stop=station(last,TramWorks.bolt.x-7.6)
                roadPath(&drive,graph,s,stop)
                let start=lane(last,stop),drop=TramWorks.at(21.74,57.0)
                drive.curve(to:drop,from:start.f,to:V2(0,-1),handles:V2(4.4,4.6),4.6)
            }
            drive.finish()
            result.append(drive)
        } else {
            let fromSouth=leg == .southCabToHall
            let shortcut=["quay-ferryRd0","platN","quay-canting5","quay-canting4"]
            let dockEast=(0...5).map{"quay-canting"+String($0)}
            let around=["west1","west0","quay-fitting0","quay-fitting1","platS"]+dockEast
            let easternEntry=["quay-foundry3","quay-foundry2","quay-foundry1"]
            let ids=bypass ? westGate+around:fromSouth ? westGate+shortcut:easternEntry+westGate+around
            let graph=try route(ids)
            let first=graph[0]
            var drive=Track(reverse:false)
            let gate=fromSouth ? TramWorks.at(0,-44):TramWorks.at(74.1,0)
            let gateAim:V2=fromSouth ? V2(0,-1):V2(1,0)
            let pose=fromSouth ? TramWorks.at(-5.5,-49.5):TramWorks.at(79.6,-5.5)
            let entry=fromSouth ? station(first,pose.x):Float(6)
            let merge=lane(first,entry)
            let gatePace:Float=bypass ? 14:4.6
            drive.add(fromSouth ? TramWorks.at(0,-34):TramWorks.at(48,0),gatePace)
            drive.add(gate,gatePace)
            drive.curve(to:merge.p,from:gateAim,to:merge.f,handles:V2(3.1,3.4),bypass ? 7.4:4.6)
            let last=graph.last!,parking=Platers.parked
            let stop=station(last,parking.x+(fromSouth && !bypass ? -6.3:6.3))
            roadPath(&drive,graph,entry,stop)
            let parkingEntry=lane(last,stop)
            let turnEnd=V2(parking.x,parkingEntry.p.y-6.5)
            drive.curve(to:turnEnd,from:parkingEntry.f,to:V2(0,-1),handles:V2(3.7,3.4),4.55)
            drive.add(parking,3.0)
            if bypass {drive.finish(lateral:5.45,braking:11.7)}
            else {drive.finish()}
            result.append(drive)
        }
        tracks=result
    }

    private func safeSpeed(_ g:Game,_ track:Track,_ model:Vehicle,_ speed:Float,_ want:Float)->Float {
        // The bolt route crosses both Ferry Road lanes at this T. Check
        // the intended turn of nearby traffic before committing to the cut.
        let here=g.state.pos
        guard leg == .loanToBolt,let junction=g.world.nodes["tramN"],
              distance_squared(here,junction)<sq(38) else {return want}
        let look=max(8,speed*2.1+5)
        let nearby=g.traffic.filter{distance_squared($0.p,here)<sq(look+22)}
        guard !nearby.isEmpty else {return want}
        let cruise=max(2,max(speed,want))
        let points=track.points
        let size=V2(model.width+0.55,model.length+0.72)
        var cap=want
        for car in nearby {
            var probe=car, index=segment
            for step in 1...10 {
                let time=Float(step)*0.22
                let travelled=min(look,cruise*time)
                let ahead=min(track.extent,station+travelled)
                while index<points.count-2 && points[index+1].metres<ahead {index+=1}
                let a=points[index],b=points[index+1]
                let f=unit(b.p-a.p)
                let p=lerp(a.p,b.p,sat((ahead-a.metres)/(b.metres-a.metres)))
                let body=OBB(p,size,yawOf(f))
                let pose=g.advanceTraffic(&probe,car.speed*0.22)
                let q=pose.p-right(pose.f)*car.shoulder
                let space=V2(car.model.width+0.62,car.model.length+1.1+car.speed*0.41)
                let future=OBB(q,space,yawOf(pose.f))
                if body.penetration(future)>0 || body.penetration(car.box)>0 {
                    // Hold about one bonnet length back from the first overlap.
                    // At a junction the NPC may already be committed to its turn.
                    cap=min(cap,sqrt(7.6*max(0,travelled-3.1)))
                    break
                }
                if ahead==track.extent {break}
            }
        }
        return cap
    }

    // The long A8 arc has a second lane and room to pass between
    // junctions. Keep the normal lane everywhere else in the rehearsal.
    private func openPass(_ g:Game,_ hit:RoadHit,_ speed:Float)->Pass? {
        guard fasterReturn,g.state.law.level>0,hit.id>=0,speed>8 else {return nil}
        let road=g.world.roads[hit.id]
        guard road.code=="A8",road.meters>175,hit.edge<0 else {return nil}
        let f=g.state.direction,p=g.state.pos
        let ahead=dot(f,hit.f)>0 ? road.meters-hit.along:hit.along
        let traffic=g.traffic.filter{distance_squared($0.p,p)<sq(230)}
        let leader=traffic.compactMap { car -> (gap:Float,v:Float)? in
            guard car.ref.id==hit.id,dot(f,dir(car.yaw))>0.84 else {return nil}
            let delta=car.p-p
            let gap=dot(f,delta),side=dot(right(f),delta)
            return gap>4.3 && gap<38 && abs(side)<2.65 && car.speed<16 ? (gap,car.speed):nil
        }.min{$0.gap<$1.gap}
        guard let leader else {return nil}
        let cruise:Float=21
        let reach=max(39,(leader.gap+8)*cruise/(cruise-leader.v))
        let lane=Pass(start:station,merge:station+reach,end:station+reach+17,width:road.style.lane*2)
        let extent=lane.end-station
        guard extent<ahead-13 else {return nil}
        // Check the opposing approach and the patrol beside the player
        // before committing to the lane change.
        let forward=dot(f,hit.f)>0
        for car in traffic where car.ref.id==hit.id && car.ref.reverse==forward {
            let s=forward ? road.meters-car.s:car.s
            let gap=forward ? s-hit.along:hit.along-s
            if gap > -8 && gap < extent+(car.speed*extent/cruise)+24 {return nil}
        }
        for cop in g.state.law.cops {
            let delta=cop.p-p
            let side=dot(right(f),delta),along=dot(f,delta)
            if along > -8 && along < extent+16 && side>1.3 && side<7.8 {return nil}
        }
        return lane
    }

    private func trafficPace(_ g:Game,_ model:Vehicle,_ want:Float,_ hit:RoadHit)->Float {
        guard fasterReturn,hit.id>=0 else {return want}
        let p=g.state.pos,f=g.state.direction
        var cap=want
        let merging=(passing?.offset(station+14) ?? 0)>1.2
        for car in g.traffic where car.ref.id==hit.id && dot(f,dir(car.yaw))>0.67 {
            let delta=car.p-p
            let along=dot(delta,f),side=dot(delta,right(f))
            if along<0.2 || along>45 || abs(side)>2.1+0.026*along {continue}
            // Once a checked lane change is under way only a car on
            // the right can lead us. Until then preserve a stopping gap.
            if merging && side<1.4 && along>9 {continue}
            let gap=along-(model.length+car.model.length)*0.5-2.1
            let lead=car.speed
            cap=min(cap,max(0,sqrt(sq(lead)+9.8*max(0,gap))-max(0,-gap)*0.55))
        }
        return cap
    }

    mutating func tick(_ g:Game,_ dt:Float=1/60)->Control {
        guard !finished,issue==nil else {return Control(brake:true)}
        guard let model=g.state.car?.model else {issue="Box Office pilot lost its driver";return Control(brake:true)}
        let track=tracks[section],points=track.points
        let pos=g.state.pos
        let speed=abs(g.state.speed)
        topSpeed=max(topSpeed,speed)
        var nearest=Float.infinity,advanced=station,chosen=segment
        let low=max(0,segment-2),high=min(points.count-2,segment+32)
        for i in low...high {
            let a=points[i],b=points[i+1],f=b.p-a.p
            let t=sat(dot(f,pos-a.p)/max(0.000001,length_squared(f)))
            let gap=distance_squared(pos,a.p+f*t)
            if gap<nearest {nearest=gap;advanced=mix(a.metres,b.metres,t);chosen=i}
        }
        routeError=max(routeError,sqrt(nearest))
        if advanced>station+0.013 {idle=0}else {idle+=dt}
        station=max(station,advanced);segment=max(segment,chosen)
        let left=track.extent-station
        if left<0.48 && distance(pos,track.end)<0.72 && speed<0.21 {
            if section+1==tracks.count {finished=true}
            else {section+=1;station=0;segment=0;idle=0}
            return Control(brake:true)
        }
        if nearest>sq(5.7) || idle>10 {
            issue="\(diagnostic) stopped following • pos \(pos), yaw \(g.state.yaw), error \(sqrt(nearest))"
            return Control(brake:true)
        }

        let hit=g.world.nearest(pos)
        if let pass=passing,station>=pass.end {passing=nil}
        if passing==nil {passing=openPass(g,hit,speed)}
        let aimDistance=clamp(1.6+speed*0.43,1.8,5.9)
        let aimStation=min(track.extent,station+aimDistance)
        var k=segment
        while k+1<points.count-1 && points[k+1].metres<aimStation {k+=1}
        let a=points[k],b=points[k+1]
        var aim=lerp(a.p,b.p,sat((aimStation-a.metres)/(b.metres-a.metres)))
        if aimStation==track.extent && left<aimDistance {
            aim+=unit(points.last!.p-points[points.count-2].p)*(aimDistance-left)
        }
        if let pass=passing {aim+=right(unit(b.p-a.p))*pass.offset(aimStation)}
        let motionYaw=track.reverse ? angle(g.state.yaw+pi):g.state.yaw
        let towards=aim-pos,heading=angle(yawOf(towards)-motionYaw)
        let usable=max(2.0,speed)
        let dirt=g.tyreSurface(pos,hit).dirt
        let traction:Float=dirt ? 0.65:(1-g.state.wet*0.12)
        let turn=model.steeringLimit(usable)*min(1,usable/7.5)*mix(0.84,1,traction)
        let curvature=2*sin(heading)/max(1.5,length(towards))
        let demand=clamp(curvature*usable/max(0.04,turn*0.89)*(track.reverse ? -1:1),-1,1)
        let steer=clamp(demand+(demand-g.state.steer)*0.72,-1,1)
        var want=min(points[min(points.count-1,segment+1)].speed,max(0.0,(left-0.19)*1.29))
        if abs(heading)>0.35 {want=min(want,3.8)}
        if left>0.38 {want=max(want,0.57)}
        want=safeSpeed(g,track,model,speed,want)
        want=trafficPace(g,model,want,hit)
        if want<0.18 {return Control(steer:steer,brake:true)}
        let gap=want-speed
        if gap < -0.55 {return Control(gas:clamp(gap*0.29,-0.88,-0.12)*(track.reverse ? -1:1),steer:steer)}
        let gas=clamp(gap*0.48+0.16,0.015,0.88)*(track.reverse ? -1:1)
        return Control(gas:gas,steer:steer)
    }
}
