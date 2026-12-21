import Foundation
import Metal
import simd

extension QA {
    // Start beside the rack and use only controller input to ride.
    // The inset camera studies leave the physics and saved position alone.
    func bicycleCheck()throws {
        s.start();g.automatic=false
        let side:Float=opt.has("--right") ? 1:-1
        g.state.pos=Bicycle.depot+V2(side*(side<0 ? 1:0.818),0);g.state.yaw = -side*pi/2
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        g.resetScene();g.showIntro=0;g.weather = .staged
        let night=opt.has("--night")
        g.overrideHour=night ? 21.65:14.85
        g.state.hours=g.overrideHour!;g.state.wet=night ? 0.66:0;g.state.precipitation=g.state.wet
        g.refresh();s.camera.recenter(g);s.view=s.camera.update(g,1/60)
        var ticks=0,frames=0,events=[Sound]()
        let every=opt.has("--every")
        g.sound={events.append($0)};g.event={self.log($0)}
        defer{g.sound=nil;g.event=nil}
        func expect(_ ok:Bool,_ msg:String)throws {
            if !ok {throw GameError.message("Freehub • \(msg) at \(g.state.pos) speed \(g.state.speed), tick \(ticks)")}
        }
        func tick(_ gas:Float=0,_ buttons:Set<PadButton>=[],_ steering:Float=0)throws {
            let pad=PadSample(kind:"DualSense",left:V2(steering,0),throttle:max(0,gas),reverse:max(0,-gas),held:buttons)
            s.pollPad(pad,1/60);s.update(1/60)
            ticks+=1
            if every || ticks%12==1 {_=try frame(sync:frames==0);frames+=1}
        }
        var positions="shot,hour,rain,clock,ex,ey,ez,tx,ty,tz,fov\n"
        func study(_ name:String,_ eye:V3,_ target:V3,_ fov:Float=0.72)throws {
            let view=s.view,ui=s.ui.showHUD
            let root=Basis(v3(g.state.pos,g.catalog.contactY(g.state.pos)),g.state.yaw)
            s.view=Viewpoint(eye:root.at(eye),target:root.at(target),fov:fov)
            s.ui.showHUD=false
            let a=s.view.eye,b=s.view.target,live=g.state
            positions+="\(name),\(live.hours),\(live.wet),\(live.clock),\(a.x),\(a.y),\(a.z),\(b.x),\(b.y),\(b.z),\(fov)\n"
            try snap(name)
            s.view=view;s.ui.showHUD=ui
        }
        for _ in 0..<5 {try tick()}
        try expect(g.bikeInReach && !g.state.motoring,"stand")
        try snap("00-rack")
        try tick(0,[.north]);try tick()
        try expect(g.state.cycling && g.state.plover.stand==nil && g.mounting?.side==side,"mount")
        var step=0
        func steady(_ prefix:String)throws {
            step=0
            while let change=g.mounting,step<120 {
                let t=change.seated
                if opt.has("--step"),prefix=="mount",step%5==1 {
                    let key=String(format:"%02d",step)
                    try study("mount-"+key,V3(-2.34,1.29,-2.18),V3(-0.18,0.94,-0.15),0.69)
                    if change.seated>0.09 && change.seated<0.904 {
                        try study("swing-"+key,V3(-3.44,1.01,-0.361),V3(0,0.98,-0.24),0.617)
                    }
                    try snap("follow-"+key)
                }
                try expect(s.view.eye.x.isFinite && s.view.target.y.isFinite && (0...1).contains(t),"camera while mounting")
                try tick()
                step+=1
            }
            try expect(g.mounting==nil && step>50,"settle on both sides")
        }
        try steady("mount")
        try study("01-fit",V3(-3.3,1.18,-0.37),V3(0,0.91,0),0.684)
        try study("02-sleeves",V3(-0.99,1.54,1.96),V3(0,1.25,0.13),0.594)
        try study("03-saddle",V3(-1.08,1.23,-1.86),V3(0,0.85,-0.21))
        try study("09-cuff",V3(-0.67,1.32,0.97),V3(-0.32,1.07,0.34),0.564)
        try study("10-prop",V3(-1.49,0.32,-0.61),V3(-0.11,0.35,-0.12),0.637)
        try study("11-lid",V3(0.59,1.69,-0.91),V3(-0.27,1.62,0.092),0.438)
        try tick(1,[.l1])
        for _ in 0..<48 {try tick(1,[.r1])}
        try expect(events.contains(.cycleBell) && g.state.speed>3 && g.state.plover.energy<1,"sprint and bell")
        try snap("04-rolling")
        try study("12-speed",V3(-0.93,1.32,1.76),V3(0,1.23,0.183),0.59)
        try study("13-right",V3(0.819,1.44,0.913),V3(0.274,1.135,0.41),0.46)
        try study("05-pedals",V3(-1.4,0.55,-0.71),V3(0,0.42,-0.07),0.647)
        try study("06-moving",V3(-2.31,1.37,2.47),V3(0,0.89,-0.09),0.673)
        try study("07-aft",V3(0.31,1.47,-3.22),V3(0,0.98,0),0.734)
        let run=g.state
        g.store()
        for _ in 0..<27 {try tick()}
        try expect(g.state.plover.crank==run.plover.crank && g.state.plover.wheel != run.plover.wheel,"freewheel")
        g.load();s.lastPose=nil
        try expect(g.state.cycling && g.state.pos==run.pos && g.state.plover.odometer==run.plover.odometer,"moving reload")
        try tick(0,[.north]);try expect(g.state.cycling,"high speed dismount rejected")
        for _ in 0..<40 {try tick(0,[.west])}
        try expect(g.state.speed==0,"brakes")
        try tick(0,[.north]);try tick()
        try expect(!g.state.motoring && g.bikeInReach && g.state.contacts==0,"park and reach")
        try steady("park")
        g.store()
        let parked=g.state.plover.stand
        try tick(0,[.north]);try tick()
        try expect(g.state.cycling,"remount")
        for _ in 0..<40 {try tick(1,[.r1])}
        try expect(g.mounting==nil && g.state.cycling && g.state.speed>2.2,"quick start")
        g.load();s.lastPose=nil
        try expect(g.mounting==nil && !g.state.cycling && parked==g.state.plover.stand,"parked reload")
        for _ in 0..<25 {try tick()}
        try snap("08-parked")
        log("PASS • simulated DualSense • \(ticks) ticks • \(frames) motion frames • moving and parked reload • \(g.state.contacts) contacts")
        try positions.write(to:out.appendingPathComponent("cameras.csv"),atomically:true,encoding:.utf8)
        try saveLog("plover.txt")
    }
}
