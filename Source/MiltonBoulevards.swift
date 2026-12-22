import Foundation
import simd

/// Sloped dropped kerbs at the ends of the pedestrian links. They change
/// the footway height only, and don't add crossings to the road graph.
enum MiltonKerbs {
    struct Gate {
        let a,b:String
        let point:V2
        let along:V2
        let clear:Float
        let taper:Float

        func serves(_ road:Road)->Bool {
            (road.a==a && road.b==b) || (road.a==b && road.b==a)
        }
        func factor(_ p:V2)->Float {
            let d=abs(dot(p-point,along))
            return mix(0.18,1,sat((d-clear)/taper))
        }
    }

    static let gates=[
        Gate(a:"v7h6e",b:"canal2",point:V2(5756.64,8620),along:V2(1,0),clear:1.47,taper:0.94),
        Gate(a:"v7h7e",b:"canal1",point:V2(5754.83,8410),along:V2(1,0),clear:1.47,taper:0.94),
        Gate(a:"canal1",b:"canal2",point:V2(5860,8509.1),along:V2(0,1),clear:1.42,taper:0.93)
    ]

    static func scale(_ road:Road,_ p:V2)->Float {
        guard p.x>=5751 && p.x<=5868 && p.y>=8403 && p.y<=8628 else {return 1}
        for gate in gates where gate.serves(road) {return gate.factor(p)}
        return 1
    }

    /// Exact vertices at the ends of both tapers and the flat landing.
    static func profile(_ road:Road,_ a:RoadSample,_ b:RoadSample)->[Float]? {
        guard let gate=gates.first(where:{$0.serves(road)}) else {return nil}
        let start=dot(a.p-gate.point,gate.along),end=dot(b.p-gate.point,gate.along)
        let outer=gate.clear+gate.taper
        guard min(start,end)<outer,max(start,end) > -outer else {return nil}
        let levels=[-outer,-gate.clear,gate.clear,outer]
        var parts=levels.map{($0-start)/(end-start)}.filter{$0>0.0001 && $0<0.9999}
        parts.append(0);parts.append(1)
        return parts.sorted()
    }
}

enum MiltonSurface:Hashable {
    case flag,brick,aggregate,lawn,beds,tactile

    var walks:Bool {self == .flag || self == .brick || self == .aggregate}
    var raised:Float {
        switch self {
        case .flag:return 0.028
        case .brick:return 0.037
        case .aggregate:return 0.031
        case .lawn:return 0.013
        case .beds:return 0.053
        case .tactile:return 0.008
        }
    }
}

struct MiltonFace {
    let a,b,c:V3
    var centre:V3 {(a+b+c)/3}
    var lower:V2 {simd_min(xz(a),simd_min(xz(b),xz(c)))}
    var upper:V2 {simd_max(xz(a),simd_max(xz(b),xz(c)))}

    func height(_ p:V2)->Float? {
        let o=xz(a),u=xz(b)-o,v=xz(c)-o,r=p-o
        let d=cross2(u,v)
        guard abs(d)>0.0001 else {return nil}
        let w1=cross2(r,v)/d,w2=cross2(u,r)/d
        guard w1>=(-0.0007),w2>=(-0.0007),w1+w2<=1.0007 else {return nil}
        return a.y+w1*(b.y-a.y)+w2*(c.y-a.y)
    }
}

struct MiltonPatch {
    static func intersects(_ points:[V2],_ box:OBB,_ gap:Float=0)->Bool {
        let axes=[box.r,right(box.r)]+points.indices.map { i in
            right(unit(points[(i+1)%points.count]-points[i]))
        }
        let x=box.r,y=right(box.r)
        let local=points.map{$0-box.p}
        for a in axes where length_squared(a)>0.45 {
            let ext=(box.half.x+gap)*abs(dot(a,x))+(box.half.y+gap)*abs(dot(a,y))
            var minAt=Float.infinity,maxAt = -Float.infinity
            for q in local {
                let u=dot(a,q)
                minAt=min(minAt,u);maxAt=max(maxAt,u)
            }
            if minAt>=ext || maxAt<=(-ext) {return false}
        }
        return true
    }
    let rim:[V2]
    let surface:MiltonSurface
    let tint:Int
    let seed:Int
    let detail:Int
    var low:V2 {rim.dropFirst().reduce(rim[0],simd_min)}
    var high:V2 {rim.dropFirst().reduce(rim[0],simd_max)}

