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
    // The last two gears are overdrives. Redline in top would need a
    // longer road and more power than any of these engines actually has.
    static let redline:[Float]=[0.207,0.363,0.541,0.766,1.005,1.262]
    static let upshifts:[Float]=[0.203,0.357,0.521,0.692,0.854,1.0]
    static func ratio(_ s:Run)->Float {
        guard let car=s.car else {return 0}
        return sat(abs(s.speed)/(car.model.maxSpeed*(s.tuning>0 ? 1.14:1)))
    }
    static func shifts(_ model:Vehicle)->[Float] {model == .cairn ? CairnSix.upshifts:upshifts}
    static func forward(_ speed:Float,_ load:Float,model:Vehicle = .hatch)->Int {
        let upshifts=shifts(model)
        let point=mix(0.51,1,ease(0.32,0.91,load))
        for i in 0..<5 where speed<point*upshifts[i] {return i+1}
        return 6
    }
    init(_ s:Run) {
        let model=s.car?.model ?? .hatch
        let ceiling:[Float]=[6450,7580,4240,7210,5310,5630,6620,3330,2980,CairnSix.limiter]
        let count:[Float]=[4,6,4,4,4,8,6,6,6,6]
        cylinders=count[model.rawValue]
        limit=ceiling[model.rawValue]
        let idle:Float=model == .cairn ? CairnSix.idle:model == .wren ? 655:model == .truck ? 685:model == .classic ? 740:865
        let speed=Self.ratio(s)
        let held=s.gearbox?.gear ?? 0
        let index=((1...6).contains(held) ? held:Self.forward(speed,1,model:model))-1
        let reversing=s.speed < -0.2225
        selection=reversing ? -1:s.mph==0 ? 0:index+1
        let fraction=reversing ? sat(abs(s.speed)/14.3):speed/(model == .cairn ? CairnSix.redline:Self.redline)[index]
        let takeoff=(s.gearbox?.clutch ?? 0)*min(1360,(limit-idle)*0.24)
        rpm=clamp(fraction*limit,idle+takeoff,limit)
    }
}

// A sustained squeeze kicks down. Short keyboard taps to hold speed
// shouldn't take the car out of overdrive. A brake application inhibits
// the economy upshift until the driver has finished slowing down.
struct Automatic:Codable {
    var gear=0
    var demand:Float=0,hold:Float=0,clutch:Float=0
    var valid:Bool {
        (-1...6).contains(gear) && (0...1).contains(demand) &&
        (0...1).contains(hold) && (0...1).contains(clutch)
    }
    mutating func step(_ dt:Float,_ s:Run,_ pedal:Float,_ brake:Bool) {
        demand+=min(1,dt*(pedal>demand ? 3.5:2.65))*(pedal-demand)
        hold=max(0,hold-dt)
        let speed=MotorReading.ratio(s)
        let slip=pedal*(1-ease(0.042,0.122,speed))
        clutch+=min(1,dt*16)*(slip-clutch)
        if s.mph==0 {gear=0;hold=0;return}
        if s.speed<0 {gear = -1;hold=0;return}
        let model=s.car?.model ?? .hatch
        let upshifts=MotorReading.shifts(model)
        let minimum=MotorReading.forward(speed,1,model:model)
        if gear<minimum {
            // An impact or a loaded game may have changed speed by several gears.
            gear=minimum;hold=0.36
        } else if gear>1 && speed<upshifts[gear-2]*0.32 {
            gear=max(minimum,gear-1);hold=0.26
        } else if hold==0 {
            let target=MotorReading.forward(speed,demand,model:model)
            if target>gear && !brake {gear+=1;hold=0.42}
            if target<gear && !brake && demand>0.66 &&
                speed<upshifts[gear-2]*0.93 {
                gear-=1;hold=0.46
            }
        }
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
