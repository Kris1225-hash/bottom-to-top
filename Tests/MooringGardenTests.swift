import Foundation
import simd

extension Assemblies {
    static func mooringGarden()throws {
        let w=Network(),atlas=Catalog(w)
        let tiles=atlas.mooringGardens.tiles
        let props=tiles.values.flatMap(\.mooring)
        let plants=tiles.values.flatMap(\.plants)
        let patches=tiles.values.flatMap(\.patches)
        print("bins",tiles.count,"patches",patches.count,"plants",plants.count,
              "trees",plants.filter(\.tree).count,"props",props.count)
        var count=0,errors=0
        func check(_ ok:Bool,_ msg:String) {
            count+=1
            print(ok ? "ok  ":"FAIL",msg)
            if !ok {errors+=1}
        }
        func p(_ x:Float,_ z:Float)->V2 {LongStay.at(x,z)}
        func q(_ p:V2)->V2 {LongStay.local(p)}
        let protected=MooringGarden.inherited
        check(!patches.contains{patch in protected.contains{MiltonPatch.intersects(patch.rim,$0)}},
              "no new ground within the basin, quay, rails, old plants or covered bay")
        check(!plants.contains{plant in protected.contains{$0.distanceTo(plant.p)<plant.breadth*0.89}},
              "all autumn canopy and grass projections clear the established quay and site 17")
        check(!props.compactMap(\.solid).contains{body in protected.contains{$0.penetration(body)>0}},
              "new solid furniture stays outside every protected footprint")
        let required:[MooringProp.Kind]=[.bench,.shed,.store,.butt,.raisedBed,.notice,.office,.play]
        check(required.allSatisfy{kind in props.contains{$0.kind==kind}},
              "seat, both sheds, raised beds, play pad, sign and office returns installed")
        let offices=props.filter{$0.kind == .office}
        check(Set(offices.map(\.variant))==Set(0...3),"the four chosen office returns have exterior infill")
        check(props.filter{$0.isBuilding}.count==2 && props.filter{$0.kind == .raisedBed}.count>=8,
              "two stores and at least eight planted plots with solid footing")

        let marinaRoads=w.roads.filter { road in
            road.code=="MARINA" && road.points.contains { distance($0.p,LongStay.centre)<34 }
        }
        var driveProbes=0,roadDelta:Float=0,minClear:Float=100
        let carriers=props.compactMap(\.solid)
        for road in marinaRoads {
            for s in stride(from:Float(0),through:road.meters,by:0.74) {
                for side:Float in [-1,1] {
                    let lane=road.sample(s,offset:side*road.style.lane)
                    if distance(lane.p,LongStay.centre)>70 {continue}
                    driveProbes+=1
                    let car=OBB(lane.p,V2(2.14,5.16),yawOf(lane.f))
                    roadDelta=max(roadDelta,abs(atlas.contactY(lane.p)-atlas.contactBeforeMilton(lane.p)))
                    for box in carriers {minClear=min(minClear,-box.penetration(car))}
                }
            }
        }
        check(driveProbes>160 && roadDelta<0.001 && minClear>1.25,
              "\(driveProbes) Marina lane probes • roadway height difference \(roadDelta), solid clearance ≽\(minClear) m")

        let route:[(String,[V2])]=[
            ("quay around south end to nook",
             [p(-13.44,-3.7),p(-13.47,-8.68),p(-13.77,-13.30),MooringGarden.southGate,
              p(-19.63,-16.48),p(-25.39,-16.69),p(-28.46,-13.71),p(-28.46,-5.0),MooringGarden.nook]),
            ("seat to public plot gate",
             [MooringGarden.nook,p(-29.45,0.30),MooringGarden.gardenGate,
              p(-36.30,0.65),p(-36.30,-5.82)]),
            ("inner route around plots",
             [MooringGarden.southGate,p(-25.39,-16.69),p(-28.46,-14.1),p(-31.8,-18.39),p(-41.5,-19.62),
              p(-47.72,-17.36),p(-50.78,-9.73),p(-50.24,0.55),p(-51.16,10.83),
              p(-47.7,20.37),p(-38.36,23.32),p(-28.8,20.21)]),
            ("public path to far bank outlook",
             [MooringGarden.nook,p(-28.46,-0.92),p(-26.40,-0.92),p(-24.43,-0.92),p(-23.71,-0.92)]),
            ("nook to north dry exit",
             [MooringGarden.nook,p(-28.46,-2.7),p(-28.46,12.52),p(-27.64,16.78),
              p(-24.20,19.11),p(-16.49,18.64),MooringGarden.northGate])
        ]
        let root=URL(fileURLWithPath:"Build/MooringQA-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:root)}
        for (name,path) in route {
            var rise:Float=0
            var miss:V2?,painted=0,samples=0
            for (a,b) in zip(path,path.dropFirst()) {
                let n=max(1,Int(ceil(distance(a,b)/0.24)))
                var old=atlas.contactY(a)
                for i in 0...n {
                    let at=lerp(a,b,Float(i)/Float(n)),y=atlas.contactY(at)
                    if !atlas.clearForFoot(at,0.44) || LongStay.blocks(at,0.44) {miss=miss ?? at}
                    if atlas.paved(at) {painted+=1}
                    samples+=1;rise=max(rise,abs(y-old));old=y
                }
            }
            check(miss==nil && rise<0.24,"\(name) foot clearance 0.44 m, rise \(rise), obstruction \(String(describing:miss.map(q))), pavers \(painted)/\(samples)")
            if miss==nil {
                let g=Game(atlas,SaveBank(root.appendingPathComponent("walk-\(count)")))
                g.automatic=false;g.state.pos=path[0];g.state.yaw=yawOf(path[1]-path[0]);g.refresh()
                let trace=RoadTest(g,part:"intro")
                trace.actions=path.dropFirst().map{.walk($0,0.35)}
                while !trace.finished && trace.issue==nil && trace.frames<6400 {
                    let control=trace.tick(g)
                    if !trace.finished && trace.issue==nil {g.step(1/60,control)}
                }
                check(trace.finished && trace.issue==nil && distance(g.state.pos,path.last!)<0.56,
                      "\(name) completes with ordinary inputs in \(trace.frames) ticks")
            }
        }

        for lod in 0...2 {
            var maxTris=0,total=0,leaks=0,dirt=0,bad=0
            var worst=Tile(0,0)
            for k in tiles.keys.sorted() {
                let builder=TileBuilder(atlas,k,lod)
                builder.mooringGardenScenery()
                let v=builder.mesh.v
                total+=v.count/3
                if v.count/3>maxTris {maxTris=v.count/3;worst=k}
                let pitch=Float(4 << atlas.terrainLOD(k,lod))
                for i in stride(from:0,to:v.count,by:3) {
                    let a=v[i],b=v[i+1],c=v[i+2]
                    if !a.pos.x.isFinite || !a.pos.y.isFinite || !a.pos.z.isFinite {bad+=1}
                    if [a.pos,b.pos,c.pos].contains(where:{p in
                        protected.contains(where:{$0.distanceTo(xz(p))<(-0.003)})
                    }) {leaks+=1}
                    if a.mat==Paint.paving.rawValue && a.normal.y>31000 {
                        let p=(a.pos+b.pos+c.pos)/3
                        if p.y<atlas.groundMesh(xz(p),pitch)-0.007 {dirt+=1}
                    }
                }
            }
            check(total>500 && maxTris<=[6700,3200,1450][lod] && bad==0,
                  "LOD \(lod) mesh budget: \(total) total; \(maxTris) max at \(worst)")
            check(leaks==0 && dirt==0,"LOD \(lod) visuals clear protected terrain and flags are visible • \(leaks) projections, \(dirt) burials")
        }
        print(count,"checks,",errors,"failed")
        if errors>0 {throw GameError.message("Mooring gardens • \(errors) of \(count) checks failed")}
    }
}
