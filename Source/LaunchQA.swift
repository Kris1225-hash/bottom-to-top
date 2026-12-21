import Foundation
import simd

extension QA {
    // One walk onto the side pier, one run through the sea arch in both
    // directions, one return to shore. The only fixture is on dry land.
    func pilotage()throws {
        let day=opt.has("--day"),night=opt.has("--night")
        let every=opt.has("--every")
        let dt:Float=1/60
        s.ui.quality=opt.int("--quality",3)
        s.start();g.automatic=false;g.weather = .staged
        s.ui.sony=opt.has("--sony");s.ui.padActive=s.ui.sony
        let dock=try require(g.world.jetty(.penryn),"penryn jetty missing")
        let pilot=SeaTest(g,.penryn)
        pilot.cornwall()
        g.overrideHour=night ? 22.1:day ? 15.35:nil
        g.state.hours=g.overrideHour ?? 16.52;g.showIntro=0;g.refresh()
        s.camera.recenter(g)
        pilot.said={ [weak self] in self?.log($0)}
        let film=opt.has("--movie") ? try ReelWriter(self,"Through the window"):nil
        let dtFirst=Double(ProcessInfo.processInfo.systemUptime)
        var gpu=[Double](),cpu=[Double](),rendered=0
        var cut="",seen=Set<String>()
        log("Penryn / Lizard / Penryn • \(r.device.name) • \(s.ui.preset.name) • 60 Hz controls • no warps")
        let clips:Set<Int>=[1,3,4,5,7,10,11,12,13,16,17,18,20,21,24,30,34,36]
        while !pilot.finished && pilot.issue==nil && pilot.frames<28000 {
            try autoreleasepool {
                let id=pilot.label,k=Int(id.prefix(2)) ?? 0
                let age=pilot.age,previous=g.state.aboard
                try pilot.tick()
                s.ui.seconds+=dt
                if previous != g.state.aboard {s.camera.recenter(g)}
                s.camera.cam=([5,11,17,18,30].contains(k) ? 2:[4,10,24,31].contains(k) ? 1:0)
                if !g.state.aboard {s.camera.cam=0}
                s.view=s.camera.update(g,dt)
                let craft=g.state.vesselPose
                func orbit(_ p:V3,_ target:V3,_ fov:Float) {
                    s.view=Viewpoint(eye:craft.at(p),target:craft.at(target),fov:fov)
                }
                if k==3 {orbit(V3(6.4,3.08,6.5),V3(0,1,0),0.72)}
                if k==7 {orbit(V3(1.83,2.31,-2.55),V3(0,1.286,0),0.92)}
                if k==12 {orbit(V3(8.74,1.93,2.18),V3(0,0.97,0.28),0.663)}
                if k==16 || k==20 {
                    let arch=SeaRock.all.first{$0.kind == .seaarch}!
                    let axis=dir(arch.bearing)
                    let pos=k==16 ? arch.centre+axis*12+right(axis)*3.7:arch.centre-axis*20-right(axis)*4
                    s.view=Viewpoint(eye:v3(pos,k==16 ? 2.18:4.04),target:v3(lerp(arch.centre,g.state.pos,0.37),2.65),fov:k==16 ? 0.989:0.89)
                }
                if k==21 {orbit(V3(-3.92,2.79,6.84),V3(0,0.96,0),0.84)}
                s.ui.showHUD = ![3,7,10,12,16,17,18,20,21,24].contains(k)
                let stamp=(age >= (k==16 ? 196:k==20 ? 167:89) || pilot.label != id) && !seen.contains(id)
                if stamp {try snap(id);seen.insert(id)}
                let record=clips.contains(k) && age < (k==16 || k==20 ? 320:168)
                if let film,record {
                    let first=cut != id
                    if first {log("Cut \(film.count)   "+id)}
                    try film.push(self,first)
                    cut=id;rendered+=1
                } else if every || pilot.frames%12==1 {
                    let pair=try frame(sync:rendered==0)
                    cpu.append(pair.0);gpu.append(pair.1);rendered+=1
                }
            }
        }
        if let film {try film.close()}
        let elapsed=ProcessInfo.processInfo.systemUptime-dtFirst
        if let fail=pilot.issue {
            log("FAIL • "+fail);try snap("error");try saveLog("launch.txt")
            throw GameError.message(fail)
        }
        guard pilot.finished,pilot.changes==1,g.state.contacts==0,!g.state.motoring,
              g.state.seaMiles ?? 0 > 1.5, distance(g.state.pos,dock.point)<22,
              pilot.closest >= -0.002 else {throw GameError.message("incomplete pilot run")}
        func readings(_ a:[Double])->String {
            guard !a.isEmpty else {return "no timings"}
            let data=a.sorted()
            return String(format:"%.3f mean, %.3f p99",a.reduce(0,+)/Double(a.count),data[Int(Double(a.count-1)*0.99)])
        }
        log("PASS • \(pilot.frames) input ticks, \(rendered) drawn ticks, \(film?.count ?? 0) film frames. Manual reload, arch twice, no impacts, walked off at Penryn.")
        log(String(format:"Travel %.3f NM • top %.2f kt • max step %.3f m • min hull clearance %.3f m • wall %.2f s",g.state.seaMiles ?? 0,pilot.high,pilot.maxStep,pilot.closest,elapsed))
        log("Synchronous frames outside capture cuts (\(cpu.count)) • CPU ms \(readings(cpu)) • GPU ms \(readings(gpu))")
        try saveLog("launch.txt")
    }
}
