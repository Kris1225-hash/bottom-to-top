import Foundation
import simd

// Fixed in-game plates. Run an old and a new executable with the same options.
// Each picture records the exact camera and weather used for comparison.
extension QA {
    func lookbook() throws {
        let w=g.world
        let wanted=Set(opt.read("--only").split(separator:",").map(String.init))
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray == nil ? 2:3)
        s.start()
        s.photoRequested=true
        s.ui.showHUD=false
        var positions="shot,hour,rain,clock,ex,ey,ez,tx,ty,tz,fov\n"
        func setup(_ hour:Float=15.6,_ rain:Float=0) {
            g.fresh();g.automatic=false;g.routeEnabled=false
            g.tireSpin=0;g.state.hours=hour;g.state.clock=3.21;g.state.wet=rain
        }
        func car(_ m:RoadSample,_ model:Vehicle = .hatch) {
            var car=g.state.parked.removeFirst()
            car.p=m.p;car.yaw=yawOf(m.f);car.model=model;car.color=model.paint
            g.enter(car)
        }
        func shot(_ group:String,_ name:String,_ eye:V3,_ target:V3,_ fov:Float)throws {
            guard wanted.isEmpty || wanted.contains(name) || wanted.contains(group) else {return}
            s.view=Viewpoint(eye:eye,target:target,fov:fov)
            let scene=g.state
            positions+="\(name),\(scene.hours),\(scene.wet),\(scene.clock),\(eye.x),\(eye.y),\(eye.z),\(target.x),\(target.y),\(target.z),\(fov)\n"
            try autoreleasepool {try snap(name)}
        }
        func street(_ group:String,_ name:String,_ node:String,_ d:Float,_ hour:Float,_ rain:Float,_ e:V3,_ t:V3,_ fov:Float,_ model:Vehicle = .hatch)throws {
            setup(hour,rain)
            let m=w.place(node,d,-2)
            car(m,model)
            g.step(1/60,Control())
            func pt(_ v:V3)->V3 {w.groundPoint(m.p+right(m.f)*v.x+m.f*v.z,v.y)}
            try shot(group,name,pt(e),pt(t),fov)
        }
        try street("towns","wet-truro","truron",56,16.94,0.94,V3(2.94,1.22,-8),V3(0,1.43,2.4),0.78)
        try street("towns","truro-terraces","truron",18,10.8,0.6,V3(3,2,-9),V3(-8,3.4,15),0.85)
        try street("towns","night-milton-keynes","h6s",-51,22.67,0.22,V3(3.4,2.2,-8.4),V3(-1,2.9,8.5),0.8,.coupe)
        try street("towns","mk-grid","h5s",-21,21.72,0.57,V3(-1.3,14.5,-19),V3(0,1,38),0.88,.taxi)
        try street("towns","midlands","leicester",-88,14.2,0,V3(3,2.9,-7),V3(7.2,3,12),0.92,.van)
        try street("towns","yorkshire","don",-101,16.35,0.1,V3(-2,2,-10),V3(5.2,2.71,16),0.76,.classic)
        try street("towns","scotland","pitlochry",-45,16.3,0.61,V3(2.1,2.33,-8.8),V3(0.4,2,14),0.85,.rally)
        try street("landmarks","a9-bridge","inverness",100,10.53,0.26,V3(1.05,2.1,-8.8),V3(0,6.15,22),0.935,.rally)
        try shot("landmarks","a9-firth",V3(713,21,31305),V3(800,12,31398),0.617)
        for (file,x,z,dx,dz) in [("antrim",Float(-7594),Float(10268),Float(-46),Float(-13)),("orkney",-15342,35800,54,12)] {
            setup(16.21,0.33)
            let p=V2(x,z),f=unit(V2(dx,dz))
            car(RoadSample(p:p+f*8,f:f,s:0),.classic)
            try shot("towns",file,w.groundPoint(p,2.6),w.groundPoint(p+f*19,3.1),0.89)
        }
        for v in Vehicle.allCases {
            setup(15.21)
            let m=w.place("lizard",36,-1.54),base=w.groundPoint(m.p)
            car(m,v)
            g.state.steer = -0.17
            let size=max(v.length*0.228,v.height*0.535)
            let front=base+V3(-3.53,1.66,3.88)*size
            let rear=base+V3(3.82,1.52,-3.93)*size
            for (side,point) in [("front",front),("rear",rear)] {
                try shot("cars","car-\(v.rawValue)-\(side)",point,base+up*v.height*0.48,0.61)
            }
        }
        setup(14.81)
        let home=V2(-3.54,17.3)
        g.state.pos=home;g.state.yaw=0.49
        g.state.parked.removeFirst()
        g.state.velocity=V2(0.3,1.22);g.state.stepPhase=1.9
        try shot("people","courier",w.groundPoint(home+V2(2.13,2.54),1.34),w.groundPoint(home,0.96),0.708)
        try shot("people","rucksack",w.groundPoint(home+V2(-0.41,-3.51),1.14),w.groundPoint(home,0.94),0.68)
        for (idx,k) in [-3,-2,-1,1,2,3].enumerated() {
            let u=Float(k)
            let p=home+V2(u*1.15,0.34*abs(u))
            let actor=Walker(ref:LaneRef(id:0),s:0,p:p,yaw:0.1-u*0.17,phase:Float(idx)*2.06,pace:1.21,timer:10,clothing:idx*7+3,side:1,height:1+0.07*cos(u*3))
            g.people.append(actor)
        }
        try shot("people","characters",w.groundPoint(home+V2(0.3,7.6),1.38),w.groundPoint(home,0.9),0.694)
        func landmark(_ name:String,_ p:V2,_ e:V3,_ h:Float,_ fov:Float) throws {
            setup(16.19)
            g.state.pos=p+V2(0,-7)
            let base=w.groundPoint(p)
            try shot("landmarks",name,base+e,base+up*h,fov)
        }
        try landmark("lizard-light",V2(17,-13),V3(-17,5.6,32),11.8,0.864)
        try landmark("dunnet-light",V2(1417,36325),V3(-19,3.4,-32),11.9,0.86)
        try landmark("tide-fm",w.nodes["surf1"]!+V2(0,23),V3(8,3.3,-18),3.2,0.664)
        // Fixed street-level studies also work in the pre-art executable.
        // Keep the camera independent of the lot order, roof bounds and LOD.
        if !wanted.isEmpty {
            func study(_ name:String,_ x:Float,_ z:Float,_ angle:Float,_ range:Float,_ h:Float,
                       _ lateral:Float=3.7,_ raised:Float=2.25,_ fov:Float=0.76,_ hour:Float=14.96) throws {
                guard wanted.contains("studies") || wanted.contains(name) else {return}
                setup(hour)
                let q=V2(x,z),r=Basis(v3(q,grade(z)),angle)
                let eye=r.at(V3(lateral,raised,range))
                g.state.pos=xz(eye)+dir(angle)*4.5
                try shot("studies",name,eye,r.at(V3(0,h,0)),fov)
            }
            try study("granite",244.28407,1186.6475,2.676801,19.2,3.74)
            try study("harbour",397.94275,1368.175,-1.583183,18.25,4.23)
            try study("inn",-20.2,16,pi/2,22.4,4.07,-6,2.08,0.741)
            try study("brick",5600.3203,9461.758,1.9475913,18.64,3.96)
            try study("grit",4988.7246,15596.857,-0.24565059,20.2,4.5)
            try study("harl",1581.5294,23840.217,-1.7651865,19.26,4.16)
            try study("croft",1045.4958,27031.586,-1.0013396,17,2.86)
            try study("linen",-7530.0786,10275.919,-2.8815625,21.4,4.14)
            try study("island",-15212.638,35825.37,-0.17868286,16.87,2.96)
            try study("grid",5413.1123,8511.012,pi/2,23,5.69,5.6,2.94,0.81,18.97)
            try study("forge",4594.331,13562.48,-3.0904367,23.54,5.3,6.8,3.81,0.815)
            try study("southwave",22,50,-pi/2,20.7,4.07,6.2,2.41,0.76,19.66)
            try study("callbox",-8,27,pi,3.52,1.245,1.47,1.28,0.896)
            try study("tape",-9.9,12,pi,2.65,0.739,1.17,1.48,0.727)
            try study("workshop",-120.58305,808.5614,2.1576598,18.36,2.71,4.5,2.14,0.7)
            try study("relay",5211,8554,-pi/2,3.61,0.86,-1.67,1.75,0.64)
            try study("postcard",-118.223785,615.21533,pi-0.17400676,3.18,0.88,-0.9,1.58,0.646)
            try study("elm",373.25705,1359.3535,1.437044,9,2.73,-0.9,1.96,0.81)
            try study("pine",1249.5415,27529.49,3.4618878,18.7,6.41,-2.7,1.91,0.91)
            try study("oak",399.87265,1506.6809,4.5324454,10.4,3.22,2.2,2.03,0.829)
            try study("south-beacon",17,-13,-0.25,33.9,11.55,-13,4.37,0.84,22.75)
            try study("north-beacon",1417,36325,pi,35.4,12,17.5,4.7,0.86,23.46)
            try study("spire",-42.73001,1031.9631,0.6989794,44.6,12.85,-23.2,2.95,0.791)
        }
        setup(16.8)
        let start=g.catalog.site("belfast").p
        car(RoadSample(p:start,f:V2(0,1),s:0),.hatch)
        g.action()
        guard let v0=g.passage else {throw GameError.message("Missing Northline crossing")}
        let f=v0.direction,side=right(f)
        g.passage?.elapsed=2.44
        try shot("ship","car-ramp",v3(v0.boat-f*30+side*12.5,7.7),v3(v0.boat-f*6.1,3.3),0.689)
        g.passage?.elapsed=Passage.terminal
        g.advancePassage(v0.plan.duration*0.21)
        let p=g.passage!.boat
        try shot("ship","ferry",v3(p+f*19-side*26,4.26),v3(p,3.24),0.769)
        try shot("ship","stern",v3(p-f*23+side*18.5,11.4),v3(p-f*2.61,3.92),0.784)
        guard captures>0 else {throw GameError.message("Unknown lookbook selection")}
        try positions.write(to:out.appendingPathComponent("cameras.csv"),atomically:true,encoding:.utf8)
        try saveLog("lookbook.txt")
    }
}
