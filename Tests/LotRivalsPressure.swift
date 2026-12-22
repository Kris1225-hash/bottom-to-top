import Foundation
import simd

extension LotRivalsTests {
    /// Stable contact fixture: same eastbound road and wheel poses as
    /// the authored drive. The Parcel ahead can brake or keep going.
    static func pressure(_ g:Game,_ c:inout Checks)throws {
        let w=g.world
        let candidates=w.roads.filter {
            !$0.style.dual && !$0.ring && $0.meters>315 &&
                (675...1850).contains($0.points[0].p.y)
        }
        guard let road=candidates.min(by:{
            distance_squared($0.points[0].p,harbourWest)<distance_squared($1.points[0].p,harbourWest)
        }) else {c.check(false,"a long local pressure lane");return}
        var run=Rival(),copy: Rival?
        var s:Float=87.0,past=Set<Int>(),warning:Float?,taps=[Rival.Contact]()
        var first:Float?,maxDisposed:Float=0,clock:Float=0
        var rearGap=Float.infinity
        let speed:Float=11.7
        for i in 0..<1960 {
            let next=i>1620 ? s:min(road.meters-38,s+speed*step)
            let actual=(next-s)/step
            s=next
            let a=road.sample(s,offset:-road.style.lane)
            let who=Rival.Player(p:a.p,yaw:yawOf(a.f),velocity:a.f*actual)
            // The player changed speed at the end; the pursuit has
            // to abort and leave space rather than pin a parked van.
            let scene=Rival.Scene(catalog:g.catalog,release:i>1660)
            let response=run.step(step,player:who,in:scene)
            if CommandLine.arguments.contains("--trace") && i%30==0,
               let a=run.actors.first(where:{$0.role == .pursuer}),
               let details=try JSONSerialization.jsonObject(with:JSONEncoder().encode(a)) as? [String:Any] {
                let lead=run.actors.first{$0.role == .cutoff}
                print("TRACE",round(clock*100)/100,s,a.station,distance(a.p,who.p),
                      a.speed,details["windup"] ?? "",details["yield"] ?? "",
                      lead.map{distance($0.p,who.p)} as Any,actual)
            }
            if response.events.contains(.warned(.pursuer)),warning==nil {warning=clock}
            if let h=response.contact,h.cargoShock>0 {
                taps.append(h)
                if first==nil {first=clock}
            }
            if i==840 {
                let saved=try JSONEncoder().encode(run)
                copy=try JSONDecoder().decode(Rival.self,from:saved)
                c.check(copy?.valid(in:w)==true,"valid saved chase snapshot mid-pressure")
                if let car=run.actors.first {
                    let across=right(car.forward)
                    let motion=PavementContact.Motion(from:car.p-across*7,to:car.p+across*7,
                                                       yaw:yawOf(across),endYaw:yawOf(across),model:.van)
                    let t=run.stop(motion)
                    c.check(t != nil && (t ?? 1)<0.5 && motion.box(t ?? 1).penetration(car.box)<=0.005,
                            "ambient sweep stops on the live white van")
                }
            } else if i>840, var twin=copy {
                let b=twin.step(step,player:who,in:scene)
                if response.events != b.events || run.actors.map(\.p) != twin.actors.map(\.p) {
                    c.check(false,"resumed chase stays deterministic");copy=nil
                } else {copy=twin}
            }
            for actor in run.actors {
                past.insert(actor.id)
                if actor.role == .pursuer && actual>0.5 {rearGap=min(rearGap,distance(actor.p,who.p))}
                if i>1740 {maxDisposed=max(maxDisposed,actor.box.penetration(who.box))}
            }
            clock+=step
        }
        print("PRESSURE",road.id,road.a,road.b,"length",road.meters,"gap",rearGap,"warning",warning as Any,
              "first",first as Any,"tap",taps.map{$0.cargoShock},"park overlap",maxDisposed)
        c.check(past.contains(Rival.Role.pursuer.rawValue),"the rear Parcel physically arrives")
        c.check(warning != nil,"a deliberate squeeze is signalled before it happens")
        c.check(taps.count<=2 && taps.allSatisfy{($0.cargoShock<=0.62 && $0.bodyDamage<=5.75)},
                "cargo shocks are bounded, with cooldown")
        c.check(taps.first.map{ $0.role != .pursuer || (first ?? 0)-(warning ?? 0)>0.83 } ?? false,
                "the rear Parcel can cause a telegraphed, physical nudge")
        c.check(maxDisposed<0.09,"the rival clears the stopped hero")
    }
}
