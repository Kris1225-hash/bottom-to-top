import Foundation
import simd

extension Jobs {
    static func kiteChecks(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let root=FileManager.default.temporaryDirectory.appendingPathComponent("Kite-" + UUID().uuidString)
        defer {try? FileManager.default.removeItem(at:root)}
        let bank=SaveBank(root)
        let step:Float=1/60,road=c.world.place("aviemore",53,-2.04)
        let pos=road.p,yaw=yawOf(road.f),mark=TracePoint(p:pos,yaw:yaw)
        let car=Parked(id:20843,p:pos,yaw:yaw,model:.hatch,color:Vehicle.hatch.paint)
        func game(_ level:Int)->Game {
            let g=Game(c,bank)
            g.automatic=false;g.enter(car);g.wanted(level,"Search exercise")
            g.state.law.spawn=120
            return g
        }
        let calm=game(2)
        for _ in 0..<201 {calm.updateLaw(step)}
        check(calm.observer==nil,"two crews call no observer")
        calm.state.job=ActiveJob(id:1,time:120)
        calm.wanted(3,"Scripted pursuit")
        for _ in 0..<211 {calm.updateLaw(step)}
        check(calm.observer==nil,"the observer does not extend a scripted chase")

        let g=game(3)
        for _ in 0..<74 {g.updateLaw(step)}
        check(g.observer==nil,"Kite needs time to answer")
        for _ in 0..<65 {g.updateLaw(step)}
        guard let first=g.observer else {check(false,"third level dispatches Kite");return}
        check(first.valid && first.age>1 && first.base.y>c.contactY(pos)+25 &&
              distance(first.focus,v3(pos,c.contactY(pos)))<24,"Kite enters from the last road report and slews the light")
        // Save with the rotors turning and the same ground units missing.
        try bank.save(g.state,nil)
        let other=Game(c,bank)
        other.restore(try bank.load());other.automatic=false
        for _ in 0..<150 {g.updateLaw(step);other.updateLaw(step)}
        if let k=g.observer,let b=other.observer {
            check(distance_squared(k.base,b.base)<0.0001 && distance_squared(k.focus,b.focus)<0.0001 &&
                  abs(k.mainTurn-b.mainTurn)<0.002 && k.reserve==b.reserve && g.state.law.cold==other.state.law.cold,
                  "save and resume preserve the orbit, rotor phase, light and search timer")
        } else {check(false,"the resumed observer remains in the sky")}

        // Put two hidden drivers in entirely different streets, with the
        // same radio report. The aircraft may only follow that report.
        let a=game(3),b=game(3)
        a.state.pos+=V2(79,-90);b.state.pos+=V2(-102,66)
        var same=true,valid=true,banked=false
        for _ in 0..<600 {
            a.updateLaw(step);b.updateLaw(step)
            if let ka=a.observer,let kb=b.observer {
                same=same && ka.base==kb.base && ka.focus==kb.focus && ka.velocity==kb.velocity
                valid=valid && ka.valid && kb.valid && abs(length(ka.axis)-1)<0.002 && !ka.onBeam && !kb.onBeam
                banked=banked || abs(ka.roll)>0.2
            }
        }
        check(a.observer != nil && same && valid && banked,"hidden positions give identical banked search paths and no sightings")
        for _ in 0..<128 {a.updateLaw(step)}
        check(a.outbound != nil && (a.observer?.intensity ?? 0)>0 && a.state.law.level==0,
              "the light fades instead of vanishing the moment the search ends")
        for _ in 0..<93 {a.updateLaw(step)}
        check(a.state.law.level==0 && a.outbound != nil && a.observer?.intensity==0 && a.state.escapes==1,
              "the observer leaves independently when the ground search expires")
        for _ in 0..<925 {a.updateLaw(step)}
        check(a.observer==nil && a.state.law.level==0,"return to base ends without resurrecting a patrol")

        let subject=v3(pos,c.contactY(pos)+1.07)
        var eye=Kite(base:subject+V3(0,57,-2.25),velocity:.zero,yaw:0,focus:subject,age:6)
        check(eye.sees(c,subject) && !eye.sees(c,subject+V3(15,0,0)) && !eye.sees(c,eye.eye+up),
              "the visible cone excludes people behind the lamp and outside the disc")
        do {
            let saved=c.walls
            defer {c.walls=saved}
            c.addWall(OBB(pos,V2(12,10)),0.43,subject.y+4.2)
            check(!eye.sees(c,subject),"a roof between the lens and the street blocks Kite")
        }
        let held=game(3)
        var call=held.state.law
        call.elapsed=7;call.seen=false
        call.report=mark;call.reportedSpeed=0
        eye.phase=1.24
        call.getaway?.kite=eye
        var withheld:Float=0
        for _ in 0..<360 {
            withheld+=held.airSearch(&call,step)
            // This isolates the budget from beam motion in and out of the lane.
            eye.reserve=call.getaway?.kite?.reserve ?? -1
            call.getaway?.kite=eye
        }
        check(abs(withheld-Kite.allowance)<0.002 && eye.reserve==0 && !call.seen && call.arrest==0,
              "even continuous illumination can hold a search for three seconds in total and never arrest")
        eye.reserve=Kite.allowance;call.getaway?.kite=eye
        held.state.car?.id += 1
        let change=held.airSearch(&call,step)
        held.state.car=nil
        let walk=held.airSearch(&call,step)
        check(change==0 && walk==0 && call.getaway?.kite?.reserve==Kite.allowance,
              "changing to another Midge or getting out breaks the aerial match")
        var old=game(1).state
        try bank.save(old,nil)
        let legacy=try bank.load()
        check(legacy.run.law.getaway?.kite==nil,"a road book without an aircraft still loads")
        old.law.level=3;eye.reserve=4;old.law.getaway?.kite=eye
        try bank.save(old,nil)
        let recovered=try bank.load()
        check(recovered.run.law.level==1 && recovered.run.law.getaway?.kite==nil,
              "the last good backup survives a corrupt observation state")
        let isolated=SaveBank(root.appendingPathComponent("without-backup"))
        try isolated.save(old,nil)
        do {_=try isolated.load();check(false,"invalid light time rejected")}
        catch {check(true,"an impossible light budget fails safely on load")}
    }
}
