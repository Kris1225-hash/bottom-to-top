import Foundation
import simd

// Payroll and passengers are derived from the route and the serviced
// stops. Loading in the middle of a door cycle cannot charge fares twice.
struct BusShift:Codable,Equatable {
    static let job=SteelValley.job,start=SteelValley.start,bus=SteelValley.bus
    static let seats=[6,9,7,8,4,5,2,3,0,1]
    static let coats=[13,0,10,15,2,7,8,19,11,1]
    static let boardPitch:Float=0.94
    static let leavePitch:Float=1.05
    static let unlock:Float=0.49
    static let close:Float=0.64
    var east:Bool
    var index=0
    var dwell:Float?
    var walk:Float?
    // The temporary insert clock also belongs to the save. The detent
    // and the first bell are separate actions, even across a reload.
    static let detent:Float=0.67,handOff:Float=1.13
    var insert:Float?
    var firstTap:Float?
    var bell=false
    var beats=0
    var code:String {east ? "24A":"24"}
    var via:String {east ? "Wicker":"West Street"}
    var route:[Int] {SteelValley.order(east)}
    var validIndex:Bool {route.indices.contains(index)}
    var stop:Int {route[clamp(index,0,route.count-1)]}
    var final:Bool {stop==7}
    var counts:[Int] {east ? [3,2,2,2,1,0]:[3,2,2,1,0]}
    var total:Int {east ? 10:8}
    var aboard:Int {counts.prefix(clamp(index,0,counts.count)).reduce(0,+)}
    var waiting:Int {counts[clamp(index,0,counts.count-1)]}
    var passengers:Range<Int> {aboard..<(aboard+waiting)}
    var locked:Bool {dwell != nil}
    var label:String {code+"  STEEL END"}
    var prompt:String {final ? "Rail connection":"Board "+String(waiting)}
    var stopID:String {SteelValley.stand(stop)}
    var finished:Bool {walk != nil}
    var riders:Int {
        if finished {return 0}
        guard let t=dwell else {return aboard}
        if final {return (0..<total).filter{t<exitTime($0)}.count}
        return aboard+passengers.filter{t>=scanTime($0)}.count
    }
    var changeable:Bool {index<2 && dwell==nil}
    func scanTime(_ i:Int)->Float {1.72+Float(i-aboard)*Self.boardPitch}
    // The front seats alight first. Delay the first step to the doors
    // when there is no passenger in the front row.
    func exitTime(_ i:Int)->Float {(east ? 2.73:3.11)+Float(total-1-i)*Self.leavePitch}
    func aisleTime(_ i:Int)->Float {
        let z=WrenCab.passengers[Self.seats[i]].z
        return 1.16+(2.02-z)/2.09
    }
    func settled(_ i:Int)->Float {scanTime(i)+aisleTime(i)}
    var closing:Float {
        if final {return exitTime(0)+0.56}
        return (passengers.map{settled($0)}.max() ?? 0)+0.18
    }
    var duration:Float {closing+Self.close}
    var opening:Float {
        guard let t=dwell else {return 0}
        return min(ease(0,Self.unlock,t),1-ease(closing,duration,t))
    }
    var railReady:Bool {(walk ?? 0)>=lastBoard}
    var canSignal:Bool {insert==nil && railReady}
    var lastBoard:Float {(0..<total).map{trainTime($0)}.max() ?? 0}
    func trainDoor(_ i:Int)->Float {
        let n=min(3,((total-1-i)*4)/total)
        return SteelEnd.entries[3-n]
    }
    // A sequence of measured walking distances from the terminal gate,
    // in game seconds. The first people out use the far end of the train.
    func trainTime(_ i:Int)->Float {
        exitTime(i)+10.39+(4780.6-trainDoor(i))/2.22
    }
    func instruction(_ stage:Int)->String {
        if stage==0 {return "Take the Wren from the depot"}
        if stage==1 {
            if locked {return final ? "Wait for everyone to get off":"Keep the bus still while people board"}
            return final ? "Pull in at Steel End for the train":"Serve the next left-hand stop"}
        if stage==2 {return "Walk the brass staff to the platform box"}
        if insert != nil {return "Fitting the brass staff"}
        if !railReady {return "Wait for the last passenger to board"}
        if firstTap != nil {return "Ring the second bell"}
        return "Give the guard two bells to leave"
    }
}

