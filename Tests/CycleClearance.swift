import Foundation
import simd

// Exercise the actual courier geometry against the carrier, including
// left and right approach, all crank positions and the strapped reel.
enum SwingCheck {
    static func run(_ actor:ArtModel)throws {
        var minRack=Float.infinity,minBag=minRack,minCan=minRack
        var maxHip:Float=0,worstStep:Float=0,worstSeam:Float=0
        var samples=0
        for near:Float in [-1,1] {
            let side = -near,tag=side<0 ? "L":"R"
            let parts=["thigh","shin","shoe"].map{name in
                Array(Set(actor[joint:name+tag].pieces.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}))
            }
            for slot in 0..<24 {
                var bike=Bicycle()
                bike.crank=Float(slot)*tau/24;bike.stand=nil
                var step=Mounting(V2(near,0),0,.zero,0,true)
                var last:V3?
                for k in 0...100 {
                    step.age=step.approach+Mounting.swing*Float(k)/100
                    let pose=PloverPose(bike,0.235*(1-ease(0,0.63,step.seated)),2,0,step)
                    let leg=pose.leg(actor,side),other=pose.leg(actor,near)
                    if let last {worstStep=max(worstStep,distance(last,leg.lower.p))}
                    last=leg.lower.p
                    maxHip=max(maxHip,leg.lower.p.y-leg.upper.p.y)
                    worstSeam=max(worstSeam,distance(leg.end,pose.shoe(side).p),distance(other.end,pose.shoe(near).p))
                    for (m,root) in [leg.upper,leg.lower,pose.shoe(side)].enumerated() {
                        for vertex in parts[m] {
                            let p=root.at(vertex)
                            if p.z > -0.368 {continue}
                            let r=abs(p-V3(0,0.74,-0.66))-V3(0.077,0.017,0.19)
                            let b=abs(p-V3(-0.146,0.561,-0.65))-V3(0.068,0.17,0.16)
                            let drum=V2(length(xz(p)-V2(0,-0.656))-0.155,abs(p.y-0.803)-0.052)
                            minRack=min(minRack,r.max())
                            minBag=min(minBag,b.max())
                            minCan=min(minCan,drum.max())
                        }
                    }
                    samples+=1
                }
            }
        }
        print("Plover step • \(samples) poses • minimum rack \(minRack) m • pannier \(minBag) m • film tin \(minCan) m • knee lift \(maxHip) m • knee step \(worstStep) m • ankle \(worstSeam) m")
        guard minRack>0,minBag>0,minCan>0,maxHip<0.2,worstStep<0.09,worstSeam<0.001 else {
            throw GameError.message("Plover mount crosses the rack or exceeds joint travel")
        }
    }
}
