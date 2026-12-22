import Foundation
import simd

/// Title-only watering-can rain. Coordinates are world metres, Y up.
enum PipRain {
    static let frequency:Float=60
    static let dt:Float=1/60
    static let gravity:Float=9.81
    static let maxFlight:Float=1.35
    static let bootTime:Float=1.20
    static let sceneLimit:Float=180
    static let dropLimit=570
    static let splashLimit=56

    struct Pour {
        var centre,normal:V3
        var radius,flow:Float
        var speed:Float=2.72
    }
    struct Car {
        var shell:Basis
        var door:Float=0
    }
    struct Yard {
        let parked:Basis
        let dryCircle:V2
        let dryRadius,priorWet:Float
        let height:(V2)->Float
        let car:(Float)->Car?

        init(parked:Basis,dryCircle:V2,dryRadius:Float=0.262,priorWet:Float=0.34,
             height:@escaping (V2)->Float,car:((Float)->Car?)?=nil) {
            self.parked=parked;self.dryCircle=dryCircle;self.dryRadius=max(0.01,dryRadius);self.priorWet=priorWet
            self.height=height
            self.car=car ?? {_ in Car(shell:parked)}
        }
    }
    // These are staging points for the artist's rose, not a replacement
    // for the pose sampled by the title. Local to the parked shell.
    static let openingRose=V3(-0.30,2.60,-2.05)
    static let openingNormal=unit(V3(-0.06,-0.12,0.99))
    static let openingRadius:Float=0.050
    static func openingPour(_ shell:Basis)->Pour {
        Pour(centre:shell.at(openingRose),normal:shell.rotate(openingNormal),radius:openingRadius,flow:1)
    }

    enum Surface:Int,CaseIterable {case ground,body,glass,leaf}
    struct Impact {
        let point,normal,velocity:V3
        let clock:Float
        let surface:Surface
        let seed:Int
    }
    struct Drop {
        let start,velocity:V3
        let birth,diameter:Float
        let seed:Int
        let runoff:Bool
        var impact:Impact?
        var end:Float {impact?.clock ?? birth+PipRain.maxFlight}
        func point(_ t:Float)->V3 {
            let age=max(0,t-birth)
            return start+velocity*age-up*(PipRain.gravity*0.5*age*age)
        }
        func movement(_ t:Float)->V3 {
            velocity-up*(PipRain.gravity*max(0,t-birth))
        }
    }
    struct Frame {
        let clock:Float
        let source:Pour?
        let sourceVelocity:V3
        let car:Car?
        let sincePour:Float
        let drops:[Drop]
        let impacts:[Impact]
        let film:Film
        let wetVisual:WetFrame
        let condition:Conditions
    }
    struct Conditions {
        var ground=0,body=0,glass=0,leaf=0
        var drops:Int=0
        var flow:Float=0
        var total:Int {ground+body+glass+leaf}
        mutating func add(_ surface:Surface) {
            switch surface {
            case .ground:ground+=1
            case .body:body+=1
            case .glass:glass+=1
            case .leaf:leaf+=1
            }
        }
    }

    private struct Tick {
        let pose:Pour
        let motion:V3
    }
    private struct Checkpoint {
        var tick:Int
        var drops=[Drop]()
        var impacts=[Impact]()
        var film:Film
        var condition=Conditions()
        var lastFlow:Float=0
        var wetVisual:WetFrame?
    }
    private enum Slot {case parked(Car),empty}

    final class Cache {
        private var state:Checkpoint?
        private var checkpoints=[Checkpoint]()
        private let shape=DoorShape(.hatch)
        private let collision:Hull
        private var carSamples=[Int:Slot]()
        private var sourceSamples=[Int:PourSlot]()
        private enum PourSlot {case on(Pour),off}

        init(models:ArtLibrary?=ArtLibrary.shared) {
            let stock=models?["hatch",0]
            collision=Hull(stock,models)
            carSamples.reserveCapacity(256)
            sourceSamples.reserveCapacity(256)
        }

        func reset() {
            state=nil
            checkpoints.removeAll(keepingCapacity:true)
            carSamples.removeAll(keepingCapacity:true)
            sourceSamples.removeAll(keepingCapacity:true)
        }

        /// Invalidate after a player action changes the world-space feed.
        /// Drops born just before the action have prospective impacts too.
        func invalidate(from clock:Float) {
            guard clock.isFinite else {reset();return}
            let stamp=Int(floor(clamp(clock,-bootTime,sceneLimit)*frequency))
            let before=stamp-Int(ceil(maxFlight*frequency))-1
            checkpoints.removeAll{$0.tick>=before}
            carSamples=carSamples.filter{$0.key<stamp}
            sourceSamples=sourceSamples.filter{$0.key<stamp-1}
            if let old=state,old.tick>=before {state=checkpoints.last}
        }

