import Foundation
import simd

/// A fixed-step rehearsal driver for the surveyed parking routes. It only
/// emits the same pedal and steer controls as a player.
struct RampPilot {
    private struct Mark {
        let p: V2
        let yaw, distance: Float
        let support: MultiStorey.Support
        var speed: Float
    }
    private struct Sample {
        let p: V2
        let yaw, speed: Float
    }
    private let marks: [Mark]
    private let streetExit: MultiStorey.Portal?
    let name: String
    private(set) var progress: Float=0
    private(set) var targetSpeed: Float=0
    private(set) var crossTrack: Float=0
    private(set) var finished=false
    private(set) var yieldingAtRoad=false
    private var segment=0
    private var clearedRoad=false

    var distance: Float {marks.last!.distance}
    var finish: V2 {marks.last!.p}

    init(_ path: MultiStorey.Path, pace selectedPace: Float=0.88,
         startingOn start:MultiStorey.Support = .outside) {
        precondition(path.points.count>=2)
        name=path.name
        let end=path.points.last!
        streetExit=MultiStorey.Portal.allCases.first { portal in
            let axis:V2=portal == .east ? V2(1,0):V2(0,1)
            return length_squared(MultiStorey.roadLip(portal)-end.p)<110 && dot(axis,dir(end.yaw))>0.95
        }
        let pace=clamp(selectedPace,0.55,1)
        var result=[Mark]()
        result.reserveCapacity(path.points.count)
        let body=MultiStorey.Body.vehicle(width:1.1,length:2.6,height:1.4,yaw:path.points[0].yaw)
        var mapped=MultiStorey.Pose(p:path.points[0].p,support:start)
        var distance: Float=0
        for (i,p) in path.points.enumerated() {
            let before=path.points[max(0,i-1)],after=path.points[min(path.points.count-1,i+1)]
            let span=max(0.01,length(after.p-before.p))
            let curvature=abs(angle(after.yaw-before.yaw))/span
            let corner=sqrt(4.9/max(0.0001,curvature))
            distance+=length(p.p-before.p)
            if i>0 {
                let b=MultiStorey.Body.vehicle(width:body.width,length:body.length,height:body.height,yaw:p.yaw)
                // Map the expected support of the authored guide for restart.
                // This never moves the vehicle being driven.
                mapped=MultiStorey.step(mapped,toward:p.p,body:b,fromYaw:before.yaw).pose
            }
            result.append(Mark(p:p.p,yaw:p.yaw,distance:distance,support:mapped.support,
                               speed:min(p.speed*pace,corner)))
        }
        result[result.count-1].speed=0
        for n in stride(from:result.count-2,through:0,by:-1) {
            let next=result[n+1],s=result[n]
            result[n].speed=min(s.speed,sqrt(next.speed*next.speed+7.2*(next.distance-s.distance)))
        }
        marks=result
    }

    /// Recover the path cursor after a normal save reload. The saved surface
    /// distinguishes overlapping levels, and heading disambiguates a crossing.
    /// Returns false when the restored car is away from the guide.
    @discardableResult mutating func resume(_ run: Run) -> Bool {
        let support=run.storey ?? .outside
        let pose=MultiStorey.Pose(p:run.pos,support:support)
        guard support == .outside || MultiStorey.height(at:pose) != nil,
              let p=project(run.pos,run.yaw,support,in:0..<(marks.count-1)),
              p.error<sq(3.25) else {return false}
        segment=p.segment;progress=p.at;finished=false;clearedRoad=false
        return true
    }

    private func project(_ p: V2,_ yaw: Float,_ support: MultiStorey.Support,
                         in indices: Range<Int>) -> (segment: Int, at: Float, error: Float)? {
        var best: (segment: Int, at: Float, error: Float)?
        for n in indices {
            let a=marks[n],b=marks[n+1]
            guard support==a.support || support==b.support else {continue}
            let d=b.p-a.p
            let t=clamp(dot(p-a.p,d)/max(0.000001,length_squared(d)),0,1)
            let q=a.p+d*t
            let y=a.yaw+angle(b.yaw-a.yaw)*t
            let error=length_squared(q-p)+0.9*(1-cos(yaw-y))
            if error<(best?.error ?? .infinity) {
                best=(n,mix(a.distance,b.distance,t),error)
            }
        }
        return best
    }

    private func sample(_ s: Float) -> Sample {
        let d=clamp(s,0,distance)
        var a=0,b=marks.count-1
        while a+1<b {
            let m=(a+b)/2
            if marks[m].distance<=d {a=m} else {b=m}
        }
        let p=marks[a],q=marks[b],u=(d-p.distance)/max(0.00001,q.distance-p.distance)
        return Sample(p:lerp(p.p,q.p,u),yaw:angle(p.yaw+angle(q.yaw-p.yaw)*u),speed:mix(p.speed,q.speed,u))
    }

