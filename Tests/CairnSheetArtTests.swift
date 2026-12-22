import Foundation
import simd

enum CairnSheetArtChecks {
    private typealias C=CairnSheets
    private static func check(_ value:@autoclosure()->Bool,_ reason:String)throws {
        if !value() {throw GameError.message("Cairn cover art • "+reason)}
    }
    static func run(_ catalog:Catalog)throws {
        let book=try ArtLibrary.bundled.get()
        try check(book[Vehicle.cairn.asset,1] != nil && book[Vehicle.cairn.asset,2] != nil,
                  "missing underlying Cairn artwork")
        try templates(book)
        try viewAndBudget(catalog)
    }

    private static func templates(_ book:ArtLibrary)throws {
        let source=book[Vehicle.cairn.asset,0]![joint:"body"]
        var car=[V3]()
        for group in source.pieces {
            for face in group.faces {
                for p in [face.a,face.b,face.c] where p.y>1.15 || (abs(p.x)>0.99 && p.y>0.89) {
                    car.append(p+source.pivot)
                }
            }
        }
        var worst:Float=30
        for shape in C.Shape.allCases {
            let site=C.sites.first{$0.shape==shape}!
            for lod in 0...2 {
                let net=CairnCanvas.net(site,lod)
                try check(net.vertices.count==net.columns*net.rows && net.vertices.count < 290,
                          "invalid cloth grid at LOD \(lod)")
                try check(net.vertices.allSatisfy{$0.p.x.isFinite && $0.p.y.isFinite && $0.p.z.isFinite &&
                    abs($0.p.x)<1.18 && $0.p.y>=0.13 && $0.p.y<2.03 && abs($0.p.z)<2.72},
                    "unbounded cloth at LOD \(lod)")
                if lod>0 {continue}
                var least:Float=100,bad=V3.zero
                for p in car {
                    var best:Float = -100
                    for row in 1..<net.rows {
                        if p.z < net[row-1,net.columns/2].p.z-0.040 || p.z > net[row,net.columns/2].p.z+0.040 {continue}
                        for col in 1..<net.columns {
                            let a=net[row-1,col-1].p,b=net[row,col-1].p,c=net[row,col].p,d=net[row-1,col].p
                            best=max(best,height(xz(p),a,b,c),height(xz(p),a,c,d))
                        }
                    }
                    if best-p.y<least {least=best-p.y;bad=p}
                }
                try check(least >= -0.018,"cloth penetrates Cairn \(shape) near \(bad), clearance \(least)")
                worst=min(worst,least)
            }
        }
        print(String(format:"PASS • seven fitted profiles checked over the Cairn BTM • upper clearance %.1f mm",worst*1000))
    }
    private static func height(_ p:V2,_ a:V3,_ b:V3,_ c:V3)->Float {
        let u=xz(b-a),v=xz(c-a),q=p-xz(a),det=cross2(u,v)
        if abs(det)<0.00000001 {return -100}
        let x=cross2(q,v)/det,y=cross2(u,q)/det
        if x < -0.0008 || y < -0.0008 || x+y > 1.0008 {return -100}
        return a.y+(b.y-a.y)*x+(c.y-a.y)*y
    }

    private static func viewAndBudget(_ c:Catalog)throws {
        let roof=CairnSheetPreview.roof
        let frustum=CairnSheetView(roof,aspect:16/9)
        try check(frustum.sees(roof.eye+roof.forward*100,radius:0.4) &&
                  !frustum.sees(roof.eye-roof.forward*100,radius:0.4),"frustum incorrectly selected rear actors")
        let roofVisible=C.sites.filter{$0.roof && frustum.sees(v3($0.p,16.2),radius:0.10)}
        try check(roofVisible.count>=6,"camera crop lost a verified rooftop reply")
        let curb=CairnSheetPreview.threeQuarter(c,C.sites[3])
        let mesh=Mesh()
        var motion=C.Motion()
        var roofPeak=0,curbPeak=0,peakFlashes=0
        var samples=[UInt64]()
        for frame in 1...612 {
            let s=C.Scene(mode:.alarm,elapsed:Float(frame)/60)
            motion.step(s,dt:1/60){_,_ in true}
            mesh.reset()
            let before=DispatchTime.now().uptimeNanoseconds
            let stats=mesh.cairnCity(c,s,motion,roof,daylight:0.07)
            let elapsed=DispatchTime.now().uptimeNanoseconds-before
            if frame>30 {samples.append(elapsed)}
            roofPeak=max(roofPeak,mesh.count/3);peakFlashes=max(peakFlashes,stats.beacons)
            try check(stats.close==0 && stats.culled>=10,"roof drew distant or off-camera detail")
            mesh.reset()
            mesh.cairnCity(c,s,motion,curb,daylight:0.68)
            curbPeak=max(curbPeak,mesh.count/3)
        }
        try check(peakFlashes>=2 && roofPeak<6400 && curbPeak<5100,"cover scene exceeded its measured geometry budget")
        mesh.reset()
        let distant=Viewpoint(eye:V3(-4150,82,5021),target:V3(-4110,72,5021))
        mesh.cairnCity(c,C.Scene(),.still,distant)
        try check(mesh.count==0,"outside-city scene emitted geometry")
        mesh.reset()
        let flat=C.Scene(mode:.imogen,elapsed:40)
        mesh.cairnCity(c,flat,.still,curb)
        let maxY=mesh.v.map(\.pos.y).max() ?? 0
        try check(mesh.count>0 && maxY<15.68,"collapsed sheets retain a car silhouette")
        let sorted=samples.sorted()
        print(String(format:"PASS • peak triangles roof %d, curb %d • %d simultaneous roof indicators • CPU roof median %.1f µs, P95 %.1f µs",
                     roofPeak,curbPeak,peakFlashes,Double(sorted[sorted.count/2])/1000,Double(sorted[sorted.count*95/100])/1000))
    }
}
