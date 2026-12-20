import Foundation
import simd

// The sprung shell rocks around the roll centre. The axles stay on the
// carriageway, even under emergency braking or on a cambered roundabout.
struct Chassis {
    let road:Basis
    let shell:Basis
    let steer:Float
    let travel:Float

    init(_ road:Basis, _ movement:V2, _ steer:Float, _ travel:Float) {
        self.road=road
        self.steer=steer
        self.travel=travel
        if movement == .zero {shell=road}
        else {
            let centre=V3(0,0.43,0)
            shell=road.moved(centre,0,movement.x*0.69,movement.y*0.72).moved(-centre)
        }
    }

    func wheel(_ pivot:V3,front:Bool)->Basis {
        // Turn the inner front wheel more sharply. Both wheels share
        // the turn centre in the horizontal plane (Ackermann steering).
        let angle=steer*0.41
        let yaw=front ? atan2(tan(angle),1-tan(angle)*pivot.x/max(1.6,pivot.z*2)):0
        let pitch = -travel/max(0.20,pivot.y)
        return road.moved(pivot,yaw,pitch)
    }
}

extension Vehicle {
    var asset:String {
        switch self {
        case .hatch:return "hatch"
        case .coupe:return "coupe"
        case .van:return "van"
        case .rally:return "rally"
        case .taxi:return "taxi"
        case .classic:return "classic"
        case .patrol:return "patrol"
        case .truck:return "truck"
        }
    }
    var registration:String {
        ["BT 06 TOP","MR 52 SKY","KM 83 VAN","NH 19 RX","TX 67 CAB","KR 71 SUN","BL 06 LUE","TR 52 UK"][rawValue]
    }
}
extension Mesh {
    func bodywork(_ vehicle:Vehicle,_ model:ArtModel,_ rig:Chassis,_ tint:ArtPaint,_ detail:Int) {
        for part in model.parts {
            switch part.name {
            case "frontL","frontR":drawPart(part,rig.wheel(part.pivot,front:true),tint)
            case "rearL","rearR":drawPart(part,rig.wheel(part.pivot,front:false),tint)
            default:drawPart(part,rig.shell.moved(part.pivot),tint)
            }
        }
        if detail==0 {
            t=rig.shell
            for plate in model.plates {
                label(vehicle.registration,plate.center,plate.size,0x141919,0,back:plate.back)
            }
        }
        t = .identity
    }
}

// All three joints are measured in the artist's rest pose. Targets are
// expressed in the vertical plane of the hip, relative to the ground.
struct LegTarget {
    let thigh,knee,foot:V3
    let advance,rise,toe:Float
    let upper,lower:Float
    let minDrop:Float

    init(_ hip:V3,_ knee:V3,_ ankle:V3,_ gait:Gait,_ phase:Float,_ airborne:Float,_ side:Float) {
        thigh=hip;self.knee=knee;foot=ankle
        upper=length(V2(knee.y-hip.y,knee.z-hip.z))
        lower=length(V2(ankle.y-knee.y,ankle.z-knee.z))
        let plant=mix(0.51,0.205,gait.run)
        let u=phase/tau-floor(phase/tau)
        let swing=sat((u-plant*0.5)/(1-plant))
        // Linear during stance. Match velocity at both ends of the
        // swing curve to keep the ankle from snapping at toe-off.
        let stride=gait.stride*gait.moving
        let offset=stride*(ease(0,1,swing)-u)
        let lift=max(0,sin(pi*swing))
        advance=mix(offset,side*0.27,airborne)
        rise=mix((0.085+0.22*gait.run)*lift*lift*gait.moving,0.26+side*0.04,airborne)
        toe=mix(-lift*lift*(1-swing)*(0.39+gait.run*0.73)*gait.moving,-0.22+0.27*side,airborne)
        let reach=upper+lower-0.002
        let dz=advance+ankle.z-hip.z
        minDrop=hip.y-ankle.y-rise-sqrt(max(0,sq(reach)-sq(dz)))
    }

    func solve(_ root:Basis,_ drop:Float)->(Basis,Basis,Basis) {
        let dz=advance+foot.z-thigh.z
        let dy=thigh.y-foot.y-rise-drop
        let d=clamp(length(V2(dy,dz)),abs(upper-lower)+0.001,upper+lower)
        let axis=atan2(dz,dy)
        let a=acos(clamp((sq(upper)+sq(d)-sq(lower))/(2*upper*d),-1,1))
        let b=acos(clamp((sq(lower)+sq(d)-sq(upper))/(2*lower*d),-1,1))
        let hip=axis+a-atan2(knee.z-thigh.z,thigh.y-knee.y)
        let shin=axis-b-atan2(foot.z-knee.z,knee.y-foot.y)
        let one=root.moved(thigh,0,hip)
        let two=one.moved(knee-thigh,0,shin-hip)
        return (one,two,two.moved(foot-knee,0,toe-shin))
    }
}
extension ArtModel {
    subscript(joint name:String)->ArtPart {
        // Each rigid character is checked against the same named skeleton
        // in ArtLibrary before it can reach the animation path.
        parts.first{$0.name==name}!
    }
}
extension Mesh {
    func pose(_ model:ArtModel,_ origin:Basis,_ phase:Float,_ speed:Float,_ jump:Float,_ paint:ArtPaint,_ time:Float) {
        let gait=Gait(speed),air=ease(0,0.47,jump)
        let run=gait.run,motion=gait.moving
        let left=LegTarget(model[joint:"thighL"].pivot,model[joint:"shinL"].pivot,model[joint:"shoeL"].pivot,gait,phase,air,-1)
        let right=LegTarget(model[joint:"thighR"].pivot,model[joint:"shinR"].pivot,model[joint:"shoeR"].pivot,gait,phase+pi,air,1)
        let weight=(0.019+0.028*run)*motion
        let drop=max(0,left.minDrop,right.minDrop,weight*(1-air))
        let root=origin.moved(V3(0.025*cos(phase)*motion*(1-air),-drop,0))
        let body=model[joint:"body"]
        drawPart(body,root.moved(body.pivot),paint)
        let spine=model[joint:"torso"],head=model[joint:"head"]
        let breathing=sin(time*1.91+origin.p.x)*(1-motion)
        let turn=sin(phase)*motion*(1-air)
        let lean=0.034+0.19*run+air*0.12+breathing*0.012
        let chest=root.moved(spine.pivot,turn*0.145,-lean,0.053*motion*cos(phase))
        drawPart(spine,chest,paint)
        drawPart(head,chest.moved(head.pivot-spine.pivot,-turn*0.118+breathing*0.059,lean*0.78),paint)
        for s:Float in [-1,1] {
            let l=s<0
            let (a,b,c)=(l ? left:right).solve(root,drop)
            drawPart(model[joint:l ? "thighL":"thighR"],a,paint)
            drawPart(model[joint:l ? "shinL":"shinR"],b,paint)
            drawPart(model[joint:l ? "shoeL":"shoeR"],c,paint)
            let arm=model[joint:l ? "armL":"armR"],sleeve=model[joint:l ? "forearmL":"forearmR"]
            let swing = -s*turn*(0.44+0.46*run)
            let shoulder=chest.moved(arm.pivot-spine.pivot,0,swing-0.12-run*0.23+air*0.37,s*(0.035+air*0.75))
            let elbow=shoulder.moved(sleeve.pivot-arm.pivot,0,0.185+0.17*motion+0.90*run+0.39*air)
            drawPart(arm,shoulder,paint)
            drawPart(sleeve,elbow,paint)
        }
    }
}
