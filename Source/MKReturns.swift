import Foundation
import simd

/// Surface dressing behind the shopfronts and between the offices. This
/// stores drawn polygons only. It never changes the floor, roads or walls.
struct MKReturns {
    enum District:String,CaseIterable {case portway,saxon,chaffron,grove,offices}
    enum Finish:Equatable {case flag,basket,service,bed,edge,ink,iron,leaf}
    struct Patch:Equatable {
        let district:District
        let rim:[V2]
        let finish:Finish
        let tint:Int
        let rise:Float
        var isFloor:Bool {
            switch finish {case .flag,.basket,.service,.bed:return true;default:return false}
        }
        var low:V2 {rim.dropFirst().reduce(rim[0],simd_min)}
        var high:V2 {rim.dropFirst().reduce(rim[0],simd_max)}
        var area:Float {abs(MKReturns.signedArea(rim))}
    }
    private(set) var tiles=[Tile:[Patch]]()
    var patches:[Patch] {tiles.keys.sorted().flatMap{tiles[$0] ?? []}}

    func covers(_ p:V2,_ padding:Float=0)->Bool {
        guard let group=tiles[Tile(p)] else {return false}
        return group.contains{ patch in
            patch.isFloor && all(p .>= patch.low-padding) && all(p .<= patch.high+padding) &&
                Self.contains(p,patch.rim,padding)
        }
    }

    static func signedArea(_ points:[V2])->Float {
        guard let origin=points.first,points.count>2 else {return 0}
        return (1..<points.count-1).reduce(0){$0+cross2(points[$1]-origin,points[$1+1]-origin)*0.5}
    }

    static func contains(_ p:V2,_ polygon:[V2],_ gap:Float=0)->Bool {
        let hand:Float=signedArea(polygon)>0 ? 1:-1
        return polygon.indices.allSatisfy { i in
            let a=polygon[i],next=polygon[(i+1)%polygon.count],side=next-a
            return cross2(unit(side),p-a)*hand >= -gap
        }
    }

    static func rect(_ body:OBB,_ bevel:Float=0)->[V2] {
        let x=body.half.x,z=body.half.y
        let r=body.r,f = -right(r)
        let chamfer=min(bevel,min(x,z)*0.48)
        let outline:[V2]
        if chamfer>0.001 {
            outline=[V2(-x+chamfer,-z),V2(x-chamfer,-z),V2(x,-z+chamfer),V2(x,z-chamfer),
                     V2(x-chamfer,z),V2(-x+chamfer,z),V2(-x,z-chamfer),V2(-x,-z+chamfer)]
        } else {outline=[V2(-x,-z),V2(x,-z),V2(x,z),V2(-x,z)]}
        return outline.map{body.p+r*$0.x+f*$0.y}
    }

    private static func split(_ polygon:[V2],on a:V2,to b:V2,hand:Float,pad:Float=0)->(inside:[V2],outside:[V2]) {
        guard var previous=polygon.last else {return ([],[])}
        let axis=unit(b-a)
        func side(_ p:V2)->Float {cross2(axis,p-a)*hand+pad}
        var last=side(previous),inside=[V2](),outside=[V2]()
        for next in polygon {
            let near=side(next)
            if (last<0) != (near<0) {
                let intersection=lerp(previous,next,last/(last-near))
                inside.append(intersection);outside.append(intersection)
            }
            if near>=0 {inside.append(next)} else {outside.append(next)}
            previous=next;last=near
        }
        return (inside,outside)
    }

    struct Mask {
        let rim:[V2]
        let low,high:V2
        let gap:Float
        init(_ rim:[V2],_ gap:Float) {
            self.rim=rim;self.gap=gap
            low=rim.dropFirst().reduce(rim[0],simd_min)-gap
            high=rim.dropFirst().reduce(rim[0],simd_max)+gap
        }
        init(_ body:OBB,_ gap:Float) {self.init(MKReturns.rect(body),gap)}

