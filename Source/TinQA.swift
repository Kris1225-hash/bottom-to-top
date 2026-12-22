import Foundation
import simd

extension QA {
    // The two shores are separate control fixtures. Travel, car deck and
    // ferries have their own live drives. The walk in and out here uses Game.
    func biscuitTrip()throws {
        s.start();g.fresh();g.automatic=false;g.weather = .staged
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.ui.showHUD=true
        let dt:Float=1/60
        func check(_ b:Bool,_ detail:String)throws {
            if !b {throw GameError.message("Biscuit tin • "+detail)}
            log("ok  "+detail)
        }
        let west=try require(g.catalog.biscuitSites.first{$0.location == .plain},"No tin on the Plain")
        let gate=try require(g.catalog.biscuitSites.first{$0.location == .carrick},"No tin by the gate")
        func time(_ n:Int=2) {for _ in 0..<n {s.update(1.0/60.0)}}
        func key(_ k:String,_ n:Int=25) {s.press(k);time(n)}
        func button(_ k:PadButton) {
            for i in 0..<6 {s.pollPad(PadSample(kind:"DualSense",held:i<3 ? [k]:[]),1/60);time(1)}
        }
        func shot(_ name:String)throws {try autoreleasepool{try snap("tin-"+name)}}
        func mark(_ p:V2,_ yaw:Float) {
            g.state.pos=p;g.state.yaw=yaw;g.state.velocity = .zero;g.displayed=nil;g.refresh()
            g.routeEnabled=false;g.crowdClock=800;g.showIntro=0;g.noticeClock=0;g.regionClock=0
            s.camera.recenter(g);time(3)
        }
        func walk(_ end:V2)throws {
            let n=Int(distance(g.state.pos,end)*30)+150
            for _ in 0..<n where distance_squared(g.state.pos,end)>sq(0.125) {
                let d=end-g.state.pos
                g.step(dt,Control(movement:unit(d)))
            }
            try check(distance(g.state.pos,end)<0.17,"walk to \(end)")
            g.displayed=nil;s.camera.recenter(g);time(2)
        }
        let f=dir(BiscuitSites.gapYaw),gap=BiscuitSites.gap
        g.state.hours=8.31;g.state.clock=42;g.state.wet=0.076
        mark(gap+f*2.0,angle(BiscuitSites.gapYaw+pi))
        try shot("plain")
        let air=g.biscuitWindGain
        try walk(gap)
        try check(g.biscuitWindGain<0.08 && air>0.90,"wind falls inside the doorway")
        try walk(gap-f*1.62)
        try walk(west.stand)
        time(15);try shot("reach")
        let cash=g.state.cash
        key("e",34);try shot("forty")
        try check(g.biscuitPage?.sterling==40,"one note and two twenties")
        button(.down)
        try check(g.biscuitVisit?.cursor==1,"select donation with a controller")
        button(.south);time(16)
        try check(g.state.cash==cash-20 && g.biscuitPage?.sterling==60,"give twenty")
        try shot("sixty")
        button(.east);time(24)
        try check(g.biscuitVisit==nil,"close by pad")
        try g.saves.save(g.state,nil);g.fresh();g.restore(try g.saves.load())
        try check(g.state.cash==cash-20 && g.state.biscuits?.westLeft==false,"save at the stone does not advance the note")
        g.automatic=false;g.routeEnabled=false;g.crowdClock=3600
        try walk(gap-f*1.62);try walk(gap-f*0.48);try walk(gap+f*2)
        try walk(gap+f*32);try walk(gap+f*2)
        try walk(gap);try walk(gap-f*1.62);try walk(west.stand)
        key("e",40);try shot("reply")
        try check(g.biscuitPage?.gifts==[.wrenPin],"a second visit, a different hand")
        s.hover(V2(TinMenu.x+98,TinMenu.first+24),true);time()
        try check(g.state.biscuits?.progress.pocket.contains(.wrenPin)==true,"collect the wren by mouse")
        key("escape")
        g.state.hours=16.3
        mark(gate.stand,angle(gate.yaw+pi));time(25)
        try shot("gate")
        key("e",36);try shot("belfast")
        try check(g.biscuitPage?.gifts==[.chinaButton],"find china in Carrickfergus")
        let pocket=g.state.biscuits?.progress.pocket
        key("return")
        try check(g.state.biscuits?.progress.pocket.count==pocket?.count &&
                  g.state.biscuits?.progress.pocket.contains(.chinaButton)==true,
                  "a real exchange of pocket contents")
        key("escape")
        log("PASS • plain and gate • \(captures) pictures")
        try saveLog("biscuits.txt")
    }
}
