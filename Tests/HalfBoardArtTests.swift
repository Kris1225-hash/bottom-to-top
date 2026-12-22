import Foundation
import simd

enum HalfBoardArtTests {
    private static func require(_ ok:Bool,_ reason:String)throws {
        if !ok {throw GameError.message("Half Board art • "+reason)}
    }

    static func run(_ c:Catalog)throws {
        guard let camp=c.halfBoard else {throw GameError.message("Half Board art • layout missing")}
        let lo=Tile(HalfBoard.origin-V2(38,45)),hi=Tile(HalfBoard.origin+V2(39,34))
        let tiles=(lo.z...hi.z).flatMap {z in (lo.x...hi.x).map {Tile($0,z)}}
        for lod in 0...2 {
            var layer=[Vertex](),terrain=[Vertex](),labels=[Label3D](),lamps=[V3]()
            let start=DispatchTime.now().uptimeNanoseconds
            for tile in tiles {
                let builder=TileBuilder(c,tile,lod)
                builder.halfBoardScenery()
                layer.append(contentsOf:builder.mesh.v)
                labels.append(contentsOf:builder.mesh.labels)
                lamps.append(contentsOf:builder.mesh.lamps)
            }
            let micros=Double(DispatchTime.now().uptimeNanoseconds-start)/1000
            try require(layer.count.isMultiple(of:3) && (950..<25_000).contains(layer.count/3),
                        "mesh stream missing or excessive, \(layer.count/3) triangles")
            for tile in tiles {
                let builder=TileBuilder(c,tile,lod)
                builder.landscape()
                terrain.append(contentsOf:builder.mesh.v.filter{$0.mat==Paint.field.rawValue})
            }
            try require(lamps.count==4 && lamps.allSatisfy{$0.y>21},
                        "light pools missing, duplicate or below the court")
            try require(layer.allSatisfy{v in v.pos.x.isFinite && v.pos.y.isFinite && v.pos.z.isFinite &&
                HalfBoard.near(xz(v.pos),1) && v.pos.y>15 && v.pos.y<25},"detached or invalid site geometry")
            try require(!layer.contains{v in v.mat==Paint.gravel.rawValue && v.normal.y<28_000},
                        "reversed or steep gravel face")
            let colouredHulls=camp.huts.filter {hut in
                layer.contains { v in
                    hut.footprint.distanceTo(xz(v.pos))<=0.035 && v.pos.y>hut.hull.h+hut.height-0.035 &&
                    v.mat==Paint.paint.rawValue
                }
            }
            try require(colouredHulls.count==9,"missing pointed bow at LOD \(lod)")
            for hut in camp.huts {
                let water=layer.filter{$0.mat==Paint.window.rawValue &&
                    distance_squared(xz($0.pos),hut.spa.p)<0.98 && abs($0.pos.y-hut.spa.h-0.619)<0.0004}
                try require(water.count==24 && water.allSatisfy{$0.normal.y==32000},"spa does not contain a complete water surface")
            }
            if lod<2 {
                try require(Set(labels.map(\.text)).isSuperset(of:["HALF BOARD","SLEEP IN A BOAT","PRESS FOR","RECEPTION"]),
                            "missing readable entrance or entryphone lettering")
            }
            if lod==0 {
                try require(Set(labels.map(\.text)).isSuperset(of:camp.huts.map{$0.name.uppercased()}),"missing cabin names")
            }
            let gravel=gravelTriangles(layer)
            var worst:Float=0,minExposed:Float=1
            for sample in surfaceSamples(camp) {
                guard let surface=camp.surfaceHeight(sample),
                      let y=height(at:sample,in:gravel),
                      let ground=height(at:sample,in:terrain) else {
                    throw GameError.message("Half Board art • missing terrain or gravel at \(HalfBoard.local(sample))")
                }
                worst=max(worst,abs(y-surface))
                minExposed=min(minExposed,y-ground)
            }
            try require(worst<0.052,"visible gravel disagrees with collision by \(worst) m at LOD \(lod)")
            try require(minExposed>0.002,"landscape pokes through gravel by \(-minExposed) m at LOD \(lod)")
            let quiet=TileBuilder(c,Tile(HalfBoard.origin).offset(3,0),lod)
            quiet.halfBoardScenery()
            try require(quiet.mesh.count==0 && quiet.mesh.lamps.isEmpty && quiet.mesh.labels.isEmpty,
                        "scenery affects another tile away from the site")
            print(String(format:"PASS • Half Board LOD %d • %d triangles in %.0f µs • height error %.1f mm, soil clearance %.1f mm",
                         lod,layer.count/3,micros,worst*1000,minExposed*1000))
        }
    }

    private static func gravelTriangles(_ layer:[Vertex])->[Vertex] {
        layer.filter{$0.mat==Paint.gravel.rawValue}
    }

    private static func surfaceSamples(_ camp:HalfBoard)->[V2] {
        var marks=[camp.vanBay.p,camp.cargoDrop.p,camp.sawBoat.p,camp.yardGate.p]
        for z in stride(from:Float(-37.0),through:-24,by:0.8) {
            for x in [-1.3,0,1.3] as [Float] {marks.append(camp.point(x+HalfBoard.approachCentre(z),z))}
        }
        for x in stride(from:Float(-10.5),through:10.5,by:2.1) {
            for z in stride(from:Float(-15),through:16,by:2.9) {marks.append(camp.point(x,z))}
        }
        for x:Float in [-2.4,0.3,1.8] {for z:Float in [-6.4,-5.4,-2,0,2.4,5.7,6.7] {
            marks.append(camp.sawBoat.at(x,z))
        }}
        return marks
    }

    private static func height(at p:V2,in layer:[Vertex])->Float? {
        var y:Float?
        for j in stride(from:0,to:layer.count,by:3) {
            let a=layer[j].pos,b=layer[j+1].pos,c=layer[j+2].pos
            let ab=xz(b-a),ac=xz(c-a),ap=p-xz(a)
            let area=cross2(ab,ac)
            if abs(area)<0.00001 {continue}
            let u=cross2(ap,ac)/area,v=cross2(ab,ap)/area
            guard u>=(-0.0001),v>=(-0.0001),u+v<=1.0001 else {continue}
            y=max(y ?? -.infinity,a.y+u*(b.y-a.y)+v*(c.y-a.y))
        }
        return y
    }
}
