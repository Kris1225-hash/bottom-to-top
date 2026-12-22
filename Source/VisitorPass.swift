import Foundation
import simd

/// Mechanisms deployed for Demonstrator. Narrative owns the token and
/// activates the exit relay; the machine owns clearance and timing.
struct VisitorPass: Codable, Equatable {
    enum Reach: String {case window,stepOut,tooFar}
    enum Chair: String,Codable {case absent,strapped,flying,resting,byBooth}
    enum Arm: String,Codable,CaseIterable {case exit,entry}

    struct Gate: Codable,Equatable {
        var lift:Float=0
        var hold:Float=0
        var breakAge:Float?
        var broken:Bool {breakAge != nil}
        var angle:Float {lift*VisitorPass.raisedAngle}
        var valid:Bool {
            (0...1).contains(lift) && (0...24).contains(hold) &&
                (breakAge.map{(0...VisitorPass.brokenEnd).contains($0)} ?? true)
        }

        mutating func run(_ dt:Float,occupied:Bool) {
            if let age=breakAge {breakAge=min(VisitorPass.brokenEnd,age+dt);return}
            hold=max(0,hold-dt)
            if hold>0 {lift=min(1,lift+dt*0.98)}
            else if !occupied {lift=max(0,lift-dt*0.69)}
        }
    }

    struct ChairFall:Codable,Equatable {
        let portal:MultiStorey.Portal
        let from:V3
        let yaw:Float
        var time:Float=0
        var target:V3 {VisitorPass.dropSpot(portal)}
        var valid:Bool {
            (0...VisitorPass.chairFlightTime).contains(time) && yaw.isFinite &&
                [from.x,from.y,from.z].allSatisfy(\.isFinite) &&
                distance(xz(from),MultiStorey.opening(portal))<5.1 &&
                abs(from.y-MultiStorey.datum-VisitorPass.chairBase)<0.40
        }
    }

    var exit=Gate()
    var entry=Gate()
    var chair:Chair = .absent
    var fall:ChairFall?
    var chairWait:Float=0
    var chairKnocked:Bool {chair == .flying || chair == .resting || chair == .byBooth}
    var valid:Bool {
        exit.valid && entry.valid && (0...24).contains(chairWait) &&
            (fall?.valid ?? true) && ((chair == .flying || chair == .resting) == (fall != nil))
    }

    mutating func openExit(_ seconds:Float=8) {
        if !exit.broken && seconds.isFinite {exit.hold=max(exit.hold,clamp(seconds,2,24))}
    }

    static let ticket=ComfortZone.ticket
    static let idealStop=MultiStorey.at(-2.49,37.35)
    static let dismount=MultiStorey.at(-3.73,36.06)
    static let chairByBooth=MultiStorey.at(9.05,30.15)
    static let loanID=ComfortZone.chairCar
    static let chairSize=V3(0.902,1.085,0.89)
    static let chairBase:Float=1.655
    static let chairOffset:Float = -0.30
    static let chairFlightTime:Float=1.53
    static let brokenEnd:Float=1.07
    static let raisedAngle:Float=1.48
    static let armLength:Float=4.05
    static let armThickness:Float=0.12
    static let spindle:Float=0.91
    static let smash:Float=5.7

    struct Station {
        let hinge:V2
        let direction:Float
        var ground:Float {VisitorPass.ground(hinge)}
        var foundation:OBB {OBB(hinge,V2(0.42,0.69))}
        var clearance:OBB {OBB(hinge+V2(direction*1.95,0),V2(4.66,1.32))}
    }
    static let outbound=Station(hinge:MultiStorey.at(-4.178,40.13),direction:1)
    static let inbound=Station(hinge:MultiStorey.at(4.178,40.72),direction:-1)
    static let terminal=OBB(ticket-V2(0.252,0),V2(0.504,0.53))
    static let centreIsland=OBB(MultiStorey.at(0,40.42),V2(0.27,2.46))
    static let bases=[outbound.foundation,inbound.foundation,terminal,centreIsland]
    static let heightBars=MultiStorey.solids.filter{$0.kind == .limitBar}

    static func station(_ arm:Arm)->Station {arm == .exit ? outbound:inbound}
    func gate(_ arm:Arm)->Gate {arm == .exit ? exit:entry}

    @inline(__always) static func nearby(_ p:V2,_ padding:Float=0)->Bool {
        abs(p.x-MultiStorey.centre.x)<6+padding && abs(p.y-MultiStorey.centre.y-40)<11+padding
    }
    static func ground(_ p:V2)->Float {
        if let near=MultiStorey.approach(p),let h=MultiStorey.height(at:.init(p:p,support:near)) {return h}
        return MultiStorey.datum
    }
    static func slot(_ p:V2,yaw:Float,width:Float)->V2 {
        p-right(dir(yaw))*(width*0.50)+dir(yaw)*(-0.23)
    }
    static func reach(p:V2,yaw:Float,model:Vehicle,speed:Float,slide:Float,support:MultiStorey.Support?)->Reach? {
        guard nearby(p),support == .apron(.north),abs(speed)<0.44,abs(slide)<0.28,cos(yaw)>0.78,
              p.x<=MultiStorey.centre.x+0.26,abs(p.y-ticket.y)<4.15 else {return nil}
        let metres=distance(slot(p,yaw:yaw,width:model.width),ticket)
        if metres<0.80 {return .window}
        return metres<=3 ? .stepOut:.tooFar
    }

