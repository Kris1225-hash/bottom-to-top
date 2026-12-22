import simd

struct StairFlagstones {
    let seed:Int
    let p,f:V2
    let half,depth:Float
    let planted:Bool

    // Only the wings are planted. Two bays never share this strip.
    static let plantedWidth:Float=1.08
    static let plantedStart:Float=0.55
    var plantedEnd:Float {min(2.55,depth-0.62)}

    var box:OBB {OBB(p+f*depth*0.5,V2(half*2,depth),yawOf(f))}
    var extent:V2 {abs(right(f))*half+abs(f)*depth*0.5}

    func tiles(_ margin:Float=0,_ side:Float=Tile.side)->[Tile] {
        let d=extent+margin,centre=box.p
        let low=Tile(centre-d,side),high=Tile(centre+d,side)
        return (low.z...high.z).flatMap { z in (low.x...high.x).map {Tile($0,z)} }
    }

    // Sidewalks and old forecourts are skew quadrilaterals. Test the
    // actual footprint, including when a street bends across a flagstone.
    func crosses(_ polygon:[V2],_ margin:Float=0.014)->Bool {
        let model=box,across=right(f)
        func cut(_ axis:V2)->Bool {
            guard length_squared(axis)>0.3 else {return false}
            let reach=abs(dot(axis,across))*half+abs(dot(axis,f))*depth*0.5+margin
            let d=polygon.map{dot($0-model.p,axis)}
            return (d.min() ?? 0)>=reach || (d.max() ?? 0)<=(-reach)
        }
        if cut(across) || cut(f) {return false}
        for i in polygon.indices where cut(unit(right(polygon[(i+1)%polygon.count]-polygon[i]))) {return false}
        return true
    }
}

extension Catalog {
    private func stairRoadPolygons(near p:V2)->[[V2]] {
        let key=Tile(p)
        var result=[[V2]]()
        for z in -1...1 {for x in -1...1 {
            for edge in world.drawing[key.offset(x,z)] ?? [] {
                let road=world.roads[edge.id],a=road.points[edge.index],b=road.points[edge.index+1]
                guard distance_squared((a.p+b.p)*0.5,p)<sq(55) else {continue}
                let part=world.surface(road,edge.index)
                let width=edge.half+(part.walk ? 2.62:part.bridge ? 1.50:0.54)
                result.append([a.p-right(a.f)*width,b.p-right(b.f)*width,
                               b.p+right(b.f)*width,a.p+right(a.f)*width])
            }
        }}
        return result
    }

    func stairRearPaths()->[Tile:[OBB]] {
        var paths=[Tile:[OBB]]()
        for (tile,lots) in tiles where Canting.here(tile.mid,184) {
            for lot in lots {
                guard let type=lot.frontage,type != .grid,type != .forge else {continue}
                let plan=StreetPlan(lot,type)
                for bay in 0..<plan.bays {
                    for door in plan.doors(lot,bay) {
                        // Preserve the existing terrain-clipped kitchen
                        // paths as well as installed collision surfaces.
                        let path=door.approach(lot.yaw+pi)
                        let extent=abs(path.r)*path.half.x+abs(right(path.r))*path.half.y
                        let a=Tile(path.p-extent),b=Tile(path.p+extent)
                        for z in a.z...b.z {for x in a.x...b.x {
                            paths[Tile(x,z),default:[]].append(path)
                        }}
                    }
                }
            }
        }
        return paths
    }

    private func stairFloorClear(_ court:StairFlagstones,_ roadPolygons:[[V2]],_ rear:[Tile:[OBB]],_ existing:Bool=true)->Bool {
        if roadPolygons.contains(where:{court.crosses($0)}) {return false}
        let box=court.box
        if Canting.footprint.penetration(box) > -0.025 {return false}
        for key in court.tiles(0.1,32) {
            if walls[key]?.contains(where:{$0.shape.penetration(box) > -0.025})==true {return false}
            if walkSurfaces[key]?.contains(where:{court.crosses([xz($0.a),xz($0.b),xz($0.c),xz($0.d)])})==true {return false}
        }
        if vehicles.contains(where:{distance_squared($0.p,box.p)<sq(34) && $0.box.penetration(box) > -0.38}) {return false}
        if markers.contains(where:{box.distanceTo($0.p)<1.35}) {return false}
        for tile in court.tiles(0.025) {
            if rear[tile]?.contains(where:{$0.penetration(box)>0})==true {return false}
            if existing && stairFlagstones[tile]?.contains(where:{$0.box.penetration(box)>0.002})==true {return false}
        }
        return true
    }

    func stairFloorClearOfLegacy(_ court:StairFlagstones,_ rear:[Tile:[OBB]])->Bool {
        stairFloorClear(court,stairRoadPolygons(near:court.p),rear,false)
    }

    func layStairFlagstones() {
        let rear=stairRearPaths()
        let eligible=tiles.keys.sorted().flatMap{key in
            (tiles[key] ?? []).filter {lot in
                lot.seed<540_000 && lot.frontage?.tenement==true && Canting.here(lot.p,91)
            }
        }.sorted{$0.seed<$1.seed}

        func put(_ flags:StairFlagstones) {
            // The extra index reach also covers plants or rocks rooted
            // just across a tile seam from a flagstone edge.
            for key in flags.tiles(3.1) {stairFlagstones[key,default:[]].append(flags)}
        }

        for lot in eligible {
            let f=dir(lot.yaw),r=right(f)
            let front=lot.p+f*(lot.size.z*0.5+0.064)
            let road=stairRoadPolygons(near:front)
            let kind=lot.frontage!
            let plan=StreetPlan(lot,kind)
            for bay in 0..<plan.bays {
                let (offset,scale)=plan.shape(bay,0)
                let head=front+r*offset.x
                let doorX:Float=kind == .closebar ? -6.70*scale.x:0
                let door=head+r*doorX
                // Existing connected shop fronts already have a complete
                // apron. Leave their paving and alignments as they are.
                if [door+f*0.12,door+f*0.68,door+f*1.34].contains(where:paved) {continue}
                let wide=min(lot.size.x*0.5,plan.spacing*0.5)-0.18
                var found:StairFlagstones?
                for (base,half) in [(head,wide),(head,wide*0.76),(door,min(1.65,wide-abs(doorX)))] {
                    for depth:Float in [4.45,3.58,2.55,1.70] {
                        guard half>0.85,abs(dot(base-head,r))+half<=wide+0.02 else {continue}
                        let garden=kind == .closehouse && half>=3.4 && depth>=2.55 && lot.seed%4 != 1
                        let court=StairFlagstones(seed:lot.seed,p:base,f:f,half:half,depth:depth,planted:garden)
                        if stairFloorClear(court,road,rear) {found=court;break}
                    }
                    if found != nil {break}
                }
                guard let court=found else {continue}
                put(court)

            }
        }
    }

    func stairCovers(_ p:V2,_ radius:Float=0)->Bool {
        stairFlagstones[Tile(p)]?.contains(where:{$0.box.distanceTo(p)<radius})==true
    }
}
