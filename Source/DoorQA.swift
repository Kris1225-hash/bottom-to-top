import Foundation
import simd

extension QA {
    func doors()throws {
        s.ui.quality=opt.int("--quality",3)
        s.start();s.photoRequested=true
        let w=g.world,m=w.place("truron",65,-2)
        let movie=opt.has("--movie") ? try ReelWriter(self,"At the wheel"):nil
        let live=opt.has("--follow")
        var count=0
        let only=opt.int("--car",-1)
        for v in Vehicle.allCases where only<0 || only==v.rawValue {
            if v == .cairn && ArtLibrary.shared?[v.asset,0] == nil {
                if only==v.rawValue {throw GameError.message("Pack the Cairn before checking its doors")}
                continue
            }
            let d=DoorShape(v)
            let id=String(v.rawValue)
            let root=Chassis.frame(g.catalog,m.p,yawOf(m.f),v,true)
            func study(_ side:Float,_ name:String) {
                if live {return}
                let scale:Float=d.tall ? 1.213:1
                let z=d.hip.z
                var p=V3(side*3.33*scale,d.hip.y+1.12,z-2.59*scale)
                var at=V3(0.61*side,d.hip.y+0.289,z)
                var fov:Float=0.744
                if name=="profile" {p=V3(4.75,d.hip.y+0.84,z);at.x=0;fov=0.734}
                if name=="front" {p=V3(1.83,d.hip.y+1.523,z+3.94);at.x=0;fov=0.584}
                s.view=Viewpoint(eye:root.at(p),target:root.at(at),fov:fov)
            }
            func save(_ label:String)throws {
                try autoreleasepool {try snap(id+"-"+label)}
            }
            func verify(_ pass:Bool,_ note:String)throws {
                if !pass {throw GameError.message(v.name+" • "+note)}
            }
            var stamp:Float = -1
            var snapshot:VehicleTransfer?
            func mark(_ boarding:Bool)throws {
                try verify(g.transfer?.entering==boarding,"save must be inside transfer")
                stamp=g.state.clock
                snapshot=g.transfer
                g.store()
                let a=try g.saves.load()
                let model=boarding ? a.run.car?.model:a.run.parked.first(where:{$0.id==0})?.model
                try verify(a.run.clock==stamp && a.run.driving==boarding && model==v && a.run.pos==g.state.pos,"wrong saved state")
            }
            func resume(_ driving:Bool)throws {
                let scene=g.sceneNumber
                try verify(g.state.clock>stamp+0.12 && snapshot?.entering==driving,"missing mid-action checkpoint")
                // Exercise a load with an active rig, after the clock has
                // advanced enough to distinguish it from a failed read.
                g.transfer=snapshot
                g.load()
                try verify(g.sceneNumber != scene && g.transfer==nil && g.state.clock==stamp && g.state.driving==driving,"stale identity or transfer")
                snapshot=nil
                stamp = -1
            }
            func setup(_ sign:Float) {
                g.fresh();g.automatic=false;g.showIntro=0;g.routeEnabled=false
                let car=Parked(id:0,p:m.p,yaw:yawOf(m.f),model:v,color:v.paint)
                g.state.parked=[car]
                g.state.pos=m.p+right(m.f)*(sign*(v.width*0.5+0.79))+m.f*min(1.89,d.back-0.08)
                if opt.has("--approach") {
                    let which:Float=sign>0 ? -1:1
                    g.state.pos=m.p+right(m.f)*sign*0.17+m.f*which*(v.length*0.5+0.873)
                }
                g.state.yaw=yawOf(m.f)-sign*0.48
                g.state.hours=15.42;g.state.clock=2.34
                g.refresh()
                s.camera.cam=0;s.camera.recenter(g)
                s.view=s.camera.update(g,1/60)
            }
            for sign:Float in [1,-1] {
                setup(sign)
                let dir=sign>0 ? "r":"l"
                study(sign,"open")
                if sign>0 {
                    try save("parked")
                    if let movie {
                        for n in 0..<33 {try autoreleasepool {try movie.push(self,n==0)}}
                    }
                }
                s.press("f")
                try verify(g.state.driving && g.transfer?.side==sign,"near-side boarding")
                var stages=Set<Int>()
                let end=Int(ceil((g.transfer?.duration ?? 0)*60))+3
                for n in 0..<end {
                    g.step(1/60,Control())
                    _=s.camera.update(g,1/60)
                    if live {s.view=s.camera.viewpoint}
                    let t=g.transfer?.seated ?? 1
                    for j in [19,34,47,61,83] where t*100>=Float(j) && stages.insert(j).inserted {
                        if sign>0 || j==47 || v == .wren {
                            try save(dir+"-"+String(j))
                            try verify(r.carPanes.count>0,"no glass")
                        }
                        if j==34 {try mark(true)}
                    }
                    if let movie,sign>0 {try autoreleasepool {try movie.push(self)}}
                    if n>Int(ceil((1.47+2.25)*60))+3 {throw GameError.message("Seat timeout")}
                }
                try verify(g.transfer==nil && g.state.driving,"door failed to close")
                if sign>0 {
                    for name in ["profile","front"] {study(1,name);try save(name)}
                    study(1,"open")
                    if let movie {
                        for _ in 0..<20 {
                            g.step(1/60,Control())
                            try autoreleasepool {try movie.push(self)}
                        }
                    }
                }
                try resume(true)
                try verify(g.state.car?.id==0 && !g.state.parked.contains(where:{$0.id==0}),"load inside")
                s.press("f")
                try verify(!g.state.driving && g.transfer?.entering==false,"disembark")
                let leave=Int(ceil((g.transfer?.duration ?? 0)*60))+3
                for n in 0..<leave {
                    g.step(1/60,Control())
                    if live {s.view=s.camera.update(g,1/60)}
                    if n==Int((g.transfer?.swingTime ?? 0)*30) {try mark(false);if sign>0 {try save("exit")}}
                    if let movie,sign>0 {try autoreleasepool {try movie.push(self)}}
                }
                try verify(g.transfer==nil && !g.state.driving,"exit failed")
                try resume(false)
                try verify(g.state.parked.filter{$0.id==0}.count==1,"load outside")
                count+=1
            }
        }
        try movie?.close()
        log("PASS • \(count) board and leave cycles • \(count*2) saves during transfers • \(count*2) clean reloads")
        try saveLog("doors.txt")
    }
}
