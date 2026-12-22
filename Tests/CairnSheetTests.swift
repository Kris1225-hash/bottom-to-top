import Foundation
import simd

enum CairnSheetChecks {
    private typealias C=CairnSheets
    private static let dt:Float=1/60
    private static func check(_ value:@autoclosure()->Bool,_ error:String)throws {
        if !value() {throw GameError.message("Cairn covers • "+error)}
    }

    static func run(_ c:Catalog)throws {
        try sites(c)
        try timeline(c)
        try collision(c)
        print("PASS • Cairn covers • 29 sites, rooftop wave, moving blockers and ending states")
    }

    private static func sites(_ c:Catalog)throws {
        let sites=C.sites
        try check(sites.count==29 && sites.map(\.id)==Array(0..<29),"expected 29 unique ordered sites")
        try check(Set(sites.map(\.tag)).count==29,"duplicate identifying tag")
        try check(c.cairnSheetFloors.count==29,"pad heights were not installed")
        let eye=v3(MultiStorey.at(-25.8,-6.1),24.46)
        let races=c.grid.flatMap(\.trace)
        var visible=0,minCurb:Float=100,minWall:Float=100,minGap:Float=100
        for site in sites {
            try check(c.world.roads.indices.contains(site.road),"missing road for "+site.tag)
            let p=site.p,id=site.id,box=site.pad
            let footprint=c.walls[Tile(p,32)] ?? []
            let wall=footprint.lazy.map{-box.penetration($0.shape)}.min() ?? 60
            minWall=min(minWall,wall)
            try check(wall>0.42,"pad enters a solid wall at "+site.tag)
            try check(!ComfortZone.near(p,17) && !MultiStorey.near(p,17) && !LongStay.near(p,7) &&
                      !(p.x>5825 && p.x<5940 && abs(p.y-8558)<18),"pad overlaps another authored site")
            try check(!c.vehicles.contains{distance_squared($0.p,p)<sq(12) && $0.box.penetration(box) > -0.75},
                      "pad clips seeded parking")
            try check(!c.markers.contains{distance_squared($0.p,p)<sq(13.8)} &&
                      !races.contains{distance_squared($0,p)<sq(10.4)},"pad clips a game route or marker")
            for x:Float in [-1,-0.5,0,0.5,1] {for z:Float in [-1,-0.5,0,0.5,1] {
                let q=box.p+box.r*(x*box.half.x)+site.f*(z*box.half.y)
                minCurb=min(minCurb,c.world.edgeDistance(q))
                try check(!Redway.onPath(q,2.8) && c.world.edgeDistance(q)>4.4,
                          "pad blocks a road, footway or Redway at "+site.tag)
            }}
            for other in sites.dropFirst(id+1) {
                minGap=min(minGap,distance(p,other.p))
                try check(distance_squared(p,other.p)>sq(33),"covers clustered in the same yard")
            }
            if site.roof {
                let sign:Float=dot(xz(eye)-p,site.f)<0 ? -1:1
                let seen=[Float(-0.62),0.62].contains { side in
                    let target=v3(p+site.f*sign*2.54+right(site.f)*side,c.contactY(p)+0.76)
                    return !MultiStorey.obstructsCamera(from:eye,to:target,radius:0.07) &&
                        c.clearSight(xz(eye),xz(target),eye.y,target.y,aerial:true)
                }
                try check(seen,"blocked lamp sightline to "+site.tag)
                visible+=1
            }
            try check(c.driveway(p) && c.contactY(p)>14,"missing hardstand support")
        }
        try check(visible>=6,"fewer than six roofs visible")
        print(String(format:"PASS • 29 surveyed covers • %d roof rays • %.2fm minimum curb gap • %.2fm wall gap • %.1fm spacing",
                     visible,minCurb,minWall,minGap))
    }