        func trim(_ points:[V2],minimum:Float)->[[V2]] {
            let a=points.dropFirst().reduce(points[0],simd_min),b=points.dropFirst().reduce(points[0],simd_max)
            if any(b .<= low) || any(a .>= high) {return [points]}
            let hand:Float=MKReturns.signedArea(rim)>0 ? 1:-1
            var middle=points,remaining=[[V2]]()
            for i in rim.indices {
                let cut=MKReturns.split(middle,on:rim[i],to:rim[(i+1)%rim.count],hand:hand,pad:gap)
                guard cut.inside.count>=3 else {return [points]}
                middle=cut.inside
                if abs(MKReturns.signedArea(cut.outside))>minimum {remaining.append(cut.outside)}
            }
            return remaining
        }

        func enclosesPart(of polygon:[V2])->Bool {
            let hand:Float=MKReturns.signedArea(rim)>0 ? 1:-1
            var subject=polygon
            for i in rim.indices {
                subject=MKReturns.split(subject,on:rim[i],to:rim[(i+1)%rim.count],hand:hand).inside
                if subject.count<3 {return false}
            }
            return abs(MKReturns.signedArea(subject))>0.008
        }
    }

    private static func intersection(_ shape:[V2],_ outline:[V2])->[V2] {
        let hand:Float=signedArea(outline)>0 ? 1:-1
        var subject=shape
        for i in outline.indices {
            subject=split(subject,on:outline[i],to:outline[(i+1)%outline.count],hand:hand).inside
            if subject.count<3 {return []}
        }
        return subject
    }

    private mutating func install(_ patch:Patch) {
        let start=Tile(patch.low),end=Tile(patch.high)
        for z in start.z...end.z {for x in start.x...end.x {
            let key=Tile(x,z),rim=MiltonPatch.bounds(patch.rim,key.lo,key.lo+Tile.side)
            guard abs(Self.signedArea(rim))>0.008 else {continue}
            tiles[key,default:[]].append(Patch(district:patch.district,rim:rim,finish:patch.finish,tint:patch.tint,rise:patch.rise))
        }}
    }

