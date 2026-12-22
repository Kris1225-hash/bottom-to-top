import Foundation
import simd

enum PaperRouteTests {
    private static let areas=[
        "lizard","truro","west","mk","yorkshire","cumbria",
        "glasgow","highlands","wick","belfast","orkney","scilly"
    ]

    static func run(_ c:Catalog,_ check:(Bool,String)->Void) {
        let places=PaperRoute.places(c),w=c.world
        let departures=Set(["shop2","shop3","shop6","shop8","shop9"])
        let groups=Dictionary(grouping:places,by:\.area)
        check(Set(groups.keys)==Set(areas) && groups.values.allSatisfy{(3...6).contains($0.count)} &&
              (36...56).contains(places.count),"The Wrapper covers all twelve editions")
        let kiosks=places.filter{$0.kind == .kiosk}
        check((4...8).contains(kiosks.count) && Set(kiosks.map(\.area)).count>=4,
              "Kiosks are a minority and spread across editions")
        check(Set(places.map(\.id)).count==places.count &&
              places.map(\.id)==PaperRoute.places(c).map(\.id) &&
              zip(places,PaperRoute.places(c)).allSatisfy{$0.p==$1.p && $0.board==$1.board && $0.yaw==$1.yaw},
              "Fixed IDs and poses survive repeated catalogue queries")

        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/PaperRegression",isDirectory:true)))
        g.automatic=false;g.routeEnabled=false;g.crowdClock=3600;g.weather = .fixed
        var approaches=[Int:V2]()
        var footing=[Int](),overlap=[Int](),walkers=[Int](),visibility=[Int](),doors=[Int](),reserved=[Int]()
        var minimumEdge=Float.infinity,maxGrade:Float=0
        for place in places {
            let y=c.contactY(place.p)
            var bodies=[(place.box,y)]
            if let board=place.boardBox,let h=place.boardHeight {bodies.append((board,h))}
            let normal=dir(place.yaw)
            if !place.yaw.isFinite || !place.h.isFinite || abs(y-place.h)>0.002 ||
                (place.board==nil) != (place.boardHeight==nil) ||
                !c.clearForFoot(place.stand,0.45) || g.floorHazard(place.stand) ||
                abs(c.contactY(place.stand)-place.h)>0.22 {
                footing.append(place.id)
            }
            if let board=place.boardBox,place.box.penetration(board) > -0.22 ||
                board.distanceTo(place.stand)<0.49 {
                overlap.append(place.id)
            }
            for (i,entry) in bodies.enumerated() {
                let (body,h)=entry
                if !h.isFinite || abs(h-c.contactY(body.p))>0.002 {footing.append(place.id)}
                let footprint=sample(body)
                let edge=footprint.map(w.pedestrianEdge).min() ?? 0
                minimumEdge=min(minimumEdge,edge)
                let slopes=footprint.map{abs(c.contactY($0)-h)}
                maxGrade=max(maxGrade,slopes.max() ?? 0)
                if slopes.contains(where:{$0>(i>0 ? 0.075:0.12)}) ||
                    footprint.contains(where:{g.floorHazard($0) || LongStay.isWater($0) ||
                        length_squared(c.countryCollision($0,0.12))>0.003}) {
                    footing.append(place.id)
                }
                let scripted=c.gardenRoutes.contains {route in
                    zip(route.bends,route.bends.dropFirst()).contains {a,b in
                        let t=nearestT(body.p,a.p,b.p)
                        return body.distanceTo(lerp(a.p,b.p,t))<0.48
                    }
                }
                if edge<2.48 || footprint.contains(where:{Redway.onPath($0,0.40)}) || scripted {
                    walkers.append(place.id)
                }
                if (c.walls[Tile(body.p,32)] ?? []).contains(where:{$0.type != PaperRoute.wallType && body.penetration($0.shape) > -0.25}) ||
                    c.driveways.contains(where:{$0.intersects(body)}) ||
                    c.markers.contains(where:{ marker in
                        let stop=marker.type == .garage && departures.contains(marker.id)
                        return body.distanceTo(marker.p)<(stop ? 14.5:2.0)
                    }) ||
                    places.contains(where:{$0.id != place.id &&
                        (body.penetration($0.box) > -0.38 ||
                         $0.boardBox.map{body.penetration($0) > -0.38}==true)}) {
                    overlap.append(place.id)
                }
                let busStops=c.steel.stops.contains {stop in
                    let dock=OBB(stop.dock,V2(Vehicle.wren.width,Vehicle.wren.length),stop.yaw)
                    let footway=(-12...12).contains {n in
                        body.distanceTo(stop.point(-1.59,Float(n)*0.42))<0.405
                    }
                    return body.penetration(dock) > -0.35 || footway ||
                        body.distanceTo(stop.point(-3.11,0.28))<0.34 || body.distanceTo(stop.flag)<0.40
                }
                let truckApproach=OBB(V2(5881.5,8558),V2(97,12))
                // The market has a level, paved floor but the parcel routes
                // run straight across the room, including through the arches.
                let alleys:[Float]=[-9,9]
                let blocking=alleys.contains { x in
                    let aisle=OBB(Coinage.point(x,2.775),V2(0.83,17.28),Coinage.yaw)
                    return body.penetration(aisle)>0
                }
                let access=c.walks.contains { walk in
                    let near=nearestT(body.p,walk.record,walk.kerb)
                    return body.distanceTo(lerp(walk.record,walk.kerb,near))<1.10
                }
                if body.penetration(Coinage.floor) > -0.74 || blocking || access {overlap.append(place.id)}
                if busStops || CairnSheets.sites.contains(where:{body.penetration($0.pad) > -0.42}) ||
                    LongStay.hardscape.contains(where:{$0.slab.service && body.penetration($0.reservation) > -0.59}) ||
                    body.penetration(ComfortZone.apron) > -0.42 ||
                    body.penetration(truckApproach) > -0.42 ||
                    body.penetration(IslandStrip.limits) > -0.8 {
                    reserved.append(place.id)
                }
                if c.vehicles.contains(where:{car in
                    guard distance_squared(car.p,body.p)<sq(8) else {return false}
                    let side=right(dir(car.yaw))*(car.model.width*0.5+0.86)
                    return body.penetration(car.box) > -0.75 ||
                        body.distanceTo(car.p+side)<0.41 || body.distanceTo(car.p-side)<0.41
                }) {doors.append(place.id)}
            }
            if let from=kerb(c,place) {
                approaches[place.id]=from
                let curbEye=c.contactY(from)+1.63
                let display=place.p+normal*(place.box.half.y+0.014)
                let line=(1...11).allSatisfy {i in
                    let u=Float(i)/12
                    let point=lerp(from,display,u),height=mix(curbEye,place.h+0.95,u)
                    return !(c.walls[Tile(point,32)] ?? []).contains {
                        $0.type != PaperRoute.wallType && $0.shape.distanceTo(point)<0.09 && height>=$0.base && height<=$0.base+$0.maxHeight
                    }
                }
                if !line || dot(normal,unit(from-place.p))<0.17 {visibility.append(place.id)}
            }
        }
        report(check,"cabinet and crier sit on dry, stable footing",footing)
        report(check,"cabinet and crier clear registered walls, contact props and service lanes",overlap)
        report(check,"cabinets clear the stock pedestrian corridor, including Redways",walkers)
        report(check,"nearby parked doors and hulls keep their clearance",doors)
        report(check,"bus shelters, demonstrator pads, carrier route, mooring handoff and airstrip stay free",reserved)
        report(check,"a clear face is visible from a usable kerb",visibility)
        let missing=places.map(\.id).filter{approaches[$0]==nil}
        report(check,"a step-free path from a usable car kerb reaches the reader pocket",missing)
        print(String(format:"paper survey • minimum body kerb margin %.2fm, maximum ground variation %.3fm",
                     minimumEdge,maxGrade))

        let alreadyInstalled=places.first.map {place in
            (c.walls[Tile(place.p,32)] ?? []).contains{$0.type==PaperRoute.wallType && $0.shape.p==place.p}
        } ?? false
        let probes=places.flatMap{[$0.p+dir($0.yaw)*3,$0.stand,$0.p+right(dir($0.yaw))*2.6]}
        let before=alreadyInstalled ? nil:timeProbes(c,probes)
        let start=DispatchTime.now().uptimeNanoseconds
        if !alreadyInstalled {PaperRoute.installWalls(places,in:c)}
        let install=Double(DispatchTime.now().uptimeNanoseconds-start)/1_000
        let after=timeProbes(c,probes)
        if let before {
            print(String(format:"paper collision • %.1f → %.1f ns per obstruction probe in occupied tiles",before,after))
        } else {
            print(String(format:"paper collision • %.1f ns per obstruction probe with installed tile walls",after))
        }
        var faults=[Int](),walkFailures=[Int]()
        for place in places {
            let expected=[place.box]+(place.boardBox.map{[$0]} ?? [])
            for box in expected {
                if c.clearForFoot(box.p,0.37) || length_squared(c.obstruction(box.p,0.37))<sq(0.32) ||
                    !(c.walls[Tile(box.p,32)] ?? []).contains(where:{
                        $0.type==PaperRoute.wallType && $0.shape.p==box.p && $0.shape.half==box.half
                    }) {faults.append(place.id)}
            }
            guard let from=approaches[place.id] else {continue}
            g.state.pos=from;g.state.yaw=place.yaw;g.state.velocity = .zero
            g.refresh()
            let budget=Int(ceil(distance(from,place.stand)/3.95*60))+45
            for _ in 0..<budget where distance_squared(g.state.pos,place.stand)>sq(0.25) {
                let steer=unit(place.stand-g.state.pos)
                g.step(1/60,Control(movement:steer))
            }
            if g.mode != .street || distance_squared(g.state.pos,place.stand)>sq(0.29) ||
                !c.clearForFoot(place.stand,0.42) {walkFailures.append(place.id);continue}
            for _ in 0..<46 {g.step(1/60,Control(movement:-dir(place.yaw)))}
            if place.box.distanceTo(g.state.pos)<0.36 || place.box.distanceTo(g.state.pos)>0.56 {
                walkFailures.append(place.id)
            }
        }
        let stockYard=c.shillingYard.map { yard in
            guard let (van,car)=yard.bankParking(c,around:c.initialFleet) else {return false}
            return van.car.p==yard.van && car.car.p==yard.kestrel &&
                   van.car.yaw==yard.carYaw && car.car.yaw==yard.carYaw
        } ?? false
        check(stockYard,"Paper cabinets and criers keep Penny Bank's stock parking and exits")
        report(check,"both cabinet and crier use normal static collision",faults)
        report(check,"Jo can walk up from the kerb and stops at the cabinet",walkFailures)
        for kind in [PaperKind.box,.kiosk] {
            check(vehicleContact(g,places,kind),"A normal hatch meets the static \(kind) hull")
        }
        if !alreadyInstalled {
            print(String(format:"paper collision • tile installation %.1fµs for %d cabinets and %d criers",
                         install,places.count,places.filter{$0.board != nil}.count))
        }
    }

