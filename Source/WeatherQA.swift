import Foundation
import simd
import Metal

extension QA {
    // Continuous driving, followed by a paired test on one frozen simulation
    // tick. Advancing the camera or re-encoding the same tick must not create
    // more particles. All renders go through the packaged application's path.
    func showers()throws {
        s.start()
        s.ui.quality=clamp(opt.int("--quality",3),0,3)
        if s.ui.preset.ray && r.ray==nil {throw GameError.message("Requested Metal ray path is unavailable")}
        let w=g.world
        let start=w.place("helstonn",18).s
        var lane=Trail("Through the front",27)
        lane.follow(w,start,start+2300)
        lane.plan()
        g.state.pos=lane.path[0]
        g.state.parked[0].p=g.state.pos
        g.state.parked[0].yaw=yawOf(lane.path[3]-lane.path[0])
        g.resetScene()
        g.toggleVehicle()
        g.state.clock=86
        g.state.hours=15.31
        g.state.speed=12
        g.state.precipitation=0
        g.state.wet=0
        g.routeEnabled=false
        s.camera.recenter(g)
        s.photoRequested=true
        let pilot=RoadTest(g,part:"intro")
        pilot.actions=[.drive(lane)]
        let dt:Float=1/60
        var marker=0,peak=0,sprayTicks=0,changed=0,full=0
        let samples=clamp(opt.int("--frames",180),0,2000)
        var csv="tick,seconds,x,z,rain,water,speed_mps,spray,cpu_ms,gpu_ms,footprint_B,metal_B\n"
        var cpu=[Double](),gpu=[Double](),wetGPU=[Double]()
        var memory:UInt64=0
        log("Hard Shoulder FM • \(r.device.name) • \(s.ui.preset.name) • rolling from Helston through Truro")
        func paired()throws {
            let original=s.view
            let x=g.state.pos,f=g.state.direction,side=right(f)
            let at=g.catalog.contactY(x)
            s.view=Viewpoint(eye:v3(x-f*6.73+side*2.82,at+0.94),
                             target:v3(x+f*1.78,at+0.96),fov:0.74)
            defer {s.view=original;r.showSpray=true}
            let count=r.spray.particles.count
            r.showSpray=false
            try snap("control")
            let a=pixels(s.composer.color)
            r.showSpray=true
            try snap("spray")
            let b=pixels(s.composer.color)
            guard count==r.spray.particles.count else {throw GameError.message("Spray advanced on paused frame")}
            for i in stride(from:0,to:a.count,by:4) {
                if max(abs(Int(a[i])-Int(b[i])),abs(Int(a[i+1])-Int(b[i+1])),abs(Int(a[i+2])-Int(b[i+2])))>=3 {changed+=1}
            }
            log("\(count) airborne particles • \(changed) world pixels differ by at least 3/255 under the same shutter")
            if samples==0 {return}
            var c=[[Double](),[Double]()],v=c
            for i in 0..<(samples*2+80) {
                let k=(i ^ (i>>1)) & 1
                r.showSpray=(k==1)
                let pair=try autoreleasepool {try frame()}
                if i>=80 {c[k].append(pair.0);v[k].append(pair.1)}
            }
            log("Paused spray toggle • ABBA • \(samples) per condition after 80 warm-ups")
            for k in [0,1] {
                log("Draw spray \(k==1 ? "on":"off") • CPU encode "+describe(c[k]))
                log("Draw spray \(k==1 ? "on":"off") • GPU "+describe(v[k]))
            }
        }
        while !pilot.finished && pilot.issue==nil && pilot.frames<10000 {
            try autoreleasepool {
                let t=ProcessInfo.processInfo.systemUptime
                let move=pilot.tick(g)
                if pilot.finished || pilot.issue != nil {return}
                g.step(dt,move)
                s.view=s.camera.update(g,dt)
                s.ui.seconds+=dt
                let update=(ProcessInfo.processInfo.systemUptime-t)*1000
                let run=g.state
                var key=""
                switch marker {
                case 0 where pilot.frames==1: key="01-sun"
                case 1 where run.rain>0.38: key="02-edge"
                case 2 where run.wet>0.74 && run.speed>17 && run.pos.y>1350: key="03-downpour"
                case 3 where run.rain<0.15 && run.wet>0.24: key="04-clearing"
                case 4 where run.wet<0.10: key="05-dry"
                default:break
                }
                let pair=try frame(key,sync:pilot.frames==1)
                let count=r.spray.particles.count
                if pilot.frames>60 {
                    cpu.append(pair.0+update);gpu.append(pair.1)
                    if run.wet>0.68 {wetGPU.append(pair.1)}
                }
                if count>0 {sprayTicks+=1}
                if count>=RoadSpray.limit {full+=1}
                peak=max(peak,count)
                if pilot.frames%15==0 || !key.isEmpty {
                    let fp=footprint()
                    memory=max(fp,memory)
                    csv+="\(pilot.frames),\(run.clock),\(run.pos.x),\(run.pos.y),\(run.rain),\(run.wet),\(run.speed),\(count),\(pair.0+update),\(pair.1),\(fp),\(r.device.currentAllocatedSize)\n"
                }
                if !key.isEmpty {
                    log(String(format:"tick %d • rain %.3f • water %.3f • %.1f mph • %d particles",pilot.frames,run.rain,run.wet,run.speed*2.23694,count))
                    if marker==2 {try paired()}
                    marker+=1
                }
            }
        }
        log("\(pilot.frames) ticks • \(sprayTicks) spray ticks • \(peak)/\(RoadSpray.limit) peak • \(full) ticks at cap • \(g.state.contacts) contacts")
        log("CPU update + encode  "+describe(cpu))
        log("GPU full drive       "+describe(gpu))
        log("GPU water > 0.68     "+describe(wetGPU))
        log(String(format:"Peak sampled process footprint %.1f MiB",Double(memory)/1048576))
        try csv.write(to:out.appendingPathComponent("shower.csv"),atomically:true,encoding:.utf8)
        try saveLog("shower.txt")
        guard marker==5,changed>1000,peak>20,full==0,pilot.finished,pilot.issue==nil,
              r.spray.particles.isEmpty else {
            throw GameError.message("Weather drive failed at marker \(marker). \(pilot.issue ?? pilot.diagnostic)")
        }
        log("PASS • dry, storm, spray, residual water, dry again")
        try saveLog("shower.txt")
    }
}
