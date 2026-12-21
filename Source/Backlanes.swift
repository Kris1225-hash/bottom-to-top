import Foundation
import simd

struct YardStrip {
    let p,f:V2
    let half,depth:Float
    let color:V3
    var axis:V2 {right(f)}
    // Cut each actual terrain triangle by the four edges of the
    // flagstones. Keep its original heights on steep lanes and at seams.
    func draw(_ floor:ForestFloor,_ mesh:Mesh,_ offset:Float=0.023,_ material:Paint = .paving) {
        let extent=abs(axis)*half+abs(f)*depth*0.5
        let center=p+f*depth*0.5
        let lo=(center-extent-floor.origin)/floor.pitch
        let hi=(center+extent-floor.origin)/floor.pitch
        let n=floor.steps
        guard lo.max()<Float(n) && hi.min()>0 else {return}
        let x0=max(0,Int(lo.x)),x1=min(n-1,Int(hi.x))
        let z0=max(0,Int(lo.y)),z1=min(n-1,Int(hi.y))
        let crossway=axis
        func emit(_ a:V3,_ b:V3,_ c:V3) {
            var poly=[a,b,c]
            func clip(_ normal:V2,_ limit:Float) {
                guard var prev=poly.last else {return}
                var out=[V3]()
                var h=dot(xz(prev)-p,normal)-limit
                for q in poly {
                    let m=dot(xz(q)-p,normal)-limit
                    if m*h<0 {out.append(lerp(prev,q,h/(h-m)))}
                    if m<=0 {out.append(q)}
                    prev=q;h=m
                }
                poly=out
            }
            clip(f,depth);clip(-f,0);clip(crossway,half);clip(-crossway,half)
            if poly.count<3 {return}
            let rise=up*offset
            for i in 2..<poly.count {
                let u=poly[0],v=poly[i-1],w=poly[i]
                if cross(v-u,w-u).y>0.00006 {
                    mesh.tri(u+rise,v+rise,w+rise,color,material)
                }
            }
        }
        for z in z0...z1 {for x in x0...x1 {
            let k=z*(n+1)+x
            let a=floor.nodes[k].p,b=floor.nodes[k+n+1].p,c=floor.nodes[k+n+2].p,d=floor.nodes[k+1].p
            emit(a,b,c);emit(a,c,d)
        }}
    }
}

extension TileBuilder {
    func kitchenPaths(_ nodes:[TerrainPoint],_ steps:Int) {
        let floor=ForestFloor(nodes,tile,steps)
        let centre=tile.mid
        for dz in -1...1 {for dx in -1...1 {
            guard let lots=atlas.tiles[tile.offset(dx,dz)] else {continue}
            for lot in lots {
                if abs(lot.p-centre).max() > 70+length(lot.size)*0.5 {continue}
                guard let kind=lot.frontage,kind != .grid,kind != .forge else {continue}
                let plan=StreetPlan(lot,kind),out = -dir(lot.yaw),rightward=right(out)
                let edge=lot.p+out*(lot.size.z*0.5)
                if abs(edge-centre).max()>71+lot.size.x*0.5 {continue}
                var dice=RNG(lot.seed ^ 312771)
                let color=kind == .brick || kind == .linen ? rgb(0x9a8377):
                    kind == .island || kind == .grit ? rgb(0x99896f):rgb(0xa9a496)
                for bay in 0..<plan.bays {
                    for door in plan.doors(lot,bay) {
                        let foot=door.p,half=door.half
                        let end=dice.range(2.25,4.95),tint=color*dice.range(0.86,1.07)
                        if abs(foot-centre).max()>71 {continue}
                        var distance:Float=0
                        for i in 1...5 {
                            let d=end*Float(i)*0.2
                            let point=foot+out*d
                            if w.edgeDistance(point)<3.6 || atlas.paved(point) || inlet(point)<8 || isBridge(point) {break}
                            if !(atlas.walls[Tile(point,32)] ?? []).allSatisfy({$0.shape.distanceTo(point)>0.24}) {break}
                            distance=d
                        }
                        guard distance>0.55 else {continue}
                        // A generous pad below the step, a narrower walk
                        // and a dark stone edging along each side.
                        YardStrip(p:foot,f:out,half:half+0.24,depth:min(0.89,distance),color:tint).draw(floor,mesh)
                        if distance>1 {
                            let start=foot+out*0.89
                            YardStrip(p:start,f:out,half:half,depth:distance-0.89,color:tint).draw(floor,mesh)
                            if detail {
                                for sign:Float in [-1,1] {
                                    let edge=start+rightward*((half+0.056)*sign)
                                    YardStrip(p:edge,f:out,half:0.055,depth:distance-0.89,color:tint*0.7).draw(floor,mesh)
                                }
                            }
                        }
                    }
                }
            }
        }}
    }
}

