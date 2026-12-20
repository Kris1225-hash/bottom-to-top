import Foundation
import simd

extension Assemblies {
    static func monuments(_ catalog:Catalog)throws {
        typealias Triangle=Canopies.Triangle
        let all=catalog.tiles.values.flatMap{$0}
        let uprights=all.filter{$0.kind == .stone && $0.size.x<4}
        let spans=all.filter{$0.kind == .arch}
        guard spans.count==12 && uprights.count==17 else {throw GameError.message("Stone circle count")}
        func mesh(_ item:Lot,_ detail:Int)->Mesh {
            let builder=TileBuilder(catalog,Tile(item.p),detail)
            var lot=item
            builder.seatLandmark(&lot)
            builder.mesh.decorate(lot)
            return builder.mesh
        }
        func faces(_ item:Lot,_ detail:Int)->[Triangle] {
            let m=mesh(item,detail)
            return stride(from:0,to:m.count,by:3).map{Triangle(m.v[$0].pos,m.v[$0+1].pos,m.v[$0+2].pos)}
        }
        func rests(_ a:[Triangle],_ b:[Triangle])->Bool {
            for f in a {
                for (p,q) in f.segments where b.contains(where:{$0.intersects(p,q)}) {return true}
            }
            return false
        }
        var contacts=0
        for detail in 0...1 {
            for span in spans {
                let stones=uprights.filter{distance($0.p,span.p)<4}
                let lintel=faces(span,detail)
                guard stones.count==2 else {throw GameError.message("Missing lintel support")}
                for stone in stones {
                    let post=faces(stone,detail)
                    guard rests(post,lintel) || rests(lintel,post) else {
                        throw GameError.message("Gap at \(stone.seed) and \(span.seed), LOD \(detail)")
                    }
                    contacts+=1
                }
            }
        }
        var poses=0
        let towers=all.filter{$0.kind == .keepTower}
        for tower in towers {
            let fittings=mesh(tower,0).fittings
            guard Set(fittings.map{$0.part.name})==Set(["hourF","minuteF","hourB","minuteB"]),
                  mesh(tower,1).fittings.isEmpty else {throw GameError.message("Belfry assembly")}
            for f in fittings {
                let sign:Float=f.part.name.hasSuffix("F") ? 1:-1
                guard sign*f.part.pivot.z>4.65 && abs(f.part.pivot.y-14)<0.001 else {throw GameError.message("Dial centre")}
                for quarter in 0..<96 {
                    let hour=Float(quarter)*0.25
                    let turn=f.part.name.hasPrefix("hour") ? hour/12:hour
                    let hand=f.pose(hour,123)
                    let delta=f.base.rotate(V3(-sign*sin(turn*tau),cos(turn*tau),0))
                    guard distance(hand.y,delta)<0.0001 && distance(hand.p,f.base.at(f.part.pivot))<0.001
                    else {throw GameError.message("Shifted or reversed clock at \(hour)")}
                    poses+=1
                }
            }
        }
        guard towers.count==2 else {throw GameError.message("Clock count")}
        for lot in all where lot.kind == .monument {
            let art=mesh(lot,0)
            guard art.labels.count==6 && art.labels[0].text==lot.sign && art.labels[1].text.hasSuffix(" KM") else {
                throw GameError.message("Missing waypost lettering")
            }
        }
        print("PASS • \(contacts) lintel contacts • \(poses) hand poses including both faces and midnight • kilometre markers")
    }
}
