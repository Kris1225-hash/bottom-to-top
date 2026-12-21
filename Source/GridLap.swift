import Foundation
import simd

// Sample poses at 10 Hz. They play back against the simulation clock, with
// interpolation between samples. The ghost never enters the collision world.
struct GridLap:Codable {
    static let rate:Double=10
    let east:Bool
    let model:Vehicle
    var elapsed:Double = -3
    var marks=[Double]()
    var track=[V4]() // X, Z, yaw, signed steering
    var waiting:Bool {elapsed<0}
    var complete:Bool {marks.count==GridCourse.count+1}
    var valid:Bool {
        guard elapsed.isFinite,elapsed >= -3,elapsed <= 451,
              marks.count<=GridCourse.count+1,!track.isEmpty,track.count<=4520,
              track.count==Int(max(0,elapsed)*Self.rate)+1 else {return false}
        var last=0.0
        for split in marks {
            if !split.isFinite || split<=last || split>elapsed {return false}
            last=split
        }
        return track.allSatisfy { q in
            (4950...5910).contains(q.x) && (7970...9260).contains(q.y) &&
            abs(q.z)<500 && abs(q.w)<=1.1
        }
    }
    func pose(_ seconds:Double)->V4? {
        guard !track.isEmpty,seconds.isFinite,seconds>=0,seconds<=elapsed else {return nil}
        let position=seconds*Self.rate
        let i=min(Int(position),track.count-1)
        let from=track[i],to=track[min(track.count-1,i+1)]
        let u=Float(position-Double(i))
        var value=from+(to-from)*u
        value.z=from.z+angle(to.z-from.z)*u
        return value
    }
    var medal:String {
        if elapsed<=Self.gold(east) {return "Gold"}
        if elapsed<=Self.silver(east) {return "Silver"}
        return "Bronze"
    }
    // West runs through an extra 195 m of bends. Equalise the two targets
    // with the gap measured across all eight unmodified cars.
    static func gold(_ east:Bool)->Double {east ? 205:220}
    static func silver(_ east:Bool)->Double {east ? 260:275}
    static func clock(_ t:Double)->String {
        let value=Int(max(0,t)*100)
        return String(format:"%d:%02d.%02d",value/6000,(value/100)%60,value%100)
    }
    static func difference(_ t:Double)->String {String(format:"%+.2f",t)}
    static func reference(_ east:Bool)->GridLap? {
        let name=east ? "KitEast":"KitWest"
        guard let url=Bundle.main.url(forResource:name,withExtension:"json"),
              let bytes=try? Data(contentsOf:url),
              let lap=try? JSONDecoder().decode(Self.self,from:bytes),
              lap.east==east,lap.complete,lap.valid else {return nil}
        return lap
    }
    static let seedTimes=[reference(false),reference(true)]
}
struct GridResult {
    let lap:GridLap
    let best:Bool
    let oldTime:Double?
    let ghostTime:Double?
    var margin:Double? {ghostTime.map{lap.elapsed-$0}}
}
extension Run {
    func gridBest(_ east:Bool)->GridLap? {east ? eastTime:westTime}
    func rival(_ east:Bool)->GridLap? {gridBest(east) ?? GridLap.seedTimes[east ? 1:0]}
    var validGridArchive:Bool {
        if let a=westTime,!a.valid || !a.complete || a.east {return false}
        if let b=eastTime,!b.valid || !b.complete || !b.east {return false}
        guard let j=job,j.id==GridCourse.job else {return trial==nil}
        guard let lap=trial,lap.valid,!lap.complete,j.stage==lap.marks.count,
              j.bits==(lap.east ? 1:0),car?.id==j.carID,car?.model==lap.model,
              j.time>0,j.time<=j.contract.seconds,
              abs(j.time-(j.contract.seconds-Float(max(lap.elapsed,0))))<0.01,
              (4960...5900).contains(pos.x),(7980...9250).contains(pos.y) else {return false}
        return true
    }
}
extension Game {
    func guideLap(_ lap:GridLap,_ dt:Float) {
        let course=catalog.course(lap.east)
        let stage=lap.marks.count
        let key=course.gates[stage].id
        let track=course.progress(state.pos,stage)
        let at=Float(track.index)*3
        let gate=course.gates[stage]
        if track.miss>14 || (at>=course.distances[stage]-4 && dot(state.pos-gate.p,dir(gate.yaw))>0) {
            let approach=course.trace[max(0,Int(course.distances[stage]/3)-6)]
            nav.update(world,state.pos,approach,"missed/"+key,dt)
            return
        }
        nav.choice=key
        nav.lastStart=state.pos
        nav.distance=max(0,course.distances[stage]-at)
        nav.points.removeAll(keepingCapacity:true)
        nav.points.append(contentsOf:course.trace[track.index...].prefix(186))
        nav.next=0;nav.tip=""
        if let call=course.calls.first(where:{$0.depart+5>at}) {
            nav.next=max(0,call.enter-at)
            nav.tip=call.label
            nav.code=call.road+"  "+call.compass.uppercased()
            nav.turn=Float(call.exit-2)
            if call.shared {nav.code+="    /    H6 AGAIN"}
        }
    }
    func stageGrid() {
        guard let car=state.car else {return}
        let line=catalog.course(startEast).start
        traffic.removeAll(keepingCapacity:true)
        people.removeAll{$0.kerb != nil}
        state.pos=line.p;state.yaw=line.yaw
        state.speed=0;state.slide=0;state.steer=0;state.velocity = .zero
        state.car?.p=line.p;state.car?.yaw=line.yaw
        state.job?.bits=startEast ? 1:0
        state.trial=GridLap(east:startEast,model:car.model,track:[V4(line.p.x,line.p.y,line.yaw,0)])
        gridResult=nil
        nav=NavPath()
        noticeClock=0
        emit("Grid fifteen • "+catalog.course(startEast).title)
    }
    func updateGrid(_ dt:Float,_ before:V2) {
        guard let job=state.job,job.id==GridCourse.job,let car=state.car,car.id==job.carID,
              state.trial != nil else {fail("You left the timing car");return}
        // Take the in-progress array out of Run while changing it. A save
        // queued on another thread retains the previous immutable samples.
        var lap=state.trial!
        state.trial=nil
        if lap.waiting {
            let old=ceil(-lap.elapsed)
            lap.elapsed=min(0,lap.elapsed+Double(dt))
            if ceil(-lap.elapsed) != old {sound?(lap.waiting ? .beep:.scan)}
            state.trial=lap
            return
        }
        if !(4960...5900).contains(state.pos.x) || !(7980...9250).contains(state.pos.y) {
            state.trial=lap;fail("You left the closed grid");return
        }
        let course=catalog.course(lap.east)
        let last=lap.elapsed
        lap.elapsed+=Double(dt)
        if lap.elapsed>=Double(job.contract.seconds) {
            state.trial=lap;fail("Time up • try a cleaner line");return
        }
        state.job?.time=job.contract.seconds-Float(lap.elapsed)
        let index=lap.marks.count
        let passed=course.crosses(index,before,state.pos,state.direction)
        if passed {
            let goal=course.gates[index],axis=dir(goal.yaw)
            let remaining=Double(sat(dot(state.pos-goal.p,axis)/max(0.00001,dot(state.pos-before,axis))))
            let at=last+Double(dt)*(1-remaining)
            if index==GridCourse.count {
                lap.elapsed=at
            }
            lap.marks.append(at)
            state.job?.stage=lap.marks.count
            sound?(.scan)
            emit("Grid split \(index+1) • \(goal.title) • \(GridLap.clock(at))")
        }
        if lap.track.count<=Int(lap.elapsed*GridLap.rate) {
            let target=Double(lap.track.count)/GridLap.rate
            let portion=sat(Float((target-last)/Double(dt)))
            let p=lerp(before,state.pos,portion)
            lap.track.append(V4(p.x,p.y,state.yaw,state.steer))
        }
        if lap.complete {
            let old=state.gridBest(lap.east)
            let best=lap.elapsed < (old?.elapsed ?? .infinity)
            gridResult=GridResult(lap:lap,best:best,oldTime:old?.elapsed,ghostTime:state.rival(lap.east)?.elapsed)
            if best {
                if lap.east {state.eastTime=lap} else {state.westTime=lap}
            }
            var win=job
            win.bonus=lap.elapsed<=GridLap.gold(lap.east) ? 950:lap.elapsed<=GridLap.silver(lap.east) ? 450:0
            if best {win.bonus+=150}
            let p=state.pos,yaw=state.yaw
            state.car?.p=p;state.car?.yaw=yaw
            complete(win)
            return
        }
        state.trial=lap
    }
}
