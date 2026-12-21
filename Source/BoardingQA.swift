import Foundation
import simd

extension QA {
    // Same camera, weather, suspension and world time in both generations.
    // The start positions here are for photography. The --bus run drives.
    func boardingStudies()throws {
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray == nil ? 2:3)
        s.start();s.photoRequested=true;s.ui.showHUD=false
        let line=g.catalog.steel
        var measurements="shot,hour,rain,clock,ex,ey,ez,tx,ty,tz,fov\n"
        func camera(_ name:String,_ eye:V3,_ target:V3,_ fov:Float)throws {
            let state=g.state
            measurements+="\(name),\(state.hours),\(state.wet),\(state.clock),\(eye.x),\(eye.y),\(eye.z),\(target.x),\(target.y),\(target.z),\(fov)\n"
            s.view=Viewpoint(eye:eye,target:target,fov:fov)
            try autoreleasepool {try snap(name)}
        }
        func stand(_ k:Int,_ age:Float?=nil,_ hour:Float=16.4,_ wet:Float=0.28)throws->Basis {
            g.fresh();g.state.pos=line.punch;g.refresh();g.action();g.chooseService();g.action()
            var trip=try require(g.state.shift,"Duty clock")
            trip.index=k
            let dock=line.stops[trip.stop]
            let id=try require(g.state.parked.firstIndex{$0.model == .wren},"The Wren")
            var bus=g.state.parked.remove(at:id)
            bus.p=dock.dock;bus.yaw=dock.yaw;g.enter(bus)
            g.state.hours=hour;g.state.wet=wet;g.state.clock=16.3+(age ?? 0)
            g.state.precipitation=wet
            if let age {
                trip.bell=true
                if trip.final && age>=trip.duration {trip.walk=age;g.state.job?.stage=2}
                else {trip.dwell=age}
            }
            g.state.job?.shift=trip;g.refresh()
            return Chassis.frame(g.catalog,bus.p,bus.yaw,.wren,true)
        }
        var bus=try stand(0)
        func cab(_ name:String,_ a:V3,_ b:V3,_ f:Float)throws {try camera(name,bus.at(a),bus.at(b),f)}
        try cab("queue",V3(-3.98,1.69,5.88),V3(-2.12,1.074,1.572),0.649)
        try cab("blind",V3(-3.65,2.17,7.68),V3(-0.54,1.57,2.32),0.649)
        bus=try stand(0,0.88)
        try cab("kerb",V3(-4.09,1.46,4.84),V3(-1.21,1.24,2.472),0.749)
        bus=try stand(0,1.71)
        try cab("tap",V3(0.121,1.907,3.23),V3(-0.597,1.547,2.541),1.012)
        try cab("open",V3(-3.58,1.5,2.498),V3(-0.423,1.33,2.501),0.798)
        bus=try stand(0,2.84)
        try cab("entry",V3(-0.06,1.79,0.529),V3(-0.701,1.59,2.617),0.996)
        bus=try stand(0,4.32)
        try cab("file",V3(-0.263,1.834,2.887),V3(-0.133,1.468,-1.593),0.841)
        bus=try stand(3,4.54)
        try cab("chairs",V3(-0.104,1.824,1.771),V3(0,1.308,-1.012),1.069)
        bus=try stand(5)
        try cab("full",V3(0.056,1.762,1.711),V3(-0.079,1.458,-1.92),0.96)
        try cab("bench",V3(-0.16,1.89,-1.211),V3(0,1.748,-3.24),0.82)
        try cab("windows",V3(4.865,1.601,-2.36),V3(0.458,1.68,-0.64),0.701)
        bus=try stand(5,nil,21.8,0.47)
        try cab("last-bus",V3(-4.49,1.58,-5.583),V3(-0.645,1.498,0.127),0.7)
        bus=try stand(5,4.9,18.5,0)
        try cab("leave",V3(-3.61,1.62,5.935),V3(-1.52,1.157,2.108),0.775)
        bus=try stand(5,8.82,18.4,0)
        try camera("change",V3(4780.537,27.084,13958.932),V3(4789.149,25.48,13956.1),0.518)
        bus=try stand(5,14.83,18.93,0.32)
        try camera("ramp",V3(4774.031,26.71,13960.13),V3(4783.71,26.08,13959.04),0.627)
        try camera("walkers",V3(4774.27,27.237,13963.41),V3(4779.06,26.14,13960.59),0.712)
        bus=try stand(5,20.74,17.85,0)
        try camera("platform",V3(4767.274,26.603,13958.571),V3(4761.21,26.32,13962.814),0.638)
        try camera("connect",V3(4750.248,27.677,13959.846),V3(4765.99,26.369,13962.03),0.409)
        bus=try stand(5,24.32,18.53,0.21)
        try camera("train",V3(4769.34,26.9,13960.073),V3(4766.56,26.29,13963.56),0.734)
        bus=try stand(5,32,18.77,0.33)
        g.state.job?.stage=3
        try camera("key",V3(4778.619,26.4,13961.515),V3(4777.291,26.208,13961.85),0.967)
        try camera("aboard",V3(4756.54,26.78,13961.492),V3(4756.58,26.37,13964.75),0.819)
        try camera("staff-slot",V3(4778.12,26.223,13961.71),V3(4777.41,26.145,13961.86),0.431)
        try camera("staff-detail",V3(4777.856,26.264,13962.089),V3(4777.41,26.145,13961.86),0.452)
        bus=try stand(5,24.15,18.1,0.36)
        g.toggleVehicle();g.transfer=nil
        g.state.pos=V2(4779.78,13961.47);g.state.yaw = -pi/2;g.refresh()
        try camera("staff-hand",V3(4778.885,26.311,13962.504),V3(4779.49,26.179,13961.762),0.632)
        try camera("staff-walk",V3(4777.976,26.398,13963.327),V3(4779.755,26.13,13961.493),0.809)
        try measurements.write(to:out.appendingPathComponent("cameras.csv"),atomically:true,encoding:.utf8)
    }
}
