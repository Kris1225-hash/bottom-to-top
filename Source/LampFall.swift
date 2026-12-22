import Foundation
import simd

extension MiltonLamp {
    // Surveyed national-grid coordinates rounded to centimetres. Identity
    // survives tile changes and inserting another lamp along the next road.
    var poleID:Int {(Int((p.x*100).rounded()) << 24) | Int((p.y*100).rounded())}

    static func validPoleID(_ id:Int)->Bool {
        guard id>0 else {return false}
        let x=Float(id >> 24)/100,z=Float(id & 0x00ff_ffff)/100
        return MiltonBoulevards.bounds.distanceTo(V2(x,z))<2
    }
}

struct LampFall:Codable,Equatable {
    let start:Float
    let yaw:Float
    let stop:Float

    static let drop:Float=0.92
    static let repairDelay:Float=240
    static let quietAfter:Float=1.94
    static let hingeY:Float=0.17
    static let limit:Float=1.553
    static let maxSaved=32

    func valid(at clock:Float)->Bool {
        start.isFinite && start>=0 && start<=clock && yaw.isFinite && abs(yaw)<=pi &&
        stop.isFinite && (0.025...Self.limit).contains(stop)
    }

    func tilt(_ time:Float)->Float {
        let age=max(0,time-start)
        let drop=Self.drop
        if age<drop {
            let t=age/drop
            return stop*t*(0.13+t*0.87)
        }
        let rebound=age-drop
        if age>=Self.quietAfter {return stop}
        let spring=abs(sin(rebound*13.2))*exp(-rebound*5.7)
        let fade=1-ease(0.68,Self.quietAfter-drop,rebound)
        return stop*(1-0.095*spring*fade)
    }

    func falling(_ time:Float)->Bool {time-start<Self.quietAfter}

    func pose(_ lamp:MiltonLamp,_ y:Float,_ time:Float)->LampHinge {
        LampHinge(lamp,y,yaw:yaw,tilt:tilt(time))
    }
}

struct LampHinge {
    let pivot:V3
    let turn:simd_quatf
    let yaw:Float

    init(_ lamp:MiltonLamp,_ y:Float,yaw fallYaw:Float,tilt:Float) {
        yaw=lamp.yaw
        pivot=v3(lamp.p,y+LampFall.hingeY)
        turn=simd_quatf(angle:tilt,axis:v3(right(dir(fallYaw))))
    }

    func at(_ p:V3)->V3 {
        let f=dir(yaw)
        let q=v3(right(f)*p.x+f*p.z,p.y-LampFall.hingeY)
        return pivot+turn.act(q)
    }
}

struct LampStrike {
    let id:Int
    let normal:V2
    let speed:Float

    static let minimum:Float=6.8
}

// Captures the same circular bumper probes that push on buildings and
// verges. Report the strongest actual narrow-phase compression only.
struct LampContact {
    let absent:[Int:LampFall]?
    var velocity:V2?=nil
    var strike:LampStrike?

    mutating func touched(_ id:Int,_ push:V2) {
        guard let velocity,length_squared(push)>0.0000004 else {return}
        let normal=unit(push),closing = -dot(velocity,normal)
        if closing>=LampStrike.minimum && closing>(strike?.speed ?? -1) {
            strike=LampStrike(id:id,normal:normal,speed:closing)
        }
    }
}
