import Foundation
import simd

// The sleeve gives you three starts on three different cuts. Time is in
// turns of a 33 1/3 rpm record, never tied to a display's refresh rate.
struct Pressing:Codable,Equatable {
    static let contract=1
    static let extra=950
    static let duration:Float=185
    static let rpm:Float=100/3
    static let voss="marketClock",flip="flipSide"
    static let orders=[[0,2,1],[1,0,2],[2,1,0],[1,2,0],[2,0,1],[0,1,2]]
    static let groove:[Float]=[0.183,0.147,0.111]
    static let names=["OUTER","MIDDLE","INNER"]
    static let centre:[Float]=[0.24,0.72,0.47]
    let sleeve:Int
    var onDeck=false
    var phase:Float=0
    var selection=1
    var hits=0
    var scratches=0
    var cooldown:Float=0
    var strike=false
    var arm=PickupArm.rest
    var hold:Float=0
    init(_ seed:Int) {sleeve=abs(seed%6)}
    var order:[Int] {Self.orders[sleeve]}
    var target:Int {order[min(2,hits)]}
    var resolved:Bool {hits==3 || scratches==3}
    var targetArm:Float {PickupArm.angle(Self.groove[selection])}
    var armSet:Bool {abs(arm-targetArm)<0.013}
    var aligned:Bool {selection==target && armSet}
    var halfWidth:Float {[0.137,0.124,0.11][min(hits,2)]}
    // The pressing has three painted regions on its rotating surface.
    // Each is offset by its own needle incidence angle on the fixed arm.
    static func mark(_ band:Int)->Float {
        let contact=PickupArm.contact(PickupArm.angle(groove[band]))
        return yawOf(contact)-tau*centre[band]
    }
    var separation:Float {
        let stylus=PickupArm.contact(arm)
        return angle(yawOf(stylus)-Self.mark(target)-tau*phase)/tau
    }
    var ready:Bool {onDeck && !resolved && cooldown<=0 && hold<=0 && armSet}
    var caught:Bool {ready && aligned && abs(separation)<=halfWidth}
    var drop:Float {
        let down:Float=strike ? 0.80:0.64
        return ease(0,0.15,cooldown)*(1-ease(down-0.087,down,cooldown))
    }
    var valid:Bool {
        (0..<6).contains(sleeve) && (0...2).contains(selection) && (0...3).contains(hits) &&
        (0...3).contains(scratches) && !(hits==3 && scratches==3) &&
        phase>=0 && phase<1 && (0...0.81).contains(cooldown) && (-1.55...0).contains(arm) &&
        (0...0.61).contains(hold)
    }
    mutating func start() {onDeck=true;hold=0.25}
    mutating func move(_ step:Int) {
        guard onDeck && !resolved && cooldown<=0 else {return}
        selection=(selection+step+3)%3
    }
    mutating func advance(_ dt:Float) {
        guard onDeck else {return}
        phase=(phase+dt*(Self.rpm/60)).truncatingRemainder(dividingBy:1)
        cooldown=max(0,cooldown-dt)
        hold=max(0,hold-dt)
        let to=targetArm
        arm+=clamp(to-arm,-dt*4.6,dt*4.6)
    }
    // A press while lifting is harmless. A bad drop consumes one of
    // three chances. The platter keeps turning under the stylus.
    mutating func cue()->Bool? {
        guard ready else {return nil}
        strike=caught
        if strike {hits+=1;cooldown=0.80} else {scratches+=1;cooldown=0.64}
        return strike
    }
}

enum SlipwayRadio {
    static let dial=9
    static let label="Slipway 98.5"
    static let tuneNotice=label+"  /  Senga Quinn and the Aye Rights  •  Just the Wan"
}

