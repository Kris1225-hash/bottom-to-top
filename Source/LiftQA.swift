import Foundation
import Metal
import simd

extension QA {
    // Deliberately posed forecourt, seat and hand-off checks. --verify lift
    // separately drives Maz from the coast to Exeter on the road network.
    func lifts()throws {
        let c=g.catalog
        let dt:Float=1/60
        s.start();s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.ui.showHUD=true
        log("Hard Shoulder FM • staged passengers • "+r.device.name+" • "+s.ui.preset.name)
        func step(_ i:Control=Control()) {
            g.step(dt,i);s.ui.seconds+=dt;s.view=s.camera.update(g,dt)
        }
        func check(_ condition:Bool,_ name:String)throws {
            guard condition else {throw GameError.message("Lift failed • "+name+" • "+g.notice)}
            log("PASS • "+name)
        }
        func shot(_ name:String)throws {try autoreleasepool {try snap(name)}}
        let cars:[Vehicle]=[.hatch,.coupe,.rally,.taxi,.classic,.van]
        for (i,model) in cars.enumerated() {
            let item=Lift.line[i]
            let m=c.site(item.start),n=c.site(item.finish)
            let prefix=String(format:"%02d-",i)+item.voice
            g.fresh();g.automatic=false;g.routeEnabled=true;g.showIntro=0;g.crowdClock=900
            if item.voice=="mags" {g.state.story=AirStory(ending:.collect,editions:[.collect])}
            var car=g.state.parked.removeFirst()
            car.model=model;car.color=model.paint;car.p=m.p;car.yaw=m.yaw
            g.enter(car);g.refresh()
            g.state.hours=[16.3,22.6,11.7,18.4,8.1,15.2][i]
            g.state.wet=[0.46,0.91,0.24,0.18,0.60,0.35][i]
            s.camera.recenter(g);s.camera.cam=0
            func signal(){
                step(Control(horn:true))
                for _ in 0..<44 {step()}
                step(Control(horn:true))
                step()
            }
            step()
            let f=dir(m.yaw),side=right(f)
            s.view=Viewpoint(eye:g.world.groundPoint(m.p+f*8-side*8,2.11),
                            target:g.world.groundPoint(m.p-f*2-side*2.31,1.12),fov:0.85)
            try shot(prefix+"-stop")
            signal()
            try check(g.state.ride?.phase == .walking,model.name+" accepts "+item.name)
            for _ in 0..<61 {step()}
            try shot(prefix+"-walk")
            for _ in 0..<420 where g.state.ride?.phase == .walking {step()}
            for _ in 0..<55 where (g.state.ride?.seated ?? 1)<0.36 {step(Control(gas:1))}
            try check(g.state.ride?.phase == .boarding && s.view.seat==nil && g.state.speed==0,"exterior interlock")
            try shot(prefix+"-door")
            if i==0 {g.store();g.load();step();try shot(prefix+"-loaded")}
            for _ in 0..<13 {step()}
            try shot(prefix+"-hips")
            for _ in 0..<150 where g.state.ride?.phase == .boarding {step()}
            try check(g.state.ride?.phase == .travelling && g.state.pillion?.progress==1,"latched and seated")
            s.camera.cam=3;s.camera.recenter(g);s.camera.recent=3;s.camera.orbit = -1.255;s.camera.lift=0.047
            step()
            try check(s.view.seat?.model==model,"passenger inside "+model.name)
            try shot(prefix+"-cabin")
            s.camera.cam=0;s.camera.recenter(g)
            s.view=Viewpoint(eye:g.world.groundPoint(m.p+f*4.4-side*2,1.41),
                             target:g.world.groundPoint(m.p-side*0.18,1.04),fov:0.61)
            try shot(prefix+"-belt")
            g.state.pos=n.p;g.state.yaw=n.yaw;g.state.car?.p=n.p;g.state.car?.yaw=n.yaw
            g.refresh();s.camera.recenter(g)
            signal()
            for _ in 0..<54 {step()}
            try check(g.state.ride?.phase == .alighting,"reversed door motion")
            try shot(prefix+"-exit")
            for _ in 0..<640 where g.state.ride != nil {step()}
            try check(g.state.lifts?.credits==1 && g.state.ride==nil && g.liftFarewell?.index==i,"home and one repair")
            try shot(prefix+"-home")
        }
        // The old occupant, the standing courier and both transfers are
        // captured from the same side. Moving the joystick here would
        // change the contact timing, so the brake is held on purpose.
        g.fresh();g.showIntro=0;g.automatic=false;g.crowdClock=999
        let m=g.world.place("truron",38)
        let hit=g.world.nearest(m.p,extended:true)
        let ref=LaneRef(id:hit.id)
        let a=g.carSample(ref,hit.along)
        let f=a.f,r=right(f)
        g.state.hours=17.31;g.state.wet=0.51
        g.state.pos=a.p+r*2.36+f*0.8;g.state.yaw=yawOf(-r)
        g.traffic=[Traffic(ref:ref,s:hit.along,speed:2,wanted:0.96,p:a.p,yaw:yawOf(f),model:.coupe,color:Vehicle.coupe.paint,lane:0)]
        g.refresh()
        let view=Viewpoint(eye:g.world.groundPoint(a.p+r*5.28-f*3.18,1.42),target:g.world.groundPoint(a.p+r*0.57,0.90),fov:0.79)
        s.view=view;try shot("theft-00")
        g.toggleVehicle()
        try check(g.displacementBlocksEntry,"slow car changes hands")
        for j in 1...270 {
            step(Control(brake:true))
            if [18,32,51,72,90,108,131,163,215,270].contains(j) {
                s.view=view;try shot(String(format:"theft-%03d",j))
            }
        }
        try check(g.displacedDrivers.first?.pose != nil && g.transfer==nil && g.state.driving,"previous driver remains on foot")
        log("PASS • \(captures) stills • staged passenger and traffic fixtures")
        try saveLog("lifts.txt")
    }
}
