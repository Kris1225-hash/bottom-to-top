import Foundation
import simd

// The fixture is the meeting outside the arcade. Every transition afterwards
// is a control, an ordinary menu/door interaction, or a real road-book load.
final class OpeRide {
    enum Version: String, CaseIterable {
        case frontVan, sideKestrel
        var money: Bool { self == .frontVan }
        var reload: Bool { self == .frontVan }
    }

    private enum Cue {
        case walk(V2,Float,String), speech(String,Float), offer, accept
        case act(OpeStage), cabinet, read(Int), save, resume, board, road, alight, cross, finish
    }

    let version: Version
    private let yard: ShillingYard
    private let lane: KeastLane
    private let road: RoadTest
    private var cues: [Cue] = []
    private var cue = 0
    private var held: Float = 0
    private var priorPhase: Float = 1
    private var dealt = false
    private var saved: Run?
    private(set) var elapsed: Float = 0
    private(set) var frames = 0
    private(set) var issue: String?
    private(set) var saves = 0
    private(set) var resumes = 0
    private(set) var coins = 0
    private(set) var litDrops = 0
    private(set) var sawPatrol = false
    private(set) var wasSeen = false
    private(set) var highestAlert = 0
    private(set) var pages = [Int]()
    var onEvent: ((String)->Void)?
    var finished: Bool { cue >= cues.count }

    init(_ g: Game, _ version: Version) throws {
        self.version = version
        guard let yard = g.catalog.shillingYard,
              let lane = g.catalog.keastLane else { throw GameError.message("Small change plots missing") }
        self.yard = yard
        self.lane = lane
        g.fresh()
        g.automatic = false
        g.state.pos = PennyBank.meet + PennyBank.front * 0.85
        g.state.yaw = angle(PennyBank.yaw + pi)
        g.refresh()

        road = RoadTest(g,part:"intro")
        road.actions = [.drive(try Self.trail(g.world,yard,lane,version))]
        road.onEvent = { [weak self] s in self?.say(s) }

        func point(_ x: Float,_ z: Float,_ text: String,_ range: Float = 0.33) -> Cue {
            .walk(PennyBank.point(x,z),range,text)
        }
        cues = [.speech("Win at the door",0.85),.offer,.accept,.speech("The two doors",1.6)]
        if version.money {
            cues += [point(-1.23,3.56,"The big switch"),.act(.cabinet),.speech("The shutter rises",1.38),
                     point(0,3.58,"Front threshold"),point(0,1.62,"Inside the arcade")]
        } else {
            cues += [point(4.43,3.87,"Around the frontage"),point(4.17,0.71,"The side handle"),
                     .act(.cabinet),.speech("The side door opens",0.69),
                     point(2.49,0.71,"Inside the side door"),point(0.35,0.50,"Past the machines")]
        }
        cues += [
            point(0,-1.12,"Safe Harbour"),.act(.cabinet),.speech("First look at the cabinet",1.1),
            .cabinet,.speech("The key and the ring",2.1),
            point(-1.16,0.44,"Towards the booth"),point(-1.83,0.50,"The red telephone"),
            .act(.safe),.speech("Finn on the telephone",1.2),
            point(-2.27,-0.62,"Around the booth"),point(-2.34,-1.27,"The strongroom"),
            .act(.ledger),.speech("The shelf",0.7),.act(.ledger),.speech("The first page",1.1),
            .read(0),.speech("The next page",1.1)
        ]
        if version.reload {cues += [.save,.resume,.speech("Back at the book",1.15)]}
        cues += [
            .read(1),.speech("The last page",1.1),.read(2),.speech("The keys on the nail",1.1),
            .act(.escape),.speech("The bell",3.1),
            point(-1.84,-0.10,"Past the cabinets"),point(2.19,-0.51,"Towards the yard door"),
            point(2.25,-2.21,"The back door"),.act(.yard),
            point(2.25,-3.89,"Outside the back door"),
            .walk(V2(367,1525),0.5,"Around the old frontage"),
            .walk(V2(367,1542),0.46,"Little Ope"),
            .walk(V2(365,1555),0.44,"The east lane"),
            .walk(yard.footEntry,0.52,"The loading yard")
        ]
        if !version.money {cues.append(.walk(V2(373.4,1563),0.31,"Round the parked van"))}
        let pick: Vehicle = version.money ? .van:.classic
        let shape = DoorShape(pick), f = dir(yard.carYaw)
        let hinge = (version.money ? yard.van:yard.kestrel)
            + right(f)*(shape.x+0.65) + f*(shape.back-0.175)
        cues += [
            .walk(hinge,0.23,"The driver's door"),.board,.speech("Settling in",0.9),.road,.alight,
            .walk(lane.frame.point(V2(-4.05,0)),0.26,"At the verge"),.cross,
            .walk(lane.footGate,0.28,"The blue gate"),.act(.ending),.finish
        ]
    }