extension Run {
    var pressing:Pressing? {job?.pressing ?? practice}
    var atDeck:Bool {pressing?.onDeck==true}
    var hasBreakers:Bool {done.contains(Vane.job) || (blackbird?.delivered ?? 0)>0}
    var availableStations:[Int] {
        var ids=[0,1,2,3]
        if cut != nil {ids.append(4)}
        if flipUnlocked==true {ids.append(5)}
        if story?.ending != nil {ids.append(6)}
        if hasBreakers {ids.append(7)}
        ids.append(PoliceBand.dial)
        if canTuneSlipway {ids.append(SlipwayRadio.dial)}
        if demo != nil || done.contains(ComfortZone.job) {ids.append(ComfortZone.dial)}
        return ids
    }
    mutating func cycleRadioStation() {
        let previous=station
        station=availableStations.first{ $0>previous } ?? 0
    }
    var validPressing:Bool {
        if let practice {
            guard job==nil,practice.valid,practice.onDeck else {return false}
        }
        if let j=job,let disc=j.pressing {
            guard j.id==Pressing.contract,disc.valid,(0...2).contains(j.stage),
                  j.stage != 0 || (disc.hits==0 && disc.scratches==0),
                  j.stage != 2 || (disc.hits==3 && disc.scratches<3 && j.bonus==Pressing.extra),
                  j.stage==1 || !disc.onDeck else {return false}
        }
        return !atDeck || (!motoring && Trader.recordfair.atCounter(pos))
    }
}

extension Game {
    private func updateDisc(_ disc:Pressing) {
        if state.job?.pressing != nil {state.job?.pressing=disc}
        else {state.practice=disc}
    }
    func useDeck(){
        guard mode == .street,!state.motoring,Trader.recordfair.atCounter(state.pos),
              state.job==nil || (state.job?.id==Pressing.contract && state.job?.stage==1 && state.job?.pressing != nil) else {return}
        if state.law.level>0 {say("Lose your tail before using the deck");return}
        var disc=state.pressing ?? Pressing(Int(state.clock.truncatingRemainder(dividingBy:100)*3))
        guard !disc.resolved else {return}
        disc.start()
        updateDisc(disc);state.velocity = .zero;state.yaw=pi
        state.airborne=0;state.lift=0;noticeClock=0;transfer=nil
        emit(state.job==nil ? "practising at Flip Side":"cueing the acetate")
        sound?(.accept)
        store(true)
    }
    func leaveDeck() {
        guard var disc=state.pressing,disc.onDeck,!disc.resolved else {return}
        disc.onDeck=false
        if state.practice != nil {state.practice=nil}
        else {state.job?.pressing=disc}
        sound?(.blip);refresh();store(true)
    }
    func selectGroove(_ step:Int) {
        guard var disc=state.pressing,disc.onDeck,!disc.resolved,disc.cooldown<=0 else {return}
        disc.move(step)
        updateDisc(disc);sound?(.blip)
    }
    func dropNeedle() {
        guard var disc=state.pressing,let note=disc.cue() else {return}
        updateDisc(disc)
        emit("cue \(disc.selection+1) • \(disc.hits)/3 • \(disc.scratches) scratches")
        sound?(note ? .scan:.wrong)
        if !disc.resolved && state.job != nil {store(true)}
    }
    func advanceDeck(_ dt:Float) {
        guard mode == .street,var disc=state.pressing,disc.onDeck else {return}
        disc.advance(dt)
        updateDisc(disc)
        guard disc.resolved && disc.cooldown<=0 else {return}
        if state.practice != nil {
            state.practice=nil
            if disc.hits==3 {
                say("Clean take   /   Ask Finn outside about the original",5);sound?(.success)
            } else {say("Three scratches   /   Try another practice record",4)}
            refresh();store(true);return
        }
        if disc.scratches>=3 {
            fail("Three scratches. The only copy of the meeting is ruined.")
            return
        }
        disc.onDeck=false
        state.job?.pressing=disc;state.job?.bonus=Pressing.extra;state.job?.stage=2
        jobChoice=0
        emit("all three cuts secured • market bonus £\(Pressing.extra)")
        wanted(2,"Stolen acetate")
        say("The meeting is on tape   /   Lose both patrols",4.7)
        refresh();store(true)
    }
}