    static func make(_ c:Catalog)->Self {
        var layout=MKReturns()
        let lots=c.tiles.values.flatMap{$0}
        func lot(_ id:Int)->Lot? {lots.first{ $0.seed==id && ($0.kind == .office || $0.kind == .city) }}
        func site(_ district:District,_ base:V2,_ yaw:Float,_ designs:[Design]) {
            let f=dir(yaw),r=right(f)
            let area=OBB(base,V2(104,105),yaw)
            let masks=clearances(c,near:area)
            var paving=[Mask]()
            for (n,design) in designs.enumerated() {
                let p=base+r*design.centre.x+f*design.centre.y
                let root=OBB(p,design.size,yaw+design.turn)
                let outline=rect(root,design.cut)
                let fragments=(masks+paving).reduce([outline]) { pieces, mask in
                    pieces.flatMap{ mask.trim($0,minimum:0.56) }
                }.filter{ part in
                    abs(signedArea(part))>1.15 && usable(part,c)
                }
                let finish=design.finish
                let lift:Float=finish == .bed ? 0.043:0.021
                for piece in fragments {
                    layout.install(Patch(district:district,rim:piece,finish:finish,tint:design.tint,rise:lift))
                    paving.append(Mask(piece,0.035))
                }
                guard !fragments.isEmpty else {continue}
                layout.details(design,root,district,fragments,lift,(n+3)*71+district.rawValue.utf8.count*23)
            }
        }
        if let port=lot(1513) {
            site(.portway,port.p,port.yaw,[
                Design(-11.46,-3.25,3.85,27.6,.basket,0xa98c7d),
                Design(11.31,-2.74,3.63,27.2,.flag,0xaca99e),
                Design(1.4,-16.23,21.2,11.3,.service,0x5c5d58,2.6),
                Design(-12.7,-17.26,5.26,6.9,.bed,0x675b48,0.80),
                Design(8.61,-22.69,10.4,3.13,.bed,0x756751,0.92)
            ])
        }
        if let saxon=lot(1507) {
            site(.saxon,saxon.p,saxon.yaw,[
                Design(-8.77,-1.15,4.04,25.3,.flag,0xb1aa9d),
                Design(8.09,-3.66,3.12,24.8,.basket,0xa68172),
                Design(-18.8,-8.07,14.7,17.5,.basket,0xa58b77,2.9),
                Design(-18.2,-18.1,11.9,3.47,.bed,0x6f6550,0.96),
                Design(-27.1,-8.02,3.2,12.0,.bed,0x716451,0.48)
            ])
        }
        if let chaffron=lot(1496) {
            site(.chaffron,chaffron.p,chaffron.yaw,[
                Design(-11.57,-1.4,4.43,24.5,.flag,0xb0aca1),
                Design(10.56,-4.07,3.86,23.8,.flag,0xaaa492),
                Design(-22.8,-5.83,16.6,20.4,.basket,0xab8872,4.2),
                Design(-30.39,-17.6,12.7,5.7,.bed,0x695d49,1.45),
                Design(-26.12,5.04,11.4,4.0,.bed,0x71634e,1.08),
                Design(-28.1,8.83,21.6,3.51,.flag,0xaba899,0.55)
            ])
        }
        site(.grove,V2(5290,8723),0.63,[
            Design(-15.09,-0.43,5.08,28.7,.flag,0xb0aa9d,0.93),
            Design(15.15,-0.43,5.21,28.7,.flag,0xaba99e,0.99),
            Design(0.0,-12.28,25.8,4.21,.basket,0xa78b77,1.63),
            Design(0.0,-18.97,31.4,8.75,.basket,0x9f7b69,2.65),
            Design(-8.79,-25.72,10.4,3.77,.bed,0x73644e,0.93),
            Design(8.92,-25.72,10.4,3.77,.bed,0x70624b,0.93),
            Design(15.37,16.1,4.66,7.98,.flag,0xb1ab9b,0.94),
            Design(-14.88,16.1,4.66,7.98,.flag,0xb1ab9b,0.94)
        ])
        site(.offices,V2(5549.73,8780.63),0,[
            Design(0.19,-5.22,10.38,23.4,.service,0x62615b,1.28),
            Design(-6.57,-5.0,2.63,24.62,.flag,0xada694,0.44),
            Design(6.90,-6.0,2.41,22.98,.flag,0xa9a699,0.55),
            Design(0.17,6.29,10.8,4.54,.basket,0xa78273,0.90),
            Design(-4.28,11.08,4.58,4.02,.bed,0x6f6350,0.69),
            Design(5.03,11.12,4.06,4.17,.bed,0x70644d,0.81),
            Design(0.15,17.33,3.41,17.15,.flag,0xaaab9d,0.62)
        ])
        return layout
    }

    private struct RoadPiece:Hashable {let id,index:Int}

    private struct Design {
        let centre,size:V2
        let finish:Finish
        let tint:Int
        let cut,turn:Float
        init(_ x:Float,_ z:Float,_ width:Float,_ depth:Float,_ finish:Finish,_ tint:Int,_ cut:Float=0.48,_ turn:Float=0) {
            centre=V2(x,z);size=V2(width,depth);self.finish=finish;self.tint=tint;self.cut=cut;self.turn=turn
        }
    }

