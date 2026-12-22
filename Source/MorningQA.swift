import Foundation
import simd

extension QA {
    func morningJourney()throws {
        let which=opt.read("--take","stood")
        let list=MorningTake.Choice.allCases.filter{which=="all" || which==$0.rawValue}
        guard !list.isEmpty else {throw GameError.message("Unknown Wick take")}
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        for choice in list {
            s.start(morning:true);g.automatic=false
            let dt:Float=1/60
            var run=MorningTake(choice)
            run.reload=opt.has("--reload") || which=="all"
            let script:[(Float,String)]=[(0.5,"wick"),(3.6,"sleep"),(5.94,"glove"),(8.97,"title"),(9.86,"boot"),(10.26,"out"),(10.83,"feet"),(11.32,"wobble"),(12.31,"over"),(14.88,"seat"),(19.22,"rain"),(25.76,"please")]
            let after:[(Float,String)]=[(-0.63,"ready"),(0.24,"flash"),(1.68,"again"),(4.7,"down"),(7.71,"yard"),(9.7,"trailer"),(11.27,"boat"),(14.04,"can"),(16.85,"contact"),(18.68,"prints"),(21.35,"pack"),(24.68,"back"),(26.58,"quiet"),(27.62,"take"),(29.36,"hat"),(30.23,"wipe"),(32.84,"comb"),(34.26,"pat"),(36.05,"photo"),(44.32,"sign"),(49.56,"run"),(52.65,"service"),(60.19,"fare"),(63.97,"signoff"),(64.8,"pips"),(68.7,"bus"),(70.08,"away"),(72.09,"paid"),(74.19,"puff"),(77,"bye")]
            var seen=Set<String>()
            let profile=opt.has("--profile-wick")
            var cpu=[Double](),gpu=[Double](),wall=[Double]()
            var csv="phase,tick,clock,since_flash,departure,cpu_ms,gpu_ms,wall_ms,footprint_B,metal_B,triangles,rt_triangles\n"
            var peak:UInt64=0,mem=0
            let film=opt.has("--clip") ? try ReelWriter(self,"Wick in February"):nil
            while !run.finished && run.issue==nil {
                let t=profile ? ProcessInfo.processInfo.systemUptime:0
                let input=run.input(g)
                g.step(dt,input);s.ui.seconds+=dt;s.view=s.camera.update(g,dt)
                guard let p=g.state.morning else {break}
                if profile {
                    let update=(ProcessInfo.processInfo.systemUptime-t)*1000
                    let pair=try autoreleasepool {try frame(sync:run.tick==1)}
                    let span=(ProcessInfo.processInfo.systemUptime-t)*1000
                    let fp=footprint(),size=r.device.currentAllocatedSize
                    peak=max(peak,fp);mem=max(mem,size)
                    let act=p.title ? "title":!p.handedOver ? "exit":p.f<2 ? "rain":p.f<6.41 ? "ladder":
                            p.f<26 ? "camera":p.f<39 ? "comb":!p.boarding ? "walk":p.bus.travel<2 ? "bus":"away"
                    if run.tick>20 {
                        cpu.append(update+pair.0);gpu.append(pair.1);wall.append(span)
                    }
                    csv+="\(act),\(run.tick),\(p.clock),\(p.f),\(p.boardingAt),\(update+pair.0),\(pair.1),\(span),\(fp),\(size),\(r.stats.triangles),\(r.stats.rtTriangles)\n"
                } else if let film {
                    if p.f<74 {try autoreleasepool {try film.push(self,run.tick==1)}}
                } else if !opt.has("--fast") && (which != "all" || choice == .stood) {
                    let events=p.clock<26 ? script:after
                    let local=p.clock<26 ? p.clock:p.f
                    for (mark,name) in events where abs(local-mark)<dt && seen.insert(name).inserted {
                        if opt.has("--blocking") {
                            try blocking(p,name)
                        } else {try autoreleasepool {try snap(choice.rawValue+"-"+name)}}
                    }
                }
            }
            try film?.close()
            if profile && !cpu.isEmpty {
                log("\(s.composer.frame.width)x\(s.composer.frame.height)  •  \(cpu.count) draws after 20 warm-up frames")
                log("CPU update + encode  "+describe(cpu))
                log("GPU commands         "+describe(gpu))
                log("wall, serial + wait  "+describe(wall))
                log("Wall >16.667 ms • \(wall.filter{$0>1000/60}.count) • peak footprint \(peak) B • peak Metal \(mem) B")
                try csv.write(to:out.appendingPathComponent(choice.rawValue+"-wick.csv"),atomically:true,encoding:.utf8)
            }
            guard run.finished,run.issue==nil,let record=g.state.february else {
                throw GameError.message("Wick • "+choice.rawValue+" • "+(run.issue ?? "lost scene"))
            }
            log("PASS • "+choice.rawValue+" • "+record.shot.rawValue+" • \(run.tick) ticks, \(run.saves) resumes, \(g.state.contacts) contacts")
            try saveLog("february.txt")
        }
    }
}