extension Mesh {
    func householdItem(_ item:HouseholdItem,_ y:Float) {
        guard let model=ArtLibrary.shared?[item.kind.rawValue,lod] else {return}
        var paint=ArtPaint()
        var dice=RNG(item.seed ^ 58313)
        switch item.kind {
        case .wheelie:
            // Neighbours share the council colours. One bin in a row can
            // have a recycling lid or a replacement in a second colour.
            switch item.home {
            case .granite,.harbour,.inn:paint.door=rgb(0x293c3c)
            case .brick,.linen:paint.door=rgb(0x32503c)
            default:paint.door=rgb(0x333b46)
            }
            paint.accent=dice.chance(0.54) ? paint.door*1.14:rgb(dice.pick([0x375d8a,0x345c42,0x6a433a,0x38908a]))
        case .herbpair:paint.accent=rgb(dice.pick([0xffc936,0xf66c26,0xfc9641,0xf05727]))
        case .airer:
            paint.trim=rgb(dice.pick([0xf2e4bf,0xafa690,0x97c1df,0x437d79,0xd57553]))
            paint.accent=rgb(dice.pick([0x46869b,0xb64b39,0x476354,0xd69c3b,0x94ac71]))
        case .logshed:break
        }
        drawModel(model,Basis(v3(item.p,y),item.yaw),paint)
        t = .identity
    }
}

extension TileBuilder {
    func millSurfaces(_ nodes:[TerrainPoint],_ steps:Int) {
        guard let plots=atlas.millCourts[tile] else {return}
        let surface=ForestFloor(nodes,tile,steps)
        for site in plots {
            let side=site.shape.r,forward=site.f
            let size=site.shape.half
            let ink=rgb(site.tint)
            // Four thin strips leave the inaccessible space beneath each
            // building out of the mesh and its acceleration structure.
            let front=site.edges.w,back=site.edges.z
            for end in [false,true] {
                let depth=end ? front:back
                if depth>0.1 {
                    let p=end ? site.end-forward*depth:site.start
                    YardStrip(p:p,f:forward,half:size.x,depth:depth,color:ink).draw(surface,mesh,0.013,.millFloor)
                }
            }
            for end in [false,true] {
                let width=end ? site.edges.y:site.edges.x
                guard width>0.1 else {continue}
                let mid=end ? size.x-width*0.5:width*0.5-size.x
                let start=site.start+forward*back+side*mid
                let depth=site.lot.size.z
                YardStrip(p:start,f:forward,half:width*0.5,depth:depth,color:ink).draw(surface,mesh,0.013,.millFloor)
                guard detail,width>3.79,depth>7.8 else {continue}
                // Two short, well-worn yellow corners near the loading door.
                let paint=rgb(0xd8ad5a)
                let lead=start+forward*(depth-2.16)
                for k:Float in [-1,1] {
                    let edge=lead+side*(k*1.31)
                    YardStrip(p:edge,f:forward,half:0.045,depth:1.4,color:paint).draw(surface,mesh,0.024,.mark)
                    let foot=edge+forward*1.4-side*(0.31*k)
                    YardStrip(p:foot,f:forward,half:0.355,depth:0.098,color:paint).draw(surface,mesh,0.024,.mark)
                }
            }
        }
    }
}