    static func bounds(_ points:[V2],_ lo:V2,_ hi:V2)->[V2] {
        func trim(_ points:[V2],_ axis:Int,_ clip:Float,_ sign:Float)->[V2] {
            guard var a=points.last else {return []}
            var da=(a[axis]-clip)*sign
            var out=[V2]()
            for b in points {
                let db=(b[axis]-clip)*sign
                if (da<0) != (db<0) {out.append(lerp(a,b,da/(da-db)))}
                if db>=0 {out.append(b)}
                a=b;da=db
            }
            return out
        }
        return trim(trim(trim(trim(points,0,lo.x,1),0,hi.x,-1),1,lo.y,1),1,hi.y,-1)
    }


    private static func half(_ points:[V2],_ origin:V2,_ side:Float)->[V2] {
        guard var a=points.last else {return []}
        func signed(_ p:V2)->Float {
            let q=p-origin
            return (q.y-q.x)*side
        }
        var da=signed(a)
        var out=[V2]()
        for b in points {
            let db=signed(b)
            if (da<0) != (db<0) {out.append(lerp(a,b,da/(da-db)))}
            if db>=0 {out.append(b)}
            a=b;da=db
        }
        return out
    }

    /// Split flags on the same diagonal as the terrain renderer. Steps
    /// divide the terrain mesh pitch, so each face lies on one terrain plane.
    func triangles(step:Float,sample:(V2)->Float)->[MiltonFace] {
        var out=[MiltonFace]()
        let lo=Tile(low,step),hi=Tile(high,step)
        for z in lo.z...hi.z {for x in lo.x...hi.x {
            let origin=V2(Float(x),Float(z))*step
            let cell=Self.bounds(rim,origin,origin+step)
            for side:Float in [-1,1] {
                let poly=Self.half(cell,origin,side)
                guard poly.count>=3 else {continue}
                let a=v3(poly[0],sample(poly[0]))
                for j in 1..<(poly.count-1) {
                    var b=v3(poly[j],sample(poly[j])),c=v3(poly[j+1],sample(poly[j+1]))
                    let area=cross(b-a,c-a).y
                    if abs(area)<0.00012 {continue}
                    if area<0 {swap(&b,&c)}
                    out.append(MiltonFace(a:a,b:b,c:c))
                }
            }
        }}
        return out
    }
}

struct MiltonPlant {
    enum Kind {case lime,birch,hawthorn,grass,hedge,goldBirch,copperBeech,redRowan}
    let kind:Kind
    let p:V2
    let yaw,height,breadth:Float
    let seed:Int
    var tree:Bool {kind != .grass && kind != .hedge}
    var trunk:Float {
        switch kind {
        case .lime,.copperBeech:return 0.28
        case .birch,.goldBirch:return 0.18
        default:return 0.20
        }
    }
}
struct MiltonLamp {
    enum Kind {case sodium,blade}
    let kind:Kind
    let p:V2
    let yaw:Float
    var height:Float {kind == .sodium ? 4.55:4.02}
}

struct MiltonPlotTile {
    var patches=[MiltonPatch]()
    var plants=[MiltonPlant]()
    var lamps=[MiltonLamp]()
    var mooring=[MooringProp]()
}

/// The district is authored after populating the legacy lots and car IDs.
/// It owns only the new pavements/planting profiles and their cell index.
struct MiltonBoulevards {
    private(set) var tiles=[Tile:MiltonPlotTile]()
    private var floor=[Tile:[MiltonFace]]()

