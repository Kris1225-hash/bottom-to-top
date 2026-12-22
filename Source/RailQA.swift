import Foundation
import simd

extension QA {
    func clothes()throws {
        s.start();g.fresh();g.automatic=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        func check(_ b:Bool,_ text:String)throws {
            guard b else {throw GameError.message("On the Rail • "+text)}
            log("ok  "+text)
        }
        func tick(_ frames:Int=1) {for _ in 0..<frames {s.update(1.0/60)}}
        func button(_ key:PadButton) {
            for i in 0..<6 {s.pollPad(PadSample(kind:"DualSense",held:i<3 ? [key]:[]),1/60);tick()}
        }
        func shot(_ key:String)throws {try autoreleasepool{try snap("rail-"+key)}}
        func place(_ here:RagStall) {
            g.crowdClock=2400;g.people=[];g.traffic=[];g.routeEnabled=false;g.showIntro=0
            g.state.pos=here.spot;g.state.yaw=angle(here.yaw+pi);g.weather = .staged
            g.state.hours=here.region == .milton ? 19.112:13.97
            g.state.clock=200;g.state.wet=0.185;g.state.precipitation=0;g.displayed=nil
            g.refresh();s.camera.recenter(g);s.ui.showHUD=true;tick(5)
        }
        let stalls=g.catalog.ragStalls
        for here in stalls {
            let base=here.frame
            place(here)
            try check(g.ragNearby?.id==here.id,"reachable setting • "+here.town)
            if here.region == .cornwall {try shot("walk-up")}
            s.ui.showHUD=false
            s.view=Viewpoint(eye:base.at(V3(1.91,1.58,6.98)),target:base.at(V3(0,1.18,0.6)),fov:0.74)
            try shot(here.id)
        }
        let spot=try require(stalls.first,"No rag stalls")
        place(spot)
        let cash=g.state.cash
        s.press("e");tick(28)
        try check(g.fitting?.sample.coat == .courier,"open with Jo’s own clothes")
        try shot("default")
        func show(_ style:Outfit) {
            let row=spot.order.firstIndex(of:style)!
            s.hover(V2(FittingRack.x+146,FittingRack.y+Float(row)*FittingRack.h+16),true)
        }
        show(.breakwater);tick(9)
        try check(g.dressed.coat == .breakwater && g.state.clothes.wearing.coat == .courier,"preview is reversible")
        try shot("oilcloth")
        button(.south)
        try check(g.fitting?.confirmed==true && cash==g.state.cash,"one press cannot spend")
        try shot("confirm")
        button(.east)
        try check(g.fitting?.confirmed==false && cash==g.state.cash,"back cancels the offer")
        button(.south);button(.south);tick(3)
        try check(g.state.cash==cash-65 && g.state.inOilskins,"local discount and oilskin purchase")
        try shot("owned")
        button(.north);tick(27)
        try check((g.fitting?.yaw ?? 0)>1.48,"turn at the mirror with the pad")
        try shot("profile")
        button(.north);tick(36)
        try shot("bag")
        button(.west);tick(2)
        try check(g.fitting?.sample.legs == .courier,"pair with owned trousers")
        button(.south)
        try check(g.state.cash==cash-65 && g.state.clothes.wearing==RigOut(.breakwater,.courier),
                  "keep the combination without charging twice")
        button(.east);tick(11)
        try g.saves.save(g.state,nil)
        g.fresh();g.restore(try g.saves.load());g.automatic=false
        try check(g.fitting==nil && g.state.clothes.wearing==RigOut(.breakwater,.courier) && g.state.cash==cash-65,
                  "reload carries ownership, dyes and current combination")
        place(spot)
        s.press("e");tick(4)
        for item in Outfit.allCases {
            show(item);tick(3)
            try check(g.dressed.coat==item,"try on • "+item.name)
            if [.midnight,.paddock].contains(item) {try shot(item.asset)}
        }
        s.press("escape");tick(4)
        try check(g.state.inOilskins && g.state.cash==cash-65,"leave an unpurchased suit behind")
        try shot("exit")
        // A matched view with the actual old and fitted models on the same mark.
        s.ui.showHUD=false
        for item:Outfit in [.courier,.breakwater,.marshal,.midnight] {
            g.fresh();place(spot)
            if item != .courier {g.state.wardrobe=Wardrobe(bought:[item],wearing:RigOut(item))}
            g.state.yaw=spot.yaw+0.16;g.displayed=nil
            s.ui.showHUD=false
            let root=Basis(v3(spot.spot,spot.spotY),spot.yaw)
            for (side,name) in [(Float(1),"front"),(-1,"back")] {
                s.view=Viewpoint(eye:root.at(V3(0.62,1.22,side*2.91)),target:root.at(V3(0,0.94,0)),fov:0.73)
                try shot(item.asset+"-"+name)
            }
        }
        if s.ui.quality==3 {
            // Centre the reflected jacket in the glass. Keep the actor,
            // light sources, lens, exposure and shadow rays unchanged.
            let mirror=spot.mirror,centre=mirror.at(V3(0,0,0.051))
            let toBody=unit(v3(spot.spot,spot.spotY+1.111)-centre)
            let toEye=2*dot(toBody,mirror.z)*mirror.z-toBody
            let eye=centre+2.43*toEye
            s.view=Viewpoint(eye:eye,target:centre,fov:0.825)
            func photo(_ name:String,_ omit:Bool)throws->Data {
                _=try frame(name,sync:true,skipBounce:omit)
                return pixels(s.composer.color)
            }
            let off=try photo("mirror-gloss",true)
            let on=try photo("mirror-silver",false)
            g.state.wardrobe=Wardrobe(bought:[.marshal],wearing:RigOut(.marshal))
            g.displayed=nil
            let shirt=try photo("mirror-red",false)
            let w=s.composer.color.width,h=s.composer.color.height
            var hits=0,swaps=0
            for y in (h*37/100)..<(h*63/100) {
                for x in (w*45/100)..<(w*55/100) {
                    let k=(y*w+x)*4
                    if (0..<3).contains(where:{abs(Int(off[k+$0])-Int(on[k+$0]))>8}) {hits+=1}
                    if (0..<3).contains(where:{abs(Int(on[k+$0])-Int(shirt[k+$0]))>8}) {swaps+=1}
                }
            }
            try check(hits>w*h/800 && swaps>w*h/2400,"mirror centre • \(hits) pixels respond to reflection rays • \(swaps) to the jacket")
        }
        log("PASS • Back on the Rail • \(stalls.count) trading pitches • \(captures) pictures")
        try saveLog("rail.txt")
    }
}
