import Foundation
import Metal
import simd

extension QA {
    // These are deliberately staged input and presentation checks. --verify
    // still drives the mainland in two processes without placing the player.
    func onAir()throws {
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.ui.latest=nil;s.ui.hasSave=false
        let c=g.catalog
        func check(_ ok:Bool,_ message:String)throws {
            if !ok {throw GameError.message("Radio check failed • "+message)}
            log("PASS • "+message)
        }
        func pad(_ key:PadButton) {
            s.pollPad(PadSample(kind:"DualSense"),1/60)
            s.pollPad(PadSample(kind:"DualSense",held:[key]),1/60)
            s.pollPad(PadSample(kind:"DualSense"),1/60)
        }
        func at(_ id:String) {
            let st=c.site(id)
            g.state.pos=st.interaction;g.state.yaw=st.yaw;g.state.velocity = .zero
            g.refresh();s.lastPose=nil;s.camera.recenter(g);s.view=s.camera.update(g,1/60)
        }
        log("Hard Shoulder FM • staged contacts and save fixtures • "+r.device.name+" • simulated DualSense")
        s.update(1/60)
        try snap("00-title")
        s.start()
        for _ in 0..<187 {s.update(1/60)}
        try check(g.state.story?.nextLine?.voice=="nel","incoming call reaches the Lizard")
        try snap("01-the-lizard")
        at("reel");s.press("e")
        try check(g.mode == .brief(0),"opening contact")
        try snap("02-nel")
        pad(.down)
        try check(g.airChoice==1 && s.ui.sony,"DualSense reply selection")
        try snap("03-cliff-line")
        pad(.south);s.update(1/60)
        try check(g.goal?.id=="eastTape" && g.state.job?.reply==1,"chosen reply routes to the cliff")
        let before=g.state.job?.time
        pad(.menu);try snap("04-pause")
        guard let index=s.ui.pauseItems(g).firstIndex(of:"Tape box") else {throw GameError.message("No Tape box")}
        for _ in 0..<index {pad(.down)}
        pad(.south)
        try check(s.ui.page == .tapes,"open case file from Pause")
        try snap("05-leads")
        pad(.right)
        for _ in 0..<60 {s.update(1/60)}
        try check(g.state.job?.time==before && s.ui.tapeArchive,"a transcript freezes the delivery timer")
        try snap("06-archive")
        pad(.west);try check(g.state.story?.muted==true,"caption switch")
        pad(.south)
        try check(s.ui.page == .play && g.state.story?.nextLine?.voice=="nel","replay a selected call from the beginning")
        s.press("k");s.press("l")
        try check(g.state.job?.reply==1 && g.goal?.id=="eastTape","cliff reply survives manual save and load")
        g.fail("The clock ran out")
        try snap("07-retry");pad(.south)
        try check(g.state.job?.reply==1 && g.goal?.id=="eastTape","retry restores the chosen answer")
        let hero=g.state.parked.removeFirst()
        g.enter(hero);g.refresh();s.camera.recenter(g)
        for _ in 0..<228 {s.update(1/60)}
        try snap("08-rolling")
        g.toggleVehicle();g.transfer=nil;at("eastTape");s.press("e")
        try check(g.mode == .summary(0,720),"bonus handover on foot")
        try snap("09-home-safe")
        s.press("n");try check(s.ui.page == .tapes && s.ui.tapeArchive,"receipt opens latest dialogue")
        try snap("10-tape")
        s.press("escape");try check(s.ui.page == .play,"return from the call log")
        at("call/lizard");s.press("e")
        try check(g.mode == .call,"the original phone is interactive")
        try snap("11-mags")
        s.hover(V2(720,489),true)
        try check(g.airChoice==1,"mouse chooses the second line")
        s.hover(V2(1291,766),true)
        try check(g.state.story?.consent==false,"declined live line stays private")
        s.press("e");pad(.up);pad(.south)
        try check(g.state.story?.consent==true && !g.state.liveLine,"calling back opens the option but the evidence is still missing")
        at("toll");pad(.south);pad(.right);pad(.down)
        try check(g.mode == .brief(1) && g.marketRoute && g.airChoice==1,"tone and acetate route are independent")
        try snap("12-finn")
        pad(.north);try snap("13-sleeve")
        pad(.north);pad(.south)
        try check(g.state.job?.pressing != nil && g.state.job?.reply==1,"details return to the same reply and route")
        g.abandon()
        // The separate market and drive tests perform the pursuit itself.
        // Put the player at the handover to test how the journal reacts.
        at("toll");s.press("e");s.press("e")
        g.state.law=Law();at("safe");s.press("e")
        try check(g.state.liveLine && g.state.done.contains(1),"ledgers confirm Mags’s call")
        s.press("e");at("broadcast");pad(.south);pad(.up)
        try check(g.mode == .brief(7) && g.airChoice==2,"a third line becomes available in Wick")
        try snap("14-wick");pad(.south)
        at("fuse");s.press("e");g.store();g.load()
        at("dial");s.press("e");at("air");s.press("e")
        try check(g.state.story?.ending == .collect && g.state.availableStations.contains(6),"Mags signs on and After Hours unlocks")
        try snap("15-reverse-charges")
        s.press("n");try snap("16-last-word");s.press("escape")
        at("end");s.press("e");try snap("17-dunnet")
        try check(g.mode == .arrived && g.state.reached,"Dunnet Head postscript")
        s.press("e");s.press("n");s.ui.tapeRow=6;try snap("18-case-file")
        s.press("escape")
        for _ in 0..<7 where g.state.station != 6 {s.press("t")}
        try check(g.state.station==6,"After Hours on the dial")
        s.start()
        at("shop0");g.state.hours=19.26;g.state.wet=0.8
        let garage=c.site("shop0"),f=dir(garage.yaw)
        let target=garage.p-f*7
        s.view=Viewpoint(eye:g.world.groundPoint(garage.p+f*12+right(f)*7,2.71),target:g.world.groundPoint(target,2.81),fov:0.84)
        s.ui.showHUD=false;try snap("19-blackbird");s.ui.showHUD=true
        s.press("e");s.update(1/60)
        guard let order=g.state.blackbird?.order,let car=g.state.blackbirdCar(order) else {
            throw GameError.message("Missing Blackbird order")
        }
        try snap("20-bev")
        g.state.pos=car.p+right(dir(car.yaw))*(car.model.width/2+1)
        g.state.yaw=car.yaw;g.refresh();s.press("f")
        s.camera.recenter(g);s.update(1/60)
        try check(g.state.car?.id==order.vehicle && g.state.law.level==2 && g.state.law.getaway != nil,"lifting a marked car gives a reported identity")
        try snap("21-hot")
        s.press("k");s.press("l")
        try check(g.state.law.getaway?.reported == .driver(car.id,car.model),"a pursuit keeps the same plate on reload")
        try snap("22-saved-pursuit")
        if opt.has("--all-contacts") {
            s.start()
            for job in contracts {
                at(job.start);g.mode = .brief(job.id);g.airChoice=1
                try snap(String(format:"contact-%02d",job.id))
            }
            s.start();s.ui.showHUD=false;g.state.hours=15.82;g.state.wet=0.23
            for (index,id) in StreetContact.sites.enumerated() {
                let site=c.site(id)
                guard let who=StreetContact.placement(site) else {throw GameError.message("Missing "+id)}
                let p=who.p,f=dir(who.yaw)
                let clear=c.clearForFoot(p,0.32) && !g.state.parked.contains{$0.box.distanceTo(p)<0.39}
                log("Crew • \(id) • \(who.voice) • clear \(clear)")
                at(id)
                g.state.pos=p+right(f)*3-f
                s.view=Viewpoint(eye:g.world.groundPoint(p+f*3.3+right(f)*0.9,1.4),
                                 target:g.world.groundPoint(p,1.07),fov:0.74)
                try snap(String(format:"cast-%02d",index))
            }
            s.ui.showHUD=true
        }
        log("PASS • \(captures) stills • staged scene positions and cut tests only")
        try saveLog("story.txt")
    }
}