    static let centre=V2(5430,8620)
    static let bounds=OBB(V2(5431,8620),V2(886,828))

    static let dealer=OBB(V2(5810,8857.5),V2(64,59))
    static let marina=OBB(V2(6057.5,8716.5),V2(65,57))
    static let handoff=MultiStorey.Portal.allCases.map {gate in
        let box=MultiStorey.apron(gate).box
        return OBB(box.p,box.half*2+10)
    }
    static let escape=OBB(V2(5886.5,8557),V2(57,12))
    static let protected=[dealer,marina,escape,MultiStorey.footprint.box]+handoff

    func height(_ p:V2)->Float? {
        guard (p.x>4860 && p.x<5920 && p.y>8110 && p.y<9090) || MooringGarden.near(p),
              let group=floor[Tile(p,16)] else {return nil}
        var best:Float?
        for face in group {
            if let y=face.height(p) {
                best=max(best ?? y,y)
            }
        }
        return best
    }

    private mutating func install(_ face:MiltonFace) {
        let lo=Tile(face.lower,16),hi=Tile(face.upper,16)
        for z in lo.z...hi.z {for x in lo.x...hi.x {floor[Tile(x,z),default:[]].append(face)}}
    }

    mutating func append(_ patch:MiltonPatch,_ atlas:Catalog) {
        let lo=Tile(patch.low),hi=Tile(patch.high)
        for z in lo.z...hi.z {for x in lo.x...hi.x {
            let key=Tile(x,z),rim=MiltonPatch.bounds(patch.rim,key.lo,key.lo+Tile.side)
            guard rim.count>=3 else {continue}
            let part=MiltonPatch(rim:rim,surface:patch.surface,tint:patch.tint,seed:patch.seed,detail:patch.detail)
            tiles[key,default:MiltonPlotTile()].patches.append(part)
            if patch.surface.walks {
                let faces=part.triangles(step:2,sample:{ p in
                    let ground=max(atlas.contactY(p),atlas.groundMesh(p))
                    return ground+part.surface.raised
                })
                for face in faces {install(face)}
            }
        }}
    }

    mutating func append(_ plant:MiltonPlant) {
        tiles[Tile(plant.p),default:MiltonPlotTile()].plants.append(plant)
    }

    fileprivate mutating func append(_ lamp:MiltonLamp) {
        tiles[Tile(lamp.p),default:MiltonPlotTile()].lamps.append(lamp)
    }

    mutating func append(_ prop:MooringProp) {
        tiles[Tile(prop.p),default:MiltonPlotTile()].mooring.append(prop)
    }

    func reserveStreetFurniture(_ atlas:Catalog,breakaway:Bool=false) {
        for key in tiles.keys.sorted() {
            guard let part=tiles[key] else {continue}
            for tree in part.plants where tree.tree {
                let root=atlas.groundMesh(tree.p)
                atlas.addWall(OBB(tree.p,V2(repeating:tree.trunk*2)),tree.height,root,2)
            }
            for lamp in part.lamps {
                atlas.addWall(OBB(lamp.p,V2(repeating:0.17)),lamp.height,atlas.contactY(lamp.p),5,
                              lampID:breakaway ? lamp.poleID:nil)
            }
            for prop in part.mooring {
                if let solid=prop.solid {
                    atlas.addWall(solid,prop.height,prop.y,5,solid:prop.isBuilding)
                }
            }
        }
    }

    static func make(_ atlas:Catalog)->Self {
        var survey=MiltonStreetSurvey(atlas)
        survey.precinct()
        survey.verges()
        survey.frontages()
        survey.groves()
        survey.tactile()
        return survey.layout
    }
}

private struct MiltonStreetSurvey {
    typealias Region=MiltonBoulevards

    let atlas:Catalog
    let world:Network
    let nearby:[Tile:[Wall]]
    let streets:[Road]
    let missionReserves:[OBB]
    var layout=MiltonBoulevards()

