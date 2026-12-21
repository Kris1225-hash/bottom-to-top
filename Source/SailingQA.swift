import Foundation
import Metal
import simd

extension QA {
    func sail()throws {
        let step=max(1,opt.int("--render-every",12))
        let network=g.world
        guard Set(network.districts.map{$0.id})==Set(["antrim","orkney","scilly"]) else {throw GameError.message("Missing baked ferry route")}
        s.ui.quality=opt.int("--quality",1)
        s.start();g.automatic=false
        log("Hard Shoulder FM   /   \(r.device.name) • \(s.ui.preset.name) • 60 Hz fixed input • render every \(step) simulation ticks")
        log("CLI test uses a fresh mainland port fixture before each boarding. No warps besides the ferry service.")
        for d in network.districts {
            if opt.has("--scilly") && d.id != "scilly" {continue}
            for alt in [false,true] {
                if opt.has("--first") && alt {continue}
                let test=RoadTest.fromDock(g,d,alt)
                test.onEvent={ [weak self] in self?.log($0)}
                g.event={ [weak test] in test?.note($0)}
                let label=d.id+(alt ? "-b":"-a")
                log("\n"+label)
                var currentMode=g.mode,driving=g.state.driving,seen=Set<String>()
                var rendered=0
                var last=g.state.pos,largest:Float=0
                while !test.finished && test.issue==nil && test.frames<56000 {
                    try autoreleasepool {
                        let input=test.tick(g)
                        if !test.finished && test.issue==nil {g.step(1/60,input)}
                        if g.state.driving != driving || g.mode != currentMode {
                            s.camera.recenter(g)
                            driving=g.state.driving
                        }
                        if currentMode != .sailing {largest=max(largest,distance(last,g.state.pos))}
                        currentMode=g.mode;last=g.state.pos
                        s.view=s.camera.update(g,1/60);s.ui.seconds+=1/60
                        var key=""
                        if let v=g.passage {
                            if !v.returning {
                                if v.elapsed>0.9 && v.elapsed<1.33 {key="00-boarding"}
                                else if v.elapsed>3 && v.elapsed<3.6 {key="00-ramp"}
                                else if v.docking && v.berthPhase<1.3 {key="02-unloading"}
                                else if v.progress>0.70 {key="02-arrival"} else if v.progress>0.21 && v.progress<0.4 {key="01-ferry"}
                            }
                        } else if network.district(g.state.pos)?.id==d.id {
                            let z=g.state.pos.y-d.origin.y
                            if d.id=="scilly",g.state.job?.flowers != nil {
                                if g.state.driving {key=g.securingFlowers ? "06-straps":"06-flowers"}
                                else {key=z>0 ? "05-farm":"06-airport"}
                            } else if distance(g.state.pos,d.dock)<18 {key="03-dock"}
                            else if z>500 && z<855 {key="04-coast"}
                            else if z>1520 && z<1620 {key="05-crossing"}
                            else if z>2640 && z<2930 {key="06-town"}
                            else if case .summary=g.mode {key="07-done"}
                        }
                        if !key.isEmpty && !seen.insert(key).inserted {key=""}
                        if test.frames%step==0 || rendered==0 || !key.isEmpty || test.finished || test.issue != nil {
                            _=try frame(key.isEmpty ? "":label+"-"+key,sync:rendered==0 || !key.isEmpty)
                            rendered+=1
                        }
                    }
                }
                let success=test.crossingPassed(g,d) && largest<6
                log("\(success ? "PASS":"FAIL")  \(label) • \(test.frames) input ticks, \(rendered) rendered, largest non-ferry step \(largest) m, manual reload \(test.reloaded), paid £\(g.state.cash-350), ports \(g.state.ferries), car #\(g.state.car?.id ?? -1)")
                try saveLog("crossings.txt")
                if !success {throw GameError.message(test.issue ?? "crossing failed")}
            }
            // A separate walk-on ticket. Test the full outward passage,
            // then the skip action on the way home, through a disk reload.
            g.event=nil
            g.fresh();g.automatic=false;g.state.pos=g.catalog.site(d.port).p;g.showIntro=0
            g.action()
            guard g.mode == .sailing && !g.state.driving else {throw GameError.message("walk-on refused")}
            var ticks=0
            while g.mode == .sailing && ticks<1800 {
                try autoreleasepool {
                    g.step(1/60,Control());s.view=s.camera.update(g,1/60)
                    let key=ticks==254 ? d.id+"-walk-on":""
                    if !key.isEmpty || ticks%step==0 {_=try frame(key,sync:ticks==0 || !key.isEmpty)}
                    ticks+=1
                }
            }
            guard g.mode == .street,g.world.district(g.state.pos)?.id==d.id,g.state.car==nil else {
                throw GameError.message("passenger missed the island")
            }
            g.store();g.fresh();g.load()
            guard g.world.district(g.state.pos)?.id==d.id && g.state.car==nil else {throw GameError.message("foot ticket save")}
            s.camera.recenter(g);s.view=s.camera.update(g,1/60)
            try snap(d.id+"-passenger")
            g.action()
            guard g.mode == .sailing else {throw GameError.message("no foot passage back")}
            g.action()
            guard g.mode == .street,g.world.district(g.state.pos)==nil,g.state.car==nil,g.state.ferries.contains(d.port),
                  distance(g.state.pos,g.catalog.site(d.port).p)<15 else {throw GameError.message("foot crossing did not return")}
            log("PASS  \(d.id) walk-on • \(ticks) crossing ticks, island manual save, reload, return skip")
            try saveLog("crossings.txt")
        }
    }
}
