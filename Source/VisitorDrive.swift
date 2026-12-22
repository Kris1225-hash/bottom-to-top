import Foundation
import simd

/// Edges never go into a save. The field reader can run much more slowly
/// than physics, and the audio thread can see the same edge for many buffers.
struct PitchSounds {
    var serial=0,bits=0
    var struck:Float = -1,force:Float=0
    var gates=V2.zero
    mutating func clear() {
        serial &+= 1;bits=0;struck = -1;force=0;gates = .zero
    }
    mutating func trigger(_ value:Int,at clock:Float,strength:Float=1) {
        if struck != clock {serial &+= 1;bits=0;force=0}
        struck=clock;bits |= value
        force=max(force,sat(strength))
    }
}

extension Game {
    /// Ticket purchase, passengers and prompts remain in Demonstrator.
    var visitorReach:VisitorPass.Reach? {
        guard state.visitor != nil,state.motoring,let car=state.car else {return nil}
        return VisitorPass.reach(p:state.pos,yaw:state.yaw,model:car.model,speed:state.speed,
                                 slide:state.slide,support:state.storey)
    }

    func stepVisitor(_ dt:Float) {
        guard var service=state.visitor else {return}
        let here=state.pos
        let lifts=V2(service.entry.lift,service.exit.lift)
        if VisitorPass.nearby(here,12) || service.entry.hold>0 || service.exit.hold>0 ||
            service.exit.lift>0 || service.entry.lift>0 ||
            (service.exit.breakAge ?? VisitorPass.brokenEnd)<VisitorPass.brokenEnd ||
            (service.entry.breakAge ?? VisitorPass.brokenEnd)<VisitorPass.brokenEnd {
            let low=state.storey?.aboveGround != true
            let car=low && state.motoring ? state.car.map{OBB(here,V2($0.model.width,$0.model.length),state.yaw)}:nil
            let direction=state.speed < -0.5 ? -state.direction:state.direction
            service.updateGates(dt,at:here,heading:direction,car:car,foot:low && !state.motoring && !state.aboard)
        }
        pitchSounds.gates=(V2(service.entry.lift,service.exit.lift)-lifts)/max(0.001,dt)
        if service.chair == .flying || service.chair == .resting {service.advanceChair(dt,observer:here)}
        state.visitor=service
    }

    func visitorFoot(_ p:V2,_ radius:Float)->V2 {
        guard let service=state.visitor,state.storey?.aboveGround != true else {return .zero}
        var push=V2.zero
        if VisitorPass.nearby(p) {
            for base in VisitorPass.bases {push+=base.push(p+push,radius:radius)}
        }
        if let chair=service.settledChair,distance_squared(chair.p,p)<sq(2.0) {
            push+=chair.push(p+push,radius:radius)
        }
        return push
    }

    func visitorDrive(from p:V2,yaw oldYaw:Float,to q:V2,model:Vehicle)->V2 {
        guard var service=state.visitor,state.storey?.aboveGround != true else {return q}
        let near=VisitorPass.nearby(q,4)
        let chair=service.settledChair.flatMap{distance_squared($0.p,q)<sq(5.4) ? $0:nil}
        guard near || chair != nil else {return q}
        let front=state.yaw,size=V2(model.width,model.length)
        let old=OBB(p,size,oldYaw)
        let steps=max(1,Int(ceil(distance(p,q)/0.18)))
        var last=p,lastYaw=oldYaw,hitArm:VisitorPass.Arm?
        let speed=length(V2(state.speed,state.slide))
        let base=catalog.standingY(p,state.storey)
        let depth:Float=0.005
        func penetrates(_ box:OBB,_ hull:OBB)->Bool {
            let level=box.penetration(hull)
            return level>max(depth,box.penetration(old)+0.00012)
        }
        for n in 1...steps {
            let t=Float(n)/Float(steps)
            let at=lerp(p,q,t),yaw=oldYaw+angle(front-oldYaw)*t
            let hull=OBB(at,size,yaw)
            let wall=near && VisitorPass.bases.contains{penetrates($0,hull)}
            if wall || (chair.map{penetrates($0,hull)} ?? false) {
                state.yaw=lastYaw
                if speed>3.25 {impact(min(15,(speed-2)*0.77),"Car park fitting")}
                state.speed=0;state.slide=0
                return last
            }
            if near {
                for arm in VisitorPass.Arm.allCases where !service.gate(arm).broken {
                    let panel=VisitorPass.horizontal(arm,service.gate(arm).angle,top:base+model.height)
                    if let panel,penetrates(panel,hull) {
                        let along=abs(dot(q-p,V2(0,1)))/max(0.001,distance(p,q))
                        if speed*along>=VisitorPass.smash {
                            service.breakArm(arm);hitArm=arm
                        } else {
                            state.yaw=lastYaw;state.speed=0;state.slide=0
                            brakeLights=true
                            return last
                        }
                    }
                }
            }
            last=at;lastYaw=yaw
        }
        if let hitArm {
            if hitArm == .exit {state.makeNews("barrier")}
            state.visitor=service
            impact(clamp(4+(speed-VisitorPass.smash)*0.61,4,16),"Parking barrier")
            state.speed*=0.72;state.slide*=0.65
            emit(hitArm == .exit ? "Meridian • exit barrier broke":"Meridian • entry barrier broke")
        }
        return q
    }

    func visitorHeightBar(_ p:V2,_ oldYaw:Float,_ q:V2) {
        guard var service=state.visitor,service.chair == .strapped,state.car?.id==VisitorPass.loanID,
              state.storey?.aboveGround != true else {return}
        let nearby=MultiStorey.near(q,3) && MultiStorey.Portal.allCases.contains{
            distance_squared(q,MultiStorey.opening($0))<sq(7)
        }
        if nearby,let portal=service.knockChair(from:p,to:q,oldYaw:oldYaw,yaw:state.yaw,
                                               base:catalog.standingY(q,state.storey)) {
            state.visitor=service
            pitchSounds.trigger(8|16,at:state.clock,strength:0.65+abs(state.speed)*0.029)
            camShake=max(0.21,camShake)
            emit(portal == .north ? "Meridian • chair caught at H6":"Meridian • chair caught at V8")
        }
    }
}
