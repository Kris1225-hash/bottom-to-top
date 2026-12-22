import Foundation
import simd

extension Run {
    var carrierPose:CabJump.Pose? {
        guard let jump=cabJump,car?.id==jump.carID else {return nil}
        return jump.pose
    }
    var carrierElevated:Bool {carrierPose != nil && cabJump?.elevated==true}
    var carrierSeatLocked:Bool {carrierPose != nil && cabJump?.active==true}

    var validCabJump:Bool {
        guard let jump=cabJump else {return true}
        return jump.valid && (!jump.active ||
            (car?.id==jump.carID && car?.model == .cairn && CabJump.near(pos,6) && !aboard && !cycling))
    }
}

extension Game {
    func carrierGrade(_ f:V2)->Float? {
        guard state.cabJump?.phase == .climbing,let supported=state.carrierPose else {return nil}
        return -9.81*sin(supported.pitch)*dot(f,CabJump.heading)
    }

    /// Returns true only while airborne. Leaving the launch lip hands off
    /// at the start of the next 60 Hz tick, so drive distance is never
    /// integrated twice. The regular Game.step clock continues throughout.
    func driveOverCab(_ dt:Float,_ input:Control)->Bool {
        guard var jump=state.cabJump,state.car?.id==jump.carID,jump.phase == .airborne else {return false}
        let old=CabJump.Motion(p:state.pos,yaw:state.yaw,speed:state.speed,slide:state.slide)
        let move=jump.fly(old,dt:dt,steer:input.steer,brake:input.brake || input.gas<0) { catalog.contactY($0) }
        state.cabJump=jump
        state.pos=move.motion.p;state.yaw=move.motion.yaw
        state.speed=move.motion.speed;state.slide=move.motion.slide
        state.steer=mix(state.steer,clamp(input.steer,-1,1),min(1,dt*6.3))
        pitch*=max(0,1-dt*8);lean*=max(0,1-dt*8)
        tireSpin+=state.speed*dt/0.35
        brakeLights=input.brake || input.gas<0
        throttle=sat(input.gas);drift=0
        carrierEvent(move.event)
        return true
    }

    /// The deck solver still owns the threshold and apron. Attach the
    /// axle profile to that accepted ground step when it reaches the tow.
    func carrierGround(_ old:V2,_ oldYaw:Float,_ p:V2,_ dt:Float,_ model:Vehicle)->V2 {
        guard var jump=state.cabJump else {return p}
        if state.car?.id != jump.carID || model != .cairn {
            let hull=OBB(p,V2(model.width,model.length),state.yaw)
            if CabJump.obstruction(hull,fullTruck:true) {
                if abs(state.speed)>3.4 {impact(min(12,abs(state.speed)*0.57),"Carrier contact")}
                state.speed=0;state.slide=0;state.yaw=oldYaw
                return old
            }
            return p
        }
        let last=CabJump.Motion(p:old,yaw:oldYaw,speed:state.speed,slide:state.slide)
        let want=CabJump.Motion(p:p,yaw:state.yaw,speed:state.speed,slide:state.slide)
        let move=jump.ground(from:last,to:want,dt:dt) { catalog.contactY($0) }
        state.cabJump=jump
        state.yaw=move.motion.yaw;state.speed=move.motion.speed;state.slide=move.motion.slide
        carrierEvent(move.event)
        return move.motion.p
    }

    private func carrierEvent(_ event:CabJump.Event?) {
        switch event {
        case .misaligned(let cost):
            if cost>0.1 {impact(cost,"Carrier guide rail")}
            say("Line up on the two ramps",2.2)
        case .shortRun:
            emit("V8 carrier • short run")
            say("Too slow for the cab   /   Reverse for a run",3.2)
            sound?(.latch)
        case .takeoff:
            state.storey=nil
            state.car?.storey=nil
            emit("V8 carrier • takeoff")
        case .touchdown(let grade,let damage):
            if damage>0 {impact(damage,"Heavy landing",from:-state.direction)}
            camShake=max(camShake,grade == .clean ? 0.15:0.31)
            pitch-=grade == .clean ? 0.038:0.068
            emit(grade == .clean ? "V8 carrier • clean landing":"V8 carrier • rough landing")
        case nil:break
        }
    }
}
