import Foundation
import simd

enum LotGullTests {
    static func check(_ condition:Bool,_ label:String)throws {
        if !condition {throw GameError.message("Lot 47 gulls • "+label)}
    }

    static func flight()throws {
        let dt:Float=1/60
        var flock=LotGulls()
        var van=LotGulls.Input(position:V3(1380,56,17351),yaw:0.17)
        var last:LotGulls.Call?
        var elapsed:Float=0,lastCallTime:Float=0
        func tick(_ fish:Int=0,_ jolt:Float=0)throws {
            van.fish=fish;van.jolt=jolt
            van.position+=van.velocity*dt
            elapsed+=dt
            if let sound=flock.step(dt,van) {
                try check(sound.gain>0 && sound.gain<1,"call gain")
                if let last {
                    try check(sound.serial==last.serial+1 && elapsed-lastCallTime>0.88,"call cadence")
                }
                last=sound;lastCallTime=elapsed
            }
            try check(flock.valid && flock.count<=LotGulls.capacity,"state invariant")
        }
        try tick()
        try check(flock.samples().first?.spot == .roof && flock.samples().first?.standing==true,"single rooftop arrival")
        for _ in 0..<420 {try tick()}
        try check(flock.count==1 && flock.exposure==0,"stationary start stays quiet")

        van.speed=6
        for _ in 0..<105 {try tick()}
        van.speed=0
        for _ in 0..<300 {try tick()}
        try check(flock.count==2 && flock.exposure>0,"one bird per genuine stop")

        try tick(0,0.8)
        for _ in 0..<160 {try tick(0,0.8)}
        try check(flock.count==3,"a sustained jolt only recruits once")

        // Both mirrors and the bonnet are earned in order; an unopened
        // passenger pane cannot be entered even at full pressure.
        var touched=[LotGulls.Spot]()
        try tick(Int.max)
        for _ in 0..<1600 {
            try tick()
            for b in flock.samples() where b.standing {
                if let spot=b.spot,!touched.contains(spot) {touched.append(spot)}
            }
        }
        try check(flock.count==LotGulls.capacity && flock.exposure==1,"fish queue cap and exposure")
        try check(touched.contains(.leftMirror) && touched.contains(.rightMirror) && touched.contains(.bonnet),"all outside perches")
        try check(!touched.contains(.dash) && !flock.usesWindow,"closed pane")

        van.windowOpen=true
        var dashFrames=0,heard=false,inside:LotGulls?
        for _ in 0..<900 {
            try tick()
            if flock.samples().contains(where:{$0.spot == .dash && $0.standing}) {
                dashFrames+=1
                if inside==nil {inside=flock}
                try check(flock.usesWindow,"inside bird holds the window")
            }
            if flock.call?.kind == .cabin {heard=true}
        }
        try check((70...110).contains(dashFrames) && heard && !flock.usesWindow,"one brief cab visit and its call")

        let encoder=JSONEncoder()
        encoder.outputFormatting=[.sortedKeys]
        guard var original=inside else {throw GameError.message("Lot 47 gulls • no saved cab pose")}
        let bytes=try encoder.encode(original)
        var restored=try JSONDecoder().decode(LotGulls.self,from:bytes)
        try check(restored.usesWindow,"reload in cabin")
        var input=van
        for frame in 0..<650 {
            input.yaw=0.23*sin(Float(frame)*0.012)
            input.speed=min(21,Float(frame)/16)
            input.slide=2*sin(Float(frame)*0.033)
            input.position+=input.velocity*dt
            input.horn=(122..<128).contains(frame)
            input.fish=frame==222 ? 2:0
            let a=original.step(dt,input),b=restored.step(dt,input)
            try check(a==b,"reloaded sound at frame \(frame)")
            if frame%11==0 {
                let before=try encoder.encode(original),after=try encoder.encode(restored)
                try check(before==after,"reloaded flock at frame \(frame)")
            }
        }
        var malformed=try JSONSerialization.jsonObject(with:bytes) as! [String:Any]
        malformed["pending"]=LotGulls.capacity+1
        let invalid=try JSONSerialization.data(withJSONObject:malformed)
        try check((try? JSONDecoder().decode(LotGulls.self,from:invalid))==nil,"bad save cap rejected")

        var brakeDemo=LotGulls()
        var braking=LotGulls.Input(position:van.position,yaw:van.yaw)
        for frame in 0..<62 {
            braking.speed=min(9,Float(frame)*0.15)
            braking.position+=braking.velocity*dt
            brakeDemo.step(dt,braking)
        }
        try check(brakeDemo.samples().contains{$0.standing},"clean roll keeps the roof gull")
        braking.brake=true
        for frame in 0..<18 {
            braking.speed=9-Float(frame)*0.11
            braking.position+=braking.velocity*dt
            brakeDemo.step(dt,braking)
        }
        try check(!brakeDemo.samples().contains{$0.standing} && brakeDemo.count==1,"real brake launch")

        van.horn=true
        for _ in 0..<70 {try tick()}
        try check(!flock.samples().contains{$0.standing},"horn clears all perches")
        try check(flock.count==LotGulls.capacity,"horn only scares the flock")
        van.horn=false;van.speed=12;van.brake=true
        for _ in 0..<40 {try tick()}
        try check(!flock.samples().contains{$0.standing},"brake holds off landing")
        van.brake=false;van.speed=24
        var maximumSpeed:Float=0,tracking:Float=0,departing:Float=0
        var previous=[UInt32:V3]()
        for frame in 0..<2340 {
            van.yaw=0.66*sin(Float(frame)*0.009)
            van.slide=1.38*sin(Float(frame)*0.02)
            van.position.y=56+2.30*sin(Float(frame)*0.006)
            van.pitch=0.15*sin(Float(frame)*0.009)
            van.roll=0.095*cos(Float(frame)*0.011)
            try tick()
            var next=[UInt32:V3]()
            for bird in flock.samples() {
                let r=bird.p+(bird.standing ? up*0.216*bird.size:.zero)
                let p=bird.local ? van.world(r):r
                if let old=previous[bird.id] {maximumSpeed=max(maximumSpeed,distance(p,old)/dt)}
                next[bird.id]=p
                let d=distance(p,van.position)
                if bird.departing {departing=max(departing,d)} else {tracking=max(tracking,d)}
                try check(p.y>van.position.y+0.9,"turn/crest height")
            }
            previous=next
        }
        try check(tracking<29 && departing<104,"tracking and departure envelopes")
        try check(maximumSpeed<53 && flock.count==1 && flock.exposure==0,"clean drive sheds a flock smoothly")
        print("Lot 47 flight envelopes • \(tracking) m pursuing • \(departing) m departing • \(maximumSpeed) m/s peak")

        van.mode = .quiet;van.speed=0
        for _ in 0..<330 {
            try tick(3,0.99)
            try check(flock.exposure==0,"quiet exposure")
        }
        try check(flock.count==0 && !flock.usesWindow,"quiet allows the scene")
        van.mode = .leave
        try tick(Int.max)
        try check(flock.count==0 && flock.samples().isEmpty,"departure")
        print("Lot 47 flight • passive stop, jolt, all five perches, save continuation, horn, brake, calm and quiet")
    }
}
