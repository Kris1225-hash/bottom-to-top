import Foundation
import simd

/// The site sits on the inside bank of the first bend in Old Tin Road.
/// Positions remain fixed when the terrain or road tessellation changes.
struct HalfBoard {
    struct Mark {
        let p:V2
        let h:Float
        let yaw:Float
        var f:V2 {dir(yaw)}
        var r:V2 {right(f)}
        func at(_ x:Float,_ z:Float)->V2 {p+r*x+f*z}
    }

    struct Hut {
        let id:Int
        let name:String
        let hull:Mark
        let door:Mark
        let spa:Mark
        let paint:Int
        let width:Float
        let height:Float
        let lean:Float
        var footprint:OBB {OBB(hull.p,V2(width,3.14),hull.yaw)}
        var bath:OBB {OBB(spa.p,V2(1.53,1.34),spa.yaw)}
    }

    struct ActorMarks {
        let jo:Mark
        let dace:Mark
        let hedley:Mark
        let tubSide:Mark
        let sawNear:Mark
        let sawFar:Mark
    }

    struct Approach {
        /// Points lead from the existing lane to the camp, in driving order.
        let points:[V2]
        let road:LaneRef
        let roadDistance:Float
        let turnoff:V2
        let entrance:Mark
    }

    enum Surface {case entrance,gravel,workyard}

    struct LightLine {let a,b:Mark}

    struct Fence {
        let a,b:V2
        var body:OBB {OBB((a+b)*0.5,V2(0.105,distance(a,b)+0.045),yawOf(b-a))}
    }

    static let origin=V2(-237.50066,754.8609)
    static let yaw:Float = -0.23361672
    static let forward=dir(yaw)
    static let across=right(forward)
    static let sawLevel:Float=18.08
    static let roadDistance:Float=104
    static let wallType=17
    static let faceNear:Float = -38.58
    static let court=OBB(V2(0.2,1.00),V2(25.6,37.0),-0.024)
    static let yard=OBB(V2(24.8,8.20),V2(11.28,25.20),0)
    static let holding=OBB(V2(5,-0.10),V2(51.4,47.45),0)
    private static let sawWay=[V2(0.35,-20.40),V2(6.54,-18.91),V2(18.80,-18.18),
                               V2(23.67,-15.39),V2(24.80,-9.55),V2(24.80,-3.00)]
    private static let entryMouth=[V2(0.0,4.15),V2(3.2,3.46),V2(10.4,3.28),V2(20.0,3.45)]
    private static let entryProfile=[V2(0,0),V2(3.92,-0.33),V2(8.40,-0.42),V2(13.4,-0.48),V2(20,-0.52)]

    let approach:Approach
    let huts:[Hut]
    let vanBay:Mark
    let cargoDrop:Mark
    let entryphone:Mark
    let entryphoneUse:Mark
    let keysafe:Mark
    let keysafeUse:Mark
    let sign:Mark
    let sawBoat:Mark
    let yardGate:Mark
    let serviceBays:[Mark]
    let actors:ActorMarks
    let fences:[Fence]
    let lightLines:[LightLine]
    let mouthHeight:Float

