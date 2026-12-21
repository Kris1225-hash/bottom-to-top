import Foundation
import simd

// The road book remembers things Jo has actually heard. The receiver, the
// envelope of a transmission and unconfirmed sightings are local to a scene.
struct BandBook:Codable {
    var heard=Set<String>()
    var chase=[String]()
    var past=[String]()
    var ticket=0
    var afterShift=false
    static let exchanges=WeedEvent.allCases.flatMap{WeedBank.versions(of:$0)}
    static let allowed=Set(exchanges.map(\.id))
    static let singles=Set(exchanges.filter(\.once).map(\.id))
    var valid:Bool {
        guard (0...1_000_000_000).contains(ticket),chase.count<=64,past.count<=256,
              heard.isSubset(of:Self.singles),chase.allSatisfy(Self.allowed.contains),
              past.allSatisfy(Self.allowed.contains) else {return false}
        let order=["saga/1","saga/2","saga/3","saga/4","saga/5","saga/pips"]
        if heard.contains("saga/ferry") && !heard.contains("saga/4") {return false}
        return !zip(order,order.dropFirst()).contains{!heard.contains($0) && heard.contains($1)}
    }
    mutating func begin() {
        past=Array((past+chase).suffix(256))
        chase=[]
        afterShift=false
    }
    mutating func note(_ cut:WeedExchange) {
        if cut.once {heard.insert(cut.id)}
        chase.append(cut.id)
        if chase.count>64 {chase.removeFirst()}
        ticket=ticket==1_000_000_000 ? 1:ticket+1
    }
}

private extension PatrolSubject {
    var onAir:WeedSituation.Subject {
        switch self {
        case let .driver(_,car):return .car(car.name)
        case .pedestrian:return .foot
        case .cyclist:return .bicycle
        }
    }
}

extension WeedExchange {
    func sound(_ unit:WeedUnit)->Int {
        switch unit {
        case .nettle:return 0
        case .burdock:return 1
        case .dandelion:return 2
        case .thistle:return id=="saga/3" ? 5:(id=="saga/5" ? 6:3)
        case .kite:return 4
        }
    }
    var captions:[AirLine] {lines.map{AirLine($0.unit.rawValue,$0.text,unit:sound($0.unit))}}
}

