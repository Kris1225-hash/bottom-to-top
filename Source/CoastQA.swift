import Foundation
import Metal
import simd

extension QA {
    // The road and the sign viewed at car height. Fixed coordinates keep
    // the art studies comparable as the landscape changes around the book.
    func headland()throws {
        s.start();g.automatic=false;s.ui.showHUD=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        let w=g.world,book=g.catalog.site("end").p
        // Surveyed camera altitude from the original, unpaved site.
        // Do not lift the tripod with the new flagstones.
        let post=book+V2(0,1.66),y:Float=36.884487
        func point(_ x:Float,_ z:Float,_ h:Float)->V3 {v3(post+V2(x,z),y+h)}
        func look(_ a:V3,_ b:V3,_ f:Float=0.74) {s.view=Viewpoint(eye:a,target:b,fov:f)}
        g.fresh();g.state.parked=[];g.showIntro=0;g.state.hours=11.85;g.state.clock=151.55
        g.state.wet=0.17;g.state.precipitation=0
        g.traffic=[];g.people=[]
        let road=w.place("head",-71,-1.85)
        g.enter(Parked(id:0,p:road.p,yaw:yawOf(road.f),model:.hatch,color:Vehicle.hatch.paint))
        g.state.speed=13
        g.routeEnabled=false;g.noticeClock=0
        log("Hard Shoulder FM • The north coast • "+r.device.name+" • "+s.ui.preset.name)
        log(String(format:"Book %.2f %.2f   ground %.2f   waterline %.1f metres",book.x,book.y,y,inlet(post)))
        s.camera.recenter(g);s.view=s.camera.update(g,1/60)
        try snap("01-approach")
        let close=w.place("head",-5.12,-1.86)
        g.state.speed=0
        g.enter(Parked(id:0,p:close.p,yaw:yawOf(close.f),model:.hatch,color:Vehicle.hatch.paint))
        g.refresh();s.camera.recenter(g);s.view=s.camera.update(g,1/60)
        if opt.has("--match-views") {
            look(V3(1397.7881,39.970844,36297.99),V3(1398.1904,38.156174,36309.242),1.022)
            s.view.bank = -0.0
        }
        try snap("02-parking")
        look(point(-6.3,-17.0,2.1),point(7.15,2.1,4.7),0.97)
        try snap("03-keeper")
        look(point(2.42,-3.46,1.49),point(-0.2,0,1.27),0.81)
        try snap("04-book")
        look(point(-1.46,3.35,1.92),point(0.11,-7.43,1.12),0.81)
        try snap("05-back")
        look(point(7.31,-6.72,1.7),point(-0.62,0.14,1.44),0.58)
        g.state.hours=18.32
        try snap("06-sunset")
        g.state.hours=22.4
        try snap("07-night")
        g.state.hours=16.83
        look(point(38.4,33.1,17.2),point(0,0,5.3),0.70)
        try snap("08-south")
        look(point(-17.4,-37.6,20.4),point(13.18,25.91,5.5),0.72)
        try snap("09-north")
        log("PASS • nine matched headland views")
        try saveLog("headland.txt")
    }
}

extension QA {
    // Staged trips of different lengths at the same post. After posing,
    // action, horn, cancel and return all go through the live input path.
    func homeProof()throws {
        let pad=PadSample(kind:"DualSense"),dt=1.0/60
        let c=g.catalog,station=c.keeper!
        func next(_ key:PadButton?=nil,_ ticks:Int=1) {
            var frame=pad
            if let key {frame.held=[key]}
            for _ in 0..<ticks {s.pollPad(frame,dt);s.update(dt)}
        }
        func keyboard(_ key:String) {
            s.ui.padActive=false
            s.held.insert(key);s.press(key);s.update(dt)
            s.held.remove(key);s.update(dt)
        }
        func demand(_ ok:Bool,_ message:String)throws {
            if !ok {throw GameError.message("North coast • "+message)}
            log("PASS • "+message)
        }
        func start(_ driver:Bool,_ hour:Float,_ history:Bool=false) {
            s.start();g.automatic=false;g.showIntro=0;g.noticeClock=0;g.regionClock=0
            g.traffic=[];g.people=[];g.state.arrival=true
            g.state.hours=hour;g.state.wet=hour>19 ? 0.76:0.14;g.state.precipitation=0
            g.state.pos=c.site("end").p;g.state.yaw=0
            g.state.story=AirStory()
            if driver {
                var car=g.state.parked.removeFirst()
                car.p=station.point(-1.5,-13.3);car.yaw=0.133;g.enter(car)
                g.noticeClock=0
            }
            if history {
                g.state.miles=32.81;g.state.escapes=2;g.state.deliveries=5;g.state.done=[0,1,3,16,7]
                g.state.story=AirStory(consent:true,ending:.collect,editions:[.collect])
                g.state.lifts=LiftBook(home:[2,1,4,0])
            }
            s.ui.showHUD=true;g.refresh();s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
            s.camera.recenter(g);s.padRouter=PadRouter();s.held.removeAll()
            next(nil,5)
        }
        log("Hard Shoulder FM • The small light • staged arrivals and virtual controller input")
        start(true,21.38,true)
        try snap("01-park")
        next(.l1,6);next(nil,35)
        try demand(g.coastPip>0 && g.littleLight==nil,"first horn is a request")
        try snap("02-another")
        next(.l3,5);next(nil,60)
        try demand(g.littleLight?.replies==[2,1,4,0],"left shoulder and stick click ring the same bell")
        try snap("03-pips")
        next(nil,286)
        try demand(g.littleLight?.lit==false,"the bulb goes out after four pairs")
        try snap("04-off")
        next(nil,219)
        try demand(g.littleLight?.lit==true,"the lamp returns")
        try snap("05-on")
        next(nil,76)
        try demand(g.littleLight==nil && g.state.story?.heard.contains("smallLight/collect")==true,"Mags answers on the live cut")
        try snap("06-home")
        start(false,16.75,true)
        next(nil,20)
        try snap("07-walk")
        next(.south);next(nil,100)
        try demand(g.mode == .arrived && g.state.reached && g.state.story?.tape.last?.title.contains("Postscript")==true,"sign on foot by the light")
        try snap("08-signed")
        next(nil,1220)
        try snap("08b-pentland")
        next(.l1);next(nil,39);next(.l1,9);next(nil,40)
        try demand(g.mode == .street && g.littleLight != nil,"the walkers’ horn works from the signed book")
        try snap("09-walkers")
        next(.l1)
        try demand(g.littleLight==nil,"an extra pip ends the shot")
        start(false,9.1)
        keyboard("e")
        try demand(g.mode == .arrived && g.state.done.isEmpty,"no job required to reach the coast")
        try snap("10-free")
        keyboard("b");for _ in 0..<39 {s.update(dt)};keyboard("b")
        try demand(g.littleLight?.replies==[],"keyboard horn with no lifts")
        for _ in 0..<193 {s.update(dt)}
        try snap("11-empty")
        keyboard("e")
        try demand(g.mode == .arrived && g.littleLight==nil,"action can sign while the light is off")
        keyboard("e")
        try demand(g.mode == .street && g.state.reached,"free roam after signing")
        try snap("12-road")
        try saveLog("home.txt")
    }
}