    init(_ atlas:Catalog) {
        self.atlas=atlas;world=atlas.world;nearby=atlas.walls
        let codes:Set<String>=["H4","H5","H6","H7","H8","V4","V5","V6","V7","V8"]
        streets=world.roads.filter{r in
            !r.ring && codes.contains(r.code) && r.points.contains{Region.bounds.distanceTo($0.p)<10}
        }
        missionReserves=atlas.markers.filter{$0.story>=0 && Region.bounds.distanceTo($0.p)<21}.map {
            let buffer=min(9,max(4.4,$0.radius+1.1))
            return OBB($0.p,V2(repeating:2*buffer))
        }
    }

    func protected(_ p:V2,_ gap:Float=0.05)->Bool {
        if Region.protected.contains(where:{$0.distanceTo(p)<gap}) {return true}
        return Redway.near(p,1.72+gap) || isBridge(p)
    }

    func meetsWall(_ p:V2,_ padding:Float)->Bool {
        nearby[Tile(p,32)]?.contains{$0.shape.distanceTo(p)<padding} == true
    }

    func hasVehicle(_ p:V2,_ padding:Float)->Bool {
        atlas.vehicles.contains{abs($0.p-p).max()<12 && $0.box.distanceTo(p)<padding}
    }

    func traversable(_ p:V2,_ edge:Float=2.34)->Bool {
        if protected(p) || world.edgeDistance(p)<edge || meetsWall(p,0.31) ||
            missionReserves.contains(where:{$0.distanceTo(p)<0.02}) {return false}
        return !hasVehicle(p,0.13)
    }

    private func samples(_ poly:[V2],step:Float,_ test:(V2)->Bool)->Bool {
        let lo=poly.dropFirst().reduce(poly[0],simd_min),hi=poly.dropFirst().reduce(poly[0],simd_max)
        for i in poly.indices {
            let p=poly[i],q=poly[(i+1)%poly.count]
            let n=max(1,Int(ceil(distance(p,q)/step)))
            for k in 0...n where !test(lerp(p,q,Float(k)/Float(n))) {return false}
        }
        let nx=max(1,Int(ceil((hi.x-lo.x)/step))),nz=max(1,Int(ceil((hi.y-lo.y)/step)))
        for z in 0..<nz {for x in 0..<nx {
            let t=V2((Float(x)+0.5)/Float(nx),(Float(z)+0.5)/Float(nz))
            let p=lo+(hi-lo)*t
            let crosses=poly.indices.map { i in
                let a=poly[i],b=poly[(i+1)%poly.count]
                return cross2(b-a,p-a)
            }
            if (crosses.allSatisfy{$0>=0.001} || crosses.allSatisfy{$0<=(-0.001)}) && !test(p) {
                return false
            }
        }}
        return true
    }

    private func rect(_ center:V2,_ size:V2,_ yaw:Float=0,_ chamfer:Float=0.58)->[V2] {
        let f=dir(yaw),r=right(f),h=size*0.5
        let s=min(chamfer,min(h.x,h.y)*0.49)
        let ring=[
            V2(-h.x+s,-h.y),V2(h.x-s,-h.y),V2(h.x,-h.y+s),V2(h.x,h.y-s),
            V2(h.x-s,h.y),V2(-h.x+s,h.y),V2(-h.x,h.y-s),V2(-h.x,-h.y+s)
        ]
        return ring.map{center+r*$0.x+f*$0.y}
    }

    private func slot(_ center:V2,_ dimensions:V2,_ yaw:Float=0)->[V2] {
        let f=dir(yaw)*dimensions.y*0.5,r=right(dir(yaw))*dimensions.x*0.5
        return [center-r-f,center+r-f,center+r+f,center-r+f]
    }

