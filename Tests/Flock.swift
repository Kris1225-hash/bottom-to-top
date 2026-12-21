import Foundation
import simd

extension Canopies {
    static func shepherd(_ url:URL)throws {
        let pack=try ArtPack(Data(contentsOf:url))
        var tested=0,pairs=0
        for level in 0...1 {
            guard let rise=pack.models[ArtKey(name:"ewe",level:level)]?.parts.first,
                  let low=pack.models[ArtKey(name:"cropping",level:level)]?.parts.first,
                  rise.pieces.count==low.pieces.count else {throw GameError.message("Missing sheep keyframes")}
            let triangles=rise.pieces.reduce(0){$0+$1.faces.count}
            guard triangles<=[410,96][level] else {throw GameError.message("Fleece budget exceeded")}
            var hoofPoints=0
            for (a,b) in zip(low.pieces,rise.pieces) {
                guard a.faces.count==b.faces.count && a.channel==b.channel && a.material==b.material && a.color==b.color else {
                    throw GameError.message("Material mismatch in two sheep poses")
                }
                for (u,v) in zip(a.faces,b.faces) {
                    pairs+=1
                    for (x,y) in [(u.a,v.a),(u.b,v.b),(u.c,v.c)] where x.y<0 && x.z<0.42 {
                        guard distance(x,y)<0.0001 else {throw GameError.message("Sliding hoof • \(x) → \(y)")}
                        hoofPoints+=1
                    }
                    for i in 0...32 {
                        let t=Float(i)/32
                        let x=lerp(u.a,v.a,t),y=lerp(u.b,v.b,t),z=lerp(u.c,v.c,t)
                        let normal=cross(y-x,z-x)
                        guard length_squared(normal)>1e-12 else {
                            throw GameError.message("Degenerate grazing triangle • LOD \(level) pair \(pairs) pose \(i)")
                        }
                        tested+=1
                    }
                }
            }
            guard hoofPoints>=8 else {throw GameError.message("Missing sheep feet")}
        }
        print("PASS • \(pairs) matched triangles • \(tested) grazing samples • stationary hooves")
    }
}
