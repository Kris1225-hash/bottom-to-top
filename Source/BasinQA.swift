import Foundation
import simd

extension QA {
    /// Matched street-level cameras. These placements use the original plot
    /// identifiers so identical frames can be taken with the earlier art pack.
    func clyde() throws {
        s.start();g.automatic=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.ui.showHUD=false
        g.fresh();g.routeEnabled=false;g.showIntro=0;g.crowdClock=300
        g.state.hours=16.42;g.state.clock=45.2;g.state.wet=0.54
        g.state.precipitation=0;g.traffic=[];g.people=[];g.noticeClock=0;g.regionClock=0
        log("Hard Shoulder FM • Canting Basin • "+r.device.name+" • "+s.ui.preset.name)
        func take(_ key:String,_ eye:V3,_ aim:V3,_ fov:Float) throws {
            if opt.has("--focus") && !key.hasPrefix(opt.read("--focus")) {return}
            let v=unit(xz(aim-eye))
            g.state.pos=xz(eye)-v*2.7;g.state.yaw=atan2(v.x,v.y);g.refresh()
            s.view=Viewpoint(eye:eye,target:aim,fov:fov)
            try snap("clyde-"+key)
        }
        let replay=opt.read("--basin-views")
        if !replay.isEmpty {
            for row in try String(contentsOfFile:replay,encoding:.utf8).split(separator:"\n").dropFirst() {
                let c=row.split(separator:",")
                let p=c.dropFirst().compactMap {Float($0)}
                guard c.count==15,p.count==14,c[0].hasPrefix("clyde-"),!c[0].contains("/") else {
                    throw GameError.message("Bad basin camera row")
                }
                g.state.hours=p[0];g.state.wet=p[1];g.state.clock=p[2];g.state.precipitation=p[13]
                try take(String(c[0].dropFirst(6)),V3(p[3],p[4],p[5]),V3(p[6],p[7],p[8]),p[9])
            }
            try saveLog("clyde.txt");return
        }
        let lots=g.catalog.tiles.values.flatMap{$0}
        func address(_ key:String,_ n:Int,_ eye:V3,_ target:V3,_ fov:Float) throws {
            let plot=try require(lots.first{$0.seed==n},"Missing address \(n)")
            let root=Basis(v3(plot.p,plot.height),plot.yaw).moved(V3(0,0,plot.size.z*0.5))
            try take(key,root.at(eye),root.at(target),fov)
        }
        try address("01-shop",9864,V3(-5.74,1.64,12.27),V3(1.8,4.7,0),0.932)
        try address("02-pub",9818,V3(6.57,1.74,12.86),V3(-1.5,4.9,0),0.918)
        try address("03-stair",9822,V3(-7.827,1.66,12.71),V3(0,5.2,0),0.991)
        try address("04-window",9864,V3(-3.92,1.485,2.472),V3(-4.4,1.71,-0.4),0.895)
        try address("05-entry",9822,V3(-0.93,1.716,3.967),V3(0.13,1.884,0),0.795)
        g.state.hours=20.33;g.state.wet=0.912
        try address("06-ale",9818,V3(-5.78,1.783,5.97),V3(-0.784,2.019,0),0.729)
        try address("07-street",9824,V3(-11.03,1.662,6.89),V3(6,2.963,1.0),0.841)
        g.state.hours=15.19;g.state.wet=0.18
        let base=V3(930,11.38,22756)
        try take("08-shipyard",base+V3(-112,88,-94),base+V3(12,0,0),0.85)
        try take("09-crane",base+V3(88,3.691,27),base+V3(31,4.443,-19),0.832)
        try take("10-boat",base+V3(79,1.782,16),base+V3(71,0.872,1.356),0.824)
        try take("11-loft",base+V3(-4.41,1.712,-26.14),base+V3(0,2.15,-29.765),0.911)
        try take("12-hall",base+V3(32,1.798,37),base+V3(45,4.83,56),0.932)
        try take("13-tram",base+V3(67,45,249),base+V3(22,3.6,303),1.011)
        try take("14-port",base+V3(57,3.14,12.55),base+V3(71.94,1.76,-1.46),0.914)
        try take("15-rail",base+V3(74.68,1.592,-9.748),base+V3(71.54,0.346,-4.672),0.703)
        try take("16-ladder",base+V3(36.682,0.427,-24.13),base+V3(39,-0.70,-26),0.896)
        try take("17-swivel",base+V3(-54.34,1.412,-25.428),base+V3(-56,0.85,-28.12),0.744)
        try take("18-hemp",base+V3(9.56,1.138,-28.442),base+V3(7.965,0.316,-27.104),0.704)
        g.state.hours=19.88;g.state.wet=0.947
        try take("19-steam",base+V3(46.11,1.429,25.97),base+V3(65.716,1.82,2.71),0.616)
        try take("20-ward",base+V3(-10.821,1.612,-26.165),base+V3(3.03,2.241,-30.06),0.639)
        try saveLog("clyde.txt")
    }
}
