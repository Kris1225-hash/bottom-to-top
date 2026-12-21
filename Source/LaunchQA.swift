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
                if k==1 && age==0 {
                    s.openMap();s.press("right")
                    guard s.ui.atlasItems(g).first?.id==Fairway.pier(.penryn) else {throw GameError.message("pilot boat missing from Services")}
                    try snap("00-pilot-waypoint");s.press("return")
                }
                if (k==4 || k==19) && age==0 {
                    s.openMap()
                    if k==19 {s.press("down")}
                    try snap(k==4 ? "04-chart":"19-chart")
                    s.press("return")
                    let expected=k==4 ? Fairway.archID:Fairway.pier(.penryn)
                    if g.goal?.id != expected {throw GameError.message("pilot chart failed to set course")}
                }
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

extension QA {
    func soundings()throws {
        let west=opt.has("--west"),every=opt.has("--every")
        s.ui.quality=opt.int("--quality",3)
        s.start()
        let pilot=SeaTest(g,.hugh)
        pilot.soundings(west)
        let pier=try require(g.world.jetty(.hugh),"missing Hugh Town landing")
        s.ui.sony=opt.has("--sony");s.ui.padActive=s.ui.sony
        g.overrideHour=opt.has("--night") ? 22.17:opt.has("--day") ? 15.51:nil
        g.state.hours=g.overrideHour ?? 16.25
        s.camera.recenter(g)
        let dt:Float=1/60
        let film=opt.has("--movie") ? try ReelWriter(self,"Soundings"):nil
        var seen=Set<String>()
        var cut="",count=0
        var cpu=[Double](),gpu=[Double]()
        let record:Set<Int>=[1,2,3,4,5,6,7,9,11,12,13,14,15,16,17,18,19,21,23,24,26,27,28,29,32,34,37,40,41,42,43]
        pilot.said={ [weak self] line in self?.log(line)}
        log("Soundings • \(r.device.name) • \(s.ui.preset.name) • \(west ? "West":"Inner") • Hugh Town on foot • 60 Hz controls")
        while pilot.issue==nil && !pilot.finished && pilot.frames<25000 {
            try autoreleasepool {
                let label=pilot.label,k=Int(label.prefix(2)) ?? 0
                let before=g.state
                let elapsed=pilot.age
                try pilot.tick()
                let state=g.state
                s.ui.seconds+=dt
                if state.aboard != before.aboard || state.atScope != before.atScope || k==3 || k==15 || k==28 || (k==30 && elapsed==2) {
                    s.camera.recenter(g)
                }
                s.camera.cam=state.aboard ? ([9,34].contains(k) ? 2:[11,21,33].contains(k) ? 1:0):0
                s.view=s.camera.update(g,dt)
                if elapsed==0 && (k==7 || k==19 || k==32) {
                    s.openMap();try snap(String(format:"%02d-chart",k));s.show(.play)
                }
                if k==1 && elapsed==81 {try snap("01-joss")}
                var shot=label
                var rolling=record.contains(k) && elapsed<156
                s.ui.showHUD=true
                let dist=state.sounds.map{distance($0.target,state.pos)} ?? 999
                let gate=(state.sounds?.reading==true && state.sounds?.inGate==true)
                if k==12 {rolling=dist<45}
                if k==23 || k==40 {rolling=distance(state.pos,k==23 ? SoundWatch.jetty:pier.point)<18}
                if k==25 {
                    let z=state.pos.y-SoundWatch.jetty.y
                    if z>74 {
                        if z>113 {shot="25-indoors"}
                        else {shot="25-garden"}
                    }
                    rolling=z<19 || z>76
                }
                if k==30 {
                    let z=state.pos.y-SoundWatch.jetty.y
                    rolling=z<19 || (z>92 && z<113)
                }
                if k==19 {
                    let craft=state.vesselPose
                    s.view=Viewpoint(eye:craft.at(V3(-4.8,1.97,6.9)),target:craft.at(V3(0,0.89,0.33)),fov:0.714)
                    s.ui.showHUD=false
                }
                if k==21 {
                    let craft=state.vesselPose
                    s.view=Viewpoint(eye:craft.at(V3(-1.34,2.51,-2.8)),target:craft.at(V3(0,1.33,0.16)),fov:0.975)
                    s.ui.showHUD=false
                }
                if k==27 || k==29,let r=state.sounds,r.tuned {shot+="-match"}
                let threshold=k==25 || k==30 ? 29:(k==27 || k==29 ? 15:52)
                let capture=(elapsed>threshold || pilot.label != label || gate) && (rolling || !record.contains(k) || k==30)
                if capture && seen.insert(shot).inserted {try snap(shot)}
                if let film,rolling {
                    if cut != shot {log("Cut \(film.count)   "+shot)}
                    try film.push(self,cut != shot)
                    cut=shot;count+=1
                    if k==2 || k==43 || k==28 {
                        for _ in 0..<(k==28 ? 27:137) {try autoreleasepool {try film.push(self)}}
                    }
                } else if every || pilot.frames%12==0 {
                    let pair=try frame(sync:count==0);cpu.append(pair.0);gpu.append(pair.1);count+=1
                }
            }
        }
        if let film {try film.close()}
        if let issue=pilot.issue {
            log("FAIL • \(issue)");try snap("error");try saveLog("soundings.txt")
            throw GameError.message(issue)
        }
        let amount=west ? 2705:2080
        guard pilot.finished,pilot.changes==2,g.state.contacts==0,g.state.cash==350+amount,
              g.mode == .summary(Sounding.job,amount),!g.state.motoring,g.state.done==[Sounding.job],
              g.state.vesselAt(.hugh),!g.state.vesselAt(.tresco) else {
            throw GameError.message("Soundings ended without a complete log")
        }
        log(String(format:"PASS • %d steps • %d rendered steps • %d edited frames • £%d • 2 save/reloads • %.3f nautical miles • peak %.2f kt • min room %.3f m",pilot.frames,count,film?.count ?? 0,amount,g.state.seaMiles ?? 0,pilot.high,pilot.closest))
        if !cpu.isEmpty {
            let h=Int(Double(cpu.count-1)*0.99)
            log(String(format:"%d synchronous frames outside cuts • mean CPU %.3f GPU %.3f ms • p99 CPU %.3f GPU %.3f ms",cpu.count,cpu.reduce(0,+)/Double(cpu.count),gpu.reduce(0,+)/Double(gpu.count),cpu.sorted()[h],gpu.sorted()[h]))
        }
        try saveLog("soundings.txt")
    }
}
