import Foundation
import simd

extension Run {
    var atMeridian:MultiStorey.Pose {.init(p:pos,support:storey ?? .outside)}

    /// A nil deck token is still the normal height field. Never infer a roof
    /// from a horizontal coordinate in a save, even for an unoccupied car.
    var validDeck:Bool {
        guard revision>=25 else {return true}
        func legal(_ p:V2,_ s:MultiStorey.Support?,feet:Bool=false)->Bool {
            guard let s else {return !MultiStorey.near(p) || !MultiStorey.footprint.contains(p,0)}
            guard s != .outside,MultiStorey.height(at:.init(p:p,support:s)) != nil else {return false}
            if case .stair=s {return feet}
            return true
        }
        guard legal(pos,storey,feet:!motoring),(!aboard || storey==nil),
              parked.allSatisfy({legal($0.p,$0.storey)}) else {return false}
        if let car,car.storey != storey {return false}
        if let bike {
            if let at=bike.stand {return legal(at,bike.storey)}
            return storey==bike.storey
        }
        return true
    }

    /// Revision 24 had offices here. Keep old cars and customisation, placing
    /// any displaced vehicle in an unoccupied bay or a clear approach.
    mutating func openMeridian(_ catalog:Catalog) {
        typealias M=MultiStorey
        let ids=Set(parked.map{$0.id}+[car?.id ?? -1])
        parked+=M.stock.filter{!ids.contains($0.id)}
        var taken=parked.filter{$0.storey != nil || !M.near($0.p,6)}.map{$0.occupant}
        func place(_ p:V2,_ body:M.Body)->M.Pose {
            let initial=M.Pose(p:p,support:M.approach(p) ?? .outside)
            func open(_ pose:M.Pose)->Bool {
                let o=M.Occupant(pose:pose,body:body)
                return M.collision(at:pose,body:body)==nil &&
                    !taken.contains{abs($0.pose.p-pose.p).max()<16 && M.overlaps($0,o)}
            }
            if open(initial) {return initial}
            // Both aprons are clear right to the grid road verge. A tall
            // vehicle must stay beyond the height restrictor.
            for portal in M.Portal.allCases {
                let a=M.roadLip(portal),b=M.opening(portal)
                for d:Float in [5.4,11.6,17.8,-1.2,-7.6] {
                    let q=a+unit(b-a)*d
                    let next=M.Pose(p:q,support:M.approach(q) ?? .outside)
                    if open(next) && length_squared(catalog.obstruction(q,1.2))<0.01 {return next}
                }
            }
            for slot in M.sockets where slot.kind == .parked && open(slot.pose) {return slot.pose}
            return M.Pose(p:M.roadLip(.east)+V2(4,0),support:.outside)
        }
        if M.near(pos,6) {
            let body=car?.occupant.body ?? (cycling ? .vehicle(width:0.69,length:1.78,height:1.85,yaw:yaw):.person())
            let pose=place(pos,body)
            if pose.p != pos {velocity = .zero;speed=0;slide=0;lift=0;airborne=0}
            pos=pose.p;storey=pose.support.saved
            car?.p=pose.p;car?.storey=pose.support.saved
            if cycling {bike?.storey=pose.support.saved}
            taken.append(.init(pose:pose,body:body))
        }
        for i in parked.indices where parked[i].storey==nil && M.near(parked[i].p,6) {
            let pose=place(parked[i].p,parked[i].occupant.body)
            parked[i].p=pose.p;parked[i].storey=pose.support.saved
            taken.append(parked[i].occupant)
        }
        if let p=bike?.stand,M.near(p,6) {
            let pose=place(p,.vehicle(width:0.69,length:1.78,height:1.85,yaw:bike?.parkedYaw ?? 0))
            bike?.stand=pose.p;bike?.storey=pose.support.saved
        }
    }

