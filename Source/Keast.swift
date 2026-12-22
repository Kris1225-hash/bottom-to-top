import Foundation
import simd

// The plots use existing road stations. Neither plot adds a road, a saved Site,
// a vehicle or a pedestrian. Local X points right, Z along the lane, Y up.
struct KeastFrame {
    let origin: V3
    let yaw: Float
    var forward: V2 { dir(yaw) }
    var rightward: V2 { right(forward) }

    init(_ point: RoadSample, _ c: Catalog) {
        origin = v3(point.p, c.contactY(point.p))
        yaw = yawOf(-point.f)
    }

    func point(_ local: V2) -> V2 {
        xz(origin) + rightward * local.x + forward * local.y
    }

    func world(_ local: V3) -> V3 {
        v3(point(xz(local)), origin.y + local.y)
    }

    func local(_ world: V3) -> V3 {
        let d = world - origin
        return V3(dot(xz(d), rightward), d.y, dot(xz(d), forward))
    }

    func box(_ centre: V2, _ size: V2, _ turn: Float = 0) -> OBB {
        OBB(point(centre), size, yaw + turn)
    }
}

struct KeastObstacle {
    enum Kind {
        case yardPier, yardGate, yardWall, shedPost, cashCabinet, palletStack
        case cottage, gatePier, blueGate, gardenWall, gardenHedge, planter, boat, washingPost, deckchair, tea, column
    }
    let kind: Kind
    let shape: OBB
    let base, height: Float

    init(_ kind: Kind, _ shape: OBB, _ base: Float, _ height: Float) {
        self.kind = kind
        self.shape = shape
        self.base = base
        self.height = height
    }

    init(_ kind: Kind, _ shape: OBB, _ height: Float, _ c: Catalog) {
        self.init(kind, shape, c.groundMesh(shape.p), height)
    }

    func install(_ c: Catalog) {
        c.addWall(shape, height, base)
    }
}

struct KeastSurface {
    enum Finish { case yard, bay, path, step }
    let slab: Forecourt
    let finish: Finish

    init(_ frame: KeastFrame, _ x0: Float, _ x1: Float, _ z0: Float, _ z1: Float,
         _ finish: Finish, _ h: (V2) -> Float) {
        func point(_ s: Float, _ t: Float) -> V3 {
            let p = frame.point(V2(s,t))
            return v3(p,h(p))
        }
        let a = point(x0,z0), b = point(x0,z1)
        let c = point(x1,z1), d = point(x1,z0)
        slab = Forecourt(a:a,b:b,c:c,d:d,f:frame.forward,width:x1-x0,left:z1-z0,rightDepth:z1-z0,
                         stone:0,capLeft:false,capRight:false,service:finish == .yard,
                         terrainLift:finish == .step ? 0:0.078)
        self.finish=finish
    }

    func install(_ c: Catalog) {
        c.walkSurface(slab)
    }
}

// Use both physical terrain probes at close range. Road skirts remain on their
// original road planes; these panels finish on the verges.
private func keastGround(_ c: Catalog, _ p: V2) -> Float {
    max(c.contactY(p), c.groundMesh(p))
}

struct ShillingYard {
    static let roadStation: Float = 39
    static let gateStation: Float = 28.8
    static let vanLocal = V2(12.2,-1.4)
    static let kestrelLocal = V2(7.2,1.4)
    static let footEntryXZ = V2(368.7,1561.6)
    let frame: KeastFrame
    let gate: V2
    let obstacles: [KeastObstacle]
    let paving: [KeastSurface]
    let apron: [[V3]]
    var owner: Tile { Tile(frame.point(V2(10,4))) }
    var van: V2 { frame.point(Self.vanLocal) }
    var kestrel: V2 { frame.point(Self.kestrelLocal) }
    var footEntry: V2 { Self.footEntryXZ }
    var carYaw: Float { frame.yaw - atan(0.47) }

