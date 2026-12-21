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
        let sunset=opt.has("--sunset")
        if sunset {g.overrideHour=17.44}
        if rain {g.state.wet=0.74;g.state.precipitation=0.56}
        let route=RoadTest.nightBus(g,east)
        let trip=BusShift(east:east)
        let movie=opt.has("--movie") ? try ReelWriter(self,"Two bells"):nil
        var hazards=0,fares=0,neat=0,boarded=false
        var cpu=[Double](),gpu=[Double](),stops=Set<Int>(),images=Set<String>()
        var peak:UInt64=0,metal:UInt64=0,walk=0,metres:Float=0,low:Float=100
        var previous="",cuts=[String](),legStart=0,lastLeg = -1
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
            let dwell=shift?.dwell,stage=run.job?.stage
            let leg=shift?.index ?? -1
            if sunset && shift != nil {g.overrideHour=nil}
            if lastLeg != leg {lastLeg=leg;legStart=n}
            if dwell != nil {stops.insert(leg)}
            if let t=shift,let j=run.job {
                try check(t.east==east && run.validShift,"inconsistent register")
                if j.stage==1 && dwell != nil {try check(run.speed==0,"moving with passengers at doors")}
            }
            try autoreleasepool {
                if let movie,let cut=serviceShot(n,Float(n-legStart)/60) {
                    let viewer=s.view
                    defer {s.view=viewer;s.photoRequested=false}
                    if let camera=cut.view {s.view=camera;s.photoRequested=camera.seat==nil}
                    if cut.name != previous {
                        log(String(format:"%6.2f s • tick %5d • ",Double(movie.ticks)/60,n)+cut.name)
                        cuts.append(cut.name)
                    }
                    try movie.push(self,cut.name != previous)
                    previous=cut.name
                } else {
                    previous=""
                    movie?.cue=nil
                    if every || n%12==1 {
                        let (x,y)=try frame(sync:n==1)
                        cpu.append(x);gpu.append(y)
                    }
                }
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
        if let movie {
            log("Movie • "+String(movie.count)+" frames at "+String(movie.fps)+" fps • "+String(cuts.count)+" shots at live speed")
            try check(["Clocking in","Ticket reader","Save and resume","Steel End","Staff","Two bells","Departure"].allSatisfy{cuts.contains($0)},"incomplete film")
        }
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

// A short cut of the very same simulation. Select cameras from the
// working timetable and the doors, never by moving the driver or train.
private struct ServiceShot {
    let name:String
    var view:Viewpoint?
    init(_ name:String,_ view:Viewpoint?=nil) {self.name=name;self.view=view}
}

extension QA {
    private func serviceShot(_ frame:Int,_ seconds:Float)->ServiceShot? {
        let run=g.state
        if frame<=576 {return ServiceShot("Clocking in")}
        if let age=run.railAge {
            if g.mode != .street {return ServiceShot("Pay slip")}
            if age<2.18 {
                return ServiceShot("Doors close",Viewpoint(eye:V3(4753.61,26.67,13961.54),target:V3(4757.27,26.18,13964.08),fov:0.637))
            }
            if age<6.28 {
                let train=BranchTrain(age)
                let eye=V3(4731.92,26.86,13960.44)
                let nose=V3(train.centre(true).x-5.12,26.33,13965.5)
                return ServiceShot("Departure",Viewpoint(eye:eye,target:nose,fov:0.617))
            }
            if age<11.98 {
                let train=BranchTrain(age)
                let eye=V3(4691.1,30.28,13954.95)
                let nose=V3(train.centre(true).x-1.42,26.27,13965.25)
                return ServiceShot("Cutting",Viewpoint(eye:eye,target:nose,fov:0.645))
            }
            return nil
        }
        guard let work=run.shift else {return nil}
        func mounted(_ label:String,_ from:V3,_ toward:V3,_ lens:Float)->ServiceShot {
            let bus=Chassis.frame(g.catalog,run.pos,run.yaw,.wren,true)
            return ServiceShot(label,Viewpoint(eye:bus.at(from),target:bus.at(toward),fov:lens))
        }
        if let t=work.walk {
            if run.driving {return ServiceShot("Take the staff")}
            if !run.driving && run.job?.stage==2 {return ServiceShot("Steel End")}
            if work.insert != nil {return ServiceShot("Staff")}
            if t>work.lastBoard-0.43 {return ServiceShot("Two bells")}
            if t>work.lastBoard-4.69 {
                // The last to board walks to the far motor car. Follow
                // the passenger, then settle on the open vestibule.
                let passenger=(0..<work.total).max{work.trainTime($0)<work.trainTime($1)} ?? 0
                let at=work.trainDoor(passenger)
                let centre=work.leaving(passenger,g.catalog,.identity,t).feet.p+up*1.113
                let anchor=V3(at,26.19,13963.6)
                let target=lerp(centre,anchor,0.37)
                return ServiceShot("The last connection",Viewpoint(eye:V3(at-1.572,26.914,13958.673),target:target,fov:0.919))
            }
            return nil
        }
        if let t=work.dwell {
            if work.final {
                if t>2.07 && t<5.29 {
                    return mounted("Alighting",V3(-3.61,1.62,5.935),V3(-1.52,1.157,2.108),0.775)
                }
                if t>work.duration-0.35 {return ServiceShot("Take the staff")}
                return nil
            }
            if work.index==0 {
                if t<2.04 {return ServiceShot("Melt Shop")}
                if t<4.34 {
                    return mounted("Ticket reader",V3(0.121,1.907,3.23),V3(-0.597,1.547,2.541),1.012)
                }
            }
            if work.index==2 && t>1.08 && t<4.87 {return ServiceShot("Save and resume")}
            return nil
        }
        if run.driving && work.final {
            if seconds>4.14 && seconds<=7.49 {
                return mounted("Saloon",V3(0.056,1.762,1.711),V3(-0.079,1.458,-1.92),0.96)
            }
            if g.fit?.inRange==true {return ServiceShot("Last stop")}
        } else if work.index==0 && g.fit?.inRange==true {return ServiceShot("Docking")}
        else if work.index==1 && seconds>6.18 && seconds<11.95 {
            return ServiceShot("From the cab",DrivingSeat(g,.wren,0,0).windshield)
        } else if work.index==3 && seconds>=7.15 && seconds<11.32 {
            return ServiceShot(work.east ? "Wicker Arches":"Cutlers’ Row")
        }
        return nil
    }
}