    /// Small broad phase shared by pedestrians, bicycles and cars. Each
    /// actual contact is tested at both objects' elevations by the sweep.
    func deckObstacles(_ p:V2,ignoring id:Int?=nil)->[MultiStorey.Occupant] {
        var occupants=[MultiStorey.Occupant]()
        for car in parked where abs(car.p.y-p.y)<14 && abs(car.p.x-p.x)<14 && car.id != id {
            occupants.append(car.occupant)
        }
        if let cycle=bike,let at=cycle.stand,abs(at-p).max()<10 {
            occupants.append(.init(pose:.init(p:at,support:cycle.storey ?? .outside),
                body:.vehicle(width:0.69,length:1.78,height:1.15,yaw:cycle.parkedYaw)))
        }
        return occupants
    }

    func canReach(_ p:V2,on s:MultiStorey.Support?)->Bool {
        guard storey != nil || s != nil || MultiStorey.near(pos,6) else {return true}
        let dest=MultiStorey.Pose(p:p,support:s ?? .outside)
        let y=MultiStorey.height(at:atMeridian) ?? MultiStorey.datum
        let z=MultiStorey.height(at:dest) ?? MultiStorey.datum
        return abs(y-z)<1.2 && !MultiStorey.obstructsCamera(from:v3(pos,y+1.1),to:v3(p,z+1.1),radius:0.09)
    }
}

extension Game {
    func deckGrade(_ p:V2,_ f:V2)->Float {
        let from=state.atMeridian
        let y1=catalog.floorProbe(p-f,p,from.support.saved)
        let y2=catalog.floorProbe(p+f,p,from.support.saved)
        let grade=(y2-y1)*0.5
        return -9.81*grade/sqrt(1+grade*grade)
    }

    func deckExit(_ p:V2)->MultiStorey.Pose? {
        guard state.storey != nil || MultiStorey.near(state.pos,9) else {return .init(p:p,support:.outside)}
        let m=MultiStorey.step(state.atMeridian,toward:p,body:.person(radius:0.4),
            exteriorY:catalog.contactY(p),occupied:state.deckObstacles(state.pos))
        return m.reached ? m.pose:nil
    }

    /// Try the diagonal first. If a rail clips the foot disc, slide along
    /// its free axis. The second sweep starts on the first sweep's support.
    func onDeck(from old:V2,to p:V2)->V2 {
        typealias M=MultiStorey
        let nearby=state.deckObstacles(old)
        let y=catalog.contactY(p)
        func sweep(_ from:M.Pose,_ to:V2)->M.Motion {
            M.step(from,toward:to,body:.person(),exteriorY:y,occupied:nearby)
        }
        var move=sweep(state.atMeridian,p)
        if !move.reached {
            let first=move.pose
            let a=sweep(first,V2(p.x,first.p.y)),b=sweep(first,V2(first.p.x,p.y))
            move=distance_squared(p,a.pose.p)<distance_squared(p,b.pose.p) ? a:b
            if abs(move.pose.p.x-p.x)>0.001 {state.velocity.x=0}
            if abs(move.pose.p.y-p.y)>0.001 {state.velocity.y=0}
        }
        state.storey=move.pose.support.saved
        if state.lift>0 && !M.hasHeadroom(at:move.pose,.person(height:1.78+state.lift),exteriorY:y) {
            var lo:Float=0,hi=state.lift
            for _ in 0..<7 {
                let mid=(lo+hi)*0.5
                if M.hasHeadroom(at:move.pose,.person(height:1.78+mid),exteriorY:y) {lo=mid}else{hi=mid}
            }
            state.lift=lo;state.airborne=min(0,state.airborne)
        }
        return move.pose.p
    }

    func constrainCar(_ old:V2,_ p:V2,_ oldYaw:Float,_ model:Vehicle)->V2 {
        let body=MultiStorey.Body.vehicle(width:model.width,length:model.length,height:model.height,yaw:state.yaw)
        let move=MultiStorey.step(state.atMeridian,toward:p,body:body,fromYaw:oldYaw,
                        exteriorY:catalog.contactY(p),occupied:state.deckObstacles(old))
        state.storey=move.pose.support.saved
        if let hit=move.block {
            state.yaw=angle(oldYaw+angle(state.yaw-oldYaw)*move.fraction)
            let speed=length(V2(state.speed,state.slide))
            if hit == .heightLimit && noticeClock<0.25 {say("Meridian   /   2.55 m maximum height")}
            if speed>3 {impact(speed*0.76/model.mass,"Impact",from:state.direction*sign(state.speed))}
            state.slide=0
            state.speed *= -0.19*ease(1.4,5.2,speed)
        }
        return move.pose.p
    }
}