extension QA {
    /// Keep camera tests on the live player path. The rig doesn't know a
    /// snapshot is being taken and every lens sees exactly the same frame.
    private func blocking(_ p:Morning,_ name:String)throws {
        let keep=s.view
        defer {s.view=keep}
        func take(_ index:Int,_ from:V3,_ to:V3,_ fov:Float)throws {
            s.view=Viewpoint(eye:from,target:to,fov:fov)
            try autoreleasepool {try snap("lens-"+name+"-"+String(index))}
        }
        if name=="prints" || name=="contact" {
            let pose=PipStage.tripod(g,p,PipStage.table(g.catalog))
            guard let paper=pose.papers.last else {return}
            let face=name=="prints" ? paper.back:paper.face
            let aim=name=="prints" ? face.p:(face.p+(pose.papers.first?.face.p ?? face.p))*0.5
            for (i,x) in [V3(-0.078,0.159,0.261),V3(0,0.012,0.288),V3(0.021,-0.049,0.271),
                           V3(-0.151,-0.034,0.214),V3(0.254,0.069,0.325),V3(0.052,0.024,0.462)].enumerated() {
                try take(i,face.at(x),aim,name=="prints" ? 0.55:0.71)
            }
        }
        guard let quiet=PipStage.grooming(g.visible,p,g.catalog) else {return}
        let shell=PipStage.midge(g.catalog)
        if name=="photo",let card=quiet.caughtPrint {
            let printFrame=shell.applied(to:card)
            for (i,x) in [V3(-0.08,0.299,0.196),V3(0,0,0.287),V3(0.061,0.097,0.225),
                           V3(-0.176,0.025,0.296),V3(-0.091,0.121,0.40),V3(-0.09,-0.082,0.271)].enumerated() {
                try take(i,printFrame.at(x),printFrame.p,0.606)
            }
        }
        if ["wipe","comb","hat","quiet"].contains(name) {
            let tight=["wipe","comb"].contains(name)
            let aim=tight ? quiet.contact ?? quiet.right.contact:V3(-1.624,1.185,-0.489)
            let spots=tight ?
            [V3(-0.936,1.68,-1.123),V3(-0.72,1.696,-0.52),V3(-1.2,1.651,0.65),
             V3(-2.02,1.89,0.52),V3(-1.793,1.76,-2.091),V3(-1.025,1.913,0.124)]:
            [V3(-3.75,1.57,-0.496),V3(0.235,1.94,-1.78),V3(-1.85,1.887,2.29),
             V3(-3.21,1.73,1.817),V3(-1.845,2.178,-2.857),V3(-1.524,1.47,-2.76)]
            for (i,q) in spots.enumerated() {
                try take(i,shell.at(q),shell.at(aim),tight ? 0.649:0.904)
            }
        }
    }
}
