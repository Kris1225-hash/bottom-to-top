import Foundation
import simd

// Low kerbs at the coach entrance, shared crossing and van exit.
// The opposite footway, markings and route spline stay as before.
enum HarbourKerbs {
    static let mouths:[Float]=[20.1,38.3,55.7]
    static let flat:Float=3.85
    static let taper:Float=1.24

    private static func station(_ road:Road,_ s:Float,_ side:Float)->Float? {
        if road.a=="truroe" && road.b=="clay0" && side<0 {return s}
        if road.b=="truroe" && road.a=="clay0" && side>0 {return road.meters-s}
        return nil
    }

    static func scale(_ road:Road,_ s:Float,_ side:Float)->Float {
        guard let at=station(road,s,side),at>14,at<62 else {return 1}
        let d=mouths.map{abs(at-$0)}.min() ?? 99
        return mix(0.19,1,sat((d-flat)/taper))
    }

    static func profile(_ road:Road,_ a:RoadSample,_ b:RoadSample,_ side:Float)->[Float]? {
        guard let u=station(road,a.s,side),let v=station(road,b.s,side),abs(v-u)>0.001 else {return nil}
        let low=min(u,v),high=max(u,v)
        let cuts=mouths.filter{low<$0+flat+taper && high>$0-flat-taper}
        guard !cuts.isEmpty else {return nil}
        var stops:[Float]=[0,1]
        for m in cuts {
            let edges=[m-flat-taper,m-flat,m+flat,m+flat+taper]
            for p in edges where p>low && p<high {stops.append((p-u)/(v-u))}
        }
        return stops.sorted()
    }
}

struct HarbourFrame {
    let origin:V3
    let yaw:Float
    var front:V2 {dir(yaw)}
    var rightward:V2 {right(front)}
    func point(_ x:Float,_ z:Float)->V2 {xz(origin)+rightward*x+front*z}
    func world(_ x:Float,_ y:Float,_ z:Float)->V3 {v3(point(x,z),origin.y+y)}
    func local(_ p:V2)->V2 {
        let q=p-xz(origin)
        return V2(dot(q,rightward),dot(q,front))
    }
}

struct HarbourStop {
    struct Mark {
        let world:V3
        let yaw:Float
        var p:V2 {xz(world)}
    }

    struct Dock {
        let mark:Mark
        let envelope:V2
        var p:V2 {mark.p}
        var yaw:Float {mark.yaw}
        var box:OBB {OBB(p,envelope,yaw)}
    }

    struct Paving {
        enum Finish {case footway,stone,apron}
        let slab:Forecourt
        let finish:Finish
        var tile:Tile {Tile(xz((slab.a+slab.c)*0.5))}
    }

    struct Solid {
        let box:OBB
        let base,height:Float
        var fixture:Bool
    }

    static let address="Harbour Parade"
    static let houseWidth:Float=10.92
    static let houseDepth:Float=7.36
    static var frontZ:Float {houseDepth*0.5}
    static let doorX:Float = -0.81
    static let sillY:Float=0.315
    static let brassX:Float = -0.14
    static let brassY:Float=1.372
    static let brassZ=frontZ+0.117
    static let houseWallHeight:Float=5.54

    let home,shelter,kerb:HarbourFrame
    let van,coach:Dock
    let road:LaneRef
    let vanStation:Float
    let streetEntry:V2
    let forecourt:V2
    let bell:V3
    let bellPress,threshold,martin,dace,queue,board:Mark
    let paving:[Tile:[Paving]]
    let solids:[Solid]

