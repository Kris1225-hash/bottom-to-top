import Foundation
import simd

extension Jobs {
    static func knockdownChecks(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let pole=c.breakawayPoles.values.min(by:{distance_squared($0.p,V2(5753.1,8594.18)) <
                                               distance_squared($1.p,V2(5753.1,8594.18))})!
        let id=pole.poleID
        let forward=V2(0,1),side=right(forward)
        let dt:Float=1/60
        let home=URL(fileURLWithPath:"Build/LampChecks-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:home)}
        func game(_ slot:String)->Game {
            let g=Game(c,SaveBank(home.appendingPathComponent(slot)))
            g.automatic=false
            return g
        }
        func start(_ g:Game,_ model:Vehicle,_ position:V2,_ speed:Float=0) {
            g.enter(Parked(id:94101,p:position,yaw:0,model:model,color:model.paint))
            g.state.speed=speed
            g.refresh()
        }

        check(c.breakawayPoles.count>=5 && c.breakawayPoles.keys.allSatisfy(MiltonLamp.validPoleID) &&
              distance(pole.p,V2(5753.1,8594.18))<0.008,
              "surveyed Milton poles with valid stable identities")
        let edge=0.42 as Float
        let touch=pole.p-forward*edge
        var glancing=LampContact(absent:nil,velocity:side*21)
        let wall=c.obstruction(touch,0.61,&glancing)
        var miss=LampContact(absent:nil,velocity:forward*24)
        let air=c.obstruction(pole.p-side*0.79,0.61,&miss)
        check(length(wall)>0.15 && glancing.strike==nil && length(air)<0.002 && miss.strike==nil,
              "high tangent speed and near miss leave post intact")

        let nudge=game("nudge")
        start(nudge,.hatch,pole.p-forward*2.9,2.6)
        for _ in 0..<115 {nudge.step(dt,Control(gas:0.36))}
        check(nudge.state.lampFalls==nil && nudge.state.law.level==0 &&
              dot(nudge.state.pos-pole.p,forward)<(-1.3),
              "walking-speed nudge cannot break or pass a standing pole")

        check(nudge.state.papers?.news.contains("street/blackout") != true,"a nudge creates no blackout report")
        let hit=game("hit")
        hit.state.hours=23.36
        var soundtrack=Sound.brake
        hit.sound={soundtrack=$0}
        let begin=pole.p-forward*12.1
        start(hit,.hatch,begin)
        var approached:Float=0
        for _ in 0..<244 where hit.state.lampFalls==nil {
            approached=max(approached,hit.state.speed)
            hit.step(dt,Control(gas:1))
        }
        guard let fall=hit.state.lampFalls?[id] else {
            check(false,"real bumper hit did not fall • starts \(begin), ends \(hit.state.pos) • \(approached) m/s peak")
            return
        }
        check(hit.state.lampFalls?.count==1 && hit.state.contacts==1 && hit.state.integrity<100 &&
              hit.dust.contains(where:{$0.luminous}) && !hit.roadLampOn(pole),
              "actual bumper hit gives one impact, damage, visible sparks and loss of lamp power • \(approached) m/s")
        check(abs(angle(fall.yaw))<0.65 && fall.stop>1.25 && fall.tilt(fall.start)==0 &&
              fall.tilt(fall.start+0.58)>0.31 && fall.tilt(fall.start+2)==fall.stop,
              "hinge moves in impact direction, drops and settles • yaw \(fall.yaw) • tilt \(fall.stop)")
        check(hit.state.law.level==1,"hard powered strike raises a level-one report")
        check(hit.state.papers?.news.first=="street/blackout" && soundtrack == .lampDrop,
              "the dropped night lamp rings out and makes tomorrow’s front page")
        let raised=c.obstruction(touch,0.61,absent:hit.state.roadLampFalls)
        check(length(raised)<0.004 && c.clearForFoot(pole.p,0.37,absent:hit.state.roadLampFalls),
              "broken base removes its stock bumper and foot obstruction")

        for _ in 0..<23 {hit.step(dt,Control(brake:true))}
        let mid=fall.tilt(hit.state.clock)
        try hit.saves.save(hit.state,nil)
        let loaded=game("reload")
        loaded.restore(try hit.saves.load())
        check(loaded.state.lampFalls==hit.state.lampFalls && mid>0 &&
              loaded.state.lampFalls?[id]?.tilt(loaded.state.clock)==mid &&
              !loaded.roadLampOn(pole),
              "saves and reloads exact in-progress fall and extinguished bulb")
        let oldContacts=loaded.state.contacts
        for _ in 0..<132 {loaded.step(dt,Control(brake:true))}
        for _ in 0..<164 {loaded.step(dt,Control(gas:0.52))}
        check(loaded.state.contacts==oldContacts && dot(loaded.state.pos-pole.p,forward)>3.87,
              "same car moves past the settled post without repeat damage • \(loaded.state.pos) • \(loaded.state.contacts-oldContacts) new contacts")
        check(loaded.state.lampFalls?[id]?.tilt(loaded.state.clock)==fall.stop,
              "settled tilt stops changing")

        let walk=game("walk")
        walk.state.pos=pole.p-forward*1.65
        for _ in 0..<65 {walk.step(dt,Control(movement:forward))}
        check(dot(walk.state.pos-pole.p,forward)<(-0.36),
              "ordinary walking stops at intact pole")
        walk.state.lampFalls=hit.state.lampFalls
        walk.state.clock=fall.start+LampFall.quietAfter+0.30
        for _ in 0..<60 {walk.step(dt,Control(movement:forward))}
        check(dot(walk.state.pos-pole.p,forward)>1.0 && walk.state.lampFalls?[id] != nil,
              "ordinary walking crosses the broken base after settling")

        let testMission=game("mission")
        testMission.state.lampFalls=hit.state.lampFalls
        testMission.state.clock=fall.start+5
        testMission.state.job=ActiveJob(id:4,time:60)
        start(testMission,.hatch,begin,10)
        for _ in 0..<135 {testMission.step(dt,Control(gas:1))}
        check(testMission.state.lampFalls==hit.state.lampFalls &&
              testMission.state.roadLampOn(id) && testMission.state.law.level==0 &&
              dot(testMission.state.pos-pole.p,forward)<(-1.3),
              "active job keeps the original collider and lights without another incident")

        let safety=game("occupancy")
        safety.state.lampFalls=hit.state.lampFalls
        safety.state.clock=fall.start+LampFall.repairDelay+0.05
        safety.state.pos=pole.p
        safety.step(dt,Control())
        check(!safety.state.roadLampOn(id),"repair waits for the player to clear its footprint")
        for _ in 0..<54 {safety.step(dt,Control(movement:side))}
        check(safety.state.lampFalls==nil && safety.state.roadLampOn(id) &&
              !c.clearForFoot(pole.p,0.37,absent:safety.state.roadLampFalls),
              "repair once clear restores bulb and standard collision")

        let protected=game("parked blocker")
        let van=Parked(id:94103,p:pole.p+forward*3.78,yaw:0,model:.hatch,color:0x7c837b)
        protected.state.parked.append(van)
        start(protected,.van,begin,9.1)
        for _ in 0..<135 where protected.state.lampFalls==nil {protected.step(dt,Control(gas:1))}
        if let arc=protected.state.lampFalls?[id] {
            let base=max(c.groundMesh(pole.p),c.contactY(pole.p))
            let roof=c.contactY(van.p)+van.model.height
            var clear=true
            for i in 0...60 {for j in 2...31 {
                let date=arc.start+Float(i)/60
                let q=arc.pose(pole,base,date).at(V3(0,pole.height*Float(j)/31,0))
                if q.y<roof-0.015 && van.box.distanceTo(xz(q))<(-0.015) {clear=false}
            }}
            check(clear && abs(angle(arc.yaw-fall.yaw))>0.18,
                  "parked car remains outside the actual fall arc • saved yaw \(arc.yaw), stop \(arc.stop)")
            check(protected.state.law.level==1,
                  "fast powered strike raises police attention")
        } else {check(false,"second model can hit with a parked blocker beyond the post")}

        let historic=game("old")
        var older=Run(c);older.revision=25
        try historic.saves.save(older,nil)
        let history=try historic.saves.load()
        historic.restore(history)
        check(historic.state.lampFalls==nil && historic.state.revision==Run.currentRevision,
              "missing optional pole damage migrates old roads as intact")
        let invalid=game("invalid")
        var bad=hit.state
        bad.lampFalls=[id:LampFall(start:fall.start,yaw:0,stop:2.95)]
        try invalid.saves.save(bad,nil)
        check((try? invalid.saves.load())==nil,"rejects invalid hinge state")
        let stale=game("stale")
        var moved=hit.state
        moved.lampFalls=[id+9:fall]
        try stale.saves.save(moved,nil)
        stale.restore(try stale.saves.load())
        check(stale.state.lampFalls==nil,"clears saved damage for a relocated survey fixture")
        hit.fresh()
        check(hit.state.lampFalls==nil && hit.roadLampOn(pole),"fresh journeys reset physical damage")
    }
}
