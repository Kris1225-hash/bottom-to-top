import Foundation
import simd

@main enum TestArtPack {
    static func main() {
        do {try run()} catch {print("FAIL • \(error)");exit(1)}
    }
    static func run() throws {
        let path=CommandLine.arguments.dropFirst().first ?? "art/Packs/verges.btm"
        try Canopies.check(URL(fileURLWithPath:path))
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
