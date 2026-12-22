import Foundation
import simd

extension QA {
    /// Road rules in context. Use the gameplay camera and mirrors on the
    /// normal left-hand lane, first with and then without the instrument HUD.
    func wayfinding()throws {
        let sample=["h8-n","v7h8-s","h6-s","h6-w","truro-s","truro-e-2","truro-w",
                    "sheffield-e","exeter-s","penrith-e","town-leicester-n","town-leeds-s",
                    "boundary-13-n","boundary-9-n","isle-scilly/strand","isle-antrim/abbey"]
        let chosen=Set(opt.read("--only",sample.joined(separator:",")).split(separator:",").map(String.init))
        let w=g.world
        var shots=0, manifest="id,model,lights,distance,speed_mps,top_px,bottom_px\n"
        for (idx,key) in chosen.sorted().enumerated() {
            guard let b=g.catalog.roadGuide.signs.first(where:{$0.key==key})
                else {throw GameError.message("Unknown sign "+key)}
            let portal=b.form == .skygantry
            let car:Vehicle=key=="h8-n" ? .hatch:idx%3==1 ? .van:idx%3==2 ? .coupe:.hatch
            let dark=key=="h6-s" || key=="town-leeds-s" || key=="sheffield-e" || key=="boundary-9-n"
            let wet:Float=key.contains("truro") || key=="v7h8-s" ? 0.58:0
            for distance in (portal ? [40,25]:[25,15]) {
                let m=b.road(w,Float(distance))
                g.fresh();g.automatic=false;g.routeEnabled=false;g.showIntro=0
                var a=g.state.parked.removeFirst()
                a.p=m.p;a.yaw=yawOf(m.f);a.model=car;a.color=car.paint
                g.enter(a)
                g.state.hours=dark ? 22.18:14.2;g.state.clock=3.16;g.state.wet=wet
                g.step(1/60,Control())
                g.state.speed=w.roads[b.via.id].style.limit
                s.camera.recenter(g);s.camera.cam=3
                s.view=s.camera.update(g,1/60)
                s.photoRequested=distance != 25
                let name=key.replacingOccurrences(of:"/",with:"-")+"-"+String(distance)
                let centre=b.root+up*b.centre
                guard let top=s.view.project(centre+up),let bottom=s.view.project(centre-up),
                      abs(top.x)<1 && abs(top.y)<1 && abs(bottom.y)<1 && s.view.seat?.model==car
                    else {throw GameError.message("Off windscreen "+name)}
                manifest+="\(key),\(car.name),\(dark ? 1:0),\(distance),\(g.state.speed),\(Int((1-top.y)*540)),\(Int((1-bottom.y)*540))\n"
                try autoreleasepool {try snap(name)}
                shots+=1
            }
        }
        log("PASS • \(shots) cockpit views • \(chosen.count) approaches")
        try manifest.write(to:out.appendingPathComponent("drivers.csv"),atomically:true,encoding:.utf8)
        try saveLog("check.txt")
    }
    func drivingSeat()throws {
        s.ui.quality=opt.int("--quality",3)
        s.start()
        if opt.has("--signs") {try wayfinding();return}
        if opt.has("--movie") {try seatReel();return}
        let w=g.world
        var stages:[(Vehicle,String,Float,Float,Float)]=[
            (.hatch,"truron",56,16.94,0.94),(.coupe,"h6s",-51,22.67,0.22),
            (.van,"leicester",-88,11.6,0),(.rally,"inverness",100,10.53,0),
            (.taxi,"h5s",-21,21.72,0.57),(.classic,"don",-101,16.35,0),
            (.patrol,"pitlochry",-45,15.25,0.73),(.truck,"glen",255,8.13,0),(.wren,"don",73,17.43,0.54)]
        let only=opt.int("--car",-1)
        if ArtLibrary.shared?[Vehicle.cairn.asset,0] != nil || only==Vehicle.cairn.rawValue {
            _=try require(ArtLibrary.shared?[Vehicle.cairn.asset,0],"Pack the Cairn before checking its cockpit")
            stages.append((.cairn,"h5n",114,18.46,0.73))
        }
        if only>=0 {
            stages=stages.filter{$0.0.rawValue==only}
            if stages.isEmpty {throw GameError.message("Unknown cockpit vehicle")}
        }
        s.photoRequested=true
        func point(_ index:Int,_ yaw:Float=0,_ lift:Float=0){
            s.camera.recenter(g);s.camera.cam=index
            s.camera.recent=1;s.camera.orbit=yaw;s.camera.lift=lift
            s.view=s.camera.update(g,1/60)
        }
        func photo(_ name:String)throws {
            try autoreleasepool {try snap(name)}
            guard (s.view.seat != nil) == !r.dashLabels.isEmpty else {throw GameError.message("instrument leak • "+name)}
        }
        for (v,node,m,hour,rain) in stages {
            g.fresh();g.automatic=false;g.routeEnabled=false;g.showIntro=0
            let road=w.place(node,m,-2)
            var car=g.state.parked.removeFirst()
            car.p=road.p;car.yaw=yawOf(road.f);car.model=v;car.color=v.paint
            g.enter(car)
            g.state.station=1;g.state.hours=hour;g.state.clock=3.21;g.state.wet=rain
            g.step(1/60,Control())
            g.state.speed=23.8
            let id=String(v.rawValue)
            point(2);try photo(id+"-bonnet")
            point(3);try photo(id+"-seat")
            guard s.view.seat?.model==v else {throw GameError.message("wrong driving position")}
            point(3,-0.48,0.29);try photo(id+"-dash")
            if v == .cairn {
                point(3,-0.851,0.107);try photo(id+"-passenger")
                point(3,0.851,0.096);try photo(id+"-offside")
                g.state.steer=1;point(3);try photo(id+"-lock")
                g.state.steer=0
            }
            if v == .wren {
                point(3,-1.166,0.329);try photo(id+"-entry")
                point(3,0.834,0.163);try photo(id+"-offside")
                point(3,-0.364,0.18);try photo(id+"-radio")
                point(3,0.0,0.08);try photo(id+"-readout")
            }
            if v == .hatch {
                g.state.clock=4.07;g.state.steer=0.42
                point(3);try photo(id+"-return")
                for lock:Float in [-1,-0.55,0,0.55,1] {
                    g.state.steer=lock;point(3)
                    try photo("steering-"+String(Int(100+100*lock)))
                }
                point(3,1.204,0.132);try photo(id+"-side")
                s.camera.back=true
                s.view=s.camera.update(g,1/60)
                try photo(id+"-rear")
                s.camera.back=false
                s.photoRequested=false
                point(3);try photo(id+"-hud")
                s.photoRequested=true
            }
            if v == .rally {
                point(3,0.0)
                try photo("mirror-centre")
                guard r.wingCount==1 else {throw GameError.message("hidden left mirror still rendering")}
                point(3,-1.03);try photo("mirror-left")
                guard r.wingCount==1 else {throw GameError.message("wrong passenger view")}
                point(3,0.74);try photo("mirror-right")
                guard r.wingCount==1 else {throw GameError.message("wrong driver view")}
                g.state.parked.removeAll()
                point(3);try photo("mirror-clear")
                let a=pixels(r.mirror)
                g.state.parked.append(Parked(id:0,p:road.p-road.f*9,yaw:car.yaw,model:.van,color:0xd22f48))
                try photo("mirror-van")
                let b=pixels(r.mirror)
                var changed=0
                for i in stride(from:0,to:a.count,by:4) {
                    if abs(Int(a[i+2])-Int(b[i+2]))+abs(Int(a[i+1])-Int(b[i+1]))>25 {changed+=1}
                }
                log("Van nine metres behind • \(changed) rear pixels changed")
                guard changed>300 else {throw GameError.message("rear view stale")}
            }
        }
        s.photoRequested=false
        g.state.speed=0
        point(0)
        func pad(_ pressed:Set<PadButton>) {
            s.pollPad(PadSample(kind:"DualSense",held:pressed),1/60)
            s.update(1/60)
        }
        pad([])
        for _ in 0..<3 {pad([.down]);pad([])}
        guard s.view.seat != nil else {throw GameError.message("pad cycle into cab")}
        pad([.east])
        guard s.view.seat==nil && s.camera.back else {throw GameError.message("pad glance behind")}
        pad([])
        guard s.view.seat != nil else {throw GameError.message("pad release rear")}
        pad([.down]);pad([])
        guard s.camera.cam==0,s.view.seat==nil else {throw GameError.message("pad cycle back")}
        log("PASS • \(stages.count) driving positions, bonnet comparison, mirror and D-pad cycle")
        try saveLog("cabins.txt")
    }
}