    init?(_ c:Catalog) {
        let network=c.world
        guard let lane=network.links["truroe"]?.first(where:{network.head($0)=="clay0"}) else {return nil}
        road=lane
        let link=network.roads[lane.id]
        let s:Float=38.4
        let section=link.sample(s,reverse:lane.reverse)
        let travel=section.f,out = -right(travel),toward = -out
        let lip=section.p+out*(link.style.width*0.5)
        let floor:(V2)->Float={max(c.contactY($0),c.groundMesh($0))}
        let kerbRoot=HarbourFrame(origin:v3(lip,floor(lip)),yaw:yawOf(travel))
        kerb=kerbRoot
        func beside(_ depth:Float,_ station:Float)->V2 {kerbRoot.point(-depth,station)}

        let row=beside(14.15,0),rowYaw=yawOf(toward)
        let raw=HarbourFrame(origin:v3(row),yaw:rowYaw)
        let stoopBase=[-0.81,-1.53,-0.10].map{floor(raw.point($0,4.79))}.max() ?? floor(row)
        let house=HarbourFrame(origin:v3(row,stoopBase+0.018),yaw:rowYaw)
        home=house

        let vanP=beside(4.43,8.25)
        let coachP=beside(4.8,-7.095)
        let shelterP=beside(9.77,-8.645)
        let shelterRoot=HarbourFrame(origin:v3(shelterP,floor(shelterP)+0.055),yaw:rowYaw)
        shelter=shelterRoot
        let hit=network.nearest(vanP,extended:true)
        guard hit.id==lane.id else {return nil}
        vanStation=lane.reverse ? link.meters-hit.along:hit.along

        let frontWalk=beside(2.44,-Self.doorX)
        let outside=beside(8.08,-Self.doorX)
        streetEntry=frontWalk
        forecourt=outside

        // Panel corners follow the existing terrain and pavement joins.
        // Check their interior as well, so a crown between corner samples
        // cannot poke through a paved shoulder.
        var panels=[Paving]()
        func strip(_ frame:HarbourFrame,_ left:Float,_ right:Float,_ back:Float,_ front:Float,
                   _ finish:Paving.Finish,_ h:(V2,Bool)->Float) {
            let A=frame.point(left,back),B=frame.point(left,front)
            let C=frame.point(right,front),D=frame.point(right,back)
            let span=front-back
            let width=right-left
            let slab=Forecourt(a:v3(A,h(A,true)),b:v3(B,h(B,false)),c:v3(C,h(C,false)),d:v3(D,h(D,true)),
                               f:frame.front,width:width,left:span,rightDepth:span,
                               stone:0,capLeft:false,capRight:false,service:finish == .apron)
            panels.append(Paving(slab:slab,finish:finish))
        }

        func group(_ frame:HarbourFrame,_ left:Float,_ right:Float,_ divisions:[Float],_ finish:Paving.Finish) {
            guard divisions.count>=2 else {return}
            let start=panels.count
            for i in 1..<divisions.count {
                strip(frame,left,right,divisions[i-1],divisions[i],finish){p,_ in floor(p)+0.037}
            }
            var restore:Float=0
            for item in panels[start...] {
                let p=item.slab
                for i in 0...6 {for j in 0...10 {
                    let u=Float(i)/6,v=Float(j)/10
                    let q=xz(lerp(lerp(p.a,p.d,u),lerp(p.b,p.c,u),v))
                    if let plane=p.height(at:q) {restore=max(restore,floor(q)+0.016-plane)}
                }}
            }
            if restore>0 {
                let h=up*restore
                for i in start..<panels.count {
                    let p=panels[i].slab
                    let slab=Forecourt(a:p.a+h,b:p.b+h,c:p.c+h,d:p.d+h,f:p.f,width:p.width,left:p.left,
                                       rightDepth:p.rightDepth,stone:p.stone,
                                       capLeft:p.capLeft,capRight:p.capRight,service:p.service)
                    panels[i]=Paving(slab:slab,finish:finish)
                }
            }
        }

        // Separate lay-bys run parallel to the kerb. There is a broad
        // pavement crossing between the parked bodies and a clear walk
        // behind both parking envelopes.
        group(kerbRoot,-6.05,-2.84,[4.45,6.35,8.25,10.15,12.05],.apron)
        group(kerbRoot,-6.62,-2.98,[-13.20,-11.20,-9.2,-7.095,-5.0,-3.0,-1.10],.apron)
        group(kerbRoot,-9.12,-6.82,[-12.82,-10.24,-7.45,-4.45,-1.45,1.55,4.55,7.55,10.55],.footway)
        group(kerbRoot,-6.82,-2.66,[-0.40,1.99],.footway)
        group(kerbRoot,-6.82,-6.62,[-9.70,-6.75],.footway)
        group(kerbRoot,-4.60,-2.64,[-15.24,-13.20],.apron)
        group(kerbRoot,-4.60,-2.64,[1.99,4.45],.apron)
        group(kerbRoot,-4.60,-2.64,[12.05,14.66],.apron)
        group(kerbRoot,-2.84,-2.64,[4.45,8.25,12.05],.apron)
        group(kerbRoot,-2.98,-2.64,[-13.20,-7.095,-1.10],.apron)

        let x=Self.doorX,z=Self.frontZ
        let inner:[(Float,Float,Float)]=[
            (z+0.015,z+0.40,Self.sillY),
            (z+0.40,z+0.73,0.205),
            (z+0.73,z+1.05,0.100)
        ]
        for (back,front,top) in inner {
            strip(house,x-0.80,x+0.80,back,front,.stone){_,_ in house.origin.y+top}
        }
        // Face the path toward the central doorway, meeting its lowest
        // tread and the back of the promenade on the same plane.
        let walkStart:Float=14.15-9.12
        strip(house,x-1.14,x+1.14,z+1.05,walkStart,.footway) {p,first in
            first ? house.origin.y+0.10:floor(p)+0.046
        }
        // A small boarding platform under the shelter and its open front.
        group(shelterRoot,-2.23,2.23,[-1.02,-0.25,0.65],.footway)

        func top(_ p:V2)->Float {
            var h=floor(p)
            for panel in panels {if let plane=panel.slab.height(at:p) {h=max(h,plane)}}
            return h
        }
        let heading=yawOf(travel)
        van=Dock(mark:Mark(world:v3(vanP,top(vanP)),yaw:heading),envelope:V2(2.10,5.40))
        coach=Dock(mark:Mark(world:v3(coachP,top(coachP)),yaw:heading),envelope:V2(2.56,11.55))

        func actor(_ p:V2,_ yaw:Float)->Mark {Mark(world:v3(p,top(p)),yaw:angle(yaw))}
        bell=house.world(Self.brassX,Self.brassY,Self.brassZ)
        bellPress=actor(house.point(Self.brassX-0.16,z+0.71),rowYaw+pi)
        threshold=actor(house.point(x,z+0.16),rowYaw)
        martin=actor(house.point(x-0.11,z+0.384),rowYaw)
        dace=actor(house.point(0.13,z+1.28),rowYaw-0.33)
        queue=actor(shelterRoot.point(-0.70,1.16),rowYaw)
        board=actor(beside(6.93,-6.10),rowYaw)

        paving=Dictionary(grouping:panels,by:\.tile)
        var walls=[Solid(box:OBB(row,V2(Self.houseWidth,Self.houseDepth),rowYaw),
                         base:house.origin.y-0.78,height:8.29,fixture:false)]
        func furniture(_ frame:HarbourFrame,_ x:Float,_ z:Float,_ width:Float,_ depth:Float,_ h:Float) {
            let p=frame.point(x,z)
            walls.append(Solid(box:OBB(p,V2(width,depth),frame.yaw),base:top(p),height:h,fixture:true))
        }
        for x:Float in [-1.95,1.95] {for z:Float in [-0.82,0.68] {
            furniture(shelterRoot,x,z,0.125,0.125,2.30)
        }}
        furniture(shelterRoot,0,-0.81,3.81,0.16,2.17)
        furniture(shelterRoot,0,-0.42,2.73,0.38,0.50)
        furniture(shelterRoot,1.88,0.08,0.14,1.13,1.94)
        furniture(shelterRoot,-2.27,0.22,0.32,0.33,0.77)
        furniture(shelterRoot,-2.41,-0.39,0.11,0.11,2.88)
        solids=walls
    }

    func install(in c:Catalog) {
        for parts in paving.values {
            for panel in parts {
                let p=panel.slab
                c.walkSurface(p)
                c.reserve(OBB(xz((p.a+p.c)*0.5),V2(p.width,p.left),yawOf(p.f)))
                for v in [p.a,p.b,p.c,p.d] {c.setDetail(xz(v))}
            }
        }
        for wall in solids {
            c.reserve(wall.box)
            c.addWall(wall.box,wall.height,wall.base,wall.fixture ? 5:0,solid:!wall.fixture)
            c.setDetail(wall.box.p)
        }
    }
}