extension Run {
    /// Reserve the car the player came in before placing new stock. A
    /// card left in the old shop's footprint should survive the rebuild.
    mutating func openPitch(_ c:Catalog) {
        typealias Z=ComfortZone
        let ids=Set(parked.map{$0.id}+[car?.id ?? -1])
        var busy=Z.fleet.filter{!ids.contains($0.id)}
        let stock=busy
        func shift(_ p:V2,_ yaw:Float,_ size:V2)->V2 {
            guard Z.near(p,6) else {return p}
            func good(_ q:V2)->Bool {
                let b=OBB(q,size,yaw)
                if Z.office.penetration(b)>0 {return false}
                if (c.walls[Tile(q,32)] ?? []).contains(where:{b.penetration($0.shape)>0}) {return false}
                return !busy.contains{abs($0.p-q).max()<9 && b.penetration($0.box) > -0.08}
            }
            if good(p) {return p}
            for z:Float in [0,-8,3.26,-11,11] {
                for x:Float in [0,-4.8,4.8,-9.6,9.6,-12.4,12.4] {
                    let q=Z.point(x,z)
                    if good(q) {return q}
                }
            }
            return Z.point(0,-18)
        }
        if Z.near(pos,6) {
            let size=car.map{V2($0.model.width,$0.model.length)} ?? (cycling ? V2(0.75,1.88):V2(repeating:0.95))
            let q=shift(pos,yaw,size)
            if q != pos {pos=q;car?.p=q;speed=0;velocity = .zero;slide=0;lift=0;airborne=0}
            if let car {busy.append(car)} else {busy.append(Parked(id:-1,p:pos,yaw:yaw,model:.hatch,color:0))}
        }
        for i in parked.indices where Z.near(parked[i].p,6) {
            let parkedCar=parked[i]
            let q=shift(parkedCar.p,parkedCar.yaw,parkedCar.box.half*2)
            parked[i].p=q;busy.append(parked[i])
        }
        if let p=bike?.stand,Z.near(p,6) {
            let end=shift(p,bike?.parkedYaw ?? 0,V2(0.76,1.82))
            bike?.stand=end
        }
        parked+=stock
    }
}

extension Run {
    var hotChips:Bool {if let until=chipsUntil {return until>clock && until<=clock+91};return false}
}
extension Game {
    var atLongStay:Bool {
        !state.motoring && !state.aboard && state.job==nil && state.ride==nil && LongStay.aboard(state.pos)
    }
    var nextWatch:Float {state.hours>=6 && state.hours<18 ? 18:6}
    func waitAtStern() {
        guard atLongStay else {return}
        guard state.law.level==0 else {say("Lose the patrol before putting the kettle on");return}
        let t=nextWatch
        overrideHour=nil;state.hours=t
        state.velocity = .zero
        state.yaw=LongStay.yaw+pi/2
        say(t==6 ? "Long Stay   •   Morning tea at six":"Long Stay   •   Back by six",3.6)
        sound?(.accept);store(true)
    }
    var chipOrder:Bool {
        !state.motoring && !state.aboard && state.ride==nil && state.storey==nil &&
        distance_squared(state.pos,CodShop.counter)<sq(1.69) && transfer==nil
    }
    func buyChips() {
        guard chipOrder else {return}
        if state.hotChips {say("Still hot   •   "+String(Int(ceil((state.chipsUntil ?? 0)-state.clock)))+"s of extra sprint");return}
        guard state.cash>=3 else {say("A cone of chips costs £3");return}
        state.cash-=3
        state.chipsUntil=state.clock+90
        chippyPaper()
        say("Salt and vinegar   •   90s sprint boost   •   The Wrapper in your pocket",3.5)
        store(true)
    }
}
