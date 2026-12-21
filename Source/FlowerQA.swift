import Foundation
import simd

extension QA {
    // Drive all the way to the airfield, including the saved tie-down.
    // Only the camera changes for the edited film. The test continues
    // between cuts and the physical dispatch runs through engine shutdown.
    func flowers()throws {
        let east = !opt.has("--telegraph")
        let d=try require(g.world.districts.first{$0.id=="scilly"},"missing flower island")
        s.ui.quality=opt.int("--quality",3)
        s.start();g.automatic=false
        s.ui.sony=opt.has("--sony");s.ui.padActive=s.ui.sony
        let pilot=RoadTest.fromDock(g,d,east)
        let film=opt.has("--movie") ? try ReelWriter(self,"Petal to the metal"):nil
        let every=opt.has("--every")
        let horizon=opt.has("--day") ? Float(15.87):nil
        g.overrideHour=horizon
        if let h=horizon {g.state.hours=h}
        let dt:Float=1/60
        pilot.onEvent={ [weak self] in self?.log($0)}
        g.event={ [weak pilot] in pilot?.note($0)}
        var drove=false,last=g.mode,draws=0,cut="",lastContact=0
        var seen=Set<String>()
        var paid=false
        func shot(_ id:String,_ snapshot:Bool,_ rolling:Bool,_ hud:Bool=true)throws {
            s.ui.showHUD=hud
            s.ui.seconds+=dt
            if snapshot && !id.isEmpty && seen.insert(id).inserted {try snap(id)}
            if let film,rolling {
                let new=id != cut
                if new {log("Cut \(film.count)  "+id)}
                try film.push(self,new)
                cut=id
            } else if every {
                _=try frame(sync:draws==0)
            }
            draws+=1
        }
        func hold(_ id:String,_ n:Int)throws {
            guard film != nil else {return}
            for i in 0..<n {try autoreleasepool {try film?.push(self,i==0)}}
            cut=id
        }
        log("Flower flight • \(r.device.name) • \(s.ui.preset.name) • \(east ? "Pelistry":"Telegraph") • dock fixture • no warps • fixed 60 Hz")
        while pilot.issue==nil && !paid && !pilot.finished && pilot.frames<27000 {
            try autoreleasepool {
                let input=pilot.tick(g)
                if pilot.issue==nil && !pilot.finished {g.step(dt,input)}
                if drove != g.state.driving || last != g.mode {s.camera.recenter(g)}
                last=g.mode;drove=g.state.driving
                s.view=s.camera.update(g,dt)
                let t=Float(pilot.frames)/60
                let atFarm:Float=east ? 146.49:104.14
                let pickup:Float=east ? 148.66:108.24
                let atField:Float=east ? 234.60:235.62
                if g.state.contacts>lastContact {log("Vehicle contacts \(g.state.contacts)");lastContact=g.state.contacts}
                func span(_ name:String,_ start:Float,_ seconds:Float,_ fraction:Float=0.52,_ hud:Bool=true)throws->Bool {
                    let q=t-start
                    if q<0 || q>=seconds {return false}
                    try shot(name,q>=seconds*fraction,true,hud)
                    return true
                }
                if case .summary(FlowerBox.job,let amount)=g.mode {
                    let fee=contracts[FlowerBox.job].payment+(east ? 485:0)+600
                    guard amount==fee && g.state.cash==350+fee && g.state.contacts==0 else {throw GameError.message("incorrect flower payout or damaged crate")}
                    paid=true
                    try shot("15-receipt",true,false)
                    try hold("receipt",97)
                    return
                }
                if try span("01-penryn",7.3,3.3) {return}
                if try span("02-ramp",13.96,2.81,0.57) {return}
                if try span("03-west",18.16,2.23,0.4,false) {return}
                if try span("04-hugh-town",31.01,3.49) {return}
                if case .brief(FlowerBox.job)=g.mode {
                    if !seen.contains("05-maz") {
                        try shot("05-maz",true,false);try hold("maz",98)
                    }
                    return
                }
                if try span("06-north",56.94,3.09) {return}
                if try span("07-fields",east ? 117.93:86.71,3.72) {return}
                if try span("08-glass",atFarm-(east ? 4.46:6.65),3.61) {return}
                if t>=atFarm && t<pickup-0.1,let box=g.state.job?.flowers,!g.state.driving,!box.travelling {
                    let p=g.state.pos
                    let root=Basis(v3(p,g.catalog.contactY(p)),g.state.yaw)
                    let u=sat((t-atFarm)/max(0.1,pickup-atFarm))
                    if u<0.24 {
                        let x=root.at(V3(-0.91,1.64,1.81))
                        s.view=Viewpoint(eye:x,target:root.at(V3(0,1.183,0.444)),fov:0.656)
                        try shot("09-petals",u>0.08,true,false)
                    } else {
                        s.view=Viewpoint(eye:root.at(V3(2.76,1.691,1.281)),target:root.at(V3(0,1.04,0.14)),fov:0.751)
                        try shot("10-crate",u>0.65,true,false)
                    }
                    return
                }
                if t>pickup-0.1 && t<pickup+4.04 {
                    if g.securingFlowers && g.state.job?.flowers?.green==true && g.transfer==nil && !seen.contains("11-band") {
                        try snap("11-band");seen.insert("11-band")
                    }
                    try shot("11-buckle",t>pickup+1.14,true)
                    return
                }
                if t>pickup+6 && t<pickup+8.86 {
                    let car=Chassis.frame(g.catalog,g.state.pos,g.state.yaw,.hatch,true)
                    let u=t-pickup-6
                    let point=car.at(V3(-1.24+u*0.116,2.31,-2.29))
                    s.view=Viewpoint(eye:point,target:car.at(V3(0,1.68,-0.23)),fov:0.686)
                    try shot("12-load",u>1.4,true,false);return
                }
                if try span("13-coast",east ? 179:171.7,4.11) {return}
                if try span("14-deliver",atField-4.8,4.799,0.72) {return}
                try shot("",false,false)
            }
        }
        guard paid && pilot.reloaded && pilot.issue==nil && g.state.dispatched != nil else {
            throw GameError.message(pilot.issue ?? "flight not dispatched")
        }
        g.action();s.camera.recenter(g)
        guard g.departureInView else {throw GameError.message("no departure at airfield")}
        s.ui.showHUD=true;s.view=s.camera.update(g,dt);try snap("16-watch")
        g.action()
        guard g.flightView else {throw GameError.message("flight camera unavailable")}
        var taxiSave=false,landing=false
        let total=Int(ceil((PostFlight.duration+0.4)*60))
        for i in 0..<total {
            try autoreleasepool {
                g.step(dt,Control())
                let f=g.visible.flight,t=g.state.flightTime
                if !taxiSave && t>11 {
                    g.store();g.load()
                    guard g.state.flight.p==f.p && !g.flightView else {throw GameError.message("return to stand after reload")}
                    g.action()
                    guard g.flightView else {throw GameError.message("cannot resume tracking")}
                    taxiSave=true
                }
                if !landing && t>PostFlight.touch-10 {
                    g.action()
                    guard g.flightView else {throw GameError.message("no arrival view")}
                    landing=true
                }
                s.view=s.camera.update(g,dt)
                let k=t-PostFlight.lift
                let u=t-PostFlight.touch
                if t<4.47 {try shot("17-stand",t>1.58,true);return}
                if t>9.41 && t<14.16 {try shot("18-taxi",t>13,true,false);return}
                if k > -5.58 && k<5.48 {
                    try shot(k<0 ? "19-roll":"20-takeoff",k > -1.85 && (k<0 || k>1.84),true,k>0)
                    return
                }
                if t>PostFlight.first+3 && t<PostFlight.first+7.55 {
                    let a=t-PostFlight.first-3
                    let eye=f.frame.at(V3(-15.44+1.11*a,5.96,-20.39))
                    s.view=Viewpoint(eye:eye,target:f.p+up*1.97,fov:0.596,bank:f.bank*0.36)
                    try shot("21-mail",a>1.8,true,false);return
                }
                if u > -4.7 && u<3 {try shot("22-return",u > -1.12,false);return}
                if i==total-1 {
                    guard !g.flightView && f.phase == .parked && f.rpm==0 else {throw GameError.message("missed parking bay")}
                    s.view=f.tower;try snap("23-parked")
                }
                try shot("",false,false)
            }
        }
        try film?.close()
        log("PASS • \(pilot.frames) journey ticks + \(total) flight ticks. Two manual save/reloads, both straps intact, \(g.state.contacts) impacts, £\(g.state.cash-350) paid. Every tick rendered = \(every), film frames \(film?.count ?? 0).")
        try saveLog("flower-flight.txt")
    }
}
