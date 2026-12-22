import Foundation
import simd

// Each passenger has a coat, a reserved seat and a particular train
// entrance. All phase changes are sampled on the saved service clock.
struct RiderPose {
    var feet:Basis
    var pace:Float=0
    var phase:Float=0
    var sit:Float=0
    var tap:Float=0
    var saloon=false
    var platform=false
    var train=false
}
private struct StepLine {
    let now:Float
    var at:Float
    var p:V3
    var yaw:Float
    var length:Float=0
    var sample:RiderPose
    init(_ t:Float,_ start:Float,_ base:V3,_ facing:Float) {
        now=t;at=start;p=base;yaw=facing
        sample=RiderPose(feet:Basis(base,facing))
    }
    mutating func to(_ end:Float,_ q:V3,_ facing:Float) {
        if now<at {return}
        let dt=end-at,u=sat((now-at)/dt),metres=distance(p,q)
        let target=yaw+angle(facing-yaw)*ease(0,1,u)
        let speed=now>end ? 0:metres/dt
        sample=RiderPose(feet:Basis(lerp(p,q,u),target),pace:speed,phase:length+u*metres)
        length+=metres;at=end;p=q;yaw=facing
    }
}

extension BusShift {
    func scale(_ i:Int)->Float {0.953+Float(Self.coats[i]%5)*0.017}
    func riding(_ i:Int,_ shell:Basis)->RiderPose {
        let q=WrenCab.passengers[Self.seats[i]]+up*((1-scale(i))*0.44)
        return RiderPose(feet:shell.moved(q),sit:1,saloon:true)
    }
    // The same aisle, stairs and turning space are used in both directions.
    // t is zero at the fare reader. Reverse it for the walk to the doors.
    func aisle(_ i:Int,_ shell:Basis,_ t:Float,_ out:Bool)->RiderPose {
        let seat=WrenCab.passengers[Self.seats[i]]
        let end=aisleTime(i)
        if t>=end {return riding(i,shell)}
        let across:Float=out ? -pi/2:pi/2
        let along:Float=out ? 0:pi
        let into=sign(seat.x)*(out ? -pi/2:pi/2)
        let step:Float=seat.y>0.7 ? 0.582:0.189
        let z=seat.z+step
        let nose=V3(-0.55,WrenCab.floor,2.563)
        var line=StepLine(t,0,nose,across)
        line.to(0.093,nose,across)
        line.to(0.384,V3(-0.088,WrenCab.floor,2.358),across*0.38+along*0.62)
        line.to(0.613,V3(-0.018,WrenCab.floor,1.933),along)
        line.to(end-0.574,V3(0,WrenCab.floor,z),along)
        line.to(end-0.273,V3(seat.x*0.734,WrenCab.floor,z),into)
        line.to(end,V3(seat.x,WrenCab.floor,seat.z),0)
        var pose=line.sample
        let deep=seat.y>0.7
        let landing=ease(end-(deep ? 0.658:0.417),end-0.035,t)
        let stage=pose.feet.p.z
        if deep {
            pose.feet.p.y+=0.226*ease(-1.11,-1.33,stage)+0.225*ease(-1.43,-1.672,stage)
        }
        // Dip at the upper step, then pivot into the rear bench. The head
        // rails stand below the ceiling at the sides of the aisle.
        let settle=deep ? max(landing,0.43*ease(-1.077,-1.658,stage)):landing
        pose.feet.p.y+=(1-scale(i))*0.44*settle
        pose.feet=shell.applied(to:pose.feet)
        pose.phase+=0.76
        pose.sit=settle
        pose.pace*=1-settle
        pose.saloon=true
        if !out {pose.tap=1-ease(0.049,0.269,t)}
        return pose
    }
    func entering(_ i:Int,_ c:Catalog,_ shell:Basis)->RiderPose {
        let stand=c.steel.stops[stop]
        let yaw=stand.yaw
        let rank=i-aboard
        let t=(dwell ?? 0)-scanTime(i)
        if t>=0 {return aisle(i,shell,t,false)}
        let q=stand.point(-1.532,2.35-0.878*Float(rank))
        func foot(_ p:V2)->V3 {v3(p,c.contactY(p)+0.006)}
        let door=shell.at(WrenCab.threshold)
        let waiting=foot(q)
        let facing=yaw+0.95-Float(rank)*0.29
        if dwell==nil {return RiderPose(feet:Basis(waiting,facing))}
        let head=foot(stand.point(-1.475,stand.local(xz(door)).y))
        let side=yawOf(xz(shell.x))
        var line=StepLine(t,-scanTime(i)+0.12,waiting,facing)
        line.to(-1.138,head,side)
        let across=foot(xz(door-shell.x*0.38))
        line.to(-0.697,across,side)
        line.to(-0.409,door,side)
        line.to(-0.126,shell.at(V3(-0.55,WrenCab.floor,2.563)),side)
        var result=line.sample
        result.tap=ease(-0.394,-0.053,t)
        result.saloon=t > -0.395
        // Align the stride to the kerb crossing for a seamless handover.
        let length=distance(waiting,head)+distance(head,across)+distance(across,door)+0.605
        result.phase+=0.76-length
        return result
    }
    func trainPlace(_ i:Int)->V2 {
        let door=trainDoor(i)
        let rank=((i+1)..<total).filter{trainDoor($0)==door}.count
        // Three standing bays per vestibule. Keep the two grab poles clear.
        return V2(door+(rank==1 ? 0.295:-0.295),SteelEnd.track+[Float(0.883),0.139,-0.252][rank])
    }
    func inTrain(_ i:Int)->RiderPose {
        let p=trainPlace(i)
        return RiderPose(feet:Basis(v3(p,SteelEnd.deck),pi+(p.x-trainDoor(i))*0.71),train:true)
    }
    func leaving(_ i:Int,_ c:Catalog,_ shell:Basis,_ age:Float)->RiderPose {
        let t=age-exitTime(i),end=trainTime(i)-exitTime(i)
        if t>=end {return inTrain(i)}
        if t < -0.68 {return aisle(i,shell,-t-0.68,true)}
        let s=c.steel.terminal,d=s.forward
        let door=shell.at(WrenCab.threshold),side=yawOf(-xz(shell.x))
        func foot(_ p:V2)->V3 {v3(p,c.contactY(p)+0.006)}
        let p=trainPlace(i),at=trainDoor(i)
        var line=StepLine(t,-0.68,shell.at(V3(-0.55,WrenCab.floor,2.563)),side)
        line.to(0,door,side)
        line.to(0.296,foot(xz(door-shell.x*0.391)),side)
        line.to(0.848,foot(s.point(-1.583,s.local(xz(door)).y+0.252)),yawOf(d))
        line.to(2.205,foot(s.point(-1.584,5.724)),s.yaw-0.47)
        line.to(2.867,foot(SteelEnd.entrance),-pi/2)
        line.to(5.853,foot(V2(4781.02,13958.18)),-0.937)
        line.to(6.714,foot(V2(4780.61,13960.65)),-pi/2)
        line.to(end-3.662,V3(at+0.273,SteelEnd.deck,13960.65),-0.79)
        line.to(end-3.18,V3(at-0.286,SteelEnd.deck,13961.23),0)
        line.to(end-1.81,V3(at-0.286,SteelEnd.deck,SteelEnd.platform+0.18),0)
        line.to(end-0.54,V3(at-0.286,SteelEnd.deck,p.y),p.x>at ? pi/2:-pi/2)
        line.to(end,v3(p,SteelEnd.deck),pi+(p.x-at)*0.71)
        var result=line.sample
        result.saloon=t<0
        result.platform=t>5.85
        result.train=t>end-1.81
        return result
    }
    func rider(_ i:Int,_ c:Catalog,_ shell:Basis)->RiderPose? {
        if final,let elapsed=walk ?? dwell {return leaving(i,c,shell,elapsed)}
        if i<aboard {return riding(i,shell)}
        if passengers.contains(i) {return entering(i,c,shell)}
        return nil
    }
}

