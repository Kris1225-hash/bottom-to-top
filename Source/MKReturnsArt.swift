import Foundation
import simd

extension TileBuilder {
    func mkSetBacks() {
        guard let panels=atlas.mkReturns.tiles[tile] else {return}
        let pitch=Float(4 << atlas.terrainLOD(tile,lod))
        let art=MKReturnArt(mesh:mesh,lod:lod,pitch:pitch) { [atlas] p in
            max(atlas.groundMesh(p,pitch),atlas.contactY(p))
        }
        for item in panels {art.draw(item)}
    }
}

struct MKReturnArt {
    let mesh:Mesh
    let lod:Int
    let pitch:Float
    let floor:(V2)->Float

    func draw(_ item:MKReturns.Patch) {
        if lod>=2 && !item.isFloor {return}
        if lod>0 && (item.finish == .iron || item.finish == .leaf) {return}
        let mat:Paint
        switch item.finish {
        case .flag,.basket:mat = .paving
        case .service:mat = .millFloor
        case .bed:mat = .gravel
        case .edge:mat = .stone
        case .ink:mat = .mark
        case .iron:mat = .metal
        case .leaf:mat = .leaf
        }
        let detail=MiltonPatch(rim:item.rim,surface:.flag,tint:item.tint,seed:0,detail:0)
        let cell=min(pitch,lod==0 ? 4:lod==1 ? 8:16)
        let tone=rgb(item.tint)
        func shade(_ p:V3)->V3 {
            let x=xz(p)
            let mottled=sin(dot(x,V2(0.438,0.327)))*0.022+cos(dot(x,V2(0.14,-0.87)))*0.014
            return tone*(1+mottled)
        }
        for face in detail.triangles(step:cell,sample:{floor($0)+item.rise}) {
            if item.finish == .leaf {
                let peak=face.centre+up*0.019
                mesh.facet(face.a,face.b,peak,tone*0.78,tone*0.96,tone*1.10,mat)
                mesh.facet(face.b,face.c,peak,tone*0.82,tone*0.90,tone*1.05,mat)
                mesh.facet(face.c,face.a,peak,tone*0.85,tone*0.89,tone*1.12,mat)
            } else {mesh.facet(face.a,face.b,face.c,shade(face.a),shade(face.b),shade(face.c),mat)}
        }
    }
}