    init?(_ c: Catalog) {
        guard let road = c.world.roads.first(where: { $0.a == "carland" && $0.code == "B3274" }),
              road.meters > Self.roadStation else { return nil }
        let basis = KeastFrame(road.sample(Self.roadStation),c)
        frame = basis
        func mouth(_ s: Float) -> V2 {
            let p = road.sample(s)
            return p.p - right(p.f)*4.4
        }
        gate = mouth(Self.gateStation)
        let posts = [-7.0,7.0].map { side -> KeastObstacle in
            let p = mouth(Self.gateStation + Float(side))
            return KeastObstacle(.yardPier,OBB(p,V2(0.38,0.38),basis.yaw-atan(0.47)),1.10,c)
        }
        let leaves: [KeastObstacle] = [Float(-1),1].map { side in
            let station=Self.gateStation+side*7
            let f=road.sample(station).f*side
            let p=mouth(station)+f*1.18
            return KeastObstacle(.yardGate,OBB(p,V2(0.095,2.33),yawOf(f)),0.96,c)
        }
        obstacles = posts + leaves + [
            KeastObstacle(.yardWall,basis.box(V2(11.1,-7.1),V2(10.4,0.47)),1.83,c),
            KeastObstacle(.yardWall,basis.box(V2(16.25,-4.65),V2(0.46,4.45)),1.09,c),
            KeastObstacle(.shedPost,basis.box(V2(9.4,-5.18),V2(0.17,0.17)),2.74,c),
            KeastObstacle(.shedPost,basis.box(V2(14.82,-5.18),V2(0.17,0.17)),2.74,c),
            KeastObstacle(.cashCabinet,basis.box(V2(13.92,-6.58),V2(0.71,0.49)),1.12,c),
            KeastObstacle(.palletStack,basis.box(V2(7.55,-6.12),V2(1.12,1.02)),0.59,c),
            KeastObstacle(.palletStack,basis.box(V2(15.28,-6.25),V2(1.07,0.93)),0.85,c)
        ]
        var slabs = [KeastSurface]()
        for x in 0..<4 {
            for z in 0..<8 {
                let x0 = 4.96 + Float(x)*2.94, z0 = -7 + Float(z)*2.94
                slabs.append(KeastSurface(basis,x0,x0+2.94,z0,z0+2.94,.yard) { keastGround(c,$0)+0.049 })
            }
        }
        // The short foot return connects the paved close to the loading pad.
        let inlet=V2(365,1555),entry=Self.footEntryXZ
        let distanceToPad=distance(inlet,entry)+1.05
        let link=KeastFrame(origin:v3(inlet),yaw:yawOf(unit(entry-inlet)))
        for i in 0..<4 {
            let z0=Float(i)*distanceToPad/4
            slabs.append(KeastSurface(link,-0.88,0.88,z0,z0+distanceToPad/4,.path) {
                keastGround(c,$0)+0.057
            })
        }
        paving = slabs

        // Pick the actual shoulder of the curved B3274. The narrow ribbon
        // overlaps the shoulder, stays clear of the white edge line, and
        // ends a little over the pad to avoid a hairline on the join.
        func edge(_ station:Float) -> (near: V3,far: V3) {
            let r=road.sample(station)
            let p=r.p-right(r.f)*(road.style.width*0.5+0.36)
            let z=basis.local(v3(p,basis.origin.y)).z
            let q=basis.point(V2(5.025,z))
            let shoulder=max(c.world.contactY(p),c.groundMesh(p))+0.055
            return (v3(p,shoulder),v3(q,keastGround(c,q)+0.091))
        }
        let lips=(0...7).map {edge(Self.gateStation+mix(-7.0,7.0,Float($0)/7))}
        apron=zip(lips,lips.dropFirst()).map {a,b in [a.near,b.near,b.far,a.far]}
    }

    func install(_ c: Catalog) {
        c.reserve(frame.box(V2(10.5,4.75),V2(14.15,26.0)))
        let span=Self.footEntryXZ-V2(365,1555)
        c.reserve(OBB(V2(365,1555)+span*0.5,V2(2.42,length(span)+1.36),yawOf(span)))
        c.setDetail(frame.point(V2(10,4)))
        for slab in paving { slab.install(c) }
        for obstacle in obstacles { obstacle.install(c) }
    }
}

struct KeastLane {
    static let roadStation: Float = 104
    static let houseLocal = V2(16.1,0)
    static let footGateLocal = V2(5.55,0)
    static let bayLocal = V2(-6.15,0)
    static let hostLocal = V2(7.10,-0.60)
    static let parkingRadius: Float = 2
    static let deliveryRadius: Float = 1.5
    let frame: KeastFrame
    let footing: Float
    let obstacles: [KeastObstacle]
    let paving: [KeastSurface]
    var owner: Tile { Tile(house) }
    var house: V2 { frame.point(Self.houseLocal) }
    var footGate: V2 { frame.point(Self.footGateLocal) }
    var bay: V2 { frame.point(Self.bayLocal) }
    var host: V2 { frame.point(Self.hostLocal) }
    var houseYaw: Float { angle(frame.yaw - pi*0.5) }
    var bayYaw: Float { frame.yaw }
    var landing: V2 { frame.point(V2(12.25,0)) }

