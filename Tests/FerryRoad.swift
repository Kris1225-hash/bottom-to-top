import Foundation
import simd

extension Jobs {
    static func beforeFerryRoad(_ c:Catalog,_ check:(Bool,String)->Void) {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/V9FerryProfile",isDirectory:true)))
        var r=Run(c)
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
              resumed.id==car.id && resumed.hp==53 && actual.cash==743 && actual.parked.last?.p==original.p &&
              resumed.box.penetration(other.box)<0 && inn.footprint.penetration(resumed.box)<0 && inn.footprint.penetration(other.box)<0,
              "V9 driver and parked car move out of the inn without losing damage, inventory or positions elsewhere")
        check(saved.revision==Run.currentRevision && length(c.obstruction(saved.pos,0.46))<0.001 &&
              saved.parked.allSatisfy{$0.box.distanceTo(saved.pos)>0.6} && saved.parked.count==c.vehicles.count &&
              saved.parked.last!.id==car.id && saved.parked.last!.box.penetration(inn.footprint)<0,
              "V9 checkpoint places the pedestrian on the pavement and preserves their parked car")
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