    private func say(_ text: String) {
        onEvent?(String(format:"%7.2f  ",elapsed)+text)
    }

    private func next() {
        cue += 1
        held = 0
    }

    private func stop(_ g: Game,_ reason: String) {
        let point = PennyBank.local(g.state.pos)
        let keast = lane.frame.local(v3(g.state.pos,0))
        let message = "\(reason) • \(g.mode) • \(g.state.pos) • bank \(point) • keast \(keast.x),\(keast.z) • \(g.notice)"
        issue = message
        say(message)
    }

    func tick(_ g: Game,_ dt: Float = 1/60) -> Control {
        guard !finished, issue==nil else { return Control() }
        held += dt
        elapsed += dt
        frames += 1
        highestAlert = max(highestAlert,g.state.law.level)
        sawPatrol = sawPatrol || (g.state.law.level>0 && !g.state.law.cops.isEmpty)
        wasSeen = wasSeen || (g.state.law.seen && !g.state.law.cops.isEmpty)
        if case .failed = g.mode {stop(g,g.notice); return Control()}
        switch cues[cue] {
        case .walk(let target,let margin,let label):
            if distance(g.state.pos,target)<margin {say(label);next();return Control()}
            if held>28 || g.state.driving || g.state.atBank {
                stop(g,"can't walk towards "+label);return Control()
            }
            var input = Control()
            let offset = target-g.state.pos
            input.movement = unit(offset)*clamp(length(offset)*1.85,0.22,1)
            return input
        case .speech(let label,let minimum):
            if held>=minimum && g.state.story?.queue.isEmpty != false {say(label);next()}
            else if held>46 {stop(g,"dialogue never ended: "+label)}
            return Control()
        case .offer:
            g.action()
            if g.mode == .brief(PennyBank.job) {say("Small change");next()}
            else {stop(g,"Win did not offer the job")}
            return Control()
        case .accept:
            if !version.money {g.replyBy(1)}
            g.action()
            if g.state.penny?.stage == .doors {next()}
            else {stop(g,"could not accept the brief")}
            return Control()
        case .act(let stage):
            g.action()
            if g.state.penny?.stage==stage {next()}
            else {stop(g,"expected "+String(describing:stage))}
            return Control()
        case .cabinet:
            return play(g,dt)
        case .read(let page):
            guard g.state.penny?.page==page else {stop(g,"can't read page \(page+1)");return Control()}
            pages.append(page)
            g.action()
            if (page<2 && g.state.penny?.page==page+1) || (page==2 && g.state.penny?.stage == .keys) {
                say("Read page \(page+1)");next()
            } else {stop(g,"the book didn't turn")}
            return Control()
        case .save:
            saved = g.state
            g.store()
            saves += 1
            next()
            return Control()
        case .resume:
            do {
                let archive = try g.saves.load()
                guard let saved,archive.run.pos==saved.pos,archive.run.penny?.page==saved.penny?.page,
                      archive.run.penny?.board==saved.penny?.board else {
                    stop(g,"the road book changed the scene");return Control()
                }
                g.restore(archive)
                resumes += 1
                next()
            } catch { stop(g,"road book: "+error.localizedDescription) }
            return Control()
        case .board:
            g.toggleVehicle()
            if g.state.car?.id == (version.money ? PennyBank.van:PennyBank.car) {next()}
            else {stop(g,"could not get into the chosen car")}
            return Control()
        case .road:
            let input = road.tick(g,dt)
            if let issue=road.issue {stop(g,issue)}
            else if road.finished {next()}
            return input
        case .alight:
            guard g.state.law.level==0, g.state.penny?.called==true, sawPatrol, wasSeen,
                  g.state.escapes>0 else {
                stop(g,"reached the lay-by without escaping a real patrol");return Control()
            }
            g.toggleVehicle()
            if !g.state.driving {next()} else {stop(g,"couldn't leave the car in the lay-by")}
            return Control()
        case .cross:
            // Cross square to the road from the edge of the lay-by. Let
            // cars already close enough to reach the crossing pass first.
            let start = lane.frame.point(V2(-4.05,0))
            let end = lane.frame.point(V2(4.04,0))
            if distance(g.state.pos,end)<0.29 {say("Across the lane");next();return Control()}
            if held>28 {stop(g,"could not cross the lane");return Control()}
            if distance(g.state.pos,start)<0.45 && !gapInTraffic(g) {return Control()}
            var input = Control()
            input.movement = lane.frame.rightward
            return input
        case .finish:
            if case .summary(PennyBank.job,_)=g.mode, g.state.done.contains(PennyBank.job),
               g.state.pennyBook?.paid == (version.money ? 1:2) {
                say("Small change complete");next()
            } else if held>46 {stop(g,"delivery did not finish")}
            return Control()
        }
    }

