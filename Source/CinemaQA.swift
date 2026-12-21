import Foundation
import simd
import Metal

extension QA {
    func viewPrints()throws {
        s.start()
        g.automatic=false;g.state.pos=Redway.console;g.state.yaw = -pi/2
        g.resetScene();g.showIntro=0
        g.weather = .staged
        g.state.hours=opt.has("--day") ? 15.81:21.62
        g.overrideHour=g.state.hours
        g.state.wet=opt.has("--rain") ? 0.53:0;g.state.precipitation=g.state.wet
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        let run=Run(g.catalog)
        g.checkpoint=run
        g.state.bike=Bicycle(stand:Redway.stand)
        for far in [false,true] {
            let id=far ? "post":"light"
            var job=ActiveJob(id:Redway.job,time:67,stage:1)
            job.film=FilmRun(far:far,rings:far ? 2:1,shutter:0.5)
            job.bonus=far ? 550:0
            g.state.job=job
            g.refresh()
            g.action()
            guard g.state.projecting,g.state.validCinema else {throw GameError.message("No projector at the brass dial")}
            s.view=s.camera.update(g,1/60)
            try snap(id+"-title")
            g.action()
            let length=g.state.show!.duration
            for i in 0..<10 {
                g.state.show?.frames=18+(length-18)*(Float(i)+0.54)/10
                s.view=s.camera.update(g,1/60)
                try snap(id+"-"+String(i))
            }
            g.state.show=nil
        }
    }
}
