import simd

extension QA {
    func cornersProof()throws {
        s.start()
        s.ui.showHUD=true
        s.ui.quality=clamp(opt.int("--quality",2),0,r.ray==nil ? 2:3)
        let road=try require(g.world.roads.first{$0.a=="truron" && $0.b=="carland"},"missing Truro high street")
        let ref=LaneRef(id:road.id)
        let crossing=try require(g.catalog.zebras[road.id],"missing Truro crossing")
        let side=road.style.width*0.5+1.5
        let at=try require(stride(from:max(12,crossing.s-49),to:min(road.meters-10,crossing.s+49),by:1).first { station in
            abs(station-crossing.s)>6 && [-5,-2,0,2,5].allSatisfy { delta in
                let p=road.sample(station+Float(delta),offset:side).p
                return g.catalog.clearForFoot(p,0.7) && !g.floorHazard(p) && g.world.pedestrianEdge(p)>0.7
            }
        },"could not find a clear pavement for the corner fixture")
        let spot=road.sample(at,offset:side),forward=spot.f
        func reset(_ p:V2) {
            g.fresh();g.automatic=false;g.showIntro=0;g.state.parked=[]
            g.crowdClock=400;g.routeEnabled=false;g.state.pos=p;g.state.yaw=yawOf(forward)
            g.weather = .fixed;g.overrideHour=opt.has("--night") ? 21.16:15.83
            g.refresh()
        }
        func walker(_ metres:Float,_ coat:Int,_ walking:Bool=true)->Walker {
            let p=road.sample(at+metres,offset:side)
            return Walker(ref:ref,s:at+metres,p:p.p,yaw:yawOf(p.f),phase:0.5*Float(coat),
                          pace:walking ? 0.84:0,timer:40,clothing:coat,side:side,height:1,nextCross:60)
        }
        func pose(_ focus:V2,_ shift:Float=0) {
            let beside=right(forward)
            let eye=focus-forward*5.4-beside*3.2
            s.view=Viewpoint(eye:v3(eye,g.catalog.contactY(eye)+2.22),
                             target:v3(focus,g.catalog.contactY(focus)+1.36),fov:0.86,filmShift:V2(shift,0))
        }
        func capture(_ name:String,_ beat:Int,_ shift:Float=0)throws {
            let line=try require(g.corners.speech,"missing subtitle for "+name)
            if line.beat != beat {throw GameError.message("wrong subtitle turn for "+name)}
            let w=try require(g.cornerPose(line.speaker),"missing live speaker")
            pose(w.p,shift)
            try snap(name)
            log(name+" • "+line.text)
        }

        reset(spot.p-forward*0.9+right(forward)*1.05)
        g.people=[walker(-1.45,7),walker(0.65,16)]
        var first=false,reply=false
        for _ in 0..<500 {
            g.step(1/60,Control())
            guard let line=g.corners.speech,g.state.clock>line.start+0.34 else {continue}
            if line.beat==0 && !first {
                try capture("corners-01-overheard",0)
                try capture("corners-02-screen-edge",0,0.94)
                first=true
            } else if line.beat==1 && !reply {
                try capture("corners-03-reply",1);reply=true;break
            }
        }
        guard first,reply else {throw GameError.message("corner exchange did not complete")}

        reset(spot.p-forward*2.75)
        g.people=[walker(0,15,false)]
        var reacted=false
        for _ in 0..<100 {
            g.step(1/60,Control(run:true,movement:forward))
            if let line=g.corners.speech,g.state.clock>line.start+0.3 {
                try capture("corners-04-passing-reaction",0);reacted=true;break
            }
        }
        guard reacted else {throw GameError.message("a passing runner did not get a reaction")}
        try saveLog("corners.txt")
    }
}