    @discardableResult private mutating func place(_ points:[V2],_ style:MiltonSurface,_ tint:Int,_ detail:Int=0,
                                                    road:Float=2.34)->Bool {
        let step:Float=style.walks ? 1.18:1.7
        guard samples(points,step:step,{traversable($0,road)}) else {return false}
        if Region.protected.contains(where:{MiltonPatch.intersects(points,$0,0.025)}) ||
            missionReserves.contains(where:{MiltonPatch.intersects(points,$0,0.025)}) {return false}
        let low=points.dropFirst().reduce(points[0],simd_min),high=points.dropFirst().reduce(points[0],simd_max)
        let lo=Tile(low,32),hi=Tile(high,32)
        for z in lo.z...hi.z {for x in lo.x...hi.x {
            if nearby[Tile(x,z)]?.contains(where:{MiltonPatch.intersects(points,$0.shape,0.18)})==true {return false}
        }}
        for car in atlas.vehicles where all(car.p .>= low-5) && all(car.p .<= high+5) {
            if MiltonPatch.intersects(points,car.box,0.16) {return false}
        }
        let key=Tile(points[0],4)
        layout.append(MiltonPatch(rim:points,surface:style,tint:tint,seed:key.seed,detail:detail),atlas)
        return true
    }

    private mutating func walk(_ points:[V2],_ width:Float,_ colour:Int) {
        let sides=points.indices.map { i -> V2 in
            let start=unit(points[i]-points[max(0,i-1)])
            let end=unit(points[min(points.count-1,i+1)]-points[i])
            let mid=unit(start+end)
            let offset=right(mid)
            let cosine=max(0.72,(i>0 ? dot(start,mid):dot(end,mid)))
            return offset*(width*0.5/cosine)
        }
        for i in 1..<points.count {
            let a=points[i-1],b=points[i],r=sides[i-1],s=sides[i]
            let span=max(1,Int(ceil(distance(a,b)/9.8)))
            for k in 0..<span {
                let t=Float(k)/Float(span),u=Float(k+1)/Float(span)
                let p=lerp(a,b,t),q=lerp(a,b,u)
                let x=lerp(r,s,t),y=lerp(r,s,u)
                place([p-x,p+x,q+y,q-y],.flag,colour,1)
            }
        }
    }

    private func fixtureSpace(_ p:V2,_ width:Float,_ setback:Float)->Bool {
        if protected(p,width) || world.edgeDistance(p)<setback ||
            atlas.roadGuide.hidesLegend(p,world) || meetsWall(p,width) || hasVehicle(p,width) ||
            atlas.markers.contains(where:{distance_squared($0.p,p)<sq(max(7.4,$0.radius+width))}) {return false}
        return atlas.grid.allSatisfy{lane in
            !lane.trace.contains{distance_squared($0,p)<sq(14+width)}
        }
    }

    private func plantsNear(_ p:V2,_ radius:Float)->Bool {
        let key=Tile(p)
        for z in -1...1 {for x in -1...1 {
            if let t=layout.tiles[key.offset(x,z)] {
                if t.plants.contains(where:{$0.tree && distance_squared(p,$0.p)<sq(radius)}) {return true}
                if t.lamps.contains(where:{distance_squared(p,$0.p)<sq(radius)}) {return true}
            }
        }}
        return false
    }

    private mutating func plant(_ kind:MiltonPlant.Kind,_ x:Float,_ z:Float,_ height:Float,_ breadth:Float) {
        let p=V2(x,z)
        let tree=kind == .lime || kind == .birch || kind == .hawthorn
        let projected=breadth*(tree ? 0.88:0.83)
        guard !protected(p,projected),
              fixtureSpace(p,tree ? max(1.72,breadth*0.36):breadth*0.52,tree ? 11.7:kind == .hedge ? 9.3:3.22) else {return}
        if tree && (plantsNear(p,4.42) || atlas.paved(p) || layout.height(p) != nil) {return}
        let tile=Tile(p,2)
        var rng=RNG(tile.seed)
        layout.append(MiltonPlant(kind:kind,p:p,yaw:rng.range(-pi,pi),height:height,breadth:breadth,seed:tile.seed))
    }

