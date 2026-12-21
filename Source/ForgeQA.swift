import Foundation
import simd
import Metal

extension QA {
    // Start on foot at Ash's desk. The route driver uses the same car and
    // walking inputs as --verify. Feed raw DualSense samples to the live
    // crane input handler and disconnect once with the chest in the air.
    func forgeRun()throws {
        let precise = !opt.has("--wide")
        let every=opt.has("--every")
        s.start();g.fresh();g.showIntro=0
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        let place=g.catalog.site("metal")
        let p=g.world.sample(g.world.main,g.world.progress(place.p))
        g.state.parked.removeAll{$0.id==0 || distance_squared($0.p,p.p)<16}
        g.state.parked.append(Parked(id:0,p:p.p,yaw:yawOf(p.f),model:.hatch,color:Vehicle.hatch.paint))
        g.state.pos=place.p;g.state.yaw=yawOf(p.p-place.p)
        g.refresh()
        s.camera.recenter(g);s.view=s.camera.update(g,1/60)
        let movie=opt.has("--movie") ? try ReelWriter(self,"Hot metal"):nil
        let pilot=RoadTest(g,part:"intro")
        pilot.actions=[.action,.action,.walk(V2(repeating:.infinity),2.6),.car]+RoadTest.kelhamRun(g,precise,precise)
        defer {g.event=nil;g.sound=nil}
        g.event={self.log($0)}
        pilot.onEvent={self.log($0)}
        log("\(r.device.name) • \(s.ui.preset.name) • \(precise ? "Dispatch / West Street / A629":"Receiving / A61 / M1")")
        var draws=0,ticks=0,cut=true
        var cues=Set<String>()
        func check(_ condition:Bool,_ name:String)throws {
            if !condition {throw GameError.message("Hot metal • \(name) • \(g.mode) • \(g.state.pos) • \(pilot.diagnostic)")}
        }
        func picture(_ name:String,_ condition:Bool=true)throws {
            guard condition,cues.insert(name).inserted else {return}
            try snap(name)
        }
        func draw(_ record:Bool)throws {
            try autoreleasepool {
                if let movie,record {
                    if cut {log("Cut in • \(movie.ticks) / 60 s • source tick \(ticks)")}
                    try movie.push(self,cut);draws+=1
                } else if every || ticks%12==0 || (cut && record) {
                    _=try frame(sync:cut && record);draws+=1
                }
                cut = !record
            }
        }
        var pause=false,lifts=0,craneTicks=0
        var chase=0,exit=0
        var peak:Float=0,worst:Float=0
        var overhead=0,roof=0,behind=false
        while !pilot.finished && pilot.issue==nil && ticks<22000 {
            ticks+=1
            if let crane=g.crane {
                craneTicks+=1
                try check(craneTicks<1800,"trolley stalled")
                let target:YardCrane.Target=crane.carried ? (precise ? .slot:.wide):.chest
                let move=crane.training(target)
                let travel=length(move.axis)
                let extent=(sqrt(0.73*0.73+4*0.27*travel)-0.73)/0.54
                let raw=travel<0.0001 ? V2.zero:unit(move.axis)*(0.145+0.855*extent)
                if move.lift {
                    lifts+=1
                    try picture(lifts==1 ? "05-ready":"08-centred")
                }
                s.pollPad(PadSample(kind:"DualSense",left:raw,held:move.lift ? [.south]:[]),1/60)
                s.update(1/60)
                peak=max(peak,length(crane.sway))
                if let after=g.crane {
                    try picture("04-controls",craneTicks==7)
                    try picture("06-lift",after.phase == .up && after.carried && after.cycle>0.51)
                    try picture("07-cable",after.carried && after.phase == .travel && after.trolley.y<5.2)
                    try picture("09-landed",after.dropped != nil && after.phase == .up && after.cycle>0.5)
                    if after.carried && !pause && after.phase == .travel {
                        pause=true
                        let left=g.state.job?.time
                        s.pollPad(nil,1/60);s.update(0.1)
                        try check(s.ui.page == .pause && g.state.job?.time==left && g.crane?.trolley==after.trolley,"lost controller advanced the crane")
                        if movie==nil {try picture("06-paused")}
                        s.pollPad(PadSample(kind:"DualSense"),1/60)
                        s.pollPad(PadSample(kind:"DualSense",held:[.south]),1/60)
                        try check(s.ui.page == .play && g.crane?.carried==true,"resume lost the load")
                        s.ui.statusSeconds=0
                    }
                }
                try draw(true)
                continue
            }
            let wasDriving=g.state.driving
            let input=pilot.tick(g)
            if pilot.issue != nil {break}
            g.step(1/60,input)
            if wasDriving != g.state.driving {s.camera.recenter(g)}
            let a=g.state
            if !a.driving && length(a.velocity)>0.25 {
                // Simulate turning the walking camera toward the next leg.
                let target=a.job?.stage==0 && a.pos.y>13554 && abs(a.pos.x-4703)<5 ? 0:yawOf(a.velocity)
                s.camera.yaw=angle(s.camera.yaw+angle(target-s.camera.yaw)*0.095)
            }
            s.ui.seconds+=1/60;s.ui.modalTime+=1/60
            behind=a.car?.id==g.catalog.theftID && chase>276 && chase<427
            s.camera.back=behind
            s.view=s.camera.update(g,1/60)
            if g.mode == .brief(4) {
                try picture("00-brief")
                if movie != nil {for _ in 0..<110 {try draw(true)}}
            }
            let onFoot=a.job?.id==4 && !a.driving
            let classic=a.car?.id==g.catalog.theftID
            if classic {
                chase+=1
                if a.law.level==0 {exit+=1}
                for (i,cop) in a.law.cops.enumerated() {
                    for unit in a.law.cops.prefix(i) {worst=max(worst,unit.hull.penetration(cop.hull))}
                    if let player=a.car {worst=max(worst,player.box.penetration(cop.hull))}
                }
            }
            try picture("01-works",onFoot && a.job?.stage==0 && a.pos.y>13557)
            try picture("02-gallery",onFoot && a.job?.stage==0 && a.pos.y>13569)
            try picture("03-panel",g.closest?.id=="yardKey" && g.mode == .street)
            try picture("10-yard",onFoot && a.job?.stage==1 && !MeltShop.inside(a.pos) && a.pos.x>4710)
            try picture("11-getaway",classic && chase==111)
            try picture("12-patrol",classic && chase==333)
            try picture("13-escape",classic && exit==32)
            try picture("14-leeds",classic && distance(a.pos,g.catalog.site("buyer").p)<47)
            if onFoot && MeltShop.inside(a.pos) {
                overhead+=1
                if s.view.eye.y>g.catalog.kelham.level+9.8 {roof+=1}
            }
            let record=onFoot && a.pos.y>13545 || classic && (chase<610 || (exit>0 && exit<110) || distance(a.pos,g.catalog.site("buyer").p)<67)
            try draw(record)
        }
        try check(pilot.issue==nil && pilot.finished,pilot.issue ?? "route incomplete")
        guard case .summary(4,let pay)=g.mode else {throw GameError.message("No Kestrel payment • \(g.mode)")}
        let amount=contracts[4].payment+Int(g.state.integrity*5)+(precise ? YardCrane.extra:0)
        try check(g.state.escapes>0 && pay==amount && g.state.integrity>=35,"payout or escape")
        try check(pause && pilot.reloaded && lifts==2 && peak>0.13,"missing reload, pause or lifts")
        try check(roof==0 && overhead>10 && worst<0.015,"camera or overlapping patrol, \(roof) / \(worst)")
        try picture("15-payment")
        if movie != nil {for _ in 0..<115 {try draw(true)}}
        try movie?.close()
        log("PASS • \(ticks) live ticks • \(draws) render steps • \(craneTicks) crane ticks with simulated DualSense • \(lifts) lifts • paused on disconnect • save and resume • \(g.state.escapes) escape • \(Int(g.state.integrity))% car health • £\(pay)")
        log(String(format:"Maximum suspended load travel from vertical %.3f m • worst patrol overlap %.4f m",peak,worst))
        try saveLog("forge.txt")
    }
}
