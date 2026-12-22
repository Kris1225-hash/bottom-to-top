import Foundation
import simd

private enum GridBenchRays:String {
    case both,none,sun,mirror
    var omitSun:Bool {self == .none || self == .mirror}
    var omitReflection:Bool {self == .none || self == .sun}
}

extension QA {
    func gridBench(_ frames:Int)throws {
        let level=opt.int("--quality",3)
        guard Quality.all.indices.contains(level),level != 3 || r.ray != nil else {
            throw GameError.message("Grid benchmark needs a valid quality preset and Metal RT at quality 3")
        }
        guard let rays=GridBenchRays(rawValue:opt.read("--probe-rt","both")) else {
            throw GameError.message("Use --probe-rt both, none, sun or mirror")
        }
        let omitLocal=opt.has("--grid-unshadowed-lamps")
        guard level==3 || (!opt.has("--probe-rt") && !omitLocal) else {
            throw GameError.message("Grid ray probes need --quality 3")
        }
        let site=opt.read("--site")
        let cohort=GridBenchSite.allCases.filter{site.isEmpty || $0.rawValue==site}
        guard !cohort.isEmpty else {throw GameError.message("Unknown grid benchmark fixture "+site)}
        s.ui.quality=level
        let warm=48,budget=1000.0/60
        var rows="site,frame,tick,east,north,storey,hour,rain,road_water,speed_mps,traffic,people,cpu_ms,gpu_ms,serial_ms,visible_triangles,rt_triangles,blas,batches,tiles,uploads,pending,footprint_B,metal_B\n"
        log("Milton Keynes • \(s.ui.preset.name) • \(opt.read("--width",String(s.ui.preset.width))) × \(opt.read("--height",String(s.ui.preset.height))) • \(r.device.name)")
        log("Fixed 60 Hz • \(warm) warm-up + \(frames) measured frames per fixture • sun/reflection \(rays.rawValue) • local lamp shadows \(omitLocal ? "off":"on")")
        log("CPU = simulation + camera + encoding. Serial includes command submission and GPU wait. Stills are untimed.")
        for place in cohort {
            s.start()
            s.ui.seconds=0
            var route=try place.make(g)
            s.camera.cam=opt.has("--drivers-eye") ? 3:0
            s.camera.recenter(g)
            let phaseProbe=opt.has("--phases") ? FrameProbe(everyFrame:true):nil
            r.phases=phaseProbe
            defer {r.phases=nil}
            var cpu=[Double](),gpu=[Double](),serial=[Double]()
            var visible=0,rt=0,blas=0,metal=0,maxTraffic=0,maxPeople=0
            var resident:UInt64=0
            var distance:Float=0
            let origin=g.state.pos,from=g.state.storey?.label ?? "street"
            let contacts=g.state.contacts
            var measuredMissing=0,builds=0
            for tick in 0..<(frames+warm) {
                try autoreleasepool {
                    let previous=g.state.pos
                    let start=ProcessInfo.processInfo.systemUptime
                    phaseProbe?.mark(.start)
                    try route.step(g)
                    s.view=s.camera.update(g,1/60)
                    if place == .mooring {
                        let eye=g.state.pos+V2(-3.27,-0.68)
                        let target=g.state.pos+V2(11.8,1.32)
                        s.view=Viewpoint(eye:v3(eye,g.catalog.contactY(eye)+2.65),
                                         target:v3(target,g.catalog.contactY(g.state.pos)+1.35),fov:0.91)
                    }
                    s.ui.seconds+=1/60
                    let step=(ProcessInfo.processInfo.systemUptime-start)*1000
                    phaseProbe?.mark(.simulation)
                    let misses=r.stream.missingCentre,tileBuilds=r.stream.generated
                    let timings=try frame(sync:tick==0,disableRT:rays.omitSun,skipBounce:rays.omitReflection,
                                          omitLampShadows:omitLocal ? 3:0,omitStreet:omitLocal)
                    guard tick>=warm else {return}
                    let elapsed=(ProcessInfo.processInfo.systemUptime-start)*1000
                    let stats=r.stats,state=g.state
                    guard timings.1>0 && timings.1.isFinite,stats.triangles>0,
                          level != 3 || (stats.rtBLAS>0 && stats.rtTriangles>0) else {
                        throw GameError.message(place.title+" • empty GPU or RT timing sample")
                    }
                    let encode=step+timings.0,footprintNow=footprint(),metalNow=r.device.currentAllocatedSize
                    phaseProbe?.collect(tick+1,state.pos.y,stats,r.stream.inflight,timings.1)
                    cpu.append(encode);gpu.append(timings.1);serial.append(elapsed)
                    distance+=length(state.pos-previous)
                    visible=max(visible,stats.triangles);rt=max(rt,stats.rtTriangles);blas=max(blas,stats.rtBLAS)
                    maxPeople=max(maxPeople,g.people.count);maxTraffic=max(maxTraffic,g.traffic.count)
                    resident=max(resident,footprintNow);metal=max(metal,metalNow)
                    measuredMissing+=r.stream.missingCentre-misses;builds+=r.stream.generated-tileBuilds
                    let timingsText=String(format:"%.4f,%.4f,%.4f",encode,timings.1,elapsed)
                    rows+="\(place.rawValue),\(tick-warm+1),\(tick+1),\(state.pos.x),\(state.pos.y),\(state.storey?.label ?? "street"),\(state.hours),\(state.rain),\(state.wet),\(state.speed),\(g.traffic.count),\(g.people.count),\(timingsText),\(stats.triangles),\(stats.rtTriangles),\(stats.rtBLAS),\(stats.batches),\(r.stream.active),\(stats.uploaded),\(r.stream.inflight),\(footprintNow),\(metalNow)\n"
                }
            }
            guard cpu.count==frames,distance>2 && measuredMissing==0,g.state.contacts==contacts else {
                throw GameError.message(place.title+" • travelled \(distance) m, missing-centre \(measuredMissing), contacts \(g.state.contacts-contacts)")
            }
            if place == .boulevard || place == .h6 {
                guard maxTraffic>0 else {throw GameError.message(place.title+" • no traffic")}
            }
            r.phases=nil
            if let phaseProbe {
                try phaseProbe.csv.write(to:out.appendingPathComponent("grid-\(place.rawValue)-phases.csv"),
                                         atomically:true,encoding:.utf8)
            }
            log("\n\(place.title) [\(place.rawValue)] • \(from) → \(g.state.storey?.label ?? "street") • \(origin) → \(g.state.pos)")
            log(String(format:"Traffic %d, walkers %d • %.1f m sampled • %d tile builds • peak %d visible / %d RT tris / %d BLAS",
                       maxTraffic,maxPeople,distance,builds,visible,rt,blas))
            log("CPU    "+describe(cpu))
            log("GPU    "+describe(gpu))
            log("Serial "+describe(serial))
            log("Over 16.667 ms • GPU \(gpu.filter{$0>budget}.count)/\(frames), serial \(serial.filter{$0>budget}.count)/\(frames) • peak physical \(resident) B, Metal \(metal) B")
            if opt.has("--grid-stills") {
                _=try frame("grid-"+place.rawValue,sync:true,disableRT:rays.omitSun,skipBounce:rays.omitReflection,
                            omitLampShadows:omitLocal ? 3:0,omitStreet:omitLocal)
            }
        }
        try rows.write(to:out.appendingPathComponent("grid-bench.csv"),atomically:true,encoding:.utf8)
        log("PASS • \(cohort.count) fixtures • \(cohort.count*frames) measured frames • peak terrain buffers \(r.stream.peakBytes) B")
        try saveLog("grid-bench.txt")
    }
}
