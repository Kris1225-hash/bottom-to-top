import Foundation
import simd

extension Run {
    func buyer(_ number:Int)->Pillion? {
        guard let d=demo,d.real,d.taking==number,d.stage != .settle else {return nil}
        if d.passenger || (d.letOut && d.riding>0) {
            return Pillion(24,d.riding,imogen:true)
        }
        return nil
    }
    var pillion:Pillion? {
        if let id=car?.id,let last=buyer(id) {return last}
        if car?.id==PennyBank.car,let b=penny,b.money==false,b.stage == .driving {
            return Pillion(17,1,win:true)
        }
        guard let ride,ride.atDoor,ride.carID==car?.id else {return nil}
        return Pillion(ride.skin,ride.seated)
    }
}

extension Pillion {
    // Skin numbers select the same rig on the apron and in the cabin.
    static let uniform:[Int:ArtPaint]={
        func ink(_ skin:Int,_ hair:Int,_ coat:Int,_ pants:Int,_ trim:Int)->ArtPaint {
            ArtPaint(skin:rgb(skin),hair:rgb(hair),coat:rgb(coat),trousers:rgb(pants),trim:rgb(trim),accent:rgb(trim))
        }
        return [7:ink(0x9c5c3d,0x262131,0xca9675,0x857653,0x536947),
                9:ink(0x864228,0x271a24,0xc53333,0xa73c3a,0xffebcd),
                3:ink(0x814629,0x454544,0x234268,0x667991,0xcd3234),
                18:ink(0xc88855,0x281f1c,0xc8936c,0x796852,0xf9d79a),
                38:ink(0xc4865c,0x342925,0xe9b441,0x667e8c,0x375377),
                5:ink(0xe7ad8b,0xdacbb1,0x733548,0x96848a,0xe2352c)]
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
            let rider=Pillion(skin,0)
            guard let actor=ArtLibrary.shared?[rider.walker,d<sq(19) ? 0:1] else {return}
            let poseAt=Basis(v3(p,g.catalog.contactY(p)+0.004),yaw)
            let glance=clamp(angle(yawOf(s.pos-p)-yaw),-0.49,0.49)
            rider.walk(self,actor,poseAt,phase,pace,s.clock,glance)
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
    let frame=Chassis.frame(c,s.pos,s.yaw,car.model,true,s.storey)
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

// The bomber has a short hem and no satchel to trap between a rider and the
// backrest. The uniform coat and Mags's scarf use the longer tailored rig.
extension Pillion {
    var walker:String {skin==3 || skin==5 ? "walker1":"walker2"}

    func walk(_ mesh:Mesh,_ model:ArtModel,_ base:Basis,_ phase:Float,_ pace:Float,
              _ time:Float,_ glance:Float) {
        let gait=Gait(pace)
        let paint=palette
        func leg(_ k:String,_ phase:Float,_ sign:Float)->LegTarget {
            LegTarget(model[joint:"thigh"+k].pivot,model[joint:"shin"+k].pivot,
                      model[joint:"shoe"+k].pivot,gait,phase,0,sign)
        }
        let l=leg("L",phase,-1),r=leg("R",phase+pi,1)
        let drop=max(0.013*gait.moving,l.minDrop,r.minDrop)
        let pelvis=base.moved(-up*drop)
        let quiet=1-gait.moving,breathe=sin(time*1.67+Float(skin%11))
        let shift=sin(time*0.82+Float(skin))
        let swing=sin(phase)*gait.moving
        let spine=model[joint:"torso"],head=model[joint:"head"]
        let chest=pelvis.moved(spine.pivot,swing*0.11+shift*0.042*quiet,
                               -0.037-breathe*0.012,shift*0.034*quiet)
        mesh.drawPart(model[joint:"body"],pelvis,paint)
        mesh.drawPart(spine,chest,paint)
        clothing(mesh,chest)
        let neck=chest.moved(head.pivot-spine.pivot,glance+0.12*shift*quiet-0.1*swing,
                             0.03+breathe*0.02*quiet)
        headwear(mesh,head,neck,paint,time)
        for sign:Float in [-1,1] {
            let k=sign<0 ? "L":"R"
            let leg=sign<0 ? l:r
            let (one,two,shoe)=leg.solve(pelvis,drop)
            mesh.drawPart(model[joint:"thigh"+k],one,paint)
            mesh.drawPart(model[joint:"shin"+k],two,paint)
            mesh.drawPart(model[joint:"shoe"+k],shoe,paint)
            let arm=model[joint:"arm"+k],lower=model[joint:"forearm"+k]
            // One hand rests near a jacket pocket while waiting for the car.
            let pocket=(skin.isMultiple(of:2) ? sign<0:sign>0) ? quiet:0
            let upper=chest.moved(arm.pivot-spine.pivot,0,-sign*swing*0.51-0.10-pocket*0.16,
                                  sign*(0.045+0.041*quiet))
            let fore=upper.moved(lower.pivot-arm.pivot,0,0.19+gait.moving*0.18+pocket*(0.59+0.07*shift))
            mesh.drawPart(arm,upper,paint)
            mesh.drawPart(lower,fore,paint)
            sleeveDetail(mesh,upper,sign)
        }
    }

    private func detailed(_ mesh:Mesh,_ basis:Basis)->Bool {
        mesh.eyeForPortraits.map{distance_squared($0,basis.p)<sq(14)} ?? false
    }

    // The curly portrait has complete hair and ears underneath its headphone
    // band. Remove only the two fixed paint batches, once for both haircuts.
    private static let curls:ArtPart?={
        guard let head=ArtLibrary.shared?[Portrait.mix.rawValue,0]?[joint:"head"] else {return nil}
        let headphones=[rgb(0x398d8a),rgb(0x2a6a68)]
        return ArtPart(name:head.name,pivot:head.pivot,pieces:head.pieces.filter {
            $0.channel != 0 || !headphones.contains($0.color)
        })
    }()

    func headwear(_ mesh:Mesh,_ fallback:ArtPart,_ neck:Basis,_ paint:ArtPaint,_ time:Float) {
        let close=detailed(mesh,neck)
        let face:Portrait
        switch skin {
        case 7,9:face = .mix
        case 3,5:face = .satchel
        default:face = .town
        }
        if close,let model=ArtLibrary.shared?[face.rawValue,0] {
            var ink=face.colours(paint)
            ink.trim=ink.hair*0.86+V3(0.10,0.072,0.05)
            let bare=face == .mix ? Self.curls:nil
            mesh.drawPart(bare ?? model[joint:"head"],neck,ink)
            mesh.drawPart(model[joint:face.blinking(time,skin) ? "closed":"eyes"],neck,ink)
        } else {
            let plain=ArtLibrary.shared?["walker3",1]?[joint:"head"] ?? fallback
            mesh.drawPart(plain,neck,paint)
        }
        let saved=mesh.t
        defer {mesh.t=saved}
        // Coordinates here are offsets from the neck joint.
        mesh.t=neck
        let gold=rgb(0xd9ab55),hair=paint.hair
        let n=close ? 14:7
        switch skin {
        case 7,9:
            // Looser curls fall behind the ears. Kit wears the peak over the
            // curls; Maz's pin sits on the temple visible from the driver's seat.
            if close {
                for i in 0..<9 {
                    let a=0.90+Float(i)*0.555
                    let h=0.130+0.020*sin(Float(i)*2.7)
                    mesh.crown(V3(sin(a)*0.090,h,cos(a)*0.087-0.014),
                               V3(0.034,0.047,0.033),hair*(i%3==0 ? 1.32:0.92),6,.matte)
                }
            }
            if skin==9 {
                let cream=rgb(0xffedcf)
                mesh.t=neck.scaled(V3(1,1,1.10))
                mesh.cylinder(V3(0,0.190,-0.009),0.108,0.030,cream,n,.matte)
                mesh.t=neck.moved(V3(0,0.178,0.112),0,-0.12).scaled(V3(1.34,1,1))
                mesh.cylinder(.zero,0.082,0.012,cream,n,.matte)
            } else {
                let pin=neck.moved(V3(0.101,0.194,0.031),1.08)
                mesh.t=pin
                for i in 0..<5 {
                    let a=tau*Float(i)/5
                    mesh.t=pin.moved(.zero,0,0,a)
                    mesh.crown(V3(0,0.027,0),V3(0.018,0.032,0.011),
                               i.isMultiple(of:2) ? rgb(0xfa7f18):rgb(0xffac28),5,.matte)
                }
                mesh.t=pin
                mesh.crown(V3(0,0,0.013),V3(repeating:0.015),rgb(0xffcf45),6,.matte)
            }
        case 3,38:
            let cap=rgb(skin==3 ? 0x263849:0x345875)
            mesh.t=neck.scaled(V3(1,1,1.12))
            mesh.cylinder(V3(0,0.188,-0.006),0.105,0.049,cap,n,.matte)
            mesh.cylinder(V3(0,0.228,-0.008),skin==3 ? 0.121:0.103,0.043,cap*1.17,n,.matte,top:skin==3 ? 0.118:0.082)
            mesh.cylinder(V3(0,0.257,-0.009),skin==3 ? 0.118:0.082,0.027,cap*1.08,n,.matte,top:0.049)
            if skin==3 {
                mesh.cylinder(V3(0,0.185,-0.006),0.108,0.009,gold,n,.metal)
                mesh.t=neck.moved(V3(0,0.168,0.103),0,-0.15).scaled(V3(1.32,1,1))
                mesh.cylinder(.zero,0.073,0.012,rgb(0x252621),n,.rubber)
                mesh.t=neck
                mesh.crown(V3(0,0.222,0.119),V3(0.017,0.020,0.007),gold,7,.metal)
            } else if close {
                for i in 0..<17 {
                    let a=tau*Float(i)/17
                    let q=v3(dir(a)*0.106+V2(0,-0.006),0.167)
                    mesh.beam(q,q+up*0.040,0.005,cap*1.23)
                }
            }
        case 18:
            for s:Float in [-1,1] {
                mesh.beam(V3(s*0.001,0.082,0.095),V3(s*0.032,0.075,0.087),0.021,hair)
                mesh.beam(V3(s*0.032,0.075,0.087),V3(s*0.052,0.062,0.072),0.016,hair)
                mesh.crown(V3(s*0.084,0.129,-0.020),V3(0.017,0.048,0.047),rgb(0x928b7a),6,.matte)
            }
        case 5:
            for s:Float in [-1,1] {
                mesh.t=neck.moved(V3(s*0.081,0.158,-0.010),0,-0.28,s*0.18)
                mesh.crown(.zero,V3(0.025,0.074,0.064),hair,7,.matte)
            }
            mesh.t=neck.moved(V3(0.016,0.237,0.043),0,0.25,-0.72)
            mesh.crown(.zero,V3(0.034,0.091,0.055),rgb(0xe4d5b7),8,.matte)
        default:break
        }
        if close && [3,5,7,9].contains(skin) {
            mesh.t=neck
            for s:Float in [-1,1] {
                let centre=V3(s*0.089,0.075,0.002)
                for i in 0..<8 {
                    func point(_ j:Int)->V3 {
                        let a=Float(j)*tau/8
                        return centre+V3(s*0.003*cos(a),0.020*cos(a),0.012*sin(a))
                    }
                    mesh.beam(point(i),point(i+1),0.004,gold,.metal)
                }
            }
        }
    }

    func clothing(_ mesh:Mesh,_ chest:Basis) {
        guard detailed(mesh,chest) else {return}
        let saved=mesh.t
        defer {mesh.t=saved}
        mesh.t=chest
        switch skin {
        case 7:
            let green=rgb(0x586440)
            mesh.box(V3(0,0.223,0.135),V3(0.225,0.235,0.019),green)
            for side:Float in [-1,1] {
                mesh.beam(V3(side*0.102,0.507,0.057),V3(side*0.095,0.331,0.138),0.032,green,.matte,0.013)
            }
            mesh.box(V3(0.036,0.226,0.151),V3(0.089,0.053,0.010),green*0.83)
        case 3:
            mesh.beam(V3(-0.063,0.496,0.080),V3(0,0.420,0.135),0.049,rgb(0xf1e8d6),.matte,0.013)
            mesh.beam(V3(0.063,0.496,0.080),V3(0,0.420,0.135),0.049,rgb(0xf1e8d6),.matte,0.013)
            mesh.beam(V3(0,0.442,0.144),V3(0,0.243,0.159),0.047,rgb(0xb73637),.matte,0.013)
            mesh.box(V3(0.113,0.369,0.124),V3(0.059,0.022,0.011),rgb(0xd9bb72),.metal)
        case 18:
            let red=rgb(0x93453a),cream=rgb(0xeacc97)
            for y:Float in [0.13,0.22,0.31,0.40] {
                mesh.box(V3(0,y,0.134),V3(0.294,0.027,0.011),red)
            }
            for x:Float in [-0.123,-0.034,0.067] {
                mesh.box(V3(x,0.263,0.142),V3(0.017,0.338,0.010),cream)
            }
        case 5:
            mesh.t=chest.scaled(V3(1.19,1,1))
            mesh.cylinder(V3(0,0.464,-0.003),0.112,0.100,rgb(0xb93641),12,.matte,top:0.095)
            mesh.t=chest.moved(V3(0.038,0.395,0.136),0,-0.08,0.27)
            mesh.box(.zero,V3(0.086,0.178,0.026),rgb(0xbd4048))
        default:break
        }
    }

    func sleeveDetail(_ mesh:Mesh,_ upper:Basis,_ side:Float) {
        guard skin==9,detailed(mesh,upper) else {return}
        let saved=mesh.t
        defer {mesh.t=saved}
        mesh.t=upper
        for z:Float in [-0.022,0.013] {
            mesh.beam(V3(side*0.005,0.012,z),V3(side*0.056,-0.075,z),0.014,rgb(0xffe7c7))
            mesh.beam(V3(side*0.056,-0.075,z),V3(side*0.066,-0.251,z),0.014,rgb(0xffe7c7))
        }
    }
}
