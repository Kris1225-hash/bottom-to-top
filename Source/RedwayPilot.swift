import Foundation
import simd

// Test driver for the cycle path. The next two metres determine
// steering. Curvature farther ahead can only affect braking.
struct RedwayPilot {
    let points:[V2]
    var stations=[Float](),speeds=[Float]()
    var u:Float=0,off:Float=0,high:Float=0
    init(_ far:Bool,_ returning:Bool,_ wet:Float) {
        points=Redway.route(far,returning)
        var s:Float=0
        stations=[0]
        for (a,b) in zip(points,points.dropFirst()) {s+=distance(a,b);stations.append(s)}
        let lateral:Float=4.18*(1-wet*0.32)
        for i in points.indices {
            if i==0 {speeds.append(returning ? 5.7:3.31);continue}
            if i==points.count-1 {speeds.append(0);continue}
            let a=points[i-1],b=points[i],c=points[i+1]
            let yaw=abs(angle(yawOf(c-b)-yawOf(b-a)))
            let rad=max(1.88,min(25,0.5*(distance(a,b)+distance(b,c))/max(0.01,yaw)))
            speeds.append(min(9.4,sqrt(lateral*rad)))
        }
        if !returning {
            for i in points.indices where stations[i]<17 {speeds[i]=min(speeds[i],3.8)}
        }
    }
    func at(_ s:Float)->V2 {
        for i in 1..<stations.count where stations[i]>=s {
            return lerp(points[i-1],points[i],sat((s-stations[i-1])/(stations[i]-stations[i-1])))
        }
        return points.last!
    }
    var remaining:Float {stations.last!-u}
    mutating func controls(_ run:Run)->Control {
        let p=run.pos,v=run.speed
        var c=Control(),best:Float = .infinity
        let prev=u
        for i in 1..<points.count where stations[i]>prev-2 && stations[i-1]<prev+7 {
            let a=points[i-1],b=points[i],t=nearestT(p,a,b)
            let d=distance_squared(p,lerp(a,b,t))
            if d<best {
                best=d
                u=mix(stations[i-1],stations[i],t)
            }
        }
        off=sqrt(best);high=max(off,high)
        let aim=at(u+1.204+max(v,0)*0.253)
        let r=clamp(dot(aim-p,right(run.direction))/max(0.02,distance_squared(p,aim)),-1,1)
        let grip:Float=6.55*(1-run.wet*0.24)
        let lock=min(Bicycle.fullLock,atan(grip*Bicycle.wheelbase/max(1,sq(v))))
        c.steer=clamp(atan(2*Bicycle.wheelbase*r)/lock,-1,1)
        var target:Float=9.53
        for i in stations.indices {
            let d=stations[i]-u
            if d < -1.3 || d>27 {continue}
            target=min(target,sqrt(sq(speeds[i])+max(0,d-0.68)*6.83))
        }
        if u<17 && distance(points[0],Redway.rack)<1 {target=min(target,4.2)}
        if remaining<0.49 || (remaining<0.8 && v<0.62) {c.brake=true;return c}
        let acc=(target-v)*3.4
        c.boost=acc>2.37 && target>6.4
        if acc < -0.86 {c.gas = -clamp(-acc/5.78,0.187,1)}
        else {c.gas=clamp((acc+0.24+v*v*0.026)/(c.boost ? 5.06:2.83),0,1)}
        return c
    }
    func done(_ run:Run)->Bool {remaining<0.92 && abs(run.speed)<0.06}
}
