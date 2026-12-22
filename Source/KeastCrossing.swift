import simd

// The ending and its road reservation use the same surveyed gate and verge.
// Local X crosses the road; local Z follows it. Both refuge poses are clear
// of the reserved footprint before anyone signals traffic or enters a lane.
struct KeastCrossing {
    static let holdAt:Float=3.05
    static let giveUpAfter:Float=18
    static let winVerge=V2(-4.841,0.453)
    static let winGate=V2(6.44,0.453)
    static let keastVerge=V2(4.55,-0.40)
    static let keastRoad=V2(2.09,-0.60)
    static let keastGate=V2(6.91,-0.43)

    struct Actor {
        var p:V2
        var yaw:Float
        var speed:Float=0
        var glance:Float=0
        var signal:Float=0
    }
    struct Pose {
        var keast:Actor
        var win:Actor?
        var greeting:Bool
    }

    let lane:KeastLane
    let protected:Bool
    var sweep:OBB {lane.frame.box(V2(-0.205,-0.075),V2(8.49,3.45))}
    static func clearAt(_ money:Bool)->Float {money ? 7.7:16.8}
    static func finishAt(_ money:Bool)->Float {money ? 9.4:19.4}

    func pose(_ clock:Float,_ waiting:Float,_ money:Bool)->Pose {
        // Use the derivative of eased travel for the gait. A held clock
        // only animates Keast's signal, never either actor's feet.
        func move(_ a:V2,_ b:V2,_ from:Float,_ to:Float)->(V2,Float) {
            let u=sat((clock-from)/(to-from))
            return (lerp(a,b,u*u*(3-2*u)),length(b-a)*6*u*(1-u)/(to-from))
        }
        let fromGate=move(KeastLane.hostLocal,Self.keastVerge,0.48,Self.holdAt)
        let across=move(Self.keastVerge,Self.keastRoad,Self.holdAt,4.98)
        let moneyBack=move(Self.keastVerge,Self.keastGate,4.55,7.65)
        let winBack=move(Self.keastRoad,Self.keastGate,11.72,16.75)
        let local:(V2,Float)
        if clock<=Self.holdAt {local=fromGate}
        else if money {local=moneyBack}
        else if clock<4.98 {local=across}
        else {local=winBack}
        let turnBack=ease(money ? 4.15:11.24,money ? 4.8:12.08,clock)
        let greeting=clock>=Self.clearAt(money)
        let waving=ease(2.30,Self.holdAt,clock)*(1-ease(money ? 4.25:10.65,money ? 4.75:11.75,clock))
        let eyes=sin((clock+waiting)*2.8)*0.62*waving
        let startYaw=lane.houseYaw
        var keast=Actor(p:lane.frame.point(local.0),yaw:angle(startYaw+pi*turnBack),speed:local.1,glance:eyes,signal:waving)
        if greeting {
            let target=lane.frame.point(money ? KeastLane.footGateLocal:Self.winGate)
            keast.yaw=yawOf(target-keast.p)
        }
        let walking=move(Self.winVerge,Self.winGate,6.2,15.13)
        let winP=lane.frame.point(walking.0)
        let face=ease(15.13,16.6,clock)
        let walkYaw=angle(startYaw+pi)
        let winYaw=angle(walkYaw+angle(yawOf(keast.p-winP)-walkYaw)*face)
        let win=money ? nil:Actor(p:winP,yaw:winYaw,speed:walking.1)
        return Pose(keast:keast,win:win,greeting:greeting)
    }

    func parkedBlocks(_ box:OBB,_ money:Bool)->Bool {
        guard distance_squared(box.p,sweep.p)<sq(14) else {return false}
        func pathBlocked(_ localA:V2,_ localB:V2)->Bool {
            let a=lane.frame.point(localA),b=lane.frame.point(localB)
            // Signed distance to the rectangle is convex along a straight
            // segment. Find the closest point, including either endpoint.
            let clearance=PavementContact.walkerRadius+0.004
            if min(box.distanceTo(a),box.distanceTo(b))<clearance {return true}
            var low:Float=0,high:Float=1
            for _ in 0..<24 {
                let left=mix(low,high,1/3),right=mix(low,high,2/3)
                if box.distanceTo(lerp(a,b,left))<box.distanceTo(lerp(a,b,right)) {high=right}
                else {low=left}
            }
            return box.distanceTo(lerp(a,b,(low+high)*0.5))<clearance
        }
        if pathBlocked(KeastLane.hostLocal,Self.keastVerge) {return true}
        if money {return pathBlocked(Self.keastVerge,Self.keastGate)}
        return pathBlocked(Self.keastVerge,Self.keastRoad) || pathBlocked(Self.keastRoad,Self.keastGate)
            || pathBlocked(Self.winVerge,Self.winGate)
    }