extension Catalog {
    // A pre-market road book can have a parked or occupied car in the
    // old vacant lot. Move only vehicles touched by the new fixtures.
    func restoreHighStreet(_ r:inout Run) {
        let beds=planters.values.flatMap{$0}
        func blocked(_ car:Parked)->Bool {
            if abs(car.p.y-Coinage.centre.y)<16 && car.box.penetration(Coinage.floor) > -0.33 {return true}
            return beds.contains(where:{abs($0.p.y-car.p.y)<6 && car.box.penetration($0.body) > -0.07})
        }
        relocateRoadside(&r,blocked)
        if !r.motoring {
            if Coinage.floor.distanceTo(r.pos)<0.80 {
                r.pos=Coinage.point(0,10.2);r.yaw=Coinage.yaw+pi;r.velocity = .zero
            } else if beds.contains(where:{distance_squared($0.p,r.pos)<sq(1.12)}) {
                r.pos+=obstruction(r.pos,0.43)
            }
        }
    }
    func restoreArcade(_ r:inout Run) {
        let market=V2(5430,8574.3)
        var changed=[OBB]()
        for i in -1...1 {for j in -1...1 {
            let list=stands[Tile(market).offset(i,j)] ?? []
            for stand in list where distance_squared(stand.p,market)<sq(17) {changed.append(stand.body)}
        }}
        relocateRoadside(&r) { car in
            distance_squared(car.p,market)<sq(24) && changed.contains{$0.penetration(car.box)>0}
        }
        guard !r.motoring,changed.contains(where:{$0.distanceTo(r.pos)<0.39}) else {return}
        // The footway runs parallel to V6. Try the shortest valid step
        // first, always checking the player's own parked cars as well.
        for stride in 1...24 {for direction in 0..<12 {
            let q=r.pos+dir(tau*Float(direction)/12)*(0.12*Float(stride))
            if !paved(q) || !clearForFoot(q,0.47) {continue}
            if r.parked.contains(where:{$0.box.distanceTo(q)<0.63}) {continue}
            r.pos=q;r.velocity = .zero;r.lift=0;r.airborne=0
            return
        }}
    }
    func restoreYards(_ r:inout Run) {
        func touched(_ p:V2,_ matches:(OBB)->Bool)->Bool {
            (walls[Tile(p,32)] ?? []).contains{$0.type==6 && matches($0.shape)}
        }
        relocateRoadside(&r) {car in touched(car.p){$0.penetration(car.box)>0}}
        guard !r.motoring,touched(r.pos,{$0.distanceTo(r.pos)<0.41}) else {return}
        let y=groundMesh(r.pos)
        // Search outwards in a ring so the displaced player remains in
        // their own yard, on the original grade, clear of relocated cars.
        for stride in 1...36 {for direction in 0..<16 {
            let q=r.pos+dir(tau*Float(direction)/16)*(0.14*Float(stride))
            if world.edgeDistance(q)<3 || inlet(q)<5 || abs(groundMesh(q)-y)>0.65 {continue}
            if !clearForFoot(q,0.47) || length_squared(countryCollision(q,0.45))>0.00001 {continue}
            if r.parked.contains(where:{$0.box.distanceTo(q)<0.63}) {continue}
            r.pos=q;r.velocity = .zero;r.lift=0;r.airborne=0
            return
        }}
    }
    func relocateRoadside(_ r:inout Run,_ blocked:(Parked)->Bool) {
        func legal(_ box:OBB,_ key:Int)->Bool {
            if (walls[Tile(box.p,32)] ?? []).contains(where:{$0.shape.penetration(box) > -0.19}) {return false}
            if let player=r.car,player.id != key && player.box.penetration(box) > -0.37 {return false}
            if !r.motoring && box.distanceTo(r.pos)<1.06 {return false}
            return !r.parked.contains(where:{$0.id != key && abs($0.p.y-box.p.y)<10 && $0.box.penetration(box) > -0.37})
        }
        func pullOut(_ old:Parked)->Parked {
            let hit=world.nearest(old.p,extended:true)
            guard hit.id>=0 else {return old}
            let road=world.roads[hit.id]
            for k in 0...38 {
                let off=Float((k+1)/2)*(k%2==0 ? 1:-1)
                for side:Float in [-1,1] {
                    let at=road.sample(clamp(hit.along+off*2.8,2,road.meters-2))
                    var car=old
                    car.p=at.p+right(at.f)*(side*(road.style.width/2-car.model.width*0.5-0.13))
                    car.yaw=yawOf(at.f*(-side))
                    if legal(car.box,car.id) {return car}
                }
            }
            return old
        }
        if let car=r.car,blocked(car) {
            let safe=pullOut(car)
            r.car=safe;r.pos=safe.p;r.yaw=safe.yaw;r.speed=0;r.slide=0;r.velocity = .zero
            r.lift=0;r.airborne=0;r.steer=0
        }
        for i in r.parked.indices where blocked(r.parked[i]) {
            let safe=pullOut(r.parked[i])
            r.parked[i]=safe
        }
    }
}
