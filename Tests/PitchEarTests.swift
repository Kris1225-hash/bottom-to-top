import Foundation
import simd

extension Assemblies {
    static func pitchEar(_ c:Catalog)throws {
        func insist(_ pass:Bool,_ reason:String)throws {
            guard pass else {throw GameError.message("Alarm mix • "+reason)}
        }
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/EarTests",isDirectory:true)))
        g.automatic=false
        var ui=Panels()
        ui.page = .play;ui.audio=true
        g.state.pos=ComfortZone.readyCars[1].p
        g.state.storey = .deck(2)
        g.state.yaw=0
        g.pitchSounds.trigger(1,at:g.state.clock)
        g.pitchSounds.trigger(2|4,at:g.state.clock)
        let s=Mix(g,ui)
        try insist(s.fob.id==1 && s.fob.events==7,"button and two replies")
        try insist(s.fob.floors==V2(-1,0) && s.fob.carB.x>0.998 && s.fob.carA.x>0.01,"two elevations")
        let off=Plip.Field(g,nil,false)
        try insist(off.level==0 && off.id==1 && off.events==0,"paused edge consumed")
        g.state.clock+=1
        try insist(Mix(g,ui).fob.events==0,"stale edge")
        g.resetDemoWorld()
        try insist(Mix(g,ui).fob.id != s.fob.id && Mix(g,ui).fob.events==0,"restore")
        let roof=g.state.pos
        g.sheetScene=CairnSheets.Scene(mode:.alarm,elapsed:0,source:roof)
        g.pitchSounds.trigger(7,at:g.state.clock)
        let a=Synth(),b=Synth()
        var peak:Float=0
        var power:Double=0,tail:Double=0
        var wave=[Int:Float]()
        let start=DispatchTime.now().uptimeNanoseconds
        for i in 0..<300 {
            let t=Float(i)/60
            g.state.clock=1+t;g.sheetScene.elapsed=t
            g.state.yaw=t*1.68
            let on=Mix(g,ui)
            var dry=on;dry.fob=Plip.Field()
            for site in CairnSheets.sites {
                let n=site.id
                let at=CairnSheets.arrival(site,from:roof)
                try insist(on.fob.cars.due[n]==at && on.fob.cars.clear[n]>0 && on.fob.cars.does[n]==site.response.rawValue,"car \(n) out of sync")
                if on.fob.alarm>=at && wave[n]==nil {wave[n]=on.fob.alarm}
            }
            a.set(on);b.set(dry)
            for _ in 0..<800 {
                let v=a.sample(),delta=v-b.sample()
                peak=max(peak,abs(v).max())
                let q=Double(length_squared(delta))
                power+=q
                if i>=105 {tail+=q}
            }
        }
        let cost=Double(DispatchTime.now().uptimeNanoseconds-start)*1e-6
        try insist(peak<1 && power>1 && tail>0.1,"master peak \(peak), energy \(power), tail \(tail)")
        try insist(wave.count==29,"missing audible sources")
        g.sheetScene.removed=CairnSheets.sites[25].bit
        let f=Mix(g,ui).fob
        try insist(f.cars.clear[25]==0 && f.cars.clear[24]>0,"removed car")
        g.state.storey=nil;g.state.pos=LongStay.centre
        try insist(Mix(g,ui).fob.ducks.x>0,"mooring family")
        g.state.pos=V2.zero
        try insist(Mix(g,ui).fob.level==0,"out of range")
        print("PASS • 29 live source clocks • peak \(peak) • alarm energy \(power) • two complete mixes, 5 s rendered in \(cost) ms")
    }
}
