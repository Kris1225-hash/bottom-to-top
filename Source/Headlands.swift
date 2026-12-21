import Foundation
import simd

extension SeaRock {
    var root:Basis {Basis(v3(centre,level),bearing,pitch,roll).scaled(scale)}
    var paint:ArtPaint {
        if fresh {
            return ArtPaint(paint:rgb(0x72643f),wall:rgb(0x84776b),stone:rgb(0x655d5c),
                door:rgb(0x353f41),slate:rgb(0x474647),trim:rgb(0xbab5a4),accent:rgb(0xa26e46),naturalStone:true)
        }
        let north=centre.y>30000
        return ArtPaint(paint:rgb(north ? 0x767633:0x788a47),
            wall:rgb(north ? 0x8f7058:0x797675),stone:rgb(north ? 0x71544b:0x53575a),
            door:rgb(north ? 0x372e32:0x283438),slate:rgb(north ? 0x4c3f42:0x343c43),
            trim:rgb(north ? 0xb99878:0x9e9e8e),accent:rgb(north ? 0x98694e:0x9f8157),naturalStone:true)
    }
}
extension TileBuilder {
    func outcrops() {
        guard let list=SeaRock.groups[tile],let library=ArtLibrary.shared else {return}
        for rock in list {
            let level=detail || (medium && rock.kind == .seaarch) ? 0:1
            if let model=library[rock.kind.rawValue,level] {
                mesh.drawModel(model,rock.root,rock.paint)
            }
        }
    }
}

extension TileBuilder {
    // Store a shallow-water height, distance from outcrops and a wash
    // zone in the three available vertex channels. Subdivide only beside
    // a rock. Open water still uses a single quad per stream tile.
    func tidalSurface(_ ground:[TerrainPoint],_ steps:Int,_ level:Float) {
        let lo=tile.lo,span=Tile.side
        let fresh=level>1
        let footprints=TideFoot.byTile[tile] ?? []
        if !fresh && footprints.isEmpty && ground.allSatisfy({$0.p.y <= -7.99}) {
            let a=v3(lo)
            mesh.quad(a,a+V3(0,0,span),a+V3(span,0,span),a+V3(span,0,0),.zero,.water)
            return
        }
        let n=steps+1
        let split=detail && !footprints.isEmpty ? 2:1
        let resolution=steps*split,step=span/Float(resolution)
        var nodes=[Vertex]()
        nodes.reserveCapacity((resolution+1)*(resolution+1))
        for j in 0...resolution {for i in 0...resolution {
            let p=lo+V2(Float(i),Float(j))*step
            let index=(j/split)*n+(i/split)
            var h=ground[index].p.y
            if split==2 && (i%2==1 || j%2==1) {
                let next=index+(i%2)+(j%2)*n
                h=mix(h,ground[next].p.y,0.5)
            }
            let depth=level-h
            var gap:Float=12
            for foot in footprints {gap=min(gap,foot.margin(p))}
            var bank:Float
            if fresh {
                bank=HillLoch.bank(p)
            } else {
                let d=inlet(p)
                bank=Headland.reach(p)>0.32 ? Headland.seam(p)-d:-d+8
                if FirthBank.near(p) {
                    // Deep, vertical moorings break a narrow wash at the
                    // wall. The former beach continues beyond the piers.
                    let q=FirthBank.local(p)
                    let reach=ease(-101,-92,q.x)*(1-ease(54,68,q.x))
                    let pier=max(0,FirthBank.seawall-q.y)*3.32+1.8
                    bank=mix(bank,max(pier,bank),reach)
                }
            }
            let mask=V3(sat(0.5-depth/16),sat(1-gap/12),sat(1-bank/24))
            nodes.append(Vertex(v3(p,level),up,mask,Paint.water.rawValue))
        }}
        let columns=resolution+1
        for j in 0..<resolution {for i in 0..<resolution {
            let k=j*columns+i
            let a=nodes[k],b=nodes[k+columns],c=nodes[k+columns+1],d=nodes[k+1]
            if min(a.tint.x,b.tint.x,c.tint.x,d.tint.x)>132 {continue}
            mesh.v.append(a);mesh.v.append(b);mesh.v.append(c)
            mesh.v.append(a);mesh.v.append(c);mesh.v.append(d)
        }}
    }
}
