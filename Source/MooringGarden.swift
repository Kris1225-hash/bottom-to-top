import Foundation
import simd

/// Dry land improvements around Long Stay. Positions are local to the
/// basin, with +x towards Marina and +z along its northbound carriageway.
enum MooringGarden {
    static let nook=LongStay.at(-30.31,-3.73)
    static let southGate=LongStay.at(-13.98,-15.62)
    static let northGate=LongStay.at(-15.64,16.40)
    static let gardenGate=LongStay.at(-33.41,0.55)
    static let cover=OBB(V2(6101.52,8686.32),V2(5.18,10),1.4338)

    // Preserve all quay, rail, planting, parking and boarding geometry.
    // The halo includes rocks, rope posts and the existing grass tufts.
    static let inherited:[OBB]=[
        LongStay.bankBlock,
        LongStay.Rect(-24.08,-14.08,-14.25,14.08).shape,
        LongStay.Rect(-14.82,-9.29,-7.37,9.35).shape,
        LongStay.Rect(-12.8,-5.75,-4.02,6.31).shape,
        LongStay.Rect(-4.20,-8.67,5.28,8.67).shape,
        cover,
        MiltonBoulevards.dealer,
        MiltonBoulevards.escape,
        MultiStorey.footprint.box
    ]+LongStay.hardscape.map(\.reservation)+LongStay.rails.map(\.shape)+MiltonBoulevards.handoff

    static func near(_ p:V2)->Bool {
        abs(p.x-6009.0)<107 && abs(p.y-8708)<94
    }

    static func make(_ atlas:Catalog)->MiltonBoulevards {
        var builder=MooringSurvey(atlas,MiltonBoulevards())
        builder.publicWalk()
        builder.plots()
        builder.woodland()
        builder.frontages()
        return builder.layout
    }
}

struct MooringProp {
    enum Kind {
        case bench,shed,store,raisedBed,butt,notice,play,bin,bikeHoop,office
    }
    let kind:Kind
    let p:V2
    let y,yaw:Float
    let size:V2
    let height:Float
    let variant:Int

    var body:OBB {OBB(p,size,yaw)}
    var solid:OBB? {
        switch kind {
        case .play,.office:return nil
        default:return body
        }
    }
    var isBuilding:Bool {kind == .shed || kind == .store}
}

private struct MooringSurvey {
    let atlas:Catalog
    let oldWalls:[Tile:[Wall]]
    let sites:[Site]
    var layout:MiltonBoulevards

    init(_ atlas:Catalog,_ before:MiltonBoulevards) {
        self.atlas=atlas
        oldWalls=atlas.walls
        sites=atlas.markers.filter{MooringGarden.near($0.p)}
        layout=before
    }

    private func world(_ q:V2)->V2 {LongStay.at(q.x,q.y)}

    private func blank(_ points:[V2],_ margin:Float=0.08,road:Float=2.38)->Bool {
        if MooringGarden.inherited.contains(where:{MiltonPatch.intersects(points,$0,margin)}) {return false}
        let lo=points.reduce(V2(repeating:.infinity),simd_min)
        let hi=points.reduce(V2(repeating:-.infinity),simd_max)
        let a=Tile(lo,32),b=Tile(hi,32)
        for j in a.z...b.z {for i in a.x...b.x {
            if oldWalls[Tile(i,j)]?.contains(where:{MiltonPatch.intersects(points,$0.shape,margin)})==true {return false}
        }}
        for car in atlas.vehicles where all(car.p .>= lo-5) && all(car.p .<= hi+5) {
            if MiltonPatch.intersects(points,car.box,margin) {return false}
        }
        for site in sites {
            let w=min(11.8,max(2.3,site.radius*2+1.4))
            if MiltonPatch.intersects(points,OBB(site.p,V2(repeating:w)),margin) {return false}
        }
        for i in points.indices {
            let p=points[i],q=points[(i+1)%points.count]
            let steps=max(1,Int(ceil(distance(p,q)/1.05)))
            for j in 0...steps {
                let k=lerp(p,q,Float(j)/Float(steps))
                if atlas.world.edgeDistance(k)<road || isBridge(k) {return false}
            }
        }
        return true
    }

    private func frame(_ p:V2,_ size:V2,_ yaw:Float,_ trim:Float)->[V2] {
        let f=dir(yaw),r=right(f),h=size*0.5
        let s=min(trim,min(h.x,h.y)*0.46)
        let vertices=[
            V2(-h.x+s,-h.y),V2(h.x-s,-h.y),V2(h.x,-h.y+s),V2(h.x,h.y-s),
            V2(h.x-s,h.y),V2(-h.x+s,h.y),V2(-h.x,h.y-s),V2(-h.x,-h.y+s)
        ]
        return vertices.map{p+r*$0.x+f*$0.y}
    }

