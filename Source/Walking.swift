import Foundation
import simd

struct Kerb {
    let sign:Float
    var crossing=false
    var wait:Float=0
    var returned=false
}
extension Walker {
    var strideSpeed:Float {
        if let kerb {return kerb.crossing ? panic>0 ? 4.4:max(1.36,pace):0}
        return panic>0 ? 4.4:timer<0 ? 0:pace
    }
}

extension Game {
    // Someone at the kerb stays back when they hear a nearby pursuit.
    // Anyone already crossing finishes at a run or returns to the near side.
    private func sirenNear(_ z:Zebra)->Bool {
        state.law.cops.contains {distance_squared($0.p,z.p)<sq(101)}
    }

    // A person on the stripes, or waiting at the dropped kerb, claims
    // both directions. AI can commit to a stop before the first footfall.
    func claimed(_ z:Zebra)->Bool {
        if !state.driving && z.contains(state.pos) {return true}
        return people.contains{$0.kerb != nil && $0.ref.id==z.id}
    }

    func zebraLimit(_ car:Traffic,_ road:Road)->Float? {
        guard let z=catalog.zebras[road.id] else {return nil}
        let gap=z.at(road,car.ref.reverse)-car.s-car.model.length*0.5
        guard gap>2.3 && gap<max(34,sq(car.speed)/14+18),claimed(z) else {return nil}
        let stop=gap-Zebra.stop
        if stop<0.22 {return 0}
        return min(sqrt(14*stop),1.78*stop)
    }

    // Do not step out in front of a player who may be racing down the
    // through road. Treat parked vehicles and stalled traffic separately.
    private func safeToCross(_ z:Zebra,_ sign:Float)->Bool {
        func danger(_ p:V2,_ heading:Float,_ speed:Float,_ halfLength:Float)->Bool {
            let q=z.offset(p)
            let approach=dot(dir(heading),z.f)*speed
            let margin=abs(q.y)-halfLength
            if abs(q.x)<z.half+1.4 && margin<Zebra.paint+0.65 {return true}
            if q.y*approach>=0 || abs(approach)<0.45 {return false}
            if abs(q.x)>z.half+5 && margin>20 {return false}
            // Cars travelling along the stored direction use the left half.
            let near=sign*approach<0
            return margin<abs(approach)*(near ? 4.1:7.4)+3.4
        }
        if let car=state.car,danger(state.pos,state.yaw,state.speed,car.model.length*0.5) {return false}
        if state.law.cops.contains(where:{danger($0.p,$0.yaw,$0.speed,2.5)}) {return false}
        if state.parked.contains(where:z.blocks) {return false}
        for car in traffic where car.ref.id==z.id {
            let along=z.offset(car.p).y
            let gap=(car.ref.reverse ? along:-along)-car.model.length*0.5
            if abs(along)<Zebra.paint+0.36+car.model.length*0.5 {return false}
            if gap>0 && gap<sq(car.speed)/19+Zebra.stop+0.88 && car.speed>0.3 {return false}
        }
        return true
    }

    // Begin with a shoulder check. People wait on the footway, then walk
    // across the stripes and continue on the opposite side of the same road.
    func visitZebra(_ w:inout Walker,_ dt:Float)->Bool {
        w.nextCross=max(0,w.nextCross-dt)
        if state.trial != nil {return false}
        guard let z=catalog.zebras[w.ref.id] else {return false}
        let road=world.roads[z.id]
        let along=z.at(road,w.ref.reverse)
        if w.kerb==nil {
            guard w.nextCross==0,w.panic==0,w.clothing%3 != 0,
                  abs(w.s-along)<0.12,abs(z.offset(w.p).y)<0.45,!sirenNear(z),
                  !people.contains(where:{$0.ref.id==z.id && $0.kerb != nil}) else {return false}
            w.kerb=Kerb(sign:sign(z.offset(w.p).x))
        }
        guard var phase=w.kerb else {return false}
        let transverse = (phase.returned ? phase.sign:-phase.sign)*right(z.f)
        let look=phase.crossing ? Float(0):sin(phase.wait*5)*0.74
        w.yaw+=clamp(angle(yawOf(transverse)+look-w.yaw),-dt*6,dt*6)
        phase.wait+=dt
        w.s=along
        if !phase.crossing {
            if phase.wait>5 || w.panic>0 || sirenNear(z) {
                w.kerb=nil
                w.nextCross=21
                w.timer=7
            } else {
                phase.crossing=phase.wait>0.78 && safeToCross(z,phase.sign)
                w.kerb=phase
            }
            return true
        }
        let local=z.offset(w.p)
        if sirenNear(z) {w.panic=max(w.panic,1.6)}
        if !phase.returned && phase.sign*local.x>0.5 {
            let obstruction=state.parked.contains(where:z.blocks)
            let playerCar=state.driving && z.contains(state.pos) && abs(state.speed)<1
            let risk=w.panic>0 && abs(local.x)>z.half*0.6
            if obstruction || playerCar || risk {phase.returned=true;w.kerb=phase}
        }
        let to=phase.sign*(phase.returned ? 1:-1)
        let goal=z.point(to*(z.half+1.27))
        let step=goal-w.p
        let distance=min(length(step),w.strideSpeed*dt)
        w.p+=unit(step)*distance
        w.phase+=Gait(w.strideSpeed).advance(distance,w.height)
        if length_squared(w.p-goal)<0.00016 {
            w.side=to*(z.half+1.27)*(w.ref.reverse ? -1:1)
            w.kerb=nil
            w.timer=8
            w.nextCross=12
        }
        return true
    }
}
