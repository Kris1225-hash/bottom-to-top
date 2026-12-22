import Foundation
import Metal
import simd
final class QA {
    let s:Session
    let opt:Options
    let out:URL
    var g:Game {s.game}
    var r:Renderer {s.composer.renderer}
    var captures=0
    var logText=""
    private var studies="shot,hour,rain,clock,ex,ey,ez,tx,ty,tz,fov,bank,shiftX,shiftY,precipitation\n"
    init(_ session:Session,_ o:Options){
        s=session;opt=o;out=o.out;s.game.automatic=false
        // Controlled stills and short, independently posed scenes.
        // Continuous drives and the window benchmark use moving fronts.
        if !o.has("--clip") && !o.has("--verify") &&
            ["--doo","--clyde","--penny","--gulls","--kite","--kite-proof","--home","--headland","--blues","--panels","--workshop","--lifts","--story","--doors","--cockpit","--wildlife","--lookbook","--gallery","--tour","--studio","--walking","--streetlights","--headlamps","--field","--album"].contains(where:o.has) {
            s.game.weather = .staged
        }
    }
    func log(_ msg:String){logText+=msg+"\n";print(msg);fflush(stdout)}
    func saveLog(_ path:String)throws{
        try logText.write(to:out.appendingPathComponent(path),atomically:true,encoding:.utf8)
        if opt.has("--match-views") && captures>0 {
            try studies.write(to:out.appendingPathComponent("cameras.csv"),atomically:true,encoding:.utf8)
        }
    }
    func frame(_ key:String="",sync:Bool=false,disableRT:Bool=false,save:Bool=true,skipBounce:Bool=false,omitLampShadows:Int=0,omitStreet:Bool=false,omitKite:Bool=false)throws->(Double,Double){
        let cb=try require(r.queue.makeCommandBuffer(),"no command buffer")
        r.phases?.mark(.prepare)
        let start=ProcessInfo.processInfo.systemUptime
        let flags=(disableRT ? 1:0) | (skipBounce ? 2:0) | ((omitLampShadows & 3)<<2) | (omitStreet ? 16:0) | ((omitKite || opt.has("--unshadowed-kite")) ? 32:0) | (opt.has("--unshadowed-stage") ? 64:0)
        try s.draw(cb,0,sync:sync,forceWidth:Int(opt.read("--width")),forceHeight:Int(opt.read("--height")),test:Float(flags))
        let cpu=(ProcessInfo.processInfo.systemUptime-start)*1000
        r.phases?.mark(.hud)
        cb.commit()
        r.phases?.mark(.submit)
        try waitForGPU(cb)
        r.phases?.mark(.wait)
        let gpu=(cb.gpuEndTime-cb.gpuStartTime)*1000
        if !key.isEmpty {
            let t=s.composer.frame
            if save {try writePNG(pixels(t),t.width,t.height,out.appendingPathComponent(key+".png"));captures+=1}
            log(String(format:"%-1@  %dx%d  %@  %d tris / %d RT tris / %d BLAS  %.3f ms CPU  %.3f ms GPU  %.1f MiB Metal",key,t.width,t.height,s.ui.preset.name,r.stats.triangles,r.stats.rtTriangles,r.stats.rtBLAS,cpu,gpu,Double(r.device.currentAllocatedSize)/1048576))
        }
        return (cpu,gpu)
    }
    func snap(_ name:String,_ rtOff:Bool=false)throws {
        if opt.has("--match-views") {
            let view=s.view,time=g.visible
            let eye=view.eye,t=view.target
            studies+="\(name),\(time.hours),\(time.wet),\(time.clock),\(eye.x),\(eye.y),\(eye.z),\(t.x),\(t.y),\(t.z),\(view.fov),\(view.bank),\(view.filmShift.x),\(view.filmShift.y),\(time.rain)\n"
        }
        _=try frame(name,sync:true,disableRT:rtOff)
    }
    func gallery()throws {
        s.ui.latest=nil;s.ui.hasSave=false;s.ui.quality=opt.int("--quality",1)
        log("Hard Shoulder FM • \(r.device.name) • RT from render \(r.device.supportsRaytracingFromRender) • ray pipeline \(r.ray != nil)")
        s.update(1/60);try snap("00-title")
        s.start();try snap("01-on-foot")
        let test=RoadTest(g)
        var lastMode=g.mode
        var drove=false
        for _ in 0..<270 {
            let i=test.tick(g)
            g.step(1/60,i)
            if g.state.driving != drove {s.camera.recenter(g);drove=g.state.driving}
            s.view=s.camera.update(g,1/60)
            if g.mode != lastMode && g.mode == .brief(0){try snap("02-job")}
            lastMode=g.mode
        }
        try snap("03-cornwall")
        if r.ray != nil {
            let prior=s.ui.quality
            s.ui.quality=3
            try snap("04-shadow-rays-off",true)
            let a=pixels(s.composer.frame)
            try snap("05-shadow-rays-on")
            let b=pixels(s.composer.frame)
            var changed=0,dark=0
            a.withUnsafeBytes{rawA in
                b.withUnsafeBytes{rawB in
                    let x=rawA.bindMemory(to:UInt8.self),y=rawB.bindMemory(to:UInt8.self)
                    for i in stride(from:1,to:a.count,by:4) {
                        let diff=Int(x[i])-Int(y[i])
                        if abs(diff)>8 {changed+=1}
                        if diff>8 {dark+=1}
                    }
                }
            }
            log("Same camera, frame, geometry, sun and shading. Metal triangle visibility enabled vs skipped: \(changed) pixels changed, \(dark) darkened (G > 8).")
            guard dark>1200 else {throw GameError.message("in-game secondary ray test failed")}
            s.ui.quality=prior
        }
        s.show(.help);try snap("06-controls")
        s.press("tab");try snap("06-pad")
        s.pollPad(PadSample(held:[.west]),1/60)
        guard !s.ui.padGuide else {throw GameError.message("Controller guide did not switch back")}
        s.pollPad(PadSample(kind:"DualSense"),1/60)
        s.pollPad(PadSample(kind:"DualSense",held:[.west]),1/60)
        guard s.ui.padGuide && s.ui.sony && s.ui.padActive && s.ui.hint("E","A")=="CROSS" else {throw GameError.message("DualSense prompts")}
        try snap("06-dualsense")
        s.pollPad(nil,1/60)
        s.ui.padGuide=false
        log(PadSample.read()==nil ? "No physical extended controller detected":"Extended controller detected")
        s.show(.play);s.openMap();try snap("07-atlas")
        s.show(.pause);try snap("08-pause")
        if !opt.has("--short") {
            s.show(.play)
            let checks:[(String,Float,Float)]=[("h6s",-62,16.8),("don",-101,17.15),("pass",-98,14.5),("kessock",-105,17),("head",-81,16.4),("h5s",-46,21)]
            for (idx,spot) in checks.enumerated() {
                let w=g.world
                let frame=w.sample(w.main,w.place(spot.0,spot.1).s)
                g.state.pos=frame.p;g.state.yaw=yawOf(frame.f);g.state.speed=17;g.state.job=nil;g.state.hours=spot.2
                g.resetScene();g.step(1/60,Control())
                s.camera.recenter(g);s.view=s.camera.update(g,1/60)
                try snap("\(idx+10)-"+spot.0)
            }
        }
        if !opt.has("--short") {
            // Exercise the same keyboard dispatch path as AppKit.
            s.start()
            g.state.pos=g.catalog.site("wire").p;g.refresh()
            s.press("e");s.press("e")
            g.state.pos=g.catalog.site("gridWest").p;g.refresh();s.camera.recenter(g);s.view=s.camera.update(g,1/60)
            s.press("e");s.update(1/60)
            guard g.mode == .relay else {throw GameError.message("Missing relay board")}
            try snap("18-relay")
            for k in ["e","w","q","s","d","e","e","s","a","e"] {s.press(k)}
            s.update(1/60);try snap("19-wired")
            s.press("space")
            guard g.state.job?.bits==1 && g.mode == .street else {throw GameError.message("Failed relay input dispatch")}
        }
        if !opt.has("--short") {
            s.start();let hour=g.state.hours,wet=g.state.wet
            s.press("p")
            for _ in 0..<5 {s.press("t")}
            s.press("r");s.press("r");s.held.insert("e");s.update(1/12);s.held.remove("e")
            guard g.visible.hours != hour,g.visible.wet==1,g.state.wet==wet,g.state.hours==hour,s.view.fov<0.82 else {
                throw GameError.message("Photo lighting or lens change failed")
            }
            try snap("20-photo")
            s.press("0");s.update(1/60)
            guard g.visible.wet==wet,g.visible.hours==hour else {throw GameError.message("Photo reset")}
            s.press("escape")
            guard g.displayed==nil,g.state.wet==wet,g.state.hours==hour else {throw GameError.message("Photo leaked into journey")}
            log("PASS • photo lens, rain, time, reset and journey isolation")
        }
        try padDrive()
        if r.ray != nil {try reflectProof()}
        try saveLog("gallery.txt")
    }

