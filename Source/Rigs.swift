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
        t = .identity
    }
}
