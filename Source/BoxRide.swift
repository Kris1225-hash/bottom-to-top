import Foundation
import simd

/// One start pose by the ticket window. From the offer to the receipt this
/// rehearsal only uses the controls and a round trip through the save bank.
final class BoxRide {
    enum Version:String,CaseIterable {
        case buzzer,arch,watchman,nightshift
        var front:Bool {self == .buzzer || self == .watchman}
        var shunt:Bool {self == .buzzer || self == .nightshift}
        var loud:Bool {self == .buzzer || self == .arch}
        var wet:Float {self == .buzzer || self == .watchman ? 0.81:0.18}
    }
    private enum Move {
        case wait(Float),walk(V2),act(BoxStage),offer,accept,drive(GantryPilot.Leg)
        case board(Int),leave,launch,read,seat,performance,receipt
    }
    let version:Version
    private var list=[Move](),cursor=0,held:Float=0
    private var pilot:GantryPilot?
    private var savedRoad=false,savedGig=false
    private(set) var frames=0,issue:String?
    private(set) var pages=[Int](),peak=0,contacts=0,patrol=false,seen=false
    private(set) var pay=0,hits=0,seconds:Float=0
    private(set) var saved=0
    var reloadDuringSong=true
    var consoleKey:((String)->Void)?
    private func key(_ g:Game,_ name:String) {
        if let input=consoleKey {input(name)} else {g.deskButton(name)}
    }
    var onEvent:((String)->Void)?
    var finished:Bool {cursor==list.count}
    init(_ g:Game,_ version:Version) {
        self.version=version
        g.fresh()
        g.automatic=false
        g.showIntro=0
        g.weather = .fixed;g.state.wet=version.wet
        g.state.hours=version.shunt ? 18.62:20.18
        g.state.pos=Platers.meet+V2(0,-0.85)
        g.state.yaw=0;g.refresh()
        func hall(_ x:Float,_ z:Float)->Move {.walk(Platers.at(x,z))}
        func yard(_ x:Float,_ z:Float)->Move {.walk(TramWorks.at(x,z))}
        list=[.wait(1.04),.offer,.wait(2.24),.accept,.wait(1.76),
              hall(16.97,11.33),hall(19.88,9.45),hall(20.24,3.47),
              .board(Platers.loanID),.wait(1.22),.drive(version.front ? .loanToBuzzer:.loanToBolt),
              .leave,.wait(1.02)]
        if version.front {
            list += [yard(-21.75,-46.27),yard(-21.75,-41.18),yard(-18.48,-40.70),yard(-18.48,-32.92),.act(.inside),.wait(1.43),
                     yard(-18.48,-29.9),yard(-19.35,-28.2),yard(-20,-15.7),yard(-18.1,-14),
                     yard(-7.6,-14),yard(-7.6,-4.64),yard(-3.6,-4.64),yard(-2.28,-3.98),yard(-1.82,-0.25)]
        } else {
            list += [yard(21.74,52.3),yard(21.74,32.88),.act(.inside),.wait(1.43),
                     yard(21.74,29.6),yard(21.45,18.7),yard(20.45,12.6),yard(20.45,3.85),
                     yard(4.6,3.7),yard(3.18,3.7),yard(2.36,2.83),yard(1.78,0.25)]
        }
        list += [.board(Platers.cabID),.wait(3.82),.launch,
                 .drive(version.shunt ? .southCabToHall:.eastCabToHall),.leave,.wait(1.26),
                 .walk(Platers.parked+V2(-1.96,3.46)),.walk(Platers.parked+V2(1.96,3.46)),.seat,
                 .act(.pages),.read,.walk(Platers.parked+V2(2.49,-4.23)),hall(-17.4,11.12),
                 hall(0.813,11.1),hall(0.813,6.15),.walk(Platers.mix),.act(.check),
                 .performance,hall(0.813,6.15),hall(0.813,11.13),hall(4.86,11),.receipt]
    }
    private func next(_ line:String="") {
        if !line.isEmpty {onEvent?("\(frames)   \(line)")}
        cursor+=1;held=0
    }
    private func stop(_ g:Game,_ line:String) {
        issue="\(frames) • \(line) • \(list[cursor]) • \(g.state.pos), θ \(g.state.yaw), v \(g.state.speed) • \(g.mode) • \(g.notice) • \(g.closest?.id ?? "-")"
    }
    private func load(_ g:Game) {
        let s=g.state
        g.store()
        do {
            let a=try g.saves.load()
            guard a.run.pos==s.pos,a.run.boxOffice?.stage==s.boxOffice?.stage,
                  a.run.boxOffice?.panel==s.boxOffice?.panel,a.run.law.level==s.law.level,
                  a.run.job?.time==s.job?.time,a.run.boxOffice?.seen==s.boxOffice?.seen else {
                stop(g,"save position, desk or police changed");return
            }
            g.restore(a);saved+=1
            onEvent?("\(frames)   road book \(saved) • \(g.state.pos)")
        } catch {stop(g,"restore \(error)")}
    }
    func tick(_ g:Game,_ dt:Float=1/60)->Control {
        guard !finished,issue==nil else {return Control()}
        frames+=1;held+=dt
        let s=g.state
        contacts=max(contacts,s.contacts)
        peak=max(peak,s.law.level)
        patrol=patrol || !s.law.cops.isEmpty
        seen=seen || s.law.seen && !s.law.cops.isEmpty
        if case .failed(let msg)=g.mode {stop(g,msg);return Control()}
        if g.mode == .busted || g.mode == .wrecked {stop(g,"cab lost");return Control()}
        switch list[cursor] {
        case .wait(let amount):if held>=amount {next()}
        case .offer:
            g.action()
            if g.mode == .brief(Platers.job) {next("Senga   /   Box office")}
            else {stop(g,"no offer")}
        case .accept:
            if !version.front {g.replyBy(1)}
            g.action()
            if g.state.boxOffice?.stage == .yard {next("Midge on loan")}
            else {stop(g,"could not start")}
        case .act(let target):
            g.action()
            if g.state.boxOffice?.stage==target {next(String(describing:target))}
            else {stop(g,"action missed")}
        case .walk(let dest):return walk(g,dest)
        case .seat:
            guard let cab=s.redCab else {stop(g,"no taxi");return Control()}
            return walk(g,Platers.rearDoor(cab.p,cab.yaw))
        case .board(let id):
            g.toggleVehicle()
            if g.state.car?.id==id {next(id==Platers.cabID ? "take the taxi":"take the loan")}
            else {stop(g,"wrong car")}
        case .leave:
            if s.car?.id==Platers.cabID {
                guard s.law.level==0,patrol,seen,s.escapes>0 else {
                    stop(g,"patrol \(patrol), seen \(seen), escapes \(s.escapes), peak \(peak)");return Control()
                }
                seconds=s.job?.time ?? 0
            }
            g.toggleVehicle()
            if !g.state.driving {next("on foot • \(g.state.pos)")}
            else {stop(g,"door blocked")}
        case .launch:
            guard let b=s.boxOffice else {stop(g,"no booking");return Control()}
            if held>25 {stop(g,"jam at the works");return Control()}
            if b.stage == .run {
                guard b.front==version.front,b.shoved==version.shunt,b.turned != b.shoved,b.wheelClock else {
                    stop(g,"wrong exit");return Control()
                }
                next("out • \(peak) alerts • \(s.pos)")
                return Control()
            }
            if !version.shunt && !b.turned {
                if !b.spinning || !b.rotating && abs(b.turn-pi/2)<0.021 {g.action()}
                return Control()
            }
            let target:Float=b.shoved || b.turned ? 4.52:3.12
            return Control(gas:clamp((target-s.speed)*1.56,-0.77,1))
        case .drive(let leg):
            if pilot==nil {
                do {
                    pilot=try GantryPilot(g,leg)
                    if let name=pilot?.routeName {onEvent?("\(frames)   route • "+name)}
                }
                catch {stop(g,"pilot \(error)");return Control()}
            }
            if leg.returning && held>4.4 && !savedRoad {load(g);savedRoad=true}
            var input=pilot!.tick(g,dt)
            if (version == .arch || version == .watchman) && leg.returning && s.law.level>0 && s.boxOffice?.canRing==true && g.hornClock<0 && !g.heldBell && (s.boxOffice?.age ?? 0)>60 {
                input.horn=true
            }
            if let e=pilot?.issue {stop(g,e+" • "+pilot!.diagnostic)}
            else if pilot!.finished {
                next("\(leg.rawValue) • \(held)s • \(s.pos) • \(s.contacts) hits • heat \(s.law.level)")
                pilot=nil
            }
            return input
        case .read:
            guard let b=s.boxOffice else {stop(g,"docket missing");return Control()}
            if b.stage == .hall {
                if pages==[0,1,2,3] {next("back seat • four leaves")}
                else {stop(g,"book \(pages)")}
            } else if b.age>3.81 && g.boxQuiet {pages.append(b.page);key(g,"e")}
        case .performance:
            guard let b=s.boxOffice else {stop(g,"gig missing");return Control()}
            if held>265 {stop(g,"band timed out");return Control()}
            switch b.stage {
            case .check:if b.age>3.8 && g.boxQuiet {key(g,"e")}
            case .song:
                if let cue=b.panel.next,b.panel.beat>=cue.beat-0.011 {
                    key(g,String(cue.lane+1))
                    onEvent?("\(frames)   \(cue.caption) • \(b.panel.beat)")
                }
                if reloadDuringSong && !savedGig && b.panel.beat>71.42 {load(g);savedGig=true}
            case .decision:
                if b.age>3.1 {key(g,"e")}
                else if b.age>1.61 && b.snapped==nil {key(g,version.loud ? "left":"right")}
            case .window:
                if b.loud==version.loud && b.score==11 && b.firstBeat+b.panel.onBeat==11 {
                    hits=b.score;next("11 cues • \(b.loud==true ? "loud":"quiet")")
                } else {stop(g,"wrong outcome • \(b.score) cues")}
            default:break
            }
        case .receipt:
            g.action()
            guard case let .summary(id,amount)=g.mode,id==Platers.job,
                  g.state.hallBook?.loud==version.loud,g.state.hallBook?.hits==11,
                  g.state.slipwayOpen==true,g.state.station==SlipwayRadio.dial,
                  g.state.redCab != nil,savedRoad,savedGig==reloadDuringSong,
                  saved==(reloadDuringSong ? 2:1) else {stop(g,"no receipt");return Control()}
            pay=amount;next("Slipway 98.5   /   £\(pay)")
        }
        return Control()
    }
    private func walk(_ g:Game,_ dest:V2)->Control {
        let d=dest-g.state.pos
        if length(d)<0.136 {next();return Control()}
        if held>11 || g.state.motoring || g.state.atGig {stop(g,"blocked walk");return Control()}
        return Control(run:length(d)>5.8,movement:unit(d)*clamp(length(d)*1.96,0.19,1))
    }
}