    // Same dispatch and fixed-step clock as the window. Drive it with
    // explicit virtual samples, independent of any physical controller.
    func padDrive()throws {
        s.start()
        func next(_ pad:PadSample=PadSample()) {s.pollPad(pad,1/60);s.update(1/60)}
        func tap(_ button:PadButton) {next(PadSample(held:[button]));next()}
        next()
        let target=g.state.parked[0].p
        for _ in 0..<240 where g.nearbyCar==nil {
            let desired=unit(target-g.state.pos)
            let facing=dir(s.camera.yaw)
            next(PadSample(left:V2(dot(right(facing),desired),dot(facing,desired))))
        }
        next(PadSample(kind:"DualSense"))
        try snap("14-pad-entry")
        tap(.north)
        guard g.state.car?.id==g.catalog.carID else {throw GameError.message("Gamepad vehicle entry failed")}
        for i in 0..<82 {next(PadSample(left:V2(i<20 ? -0.32:0,0),throttle:0.74))}
        let cruising=g.state.speed
        guard cruising>6 && g.state.yaw < -0.001 else {throw GameError.message("Analogue steering or throttle")}
        for _ in 0..<64 where g.state.speed>0.6 {next(PadSample(reverse:0.65))}
        guard g.state.speed<1.5 else {throw GameError.message("Trigger braking")}
        tap(.up)
        guard s.ui.page == .atlas else {throw GameError.message("Controller atlas")}
        tap(.east);tap(.view)
        guard s.ui.page == .photo else {throw GameError.message("Controller photo")}
        tap(.east);tap(.touch)
        guard s.ui.page == .atlas else {throw GameError.message("Touchpad atlas")}
        tap(.touch)
        guard s.ui.page == .play else {throw GameError.message("Touchpad close")}
        s.pollPad(nil,1/60)
        guard s.ui.page == .pause && s.pad.gas==0 else {throw GameError.message("Auto-pause on disconnect")}
        next();tap(.east);tap(.menu)
        guard s.ui.page == .pause else {throw GameError.message("Controller pause")}
        tap(.east);tap(.north)
        guard !g.state.driving && s.ui.page == .play else {throw GameError.message("Controller exit")}
        s.show(.pause)
        s.pollPad(nil,1/60)
        log("PASS • simulated pad walk, enter, analogue steer, drive, brake, atlas, photo, touchpad, disconnect, pause and exit")
    }

