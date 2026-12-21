import Foundation
import simd

// Coordinates for the last few metres, shared by the simulation, the
// lighting rig and the tile workers. North is +Z in the map.
struct HeadKeeper {
    let post:V2
    let height:Float
    let pole:V2
    let cottage:V2
    struct Slabs {
        let p:V2
        let yaw:Float
        var across:V2 {right(dir(yaw))}
        var size:V2 {V2(4,0.687)}
    }
    let dykes:[Slabs]
    let parking:[Forecourt]
    var foot:V3 {v3(post,height)}
    var lamp:V3 {foot+V3(0,2.29,0.14)}
    func point(_ x:Float,_ z:Float)->V2 {post+V2(x,z)}
    static let reach:Float=132
    static let rack=V2(1.48,1.06)
    // Grade the forecourt into the existing gentle climb. At the north
    // end the stone platform is only a small step above the crushed rock.
    static func level(_ c:Catalog,_ p:V2)->Float {grade(p.y)+0.194}
    init(_ c:Catalog) {
        let p=c.site("end").p+V2(0,1.66)
        post=p
        height=Self.level(c,p)+0.073
        pole=p+V2(13.72,-2.24)
        cottage=p+V2(26.1,-1.66)
        var flags=[Slabs]()
        func course(_ left:Float,_ bottom:Float,_ count:Int,_ yaw:Float=0) {
            for i in 0..<count {
                let centre=p+V2(left,bottom)+right(dir(yaw))*(Float(i)*4+2)
                flags.append(Slabs(p:centre,yaw:yaw+(i%2==1 ? pi:0)))
            }
        }
        // Leave space for the coastal path, radio mast, the pole, and
        // both ways through to the final transmitter on the tower side.
        course(-13.3,5.54,3)
        course(3.75,5.54,2)
        course(-11.82,-15.6,3,-pi*0.5)
        // The transmitter is at +13, -8.8. Keep its access strip on
        // the car-park side of the wall, including the diagonal walk back.
        course(16.7,-16.4,3,-pi*0.5)
        course(-7.3,-24.3,2,-pi*0.5)
        course(9.54,-24.3,2,-pi*0.5)
        course(-21.50,14.7,8)
        course(14.42,14.7,6)
        course(38.42,14.7,4,pi*0.5)
        dykes=flags

        // The dead end opens into a driveable turning area. The two
        // pavement slabs remain separate. The first 3 m are a smooth
        // run-in from the road, not a shop kerb across the carriageway.
        let road=c.world.roads[c.world.main.lanes.last!.id]
        func gravel(_ x:Float,_ z:Float,_ to:Float,_ end:Float,_ apron:Bool=false)->Forecourt {
            func corner(_ u:Float,_ v:Float)->V3 {
                let here=p+V2(u,v)
                if apron && v==z {return c.world.asphalt(here,road.surfaceLift+0.008)}
                return v3(here,Self.level(c,here))
            }
            return Forecourt(a:corner(x,z),b:corner(x,end),c:corner(to,end),d:corner(to,z),f:V2(0,1),
                             width:to-x,left:end-z,rightDepth:end-z,stone:0x80776a,
                             capLeft:false,capRight:false,service:true)
        }
        parking=[gravel(-4.82,-18.6,7.34,-15.6,true),gravel(-11.2,-15.6,11.44,-8),
                 gravel(-11.2,-8,11.44,1.25)]
    }
    func install(_ c:Catalog) {
        // Do this after seeding and parking. Do not alter saved fleet IDs.
        let tile=Tile(post)
        func surface(_ start:V2,_ end:V2,_ colour:Int,_ lift:Float) {
            func at(_ x:Float,_ z:Float)->V3 {
                let q=point(x,z)
                return v3(q,Self.level(c,q)+lift)
            }
            c.install(Forecourt(a:at(start.x,start.y),b:at(start.x,end.y),c:at(end.x,end.y),d:at(end.x,start.y),
                      f:V2(0,1),width:end.x-start.x,left:end.y-start.y,rightDepth:end.y-start.y,stone:colour,
                      capLeft:true,capRight:true,capEnd:true),tile)
        }
        for slab in parking {c.walkSurface(slab)}
        surface(V2(-3.40,-3.14),V2(5.67,2.2),0x999687,0.073)
        surface(V2(5.66,-2.05),V2(15.13,0.27),0x928b7e,0.073)
        func wall(_ box:OBB,_ h:Float) {
            c.reserve(box)
            c.addWall(box,h,c.contactY(box.p),14)
        }
        wall(OBB(post,Self.rack),2.67)
        wall(OBB(pole,V2(0.26,0.26)),4.76)
        for piece in dykes {wall(OBB(piece.p,piece.size,piece.yaw),1.05)}
    }
}