    init?(_ w:Network) {
        let nearest=w.nearest(Self.p(0,-42),extended:true)
        guard nearest.id>=0 else {return nil}
        let road=w.roads[nearest.id],station=Self.roadDistance
        guard road.code=="OLD TIN RD" && road.a=="downs" && road.b=="tin0" else {return nil}
        let mouth=Self.p(0,Self.faceNear)
        let datum=w.contactY(mouth)
        mouthHeight=datum

        func pose(_ x:Float,_ z:Float,_ turn:Float=0)->Mark {
            let q=V2(x,z)
            let h=Self.grade(q,datum)
            let finish:Float=Self.surface(q) == nil ? -0.037:0.022
            return Mark(p:Self.p(x,z),h:h+finish,yaw:angle(Self.yaw+turn))
        }

        let start=road.sample(station-31,offset:-road.style.lane).p
        let straight=road.sample(station-13,offset:-0.65).p
        let pinch=road.sample(station-5.5,offset:0.68).p
        let mouthCorner=Self.p(1.30,-37.45)
        let entrance=pose(-0.44,-22.40)
        approach=Approach(points:[start,straight,pinch,mouthCorner,Self.p(0.52,-31.05),
                                  Self.p(-0.30,-25.04),entrance.p,Self.p(-0.70,-16.3)],
                          road:LaneRef(id:nearest.id),roadDistance:station,
                          turnoff:road.sample(station).p,entrance:entrance)
        entryphone=pose(-4.65,-20.50,pi/2+0.12)
        entryphoneUse=pose(-3.55,-20.67,-pi/2)
        keysafe=pose(-4.65,-18.65,pi/2-0.09)
        keysafeUse=pose(-3.66,-18.59,-pi/2)
        sign=pose(5.10,-21.54,pi-0.20)
        vanBay=pose(-2.70,-7.30)
        cargoDrop=pose(-2.70,-11.14)
        sawBoat=pose(24.80,9.60)
        yardGate=pose(24.75,-6.32)
        serviceBays=[pose(4.30,-5.62),pose(8.40,-5.62)]
        actors=ActorMarks(jo:pose(-0.72,-11.74,-pi*0.64),
                          dace:pose(-5.50,-8.40,pi*0.42),
                          hedley:pose(-4.68,-12.32,pi*0.19),
                          tubSide:pose(-1.02,-11.08,-pi*0.52),
                          sawNear:pose(21.63,9.45,pi*0.52),
                          sawFar:pose(27.94,9.40,-pi*0.48))

        let moorings:[(String,Float,Float,Float,Float,Float,Float,Int,Float)]=[
            ("Tamar",-13.95,-11.30,1.38,3.19,5.16,-0.19,0x9e443d,1),
            ("Lucy",-14.78,-2.28,1.80,2.93,5.02,0.19,0x2e6876,-1),
            ("Deborah",-13.29,6.30,1.53,3.47,5.64,-0.25,0xb58041,1),
            ("Mabel",-15.05,15.67,1.27,3.18,5.43,0.16,0x4d6d50,-1),
            ("Tern",14.43,-11.12,-1.48,3.44,5.52,0.16,0x696180,1),
            ("Nell",13.55,-2.44,-1.71,3.02,5.16,-0.23,0x85574a,-1),
            ("Rose",15.02,6.78,-1.38,3.22,5.49,0.19,0x932f44,1),
            ("Winkle",14.14,15.45,-1.77,3.28,5.25,-0.06,0x748046,-1),
            ("Hope",0.97,20.38,3.21,3.51,5.79,0.22,0x3e536b,1)
        ]
        huts=moorings.enumerated().map {i,recipe in
            let (name,x,z,turn,width,height,lean,paint,side)=recipe
            let box=pose(x,z,turn)
            let doorPoint=V2(x,z)+dir(turn)*2.36
            let spaPoint=V2(x,z)+dir(turn)*1.82+right(dir(turn))*(side*(width*0.50+1.39))
            return Hut(id:i+1,name:name,hull:box,door:pose(doorPoint.x,doorPoint.y,turn),
                       spa:pose(spaPoint.x,spaPoint.y,turn+side*0.06),paint:paint,
                       width:width,height:height,lean:lean)
        }
        lightLines=[LightLine(a:pose(-10.84,-14.54),b:pose(10.92,-14.13)),
                    LightLine(a:pose(-9.74,3.90),b:pose(10.04,4.18))]
        let fenceRuns:[(Float,Float,Float,Float)]=[
            (-19.4,-22.17,-4.68,-22.47),(4.61,-22.47,17.79,-22.30),(17.79,-22.30,31.35,-21.84),
            (-19.4,-22.17,-20.15,0.3),(-20.15,0.3,-19.45,23.35),
            (-19.45,23.35,-4.45,24.38),(-4.45,24.38,10.93,24.19),(10.93,24.19,18.53,23.16),
            (31.35,-21.84,31.54,-1.9),(31.54,-1.9,31.09,21.81),(31.09,21.81,18.53,23.16),
            (18.47,-5.70,22.14,-5.86),(27.36,-5.91,30.99,-5.60),
            (18.28,18.99,18.62,4.3),(18.62,4.3,18.47,-5.70)
        ]
        fences=fenceRuns.map {Fence(a:Self.p($0.0,$0.1),b:Self.p($0.2,$0.3))}
    }

    static func p(_ x:Float,_ z:Float)->V2 {origin+across*x+forward*z}
    func point(_ x:Float,_ z:Float)->V2 {Self.p(x,z)}

    static func local(_ world:V2)->V2 {
        let v=world-origin
        return V2(dot(v,across),dot(v,forward))
    }

    static func near(_ p:V2,_ margin:Float=0)->Bool {
        let q=abs(p-origin)
        return q.x<44+margin && q.y<47+margin
    }

