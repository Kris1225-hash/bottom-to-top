import Foundation
import Metal
import simd

extension QA {
    func verify()throws {
        let part=opt.read("--verify","full")
        let step=max(1,opt.int("--render-every",1))
        let start=ProcessInfo.processInfo.systemUptime
        let w=g.world
        s.ui.quality=clamp(opt.int("--quality",0),0,s.ui.supportsRT ? 3:2)
        s.start();g.automatic=false
        if opt.has("--drivers-eye") {s.camera.cam=3}
        let field=part=="wheel" || part=="bells"
        let tester=field ? RoadTest.fieldSession(g,bellsFirst:part=="bells"):RoadTest(g,part:part)
        log("Hard Shoulder FM • packaged input verification • \(part)")
        // The report is shareable. Never embed a user's home directory in it.
        let binary=Bundle.main.executableURL?.lastPathComponent ?? "unknown"
        log("executable \(Bundle.main.bundleURL.lastPathComponent)/Contents/MacOS/\(binary)")
        log("Metal \(r.device.name) • \(s.ui.preset.name) • 60 Hz fixed input • render every \(step) simulation frames")
        log("initial \(g.state.pos) • driving \(g.state.driving) • \(g.state.done.count) jobs • profile \(g.saves.dir.lastPathComponent)")
        tester.onEvent={ [weak self] msg in self?.log(msg)}
        g.event={ [weak tester] msg in tester?.note(msg)}
        var driving=false,lastZ=g.state.pos.y
        var cpu=[Double](),gpu=[Double]()
        var largest:Float=0
        var previous=g.state.pos
        var peak:UInt64=0,peakMetal=0
        var usage="tick,northing,footprint_B,metal_B,mesh_count,builds,triangles,rt_triangles,cpu_ms,gpu_ms\n"
        var seen=Set<Int>()
        var hitches="tick,northing,cpu_ms,gpu_ms,frame,triangles,rt_triangles,chunk_count\n"
        let budget=1000.0/60.0
        var misses=0,hotMisses=0
        var path="tick,seconds,x,z,speed_mps,car_id,police_level,escapes,job,hp,rain,road_water\n"
        let list:[(Float,String)]=[(0,"lizard"),(52,"tape"),(380,"kynance"),(1424,"wanted"),(1590,"chase"),(2410,"moor"),(4620,"stones"),(8140,"mk"),(8585,"grid"),(13385,"sheffield"),(15272,"leeds"),(17730,"pennines"),(20250,"border"),(23400,"central"),(27530,"highlands"),(31335,"bridge"),(34640,"wick"),(35900,"approach"),(36254,"lighthouse")]
        var resuming=part=="resume"
        var rendered=0
        var recordings=Set<String>()
        var contactCount=0
        let trace=opt.has("--trace")
        let traceURL=out.appendingPathComponent("trace-"+part+".csv")
        let phases=opt.has("--phases") ? FrameProbe():nil
        r.phases=phases
        defer {r.phases=nil}
        while !tester.finished && tester.issue==nil && tester.frames<270000 {
            try autoreleasepool {
                phases?.mark(.start)
                let current=ProcessInfo.processInfo.systemUptime
                let input=tester.tick(g)
                if !tester.finished && tester.issue==nil {g.step(1/60,input)}
                let run=g.state
                if run.contacts>contactCount {
                    let road=w.nearest(run.pos,extended:true)
                    let place=road.id<0 ? "off road":w.roads[road.id].code
                    log("Contact at \(run.pos) • \(place) • \(run.mph) mph • \(tester.diagnostic)")
                }
                contactCount=run.contacts
                if !resuming {largest=max(largest,distance(run.pos,previous))}
                else {lastZ=run.pos.y}
                previous=run.pos
                if run.driving != driving || resuming {
                    s.camera.recenter(g);driving=run.driving
                }
                resuming=false
                s.view=s.camera.update(g,1/60);s.ui.seconds+=1/60
                let update=(ProcessInfo.processInfo.systemUptime-current)*1000
                phases?.mark(.simulation)
                var key=""
                for (j,m) in list.enumerated() where !seen.contains(j) && run.pos.y>=m.0 && (lastZ<=m.0 || (j==0 && rendered==0 && part != "resume")) {
                    seen.insert(j)
                    if trace {key=String(format:"%02d-",j)+m.1}
                }
                lastZ=run.pos.y
                if trace && field {
                    if let take=g.recorder,take.rolling && take.elapsed>1.4 && recordings.insert(take.site.id).inserted {
                        key=part+"-record-"+take.site.id
                    }
                    if g.cuttingIdent && recordings.insert("desk").inserted {key=part+"-desk"}
                }
                if tester.frames%60==1 {
                    path+=String(format:"%d,%.3f,%.3f,%.3f,%.3f,%d,%d,%d,%d,%.1f,%.4f,%.4f\n",tester.frames,tester.elapsed,run.pos.x,run.pos.y,run.speed,run.car?.id ?? -1,run.law.level,run.escapes,run.job?.id ?? -1,run.integrity,run.rain,run.wet)
                }
                if tester.frames%step==0 || rendered==0 || !key.isEmpty || tester.finished || tester.issue != nil {
                    let sample=try frame(key,sync:rendered==0)
                    phases?.collect(tester.frames,run.pos.y,r.stats,r.stream.inflight,sample.1)
                    cpu.append(update+sample.0);gpu.append(sample.1)
                    rendered+=1
                    let over=max(cpu.last!,sample.1)>budget
                    if over {misses+=1;if rendered>90 {hotMisses+=1}}
                    if over || rendered<4 {
                        hitches+="\(tester.frames),\(run.pos.y),\(cpu.last!),\(sample.1),\(rendered),\(r.stats.triangles),\(r.stats.rtTriangles),\(r.stream.active)\n"
                    }
                    if rendered%60==1 {
                        let fp=footprint(),size=r.device.currentAllocatedSize
                        peak=max(peak,fp);peakMetal=max(peakMetal,size)
                        usage+="\(tester.frames),\(run.pos.y),\(fp),\(size),\(r.stream.active),\(r.stream.generated),\(r.stats.triangles),\(r.stats.rtTriangles),\(cpu.last!),\(gpu.last!)\n"
                    }
                }
            }
        }
        r.phases=nil
        if g.state.reached && (part=="full" || part=="resume" || part=="live" || part=="keepers") {try snap("99-dunnet-head")}
        if field {try snap(part+"-on-air")}
        try usage.write(to:out.appendingPathComponent("memory-"+part+".csv"),atomically:true,encoding:.utf8)
        try hitches.write(to:out.appendingPathComponent("stalls-"+part+".csv"),atomically:true,encoding:.utf8)
        try path.write(to:traceURL,atomically:true,encoding:.utf8)
        let duration=ProcessInfo.processInfo.systemUptime-start
        log("simulated \(tester.frames) ticks / \(String(format:"%.1f",tester.elapsed)) s • \(rendered) rendered • wall \(String(format:"%.2f",duration)) s")
        log("max movement per tick \(largest) m incl. enter/exit • contacts \(g.state.contacts) • jobs \(g.state.done) • escapes \(g.state.escapes)")
        log("position \(g.state.pos) • miles \(String(format:"%.4f",g.state.miles)) • on foot \(Int(g.state.foot)) m • loaded \(tester.reloaded) • coast \(g.state.reached)")
        log("generated \(r.stream.generated) tiles with \(r.stream.pool.maxConcurrentOperationCount) workers • missing-centre frames \(r.stream.missingCentre) • mesh peak \(r.stream.peakBytes) bytes")
        log("CPU simulation + commands incl streaming "+describe(cpu))
        log("GPU command buffers "+describe(gpu))
        log("CPU or GPU over 16.67 ms • \(misses) of \(rendered) • \(hotMisses) after first 90 renders • excludes image writes and presentation")
        log("peak phys_footprint \(peak) bytes • peak Metal allocation \(peakMetal) bytes")
        if let phases {
            guard phases.serial.count==rendered else {throw GameError.message("Incomplete timing trace")}
            try phases.csv.write(to:out.appendingPathComponent("phases-"+part+".csv"),atomically:true,encoding:.utf8)
            log("Timing includes replay, command allocation, commit and wait. No PNG writes or presentation.")
            log("Main thread CPU incl. submit + wait  "+describe(phases.thread))
            log("Wall through simulation + encode    "+describe(phases.encoding))
            log("Wall for command buffer commit      "+describe(phases.commits))
            log("Wall for command buffer completion  "+describe(phases.waits))
            log("Serial elapsed incl. submit + wait  "+describe(phases.serial))
            log("Serial over 16.67 ms • \(phases.serial.filter{$0>budget}.count) total • \(phases.serial.dropFirst(90).filter{$0>budget}.count) after 90")
        }
        if let ending=g.state.story?.ending {log("Dunnet broadcast • "+ending.title)}
        let expected=part=="full" || part=="resume" || part=="live"
        let passenger=part != "lift" || (tester.reloaded && g.state.lifts?.home==[0] && g.state.ride==nil)
        let keepers=part != "keepers" || tester.keepersArrived(g)
        if part=="keepers" {
            log("Saves \(tester.saves) • reloads \(tester.resumes) • signed on foot \(g.state.reached && g.atBookOnFoot) • home \(g.state.lifts?.home ?? []) • clean rides \(g.state.lifts?.credits ?? 0)")
        }
        let broadcast=part != "live" || (g.state.story?.ending == .collect && g.state.story?.consent==true)
        let valid=(!expected || (g.state.reached && tester.reloaded && g.state.done.contains(0) && g.state.done.contains(1) && g.state.done.contains(7) && g.state.escapes>0 && distance(g.state.pos,w.nodes["head"]!)<16))
        let saved=part != "save" || (tester.saveMark != nil && g.state.done.contains(0) && g.state.done.contains(1) && g.state.escapes>0)
        let complete=step != 1 || (rendered==tester.frames && r.stream.missingCentre==0)
        let mixed = !field || (g.state.done.contains(10) && tester.reloaded && g.state.cut?.field==true &&
            g.state.station==4 && g.state.cash==3090 && g.catalog.studio(g.state.pos)?.atDesk(g.state.pos)==true)
        let ok=tester.finished && tester.issue==nil && valid && saved && complete && largest<6 && mixed && passenger && keepers && broadcast
        log(ok ? "PASS":"FAIL")
        try saveLog("drive-"+part+".txt")
        if !ok {throw GameError.message("drive verification failed")}
    }
    func bench()throws {
        log("Hard Shoulder FM  /  offscreen Metal • \(r.device.name) • actual GPU timestamps / fixed 60Hz input")
        if opt.has("--grid-bench") {
            try gridBench(clamp(opt.int("--frames",120),60,240))
            return
        }
        let total=clamp(opt.int("--frames",1200),60,180000)
        if opt.has("--tour") {try tourBench(min(total,1500));return}
        var usage="quality,frame,footprint_B,metal_B,rt_triangles,meshes\n"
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
                        let fp=footprint(),size=r.device.currentAllocatedSize
                        peak=max(peak,fp);peakM=max(peakM,size)
                        if i%100==0 {usage+="\(level),\(i-119),\(fp),\(size),\(r.stats.rtTriangles),\(r.stream.active)\n"}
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
        try usage.write(to:out.appendingPathComponent("footprint.csv"),atomically:true,encoding:.utf8)
        try saveLog("bench.txt")
    }
}

