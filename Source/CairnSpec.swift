import Foundation
import simd

/// The demonstrator uses the same parked-car record as the rest of the
/// fleet. These IDs sit below the range assigned to traffic that Jo takes.
enum CairnSix {
    static let ownedID=9796
    enum Demonstrator:Int,CaseIterable {
        case floor=9797,rooftop=9798
    }
    static let factoryColour=0x17576a
    static let registration="N623 CRN"

    static let width:Float=1.96
    static let length:Float=4.79
    static let height:Float=1.438
    static let eye=V3(0.388,1.163,-0.283)
    static let track:Float=0.795
    static let frontAxle:Float=1.405
    static let rearAxle:Float = -1.405
    static let tyreRadius:Float=0.345
    static let mirror=V3(0.973,0.993,0.614)
    static let wheelLock:Float=0.393
    static let door=(x:Float(0.942),back:Float(-0.58),hinge:Float(0.755),
                     top:Float(0.114),sill:Float(0.289),belt:Float(0.873),roof:Float(1.438))

    static let maximumSpeed:Float=69.5
    static let power:Float=17.8
    static let idle:Float=780
    static let limiter:Float=7350
    static let redline:[Float]=[0.235,0.395,0.584,0.779,0.990,1.171]
    static let upshifts:[Float]=[0.229,0.383,0.565,0.755,0.962,1.0]

    // The two small turbos come in progressively rather than stepping up
    // when the automatic changes gear. Demand already survives road-book
    // round trips in the gearbox. There is no separate boost timer.
    static func thrust(_ speed:Float,_ demand:Float)->Float {
        let response=ease(0.12,0.81,demand)
        let middle=ease(5,21,speed)*(1-0.56*ease(52,69,speed))
        return 0.92+response*(0.08+middle*0.075)
    }

}

struct WiperSweep {
    let base,up:V3
    let hubs:V2
    let start,arc,inner,outer:Float

    static let standard=WiperSweep(base:V3(0,-0.196,0.855),up:V3(0,0.8,-0.6),hubs:V2(-0.419,0.25),
                                   start:0.064,arc:1.658,inner:0.112,outer:0.61)
    static let cairn:WiperSweep={
        let door=CairnSix.door,eye=CairnSix.eye
        let pane=V3(0,door.roof-0.034-door.belt,door.top-door.hinge)
        return WiperSweep(base:V3(0,door.belt-eye.y,door.hinge-eye.z),up:unit(pane),
                          hubs:V2(0.03-eye.x,0.565-eye.x),start:0.054,arc:1.585,inner:0.100,outer:0.595)
    }()

    func angle(_ phase:Float)->Float {start+arc*(0.5-0.5*cos(2*pi*phase))}
    func point(_ hub:Float,_ theta:Float,_ radius:Float)->V3 {
        base+V3(hub-cos(theta)*radius,0,0)+up*(sin(theta)*radius)
    }
}
