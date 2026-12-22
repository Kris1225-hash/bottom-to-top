import Foundation
import simd

extension Assemblies {
    static func monuments(_ catalog:Catalog)throws {
        typealias Triangle=Canopies.Triangle
        let all=catalog.tiles.values.flatMap{$0}
        let uprights=all.filter{$0.kind == .stone && $0.size.x<4}
        let spans=all.filter{$0.kind == .arch}
        guard spans.count==12 && uprights.count==17 else {throw GameError.message("Stone circle count")}
        func mesh(_ item:Lot,_ detail:Int)->Mesh {
            let builder=TileBuilder(catalog,Tile(item.p),detail)
            var lot=item
            builder.seatLandmark(&lot)
            builder.mesh.decorate(lot)
            return builder.mesh
        }
        func faces(_ item:Lot,_ detail:Int)->[Triangle] {
            let m=mesh(item,detail)
            return stride(from:0,to:m.count,by:3).map{Triangle(m.v[$0].pos,m.v[$0+1].pos,m.v[$0+2].pos)}
        }
        func rests(_ a:[Triangle],_ b:[Triangle])->Bool {
            for f in a {
                for (p,q) in f.segments where b.contains(where:{$0.intersects(p,q)}) {return true}
            }
            return false
        }
        var contacts=0
        for detail in 0...1 {
            for span in spans {
                let stones=uprights.filter{distance($0.p,span.p)<4}
                let lintel=faces(span,detail)
                guard stones.count==2 else {throw GameError.message("Missing lintel support")}
                for stone in stones {
                    let post=faces(stone,detail)
                    guard rests(post,lintel) || rests(lintel,post) else {
                        throw GameError.message("Gap at \(stone.seed) and \(span.seed), LOD \(detail)")
                    }
                    contacts+=1
                }
            }
        }
        var poses=0
        let towers=all.filter{$0.kind == .keepTower}
        for tower in towers {
            let fittings=mesh(tower,0).fittings
            guard Set(fittings.map{$0.part.name})==Set(["hourF","minuteF","hourB","minuteB"]),
                  mesh(tower,1).fittings.isEmpty else {throw GameError.message("Belfry assembly")}
            for f in fittings {
                let sign:Float=f.part.name.hasSuffix("F") ? 1:-1
                guard sign*f.part.pivot.z>4.65 && abs(f.part.pivot.y-14)<0.001 else {throw GameError.message("Dial centre")}
                for quarter in 0..<96 {
                    let hour=Float(quarter)*0.25
                    let turn=f.part.name.hasPrefix("hour") ? hour/12:hour
                    let hand=f.pose(hour,123)
                    let delta=f.base.rotate(V3(-sign*sin(turn*tau),cos(turn*tau),0))
                    guard distance(hand.y,delta)<0.0001 && distance(hand.p,f.base.at(f.part.pivot))<0.001
                    else {throw GameError.message("Shifted or reversed clock at \(hour)")}
                    poses+=1
                }
            }
        }
        guard towers.count==2 else {throw GameError.message("Clock count")}
        for lot in all where lot.kind == .monument {
            let art=mesh(lot,0)
            guard art.labels.count==6 && art.labels[0].text==lot.sign && art.labels[1].text.hasSuffix(" KM") else {
                throw GameError.message("Missing waypost lettering")
            }
        }
        print("PASS • \(contacts) lintel contacts • \(poses) hand poses including both faces and midnight • kilometre markers")
    }
}

