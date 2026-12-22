import Foundation
import simd

extension QA {
    /// Continuous throttle, collision, suspension, persistence and hinge motion.
    /// Then visit a separate walking fixture with the very same newspaper record.
    func knockdown()throws {
        s.start()
        g.fresh()
        g.automatic=false
        let quality=opt.int("--quality",3)
        guard quality<3 || r.ray != nil else {throw GameError.message("Lamp drop needs RT")}
        s.ui.quality=clamp(quality,0,3)
        s.ui.showHUD=false
        let target=V2(5753.1,8594.18)
        guard let pole=g.catalog.breakawayPoles.values.first(where:{distance($0.p,target)<0.025}) else {
            throw GameError.message("H6 lamp not installed")
        }
        let p=pole.p,id=pole.poleID,dt:Float=1/60
        let start=p-V2(0,12.1)
        let hinge=v3(p,max(g.catalog.contactY(p),g.catalog.groundMesh(p)))
        func stage() {
            g.crowdClock=2400;g.traffic=[];g.people=[];g.routeEnabled=false;g.showIntro=0
            g.weather = .staged;g.overrideHour=23.33
            g.noticeClock=0;g.regionClock=0;g.displayed=nil
        }
        stage()
        g.state.hours=23.33;g.state.wet=0.487;g.state.precipitation=0
        g.enter(Parked(id:94101,p:start,yaw:0,model:.hatch,color:0x956641))
        g.refresh()
        func look() {s.view=Viewpoint(eye:hinge+V3(8.37,2.08,-2.30),target:hinge+V3(0,2.97,0.15),fov:0.99)}
        func take(_ name:String,_ eye:V3?=nil,_ target:V3=V3(0,1.2,0),_ lens:Float=0.75)throws {
            look()
            if let eye {s.view=Viewpoint(eye:hinge+eye,target:hinge+target,fov:lens)}
            try autoreleasepool{try snap("lamp-"+name)}
            look()
        }
        func check(_ value:Bool,_ label:String)throws {
            guard value else {throw GameError.message("Blackout • "+label)}
            log("ok  "+label)
        }
        look()
        let measure=opt.has("--fall-bench")
        var cpu=[Double](),gpu=[Double]()
        func draw()throws {
            if !measure {return}
            let t=try autoreleasepool{try frame(sync:false,save:false)}
            cpu.append(t.0);gpu.append(t.1)
        }
        func advance(_ control:Control)throws {
            g.step(dt,control);g.displayed=nil
            try draw()
        }
        try take("upright")
        for _ in 0..<8 where measure {try draw()}
        cpu.removeAll(keepingCapacity:true);gpu.removeAll(keepingCapacity:true)
        let foot=V3(2.67,0.47,1.23)
        var peak:Float=0
        for _ in 0..<244 where g.state.lampFalls==nil {
            peak=max(g.state.speed,peak)
            try advance(Control(gas:1))
        }
        log("speed before contact \(peak) m/s, contacts \(g.state.contacts)")
        try check(g.state.lampFalls?[id] != nil && g.state.contacts==1 && !g.roadLampOn(pole),
                  "the actual bumper hit turns the light out once")
        try check(g.state.law.level==1 && g.state.papers?.news.contains("street/blackout")==true,
                  "powered night hit raises the alarm and publishes the story")
        try take("strike")
        for i in 1...132 {
            try advance(Control(brake:true))
            if i==5 {try take("flash",foot,V3(0,0.49,-0.59),0.53)}
            if i==41 {try take("scoop",V3(6.77,1.9,3.97),V3(0,1.83,0.35),0.81)}
            if [24,42,54,64,132].contains(i) {try take("frame-\(i)")}
            if i==24 && !measure {
                let physical=g.state.lampFalls
                let time=g.state.clock
                try g.saves.save(g.state,nil)
                g.fresh()
                g.restore(try g.saves.load());stage()
                try check(physical==g.state.lampFalls && g.state.clock==time && !g.roadLampOn(pole),
                          "load reproduces the 400 ms hinge position and unlit lens")
                try take("resume")
            }
        }
        try take("asphalt",V3(3.091,1.86,8.9),V3(0,0.79,3.8),0.82)
        let contacts=g.state.contacts
        for _ in 0..<164 {try advance(Control(gas:0.52))}
        try check(g.state.contacts==contacts && g.state.pos.y-p.y>3.87,"drive past the same lamp without a ghost collision")
        try take("depart")
        if measure {
            log("frames \(cpu.count), \(s.composer.frame.width)×\(s.composer.frame.height), \(s.ui.preset.name) on \(r.device.name)")
            log("CPU "+describe(cpu))
            log("GPU "+describe(gpu))
            log("serial "+describe(zip(cpu,gpu).map(+)))
            log("end footprint \(footprint()/1048576) MiB, Metal \(r.device.currentAllocatedSize/1048576) MiB")
        }
        let copy=g.state.papers
        try check(copy?.news.contains("street/blackout")==true,"the eyewitness account survived the drive")
        let issue=try require(g.catalog.paperPlaces.first{$0.id==401},"Missing the Centre kiosk")
        g.fresh();stage();g.state.papers=copy
        g.state.pos=issue.stand;g.state.yaw=angle(issue.yaw+pi);g.state.hours=8.38;g.overrideHour=8.38
        g.refresh();s.camera.recenter(g);s.ui.showHUD=true
        for _ in 0..<3 {s.update(1.0/60.0)}
        s.press("e")
        for _ in 0..<70 {s.update(1.0/60.0)}
        try check(g.reader?.issue.lead=="street/blackout","fresh morning edition prints the lamp story")
        try snap("lamp-headline")
        log("PASS • H6 blackout • \(captures) pictures")
        try saveLog("knockdown.txt")
    }
}
