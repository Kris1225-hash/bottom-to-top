import Foundation
import simd

// Distances are in the stored direction of a road. A reversed lane, player
// and pedestrian all refer to the same stripe and the same two kerb points.
struct Zebra {
    let id:Int
    let town:String
    let p,f:V2
    let s,half:Float
    static let paint:Float=1.86
    static let stop:Float=4.2
    static let zone:Float=17
    func point(_ side:Float,_ along:Float=0)->V2 {p+right(f)*side+f*along}
    func offset(_ q:V2)->V2 {let v=q-p;return V2(dot(v,right(f)),dot(v,f))}
    func beacon(_ side:Float)->V2 {point(side*(half+0.53),side*2.42)}
    func at(_ road:Road,_ reverse:Bool)->Float {reverse ? road.meters-s:s}
    func contains(_ q:V2)->Bool {
        let d=offset(q)
        return abs(d.x)<half+0.82 && abs(d.y)<Zebra.paint+0.26
    }
    func blocks(_ car:Parked)->Bool {
        let d=offset(car.p)
        guard abs(d.x)<half+5 && abs(d.y)<7 else {return false}
        return car.box.penetration(OBB(p,V2(2*half+2,4.44),yawOf(f))) > -0.1
    }
}

extension Catalog {
    // Choose one straight length between junctions. Fit to the actual
    // pavements and keep the full width free of furniture and parked cars.
    func paintCrossings() {
        var count=[String:Int]()
        for road in world.roads where !road.style.dual && !road.ring && road.style != .trail && road.meters>88 {
            let id=road.id,half=road.style.width*0.5
            let limit=min(road.meters*0.5,224)
            var candidates=[(Float,Zebra)]()
            for start in stride(from:Float(39),to:limit,by:9) {
                for a in [start,road.meters-start] {
                    let m=road.sample(a)
                    guard let place=world.town(m.p,margin:-27),
                          (count[place.name] ?? 0)<(place.kind==0 || place.kind==4 ? 2:4),
                          m.p.y>80, !isBridge(m.p), !LizardYard.contains(m.p,14),
                          world.span(m.p,margin:29)==nil,
                          !zebras.values.contains(where:{distance_squared($0.p,m.p)<sq(124)}) else {continue}
                    let crossing=Zebra(id:id,town:place.name,p:m.p,f:m.f,s:a,half:half)
                    let cost=distance(place.p,m.p)+abs(start-75)*0.31
                    candidates.append((cost,crossing))
                }
            }
            for (_,z) in candidates.sorted(by:{$0.0<$1.0}) {
                guard clear(z,road) else {continue}
                zebras[id]=z
                zebraTiles[Tile(z.p),default:[]].append(z)
                count[z.town,default:0]+=1
                for side:Float in [-1,1] {
                    let p=z.beacon(side)
                    addWall(OBB(p,V2(repeating:0.17),yawOf(z.f)),3.11,contactY(p),6)
                }
                break
            }
        }
    }
    private func clear(_ z:Zebra,_ road:Road)->Bool {
        if vehicles.contains(where:z.blocks) {return false}
        if markers.contains(where:{distance_squared($0.p,z.p)<sq(z.half+5.4)}) {return false}
        if driveways.contains(where:{$0.intersects(OBB(z.p,V2(z.half*2+3,10),yawOf(z.f)))}) {return false}
        for side:Float in [-1,1] {
            let pole=z.beacon(side)
            if world.edgeDistance(pole)<0.32 || length_squared(obstruction(pole,0.47))>0 {return false}
            // Keep a second, step-free path behind each beacon.
            for along:Float in [-3,-2,-1,0,1,2,3] {
                let p=z.point(side*(z.half+1.55),along)
                if length_squared(obstruction(p,0.64))>0 || world.edgeDistance(p)<0.84 {return false}
            }
        }
        for i in -8...8 {
            let p=z.point(Float(i)*(z.half+0.88)/8)
            if length_squared(obstruction(p,0.55))>0 || world.floorY(p)<0.7 {return false}
        }
        for t:Float in [-19,-12,-5,0,5,12,19] {
            let other=road.sample(z.s+t)
            guard dot(z.f,other.f)>0.991, !isBridge(other.p),
                  distance(other.p,z.point(0,t))<1.05,
                  world.nearest(other.p).id==road.id else {return false}
        }
        let hit=world.nearest(z.p)
        return world.surface(road,hit.section).walk
    }
}