    private mutating func lamp(_ kind:MiltonLamp.Kind,_ p:V2,_ yaw:Float) {
        guard fixtureSpace(p,1.09,8.2),!plantsNear(p,3.35) else {return}
        layout.append(MiltonLamp(kind:kind,p:p,yaw:yaw))
    }

    mutating func precinct() {
        let gray=0xa8a69c
        // North and south ends open into real gaps between the street-front
        // plots. The east-west link meets both existing public footways.
        walk([V2(5754.83,8417.62),V2(5754.83,8473.6),V2(5756.64,8535),
              V2(5756.64,8612.31)],3.10,gray)
        walk([V2(5679.54,8515.10),V2(5713.8,8515.10),V2(5741.5,8518.38),V2(5763.1,8518.38),
              V2(5810.2,8515.28),V2(5831.3,8509.10),V2(5852.40,8509.10)],3.22,gray)
        walk([V2(5755.7,8518.4),V2(5765.9,8520),V2(5782,8520),V2(5818,8520),
              V2(5827.6,8510.21)],2.81,0xb2aca0)
        walk([V2(5756.64,8590.2),V2(5747,8588.8),V2(5731.4,8588.8),V2(5724.1,8582.9),
              V2(5728.7,8578.0)],2.62,gray)

        // Chamfered public court and the pale flags on the south boundary.
        place(rect(V2(5752.73,8537.71),V2(27.7,37.8),0,3.8),.brick,0xa78674,2)
        for x:Float in [5741.4,5763.83] {
            place(rect(V2(x,8539.5),V2(6.21,13.8),0,0.86),.beds,0x716751)
        }
        place(rect(V2(5796.5,8520.8),V2(34.4,5.1),0,1.28),.flag,0xb6ae9d,2)
        place(rect(V2(5784.4,8513.4),V2(14.1,4.2),0,0.94),.beds,0x6b6a51)
        place(rect(V2(5751.0,8566.8),V2(19.2,10.1),0,1.23),.lawn,0x6f8357,2)
        place(rect(V2(5810.4,8510.3),V2(13.3,3.7),0,0.88),.lawn,0x72805b)
        place(rect(V2(5727.4,8552.5),V2(8.1,4.7),0,0.66),.beds,0x75694d)
        // The display and apron strip belong to the car park. These small
        // off-axis terraces meet the edge of its five metre handoff and
        // sit clear of both the frontage walls and the portal sightlines.
        place(rect(V2(5785.6,8594.21),V2(14.90,6.21),0,0.86),.brick,0x9f8c7e,2)
        place(rect(V2(5822.25,8593.95),V2(19.00,5.72),0,0.92),.brick,0xa28d7e,2)
        walk([V2(5815.25,8593.85),V2(5815.47,8601.2),V2(5816.31,8612.39)],2.76,gray)
        place(rect(V2(5827.23,8592.43),V2(9.7,1.93),0,0.44),.beds,0x756a53)
        place(rect(V2(5843.02,8573.23),V2(12.6,11.65),0,1.25),.brick,0xa78973,2)
        walk([V2(5845.3,8574.4),V2(5847.14,8569.46),V2(5852.28,8569.46)],2.47,gray)
        place(rect(V2(5843.74,8577.13),V2(6.46,2.16),0,0.56),.beds,0x706a4e)
        walk([V2(5850.74,8531.9),V2(5850.74,8546.77)],1.98,gray)
        // Small hard landings on the far sides of the three lowered kerbs.
        // They join the public flags before the compact planting begins.
        place(rect(V2(5756.64,8630.3),V2(3.0,5.43),0,0.66),.flag,gray,1)
        place(rect(V2(5754.83,8399.7),V2(3.0,5.43),0,0.66),.flag,gray,1)
        place(rect(V2(5870.26,8509.1),V2(5.43,2.93),0,0.66),.flag,gray,1)

        for (x,z,h,b) in [(5735.3,8564.2,7.9,3.8),(5742.0,8569.1,8.8,4.34),(5749.0,8571.4,8.3,4.0),
                          (5734.5,8576.61,8.7,4.0),(5780.3,8512.7,6.9,3.6),(5787.1,8513.7,7.78,3.88),
                          (5797.8,8506.3,8.2,4.02)] as [(Float,Float,Float,Float)] {
            plant(.birch,x,z,h,b)
        }
        for (x,z) in [(5745.2,8508.1),(5737.0,8504.1),(5738.5,8550.3),(5766.9,8545.1),
                      (5767.1,8511.3),(5811.3,8510.03),(5820.4,8527.9)] as [(Float,Float)] {
            plant(.lime,x,z,8.34,5.2)
        }
        for (x,z) in [(5740.1,8544.4),(5764.0,8537.9),(5788.4,8510.2),(5832.4,8503.4)] as [(Float,Float)] {
            plant(.hawthorn,x,z,5.53,3.85)
        }
        for x:Float in [5740.9,5764.0] {
            for z:Float in [8533.9,8535.6,8542.8,8544.5] {
                plant(.hedge,x,z,0.455,1.75)
            }
        }
        for z:Float in [8560.7,8573.66,8585.91] {
            plant(.grass,5743.1,z,0.218,0.71)
            plant(.grass,5747.0,z+1.15,0.252,0.89)
        }
        lamp(.sodium,V2(5753.1,8594.18),0.34)
        lamp(.sodium,V2(5752.89,8479.72),0.44)
        lamp(.blade,V2(5760.7,8557.58),-0.81)
        lamp(.blade,V2(5739.55,8521.34),0.43)
        lamp(.blade,V2(5799.27,8517.15),pi*0.87)
    }