    private static func timeProbes(_ c:Catalog,_ points:[V2])->Double {
        guard !points.isEmpty else {return 0}
        let cycles=192
        var sum:Float=0
        let start=DispatchTime.now().uptimeNanoseconds
        for _ in 0..<cycles {
            for p in points {sum+=length_squared(c.obstruction(p,0.37))}
        }
        let end=DispatchTime.now().uptimeNanoseconds
        precondition(sum.isFinite)
        return Double(end-start)/Double(cycles*points.count)
    }

    private static func vehicleContact(_ g:Game,_ places:[PaperPlace],_ kind:PaperKind)->Bool {
        let c=g.catalog
        for place in places where place.kind==kind {
            let f=dir(place.yaw),yaw=angle(place.yaw+pi)
            let front=place.box.half.y
            let start=place.p+f*(front+4.5)
            let path=(0...4).map{place.p+f*(front+2.0+Float($0)*0.65)}
            if path.contains(where:{p in
                g.floorHazard(p) || !c.clearForFoot(p,0.94) ||
                    c.vehicles.contains{distance_squared($0.p,p)<sq(8) && $0.box.distanceTo(p)<1.18}
            }) {continue}
            g.enter(Parked(id:19101,p:start,yaw:yaw,model:.hatch,color:0x3f4953))
            for _ in 0..<135 {g.step(1/60,Control(gas:0.48))}
            let gap=dot(g.state.pos-place.p,f)-front
            let hit=gap>1.42 && gap<2.36 && abs(g.state.speed)<1.75
            if !hit {print("paper driving test stopped at \(gap)m in front of \(place.id)")}
            g.state.car=nil;g.state.speed=0;g.state.velocity = .zero
            return hit
        }
        return false
    }

