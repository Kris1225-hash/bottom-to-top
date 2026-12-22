import Foundation
import simd

// A two-axis bridge with a free-hanging head. The line lags a change of
// trolley velocity, then swings back to vertical. Contact and the floor
// reticle both use the suspended head, never the position of the trolley.
struct YardCrane {
    enum Phase {case travel,down,up,landed}
    enum Target:Int {case chest,wide,slot}
    enum Signal {case none,grip,empty,miss,release,done}
    static let pick=V2(-5.8,8.15),wide=V2(-5.35,1.18),slot=V2(5.70,1.72)
    static let standard:Float=1.57,accurate:Float=0.80,pickRange:Float=1.04
    static let lift:Float=2.95,deck:Float=0.075
    static let extra=425
    static func position(_ mark:Target)->V2 {
        switch mark {case .chest:return pick;case .wide:return wide;case .slot:return slot}
    }
    static func tolerance(_ mark:Target)->Float {
        switch mark {case .chest:return pickRange;case .wide:return standard;case .slot:return accurate}
    }
    var trolley=V2(0,3.8)
    var velocity=V2.zero
    var sway=V2.zero
    var swinging=V2.zero
    var phase=Phase.travel
    var carried=false
    var magnet:Float=lift
    var dropped:Target?
    var faultTime:Float=0
    var misses=0
    var age:Float=0
    var cycle:Float=0
    var engagement:Target?
    var failedDrop=false
    var head:V2 {trolley+sway}
    var chest:V3 {
        if let dropped {return v3(Self.position(dropped),Self.deck)}
        if carried {return v3(head,magnet-0.8)}
        return v3(Self.pick,Self.deck)
    }
    var candidates:[Target] {carried ? [.wide,.slot]:[.chest]}
    var nearest:Target {
        guard carried else {return .chest}
        return distance_squared(head,Self.wide)<distance_squared(head,Self.slot) ? .wide:.slot
    }
    var gap:Float {distance(head,Self.position(nearest))}
    var settled:Bool {length(velocity)<1.25 && length(swinging)<1.24}
    var aligned:Bool {gap<=Self.tolerance(nearest)}
    var ready:Bool {phase == .travel && aligned && settled && faultTime<0.5}
    var operating:Bool {phase == .down || phase == .up}
    mutating func trigger() {
        guard phase == .travel,faultTime<0.5,misses<3 else {return}
        engagement=ready ? nearest:nil
        phase = .down;cycle=0
        failedDrop=carried && engagement==nil
    }
    mutating func advance(_ d:Float,_ axis:V2)->Signal {
        let dt=clamp(d,0.001,1/30)
        faultTime=max(0,faultTime-dt);age+=dt
        switch phase {
        case .travel:
            let vmax:Float=carried ? 4.1:5.42
            let target=unit(axis)*(min(1,length(axis))*vmax)
            let change=target-velocity
            let impulse=unit(change)*min((carried ? 15:21)*dt,length(change))
            let before=trolley
            let driven=velocity+impulse
            trolley=simd_clamp(trolley+driven*dt,V2(-7.85,-0.20),V2(7.85,10.32))
            let current=(trolley-before)/dt
            swinging-=0.53*(current-velocity)
            velocity=current
            // Damped small-angle pendulum with extra friction in the fairlead.
            swinging-=(sway*9.2+swinging*(carried ? 3.7:4.6))*dt
            sway+=swinging*dt
        case .down:
            cycle=min(1,cycle+dt/0.85)
            let bottom=Self.deck+0.8
            magnet=mix(Self.lift,bottom,ease(0,1,cycle))
            // The guide field pulls the last few centimetres into register.
            // A miss retracts at the actual position of the head.
            velocity = .zero;swinging = .zero
            if let engagement {
                let p=Self.position(engagement)
                trolley=lerp(trolley,p,min(1,dt*8))
            }
            sway*=exp(-8*dt)
            if cycle>=1 {
                phase = .up;cycle=0
                if let engagement {
                    trolley=Self.position(engagement);sway = .zero;faultTime=0
                    if engagement == .chest {carried=true;return .grip}
                    dropped=engagement;carried=false;return .release
                }
                misses+=1;faultTime=2.25
                return carried ? .miss:.empty
            }
        case .up:
            cycle=min(1,cycle+dt/0.78)
            magnet=mix(Self.deck+0.8,Self.lift,ease(0,1,cycle))
            if cycle>=1 {
                phase=dropped==nil ? .travel:.landed
                cycle=0;engagement=nil
            }
        case .landed:
            cycle+=dt
            if cycle>0.53 {return .done}
        }
        return .none
    }
}
extension Game {
    func openCrane() {
        guard mode == .street,let j=state.job,j.id==4,j.stage==0,!state.driving,MeltShop.atPanel(state.pos) else {return}
        guard state.law.level==0 else {say("Lose your tail before using the crane");return}
        var machine=YardCrane()
        machine.misses=j.spoiled ?? 0
        crane=machine
        mode = .crane;noticeClock=0;state.velocity = .zero;state.yaw=0
        sound?(.beep);emit("Kelham Works • controls engaged")
    }
    func craneInput(_ key:String) {
        guard mode == .crane,var machine=crane else {return}
        if key=="escape" {
            guard machine.dropped==nil else {return}
            crane=nil;mode = .street;noticeClock=0
            say("Hoist parked • keys still in the red chest")
            sound?(.blip);return
        }
        if key=="e" || key=="return" || key=="space" {
            let moving=machine.operating
            machine.trigger()
            if machine.operating && !moving {sound?(.shift)}
            crane=machine
        }
    }
    func tickCrane(_ d:Float,_ axis:V2) {
        guard var j=state.job,j.id==4,var machine=crane else {crane=nil;mode = .street;return}
        var remaining=clamp(d,0.001,0.1)
        var signal=YardCrane.Signal.none
        repeat {
            let dt=min(remaining,1/60)
            j.time-=dt;state.clock+=dt
            let note=machine.advance(dt,axis)
            if note != .none {signal=note}
            remaining-=dt
        } while remaining>0.00001
        j.spoiled=machine.misses;state.job=j
        if j.time<=0 || machine.misses>=3 {
            crane=nil;mode = .street;fail(j.time<=0 ? "Shift ended at the crane":"Three missed lifts • hoist locked out")
            return
        }
        switch signal {
        case .grip:sound?(.couple);emit("Red key chest lifted")
        case .miss,.empty:sound?(.wrong);emit("Missed lift \(machine.misses)")
        case .release:sound?(.uncouple)
        case .done:
            let precise=machine.dropped == .slot
            j.stage=1
            if precise {j.bonus+=YardCrane.extra}
            state.job=j;mode = .street;crane=nil
            say(precise ? "Precise drop  +£425  •  Take the Kestrel":"Keys recovered • take the Kestrel")
            sound?(.success);emit(precise ? "Keys recovered at dispatch":"Keys recovered at receiving")
            jobChoice=0;nav.choice="";refresh();store(true)
            return
        default:break
        }
        crane=machine
    }
}

