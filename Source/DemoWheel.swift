import Foundation
import simd

/// A physical rehearsal driver for Demonstrator. The job chooses a bay
/// and an exit. Each tick reads the road book and returns ordinary controls.
struct DemoWheel {
    enum Route:String,CaseIterable {case closeTicket,wideTicket,v8Jump}
    private struct Mark {
        var p:V2
        var yaw:Float
        var speed:Float
        var distance:Float=0
        var support:MultiStorey.Support = .outside
    }
    private struct Trace {
        var p:V2
        var yaw:Float
        var marks:[Mark]
        init(_ position:V2,_ heading:Float,_ speed:Float=4.6) {
            p=position;yaw=heading
            marks=[Mark(p:p+MultiStorey.centre,yaw:yaw,speed:speed)]
        }
        mutating func straight(_ length:Float,_ speed:Float) {
            guard length>0.005 else {return}
            let origin=p,n=max(1,Int(ceil(length/0.36)))
            for i in 1...n {
                p=origin+dir(yaw)*(length*Float(i)/Float(n))
                marks.append(Mark(p:p+MultiStorey.centre,yaw:yaw,speed:speed))
            }
        }
        mutating func turn(_ change:Float,_ radius:Float,_ speed:Float) {
            let origin=p,heading=yaw,f=dir(yaw),hand:Float=change<0 ? -1:1
            let r=right(f)*hand,n=max(1,Int(ceil(abs(change)*radius/0.29)))
            for i in 1...n {
                let sweep=abs(change)*Float(i)/Float(n)
                p=origin+radius*(f*sin(sweep)+r*(1-cos(sweep)))
                yaw=angle(heading+hand*sweep)
                marks.append(Mark(p:p+MultiStorey.centre,yaw:yaw,speed:speed))
            }
        }
    }
    let route:Route
    let start:CairnSix.Demonstrator
    private let marks:[Mark]
    private(set) var finished=false
    private(set) var progress:Float=0
    private(set) var crossTrack:Float=0
    private(set) var targetSpeed:Float=0
    private(set) var lineLost=false
    private var segment=0
    private var launching=false

    var distance:Float {marks.last!.distance}
    var finish:V2 {marks.last!.p}
    static func bay(_ start:CairnSix.Demonstrator)->MultiStorey.Socket {
        let name=MultiStorey.showroomBays[start == .rooftop ? 1:0]
        return MultiStorey.sockets.first{$0.name==name}!
    }

    init(start:CairnSix.Demonstrator,route:Route) {
        self.start=start;self.route=route
        let bay=Self.bay(start)
        var points=Self.course(bay,start,route)
        Self.map(&points,from:bay.pose)
        Self.alignLanes(&points)
        Self.map(&points,from:bay.pose)
        for i in points.indices {
            let prior=points[max(0,i-1)],next=points[min(points.count-1,i+1)]
            let curvature=abs(angle(next.yaw-prior.yaw))/max(0.02,length(next.p-prior.p))
            points[i].speed=min(points[i].speed,sqrt(4.15/max(0.001,curvature)))
        }
        if route != .v8Jump {points[points.count-1].speed=0}
        for n in (0..<points.count-1).reversed() {
            let gap=points[n+1].distance-points[n].distance
            points[n].speed=min(points[n].speed,sqrt(sq(points[n+1].speed)+6.9*gap))
        }
        marks=points
    }

    private static func map(_ points:inout [Mark],from start:MultiStorey.Pose) {
        var pose=start,distance:Float=0
        for i in points.indices {
            if i>0 {
                let previous=points[i-1],mark=points[i]
                distance+=length(mark.p-previous.p)
                let body=MultiStorey.Body.vehicle(width:1.10,length:2.60,height:1.4,yaw:mark.yaw)
                pose=MultiStorey.step(pose,toward:mark.p,body:body,fromYaw:previous.yaw).pose
            }
            points[i].distance=distance
            points[i].support=pose.support
        }
    }

    /// Use the left descending lane of each flight. Taper on the landings
    /// where the surveyed turn opens out and rejoins the level drive aisle.
    private static func alignLanes(_ points:inout [Mark]) {
        let guide=points
        let flights=Set(guide.compactMap{mark -> MultiStorey.Flight? in
            if case .ramp(let flight)=mark.support {return flight}
            return nil
        })
        for flight in flights {
            let support=MultiStorey.Support.ramp(flight)
            guard let first=guide.firstIndex(where:{$0.support==support}),
                  let last=guide.lastIndex(where:{$0.support==support}) else {continue}
            let start=guide[first].distance,end=guide[last].distance
            let drift:Float=flight.side == .east ? 2.18:-2.18
            for n in guide.indices {
                let station=guide[n].distance
                let into=ease(start-7.7,start+0.45,station)
                let out=1-ease(end-0.8,end+7.35,station)
                points[n].p.x+=drift*into*out
            }
        }
        for n in guide.indices {
            let a=max(0,n-1),b=min(guide.count-1,n+1)
            let old=guide[b].p-guide[a].p,new=points[b].p-points[a].p
            if length_squared(old)>0.00001,length_squared(new)>0.00001 {
                points[n].yaw=angle(guide[n].yaw+angle(yawOf(new)-yawOf(old)))
            }
        }
    }