    private func crossTraffic(_ traffic:[Traffic],_ lip:V2,_ outward:V2,_ car:Vehicle) -> Bool {
        let across=right(outward)
        let width=car.width*0.5+0.7
        let end=max(0,dot(finish-lip,outward))+car.length*0.5+0.4
        func clip(_ x:Float,_ v:Float,_ low:Float,_ high:Float,_ t:inout V2)->Bool {
            if abs(v)<0.001 {return x>=low && x<=high}
            let a=(low-x)/v,b=(high-x)/v
            t.x=max(t.x,min(a,b));t.y=min(t.y,max(a,b))
            return t.x<=t.y
        }
        for moving in traffic where length_squared(moving.p-lip)<sq(100) {
            let q=moving.p-lip,f=dir(moving.yaw),r=right(f)
            let v=f*moving.speed
            let box=abs(f)*moving.model.length*0.5+abs(r)*moving.model.width*0.5
            let front=dot(box,abs(outward)),side=dot(box,abs(across))
            // Intersect the moving traffic hull with the driveway's future
            // sweep, even when it would pass between fixed-step samples.
            var interval=V2(0,4.25)
            if clip(dot(q,outward),dot(v,outward),-0.55-front,end+front,&interval) &&
               clip(dot(q,across),dot(v,across),-width-side,width+side,&interval) {return true}
        }
        return false
    }

    mutating func tick(_ g: Game,_ dt: Float) -> Control {
        let run=g.state
        guard let car=run.car,dt>0,!finished else {return Control(brake:true)}
        let support=run.storey ?? .outside
        let search=max(0,segment-6)..<min(marks.count-1,segment+25)
        guard let hit=project(run.pos,run.yaw,support,in:search),hit.error<sq(3.25) else {
            targetSpeed=0
            return Control(brake:true)
        }
        if hit.at>=progress-0.3 {
            segment=hit.segment
            progress=max(progress,hit.at)
        }
        let here=sample(progress)
        let tangent=dir(here.yaw)
        crossTrack=dot(run.pos-here.p,right(tangent))
        let speed=max(0,run.speed)
        let remaining=distance-progress
        if remaining<0.31 && speed<0.28 && length(run.pos-finish)<0.72 {
            finished=true
            return Control(brake:true)
        }

        // Preview through the steering servo's lag. Yaw of the velocity
        // includes the normal arcade lateral slip, particularly in hairpins.
        let lead=max(0.25,speed*0.17)
        let a=sample(progress+lead-0.46),b=sample(progress+lead+0.46)
        let radius=max(0.64,length(b.p-a.p))
        let curvature=angle(b.yaw-a.yaw)/radius
        let travelYaw=angle(run.yaw+atan2(run.slide,max(1.5,speed)))
        let crossYaw=atan2(-crossTrack,max(1.3,speed*0.55))
        let yawError=angle(here.yaw-travelYaw+crossYaw)
        let wantedRate=speed*curvature+3.35*yawError
        let available=car.model.steeringLimit(speed)*min(1,speed/7.5)*mix(0.84,1,1-run.wet*0.12)
        let steer=clamp(wantedRate/max(0.13,available),-1,1)

        let speedPreview=min(0.34,max(0,remaining-0.24))
        targetSpeed=min(sample(progress+speedPreview).speed,sqrt(7.2*max(0,remaining-0.11)))
        yieldingAtRoad=false
        if !clearedRoad,let exit=streetExit,remaining<31 {
            let outward:V2=exit == .east ? V2(1,0):V2(0,1)
            let lip=MultiStorey.roadLip(exit)
            let lead=car.model.length*0.5+0.94
            let toStop=dot(lip-run.pos,outward)-lead
            if crossTraffic(g.traffic,lip,outward,car.model),toStop>(-0.8) {
                yieldingAtRoad=true
                let safe=7.8*max(0,toStop-0.07)
                targetSpeed=min(targetSpeed,sqrt(safe))
            } else if toStop<0.28 {
                // Clear the carriageway once entering a safe gap.
                clearedRoad=true
            }
        }
        let wish=clamp((targetSpeed-speed)*2.4,-6.7,4.7)
        let pose=MultiStorey.Pose(p:run.pos,support:support)
        let altitude=MultiStorey.height(at:pose) ?? MultiStorey.datum
        let probe=MultiStorey.contactHeight(at:run.pos+tangent*0.65,from:pose) ?? altitude
        let grade=clamp((probe-altitude)/0.65,-0.19,0.19)
        let gradeLoad=9.81*grade/sqrt(1+grade*grade)*ease(0.4,4,speed)
        let effort=wish+0.50+gradeLoad
        if remaining<0.24 || targetSpeed<0.35 {return Control(steer:steer,brake:true)}
        if effort>=0 {
            return Control(gas:sat(effort/max(1,car.model.power*(1-run.wet*0.12))),steer:steer)
        }
        if speed>0.58 && wish<(-3.1) {
            // Opposite pedal is the service brake while moving forward. Near
            // zero it becomes reverse, so use the brake button for the stop.
            return Control(gas:-sat((-wish-2.4)/18.5),steer:steer)
        }
        return Control(steer:steer)
    }
}
