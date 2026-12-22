import Foundation
import simd

extension CairnSix {
    static func demonstrator(_ unit:Demonstrator = .floor,at p:V2,yaw:Float,colour:Int=CairnSix.factoryColour)->Parked {
        Parked(id:unit.rawValue,p:p,yaw:yaw,model:.cairn,color:colour)
    }

    static func validColour(_ colour:Int)->Bool {(0...0xffffff).contains(colour)}
}

extension Run {
    // Ownership is separate from having driven the loaner. Condition,
    // paint, wheels and location stay on the one canonical car record.
    var ownedCairn:Parked? {
        guard cairnOwned==true else {return nil}
        if car?.id==CairnSix.ownedID {return car}
        return parked.first{$0.id==CairnSix.ownedID}
    }

    var validCairn:Bool {
        let id=CairnSix.ownedID
        let outside=parked.filter{$0.id==id}
        let active=car?.id==id ? car:nil
        let copies=outside.count+(active==nil ? 0:1)
        guard copies==(cairnOwned==true ? 1:0) else {return false}
        guard let prize=active ?? outside.first else {return true}
        return prize.model == .cairn && CairnSix.validColour(prize.color) &&
            (0...100).contains(prize.hp) && prize.yaw.isFinite &&
            abs(prize.p.x)<50000 && abs(prize.p.y)<50000 &&
            (prize.rim.map{Workshop.rims.indices.contains($0)} ?? true)
    }
}

extension Game {
    /// Called by the receipt after the owner chooses a colour. Keep an
    /// existing demonstrator when possible, including any work paid on it.
    /// A fresh gift uses the marked bay and never scatters an ambient car.
    @discardableResult func awardCairn(at p:V2,yaw:Float,colour:Int=CairnSix.factoryColour,
                                      from unit:CairnSix.Demonstrator?=nil)->Bool {
        let id=CairnSix.ownedID
        guard state.cairnOwned != true,state.ride==nil,transfer==nil,CairnSix.validColour(colour),
              state.car?.id != id,!state.parked.contains(where:{$0.id==id}) else {return false}
        let driven=state.car.flatMap {car in car.model == .cairn ? CairnSix.Demonstrator(rawValue:car.id):nil}
        let taken=state.parked.lazy.compactMap {car in
            car.model == .cairn ? CairnSix.Demonstrator(rawValue:car.id):nil
        }.first
        let demo=(unit ?? driven ?? taken ?? .floor).rawValue
        let fromWheel=state.car?.id==demo && state.car?.model == .cairn
        let parked=state.parked.firstIndex{$0.id==demo && $0.model == .cairn}
        if fromWheel, var prize=state.car {
            prize.id=id;prize.color=colour
            prize.p=state.pos;prize.yaw=state.yaw
            state.car=prize
        } else {
            guard cairnBayClear(p,yaw,ignoring:demo) else {return false}
            var prize=parked.map{state.parked[$0]} ?? CairnSix.demonstrator(at:p,yaw:yaw)
            prize.id=id;prize.color=colour;prize.p=p;prize.yaw=yaw;prize.storey=nil
            if let parked {state.parked[parked]=prize}
            else {state.parked.append(prize)}
        }
        if state.tuned.contains(demo) {
            state.tuned.removeAll{$0==demo}
            if !state.tuned.contains(id) {state.tuned.append(id)}
        }
        state.cairnOwned=true
        refresh()
        store(true)
        return true
    }

    var cairnRecallLane:ServiceLane? {
        guard mode == .street,state.cairnOwned==true,!state.motoring,!state.projecting,!needsTow,
              state.job==nil,state.ride==nil,state.blackbird?.order==nil,state.law.level==0,state.sounds==nil,
              state.trial==nil,!state.atDeck,!state.atOche,!atLoft,!flightView,lens==nil,
              transfer==nil else {return nil}
        return catalog.driveways.first{distance_squared($0.at,state.pos)<sq(6)}
    }

    /// The workshop can bring the signed-for car round while Jo is on foot.
    @discardableResult func recallCairn() -> Bool {
        guard let lane=cairnRecallLane,let car=state.ownedCairn,
              let index=state.parked.firstIndex(where:{$0.id==car.id}) else {return false}
        if lane.footprint.distanceTo(car.p)<1,cairnBayClear(car.p,car.yaw,ignoring:car.id,in:lane) {
            say("Cairn Six   /   Already at this workshop")
            return true
        }
        let f=lane.forward,r=right(f),yaw=yawOf(f)
        let across:[Float]=[0,-2.37,2.37]
        let along:[Float]=[-0.45,-2.8,2.05]
        for z in along {for x in across {
            let p=lane.at+f*z+r*x
            guard cairnBayClear(p,yaw,ignoring:car.id,in:lane) else {continue}
            state.parked[index].p=p;state.parked[index].yaw=yaw;state.parked[index].storey=nil
            refresh()
            say("Cairn Six   /   Ready on the forecourt",3.4)
            sound?(.blip);store(true)
            return true
        }}
        say("No clear bay   /   Clear the forecourt or try another workshop")
        return true
    }

    func cairnBayClear(_ p:V2,_ yaw:Float,ignoring id:Int,in lane:ServiceLane?=nil)->Bool {
        guard p.x.isFinite,p.y.isFinite,yaw.isFinite,abs(p.x)<50000,abs(p.y)<50000 else {return false}
        let f=dir(yaw),r=right(f)
        let hull=OBB(p,V2(CairnSix.width+0.28,CairnSix.length+0.36),yaw)
        guard hull.distanceTo(state.pos)>0.64,!floorHazard(p) else {return false}
        for x:Float in [-1,0,1] {for z:Float in [-1,0,1] {
            let spot=p+r*(hull.half.x*x)+f*(hull.half.y*z)
            if let lane,lane.footprint.distanceTo(spot)>0.012 || !catalog.driveway(spot) {return false}
            if world.edgeDistance(spot)<0.38 || floorHazard(spot) ||
                length_squared(catalog.countryCollision(spot,0.18))>0.00001 {return false}
        }}
        for wall in catalog.walls[Tile(p,32)] ?? [] where hull.penetration(wall.shape)>0 {return false}
        for car in state.parked where car.id != id && distance_squared(car.p,p)<sq(12) {
            if hull.penetration(car.box)>0 {return false}
        }
        if let car=state.car,car.id != id,
           hull.penetration(OBB(state.pos,V2(car.model.width,car.model.length),state.yaw))>0 {return false}
        if traffic.contains(where:{distance_squared($0.p,p)<sq(11) && hull.penetration($0.box)>0}) {return false}
        if let bike=state.cycleObstacle(p,7),hull.penetration(bike)>0 {return false}
        if people.contains(where:{hull.distanceTo($0.p)<0.70}) {return false}
        return true
    }
}