    mutating func verges() {
        // On the outer urban links the footway is narrower. A regular
        // walking margin runs behind it, broken by real building mouths.
        // The boulevards keep longer, lower strips between the courts.
        var counts=[Tile:Int]()
        for road in streets {
            let half=road.style.width*0.5
            let tint=road.style == .avenue ? 0xa8a89f:0xa49f96
            let green=road.style == .avenue ? 0x7b895b:0x748458
            for side:Float in [-1,1] {
                let key=road.id*41+(side>0 ? 7:3)
                var rng=RNG(key)
                var s=17+rng.range(0,11)
                while s<road.meters-17 {
                    let sample=road.sample(s)
                    let outward=right(sample.f)*side
                    let width=rng.range(1.24,2.23),length=rng.range(8.6,14.8)
                    let p=sample.p+outward*(half+2.39+width*0.5)
                    let region=Tile(p)
                    let roll=rng.f(),turn=yawOf(sample.f)
                    let precinct=abs(p.x-5763)<93 && p.y>=8407 && p.y<=8634
                    if counts[region,default:0]<8 && !precinct && !protected(p,4) {
                        if roll>0.29 && place(rect(p,V2(width,length),turn,0.43),.flag,tint,1) {
                            counts[region,default:0]+=1
                        }
                        let rim=sample.p+outward*(half+6.37)
                        if roll<0.64 && !atlas.paved(rim) &&
                            place(rect(rim,V2(2.85,length*0.92),turn,0.74),.lawn,green,2,road:4.32) {
                            counts[region,default:0]+=1
                            if key%3==0 && roll>0.16 {
                                plant(.grass,rim.x,rim.y,0.245,0.92)
                                let p=rim+sample.f*2.3
                                plant(.grass,p.x,p.y,0.218,0.82)
                            }
                        }
                    }
                    s+=length+rng.range(3.4,15.8)
                }
            }
        }
    }

