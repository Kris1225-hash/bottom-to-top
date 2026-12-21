import Foundation
import simd

// The sound, shifter and both displays use the same virtual gearbox.
// Ratios are fractions of the current car's top speed, including tuning.
struct MotorReading {
    let selection:Int
    let rpm:Float
    let limit:Float
    let cylinders:Float
    var indicator:String {selection<0 ? "R":selection==0 ? "N":String(selection)}
    var firing:Float {rpm*cylinders/120}
    static let upshifts:[Float]=[0.203,0.357,0.521,0.692,0.854,1.0]
    static func ratio(_ s:Run)->Float {
        guard let car=s.car else {return 0}
        return sat(abs(s.speed)/(car.model.maxSpeed*(s.tuning>0 ? 1.14:1)))
    }
    // Keep the higher gear when feathering the throttle. An upshift still
    // happens at the red line. The previous ratio is a hint, so a crash
    // can skip back through several gears, even in an older road book.
    static func forward(_ speed:Float,_ previous:Int?)->Int {
        let candidate=(upshifts.firstIndex(where:{speed<$0}) ?? 5)+1
        guard let gear=previous,gear==candidate+1,gear<=6,
              speed>upshifts[gear-2]*0.93 else {return candidate}
        return gear
    }
    init(_ s:Run) {
        let model=s.car?.model ?? .hatch
        let ceiling:[Float]=[6450,7580,4240,7210,5310,5630,6620,3330,2980]
        let count:[Float]=[4,6,4,4,4,8,6,6,6]
        cylinders=count[model.rawValue]
        limit=ceiling[model.rawValue]
        let idle:Float=model == .wren ? 655:model == .truck ? 685:model == .classic ? 740:865
        let speed=Self.ratio(s)
        let index=Self.forward(speed,s.gearHeld)-1
        let reversing=s.speed < -0.2225
        selection=reversing ? -1:s.mph==0 ? 0:index+1
        let fraction=reversing ? sat(abs(s.speed)/14.3):speed/Self.upshifts[index]
        rpm=mix(idle,limit,fraction)
    }
}

extension Game {
    // Along-road slopes are part of the handling. Use the bridge's own
    // deck where the road is above the water. A kerb step would give a
    // spurious impulse, so use the smooth road grade on the carriageway.
    func gravityAlong(_ p:V2,_ f:V2,_ dirt:Bool)->Float {
        let slope:Float
        if let (bridge,q) = world.span(p) {
            let along=2*dot(f,bridge.bow)
            slope=(bridge.height(q.y-along)-bridge.height(q.y+along))*0.25
        } else if dirt {
            slope=(catalog.groundMesh(p+f*2)-catalog.groundMesh(p-f*2))*0.25
        } else {slope=gradeSlope(p.y)*f.y}
        let bounded=clamp(slope,-0.26,0.26)
        return -9.81*bounded/sqrt(1+bounded*bounded)
    }
}
