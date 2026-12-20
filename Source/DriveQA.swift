import Foundation
import Metal
import simd

extension QA {
    func verify()throws {
        let part=opt.read("--verify","full")
        let step=max(1,opt.int("--render-every",1))
        let start=ProcessInfo.processInfo.systemUptime
        let w=g.world
        s.ui.quality=opt.int("--quality",0)
        s.start();g.automatic=false
        let tester=RoadTest(g,part:part)
        log("Bottom to Top • packaged input verification • \(part)")
        log("executable \(Bundle.main.executableURL?.path ?? "unknown")")
        log("Metal \(r.device.name) • \(s.ui.preset.name) • 60 Hz fixed input • render every \(step) simulation frames")
        log("initial \(g.state.pos) • driving \(g.state.driving) • \(g.state.done.count) jobs • profile \(g.saves.dir.lastPathComponent)")
        tester.onEvent={ [weak self] msg in self?.log(msg)}
        g.event={ [weak tester] msg in tester?.note(msg)}
        var driving=false,lastZ=g.state.pos.y
        var cpu=[Double](),gpu=[Double]()
        var largest:Float=0
        var previous=g.state.pos
        var peak:UInt64=0,peakMetal=0
        var seen=Set<Int>()
        var path="tick,seconds,x,z,speed_mps,car_id,police_level,escapes,job,hp\n"
        let list:[(Float,String)]=[(0,"lizard"),(52,"tape"),(380,"kynance"),(1424,"wanted"),(1590,"chase"),(2410,"moor"),(4620,"stones"),(8140,"mk"),(8585,"grid"),(13385,"sheffield"),(15272,"leeds"),(17730,"pennines"),(20250,"border"),(23400,"central"),(27530,"highlands"),(31335,"bridge"),(34640,"wick"),(35900,"approach"),(36254,"lighthouse")]
        var resuming=part=="resume"
        var rendered=0
        let trace=opt.has("--trace")
        let traceURL=out.appendingPathComponent("trace-"+part+".csv")
        while !tester.finished && tester.issue==nil && tester.frames<270000 {
            try autoreleasepool {
                let current=ProcessInfo.processInfo.systemUptime
                let input=tester.tick(g)
                if !tester.finished && tester.issue==nil {g.step(1/60,input)}
                let run=g.state
                if !resuming {largest=max(largest,distance(run.pos,previous))}
                else {lastZ=run.pos.y}
                previous=run.pos
                if run.driving != driving || resuming {
                    s.camera.recenter(g);driving=run.driving
                }
                resuming=false
                s.view=s.camera.update(g,1/60);s.ui.seconds+=1/60
                let update=(ProcessInfo.processInfo.systemUptime-current)*1000
                var key=""
                for (j,m) in list.enumerated() where !seen.contains(j) && run.pos.y>=m.0 && lastZ<=m.0 {
                    seen.insert(j)
                    if trace {key=String(format:"%02d-",j)+m.1}
                }
                lastZ=run.pos.y
                if tester.frames%60==1 {
                    path+=String(format:"%d,%.3f,%.3f,%.3f,%.3f,%d,%d,%d,%d,%.1f\n",tester.frames,tester.elapsed,run.pos.x,run.pos.y,run.speed,run.car?.id ?? -1,run.law.level,run.escapes,run.job?.id ?? -1,run.integrity)
                }
                if tester.frames%step==0 || rendered==0 || !key.isEmpty || tester.finished || tester.issue != nil {
                    let sample=try frame(key,sync:rendered==0)
                    cpu.append(update+sample.0);gpu.append(sample.1)
                    rendered+=1
                    if rendered%60==1 {peak=max(peak,footprint());peakMetal=max(peakMetal,r.device.currentAllocatedSize)}
                }
            }
        }
        if part=="full" || part=="resume" {try snap("99-dunnet-head")}
        try path.write(to:traceURL,atomically:true,encoding:.utf8)
        let duration=ProcessInfo.processInfo.systemUptime-start
        log("simulated \(tester.frames) ticks / \(String(format:"%.1f",tester.elapsed)) s • \(rendered) rendered • wall \(String(format:"%.2f",duration)) s")
        log("max movement per tick \(largest) m incl. enter/exit • contacts \(g.state.contacts) • jobs \(g.state.done) • escapes \(g.state.escapes)")
        log("position \(g.state.pos) • miles \(String(format:"%.4f",g.state.miles)) • on foot \(Int(g.state.foot)) m • loaded \(tester.reloaded) • coast \(g.state.reached)")
        log("generated \(r.stream.generated) tiles with \(r.stream.pool.maxConcurrentOperationCount) workers • missing-centre frames \(r.stream.missingCentre) • mesh peak \(r.stream.peakBytes) bytes")
        log("CPU simulation + commands incl streaming "+describe(cpu))
        log("GPU command buffers "+describe(gpu))
        log("peak phys_footprint \(peak) bytes • peak Metal allocation \(peakMetal) bytes")
        let expected=part=="full" || part=="resume"
        let valid=(!expected || (g.state.reached && tester.reloaded && g.state.done.contains(0) && g.state.done.contains(1) && g.state.done.contains(7) && g.state.escapes>0 && distance(g.state.pos,w.nodes["head"]!)<16))
        let ok=tester.finished && tester.issue==nil && valid && largest<6
        log(ok ? "PASS":"FAIL")
        try saveLog("drive-"+part+".txt")
        if !ok {throw GameError.message("drive verification failed")}
    }
    func bench()throws {
        log("Bottom to Top  /  offscreen Metal • \(r.device.name) • actual GPU timestamps / fixed 60Hz input")
        let total=opt.int("--frames",1200)
        for level in Quality.all.indices where (level != 3 || r.ray != nil) && (!opt.has("--quality") || opt.int("--quality",1)==level) {
            let q=Quality.all[level]
            s.ui.quality=level
            s.start();g.automatic=false
            let driver=RoadTest(g)
            var cpu=[Double](),gpu=[Double](),blocked=[Double]()
            var peak:UInt64=0,peakM=0,triangles=0,casts=0
            var wasDriving=false
            for i in 0..<(total+120) {
                try autoreleasepool {
                    let start=ProcessInfo.processInfo.systemUptime
                    let input=driver.tick(g);g.step(1/60,input)
                    if g.state.driving != wasDriving {s.camera.recenter(g);wasDriving=g.state.driving}
                    s.view=s.camera.update(g,1/60);s.ui.seconds+=1/60
                    let elapsed=(ProcessInfo.processInfo.systemUptime-start)*1000
                    let pair=try frame(sync:i==0)
                    if i>=120 {
                        cpu.append(pair.0+elapsed);gpu.append(pair.1)
                        blocked.append((ProcessInfo.processInfo.systemUptime-start)*1000)
                        peak=max(peak,footprint());peakM=max(peakM,r.device.currentAllocatedSize)
                        triangles=max(triangles,r.stats.triangles);casts=max(casts,r.stats.rtTriangles)
                    }
                }
            }
            log("\n\(q.name)   \(q.width)x\(q.height) • \(total) samples / 120 warmup • \(triangles) peak world triangles / \(casts) peak RT triangles")
            log("CPU update + encode  "+describe(cpu))
            log("GPU commands         "+describe(gpu))
            log("wall, serial + wait  "+describe(blocked))
            log("frame wall >16.667 ms: \(blocked.filter{$0>1000/60}.count) • peak phys_footprint \(peak) B • peak Metal \(peakM) B")
            if let error=driver.issue {throw GameError.message(error)}
        }
        try saveLog("bench.txt")
    }
    func clip()throws {try verify()}
}
