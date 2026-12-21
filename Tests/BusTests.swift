import Foundation
import simd

func busTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
    let bank=SaveBank(URL(fileURLWithPath:"Build/WrenRoadBook"))
    let g=Game(c,bank)
    g.automatic=false;g.weather = .staged
    let service=c.steel
    guard let bay=c.vehicles.first(where:{$0.model == .wren}) else {throw JobTestError.fail("missing bus")}
    check(bay.id==c.vehicles.count-1 && bay.p==service.bay && service.depot.lane.id != service.terminal.lane.id,
          "Append the Wren without changing any other fleet ID")
    let road=c.world.roads[service.depot.lane.id]
    check(road.code=="RIVER ST" && c.paved(bay.p) && c.world.nearest(bay.p,extended:true).edge>bay.model.width,
          "Depot is clear of both lanes")
    let d=service.depot
    for east in [false,true] {
        let order=SteelValley.order(east)
        check(order.prefix(2)==[0,1] && order.last==7 && order.count==Set(order).count,"Both services share the works and terminus")
    }
    for s in service.stops {
        let dock=OBB(s.dock,V2(bay.model.width,bay.model.length),s.yaw)
        let walls=c.walls[Tile(s.dock,32)] ?? []
        let road=c.world.roads[s.lane.id]
        let crossing=c.zebras[road.id]?.at(road,s.lane.reverse)
        check(walls.allSatisfy{$0.shape.penetration(dock) < -0.35} && abs((crossing ?? -100)-s.distance)>30,
              s.title+" door landing clear of furniture and crossings")
        check((-12...12).allSatisfy{c.clearForFoot(s.point(-1.59,Float($0)*0.42),0.405)},
              s.title+" continuous footway and room for passengers")
        check(c.clearForFoot(s.point(-3.11,0.28),0.34) && !c.clearForFoot(s.point(-3.95,0.28),0.34) &&
              !c.clearForFoot(s.flag,0.19),s.title+" accessible shelter, solid bench and post")
        check(c.paved(s.shelter) && c.paved(s.point(-3.34,1.17)),s.title+" apron under the canopy")
    }
    var walk=Run(c)
    walk.pos=service.stops[2].flag;walk.revision=17;walk.cash=332
    walk.bike=Bicycle()
    walk.bike?.stand=service.stops[1].shelter
    var parkedCar=walk
    parkedCar.pos=service.office
    parkedCar.car=parkedCar.parked.removeFirst()
    parkedCar.car?.p=service.office;parkedCar.car?.hp=77
    g.restore(Archive(run:walk,checkpoint:parkedCar,saved:Date()))
    check(c.clearForFoot(g.state.pos,0.39) && g.state.cash==332 && g.state.pos != walk.pos,
          "Move a V17 saved walker out of a flagpole")
    let before=try require(g.checkpoint,"V17 retry")
    check(before.pos != service.office && before.car?.p==before.pos && before.car?.hp==77,"Move a V17 driven car outside the time office")
    if let bike=g.state.plover.box {
        check((c.walls[Tile(bike.p,32)] ?? []).allSatisfy{$0.shape.penetration(bike)<0},"V17 parked bike clears the new bench")
    } else {check(false,"Preserve V17 parked bike")}
    for x:Float in [-10.45,-8.6,-7,-5.5,-3.71] {
        let clear=(-10...10).allSatisfy{z in
            let p=d.point(x,Float(z))
            return c.paved(p) && c.groundMesh(p)<grade(p.y)+0.176
        }
        check(clear,"Depot paving above the terrain on cross section "+String(x))
    }
    var foot=Run(c)
    foot.pos=bay.p;foot.revision=16;foot.cash=714
    foot.parked.removeAll{$0.id==bay.id}
    var car=foot
    car.car=car.parked.removeFirst();car.car?.p=bay.p;car.car?.yaw=bay.yaw;car.car?.hp=64
    car.yaw=bay.yaw
    try bank.save(foot,car)
    g.load()
    let parked=g.state.parked.filter{$0.id==bay.id}
    check(g.state.revision==Run.currentRevision && g.state.pos==foot.pos && g.state.cash==714 &&
          parked.count==1 && parked[0].box.distanceTo(foot.pos)>0.9,"Saved walker has room at the new depot")
    let checkpoint=try require(g.checkpoint,"Depot retry point")
    let vehicle=try require(checkpoint.car,"Occupied depot")
    let extra=checkpoint.parked.filter{$0.id==bay.id}
    check(checkpoint.revision==Run.currentRevision && checkpoint.pos==car.pos && vehicle.hp==64 && extra.count==1 &&
          vehicle.box.penetration(extra[0].box)<(-0.52),"V16 checkpoint retains the player's parked-up car")
    g.store();g.load()
    check(g.state.parked.filter{$0.id==bay.id}.count==1 && g.checkpoint?.parked.filter{$0.id==bay.id}.count==1,
          "Wren migration is idempotent in both save slots")
    var drive=Run(c)
    drive.pos=d.point(-2.66,2.53);drive.yaw=d.yaw-0.65
    g.restore(Archive(run:drive,checkpoint:nil,saved:Date()))
    g.toggleVehicle()
    check(g.state.car?.id==bay.id && g.transfer?.side==1 && !g.state.parked.contains(where:{$0.id==bay.id}),
          "Approach the Wren at the offside service door")
    drive.pos=d.point(-6.49,2.60)
    g.restore(Archive(run:drive,checkpoint:nil,saved:Date()))
    g.toggleVehicle()
    check(g.state.car?.id==bay.id && g.transfer?.sliding==true && g.state.vehicleIDs==[8],
          "Approach the Wren through the nearside plug doors")
    for _ in 0..<170 {g.step(1/60,Control())}
    check(g.transfer==nil && g.state.driving && g.state.contacts==0 && length(g.state.pos-bay.p)<0.01,
          "Wren stationary after boarding, clear of parked cars and pavement")
    g.store();g.toggleVehicle()
    check(g.state.parked.filter{$0.id==bay.id}.count==1 && !g.state.driving && bay.box.distanceTo(g.state.pos)>0.7,
          "Exit the Wren onto a clear slab")
    g.load()
    check(g.state.driving && g.state.car?.model == .wren && g.state.car?.id==bay.id && g.state.parked.allSatisfy{$0.id != bay.id},
          "Road book restores a driven Wren by ID")
}
