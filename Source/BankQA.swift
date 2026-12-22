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
        if opt.has("--wardrobe") {
            try wardrobe()
            try saveLog("seats.txt");return
        }
        try pose("01-win",V3(4.54,1.65,12.26),V3(0,2.97,1.78),0.93)
        g.state.hours=15.64
        g.state.pos=PennyBank.point(0.71,5.41)
        try pose("11-coat",V3(3.22,1.25,6.7),V3(2.66,0.84,3.841),0.785)
        try pose("12-smile",V3(2.31,1.452,5.38),V3(2.865,1.426,3.78),0.597)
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
            s.view=Viewpoint(eye:lane.frame.world(V3(7.23,1.21,-1.741)),target:lane.frame.world(V3(8.643,0.558,-3.778)),fov:0.786)
            try snap("15-tea")
            s.view=Viewpoint(eye:lane.frame.world(V3(8.061,0.846,-3.083)),target:lane.frame.world(V3(8.56,0.647,-3.706)),fov:0.615)
            try snap("16-cake")
            s.view=Viewpoint(eye:lane.frame.world(V3(6.888,1.065,1.172)),target:lane.frame.world(V3(9.184,0.552,3.892)),fov:0.667)
            try snap("17-stern")
        }
        if !opt.has("--sets-only") {
            for version in OpeRide.Version.allCases where !opt.has("--one") || !version.money {
                try arcadeDrive(version)
            }
        }
        try saveLog("penny.txt")
    }

    /// A stationary fitting on the actual Penryn road. The main --penny
    /// proof gets its comparison cameras by entering and driving both cars.
    private func wardrobe()throws {
        guard let lane=g.catalog.keastLane else {throw GameError.message("Penryn missing")}
        g.state.hours=14.31;g.state.wet=0;g.state.clock=35
        for van in [false,true] {
            g.state.job=nil
            let car=Parked(id:van ? PennyBank.van:PennyBank.car,p:lane.frame.point(V2(-1.42,-28)),
                           yaw:lane.frame.yaw,model:van ? .van:.classic,color:van ? 0xd8cb93:0x1a6374)
            g.enter(car)
            g.state.job=ActiveJob(id:PennyBank.job,time:140,change:ChangeRun(stage:.driving,money:van,prior:PennyDiary()))
            g.noticeClock=0
            let root=Chassis.frame(g.catalog,car.p,car.yaw,car.model,true)
            func take(_ key:String,_ eye:V3,_ aim:V3,_ fov:Float)throws {
                s.view=Viewpoint(eye:root.at(eye),target:root.at(aim),fov:fov)
                try snap(key)
            }
            if van {
                try take("load-l",V3(-0.69,2.28,-5.10),V3(-0.38,1.76,-2.66),0.59)
                try take("load-r",V3(0.69,2.28,-5.10),V3(0.38,1.76,-2.66),0.59)
                continue
            }
            var xfer=VehicleTransfer(car,xz(root.at(V3(1.62,0,-0.45))),car.yaw,true)
            for n in [0,31,45,55,61,69,75,100] {
                xfer.age=xfer.duration*Float(n)*0.01
                g.transfer=xfer
                try take("door-"+String(n),V3(-3.738,1.32,0.28),V3(-0.91,0.77,-0.47),0.987)
            }
            g.transfer=nil
            try take("street",V3(-2.95,1.47,2.05),V3(-0.39,1.06,-0.45),0.56)
            try take("glass",V3(-0.75,1.48,3.08),V3(0,1.018,-0.44),0.475)
            s.view=DrivingSeat(g,car.model,-1.231,0.13).windshield;try snap("inside")
        }
    }

    private func arcadeDrive(_ version:OpeRide.Version)throws {
        let ride=try OpeRide(g,version)
        ride.onEvent={ [unowned self] message in self.log(message) }
        let front=version.money
        s.camera.recenter(g)
        s.ui.showHUD=true;s.ui.sony=true;s.ui.padActive = !front
        g.routeEnabled=true
        let frameTime:Float=1/60
        var driven=false,shots=Set<String>()
        let prefix=front ? "van-":"win-"
        func shot(_ name:String,_ condition:Bool=true)throws {
            guard condition,shots.insert(name).inserted else {return}
            try snap(prefix+name)
        }
        func exterior(_ key:String,_ car:Parked,_ eye:V3,_ aim:V3,_ fov:Float)throws {
            guard !shots.contains(key) else {return}
            let view=s.view,hud=s.ui.showHUD
            defer {s.view=view;s.ui.showHUD=hud}
            s.ui.showHUD=false
            let base=Chassis.frame(g.catalog,car.p,car.yaw,car.model,true)
            s.view=Viewpoint(eye:base.at(eye),target:base.at(aim),fov:fov)
            try shot(key)
        }
        while !ride.finished && ride.issue==nil && ride.frames<40000 {
            g.step(frameTime,ride.tick(g,frameTime))
            if g.state.driving != driven {s.camera.recenter(g);driven=g.state.driving}
            s.ui.seconds+=frameTime
            s.view=s.camera.update(g,frameTime)
            if g.mode == .brief(PennyBank.job) {try shot("01-offer")}
            if let b=g.state.penny {
                let machine=g.change.bank
                switch b.stage {
                case .doors:try shot("02-switch",b.waited>0.8)
                case .cabinet:
                    try shot("03-welcome",!b.played && PennyBank.inside(g.state.pos))
                    if b.playing {
                        try shot("04-cabinet",machine.lampLit && machine.coinsIn==0)
                        try shot("05-release",machine.coinsIn>1 && g.change.hover>0 && g.change.hover<0.11)
                        try shot("06-mum",machine.tagHoldTicks>0)
                    }
                case .telephone:
                    try shot("07-prize",b.playing && b.waited>0.33)
                    try shot("08-phone",!b.playing && g.closest?.id==PennyBank.call)
                case .safe:try shot("09-call",b.waited>1)
                case .ledger:
                    if let i=b.page {try shot("10-page-"+String(i))}
                    else {try shot("10-vault",b.waited>2.1)}
                case .keys:try shot("11-keys",b.waited>1)
                case .escape:try shot("12-hurry",b.waited>0.42)
                case .yard:try shot("13-cars",g.nearbyCar != nil)
                case .driving:
                    if let car=g.state.car {
                        if !front,let t=g.transfer,t.entering,t.time>0.54 {
                            try exterior("13-board",car,V3(-3.70,1.62,-0.35),V3(-0.85,0.86,-0.55),0.79)
                        }
                        if distance(g.state.pos,PennyBank.centre)>145 {
                            if front {
                                try exterior("14-sacks",car,V3(-0.69,2.28,-5.10),V3(-0.38,1.76,-2.66),0.59)
                                try exterior("14-load",car,V3(0.69,2.28,-5.10),V3(0.38,1.76,-2.66),0.59)
                            } else {
                                try exterior("14-ride",car,V3(-2.95,1.47,2.05),V3(-0.39,1.06,-0.45),0.56)
                                try exterior("14-windscreen",car,V3(-0.75,1.48,3.08),V3(0,1.018,-0.44),0.475)
                                if distance(g.state.pos,PennyBank.centre)>308 {
                                    try exterior("14-pass",car,V3(-2.95,1.75,22),V3(-0.39,1.03,-0.45),0.155)
                                }
                            }
                        }
                    }
                    try shot("14-chase",g.state.law.level>0 && g.state.law.seen && abs(g.state.speed)>14)
                    try shot("15-road",g.state.escapes>0 && abs(g.state.speed)>9)
                case .delivery:
                    if !front,let car=g.state.parked.first(where:{$0.id==PennyBank.car}) {
                        if b.waited>0.588 {try exterior("16-step",car,V3(-4.6,1.72,-3.2),V3(-1.4,0.83,-0.69),0.721)}
                        if b.waited>1.74 {try exterior("16-walk",car,V3(-4.6,1.72,-3.2),V3(-1.4,0.83,-0.69),0.848)}
                    }
                    try shot("16-layby",b.waited>0.4)
                case .ending:
                    try shot("17-gate",b.curtain>1.5)
                    try shot("18-turn",b.curtain>(front ? 4.22:6.1))
                    try shot("19-cross",b.curtain>10.88)
                    try shot("19-hello",b.curtain>17.4)
                }
            }
        }
        guard ride.finished,ride.issue==nil,ride.wasSeen,ride.sawPatrol,g.state.escapes>0,
              ride.pages==[0,1,2],ride.resumes==(front ? 1:0),
              ride.litDrops==ride.coins,ride.coins>0,g.state.pennyBook?.paid==(front ? 1:2),
              g.state.contacts==0,shots.contains("06-mum"),shots.contains("07-prize")
        else {throw GameError.message(ride.issue ?? "Incomplete trip to Penryn "+prefix+" "+String(ride.frames)+" ticks")}
        try shot("20-receipt")
        log("PASS "+version.rawValue+" • "+String(ride.frames)+" frames • "+String(ride.coins)+" lit drops • "+String(ride.highestAlert)+" alert • "+String(g.state.contacts)+" contacts • "+String(ride.resumes)+" saves resumed")
    }
}
