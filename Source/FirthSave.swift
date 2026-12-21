import Foundation
import simd

extension Catalog {
    // A V9 save can have cars and a walker in what was a field.
    // Check the checkpoint and the running state independently. Use
    // the actual room, street and pier colliders for each parked car.
    func restoreFerryRoad(_ r:inout Run) {
        typealias B=FirthBank
        func affected(_ p:V2)->Bool {
            guard B.near(p) else {return false}
            if B.frontage.distanceTo(p)<5 {return true}
            let hit=B.nearest(p)
            return hit.along>8 && hit.edge<5
        }
        func clear(_ b:OBB)->Bool {
            !(walls[Tile(b.p,32)] ?? []).contains{$0.shape.penetration(b) > -0.12}
        }
        func blocked(_ car:Parked)->Bool {affected(car.p) && (!clear(car.box) || OldFerry.inside(car.p))}
        func move(_ car:Parked)->Parked {
            let u=clamp(B.local(car.p).x,-70,50)
            for i in 0...84 {
                let x=u+Float((i+1)/2)*(i%2==0 ? 3:-3)
                if x < -71 || x > 51 {continue}
                for side:Float in [-1,1] {
                    var next=car
                    next.p=B.point(x,side*1.67)
                    next.yaw=B.yaw+side*pi/2
                    guard clear(next.box) else {continue}
                    if let a=r.car,a.id != car.id && a.box.penetration(next.box) > -0.55 {continue}
                    if !r.motoring && next.box.distanceTo(r.pos)<1 {continue}
                    if r.parked.contains(where:{$0.id != car.id && abs($0.p.y-next.p.y)<11 && $0.box.penetration(next.box) > -0.55}) {continue}
                    return next
                }
            }
            return car
        }
        if let car=r.car,blocked(car) {
            let next=move(car)
            r.car=next;r.pos=next.p;r.yaw=next.yaw
            r.speed=0;r.steer=0;r.slide=0;r.velocity = .zero;r.lift=0;r.airborne=0
        } else if !r.motoring && affected(r.pos) && (OldFerry.inside(r.pos) || length_squared(obstruction(r.pos,0.46))>0.00001) {
            let x=clamp(B.local(r.pos).x,-69,51)
            for i in 0...122 {
                let u=x+Float((i+1)/2)*(i%2==0 ? 2:-2)
                if u < -71 || u > 52 {continue}
                let candidate=B.point(u,4.89)
                if length_squared(obstruction(candidate,0.45))>0.00001 ||
                    r.parked.contains(where:{$0.box.distanceTo(candidate)<0.82}) {continue}
                r.pos=candidate;r.yaw=B.yaw;r.velocity = .zero;r.lift=0;r.airborne=0
                break
            }
        }
        for j in r.parked.indices where blocked(r.parked[j]) {
            let next=move(r.parked[j])
            r.parked[j]=next
        }
    }
}
