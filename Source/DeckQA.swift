import Foundation
import simd

extension QA {
    /// Posed lighting and visibility checks. The control-driven ramp test
    /// is separate so a successful photograph can't pass the driving test.
    func meridian()throws {
        typealias M=MultiStorey
        s.ui.quality=opt.int("--quality",3)
        if opt.has("--dealership") {try dealership();return}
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
        if opt.has("--jump") {
            typealias J=CabJump
            weather(16.86,0.058)
            g.crowdClock=900
            let p=J.at(0,-32)
            g.enter(Parked(id:9797,p:p,yaw:J.yaw,model:.cairn,color:CairnSix.factoryColour,storey:.deck(0)))
            g.state.cabJump=J(carID:9797)
            let contacts=g.state.contacts
            var queue:[Float]=[5833.6,5841.6,5845.9,5849.3,5855.36,5867.19,5883.83,5896]
            func still(_ name:String,_ a:V3,_ b:V3,_ f:Float=0.816)throws {
                s.view=Viewpoint(eye:a,target:b,fov:f)
                try autoreleasepool {try snap(name)}
            }
            for _ in 0..<860 where !queue.isEmpty && g.mode == .street {
                let j=g.state.cabJump,grade=g.state.carrierPose.map{sin($0.pitch)*0.52} ?? 0
                let pedal=clamp((32/2.23694-g.state.speed)*0.55+0.04+grade,-0.65,1)
                let steer=clamp(-J.local(g.state.pos).x*0.22,-0.25,0.25)
                let drive=j?.result==nil ? Control(gas:pedal,steer:j?.phase == .airborne ? 0:steer):Control(gas:1)
                g.step(1/60,drive)
                if let x=queue.first,g.state.pos.x>=x {
                    queue.removeFirst()
                    let n=8-queue.count,h=g.state.carrierPose?.y ?? g.catalog.contactY(g.state.pos)
                    let middle=v3(g.state.pos,h+0.698)
                    try follow("v8-"+String(n))
                    if n==2 {try still("v8-ramps",middle+V3(-4,1.233,-6.24),middle+V3(1,0.29,0))}
                    if n==4 {
                        try check(g.state.carrierElevated,"in flight over truck")
                        try still("v8-cab",V3(5854.211,17.894,8548.3),middle-V3(1.22,1.19,0),0.734)
                        try still("v8-clear",V3(5855.19,16.681,8558.83),middle-V3(0.522,0.43,0),1.062)
                    }
                    if n==5 {try still("v8-leap",V3(5865,17.17,8544),middle-V3(4.086,1.859,0),0.717)}
                    if n==7 {try still("v8-arcade",V3(5861,17.12,8552),middle-V3(0,-0.96,1.5),0.743)}
                    log("V8 • "+String(n)+" position "+String(describing:middle)+" mph "+String(g.state.mph))
                }
            }
            try check(queue.isEmpty && g.state.contacts==contacts && g.state.cabJump?.result == .clean,"full V8 escape through the passage")
            g.state.cabJump=nil
            fix(CodShop.counter,nil,pi/2)
            weather(21.33,0.832)
            try still("cod-shop",V3(5864.89,16.772,8544),V3(5875,16.98,8548.11),0.762)
            try check(g.chipOrder,"chippy counter reachable")
            log("PASS • V8 full jump and escape, "+String(captures)+" angles")
            try saveLog("jump.txt")
            return
        }
        if opt.has("--basin") {
            typealias L=LongStay
            weather(16.67)
            fix(L.lookout,nil,-pi/2+L.yaw)
            let hull=L.hull(g.state.clock)
            func berth(_ name:String,_ a:V3,_ b:V3,_ f:Float=0.812)throws {
                s.view=Viewpoint(eye:hull.at(a),target:hull.at(b),fov:f)
                try autoreleasepool {try snap(name)}
            }
            try check(ArtLibrary.shared?["longstay",0] != nil,"boat mesh")
            try berth("marina",V3(8.9,13.75,-5.53),V3(2.96,0.90,-0.08),0.964)
            try berth("mooring",V3(3.11,2.51,9.27),V3(-0.38,1.053,3.854),0.944)
            try berth("longstay",V3(3.19,2.46,-7.73),V3(0.046,1.525,-4.862),0.846)
            try berth("stern",V3(-2.91,2.01,-9.931),V3(0.509,1.323,-5.942),0.802)
            try berth("basket",V3(2.5,2.941,0.248),V3(0.412,1.583,-1.086),0.988)
            try follow("basin-walk")
            let (bird,_,_)=L.mallard(0,g.state.clock)
            s.view=Viewpoint(eye:bird.at(V3(-1.07,0.56,0.842)),target:bird.at(V3(0,0.061,-0.516)),fov:0.844)
            try snap("mallards")
            try check(abs(L.local(xz(bird.p)).x+15.87)>0.95 && L.isWater(xz(bird.p)),"duck in basin")
            fix(L.gangway,nil,L.yaw-pi/2)
            for _ in 0..<57 {g.step(1/60,Control(gas:1,camera:L.yaw-pi/2))}
            try check(g.atLongStay && length(g.state.velocity)<0.079,"walked across the aft gate and stopped at the rail")
            for _ in 0..<18 {g.step(1/60,Control())}
            try follow("aboard")
            try berth("tiller",V3(-1.989,2.127,-9.964),V3(0.31,1.614,-5.968),0.814)
            weather(20.6,0.159)
            try berth("evening",V3(-5.71,1.65,-6.3),V3(-0.063,1.52,-1.521),0.926)
            try berth("basin-approach",V3(21.379,2.67,-6.32),V3(12.51,1.815,0.122),0.847)
            log("PASS • Long Stay • "+String(captures)+" angles")
            try saveLog("basin.txt")
            return
        }
        if opt.has("--boulevards") {
            func town(_ name:String,_ a:V3,_ b:V3,_ f:Float)throws {
                fix(xz(a),nil,yawOf(xz(b-a)))
                s.view=Viewpoint(eye:a,target:b,fov:f)
                try autoreleasepool {try snap(name)}
            }
            if opt.has("--shopfronts") {
                let lots=g.catalog.tiles.values.flatMap{$0}.filter{$0.frontage == .grid}.sorted{$0.seed<$1.seed}
                for style in GridShop.allCases {
                    let group=lots.filter{$0.gridShop(StreetPlan($0,.grid))==style}
                    let radius:Float=25
                    func candidate(_ shop:Lot)->Bool {
                        let front=dir(shop.yaw)
                        let a=shop.p+front*(shop.size.z*0.5+0.71)
                        let b=shop.p+front*radius+right(front)*6
                        return shop.size.x<28 && g.catalog.clear(a,b) && g.catalog.clearForFoot(b,1.2)
                    }
                    log(style.rawValue+"   "+String(group.count)+" fronts")
                    guard let shop=group.first(where:candidate) ?? group.first else {
                        throw GameError.message("No street frontage for "+style.rawValue)
                    }
                    let a=Basis(v3(shop.p,shop.height),shop.yaw)
                    log(style.rawValue+"   "+String(shop.seed)+"   "+String(describing:shop.p))
                    weather(14.39)
                    try town("mk-"+style.rawValue,a.at(V3(6,3.94,radius)),a.at(V3(0,6.64,0)),0.858)
                    let front=shop.size.z*0.5
                    try town("mk-"+style.rawValue+"-window",a.at(V3(-5,1.69,front+6.24)),a.at(V3(0,2.42,front)),0.916)
                    weather(21.9,0.86)
                    try town("mk-"+style.rawValue+"-lit",a.at(V3(6,3.94,radius)),a.at(V3(0,6.64,0)),0.858)
                }
            }
            weather(15.84)
            if opt.has("--shopfronts") {
                try town("mk-service",V3(5449.5,20.4,7953.5),V3(5438.5,16.4,7959.9),0.82)
                try town("mk-clay",V3(5368.6,20.5,7876.9),V3(5372.9,16.6,7891.9),0.82)
                try town("mk-pocket",V3(5373.6,20.1,7983.0),V3(5363.1,16.4,7970.2),0.81)
                try town("mk-office",V3(5550.2,20.7,8757.7),V3(5550,16.15,8786.7),0.80)
            }
            try town("mk-h6",V3(5814,18.27,8619),V3(5798,17.48,8590),0.749)
            try town("mk-court",V3(5317.83,21,8753.61),V3(5290,16.39,8723),0.859)
            try town("mk-garden",V3(5801.5,42,8577.1),V3(5748.5,15.35,8539.3),0.779)
            try town("mk-kerb",V3(5852.86,16.8,8511.45),V3(5855.23,15.25,8509.1),0.889)
            try town("mk-walk",V3(5756.51,16.7,8608.4),V3(5756.62,16.35,8550.8),0.839)
            weather(22.27,0.872)
            try town("mk-v8",V3(5853.38,17.65,8574.74),V3(5841.06,15.93,8571.27),0.799)
            try town("mk-wet",V3(5816,17.70,8617),V3(5798.79,17.57,8590),0.811)
            log("PASS • Boulevards • "+String(captures)+" angles")
            try saveLog("boulevards.txt")
            return
        }
        if opt.has("--pitch") {
            typealias Z=ComfortZone
            let local=v3(Z.centre,Z.level)
            func shot(_ name:String,_ a:V3,_ b:V3,_ fov:Float=0.9)throws {
                s.view=Viewpoint(eye:local+a,target:local+b,fov:fov)
                try autoreleasepool {try snap(name)}
            }
            for name in ["comfortzone","salesdesk","clubchair","zonecup","plipper"] {
                try check(ArtLibrary.shared?[name,0] != nil,name+" on disk")
            }
            weather(15.76)
            fix(Z.meet,nil,0)
            try shot("pitch-gate",V3(-1.78,2.27,-23.67),V3(0,1.54,1.76),0.891)
            try shot("pitch-stock",V3(13.04,8.26,-13.681),V3(-3.83,1,2.86),1.045)
            try shot("pitch-front",V3(-4.17,2.26,-1.37),V3(0,1.867,7.7),0.824)
            try shot("pitch-desk",V3(-1.68,1.49,7.78),V3(-0.016,1.233,10.42),0.841)
            try shot("pitch-cups",V3(0.212,1.22,8.409),V3(-0.034,0.783,9.251),0.741)
            try shot("pitch-rack",V3(1.079,1.631,12.44),V3(1.351,1.61,13.498),1.021)
            fix(Z.startFeet,nil,0)
            try follow("pitch-door")
            fix(Z.meet,nil,0)
            try follow("pitch-host")
            weather(22.16,0.881)
            try shot("pitch-late",V3(-8.176,2.29,-10.84),V3(1.586,1.221,5.544),0.884)
            try shot("pitch-shut",V3(2.553,1.536,8.119),V3(-0.58,1.146,10.115),0.916)
            log("PASS • \(captures) showroom views")
            try saveLog("pitch.txt")
            return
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
