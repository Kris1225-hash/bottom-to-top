import Foundation
import simd

enum YardKind:String,CaseIterable {
    case wheelie,logshed,herbpair,airer
    var size:V3 {
        switch self {
        case .wheelie:return V3(0.63,1.16,0.79)
        case .logshed:return V3(1.49,1.38,0.71)
        case .herbpair:return V3(1.03,0.83,0.61)
        case .airer:return V3(1.66,1.26,0.78)
        }
    }
}
struct HouseholdItem {
    let kind:YardKind
    let home:Frontage
    let seed:Int
    let p:V2
    let yaw,height:Float
    var body:OBB {OBB(p,xz(kind.size),yaw)}
    func corner(_ x:Float,_ z:Float)->V2 {
        let f=dir(yaw)
        return p+(right(f)*(x*kind.size.x)+f*(z*kind.size.z))*0.5
    }
}

// Keep a full-width escape from every kitchen door, including across the
// lot and tile boundaries. A short flagstone path has the same reservation
// as a long one. Unpaved approaches must remain walkable too.
struct KitchenDoor {
    let p:V2
    let half:Float
    func approach(_ yaw:Float)->OBB {
        OBB(p+dir(yaw)*2.55,V2(half*2+0.5,5.1),yaw)
    }
}
extension StreetPlan {
    func doors(_ lot:Lot,_ bay:Int)->[KitchenDoor] {
        let (base,scale)=shape(bay,0),f=dir(lot.yaw)
        let edge=lot.p-f*(lot.size.z/2)
        return kind.backDoors.map{door in
            let foot=edge+right(f)*(base.x+door.x*scale.x)
            return KitchenDoor(p:foot,half:clamp(door.width*scale.x*0.73,0.55,0.94))
        }
    }
}
extension Catalog {
    // Dockyard infill changes the surface under older gardens. Scatter on
    // that side of Glasgow only after the last new tenement is graded.
    func placeYardProps(clyde:Bool=false) {
        var access=[Tile:[OBB]]()
        var homes=[(Lot,StreetPlan)]()
        for key in tiles.keys.sorted() {
            for lot in tiles[key]! {
                guard let home=lot.frontage,home != .grid,home != .forge else {continue}
                let plan=StreetPlan(lot,home)
                let inDistrict=Canting.here(lot.p)
                if clyde && !Canting.here(lot.p,80) {continue}
                if clyde==inDistrict {homes.append((lot,plan))}
                for i in 0..<plan.bays {
                    for door in plan.doors(lot,i) {
                        let walk=door.approach(lot.yaw+pi)
                        let a=Tile(walk.p-4,32),b=Tile(walk.p+4,32)
                        for j in a.z...b.z {for k in a.x...b.x {
                            access[Tile(k,j),default:[]].append(walk)
                        }}
                    }
                }
            }
        }
        func put(_ kind:YardKind,_ p:V2,_ yaw:Float,_ home:Frontage,_ seed:Int)->Bool {
            let size=kind.size
            let box=OBB(p,xz(size),yaw),sector=Tile(p,32)
            if clyde && conflictsWithReservation(box,0.09) {return false}
            guard !(access[sector] ?? []).contains(where:{$0.penetration(box) > -0.10}),
                !(walls[sector] ?? []).contains(where:{$0.shape.penetration(box) > -0.25}),
                world.edgeDistance(p)>6.65,inlet(p)>12,!isBridge(p),!paved(p),
                !driveways.contains(where:{$0.intersects(box)}),
                !markers.contains(where:{abs($0.p.y-p.y)<7 && distance_squared($0.p,p)<sq(5.5)}),
                !vehicles.contains(where:{abs($0.p.y-p.y)<7 && $0.box.penetration(box) > -0.96}) else {return false}
            let y=groundMesh(p)
            let item=HouseholdItem(kind:kind,home:home,seed:seed,p:p,yaw:yaw,height:y)
            for x:Float in [-1,1] {for z:Float in [-1,1] {
                let q=item.corner(x,z)
                if abs(groundMesh(q)-y)>0.033 || paved(q) {return false}
            }}
            let key=Tile(p)
            household[key,default:[]].append(item)
            addWall(box,size.y,y,6)
            reserve(box)
            return true
        }
        for (lot,plan) in homes {
            let outward = -dir(lot.yaw),across=right(-outward)
            let rear=lot.p+outward*(lot.size.z/2)
            let country=plan.kind == .croft || plan.kind == .island || plan.kind == .harl || plan.kind == .grit
            var dice=RNG(lot.seed ^ 918201)
            for i in 0..<plan.bays {
                let offset=plan.shape(i,0).0.x
                let n=max(1,plan.kind.backDoors.count)
                let width=plan.spacing/Float(n)
                for house in 0..<n {
                    if !dice.chance(0.73) {continue}
                    let x=offset+(Float(house)+0.5-Float(n)*0.5)*width
                    let location=rear+across*x
                    let choices:[YardKind]=country ? [.herbpair,.airer,.logshed,.logshed,.wheelie]:
                              plan.kind == .inn ? [.wheelie,.herbpair,.logshed]:[.wheelie,.wheelie,.airer,.herbpair,.herbpair]
                    let type=dice.pick(choices)
                    let seed=lot.seed &* 97 + i*7 + house
                    let reach=(width-type.size.x)*0.5-0.23
                    guard reach>0.24 else {continue}
                    let side:Float=dice.chance(0.5) ? -1:1
                    let deep=type == .airer
                    let d=deep ? dice.range(2.28,3.72):dice.range(0.77,1.06)
                    let turn:Float=deep ? dice.range(-0.41,0.41):type == .logshed ? 0:dice.range(-0.15,0.15)
                    let span=side*reach*dice.range(0.44,0.93)
                    for u in [span,-span,0,side*reach,-side*reach] {
                        let p=location+across*u+outward*d
                        if put(type,p,lot.yaw+pi+turn,plan.kind,seed) {break}
                    }
                }
            }
        }
    }
}