    private static func sample(_ b:OBB)->[V2] {
        [-b.half.x,0,b.half.x].flatMap{x in
            [-b.half.y,0,b.half.y].map{z in b.p+b.r*x-right(b.r)*z}
        }
    }

    private static func report(_ check:(Bool,String)->Void,_ name:String,_ ids:[Int]) {
        let faults=Set(ids).sorted()
        check(faults.isEmpty,name+(faults.isEmpty ? "":" • \(faults)"))
    }

    static func kerb(_ c:Catalog,_ item:PaperPlace)->V2? {
        let w=c.world,hit=w.nearest(item.stand)
        guard hit.id>=0 else {return nil}
        let road=w.roads[hit.id],side:Float=hit.side<0 ? -1:1
        let normal=dir(item.yaw)
        for shift:Float in [0,2,-2,4,-4,6,-6,9,-9,13,-13] {
            let along=hit.along+shift
            guard along>6,along<road.meters-6 else {continue}
            let at=road.sample(along,offset:(road.style.width*0.5+1.12)*side)
            let p=at.p
            guard dot(normal,unit(p-item.p))>0.17,w.pedestrianEdge(p)>0.70,
                  abs(c.contactY(p)-c.contactY(item.stand))<0.32 else {continue}
            let car=road.sample(along,offset:(road.style.width*0.5-1.04)*side)
            let footprint=OBB(car.p,V2(1.88,4.18),yawOf(car.f))
            if (c.walls[Tile(car.p,32)] ?? []).contains(where:{footprint.penetration($0.shape) > -0.18}) ||
                c.vehicles.contains(where:{distance_squared($0.p,car.p)<sq(8) &&
                    footprint.penetration($0.box) > -0.65}) ||
                c.zebras.values.contains(where:{distance_squared($0.p,car.p)<sq(7)}) {continue}

            let range=distance(p,item.stand),parts=max(1,Int(ceil(range/0.25)))
            var height=c.contactY(p)
            var clear=true
            for i in 0...parts {
                let q=lerp(p,item.stand,Float(i)/Float(parts))
                let step=c.contactY(q)
                if w.pedestrianEdge(q)<0.62 || !c.clearForFoot(q,0.43) ||
                    item.box.distanceTo(q)<0.48 || (item.boardBox?.distanceTo(q) ?? 99)<0.48 ||
                    c.vehicles.contains(where:{distance_squared($0.p,q)<sq(4.2) && $0.box.distanceTo(q)<0.47}) ||
                    length_squared(c.countryCollision(q,0.40))>0.0001 ||
                    abs(step-height)>0.10 || LongStay.isWater(q) {
                    clear=false;break
                }
                height=step
            }
            if clear {return p}
        }
        return nil
    }
}
