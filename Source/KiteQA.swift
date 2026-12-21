import Foundation
import Metal
import simd

extension QA {
    // Survey marks in the road's own coordinates. Retain the exact camera,
    // wetness, time and positions of the cars from the pre-flight build.
    func kiteStudy()throws {
        s.start();g.automatic=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        g.fresh();g.traffic=[];g.state.parked=[];g.people=[];g.showIntro=0
        g.routeEnabled=false;s.ui.showHUD=false
        let w=g.world
        var mark=w.place("truron",56,-2.04)
        var origin=V3.zero,angle:Float=0,core=Basis(.zero)
        func road(_ lateral:Float,_ along:Float,_ height:Float)->V3 {
            let p=mark.p+right(mark.f)*lateral+mark.f*along
            return v3(p,g.catalog.contactY(p)+height)
        }
        func set(_ key:String,_ at:Float,_ hour:Float,_ wet:Float,_ clock:Float) {
            mark=w.place(key,at,-2.04)
            let yaw=yawOf(mark.f)
            if !g.state.driving {g.enter(Parked(id:0,p:mark.p,yaw:yaw,model:.hatch,color:Vehicle.hatch.paint))}
            g.state.pos=mark.p;g.state.car?.p=mark.p;g.state.car?.yaw=yaw;g.state.yaw=yaw
            g.state.hours=hour;g.state.wet=wet;g.state.precipitation=wet*0.27
            g.state.speed=10;g.state.clock=clock;g.state.law=Law()
            g.wanted(3,"Control")
            g.state.law.cops=[Police(p:xz(road(3.12,28.61,0)),yaw:yaw+pi-0.24,speed:4.6),
                              Police(p:xz(road(1.3,-16.04,0)),yaw:yaw+0.05,speed:12.2)]
            g.state.law.seen=true;g.noticeClock=0;g.regionClock=0;g.refresh()
        }
        func position(_ x:Float,_ z:Float,_ y:Float,_ heading:Float,_ pitch:Float,_ roll:Float,_ aim:V2) {
            origin=road(0,0,0)+v3(right(mark.f)*x+mark.f*z,y)
            angle=yawOf(mark.f)+heading
            core=Basis(origin,angle,pitch,roll)
            let craft=Kite(base:origin,velocity:v3(dir(angle)*18),yaw:angle,
                                          pitch:pitch,roll:roll,focus:road(aim.x,aim.y,0),age:g.state.clock)
            g.state.law.getaway?.kite=craft
        }
        func view(_ name:String,_ eye:V3,_ target:V3,_ lens:Float)throws {
            s.view=Viewpoint(eye:eye,target:target,fov:lens)
            try snap(name)
        }
        func look(_ name:String,_ eye:V3,_ focus:V3,_ lens:Float)throws {
            try view(name,core.at(eye),core.at(focus),lens)
        }
        log("Hard Shoulder FM • Kite • \(r.device.name) • \(s.ui.preset.name) • controlled camera study")
        if opt.has("--kite-proof") {
            guard s.ui.quality==3,r.ray != nil,!opt.has("--unshadowed-kite") else {
                throw GameError.message("Kite proof requires the Metal RT preset and both shadow states")
            }
            // In each pair neither the camera nor the simulation advances a tick.
            // Keep the pool, scatter, shafts, streetlights and all other rays.
            func compare(_ tag:String,_ eye:V3,_ point:V3,_ lens:Float)throws {
                s.view=Viewpoint(eye:eye,target:point,fov:lens)
                _=try frame("",sync:true,save:false)
                _=try frame(tag+"-open",sync:true,omitKite:true)
                let open=pixels(s.composer.frame)
                _=try frame(tag+"-traced",sync:true)
                let lit=pixels(s.composer.frame)
                _=try frame("",sync:true,save:false)
                let repeated=pixels(s.composer.frame)
                var count=0,peak=0,less=0,jitter=0
                open.withUnsafeBytes { input in
                    lit.withUnsafeBytes { output in
                        repeated.withUnsafeBytes { other in
                            let x=input.bindMemory(to:UInt8.self),y=output.bindMemory(to:UInt8.self),z=other.bindMemory(to:UInt8.self)
                            for i in stride(from:0,to:x.count,by:4) {
                                var drop=0,change=0,difference=0
                                for channel in i..<(i+3) {
                                    let delta=Int(x[channel])-Int(y[channel])
                                    drop=max(drop,delta)
                                    change=max(change,abs(delta))
                                    difference=max(difference,abs(Int(y[channel])-Int(z[channel])))
                                }
                                if difference>8 {jitter+=1}
                                peak=max(peak,change)
                                if change>8 {count+=1}
                                if drop>8 {less+=1}
                            }
                        }
                    }
                }
                log("\(tag) • only bit 32 toggled • \(count) pixels >8 • \(less) darker • peak \(peak) • repeat >8 \(jitter)")
                guard less>300 && less*10>=count*9 && jitter<12 else {throw GameError.message("Kite ray test did not isolate the beam shadow")}
            }
            set("truron",56,23.48,0.31,93.034)
            g.state.law.cops=[]
            position(-31,9,34,pi*0.50,0.08,0.12,V2(0,0))
            try compare("01-midge",road(7,-5,6.72),road(0.65,0.15,0.44),0.71)
            position(30,6,35,-pi*0.42,-0.06,0.21,V2(-0.93,0))
            try compare("02-port",road(-5.9,-3.51,4.5),road(-0.65,0.11,0.45),0.77)
            g.state.law.getaway?.kite=nil
            _=try frame("03-empty-open",sync:true,omitKite:true)
            let off=pixels(s.composer.frame)
            _=try frame("03-empty-traced",sync:true)
            guard off==pixels(s.composer.frame) else {throw GameError.message("Inactive light changed the frame")}
            log("PASS • two beam directions • no camera motion • no change with Kite away")
            try saveLog("kite-proof.txt")
            return
        }
        set("truron",56,15.5,0.44,98.333)
        position(-10,52,39,2.7,-0.11,0.154,V2(0,4.2))
        try look("01-dart",V3(8.02,0.3,8.5),V3(0,1.68,-0.7),0.563)
        try look("02-chin",V3(-3.85,-3.05,4.97),V3(0,1.02,0.59),0.616)
        try look("03-tail",V3(-7.83,3.13,-10.4),V3(0,1.7,-2.15),0.674)
        try look("04-belly",V3(-1.35,-9.1,0.95),V3(0.16,0.23,-0.45),0.87)
        try look("05-glass",V3(2.58,1.06,4.32),V3(0,1.51,1.9),0.63)
        try look("06-side",V3(9.6,2.06,0.61),V3(0,1.5,-1.53),0.699)
        try look("07-spires",V3(-6.34,7.4,10.29),V3(0,0.83,-0.7),0.658)
        set("truron",56,22.68,0.97,98.555)
        position(-6.8,58,37,pi-0.52,-0.094,-0.2,V2(2.1,10.8))
        try view("08-watch",road(-1,-6,1.23),road(-0.5,39,11.8),0.975)
        try view("09-road",road(-1.3,-5,1.85),road(0,14,1.35),0.91)
        try view("10-pool",road(0,-8,16),road(0,9,0.2),1.073)
        set("h5n",71,23.44,0.92,76.11)
        position(11,49,42,pi+0.37,0.028,0.089,V2(-2,15))
        try view("11-grid",road(-2,-16,1.21),road(3,28,13),1.013)
        try view("12-lantern",road(-5,-1,2.74),origin+V3(0,1.5,0),0.271)
        set("aviemore",53,9.13,0.18,81.234)
        position(-10,79,43,pi-1.14,-0.06,0.24,V2(0,27.1))
        try view("13-a9",road(1,-9,1.34),road(-3,56,14.1),0.829)
        try look("14-homeward",V3(9.3,6.5,-7.8),V3(0.6,1.1,-1.2),0.66)
        guard captures==14 else {throw GameError.message("Missing Kite study")}
        log("PASS • fourteen locked views")
        try saveLog("kite.txt")
    }
}
