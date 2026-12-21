import Foundation
import simd

extension TestArtPack {
    static func industrial()throws {
        let bounds:[String:([Int],V3,Float)]=[
            "kelham":([5800,1680,320],V3(15,14.90,13),-1.25),
            "gantry":([920,260],V3(10.55,1.1,0.95),0),
            "magnet":([310,90],V3(0.68,0.75,0.68),0),
            "hoist":([480,140],V3(0.85,0,0.60),-0.84),
            "toolchest":([270,68],V3(0.63,0.80,0.50),0),
            "forklift":([1360,344],V3(0.75,2.34,1.97),0),
            "pallet":([228,64],V3(0.85,1.44,0.65),0),
            "weighhouse":([1620,438],V3(3.14,4.44,2.38),-0.45),
            "skip":([360,96],V3(1.94,1.47,1.04),0),
            "stillage":([440,124],V3(1.42,1.96,1.10),0)]
        var seen=Set<ArtKey>()
        for pack in ["kelham","yard"] {
            let uri=URL(fileURLWithPath:"art/Packs/\(pack).btm")
            let models=try ArtPack(Data(contentsOf:uri)).models
            for (id,item) in models {
                let name=id.name
                guard let (caps,limit,base)=bounds[name],caps.indices.contains(id.level),
                      item.triangles<=caps[id.level],item.parts.count==1,
                      let body=item.parts.first,body.pivot == .zero else {
                    throw GameError.message("Undeclared or over-budget asset \(name) at L\(id.level)")
                }
                let triangles=body.pieces.flatMap(\.faces)
                let vertices=triangles.flatMap{[$0.a,$0.b,$0.c]}
                let lo=vertices.reduce(V3(repeating:Float.infinity),simd_min)
                let hi=vertices.reduce(V3(repeating:-Float.infinity),simd_max)
                func check(_ value:Bool,_ why:String)throws {
                    if !value {throw GameError.message("\(name) L\(id.level) • \(why) • \(lo) … \(hi)")}
                }
                try check(abs(lo.y-base)<0.003 && hi.y<=limit.y+0.002,"origin or height")
                try check(max(hi.x,-lo.x)<limit.x+0.002 && max(hi.z,-lo.z)<limit.z+0.002,"footprint")
                if name=="forklift" {
                    for side:Float in [-1,1] {
                        let feet=vertices.filter{$0.x*side>0.08 && $0.y<0.002}
                        try check(feet.contains{$0.z>1.9} && feet.contains{abs($0.z-0.45)<0.14} &&
                                  feet.contains{abs($0.z+1.05)<0.14},"fork or tyre off the ground")
                    }
                } else if name=="gantry" {
                    for side:Float in [-1,1] {
                        try check(vertices.contains{$0.x*side>9.82 && $0.y<0.003},"bogie floats over rail")
                    }
                } else if name=="kelham" {
                    for face in triangles {
                        let small=simd_min(face.a,simd_min(face.b,face.c))
                        let big=simd_max(face.a,simd_max(face.b,face.c))
                        if small.z<12 || small.y>=4.2 || big.y<=0.055 {continue}
                        try check(big.x <= -4.49 || small.x >= 4.49,"obstructed entrance")
                    }
                } else if name=="toolchest" {
                    try check(abs(hi.y-0.8)<0.002,"lid is out of reach of the magnet")
                }
                guard seen.insert(id).inserted else {throw GameError.message("duplicate industrial part")}
            }
        }
        let count=seen.count
        guard count==bounds.values.reduce(0,{$0+$1.0.count}) else {throw GameError.message("missing industrial art")}
        print("PASS • \(count) industrial LODs • open shop • bogies, magnet, both forks and all four tyres seated")
    }
}