struct KerbFit {
    let gap,along,angleError,speed:Float
    let wrongSide:Bool
    init(_ stand:BusStand,_ r:Run) {
        let f=r.direction,front=WrenCab.threshold
        let entry=r.pos+right(f)*front.x+f*front.z
        let at=stand.local(entry)
        gap=at.x;along=at.y-front.z;angleError=angle(r.yaw-stand.yaw);speed=abs(r.speed)
        wrongSide=stand.local(r.pos).x>stand.edge
    }
    var inRange:Bool {abs(along)<16 && abs(gap)<9}
    var aligned:Bool {!wrongSide && abs(angleError)<0.256 && abs(along)<1.95 && gap > -0.108 && gap<1.46}
    var ready:Bool {aligned && speed<0.105}
    var neat:Bool {abs(along)<0.77 && abs(gap-0.426)<0.44 && abs(angleError)<0.119}
    var tip:String {
        if abs(angleError)>1.08 || wrongSide {return "Approach with the stop on your left"}
        if along <= -1.95 {return along < -12 ? "Pull into the yellow bay":"Ease forward"}
        if along>=1.95 {return "Past the flag • reverse a little"}
        if gap>=1.46 {return "Closer to the kerb"}
        if gap <= -0.108 {return "Move off the pavement"}
        if abs(angleError)>=0.256 {return "Straighten alongside the kerb"}
        return ready ? "Open passenger doors":"Come to a stop"
    }
}

extension Run {
    var shift:BusShift? {job?.shift}
    var busLocked:Bool {shift?.locked==true}
    var validShift:Bool {
        guard let j=job,j.id==BusShift.job else {return job?.shift==nil}
        guard let run=j.shift,run.validIndex,(0...3).contains(j.stage),j.carID>=0,
              j.time>0,j.time<=contracts[BusShift.job].seconds,
              (0...100).contains(j.quality),j.bonus==0,j.bits==0,
              (0...(run.index+(run.locked || run.finished ? 1:0))).contains(run.beats),
              !aboard,!cycling,trial==nil,!projecting,!atOche,!atDeck,railAge==nil else {return false}
        let matches=parked.filter{$0.id==j.carID}
        if let car {
            guard car.id==j.carID,car.model == .wren,matches.isEmpty,j.stage==1 || j.stage==2 else {return false}
        } else if matches.count != 1 || matches.first?.model != .wren || j.stage==1 {return false}
        if let t=run.dwell, j.stage != 1 || t<0 || t>run.duration || abs(speed)>0.001 || !run.bell {return false}
        if j.stage==0 && (run.index != 0 || driving || run.bell) {return false}
        if j.stage>=2 {
            guard run.final,let t=run.walk,t>=run.duration,t<1000 else {return false}
        } else if run.walk != nil {return false}
        if let t=run.insert {
            guard j.stage==3,(0..<BusShift.handOff).contains(t),lift==0,velocity == .zero,
                  SteelEnd.canReachBox(pos),run.firstTap==nil else {return false}
        }
        if let t=run.firstTap, j.stage != 3 || !run.canSignal || t<0 || t>1.91 {return false}
        return j.stage != 3 || !driving
    }
}

extension SteelEnd {
    static func canReachBox(_ pos:V2)->Bool {
        pos.x>staffBox.x+0.1 && distance_squared(pos,release)<sq(1.84)
    }
}

