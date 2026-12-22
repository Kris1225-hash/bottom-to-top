import Foundation
import Metal
import simd

extension QA {
    // Controlled garage poses use the same session key handling, shop quotes,
    // image composition and save round trips as interactive play.
    func workshop()throws {
        s.start()
        g.automatic=false
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.ui.showHUD=true
        log("Hard Shoulder FM • workshop • "+r.device.name+" • "+s.ui.preset.name)
        func check(_ ok:Bool,_ why:String)throws {
            guard ok else {throw GameError.message("Workshop • "+why+" • "+g.notice)}
            log("PASS • "+why)
        }
        func shot(_ name:String)throws {
            s.update(1/60)
            try autoreleasepool {try snap(name)}
        }
        let short=opt.has("--short")
        let only=opt.int("--car",-1)
        for v in Vehicle.allCases where only>=0 ? v.rawValue==only:!short || [.hatch,.classic,.van,.wren].contains(v) {
            if v == .cairn && ArtLibrary.shared?[v.asset,0] == nil {
                if only==v.rawValue {throw GameError.message("Pack the Cairn before checking its workshop shots")}
                continue
            }
            let site=g.catalog.site("shop"+String(v == .cairn ? 3:v.rawValue))
            g.fresh();g.showIntro=0;g.automatic=false;g.crowdClock=999
            var car=g.state.parked.removeFirst()
            car.model=v;car.color=v.paint;car.p=site.p;car.yaw=site.yaw
            car.hp=74
            g.enter(car);g.state.cash=690;g.refresh()
            s.press("e")
            try check(g.mode == .shop && g.closest?.id==site.id,"enter "+site.title+" in "+v.name)
            let label=v.asset
            // Project each original model vertex over the full orbit for
            // every elevation. The detail lens intentionally crops the car.
            let body=try require(ArtLibrary.shared?[v.asset,0],"model for shop camera")
            var vertices=Set<V3>()
            for part in body.parts {for group in part.pieces {for t in group.faces {
                vertices.insert(t.a+part.pivot);vertices.insert(t.b+part.pivot);vertices.insert(t.c+part.pivot)
            }}}
            var fits=true
            for index in 0..<36 {
                var rig=g.workshop;rig.orbit=Float(index)*tau/36
                rig.pitch=Float([-0.82,0,1.9][index%3])
                let cam=rig.viewpoint(v),vp=cam.vp(16/9)
                for vertex in vertices {
                    let xy=vp*V4(vertex,1)
                    if xy.w<=0.105 || xy.x/xy.w < -0.93 || xy.x/xy.w>0.23 || abs(xy.y/xy.w)>0.64 {fits=false;break}
                }
            }
            try check(fits && vertices.count>36,"bumper, roof and wheel clearance over 36 views")
            try shot(label+"-stock")
            s.press("down");s.press("right")
            try check(g.workshop.row == .paint && g.state.car?.color==v.paint && g.state.cash==690,"paint preview is free")
            for _ in 0..<(v.rawValue%9+1) {s.press("right")}
            if g.workshop.paint==v.paint {s.press("right")}
            let colour=g.workshop.paint
            if !short || v == .hatch {try shot(label+"-paint")}
            s.press("return");s.press("down")
            let choice=v.rawValue%3+1
            for _ in 0..<choice {s.press("right")}
            try check(g.state.car?.rimID==0 && g.state.cash==650 && g.state.car?.color==colour,"payment commits colour alone")
            g.noticeClock=0
            s.press("c")
            try shot(label+"-wheels")
            if v == .hatch {
                for j in 2...3 {s.press("right");try shot(label+"-rim"+String(j))}
                s.press("left");s.press("left")
            }
            s.press("e");s.press("e")
            try check(g.state.car?.rimID==choice && g.state.cash==525,"no duplicate charge")
            s.press("c");s.press("down")
            if !short || v == .classic {try shot(label+"-rear")}
            s.press("e");s.press("c");g.noticeClock=0
            try shot(label+"-tune")
            s.press("up");s.press("right");s.press("escape");s.update(1/60)
            try check(g.mode == .street && g.state.tuning==1 && g.state.cash==175 && g.state.car?.rimID==choice,"cancel keeps paid work")
            g.store();g.load()
            try check(g.state.car?.rimID==choice && g.state.car?.color==colour && g.state.tuning==1 && g.state.cash==175,"manual save and reload")
            let f=dir(site.yaw),side=right(f)
            s.view=Viewpoint(eye:g.world.groundPoint(site.p+f*4.85+side*5.4,1.67),target:g.world.groundPoint(site.p,1.08),fov:v.length>5 ? 0.94:0.62)
            g.noticeClock=0;s.ui.showHUD=false
            try autoreleasepool{try snap(label+"-street")}
            s.ui.showHUD=true
        }
        log("PASS • \(captures) frames • workshop previews and street reloads")
        try saveLog("workshop.txt")
    }
}