    private func gapInTraffic(_ g: Game) -> Bool {
        let frame = lane.frame
        for car in g.traffic {
            let local = frame.local(v3(car.p,0))
            guard abs(local.x)<4.4,abs(local.z)<70 else {continue}
            let along = dot(dir(car.yaw),frame.forward)*car.speed
            let until = local.z*along<0 ? abs(local.z/along):Float.infinity
            if abs(local.z)<4.2 || until<3.4 {return false}
        }
        return true
    }

    private func play(_ g: Game,_ dt: Float) -> Control {
        guard let run=g.state.penny else {stop(g,"cabinet unavailable");return Control()}
        if run.stage == .telephone {
            if !run.playing {say("Key in the cup • \(coins) pennies, \(litDrops) on the lamp");next()}
            return Control()
        }
        guard run.stage == .cabinet,run.playing,held<350 else {stop(g,"the key is still on the shelf");return Control()}
        let cabinet=g.change.bank
        var centre: Float?
        cabinet.visitTokens { if $0.isKey {centre=$0.centre.x} }
        guard let x=centre else {return Control()}
        let target=clamp(x,-HarbourCabinet.aimLimit,HarbourCabinet.aimLimit)
        let delta=target-cabinet.aimX
        var input=Control()
        // Use the same steering aim control as the cabinet's live HUD.
        // One considered release per stroke leaves the new coin time to push.
        input.steer=clamp(-delta/(dt*0.358),-1,1)
        if cabinet.phase<priorPhase {dealt=false}
        priorPhase=cabinet.phase
        if !dealt && cabinet.lampLit && cabinet.phase>=0.40 &&
            abs(delta)<0.0023 && cabinet.tagHoldTicks==0 {
            let before=cabinet.coinsIn
            g.action()
            if cabinet.coinsIn>before {
                dealt=true
                coins=cabinet.coinsIn
                litDrops+=1
            }
        }
        return input
    }

    private static func trail(_ w: Network,_ yard: ShillingYard,_ lane: KeastLane,_ version: Version) throws -> Trail {
        guard let exit=w.roads.first(where:{$0.a=="carland" && $0.code=="B3274"}),
              let finish=w.roads.first(where:{$0.a=="croft0" && $0.b=="croft1"}) else {
            throw GameError.message("Small change roads missing")
        }
        let start = version.money ? yard.van:yard.kestrel, merge: Float = version.money ? 10:13
        let b=exit.sample(merge)
        let end=b.p+right(b.f)*exit.style.lane
        let a1=start+dir(yard.carYaw)*9, b1=end+b.f*8
        var t=Trail("Carland, Truro, Penryn",version.money ? 25:26)
        for i in 0...30 {
            let u=Float(i)/30,v=1-u
            let from=start*(v*v*v)+a1*(3*v*v*u)
            let to=b1*(3*v*u*u)+end*(u*u*u)
            t.append(from+to)
        }
        for d in stride(from:merge-1,through:0,by:-1) {
            let p=exit.sample(d)
            t.append(p.p+right(p.f)*exit.style.lane)
        }
        t.roads(w,["carland","truron","truroe","truros","trurow","croft3","croft2","croft1"])
        let at=KeastLane.roadStation
        for d in stride(from:finish.meters,through:at,by:-1) {
            let p=finish.sample(d)
            let beside=1-ease(at+6,at+32,d)
            t.append(p.p+right(p.f)*mix(finish.style.lane,-KeastLane.bayLocal.x,beside))
        }
        t.append(lane.bay+dir(lane.bayYaw)*2.7)
        t.plan()
        return t
    }
}