extension Mesh {
    func lateShift(_ s:Run,_ c:Catalog,_ eye:V2,_ tilt:V2,_ cockpit:Bool) {
        let trip:BusShift,shell:Basis,departing:Bool
        if let current=s.shift,let job=s.job {
            trip=current;departing=false
            let at:V2,yaw:Float
            if s.driving {at=s.pos;yaw=s.yaw}
            else if let bus=s.parked.first(where:{$0.id==job.carID}) {at=bus.p;yaw=bus.yaw}
            else {return}
            let chassis=Chassis.frame(c,at,yaw,.wren,true)
            shell=Chassis(chassis,s.driving ? tilt:.zero,0,0).shell
        } else if let age=s.railAge,age<1.14,let east=s.railViaWicker,SteelEnd.near(eye,55) {
            trip=BusShift(east:east);shell = .identity;departing=true
        } else {return}
        for i in 0..<trip.total {
            guard let pose=departing ? trip.inTrain(i):trip.rider(i,c,shell) else {continue}
            let d=distance_squared(eye,xz(pose.feet.p))
            if pose.saloon {
                if d>sq(32) {continue}
                // Keep the rider visible after the beep, until they pass
                // behind the driving position and its side window.
                if cockpit && (pose.sit>0 || shell.localPoint(pose.feet.p).z<1.42) {continue}
            }
            if d>sq(92) {continue}
            let skin=BusShift.coats[i],scale=trip.scale(i)
            let phase=Gait(1.85).advance(pose.phase,scale)+Float(i)
            let glance=Float(0.21)*sin(s.clock*0.86+Float(i*13))*(1-ease(0,0.8,pose.pace))
            human(pose.feet.p,0,phase,pose.pace,skin,scale,detail:d<sq(17),time:s.clock,deck:pose.feet,
                  glance:glance,seated:pose.sit>0,busSeat:BusShift.seats[i],sit:pose.sit,tap:pose.tap)
        }
    }
}

extension Camera {
    func busStopView(_ c:Catalog,_ s:Run,_ trip:BusShift)->Viewpoint {
        let stop=c.steel.stops[trip.stop]
        let stage=Chassis.frame(c,s.pos,s.yaw,.wren,true,s.storey)
        // Look down the pavement from just beyond the flag, between the
        // posts and the shelter. Stay clear of both the queue and the road.
        let from=stop.point(-2.68,6.06)
        let eye=v3(from,c.contactY(from)+(trip.final ? 2.25:1.84))
        let target=stage.at(V3(-1.653,1.297,2.402))
        return Viewpoint(eye:eye,target:target,fov:trip.final ? 0.871:0.788)
    }
}
