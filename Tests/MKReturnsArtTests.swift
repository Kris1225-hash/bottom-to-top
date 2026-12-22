import Foundation
import simd

enum MKReturnsArtTests {
    static func run(_ c:Catalog)throws {
        func check(_ valid:Bool,_ issue:String)throws {
            if !valid {throw GameError.message("MK returns art • "+issue)}
        }
        let layout=c.mkReturns
        var worst=[0,0,0],total=[0,0,0]
        for level in 0...2 {
            for tile in layout.tiles.keys.sorted() {
                let pitch=Float(4 << c.terrainLOD(tile,level))
                func plane(_ p:V2)->Float {max(c.contactY(p),c.groundMesh(p,pitch))}
                let mesh=Mesh(5400)
                let render=MKReturnArt(mesh:mesh,lod:level,pitch:pitch,floor:plane)
                for panel in layout.tiles[tile] ?? [] {render.draw(panel)}
                worst[level]=max(worst[level],mesh.count/3)
                total[level]+=mesh.count/3
                try check(mesh.count>0 && mesh.count%3==0 && mesh.v.allSatisfy{v in
                    let root=plane(xz(v.pos))
                    return (0.016...0.078).contains(v.pos.y-root) &&
                        v.normal.y>0 && all(xz(v.pos) .>= tile.lo-0.002) &&
                        all(xz(v.pos) .<= tile.lo+Tile.side+0.002)
                },"LOD \(level) drapes each triangle above the existing terrain with valid bounds and normals")
            }
        }
        try check(worst[0]<2600 && worst[1]<1400 && worst[2]<750 && total[2]<total[0]/2,
                  "static returns reduce in medium and distant geometries")
        print("PASS • return mesh triangles by LOD \(total), busiest tile \(worst)")
    }
}
