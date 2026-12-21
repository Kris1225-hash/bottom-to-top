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

extension Catalog {
    // The old hillside trees were purely decorative. Preserve even a very
    // close parking space unless the new trunk intersects the saved body.
    // This also covers the other car a player might leave beside the road.
    func restoreWoods(_ r:inout Run) {
        func nearby(_ p:V2)->Bool {
            HighlandWoods.region(p) && world.edgeDistance(p)>7
        }
        func touches(_ box:OBB,_ gap:Float,_ includeFields:Bool=false)->Bool {
            let ext=length(box.half)+gap+4
            let low=Tile(box.p-ext),high=Tile(box.p+ext)
            for j in low.z...high.z {for i in low.x...high.x {
                let land=fields(Tile(i,j))
                if land.trees.contains(where:{box.distanceTo($0.p)<$0.radius+gap}) {return true}
                if includeFields && land.pieces.contains(where:{$0.body.penetration(box) > -gap}) {return true}
            }}
            return false
        }
        func usable(_ p:V2)->Bool {
            abs(world.centerX(p.y)-p.x)<1528 && world.floorY(p)>1.1 &&
            (!HillLoch.contains(p) || groundMesh(p)>HillLoch.level+0.08)
        }
        // Relocate blocked vehicles first. Reserve a full step beside
        // the root for the pedestrian, even when a parked vehicle also
        // overlaps the same new trunk in the old checkpoint.
        let walkTree:StandTree? = !r.motoring && nearby(r.pos) ?
            fields(Tile(r.pos)).trees.first(where:{distance($0.p,r.pos)<$0.radius+0.38}):nil
        func clear(_ car:Parked)->Bool {
            let box=car.box
            guard usable(car.p),!touches(box,0.16,true),
                  !(walls[Tile(box.p,32)] ?? []).contains(where:{$0.shape.penetration(box) > -0.14}) else {return false}
            if let other=r.car,other.id != car.id && other.box.penetration(box) > -0.48 {return false}
            if !r.motoring && box.distanceTo(r.pos)<(walkTree==nil ? 0.88:1.57) {return false}
            return !r.parked.contains{$0.id != car.id && abs($0.p.y-box.p.y)<10 && $0.box.penetration(box) > -0.48}
        }
        func relocate(_ old:Parked)->Parked {
            var car=old
            // Accept the smallest adjustment first, testing sideways
            // before end-on for long vehicles. Keep yaw and condition.
            for ring in 1...17 {
                for i in 0..<16 {
                    car.p=old.p+dir(old.yaw+pi/2+Float(i)*tau/16)*(Float(ring)*0.48)
                    if clear(car) {return car}
                }
            }
            let h=world.nearest(old.p,extended:true)
            if h.id>=0 {
                let road=world.roads[h.id]
                for i in 0..<48 {
                    let drift=Float((i+1)/2)*(i%2==0 ? 3:-3)
                    let at=road.sample(clamp(h.along+drift,2,road.meters-2))
                    for side:Float in [-1,1] {
                        car.p=at.p+right(at.f)*(side*(road.style.width/2-car.model.width*0.5-0.17))
                        car.yaw=yawOf(at.f*(-side))
                        if clear(car) {return car}
                    }
                }
            }
            return old
        }
        if let car=r.car,nearby(car.p),touches(car.box,0.006) {
            let next=relocate(car)
            r.car=next;r.pos=next.p;r.yaw=next.yaw
            r.speed=0;r.steer=0;r.slide=0;r.velocity = .zero;r.lift=0;r.airborne=0
        }
        for i in r.parked.indices where nearby(r.parked[i].p) && touches(r.parked[i].box,0.006) {
            let next=relocate(r.parked[i])
            r.parked[i]=next
        }
        if let t=walkTree {
            let from=distance(t.p,r.pos)<0.001 ? r.yaw:yawOf(r.pos-t.p)
            for k in 0...9 {
                for i in 0..<16 {
                    let q=t.p+dir(from+Float(i)*tau/16)*(t.radius+0.46+Float(k)*0.3)
                    if !usable(q) || length_squared(obstruction(q,0.43))+length_squared(countryCollision(q,0.43))>0.00001 ||
                       r.parked.contains(where:{$0.box.distanceTo(q)<0.56}) {continue}
                    r.pos=q;r.velocity = .zero;r.lift=0;r.airborne=0
                    return
                }
            }
        }
    }
}