extension Assemblies {
    static func industrial(_ catalog:Catalog)throws {
        let all=catalog.tiles.values.flatMap{$0}
        let shapes:[Feature]=[.tower,.crane,.chimney,.dish,.windmill,.silo]
        var plants=0,turbines=0,sweeps=0
        var clearance:Float=100
        for lot in all where shapes.contains(lot.kind) {
            plants+=1
            let turning=lot.kind == .windmill
            let jib=lot.kind == .crane && lot.p==SlipwayScenery.crane
            if turning {turbines+=1}
            let root=Basis(v3(lot.p,lot.height),lot.yaw)
            let ratio=lot.size.y/53
            var phases=[V3]()
            for level in 0...2 {
                let m=Mesh()
                m.lod=level
                m.decorate(lot)
                guard m.count>0 && m.fittings.count==(turning || jib ? 1:0) else {
                    throw GameError.message("Missing \(lot.kind) or loose fitting at \(lot.p)")
                }
                guard let rotor=m.fittings.first else {continue}
                if jib {
                    guard rotor.part.name==SlipwayScenery.fitting,rotor.radiansPerSecond==0,
                          rotor.turnsPerHour==0,distance(rotor.base.p,root.p)<0.01,
                          !rotor.part.pieces.isEmpty else {throw GameError.message("Loose Slipway jib")}
                    continue
                }
                let pivot=root.at(V3(0,lot.size.y,ratio*4))
                let tips=Set(rotor.part.pieces.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}.filter{length($0)>21})
                guard !tips.isEmpty && rotor.radiansPerSecond>0 else {throw GameError.message("Static turbine")}
                phases.append(rotor.pose(14,119.56).y)
                for turn in 0..<24 {
                    let time=Float(turn)*tau/24/rotor.radiansPerSecond
                    let pose=rotor.pose(14,time)
                    guard distance(pose.p,pivot)<0.006 && abs(dot(pose.y,pose.x))<0.001 &&
                        abs(length(pose.y)-ratio)<0.001 else {throw GameError.message("Off-centre rotor")}
                    for point in tips {
                        let tip=pose.at(point)
                        let above=tip.y-catalog.world.terrain(xz(tip))
                        clearance=min(clearance,above)
                        guard above>15 && abs(length(tip-pivot)-22*ratio)<0.5 &&
                            dot(tip-root.p,root.z)>3.9*ratio else {throw GameError.message("Blade clearance at \(tip)")}
                    }
                    sweeps+=1
                }
            }
            if turning && Set(phases).count != 1 {throw GameError.message("Turbine jumps at LOD boundary")}
        }
        guard turbines==13 else {throw GameError.message("Missing wind farm")}
        print("PASS • \(plants) industrial landmarks • \(turbines) turbines • \(sweeps) poses • \(Int(clearance)) m minimum tip clearance")
    }
}