    /// Use only the portion of the tilted arm below the roof. The rest is
    /// safely above the car and should not act like an invisible gate.
    static func horizontal(_ arm:Arm,_ angle:Float,top:Float)->OBB? {
        let station=station(arm)
        let low=station.ground+spindle-armThickness*0.5
        guard low<top-0.012 else {return nil}
        let rise=sin(angle)
        let visible=rise>0.001 ? min(armLength,(top-low)/rise):armLength
        let width=cos(angle)*visible
        guard width>0.015 else {return nil}
        return OBB(station.hinge+V2(station.direction*width*0.5,0),V2(width,armThickness+0.016))
    }

    func stop(_ arm:Arm,hull:OBB,top:Float)->Bool {
        let gate=gate(arm)
        return !gate.broken && (Self.horizontal(arm,gate.angle,top:top)?.penetration(hull) ?? 0)>0.005
    }

    mutating func breakArm(_ arm:Arm) {
        if arm == .exit {exit.breakAge=0;exit.hold=0}
        else {entry.breakAge=0;entry.hold=0}
    }

    mutating func updateGates(_ dt:Float,at p:V2,heading:V2,car:OBB?,foot:Bool) {
        let entryStation=Self.station(.entry)
        if let car,car.p.x>MultiStorey.centre.x+0.60,heading.y < -0.35,
           (entryStation.hinge.y-0.2...entryStation.hinge.y+12.4).contains(p.y),!entry.broken {
            entry.hold=max(entry.hold,3.0)
        }
        func occupied(_ arm:Arm)->Bool {
            let clearance=Self.station(arm).clearance
            return (car.map{clearance.penetration($0)>0.001} ?? false) || (foot && clearance.distanceTo(p)<0.48)
        }
        exit.run(dt,occupied:occupied(.exit))
        entry.run(dt,occupied:occupied(.entry))
    }

    static func dropSpot(_ portal:MultiStorey.Portal)->V3 {
        let p=portal == .north ? chairByBooth:MultiStorey.at(29.62,6.67)
        return v3(p,MultiStorey.datum+0.015)
    }

    mutating func knockChair(from p:V2,to q:V2,oldYaw:Float,yaw:Float,base:Float)->MultiStorey.Portal? {
        guard chair == .strapped,MultiStorey.near(q,3),length_squared(q-p)>0.000002 else {return nil}
        let start=p+dir(oldYaw)*Self.chairOffset,end=q+dir(yaw)*Self.chairOffset
        let samples=max(1,Int(ceil(distance(start,end)/0.16)))
        for sample in 1...samples {
            let weight=Float(sample)/Float(samples)
            let at=lerp(start,end,weight),heading=oldYaw+angle(yaw-oldYaw)*weight
            let hull=OBB(at,V2(Self.chairSize.x,Self.chairSize.z),heading)
            guard let bar=Self.heightBars.first(where:{base+Self.chairBase+Self.chairSize.y>$0.base &&
                  $0.shape.penetration(hull)>0.006}) else {continue}
            let portal:MultiStorey.Portal=bar.shape.half.x>bar.shape.half.y ? .north:.east
            // A trap on the way in; reversing or leaving with the rack
            // still intact clips it too when the strap meets the beam.
            fall=ChairFall(portal:portal,from:v3(at,base+Self.chairBase),yaw:heading)
            chair = .flying
            chairWait=0
            return portal
        }
        return nil
    }

    mutating func advanceChair(_ dt:Float,observer:V2) {
        if chair == .flying,var current=fall {
            current.time=min(Self.chairFlightTime,current.time+dt)
            fall=current
            if current.time>=Self.chairFlightTime {
                if current.portal == .north {chair = .byBooth;fall=nil}
                else {chair = .resting}
            }
        } else if chair == .resting,let fall {
            // Reg clears the V8 spill when neither spot is in view.
            chairWait=min(24,chairWait+dt)
            if chairWait>8 && distance_squared(observer,xz(fall.target))>sq(38) &&
                distance_squared(observer,Self.chairByBooth)>sq(38) {
                chair = .byBooth;self.fall=nil
            }
        }
    }

    var settledChair:OBB? {
        switch chair {
        case .byBooth:return OBB(Self.chairByBooth,V2(Self.chairSize.x,Self.chairSize.z),-0.63)
        case .resting:
            return fall.map{OBB(xz($0.target),V2(Self.chairSize.x,Self.chairSize.z),0.52)}
        default:return nil
        }
    }

    func shown(from before:VisitorPass?,_ t:Float)->VisitorPass {
        guard let before else {return self}
        var frame=self
        frame.exit.lift=mix(before.exit.lift,exit.lift,t)
        frame.entry.lift=mix(before.entry.lift,entry.lift,t)
        if var falling=fall,let old=before.fall,falling.portal==old.portal {
            falling.time=mix(old.time,falling.time,t)
            frame.fall=falling
        }
        return frame
    }
}
