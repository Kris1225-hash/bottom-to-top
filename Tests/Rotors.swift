import Foundation
import simd

extension Canopies {
    // Rotor triangles are local to the Blender hub, not the world origin.
    // Locate the hub by its short radius in the spin plane. Each blade
    // must reach into the spinner even on the most distant model.
    static func rotorJoints(_ url:URL)throws {
        let pack=try ArtPack(Data(contentsOf:url))
        var errors=[String](),joints=0
        for level in 0...2 {
            guard let model=pack.models[ArtKey(name:"turbine",level:level)],
                  model.parts.count==2,
                  let rotor=model.parts.first(where:{$0.name=="rotor"}),
                  rotor.pivot==V3(0,53,4) else {throw GameError.message("Rotor pivot, level \(level)")}
            let count=rotor.pieces.reduce(0){$0+$1.faces.count}
            func radius(_ s:Shell)->Float {
                s.triangles.flatMap{$0.vertices}.map{v in
                    let d=v-rotor.pivot
                    return length(V2(d.x,d.y))
                }.max()!
            }
            let pieces=shells(ArtModel(parts:[rotor],triangles:count))
            guard let hub=pieces.first(where:{radius($0)<2}),pieces.count==4 else {
                throw GameError.message("Spinner assembly, level \(level)")
            }
            for blade in pieces where radius(blade)>2 {
                guard abs(radius(blade)-22)<0.24 else {throw GameError.message("Tip radius, level \(level)")}
                if !blade.touches(hub) {errors.append("Unattached blade at \(blade.low), level \(level)")}
                joints+=1
            }
            print("Turbine rotor L\(level) • \(count) triangles")
        }
        if !errors.isEmpty {throw GameError.message(errors.joined(separator:"\n"))}
        print("PASS • \(joints) blade contacts • 3 hub centres • 22 m rotor radius")
    }
}
