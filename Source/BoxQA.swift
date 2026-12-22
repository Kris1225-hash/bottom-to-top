import Foundation
import Metal
import simd

extension QA {
    func boxOffice()throws {
        s.start();g.automatic=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.ui.showHUD=true
        log("Hard Shoulder FM • Platers’ Hall • \(r.device.name) • \(s.ui.preset.name)")
        let which=opt.read("--take",opt.has("--profile-show") ? "arch":"")
        let list=BoxRide.Version.allCases.filter{which.isEmpty ? (!opt.has("--one") || $0 == .arch):$0.rawValue==which}
        guard !list.isEmpty else {throw GameError.message("No such Box office route • "+which)}
        for version in list {
            log("Take • "+version.rawValue)
            try ticketTrip(version)
            try saveLog("box-office.txt")
        }
    }
    private func ticketTrip(_ v:BoxRide.Version)throws {
        let trip=BoxRide(g,v),preset=s.ui.quality
        let dt:Float=1/60,buttons=v == .arch || v == .nightshift
        s.camera.recenter(g);s.ui.showHUD=true;g.routeEnabled=true
        s.ui.sony=buttons;s.ui.padActive=buttons;s.padRouter=PadRouter()
        var driven=false,shots=Set<String>(),buttonsPressed=0
        trip.onEvent={ [unowned self] line in self.log(line) }
        func tap(_ b:PadButton) {
            s.pollPad(PadSample(kind:"DualSense",held:[b]),1/60)
            s.pollPad(PadSample(kind:"DualSense"),1/60)
            buttonsPressed+=1
        }
        trip.consoleKey={ [unowned self] key in
            if !buttons {
                if v == .watchman,let i=Int(key) {
                    s.hover(V2(DeskZone.lanes+Float(i-1)*DeskZone.step+32,774),true)
                } else {s.press(key)}
                buttonsPressed+=1
            } else if let n=Int(key),let k=g.state.boxOffice?.panel.cursor {
                let steps=(n-1-k+4)%4
                if steps==3 {tap(.l1)}
                else {for _ in 0..<steps {tap(.r1)}}
                tap(.south)
            } else {tap(key=="left" ? .left:key=="right" ? .right:.south)}
        }
        let profile=opt.has("--profile-show")
        let photos = !profile && !opt.has("--fast") && (opt.has("--all-shots") || v == .arch || v == .buzzer || opt.has("--take"))
        func photo(_ key:String,_ when:Bool=true,_ pose:Viewpoint?=nil)throws {
            if !photos || !when || shots.contains(key) {return}
            if opt.has("--focus") && !key.hasPrefix(opt.read("--focus")) {return}
            shots.insert(key)
            let prior=s.view,shown=s.ui.showHUD,page=s.ui.page,guide=s.ui.photoGuide
            defer {s.view=prior;s.ui.showHUD=shown;s.ui.page=page;s.ui.photoGuide=guide}
            if let pose {s.view=pose;s.ui.showHUD=false;s.ui.page = .photo;s.ui.photoGuide=false}
            try snap(v.rawValue+"-"+key)
        }
        let starts:[Double]=[1,17,36,52,74,88,101,115,297,324,342,364]
        let frames=clamp(opt.int("--frames",960)/starts.count,10,225)
        var profileIndex=0,window=0,peak:UInt64=0,mem=0,world=0,rt=0
        var cpu=[Double](),gpu=[Double](),wall=[Double]()
        var csv="beat,cpu_ms,gpu_ms,wall_ms,phys_footprint_B,metal_B,triangles,rt_triangles\n"
        while !trip.finished && trip.issue==nil && trip.frames<40400 {
            let start=profile ? ProcessInfo.processInfo.systemUptime:0
            let input=trip.tick(g,dt)
            if !trip.finished && trip.issue==nil {g.step(dt,input)}
            if g.state.driving != driven {s.camera.recenter(g);driven=g.state.driving}
            s.ui.seconds+=dt
            s.view=s.camera.update(g,dt)
            if g.mode == .brief(Platers.job) {try photo("01-offer")}
            guard let b=g.state.boxOffice else {continue}
            switch b.stage {
            case .yard:
                try photo("02-loan",b.age>1.11)
                try photo("03-street",g.state.speed>9 && b.age>16)
                try photo("04-entrance",!driven && distance_squared(g.state.pos,TramWorks.axle)<sq(45))
            case .inside:
                try photo("05-leaf",b.entry>0.52)
                try photo("06-taxi",distance_squared(g.state.pos,TramWorks.axle)<sq(8.8))
            case .cab:
                try photo("07-signal",b.age>2.33)
                if b.age>2.41 {
                    let frame=Basis(TramWorks.xyz(0,0.105,0),b.angle)
                    let view=Viewpoint(eye:frame.at(V3(3.48,2.014,3.76)),target:frame.at(V3(0,1.11,0)),fov:0.782)
                    try photo("08-red",true,view)
                    try photo("09-ticket",true,Viewpoint(eye:frame.at(V3(0.92,2.227,2.082)),target:frame.at(V3(0,1.79,0.193)),fov:0.639))
                }
                try photo("10-plate",b.spinning && b.turn>1.333 || b.sliding && b.travel>0.62)
                try photo("11-exit",abs(g.state.speed)>3 && (b.turned || b.shoved))
            case .run:
                try photo("12-heat",g.state.law.level>0 && g.state.law.seen && b.age>7.33)
                try photo("13-horn",b.canRing && b.calls==1)
                try photo("14-loose",g.state.escapes>0 && g.state.speed>7.5)
                try photo("15-park",distance_squared(g.state.pos,Platers.parked)<sq(6.37))
            case .passenger:try photo("16-left",b.age>1.38)
            case .pages:
                try photo("17-open",b.seatTurn>0.392 && b.page==0)
                try photo("18-book-\(b.page)",b.age>1.47)
            case .hall:try photo("19-front",Platers.local(g.state.pos).x > -2.16)
            case .desk:try photo("20-floor",b.age>0.58)
            case .check:try photo("21-desk",b.age>1.39)
            case .song:
                let beat=b.panel.beat
                if profile,profileIndex<starts.count,beat>=starts[profileIndex] {
                    let tick=(ProcessInfo.processInfo.systemUptime-start)*1000
                    let pair=try autoreleasepool {try frame(sync:window==0)}
                    let span=(ProcessInfo.processInfo.systemUptime-start)*1000
                    window+=1
                    if window>24 {
                        cpu.append(tick+pair.0);gpu.append(pair.1);wall.append(span)
                        let fp=footprint(),size=r.device.currentAllocatedSize
                        peak=max(peak,fp);mem=max(mem,size)
                        world=max(world,r.stats.triangles);rt=max(rt,r.stats.rtTriangles)
                        csv+="\(beat),\(tick+pair.0),\(pair.1),\(span),\(fp),\(size),\(r.stats.triangles),\(r.stats.rtTriangles)\n"
                    }
                    if window==24+frames {window=0;profileIndex+=1}
                }
                try photo("22-count",beat > -2.963)
                try photo("23-mix",beat>13.5)
                try photo("24-bass",beat>22.2)
                try photo("25-left",beat>39.11,Platers.frame(V3(3.66,2.487,-2.24),V3(0.6,1.71,-4.439),0.991))
                try photo("26-horn",beat>52.62)
                try photo("27-band",beat>88.23,Platers.frame(V3(0,2.189,1.2),V3(0,2.156,-5.29),1.023))
                try photo("28-crowd",beat>96.21,Platers.frame(V3(-3.82,2.089,-3.17),V3(1.823,1.87,5.311),1.025))
                try photo("29-drum",beat>104.37,Platers.frame(V3(1.469,2.452,-5.127),V3(0,1.752,-6.86),0.881))
                try photo("30-hands",beat>108.4,Platers.frame(V3(0.14,1.728,4.4),V3(0,1.039,3.515),0.846))
                try photo("31-encore",beat>317.42)
                try photo("32-hand",beat>351.18)
            case .breaktime:
                try photo(b.panel.encore ? "34-call":"33-break",b.age>1.61)
            case .decision:try photo("35-answer",b.snapped != nil)
            case .answer:try photo("36-gordon",b.age>2.13)
            case .window:try photo("37-window",b.age>1.22)
            }
        }
        if let issue=trip.issue {throw GameError.message(issue)}
        guard s.ui.quality==preset,trip.finished,trip.saved==2,trip.contacts==0,buttonsPressed>=18,trip.hits==11,trip.pay>=1280,
              trip.peak>0,trip.patrol,trip.seen,g.state.escapes>0 else {
            throw GameError.message("Cab incomplete • \(v) • \(buttonsPressed) controls, \(trip.contacts) contacts, \(trip.hits) of 11")
        }
        if profile {
            guard cpu.count==frames*starts.count else {throw GameError.message("Incomplete concert samples")}
            let q=s.ui.preset
            log("\(q.name) • \(q.width)x\(q.height) • \(cpu.count) measured frames, 12 live windows after 24 warmups each")
            log("CPU update + encode  "+describe(cpu))
            log("GPU commands         "+describe(gpu))
            log("wall, serial + wait  "+describe(wall))
            log("Wall >16.667 ms: \(wall.filter{$0>1000/60}.count) • peak footprint \(peak) B • peak Metal \(mem) B • triangles \(world) / RT \(rt)")
            try csv.write(to:out.appendingPathComponent(v.rawValue+"-concert.csv"),atomically:true,encoding:.utf8)
        }
        try photo("38-receipt")
        let input=buttons ? "injected DualSense":v == .watchman ? "pointer":"keyboard"
        log("PASS • \(v.rawValue) • \(trip.frames) ticks • \(trip.peak) alerts • \(trip.saved) saves reloaded • \(trip.contacts) contacts • \(buttonsPressed) \(input) events at the desk and seat • \(trip.hits) cues • £\(trip.pay)")
    }
}
