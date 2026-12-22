import Foundation
import simd

extension Assemblies {
    static func miltonBoulevards()throws {
        let start=ProcessInfo.processInfo.systemUptime
        let world=Network(),c=Catalog(world)
        let layout=c.miltonBoulevards
        print("atlas ms",1000*(ProcessInfo.processInfo.systemUptime-start))
        let parts=layout.tiles.values
        print("tiles",parts.count,"patches",parts.reduce(0){$0+$1.patches.count},
              "trees",parts.reduce(0){$0+$1.plants.filter(\.tree).count},
              "low plants",parts.reduce(0){$0+$1.plants.filter{!$0.tree}.count},
              "lamps",parts.reduce(0){$0+$1.lamps.count})
        var count=0,failed=0
        func check(_ valid:Bool,_ reason:String) {
            count+=1
            print(valid ? "ok  ":"FAIL",reason)
            if !valid {failed+=1}
        }

        let startBoxes=Set(c.vehicles.map(\.id))
        check(startBoxes.count==c.vehicles.count,"seeded parking IDs remain unique")
        var reservedLeaks=0,roadLeaks=0,lowest:Float=30
        for part in parts {
            for patch in part.patches {
                if MiltonBoulevards.protected.contains(where:{MiltonPatch.intersects(patch.rim,$0)}) {reservedLeaks+=1}
                for i in patch.rim.indices {
                    let a=patch.rim[i],b=patch.rim[(i+1)%patch.rim.count]
                    let steps=max(1,Int(ceil(distance(a,b)/0.30)))
                    for k in 0...steps {
                        let p=lerp(a,b,Float(k)/Float(steps))
                        let edge=world.edgeDistance(p)
                        lowest=min(lowest,edge)
                        if edge<0.30 {roadLeaks+=1}
                    }
                }
            }
            for plant in part.plants {
                let w=plant.breadth*(plant.tree ? 0.88:0.83)
                if MiltonBoulevards.protected.contains(where:{$0.distanceTo(plant.p)<w}) {reservedLeaks+=1}
            }
            for lamp in part.lamps {
                if MiltonBoulevards.protected.contains(where:{$0.distanceTo(lamp.p)<1.09}) {reservedLeaks+=1}
            }
        }
        check(reservedLeaks==0,"no patch, canopy or light extends into the car park handoff, dealer, marina or escape corridor")
        check(roadLeaks==0,"paving stays off all carriageways, least measured edge \(lowest) m (including tactile pads)")
        let story=c.markers.filter{$0.story>=0}
        let changedStory=story.filter{layout.height($0.p) != nil}
        check(changedStory.isEmpty,"no authored paving at the \(story.count) mission interaction coordinates • \(changedStory.map(\.id))")
        let newTrees=parts.flatMap(\.plants).filter(\.tree)
        let newLights=parts.flatMap(\.lamps)
        let protectedPath=c.grid.allSatisfy { course in
            course.trace.allSatisfy { p in
                newTrees.allSatisfy{distance(p,$0.p)>14+$0.trunk}
                && newLights.allSatisfy{distance(p,$0.p)>14.09}
            }
        }
        check(protectedPath,"both Grid Fifteen swept road reserves have over 14 m clearance to all new solid fixtures")

        for gate in MiltonKerbs.gates {
            if let road=world.roads.first(where:gate.serves) {
                let side=right(gate.along)
                let width=road.style.width*0.5
                for s:Float in [-1,1] {
                    let kerb=gate.point+side*s*(width+0.14)
                    let pavement=gate.point+side*s*(width+1.57)
                    let tyre=gate.point+side*s*(width-0.62)
                    let delta=world.contactY(kerb)-world.contactY(tyre)
                    let crossing=world.nearest(pavement)
                    let away=kerb+gate.along*3.8
                    let full=world.contactY(away)-world.contactY(tyre)
                    let floor=grade(tyre.y)+0.095+road.surfaceLift
                    check(crossing.id==road.id && world.surface(road,crossing.section).walk &&
                          delta>0.010 && delta<0.024 && full>0.093 && full<0.112 &&
                          abs(world.contactY(tyre)-floor)<0.0002,
                          "drop \(road.code) side \(s) • \(delta)m at centre, \(full)m at full kerb, road height intact")
                }
            } else {check(false,"missing kerb road "+gate.a)}
        }

        var kerbFaces=0
        for gate in MiltonKerbs.gates {
            guard let road=world.roads.first(where:gate.serves) else {continue}
            let tile=TileBuilder(c,Tile(gate.point),0)
            for s:Float in [-1,1] {for (a,b) in zip(road.points,road.points.dropFirst()) {
                _=tile.miltonKerbWalk(road,a,b,s,road.surfaceLift,rgb(0xb5b0a3),rgb(0x999d98))
            }}
            let points=tile.mesh.v.filter{$0.mat==Paint.paving.rawValue}
            kerbFaces+=points.count/3
            let inner=points.filter { abs(dot(xz($0.pos)-gate.point,gate.along))<gate.clear+0.002 }
            check(inner.count>1 && inner.allSatisfy{
                let roadY=grade($0.pos.z)+0.095+road.surfaceLift
                return abs($0.pos.y-roadY-0.072*0.18)<0.002
            },"rendered \(road.code) dropped flags match the 13 mm road-contact top")
        }
        print("kerb mesh",kerbFaces,"walk triangles at 6 landings")
        let paths:[[V2]]=[
            [V2(5754.83,8417.62),V2(5754.83,8473.6),V2(5756.64,8535),V2(5756.64,8612.31)],
            [V2(5679.64,8515.1),V2(5713.8,8515.10),V2(5741.5,8518.38),V2(5763.1,8518.38),
             V2(5810.2,8515.28),V2(5831.3,8509.1),V2(5852.40,8509.1)],
            [V2(5755.7,8518.4),V2(5765.9,8520),V2(5782,8520),V2(5818,8520),V2(5827.6,8510.21)],
            [V2(5756.64,8590.2),V2(5747,8588.8),V2(5731.4,8588.8),V2(5724.1,8582.9),V2(5728.7,8578.0)]
        ]
        let root=URL(fileURLWithPath:"Build/BoulevardChecks-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:root)}
        for (i,path) in paths.enumerated() {
            var first:V2?
            var rise:Float=0
            for (a,b) in zip(path,path.dropFirst()) {
                let n=max(1,Int(ceil(distance(a,b)/0.30)))
                var previous=c.contactY(a)
                for k in 0...n {
                    let t=Float(k)/Float(n)
                    let p=lerp(a,b,t)
                    rise=max(rise,abs(c.contactY(p)-previous));previous=c.contactY(p)
                    let floor=layout.height(p) != nil || c.paved(p) || world.edgeDistance(p)<2.63
                    if first==nil && (!floor || !c.clearForFoot(p,0.43)) {first=p}
                }
            }
            check(first==nil && rise<0.24,"path \(i+1) full paver continuity and 0.43 m person clearance • first gap \(String(describing:first)), max 0.30 m rise \(rise)")
            if first==nil {
                let g=Game(c,SaveBank(root.appendingPathComponent("walk-\(i)")))
                g.automatic=false;g.state.pos=path[0];g.state.yaw=yawOf(path[1]-path[0])
                g.refresh()
                // The fourth public link passes through the first Cairn pad.
                // Leave the real cover in place so the path has to turn.
                let coveredSite=i==3 ? CairnSheets.sites.first{$0.id==0}:nil
                let coveredBody=coveredSite.flatMap{CairnSheets.pose($0,g.sheetPresentation,g.sheetMotion).body}
                if i==3 {
                    let crosses=(0...64).contains { step in
                        let p=lerp(path[1],path[2],Float(step)/64)
                        return (coveredBody?.distanceTo(p) ?? 10)<(-0.35)
                    }
                    check(crosses,"walk 4 direct line crosses the intact Cairn 01 body")
                }
                let trace=RoadTest(g,part:"intro")
                trace.actions=path.dropFirst().map{.walk($0,0.32)}
                var bodyGap:Float = .infinity
                while !trace.finished && trace.issue==nil && trace.frames<14800 {
                    let control=trace.tick(g)
                    if !trace.finished && trace.issue==nil {g.step(1/60,control)}
                    if let coveredBody {bodyGap=min(bodyGap,coveredBody.distanceTo(g.state.pos))}
                }
                check(trace.finished && trace.issue==nil && distance(g.state.pos,path.last!)<0.50,
                      "physical walk \(i+1) • \(trace.frames) ticks • \(g.state.pos)")
                if i==3 {
                    check(bodyGap>=0.362 && bodyGap<0.90,
                          "walk 4 goes around the body using ordinary controls • closest clearance \(bodyGap) m")
                }
            }
        }

        let build=ProcessInfo.processInfo.systemUptime
        for lod in 0...2 {
            var tris=0,maxTris=0,worst=Tile(0,0),lights=0,gpuSpills=0
            var turfErrors=0,smallest:Float=10
            for tile in layout.tiles.keys.sorted() {
                let plot=TileBuilder(c,tile,lod)
                plot.miltonStreetScenery()
                let budget=plot.mesh.v.count/3
                tris+=budget;lights+=plot.mesh.lamps.count
                if budget>maxTris {maxTris=budget;worst=tile}
                for i in stride(from:0,to:plot.mesh.v.count,by:3) {
                    let verts=plot.mesh.v[i...i+2],p=verts.map(\.pos)
                    if p.contains(where:{ point in
                        !point.x.isFinite || !point.y.isFinite || !point.z.isFinite ||
                            MiltonBoulevards.protected.contains(where:{$0.distanceTo(xz(point))<(-0.001)})
                    }) {gpuSpills+=1}
                    let normal=verts.first!.normal
                    if verts.first!.mat==Paint.paving.rawValue && normal.y>29200 {
                        let pitch=Float(4 << c.terrainLOD(tile,lod))
                        let q=(p[0]+p[1]+p[2])/3
                        let dy=q.y-c.groundMesh(xz(q),pitch)
                        smallest=min(smallest,dy)
                        if dy < -0.002 {turfErrors+=1}
                    }
                }
            }
            check(gpuSpills==0 && turfErrors==0,"LOD \(lod) non-spilling geometry, paving never beneath terrain • min \(smallest) m, failures \(turfErrors)")
            check(maxTris<=[5000,2700,1500][lod],
                  "LOD \(lod) \(tris) local triangles over \(layout.tiles.count) tiles, max \(maxTris) at \(worst) and \(lights) active lamps")
        }
        print("mesh CPU all LOD ms",1000*(ProcessInfo.processInfo.systemUptime-build))

        for east in [false,true] {
            let g=Game(c,SaveBank(root.appendingPathComponent(east ? "east":"west")))
            let test=RoadTest.gridLap(g,east)
            g.event={ line in if line.contains("ailed") {print("  lap event",line)} }
            while !test.finished && test.issue==nil && test.frames<27800 && g.mode == .street && g.state.trial != nil {
                let control=test.tick(g)
                if !test.finished && test.issue==nil {g.step(1/60,control)}
            }
            let lap=g.gridResult?.lap
            let seconds=lap?.elapsed ?? 0,gates=lap?.marks.count ?? 0
            check(lap?.complete==true && lap?.valid==true && lap?.medal=="Gold" && g.state.contacts==0,
                  "Grid Fifteen \(east ? "east":"west") • \(seconds) s • \(gates) gates • \(g.state.contacts) contacts • \(test.issue ?? "ok")")
        }
        print(count,"checks,",failed,"failed")
        if failed>0 {throw GameError.message("Milton Keynes boulevards • \(failed) of \(count) checks failed")}
    }
}
