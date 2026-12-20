import Foundation
import simd

// Centred, rooted 10 m forms. Stable palette choices keep the same trees
// on both sides of a tile swap and the same colour in a mirror ray.
extension Mesh {
    func woodland(_ name:String,_ root:Basis,_ height:Float,_ breadth:Float,_ light:Float,_ level:Int) {
        guard let asset=ArtLibrary.shared?[name,level] else {return}
        let spruce=name=="spruce",pine=name=="pine",oak=name=="oak"
        let tint=spruce ? lerp(rgb(0x123c38),rgb(0x41673e),light):
                 pine ? lerp(rgb(0x204e43),rgb(0x506f42),light):
                 oak ? lerp(rgb(0x446126),rgb(0x9a9c37),light):
                       lerp(rgb(0x41683a),rgb(0x91a938),light)
        let lower=tint*V3(0.655,0.718,0.814)+V3(0.019,0.032,0.049)
        let top=lerp(tint,spruce ? rgb(0x75a694):pine ? rgb(0xa1b86a):rgb(0xafbb5b),0.305)
        let bark=lerp(rgb(0x4c3933),rgb(0x826242),light)
        let paint=ArtPaint(wall:tint,stone:bark,door:lower,trim:top)
        let x=height*breadth*0.10
        drawModel(asset,root.scaled(V3(x,height*0.1,x*(spruce ? 1.07:pine ? 1.19:oak ? 1.03:1.24))),paint)
    }
    func grownTree(_ lot:Lot,_ root:Basis) {
        var dice=RNG(lot.seed)
        let conifer=[2,4].contains(lot.seed%5) ? "spruce":"pine"
        let name=lot.kind == .oak ? "oak":lot.kind == .pine ? conifer:"elm"
        let spread=dice.range(0.84,1.03)
        let base=lot.p.x < -11000 ? 0.12:Float(0)
        woodland(name,root,lot.size.y,spread,dice.range(0.05,0.96)-base,lod)
    }
    func heath(_ name:String,_ base:V3,_ heading:Float,_ size:Float,_ light:Float,_ level:Int) {
        guard let model=ArtLibrary.shared?[name,level] else {return}
        let suit:ArtPaint
        if name=="outcrop" {
            let gray=lerp(rgb(0x686964),rgb(0x999380),light)
            suit=ArtPaint(stone:gray,door:gray*0.766,trim:gray*1.16,naturalStone:true)
        } else {
            let purple=name=="heather"
            let tint=lerp(rgb(purple ? 0x3d4538:0x304b36),rgb(purple ? 0x725766:0x707c32),light)
            let flowers=purple ? lerp(rgb(0x975387),rgb(0xe295b9),light):lerp(rgb(0xf39623),rgb(0xffdb46),light)
            suit=ArtPaint(wall:tint,stone:rgb(0x5f4636),door:tint*0.73,trim:tint*1.14,accent:flowers)
        }
        drawModel(model,Basis(base,heading).scaled(V3(size,size*(0.92+light*0.16),size)),suit)
    }
}

extension TileBuilder {
    // Hand-placed stops and seeded stands share a root sampling rule.
    // Foliage is planted on the actual triangle plane, including the edge
    // of a graded plot. Each cluster belongs to exactly one terrain tile.
    static let gardens:[(String,V2,Float,Float)]=[
        ("gorse",V2(10.30,-5.04),0.39,1.21),("gorse",V2(11.83,-5.60),-1.14,0.81),
        ("outcrop",V2(13.05,-6.94),0.87,1.04),("gorse",V2(14.43,-6.59),0.61,0.86),
        ("gorse",V2(-217.90,240.15),1.72,1.24),("gorse",V2(-218.38,241.35),-0.34,0.9),
        ("heather",V2(1411.54,36313.90),0.53,1.54),("heather",V2(1412.94,36314.45),1.48,1.30),
        ("outcrop",V2(1415.27,36314.21),0.24,1.24),("heather",V2(1416.98,36314.22),2.7,1.73)
    ]
    func heathland(_ city:Bool) {
        let pitch=Float(4 << atlas.terrainLOD(tile,lod))
        for (name,p,yaw,size) in Self.gardens where Tile(p)==tile {
            let root=v3(p,atlas.groundMesh(p,pitch))
            mesh.heath(name,root,yaw,size,0.76,lod)
        }
        if city {return}
        let mid=tile.mid
        let moor=mid.y>15600 || (mid.y>2250 && mid.y<3850)
        let coast=inlet(mid)<180 || mid.y<1700
        var dice=RNG(tile.seed ^ 157183)
        let count=moor ? 14:coast ? 9:4
        for _ in 0..<count {
            let p=tile.lo+V2(dice.range(5,123),dice.range(5,123))
            let roll=dice.f(),turn=dice.range(-pi,pi),strength=dice.range(0.24,0.98)
            let radius=dice.range(0.79,1.44),layers=2+dice.int(3)
            let name=moor ? (roll<0.73 ? "heather":"gorse"):(roll<0.91 ? "gorse":"heather")
            if w.edgeDistance(p)<6.4 || atlas.busy(p,4) || atlas.paved(p) || isBridge(p) || inlet(p)<14 || LizardYard.contains(p,5) {continue}
            for i in 0..<layers {
                let side:Float=i%2==0 ? -1:1
                let u=p+dir(turn+Float(i)*0.38)*side*Float((i+1)/2)*radius*1.09
                if atlas.paved(u) || w.edgeDistance(u)<3.18 {continue}
                let h=atlas.groundMesh(u,pitch)
                guard h>1.72,h<153 else {continue}
                let main=i==0 && roll>0.78
                let size=radius*(1-Float(i)*0.15)
                mesh.heath(main ? "outcrop":name,v3(u,h),turn+Float(i)*2.4,size,strength,
                           i==0 || i==1 ? lod:1)
            }
        }
    }
}
