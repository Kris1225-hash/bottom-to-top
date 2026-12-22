import Foundation
import simd

extension Jobs {
    static func beforeFerryRoad(_ c:Catalog,_ check:(Bool,String)->Void) {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/V9FerryProfile",isDirectory:true)))
        var r=Run(c)
        // A revision 9 save predates Meridian's additional cars.
        r.parked=c.vehicles
        let original=r.parked.last!
        r.revision=9;r.cash=743
        let inn=FirthBank.plots.first(where:{$0.inn})!
        var car=r.parked.removeFirst()
        car.p=inn.p;car.hp=53;r.car=car;r.pos=car.p;r.speed=4
        r.parked[0].p=inn.p+V2(2,1)
        var cp=r
        cp.car=nil;cp.pos=inn.p;cp.parked.append(car)
        g.restore(Archive(run:r,checkpoint:cp,saved:Date()))
        let actual=g.state
        let other=actual.parked[0]
        guard let resumed=actual.car,let saved=g.checkpoint else {check(false,"retained V9 car and checkpoint");return}
        check(actual.revision==Run.currentRevision && actual.speed==0 && actual.pos==resumed.p &&
              resumed.id==car.id && resumed.hp==53 && actual.cash==743 && actual.parked.first(where:{$0.id==original.id})?.p==original.p &&
              resumed.box.penetration(other.box)<0 && inn.footprint.penetration(resumed.box)<0 && inn.footprint.penetration(other.box)<0,
              "V9 driver and parked car move out of the inn without losing damage, inventory or positions elsewhere")
        check(saved.revision==Run.currentRevision && length(c.obstruction(saved.pos,0.46))<0.001 &&
              saved.parked.allSatisfy{$0.box.distanceTo(saved.pos)>0.6} && saved.parked.count==c.initialFleet.count &&
              saved.parked.filter({$0.id==car.id}).count==1 &&
              saved.parked.first(where:{$0.id==car.id}).map{$0.box.penetration(inn.footprint)<0 && $0.hp==53}==true,
              "V9 checkpoint places the pedestrian on the pavement and preserves their parked car")
    }

    static func innDoor(_ c:Catalog,_ check:(Bool,String)->Void) {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/FerryDoors",isDirectory:true)))
        g.automatic=false
        let start=OldFerry.point(0,10.52)
        g.state.pos=start;g.state.yaw=OldFerry.yaw+pi
        var walk=Control()
        walk.movement=FirthBank.inland
        var high:Float=0,clear=true
        for i in 0..<135 {
            walk.jump=i==80
            g.step(1/60,walk)
            if OldFerry.inside(g.state.pos) {
                high=max(high,g.state.lift)
                if abs(c.contactY(g.state.pos)-OldFerry.level)>0.02 {clear=false}
            }
        }
        check(OldFerry.inside(g.state.pos) && OldFerry.local(g.state.pos).y<2.6 && clear &&
              high<0.639,"walk in off the quay, respect the ceiling, stand on the planks")
        walk.jump=false;walk.movement = -FirthBank.inland
        for _ in 0..<103 {g.step(1/60,walk)}
        check(OldFerry.local(g.state.pos).y>6.5,"walk back out past the fascia")
        for car in Vehicle.allCases {
            let game=Game(c,g.saves)
            game.automatic=false
            game.state.parked.removeAll{$0.id==0}
            game.enter(Parked(id:0,p:start,yaw:yawOf(FirthBank.inland),model:car,color:car.paint))
            var input=Control()
            input.gas=1
            var closest:Float=14
            for _ in 0..<206 {
                game.step(1/60,input)
                closest=min(closest,OldFerry.local(game.state.pos).y)
            }
            check(closest>4.2+car.length*0.43 && closest<8.2 && game.state.contacts>0,
                  "\(car.name) stops outside the pub")
        }
    }

    static func quayWorkers(_ c:Catalog,_ check:(Bool,String)->Void) {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/Workers",isDirectory:true)))
        g.automatic=false
        g.state.pos=FirthBank.point(3,5.24)
        g.state.hours=13
        let van=Parked(id:9785,p:FirthBank.point(-20,-4.32),yaw:FirthBank.yaw+pi/2,model:.van,color:Vehicle.van.paint)
        g.state.parked.append(van)
        g.startQuayShift()
        g.startQuayShift()
        check(g.people.compactMap{$0.quay}.sorted()==Array(QuayShift.routes.indices),"one working crew per beat, no duplicate spawns")
        var gap:Float=1e6,detour=false,turns=0,overlap=0
        for _ in 0..<2800 {
            for k in g.people.indices {
                var a=g.people[k]
                let id=a.quay!,before=a.side
                g.workQuay(&a,QuayShift.routes[id],1/60)
                if a.side != before {
                    turns+=1
                    if id==1 && before>0 && a.s < -22 {detour=true}
                }
                gap=min(gap,van.box.distanceTo(a.p))
                if length(c.obstruction(a.p,0.32))>0.002 {overlap+=1}
                g.people[k]=a
            }
        }
        check(gap>=0.546 && detour && turns>=9 && overlap==0,"crew stops short of the Parcel van and keeps clear of the gear for 46 s")
        g.people.removeAll();g.state.hours=22;g.startQuayShift()
        check(g.people.compactMap{$0.quay}.sorted()==[2,5],"two walkers work the night shift")
    }

    // This extra sweep varies the exact moment of rejoining the A9.
    // All workers share a read-only map but use separate save folders.
    static func bankTraffic(_ c:Catalog)throws {
        let delays:[Float]=[0,0.35,0.83,1.33,1.81,2.48,3.09,3.54,4.12,4.73,6.22,7.75]
        let lock=NSLock()
        var bad=0,frames=0,passed=0
        DispatchQueue.concurrentPerform(iterations:Vehicle.allCases.count) { i in
            let car=Vehicle.allCases[i]
            for delay in delays {
                let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/FerryTraffic/\(i)",isDirectory:true)))
                g.automatic=false
                let route=RoadTest.northKessock(g,car,delay)
                var hazards=0
                g.event={if $0.hasPrefix("hazard") || $0.hasPrefix("wanted") {hazards+=1}}
                while !route.finished && route.issue==nil && route.frames<12000 {
                    let input=route.tick(g)
                    g.step(1/60,input)
                }
                let ok=route.finished && route.issue==nil && route.reloaded && g.state.pos.y>31680 &&
                    hazards==0 && g.state.contacts==0 && g.state.car?.model==car && g.state.integrity==100
                lock.lock()
                frames+=route.frames
                if ok {passed+=1} else {bad+=1}
                print(ok ? "PASS":"FAIL",car.name,"delay",delay,"s •",route.frames,"steps •",hazards,"hazards •",g.state.contacts,"contacts •",route.issue ?? route.diagnostic)
                lock.unlock()
            }
        }
        print(passed,"/ \(delays.count*Vehicle.allCases.count) departures clear • \(frames) steps")
        if bad != 0 {throw JobTestError.fail("Ferry Road traffic")}
    }
}