    @discardableResult private mutating func ground(_ points:[V2],_ form:MiltonSurface,
                                                     _ tint:Int,_ detail:Int=0,_ road:Float=2.38)->Bool {
        guard blank(points,road:road) else {return false}
        layout.append(MiltonPatch(rim:points,surface:form,tint:tint,seed:Tile(points[0],4).seed,detail:detail),atlas)
        return true
    }

    @discardableResult private mutating func bed(_ q:V2,_ size:V2,_ form:MiltonSurface,_ tint:Int,
                                                  _ detail:Int=0,_ trim:Float=0.72)->Bool {
        ground(frame(world(q),size,LongStay.yaw,trim),form,tint,detail)
    }

    private mutating func ribbon(_ local:[V2],_ width:Float,_ tint:Int) {
        let p=local.map(world)
        var side=[V2]()
        for i in p.indices {
            let a=unit(p[i]-p[max(0,i-1)]),b=unit(p[min(p.count-1,i+1)]-p[i])
            let f=unit(a+b)
            side.append(right(f)*width*0.5/max(0.72,i>0 ? dot(a,f):dot(b,f)))
        }
        for i in 1..<p.count {
            let a=p[i-1],b=p[i],r=side[i-1],s=side[i]
            let n=max(1,Int(ceil(distance(a,b)/4.92)))
            for j in 0..<n {
                let x=Float(j)/Float(n),y=Float(j+1)/Float(n)
                let start=lerp(a,b,x),end=lerp(a,b,y),u=lerp(r,s,x),v=lerp(r,s,y)
                ground([start-u,start+u,end+v,end-v],.aggregate,tint,1)
            }
        }
    }

    private mutating func add(_ kind:MooringProp.Kind,_ q:V2,_ size:V2,_ height:Float,
                               _ turn:Float=0,_ variant:Int=0) {
        let p=world(q),yaw=LongStay.yaw+turn
        let footprint=frame(p,size,yaw,0.007)
        let span:Float=kind == .shed || kind == .store ? 0.63:0.30
        guard blank(footprint,span,road:kind == .bench ? 4:5.3) else {return}
        let plan=layout.height(p)
        let y=max(plan ?? atlas.contactY(p),atlas.groundMesh(p))
        layout.append(MooringProp(kind:kind,p:p,y:y,yaw:yaw,size:size,height:height,variant:variant))
    }

    mutating func publicWalk() {
        let resin=0xb0a395
        // A narrow dry strip beside the Laundry joins the original flags
        // without putting any geometry against the rail or its planting.
        ribbon([V2(-13.49,-9.57),V2(-13.51,-10.77),V2(-13.65,-12.82),
                V2(-13.98,-15.62)],0.84,resin)
        // The existing near quay remains the approach. Both ends of the
        // new inland footway go around the return rails on dry land.
        ribbon([V2(-13.98,-15.62),V2(-19.63,-16.48),V2(-25.39,-16.69),
                V2(-28.46,-13.71),V2(-28.46,12.52),V2(-27.64,16.78),
                V2(-24.20,19.11),V2(-16.49,18.64),V2(-15.64,16.40)],2.38,resin)
        ribbon([V2(-28.46,-14.1),V2(-31.8,-18.39),V2(-41.5,-19.62),V2(-47.72,-17.36),
                V2(-50.78,-9.73),V2(-50.24,0.55),V2(-51.16,10.83),
                V2(-47.7,20.37),V2(-38.36,23.32),V2(-28.8,20.21)],2.14,resin)
        ribbon([V2(-28.46,0.55),V2(-34.17,0.55),V2(-42.72,0.82),V2(-50.24,0.55)],2.36,0xb5a797)
        ribbon([V2(-36.30,0.65),V2(-36.30,-6.61)],1.65,resin)
        ribbon([V2(-34.22,0.60),V2(-34.22,8.8)],1.74,resin)
        // Join the unaltered far strip beyond the old reed group. The
        // last 20 cm is dry soil between the old flags and new resin.
        ribbon([V2(-28.46,-0.92),V2(-26.40,-0.92),V2(-24.43,-0.92)],1.78,resin)
        bed(V2(-30.69,-4.57),V2(5.06,8.11),.brick,0x9e8570,2,0.87)
        bed(V2(-31.37,7.58),V2(4.92,7.43),.flag,0xbdb29e,2,0.62)
        add(.bench,V2(-31.67,-6.23),V2(1.69,0.68),0.88,pi/2,0)
        add(.bench,V2(-31.67,-2.85),V2(1.69,0.68),0.88,pi/2,1)
        add(.bin,V2(-32.39,-8.22),V2(0.48,0.48),0.78,0,0)
        add(.bikeHoop,V2(-31.95,10.35),V2(1.40,0.58),0.77,pi/2,0)
        add(.play,V2(-31.76,6.77),V2(1.75,3.34),0,0,0)
        add(.notice,V2(-31.58,1.61),V2(1.34,0.26),1.74,pi/2,0)
    }

