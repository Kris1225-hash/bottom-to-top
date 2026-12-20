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

extension Assemblies {
    static func industrial(_ catalog:Catalog)throws {
        let all=catalog.tiles.values.flatMap{$0}
        let shapes:[Feature]=[.tower,.crane,.chimney,.dish,.windmill,.silo]
        var plants=0,turbines=0,sweeps=0
        var clearance:Float=100
        for lot in all where shapes.contains(lot.kind) {
            plants+=1
            let turning=lot.kind == .windmill
            if turning {turbines+=1}
            let root=Basis(v3(lot.p,lot.height),lot.yaw)
            let ratio=lot.size.y/53
            var phases=[V3]()
            for level in 0...2 {
                let m=Mesh()
                m.lod=level
                m.decorate(lot)
                guard m.count>0 && m.fittings.count==(turning ? 1:0) else {
                    throw GameError.message("Missing \(lot.kind) or loose fitting at \(lot.p)")
                }
                guard let rotor=m.fittings.first else {continue}
                let pivot=root.at(V3(0,lot.size.y,ratio*4))
                let tips=Set(rotor.part.pieces.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}.filter{length($0)>21})
                guard !tips.isEmpty && rotor.radiansPerSecond>0 else {throw GameError.message("Static turbine")}
                phases.append(rotor.pose(14,119.56).y)
                for turn in 0..<24 {
                    let time=Float(turn)*tau/24/rotor.radiansPerSecond
                    let pose=rotor.pose(14,time)
                    guard distance(pose.p,pivot)<0.006 && abs(dot(pose.y,pose.x))<0.001 &&
                        abs(length(pose.y)-ratio)<0.001 else {throw GameError.message("Off-centre rotor")}
                    for point in tips {
                        let tip=pose.at(point)
                        let above=tip.y-catalog.world.terrain(xz(tip))
                        clearance=min(clearance,above)
                        guard above>15 && abs(length(tip-pivot)-22*ratio)<0.5 &&
                            dot(tip-root.p,root.z)>3.9*ratio else {throw GameError.message("Blade clearance at \(tip)")}
                    }
                    sweeps+=1
                }
            }
            if turning && Set(phases).count != 1 {throw GameError.message("Turbine jumps at LOD boundary")}
        }
        guard turbines==13 else {throw GameError.message("Missing wind farm")}
        print("PASS • \(plants) industrial landmarks • \(turbines) turbines • \(sweeps) poses • \(Int(clearance)) m minimum tip clearance")
    }
}
