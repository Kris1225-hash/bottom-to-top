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
        if HighlandWoods.region(lot.p) {
            let variety:ForestSpecies
            switch lot.kind {
            case .pine:variety=abs(lot.seed%7)<3 ? .larch:.scots
            case .oak:variety = .silver
            default:variety = .rowan
            }
            highlandTree(variety,root,lot.size.y,spread,dice.range(0.08,0.93),lod)
            return
        }
        let base=lot.p.x < -11000 ? 0.12:Float(0)
        woodland(name,root,lot.size.y,spread,dice.range(0.05,0.96)-base,lod)
    }
    func meadow(_ name:String,_ root:V3,_ yaw:Float,_ size:Float,_ colour:V3,_ flower:V3){
        guard let model=ArtLibrary.shared?[name,0] else {return}
        let suit=ArtPaint(wall:colour,door:colour*V3(0.65,0.72,0.68),
                          trim:lerp(colour,rgb(0xe4cc72),0.35),accent:flower)
        let first=v.count
        drawModel(model,Basis(root,yaw).scaled(V3(size*1.17,size,size*1.17)),suit)
        // Pack flexible height in the otherwise-unused alpha byte. Duplicated
        // vertices on the folded blades and petals then move in exact unison.
        for i in first..<v.count {
            let bend=sat((v[i].pos.y-root.y)/max(0.01,size*0.47))
            v[i].tint.w=UInt8(bend*bend*255)
        }
    }
    func heath(_ name:String,_ base:V3,_ heading:Float,_ size:Float,_ light:Float,_ level:Int) {
        guard let model=ArtLibrary.shared?[name,level] else {return}
        let suit:ArtPaint
        if name=="outcrop" {
            let gray=lerp(rgb(0x686964),rgb(0x999380),light)
            suit=ArtPaint(stone:gray,door:gray*0.766,trim:gray*1.16,naturalStone:true)
        } else {
            let purple=name=="heather"
            let tint=lerp(rgb(purple ? 0x384435:0x304b36),rgb(purple ? 0x657140:0x707c32),light)
            let flowers=purple ? lerp(rgb(0xa24f7f),rgb(0xe799b6),light):lerp(rgb(0xf39623),rgb(0xffdb46),light)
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
    static let wildflowers:[(String,V2,Float,Float)]=[
        ("bentgrass",V2(9.46,-3.98),1.42,0.87),("bentgrass",V2(9.61,-4.08),-0.16,0.68),
        ("buttercup",V2(9.93,-3.86),0.47,0.99),("bentgrass",V2(10.16,-3.83),2.45,0.62),
        ("sedge",V2(10.43,-3.90),-1.15,0.97),("sedge",V2(10.70,-3.92),0.42,0.64),
        ("buttercup",V2(10.96,-4.09),0.24,0.79),("bentgrass",V2(11.46,-4.96),-1.63,0.98),
        ("sedge",V2(1411.12,36312.86),-1.67,0.71),("sedge",V2(1411.39,36312.80),0.19,0.93),
        ("buttercup",V2(1411.64,36312.89),0.52,1.12),("sedge",V2(1411.95,36312.90),0.88,0.67)
    ]
    func heathland(_ city:Bool) {
        let pitch=Float(4 << atlas.terrainLOD(tile,lod))
        for (name,p,yaw,size) in Self.gardens where Tile(p)==tile {
            let root=v3(p,atlas.groundMesh(p,pitch))
            mesh.heath(name,root,yaw,size,0.76,lod)
        }
        if detail {
            for (name,p,yaw,size) in Self.wildflowers where Tile(p)==tile {
                let northern=p.y>15600
                mesh.meadow(name,v3(p,atlas.groundMesh(p,pitch)),yaw,size,
                            rgb(northern ? 0x657535:0x698631),rgb(northern ? 0xfb96ad:0xffc528))
            }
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
            if DeerGround.reserved(p,4.9) || w.edgeDistance(p)<6.4 || atlas.busy(p,4) || atlas.paved(p) || isBridge(p) || inlet(p)<14 || (Headland.reach(p)>0.05 && inlet(p)-Headland.seam(p)<12) || LizardYard.contains(p,5) {continue}
            for i in 0..<layers {
                let side:Float=i%2==0 ? -1:1
                let u=p+dir(turn+Float(i)*0.38)*side*Float((i+1)/2)*radius*1.09
                if atlas.paved(u) || w.edgeDistance(u)<3.18 {continue}
                let h=atlas.groundMesh(u,pitch)
                guard h>1.72,h<153 else {continue}
                let main=i==0 && roll>0.78
                let size=radius*(1-Float(i)*0.15)
                if atlas.stairCovers(u,size*1.42) {continue}
                mesh.heath(main ? "outcrop":name,v3(u,h),turn+Float(i)*2.4,size,strength,
                           i==0 || i==1 ? lod:1)
            }
        }
    }
}

// The terrain has already been evaluated at each corner. Read its two
// emitted triangle planes directly instead of re-sampling the height field
// three times per tree. The diagonal must match TileBuilder.landscape.
struct ForestFloor {
    let nodes:[TerrainPoint]
    let origin:V2
    let steps:Int
    let pitch:Float
    init(_ grid:[TerrainPoint],_ tile:Tile,_ count:Int) {
        nodes=grid;origin=tile.lo;steps=count;pitch=Tile.side/Float(count)
    }
    func height(_ p:V2)->Float {
        let q=(p-origin)/pitch
        let x=min(Int(q.x),steps-1),z=min(Int(q.y),steps-1)
        let t=q-V2(Float(x),Float(z)),n=steps+1,i=z*n+x
        let a=nodes[i].p.y,c=nodes[i+n+1].p.y
        if t.y>=t.x {
            let b=nodes[i+n].p.y
            return a+(b-a)*t.y+(c-b)*t.x
        }
        let d=nodes[i+1].p.y
        return a+(d-a)*t.x+(c-d)*t.y
    }
}

extension ForestSpecies {
    func hues(_ light:Float)->ArtPaint {
        let leaf,bark,skylight,accent:V3
        switch self {
        case .scots:
            leaf=lerp(rgb(0x163d3b),rgb(0x4b7053),light)
            bark=lerp(rgb(0x50342d),rgb(0x975337),light)
            skylight=rgb(0xa2b46b);accent=rgb(0xc67c4e)
        case .larch:
            leaf=lerp(rgb(0x1c4945),rgb(0x66833e),light)
            bark=lerp(rgb(0x462e26),rgb(0x795440),light)
            skylight=rgb(0xa7b66a);accent=rgb(0xbb843e)
        case .silver:
            leaf=lerp(rgb(0x476939),rgb(0x94a849),light)
            bark=lerp(rgb(0xaead95),rgb(0xe8dcc3),light)
            skylight=rgb(0xe6c453);accent=rgb(0xe0ae37)
        case .rowan:
            leaf=lerp(rgb(0x274732),rgb(0x668135),light)
            bark=lerp(rgb(0x473931),rgb(0x695746),light)
            skylight=rgb(0xa8af48);accent=rgb(0xe4461e)
        }
        let top=lerp(leaf,skylight,conifer ? 0.27:0.36)
        let shade=leaf*V3(0.57,0.65,0.71)+V3(0.018,0.034,0.057)
        return ArtPaint(wall:leaf,stone:bark,door:shade,trim:top,accent:accent,highland:true)
    }
}

extension Mesh {
    func highlandTree(_ species:ForestSpecies,_ root:Basis,_ height:Float,_ spread:Float,_ light:Float,_ level:Int) {
        guard let model=ArtLibrary.shared?[species.name,level] else {return}
        let scale=height*0.10
        let across=scale*spread
        drawModel(model,root.scaled(V3(across,scale,across)),species.hues(light))
    }

    // Beyond the mid-distance tiles a full crown is often only a few
    // pixels wide. Keep a closed, three-dimensional six-face volume
    // tapering down to the same root to avoid a row of airborne tips.
    func distantCrown(_ tree:StandTree,_ h:Float) {
        let tint=tree.kind.hues(tree.value),t=Basis(v3(tree.p,h),tree.yaw)
        let height=tree.height,lean=tree.kind == .scots ? Float(0.109):0.026
        let centre=t.p+up*height*(tree.kind == .larch ? 0.39:0.73)+t.x*(height*lean*0.6)
        let top=t.p+up*height+t.x*(height*lean)
        let x=t.x*tree.crown*1.14,z=t.z*tree.crown
        let a=centre+x,b=centre-x*0.53-z,c=centre-x*0.58+z
        tri(a,b,top,tint.trim,.leaf);tri(b,c,top,tint.wall,.leaf);tri(c,a,top,tint.wall,.leaf)
        tri(b,a,t.p,tint.door,.leaf);tri(c,b,t.p,tint.door,.leaf);tri(a,c,t.p,tint.door,.leaf)
    }
}

extension TileBuilder {
    // Blend fallen needles into the terrain mesh below a close tree.
    // Never darken the boundary nodes shared with another terrain tile.
    func duff(_ nodes:inout [TerrainPoint],_ steps:Int) {
        let lo=tile.lo,pitch=Tile.side/Float(steps)
        for tree in atlas.fields(tile).trees {
            let fraction=(tree.p-lo)/pitch
            let reach=sq(max(3.7,tree.crown*1.18))
            let debris=tree.kind.conifer ? rgb(0x503f29):rgb(0x555024)
            for z in Int(fraction.y)...Int(fraction.y)+1 where z>0 && z<steps {
                for x in Int(fraction.x)...Int(fraction.x)+1 where x>0 && x<steps {
                    let ix=z*(steps+1)+x
                    let d=distance_squared(xz(nodes[ix].p),tree.p)
                    if d<reach {
                        let f=(1-d/reach)*0.48
                        nodes[ix].color=lerp(nodes[ix].color,debris,f)
                    }
                }
            }
        }
    }

    func pinewood(_ nodes:[TerrainPoint],_ steps:Int) {
        let trees=atlas.fields(tile).trees
        if trees.isEmpty {return}
        let floor=ForestFloor(nodes,tile,steps)
        for tree in trees {
            let h=floor.height(tree.p)
            if !medium && tree.detail>0.13 {
                mesh.distantCrown(tree,h)
                continue
            }
            // Keep richer models at the edge of a wood. The other stems
            // still have depth, a real trunk and their own collision.
            let level:Int
            if detail {
                level=tree.detail<0.13 || (tree.detail<0.46 && w.edgeDistance(tree.p)<20) ? 0:1
            } else {
                level=medium && tree.detail<0.095 ? 1:2
            }
            let root=Basis(v3(tree.p,h),tree.yaw)
            mesh.highlandTree(tree.kind,root,tree.height,tree.breadth,tree.value,level)
            if detail && tree.detail<0.21 {
                let offset=dir(tree.yaw+1.2)*(0.71+tree.value*0.62)
                let p=tree.p+offset
                let blade=tree.kind.conifer ? "sedge":"bentgrass"
                let colour=lerp(rgb(0x495b33),rgb(0x8a983e),tree.value)
                let base=v3(p,floor.height(p))
                if tree.value>0.57 && tree.kind.conifer {
                    mesh.heath("heather",base,tree.yaw,1.2+tree.detail,tree.value,1)
                } else {
                    mesh.meadow(blade,base,tree.yaw,1.83+tree.value,colour,rgb(0xc3b86b))
                }
            }
        }
    }
}