extension QA {
    func seatReel()throws {
        let movie=try ReelWriter(self,"Right hand drive")
        let w=g.world
        let sequence:[(Vehicle,String,String,Float,Float,Float,Float,Int)]=[
            (.hatch,"Truro","truron",-34,16.84,1,15.3,486),
            (.coupe,"Milton Keynes","h6s",-58,22.72,0.73,19.6,583),
            (.classic,"Sheffield","don",-130,15.36,0,20.2,453),
            (.truck,"Highland pass","drum",-75,8.19,0,18.9,441),
            (.rally,"Kessock Bridge","inverness",2,12.51,0,25.2,595)]
        log("Driver's seat • 60 Hz • "+s.ui.preset.name+" • "+r.device.name)
        for (model,name,node,start,hour,rain,cap,ticks) in sequence {
            s.start();g.automatic=false;g.routeEnabled=false;g.showIntro=0;s.ui.showHUD=false
            let at=w.place(node,start).s
            let pilot=RoadTest(g,part:"intro")
            var road=Trail(name,cap)
            road.follow(w,at,at+550);road.plan()
            pilot.actions=[.drive(road)]
            let p=road.path[0],yaw=yawOf(w.sample(w.main,at).f)
            g.state.parked.removeAll{$0.id==0 || distance_squared($0.p,p)<100}
            g.enter(Parked(id:0,p:p,yaw:yaw,model:model,color:model.paint))
            g.state.clock=5.404;g.state.hours=hour;g.state.precipitation=rain;g.state.wet=rain
            g.state.station=1;g.state.speed=cap*0.52
            s.camera.cam=3;s.camera.recenter(g)
            for tick in 0..<ticks {
                try autoreleasepool {
                    let move=pilot.tick(g)
                    g.step(1/60,move)
                    s.ui.seconds+=1/60
                    if model == .classic || model == .truck {
                        let z=Float(tick)
                        let amount=ease(120,210,z)*(1-ease(254,352,z))
                        s.camera.orbit=(model == .classic ? -0.574:0.33)*amount
                        s.camera.lift=(model == .classic ? 0.203:0.046)*amount
                        s.camera.recent=1
                    }
                    s.view=s.camera.update(g,1/60)
                    try movie.push(self,tick==0)
                }
            }
            log("\(name) • \(model.name) • \(ticks) frames • \(g.state.contacts) contacts • \(g.state.mph) mph")
            guard pilot.issue==nil,g.state.driving,g.state.contacts==0,r.stream.missingCentre==0 else {
                try movie.close()
                throw GameError.message(pilot.issue ?? "Drive issue in "+name)
            }
        }
        try movie.close()
        log("PASS • \(movie.count) frames and \(movie.ticks*800) stereo samples • cuts between drives")
        try saveLog("driver.txt")
    }
}
