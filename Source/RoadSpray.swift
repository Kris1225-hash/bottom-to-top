import Foundation
import simd

// Matches SprayParticle in World.metal. Birth positions remain fixed in world
// space. The emitter can turn, stop or go out of view while its wake disperses.
struct SprayParticle {
    let start:V4       // xyz, birth in game seconds
    let velocity:V4    // xyz in m/s, lifetime
    let detail:V4      // signed size (mist positive), opacity, noise, tail light
}

final class RoadSpray {
    static let limit=1536
    private(set) var particles=[SprayParticle]()
    private var last:Int?
    private var owner:ObjectIdentifier?
    private var scene:UInt=0
    private var previous:V2 = .zero
    init(){particles.reserveCapacity(Self.limit)}

    func prepare(_ g:Game,_ view:Viewpoint) {
        let s=g.visible
        let tick=Int(floor(s.clock*60+0.0001))
        let delta=tick-(last ?? tick)
        let reset=scene != g.sceneNumber || owner != ObjectIdentifier(g) ||
            delta<0 || delta>8 || distance_squared(previous,s.pos)>sq(12)
        if reset || g.passage != nil {
            particles.removeAll(keepingCapacity:true)
            scene=g.sceneNumber
            owner=ObjectIdentifier(g)
            previous=s.pos
            last=tick
            return
        }
        guard delta>0 else {return}
        previous=s.pos
        last=tick
        if !particles.isEmpty {
            particles.removeAll {s.clock-$0.start.w >= $0.velocity.w}
        }
        if s.aboard {bowSpray(s,tick,delta)}
        guard s.wet>0.095 else {return}
        let eye=xz(view.eye)
        let wet=ease(0.095,0.8,s.wet)
        var source=0
        func tyres(_ model:Vehicle,_ p:V2,_ yaw:Float,_ speed:Float,_ braking:Bool,_ player:Bool) {
            source+=1
            let pace=abs(speed),dist=distance(eye,p)
            guard pace>4.2,dist<46,dot(p-eye,xz(view.forward)) > -7,
                  particles.count<Self.limit else {return}
            if player {
                let road=g.world.nearest(p)
                if (road.id<0 || road.edge>0.38 || g.world.roads[road.id].style == .trail)
                    && g.world.span(p)==nil && !LizardYard.contains(p) && !g.catalog.driveway(p) {return}
            }
            let front=dir(yaw),across=right(front)
            let f=speed<0 ? -front:front
            let fast=ease(4.2,24,pace)
            let amount=wet*fast*(1-ease(23,46,dist))
            guard amount>0.006,let parts=ArtLibrary.shared?[model.asset,0]?.parts else {return}
            for part in parts {
                if speed<0 {
                    if part.name != "frontL" && part.name != "frontR" {continue}
                } else if part.name != "rearL" && part.name != "rearR" {continue}
                let pivot=part.pivot
                let side=pivot.x>0 ? across:-across
                let at=p+front*pivot.z+across*pivot.x-f*0.12
                let level=g.catalog.contactY(at)
                for age in 0..<delta {
                    let born=Float(tick-age)/60
                    let seed=(tick-age) &* 601 &+ source &* 137 &+ (pivot.x>0 ? 53:13)
                    var rng=RNG(seed)
                    let patch=at-f*(pace*max(0,s.clock-born))
                    if !rng.chance(0.27+0.73*sqrt(amount)) {continue}
                    let count=dist>25 ? 1:(fast>0.55 ? 4:2)
                    for i in 0..<count {
                        if particles.count==Self.limit {return}
                        let haze=i==0
                        let centre=patch+side*rng.range(-0.06,0.135)
                        let start=v3(centre,level+0.055)
                        let sweep=f*(pace*rng.range(0.025,0.17))+side*rng.range(0.04,1.95)
                        let up=(haze ? rng.range(0.86,1.88):rng.range(0.88,3.75))*(0.6+fast*0.4)
                        let life=haze ? rng.range(0.35,0.66):min(up*0.204,0.54)
                        let size=haze ? rng.range(0.24,0.57):rng.range(-0.018,-0.006)
                        let strength=(haze ? 0.127:0.47)*pow(amount,0.63)
                        let red:Float=braking && speed>0 ? 1:0
                        particles.append(SprayParticle(start:V4(start,born),
                            velocity:V4(v3(sweep,up),life),
                            detail:V4(size,strength,rng.f(),red)))
                    }
                }
            }
        }
        if let car=s.car {tyres(car.model,s.pos,s.yaw,s.speed,g.brakeLights,true)}
        for car in s.law.cops {tyres(.patrol,car.p,car.yaw,car.speed,false,false)}
        for car in g.traffic {tyres(car.model,car.p,car.yaw,car.speed,car.braking,false)}
    }
}

extension RoadSpray {
    // The bow sheets stay at their birth position after a turn. Port
    // and starboard spray use separate velocities and noise phases.
    private func bowSpray(_ s:Run,_ tick:Int,_ delta:Int) {
        let force=ease(2.1,19.2,s.speed)
        guard force>0.005 else {return}
        let f=s.direction,r=right(f)
        for j in 0..<delta {
            var rng=RNG(tick-j+193027)
            let age=Float(j)/60
            let p=s.pos-(f*s.speed+r*s.slide)*age
            for sign:Float in [-1,1] {
                let side=sign*r
                let pressure=force*(1+clamp(s.slide*sign*0.11,-0.39,0.46))
                for k in 0..<Int(5+pressure*7) {
                    if particles.count>=Self.limit {return}
                    let crest=k%4==0
                    let bow=rng.range(-0.42,2.16)
                    let source=p+f*bow+side*(1.225-0.084*max(0,bow))
                    let horizontal=f*s.speed*rng.range(0.11,0.36)+side*(pressure*rng.range(1.31,4.56))
                    let rise=rng.range(1.25,4.59)*(0.36+0.64*pressure)
                    let life=min(0.91,rise*0.206+0.043)
                    let size=crest ? rng.range(0.137,0.484):rng.range(-0.027,-0.009)
                    let opacity=pressure*(crest ? 0.36:0.78)
                    particles.append(SprayParticle(start:V4(v3(source,0.089),s.clock-age),
                        velocity:V4(v3(horizontal,rise),life),detail:V4(size,opacity,rng.f(),0)))
                }
            }
        }
    }
}