    private static func course(_ bay:MultiStorey.Socket,_ start:CairnSix.Demonstrator,_ route:Route)->[Mark] {
        let centre=MultiStorey.centre,downNorth=route != .v8Jump
        var line=Trace(bay.pose.p-centre,bay.yaw)
        if (start == .rooftop && downNorth) || (start == .floor && !downNorth) {
            let radius:Float=6.30
            line.straight(23.05-line.p.x-radius,4.6)
            line.turn(pi/2,radius,4.75)
            if start == .rooftop {line.straight(line.p.y-1,7.25)}
        } else {
            if start == .rooftop {
                let radius:Float=6.25
                line.straight(23.05-line.p.x-radius,4.65)
                line.turn(pi,radius,5.2)
            } else {
                let radius:Float=6.25
                line.straight(23.05-line.p.x-radius,4.6)
                line.turn(-pi/2,radius,5.0)
                line.straight(19.25-line.p.y,6.3)
                line.turn(-pi/2,radius,5.5)
            }
            line.straight(line.p.x-6.4,6.9)
            line.turn(-pi/2,6.4,5.0)
            if start == .floor {line.straight(line.p.y+9.75,7.8)}
            line.turn(pi/2,6.4,5.1)
            line.straight(line.p.x+16.65,7.4)
            line.turn(pi/2,6.4,5.05)
            if start == .rooftop {line.straight(-1-line.p.y,6.2)}
        }
        let known=MultiStorey.paths[downNorth ? 1:0].points.reversed().map {
            Mark(p:$0.p,yaw:angle($0.yaw+pi),speed:$0.speed*0.84)
        }
        let join=known.indices.min { a,b in
            func cost(_ i:Int)->Float {
                let candidate=known[i]
                return length_squared(candidate.p-centre-line.p)+sq(5*angle(candidate.yaw-line.yaw))
            }
            return cost(a)<cost(b)
        }!
        if downNorth {
            let cut=known.indices.last { index in
                let p=known[index].p-centre
                return p.x < -9.7 && abs(p.y-26)<0.06 && abs(angle(known[index].yaw-pi/2))<0.04
            }!
            line.marks.append(contentsOf:known[(join+1)...cut])
            let last=known[cut],radius:Float=6
            line.p=last.p-centre;line.yaw=last.yaw
            let stop=route == .closeTicket ? VisitorPass.idealStop:MultiStorey.at(-1.62,37.35)
            line.straight(stop.x-centre.x-radius-line.p.x,5.1)
            line.turn(-pi/2,radius,4.65)
            line.straight(stop.y-centre.y-line.p.y,3.1)
        } else {
            let cut=known.indices.first{known[$0].p.x-centre.x>21 && abs(known[$0].p.y-centre.y)<0.01}!
            line.marks.append(contentsOf:known[(join+1)...cut])
        }
        return line.marks
    }

    private func projection(_ run:Run,_ all:Bool=false)->(index:Int,station:Float,loss:Float)? {
        let support=run.storey ?? .outside
        let lower=all ? 0:max(0,segment-5),upper=all ? marks.count-1:min(marks.count-1,segment+26)
        var best:(index:Int,station:Float,loss:Float)?
        for n in lower..<upper {
            let a=marks[n],b=marks[n+1]
            guard support==a.support || support==b.support else {continue}
            let d=b.p-a.p
            let t=clamp(dot(run.pos-a.p,d)/max(0.00001,length_squared(d)),0,1)
            let error=length_squared(lerp(a.p,b.p,t)-run.pos)+0.91*(1-cos(run.yaw-angle(a.yaw+t*angle(b.yaw-a.yaw))))
            if error<(best?.loss ?? .infinity) {best=(n,mix(a.distance,b.distance,t),error)}
        }
        return best
    }
    private func sample(_ at:Float)->Mark {
        let d=clamp(at,0,distance)
        var a=0,b=marks.count-1
        while a+1<b {
            let middle=(a+b)/2
            if marks[middle].distance<=d {a=middle} else {b=middle}
        }
        let x=marks[a],y=marks[b],t=(d-x.distance)/max(0.00001,y.distance-x.distance)
        return Mark(p:lerp(x.p,y.p,t),yaw:angle(x.yaw+t*angle(y.yaw-x.yaw)),speed:mix(x.speed,y.speed,t))
    }

