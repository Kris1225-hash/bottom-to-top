import Foundation
import simd

@main enum TestArtPack {
    static func main() {
        do {try run()} catch {print("FAIL • \(error)");exit(1)}
    }
    static func gridProps() throws {
        let file=URL(fileURLWithPath:"art/Packs/splitclub.btm")
        let pack=try ArtPack(Data(contentsOf:file))
        for level in 0...1 {
            for name in ["timingarch","pennant"] {
                let arch=name=="timingarch"
                guard let asset=pack.models[ArtKey(name:name,level:level)] else {fatalError("missing "+name)}
                precondition(asset.triangles<=(arch ? [640,218]:[186,63])[level])
                var minY=Float.infinity,top:Float=0,accent=false
                for part in asset.parts {
                    for piece in part.pieces {
                        if piece.material == .lit {accent=true}
                        for f in piece.faces {
                            let a=f.a+part.pivot,b=f.b+part.pivot,c=f.c+part.pivot
                            let low=simd_min(a,simd_min(b,c)),high=simd_max(a,simd_max(b,c))
                            minY=min(minY,low.y);top=max(top,high.y)
                            if arch {
                                precondition(low.y>=4.95 || high.x <= -4.46 || low.x>=4.46,"arch narrows the timing lane")
                                precondition(low.z > -0.471 && high.z<0.471)
                            } else {
                                for vertex in [a,b,c] where vertex.y < 0.1 {
                                    precondition(length(xz(vertex))<0.351)
                                }
                            }
                        }
                    }
                }
                precondition(accent && minY <= -0.2 && abs(top-(arch ? 6.36:3.65))<0.1)
            }
        }
        print("PASS • Split Club • 2 LODs • 8.92 × 4.95 m clear opening • pennant foundations")
    }
    static func run() throws {
        try coastalProfiles()
        try industrial()
        try gridProps()
        let path=CommandLine.arguments.dropFirst().first ?? "art/Packs/verges.btm"
        try Canopies.check(URL(fileURLWithPath:path))
        try Canopies.pinewood(URL(fileURLWithPath:CommandLine.arguments.dropFirst(4).first ?? "art/Packs/pinewood.btm"))
        try Canopies.meadow(URL(fileURLWithPath:"art/Packs/meadow.btm"))
        try Canopies.rotorJoints(URL(fileURLWithPath:CommandLine.arguments.dropFirst(2).first ?? "art/Packs/skyline.btm"))
        try Canopies.shepherd(URL(fileURLWithPath:CommandLine.arguments.dropFirst(3).first ?? "art/Packs/pasture.btm"))
        try Canopies.roadSigns(URL(fileURLWithPath:"art/Packs/junctions.btm"))
        let url=URL(fileURLWithPath:"Build/Studio/Studio.btm")
        let file=try Data(contentsOf:url)
        let pack=try ArtPack(file)
        guard let item=pack.models[ArtKey(name:"studio",level:0)] else {fatalError("asset missing")}
        precondition(item.triangles==101 && item.parts.count==2)
        precondition(item.parts.first{$0.name=="axle"}?.pivot==V3(-1,0.5,0))
        let mesh=Mesh()
        let pose=Basis(V3(57,24,18),pi/2).scaled(V3(2,1,0.5))
        mesh.drawModel(item,pose,ArtPaint(paint:rgb(0xaaff33)))
        precondition(mesh.count==303)
        precondition(mesh.v.contains(where:{$0.tint==SIMD4(170,255,51,255) && $0.mat==Paint.auto.rawValue}))
        let xs=mesh.v.map{$0.pos.x},zs=mesh.v.map{$0.pos.z}
        precondition(abs(xs.max()!-57.55)<0.001 && abs(zs.max()!-20.4)<0.001)
        precondition(mesh.v.allSatisfy{ v in
            let n=V3(Float(v.normal.x),Float(v.normal.y),Float(v.normal.z))
            return abs(length(n)-32000)<3
        })
        for corrupted in [Data(),file.prefix(37),file.dropLast(),Data([0])+file,file+Data([1])] {
            precondition((try? ArtPack(corrupted))==nil)
        }
        print("PASS • Blender → 101 triangles • 2 pivots • scale + yaw • paint • normals • 5 malformed packs rejected")
    }
}
