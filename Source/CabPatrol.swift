import Foundation
import simd

/// Respond to the signal from the works, not the bearing of a car while
/// it's still on the ramp. Two opposite mouths on a loop of one street.
/// The available verge on a blind corner is too narrow for an ambush.
extension Game {
    func foundryResponse(_ law:Law,_ b:BoxRun)->Police? {
        let exit=b.shoved ? TramWorks.at(0,-49.5):TramWorks.at(79.45,0)
        let at=world.nearest(exit,extended:true)
        guard at.id>=0 else {return nil}
        let road=world.roads[at.id]
        let direction=b.shoved ? V2(-1,0):V2(0,-1)
        let reverse=dot(direction,at.f)<0
        let ref=LaneRef(id:at.id,reverse:reverse)
        var links=[ref]
        for _ in 0..<4 {
            let last=links.last!
            guard let preceding=world.links[world.tail(last)]?.first(where:{
                $0.id != last.id && world.roads[$0.id].code=="FOUNDRY ST"
            }) else {break}
            links.append(preceding.flipped)
        }
        let s=reverse ? road.meters-at.along:at.along
        let gap:Float=law.cops.isEmpty ? 47:62
        for extra:Float in [0,8,-7,14,-11,21,27] {
            var remaining=gap+extra
            for lane in links {
                let segment=world.roads[lane.id]
                let end=lane==ref ? s:segment.meters
                if remaining>end {remaining-=end;continue}
                let p=segment.sample(end-remaining,reverse:lane.reverse,offset:-segment.style.lane)
                let displacement=p.p-state.pos
                let d=length(displacement)
                let closing=dot(state.direction*state.speed-p.f*8,displacement/max(d,1))
                if d>max(28,closing*2.6+8),!floorHazard(p.p),roomForPatrol(p.p,law),
                   catalog.clearForFoot(p.p,1.34) {
                    return Police(p:p.p,yaw:yawOf(p.f),speed:8)
                }
                break
            }
        }
        return nil
    }
    func sendPatrol(_ law:Law,_ alert:TracePoint)->Police? {
        guard let b=state.boxOffice,b.stage == .run,law.elapsed<10 else {
            return dispatchPatrol(law,alert)
        }
        return foundryResponse(law,b)
    }
}

extension Police {
    /// The report asks for a stop. A crew closes up to the stationary
    /// bumper, but leaves a full car length in motion. Estimate closing
    /// speed along the line of centres, including through a right angle.
    func paceTaxi(_ pos:V2,_ velocity:V2,_ desired:Float)->Float {
        let diff=pos-p,d=length(diff)
        guard d<40 else {return desired}
        let f=dir(yaw),toward=unit(diff),ahead=dot(toward,f)
        if ahead < -0.24 {return desired}
        let speedOut=max(0,dot(velocity,toward))
        let room:Float=4.993+4.79*ease(0.52,6.4,length(velocity))
        let spare=d-room
        let close=max(0,speedOut+1.32*spare)
        let stopping=sqrt(sq(speedOut)+23*max(0,spare))
        let cap=min(close,stopping)
        // Keep enough wheel speed to turn round, never drive through the cab.
        let creep:Float=spare>0.32 || d>6.14 ? 0.84:0
        return min(desired,max(creep,cap/max(0.78,ahead)))
    }
}

extension Game {
    /// Mrs Rafferty can vouch for the cab over the owner's open phone line.
    /// Three separate presses are required. Holding the horn only sounds it.
    func ringBox() {
        guard var b=state.boxOffice,b.canRing,state.law.level>0 else {return}
        b.calls+=1;b.interval=4.3
        state.job?.boxOffice=b
        if b.confirmed {
            ticketTalk("queue/ring",true)
            say("Call verified   /   Pull clear of the cars",3.6)
        }
    }
}
