import Foundation
import simd

// The collision post and placement seed are the ones already in the
// district. A grate can sit on a level pavement, never across a kerb.
struct StreetTree {
    let stem:Basis
    let grille:Basis?
    let name:String
    let height,breadth,light:Float
    static let reach:Float=0.52
    init?(_ lot:Lot,_ atlas:Catalog,_ ground:@autoclosure ()->Float) {
        let p=lot.p
        guard lot.kind == .tree || lot.kind == .oak,let town=atlas.world.town(p),
              town.kind==1 || town.kind==2 || town.kind==3 else {return nil}
        let hit=atlas.world.nearest(p)
        guard hit.id>=0,hit.edge<5,!isBridge(p) else {return nil}
        let planted=atlas.paved(p)
        guard town.kind==2 || planted else {return nil}
        let base=planted ? atlas.contactY(p):ground()
        stem=Basis(v3(p,base),lot.yaw)
        name=lot.kind == .tree ? "hornbeam":"limetree"
        var dice=RNG(lot.seed)
        height=max(6.18,lot.size.y)
        breadth=clamp(height/7,0.89,1.04)*dice.range(0.90,1.035)
        light=dice.range(0.08,0.91)
        if planted {
            grille=Self.ironwork(p,hit.f,atlas)
        } else {grille=nil}
    }
    static func ironwork(_ p:V2,_ f:V2,_ atlas:Catalog)->Basis? {
        var low:Float = .infinity,high:Float = -.infinity
        for x in [-reach,0,reach] {for z in [-reach,0,reach] {
            let q=p+right(f)*x+f*z
            guard atlas.paved(q) else {return nil}
            let y=atlas.contactY(q)
            low=min(low,y);high=max(high,y)
        }}
        guard high-low<0.046 else {return nil}
        // The lip is 23 mm above the origin and the frame extends 85 mm
        // below it. Seat the lip just above the highest corner of the flag.
        return Basis(v3(p,high-0.008),yawOf(f))
    }
    var palette:ArtPaint {
        let lime=name=="limetree"
        let green=lime ? lerp(rgb(0x385732),rgb(0x709143),light):lerp(rgb(0x1d523e),rgb(0x527737),light)
        let bark=lerp(rgb(0x473427),rgb(0x857254),light)
        let shade=green*V3(0.49,0.61,0.72)+V3(0.02,0.039,0.055)
        let sun=lerp(green,rgb(lime ? 0xbeda68:0x96b650),0.406)
        let tips=lerp(sun,rgb(lime ? 0xd5df80:0xb5d47b),0.56)
        return ArtPaint(wall:green,stone:bark,door:shade,trim:sun,accent:tips,highland:true)
    }
    func draw(_ mesh:Mesh) {
        guard let library=ArtLibrary.shared,let tree=library[name,mesh.lod] else {return}
        mesh.drawModel(tree,stem.scaled(V3(breadth,height/7,breadth)),palette)
        if mesh.lod<2,let grille,let guardrail=library["treeguard",mesh.lod] {
            mesh.drawModel(guardrail,grille,ArtPaint())
        }
    }
}