extension QA {
    // Stress fixtures start on a road, then use normal driving and traffic.
    // No discontinuities are timed. The continuous run is profiled separately.
    func tourBench(_ frames:Int)throws {
        let woods=opt.has("--pinewood")
        let spots:[(String,String,Float,Float,Float,Float)]=woods ? [
            ("Birks of Dunkeld","dunkeld",-267,18.45,0.27,26),
            ("Loch Road","loch",22,9.12,0,25),
            ("Abernethy","forest",-80,12.72,0.45,29),
            ("Slochd","slochd",-155,16.25,0,31),
            ("Black Isle","black",55,14.2,0,26),
            ("Cromarty rain","cromarty",-40,21.6,0.96,24)
        ]:[
            ("Cornwall coast","lizard",15,16.5,0,21),
            ("Wet Truro","truron",12,14,1,18),
            ("MK at night","h8n",16,22.7,0,21),
            ("Sheffield","sheffieldn",0,17.2,0.4,23),
            ("Pennine rain","bowes",0,13.2,1,29),
            ("A9 pass","drum",0,9.5,0,31),
            ("Kessock Bridge","inverness",23,10.4,0,22),
            ("Dunnet cliffs","cairn",-185,17,0,18)
        ]
        let site=opt.read("--site")
        let mode=opt.read("--probe-rt","both")
        guard site.isEmpty || spots.contains(where:{$0.1==site}) else {throw GameError.message("Unknown driving fixture "+site)}
        guard ["both","none","sun","mirror"].contains(mode) else {throw GameError.message("Use --probe-rt both, none, sun or mirror")}
        if opt.has("--probe-rt") {
            guard opt.int("--quality",-1)==3 && r.ray != nil else {throw GameError.message("--probe-rt needs --quality 3 and a ray-capable device")}
            log("Diagnostic • rays enabled = \(mode). Acceleration structures and raster work retained.")
        }
        let omitSun=mode=="none" || mode=="mirror",omitMirror=mode=="none" || mode=="sun"
        if opt.has("--drivers-eye") {log("Right-hand drive • forward view, instruments and raster rear camera")}
        log("Moving road fixtures • \(frames) frames per location • first 90 warm-up ticks excluded at each start")
        let w=g.world
        var csv="preset,place,tick,cpu_ms,gpu_ms,wall_ms,footprint_B,metal_B,triangles,rt_triangles\n"
        for i in Quality.all.indices where (i != 3 || r.ray != nil) && (!opt.has("--quality") || i==opt.int("--quality",1)) {
            let q=Quality.all[i]
            s.ui.quality=i
            var cpu=[Double](),gpu=[Double](),wall=[Double]()
            var maxResident:UInt64=0,maxGraphics=0
            log("\n\(q.name) • \(q.width)×\(q.height)")
            for (name,node,start,clock,rain,speed) in spots where site.isEmpty || node==site {
                s.start()
                g.automatic=false
                let frame0=w.place(node,start).s
                let loc=w.sample(w.main,frame0)
                let pilot=RoadTest(g,part:"intro")
                var t=Trail(name,speed)
                t.follow(w,frame0,min(w.main.meters,frame0+1240));t.plan()
                pilot.actions=[.drive(t)]
                let f=t.path[0]
                g.state.pos=f;g.state.parked[0].p=f;g.state.parked[0].yaw=yawOf(loc.f)
                g.resetScene();g.toggleVehicle();g.state.speed=speed*0.69
                g.state.wet=rain;g.state.hours=clock
                if opt.has("--drivers-eye") {s.camera.cam=3}
                s.camera.recenter(g)
                var triangles=0,rays=0
                for tick in 0..<(frames+90) {
                    try autoreleasepool {
                        let begin=ProcessInfo.processInfo.systemUptime
                        let move=pilot.tick(g)
                        g.step(1/60,move)
                        s.view=s.camera.update(g,1/60);s.ui.seconds+=1/60
                        let setup=(ProcessInfo.processInfo.systemUptime-begin)*1000
                        let pair=try frame(sync:tick==0,disableRT:omitSun,skipBounce:omitMirror)
                        guard tick>=90 else {return}
                        let duration=(ProcessInfo.processInfo.systemUptime-begin)*1000
                        let cost=setup+pair.0
                        cpu.append(cost);gpu.append(pair.1);wall.append(duration)
                        let fp=footprint(),bytes=r.device.currentAllocatedSize
                        maxResident=max(maxResident,fp);maxGraphics=max(maxGraphics,bytes)
                        triangles=max(triangles,r.stats.triangles);rays=max(rays,r.stats.rtTriangles)
                        let label=mode=="both" ? q.name:q.name+" "+mode+" rays"
                        csv+="\(label),\(name),\(tick-89),\(cost),\(pair.1),\(duration),\(fp),\(bytes),\(r.stats.triangles),\(r.stats.rtTriangles)\n"
                    }
                }
                if let issue=pilot.issue {throw GameError.message(issue)}
                let last=Array(gpu.suffix(frames)).sorted()
                let avg=last.reduce(0,+)/Double(frames)
                log("  "+name+String(format:" • GPU mean %.3f ms, p99 %.3f ms • peak %d visible / %d RT tris",avg,last[Int(Double(frames-1)*0.99)],triangles,rays))
            }
            log("\(cpu.count) samples • CPU incl update + encode  "+describe(cpu))
            log("GPU command buffers                "+describe(gpu))
            log("Serial wall incl GPU wait          "+describe(wall))
            log("Frames over 16.667 ms \(wall.filter{$0>1000/60}.count) • peak footprint \(maxResident) B • peak Metal \(maxGraphics) B")
        }
        try csv.write(to:out.appendingPathComponent("tour.csv"),atomically:true,encoding:.utf8)
        try saveLog("tour.txt")
    }
}
