import Foundation
import simd

// Controller-only play, using simulated samples. No controller is read.
enum PadEdgeTests {
    static func router(_ check:(Bool,String)->Void) {
        let frame:Float=1/60
        // Half a second on the street with a sample that was already there
        // when the last menu closed.
        func settled(_ sample:PadSample)->PadRouter {
            var pad=PadRouter()
            _=pad.decode(sample,.menu,frame)
            for _ in 0..<30 {_=pad.decode(sample,.street,frame)}
            return pad
        }

        // A worn pad. The stick or trigger never quite gets back to rest.
        let drift=V2(0.16,0)
        var stick=settled(PadSample(left:drift))
        let options=stick.decode(PadSample(left:drift,held:[.menu]),.street,frame)
        check(options.press=="escape","Options works with the left stick resting at 0.16")
        let push=stick.decode(PadSample(left:V2(0,1)),.street,frame)
        check(push.left.y>0.5,"a full push walks with the left stick resting at 0.16")
        var trigger=settled(PadSample(throttle:0.05))
        let worn=trigger.decode(PadSample(throttle:0.05,held:[.menu]),.street,frame)
        check(worn.press=="escape","Options works with R2 resting at 5%")

        // A healthy pad. R2 stays down while the map opens and closes.
        var bend=settled(PadSample(throttle:1))
        let turn=bend.decode(PadSample(left:V2(0.8,0),throttle:1,held:[.west]),.street,frame)
        check(turn.brake,"Square brakes while R2 is still down from before the map")
        check(turn.left.x>0.4,"the stick steers while R2 is still down from before the map")
        let stop=bend.decode(PadSample(throttle:1,held:[.menu]),.street,frame)
        check(stop.press=="escape","Options works while R2 is still down from before the map")

        // What the wait is there for. Nothing held in a menu may leak out.
        let everything=PadSample(left:V2(0,1),throttle:1,held:[.south])
        var launch=PadRouter(),leaked=false
        _=launch.decode(everything,.menu,frame)
        for _ in 0..<60 {
            let out=launch.decode(everything,.street,frame)
            if out.gas != 0 || out.left != .zero || out.press != nil {leaked=true}
        }
        check(!leaked,"R2, the stick and Cross held since a menu do nothing on the street")
        _=launch.decode(PadSample(),.street,frame)
        let again=launch.decode(everything,.street,frame)
        check(again.gas==1 && again.left.y>0.9 && again.press=="e","all three work once they have been let go")

        let idle=[PadSample(left:drift),PadSample(throttle:0.05)]
        check(idle.allSatisfy{!$0.active},"a pad resting just off centre doesn't count as in use")
    }
}

