import Foundation
import Metal
import simd

extension QA {
    // Continuous shot clock including the awkward moment getting into the car.
    // All cuts are cameras. The pursuit still runs during every one.
    func controlRoom()throws {
        s.start()
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.ui.showHUD=true;s.ui.audio=true
        let pilot=RoadTest.openChannel(g,"newport",7,44,2.1)
        s.camera.recenter(g)
        for _ in 0..<9 where g.state.station != PoliceBand.dial {s.press("t")}
        guard g.state.station==8 else {throw GameError.message("No receiver at position 8")}
        let title="Open channel"
        let writer=opt.has("--clip") ? try ReelWriter(self,title):nil
        let dt:Float=1/60
        log("Hard Shoulder FM • "+title+" • "+r.device.name+" • "+s.ui.preset.name)
        log("Newport to the M1 • initial traffic car at rest • T, F, steering, accelerator, horn and brake • 60 Hz")
        let stills=[0:"01-away",40:"02-doors",197:"03-back",295:"04-backup",432:"05-thistle",571:"06-gap",
                    733:"07-kite",945:"08-wrong-car",1374:"09-sheds",1698:"10-nettle",2152:"11-clicks",2320:"12-dandelion",2490:"13-burdock"]
        var level=0,air=0,blocked=false,drivers=0,head=0,units=Set<String>()
        var last="",previous=0,count=0
        var frame=0
        var path:Float=0
        // Give the camera a moment to find Jo beside the other driver.
        // Hold the shot only, with the simulation paused before the first action.
        if let writer {
            let car=g.traffic[0],a=dir(car.yaw),p=car.p
            for i in 0..<76 {
                let f=Float(i)/75
                s.ui.seconds+=dt
                s.view=Viewpoint(eye:g.world.groundPoint(p-right(a)*(5.3-0.7*f)+a*3.6,1.43+0.24*f),
                                 target:g.world.groundPoint(p-right(a)*0.66,1.20),fov:0.63)
                try writer.push(self,i==0)
            }
        }
        for _ in 0..<2780 {
            try autoreleasepool {
                let old=g.state.pos
                let input=pilot.tick(g)
                g.step(dt,input)
                s.ui.seconds+=dt
                let run=g.state
                if frame>0 {path+=distance(run.pos,old)}
                level=max(level,run.law.level)
                if run.law.getaway?.kite != nil {air+=1}
                if run.law.getaway?.roadblock != nil {blocked=true}
                drivers=max(drivers,g.displacedDrivers.count)
                if g.band.serial != head,let text=g.dispatchLine {
                    head=g.band.serial
                    units.insert(text.voice)
                    log(String(format:"%5.2fs  ",Float(writer?.ticks ?? frame)/60)+text.name+"  /  "+text.words)
                }
                let mode:Int
                switch frame {
                case 132..<257:mode=1
                case 463..<645:mode=2
                case 683..<858:mode=3
                case 1246..<1373:mode=1
                case 1494..<1695:mode=2
                default:mode=0
                }
                if previous != mode {s.camera.recenter(g)}
                s.camera.cam=mode==2 ? 3:0;s.camera.back=mode==1
                s.view=s.camera.update(g,dt)
                if mode==3,let craft=g.observer {
                    let facing=dir(craft.yaw),v=v3(facing),side=v3(right(facing))
                    s.view=Viewpoint(eye:craft.base+side*15.5+v*8+up*5.1,
                                     target:craft.base-v*1.5+up*1.8,fov:0.59)
                }
                let label="camera \(mode)"
                if let writer {try writer.push(self,last != label)}
                else if let name=stills[frame] {try snap(name);count+=1}
                last=label;previous=mode
                frame+=1
            }
            if pilot.issue != nil || g.mode != .street {break}
        }
        try writer?.close()
        log("\(frame) ticks • \(Int(path)) m • displaced \(drivers) • heat \(level) • roadblock \(blocked) • Kite \(air) ticks • \(g.state.escapes) escapes • \(g.state.contacts) contacts • \(units.sorted().joined(separator:", "))")
        if let writer {log("\(writer.count) frames at \(writer.fps) fps • 48 kHz stereo")}
        if let why=pilot.issue {log(why)}
        let good=pilot.issue==nil && frame==2780 && level==3 && drivers==1 && air>600 && blocked &&
            g.state.contacts==0 && g.state.escapes==1 && g.state.law.level==0 && g.state.policeLog?.heard.contains("saga/1")==true &&
            g.state.story?.tape.last?.lines.count==4 && units.count==5 && (writer != nil || count==stills.count)
        log(good ? "PASS • continuous pursuit and first after-hours conversation":"FAIL • check pursuit or scanner continuity")
        try saveLog("control.txt")
        if !good {throw GameError.message("Incomplete open channel pursuit")}
    }
}
