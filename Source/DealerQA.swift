import Foundation
import simd

extension QA {
    /// Lighting, input and checkpoint checks. Moves between locations only
    /// to put the camera on every interaction, independent of the road test.
    func dealership()throws {
        typealias Z=ComfortZone
        var total=0,stills=0
        func check(_ b:Bool,_ what:String)throws {
            if !b {throw GameError.message("Demonstrator • "+what+" • "+String(describing:g.state.demo?.stage)+" • "+String(describing:g.state.storey)+" • "+g.notice)}
            total+=1
        }
        func tick(_ frames:Int=1){for _ in 0..<frames {s.update(1/60)}}
        func press(_ key:String){s.press(key);tick(2)}
        func tap(_ key:PadButton){for i in 0...6 {s.pollPad(PadSample(held:i<3 ? [key]:[]),1/60);tick()}}
        func photo(_ name:String)throws {
            tick(2);try autoreleasepool {try snap(name)};stills+=1
        }
        func walk(_ p:V2,_ level:Int,_ yaw:Float) {
            g.state.pos=p;g.state.storey = .deck(level);g.state.yaw=yaw
            g.state.velocity = .zero;g.state.lift=0;g.state.speed=0
            g.displayed=nil;g.refresh()
            s.camera.recenter(g);tick(12)
        }
        s.start(day:Z.job);s.photoRequested=false
        g.automatic=false;g.showIntro=0;g.routeEnabled=true
        tick(8)
        try check(g.closest?.id==Z.start,"counter")
        try photo("demo-counter")
        press("e");tick(18)
        try check(g.mode == .brief(Z.job),"pitch")
        try photo("demo-brief")
        press("e")
        try check(g.state.demoPage == .cups,"game at the counter")
        tap(.menu);try check(s.ui.page == .pause,"pause during shuffle")
        tap(.east);try check(s.ui.page == .play && g.state.seatedAtDesk,"resume the table")
        tick(46);try photo("demo-show")
        tick(84);try photo("demo-cross")
        tick(76);try photo("demo-shuffle")
        for _ in 0..<620 where g.state.demo?.mugs.ready != true {tick()}
        try check(g.state.demo?.mugs.ready==true,"choose")
        tap(.left);try check(g.state.demo?.mugs.cursor==0,"d-pad left")
        press("k");press("right");try check(g.state.demo?.mugs.cursor==1,"keyboard")
        press("l");try check(g.state.demo?.mugs.cursor==0,"saved shuffle")
        try photo("demo-pick")
        tap(.south);try check(g.state.demo?.mugs.chosen==0,"lift via pad")
        tick(42);try photo("demo-lift")
        for _ in 0..<370 where g.state.demo?.mugs.finished != true {tick()}
        try check(g.state.demo?.mugs.finished==true,"all keys")
        try photo("demo-loan")
        let gift=g.state.demo?.mugs.loan
        press("return")
        try check(g.state.demo?.stage == .approach && g.state.demo?.loan==gift.map{Z.loanIDs[$0]},"loan accepted")
        tick(28);try photo("demo-leave")
        walk(Z.book,0,pi/2)
        try check(g.state.demo?.stage == .inspect && g.demoByBooth,"in front of Reg")
        try photo("demo-booth")
        press("e");try check(g.state.demoPage == .ledger,"book")
        tap(.right);try check(g.state.demo?.cursor==1,"tin choice")
        try photo("demo-ledger")
        tap(.left);tap(.south);try check(g.state.demoPage==nil && g.state.demo?.stoleTin==false,"leave the money")
        for (i,car) in Z.readyCars.enumerated() {
            walk(car.p+V2(0,1.66),i+1,pi)
            try check(g.candidate?.id==car.id,"candidate "+String(i))
            let side=i==0 ? "demo-clean":"demo-tired"
            s.held.insert("b");tick(2);s.held.remove("b")
            tick(i==0 ? 24:68)
            try check((CarEvidence(g.state,car.id)?.reply ?? 0)>0.1,"first amber "+side)
            try photo(side)
            for (n,item) in ["seat","door","miles","back"].enumerated() {
                press("e");tick(n==1 ? 22:33)
                try check(g.state.demo?.attention==Float(n+1) && s.view.salesInsert,side+" "+item)
                try photo(n==2 ? (i==0 ? "demo-low":"demo-high"):side+"-"+item)
            }
            tick(120)
            try check(!s.view.salesInsert,"release "+side)
        }
        walk(Z.reveal+V2(1.52,0.82),2,yawOf(V2(-1.52,-0.82)))
        try check(g.demoBesideImogen,"buyer")
        try photo("demo-roof")
        press("e");try check(g.state.demoPage == .invitation,"invite")
        tap(.right);try photo("demo-talk")
        tap(.south);try check(g.state.demo?.route == .show,"passenger reply")
        let roof=Z.readyCars[1]
        walk(roof.p+V2(0,1.66),2,pi);press("f");tick(78)
        try check(g.state.driving && g.state.demo?.passenger==true,"Imogen aboard")
        s.camera.cam=3;s.camera.spin(-1.21,0,true);tick(2);try photo("demo-cabin")
        s.camera.cam=2;tick(18);try photo("demo-drive")
        press("k");press("l")
        try check(g.state.driving && g.state.demo?.passenger==true,"resumed passenger")
        log("PASS • Demonstrator • \(total) checks • \(stills) photos")
        try saveLog("dealership.txt")
    }
}
