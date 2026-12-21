import Foundation
import simd

extension QA {
    func roosts()throws {
        s.start();g.automatic=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.ui.showHUD=false
        let flock=g.gulls
        let old=opt.has("--bare-roost")
        func reset(_ at:V2,_ t:Float=21.9,_ h:Float=13.4) {
            g.fresh();g.routeEnabled=false;g.showIntro=0;g.crowdClock=300
            g.state.pos=at;g.state.hours=h;g.state.clock=t;g.state.wet=0.2
            g.state.precipitation=0;g.traffic=[];g.people=[]
            g.noticeClock=0;g.regionClock=0;g.refresh()
            flock.step(g,1/60)
        }
        func shoot(_ name:String,_ eye:V3,_ focus:V3,_ fov:Float)throws {
            s.view=Viewpoint(eye:eye,target:focus,fov:fov)
            flock.hidden=old
            defer {flock.hidden=false}
            try snap(name)
        }
        log("Hard Shoulder FM • Off the pier • "+r.device.name+" • "+s.ui.preset.name)
        log(old ? "Camera reference • birds omitted":"Live step • birds enabled")
        reset(g.catalog.start)
        let mark=flock.perches[0].feet
        try shoot("01-last-stop",mark+V3(1.72,0.51,-1.93),mark+V3(-0.45,0.46,0),0.565)
        for _ in 0..<22 {g.step(1/60,Control(movement:unit(xz(mark)-g.state.pos)))}
        guard flock.perches[0].airborne,flock.kind==1 else {throw GameError.message("The gull ignored Jo")}
        let leaving=flock.birds[0]
        try shoot("02-kerb",leaving.p+V3(2.8,0.09,-1.49),leaving.p+V3(-0.09,0.12,0.28),0.625)
        guard let j=g.world.landings.first(where:{$0.port == .hugh}) else {
            throw GameError.message("Missing Hugh Town")
        }
        reset(j.world(-3.82),74.13,15.15)
        let edge=flock.perches[0].feet
        try shoot("03-webbing",edge+v3(j.outward*0.54+j.axis*1.28,0.34),edge+up*0.23,0.48)
        try shoot("04-pontoon",j.at(4.24,7.15,1.38),j.at(0.73,2.75,0.61),0.62)
        // Walk the length of the actual mooring ramp, then approach the
        // outer edge by the ladder. The birds, camera and sound all take
        // their positions from the flying rig.
        for _ in 0..<120 {
            let wish=j.world(1.28,4.19)-g.state.pos
            g.step(1/60,Control(movement:unit(wish)))
            if !flock.birds[0].standing && distance(xz(flock.birds[0].p),xz(edge))>2.2 {break}
        }
        let launch=flock.birds[0]
        guard !launch.standing else {throw GameError.message("No launch on the landing")}
        try shoot("05-cast-off",launch.p+v3(j.axis*2.65+j.outward*1.08,0.29),launch.p,0.446)
        for _ in 0..<127 {g.step(1/60,Control())}
        let wing=flock.birds[0]
        try shoot("06-outer",wing.p+v3(j.outward*1.26-j.axis*2.16,0.64),wing.p,0.455)
        let end=g.catalog.keeper!
        reset(end.point(-3.2,8.6),129.7,9.75)
        let top=flock.birds[0].p
        try shoot("07-cope",top+V3(-1.14,0.43,-1.66),top+V3(0.27,0.235,0),0.458)
        try shoot("08-firth",top+V3(4.04,0.69,-0.75),top+V3(0.58,0.2,0),0.5)
        let far=flock.birds[3]
        try shoot("09-wind",far.p+v3(dir(far.yaw)*1.55+right(dir(far.yaw))*1.92,0.82),far.p+up*0.06,0.554)
        guard let d=g.world.districts.first(where:{$0.id=="orkney"}) else {throw GameError.message("No Orkney boat")}
        reset(g.catalog.site(d.port).p,17.75,14.63)
        g.board(g.catalog.site(d.port))
        for _ in 0..<415 {g.step(1/60,Control())}
        guard let ship=g.passage,flock.birds.count==4 else {throw GameError.message("Missing wake flight")}
        let astern=flock.birds[2].p,here=v3(ship.boat,4.42)
        try shoot("10-wake",astern+unit(astern-here)*4.27+up,astern-up*0.42,0.71)
        try shoot("11-underway",ship.view.eye,ship.view.target,ship.view.fov)
        log("PASS • two takeoffs • Scilly pontoon • Dunnet dyke • Orkney crossing")
        try saveLog("roosts.txt")
    }
}