    mutating func plots() {
        let earth=0x716149
        bed(V2(-40.38,-7.80),V2(14.11,13.72),.beds,earth,2,1.52)
        bed(V2(-40.39,9.9),V2(13.62,15.57),.beds,0x76654c,2,1.92)
        bed(V2(-53.21,-10.19),V2(6.53,12.43),.lawn,0x798256,2,1.04)
        bed(V2(-51.98,17.29),V2(9.05,7.53),.lawn,0x69794f,2,0.93)
        bed(V2(-31.44,-12.76),V2(3.49,4.34),.beds,0x8b7751,2,0.65)
        bed(V2(-31.79,13.81),V2(3.47,5.53),.beds,0x8b7956,2,0.65)
        // Beds are in usable allotments with two unobstructed mouths.
        for x:Float in [-39.32,-42.38] {
            for z:Float in [-5.43,-10.35] {
                add(.raisedBed,V2(x,z),V2(1.67,3.57),0.33,0,z>(-9) ? 1:2)
            }
        }
        for x:Float in [-37.8,-41.29,-45.10] {
            add(.raisedBed,V2(x,9.31),V2(1.44,4.49),0.31,0,x<(-41) ? 3:0)
        }
        for x:Float in [-37.96,-42.01] {
            add(.raisedBed,V2(x,14.52),V2(1.58,3.19),0.33,0,x<(-40) ? 2:0)
        }
        add(.shed,V2(-46.31,-12.32),V2(3.13,2.39),2.58,pi/2,0)
        add(.store,V2(-45.66,4.87),V2(2.65,2.15),2.41,0,1)
        add(.butt,V2(-47.93,-10.89),V2(0.61,0.63),0.91,0,0)
        add(.butt,V2(-47.50,6.31),V2(0.54,0.58),0.82,0,1)
        bed(V2(-45.57,18.77),V2(3.37,2.11),.flag,0xb5a795,2,0.69)
        add(.bench,V2(-45.57,18.74),V2(1.65,0.68),0.86,pi/2.6,1)

        for (x,z) in [(-32.41,-14.2),(-32.61,-13.2),(-32.18,-11.78),(-32.71,12.15),
                      (-32.24,14.28),(-32.31,15.95),(-52.42,-15.34),(-53.77,-15.82),
                      (-52.81,-7.08),(-53.78,14.61),(-51.93,15.46),(-54.27,18.82)] as [(Float,Float)] {
            foliage(.grass,V2(x,z),0.33,1.03)
        }
        for (x,z) in [(-47.12,-6.57),(-46.89,-5.12),(-47.4,-3.50),(-37.96,17.7),
                      (-39.39,17.65),(-41.15,17.55),(-52.16,13.05)] as [(Float,Float)] {
            foliage(.hedge,V2(x,z),0.43,1.57)
        }
    }

    private mutating func foliage(_ kind:MiltonPlant.Kind,_ q:V2,_ h:Float,_ w:Float) {
        let p=world(q),key=Tile(p,2)
        let radius=kind == .grass || kind == .hedge ? w*0.82:w*0.91
        if MooringGarden.inherited.contains(where:{$0.distanceTo(p)<radius}) ||
            atlas.world.edgeDistance(p)<(kind == .grass ? 2.71:4.6) {return}
        let box=frame(p,V2(repeating:kind == .grass ? w*0.58:1.40),0,0.10)
        guard blank(box,0.24,road:2.6) else {return}
        if kind != .grass && layout.height(p) != nil {return}
        let yaw=Float(key.seed%45)*0.14
        layout.append(MiltonPlant(kind:kind,p:p,yaw:yaw,height:h,breadth:w,seed:key.seed))
    }

