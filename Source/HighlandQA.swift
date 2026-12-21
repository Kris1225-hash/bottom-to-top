import Foundation
import simd

// The driver stops on the A9 and walks across to the verge. The live
// controller test handles the camera, then hands back the same game.
final class HighlandDrive {
    unowned let qa:QA
    let movie:ReelWriter?
    let other:Bool,every:Bool
    var ticks=0,drawn=0
    var cut=true,frames=[Double](),work=[Double]()
    var peak:UInt64=0,metal=0
    var overruns=0
    var trace="tick,x,z,driving,update_ms,encode_ms,gpu_ms,uploads,scheduled,triangles,rt_triangles,metal_B\n"
    var shots=Set<String>()
    init(_ qa:QA,_ film:ReelWriter?) {
        self.qa=qa;movie=film;other=qa.opt.has("--old-a9");every=qa.opt.has("--every")
    }
    func first()throws {
        let g=qa.g,w=g.world,s=qa.s
        let spot=g.catalog.site("listen"),at=w.progress(spot.p),car=w.sample(w.main,at)
        g.fresh();g.showIntro=0;g.state.hours=13.48
        g.state.parked.removeAll{$0.id==0 || distance_squared($0.p,car.p)<16}
        g.state.parked.append(Parked(id:0,p:car.p,yaw:yawOf(car.f),model:.rally,color:Vehicle.rally.paint))
        g.state.pos=spot.p;g.state.yaw=yawOf(car.p-spot.p)
        g.refresh()
        s.camera.recenter(g);s.view=s.camera.update(g,1/60)
        qa.log("Pitlochry to Newtonmore • \(qa.r.device.name) • \(s.ui.preset.name) • \(other ? "Old A9 and Loch Road":"A9 through Drumochter")")
        g.event={ [weak qa] msg in qa?.log(msg) }
        var road=Trail("Pitlochry to Blair",21.7)
        road.follow(w,at,w.place("blair",287).s);road.plan()
        try follow([.action,.hold(2.1),.action,.walk(V2(repeating:.infinity),2.6),.car,
                    .drive(road),.car,.walk(V2(1440.12,26684.38),0.31),.hold(0.36)],first:true)
        try check(g.state.job?.id==6 && g.state.job?.stage==1 && !g.state.driving && g.nearbyHerd==0,"stop at Blair")
    }
    func finish()throws {
        let g=qa.g,w=g.world,c=g.catalog
        let start=w.place("blair",287).s,summit=w.progress(c.site("ridgeLine").p)
        var ascent=Trail(other ? "Old A9":"Drumochter",21.7)
        if other {
            ascent.follow(w,start,w.place("glen").s)
            ascent.roads(w,["glen","old0","old1","old2","old3","pass"])
            ascent.follow(w,w.place("pass").s,summit)
        } else {ascent.follow(w,start,summit)}
        ascent.plan()
        var lake=Trail(other ? "Loch Road":"A9 to Newtonmore",28)
        lake.follow(w,summit,w.place("dal").s)
        if other {lake.roads(w,["dal","water0","water1","water2","water3","newton"])}
        else {lake.follow(w,w.place("dal").s,w.place("newton").s)}
        lake.follow(w,w.place("newton").s,w.place("newton",95).s);lake.plan()
        let back=DriveAction.walk(V2(repeating:.infinity),2.65)
        try follow([back,.car,.drive(ascent),.car,.walk(c.site("ridgeLine").p,1.6),.action,
                    .hold(2.6),.action,back,.car,.drive(lake)],first:false)
        let run=g.state
        try check(run.done.contains(6) && run.sightings==3 && run.cash==350+285+2350,"forestry payout")
        try check(run.driving && run.pos.y>28925 && run.integrity==100 && run.contacts==0,"arrival")
        try check(qa.r.stream.missingCentre==0,"missing centre tile")
        qa.log("PASS • Newtonmore • £\(run.cash) • \(run.contacts) contacts • \(run.sightings?.nonzeroBitCount ?? 0) records")
        qa.log("Road sections • \(ticks) simulation ticks • \(drawn) draws • CPU encode + update ms \(describe(work)) • GPU ms \(describe(frames))")
        qa.log("Sampled footprint \(peak/1048576) MiB • Metal \(metal/1048576) MiB • \(qa.r.stream.missingCentre) missing centre tiles")
        if let cpu=work.first,let gpu=frames.first {
            qa.log(String(format:"First timed draw • CPU %.3f ms • GPU %.3f ms",cpu,gpu))
            qa.log("Later draws over 16.67 ms on either stage • \(overruns) of \(drawn-1)")
        }
        if qa.opt.has("--trace") {
            try trace.write(to:qa.out.appendingPathComponent("drive.csv"),atomically:true,encoding:.utf8)
        }
        g.event=nil
    }
    private func check(_ pass:Bool,_ reason:String)throws {
        let g=qa.g
        if !pass {throw GameError.message("Highland drive • \(reason) • \(g.state.pos) • \(g.mode) • £\(g.state.cash)")}
    }
    private func follow(_ actions:[DriveAction],first:Bool)throws {
        let g=qa.g,s=qa.s,test=RoadTest(g,part:"intro")
        test.actions=actions
        test.onEvent={ [weak qa] msg in qa?.log(msg) }
        var prior=g.state.driving
        if !first {s.camera.recenter(g)}
        while !test.finished && test.issue==nil && test.frames<20000 {
            let before=ProcessInfo.processInfo.systemUptime
            let input=test.tick(g)
            if test.issue != nil {break}
            g.step(1/60,input);ticks+=1
            let driving=g.state.driving,p=g.state.pos
            if prior != driving {s.camera.recenter(g);prior=driving}
            if !driving && length(g.state.velocity)>0.55 {
                s.camera.yaw=angle(s.camera.yaw+angle(g.state.yaw-s.camera.yaw)*0.105)
            }
            let crossing=p.y>28165 && p.y<28540
            if driving && crossing {
                let yaw=yawOf(HillLoch.center-p)
                let mask=ease(28165,28295,p.y)*(1-ease(28405,28540,p.y))
                let target=angle(yaw-g.state.yaw)*mask
                s.camera.orbit+=angle(target-s.camera.orbit)*0.08;s.camera.recent=0.17
            }
            s.view=s.camera.update(g,1/60);s.ui.seconds+=1/60
            try check(g.visible.pos==p && g.visible.driving==driving && distance_squared(xz(s.view.eye),p)<sq(20),
                      "camera separated from the current simulation")
            let update=(ProcessInfo.processInfo.systemUptime-before)*1000
            let summit=p.y>27611 && p.y<27685
            if case .summary(6,let pay)=g.mode {
                try check(pay==2350,"delivery payment \(pay)")
                if shots.insert("12-delivery").inserted {try qa.snap("12-delivery")}
            }
            let cutIn=first ? (test.elapsed<5.3 || (p.y>26379 && p.y<26488) || p.y>26623):
                ((p.y>26985 && p.y<27083) || summit || (p.y>28202 && p.y<28364))
            try autoreleasepool {
                if let movie,cutIn {
                    try movie.push(qa,cut)
                } else if every || ticks%10==0 || ticks==1 {
                    let result=try qa.frame(sync:ticks==1)
                    try check(qa.r.stats.batches>8,"landscape missing")
                    frames.append(result.1);work.append(update+result.0)
                    drawn+=1
                    let stats=qa.r.stats
                    if drawn>1 && max(update+result.0,result.1)>1000/60 {
                        overruns+=1
                        if overruns<=10 {
                            qa.log("Over budget • \(ticks) • update \(update), encode \(result.0), GPU \(result.1) ms • \(stats.uploaded) tiles")
                        }
                    }
                    if qa.opt.has("--trace") {
                        trace+="\(ticks),\(p.x),\(p.y),\(driving),\(update),\(result.0),\(result.1),\(stats.uploaded),\(qa.r.stream.inflight),\(stats.triangles),\(stats.rtTriangles),\(qa.r.device.currentAllocatedSize)\n"
                    }
                    if drawn%30==1 {
                        peak=max(peak,footprint())
                        metal=max(metal,qa.r.device.currentAllocatedSize)
                    }
                }
                cut = !cutIn
                if let label=p.y>=28299 && p.y<28365 ? "13-loch":p.y>27010 && p.y<27055 ? "10-pass":
                    p.y>26469 && p.y<26525 ? "09-gate":nil,shots.insert(label).inserted {try qa.snap(label)}
            }
        }
        s.lastPose=nil;s.time=0;s.lastDriving=g.state.driving
        try check(test.finished && test.issue==nil,test.issue ?? test.diagnostic)
    }
}
