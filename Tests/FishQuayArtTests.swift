import Foundation
import simd

enum FishQuayArtTests {
    private struct Face {
        let a:V3,b:V3,c:V3,paint:UInt32
        var centre:V3 {(a+b+c)/3}
        var area:Float {length(cross(b-a,c-a))*0.5}
        func height(_ p:V2)->Float? {
            let x=xz(b-a),y=xz(c-a),d=p-xz(a)
            let determinant=cross2(x,y)
            guard abs(determinant)>0.000001 else {return nil}
            let s=cross2(d,y)/determinant,t=cross2(x,d)/determinant
            guard s >= -0.0001,t >= -0.0001,s+t<=1.0001 else {return nil}
            return a.y+(b.y-a.y)*s+(c.y-a.y)*t
        }
    }

    static func run()throws {
        func check(_ ok:Bool,_ label:String)throws {
            guard ok else {throw GameError.message("Fish quay scenery • "+label)}
        }
        func faces(_ mesh:Mesh)->[Face] {
            stride(from:0,to:mesh.count,by:3).map {i in
                let a=mesh.v[i],b=mesh.v[i+1],c=mesh.v[i+2]
                return Face(a:a.pos,b:b.pos,c:c.pos,paint:a.mat)
            }
        }
        let c=Catalog(Network()),tiles=[
            Tile(V2(373,1010)),Tile(V2(373,1030)),Tile(FishQuay.market),Tile(V2(448,1030))
        ].sorted()
        var triangles=[Int]()
        for level in 0...2 {
            var total=0
            for tile in tiles {
                let builder=TileBuilder(c,tile,level)
                builder.landscape()
                let ground=faces(builder.mesh).filter{$0.paint==Paint.field.rawValue && $0.area>0.0001}
                let bleed=ground.filter{f in
                    let at=xz(f.centre)
                    // Physics accepts a few millimetres beyond the analytic
                    // boundary to keep wheels continuous over welded seams.
                    let interior=[V2(0,0),V2(0.015,0),V2(-0.015,0),V2(0,0.015),V2(0,-0.015)]
                    return interior.allSatisfy{ FishQuay.surface(at+$0) != nil }
                }
                if let first=bleed.first {
                    print("Terrain bleeding",bleed.count,"tile",tile,"LOD",level,first.a,first.b,first.c,first.centre)
                }
                try check(bleed.isEmpty,"LOD \(level) bare terrain has no polygons inside the deck, ramps or tide steps")
                builder.mesh.v.removeAll(keepingCapacity:true)
                builder.fishQuay()
                let geometry=faces(builder.mesh)
                total+=geometry.count
                try check(geometry.allSatisfy{f in
                    [f.a,f.b,f.c].allSatisfy{p in p.x.isFinite && p.y.isFinite && p.z.isFinite}
                },"LOD \(level) static geometry finite")
                if tile==Tile(FishQuay.market) {
                    // The west end used to expose the reverse of the hill
                    // over the coping. Sample the vertical face head on.
                    let bank=geometry.filter{f in
                        f.paint==Paint.quayStone.rawValue &&
                        [f.a,f.b,f.c].allSatisfy{abs($0.z-FishQuay.quayEdge)<0.001}
                    }.map{f in
                        func swap(_ p:V3)->V3 {V3(p.x,p.z,p.y)}
                        return Face(a:swap(f.a),b:swap(f.b),c:swap(f.c),paint:f.paint)
                    }
                    var seen=0
                    for x in stride(from:Float(389.16),through:409.94,by:0.34) {
                        let top=c.groundMesh(V2(x,FishQuay.quayEdge))
                        if top<FishQuay.level+0.1 {continue}
                        for f:Float in [0.03,0.5,0.975] {
                            let point=V2(x,mix(FishQuay.level,top,f))
                            try check(bank.contains{$0.height(point) != nil},"LOD \(level) exposed headland at \(point)")
                            seen+=1
                        }
                    }
                    try check(seen>=45,"sampled Penryn headland from the wharf")
                }
                let surfaces=geometry.filter{
                    [Paint.millFloor.rawValue,Paint.paving.rawValue].contains($0.paint)
                }
                var checks=[V2]()
                for lane in FishQuay.drives {
                    checks+=lane.track.dropFirst().flatMap { s in
                        [-2.0,0,2.0].map{s.p+right(s.f)*$0}
                    }
                }
                checks+=stride(from:Float(395.23),to:475,by:3.7).flatMap { x in
                    stride(from:Float(970.77),to:1019,by:3.9).map{V2(x,$0)}
                }.filter(FishQuay.insideDeck)
                let x=(FishQuay.stairX.lowerBound+FishQuay.stairX.upperBound)*0.5
                checks+=(0..<FishQuay.stairCount).map{V2(x,FishQuay.quayEdge-(Float($0)+0.37)*FishQuay.stairTread)}
                for p in checks where Tile(p)==tile {
                    if let y=FishQuay.surface(p) {
                        let plane=surfaces.compactMap{$0.height(p)}
                        try check(plane.contains(where:{abs($0-y)<0.018}),
                                  "LOD \(level) physical and stone surface match at \(p)")
                    }
                }
            }
            triangles.append(total)
        }
        try check(triangles[0]<5000 && triangles[1]<=triangles[0] && triangles[2]<triangles[0]*2/3,
                  "quayside geometry decimates at medium/distant LOD")
        print("PASS • fish quay deterministic ground cut and stone/physics match. Triangles by LOD \(triangles)")
    }
}