    // Exact entry distance for an oriented car translated along its nose.
    // All four separating axes matter, especially for turning patrols.
    func entry(_ body:OBB,_ heading:V2)->Float? {
        let zone=sweep
        guard distance_squared(zone.p,body.p)<sq(75) else {return nil}
        var enter:Float=0,leave:Float=75
        for axis in [zone.r,right(zone.r),body.r,right(body.r)] {
            let extent=abs(dot(axis,zone.r))*zone.half.x+abs(dot(axis,right(zone.r)))*zone.half.y
                      + abs(dot(axis,body.r))*body.half.x+abs(dot(axis,right(body.r)))*body.half.y
            let d=dot(body.p-zone.p,axis),v=dot(heading,axis)
            if abs(v)<0.00001 {
                if abs(d)>=extent {return nil}
                continue
            }
            let a=(-extent-d)/v,b=(extent-d)/v
            enter=max(enter,min(a,b));leave=min(leave,max(a,b))
            if enter>=leave {return nil}
        }
        return enter
    }

    func yieldLimit(_ body:OBB,_ heading:V2,_ speed:Float)->Float? {
        guard let gap=entry(body,heading),gap>0.015 else {return nil}
        // Traffic inside the sweep or too late to stop is allowed to
        // leave before commitment. The host waits at the verge.
        if !protected && sq(speed)>21*max(0,gap-0.38) {return nil}
        let room=max(0,gap-2.15)
        return min(sqrt(20*room),room*1.85)
    }

    func unsettled(_ body:OBB,_ heading:V2,_ speed:Float)->Bool {
        guard distance_squared(body.p,sweep.p)<sq(75) else {return false}
        if body.penetration(sweep) > -0.14 {return true}
        return speed>0.30 && entry(body,heading).map{$0<sq(speed)/21+0.55}==true
    }

    func stop(_ path:PavementContact.Motion)->Float? {
        guard protected,distance_squared(path.from,sweep.p)<sq(18+path.travel) else {return nil}
        let zone=sweep
        // A body already in the sweep is handled by the verge wait.
        // Permit outward recovery if loading an old mid-ending save.
        return PavementContact.stop(path.travel) {-path.box($0).penetration(zone)}
    }
}

extension Game {
    func keastReservation()->KeastCrossing? {
        guard let b=state.penny,let lane=catalog.keastLane,let money=b.money else {return nil}
        if b.stage == .ending && b.curtain<KeastCrossing.clearAt(money) {
            return KeastCrossing(lane:lane,protected:b.curtain>KeastCrossing.holdAt)
        }
        if b.stage == .delivery && !state.motoring && distance_squared(state.pos,lane.bay)<sq(12) {
            let q=lane.frame.local(v3(state.pos))
            if q.x >= -8.5 && q.x < KeastCrossing.keastVerge.x && abs(q.z)<2.75 {
                return KeastCrossing(lane:lane,protected:false)
            }
        }
        return nil
    }

    func keastSweepClear(_ crossing:KeastCrossing,money:Bool)->Bool {
        if traffic.contains(where:{crossing.unsettled($0.box,dir($0.yaw),$0.speed)}) {return false}
        if state.law.cops.contains(where:{crossing.unsettled($0.hull,dir($0.yaw),$0.speed)}) {return false}
        return !state.parked.contains{crossing.parkedBlocks($0.box,money)}
    }

    var keastParkingHint:String {"Pull farther in or straighten up • keep the crossing clear"}

    func keastWouldBlock(_ lane:KeastLane,_ money:Bool)->Bool {
        guard let car=state.car else {return false}
        let box=OBB(state.pos,V2(car.model.width,car.model.length),state.yaw)
        return KeastCrossing(lane:lane,protected:false).parkedBlocks(box,money)
    }

    func advanceKeastEnding(_ b:ChangeRun,_ dt:Float)->Bool {
        guard let lane=catalog.keastLane,let money=b.money else {return false}
        let hold=KeastCrossing.holdAt
        let crossing=KeastCrossing(lane:lane,protected:false)
        if b.curtain<=hold && b.curtain+dt>=hold && !keastSweepClear(crossing,money:money) {
            let waiting=(b.crossingWait ?? 0)+dt
            state.job?.change?.curtain=hold
            state.job?.change?.crossingWait=waiting
            if waiting>=KeastCrossing.giveUpAfter {
                // Give control back at the gate if a stalled vehicle cannot
                // leave. Retrying the gate keeps the mission and the visit.
                bankStage(.delivery)
                state.job?.change?.curtain=0
                state.job?.change?.crossingWait=nil
                say("Open the gate when the crossing clears")
            }
            return false
        }
        let clock=b.curtain+dt
        state.job?.change?.curtain=clock
        return clock>=KeastCrossing.finishAt(money) &&
            (state.story?.queue.isEmpty != false || clock>42)
    }

    func keastEndingPose(_ b:ChangeRun?)->KeastCrossing.Pose? {
        guard let lane=catalog.keastLane else {return nil}
        let ending=b?.stage == .ending
        let money=b?.money ?? true
        return KeastCrossing(lane:lane,protected:false).pose(ending ? b?.curtain ?? 0:0,
            b?.crossingWait ?? 0,money)
    }
}
