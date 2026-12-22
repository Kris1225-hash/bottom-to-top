import Foundation
import simd

struct CairnSaleTraffic {
    var began:Float?
    var departed:UInt32=0
}

extension Run {
    var validCairnSaleClaims:Bool {(cairnSaleClaims ?? 0) & ~CairnSheets.saleMask == 0}
}

extension Game {
    var sheetPresentation:CairnSheets.Scene {
        var scene=sheetScene
        scene.removed |= state.cairnSaleClaims ?? 0
        if scene.mode == .comfort {scene.removed |= cairnSaleTraffic.departed}
        return scene
    }

    func cairnSheetPush(_ p:V2,_ radius:Float)->V2 {
        CairnSheets.push(p,radius:radius,sheetPresentation,sheetMotion)
    }

    func cairnSheetFootClear(_ p:V2,_ radius:Float)->Bool {
        CairnSheets.clearFoot(p,radius:radius,sheetPresentation,sheetMotion)
    }

    func advanceCairnSheetMotion(_ dt:Float) {
        guard sheetScene.mode == .alarm || sheetMotion.moving else {return}
        let scene=sheetPresentation
        let playerSize=state.car.map{V2($0.model.width,$0.model.length)} ?? (state.cycling ? V2(0.80,1.84):V2(0.90,0.90))
        let player=OBB(state.pos,playerSize,state.yaw)
        let parked=state.parked,drivers=traffic,walkers=people,cycle=state.bike
        sheetMotion.step(scene,dt:dt) {site,next in
            if next.penetration(player) >= -0.15 {return false}
            if let at=cycle?.stand, distance_squared(at,site.p)<sq(9),
               next.penetration(OBB(at,V2(0.71,1.77),cycle?.parkedYaw ?? 0)) >= -0.12 {return false}
            return !parked.contains{distance_squared($0.p,site.p)<sq(11) && next.penetration($0.box) >= -0.15}
                && !drivers.contains{distance_squared($0.p,site.p)<sq(11) && next.penetration($0.box) >= -0.20}
                && !walkers.contains{distance_squared($0.p,site.p)<sq(9) && next.distanceTo($0.p)<0.54}
        }
    }

    func updateCairnSaleMode() {
        if sheetScene.mode == .comfort {
            if cairnSaleTraffic.began==nil {cairnSaleTraffic.began=state.clock}
        } else if cairnSaleTraffic.began != nil {
            traffic.removeAll{$0.cairnSaleID != nil}
            cairnSaleTraffic=CairnSaleTraffic()
        }
    }

    func claimCairnSale(_ id:Int) {
        guard let bit=CairnSheets.saleBit(id) else {return}
        state.cairnSaleClaims=(state.cairnSaleClaims ?? 0) | bit
        cairnSaleTraffic.departed |= bit
    }

    /// Reserve at most one local cohort member during a crowd refill.
    /// Once on the lane it uses the ordinary traffic model throughout.
    func spawnCairnSale(_ capacity:Int) {
        guard sheetScene.mode == .comfort,state.trial==nil,traffic.count<capacity,
              let began=cairnSaleTraffic.began else {return}
        let player=state.pos,elapsed=max(state.clock-began,sheetScene.seconds)
        guard abs(player.x-5520)<980 && abs(player.y-8650)<790 else {return}
        let unavailable=sheetScene.removed | (state.cairnSaleClaims ?? 0)
        for seed in CairnSheets.releases where elapsed>=seed.delay && (unavailable & seed.bit)==0 {
            guard world.roads.indices.contains(seed.lane.id),state.car?.id != seed.vehicleID,
                  !traffic.contains(where:{$0.cairnSaleID==seed.vehicleID}),
                  !state.parked.contains(where:{$0.id==seed.vehicleID}) else {continue}
            let road=world.roads[seed.lane.id]
            guard !road.ring,road.style != .trail,road.style != .motorway else {continue}
            let base=seed.laneDistance(in:world)
            for shift:Float in [0,18,-18,35,-35] {
                let along=base+shift
                guard along>20,road.meters-along>27 else {continue}
                let lane=carSample(seed.lane,along)
                let range=distance_squared(lane.p,player)
                guard range>=sq(92),range<=sq(266) else {continue}
                let model=Vehicle.cairn,facing=yawOf(lane.f)
                let room=OBB(lane.p,V2(model.width+0.42,model.length+1.1),facing)
                guard !MeridianSentries.enters(room),
                      !traffic.contains(where:{distance_squared($0.p,lane.p)<sq(18)}),
                      !state.parked.contains(where:{$0.onStreet && distance_squared($0.p,lane.p)<sq(11) && $0.box.penetration(room)>0}),
                      (state.streetCycleObstacle(lane.p)?.distanceTo(lane.p) ?? 5)>=3.6,
                      !people.contains(where:{distance_squared($0.p,lane.p)<sq(6) && room.distanceTo($0.p)<1.05}),
                      (catalog.walls[Tile(lane.p,32)] ?? []).allSatisfy({$0.shape.penetration(room)<=0}) else {continue}
                let wanted=0.85+0.013*Float(seed.site%7)
                var car=Traffic(ref:seed.lane,s:along,speed:road.style.limit*wanted,wanted:wanted,
                                p:lane.p,yaw:facing,model:model,color:seed.colour,lane:0,cairnSaleID:seed.vehicleID)
                car.speed=approachSpeed(car)
                traffic.append(car)
                cairnSaleTraffic.departed |= seed.bit
                return
            }
        }
    }
}
