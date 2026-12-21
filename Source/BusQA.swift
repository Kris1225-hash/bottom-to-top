import Foundation
import simd
import Metal

extension QA {
    func serviceCheck()throws {
        let every=opt.has("--every"),east=opt.has("--wicker"),cab=opt.has("--drivers-eye")
        s.start();g.fresh();g.automatic=false;g.showIntro=0
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        if opt.has("--pad-prompts") {s.ui.padActive=true;s.ui.sony=true}
        let rain=opt.has("--rain")
        g.weather = rain ? .fixed:opt.has("--fronts") ? .fronts:.staged
        if opt.has("--night") {g.overrideHour=21.76}
        if opt.has("--early") {g.overrideHour=15.33}
        if opt.has("--evening") {g.overrideHour=18.16}
        if rain {g.state.wet=0.74;g.state.precipitation=0.56}
        let route=RoadTest.nightBus(g,east)
        let trip=BusShift(east:east)
        let movie=opt.has("--movie") ? try ReelWriter(self,"Two bells"):nil
        var hazards=0,fares=0,neat=0,boarded=false
        var cpu=[Double](),gpu=[Double](),stops=Set<Int>(),images=Set<String>()
        var peak:UInt64=0,metal:UInt64=0,walk=0,metres:Float=0,low:Float=100,cut=true
        g.event={msg in
            if msg.hasPrefix("hazard near") {hazards+=1}
            if msg.hasPrefix("validated ticket") {fares+=1}
            if msg.hasSuffix("clean stop") {neat+=1}
            if msg.hasPrefix("rail passengers aboard") {boarded=true}
            self.log(msg)
        }
        route.onEvent={self.log($0)}
        defer {g.sound=nil;g.event=nil;route.onEvent=nil}
        func check(_ ok:Bool,_ why:String)throws {
            if !ok {throw GameError.message("Sheffield "+trip.code+" • "+why+" • "+route.diagnostic+" • "+g.notice)}
        }
        func take(_ name:String,_ trigger:Bool=true)throws {
            if trigger && images.insert(name).inserted {try snap(name)}
        }
        s.camera.cam=cab ? 3:0
        s.camera.recenter(g)
        log("\(r.device.name) • \(s.ui.preset.name) • Wren 24 • service \(trip.code) via \(trip.via) • 60 Hz simulation")
        if rain {log("Fixed rain 0.56 • standing water 0.74 • checked on every step including reload")}
        if opt.has("--pad-prompts") {log("Displaying DualSense labels. This drive uses scripted control inputs.")}
        while !route.finished && route.issue==nil && route.frames<18000 {
            g.displayed=nil
            let drove=g.state.driving,prev=g.state.pos,saved=route.reloaded
            let input=route.tick(g)
            if route.issue != nil {break}
            g.step(1/60,input)
            let run=g.state,n=route.frames
            if rain {try check(abs(run.wet-0.74)<0.0001 && abs(run.rain-0.56)<0.0001,"lost fixed wet conditions")}
            let delta=distance(run.pos,prev)
            try check(delta<4.2,"position jump "+String(delta))
            if run.driving==drove {metres+=delta}
            else {s.camera.recenter(g)}
            if let car=run.car {low=min(low,car.hp)}
            if !run.driving {
                walk+=1
                if length(run.velocity)>0.21 {
                    s.camera.yaw=angle(s.camera.yaw+angle(yawOf(run.velocity)-s.camera.yaw)*0.101)
                }
            }
            s.ui.seconds+=1/60
            s.view=s.camera.update(g,1/60)
            if n%60==1 {peak=max(peak,footprint());metal=max(metal,UInt64(r.device.currentAllocatedSize))}
            let shift=run.shift
            let dwell=shift?.dwell,platform=shift?.walk,stage=run.job?.stage
            let leg=shift?.index ?? -1
            if dwell != nil {stops.insert(leg)}
            if let t=shift,let j=run.job {
                try check(t.east==east && run.validShift,"inconsistent register")
                if j.stage==1 && dwell != nil {try check(run.speed==0,"moving with passengers at doors")}
            }
            try autoreleasepool {
                let record=movie != nil && (n<636 || leg==0 && (g.fit?.inRange==true || dwell != nil) ||
                    leg==1 && abs(run.speed)>12 && route.elapsedAction<6 ||
                    leg==2 && (g.fit?.inRange==true || dwell != nil) ||
                    (leg>=3 && route.elapsedAction<3.5 && run.mph>15) ||
                    (shift?.final==true && ((dwell ?? 999)<6 || (platform != nil && (platform ?? 0)<16) || stage==3)) ||
                    run.railAge != nil)
                if record,let movie {
                    if cut {log("Cut in • \(movie.ticks) / 60 s • tick \(n)")}
                    try movie.push(self,cut)
                } else if every || n%12==1 {
                    let (x,y)=try frame(sync:n==1)
                    cpu.append(x);gpu.append(y)
                }
                cut = !record
                try take("00-office",n==8)
                if g.mode == .brief(BusShift.job) {try take(g.viaWicker ? "02-wicker":"01-west")}
                try take("03-depot",stage==0 && g.nearbyCar != nil)
                try take("04-board",drove && g.transfer.map{$0.time>0.49}==true)
                try take("05-road",leg==0 && run.mph>18)
                try take("06-approach",leg==0 && g.fit?.inRange==true)
                try take("07-doors",leg==0 && g.fit?.ready==true && dwell==nil)
                if let d=dwell {
                    try take("08-curb-"+String(leg),d>0.94)
                    try take("09-reader",leg==0 && d>1.69)
                    try take("10-change",shift?.final==true && d>4.38)
                }
                try take("11-resume",!saved && route.reloaded)
                try take("12-branch",leg==2 && run.mph>21)
                try take("13-cut",leg==3 && run.mph>21)
                try take("14-terminus",stage==2 && run.driving)
                try take("15-ramp",stage==2 && !run.driving && run.pos.x<4786)
                try take("16-staff",stage==2 && g.atRelease)
                if let t=shift?.insert {
                    try take("16a-grip",t>0.24);try take("16b-seat",t>0.48)
                    try take("16c-thumb",t>0.71);try take("16d-lock",t>1.04)
                }
                try take("17-red",stage==3 && shift?.insert==nil && shift?.railReady==false)
                try take("18-green",stage==3 && shift?.canSignal==true)
                try take("19-first",shift?.firstTap != nil)
                if case .summary(BusShift.job,_)=g.mode {try take("20-pay")}
                if let age=run.railAge {try take("21-guard",age>2.48);try take("22-depart",age>7.42)}
            }
        }
        try check(route.finished && route.issue==nil,route.issue ?? "timeout")
        try check(route.reloaded && route.saveMark?.shift?.locked==true && runHasSave(route,trip),"mid-boarding reload")
        try check(fares==trip.total && boarded && stops.count==trip.route.count && neat==stops.count,"missed a passenger or a bay")
        try check(g.state.done.contains(BusShift.job) && !g.state.driving && g.state.railAge != nil && walk>450,"missing train departure")
        try check(low==100 && g.state.contacts==0 && hazards==0,"contact with traffic or pedestrians")
        try movie?.close()
        let t=s.composer.frame
        log("PASS • \(route.frames) live steps • \(walk) on foot • \(Int(metres)) m • \(fares) riders • \(neat) clean stops • third stop save and resume • train cleared • zero contacts or hazards")
        log("Rendered \(cpu.count) timed steps at \(t.width) × \(t.height) • peak sampled footprint \(peak) B • Metal \(metal) B")
        log("Encode CPU • "+describe(cpu))
        log("GPU • "+describe(gpu))
        try saveLog("service.txt")
    }
    private func runHasSave(_ route:RoadTest,_ trip:BusShift)->Bool {
        guard let save=route.saveMark,let step=save.shift else {return false}
        return step.east==trip.east && step.index==2 && save.driving && step.riders==6
    }
}