extension QA {
    // Staged positions, then the same pollPad and update calls as the window.
    // Every deliberate press on a new screen waits a second, so a short
    // guard against double taps doesn't get in the way of a fixture.
    func padEdges()throws {
        var failures=0
        func check(_ ok:Bool,_ what:String) {
            log((ok ? "ok    ":"FAIL  ")+what)
            if !ok {failures+=1}
        }
        PadEdgeTests.router(check)

        let preset=s.ui.quality
        defer {s.ui.quality=preset}
        var stick=V2.zero,r2:Float=0,down=Set<PadButton>()
        func tick(_ frames:Int=1) {
            for _ in 0..<frames {
                s.pollPad(PadSample(kind:"DualSense",left:stick,throttle:r2,held:down),1/60)
                s.update(1/60)
            }
        }
        func wait(_ limit:Int,_ done:()->Bool) {
            var count=0
            while count<limit && !done() {tick();count+=1}
        }
        // Four frames down is a quick press. In a double tap the second
        // press starts 13 frames after the first, about a fifth of a second.
        func tap(_ button:PadButton) {down=[button];tick(4);down=[];tick()}
        func twice(_ button:PadButton) {tap(button);tick(8);tap(button)}
        func title(_ saved:Bool) {
            stick = .zero;r2=0;down=[]
            s.padRouter=PadRouter();s.pad=PadInput()
            s.ui.latest=nil;s.ui.hasSave=saved
            s.show(.title);tick(3)
        }
        func begin() {title(false);s.start();tick(3)}
        func at(_ id:String) {
            let site=g.catalog.site(id)
            g.state.pos=site.interaction;g.state.yaw=site.yaw;g.state.velocity = .zero
            g.refresh();s.lastPose=nil;s.camera.recenter(g)
        }
        func besideCar() {
            let car=g.state.parked[0]
            g.state.pos=car.p+right(dir(car.yaw))*(car.model.width/2+1)
            g.state.yaw=car.yaw;g.state.velocity = .zero
            g.refresh();s.lastPose=nil;s.camera.recenter(g)
        }
        func failed()->Bool {if case .failed=g.mode {return true};return false}

        // 1. A worn stick from the title screen, then the map in mid-bend.
        title(false);stick=V2(0.16,0);tick(10)
        tap(.south);tick(20)
        if s.ui.page == .play {
            tap(.menu)
            check(s.ui.page == .pause,"Options pauses a new journey with the left stick resting at 0.16")
        } else {check(false,"worn stick fixture: Cross didn't start a journey")}
        begin();besideCar();tap(.north);tick(90)
        if g.state.driving {
            r2=1;tick(45)
            tap(.up);tick(12);tap(.east);tick(12)
            let closed=s.ui.page == .play
            down=[.west];tick(2)
            check(closed && s.pad.brake,"Square brakes after closing the map with R2 held down")
        } else {check(false,"map fixture: Triangle didn't put Jo in the Midge")}

        // 2. New journey, with a saved one on the title screen.
        title(true);tap(.down);twice(.south)
        check(s.ui.page == .confirm,"a double tap on New journey still asks before starting over")
        title(true);tap(.down);tap(.south);tick(60);tap(.south)
        check(s.ui.page == .play,"Cross still confirms New journey once the question has been up")

        // 3. A relay cabinet in Milton Keynes.
        begin();g.startJob(3);at("gridWest");tap(.south)
        if g.mode == .relay {
            tick(8);tap(.south)
            check((g.state.job?.fuses ?? 0)==0,"a double tap on Cross opens a relay and keeps every fuse")
            for _ in 0..<2 {tick(8);tap(.south)}
            check(!failed(),"four quick taps at a relay don't fail the job")
        } else {check(false,"relay fixture: Cross didn't open the cabinet")}
        begin();g.startJob(3);at("gridWest");tap(.south);tick(60)
        tap(.r1);tick(8);tap(.south)
        check(g.mode == .relay && g.state.job?.fuses==1,"testing a wrong board after turning a tile still costs a fuse")

        // 4. Control on the radio, a finished job and the receipt.
        begin()
        for _ in 0..<10 where g.state.station != PoliceBand.dial {tap(.left);tick(2)}
        check(g.listeningIn,"D-pad left tunes in to Control")
        at("reel");tap(.south);tick(60);tap(.south);tick(60)
        at("eastTape");tap(.south);tick(90)
        if case .summary=g.mode {
            twice(.west)
            check(s.ui.page == .tapes,"Square opens the Tape box from a receipt")
            check(g.listeningIn,"Square twice on a receipt leaves Control on the air")
        } else {check(false,"receipt fixture: the tape wasn't handed over")}

        // 5. Result cards that come up under a press meant for the road.
        // The mode is set by hand here. An arrest reaches the same card.
        begin();g.mode = .busted;tick(6);tap(.east)
        check(g.mode == .busted,"Circle to look back doesn't close an arrest that has just come up")
        begin();g.mode = .busted;tick(90);tap(.south)
        check(g.mode == .street,"Cross closes the arrest card after a moment")
        func lose(_ frames:Int) {
            begin();g.startJob(0);tick(30)
            g.fail("The clock ran out");tick(frames)
        }
        lose(6);tap(.east)
        check(g.state.job != nil,"Circle to look back doesn't drop a job as it fails")
        lose(90);tap(.menu)
        check(g.state.job != nil,"Options on a failed job doesn't drop it")
        lose(90);tap(.east)
        check(g.state.job==nil && g.mode == .street,"Circle still drops a failed job once the card has been up")
        begin();g.startJob(4);at("yardKey");tap(.south)
        if g.mode == .crane {
            // The hook starts nowhere near the chest, so each lift misses.
            for miss in 1...3 {
                wait(240) {g.crane?.phase == .travel && (g.crane?.faultTime ?? 1)<0.5}
                down=[.south]
                wait(90) {(g.crane?.misses ?? 3)>=miss}
                if miss<3 {down=[];tick()}
            }
            if failed() {
                tick(20)
                check(failed(),"holding Cross through the last missed lift leaves the result up")
            } else {check(false,"crane fixture: three misses didn't lock the hoist")}
        } else {check(false,"crane fixture: Cross didn't open the controls")}

        // 6. In and out of the Midge.
        begin();besideCar();twice(.north);tick(2)
        check(g.state.driving,"a double tap on Triangle gets into the car")
        begin();besideCar();tap(.north);tick(150)
        check(g.state.driving,"one tap on Triangle gets in")
        twice(.north);tick(2)
        check(!g.state.driving,"a double tap on Triangle gets out of the car")
        begin();besideCar();tap(.north);tick(150);tap(.north);tick(60)
        check(!g.state.driving,"one tap on Triangle gets out")

        // 7. Somebody on the keyboard, with a worn pad left on the table.
        begin();s.ui.padActive=false
        stick=V2(0.16,0);tick(2)
        check(!s.ui.padActive,"an idle pad with a drifting stick doesn't take over the prompts")
        s.pollPad(nil,1/60)
        check(s.ui.page == .play,"that pad switching off doesn't pause a keyboard player")

        // 8. Lists with the left stick.
        title(false);stick=V2(0,-1);tick(6)
        check(s.ui.cursor==1,"pushing the left stick down selects the next row")
        title(false);stick=V2(0,-0.16);tick(120)
        check(s.ui.cursor==0,"a drifting stick doesn't scroll a list")
        begin();at("reel");stick=V2(0,-1);tick(2);tap(.south);tick(30)
        if g.mode == .brief(0) {
            check(g.airChoice==0,"a stick still pushed when a call opens doesn't change Jo's reply")
        } else {check(false,"call fixture: Cross didn't open Nel's call")}

        // 9. The Audio row in Pause sits just below Quality.
        begin();tap(.menu);tick(20)
        let rows=s.ui.pauseItems(g)
        if s.ui.page == .pause,let row=rows.firstIndex(of:"Audio"),row>0,rows[row-1]=="Quality" {
            for _ in 0..<row {tap(.down)}
            let before=s.ui.quality,sound=s.ui.audio
            tap(.right)
            check(s.ui.cursor==row && s.ui.quality==before,"right on the Audio row leaves the graphics preset alone")
            s.ui.audio=sound
            let now=s.ui.quality
            tap(.up);tap(.right)
            check(s.ui.quality != now,"right on the Quality row changes the preset")
        } else {check(false,"pause fixture: no Audio row under Quality")}

        // Settings are reachable without a keyboard. Hold Options in
        // the pad tester and it should leave you in the handbook.
        func row(_ name:String) {
            guard let index=rows.firstIndex(of:name) else {return}
            for _ in rows.indices where s.ui.cursor != index {tap(.down)}
        }
        row("Show HUD");tap(.left)
        check(!s.ui.showHUD,"the HUD switches off from pause")
        tap(.south);check(s.ui.showHUD,"the HUD comes back")
        row("Frame timings");tap(.right)
        check(s.ui.timing,"the frame timings can be shown")
        tap(.left);check(!s.ui.timing,"the frame timings can be hidden")
        row("Controls");tap(.south);tap(.north)
        check(s.padPanel.visible && s.ui.page == .help,"Triangle tests the controller")
        down=[.menu];tick(80);down=[];tick(4)
        check(!s.padPanel.visible && s.ui.page == .help,"holding Options returns to Controls")
        check(s.ui.promptText("E in the green band to release each catch")=="CROSS in the green band to release each catch" &&
              s.ui.promptText("F   /   Take the double")=="TRIANGLE   /   Take the double","Double parked shows DualSense controls")
        let result=failures==0 ? "PASS • controller edges":"\(failures) controller checks failed"
        log(result)
        try saveLog("pad-edges.txt")
        if failures>0 {throw GameError.message(result)}
    }
}
