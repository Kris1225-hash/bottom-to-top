import Foundation
import Metal
import simd

extension QA {
    // Staged sight lines, independent of traffic and the pursuit pilot.
    // Use the same world coordinates, light and camera to compare liveries.
    func blueLights()throws {
        s.start();g.automatic=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        let spot=g.world.place("truron",56,-2.04)
        let f=spot.f,x=right(f),yaw=yawOf(f)
        func pt(_ dx:Float,_ z:Float)->V2 {spot.p+dx*x+z*f}
        func eye(_ dx:Float,_ z:Float,_ h:Float)->V3 {
            let p=pt(dx,z)
            return v3(p,g.catalog.contactY(p)+h)
        }
        func camera(_ n:Int) {
            s.camera.cam=n;s.camera.recenter(g)
            s.view=s.camera.update(g,1/60)
        }
        func camera(_ from:V3,_ to:V3,_ lens:Float) {s.view=Viewpoint(eye:from,target:to,fov:lens)}
        g.fresh();g.state.parked=[]
        g.enter(Parked(id:0,p:spot.p,yaw:yaw,model:.hatch,color:Vehicle.hatch.paint))
        g.state.hours=16.94;g.state.wet=0.92;g.state.precipitation=0.14
        g.state.speed=11;g.wanted(1,"Plate match")
        g.state.law.cops=[Police(p:pt(3.32,8.91),yaw:yaw+pi+0.23,speed:9)]
        g.state.law.seen=true;g.state.clock=0.02
        g.traffic=[];g.people=[];g.showIntro=0;g.noticeClock=0;g.routeEnabled=false
        log("Hard Shoulder FM • patrol visibility • "+r.device.name+" • "+s.ui.preset.name)
        log("Fixed wet Truro, daylight and night • one or two units • rear and forward views")
        camera(0);try snap("01-truro")
        camera(3);try snap("02-dash")
        s.ui.showHUD=false
        camera(eye(4.25,0.74,1.45),eye(3.27,8.55,1.12),0.59);try snap("03-grille")
        camera(eye(-3.55,5.56,1.29),eye(3.32,8.91,1.02),0.59);try snap("04-side")
        camera(eye(0.26,16.61,1.66),eye(3.32,9.64,1.10),0.61);try snap("05-tail")
        g.state.clock=0.195;g.state.hours=22.19
        camera(eye(-1.65,1.69,1.34),eye(3.27,7.12,1.17),0.81)
        try snap("06-wet")
        s.ui.showHUD=true
        camera(0);try snap("07-oncoming")
        g.state.law.level=2
        g.state.law.cops.append(Police(p:pt(0.9,-9.56),yaw:yaw-0.1,speed:18))
        camera(3);try snap("08-mirror")
        g.state.law.cops[0].p=pt(2.15,35.4)
        camera(0);try snap("09-gap")
        g.state.law.cops[0].p=pt(0.57,2.95)
        g.state.law.cops[1].p=pt(0.39,-3.05)
        try snap("10-box")
        guard captures==10 else {throw GameError.message("Missing patrol views")}
        log("PASS • ten matched views")
        try saveLog("blues.txt")
    }
}
