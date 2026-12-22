import Foundation
import simd

extension QA {
    func arcade()throws {
        s.start();g.automatic=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.ui.showHUD=false
        g.fresh();g.routeEnabled=false;g.showIntro=0;g.crowdClock=300
        g.state.pos=PennyBank.meet;g.state.hours=17.95;g.state.clock=21.3;g.state.wet=0.7
        g.state.precipitation=0;g.traffic=[];g.people=[];g.noticeClock=0;g.regionClock=0
        g.state.yaw=PennyBank.yaw+pi;g.refresh()
        func pose(_ name:String,_ eye:V3,_ aim:V3,_ fov:Float)throws {
            s.view=PennyBank.view(eye,aim,fov);try snap(name)
        }
        log("Hard Shoulder FM • Little Ope • "+r.device.name+" • "+s.ui.preset.name)
        try pose("01-win",V3(4.54,1.65,12.26),V3(0,2.97,1.78),0.93)
        g.state.hours=15.64
        g.state.pos=PennyBank.point(0.71,5.41)
        try pose("11-coat",V3(3.22,1.25,6.7),V3(2.66,0.84,3.841),0.785)
        try pose("12-smile",V3(2.27,1.532,5.25),V3(2.865,1.566,3.78),0.597)
        g.state.hours=20.13
        g.change.entry = .motor
        g.change.viewing=true
        try pose("02-open",V3(-1,1.438,7.55),V3(0,1.962,1.343),0.94)
        try pose("03-room",V3(0,1.536,2.69),V3(-0.264,1.16,-2.24),0.934)
        try pose("04-call",V3(1.85,1.39,1.613),V3(-2.36,1.223,-0.69),0.854)
        let m=g.change.bank
        m.aim(0.045)
        for _ in 0..<62 {m.tick()}
        g.state.pos=PennyBank.play
        s.view=PennyBank.tableView()
        try snap("05-pennies")
        m.drop()
        for _ in 0..<10 {m.tick()}
        try snap("06-drop")
        g.change.entry = .hand
        try pose("07-handle",V3(2.983,1.551,0.715),V3(-0.399,1.184,-0.97),1.11)
        if let yard=g.catalog.shillingYard,let lane=g.catalog.keastLane {
            g.change.viewing=false
            g.state.hours=13.13;g.state.pos=yard.gate
            s.view=Viewpoint(eye:yard.frame.world(V3(1,3,-10)),target:yard.frame.world(V3(11,1,1)),fov:0.81)
            try snap("08-yard")
            g.state.pos=lane.bay
            s.view=Viewpoint(eye:lane.frame.world(V3(-3,2.12,5.98)),target:lane.frame.world(V3(14.05,1.87,0)),fov:0.691)
            try snap("09-keast")
            s.view=Viewpoint(eye:lane.frame.world(V3(5.06,1.79,0.19)),target:lane.frame.world(V3(12.16,1.58,-0.72)),fov:1.04)
            try snap("10-wash")
            s.view=Viewpoint(eye:lane.frame.world(V3(3.95,1.44,-0.36)),target:lane.frame.world(V3(7.13,1.09,-0.42)),fov:0.801)
            try snap("13-crossing")
            s.view=Viewpoint(eye:lane.frame.world(V3(5.81,1.638,-0.92)),target:lane.frame.world(V3(7.14,1.616,-0.59)),fov:0.59)
            try snap("14-cap")
        }
        try saveLog("penny.txt")
    }
}
