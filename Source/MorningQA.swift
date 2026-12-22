import Foundation
import simd

extension QA {
    func morningJourney()throws {
        let which=opt.read("--take","stood")
        let list=MorningTake.Choice.allCases.filter{which=="all" || which==$0.rawValue}
        guard !list.isEmpty else {throw GameError.message("Unknown Wick take")}
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        for choice in list {
            s.start(morning:true);g.automatic=false
            let dt:Float=1/60
            var run=MorningTake(choice)
            run.reload=opt.has("--reload") || which=="all"
            let script:[(Float,String)]=[(0.5,"wick"),(3.6,"sleep"),(5.94,"glove"),(8.97,"title"),(9.86,"boot"),(10.26,"out"),(10.83,"feet"),(11.32,"wobble"),(12.31,"over"),(14.88,"seat"),(19.22,"rain"),(25.76,"please")]
            let after:[(Float,String)]=[(-0.63,"ready"),(0.24,"flash"),(1.68,"again"),(4.7,"down"),(7.71,"yard"),(9.7,"trailer"),(11.27,"boat"),(14.04,"can"),(16.85,"contact"),(19.68,"prints"),(21.35,"pack"),(24.68,"back"),(26.58,"quiet"),(27.62,"take"),(29.36,"hat"),(30.23,"wipe"),(32.84,"comb"),(34.26,"pat"),(36.05,"photo"),(38.78,"wiper"),(44.32,"sign"),(49.56,"run"),(52.65,"service"),(60.19,"fare"),(63.97,"signoff"),(64.8,"pips"),(68.7,"bus"),(70.08,"away"),(72.09,"paid"),(74.19,"puff"),(77,"bye")]
            var seen=Set<String>()
            let profile=opt.has("--profile-wick")
            var cpu=[Double](),gpu=[Double](),wall=[Double]()
            var csv="phase,tick,clock,since_flash,departure,cpu_ms,gpu_ms,wall_ms,footprint_B,metal_B,triangles,rt_triangles\n"
            var peak:UInt64=0,mem=0
            let film=opt.has("--clip") ? try ReelWriter(self,"Wick in February"):nil
            while !run.finished && run.issue==nil {
                let t=profile ? ProcessInfo.processInfo.systemUptime:0
                let input=run.input(g)
                g.step(dt,input);s.ui.seconds+=dt;s.view=s.camera.update(g,dt)
                guard let p=g.state.morning else {break}
                if choice.wiper && p.f>=38.77 && p.f<39 && !profile && film==nil && seen.insert("glass").inserted {
                    let keep=s.view
                    let post=PipStage.midge(g.catalog).applied(to:PipStage.wiper)
                    s.view=Viewpoint(eye:post.at(V3(-0.126,-0.156,0.334)),target:post.p,fov:0.535)
                    try autoreleasepool {try snap(choice.rawValue+"-glass")}
                    s.view=keep
                }
                if profile {
                    let update=(ProcessInfo.processInfo.systemUptime-t)*1000
                    let pair=try autoreleasepool {try frame(sync:run.tick==1)}
                    let span=(ProcessInfo.processInfo.systemUptime-t)*1000
                    let fp=footprint(),size=r.device.currentAllocatedSize
                    peak=max(peak,fp);mem=max(mem,size)
                    let act=p.title ? "title":!p.handedOver ? "exit":p.f<2 ? "rain":p.f<6.41 ? "ladder":
                            p.f<26 ? "camera":p.f<39 ? "comb":!p.boarding ? "walk":p.bus.travel<2 ? "bus":"away"
                    if run.tick>20 {
                        cpu.append(update+pair.0);gpu.append(pair.1);wall.append(span)
                    }
                    csv+="\(act),\(run.tick),\(p.clock),\(p.f),\(p.boardingAt),\(update+pair.0),\(pair.1),\(span),\(fp),\(size),\(r.stats.triangles),\(r.stats.rtTriangles)\n"
                } else if let film {
                    if p.f<74 {try autoreleasepool {try film.push(self,run.tick==1)}}
                } else if !opt.has("--fast") && (which != "all" || choice == .stood) {
                    let events=p.clock<26 ? script:after
                    let local=p.clock<26 ? p.clock:p.f
                    for (mark,name) in events where abs(local-mark)<dt && seen.insert(name).inserted {
                        if opt.has("--blocking") {
                            try blocking(p,name)
                        } else {try autoreleasepool {try snap(choice.rawValue+"-"+name)}}
                    }
                }
            }
            try film?.close()
            if opt.has("--prints") && opt.has("--fast") {
                _=try autoreleasepool {try frame(sync:true)}
            }
            if let sheet=s.composer.february.image,!profile && (!opt.has("--fast") || opt.has("--prints")) {
                let file=out.appendingPathComponent(choice.rawValue+"-pair.png")
                try writePNG(pixels(sheet),sheet.width,sheet.height,file)
            }
            if profile && !cpu.isEmpty {
                log("\(s.composer.frame.width)x\(s.composer.frame.height)  •  \(cpu.count) draws after 20 warm-up frames")
                log("CPU update + encode  "+describe(cpu))
                log("GPU commands         "+describe(gpu))
                log("wall, serial + wait  "+describe(wall))
                log("Wall >16.667 ms • \(wall.filter{$0>1000/60}.count) • peak footprint \(peak) B • peak Metal \(mem) B")
                try csv.write(to:out.appendingPathComponent(choice.rawValue+"-wick.csv"),atomically:true,encoding:.utf8)
            }
            guard run.finished,run.issue==nil,let record=g.state.february else {
                throw GameError.message("Wick • "+choice.rawValue+" • "+(run.issue ?? "lost scene"))
            }
            log("PASS • "+choice.rawValue+" • "+record.shot.rawValue+" • \(run.tick) ticks, \(run.saves) resumes, \(g.state.contacts) contacts")
            if opt.has("--prints") {try checkPrints(choice,record)}
            if opt.has("--postmark") {try readAtWick(choice)}
            try saveLog("february.txt")
        }
    }
}

