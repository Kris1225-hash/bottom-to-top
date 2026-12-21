import Foundation
import simd

extension Run {
    var pillion:Pillion? {
        guard let ride,ride.atDoor,ride.carID==car?.id else {return nil}
        return Pillion(ride.skin,ride.seated)
    }
}

extension Pillion {
    // Skin numbers select the same rig on the apron and in the cabin.
    static let uniform:[Int:ArtPaint]={
        func ink(_ skin:Int,_ hair:Int,_ coat:Int,_ trim:Int)->ArtPaint {
            ArtPaint(skin:rgb(skin),hair:rgb(hair),coat:rgb(coat),trousers:rgb(0x293643),trim:rgb(trim),accent:rgb(trim))
        }
        return [7:ink(0x9c5c3d,0x262131,0xca9675,0xf58f22),
                9:ink(0x864228,0x271a24,0xc53333,0xffebcd),
                3:ink(0x814629,0x454544,0x234268,0xcd3234),
                18:ink(0xc88855,0x281f1c,0xb45434,0xf9d79a),
                38:ink(0xc4865c,0x342925,0xe9b441,0x375377),
                5:ink(0xe7ad8b,0xdacbb1,0x733548,0xe2352c)]
    }()
}

extension Mesh {
    func liftPeople(_ g:Game,_ eye:V2) {
        let s=g.visible,prior=t
        defer {t=prior}
        func person(_ i:Int,_ p:V2,_ yaw:Float,_ phase:Float=0,_ pace:Float=0) {
            let d=distance_squared(eye,p)
            guard d<sq(62),d>sq(0.45) else {return}
            let skin=Lift.line[i].skin
            guard let actor=ArtLibrary.shared?["walker"+String(skin%4),d<sq(24) ? 0:1] else {return}
            let poseAt=Basis(v3(p,g.catalog.contactY(p)+0.004),yaw)
            let glance=clamp(angle(yawOf(s.pos-p)-yaw),-0.49,0.49)
            pose(actor,poseAt,phase,pace,0,Pillion(skin,0).palette,s.clock,glance,nil,nil,false,nil,Portrait.local(skin),skin)
        }
        if let ride=s.ride,!ride.atDoor {
            let walk=ride.phase == .walking
            let stride=walk ? ride.metres:ride.pathLength-ride.metres
            let delta=walk ? ride.pathLength-ride.metres:ride.metres
            let finish=walk ? s.yaw+0.595:yawOf(s.pos-ride.path[0])
            var yaw=ride.walkYaw
            yaw+=angle(finish-yaw)*(1-ease(0.025,0.49,delta))
            let pace:Float=1.82*ease(0,0.38,min(delta,stride))
            person(ride.index,ride.point(ride.metres),yaw,Gait(1.82).advance(stride,1),pace)
        }
        if let bye=g.liftFarewell {person(bye.index,bye.p,bye.yaw)}
        guard s.pos.x > -3500 else {return}
        for i in Lift.line.indices {
            let a=Lift.line[i]
            guard let n=g.catalog.lookup[a.start] else {continue}
            let m=g.catalog.markers[n]
            if abs(eye.y-m.p.y)>71 || distance_squared(eye,m.p)>sq(69) {continue}
            let p=m.liftKerb,f=dir(m.yaw)
            guard s.liftOffered(i),g.liftFarewell?.index != i else {continue}
            let pole=p-right(f)*0.72-f*0.33
            t=Basis(v3(pole,g.catalog.contactY(pole)),m.yaw)
            box(V3(0,0,0),V3(0.54,0.056,0.39),rgb(0x293747),.rubber)
            box(V3(0,0,0),V3(0.045,1.73,0.062),rgb(0x5e7985),.metal)
            box(V3(0,1.43,0),V3(0.80,0.44,0.095),rgb(0x174553))
            box(V3(0,1.784,0.052),V3(0.78,0.06,0.025),rgb(mint),.glow)
            label("2 PIPS",V3(0,1.57,0.053),V2(0.679,0.143),0xfff2ce,0x174553)
            for side:Float in [-1,1] {box(V3(0.12*side,1.72,0),V3(0.126,0.12,0.124),rgb(lemon),.lamp)}
            t = .identity
            if let car=s.car,OBB(s.pos,V2(car.model.width,car.model.length),s.yaw).distanceTo(p)<0.37 {continue}
            if s.parked.contains(where:{distance_squared($0.p,p)<sq(5) && $0.box.distanceTo(p)<0.37}) {continue}
            if !s.driving && distance_squared(s.pos,p)<sq(0.48) {continue}
            person(i,p,m.yaw+0.64)
        }
    }
}

// Small arc of candidate positions prevents the camera entering a workshop
// when the player noses in. Fall back to the ordinary chase camera if needed.
func kerbView(_ c:Catalog,_ s:Run,_ ride:LiftRide)->Viewpoint? {
    guard let car=s.car else {return nil}
    let f=dir(s.yaw),side=right(f),d=DoorShape(car.model)
    let frame=Chassis.frame(c,s.pos,s.yaw,car.model,true)
    let aim=frame.at(V3(-d.x*0.73,0.94,(d.hinge+d.back)*0.5))
    let focus=ride.atDoor ? aim:lerp(aim,v3(ride.point(ride.metres),aim.y),0.39)
    for dz:Float in [-3.15,3.31,-1.18,0.38] {
        let foot=s.pos-side*4.76+f*dz
        guard c.clearForFoot(foot,0.19),c.clear(xz(aim),foot) else {continue}
        let eye=v3(foot,c.contactY(foot)+1.68)
        return Viewpoint(eye:eye,target:focus,fov:0.77)
    }
    return nil
}