    @discardableResult mutating func resume(_ run:Run)->Bool {
        let inChute=run.pos.x>MultiStorey.centre.x+17.25 && run.pos.x<5896.5 &&
            abs(CabJump.local(run.pos).x)<1.2 && abs(angle(run.yaw-CabJump.yaw))<0.38
        if route == .v8Jump,run.car?.id==start.rawValue,run.cabJump != nil,
           (inChute || run.cabJump?.result != nil || run.cabJump?.active == true) {
            launching=true;finished=false;lineLost=false
            return true
        }
        guard let match=projection(run,true),match.loss<sq(2.5) else {return false}
        progress=match.station;segment=match.index;finished=false;lineLost=false
        return true
    }

    mutating func control(_ run:Run,_ dt:Float=1/60)->Control {
        guard let car=run.car,car.id==start.rawValue,car.model == .cairn,dt>0 else {return Control(brake:true)}
        if finished {return Control(brake:route != .v8Jump)}
        if route == .v8Jump && (launching || (progress > distance-5.5 && run.pos.x>MultiStorey.centre.x+17.25)) {
            launching=true
            return jump(run)
        }
        guard let found=projection(run),found.loss<sq(2.75) else {
            lineLost=true
            targetSpeed=0
            return Control(brake:true)
        }
        lineLost=false
        if found.station>=progress-0.30 {segment=found.index;progress=max(progress,found.station)}
        let here=sample(progress),ahead=distance-progress
        let tangent=dir(here.yaw),speed=max(0,run.speed)
        crossTrack=dot(run.pos-here.p,right(tangent))
        if ahead<0.31 && speed<0.28 && length(run.pos-finish)<0.59 {
            finished=true
            return Control(brake:true)
        }
        let lead=max(0.25,speed*0.17)
        let a=sample(progress+lead-0.46),b=sample(progress+lead+0.46)
        let bend=angle(b.yaw-a.yaw)/max(0.64,length(b.p-a.p))
        let slip=atan2(run.slide,max(1.5,speed))
        let correction=atan2(-crossTrack,max(1.3,speed*0.55))
        let wanted=speed*bend+3.35*angle(here.yaw-run.yaw-slip+correction)
        let available=car.model.steeringLimit(speed)*min(1,speed/7.5)*mix(0.84,1,1-run.wet*0.12)
        let steer=clamp(wanted/max(0.13,available),-1,1)
        let remaining=min(0.34,max(0,ahead-0.24))
        targetSpeed=min(sample(progress+remaining).speed,sqrt(6.9*max(0,ahead-0.11)))
        let wish=clamp((targetSpeed-speed)*2.4,-6.7,4.7)
        let pose=MultiStorey.Pose(p:run.pos,support:run.storey ?? .outside)
        let height=MultiStorey.height(at:pose) ?? MultiStorey.datum
        let probe=MultiStorey.contactHeight(at:run.pos+tangent*0.65,from:pose) ?? height
        let grade=clamp((probe-height)/0.65,-0.19,0.19)
        let load=9.81*grade/sqrt(1+grade*grade)*ease(0.4,4,speed)
        if run.quietCairn {
            // The silent controls push the car at walking speed and use
            // the handbrake. Leave the foot brake circuit dark on Level 1.
            targetSpeed=min(targetSpeed,5.74)
            let effort=(targetSpeed-speed)*1.74+0.30+load
            if ahead<0.24 || targetSpeed<0.35 || (speed>targetSpeed+0.19 && effort<(-0.41)) {
                return Control(steer:steer/1.45,brake:true)
            }
            return Control(gas:sat(effort/2.48),steer:steer)
        }
        let effort=wish+0.50+load
        if ahead<0.24 || targetSpeed<0.35 {return Control(steer:steer,brake:true)}
        if effort>=0 {return Control(gas:sat(effort/max(1,car.model.power*(1-run.wet*0.12))),steer:steer)}
        if speed>0.58 && wish<(-3.1) {return Control(gas:-sat((-wish-2.4)/18.5),steer:steer)}
        return Control(steer:steer)
    }

    private mutating func jump(_ run:Run)->Control {
        targetSpeed=32/2.23694
        if run.cabJump?.result != nil && run.pos.x>5896 {finished=true}
        let offset=CabJump.local(run.pos).x
        let turn=angle(CabJump.yaw-run.yaw)
        let steer=clamp(offset * -0.25+turn*0.81,-0.26,0.26)
        if run.cabJump?.phase == .airborne {return Control(gas:1)}
        if run.cabJump?.result != nil {
            targetSpeed=36/2.23694
            return Control(gas:clamp((targetSpeed-run.speed)*0.43+0.10,-0.45,0.73),steer:steer)
        }
        let grade=run.carrierPose.map{sin($0.pitch)*0.52} ?? 0
        let pedal=clamp((targetSpeed-run.speed)*0.55+0.04+grade,-0.65,1)
        return Control(gas:pedal,steer:steer)
    }
}