extension QA {
    /// Keep camera tests on the live player path. The rig doesn't know a
    /// snapshot is being taken and every lens sees exactly the same frame.
    private func blocking(_ p:Morning,_ name:String)throws {
        let keep=s.view
        defer {s.view=keep}
        func take(_ index:Int,_ from:V3,_ to:V3,_ fov:Float)throws {
            s.view=Viewpoint(eye:from,target:to,fov:fov)
            try autoreleasepool {try snap("lens-"+name+"-"+String(index))}
        }
        if name=="prints" || name=="contact" {
            let pose=PipStage.tripod(g,p,PipStage.table(g.catalog))
            guard let paper=pose.papers.last else {return}
            let face=name=="prints" ? paper.back:paper.face
            let aim=name=="prints" ? face.p:(face.p+(pose.papers.first?.face.p ?? face.p))*0.5
            for (i,x) in [V3(-0.078,0.159,0.261),V3(0,0.012,0.288),V3(0.021,-0.049,0.271),
                           V3(-0.151,-0.034,0.214),V3(0.254,0.069,0.325),V3(0.052,0.024,0.462)].enumerated() {
                try take(i,face.at(x),aim,name=="prints" ? 0.55:0.71)
            }
        }
        guard let quiet=PipStage.grooming(g.visible,p,g.catalog) else {return}
        let shell=PipStage.midge(g.catalog)
        if name=="photo",let card=quiet.caughtPrint {
            let printFrame=shell.applied(to:card)
            for (i,x) in [V3(-0.08,0.299,0.196),V3(0,0,0.287),V3(0.061,0.097,0.225),
                           V3(-0.176,0.025,0.296),V3(-0.091,0.121,0.40),V3(-0.09,-0.082,0.271)].enumerated() {
                try take(i,printFrame.at(x),printFrame.p,0.606)
            }
        }
        if ["wipe","comb","hat","quiet"].contains(name) {
            let tight=["wipe","comb"].contains(name)
            let aim=tight ? quiet.contact ?? quiet.right.contact:V3(-1.624,1.185,-0.489)
            let spots=tight ?
            [V3(-0.936,1.68,-1.123),V3(-0.72,1.696,-0.52),V3(-1.2,1.651,0.65),
             V3(-2.02,1.89,0.52),V3(-1.793,1.76,-2.091),V3(-1.025,1.913,0.124)]:
            [V3(-3.75,1.57,-0.496),V3(0.235,1.94,-1.78),V3(-1.85,1.887,2.29),
             V3(-3.21,1.73,1.817),V3(-1.845,2.178,-2.857),V3(-1.524,1.47,-2.76)]
            for (i,q) in spots.enumerated() {
                try take(i,shell.at(q),shell.at(aim),tight ? 0.649:0.904)
            }
        }
    }
}