    mutating func frontages() {
        // Link only gaps that don't already have a stock apron. Derive the
        // near end from the current lot, so replacing a building moves
        // its landing with it without a second list of static coordinates.
        for key in atlas.tiles.keys.sorted() where Region.bounds.distanceTo(key.mid)<Tile.side*0.55 {
            guard let lots=atlas.tiles[key] else {continue}
            var count=0
            for lot in lots.sorted(by:{$0.seed<$1.seed}) where count<7 &&
                    (lot.kind == .city || lot.kind == .office) && !lot.onArcade {
                let outward=dir(lot.yaw)
                let front=lot.p+outward*(lot.size.z*0.5+0.48)
                let hit=world.nearest(front)
                guard hit.id>=0,hit.edge>5.30,hit.edge<18.7,
                      world.surface(world.roads[hit.id],hit.section).walk,
                      dot(unit(hit.pos-front),outward)>0.932,
                      !protected(front,1.41) else {continue}
                let kerb=hit.pos+unit(front-hit.pos)*(world.roads[hit.id].style.width*0.5+2.42)
                if atlas.paved((front+kerb)*0.5) {continue}
                let heading=yawOf(front-kerb)
                let width=min(5.65,lot.size.x*0.31)
                if place(slot((front+kerb)*0.5,V2(width,distance(front,kerb)),heading),.aggregate,0xa8a298,1) {
                    count+=1
                }
            }
        }
    }

    mutating func groves() {
        // Mature trees stand inside the blocks, away from the road reserve
        // and the timing envelopes. Distinct silhouettes are readable from
        // the grid roads without obstructing either sprint course.
        let stands:[(V2,MiltonPlant.Kind,Float)]=[
            (V2(5290,8723),.lime,0.63),(V2(5527,8720),.birch,1.28),
            (V2(5330,8656),.hawthorn,-0.62),(V2(5554,8787),.lime,0.31),
            (V2(5779,8710),.birch,-0.94),(V2(5381,8355),.hawthorn,0.83),
            (V2(5347,8484),.birch,-0.34),(V2(5787,8458),.lime,0.52),
            (V2(5270,9031),.lime,0.62),(V2(5509,8981),.birch,1.19)
        ]
        for (p,kind,yaw) in stands {
            let f=dir(yaw),r=right(f)
            let cuts:[V2]=[V2(-9.6,-4.2),V2(-4.2,6.4),V2(4.35,-5.61),V2(9.63,5.99),V2(1.2,5.26)]
            if place(rect(p,V2(23.84,16.2),yaw,2.18),.lawn,0x687f54,2,road:10.8) {
                place(rect(p+f*10.25,V2(11.22,4.48),yaw,1.11),.flag,0xa8a693,1)
                lamp(kind == .lime ? .sodium:.blade,p+r*4.6+f*11.4,yaw+pi/2)
            }
            for (i,q) in cuts.enumerated() {
                let at=p+r*q.x+f*q.y
                let ht:Float=kind == .hawthorn ? 5.8:kind == .birch ? 8.57:8.39
                let w:Float=kind == .hawthorn ? 3.71:kind == .birch ? 4.12:5.26
                plant(kind,at.x,at.y,ht+Float(i%3-1)*0.55,w+Float(i%3-1)*0.29)
            }
        }
    }

    mutating func tactile() {
        for gate in MiltonKerbs.gates {
            guard let road=streets.first(where:gate.serves) else {continue}
            let side=right(gate.along),edge=road.style.width*0.5
            for s:Float in [-1,1] {
                let p=gate.point+side*(s*(edge+0.71))
                var shape=slot(p,V2(0.81,gate.clear*1.79),yawOf(gate.along))
                // The tactile panel belongs to the footway by construction.
                if world.edgeDistance(p)<0.3 || protected(p,0.5) {continue}
                if cross2(shape[1]-shape[0],shape[2]-shape[1])<0 {shape.reverse()}
                layout.append(MiltonPatch(rim:shape,surface:.tactile,tint:0xc6a371,seed:Tile(p,8).seed,detail:1),atlas)
            }
        }
    }
}