// The car and weather in a call come from the last witness. Never use Jo's
// real position to name the road when the crew lose sight of a suspect.
extension Game {
    func deskReport(_ law:Law,_ facts:Set<WeedSituation.Fact>=[])->WeedSituation {
        let s=state,record=s.policeLog
        var r=WeedSituation()
        r.level=law.level;r.elapsed=law.elapsed;r.hours=s.hours;r.rain=s.rain
        r.job=s.job==nil ? .freeRoam:(s.job?.id==Vane.job ? .vane:.other)
        r.escapes=s.escapes;r.arrests=s.busts;r.facts=facts
        r.heard=(s.story?.heard ?? []).union(record?.heard ?? [])
        r.past=record?.past ?? [];r.chase=record?.chase ?? []
        let alert=law.report ?? law.path.last
        let here=alert?.p ?? s.pos
        let road=world.nearest(here)
        let code=road.id>=0 ? world.roads[road.id].code:""
        let reported=law.getaway?.reported ?? law.descriptionAtReport ?? PatrolSubject(s)
        r.jo=PatrolSubject(s).onAir
        r.reported=reported.onAir
        r.earlier=law.getaway?.earlierReports.map(\.onAir) ?? []
        let v=abs(law.reportedSpeed ?? s.speed)
        if case .pedestrian=reported {
            let speed=law.seen ? length(s.velocity):0
            r.pace=speed<0.7 ? .still:(speed<4.3 ? .steady:.fast)
        } else {r.pace=v<0.7 ? .still:(v<20 ? .steady:.fast)}
        let block=law.getaway?.roadblock
        if law.cops.filter({$0.p != block}).count>1 {r.out.insert(.dandelion)}
        if let block {
            r.out.insert(.thistle)
            let hit=world.nearest(block)
            if hit.id>=0 {r.road=world.roads[hit.id].code}
        }
        if law.getaway?.kite != nil {r.out.insert(.kite)}
        if s.done.contains(1) {r.facts.insert(.borrowedTime)}
        if let b=s.blackbird,let order=b.order,case let .driver(number,_)=reported,order.vehicle==number {
            r.facts.insert(.blackbird)
            if b.delivered>0 {r.facts.insert(.laterOrder)}
        }
        if (s.tow?.misses ?? 0)>0 {r.facts.insert(.winchSlipped)}
        if r.chase.contains("call/recovered") {r.facts.insert(.twoOfThem)}
        if s.reached {r.facts.insert(.signed)}
        if let rides=s.lifts?.home,!rides.isEmpty {
            r.facts.insert(.liftHome)
            if rides.contains(4) {r.facts.insert(.jossHome)}
        }
        if let island=world.district(here) {
            r.places.insert(.overWater)
            switch island.id {
            case "antrim":
                r.places.insert(.northernIreland)
                if code=="A2" && world.roads[road.id].style == .primary {r.places.insert(.antrimCoast)}
            case "orkney":
                if code=="A961" {
                    let piece=world.roads[road.id]
                    if piece.a.contains("barrier") || piece.b.contains("barrier") {r.places.insert(.barriers)}
                }
            case "scilly":
                r.places.insert(.scilly)
                if let p=world.nodes["scilly/telegraph"],distance_squared(here,p)<sq(145) {r.places.insert(.telegraph)}
            default:break
            }
            return r
        }
        let z=here.y
        let north=cos(alert?.yaw ?? s.yaw)>0
        if z<945 {r.places.insert(.lizard)}
        if z>=1550 && z<=1830 && north && code=="A30" {r.places.insert(.a30)}
        if (5000...5800).contains(here.x) && (7900...9240).contains(z) {
            r.places.insert(.grid)
            if code=="V5" && distance_squared(catalog.site("cows").p,here)<sq(140) {r.places.insert(.concreteHerd)}
        }
        if code=="RIVER ST" {r.places.insert(.riverStreet)}
        if (12800...14000).contains(z) && !(13330...13700).contains(z) {r.places.insert(.sheffieldHill)}
        if z>24000 {r.places.insert(.highlands)}
        if (26470...28560).contains(z) && north && code=="A9" {r.places.insert(.a9)}
        if herds.contains(where:{distance_squared(here,$0.origin)<sq(130)}) {r.places.insert(.deer)}
        if z<20900 && road.id>=0 && [.lane,.primary,.trail].contains(world.roads[road.id].style) {r.places.insert(.hedges)}
        if z>=1980 && z<=11500 {r.places.insert(.nearWales)}
        if z>36000 {r.places.insert(.dunnet)}
        return r
    }
    var listeningIn:Bool {
        state.station==PoliceBand.dial && state.story?.muted != true && showBand
    }
    var receiverOpen:Bool {
        listeningIn && mode == .street && !state.projecting && !state.atDeck && !state.atScope &&
        !state.atOche && !flightView && lens==nil && littleLight==nil && state.story?.nextLine==nil
    }
    var dispatchLine:AirLine? {receiverOpen ? band.line:nil}
    func logTransmission(_ cut:WeedExchange,_ event:WeedEvent) {
        if state.policeLog==nil {state.policeLog=BandBook()}
        state.policeLog?.note(cut)
        if event == .afterHours {state.policeLog?.afterShift=false}
        if let title=cut.title {
            if state.story==nil {state.story=AirStory()}
            state.story?.log("Control   /   "+title,cut.captions,playFrom:cut.lines.count,interrupt:false)
        }
        emit("Control • "+cut.id)
    }
}

