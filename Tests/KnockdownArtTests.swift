import Foundation
import simd

extension Assemblies {
    static func knockdownMeshes()throws {
        let atlas=Catalog(Network())
        var checks=0,failed=0
        func check(_ yes:Bool,_ note:String) {
            checks+=1
            if !yes {failed+=1}
            print(yes ? "PASS":"FAIL",note)
        }
        func same(_ a:[Vertex],_ b:[Vertex])->Bool {
            a.count==b.count && zip(a,b).allSatisfy{
                $0.pos==$1.pos && $0.normal==$1.normal && $0.tint==$1.tint && $0.mat==$1.mat
            }
        }
        for lod in 0...2 {
            var triangles=0,maxTile=0,maxBad=0
            for (tile,plot) in atlas.miltonBoulevards.tiles where !plot.lamps.isEmpty {
                let combined=TileBuilder(atlas,tile,lod)
                combined.miltonStreetScenery()
                let split=TileBuilder(atlas,tile,lod)
                split.separatesMiltonPoles=true
                split.miltonStreetScenery()
                let poles=Mesh()
                poles.boulevardPoles(plot.lamps,atlas:atlas,tile:tile,lod:lod)
                let count=poles.count/3
                triangles+=count;maxTile=max(maxTile,count)
                if !same(combined.mesh.v,split.mesh.v+poles.v) ||
                   combined.mesh.lamps != split.mesh.lamps+poles.lamps {maxBad+=1}
            }
            check(maxBad==0 && triangles>0,"LOD \(lod) preserves original geometry and bulb poses in the separated batches")
            check(maxTile<480,"LOD \(lod) \(triangles) total static pole triangles, \(maxTile) max per tile")
        }

        let save=URL(fileURLWithPath:"Build/PoleMeshQA",isDirectory:true)
        let fixture=Game(atlas,SaveBank(save))
        let lamp=atlas.breakawayPoles.values.first{distance($0.p,V2(5753.1,8594.18))<0.008}!
        fixture.knockLamp(LampStrike(id:lamp.poleID,normal:V2(0,-1),speed:10),V2(0,10),false)
        guard let fall=fixture.state.lampFalls?[lamp.poleID] else {throw GameError.message("missing test fall")}
        let cell=Tile(lamp.p),group=atlas.miltonBoulevards.tiles[cell]!.lamps
        let baseline=Mesh()
        baseline.boulevardPoles(group,atlas:atlas,tile:cell,lod:0)
        var clearance:Float = .infinity
        var brokenMaterials=true
        for k in 0...28 {
            fixture.state.clock=fall.start+Float(k)*0.101
            let rendered=Mesh()
            rendered.boulevardPoles([lamp],atlas:atlas,tile:cell,lod:0,run:fixture.state)
            for v in rendered.v {
                let p=xz(v.pos)
                if distance(p,lamp.p)>0.28 {
                    clearance=min(clearance,v.pos.y-max(atlas.groundMesh(p),atlas.contactY(p)))
                }
            }
            brokenMaterials = brokenMaterials && rendered.lamps.isEmpty &&
                rendered.v.allSatisfy{$0.mat != Paint.lamp.rawValue}
        }
        check(brokenMaterials && clearance>(-0.014),
              "real rendered drop extinguishes bulb and clears ground beyond the hinge • \(clearance) m")
        let settle=Mesh()
        settle.boulevardPoles(group,atlas:atlas,tile:cell,lod:0,run:fixture.state)
        check(settle.lamps.count+1==baseline.lamps.count && settle.count==baseline.count &&
              !same(settle.v,baseline.v),"one light removed, unchanged primitive count, one fallen pole in its place")

        fixture.state.job=ActiveJob(id:4,time:10)
        let mission=Mesh()
        mission.boulevardPoles(group,atlas:atlas,tile:cell,lod:0,run:fixture.state)
        check(same(mission.v,baseline.v) && mission.lamps==baseline.lamps,"job and time-trial presentation returns to the stock scene")
        print(checks,"checks,",failed,"failed")
        if failed>0 {throw GameError.message("lamp mesh checks failed")}
    }
}