extension QA {
    func checkPrints(_ choice:MorningTake.Choice,_ roll:February)throws {
        let root=choice.rawValue+"-"
        let wrong=DoublePrint.check(PilotLines.scenes)
        for issue in wrong {log("Photo check • "+issue)}
        let original=g.state
        let count=original.collected.count
        defer {s.show(.play);g.state=original;g.refresh()}
        func photo(_ tag:String,_ t:Float=0.9)throws {
            s.ui.modalTime=t
            try autoreleasepool {try snap(root+tag)}
        }
        func check(_ ok:Bool,_ title:String)throws {
            guard ok else {throw GameError.message("February • "+title)}
        }
        // Follow the same controller path for a player who reads the paper
        // now and another who gets Nel's copy before opening the album.
        if roll.ownPrint {
            s.openAlbum()
            try check(s.ui.album.printLeaf == .spread,"missing flyleaf")
            try photo("album")
            s.albumPress("return");try photo("yours")
            s.albumPress("return");try photo("turn",0.194);try photo("pencil")
            try check(s.ui.album.printLeaf == .mine && s.ui.album.back,"card flip")
            s.albumPress("escape");s.albumPress("escape")
            try check(s.ui.page == .play,"put away")
        }
        // The independent radio fixture starts after Dead air. No completion
        // is awarded in the real take or in the save used to resume it.
        g.state.done.append(0)
        if g.state.car==nil {g.state.car=g.state.parked.removeFirst()}
        g.state.speed=15
        g.state.story?.stop()
        g.februaryRadio()
        try check(g.state.february?.nel==true,"missed radio reply")
        let lines=g.state.story?.queue.map{$0.words} ?? []
        try check(lines.first==Morning.lines("nel/photo/"+roll.shot.rawValue).first?.words,"incorrect reply")
        g.state.story?.stop();g.februaryRadio()
        try check(!(g.state.story?.queue.first?.words==lines.first),"duplicate reply")
        g.state.car=original.car;g.state.parked=original.parked
        g.state.speed=original.speed
        s.openAlbum()
        if s.ui.album.printLeaf==nil {s.albumPress("p")}
        try photo("spread")
        s.albumPress("left");try photo("theirs")
        s.albumPress("return");try photo("desk")
        s.albumPress("p");try photo("cards")
        try check(s.ui.album.printLeaf==nil && g.state.collected.count==count,"postcard count changed")
        s.albumPress("p")
        s.ui.padActive=true;s.ui.sony=true
        s.padRouter=PadRouter()
        func tap(_ b:PadButton) {
            for held in [false,true,false] {
                s.pollPad(PadSample(kind:"DualSense",held:held ? [b]:[]),1/60)
            }
            s.ui.modalTime=1
        }
        tap(.south);tap(.south)
        try check(s.ui.album.back,"controller turn")
        tap(.north);try check(s.ui.album.printLeaf==nil,"controller bookmarks")
        tap(.north);try photo("pad")
        tap(.east);try check(s.ui.page == .play,"controller put away")
        if !wrong.isEmpty {throw GameError.message("In the album • "+wrong.joined(separator:", "))}
        log("PASS • ink and joins, conditional reply, two copies, original count, keyboard and injected DualSense")
    }
}

