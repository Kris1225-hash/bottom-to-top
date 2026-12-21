import Foundation
import simd

func cinemaTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
    let w=c.world
    let bank=SaveBank(URL(fileURLWithPath:"Build/FilmRoadBook"))
    let g=Game(c,bank)
    g.automatic=false;g.weather = .staged
    func tick(_ n:Int=1,_ input:Control=Control()) {for _ in 0..<n {g.step(1/60,input)}}
    func atShop(){
        g.fresh();g.state.pos=Redway.shop
        g.resetScene();g.refresh()
    }
    for road in Redway.Branch.allCases {
        var samples=0
        var clearance:Float = .infinity,rise:Float=0,margin:Float = .infinity
        var seated=true
        for (a,b) in zip(road.nodes,road.nodes.dropFirst()) {
            let n=Int(ceil(distance(a,b)*10)),f=unit(b-a)
            for i in 0...n {
                let p=lerp(a,b,Float(i)/Float(n))
                for wall in c.walls[Tile(p,32)] ?? [] {
                    clearance=min(clearance,wall.shape.distanceTo(p))
                }
                rise=max(rise,abs(c.contactY(p+f*0.05)-c.contactY(p-f*0.05)))
                margin=min(margin,w.edgeDistance(p)-Redway.width(p))
                seated=seated && c.paved(p) && c.clearForFoot(p,0.47)
                samples+=1
            }
        }
        check(seated && clearance>2 && rise<0.011,"Redway \(road) clear over \(samples) samples at 0.1 m, rise \(rise), gap \(clearance)")
        check(margin>0.05,"Redway \(road) asphalt stays clear of V6 and motor traffic, edge \(margin)")
    }
    var doors=0,art=0,service=true
    for tile in c.tiles.keys.sorted() where Redway.near(tile.mid,98) {
        for lot in c.tiles[tile] ?? [] where lot.frontage == .grid && Redway.near(lot.p,31) {
            let plan=StreetPlan(lot,.grid)
            for bay in 0..<plan.bays {
                for panel in Redway.panels(lot,plan,bay) {
                    guard panel.work == .lobby else {art+=1;continue}
                    let step=panel.p+panel.f*0.79
                    let rise=lot.height+panel.fitY*0.06-c.contactY(step)
                    service=service && c.clearForFoot(step,0.39) && c.paved(step)
                        && rise<0.145 && rise>0 && panel.fitY*2.12>=2.01
                    doors+=1
                }
            }
        }
    }
    check(service && doors>72 && art>=5,"\(doors) doors on paving, \(art) murals and pedestrian clearance at each rain hood")
    let paths=c.redwayWalks.filter{$0.half<1.3}
    check(paths.count>25 && paths.allSatisfy{path in
        let at=path.p+path.f*path.depth
        return (Redway.onPath(at) || Redway.landings.contains{$0.shape.distanceTo(at)<0.001})
            && (0...18).allSatisfy{c.clearForFoot(path.p+path.f*(Float($0)*path.depth/18),0.435)}
    },"\(paths.count) unobstructed garden links to the redway or a neighbouring square")
    g.state.pos=Redway.centre;g.state.hours=14.25;g.resetScene()
    g.startGardenWalks();g.startGardenWalks()
    let routes=c.gardenRoutes
    check(routes.count>=12 && g.people.compactMap{$0.garden}.sorted()==Array(routes.indices),"One walker on each of \(routes.count) garden routes")
    var base:Float=10,yield:Float=10,wall:Float=10,allPaved=true
    var samples=0
    for route in routes {
        let n=Int(ceil(route.distance*12))
        for i in 0...n {
            let s=route.distance*Float(i)/Float(n)
            for step:Float in [0,0.417] {
                let p=route.sample(s,step)
                let width=sqrt(Redway.links[Tile(p,16)]?.map{$0.distance2(p)}.min() ?? 36)
                if step==0 {base=min(base,width);allPaved=allPaved && c.paved(p)}
                else {yield=min(yield,width)}
                for slab in c.walls[Tile(p,32)] ?? [] {wall=min(wall,slab.shape.distanceTo(p))}
                samples+=1
            }
        }
    }
    check(wall>0.45 && allPaved && base>1.16 && yield>1.55,"\(samples) walker samples, minimum wall \(wall) m, centre \(base) m, yielding \(yield) m")
    if let i=g.people.firstIndex(where:{$0.garden==1}) {
        var actor=g.people[i]
        let path=routes[1],metres=path.distance*0.52
        actor.s=metres;actor.p=path.sample(metres);actor.timer=0;actor.side=1
        let h=actor.p
        g.people=[actor];g.crowdClock=15
        g.state.bike=Bicycle()
        g.state.bike?.stand=nil
        g.state.pos=h+V2(-4,-1.28);g.state.yaw=yawOf(h-g.state.pos)
        g.hornClock=0.41
        for _ in 0..<45 {g.updateTraffic(1/60)}
        let out=g.people[0].verge
        g.hornClock=0
        for _ in 0..<213 {g.updateTraffic(1/60)}
        let back=g.people[0]
        check(out>0.4 && back.verge<0.01 && back.s>metres+2,"A cyclist's bell shifts the walker to the verge and releases them")
    }
    let props=c.redwayProps.values.flatMap{$0}
    check(props.allSatisfy{a in
        props.allSatisfy{b in a.p==b.p || a.box.penetration(b.box)<=0}
    },"The projector, screens, racks, garden, trees and lights have separate footprints")
    for site in [Redway.start,Redway.short,Redway.long,Redway.finish] {
        let p=c.site(site).interaction
        check(c.clearForFoot(p,0.399) && !Redway.onPath(p,0.1),"Free access from the front of \(site)")
    }
    atShop()
    check(g.closest?.id==Redway.start && !g.state.motoring,"The film club starts on foot at Freehub")
    var earlier=Bicycle()
    earlier.stand=V2(29.6,41.4);earlier.odometer=87
    g.state.bike=earlier;g.action();g.action();tick()
    check(g.deliveringFilm && g.state.bike?.stand==Bicycle.depot && g.bikeInReach && g.state.bike?.odometer==87,"Recall the actual Plover, retain mileage")
    g.toggleVehicle();tick(8)
    check(g.state.cycling && g.nav.distance>149 && g.nav.distance<169,"Outbound line uses the redway rather than the car network")
    g.target(nil);tick()
    check(g.goal?.id==Redway.long && g.nav.distance>300,"The second choice redraws the longer red loop")
    try bank.save(g.state,g.checkpoint);g.restore(try bank.load())
    check(g.state.cycling && g.goal?.id==Redway.long,"Save and reload the route choice on the bike")
    g.abandon()
    check(g.state.job==nil && g.state.bike?.stand==earlier.stand && g.state.pos==Redway.shop,"Cancellation puts the original borrowed bike back")
    atShop()
    g.action();g.action();g.state.job?.time=0.005;tick()
    if case .failed=g.mode {check(true,"Late print fails the job")} else {check(false,"Late print fails the job")}
    g.retry()
    check(g.mode == .street && g.state.job?.time==149 && g.state.pos==Redway.shop,"Retry at Freehub starts a full shift")
    g.state.pos=Redway.west
    g.refresh();g.toggleVehicle();tick()
    check(!g.state.motoring,"The film run cannot board cars at an archive")
    g.action()
    check(g.state.job?.stage==0 && g.state.job?.film?.open==false,"The locker ignores an empty hand")
    for far in [false,true] {
        atShop()
        g.action();g.action();g.toggleVehicle()
        let p=far ? Redway.east:Redway.west
        let at=far ? Redway.eastBox:Redway.westBox
        let facing=far ? V2(1,0):V2(0,-1)
        g.state.pos=p
        g.state.yaw=far ? pi:pi/2
        var bell=Control();bell.horn=true
        tick(52,bell)
        if far {
            check(g.state.job?.film?.rings==1 && g.state.job?.film?.open==false,"One held bell cannot release the two-ring print")
            tick(250)
            check(g.state.job?.film?.rings==0,"Late second ring resets the Starlight bell")
            tick(1,bell);tick(21)
            try bank.save(g.state,g.checkpoint);g.restore(try bank.load())
            check(g.state.job?.film?.rings==1,"The first bell survives a mid-call save")
            tick(1,bell);tick(44)
        }
        check(g.state.job?.film?.open==true && g.state.job?.film?.far==far,"Correct bell opens the shutter")
        g.action()
        check(g.state.cycling && g.state.job?.stage==0,"Taking film requires stepping down")
        g.toggleVehicle();tick(74)
        g.state.pos=at-facing*1.12;g.refresh();g.action()
        check(g.state.job?.stage==0,"No reaching through the back of the archive")
        g.state.pos=at+facing*1.48;g.refresh();g.action()
        check(g.state.job?.stage==1 && g.state.job?.bonus==(far ? 550:0) && g.state.validCinema,"One film tin on the carrier with the right fee")
        g.state.pos=Redway.console;g.action()
        check(!g.state.projecting,"Leaving the bike behind does not deliver the tin")
        g.state.bike?.stand=Redway.stand;g.refresh();g.action()
        check(g.state.projecting && g.state.validCinema && g.state.show?.far==far,"Film arrives at its own projector")
        g.action()
        var wrong=Control();wrong.gas=1
        for _ in 0..<241 {
            if (g.state.show?.tears ?? 0)>0 {break}
            tick(1,wrong)
        }
        let damaged=g.state.show
        g.leaveLamp()
        check(damaged?.tears==1 && !g.state.projecting && g.state.validCinema,"Step away with one repair on the print")
        try bank.save(g.state,g.checkpoint);g.restore(try bank.load())
        var forged=g.state
        forged.job?.film?.stopped?.tears=3
        check(!forged.validCinema,"Reject a spoiled print stored on the rack")
        g.action()
        check(g.state.show?.frames==damaged?.frames && g.state.show?.tears==1 && g.state.show?.speed==damaged?.speed && g.state.validCinema,"Reload and rethread without resetting the print or its damage")
        tick(590,wrong)
        if case .failed=g.mode {check(true,"Third torn splice ends the show")} else {check(false,"Third torn splice ends the show")}
        g.retry()
        check(!g.state.projecting && g.state.job?.stage==0 && g.bikeInReach,"A failed projection can restart the whole delivery")
        g.state.job?.film=FilmRun(far:far,rings:far ? 2:1,shutter:0.5,routeB:far)
        g.state.job?.stage=1;g.state.job?.bonus=far ? 550:0
        g.state.pos=Redway.console;g.state.bike?.stand=Redway.stand;g.action()
        let money=g.state.cash,seconds=g.state.job?.time
        g.action();tick(198)
        let before=g.state.show
        try bank.save(g.state,g.checkpoint);g.restore(try bank.load())
        check(g.state.show?.frames==before?.frames && g.state.show?.frames ?? 0>56 && g.state.job?.time==seconds,"Freeze delivery time at a saved film frame")
        for _ in 0..<2440 {
            guard let lamp=g.state.show else {break}
            var change=Control()
            change.gas=clamp((lamp.target-lamp.speed)*0.72,-1,1);tick(1,change)
        }
        check(!g.state.projecting && g.state.job==nil && g.state.cash==money+(far ? 1700:1150) && g.state.prints==(far ? 2:1),"Credit the right screening and fee")
        g.action();g.action()
        check(g.state.show?.replay==true && g.state.show?.far==far && g.state.validCinema,"Replay an unlocked reel without a second delivery")
        g.action();tick(2100)
        check(g.state.show==nil && g.state.cash==money+(far ? 1700:1150),"A free screening ends normally without a second payout")
        g.state.prints=3;g.action();g.lampChoice()
        check(g.state.show?.far==true && g.state.show?.replay==true,"Both films can be selected from a full archive")
        g.leaveLamp()
    }
    var old=Run(c);old.revision=14;old.pos=Redway.lantern;old.bike=Bicycle(stand:Redway.eastBox)
    var car=old.parked.removeFirst()
    let untouched=old.parked.last!
    car.p=Redway.screen
    old.parked.append(car)
    g.restore(Archive(run:old,checkpoint:nil,saved:Date()))
    let moved=g.state
    check(moved.revision==Run.currentRevision && c.clearForFoot(moved.pos,0.4) && moved.bike?.stand != Redway.eastBox,"An old walker and bicycle clear new street furniture")
    check(moved.parked.last?.p != car.p && moved.parked.first(where:{$0.id==untouched.id})?.p==untouched.p,"Only intersecting vehicles move on upgrade")
    let board=c.roadGuide.signs.first{$0.key=="lizard-n"}!, left=board.feet[0], right=board.feet[1]
    var pedestrian=Run(c);pedestrian.revision=15
    pedestrian.pos=left.p;pedestrian.bike=Bicycle(stand:right.p)
    let normal=pedestrian.parked[5]
    var driver=Run(c);driver.revision=15
    var van=driver.parked.removeFirst()
    van.p=left.p;driver.car=van;driver.pos=left.p;driver.speed=12
    try bank.save(pedestrian,driver)
    g.restore(try bank.load())
    check(g.state.revision==Run.currentRevision && c.clearForFoot(g.state.pos,0.40)
          && g.state.bike?.stand != right.p && g.state.parked[5].p==normal.p,
          "A version 15 parking spot survives unless it overlaps a signpost")
    let resume=g.checkpoint!
    check(resume.revision==Run.currentRevision && resume.pos != left.p && resume.speed==0
          && resume.car?.id==van.id && resume.car?.p==resume.pos
          && board.feet.allSatisfy{$0.penetration(resume.car!.box)<0},
          "Clear both gantry feet when restoring a driver in a retry checkpoint")
    try bank.save(g.state,resume)
    g.restore(try bank.load())
    check(g.checkpoint?.pos==resume.pos,"A converted signpost checkpoint does not move on subsequent loads")
    var corrupt=Run(c)
    corrupt.show=Projector(far:true,replay:true)
    check(!corrupt.validCinema,"Cannot open a projector away from the square")
    corrupt.show=nil;corrupt.prints=1
    check(!corrupt.validCinema,"Locked copies are rejected")
}
