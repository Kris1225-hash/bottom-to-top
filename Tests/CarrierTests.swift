import Foundation
import simd

extension Assemblies {
    static func carrier(_ catalog:Catalog)throws {
        try clippedSight(catalog)
        let lib=try ArtLibrary.bundled.get()
        var tightest:Float=5
        for detail in 0...2 {
            let limit=[6800,1550,280][detail]
            guard let m=lib["recovery",detail],m.triangles<=limit,
                  m.parts.count==(detail==2 ? 1:6) else {throw GameError.message("Recovery asset budget or rig")}
            if detail==2 {continue}
            let ramp=m[joint:"ramp"]
            guard distance(ramp.pivot,V3(0,1.12,-3.55))<0.002 else {throw GameError.message("Ramp hinge")}
            let points=ramp.pieces.flatMap{$0.faces.flatMap{[$0.a,$0.b,$0.c]}}
            guard let z=points.map(\.z).min(),abs(z+4.4)<0.002 else {throw GameError.message("Skids are too short")}
            let shell=m[joint:"body"].pieces.flatMap{$0.faces}
            for side in ["L","R"] {
                let pivot=m[joint:"front"+side].pivot
                for angle in [-32,-24,-12,0,12,24,32] {
                    let steer=Float(angle)*pi/180
                    var room:Float=5
                    for f in shell {
                        if min(f.a.y,f.b.y,f.c.y)>0.9 || max(f.a.z,f.b.z,f.c.z)<pivot.z-0.56 || min(f.a.z,f.b.z,f.c.z)>pivot.z+0.56 {continue}
                        room=min(room,WheelWells.gap(f,pivot,steer,0.14))
                    }
                    guard room>=0.4195 else {throw GameError.message("Recovery L\(detail) front\(side) \(angle) degrees • only \(room) m to shell")}
                    tightest=min(tightest,room-0.42)
                }
            }
        }
        guard let hatch=lib["hatch",0] else {throw GameError.message("Missing Midge shell")}
        let plain=BodyRepair.asset(.hatch,hatch,Vane.dent,0)
        let pam=BodyRepair.asset(.hatch,hatch,Vane.dent,0,marked:true)
        let repeatFit=BodyRepair.asset(.hatch,hatch,Vane.dent,0)
        let extra=pam.model.triangles-plain.model.triangles
        let metal=pam.model[joint:"body"].pieces.filter{$0.material == .metal}.flatMap{$0.faces}
        let groove=metal.filter{f in
            let p=(f.a+f.b+f.c)/3
            return p.x < -0.75 && abs(p.y-0.858)<0.08 && abs(p.z+1.24)<0.23 && abs(f.n.x)>0.1
        }
        guard extra>100,extra<4400,repeatFit.model.triangles==plain.model.triangles,!repeatFit.marked,
              !groove.isEmpty,pam.model.plates.count==2,zip(plain.model.plates,pam.model.plates).allSatisfy({$0.center==$1.center}) else {
            throw GameError.message("Double parked • wing geometry, plate or cache collision • \(extra) extra faces • \(groove.count) chips")
        }
        print("PASS • Bev's crease • \(extra) local faces • \(groove.count) bare metal • separate cache and same number plates")
        let path=catalog.haul
        let lorry=Chassis.frame(catalog,path.yard,yawOf(path.f),.truck,true)
        let parked=Chassis.frame(catalog,path.release,yawOf(path.f),.hatch,true)
        let job=Tail(step:.lower,metres:path.metres,followed:42)
        var prev=CarrierMotion(lorry,job,catalog)
        var furthest:Float=0
        for i in 1...441 {
            var t=job
            t.payout=Float(i)/60;t.locks=t.payout<1.36 ? 0:t.payout<3.26 ? 1:2
            let pose=CarrierMotion(lorry,t,catalog)
            guard abs(dot(pose.car.z,pose.car.y))<0.0001,dot(cross(pose.car.x,pose.car.y),pose.car.z)>0.9999,
                  pose.rollOut>=prev.rollOut-0.001,
                  (t.travel<=0 || t.travel>=1 || t.ramp>=0.99999) else {throw GameError.message("Car moved before the skids locked")}
            furthest=max(furthest,distance(pose.car.p,prev.car.p))
            prev=pose
        }
        guard distance(prev.car.p,parked.p)<0.002,distance(prev.car.z,parked.z)<0.001,furthest<0.065 else {
            throw GameError.message("Pop at handover or violent roll • \(furthest) m")
        }
        print(String(format:"PASS • carrier • ±32° • minimum front tyre clearance %.1f mm • 441 steps • largest roll %.2f cm",
                     tightest*1000,furthest*100))
    }
}

extension Assemblies {
    // The coloured patch and the actual sight test use the same walls.
    // Look from alongside the rack through the short end of the day office.
    private static func clippedSight(_ c:Catalog)throws {
        let bay=c.haul,span=PatrolSight.radius(2),a=PatrolSight.halfAngle
        var unit=Police(p:bay.at(-8.86,-1.49),yaw:yawOf(bay.f),speed:0)
        let sector=PatrolFan(c,unit,span,a),round=PatrolFan(c,unit,span,pi)
        guard sector.edge.count==54,round.edge.count==43,
              sector.edge.allSatisfy({length($0)<=span+0.001}),
              sector.edge.suffix(17).allSatisfy({length($0)<=PatrolSight.mirrors+0.001}),
              length(sector.edge[18])<2, length(round.edge[21])<2,
              !sector.outdated(c,unit,span,a),sector.outdated(c,unit,span,pi),
              sector.outdated(c,unit,PatrolSight.radius(1),a)
        else {throw GameError.message("Map shows patrol through a building or keeps a different search radius")}
        unit.yaw+=tau
        guard !sector.outdated(c,unit,span,a) else {throw GameError.message("Wrapped heading dropped cached search")}
        unit.yaw+=0.18
        guard sector.outdated(c,unit,span,a) else {throw GameError.message("Stale search after cornering")}
        unit.yaw=yawOf(bay.f)
        unit.p=bay.at(-6.54,-1.49)
        let clear=PatrolFan(c,unit,span,a)
        guard sector.outdated(c,unit,span,a), length(clear.edge[18])>6.8,
              c.clear(unit.p,unit.p+clear.edge[18]) else {throw GameError.message("Map hides an unobstructed patrol")}
    }
}
