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
        if opt.has("--wheelhouse-phase") {
            var show=SlipwayStory(loud:true)
            switch opt.read("--wheelhouse-phase") {
            case "before":break
            case "held":show.active = .held
            case "stack":
                show.heard=SlipwayLink.held.bit | SlipwayLink.fork.bit | SlipwayLink.stack.bit | SlipwayLink.herring.bit
            case "wave","turned":
                show.heard=SlipwayLink.held.bit | SlipwayLink.fork.bit | SlipwayLink.stack.bit | SlipwayLink.herring.bit
                if opt.read("--wheelhouse-phase")=="wave" {show.active = .wave}
                else {show.heard |= SlipwayLink.wave.bit}
            default:throw GameError.message("Wheelhouse phase must be before, held, stack, wave or turned")
            }
            g.state.story=AirStory()
            g.state.story?.slipway=show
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
        if opt.has("--press") {
            s.ui.showHUD=true
            let links=SlipwayLink.allCases.flatMap{$0.captions(false)+$0.captions(true)}
            let band=BoxLines.scenes.sorted{$0.key<$1.key}.flatMap{$0.value}.map{AirLine($0.0,$0.1)}
            for voice in ["senga","rafferty","donnie","dot","shug","beattie"] {
                let words=(links+band).filter{$0.voice==voice}
                guard let sample=words.max(by:{$0.words.count<$1.words.count}) else {
                    throw GameError.message("Voice missing in Slipway • "+voice)
                }
                g.state.story=AirStory()
                g.state.story?.log("Slipway 98.5",[sample],playFrom:0,interrupt:true)
                g.mode = .summary(Platers.job,1280)
                try take("press-"+voice,Platers.xyz(1.23,1.91,4.18),Platers.xyz(0,1.753,-5.42),0.904)
                g.mode = .street
                try take("air-"+voice,Platers.xyz(1.23,1.91,4.18),Platers.xyz(0,1.753,-5.42),0.904)
            }
            try saveLog("clyde.txt")
            return
        }
        if opt.has("--band") {
            if !opt.has("--board") {s.ui.page = .photo;s.ui.photoGuide=false}
            g.state.hours=21.15
            var show=BoxRun(prior:HallDiary(),stage:.song,front:false)
            for cue in HallDesk.song where cue.beat<=60 {
                _=show.panel.advance(to:cue.beat,dt:1/60)
                _=show.panel.punch(cue.lane)
            }
            _=show.panel.advance(to:60.025,dt:1/60)
            g.state.job=ActiveJob(id:Platers.job,time:125,stage:BoxStage.song.rawValue,boxOffice:show)
            try take("51-band",Platers.xyz(0,2.22,1.19),Platers.xyz(0,2.29,-5.32),1.08)
            let takes:[(String,V3,V3,Float)]=[
                ("57-queue",V3(-3.821,2.867,-3.061),V3(1.8,1.441,4.87),1.075),
                ("58-hall",V3(1.87,4.41,7.232),V3(0,1.461,-2.2),1.163),
                ("59-desk",V3(1.648,1.9,2.38),V3(-0.171,1.39,4.096),0.844),
                ("60-monitor",V3(-0.373,1.811,4.837),V3(0.03,1.341,2.864),1.027),
                ("61-talk",V3(-1.423,2.933,-0.21),V3(1.5,1.41,3.86),0.913),
                ("62-hands",V3(0.14,1.728,4.4),V3(0,1.039,3.515),0.846)
            ]
            for (k,eye,look,lens) in takes {
                let view=Platers.frame(eye,look,lens)
                try take(k,view.eye,view.target,view.fov)
            }
            for role in PlayerRole.allCases {
                let base=role.stand,drum=role == .drums
                try take("5\(role.rawValue+2)-"+role.name,
                         base.at(V3(drum ? 1.65:-0.73,drum ? 1.62:1.53,drum ? 1.83:1.763)),
                         base.at(V3(0,drum ? 0.85:1.288,0.128)),0.941)
            }
            try saveLog("clyde.txt")
            return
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
        g.state.wet=0.191;g.state.hours=15.27
        try take("21-rope",V3(940.747,13.134,22655.363),V3(936.016,14.411,22675.225),0.78)
        try take("22-route",V3(896.047,15.264,22981.105),V3(891.041,17.339,23001.438),0.78)
        for mode in 0...1 {
            let k=mode==0 ? "3":"4"
            g.state.wet=mode==0 ? 0.18:0.81
            g.state.hours=mode==0 ? 14.23:20.81
            func yard(_ x:Float,_ y:Float,_ z:Float)->V3 {TramWorks.xyz(x,y,z)}
            func hall(_ x:Float,_ y:Float,_ z:Float)->V3 {Platers.xyz(x,y,z)}
            try take(k+"0-street",hall(18.2,1.72,23.15),hall(0,4.08,3.6),0.904)
            try take(k+"1-gig",hall(0,1.664,5.244),hall(0,2.32,-5.45),1.043)
            try take(k+"2-desk",hall(-0.639,1.818,4.843),hall(0,1.068,3.44),0.865)
            try take(k+"3-stubs",hall(-4.96,1.89,-2.412),hall(1.7,1.573,4.981),1.013)
            try take(k+"4-tram",yard(-13.84,2.121,-47.385),yard(-6.31,3.577,-29.71),0.902)
            try take(k+"5-door",yard(-17.863,1.564,-35.39),yard(-17.874,1.85,-31.92),1.063)
            try take(k+"6-cab",yard(-2.04,2.01,3.945),yard(0,1.356,-4.812),1.112)
            try take(k+"7-machine",yard(5.984,7.121,-6.785),yard(0,0.413,-0.93),0.927)
            try take(k+"8-slip",yard(21.86,1.751,0.72),yard(42.45,1.737,0),0.782)
            try take(k+"9-arch",yard(10.11,1.879,41.24),yard(21.883,3.372,31.97),0.813)
        }
        try saveLog("clyde.txt")
    }
}