    static func clearances(_ c:Catalog,near area:OBB)->[Mask] {
        var masks=[Mask]()
        func near(_ p:V2,_ extent:Float=2)->Bool {area.distanceTo(p)<extent}
        func box(_ b:OBB,_ margin:Float=0.21) {
            if near(b.p,length(b.half)+margin) {masks.append(Mask(b,margin))}
        }
        func polygon(_ r:[V2],_ margin:Float=0.12) {
            if r.contains(where:{near($0,15)}) {masks.append(Mask(r,margin))}
        }
        for b in MiltonBoulevards.protected {box(b,0.45)}
        for drive in c.driveways {box(drive.footprint,0.32)}
        for marker in c.markers where marker.story>=0 && near(marker.p,9) {
            box(OBB(marker.p,V2(repeating:min(17,max(9,marker.radius*2+2)))),0.33)
        }
        for car in c.vehicles where near(car.p,8) {box(car.box,0.42)}
        for key in c.tiles.keys.sorted() where near(key.mid,Tile.side*0.92) {
            for lot in c.tiles[key] ?? [] where near(lot.p,length(lot.body.half)+0.8) {box(lot.body,0.25)}
        }
        var earlier=Set<String>()
        for key in c.walls.keys.sorted() where near(V2(Float(key.x)*32+16,Float(key.z)*32+16),47) {
            for wall in c.walls[key] ?? [] where near(wall.shape.p,length(wall.shape.half)+1) {
                let id="\(wall.shape.p) / \(wall.shape.half) / \(wall.shape.r)"
                if earlier.insert(id).inserted {box(wall.shape,0.24)}
            }
        }
        for collection in [c.aprons,c.walkSurfaces,c.cornishFootways] {
            for key in collection.keys.sorted() where near(key.mid,Tile.side*0.97) {
                for surface in collection[key] ?? [] {
                    polygon([xz(surface.a),xz(surface.b),xz(surface.c),xz(surface.d)],0.095)
                }
            }
        }
        for key in c.miltonBoulevards.tiles.keys.sorted() where near(key.mid,Tile.side*0.97) {
            guard let tile=c.miltonBoulevards.tiles[key] else {continue}
            for patch in tile.patches {polygon(patch.rim,0.09)}
            for plant in tile.plants {box(OBB(plant.p,V2(repeating:plant.tree ? max(1.35,plant.trunk*2):plant.breadth*1.45)),0.32)}
            for lamp in tile.lamps {box(OBB(lamp.p,V2(repeating:0.42)),0.23)}
        }
        for key in c.stands.keys.sorted() where near(key.mid,Tile.side*0.97) {
            for prop in c.stands[key] ?? [] {box(prop.body,0.28)}
        }
        for key in c.planters.keys.sorted() where near(key.mid,Tile.side*0.97) {
            for prop in c.planters[key] ?? [] {box(prop.body,0.22)}
        }
        for key in c.redwayProps.keys.sorted() where near(key.mid,Tile.side*0.97) {
            for prop in c.redwayProps[key] ?? [] {box(prop.box,0.29)}
        }
        let nearby=Tile(area.p)
        for z in -1...1 {for x in -1...1 {
            let key=nearby.offset(x,z)
            let field=c.fields(key)
            for piece in field.pieces {box(piece.body,0.61)}
            for flock in field.flock {box(OBB(flock.p,V2(repeating:2.9)),0.19)}
            for prop in c.household[key] ?? [] {box(prop.body,0.26)}
        }}
        var roadPieces=Set<RoadPiece>()
        for z in -1...1 {for x in -1...1 {
            let key=nearby.offset(x,z)
            for segment in c.world.drawing[key] ?? [] {
                let id=RoadPiece(id:segment.id,index:segment.index)
                guard roadPieces.insert(id).inserted else {continue}
                let road=c.world.roads[segment.id]
                let a=road.points[segment.index].p,b=road.points[segment.index+1].p
                let p=(a+b)*0.5,span=distance(a,b)
                if span<0.02 || !near(p,17+span*0.5) {continue}
                let section=c.world.surface(road,segment.index)
                let edge:Float=section.walk ? 2.72:1.09
                box(OBB(p,V2(road.style.width+edge*2,span+0.72),yawOf(b-a)),0.085)
            }
        }}
        return masks
    }

    private static func usable(_ poly:[V2],_ c:Catalog)->Bool {
        let centre=poly.reduce(V2.zero,+)/Float(poly.count)
        var probes=[centre]
        for i in poly.indices {
            let a=poly[i],b=poly[(i+1)%poly.count]
            let steps=max(1,Int(ceil(distance(a,b)/2.12)))
            for k in 0..<steps {
                let p=lerp(a,b,Float(k)/Float(steps))
                probes.append(p);probes.append(lerp(p,centre,0.48))
            }
        }
        return probes.allSatisfy { p in
            c.world.edgeDistance(p)>1.00 && !Redway.onPath(p,2.2) && c.world.span(p,margin:0.8)==nil &&
                !c.conflictsWithReservation(OBB(p,V2(repeating:0.09)),0.02) &&
                c.grid.allSatisfy{course in !course.trace.contains{abs($0.x-p.x)<11 && abs($0.y-p.y)<11 && distance_squared($0,p)<sq(10)}}
        }
    }