extension QA {
    /// A second fixture after the live Lizard run. Skip the intervening
    /// distance, keep the original film, and walk the actual verge and path.
    func readAtWick(_ choice:MorningTake.Choice)throws {
        guard let post=g.catalog.wickPost,let source=g.state.february,let midge=g.state.morning?.midge else {
            throw GameError.message("Wick • the A99 lay-by or the film is absent")
        }
        let id=choice.rawValue+"-north-"
        let step:Float=1/60
        let previous=g.state
        let camera=s.view
        let weather=g.weather
        let wet=choice == .hold || choice == .ride
        defer {g.state=previous;s.view=camera;g.weather=weather;g.refresh()}
        func requireScene(_ expression:Bool,_ why:String)throws {
            if !expression {throw GameError.message("Wick • "+id+why)}
        }
        let kept=g.state.ladyCar
        guard var machine=g.state.car ?? previous.parked.first(where:{$0.id==midge}) else {
            throw GameError.message("Wick • missing Midge at the transfer point")
        }
        machine.p=xz(post.parked.p);machine.yaw=yawOf(xz(post.parked.z))
        g.state.morning=nil;g.state.car=nil;g.state.speed=0;g.state.velocity = .zero
        g.state.parked.removeAll{$0.id==machine.id}
        g.state.parked.append(machine)
        g.state.ladyCar=kept
        g.state.pos=xz(post.door);g.state.yaw=machine.yaw
        g.weather = .fixed;g.state.hours=wet ? 14.45:10.18
        g.state.wet=wet ? 0.72:0;g.state.precipitation=wet ? 0.58:0
        g.state.story?.queue=[]
        g.traffic=[];g.people=[]
        g.refresh();s.camera.recenter(g)
        func tick(_ i:Control=Control()) {
            g.step(step,i);s.ui.seconds+=step;s.view=s.camera.update(g,step)
        }
        func aim(_ seconds:Float) {
            for _ in 0..<Int((seconds*60).rounded()) {tick()}
        }
        func walk(_ path:[V3])throws {
            for pt in path {
                let goal=xz(pt)
                for _ in 0..<420 {
                    let q=goal-g.state.pos
                    if length(q)<0.145 {break}
                    tick(Control(movement:unit(q)*min(1,2.6*length(q))))
                }
                try requireScene(distance(g.state.pos,goal)<0.22,"walk from "+String(describing:g.state.pos)+" to "+String(describing:goal))
            }
            aim(0.4)
        }
        func resume()throws {
            let age=g.state.february?.visit?.age
            try g.saves.save(g.state,g.checkpoint,auto:false)
            let a=try g.saves.load()
            g.restore(a)
            try requireScene(g.state.february?.visit?.age==age && g.state.february?.second==source.second,"letter lost on reload")
        }
        func still(_ tag:String)throws {
            try autoreleasepool {try snap(id+tag)}
        }
        func use(_ kind:WickVisit.Kind)throws {
            try requireScene(g.wickChoice?.0==kind,"interaction missing at "+String(describing:g.state.pos))
            g.action();tick()
            try requireScene(g.state.february?.visit?.kind==kind,"E did not start "+kind.rawValue)
        }
        try walk(post.photoWalk)
        try still("approach")
        if source.delivery == .post {
            try requireScene(g.wickChoice==nil,"other person's copy claimed as yours")
            try walk(Array(post.mailWalk.dropFirst()))
            try use(.mail)
            try still("seal");aim(0.79);try resume();aim(0.98);try still("letter")
            aim(0.95)
            try requireScene(g.state.february?.ownPrint==true,"missing envelope contents")
            try walk(Array(post.mailWalk.reversed().dropFirst()))
        }
        try use(.compare)
        aim(1.22);try still("line")
        try resume();aim(1.91);try still("words")
        try requireScene(g.state.february?.damp==wet && g.state.february?.wick==true,"weather line")
        try use(.compare)
        aim(0.65);try still("back")
        aim(2.82)
        if kept != nil {
            try use(.home);aim(1.96);try still("lady")
            try requireScene(g.state.february?.home==true && g.state.ladyCar==nil,"passenger on the loose")
            aim(1.56)
        }
        try requireScene(g.state.february?.first==source.first && g.state.february?.second==source.second &&
                         g.state.contacts==previous.contacts && g.state.february?.visit==nil,"visit changed original or contact")
        s.openAlbum();s.ui.modalTime=0.9;try still("keepsake")
        s.show(.play)
        log("PASS • Wick lay-by, walking, mail, matching and caption • "+choice.rawValue+" • "+(wet ? "rain":"dry"))
    }
}