extension SteelValley {
    func atClock(_ p:V2)->Bool {
        let q=depot.local(p)
        return abs(q.y+4.68)<1.47 && q.x > -7.61 && q.x < -5.256
    }
}
extension Game {
    var onDuty:Bool {state.shift != nil}
    var nextStand:BusStand? {
        guard let trip=state.shift else {return nil}
        return catalog.steel.stops[trip.stop]
    }
    var fit:KerbFit? {
        guard state.job?.stage==1,let stop=nextStand else {return nil}
        return KerbFit(stop,state)
    }
    var atRelease:Bool {
        !state.motoring && SteelEnd.canReachBox(state.pos)
    }
    func beginDuty(_ c:Contract) {
        let line=catalog.steel
        guard !state.motoring,state.law.level==0,line.atClock(state.pos),
              var bus=catalog.vehicles.first(where:{$0.model == .wren}) else {
            checkpoint=nil;mode = .street;say("Sign on at the depot clock on foot");return
        }
        let id=bus.id
        if let saved=state.parked.first(where:{$0.id==id}) {bus.color=saved.color}
        let blocked=state.parked.contains{$0.id != id && distance_squared($0.p,bus.p)<100 && $0.box.penetration(bus.box) > -0.45}
        guard !blocked,(state.plover.box?.penetration(bus.box) ?? -100)<(-0.27),bus.box.distanceTo(state.pos)>0.46 else {
            checkpoint=nil;mode = .street;say("Clear the bus bay and stand on the clock mat");return
        }
        state.parked.removeAll{$0.id==id}
        state.parked.append(bus)
        state.job=ActiveJob(id:c.id,time:c.seconds,shift:BusShift(east:viaWicker),carID:id)
        // Clocking in advances to that evening's late shift. The pre-duty
        // checkpoint is retained, including time of day and vehicle damage.
        state.hours=overrideHour ?? 18.94
        state.railAge=nil;state.railViaWicker=nil
        state.goal=nil;jobChoice=0;mode = .street;showIntro=0;nav=NavPath()
        say("Staff collected  /  Take the Wren beside the clock",3.8)
        startScene(c.id)
        emit("clocked in • "+(viaWicker ? "24A":"24")+" • Wren "+String(id))
        sound?(.accept)
        refresh();store(true)
    }
    func chooseService() {
        guard mode == .brief(BusShift.job) else {return}
        viaWicker.toggle();sound?(.beep)
    }
    func changeDuty() {
        guard var j=state.job,var trip=j.shift else {return}
        guard trip.changeable else {say(trip.locked ? "Door cycle active":"Past Picture Palace • service fixed");return}
        trip.east.toggle();viaWicker=trip.east
        j.shift=trip;state.job=j
        nav=NavPath();jobChoice=0;refresh()
        say(trip.code+"  /  via "+trip.via+"  /  "+String(trip.total)+" passengers")
        sound?(.beep)
    }
    func dutyAction() {
        guard var j=state.job,var trip=j.shift else {return}
        switch j.stage {
        case 0:say("Take the Wren beside the clock");return
        case 1:
            if trip.locked {return}
            guard let stop=nextStand,let pose=fit else {return}
            guard pose.inRange && pose.ready else {
                say(pose.inRange ? pose.tip:"Next stop  /  "+stop.title,1.62);return
            }
            // A bad angle or an obstruction at the opening must not
            // let a queue walk through a parked car, pole or cyclist.
            let p=state.pos+state.direction*WrenCab.threshold.z-right(state.direction)*1.48
            guard catalog.clearForFoot(p,0.32),
                  !state.parked.contains(where:{abs($0.p.y-p.y)<5 && $0.box.distanceTo(p)<0.47}),
                  (state.cycleObstacle(p)?.distanceTo(p) ?? 5)>0.5 else {
                say("Door blocked • pull forward a little");return
            }
            if pose.neat {trip.beats+=1}
            trip.dwell=0;trip.bell=true;j.shift=trip;state.job=j
            state.speed=0;state.slide=0;state.velocity = .zero
            brakeLights=true;noticeClock=0
            sound?(.airDoor);emit("doors released • "+stop.title+(pose.neat ? " • clean stop":""))
        case 2:
            guard !state.driving else {say("Park up and take the staff to the platform");return}
            guard atRelease else {say("Take the ramp to the staff box");return}
            guard state.lift==0 else {say("Stand on the platform first");return}
            state.velocity = .zero;state.yaw=yawOf(SteelEnd.staffBox-state.pos)
            trip.insert=0;j.stage=3;j.shift=trip;state.job=j;noticeClock=0
        case 3:
            guard trip.insert==nil else {return}
            guard atRelease else {say("Stand beside the platform bell");return}
            guard trip.railReady else {say("Wait for the green lamp");return}
            if let t=trip.firstTap {
                guard t>0.135 else {return}
                j.bonus=(trip.east ? 470:0)+trip.beats*40+Int(round(j.quality*2.4))
                emit("guard cleared • "+String(trip.total)+" aboard • "+String(trip.beats)+" clean stops")
                state.railAge=0;state.railViaWicker=trip.east;complete(j);sound?(.guardBell)
            } else {
                trip.firstTap=0;j.shift=trip;state.job=j
                sound?(.guardBell);noticeClock=0;emit("first bell")
            }
        default:return
        }
    }
    func updateDuty(_ dt:Float) {
        guard var j=state.job,var trip=j.shift else {return}
        j.time-=dt
        if j.time<=0 {fail("The last train has gone");return}
        if j.quality<=0 || state.integrity<48 {fail("Sal pulled the bus out of service");return}
        if state.law.level>0 {fail("Control heard the sirens");return}
        if j.stage==1 {
            guard state.car?.id==j.carID else {fail("The shift lost its bus");return}
            if let age=trip.dwell {
                let next=age+dt
                if !trip.final {
                    for k in trip.passengers {
                        let stamp=trip.scanTime(k)
                        if age<stamp && next>=stamp {sound?(.fare);emit("validated ticket "+String(k+1))}
                    }
                }
                if age<trip.closing && next>=trip.closing {sound?(.airDoor)}
                if next>=trip.duration {
                    trip.dwell=nil;trip.bell=false
                    if trip.final {
                        j.stage=2;trip.walk=next
                        say("Everyone off  /  Take the staff to the guard",3.6)
                    } else {
                        trip.index+=1
                        let stop=catalog.steel.stops[trip.stop]
                        say(trip.code+"  /  "+String(trip.aboard)+" aboard  /  "+stop.title+" next",2.45)
                    }
                    nav=NavPath();jobChoice=0
                    j.shift=trip;state.job=j
                    emit("doors secured • "+String(trip.riders)+" aboard")
                    refresh();store(true);return
                }
                trip.dwell=next
            } else if let stop=nextStand {
                let d=distance(stop.dock,state.pos)
                if !trip.bell && d<76 {
                    trip.bell=true;sound?(.guardBell)
                    say("Stop requested  /  "+stop.title,1.93)
                }
            }
        }
        if var t=trip.walk {
            let last=trip.lastBoard
            let was=t<last
            t+=dt
            trip.walk=t
            if was && t>=last {
                sound?(.fare)
                if trip.insert==nil {say(j.stage==3 ? "Green lamp • ring twice":"Everyone aboard • give the guard the staff",2)}
                emit("rail passengers aboard • "+String(trip.total))
            }
        }
        if let t=trip.insert {
            let next=t+dt
            if t<BusShift.detent && next>=BusShift.detent {
                sound?(.latch);emit("staff locked into the box")
            }
            if next>=BusShift.handOff {
                trip.insert=nil
                say(trip.railReady ? "Line clear • give the guard two bells":"Staff in  /  Wait for the green lamp",2.5)
            } else {trip.insert=next}
        }
        if let t=trip.firstTap {
            if t+dt>1.9 {
                trip.firstTap=nil;sound?(.wrong);say("Too far apart • ring twice together")
            } else {trip.firstTap=t+dt}
        }
        j.shift=trip;state.job=j
    }
    func dutyRide(_ dt:Float,_ sideways:Float,_ brake:Float,_ dirt:Bool) {
        guard var j=state.job,let trip=j.shift,trip.aboard>0 else {return}
        let corner=max(0,abs(sideways)-10)
        let braking=max(0,-brake-12)*ease(5,11,abs(state.speed))
        let shoulder=dirt ? ease(5,12,abs(state.speed))*1.6:0
        let cost=dt*(corner*0.66+braking*0.57+shoulder)
        if cost>0 {j.quality=max(0,j.quality-cost);state.job=j}
    }
}

extension Game {
    func guidePlatform() {
        let stand=catalog.steel.terminal,p=state.pos
        let local=stand.local(p)
        nav.points=[p]
        if p.x>SteelEnd.entrance.x && local.y<5.05 {
            if local.y<3.7 {nav.points.append(stand.point(-1.57,2.66))}
            nav.points.append(stand.point(-1.57,5.73))
        }
        if p.x>SteelEnd.landing {nav.points.append(SteelEnd.entrance)}
        if p.x>SteelEnd.east {nav.points.append(V2(4780.55,13958.36))}
        if p.x>4779.96 || p.y<13959.81 {nav.points.append(V2(4779.77,13960.78))}
        nav.points.append(SteelEnd.release)
        nav.distance=zip(nav.points,nav.points.dropFirst()).reduce(0){$0+distance($1.0,$1.1)}
        nav.next=nav.distance;nav.turn=0;nav.choice=SteelEnd.dispatchID
        nav.code="STEEL END";nav.tip=atRelease ? "Staff box":"Platform ramp";nav.target=SteelEnd.release
    }
}