        /// The closures are time samples, not calls to advance story state.
        /// They may be queried through the next second for a drop's collision.
        func frame(clock:Float,pour:(Float)->Pour?,yard:Yard)->Frame {
            let clock=clock.isFinite ? clamp(clock,0,sceneLimit):0
            let reached=Int(floor(clock*frequency+0.0001))
            let entry = -Int(ceil(bootTime*frequency))-1
            if let old=state {
                let fixed=old.film.parked
                if fixed.p != yard.parked.p || fixed.x != yard.parked.x || fixed.y != yard.parked.y ||
                    old.film.circle != yard.dryCircle || old.film.radius != yard.dryRadius ||
                    old.film.priorWet != sat(yard.priorWet) {reset()}
            }
            var work=state ?? Checkpoint(tick:entry,film:Film(yard,collision.shadow))
            if reached<work.tick {
                work=checkpoints.last(where:{$0.tick<=reached}) ?? Checkpoint(tick:entry,film:Film(yard,collision.shadow))
            }
            if reached>work.tick {
                for i in (work.tick+1)...reached {
                    step(&work,i,pour,yard)
                    if i>=0 && i.isMultiple(of:120) {
                        if checkpoints.last?.tick != i {
                            checkpoints.removeAll{$0.tick>=i}
                            checkpoints.append(work)
                            if checkpoints.count>35 {checkpoints.removeFirst()}
                        }
                    }
                }
                if carSamples.count>640 {carSamples=carSamples.filter{(reached-120...reached+120).contains($0.key)}}
                if sourceSamples.count>520 {sourceSamples=sourceSamples.filter{(reached-120...reached+8).contains($0.key)}}
            }
            let wetVisual=work.wetVisual ?? WetFrame(work.film)
            work.wetVisual=wetVisual
            state=work
            var condition=work.condition
            let source=pure(clock,pour)
            condition.flow=source?.flow ?? 0
            condition.drops=work.drops.count(where:{$0.end>clock})
            return Frame(clock:clock,source:source,sourceVelocity:rose(reached,pour)?.motion ?? .zero,
                         car:yard.car(clock),sincePour:max(0,clock-work.lastFlow),drops:work.drops,
                         impacts:work.impacts,film:work.film,wetVisual:wetVisual,condition:condition)
        }

        private func pure(_ t:Float,_ read:(Float)->Pour?)->Pour? {
            guard var q=read(t) ?? (t<0 ? read(0):nil),
                  q.centre.x.isFinite && q.centre.y.isFinite && q.centre.z.isFinite,
                  q.normal.x.isFinite && q.normal.y.isFinite && q.normal.z.isFinite,
                  length_squared(q.normal)>0.0001,
                  q.flow.isFinite && q.radius.isFinite && q.speed.isFinite,
                  q.flow>0 else {return nil}
            q.normal=unit(q.normal)
            q.flow=sat(q.flow)
            q.radius=clamp(q.radius,0.005,0.120)
            q.speed=clamp(q.speed,0.40,6)
            return q
        }

        private func sampleSource(_ i:Int,_ read:(Float)->Pour?)->Pour? {
            if let old=sourceSamples[i] {
                if case .on(let pose)=old {return pose}
                return nil
            }
            let pose=pure(Float(i)*dt,read)
            sourceSamples[i]=pose.map{PourSlot.on($0)} ?? .off
            return pose
        }

        private func rose(_ i:Int,_ read:(Float)->Pour?)->Tick? {
            guard let current=sampleSource(i,read) else {return nil}
            let last=sampleSource(i-1,read)?.centre ?? current.centre
            let next=sampleSource(i+1,read)?.centre ?? current.centre
            let momentum=(next-last)*(0.5/dt)
            let m=min(1,3.0/max(0.01,length(momentum)))
            return Tick(pose:current,motion:momentum*m)
        }

        private func step(_ state:inout Checkpoint,_ tick:Int,_ read:(Float)->Pour?,_ yard:Yard) {
            let time=Float(tick)*dt
            var queued=[Drop]()
            state.impacts.removeAll{time-$0.clock>0.26}
            for drop in state.drops where drop.end<=time {
                if let hit=drop.impact {
                    state.condition.add(hit.surface)
                    if state.impacts.count>=splashLimit {state.impacts.removeFirst()}
                    state.impacts.append(hit)
                    if hit.surface == .ground {state.film.stain(xz(hit.point),runoff:drop.runoff)}
                    if !drop.runoff,hit.surface != .ground,
                       drop.seed.isMultiple(of:7),let drip=drip(hit,tick,yard) {
                        queued.append(drip)
                    }
                }
            }
            state.drops.removeAll{$0.end<=time}
            state.drops.append(contentsOf:queued)
            if let rose=rose(tick,read) {
                state.lastFlow=time
                let full:Float=7*rose.pose.flow
                var rng=RNG(tick &* 8371 &+ 16277)
                let count=Int(full)+(rng.f()<full-Float(Int(full)) ? 1:0)
                for i in 0..<count where state.drops.count<dropLimit {
                    let seed=tick &* 1031 &+ i*29 &+ 593
                    let hole=((i*9+tick*7)%24+24)%24
                    let initial=Jet(hole,rose.pose)
                    let wiggle=(initial.side*rng.range(-0.19,0.19)+initial.up*rng.range(-0.17,0.17))
                    let speed=rose.pose.speed*rng.range(0.79,1.15)
                    let v=rose.motion+initial.direction*speed+wiggle
                    var drop=Drop(start:initial.origin,velocity:v,birth:time,
                                  diameter:rng.range(0.0017,0.0040),seed:seed,runoff:false)
                    drop.impact=cast(drop,tick,yard)
                    state.drops.append(drop)
                }
            }
            if tick.isMultiple(of:6) && state.film.revision != state.wetVisual?.film.revision {
                state.wetVisual=WetFrame(state.film)
            }
            state.tick=tick
        }

