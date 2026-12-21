import Foundation
import simd

extension QA {
    func wildlifeProof()throws {
        s.start()
        s.ui.quality=clamp(opt.int("--quality",3),0,s.ui.supportsRT ? 3:2)
        let writer=opt.has("--movie") ? try ReelWriter(self,"The quiet mile"):nil
        let drive=opt.has("--from-pitlochry") ? HighlandDrive(self,writer):nil
        var ticks=0,cut=true,printResult:FieldExposure?
        let frameTime=1.0/60
        func check(_ pass:Bool,_ message:String)throws {
            if !pass {throw GameError.message("Wildlife • "+message+" at \(g.state.pos) • "+(g.lens?.feedback ?? g.notice))}
        }
        func tick(_ held:Set<PadButton>=[],_ aim:V2 = .zero,_ zoom:Float=0,_ walk:V2 = .zero)throws {
            let pad=PadSample(kind:"DualSense",left:walk,right:aim,throttle:max(0,zoom),reverse:max(0,-zoom),held:held)
            s.pollPad(pad,frameTime)
            s.update(frameTime)
            if let writer {
                if s.exposing && !writer.ticks.isMultiple(of:60/writer.fps) {_=try frame(sync:cut)}
                try writer.push(self,cut)
            } else if cut || g.lens?.shutter==true || ticks%8==0 || opt.has("--every") {_=try frame(sync:cut)}
            if s.takingSurvey {
                printResult=s.developSurvey()
                if let report=printResult,let lens=g.lens {
                    log("Shutter • \(report.subjects.map{$0.count}) surviving pixels • hooves \(report.subjects.map{$0.hooves}) • "+lens.feedback)
                }
            }
            cut=false;ticks+=1
        }
        func hold(_ n:Int)throws {for _ in 0..<n {try tick()}}
        func tap(_ key:PadButton)throws {try tick([key]);try hold(2)}
        func locate(_ p:V2,_ heading:Float,_ hour:Float)throws {
            g.state.pos=p;g.state.velocity = .zero;g.state.yaw=heading
            g.state.hours=hour;g.resetScene();g.showIntro=0;s.lastPose=nil;s.time=0
            s.camera.recenter(g);cut=true
            try tick()
        }
        // Aim via the same analogue stick curves that run in the app.
        func compose(_ i:Int,_ size:Float=0.55)throws {
            try check(g.lens != nil,"raise lens")
            for _ in 0..<118 {
                guard let lens=g.lens else {throw GameError.message("lost camera")}
                let subject=g.herds[lens.ground].animals[i]
                let h:Float=(subject.track.stag ? 2.42:1.56)*subject.track.scale
                let delta=v3(subject.position,g.catalog.groundMesh(subject.position)+h*0.5)-SurveyLens.eye(g)
                let x=angle(yawOf(xz(delta))-lens.yaw)
                let y=atan2(delta.y,length(xz(delta)))-lens.pitch
                let zoom=logf(lens.fov*length(delta)*size/h)
                let u=V2(x,y)/lens.fov
                if length(u)<0.008 && abs(zoom)<0.012 {break}
                let stick=length(u)<0.005 ? V2.zero:unit(u)*clamp(length(u)*5.5+0.143,0.192,0.934)
                try tick([],stick,clamp(zoom*11,-0.966,0.966))
            }
            try hold(4)
        }
        let herd=DeerGround.all[0],site=opt.has("--verge") ? V2(1440.3375,26683.227):V2(1461.7881,26699.645)
        let yaw=yawOf(herd.origin-site)
        let cash=g.state.cash
        if opt.has("--all-herds") {
            // Walkable clearings chosen beside the same roads the atlas
            // pins point to. Never swap the launch position mid-exposure.
            let places=[V2(1457.6031,26658.014),V2(1010.35583,27001.143),V2(1069.1072,27192.79),
                        V2(1448.8502,27245.77),V2(939.95294,28368.332),V2(1385.2792,28533.88),
                        V2(1259.6272,29366.617),V2(1147.168,29997.67),V2(2097.7998,34291.742)]
            log("Roadside wildlife • \(r.device.name) • \(s.ui.preset.name)")
            try hold(3);try tap(.up);try tap(.left)
            try check(s.ui.page == .atlas && s.ui.atlasGroup==4,"wrap to wildlife")
            try snap("deer-map")
            try tap(.south)
            try check(s.ui.page == .play && g.state.goal=="@pin" && g.state.pin.map{distance($0,herd.origin)<26}==true,"route to Blair")
            g.target(nil)
            for (i,point) in places.enumerated() {
                let field=DeerGround.all[i]
                try check(!g.floorHazard(point) && g.world.edgeDistance(point)>0.55 &&
                          length(g.catalog.obstruction(point,0.4))==0 && length(g.catalog.countryCollision(point,0.4))==0,"verge \(i)")
                cut=true
                try locate(point,yawOf(field.origin-point),14.03)
                try hold(22);try tap(.south)
                try check(g.lens?.ground==i,"wrong group \(i)")
                for stag in [true,false] {
                    guard let slot=field.tracks.firstIndex(where:{$0.stag==stag}) else {continue}
                    let name=String(format:"%02d",i+1)+(stag ? "-stag":"-hind")
                    let before=g.state.cash
                    try compose(slot,0.51);try hold(5)
                    try snap(name)
                    try tap(.south)
                    try check(g.state.cash==before+(stag ? 175:110) && (g.state.sightings ?? 0)&SurveyLens.mark(i,stag) != 0,"photo "+name)
                    try hold(38)
                }
                try tap(.east)
                if i==4 {
                    try tap(.up);try tap(.left)
                    for _ in 0..<i {try tap(.down)}
                    try check(s.ui.atlasRow==i,"select west shore")
                    try snap("loch-map");try tap(.east)
                }
            }
            try tap(.up);try tap(.left);try tap(.up);try snap("complete")
            try check(g.state.cash==cash+2040 && g.state.sightings?.nonzeroBitCount==15,"all records")
            log("PASS • \(ticks) ticks • 15 paid subjects • 9 locations • £\(g.state.cash-cash)")
            try saveLog("herds.txt")
            return
        }
        if let drive {
            try drive.first()
        } else {
            g.state.job=ActiveJob(id:6,time:144,stage:1)
            try locate(site,yaw,14.34)
        }
        try hold(67)
        try snap("00-verge")
        try tap(.south)
        try check(g.lens?.ground==0,"raise camera on foot")
        for _ in 0..<14 {try tick([],.zero,-1)}
        try hold(35);try snap("01-wide")
        if drive==nil && writer==nil {
            try tap(.south)
            try check(g.state.cash==cash && g.state.sightings==nil,"wide view has no reward")
            try hold(37)
        }
        try compose(0)
        try snap("02-focus")
        if drive==nil && writer==nil {
            let t=g.state.job?.time,angle=g.lens?.yaw
            s.press("e");try check(s.takingSurvey,"shutter primed")
            s.pollPad(nil,frameTime);s.update(frameTime)
            try check(!s.exposing && g.lens?.shutter==false,"disconnect cancels shutter")
            try hold(10)
            try check(s.ui.page == .pause && g.state.job?.time==t && angle==g.lens?.yaw,"disconnect must freeze time and framing")
            try tap(.south)
            try check(s.ui.page == .play && g.lens != nil,"resume")
            s.ui.statusSeconds=0
            s.press("e");s.press("f8")
            try check(s.padPanel.visible && !s.exposing && g.lens?.shutter==false,"pad tester cancels shutter")
            s.press("f8")
            let delta=herd.origin-g.state.pos
            let screen=g.state.pos+unit(delta)*4
            let van=Parked(id:90001,p:screen,yaw:yaw+pi/2,model:.van,color:Vehicle.van.paint)
            g.state.parked.append(van)
            try hold(5);try snap("03-occluded")
            try tap(.south)
            try check(printResult?.selected==nil && g.state.cash==cash,"no score through a van")
            g.state.parked.removeAll{$0.id==90001};try hold(37)
        }
        try hold(27);try tap(.south);try hold(9);try snap("04-stag")
        try check(printResult?.selected==0 && g.state.sightings==2 && g.state.cash==cash+175 && g.state.job?.bits==1,"stag payment and forestry bonus")
        try hold(97)
        if drive==nil && writer==nil {
            try tap(.south);try hold(44)
            try check(g.state.cash==cash+175,"repeat subject paid twice")
        }
        try compose(1);try hold(24);try tap(.south);try hold(9);try snap("05-hind")
        try check(printResult?.selected==1 && g.state.sightings==3 && g.state.cash==cash+285,"second subject")
        try hold(88)
        try tap(.east)
        try check(g.lens==nil && !g.state.driving,"camera stowed")
        try hold(32)
        if writer==nil {
            s.press("k")
            let loaded=try g.saves.load()
            s.start(loaded)
            try check(g.state.sightings==3 && g.state.cash==cash+285 && g.state.job?.bits==1,"marks on disk")
            try hold(16)
        }
        if let drive {
            try drive.finish()
            try writer?.close()
            log("Forestry camera • \(ticks) live ticks • \(s.ui.preset.name)")
            try saveLog("highland.txt")
            return
        }
        // Walk up quietly, then run. The stag should raise his head and flee.
        for _ in 0..<34 {try tick([],.zero,0,V2(0,0.44))}
        for _ in 0..<112 {try tick([.r1],.zero,0,V2(0,1))}
        try snap("06-alert")
        for _ in 0..<132 {
            let stag=g.herds[0].animals[0]
            let turn=angle(yawOf(stag.position-g.state.pos)-s.camera.yaw)
            try tick([],V2(clamp(turn*3.8,-1,1),0))
        }
        try snap("07-run")
        try check(g.herds[0].alarm>0 && g.herds[0].animals.allSatisfy{$0.speed>4},"herd in flight")
        if writer==nil {
            try tap(.south)
            try check(g.lens != nil,"reopen")
            try compose(0,0.32);try tap(.south)
            try check(g.lens?.success==false && g.state.cash==cash+285,"no reward for frightened animals")
            try tap(.east)
        }
        try hold(143)
        try writer?.close()
        log("PASS • \(ticks) ticks • live shutter, two subjects and £\(g.state.cash-cash) • \(s.ui.preset.name)")
        try saveLog("survey.txt")
    }
}
