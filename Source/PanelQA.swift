import Foundation
import Metal
import simd

extension QA {
    // Start with a fresh car and a crosswise parked van beyond its nose.
    // Use the actual contact response. Fixed cameras let us verify the same
    // repaired vehicle pixel by pixel with labels, money and UI hidden.
    func panelWork()throws {
        s.start();s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        log("Hard Shoulder FM • staged collision course • "+r.device.name+" • "+s.ui.preset.name)
        let shop=g.catalog.site("shop0"),f=dir(shop.yaw)
        func check(_ result:Bool,_ name:String)throws {
            guard result else {throw GameError.message("Panel check • "+name+" • "+g.notice)}
            log("PASS • "+name)
        }
        func view(_ key:String,_ camera:Int=0,_ hud:Bool=false)throws->Data {
            g.workshop.camera=camera
            s.update(1/60)
            s.photoRequested = !hud
            defer {s.photoRequested=false}
            return try autoreleasepool {
                try snap(key)
                return pixels(s.composer.frame)
            }
        }
        let vehicles=Vehicle.allCases
        for v in vehicles {
            try autoreleasepool {
                g.fresh();g.showIntro=0;g.automatic=false;g.routeEnabled=false;g.crowdClock=999
                g.state.cash=660;g.state.hours=13.5
                let a=Parked(id:0,p:shop.p,yaw:shop.yaw,model:v,color:v.paint,rim:2)
                let b=Parked(id:1,p:shop.p+f*(0.46*v.length+2.47),yaw:shop.yaw+pi/2,model:.van,color:0x348d75)
                g.state.parked=[b]
                g.enter(a);g.refresh();s.press("e")
                try check(g.mode == .shop,v.name+" enters for inspection")
                let stock=try view(v.asset+"-factory")
                s.press("escape");g.state.speed=33
                for _ in 0..<16 where g.state.contacts==0 {g.drive(1/60,Control(gas:1))}
                let damage=try require(g.state.car?.wear,"no panel impact from barrier")
                try check(g.state.contacts==1 && damage.frontL>0 && damage.frontR>0 && damage.backL==0 && damage.backR==0,"one frontal parked vehicle collision")
                let condition=g.state.integrity
                for _ in 0..<92 where abs(g.state.speed)>0.03 {g.drive(1/60,Control(brake:true))}
                try check(condition<100 && condition>0 && g.state.integrity==condition && abs(g.state.speed)<0.1,"stop without second charge")
                g.state.parked.removeAll{$0.id==b.id}
                g.refresh();g.store();g.load()
                try check(g.state.car?.wear==damage && g.state.car?.rimID==2,"reload restores impact direction and wheels")
                s.press("e")
                try check(g.mode == .shop && g.closest?.id==shop.id,"return to Tin Can")
                let crushed=try view(v.asset+"-impact")
                let receipt=g.state.repairPrice
                var different=0
                if stock.count==crushed.count {
                    for p in stride(from:0,to:stock.count,by:4) where abs(Int(stock[p+1])-Int(crushed[p+1]))>8 {different+=1}
                }
                try check(different>100,"\(different) changed green pixels over eight after impact")
                if v == .hatch || v == .coupe {_=try view(v.asset+"-quote",0,true)}
                s.press("e")
                try check(g.mode == .street && g.state.integrity==100 && g.state.car?.wear==nil && g.state.car?.rimID==2 &&
                          g.state.cash==660-receipt,"paid work clears damage and retains wheel choice")
                g.refresh();s.press("e")
                let fixed=try view(v.asset+"-repaired")
                try check(stock==fixed,"repaired frame equals original")
                s.press("escape")
                if v == .hatch || v == .classic {
                    g.damageClock=0;g.impact(23,"Rear quarter",from:right(f)*0.61-f)
                    g.damageClock=0;g.impact(21,"Door",from:right(f))
                    let hit=try require(g.state.car?.wear,"no quarter damage")
                    try check(hit.backR>hit.backL && hit.frontR==0 && hit.right>0 && hit.left==0,"rear corner and right door isolated")
                    s.press("e");_=try view(v.asset+"-quarter",2)
                }
            }
        }
        log("PASS • \(vehicles.count) parked vehicle impacts, repair bills and matched pairs")
        try saveLog("panels.txt")
    }
}
