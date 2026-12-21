import Foundation
import Metal
import simd

extension QA {
    // Start by Bev, with an ordinary Midge in the next space. From the
    // first interaction onwards the simulation only receives player inputs.
    // Extra cutaways move the inspection camera, never the vehicles.
    func doubleParked()throws {
        s.start();g.automatic=false;s.ui.showHUD=true
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        let renderEvery=opt.int("--render-every",0)
        log("Hard Shoulder FM • Double parked • "+r.device.name+" • "+s.ui.preset.name)
        log("Local start at Bicester • 60 Hz • both branches from the same car and crossing")
        for loud in [false,true] {
            let d=RoadTest.doubleParked(g,loud)
            let branch=loud ? "Midge":"Dispatch"
            let cash=g.state.cash
            var seen=Set<String>(),driving=false,patrol=0,largest:Float=0
            var previous=g.state.pos,loads=0
            s.camera.recenter(g);s.camera.cam=0
            g.event={ [weak self] msg in
                if msg=="resumed" {loads+=1}
                self?.log("  \(d.frames)   "+msg)
            }
            defer {g.event=nil}
            func shot(_ name:String,_ eye:V3?=nil,_ target:V3?=nil,_ lens:Float=0.8)throws {
                guard seen.insert(name).inserted else {return}
                let original=s.view
                if let eye,let target {
                    s.view=Viewpoint(eye:eye,target:target,fov:lens)
                    s.ui.showHUD=false
                }
                defer {s.view=original;s.ui.showHUD=true}
                try autoreleasepool {try snap(branch+"-"+name)}
            }
            while !d.finished,d.issue==nil,d.frames<19000 {
                let input=d.tick(g)
                if !d.finished && d.issue==nil {g.step(1/60,input)}
                let run=g.state
                largest=max(largest,distance(run.pos,previous))
                previous=run.pos
                if driving != run.driving {driving=run.driving;s.camera.recenter(g)}
                s.view=s.camera.update(g,1/60);s.ui.seconds+=1/60
                if !loud && g.mode == .brief(Vane.job) {try shot("01-brief")}
                if let t=run.tow {
                    let bay=g.catalog.haul
                    switch t.step {
                    case .follow:
                        if t.followed>5 && !loud {try shot("02-tail")}
                        if t.followed>15,!loud,let truck=g.transporter {
                            let p=truck.p,f=truck.f,r=right(f)
                            try shot("03-plates",g.world.groundPoint(p-f*8.73+r*1.74,1.87),g.world.groundPoint(p-f*2,1.26),0.55)
                            try shot("04-cab",g.world.groundPoint(p+f*6.89+r*6.85,1.89),g.world.groundPoint(p,1.35),0.68)
                        }
                    case .choose:
                        if let page=t.page {
                            if !loud {try shot("insert-"+String(page))}
                        } else if !loud && !driving {
                            try shot("05-switch")
                            try shot("06-box",g.world.groundPoint(bay.at(-4.25,3.55),1.91),
                                     g.world.groundPoint(bay.at(-0.75,0.51),1.15),0.79)
                        }
                    case .paper:
                        if !driving {try shot("07-slip")}
                    case .lower:
                        if t.latched && t.locks==0 {
                            try shot("01-catch")
                            try shot("10-office",g.world.groundPoint(bay.at(-3.44,-0.98),1.69),
                                     g.world.groundPoint(bay.at(-8.12,2.23),1.65),0.801)
                            try shot("11-counter",g.world.groundPoint(bay.at(-6.06,3.78),1.49),
                                     g.world.groundPoint(bay.at(-8.17,2.64),1.37),0.692)
                            try shot("12-stock",g.world.groundPoint(bay.at(-4.54,-5.18),1.58),
                                     g.world.groundPoint(bay.at(-9.43,-3.15),1.23),0.687)
                        }
                        if t.payout>=3.94 {try shot("02-lower")}
                        if t.payout>=4.19 {
                            try shot("03-skids",g.world.groundPoint(bay.at(10.1,-8.9),2.13),
                                     g.world.groundPoint(bay.at(0,-3.62),1.11),0.77)
                        }
                        if t.payout>=5.65 {try shot("04-unhook")}
                    case .collect:try shot("05-ready")
                    case .deliver:
                        patrol=max(patrol,run.law.level)
                        if run.law.level>0 && run.pos.y>8135 {try shot("06-chase")}
                        if run.pos.x<5070 && run.pos.y>8450 {try shot("07-diversion")}
                        if run.law.level==0 && !driving {try shot("08-handover")}
                    default:break
                    }
                }
                if case .summary=g.mode {try shot("09-bev")}
                if renderEvery>0 && d.frames%renderEvery==0 {try autoreleasepool {_=try frame()}}
            }
            let prize=Vane.fee+(loud ? Vane.reward:0)
            guard d.finished,d.issue==nil,largest<6.7,loads==(loud ? 2:1),runOK(g,loud),
                  patrol==(loud ? 1:0),g.state.cash==cash+prize else {
                log("FAIL  \(branch)  \(d.issue ?? d.diagnostic)  \(g.notice)  longest \(largest) m  \(loads) loads  \(patrol) patrols")
                try saveLog("double.txt")
                throw GameError.message("Double parked failed at "+branch)
            }
            log(String(format:"PASS • %@ • %d ticks • %d saves reloaded • pursuit level %d • %d contacts • longest step %.2f m • +£%d",
                       branch,d.frames,loads,patrol,g.state.contacts,largest,prize))
        }
        log("PASS • both outcomes • no edits to player or vehicle positions after the Bicester fixture")
        try saveLog("double.txt")
    }
    func runOK(_ g:Game,_ loud:Bool)->Bool {
        let run=g.state
        return run.done.contains(Vane.job) && !run.motoring && run.law.level==0 && run.job==nil &&
            run.doubleCar==nil && run.parked.contains{$0.id==0} && run.escapes==(loud ? 1:0)
    }
}
