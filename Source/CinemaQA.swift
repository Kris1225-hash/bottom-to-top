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

extension QA {
    // After the pavement start, all travel uses the retail pad router,
    // including both dismounts, aiming the walking camera and running
    // the projector. K and L exercise the real manual road book in an
    // isolated profile. A shot never sets a game position.
    func longCut()throws {
        let far=opt.has("--starlight"),every=opt.has("--every")
        s.start();g.automatic=false;g.weather = .staged
        g.state.pos=Redway.shop;g.state.yaw=pi*0.52
        g.resetScene();g.showIntro=0
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        g.state.wet=opt.has("--rain") ? 0.82:0
        g.state.precipitation=g.state.wet
        g.overrideHour=opt.has("--night") ? 21.27:16.34;g.state.hours=g.overrideHour!
        g.refresh();s.camera.recenter(g)
        s.view=s.camera.update(g,1/60)
        let budget=g.state.cash
        let movie=opt.has("--movie") ? try ReelWriter(self,"The long cut"):nil
        let trace=opt.has("--trace")
        var ticks=0,peak=UInt64(0),hot=0,segment="Freehub",cpu=[Double](),gpu=[Double]()
        var sheet="tick,phase,x,z,velocity,cpu_ms,gpu_ms,triangles,rt_triangles,uploads,metal_bytes\n"
        var paused=false,cut=true,pics=Set<String>()
        g.event={self.log($0)}
        defer {g.sound=nil;g.event=nil}
        func requireState(_ ok:Bool,_ msg:String)throws {
            if !ok {
                try? snap("last")
                try? saveLog("redway.txt")
                throw GameError.message("Redway \(segment) at tick \(ticks) • \(msg) • \(g.state.pos) \(g.state.speed) • \(g.mode) • \(g.notice)")
            }
        }
        func capture(_ key:String,_ when:Bool=true)throws {
            if when && pics.insert(key).inserted {try snap(key)}
        }
        func analog(_ vector:V2)->V2 {
            if length(vector)<0.001 {return .zero}
            let n=sat(length(vector))
            let t=(sqrt(0.5329+1.08*n)-0.73)/0.54
            return unit(vector)*(0.145+0.855*t)
        }
        func tick(_ buttons:Set<PadButton>=[],_ gas:Float=0,_ stick:V2 = .zero,_ view:V2 = .zero)throws {
            let pad=PadSample(kind:"DualSense",left:analog(stick),right:analog(view),throttle:max(0,gas),reverse:max(0,-gas),held:buttons)
            s.pollPad(pad,1/60);s.update(1/60);ticks+=1
            try requireState(g.state.validCinema && g.state.validBike,"invalid road book")
            try requireState(g.state.contacts==0,"collision")
            if ticks%120==1 {peak=max(peak,footprint())}
            try autoreleasepool {
                if let movie,!paused {
                    if cut {log("Cut at tick \(ticks) / \(segment)")}
                    try movie.push(self,cut)
                } else if every || ticks%13==1 {
                    let (a,b)=try frame(sync:ticks==1)
                    cpu.append(a);gpu.append(b)
                    if max(a,b)>1000/60 {
                        hot+=1
                        if hot<9 {log("Over 16.67 ms at \(ticks) / \(segment) • CPU \(a) GPU \(b)")}
                    }
                    if trace {sheet+="\(ticks),\(segment),\(g.state.pos.x),\(g.state.pos.y),\(g.state.speed),\(a),\(b),\(r.stats.triangles),\(r.stats.rtTriangles),\(r.stats.uploaded),\(r.device.currentAllocatedSize)\n"}
                }
            }
            cut=paused
        }
        func hold(_ n:Int)throws {for _ in 0..<n {try tick()}}
        func walk(_ to:V2,_ look:V2?=nil)throws {
            var steps=0
            while distance(g.state.pos,to)>0.106 && steps<320 {
                let d=to-g.state.pos
                let gaze=angle(yawOf((look ?? to)-g.state.pos)-s.camera.yaw)
                let turn=clamp(gaze*2.3,-0.941,0.941)
                let facing=dir(s.camera.yaw+turn*2.85/60)
                let move=unit(d)*min(0.86,length(d)*1.74)
                try tick([],0,V2(dot(move,right(facing)),dot(move,facing)),V2(turn,0))
                steps+=1
            }
            try requireState(steps<320,"walking to \(to)")
            try hold(6)
        }
        func saveReload()throws {
            let before=g.state
            s.press("k")
            let saved=try g.saves.load()
            try requireState(saved.run.pos==before.pos && saved.run.clock==before.clock && saved.checkpoint?.pos==Redway.shop,"manual save")
            s.press("l")
            try requireState(g.state.pos==before.pos && g.state.job?.stage==before.job?.stage &&
                         g.state.show?.frames==before.show?.frames && g.state.bike?.stand==before.bike?.stand &&
                         g.state.bike?.odometer==before.bike?.odometer && g.state.clock==before.clock,"manual load")
        }
        func ride(_ returning:Bool)throws {
            segment=returning ? "courtyard":far ? "Starlight":"Whistle"
            var driver=RedwayPilot(far,returning,g.state.wet)
            var steps=0,loaded=false
            var called=false,minimum:Float=200,people=Set<Int>()
            while !driver.done(g.state) && steps<4800 {
                let c=driver.controls(g.state)
                var buttons=Set<PadButton>()
                if c.boost {buttons.insert(.r1)}
                if c.brake {buttons.insert(.west)}
                for w in g.people {
                    guard let member=w.garden else {continue}
                    let delta=w.p-g.state.pos
                    let range=length(delta)
                    minimum=min(range,minimum)
                    if range<8 {people.insert(member)}
                    if range<10.35 && dot(delta,g.state.direction)>7.3 &&
                        driver.remaining>22 && !called && driver.u>18 {
                        buttons.insert(.l1)
                        called=true
                    }
                    if w.verge>0.32 && dot(delta,g.state.direction)>2.31 && range<7.5 {
                        try capture(returning ? "15-pass":"06-pass")
                    }
                }
                paused=movie != nil && (returning ? driver.u>49 && driver.remaining>59:driver.u>110 && driver.remaining>53)
                try tick(buttons,c.gas,V2(c.steer,0))
                steps+=1
                try requireState(g.state.cycling && driver.off<1.61 && g.mode == .street,"off the cycle path at \(driver.u)")
                if !returning {
                    try capture("04-join",driver.u>12)
                    try capture("05-fork",driver.u>29)
                    try capture("06-trail",driver.u>68)
                    try capture("07-approach",driver.remaining<27)
                } else {
                    try capture("15-bend",driver.u>27)
                    try capture("16-square",driver.remaining<21)
                }
                if returning && driver.u>66 && !loaded && movie==nil {
                    try saveReload()
                    try requireState(g.state.job?.film?.far==far && g.state.cycling,"lost print on the way home")
                    loaded=true
                }
            }
            paused=false
            try requireState(steps<4800 && driver.done(g.state),"failed to stop")
            log(String(format:"%@ • %.2f m • %.2f s • maximum centre offset %.3f m",segment,driver.u,Float(steps)/60,driver.high))
            log(String(format:"%d garden walkers passed within 8 m • minimum %.3f m • bell %@",people.count,minimum,called ? "yes":"no"))
            try hold(14)
        }
        try hold(4);try capture("00-window")
        try tick([.south]);try hold(8)
        try requireState(g.mode == .brief(Redway.job),"open brief")
        try capture("01-pitch");try hold(movie==nil ? 2:206)
        try tick([.south]);try hold(8)
        try requireState(g.bikeInReach && g.deliveringFilm,"start")
        if far {try tick([.right]);try hold(6)}
        try requireState(g.goal?.id==(far ? Redway.long:Redway.short),"archive selection")
        if movie==nil {
            try tick([.touch]);try hold(3)
            try requireState(s.ui.page == .atlas,"touchpad atlas")
            try capture("02-grid")
            try tick([.touch]);try hold(4)
        }
        try tick([.north]);try hold(30);try capture("03-start");try hold(57)
        try ride(false)
        try capture("08-archive")
        try tick([.l1]);try hold(42)
        if far {
            try requireState(g.state.job?.film?.rings==1,"first ring")
            try capture("09-double")
            try tick([.l1]);try hold(38)
        }
        try requireState(g.state.job?.film?.open==true,"locker remains closed")
        try tick([.north]);try hold(88)
        let box=far ? Redway.eastBox:Redway.westBox
        let stand=try require(g.state.bike?.stand,"no bike at archive")
        if far {
            try walk(stand+V2(1.12,-1.74),box)
            try walk(stand+V2(-1.28,-1.74),box)
        }
        try walk(box+(far ? V2(1.56,0):V2(0,-1.55)),box)
        try hold(34);try capture("10-shutter")
        if movie==nil {
            let v=s.view,ui=s.ui.showHUD
            s.ui.showHUD=false
            let angle:Float=far ? pi/2:pi
            let root=Basis(v3(box,g.catalog.contactY(box)),angle)
            s.view=Viewpoint(eye:root.at(V3(0.49,1.44,1.24)),target:root.at(V3(0,1.28,0.18)),fov:0.89)
            try capture("11-print")
            s.view=v;s.ui.showHUD=ui
        }
        try tick([.south]);try hold(26)
        try requireState(g.state.job?.stage==1 && !g.state.motoring,"take film on foot")
        try capture("12-strap")
        if !g.bikeInReach {try walk(lerp(g.state.pos,stand,0.42),stand)}
        try requireState(g.bikeInReach,"return to the bike")
        try tick([.north]);try hold(87)
        try requireState(g.state.cycling,"ride with tin")
        if movie==nil {
            let v=s.view,ui=s.ui.showHUD
            s.ui.showHUD=false
            let root=Basis(v3(g.state.pos,g.catalog.contactY(g.state.pos)),g.state.yaw)
            s.view=Viewpoint(eye:root.at(V3(-0.818,1.66,-1.736)),target:root.at(V3(0,0.826,-0.58)),fov:0.55)
            try capture("13-rack")
            s.view=v;s.ui.showHUD=ui
        }
        try ride(true)
        try capture("17-parking")
        try tick([.north]);try hold(98)
        try requireState(!g.state.motoring,"dismount at cinema")
        if far {
            try walk(V2(5465.83,8474.51),Redway.lantern)
            try walk(V2(5468.11,8474.53),Redway.lantern)
        }
        try walk(V2(5472.38,8475.72),Redway.lantern)
        try capture("18-cinema")
        try walk(V2(5474.99,8475.72),Redway.lantern)
        try walk(Redway.console,Redway.lantern)
        try capture("19-dial")
        segment="projector"
        try tick([.south]);try hold(26)
        try requireState(g.state.show?.far==far,"load a print")
        try capture("20-cards")
        try hold(movie==nil ? 10:146)
        try tick([.south]);try hold(2)
        var projected=0
        while let lamp=g.state.show,projected<2160 {
            let change=clamp((lamp.target-lamp.speed)*2,-1,1)
            try tick([],change);projected+=1
            if lamp.progress>Float(lamp.part)*0.2+0.088 {
                try capture("21-picture-"+String(lamp.part))
            }
            if lamp.part>0 && !lamp.steady {try capture("22-change")}
            if projected==741 && movie==nil {try saveReload()}
            try requireState(lamp.tears==0,"unexpected splice")
        }
        try requireState(projected<2160 && g.state.show==nil,"end of show")
        let fee=far ? 1700:1150
        try requireState(g.mode == .summary(Redway.job,fee) && g.state.job==nil && g.state.cash==budget+fee &&
                         g.state.prints==(far ? 2:1),"unlock and bill")
        try capture("23-payout")
        try hold(movie==nil ? 6:176)
        try tick([.south]);try hold(8)
        if movie==nil {
            try tick([.south]);try hold(6)
            try requireState(g.state.show?.replay==true && g.state.show?.far==far,"replay access")
            try tick([.north]);try hold(6)
            try requireState(!g.state.projecting,"leave projector")
        }
        try movie?.close()
        log("PASS • \(far ? "Night post":"The last light") • £\(fee) • \(ticks) ticks, \(projected) projection ticks • zero contacts or torn splices")
        log("Sampled \(cpu.count) frames • \(hot) over 16.67 ms CPU or GPU • peak footprint \(peak) bytes • final Metal allocation \(r.device.currentAllocatedSize) bytes")
        log("Encode CPU • "+describe(cpu));log("GPU • "+describe(gpu))
        if trace {try sheet.write(to:out.appendingPathComponent("redway.csv"),atomically:true,encoding:.utf8)}
        try saveLog("redway.txt")
    }
}
