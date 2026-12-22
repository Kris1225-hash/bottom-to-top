import Foundation
import Metal
import simd

extension QA {
    // A continuous run on both sides of the Kessock crossing, with a
    // single manual save made while the player is walking by the inn.
    func kessock()throws {
        typealias B=FirthBank
        let every=opt.has("--every")
        let car=try require(Vehicle(rawValue:opt.int("--vehicle",0)),"Use --vehicle 0 through \(Vehicle.allCases.count-1)")
        s.start();g.fresh();g.showIntro=0
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        g.weather = .staged
        g.overrideHour=opt.has("--night") ? 21.33:opt.has("--early") ? 7.22:16.28
        g.state.hours=g.overrideHour!
        g.state.wet=opt.has("--rain") ? 0.91:0
        g.state.precipitation=g.state.wet
        let delay=clamp(Float(opt.read("--delay")) ?? 0,0,60)
        let pilot=RoadTest.northKessock(g,car,delay)
        let movie=opt.has("--movie") ? try ReelWriter(self,"Ferry Road"):nil
        defer {g.event=nil;g.sound=nil}
        if opt.has("--drivers-eye") {s.camera.cam=3}
        s.camera.recenter(g)
        var hazards=0
        g.event={if $0.hasPrefix("hazard near") {hazards+=1};self.log($0)}
        pilot.onEvent={self.log($0)}
        log("\(r.device.name) • \(s.ui.preset.name) • \(car.name) • A9 to North Kessock and back")
        var cues=Set<String>(),walk=0,turn=false,climb=false,pinBack=false
        var cpu=[Double](),gpu=[Double]()
        var peak:UInt64=0
        var cut=true,travel:Float=0
        func check(_ condition:Bool,_ message:String)throws {
            if !condition {throw GameError.message("Ferry Road • \(message) • \(g.state.pos) • \(pilot.diagnostic)")}
        }
        func picture(_ name:String,_ test:Bool)throws {
            guard test,cues.insert(name).inserted else {return}
            try snap(name)
        }
        try check(g.pin(B.point(-38,5.4)),"pin below bridge")
        while !pilot.finished && pilot.issue==nil && pilot.frames<12000 {
            g.displayed=nil
            let driving=g.state.driving,prev=g.state.pos
            let input=pilot.tick(g)
            if pilot.issue != nil {break}
            if pilot.reloaded && !pinBack {
                pinBack=g.pin(g.world.place("black",40).p)
                try check(pinBack,"pin on the A9")
            }
            g.step(1/60,input)
            let a=g.state,point=B.local(a.pos),n=pilot.frames
            let stride=distance(prev,a.pos)
            travel+=stride
            try check(stride<4.8,"unexpected jump \(stride)")
            if a.driving != driving {s.camera.recenter(g)}
            if !a.driving {
                walk+=1
                if length(a.velocity)>0.25 {
                    s.camera.yaw=angle(s.camera.yaw+angle(yawOf(a.velocity)-s.camera.yaw)*0.095)
                }
            }
            s.ui.seconds+=1/60
            s.view=s.camera.update(g,1/60)
            let leg=B.onDrive(a.pos)?.along
            if point.x < -79 && point.y > -7 && point.y<7 && a.driving {turn=true}
            if turn,let leg,leg>25 && leg<97 {climb=true}
            if n%120==0 {peak=max(peak,footprint())}
            try autoreleasepool {
                let record=n<330 || (!pinBack && a.pos.y>31516) ||
                    (!pinBack && leg != nil) || (pinBack && a.driving && a.pos.y<31622)
                if let movie,record {
                    if cut {log("Cut in • \(movie.ticks) / 60 s • source tick \(n)")}
                    try movie.push(self,cut)
                } else if every || n%12==0 || (cut && record) {
                    let (x,y)=try frame(sync:cut && record)
                    cpu.append(x);gpu.append(y)
                }
                cut = !record
                try picture("00-bridge",n==205)
                try picture("01-turnoff",a.pos.y>31556 && !pinBack)
                if let leg,!pinBack {
                    try picture("02-ramp",leg>17)
                    try picture("03-bend",leg>65)
                    try picture("04-quay",leg>107)
                    try picture("05-inn",leg>154)
                }
                try picture("06-onfoot",walk==80)
                try picture("07-save",pilot.saveMark != nil)
                try picture("08-netloft",pinBack && a.driving && point.x < -56)
                try picture("09-basin",turn && point.y>0)
                try picture("10-east",turn && point.x > -58)
                try picture("11-climb",climb)
                try picture("12-giveway",climb && (leg ?? 100)<27)
                try picture("13-a9",climb && a.pos.y>31630)
            }
        }
        try check(pilot.finished && pilot.issue==nil,pilot.issue ?? "timeout")
        try check(turn && climb && walk>420 && pilot.reloaded && pinBack,"incomplete round trip")
        try check(g.state.car?.model==car && g.state.pos.y>31680,"failed to rejoin the A9")
        try check(hazards==0 && g.state.law.level==0 && g.state.escapes==0,"hazards \(hazards)")
        try check(g.state.contacts==0 && g.state.integrity==100,"impact • \(g.state.contacts)")
        try movie?.close()
        log("PASS • \(pilot.frames) live steps • \(walk) on foot • \(Int(travel)) m • inn save and reload • net loft turn • A9 north • \(Int(g.state.integrity))% car health • \(g.state.contacts) contacts • \(hazards) pedestrian hazards")
        log("Rendered \(cpu.count) timed steps • peak sampled footprint \(peak) B • final Metal allocation \(r.device.currentAllocatedSize) B")
        log("Encode CPU • "+describe(cpu))
        log("GPU • "+describe(gpu))
        try saveLog("kessock.txt")
    }
}
