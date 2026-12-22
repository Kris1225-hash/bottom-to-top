import Foundation
import simd

enum MarinaArtChecks {
    private typealias S=LongStay

    private static func require(_ value:@autoclosure () ->Bool,_ reason:String)throws {
        if !value() {throw GameError.message("Marina art • "+reason)}
    }

    static func run(_ c:Catalog)throws {
        let nearby=[S.tile,S.tile.offset(0,-1)]
        try require(nearby.allSatisfy(LongStayTerrain.crosses),"terrain test missed the tile seam")
        for lod in 0...2 {
            let start=DispatchTime.now().uptimeNanoseconds
            let art=Mesh()
            art.marinaBasin(lod)
            let micros=Double(DispatchTime.now().uptimeNanoseconds-start)/1000
            let water=art.v.filter{$0.mat==Paint.canal.rawValue}
            let bed=art.v.filter{$0.mat==Paint.gravel.rawValue}
            try require(water.count==6 && bed.count==6,"each liner plane should be two triangles")
            try require(water.allSatisfy{abs($0.pos.y-S.water)<0.0001 && $0.normal.y>31500},
                        "water height or normal points the wrong way")
            try require(bed.allSatisfy{abs($0.pos.y-S.bed)<0.0001 && $0.normal.y>31500},
                        "bed height or normal points the wrong way")
            let area=abs(cross2(xz(water[1].pos-water[0].pos),xz(water[2].pos-water[0].pos)))
            try require(abs(area-S.basin.size.x*S.basin.size.y)<0.03,"water does not fit the cut")
            try require(art.v.count.isMultiple(of:3) && art.v.allSatisfy{all($0.pos .== $0.pos)},
                        "malformed assembly vertex")
            try require(art.lamps.count==(lod<2 ? S.lamps.count:0),"permanent lamps do not match the layout")
            try require(art.v.count<22_000,"too many vertices for a small streamed inset")
            print(String(format:"PASS • Marina LOD %d • %d triangles, %.0f µs first build",lod,art.v.count/3,micros))
            for key in nearby {
                let tile=TileBuilder(c,key,lod)
                tile.landscape()
                for i in stride(from:0,to:tile.mesh.v.count,by:3) {
                    let a=tile.mesh.v[i],b=tile.mesh.v[i+1],c=tile.mesh.v[i+2]
                    if a.mat==Paint.field.rawValue {
                        try require(!crossesWater(a.pos,b.pos,c.pos),"landscape or seam skirt covers the basin")
                    }
                }
            }
        }
        try surfaceHeights(c)
        print("PASS • Marina artwork • both tile cuts and seam skirts clear at all three LODs")
    }

    private static func surfaceHeights(_ c:Catalog)throws {
        for p in S.hardscape {
            let q=p.slab
            for u:Float in [0.12,0.44,0.86] {for v:Float in [0.08,0.49,0.92] {
                let a=lerp(q.a,q.d,u),b=lerp(q.b,q.c,u),at=xz(lerp(a,b,v))
                guard let y=q.height(at:at) else {throw GameError.message("Marina art • invalid dry surface")}
                let live=c.contactY(at)
                try require(live>=y-0.001 && live<y+0.057,
                            "paving is submerged at \(S.local(at)), y \(y), contact \(live)")
            }}
        }
    }

    private static func crossesWater(_ a:V3,_ b:V3,_ c:V3)->Bool {
        let p=S.local(xz(a)),q=S.local(xz(b)),r=S.local(xz(c))
        let centre=S.basin.mid,half=S.basin.size*0.5-0.018
        if Swift.max(p.x,q.x,r.x)<=centre.x-half.x || Swift.min(p.x,q.x,r.x)>=centre.x+half.x ||
           Swift.max(p.y,q.y,r.y)<=centre.y-half.y || Swift.min(p.y,q.y,r.y)>=centre.y+half.y {return false}
        for edge in [q-p,r-q,p-r] where length_squared(edge)>0.000001 {
            let axis=right(edge)
            let span=dot(half,abs(axis)),m=dot(centre,axis)
            let x=dot(p,axis),y=dot(q,axis),z=dot(r,axis)
            if Swift.max(x,y,z)<=m-span || Swift.min(x,y,z)>=m+span {return false}
        }
        return true
    }
}