extension Assemblies {
    static func cornwall(_ catalog:Catalog)throws {
        typealias Triangle=Canopies.Triangle
        let sites=catalog.tiles.values.flatMap{$0}
        let library=try ArtLibrary.bundled.get()
        var sweeps=0
        for (kind,id,limits) in [(Feature.cathedral,"three_spires",[4150,1250,300]),(.wheal,"wheal",[1900,720,210])] {
            let rows=sites.filter{$0.kind==kind}
            guard let lot=rows.first,rows.count==1 else {throw GameError.message("Missing or duplicate \(id)")}
            let base=Basis(v3(lot.p,lot.height),lot.yaw)
            var axis:V3?
            for level in 0...2 {
                let m=Mesh()
                m.lod=level
                m.decorate(lot)
                guard let model=library[id,level],model.triangles<=limits[level],m.count>0,
                      m.fittings.count==(kind == .wheal ? 1:0) else {
                    throw GameError.message("Wrong assembly or budget at \(id) LOD \(level)")
                }
                let points=model.parts.flatMap{part in
                    part.pieces.flatMap{$0.faces}.flatMap{[$0.a+part.pivot,$0.b+part.pivot,$0.c+part.pivot]}
                }
                let extents=points.reduce(V3.zero){simd_max($0,abs($1))}
                let margin=lot.size*V3(0.5,1,0.5)-extents
                guard margin.min() > -0.06,margin.y<1.2,points.contains(where:{$0.y < -0.73}) else {
                    throw GameError.message("Footings or envelope for \(id) LOD \(level) · \(margin)")
                }
                if kind == .cathedral {
                    let peaks=points.filter{$0.y>27}
                    guard peaks.contains(where:{$0.y>43 && abs($0.x)<1 && abs($0.z+3)<5}),
                          peaks.contains(where:{$0.z>12 && $0.x>2}),peaks.contains(where:{$0.z>12 && $0.x < -2})
                    else {throw GameError.message("Lost a Truro spire at LOD \(level)")}
                    continue
                }
                guard let drum=m.fittings.first,drum.part.name=="drum",drum.radiansPerSecond>0,
                      distance(axis ?? drum.part.pivot,drum.part.pivot)<0.002 else {
                    throw GameError.message("Drum axle shifted between meshes")
                }
                axis=drum.part.pivot
                let hub=base.at(drum.part.pivot)
                let faces=drum.part.pieces.flatMap{$0.faces}
                let rim=faces.flatMap{[$0.a,$0.b,$0.c]}.filter{length(V2($0.x,$0.y))>0.68}
                guard !rim.isEmpty else {throw GameError.message("Winding wheel lost its rim")}
                let fixed=stride(from:0,to:m.count,by:3).map{Triangle(m.v[$0].pos,m.v[$0+1].pos,m.v[$0+2].pos)}
                let nearby=fixed.filter{t in t.vertices.contains(where:{distance_squared(hub,$0)<sq(5)})}
                guard nearby.contains(where:{$0.intersects(hub-base.z*1.4,hub+base.z*0.9)}) else {
                    throw GameError.message("Missing axle at \(level)")
                }
                for k in 0..<48 {
                    let pose=drum.pose(12,tau*Float(k)/(48*drum.radiansPerSecond))
                    guard distance(pose.p,hub)<0.002 && distance(pose.z,base.z)<0.001 else {
                        throw GameError.message("Wobble on winding axle")
                    }
                    for point in Set(rim) {
                        let p=pose.at(point)
                        guard p.y>lot.height && abs(dot(p-base.p,base.x))<=lot.size.x/2+0.04,
                              !nearby.contains(where:{$0.intersects(p-base.z*0.009,p+base.z*0.009)}) else {
                            throw GameError.message("Winding gear fouls the frame at \(point) LOD \(level) pose \(k)")
                        }
                    }
                    sweeps+=1
                }
            }
        }
        var poses=0
        for walk in catalog.walks {
            let site=catalog.site(walk.key)
            var tape=FieldRecorder(site,walk)
            for lod in 0...1 {
                let mesh=Mesh()
                mesh.lod=lod
                guard let model=library["fieldkit",lod],model.triangles<=[1330,285][lod],
                      mesh.fixture(site,0),mesh.fittings.count==1,let head=mesh.fittings.first,
                      head.part.name=="capsule",distance(head.part.pivot,V3(0,1.44,0))<0.001
                else {throw GameError.message("Recorder assembly and triangle budget")}
                let pivot=head.pose(12,0).p
                let points=head.part.pieces.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}
                let front=points.filter{$0.z < -0.39}
                guard !front.isEmpty,points.allSatisfy({$0.y > -0.061 && $0.y < 0.43}) else {throw GameError.message("Missing or misplaced transducer")}
                var error:Float=pi
                for k in -13...13 {
                    tape.bearing=k
                    let pose=head.pose(12,0,tape.pose)
                    let axis=unit(xz(-pose.z))
                    let angleToSource=angle(yawOf(unit(tape.source-site.p))-yawOf(axis))
                    guard distance(pose.p,pivot)<0.0001,abs(angleToSource-tape.error)<0.0001,
                          front.allSatisfy({dot(xz(pose.at($0)-pose.p),axis)>0.389}) else {
                        throw GameError.message("Physical capsule lost the indicated bearing at \(k)")
                    }
                    error=min(error,abs(angleToSource));poses+=1
                }
                guard error<=FieldRecorder.increment*0.501 else {throw GameError.message("Could not aim at \(site.title)")}
            }
        }
        print("PASS • \(poses) microphone positions at both distances and sites")
        print("PASS • 3 Truro spires at all distances • \(sweeps) winding wheel poses")
    }
}
