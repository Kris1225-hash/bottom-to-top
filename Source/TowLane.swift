import Foundation
import simd

// The carrier has a booked route and loading bay. At the start of a shift,
// Vane clears vehicles left across that route by a previous run. Use the
// actual curve into the yard, including the rear overhang. A straight ray
// along the A421 misses the exact spot where the player usually stops.
struct TowLane {
    let c:Catalog
    let ramp:OBB
    let corridor:[OBB]
    let low,high:V2
    init(_ c:Catalog,_ from:Float) {
        self.c=c
        let route=c.haul
        ramp=OBB(route.at(0,-7.7),V2(3.7,13.7),yawOf(route.f))
        var path=[OBB](),lo=ramp.p,hi=ramp.p
        let step:Float=1.5
        let first=clamp(from-0.75,0,route.metres)
        let count=Int(ceil((route.metres-first)/step))
        path.reserveCapacity(count+1)
        for i in 0...count {
            let at=route.pose(c.world,first+step*Float(i))
            let swept=OBB(at.p,V2(2.97,8.86),at.yaw)
            path.append(swept)
            lo=simd_min(lo,at.p);hi=simd_max(hi,at.p)
        }
        low=lo-16;high=hi+16
        corridor=path
    }
    func blocks(_ box:OBB)->Bool {
        if any(box.p .< low) || any(box.p .> high) {return false}
        if ramp.penetration(box) > -0.26 {return true}
        let span=sq(5+length(box.half))
        return corridor.contains{distance_squared($0.p,box.p)<span && $0.penetration(box)>0}
    }

    // Try the verge beside the owner's spot first. Never put a second
    // obstruction into the road, across a door or on the unloading skids.
    func berth(_ car:Parked,_ run:Run,_ traffic:[Traffic])->Parked? {
        let w=c.world,along=w.progress(car.p)
        let width=car.model.width,length=car.model.length
        func fits(_ p:V2,_ yaw:Float)->Bool {
            let box=OBB(p,V2(width+0.46,length+0.62),yaw)
            if blocks(box) || box.distanceTo(run.pos)<1.6 || w.edgeDistance(p)<0.43*width {return false}
            if let group=c.walls[Tile(p,32)],group.contains(where:{$0.shape.penetration(box) > -0.23}) {return false}
            if c.markers.contains(where:{box.distanceTo($0.interaction)<1.53}) {return false}
            if run.parked.contains(where:{$0.id != car.id && distance_squared($0.p,p)<196 && $0.box.penetration(box) > -0.36}) {return false}
            if let player=run.car,box.penetration(player.box) > -0.43 {return false}
            if let bike=run.cycleObstacle(p),box.penetration(bike) > -0.22 {return false}
            if traffic.contains(where:{distance_squared(p,$0.p)<196 &&
                OBB($0.p,V2($0.model.width,$0.model.length),$0.yaw).penetration(box) > -0.48}) {return false}
            let f=dir(yaw)*length*0.45,r=right(dir(yaw))*width*0.48
            let y=c.contactY(p)
            for q in [p-f-r,p-f+r,p+f-r,p+f+r] where w.edgeDistance(q)<0.08 || abs(c.contactY(q)-y)>0.45 {return false}
            return c.clearForFoot(p+right(dir(yaw))*(width*0.5+0.91),0.45)
        }
        for i in 0...42 {
            let shift=Float((i+1)/2)*2.33*(i%2==0 ? 1:-1)
            let at=along+shift
            let centre=w.sample(w.main,at,lane:false)
            let road=w.roads[w.main.lanes[w.main.index(at)].id]
            for offset:Float in [0.58,1.48,3.2] {
                for sign:Float in [-1,1] {
                    let p=centre.p+right(centre.f)*(sign*(road.style.width*0.5+width*0.5+offset))
                    let yaw=yawOf(centre.f*(-sign))
                    if fits(p,yaw) {
                        var moved=car
                        moved.p=p;moved.yaw=yaw
                        return moved
                    }
                }
            }
        }
        return nil
    }
}

extension Game {
    // Acceptance already took a checkpoint. Abandon restores the exact
    // earlier parking, including the car the player used on a prior job.
    // Also repair a save made while an older build was already stuck.
    @discardableResult func clearTowLane()->Bool {
        guard let tow=state.tow,tow.step == .findRoad || tow.step == .follow else {return true}
        let lane=TowLane(catalog,tow.metres)
        var staged=state,count=0
        for (i,car) in state.parked.enumerated() where lane.blocks(car.box) {
            guard let place=lane.berth(car,staged,traffic) else {return false}
            staged.parked[i]=place
            count+=1
        }
        if count>0 {
            state.parked=staged.parked
            let reason=count==1 ? "A car on the lorry route was moved to the verge":"\(count) cars on the lorry route were moved to the verge"
            emit(reason);say("Vane Recovery   /   "+reason,5)
        }
        return true
    }
}