    private static func pathDistanceSquared(_ p:V2,_ way:[V2])->Float {
        zip(way,way.dropFirst()).reduce(Float.infinity) {best,segment in
            let (a,b)=segment
            return min(best,distance_squared(p,lerp(a,b,nearestT(p,a,b))))
        }
    }

    private static func interpolate(_ profile:[V2],_ x:Float)->Float {
        if x<=profile[0].x {return profile[0].y}
        for i in 1..<profile.count where x<=profile[i].x {
            let a=profile[i-1],b=profile[i]
            return mix(a.y,b.y,(x-a.x)/(b.x-a.x))
        }
        return profile.last!.y
    }

    static func approachCentre(_ z:Float)->Float {
        // A small drift to the left keeps the posts comfortably off the wheel tracks.
        mix(0.0,-0.44,ease(Self.faceNear,-21.0,z))
    }

    static func approachWidth(_ z:Float)->Float {
        Self.interpolate(entryMouth,z-faceNear)
    }

    static func deck(_ q:V2)->Float {
        let normal=17.49+q.x*0.015+q.y*0.024
        return mix(sawLevel,normal,ease(0.0,5.6,yard.distanceTo(q)))
    }

    private static func grade(_ q:V2,_ datum:Float)->Float {
        let k=q.y-faceNear
        if k<20 && abs(q.x-approachCentre(q.y))<approachWidth(q.y)+3.4 {
            let ramp=datum+interpolate(entryProfile,k)
            return mix(ramp,deck(q),ease(10,20,k))
        }
        return deck(q)
    }

    func grade(at p:V2)->Float {Self.grade(Self.local(p),mouthHeight)}

    private static func surface(_ q:V2)->Surface? {
        if Self.yard.distanceTo(q)<=0 {return .workyard}
        if Self.court.distanceTo(q)<=0 || Self.pathDistanceSquared(q,Self.sawWay)<sq(2.55) {return .gravel}
        if q.y>=Self.faceNear && q.y<(-15.20) && abs(q.x-approachCentre(q.y))<approachWidth(q.y) {return .entrance}
        return nil
    }

    func surface(_ p:V2)->Surface? {
        Self.near(p) ? Self.surface(Self.local(p)):nil
    }

    func surfaceHeight(_ p:V2)->Float? {surface(p).map{_ in grade(at:p)+0.022}}

    func terrain(_ p:V2,_ natural:Float,_ roadEdge:Float)->Float {
        guard Self.near(p,6),roadEdge>0.18 else {return natural}
        let q=Self.local(p)
        let inner=Self.holding.distanceTo(q)
        let shoulder=abs(q.x-Self.approachCentre(q.y))-Self.approachWidth(q.y)
        let approach=q.y>Self.faceNear-0.5 && q.y < -14.2 ? 1-ease(0.0,4.2,shoulder):0
        let amount=max(approach,1-ease(0.0,6.1,inner))*ease(0.18,1.26,roadEdge)
        return mix(natural,Self.grade(q,mouthHeight)-0.037,amount)
    }

    /// Used by the tile renderer and the actor spawner when they need the
    /// actual rectangle left free for the boat and trestles.
    var sawFootprint:OBB {OBB(sawBoat.p,V2(6.4,14.3),sawBoat.yaw)}

    func install(in c:Catalog) {
        let footprint=OBB(Self.p(5,-0.10),Self.holding.half*2,Self.yaw)
        c.reserve(footprint)
        let approach=OBB(Self.p(-0.18,-30.7),V2(8.5,17.4),Self.yaw)
        c.reserve(approach)
        for hut in huts {
            c.addWall(hut.footprint,hut.height,hut.hull.h,Self.wallType,solid:true)
            c.addWall(hut.bath,0.74,hut.spa.h,Self.wallType)
        }
        for fence in fences {
            c.addWall(fence.body,0.91,grade(at:fence.body.p),Self.wallType)
        }
        for line in lightLines {
            for end in [line.a,line.b] {
                c.addWall(OBB(end.p,V2(0.14,0.14),end.yaw),4.67,end.h,Self.wallType)
            }
        }
        for mark in [entryphone,keysafe] {
            c.addWall(OBB(mark.p,V2(0.28,0.24),mark.yaw),1.47,mark.h,Self.wallType)
        }
        c.addWall(OBB(sign.p,V2(1.8,0.24),sign.yaw),1.99,sign.h,Self.wallType)
        let lo=Tile(Self.origin-V2(38,45)),hi=Tile(Self.origin+V2(39,33))
        for x in lo.x...hi.x {for z in lo.z...hi.z {c.setDetail(Tile(x,z).mid)}}
    }
}
