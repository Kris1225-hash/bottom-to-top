import Foundation
import simd

extension OBB {
    // A candidate direction clips the four separating-axis intervals
    // of a moving footprint. This is used only for a squeezed patrol
    // when successive pushes would bounce between the same two cars.
    func escapeDistance(_ body:OBB,_ direction:V2,_ start:Float)->Float {
        var near:Float = -.infinity,far:Float = .infinity
        for n in [r,right(r),body.r,right(body.r)] {
            let u=dot(direction,n)
            let span=abs(dot(r,n))*half.x+abs(dot(right(r),n))*half.y
                     + abs(dot(body.r,n))*body.half.x+abs(dot(right(body.r),n))*body.half.y+0.002
            let c=dot(body.p-p,n)
            if abs(u)<0.00001 {
                if abs(c)>=span {return start}
            } else {
                let a=(c-span)/u,b=(c+span)/u
                near=max(near,min(a,b));far=min(far,max(a,b))
            }
        }
        return near<=start && start<far ? far+0.005:start
    }
    // Smallest translation separating two oriented car footprints. The
    // normal points away from the leading body even for reversing vehicles.
    func separate(_ leader:OBB)->V2 {
        let extent=half.x+half.y+leader.half.x+leader.half.y
        if distance_squared(p,leader.p)>extent*extent {return .zero}
        func radius(_ b:OBB,_ n:V2)->Float {abs(dot(b.r,n))*b.half.x+abs(dot(right(b.r),n))*b.half.y}
        var least=Float.infinity,normal=V2.zero
        for n in [r,right(r),leader.r,right(leader.r)] {
            let d=dot(n,p-leader.p)
            let depth=radius(self,n)+radius(leader,n)-abs(d)
            if depth<=0 {return .zero}
            if depth<least {least=depth;normal=d<0 ? -n:n}
        }
        return normal*(least+0.006)
    }
}
extension Police {
    var hull:OBB {OBB(p,V2(Vehicle.patrol.width,Vehicle.patrol.length),yaw)}
    // Leave room for a team-mate on the same line. A trailing unit can
    // approach a different flank once it gets to the end of the trace.
    func shadow(_ team:[Police],_ index:Int,_ goal:V2,_ wish:Float)->(V2,Float) {
        guard index>0 else {return (goal,wish)}
        let f=dir(yaw),side=right(f)
        var aim=goal,speed=wish
        for other in team.prefix(index) {
            let separation=other.p-p
            let z=dot(f,separation)
            if z < -1 || z>21 || abs(dot(side,separation))>3.16 {continue}
            let flank:Float=index==1 ? -1:1
            let fade=1-ease(5,21,z)
            if z<12 {aim+=side*flank*(3.5*fade)}
            if abs(dot(side,separation))<2.38 {
                let ahead=max(0,dot(f,dir(other.yaw))*other.speed)
                speed=min(speed,max(0.6,ahead+(z-5.24)*1.48))
            }
        }
        return (aim,speed)
    }
}
extension Game {
    func roomForPatrol(_ pos:V2,_ law:Law)->Bool {
        if law.cops.contains(where:{distance_squared($0.p,pos)<sq(7.6)}) {return false}
        if traffic.contains(where:{distance_squared($0.p,pos)<sq(7.6)}) {return false}
        return !state.parked.contains(where:{abs($0.p.y-pos.y)<7 && $0.box.distanceTo(pos)<2.55})
    }
    // A deterministic order keeps a following unit behind the leader in
    // narrow lanes. The player and road traffic retain control of their cars.
    func confinePatrol(_ car:inout Police,_ team:[Police],_ index:Int,_ player:OBB,_ prev:V2) {
        let f=dir(car.yaw)
        let nearTraffic=traffic.filter{distance_squared($0.p,car.p)<sq(10)}
        let parked=state.parked.filter{abs($0.p.y-car.p.y)<9 && abs($0.p.x-car.p.x)<9}
        for _ in 0..<9 {
            let start=car.p
            func resolve(_ body:OBB,_ following:Float) {
                let offset=car.hull.separate(body)
                if offset == .zero {return}
                car.p+=offset
                if dot(f,unit(offset)) < -0.39 {car.speed=min(car.speed,following)}
            }
            for a in parked {resolve(a.box,0)}
            for a in nearTraffic {resolve(a.box,a.speed*max(0,dot(f,dir(a.yaw))))}
            for other in team.prefix(index) {resolve(other.hull,other.speed)}
            resolve(player,abs(state.speed))
            if distance_squared(car.p,start)<0.000001 {break}
            if floorHazard(car.p) {car.p=prev;car.speed=0;break}
            let hit=catalog.obstruction(car.p,1.01)
            if hit != .zero {car.p+=hit}
        }
        if player.penetration(car.hull)<0.001 && !team.prefix(index).contains(where:{$0.hull.penetration(car.hull)>0.001}) {return}
        let hard=[player]+team.prefix(index).map{$0.hull}
        let bodies=hard+nearTraffic.map{$0.box}+parked.map{$0.box}
        var correction=V2.zero,cost=Float.infinity
        let hull=car.hull
        for i in 0..<32 {
            let axis=dir(Float(i)*pi/16)
            var reach:Float=0
            for _ in bodies.indices {
                let initial=reach
                for body in bodies {reach=hull.escapeDistance(body,axis,reach)}
                if initial==reach {break}
            }
            if reach>=cost || reach<0.0001 {continue}
            let target=car.p+axis*reach
            let blocked=length(catalog.obstruction(target,1.02))+length(catalog.countryCollision(target,1.02))
            let penalty=reach+blocked*6+(floorHazard(target) ? 100:0)+0.22*distance(target,prev)
            if penalty<cost {cost=penalty;correction=axis*reach}
        }
        car.p+=correction
        if length_squared(correction)>0.05 {car.speed*=0.56}
    }
}