    func reflectProof() throws {
        s.show(.play);s.ui.quality=3;s.ui.showHUD=false;g.automatic=false
        func pair(_ name:String)throws {
            _=try frame(name+"-reflection-off",sync:true,skipBounce:true)
            let off=pixels(s.composer.frame)
            try snap(name+"-reflection-on")
            let on=pixels(s.composer.frame)
            var count=0,peak=0
            off.withUnsafeBytes {input in
                on.withUnsafeBytes {output in
                    let x=input.bindMemory(to:UInt8.self),y=output.bindMemory(to:UInt8.self)
                    for i in stride(from:0,to:x.count,by:4) {
                        let d=max(abs(Int(x[i])-Int(y[i])),abs(Int(x[i+1])-Int(y[i+1])),abs(Int(x[i+2])-Int(y[i+2])))
                        if d>8 {count+=1}
                        peak=max(peak,d)
                    }
                }
            }
            log("\(name) • shadow rays active in both frames • only closest-hit reflection rays toggled • \(count) pixels changed >8 in any RGB channel, peak delta \(peak)")
            guard count>480 else {throw GameError.message("Reflection A/B failed")}
        }
        // Fixed, fully streamed camera. The hull, cabins and deck cargo are
        // dynamic geometry in the final instance of the same acceleration structure.
        g.fresh()
        let start=g.catalog.site("belfast").p
        g.state.pos=start;g.state.parked[0].p=start
        g.toggleVehicle();g.action()
        guard var v=g.passage else {throw GameError.message("Belfast boat required for test")}
        g.passage?.elapsed=Passage.terminal
        g.advancePassage(v.plan.duration*0.21)
        v=g.passage!
        let f=v.direction,side=right(f)
        s.view=Viewpoint(eye:v3(v.boat+f*19-side*26,4.26),target:v3(v.boat,1.37),fov:0.84)
        try pair("16-ferry")
        g.fresh()
        let m=g.world.place("truron",56,-2.0)
        g.state.pos=m.p;g.state.parked[0].p=m.p;g.state.parked[0].yaw=yawOf(m.f)
        g.toggleVehicle()
        g.state.hours=16.94;g.state.wet=0.94;g.step(1/60,Control())
        s.view=Viewpoint(eye:g.world.groundPoint(m.p-m.f*8+right(m.f)*2.94,1.22),target:g.world.groundPoint(m.p+m.f*2.4,1.43),fov:0.78)
        try pair("17-wet-road")
    }
}
