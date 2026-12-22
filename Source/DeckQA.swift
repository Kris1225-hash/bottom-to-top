import Foundation
import simd

extension QA {
    /// Posed lighting and visibility checks. The control-driven ramp test
    /// is separate so a successful photograph can't pass the driving test.
    func meridian()throws {
        typealias M=MultiStorey
        s.ui.quality=opt.int("--quality",3)
        s.start();s.photoRequested=true
        g.fresh();g.automatic=false;g.showIntro=0;g.routeEnabled=false
        let origin=v3(M.centre,M.datum)
        var count=0
        func check(_ value:Bool,_ label:String)throws {
            if !value {throw GameError.message("Meridian • "+label)}
            count+=1
        }
        func fix(_ p:V2,_ support:M.Support?,_ yaw:Float,_ wheel:Bool=false) {
            var car=CairnSix.demonstrator(at:p,yaw:yaw)
            car.storey=support
            g.state.parked.removeAll{$0.id==car.id}
            g.state.car=wheel ? car:nil
            g.state.pos=p;g.state.storey=support;g.state.yaw=yaw;g.state.clock=43.7
            g.state.velocity = .zero;g.state.speed=0;g.state.lift=0
            g.refresh()
        }
        func weather(_ h:Float,_ water:Float=0) {
            g.state.hours=h;g.state.wet=water;g.state.precipitation=water
        }
        func view(_ name:String,_ a:V3,_ b:V3,_ fov:Float=0.958)throws {
            s.view=Viewpoint(eye:origin+a,target:origin+b,fov:fov)
            try autoreleasepool {try snap(name)}
        }
        func follow(_ name:String,_ n:Int=0)throws {
            s.camera.recenter(g);s.camera.cam=n
            s.view=s.camera.update(g,1/60)
            try check(g.state.validDeck,"valid vertical save "+name)
            let y=g.catalog.standingY(g.state.pos,g.state.storey)
            try check(!M.obstructsCamera(from:v3(g.state.pos,y+1.26),to:s.view.eye,radius:0.047),"blocked camera "+name)
            try autoreleasepool {try snap(name)}
        }
        func at(_ name:String,_ x:Float,_ z:Float,_ floor:M.Support,_ bearing:Float,_ seat:Int=0)throws {
            fix(M.at(x,z),floor,bearing,true)
            try follow(name,seat)
        }
        if opt.has("--cast") {
            weather(15.21)
            for actor in g.showroomActors {
                let a=actor.at
                let p=xz(a)+dir(actor.yaw)*3.83
                let floor:M.Support?=actor.role == .comfort ? nil:.deck(actor.role == .reg ? 0:2)
                fix(p,floor,angle(actor.yaw+pi))
                let root=actor.root
                for close in [true,false] {
                    let q=root.at(close ? V3(0.215,1.645,0.889):V3(0.742,1.162,2.98))
                    s.view=Viewpoint(eye:q,target:root.at(V3(0,close ? 1.538:0.887,0)),fov:close ? 0.546:0.756)
                    try check(ArtLibrary.shared?[actor.role.portrait.rawValue,0] != nil,"portrait")
                    try snap(actor.role.rawValue+(close ? "-face":"-full"))
                }
            }
            log("PASS • \(captures) cast views")
            try saveLog("cast.txt")
            return
        }
        weather(16.84,0.13)
        fix(M.at(-7,55),nil,pi)
        try view("meridian-h6",V3(11,3.21,62),V3(-5,2.42,33),0.749)
        try view("meridian-v8",V3(54,1.72,5),V3(32,1.56,-5.11),0.87)
        try view("meridian-bird",V3(63,41,73),V3(0,2,0),0.727)
        weather(19.76,0.48)
        try view("meridian-blue",V3(13,2.64,60),V3(-4.21,2.51,33),0.811)
        try at("h6-ticket",1.6,41,.apron(.north),pi)
        try at("h6-in",1.6,28.61,.deck(0),pi)
        try at("v8-in",27,-0.53,.deck(0),-pi/2)
        try at("towards-stairs",-10.8,12.4,.deck(0),pi)
        try at("ramp-up",-23.05,12,.ramp(.init(side:.west,lower:0)),pi)
        try at("ramp-up-seat",-23.05,12,.ramp(.init(side:.west,lower:0)),pi,3)
        try at("ramp-down",23.05,-13,.ramp(.init(side:.east,lower:1)),pi)
        try at("ramp-down-seat",23.05,-13,.ramp(.init(side:.east,lower:1)),pi,3)
        try at("centre-g",0,0,.deck(0),0)
        try at("centre-1",0,0,.deck(1),0)
        // Both passes use identical lights, shadows from the sun, wet
        // surfaces and reflected rays. Only the finite rays between the
        // visible surface and each local lamp are omitted in the control.
        if s.ui.quality==3 {
            try check(r.ray != nil && r.stats.rtBLAS>0,"Metal acceleration structures")
            fix(M.at(-6.75,13.02),.deck(1),pi)
            weather(21.27,0.71)
            let eye=origin+V3(-6.75,4.62,13.02)
            s.view=Viewpoint(eye:eye,target:origin+V3(12.7,4.31,10.99),fov:0.74)
            try check(M.underCover(eye),"screen rain occluder")
            _=try frame("strip-control",sync:true,omitStreet:true)
            let a=pixels(s.composer.frame)
            try snap("strip-traced")
            let b=pixels(s.composer.frame)
            try snap("strip-repeat")
            let c=pixels(s.composer.frame)
            var dark=0,peak=0,drift=0
            a.withUnsafeBytes {first in b.withUnsafeBytes {second in c.withUnsafeBytes {third in
                let u=first.bindMemory(to:UInt8.self),v=second.bindMemory(to:UInt8.self),w=third.bindMemory(to:UInt8.self)
                for i in stride(from:1,to:a.count,by:4) {
                    let d=Int(u[i])-Int(v[i])
                    peak=max(peak,d)
                    if d>5 {dark+=1}
                    if abs(Int(v[i])-Int(w[i]))>5 {drift+=1}
                }
            }}}
            log("Finite lamp rays • \(dark) green pixels darker by >5 • peak \(peak) • repeat drift \(drift) pixels")
            try check(dark>=150 && dark>drift*10,"local shadows should exceed repeat noise")
            weather(19.76,0.48)
        }
        try at("centre-roof",0,0,.deck(2),0)
        fix(M.at(-30.4,-14),.stair(1),0)
        try follow("west-stairs")
        fix(M.at(8.84,27.78),.deck(0),pi/2)
        try view("booth",V3(6.3,1.57,24.82),V3(10.59,1.31,27.63),0.68)
        let bay=try require(M.sockets.first{$0.name=="L2 E1"},"No roof bay")
        var car=CairnSix.demonstrator(.rooftop,at:bay.pose.p,yaw:bay.yaw)
        car.storey=bay.pose.support
        g.state.parked.append(car)
        let body=Chassis.frame(g.catalog,car.p,car.yaw,car.model,true,car.storey)
        fix(car.p-dir(car.yaw)*3.2,.deck(2),car.yaw)
        try check(g.nearbyCar.map{g.state.parked[$0].id}==car.id,"roof keys")
        for h:Float in [16.5,20.03,23.43] {
            weather(h,h<18 ? 0:0.82)
            s.view=Viewpoint(eye:body.at(V3(4.02,1.28,5.18)),target:body.at(V3(0,0.72,0.11)),fov:0.65)
            try snap("roof-six-"+String(Int(h)))
        }
        try follow("on-foot")
        s.press("f")
        for _ in 0..<107 {g.step(1/60,Control())}
        try check(g.state.car?.id==car.id && g.state.storey == .deck(2),"entered roof car")
        try follow("roof-driver")
        try follow("roof-window",3)
        s.press("f")
        for _ in 0..<107 {g.step(1/60,Control())}
        try check(g.state.car==nil && g.state.storey == .deck(2),"exit on roof")
        try follow("roof-outside")
        log("PASS • \(count) checks • \(captures) parking views • two portals, stairs, three heights and two slopes")
        try saveLog("meridian.txt")
    }
}