        private func car(_ tick:Int,_ yard:Yard)->Car? {
            if let saved=carSamples[tick] {
                if case .parked(let value)=saved {return value}
                return nil
            }
            let c=yard.car(max(0,Float(tick)*dt))
            carSamples[tick]=c.map{Slot.parked($0)} ?? .empty
            return c
        }

        private func drip(_ hit:Impact,_ tick:Int,_ yard:Yard)->Drop? {
            guard let c=car(tick,yard) else {return nil}
            let q=c.shell.localPoint(hit.point)
            guard abs(q.x)<1.05 && q.y>0.55 && abs(q.z)<2.04 else {return nil}
            // The streak on a panel is a brief splash. Only an occasional
            // heavier drip survives, spilling from a real sill or roof edge.
            var rng=RNG(hit.seed &+ 519)
            let side:Float=q.x<0 ? -1:1
            let time=Float(tick)*dt
            let local=V3(side*rng.range(0.932,1.043),min(q.y-0.10,0.73),q.z+rng.range(-0.15,0.15))
            let p=c.shell.at(local),v=c.shell.rotate(V3(side*0.25,-0.68,rng.range(-0.14,0.14)))
            var drop=Drop(start:p,velocity:v,birth:time,diameter:0.0035,seed:hit.seed,runoff:true)
            drop.impact=cast(drop,tick,yard)
            return drop
        }

        private func cast(_ drop:Drop,_ tick:Int,_ yard:Yard)->Impact? {
            let end=Int(ceil(maxFlight/dt))
            var a=drop.start,c0=car(tick,yard)
            let floor=yard.parked.p.y
            for j in 1...end {
                let time=drop.birth+Float(j)*dt,b=drop.point(time)
                let c1=car(tick+j,yard)
                if let left=c0,let right=c1,let hit=collision.cast(a,b,left,right,shape) {
                    let end=drop.birth+(Float(j-1)+hit.t)*dt
                    return Impact(point:hit.point,normal:hit.normal,velocity:drop.movement(end),
                                  clock:end,surface:hit.surface,seed:drop.seed)
                }
                if b.y<floor+0.40 && b.y<=yard.height(xz(b)) {
                    // Solve against the actual ground, including the raised
                    // granite paving. A 1/60 chord is under a millimetre
                    // from the analytic arc for a stationary target.
                    var low:Float=0,high:Float=1
                    for _ in 0..<9 {
                        let f=(low+high)*0.5,p=lerp(a,b,f)
                        if p.y<=yard.height(xz(p)) {high=f}
                        else {low=f}
                    }
                    let f=(low+high)*0.5
                    let p=xz(lerp(a,b,f)),at=drop.birth+(Float(j-1)+f)*dt
                    let h=yard.height(p)
                    let tangent=V2(yard.height(p+V2(0.030,0))-yard.height(p-V2(0.030,0)),
                                   yard.height(p+V2(0,0.030))-yard.height(p-V2(0,0.030)))/0.060
                    let n=unit(V3(-tangent.x,1,-tangent.y))
                    return Impact(point:v3(p,h),normal:n,velocity:drop.movement(at),
                                  clock:at,surface:.ground,seed:drop.seed)
                }
                a=b;c0=c1
            }
            return nil
        }
    }

    /// Fixed outlets sampled on a brass rose. Location and direction are
    /// independent of camera, emission order and sub-frame sampling.
    struct Jet {
        let origin,direction,side,up:V3
        init(_ hole:Int,_ source:Pour) {
            let n=source.normal,s:Float=n.z>=0 ? 1:-1
            let a = -1/(s+n.z),b=n.x*n.y*a
            side=V3(1+s*n.x*n.x*a,s*b,-s*n.x)
            up=V3(b,s+n.y*n.y*a,-n.y)
            let ring=sqrt((Float(hole)+0.5)/24)
            let theta=Float(hole)*2.39996323
            let spread=(side*cos(theta)+up*sin(theta))*ring
            direction=unit(n+spread*0.58)
            origin=source.centre+spread*source.radius
        }
    }
}
