import Foundation
import simd

extension Mesh {
    // Pivots and meshes are both in Blender metres. Keep the rotor scale
    // uniform so the tips trace a circle at Beattock as well as Cornwall.
    func skyline(_ lot:Lot,_ root:Basis)->Bool {
        var paint=ArtPaint(wall:rgb(0xc4bfb0),stone:rgb(0x878b85),door:rgb(0x21343e),
                           slate:rgb(0x536977),trim:rgb(0xf4efe2),accent:rgb(0xd8422a))
        let model:String,scale:V3
        switch lot.kind {
        case .cathedral:
            model="three_spires"
            scale=V3(repeating:1)
        case .wheal:
            model="wheal"
            scale=V3(repeating:1)
        case .windmill:
            model="turbine"
            scale=V3(repeating:lot.size.y/53)
        case .tower:
            model="mast"
            scale=lot.size/V3(5,32,5)
        case .dish:
            model="receiver"
            scale=lot.size/V3(8,15,8)
            paint.wall=rgb(0xd6dbd8)
        case .crane:
            model="dockcrane"
            scale=lot.size/V3(5,48,5)
            paint.accent=rgb(0xf4a12c)
        case .chimney:
            model="stack"
            scale=lot.size/V3(6,36,6)
        case .silo where lot.size.y>40:
            model="cooling"
            scale=lot.size/V3(41,55,41)
            paint.wall=rgb(0xb7b5ad)
            paint.stone=rgb(0x93938a)
        case .silo:
            model="grain"
            scale=lot.size/V3(17,22,17)
            paint.wall=rgb(0xc6c9bc)
        default:return false
        }
        if let art=ArtLibrary.shared?[model,lod] {
            if lot.kind == .wheal && lod<2 {
                t=root
                box(V3(-2.5,2.2,2.551),V3(3.41,0.70,0.094),rgb(0x21433e),.metal)
                label(lot.sign,V3(-2.5,2.2,2.62),V2(3.11,0.38),0xffe9bb)
                t = .identity
            }
            let base=root.scaled(scale)
            if lot.kind == .crane && lot.p==SlipwayScenery.crane,
               let split=SlipwayStock.cranes[lod] {
                drawPart(split.body,base,paint)
                fittings.append(TurningPart(part:split.detail,base:base,paint:paint,turnsPerHour:0))
                t = .identity
                return true
            }
            for part in art.parts {
                if part.name=="rotor" {
                    var dice=RNG(lot.seed)
                    let rpm=dice.range(8.6,11.3)/scale.y
                    let spin=TurningPart(part:part,base:base,paint:paint,turnsPerHour:0,
                                         radiansPerSecond:rpm*tau/60,phase:dice.f()*tau)
                    fittings.append(spin)
                } else if part.name=="drum" {
                    fittings.append(TurningPart(part:part,base:base,paint:paint,turnsPerHour:0,
                                                radiansPerSecond:Catalog.wheelRate,phase:0))
                } else {
                    drawPart(part,base.moved(part.pivot),paint)
                }
            }
        }
        t = .identity
        return true
    }
}