    private mutating func details(_ design:Design,_ root:OBB,_ district:District,_ spaces:[[V2]],_ level:Float,_ salt:Int) {
        let f = -right(root.r),r=root.r,x=root.half.x,z=root.half.y
        func trim(_ local:V2,_ size:V2,_ finish:Finish,_ tint:Int,_ rise:Float,_ turn:Float=0)->[Patch] {
            let p=root.p+r*local.x+f*local.y
            let shape=Self.rect(OBB(p,size,yawOf(f)+turn),finish == .leaf ? 0.38:0)
            return spaces.compactMap { part in
                let poly=Self.intersection(shape,part)
                if abs(Self.signedArea(poly))<0.012 {return nil}
                return Patch(district:district,rim:poly,finish:finish,tint:tint,rise:level+rise)
            }
        }
        func draw(_ local:V2,_ size:V2,_ finish:Finish,_ tint:Int,_ rise:Float,_ turn:Float=0) {
            for patch in trim(local,size,finish,tint,rise,turn) {install(patch)}
        }
        switch design.finish {
        case .flag:
            for side:Float in [-1,1] {
                draw(V2(side*(x-0.25),0),V2(0.14,2*z-0.8),.edge,0x74776c,0.006)
            }
            for at in [-z*0.70,z*0.69] {
                draw(V2(0,at),V2(0.73,0.39),.iron,0x474842,0.010)
                for rib:Float in [-0.19,-0.095,0,0.095,0.19] {
                    draw(V2(rib,at),V2(0.035,0.29),.iron,0x81817a,0.013)
                }
            }
        case .basket:
            for side:Float in [-1,1] {
                draw(V2(side*(x-0.56),0),V2(0.23,z*1.55),.edge,0x695953,0.006)
                draw(V2(0,side*(z-0.59)),V2(x*1.60,0.21),.edge,0x695953,0.006)
            }
            if x>4.0 && z>2.1 {
                let tone=district == .chaffron ? 0xba997a:0xb7aa91
                for at in [-x*0.54,0,x*0.54] {
                    draw(V2(at,0),V2(0.88,0.88),.edge,tone,0.008,pi/4)
                    draw(V2(at,0),V2(0.36,0.36),.ink,0x626458,0.011,pi/4)
                }
            }
        case .service:
            for side:Float in [-1,1] {
                draw(V2(side*(x-0.29),0),V2(0.12,z*1.55),.ink,0xcdb778,0.010)
            }
            if x>4.25 && z>4.25 {
                for at:Float in [-2.45,-0.03,2.39] {
                    draw(V2(at,z-2.19),V2(0.099,4.27),.ink,0xc6c3ad,0.010)
                }
                draw(V2(-0.02,z-4.27),V2(4.87,0.10),.ink,0xc6c3ad,0.010)
                draw(V2(-0.43,-z+1.34),V2(0.53,1.12),.iron,0x414844,0.009)
                draw(V2(0.48,-z+1.33),V2(0.43,0.83),.iron,0x4d5047,0.009)
            }
        case .bed:
            for side:Float in [-1,1] {
                draw(V2(side*(x-0.19),0),V2(0.23,z*1.76),.edge,0x989181,0.024)
                draw(V2(0,side*(z-0.20)),V2(x*1.77,0.24),.edge,0xa39a89,0.024)
            }
            // Creeping ground cover in deliberate groups, within the
            // shallow bed. These folds are below ordinary kerb height.
            var rng=RNG(salt)
            for i in 0..<max(4,min(10,Int(x*z*0.43))) {
                let p=V2(rng.range(-x*0.71,x*0.71),rng.range(-z*0.64,z*0.64))
                let w=rng.range(0.48,1.07),d=rng.range(0.51,1.20)
                draw(p,V2(w,d),.leaf,[0x5f6d43,0x69754a,0x475f3b][i%3],0.005,rng.range(-0.92,0.92))
            }
        default:break
        }
    }
}
