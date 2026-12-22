import Foundation
import simd

struct Passage {
    let plan:DistrictPlan
    let returning:Bool
    var elapsed:Float=0
    static let terminal:Float=3.8
    var total:Float {plan.duration+2*Self.terminal}
    var progress:Float {sat((elapsed-Self.terminal)/plan.duration)}
    var docking:Bool {progress>=0.5}
    var local:Bool {returning != docking}
    var destination:String {returning ? plan.departure:plan.localName}
    var site:String {returning ? plan.port:plan.localPier}
    // The ship backs in at the far end so the stern is always on the ramp.
    var direction:V2 {unit(local ? plan.outward:plan.mainOut)}
    var mooring:V2 {local ? plan.origin+plan.boat:plan.mainBoat}
    var berthPhase:Float {max(0,min(elapsed,total-elapsed))}
    var boarded:Float {ease(0.12,2.4,berthPhase)}
    var rampOpen:Float {1-ease(2.48,3.67,berthPhase)}
    var underway:Float {ease(Self.terminal,Self.terminal+1.25,berthPhase)}
    var stage:String {
        if berthPhase<Self.terminal {
            if rampOpen<0.98 {return docking ? "Lowering ramp":"Securing ramp"}
            return docking ? "Unloading":"Boarding"
        }
        return docking ? "Approaching port":"Under way"
    }
    var boat:V2 {
        let seconds=max(0,berthPhase-Self.terminal)
        return mooring+direction*(seconds*(8.4+0.93*seconds)*underway)
    }
}
extension Game {
    var chartPosition:V2 {passage?.boat ?? state.pos}
    func board(_ site:Site) {
        guard let d=world.crossing(site.id) else {say("Ferry to \(site.title) • service closed",4);return}
        guard state.job==nil else {say("Finish your current job before boarding");return}
        guard state.law.level==0 else {say("Lose your tail before boarding");return}
        let home=site.id==d.localPier
        state.speed=0;state.steer=0;state.slide=0;state.velocity = .zero
        state.lift=0;state.airborne=0
        state.goal=nil
        store(true)
        passage=Passage(plan:d,returning:home)
        mode = .sailing
        sound?(.accept)
        emit("cast off for "+passage!.destination+(state.driving ? " with vehicle":" on foot"))
    }
    func advancePassage(_ dt:Float) {
        guard var trip=passage else {mode = .street;return}
        trip.elapsed=min(trip.total,trip.elapsed+dt)
        state.clock+=dt;passage=trip
        weather.advance(&state,dt)
        gulls.step(self,dt)
        if trip.elapsed>=trip.total {disembark()}
    }
    func disembark() {
        guard let v=passage else {mode = .street;return}
        let port=catalog.site(v.site),heading:V2
        if v.returning {
            let m=world.nearest(port.p,extended:true)
            heading=m.f
        } else if let lane=world.links[v.plan.key(v.plan.berth)]?.first {
            heading=world.roads[lane.id].sample(0,reverse:lane.reverse).f
        } else {heading=V2(0,1)}
        // Keep previously delivered vehicles and choose a clear space for
        // returning travellers, even when the landing is occupied.
        var target=port.p
        let radius:Float=state.car.map{$0.model.length*0.51} ?? 0.51
        outer:for distance:Float in [0,3,6,9,12,15,18] {
            for j in 0..<12 {
                let p=port.p+dir(Float(j)*pi/6)*distance
                if world.floorY(p)>1 && length(catalog.obstruction(p,radius))<0.05 &&
                    !state.parked.contains(where:{$0.box.distanceTo(p)<radius+0.48}) {
                    target=p;break outer
                }
            }
        }
        state.pos=target;state.yaw=yawOf(heading)
        state.car?.p=target
        let yaw=state.yaw
        state.car?.yaw=yaw
        state.hours=(state.hours+0.5).truncatingRemainder(dividingBy:24)
        if !state.ferries.contains(v.site) {state.ferries.append(v.site)}
        prepareSlipway()
        state.story?.slipway?.interrupt()
        state.story?.slipway?.signal(.ferry,state.clock)
        if v.returning {state.maxZ=max(state.maxZ,state.pos.y)}
        resetScene();showIntro=0
        say("Arrived  /  "+v.destination,4.5)
        emit("landed at "+v.destination);sound?(.scan)
        store(true)
    }
}
