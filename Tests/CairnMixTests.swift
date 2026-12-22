import Foundation
import simd

extension Assemblies {
    static func cairnMix(_ c:Catalog?=nil) throws {
        func check(_ good:Bool,_ why:String)throws {
            if !good {throw GameError.message("Cairn mix • "+why)}
        }

        // Both playback and offline capture use this mixer. Test that a
        // steering/view change stays downstream from the radio transport.
        let withEngine=Synth(),engineOnly=Synth(),radioOnly=Synth(),quiet=Synth()
        let samples=48_000
        var musicPower:Double=0,enginePower:Double=0
        var mixPeak:Float=0,programmeError:Float=0
        for i in 0..<samples {
            if i % 800 == 0 {
                let t=Float(i)/48_000
                var all=Mix()
                all.engine=1
                all.speed=0.51
                all.wind=0.29
                all.cabin=t<0.5 ? 1:0
                all.station=7
                all.mill=MillField(model:Mill.cairnModel,gear:3,rpm:3700+1900*t,limit:7350,
                                  throttle:0.91,speed:28,gain:1,hood:all.cabin>0 ? 0.5:0.72,pan:t<0.5 ? 0:-0.46)
                withEngine.set(all)
                var e=all;e.station=0;engineOnly.set(e)
                var r=all;r.engine=0;r.mill.gain=0;radioOnly.set(r)
                r.station=0;quiet.set(r)
            }
            let both=withEngine.sample(),eng=engineOnly.sample(),rad=radioOnly.sample(),none=quiet.sample()
            let delivered=both-eng
            programmeError=max(programmeError,abs(delivered-(rad-none)).max())
            musicPower+=Double(length_squared(delivered))
            enginePower+=Double(length_squared(eng-none))
            mixPeak=max(mixPeak,abs(both).max())
        }
        try check(programmeError<0.00002,"radio changes when the Cairn is running")
        try check(musicPower>0.7 && enginePower>0.15 && mixPeak<0.80,"Cab/exterior sound headroom and levels")

        let continuous=Synth(),captured=Synth()
        var equal=true
        for n in 0..<90 {
            var m=Mix()
            m.engine=1;m.mill=MillField(model:Mill.cairnModel,gear:n<30 ? 2:3,
                                     rpm:n<30 ? 7180:4710,limit:7350,
                                     throttle:n<60 ? 0.92:0,coast:n<60 ? 0:1,
                                     speed:28,gain:1,hood:0.18)
            continuous.set(m);captured.set(m)
            // Preview sample at a time, versus ReelWriter's one 800-frame
            // stereo buffer per simulation tick.
            let primary=(0..<800).map{_ in continuous.sample()}
            var reel=[V2](repeating:.zero,count:800)
            for j in reel.indices {reel[j]=captured.sample()}
            equal = equal && reel==primary
        }
        try check(equal,"offline capture diverges from adjacent live samples")
        print(String(format:"Cairn mix • radio independence max deviation %.8f • mix peak %.5f • ReelWriter blocks match",
                     programmeError,mixPeak))

        if let c {
            guard let vehicle=Vehicle(rawValue:Mill.cairnModel),vehicle.name.contains("Cairn") else {
                throw GameError.message("Cairn mix • install the Vehicle.cairn integration first")
            }
            let folder=URL(fileURLWithPath:"Build/CairnMixQA-"+UUID().uuidString,isDirectory:true)
            let g=Game(c,SaveBank(folder))
            defer {try? FileManager.default.removeItem(at:folder)}
            let p=g.state.pos
            g.state.car=Parked(id:-1,p:p,yaw:g.state.yaw,model:vehicle,color:vehicle.paint)
            g.state.station=7
            g.state.speed=25
            g.state.gearbox=Automatic(gear:3)
            g.throttle=0.78
            var ui=Panels()
            ui.page = .play;ui.audio=true
            let f=g.state.direction
            let ahead=Viewpoint(eye:v3(p+f*8,4),target:v3(p,2))
            let far=Viewpoint(eye:v3(p-f*35,4),target:v3(p,2))
            let near=Mix(g,ui,ahead),away=Mix(g,ui,far)
            let cabin=Mix(g,ui,DrivingSeat(g,vehicle,0,0).windshield)
            let motor=MotorReading(g.state)
            try check(near.mill.model==Mill.cairnModel && motor.cylinders==6 &&
                      near.mill.rpm==motor.rpm && near.mill.limit==motor.limit &&
                      near.mill.gear==motor.selection && near.mill.throttle==g.throttle,
                      "live field is sourced from the Cairn's six-cylinder drivetrain")
            try check(near.mill.hood>0.98 && away.mill.hood<0.02 &&
                      away.mill.gain<near.mill.gain*0.3 && cabin.mill.hood==0.5 && cabin.cabin==1,
                      "same car is coherent in cabin, chase and exterior/reel cameras")
            try check([near,away,cabin].allSatisfy{$0.station==7},"camera moves radio or mix input")
            ui.page = .pause
            let paused=Mix(g,ui)
            try check(paused.engine==0 && paused.mill.gain==0 && paused.mill.throttle==0 &&
                      paused.station==7,"menu pauses only engine data")
            ui.page = .play;ui.audio=false
            let muted=Mix(g,ui)
            try check(muted.engine==0 && muted.mill.gain==0 && muted.running==0,"mute suppresses the engine and old fallback")
            ui.audio=true
            let returned=Mix(g,ui)
            try check(returned.mill.gain==1 && returned.mill.rpm==near.mill.rpm,"unmute picks up actual revs")
            g.state.car?.model = .coupe
            let swap=Mix(g,ui)
            try check(swap.mill.model==Vehicle.coupe.rawValue && swap.mill.gain==1 &&
                      swap.station==7,"ordinary vehicle audio and radio survive swap")
            print("PASS • Cairn mix • actual game drivetrain, pause, cabin/exterior, mute and vehicle change")
        }
    }
}
