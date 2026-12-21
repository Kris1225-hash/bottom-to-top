import Foundation
import simd

func harbourTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
    let w=c.world
    guard let pen=w.jetty(.penryn),let st=w.jetty(.hugh),let tresco=w.jetty(.tresco) else {
        throw JobTestError.fail("missing jetties")
    }
    let bank=SaveBank(URL(fileURLWithPath:"Build/SeaTestProfile",isDirectory:true))
    let g=Game(c,bank)
    g.automatic=false
    check(SeaMark.fixtures.allSatisfy{inlet($0.p) < -7 && w.terrain($0.p) < -5},"forty harbour fixtures over deep water")
    for j in [pen,st,tresco] {
        g.fresh()
        let edge=j.port == .tresco ? -j.reach-1.5 : -j.reach-3.9
        let feet=j.world(edge),vehicles=g.state.parked.map{$0.id}
        g.state.pos=feet;g.state.leftAtTresco=j.port == .tresco
        var clearance:Float=0,grade:Float=0
        for k in 0...200 {
            let p=j.world(mix(edge,0,Float(k)/200))
            let clip=length(c.obstruction(p,0.37))+length(c.countryCollision(p,0.37))
            clearance=max(clip,clearance)
            let z=c.contactY(p)
            grade=max(grade,abs(z-c.contactY(p+j.outward*0.13)))
            if g.floorHazard(p) {clearance=100}
        }
        check(clearance<0.01 && grade<0.22,"\(j.title) dry walk, obstruction \(clearance), step \(grade)")
        if j.port != .tresco {
            check(length(c.obstruction(j.world(-j.reach),0.9))>0.35,"\(j.title) railing opening stops cars")
        }
        var foot=Control();foot.movement=j.outward
        for _ in 0..<1500 {
            g.step(1/60,foot)
            if j.local(g.state.pos).x > -0.41 {break}
        }
        check(g.landing?.port==j.port,"walk through the opening onto the \(j.title) pontoon")
        g.toggleVehicle()
        let free=w.hullRoom(j.boat,j.ahead)
        check(g.state.helm?.start==j.port && !g.state.driving && free>0,"\(j.title) boards with \(free) m clearance")
        if !g.state.aboard {continue}
        for _ in 0..<150 {g.step(1/60,Control(gas:1))}
        check(g.state.speed>10 && g.state.contacts==0 && !g.state.vesselAt(j.port),"accelerate cleanly at \(j.title)")
        g.toggleVehicle()
        check(g.state.aboard,"no stepping out at sea")
        g.store()
        let archive=try bank.load()
        let p=g.state.pos,v=g.state.speed
        g.fresh();g.restore(archive)
        check(g.state.pos==p && g.state.speed==v && g.state.helm?.start==j.port &&
              g.state.parked.map{$0.id}==vehicles,"reload moving launch at \(j.title) without changing the fleet")
        for _ in 0..<85 {g.step(1/60,Control(brake:true))}
        check(abs(g.state.speed)<0.05,"launch slows to rest")
        for _ in 0..<55 {g.step(1/60,Control(gas:-1))}
        check(g.state.speed < -2.3,"sternway under reverse thrust")
        g.recover()
        check(!g.state.aboard && g.landing?.port==(j.inScilly ? .hugh:.penryn) && g.state.cash==305,"\(j.title) tow to home boat station")
        g.state.pos=j.step;g.state.leftAtTresco=j.port == .tresco
        g.toggleVehicle()
        g.state.yaw=j.yaw+pi*0.5;g.toggleVehicle()
        check(g.state.aboard,"cannot moor across the pontoon")
        g.state.yaw=j.yaw+pi;g.toggleVehicle()
        check(g.landing?.port==j.port && !g.state.aboard,"can moor parallel in reverse")
        g.toggleVehicle()
        for _ in 0..<170 {g.step(1/60,Control(gas:0.28,steer:j.port == .penryn ? 1:-1))}
        check(w.hullRoom(g.state.pos,g.state.direction) >= -0.002,"\(j.title) stern cannot sweep through the pontoon under helm")
    }
    let arch=SeaRock.all.first{$0.kind == .seaarch}!
    let f=dir(arch.bearing)
    let path=(-50...50).map{i in w.hullRoom(arch.centre+f*(Float(i)*0.25),f)}
    check(path.min()!>0 && w.hullRoom(arch.centre+right(f)*10,f)<0,"sea arch has an open channel with solid feet • minimum \(path.min()!)")
    let a=SoundWatch.jetty,b=SoundWatch.controls
    var blocked:Float=0
    for k in 0...800 {
        let q=lerp(a,b,Float(k)/800)
        blocked=max(blocked,length(c.countryCollision(q,0.43)),length(c.obstruction(q,0.43)))
        if g.floorHazard(q) {blocked=100}
    }
    check(blocked<0.01,"Tresco station footpath through open gates • obstruction \(blocked)")
    g.fresh();g.state.pos=st.step;g.toggleVehicle()
    g.state.pos=Scilly.centre+V2(-390,-1325)
    g.state.yaw=pi*0.5
    for _ in 0..<600 {g.step(1/60,Control(gas:1))}
    check(g.state.speed>20 && g.state.knots<44 && g.state.record==0 && g.state.miles==0 && g.state.foot==0,
          "planing speed \(g.state.knots) kt independent from all road stats")
    let from=g.state.yaw
    for _ in 0..<90 {g.step(1/60,Control(gas:0.86,steer:0.75))}
    check(angle(g.state.yaw-from)>0.47 && g.state.slide < -0.8,"analogue starboard turn with lateral inertia")
    g.state.pos=st.boat+st.outward*37;g.state.yaw=yawOf(-st.outward);g.state.steer=0;g.state.helm?.turn=0;g.state.slide=0
    for _ in 0..<180 {g.step(1/60,Control(gas:1))}
    check(g.state.contacts>0 && g.state.integrity<75 && w.hullRoom(g.state.pos,g.state.direction) >= -0.003,
          "striking a fender under power damages hull and leaves it in the water")
}