    init?(_ c: Catalog) {
        guard let road = c.world.roads.first(where: { $0.a == "croft0" && $0.b == "croft1" }),
              road.meters > Self.roadStation else { return nil }
        let basis = KeastFrame(road.sample(Self.roadStation),c)
        frame = basis
        let level = c.groundMesh(basis.point(Self.houseLocal))+0.12
        footing = level

        func object(_ kind: KeastObstacle.Kind, _ x: Float, _ z: Float,
                    _ width: Float, _ depth: Float, _ h: Float, _ turn: Float = 0) -> KeastObstacle {
            KeastObstacle(kind,basis.box(V2(x,z),V2(width,depth),turn),h,c)
        }
        obstacles = [
            KeastObstacle(.cottage,basis.box(Self.houseLocal,V2(8,6.5),-pi*0.5),level-1.05,6.14),
            object(.gatePier,5.55,-1.03,0.44,0.44,1.03),
            object(.gatePier,5.55,1.03,0.44,0.44,1.01),
            object(.blueGate,6.26,-1.04,0.10,1.37,0.91,pi*0.5),
            object(.gardenWall,5.55,-3.96,0.41,5.43,0.77),
            object(.gardenWall,5.55,4.01,0.41,5.51,0.73),
            object(.gardenHedge,6.39,-4.14,1.16,5.00,1.01),
            object(.gardenHedge,6.40,4.39,1.24,4.75,1.10),
            object(.boat,9.20,3.89,2.99,1.36,1.073,0.28),
            object(.deckchair,8.53,-2.68,0.69,1.10,0.932,-0.97),
            object(.tea,8.62,-3.84,0.72,0.55,0.814,-1.41),
            object(.deckchair,8.95,-4.95,0.69,1.10,0.932,-1.76),
            object(.planter,10.8,-2.46,0.61,0.56,0.62),
            object(.planter,11.84,2.11,0.53,0.56,0.53),
            object(.washingPost,10.68,-5.06,0.13,0.13,1.95),
            object(.washingPost,16.20,-5.18,0.13,0.13,1.95),
            object(.column,5.156,-3.42,0.23,0.23,5.68,-1.20),
            object(.column,-5.184,5.46,0.23,0.23,5.68,1.95)
        ]
        // House walking distance runs along local X. Turn the panel frame
        // that way so the standard Forecourt interpolation stays valid.
        let approach = KeastFrame(origin:basis.world(V3(0,0,0)),yaw:basis.yaw+pi*0.5)
        var slabs = [KeastSurface]()
        let pathStart:Float=3.96
        let risers:[Float]=[11.0,11.46,11.92,12.87]
        let pitch=(risers[0]-pathStart)/6
        for i in 0..<6 {
            let x0=pathStart+Float(i)*pitch
            slabs.append(KeastSurface(approach,-0.78,0.78,x0,x0+pitch,.path) { keastGround(c,$0)+0.039 })
        }
        let bottom=keastGround(c,basis.point(V2(risers[0],0)))+0.039
        for i in 0..<3 {
            let height=mix(bottom,level,Float(i+1)/3)
            slabs.append(KeastSurface(approach,-0.82,0.82,risers[i],risers[i+1],.step) { _ in height })
        }
        // The left passing place is gravel, so the real tyre model keeps
        // its verge grip when crossing the tapered ends.
        for n in 0..<6 {
            let z0 = Float(n-3)*2
            slabs.append(KeastSurface(basis,-7.95,-4.03,z0,z0+2,.bay) { keastGround(c,$0)+0.037 })
        }
        for turn: Float in [-1,1] {
            for n in 0..<3 {
                let length: Float = 2.25
                let from = 6 + Float(n)*length
                let far = from+length
                let x0 = -7.95 + Float(n+1)*0.65
                slabs.append(KeastSurface(basis,x0,-4.08,min(from*turn,far*turn),max(from*turn,far*turn),.bay) {
                    keastGround(c,$0)+0.030
                })
            }
        }
        paving = slabs
    }

    func install(_ c: Catalog) {
        c.reserve(frame.box(V2(12.85,0),V2(19.1,15.8)))
        c.reserve(frame.box(Self.bayLocal,V2(5.0,26.0)))
        c.setDetail(house)
        c.setDetail(bay)
        c.gradeFootprint(frame.box(Self.houseLocal,V2(6.5,8)),footing,verge:0.52)
        for slab in paving {
            slab.install(c)
            if slab.finish == .step {
                // Pedestrians use the tread as a floor. Tyres see the riser.
                let s=slab.slab
                let p=xz((s.a+s.d)*0.5)
                c.addWall(OBB(p,V2(s.width,0.10),yawOf(s.f)),0.16,s.a.y-0.16,3)
            }
        }
        for obstacle in obstacles { obstacle.install(c) }
    }
}

private extension KeastFrame {
    init(origin: V3, yaw: Float) {
        self.origin=origin
        self.yaw=yaw
    }
}
