import Foundation
import simd

extension LongStay {
    /// An older road book can contain a car, bike or person in the scrub
    /// where the basin now sits. Repair only inundated positions, using
    /// the newly cleared ground and respecting the other occupants.
    static func dryRoadBook(_ run:inout Run,_ c:Catalog) {
        func flooded(_ body:OBB)->Bool {
            near(body.p,length(body.half)) && body.penetration(bankBlock)>0
        }
        let immersed=run.parked.indices.filter{flooded(run.parked[$0].box)}
        let playerSize=run.car.map{V2($0.model.width,$0.model.length)} ?? (run.cycling ? V2(0.71,1.75):V2(0.78,0.78))
        let player=flooded(OBB(run.pos,playerSize,run.yaw))
        let bikeBox=run.bike?.stand.map{OBB($0,V2(0.71,1.75),run.bike?.parkedYaw ?? 0)}
        let bike=bikeBox.flatMap{flooded($0) ? $0.p:nil}
        guard player || !immersed.isEmpty || bike != nil else {return}
        var occupied=run.parked.filter{near($0.p,28) && !flooded($0.box)}.map(\.box)
        if !player,near(run.pos,28) {occupied.append(OBB(run.pos,playerSize,run.yaw))}
        if let box=bikeBox,bike==nil,near(box.p,28) {occupied.append(box)}
        var candidates=[V2]()
        for x:Float in [-13,-9.3,-5.2,0,-26.2,-31,-37,-44] {
            for z:Float in [0,-3.7,3.7,-7.4,7.4,-12.6,12.6,-18,18] {candidates.append(at(x,z))}
        }
        func open(_ p:V2,_ size:V2,_ facing:Float)->Bool {
            let box=OBB(p,size+0.10,facing)
            guard box.penetration(bankBlock)<0,
                  !occupied.contains(where:{$0.penetration(box)>0}),
                  c.world.edgeDistance(p)>3.25 else {return false}
            return !(c.walls[Tile(p,32)] ?? []).contains{$0.type != 3 && $0.shape.penetration(box)>0}
        }
        func relocate(_ p:V2,_ size:V2,_ facing:Float)->V2? {
            let viable=candidates.filter{open($0,size,facing)}
            guard let dry=viable.min(by:{distance_squared($0,p)<distance_squared($1,p)}) else {return nil}
            occupied.append(OBB(dry,size,facing))
            return dry
        }
        if player {
            if let p=relocate(run.pos,playerSize,run.yaw) {
                run.pos=p;run.car?.p=p;run.speed=0;run.slide=0;run.velocity = .zero
                run.lift=0;run.airborne=0
            }
        }
        for i in immersed {
            let old=run.parked[i],size=V2(old.model.width,old.model.length)
            if let p=relocate(old.p,size,old.yaw) {run.parked[i].p=p}
        }
        if let old=bike,let dry=relocate(old,V2(0.71,1.75),run.bike?.parkedYaw ?? 0) {
            run.bike?.stand=dry
        }
    }
}
