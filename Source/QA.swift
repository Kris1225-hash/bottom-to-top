import Foundation
import Metal
import simd
final class QA {
    let s:Session
    let opt:Options
    let out:URL
    var g:Game {s.game}
    var r:Renderer {s.composer.renderer}
    var captures=0
    var logText=""
    init(_ session:Session,_ o:Options){
        s=session;opt=o;out=o.out;s.game.automatic=false
    }
    func log(_ msg:String){logText+=msg+"\n";print(msg);fflush(stdout)}
    func saveLog(_ path:String)throws{try logText.write(to:out.appendingPathComponent(path),atomically:true,encoding:.utf8)}
    func frame(_ key:String="",sync:Bool=false,disableRT:Bool=false,save:Bool=true)throws->(Double,Double){
        let cb=try require(r.queue.makeCommandBuffer(),"no command buffer")
        let start=ProcessInfo.processInfo.systemUptime
        try s.draw(cb,0,sync:sync,forceWidth:Int(opt.read("--width")),forceHeight:Int(opt.read("--height")),test:disableRT ? 1:0)
        let cpu=(ProcessInfo.processInfo.systemUptime-start)*1000
        try finish(cb)
        let gpu=(cb.gpuEndTime-cb.gpuStartTime)*1000
        if !key.isEmpty {
            let t=s.composer.frame
            if save {try writePNG(pixels(t),t.width,t.height,out.appendingPathComponent(key+".png"));captures+=1}
            log(String(format:"%-1@  %dx%d  %@  %d tris / %d RT tris / %d BLAS  %.3f ms CPU  %.3f ms GPU  %.1f MiB Metal",key,t.width,t.height,s.ui.preset.name,r.stats.triangles,r.stats.rtTriangles,r.stats.rtBLAS,cpu,gpu,Double(r.device.currentAllocatedSize)/1048576))
        }
        return (cpu,gpu)
    }
    func snap(_ name:String,_ rtOff:Bool=false)throws{_=try frame(name,sync:true,disableRT:rtOff)}
    func gallery()throws {
        s.ui.latest=nil;s.ui.hasSave=false;s.ui.quality=opt.int("--quality",1)
        log("Bottom to Top • \(r.device.name) • RT from render \(r.device.supportsRaytracingFromRender) • ray pipeline \(r.ray != nil)")
        s.update(1/60);try snap("00-title")
        s.start();try snap("01-on-foot")
        let test=RoadTest(g)
        var lastMode=g.mode
        var drove=false
        for _ in 0..<270 {
            let i=test.tick(g)
            g.step(1/60,i)
            if g.state.driving != drove {s.camera.recenter(g);drove=g.state.driving}
            s.view=s.camera.update(g,1/60)
            if g.mode != lastMode && g.mode == .brief(0){try snap("02-job")}
            lastMode=g.mode
        }
        try snap("03-cornwall")
        if r.ray != nil {
            let prior=s.ui.quality
            s.ui.quality=3
            try snap("04-rays-disabled",true)
            let a=pixels(s.composer.frame)
            try snap("05-rays-enabled")
            let b=pixels(s.composer.frame)
            var changed=0,dark=0
            a.withUnsafeBytes{rawA in
                b.withUnsafeBytes{rawB in
                    let x=rawA.bindMemory(to:UInt8.self),y=rawB.bindMemory(to:UInt8.self)
                    for i in stride(from:1,to:a.count,by:4) {
                        let diff=Int(x[i])-Int(y[i])
                        if abs(diff)>8 {changed+=1}
                        if diff>8 {dark+=1}
                    }
                }
            }
            log("Same camera, frame, geometry, sun and shading. Metal triangle visibility enabled vs skipped: \(changed) pixels changed, \(dark) darkened (G > 8).")
            guard dark>1200 else {throw GameError.message("in-game secondary ray test failed")}
            s.ui.quality=prior
        }
        s.show(.help);try snap("06-controls")
        s.show(.play);s.openMap();try snap("07-atlas")
        s.show(.pause);try snap("08-pause")
        if !opt.has("--short") {
            s.show(.play)
            let checks:[(String,Float,Float)]=[("h6s",-62,16.8),("don",-101,17.15),("pass",-98,14.5),("kessock",-105,17),("head",-81,16.4),("h5s",-46,21)]
            for (idx,spot) in checks.enumerated() {
                let w=g.world
                let frame=w.sample(w.main,w.place(spot.0,spot.1).s)
                g.state.pos=frame.p;g.state.yaw=yawOf(frame.f);g.state.speed=17;g.state.job=nil;g.state.hours=spot.2
                g.resetScene();g.step(1/60,Control())
                s.camera.recenter(g);s.view=s.camera.update(g,1/60)
                try snap("\(idx+10)-"+spot.0)
            }
        }
        try saveLog("gallery.txt")
    }
}