final class PoliceBand {
    static let dial=8
    private(set) var event:WeedEvent?
    private(set) var exchange:WeedExchange?
    private(set) var index=0
    private(set) var serial=0
    private(set) var remaining:Float=0
    private var quiet:Float=3.6
    private var breathing:Float=0
    private var pendingCall=false,waitingKite=false
    private var reason:WeedSituation.Reason?
    private var lost:Float=0
    private var saw=false,checked=false
    private var delay:Float=4
    private var wasInRange=false,wasEmpty=false,stayed=false
    private var lastTouch=false,illuminated=false
    private var lastSpeed:Float=0
    private var reportAtExit:Int?
    private var fast:Float=0
    private var shift=false
    private var callAge:Float=0,kiteAge:Float=0
    private(set) var arrest:[AirLine]=[]
    var line:AirLine? {
        guard let x=exchange,x.lines.indices.contains(index) else {return nil}
        let voice=x.lines[index]
        return AirLine(voice.unit.rawValue,voice.text,unit:x.sound(voice.unit))
    }
    var caller:Int {
        guard let x=exchange,x.lines.indices.contains(index) else {return 0}
        return x.sound(x.lines[index].unit)
    }
    func left(_ car:Int,_ on:Bool) {
        reportAtExit=on ? car:nil
    }
    private func stop() {
        event=nil;exchange=nil;index=0;remaining=0
    }
    private func beginLine(_ game:Game) {
        guard let cut=exchange,let event,let line else {stop();return}
        serial=serial==Int.max ? 1:serial+1
        remaining=line.seconds
        if index+1==cut.lines.count {game.logTransmission(cut,event)}
    }
    // New chatter never interrupts a line of dialogue. Roadblocks, a crew
    // making a match and an imminent arrest may cut through other chatter.
    @discardableResult func send(_ which:WeedEvent,_ g:Game,_ law:Law,
                                _ facts:Set<WeedSituation.Fact>=[])->Bool {
        guard g.receiverOpen else {return false}
        let ending=which == .gone || which == .arrest
        let answer=which == .pips && (event == .quiet || event==nil)
        if !ending && !answer {
            if let event {
                guard which.cutIn>event.cutIn else {return false}
            } else if which.cutIn==0 && breathing>0 {return false}
        }
        var now=g.deskReport(law,facts)
        if which == .call {now.reason=reason}
        let seed=UInt64(max(0,g.state.policeLog?.ticket ?? 0)) &* 47 &+ 193
        guard let cut=WeedBank.pick(which,in:now,seed:seed) else {return false}
        if which == .arrest {
            stop()
            arrest=cut.captions
            g.logTransmission(cut,which)
        } else {
            exchange=cut;event=which;index=0
            beginLine(g)
        }
        return true
    }
    func start(_ g:Game,_ why:String) {
        stop()
        shift=true;saw=false;lost=0;checked=false;breathing=0
        callAge=0;pendingCall=g.listeningIn;waitingKite=false
        reason=WeedSituation.Reason(rawValue:why)
        quiet=45;fast=0;reportAtExit=nil
        delay=4;wasInRange=false;wasEmpty=false;stayed=false;lastTouch=false;illuminated=false
        lastSpeed=abs(g.state.speed)
        if g.state.policeLog != nil {g.state.policeLog?.begin()}
    }
    func finish(_ g:Game,_ law:Law,_ caught:Bool) {
        stop()
        shift=false;pendingCall=false;waitingKite=false;delay=4;quiet=49
        if !caught && g.listeningIn && g.state.job==nil {
            if g.state.policeLog==nil {g.state.policeLog=BandBook()}
            g.state.policeLog?.afterShift=true
        }
        _=send(caught ? .arrest:.gone,g,law)
    }
    func tune(_ g:Game) {
        stop()
        breathing=0;quiet=3.6;delay=4
        pendingCall=false;waitingKite=false;shift=g.state.law.level>0;illuminated=false
        saw=false;lost=0;checked=false
        if !g.listeningIn {reportAtExit=nil}
    }
    func advance(_ dt:Float,_ g:Game) {
        guard g.receiverOpen else {
            if exchange != nil {stop();breathing=0.46}
            if !g.listeningIn {pendingCall=false;waitingKite=false;reportAtExit=nil}
            return
        }
        if pendingCall {callAge+=dt;if callAge>20 {pendingCall=false}}
        if waitingKite {kiteAge+=dt;if kiteAge>20 {waitingKite=false}}
        if exchange != nil {
            remaining-=dt
            if remaining<=0,let cut=exchange {
                if index+1<cut.lines.count {index+=1;beginLine(g)}
                else {
                    let signedOff=event == .gone
                    stop()
                    breathing=signedOff ? 0.8:1.25
                    if signedOff {delay=4}
                }
            }
            return
        }
        breathing=max(0,breathing-dt)
        if g.state.law.level>0 {
            if !shift {shift=true;quiet=45}
            if !pendingCall {callAge+=dt}
            if breathing<=0 {
                if pendingCall {
                    pendingCall=false
                    if send(.call,g,g.state.law) {return}
                }
                if waitingKite {
                    waitingKite=false
                    if g.state.law.getaway?.kite != nil {send(.kiteJoins,g,g.state.law)}
                }
            }
        } else if g.state.job==nil && g.state.ride==nil && !g.state.aboard {
            if shift {shift=false;pendingCall=false;waitingKite=false}
            if g.state.policeLog?.afterShift==true {
                delay-=dt
                if delay<=0 && breathing<=0 && !send(.afterHours,g,g.state.law) {
                    g.state.policeLog?.afterShift=false
                }
            } else {
                quiet-=dt
                if quiet<=0 {
                    quiet=61+Float((g.state.policeLog?.ticket ?? 0)%5)*7
                    send(.quiet,g,g.state.law)
                }
            }
        }
    }
}