    private static func timeline(_ c:Catalog)throws {
        let shape=C.Scene(mode:.alarm,elapsed:0)
        let sites=C.sites
        var arrivals=[Int:Float](),previous:Float=0
        var motion=C.Motion(),maxReverse=[Int:Float](),maxDoor=[Int:Float]()
        let blocked=sites.first{$0.response == .reverse}!.id
        let blockedLeaf=sites.first{$0.response == .door}!.id
        for tick in 1...850 {
            var s=shape
            s.elapsed=Float(tick)*dt
            C.arrivals(s,after:previous){site,at in
                arrivals[site.id]=arrivals[site.id]==nil ? at:-1
            }
            previous=s.elapsed
            motion.step(s,dt:dt){site,hull in site.id != blocked && site.id != blockedLeaf}
            try check(motion.valid,"motion became invalid")
            for site in sites {
                let p=C.pose(site,s,motion)
                if let hull=p.body {
                    let pad=site.pad
                    let r=hull.r,f=right(r)
                    for corner in [
                        hull.p+r*hull.half.x+f*hull.half.y,hull.p+r*hull.half.x-f*hull.half.y,
                        hull.p-r*hull.half.x+f*hull.half.y,hull.p-r*hull.half.x-f*hull.half.y
                    ] {
                        try check(pad.distanceTo(corner)<0.012,"a moving body left pad "+site.tag)
                    }
                }
                maxReverse[site.id]=max(maxReverse[site.id] ?? 0,p.reverse)
                maxDoor[site.id]=max(maxDoor[site.id] ?? 0,p.opening)
            }
        }
        try check(arrivals.count==29 && arrivals.values.allSatisfy{$0>0.2 && $0<4},
                  "missing, duplicate or mistimed alarm")
        try check(maxReverse[blocked]==0 && maxDoor[blockedLeaf]==0,"movement ignored its blocker")
        for site in sites where site.response == .reverse && site.id != blocked {
            try check((maxReverse[site.id] ?? 0)>1.41 && motion.offset(for:site)<0.005,"reverse did not return")
        }
        for site in sites where site.response == .door && site.id != blockedLeaf {
            try check((maxDoor[site.id] ?? 0)>0.29 && motion.leaf(for:site)<0.005,"door did not close")
        }
        for site in sites {
            let start=arrivals[site.id]!
            let first=C.pose(site,C.Scene(mode:.alarm,elapsed:start+0.090))
            let second=C.pose(site,C.Scene(mode:.alarm,elapsed:start+0.495))
            let between=C.pose(site,C.Scene(mode:.alarm,elapsed:start+0.320))
            try check(first.flash>0.84 && second.flash>0.84 && between.flash<0.02,"paired indicators missed their beats")
            let sold=C.pose(site,C.Scene(mode:.imogen,elapsed:25))
            let secret=C.pose(site,C.Scene(mode:.reg,elapsed:25))
            try check(!sold.present && sold.flatten==1 && sold.body==nil &&
                      secret.present && secret.peel==0,"ending cover state is wrong")
        }
        try check(C.releases.count==6 && Set(C.releases.map(\.site)).count==6,"duplicate traffic dispatch")
        for offer in C.releases {
            let road=c.world.roads[offer.lane.id]
            try check((21...road.meters-21).contains(offer.laneDistance(in:c.world)),"traffic release at a junction")
            let removed=C.pose(sites[offer.site],C.Scene(mode:.comfort,elapsed:30,removed:sites[offer.site].bit))
            try check(!removed.present && removed.body==nil,"traffic duplicated a covered car")
        }
        let json=try JSONEncoder().encode(motion)
        let restored=try JSONDecoder().decode(C.Motion.self,from:json)
        try check(restored.valid && !restored.moving,"settled motion lost save fidelity")
        print(String(format:"PASS • 29 unique arrivals %.2f–%.2fs • blocked reverse and door • 6 unique traffic places",
                     arrivals.values.min()!,arrivals.values.max()!))
    }

    private static func collision(_ c:Catalog)throws {
        let site=C.sites[0]
        let box=C.pose(site,C.Scene()).body!
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/SheetChecks")))
        g.automatic=false;g.weather = .fixed
        g.state.pos=site.p+right(site.f)*2.62
        for _ in 0..<130 {
            g.step(dt,Control(run:true,movement:-right(site.f)))
            try check(box.distanceTo(g.state.pos)>0.34,"running pedestrian entered covered car")
        }
        try check(box.distanceTo(g.state.pos)<0.41,"running pedestrian did not reach the elastic skirt")
        g.state.pos=site.p-site.f*5.45;g.state.yaw=site.yaw
        g.state.car=Parked(id:847,p:g.state.pos,yaw:site.yaw,model:.hatch,color:Vehicle.hatch.paint)
        for _ in 0..<260 {
            let gas=sat((0.50+4*(1.44-g.state.speed))/Vehicle.hatch.power)
            g.step(dt,Control(gas:gas))
            let actor=OBB(g.state.pos,V2(Vehicle.hatch.width,Vehicle.hatch.length),g.state.yaw)
            try check(actor.penetration(box)<0.21 && g.state.contacts==0,
                      "parking-speed car penetrated the body or took damage")
        }
        try check(g.state.speed<0.15 && distance(g.state.pos,site.p)<5.0,"moving player never found the covered car")
        g.sheetScene=C.Scene(mode:.imogen,elapsed:25)
        try check(g.cairnSheetFootClear(site.p,0.37),"flat cloth left an invisible car")
        print("PASS • both Game.step collision paths stop at the fitted shell and clear after Imogen")
    }
}
