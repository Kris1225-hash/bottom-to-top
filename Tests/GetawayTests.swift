import Foundation
import simd

extension Jobs {
    static func getawayTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let bank=SaveBank(URL(fileURLWithPath:"Build/GetawayCheck",isDirectory:true))
        let g=Game(c,bank)
        g.automatic=false
        let outside=Coinage.point(4.4,9.47),hidden=Coinage.point(4.54,6.72)
        let watcher=Coinage.point(4.7,12.35),arch=Coinage.point(0.2,6.2)
        let original=Parked(id:17000,p:outside,yaw:pi,model:.van,color:Vehicle.van.paint)
        g.enter(original)
        g.wanted(2,"Test dispatch")
        g.state.law.cops=[Police(p:watcher,yaw:pi,speed:0)]
        g.state.law.spawn=100
        g.state.pos=hidden;g.state.car=nil
        g.updateLaw(1/60)
        check(!g.state.law.seen && g.state.law.report?.p==outside && g.state.law.getaway?.reported == .driver(original.id,.van) &&
              g.state.law.getaway?.contact == .unmatched,"exiting behind the market wall leaves the van on the radio")
        let cold=g.state.law.cold
        g.state.pos=arch
        g.updateLaw(1/60)
        check(!g.state.law.seen && g.state.law.cold==cold && g.state.law.getaway?.contact == .checking,
              "an unfamiliar pedestrian in the arch draws a check before a positive ID")
        g.state.pos=hidden
        g.updateLaw(1/60)
        check(g.state.law.getaway?.scrutiny==0 && g.state.law.cold>cold,"breaking sight cancels the check and resumes the escape")
        g.state.pos=arch
        let changed=Parked(id:17001,p:arch,yaw:pi,model:.coupe,color:Vehicle.coupe.paint)
        g.enter(changed)
        var law=g.state.law
        law.cops=[Police(p:watcher,yaw:pi,speed:0)]
        for _ in 0..<100 {_=g.classifyPatrolSightings(&law,1/60)}
        check(law.getaway?.reported == .driver(changed.id,.coupe) && law.getaway?.contact == .sighted,
              "a sustained close look identifies the replacement car")
        let copy=try JSONDecoder().decode(Law.self,from:JSONEncoder().encode(law))
        check(copy.getaway?.reported==law.getaway?.reported && copy.getaway?.earlierReports.contains(.driver(original.id,.van))==true,
              "saving mid-chase preserves the current and earlier descriptions")
        g.enter(original);g.state.pos=arch
        law.seen=false
        check(g.classifyPatrolSightings(&law,1/60)==[true],"returning to a reported vehicle restores instant recognition")
        g.state.car=nil;law.seen=true;law.report=TracePoint(p:arch,yaw:0)
        check(g.classifyPatrolSightings(&law,1/60)==[true] && law.getaway?.reported == .pedestrian,
              "a crew watching the exit immediately radios the change to foot")
        g.state.law.cops=[]
        for _ in 0..<375 {g.updateLaw(1/60)}
        check(g.state.law.level==0 && g.state.escapes==1 && g.state.law.getaway==nil,
              "staying unidentified clears a level-two search and awards one escape")
        let empty=try JSONDecoder().decode(Law.self,from:JSONEncoder().encode(Law()))
        check(empty.getaway==nil,"a law record without getaway state uses the original pursuit")
        g.state.job=ActiveJob(id:1,time:70)
        g.state.law=Law();g.wanted(2,"Ledger alarm")
        check(g.state.law.getaway==nil,"a scripted alarm leaves the contract pursuit intact")
        g.state.job=nil;g.state.law=Law()
        g.enter(original);g.wanted(3,"Test roadblock")
        law=g.state.law
        var deployed=false
        for road in c.world.roads where road.trunk && road.meters>400 {
            let frame=road.sample(106,offset:-road.style.lane)
            g.state.pos=frame.p
            law.cops=[Police(p:frame.p-frame.f*28,yaw:yawOf(frame.f),speed:8),
                      Police(p:frame.p-frame.f*55,yaw:yawOf(frame.f),speed:8)]
            let report=TracePoint(p:frame.p,yaw:yawOf(frame.f))
            if g.deployRoadblock(&law,report) {deployed=true;break}
        }
        check(deployed && law.cops.count==3 && law.getaway?.roadblock==law.cops.first?.p && (law.getaway?.blockWarning ?? 0)>0,
              "a three-unit motor pursuit places a marked stationary car ahead and warns the player")
        guard deployed,let cop=law.cops.first else {return}
        g.state.pos=cop.p-dir(cop.yaw)*4.5
        g.state.yaw=cop.yaw;g.state.speed=12
        g.roadblockContact(cop,OBB(g.state.pos,V2(original.model.width,original.model.length),g.state.yaw))
        let hull=OBB(g.state.pos,V2(original.model.width,original.model.length),g.state.yaw)
        check(hull.penetration(cop.hull)<=0 && g.state.speed<12 && g.state.integrity<100,
              "the roadblock stops and damages a car that strikes it")
    }
}