extension PoliceBand {
    // Observe the two consecutive states before Law is replaced. The radio
    // cannot change a pursuit, and consumes none of the world's random stream.
    func observe(_ g:Game,_ law:Law,_ dt:Float) {
        guard g.listeningIn else {return}
        let was=g.state.law
        let old=was.getaway,new=law.getaway
        let block=new?.roadblock
        let occupied=law.cops.filter{$0.p != block}
        let sighted=law.seen && !occupied.isEmpty
        let distanceLost=lost
        let speed=abs(g.state.speed)
        fast=speed-lastSpeed>dt*4 ? 0.85:max(0,fast-dt);lastSpeed=speed
        if new?.kite != nil && old?.kite==nil {waitingKite=true;kiteAge=0}
        if block != nil && old?.roadblock==nil {send(.roadblock,g,law)}
        // Don't announce a sighting until a crew really has one. A report
        // created by a witness at spawn also sets Law.seen for one tick.
        if sighted {lost=0}
        else if saw {lost+=dt}
        if law.arrest>=0.6 && was.arrest<0.6 {_=send(.near,g,law)}
        if let old,let new {
            if old.reported != new.reported {
                let known=old.earlierReports.contains(new.reported)
                let kind:WeedEvent=old.contact == .checking && !known ? .recognised:.update
                var facts:Set<WeedSituation.Fact>=known ? [.known]:(was.seen ? [.watched]:[])
                if kind == .recognised && fast>0 {facts.insert(.spedUp)}
                send(kind,g,law,facts)
            } else if old.contact != .checking && new.contact == .checking {
                checked=send(.checking,g,law)
            } else if old.contact == .checking && new.contact == .unmatched && checked {
                send(.dismissed,g,law)
                checked=false
            }
        }
        if new?.kite?.onBeam==true && old?.kite?.onBeam != true {send(.kiteHolds,g,law)}
        // onBeam measures time charged against the search. Jo can remain
        // illuminated after all three seconds have run out.
        if new?.kite?.onBeam==true {illuminated=true}
        if illuminated,let kite=new?.kite,!sighted,let car=g.state.car,new?.reported==PatrolSubject(g.state) {
            let p=g.state.pos
            let roof=v3(p,g.catalog.contactY(p)+min(1.48,car.model.height*0.78))
            if !kite.sees(g.catalog,roof) {illuminated=false;send(.kiteLoses,g,law)}
        } else {illuminated=false}
        if (sighted && !saw || distanceLost>0.68 && sighted) && !pendingCall {
            if send(saw ? .again:.seen,g,law) {saw=true}
        }
        if sighted && callAge>12 {saw=true}
        if lost>=0.7 && distanceLost<0.7 {
            let n=g.state.policeLog?.chase.filter{$0.hasPrefix("search/") || $0.hasPrefix("lost/")}.count ?? 0
            send(n%2==0 ? .lost:.search,g,law)
        }
        let previous=was.cops.count-(old?.roadblock==nil ? 0:1)
        if occupied.count==2 && previous<2 {
            let ahead=dot(occupied[1].p-g.state.pos,g.state.direction)>0
            send(.second,g,law,ahead ? [.ahead]:[])
        }
        if block==nil && occupied.count==3 && previous<3 {send(.three,g,law)}
        let near=g.state.driving && sighted && occupied.contains{distance_squared($0.p,g.state.pos)<sq(10)}
        if near && !wasInRange {send(.earshot,g,law)}
        wasInRange=near
        if let new,case let .driver(number,model)=new.reported,
           g.state.car?.id != number,!sighted,let car=g.state.parked.first(where:{$0.id==number}) {
            let checking=occupied.contains{distance_squared($0.p,car.p)<sq(8) && g.catalog.clear($0.p,car.p)}
            if checking && !wasEmpty {send(.emptyCar,g,law,reportAtExit==number ? [.radioOn]:[])}
            wasEmpty=checking
            if let kite=new.kite {
                let lit=kite.sees(g.catalog,v3(car.p,g.catalog.contactY(car.p)+min(1.48,model.height*0.78)))
                if lit && !stayed {send(.kiteWrongCar,g,law)}
                stayed=lit
            }
        } else {
            wasEmpty=false;stayed=false
            if g.state.car?.id==reportAtExit {reportAtExit=nil}
        }
        if let block,let unit=law.cops.first(where:{$0.p==block}) {
            let clipped=occupied.firstIndex(where:{unit.hull.penetration($0.hull) > -0.022})
            if let clipped,!lastTouch {send(.crewHitsBlock,g,law,clipped==1 ? [.dandelionHitIt]:[])}
            lastTouch=clipped != nil
        }
    }
}
