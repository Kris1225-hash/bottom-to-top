import Foundation
import simd

extension Jobs {
    static func highlandTests(_ c:Catalog,_ fixture:(Int)->Game,_ check:(Bool,String)->Void) {
        let w=c.world
        func start(_ p:V2,_ yaw:Float)->Game {
            let g=fixture(6)
            g.state.parked.removeAll{$0.id==0}
            g.enter(Parked(id:0,p:p,yaw:yaw,model:.rally,color:Vehicle.rally.paint))
            return g
        }
        var checks=0,protected=true,bolts=true,cooled=true
        for ground in DeerGround.all {
            for track in ground.tracks {
                for t in stride(from:track.home-0.8,through:track.end+1,by:0.25) {
                    let p=track.point(t)
                    protected = protected && DeerGround.reserved(p,0) && w.edgeDistance(p)>5 &&
                        !c.busy(p,1.2) && !HillLoch.contains(p,2) &&
                        length(c.countryCollision(p,1.2))==0 && length(c.obstruction(p,1.2))==0 &&
                        !c.fields(Tile(p)).covered(p,1.1)
                    checks+=1
                }
            }
            var herd=Herd(ground)
            let home=herd.animals.map{$0.position},eye=ground.origin-ground.forward*23
            for _ in 0..<180 {_=herd.advance(1/60,eye,11.2,47)}
            bolts = bolts && herd.alarm==0 && herd.animals.allSatisfy{$0.speed==0 && $0.alert>0.05}
            _=herd.advance(1/60,eye,84,96)
            for _ in 0..<540 {_=herd.advance(1/60,eye,11.2,47)}
            for (i,animal) in herd.animals.enumerated() {
                bolts = bolts && distance(home[i],animal.position)>24 && animal.alert>0.97
            }
            for _ in 0..<2760 {_=herd.advance(1/60,eye-ground.forward*90,11.2,47)}
            for (i,animal) in herd.animals.enumerated() {
                cooled = cooled && distance(home[i],animal.position)<0.02 && animal.alert<0.01
            }
        }
        check(protected && checks>4600,"\(checks) positions on deer tracks clear of hedges, solid trees, lanes and flocks")
        check(bolts && cooled,"All herds watch a quiet car, scatter on a horn and settle after it passes")
        let h=DeerGround.all[0],hear=h.origin-h.forward*22
        let noisy=start(hear,0)
        noisy.state.speed=21
        noisy.updateWildlife(1/60)
        let quiet=noisy.herds[0].alarm==0
        noisy.state.speed=26
        noisy.updateWildlife(1/60)
        check(quiet && noisy.herds[0].alarm>0,"Speed through Blair alarms the same deer seen on foot")
        noisy.displayed=noisy.state
        noisy.step(1/60,Control())
        check(noisy.displayed==nil && noisy.visible.pos==noisy.state.pos,"Fixed step retires the last interpolated view")
        noisy.resetScene()
        check(noisy.herds.allSatisfy{$0.alarm==0} && noisy.hornClock==0,"Retry clears transient herd alarm and horn")
        let foot=fixture(6),blair=V2(1440.3375,26683.227)
        let legacy=try? JSONDecoder().decode(Run.self,from:JSONEncoder().encode(foot.state))
        check(legacy != nil && legacy?.sightings==nil,"A pre-survey journey decodes with an empty checklist")
        var reachable=SurveyLens.sites.count==9 && SurveyLens.opportunities==15
        for site in SurveyLens.sites {
            reachable = reachable && foot.pin(site.p) && foot.state.pin.map{distance($0,site.p)<70}==true
        }
        check(reachable,"All nine atlas pins route to a road in reach of the herd")
        foot.target(nil)
        foot.state.pos=w.nearest(h.origin,extended:true).pos
        foot.action()
        check(foot.nearbyHerd==0 && foot.lens==nil && foot.notice.contains("verge"),"No shutter while standing in traffic")
        foot.state.pos=blair
        foot.state.law.level=1
        foot.action()
        check(foot.nearbyHerd==nil && foot.lens==nil,"Lose the patrol first")
        foot.state.law=Law()
        foot.action()
        check(foot.lens?.ground==0 && foot.state.job==nil,"Free roam can open the camera without a delivery")
        let starting=foot.state.cash
        for i in DeerGround.all.indices {
            let needed=SurveyLens.unrecorded(i,foot.state.sightings ?? 0)
            if needed.stag {_=foot.fileRecord(i,true)}
            _=foot.fileRecord(i,false);_=foot.fileRecord(i,false)
        }
        check(foot.state.sightings?.nonzeroBitCount==15 && foot.state.cash==starting+6*175+9*110,
              "All fifteen marks pay once, even after repeat photographs")
        let delivery=fixture(6)
        delivery.action();delivery.action()
        delivery.state.job?.stage=1;delivery.state.pos=blair
        delivery.action()
        let before=delivery.state.job?.time ?? 0
        for _ in 0..<60 {delivery.step(1/60,Control())}
        check(delivery.lens?.ground==0 && abs((delivery.state.job?.time ?? 0)-before+1)<0.005,"Camera keeps the delivery clock running")
        _=delivery.fileRecord(0,false)
        delivery.lens=nil
        delivery.state.speed=23.1
        delivery.updateJob(8)
        let ignored=delivery.state.job?.over==0
        delivery.state.speed=26
        delivery.updateJob(2.1);delivery.state.speed=0;delivery.updateJob(4)
        delivery.state.speed=27;delivery.updateJob(2.8)
        let passed=delivery.mode == .street
        delivery.updateJob(0.15)
        check(ignored && passed && delivery.mode == .failed("You spooked the herd"),"Five cumulative seconds above 52 mph fail the survey run")
        delivery.retry()
        check(delivery.state.job?.stage==0 && delivery.state.job?.bits==0 && delivery.state.job?.over==0 &&
              delivery.lens==nil && delivery.state.sightings==nil && delivery.state.cash==starting,
              "Retry restores the original marks, cash, gate and grace period")
        let level=HillLoch.level
        // Test the terrain at driving height. Include three targets, so a
        // spit cutting off one of the bays doesn't invalidate the test.
        func sightline(_ p:V2)->Bool {
            let eye=c.groundMesh(p)+3
            for i in [-114,0,125] {
                let q=HillLoch.center+V2(0,Float(i))
                var blocked=false
                for k in 1..<60 {
                    let t=Float(k)/60
                    if c.groundMesh(lerp(p,q,t))>mix(eye,level,t) {blocked=true;break}
                }
                if !blocked {return true}
            }
            return false
        }
        for alt in [false,true] {
            let frame=w.sample(w.main,w.place("dal",-98).s)
            let g=start(frame.p,yawOf(frame.f))
            let t=Trail.glen(w,byLoch:alt)
            let pilot=RoadTest(g,part:"intro")
            pilot.actions=[.drive(t)]
            var samples=0,visible=0,offRoad=0
            while !pilot.finished && pilot.issue==nil && pilot.frames<10000 {
                let u=pilot.tick(g)
                if pilot.finished || pilot.issue != nil {break}
                g.step(1/60,u)
                let p=g.state.pos
                if w.edgeDistance(p)>0 {offRoad+=1}
                if pilot.frames%10==0 && p.y>28100 && p.y<28600 {
                    samples+=1
                    if sightline(p) {visible+=1}
                }
            }
            check(pilot.finished && pilot.issue==nil && offRoad==0 && g.state.integrity==100,
                  "\(t.title) • \(pilot.frames) ticks to Newtonmore on tarmac without damage")
            check(samples>120 && visible*5>samples*4,"\(t.title) • loch visible against terrain on \(visible) / \(samples) samples")
        }
        let q=HillLoch.center
        var dry=q-V2(96,0),wet=q
        for _ in 0..<20 {
            let p=(dry+wet)*0.5
            if c.groundMesh(p)<level-0.095 {wet=p} else {dry=p}
        }
        let walker=fixture(6)
        walker.state.pos=dry-V2(4,0)
        for _ in 0..<94 {walker.step(1/60,Control(run:true,movement:V2(1,0)))}
        check(!walker.floorHazard(walker.state.pos) && distance(walker.state.pos,dry)<0.2 && walker.floorHazard(wet),
              "Feet stop at the visible loch shore")
        let driver=start(dry-V2(5,0),pi/2)
        driver.state.speed=12
        for _ in 0..<64 {
            driver.step(1/60,Control(gas:1))
            if driver.state.contacts>0 {break}
        }
        check(!driver.floorHazard(driver.state.pos) && driver.state.speed<0 && driver.state.integrity==96,
              "Car bounces back onto the strand")
        let parked=start(dry-V2(0.6,0),0)
        parked.toggleVehicle()
        check(!parked.state.driving && parked.state.pos.x<dry.x-1.2 && !parked.floorHazard(parked.state.pos),
              "Exit on the dry side when the driver's door opens into water")
    }
}
