import Foundation
import Metal
import simd

extension QA {
    /// The lot is played from the day-ticket phone to a validated receipt.
    /// Steering and pedals enter at the simulation input. Every action,
    /// including retries and changing seats, goes through the retail session.
    func lotTicket()throws {
        let which=opt.read("--take",opt.has("--clip") ? "cheap":"home")
        if opt.has("--clip") && (which=="all" || opt.has("--profile-fish")) {
            throw GameError.message("Film a single Lot 47 take without --profile-fish")
        }
        let list=LotTake.Version.allCases.filter{which=="all" || which==$0.rawValue}
        guard !list.isEmpty else {throw GameError.message("No such Lot 47 route • "+which)}
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        log("Hard Shoulder FM • Lot 47 • \(r.device.name) • \(s.ui.preset.name)")
        for version in list {
            try sellFish(version)
            try saveLog("lot-47.txt")
        }
    }
    private func sellFish(_ v:LotTake.Version)throws {
        let profile=opt.has("--profile-fish")
        let photos = !profile && !opt.has("--clip") && !opt.has("--fast") && (opt.read("--take") != "all" || opt.has("--all-shots") || v == .home)
        let buttons=opt.has("--buttons") || (v == .home || v == .twice) && !opt.has("--keys")
        let dt:Float=1/60,quality=s.ui.quality
        s.start(day:SaleRoom.job);g.automatic=false
        let trip=LotTake(g,v)
        let film=opt.has("--clip") ? try LotReel(self):nil
        g.routeEnabled=true;s.ui.showHUD=true
        s.camera.recenter(g)
        s.ui.padActive=buttons;s.ui.sony=buttons;s.padRouter=PadRouter()
        var driven=false,shots=Set<String>(),pressed=0,retryFrames=0
        trip.onEvent={ [unowned self] line in self.log(line) }
        trip.key={ [unowned self] action in
            if buttons {
                let b:PadButton=action=="f" ? .north:.south
                s.pollPad(PadSample(kind:"DualSense",held:[b]),1/60)
                s.pollPad(PadSample(kind:"DualSense"),1/60)
            } else {s.press(action)}
            pressed+=1
        }
        func photo(_ key:String,_ when:Bool=true)throws {
            if !photos || !when || shots.contains(key) {return}
            if opt.has("--focus") && !key.hasPrefix(opt.read("--focus")) {return}
            shots.insert(key)
            try autoreleasepool {try snap(v.rawValue+"-"+key)}
        }
        var pass=[LotStage:Int]()
        let portions:[LotStage]=[.holding,.bidding,.lift,.strapping,.van,.count,.truth,.quiet,.run]
        let length=clamp(opt.int("--frames",540)/portions.count,12,120)
        var cpu=[Double](),gpu=[Double](),wall=[Double]()
        var csv="stage,frame,cpu_ms,gpu_ms,wall_ms,footprint_B,metal_B,triangles,rt_triangles\n"
        var peak:UInt64=0,mem=0
        log("Take • "+v.rawValue)
        while !trip.finished && trip.issue==nil && trip.frames<65500 {
            let t=profile ? ProcessInfo.processInfo.systemUptime:0
            if buttons {
                // Hold the controls neutral between discrete actions. The
                // first connected report never spends the button held on
                // connection, and a failure card ignores the first 420 ms.
                s.pollPad(PadSample(kind:"DualSense"),1/60)
                if case .failed=g.mode {
                    retryFrames+=1
                    if retryFrames<29 {s.ui.seconds+=dt;continue}
                } else {retryFrames=0}
            }
            let input=trip.tick(g,dt)
            if trip.issue==nil && !trip.finished {g.step(dt,input)}
            if driven != g.state.driving {s.camera.recenter(g);driven=g.state.driving}
            s.ui.seconds+=dt;s.view=s.camera.update(g,dt)
            try film?.record(self,trip.frames)
            if g.mode == .brief(SaleRoom.job) {try photo("01-offer")}
            if case .failed=g.mode {try photo("09-failed")}
            guard let b=g.state.sale else {continue}
            if profile,portions.contains(b.stage),b.age>0.30 {
                let count=pass[b.stage,default:0]
                if count>=length+20 {continue}
                let update=(ProcessInfo.processInfo.systemUptime-t)*1000
                let pair=try autoreleasepool {try frame(sync:count==0)}
                let span=(ProcessInfo.processInfo.systemUptime-t)*1000
                pass[b.stage]=count+1
                if count>=20 {
                    let fp=footprint(),size=r.device.currentAllocatedSize
                    cpu.append(update+pair.0);gpu.append(pair.1);wall.append(span)
                    peak=max(peak,fp);mem=max(mem,size)
                    csv+="\(b.stage),\(trip.frames),\(update+pair.0),\(pair.1),\(span),\(fp),\(size),\(r.stats.triangles),\(r.stats.rtTriangles)\n"
                }
            }
            if !photos {continue}
            switch b.stage {
            case .phone:try photo("02-envelope",b.age>0.72)
            case .yard:try photo("03-gate",b.age>4.83)
            case .holding:
                try photo("04-ling",b.age>0.93)
                try photo("05-lunge",b.ling?.cue.phase == .leap)
            case .admitted:try photo("06-entry",b.age>1.26)
            case .bidding:
                try photo("07-button",b.dial.canBuy && b.dial.number==44)
                try photo("08-glove",b.dial.number==47 && b.dial.canBuy && b.dial.quote<127)
                try photo("09-hammer",b.dial.number==47 && b.dial.lot.press != nil)
            case .locate:try photo("10-stock",b.age>1.05)
            case .lift:
                try photo("11-gently",b.age>1.23)
                try photo("12-loaded",b.fork.carried != nil && b.fork.lift>0.41)
            case .strapping:
                try photo("13-strap",b.age>1.49)
                try photo("13-wipe",b.age>5.34)
                try photo("13-bore",b.age>8.42)
            case .darkness:
                try photo("14-boot",b.age>0.48)
                try photo("14-icing",b.age>1.74)
                try photo("14-hand",b.age>3.31)
                try photo("14-dark",b.age>4.23)
            case .chance:try photo("15-bung",b.age>1.23)
            case .keys:try photo("16-keys",b.age>0.3)
            case .van:
                try photo("17-road",b.distance>132)
                try photo("18-calls",b.call>0)
                try photo("19-gull",b.birds.usesWindow)
            case .count:try photo("20-count",b.age>0.42)
            case .speaker:try photo("21-speaker",b.age>0.52)
            case .stop:try photo("22-stop",b.age>0.6)
            case .open:try photo("23-rack",b.age>2.4)
            case .breath:
                try photo("24-doors",b.age>1.34)
                try photo("25-breath",b.age>4.83)
            case .truth:try photo("26-truth",b.age>2.14)
            case .quiet:
                try photo("27-first",b.age>2.87)
                try photo("28-second",b.age>11.5)
                try photo("29-third",b.age>18.71)
            case .choice:try photo("30-choice",b.focus==v.outcome)
            case .loaded:try photo("31-leaving",b.age>0.91)
            case .run:
                try photo("32-rival",b.age>8.4)
                try photo("33-cut",b.age>43)
            case .coach:try photo("34-coach",b.age>1.95)
            case .camp:try photo("34-camp",b.age>1.26)
            case .bell:
                try photo("34-bell",b.age>1.32)
                try photo("34a-door",b.line=="away/bell")
                try photo("34b-martin",b.line=="away/step")
                try photo("34c-envelope",b.line=="away/ringed")
            case .entrance:try photo("35-back",b.age>2.93)
            case .lastSale:
                try photo("36-card",b.dial.card && b.dial.canBuy)
                try photo("37-pound",b.dial.pounds && b.dial.now>2.72)
            case .name:try photo("38-name",b.age>1.59)
            case .curtain:
                try photo("39-curtain",b.age>1.29)
                if let t=b.boarding {
                    try photo("40-exchange",t>=0.54)
                    try photo("41-tuck",t>=4.76)
                    try photo("42-stairs",t>=7.77)
                    try photo("43-seat",t>=10.93)
                    try photo("44-street",t>=13.88)
                    try photo("45-glass",t>=HedleyBoarding.acknowledgment)
                    try photo("46-whiting",t>=18.38)
                    try photo("47-second",b.ready)
                }
            default:break
            }
        }
        try film?.close(self)
        if let issue=trip.issue {throw GameError.message(issue)}
        guard trip.finished,s.ui.quality==quality,trip.records.count>=4,pressed>=10,let book=g.state.lotBook else {
            throw GameError.message("Incomplete • \(v) • \(trip.frames) frames • \(pressed) commands")
        }
        try photo("40-receipt")
        if profile {
            guard cpu.count>=4*length else {throw GameError.message("Too few profiling samples")}
            log("\(s.composer.frame.width)x\(s.composer.frame.height) • \(cpu.count) warm draws • excludes first 20 per window")
            log("CPU update + encode  "+describe(cpu))
            log("GPU commands         "+describe(gpu))
            log("wall, serial + wait  "+describe(wall))
            log("Wall >16.667 ms • \(wall.filter{$0>1000/60}.count) • peak footprint \(peak) B • peak Metal \(mem) B")
            try csv.write(to:out.appendingPathComponent(v.rawValue+"-lot.csv"),atomically:true,encoding:.utf8)
        }
        let source=buttons ? "injected DualSense":"keyboard"
        log("PASS • \(v.rawValue) • \(book.deal) • £\(book.cash) • \(trip.frames) ticks • \(trip.records.count) reloads • \(trip.retries) retries • \(trip.contacts) impacts • \(pressed) \(source) events")
    }
}
