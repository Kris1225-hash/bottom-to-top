import Foundation
import simd

/// A ticket played through normal controls, including a real thumb press,
/// trigger steering, the three-wheel truck and the retail save reader.
final class LotTake {
    enum Version:String,CaseIterable {
        case home,back,twice,quiet,cheap,wrong,early,stolen
        var rear:Bool {self == .back || self == .twice || self == .stolen}
        var bung:Bool {self == .back || self == .quiet || self == .early}
        var boat:Bool {outcome == .clock}
        var outcome:LotDeal {
            switch self {case .back,.wrong:return .saw
            case .twice,.cheap:return .away
            default:return .clock}
        }
        var price:Int {
            switch self {case .cheap:return 48
            case .early:return 291
            case .wrong:return 190
            case .home:return 78
            default:return 115}
        }
    }
    enum Move {
        case wait(Float),walk(V2),press(String),board,hold,bid,carry
        case save(String),drive(LotWay.Course),leave,stage(LotStage)
        case stop,around(V2),assist,choose,final,declare,receipt,listen
    }
    let version:Version
    var onEvent:((String)->Void)?
    var key:((String)->Void)?
    var reload=true
    private var script=[Move](),cursor=0,age:Float=0
    private var wheel:GentlyPilot?
    private var driver:LotPilot?
    private var busDone=false
    private var bought=false
    private var stepTo:V2?
    private var failedHammer=false
    private var sawSpeaker=false
    private(set) var issue:String?
    private(set) var frames=0
    private(set) var records=[String]()
    private(set) var retries=0,peak=0,contacts=0
    private(set) var cost=0
    private(set) var visited=Set<LotStage>()
    private(set) var finished=false
    var move:String {script.indices.contains(cursor) ? String(describing:script[cursor]):"end"}
    var currentTime:Float {age}
    init(_ g:Game,_ version:Version) {
        self.version=version
        g.dayOut(SaleRoom.job)
        script=[.wait(0.48),.press("offer"),.wait(1.41),.press("accept"),.wait(2.1),.press("envelope")]
        if version.rear {
            script += [.walk(V2(405.72,1006.29)),.walk(V2(405.65,980.55)),.walk(V2(428.35,979.18)),
                       .walk(SaleRoom.nance),.press("cold store"),.walk(V2(432.9,980.8)),.walk(V2(432.83,984.5)),
                       .walk(V2(432.81,993.16)),.wait(0.7),.press("phone"),.walk(V2(432.82,997.84))]
            if version != .stolen {script += [.walk(V2(428.9,997.85)),.walk(V2(422.11,996.89))]}
        } else {
            script += [.walk(V2(405.82,1011.74)),.walk(V2(426.12,1010.85)),.walk(SaleRoom.threshold),
                       .walk(SaleRoom.bath),.press("ling"),.hold,
                       .walk(V2(428.44,999.49)),.walk(V2(425.21,998.74)),.walk(V2(422.07,997.12))]
        }
        if version != .stolen {
            script += [.walk(SaleRoom.buyer),.press("auction"),.bid,.wait(1.1),
                       .walk(V2(424.73,997.06)),.walk(V2(428.94,997.86)),.walk(V2(432.69,997.78))]
        }
        script += [.walk(V2(433.47,999.33)),.walk(V2(433.65,1000.46)),.press("board Gently"),.wait(0.7)]
        if !version.rear {script += [.press("phone")]}
        script += [.carry,.stage(.chance)]
        if version.bung {script += [.press("bung")]}
        script += [.wait(6.3),.walk(V2(456.28,1000.12)),.walk(V2(457.85,1000.17)),.walk(V2(459.59,1000.21)),
                   .board,.wait(1.08),.drive(.trunk),.stop,.wait(1.12),.around(V2(1.89,-3.56)),.around(V2(0.18,-3.74)),
                   .press("rack"),.stage(.quiet),.assist,.stage(.choice),.save("gate"),.choose,.board,.wait(1.08)]
        if version.outcome == .clock {
            script += [.drive(.quay),.leave,.wait(1.1),.around(V2(1.79,3.84)),.walk(V2(463.68,1008.66)),
                       .walk(V2(429.11,1008.17)),.walk(SaleRoom.threshold),.walk(SaleRoom.bath),
                       .walk(V2(428.74,999.24)),.walk(V2(424.98,997.89)),.walk(SaleRoom.buyer),
                       .press("boat"),.final,.declare]
        } else if version.outcome == .saw,let c=g.catalog.halfBoard {
            script += [.drive(.halfBoard),.leave,.wait(1.15),.walk(c.entryphoneUse.p),.press("reception"),
                       .listen,.walk(c.keysafeUse.p),.press("key safe")]
        } else if let h=g.catalog.harbourStop {
            script += [.wait(0.36),.leave,.wait(0.88)]
            if version == .twice {script += [.walk(h.bellPress.p),.press("bell"),.listen]}
            script += [.walk(h.board.p),.press("coach")]
        }
        script += [.receipt]
    }
    private func next(_ log:String="") {
        if !log.isEmpty {onEvent?("\(frames)   "+log)}
        age=0;cursor+=1;stepTo=nil
    }
    private func block(_ g:Game,_ why:String) {
        let s=g.state
        issue="\(frames) • \(why) • \(move) at \(s.pos) yaw \(s.yaw) speed \(s.speed) • \(g.mode) • \(String(describing:s.sale?.stage)) • \(g.notice)"
    }
    private func tap(_ g:Game,_ action:String="e") {
        if let key {key(action)}
        else if action=="f" {g.toggleVehicle()}
        else {g.action()}
    }
    private func save(_ g:Game,_ mark:String) {
        if !reload || records.contains(mark) {return}
        let s=g.state
        do {
            let ready=s.saleValid && s.validStory
            guard ready else {block(g,"invalid archive before "+mark);return}
            g.store()
            let a=try g.saves.load()
            guard a.run.pos==s.pos,a.run.sale?.stage==s.sale?.stage,a.run.sale?.dial==s.sale?.dial,
                  a.run.sale?.talk==s.sale?.talk,a.run.sale?.fork.p==s.sale?.fork.p,
                  a.run.sale?.age==s.sale?.age,a.run.sale?.n==s.sale?.n,a.run.sale?.deal==s.sale?.deal,
                  a.run.job?.hammer?.lot.age==s.job?.hammer?.lot.age else {block(g,"changed snapshot "+mark);return}
            g.restore(a)
            records.append(mark);onEvent?("\(frames)   read back "+mark)
        } catch {block(g,"\(mark)   \(error)")}
    }
    private func walk(_ g:Game,_ p:V2,_ tol:Float=0.235)->Control {
        let delta=p-g.state.pos,d=length(delta)
        if age>16 || g.state.motoring {block(g,"walking to \(p)");return Control()}
        if d<tol {next();return Control()}
        return Control(run:d>1.36,movement:unit(delta)*min(1,d*2.12))
    }
    private func ride(_ g:Game,_ journey:LotWay.Course,_ dt:Float)->Control {
        if driver==nil {driver=LotPilot(g,journey)}
        guard var path=driver,g.state.driving,let b=g.state.sale else {block(g,"no path or driver");return Control()}
        if b.stage == .count && b.age>1.27 && !sawSpeaker {
            sawSpeaker=true
            save(g,"count");tap(g)
        }
        if b.stage == .van && b.journey>25 {save(g,"A39")}
        let extra=b.chase.actors.map{LotPilot.Hazard.vehicle($0.p,$0.yaw,.van,$0.speed)}
        let u=path.control(g,dt,obstacles:extra)
        driver=path
        if age>6 && frames%300==0 && abs(g.state.speed)<0.36 {onEvent?("\(frames)   wait • "+path.diagnostic(g))}
        if let note=path.issue {block(g,note)}
        if path.done {
            next("parked at \(g.state.pos), yaw \(g.state.yaw), \(g.state.contacts) contacts")
            driver=nil
            return Control(brake:true)
        }
        return u
    }
    func tick(_ g:Game,_ dt:Float=1/60)->Control {
        if finished || issue != nil || !script.indices.contains(cursor) {return Control()}
        frames+=1;age+=dt
        let s=g.state
        peak=max(peak,s.law.level);contacts=max(contacts,s.contacts)
        if let b=s.sale,visited.insert(b.stage).inserted {onEvent?("\(frames)   \(b.stage) • \(s.pos)")}
        if case .failed(let message)=g.mode {
            if version == .wrong && s.sale?.invalid=="treve" && !failedHammer {
                failedHammer=true;retries+=1;tap(g)
                if g.state.sale?.dial.number != 46 {block(g,"wrong retry")}
                return Control()
            }
            block(g,message);return Control()
        }
        if g.mode == .busted || g.mode == .wrecked {block(g,"lost the load");return Control()}
        if age>275 || frames>70000 {block(g,"timeout");return Control()}
        switch script[cursor] {
        case .wait(let n):if age>=n {next()}
        case .save(let mark):save(g,mark);next()
        case .walk(let p):return walk(g,p)
        case .press(let hint):
            tap(g)
            if hint=="offer" && g.mode != .brief(SaleRoom.job) {block(g,"no job offer");break}
            if hint=="accept" && g.state.sale?.stage != .phone {block(g,"no sale");break}
            if hint=="envelope" && g.state.sale?.stage != .yard {block(g,"empty envelope");break}
            if hint=="bung" && g.state.sale?.bung != true {block(g,"bung stayed in");break}
            next()
        case .hold:
            if let hold=s.sale?.ling {
                let cue=hold.cue
                if hold.time>7.55 {save(g,"the ling")}
                if let side=cue.side,cue.phase == .leap || (cue.phase == .warning && cue.urgency>0.46) {
                    return Control(steer:-side.sign*0.97)
                }
                return Control(steer:clamp(-0.79*cue.load-0.84*cue.balance-0.57*cue.velocity,-1,1))
            }
            if s.sale?.stage != .admitted {block(g,"lost fish")} else {next()}
        case .bid:
            guard let b=s.sale else {block(g,"missing auction");break}
            let d=b.dial
            if b.stage == .locate {
                cost=b.sold
                guard b.sold>0 && b.sold<=version.price else {block(g,"bad price");break}
                next("bought at £\(cost), incidentals £\(b.spent)")
            } else if b.stage != .bidding {block(g,"no button")}
            else if d.number==45 && version == .wrong && d.canBuy && d.quote<=177 && !bought {bought=true;tap(g)}
            else if d.number==47 && d.canBuy && (d.quote<=version.price || d.stage == .reaching) && (version != .wrong || failedHammer) {
                tap(g);save(g,"thumb press")
            }
        case .carry:
            guard let b=s.sale else {block(g,"missing tubs");break}
            if b.stage == .strapping {next("delivered \(b.fork.correct+1)");break}
            guard b.stage == .lift && b.rang else {block(g,"forklift or ringtone");break}
            if wheel==nil {wheel=GentlyPilot(target:b.fork.correct,from:b.fork)}
            let u=wheel!.control(b.fork,dt)
            if b.fork.carried==b.fork.correct && b.fork.lift>0.37 {save(g,"loaded forks")}
            if let issue=wheel?.issue {block(g,"Gently "+issue)}
            return Control(gas:u.throttle,steer:u.steering,brake:u.brake,run:u.push != 0,forks:u.lift)
        case .board:
            tap(g,"f")
            if !g.state.driving || g.state.car?.id != SaleRoom.vanID {block(g,"boarding Parcel")}
            else {next("boarded")}
        case .drive(let which):return ride(g,which,dt)
        case .leave:
            tap(g,"f")
            if g.state.driving {block(g,"leaving Parcel")} else {next()}
        case .stage(let phase):
            if s.sale?.stage==phase {next()}
            if age>190 {block(g,"did not reach \(phase)")}
        case .stop:
            if let b=s.sale {
                if b.stage == .count && !sawSpeaker {sawSpeaker=true;save(g,"count");tap(g)}
                else if b.stage == .stop {
                    if !LotWay.rearClear(g) {block(g,"no room for rack");break}
                    tap(g,"f")
                    if g.state.sale?.stage != .open {block(g,"cargo stop");break}
                    next("doors")
                }
            }
            return Control(brake:true)
        case .around(let mark):
            guard let car=s.parcel else {block(g,"no parked van");break}
            return walk(g,car.p+dir(car.yaw)*mark.y+right(dir(car.yaw))*mark.x)
        case .assist:
            guard let b=s.sale,let van=s.parcel,b.stage == .quiet else {block(g,"missed quiet scene");break}
            if b.age>1 {save(g,"quiet")}
            if b.fish==3 {next("all three back");break}
            let i=b.fish
            let p=b.carrying==nil ? LotRun.spill(i,van):b.tailPoint(van)
            let q=p-s.pos
            if length(q)<0.38 {tap(g);return Control()}
            return Control(movement:unit(q)*min(1,length(q)*2))
        case .choose:
            guard let b=s.sale,let van=s.parcel else {block(g,"no choice");break}
            if b.deal==version.outcome {next("passenger • \(version.outcome)");break}
            let at=version.outcome.at(van),rel=at-s.pos
            if length(rel)<0.75 {
                if b.focus==version.outcome && g.saleClear && b.talk.isEmpty {tap(g)}
                return Control()
            }
            // Walk around the door leaf and along the passenger side.
            let local=van.box.local(s.pos)
            let dest=version.outcome == .clock && local.x > -1.41 && local.y < -2.72 ?
                van.p-dir(van.yaw)*4.06-right(dir(van.yaw))*1.95:at
            return Control(movement:unit(dest-s.pos))
        case .final:
            guard let b=s.sale else {block(g,"boat missing");break}
            if b.stage == .name {next();break}
            if b.dial.card && b.dial.canBuy && version == .early && b.dial.quote<=64 {tap(g)}
            if b.dial.pounds {save(g,"pound a share")}
        case .listen:
            if g.saleClear && s.sale?.talk.isEmpty==true {next()}
        case .declare:
            if g.saleClear && s.sale?.talk.isEmpty==true {tap(g);next()}
        case .receipt:
            if let b=s.sale,b.deal == .away && b.ready && !b.turned && version == .twice {tap(g)}
            if case .summary(let id,let pay)=g.mode {
                guard id==SaleRoom.job,let book=s.lotBook,book.valid,book.deal==version.outcome,
                      book.passed==3,book.bung==version.bung,pay==book.cash,
                      book.twice==(version == .twice),book.early==(version == .early ? 64:0),
                      s.done.contains(id),s.saleValid else {block(g,"receipt mismatch");break}
                finished=true;next("£\(pay) • \(records.count) reloads • \(frames) frames • \(contacts) impacts")
            }
        }
        return Control()
    }
}