extension Game {
    // Replay calls the same car back from Leeds. Reuse its identity and
    // respray. The checkpoint keeps its old location if the player cancels.
    func placeKestrel()->Bool {
        guard !state.driving,let index=state.parked.firstIndex(where:{$0.id==catalog.theftID}) else {return false}
        let bay=catalog.vehicles[catalog.theftID]
        var car=state.parked[index]
        car.hp=100;car.wear=nil;car.yaw=bay.yaw
        for dz:Float in [0,3.8,7.6,11.4,15.2] {
            for dx:Float in [0,-6.35,6.35,-12.7,12.7,-19.05] {
                car.p=bay.p+V2(dx,dz)
                let space=OBB(car.p,V2(2.7,5.55),car.yaw)
                if state.parked.contains(where:{$0.id != car.id && abs($0.p.y-car.p.y)<8 && space.penetration($0.box)>0}) {continue}
                if traffic.contains(where:{space.penetration($0.box)>0}) {continue}
                if [-1.55,0,1.55].contains(where:{ length_squared(catalog.obstruction(car.p+V2($0,0),1.36))>0 }) {continue}
                state.parked[index]=car
                return true
            }
        }
        return false
    }
    func objective(_ key:String)->Site {
        if state.tow != nil,let moving=tailTarget(key) {return moving}
        if let marine=marineSite(key) {return marine}
        let site=catalog.site(key)
        if site.story==ComfortZone.job {return demoTarget(site)}
        if key==Platers.seat {return boxTarget(site)}
        if key==PennyBank.first || key==PennyBank.second {
            let id = key==PennyBank.first ? PennyBank.van:PennyBank.car
            if let car=state.parked.first(where:{$0.id==id}) {
                return Site(id:key,type:site.type,title:site.title,p:car.p,yaw:car.yaw,story:site.story)
            }
        }
        guard key=="getaway",let car=state.parked.first(where:{$0.id==catalog.theftID}) else {return site}
        return Site(id:key,type:site.type,title:"Kestrel ’71",p:car.p,yaw:car.yaw,story:site.story)
    }
}
