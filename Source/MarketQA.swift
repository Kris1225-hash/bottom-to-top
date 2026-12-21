import Foundation
import Metal
import simd

extension QA {
    // The setup places a courier beside Finn and a road car in
    // the left lane. Everything after that uses walking and driving
    // inputs plus the live session's keyboard and DualSense handlers.
    func marketRun()throws {
        let lanes=opt.has("--lanes"),every=opt.has("--every")
        s.start();g.fresh();g.showIntro=0
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        let w=g.world,c=g.catalog
        let truro=w.place("truron",80).s,bodmin=w.place("tamar",38).s
        let lane=w.sample(w.main,truro)
        let finn=c.site("toll").p
        g.state.parked.removeAll{$0.id==0 || distance_squared($0.p,lane.p)<16}
        let car:Vehicle=lanes && !opt.has("--midge") ? .rally:.hatch
        g.state.parked.append(Parked(id:0,p:lane.p,yaw:yawOf(lane.f),model:car,color:car.paint))
        g.state.pos=finn;g.state.yaw=yawOf(Coinage.point(0,8)-finn)
        g.weather = .staged
        g.overrideHour=opt.has("--night") ? 21.1:15.2
        g.state.hours=g.overrideHour!
        g.state.wet=opt.has("--rain") ? 0.92:0
        g.state.precipitation=g.state.wet
        g.refresh();s.camera.recenter(g);s.view=s.camera.update(g,1/60)
        let movie=opt.has("--movie") ? try ReelWriter(self,"Borrowed time"):nil
        defer {g.event=nil;g.sound=nil}
        g.event={self.log($0)}
        let pilot=RoadTest(g,part:"intro")
        pilot.onEvent={self.log($0)}
        log("\(r.device.name) • \(s.ui.preset.name) • \(lanes ? "north arch / B3274":"east arch / A30") • simulated DualSense")
        log("Finn \(finn) • \(car.name) \(lane.p) • Bodmin \(c.site("safe").p)")
        var cues=Set<String>(),ticks=0,cut=true,hall=0,throughRoof=0
        var cpu=[Double](),gpu=[Double]()
        var peak:UInt64=0
        func check(_ condition:Bool,_ name:String)throws {
            if !condition {throw GameError.message("Borrowed time • \(name) • \(g.mode) • \(g.state.pos) • \(pilot.diagnostic) • \(g.notice)")}
        }
        func picture(_ name:String,_ condition:Bool=true)throws {
            guard condition,cues.insert(name).inserted else {return}
            try snap(name)
        }
        func draw(_ record:Bool=true)throws {
            ticks+=1
            if ticks%120==0 {peak=max(peak,footprint())}
            if Coinage.inside(g.state.pos) && !g.state.atDeck {
                hall+=1
                if Coinage.overhang(s.view.eye) {throughRoof+=1}
            }
            try autoreleasepool {
                if let movie,record {
                    if cut {log("Cut in • \(movie.ticks) / 60 s • source tick \(ticks)")}
                    try movie.push(self,cut)
                } else if every || ticks%12==0 || (cut && record) {
                    let (a,b)=try frame(sync:cut && record)
                    cpu.append(a);gpu.append(b)
                }
                cut = !record
            }
        }
        func pad(_ buttons:Set<PadButton>=[],_ record:Bool=true)throws {
            s.pollPad(PadSample(kind:"DualSense",held:buttons),1/60);s.update(1/60)
            try draw(record)
        }
        func wait(_ frames:Int,_ record:Bool=true)throws {
            for _ in 0..<frames {try pad([],record)}
        }
        func walk(_ destination:V2,_ running:Bool=false,_ record:Bool=true)throws {
            var count=0
            while distance(g.state.pos,destination)>0.079 && count<450 {
                count+=1
                let d=destination-g.state.pos
                g.displayed=nil
                var input=Control()
                input.run=running;input.movement=unit(d)*min(1,length(d)/(running ? 1.09:0.72))
                g.step(1/60,input)
                s.camera.yaw=angle(s.camera.yaw+angle(yawOf(d)-s.camera.yaw)*0.1)
                s.ui.seconds+=1/60;s.view=s.camera.update(g,1/60)
                try draw(record)
                try picture("03-doors",Coinage.inside(g.state.pos) && Coinage.local(g.state.pos).y<6.4)
                try picture("04-traders",Coinage.inside(g.state.pos) && Coinage.local(g.state.pos).y<1.5)
                try picture("15-wanted",g.state.law.level==2 && distance(Coinage.centre,g.state.pos)>5.4)
            }
            try check(distance(g.state.pos,destination)<0.081,"could not walk to \(destination)")
        }
        func collect(_ include:Bool)throws {
            try walk(Coinage.point(0,10.45),false,include)
            try walk(Coinage.point(0,-4.22),false,include)
            try walk(Trader.escapement.approach,false,include)
            try wait(28,include)
            try picture("05-voss")
            try pad([.south],include)
            try check(g.state.job?.stage==1 && g.goal?.id==Pressing.flip,"missing sleeve")
            try wait(47,include)
            try picture("06-sleeve")
            try walk(Coinage.centre,false,include)
            try walk(Coinage.point(0,4.22),false,include)
            try walk(Trader.recordfair.approach,false,include)
            try wait(37,include)
            try picture("07-flip")
            try pad([.south],include)
            try check(g.state.atDeck,"no player at deck")
            try wait(32,include)
            try picture("08-instructions")
        }
        try wait(4)
        try pad([.south])
        try check(g.mode == .brief(1) && !g.marketRoute,"ledger default")
        try wait(34)
        try picture("00-finn")
        try pad([.right])
        try check(g.marketRoute,"route selector")
        try wait(128)
        try picture("01-choice")
        try pad([.south])
        try check(g.goal?.id==Pressing.voss && g.state.law.level==0,"market offer")
        try wait(29)
        try picture("02-outside")
        let selected=g.state.pressing?.order
        try collect(true)
        if opt.has("--retry") {
            if let d=g.state.pressing,d.target==d.selection {try pad([.left]);try wait(24)}
            for i in 1...3 {
                try pad([.south]);try wait(17)
                try check(g.state.pressing?.scratches==i,"scratch \(i)")
                try picture("09-scratch")
                try wait(29)
            }
            if case .failed=g.mode {try picture("09-failed")}
            else {try check(false,"scratch failure")}
            try wait(92)
            try pad([.south])
            try check(g.state.job?.stage==0 && g.state.pressing?.order==selected && distance(g.state.pos,finn)<0.3,"retry lost case or sleeve")
            try wait(24,false)
            try collect(false)
        }
        try pad()
        let frozen=g.state.pressing,remaining=g.state.job?.time
        s.pollPad(nil,1/60);s.update(0.1)
        try check(s.ui.page == .pause && g.state.job?.time==remaining && g.state.pressing==frozen,"controller loss advanced the record")
        if movie==nil {try picture("10-pause")}
        s.pollPad(PadSample(kind:"DualSense"),1/60)
        s.pollPad(PadSample(kind:"DualSense",held:[.south]),1/60)
        try check(s.ui.page == .play && g.state.pressing==frozen,"pause lost the needle")
        s.ui.statusSeconds=0
        try wait(33)
        for i in 0...2 {
            let d=try require(g.state.pressing,"No pressing")
            if d.target != d.selection {try pad((d.target-d.selection+3)%3==1 ? [.right]:[.left])}
            try wait(12)
            var turns=0
            while let d=g.state.pressing,(!d.caught || abs(d.separation)>0.025) && turns<160 {
                try pad();turns+=1
            }
            try check(g.state.pressing?.caught==true,"target band did not reach stylus")
            try picture("11-drop\(i+1)")
            try pad([.south])
            try wait(17)
            try check(g.state.pressing?.hits==i+1 && g.state.pressing?.scratches==0,"missed band \(i+1)")
            try picture("12-cut\(i+1)")
            if i==0 {
                let loaded=g.state.pressing
                s.press("k")
                try wait(23,false)
                s.press("l")
                try check(loaded==g.state.pressing && g.state.atDeck,"save and resume lost arm or phase")
                log("PASS • restored sleeve, phase, arm, recovery time and first cue from the manual save")
            }
            try wait(36)
            if i==1 && opt.has("--retry") {
                try pad([.north],false);try pad([],false)
                try check(!g.state.atDeck && g.state.pressing?.hits==2,"lost two cues stepping away")
                try pad([.south],false);try wait(28,false)
                try check(g.state.atDeck && g.state.pressing?.hits==2,"lost two cues stepping back")
            }
        }
        try check(!g.state.atDeck && g.state.law.level==2 && g.goal?.id=="safe","no two-patrol alarm")
        try picture("13-alarm")
        if lanes {
            try walk(Coinage.point(1.92,0),true)
            try walk(Coinage.point(9.05,0),true)
            try picture("16-arch")
            try walk(Coinage.point(9.05,10.87),true)
        } else {
            try walk(Coinage.point(0,4.49),true)
            try walk(Coinage.point(0,10.42),true)
            try picture("16-arch")
        }
        var road=Trail(lanes ? "Clays and the B3274":"A30 and Bodmin",car.maxSpeed)
        if lanes {
            road.follow(w,truro,w.place("carland").s)
            let bypass=try require(w.branches.first{$0.first=="carland" && $0.last=="minions"},"Missing B3274")
            road.roads(w,bypass)
            road.follow(w,w.place("minions").s,bodmin)
        } else {road.follow(w,truro,bodmin)}
        road.plan()
        // Avoid blind overtakes on the single carriageway. Allow the
        // driver to use the whole speed range once back on the A30.
        if lanes {
            let start=w.place("carland").p,end=w.place("minions").p
            var onLane=false
            for i in road.path.indices {
                let point=road.path[i]
                if distance_squared(point,start)<sq(8) {onLane=true}
                if distance_squared(point,end)<sq(8) {onLane=false}
                if onLane {road.pace[i]=min(road.pace[i],38)}
            }
        }
        pilot.actions=[.walk(lane.p,2.72),.car,.drive(road),.car,.walk(c.site("safe").p,1.58),.action]
        var chase=0,escaped=0,count=0
        var worst:Float=0
        var finalHP:Float?
        while !pilot.finished && pilot.issue==nil && ticks<20000 {
            g.displayed=nil
            let driving=g.state.driving
            if let driven=g.state.car {
                try check(driven.id==0,"entered wrong getaway car")
                finalHP=driven.hp
            }
            let input=pilot.tick(g)
            if pilot.issue != nil {break}
            g.step(1/60,input)
            let a=g.state
            if a.driving != driving {s.camera.recenter(g)}
            if !a.driving && length(a.velocity)>0.25 {
                s.camera.yaw=angle(s.camera.yaw+angle(yawOf(a.velocity)-s.camera.yaw)*0.105)
            }
            s.ui.seconds+=1/60;s.ui.modalTime+=1/60
            if a.driving {
                chase+=1;count=max(count,a.law.cops.count)
                if a.law.level==0 {escaped+=1}
                for (i,unit) in a.law.cops.enumerated() {
                    for cop in a.law.cops.prefix(i) {worst=max(worst,unit.hull.penetration(cop.hull))}
                    if let car=a.car {worst=max(worst,unit.hull.penetration(car.box))}
                }
            }
            s.camera.back=a.driving && chase>159 && chase<287
            s.view=s.camera.update(g,1/60)
            let near=distance(a.pos,c.site("safe").p)
            try picture("17-getaway",chase==91)
            try picture("18-tail",chase==211)
            try picture("19-road",chase==492)
            try picture("20-escape",escaped==30)
            try picture("21-lockup",near<39)
            try draw(chase<600 || (escaped>0 && escaped<175) || near<69)
        }
        try check(pilot.issue==nil && pilot.finished,pilot.issue ?? "timed out")
        try check(g.mode == .summary(1,2200) && g.state.escapes>0 && g.state.station==5 && g.state.flipUnlocked==true,"payment or track")
        try check(count>=2 && worst<0.015,"police response \(count) or overlap \(worst)")
        try check(hall>200 && throughRoof==0,"ceiling camera \(throughRoof) / \(hall)")
        let parked=try require(g.state.parked.first(where:{$0.id==0}),"No parked getaway car")
        try check(parked.hp==finalHP && parked.model==car,"getaway car changed on exit")
        try picture("22-paid")
        try wait(142)
        try movie?.close()
        log("PASS • \(ticks) live steps • \(hall) indoor steps • \(throughRoof) roof intersections • \(count) patrols • \(worst) m worst overlap • \(g.state.escapes) escapes • \(Int(parked.hp))% parked car health • \(g.state.contacts) contacts • £2200 • Flip Side unlocked")
        if opt.has("--retry") {log("PASS • three scratches, retry from Finn with identical sleeve, step back after two cues and finish")}
        log("PASS • simulated DualSense disconnect stops the deck and mission timer")
        log("Rendered \(cpu.count) timed steps • peak sampled footprint \(peak) B • final Metal allocation \(r.device.currentAllocatedSize) B")
        log("Encode CPU • "+describe(cpu))
        log("GPU • "+describe(gpu))
        try saveLog("market.txt")
    }
}