    mutating func woodland() {
        let gold:[(Float,Float,Float,Float)]=[
            (-32.56,-8.17,7.51,3.81),(-31.67,11.23,8.04,4.06),
            (-35.75,20.56,8.67,4.39),(-40.48,23.95,9.7,4.78),(-46.73,26.41,8.89,4.61),
            (-43.36,-23.24,9.53,4.83),(-49.25,-20.89,8.83,4.46),
            (-61.35,-12.88,9.14,4.78),(-64.17,-8.88,9.83,4.95),(-68.84,-6.57,10.14,4.92),
            (-64.28,18.51,9.51,4.77),(-68.87,21.61,10.69,5.12),(-68.5,25.97,9.49,4.46),
            (-52.9,32.37,8.85,4.27),(-42.13,36.57,8.64,4.39)
        ]
        let copper:[(Float,Float,Float,Float)]=[
            (-53.05,-15.97,10.72,6.82),(-54.33,-2.31,11.31,6.87),(-56.56,13.17,10.26,6.7),
            (-60.98,-25.69,11.85,7.04),(-61.49,30.6,11.53,7.39),(-71.43,-10.57,12.85,7.46),
            (-79.49,10.91,12.23,7.95),(-75.85,31.55,11.83,7.21),
            (-94.34,-18.51,11.76,7.93),(-98.87,5.48,12.31,8.07),(-87.73,21.71,12.73,7.49),
            (-84.23,-36.11,10.12,6.58),(-39.02,-32.62,10.39,6.95)
        ]
        let reds:[(Float,Float,Float,Float)]=[
            (-30.61,-20.90,5.83,3.75),(-34.70,-23.49,6.42,4.25),(-28.42,24.72,5.48,3.54),
            (-50.92,-25.80,6.33,4.16),(-59.81,8.71,6.48,4.06),(-79.01,-6.71,6.21,4.29),
            (-60.83,21.93,6.6,4.1),(-31.04,31.61,6.0,3.8),(-45.37,29.86,6.15,4.12),
            (-20.61,27.1,6.02,3.6),(-17.80,-30.33,6.08,3.77)
        ]
        for (x,z,h,w) in gold {foliage(.goldBirch,V2(x,z),h,w)}
        for (x,z,h,w) in copper {foliage(.copperBeech,V2(x,z),h,w)}
        for (x,z,h,w) in reds {foliage(.redRowan,V2(x,z),h,w)}

        for (q,size,tint) in [
            (V2(-44.6,-25.3),V2(18.6,7.28),0x788053),
            (V2(-56.1,8.3),V2(7.67,26.2),0x728051),
            (V2(-61.8,26.36),V2(18.5,11.68),0x7c8353),
            (V2(-66.3,-14.82),V2(21.2,12.7),0x777e55),
            (V2(-31.05,26.78),V2(10.3,5.82),0x798453)
        ] as [(V2,V2,Int)] {
            bed(q,size,.lawn,tint,0,1.6)
        }
    }

    mutating func frontages() {
        // A base treatment is attached to a known blank return. The
        // original lots, shop fronts and walk-up doors stay in service.
        let selected:[Int:Int]=[7664:0,7665:1,7663:2,7667:3]
        let key=LongStay.tile
        for dx in -1...1 {for dz in -1...1 {
            guard let lots=atlas.tiles[key.offset(dx,dz)] else {continue}
            for lot in lots {
                guard let style=selected[lot.seed],lot.kind == .office else {continue}
                let a=dir(lot.yaw),b=right(a)
                let toBasin=unit(LongStay.centre-lot.p)
                // Use an outward return, never the front with the shop
                // sign. Maximum projection from the lot is 11 cm.
                let positive=dot(toBasin,b)>0
                let normal=positive ? b:-b
                // The grid pack's loading shutter occupies +X at z −5...−2,
                // its −X stair panel z 1...3.4, and both pillared openings
                // start at z 4.8 in the unscaled model. Use its solid field.
                let depth=lot.size.z/14
                let low:Float=positive ? -1.63:-6.47
                let high:Float=positive ? 4.40:0.63
                let p=lot.p+normal*(lot.size.x*0.5+0.079)+a*((low+high)*0.5*depth)
                let width=(high-low)*depth
                let yaw=yawOf(normal)
                let face=frame(p,V2(width,0.034),yaw,0.005)
                if MooringGarden.inherited.contains(where:{MiltonPatch.intersects(face,$0)}) {continue}
                layout.append(MooringProp(kind:.office,p:p,y:lot.height,yaw:yaw,size:V2(width,0.062),height:2.04,variant:style))
                // Small granite pads frame the ends of the exterior
                // return but leave the near-quay promenade original.
                if width>5 {
                    let f=right(normal)
                    let clear=p+normal*1.63+f*(width*0.25)
                    ground(frame(clear,V2(width*0.46,2.31),yaw,0.52),.flag,0xa49b88,1)
                }
            }
        }}
    }
}
