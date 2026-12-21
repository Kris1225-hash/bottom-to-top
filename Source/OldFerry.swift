import Foundation
import simd

// Room coordinates match the inn in shore.blend. The sign faces the
// water. The floor is 15 mm above the pavement, level across the room.
enum OldFerry {
    static let centre=FirthBank.point(0,11.37)
    static let yaw=FirthBank.yaw+pi
    static let base=FirthBank.level+0.084
    static let level=base+0.015
    static let glass:[(Float,Float)]=[(-4.30,-2.90),(2.90,4.50),(4.90,6.50)]
    static func point(_ x:Float,_ z:Float)->V2 {centre-FirthBank.east*x-FirthBank.inland*z}
    static func local(_ p:V2)->V2 {
        let d=centre-p
        return V2(dot(FirthBank.east,d),dot(FirthBank.inland,d))
    }
    static func inside(_ p:V2)->Bool {
        if distance_squared(centre,p)>sq(8.3) {return false}
        let q=abs(local(p))
        return q.x<6.99 && q.y<4.19
    }
    static func sheltered(_ p:V3)->Bool {p.y<base+3.32 && inside(xz(p))}
    static func blockedCamera(_ p:V3)->Bool {
        guard distance_squared(centre,xz(p))<sq(9) else {return false}
        let q=local(xz(p)),h=p.y-base
        if abs(q.x)<2.59 && q.y>3.8 && q.y<4.74 && h>2.29 {return true}
        if abs(q.x)>7.17 || abs(q.y)>4.28 {return false}
        if h>2.49 || h<0.15 {return true}
        if q.y>3.85 && abs(q.x)>0.87 {return true}
        return abs(q.x)>6.65 || q.y<(-3.84)
    }
    static func install(_ c:Catalog) {
        func wall(_ x:Float,_ z:Float,_ width:Float,_ depth:Float) {
            c.addWall(OBB(point(x,z),V2(width,depth),yaw),10.28,base-0.04)
        }
        wall(0,-4.08,14,0.24)
        for s:Float in [-1,1] {
            wall(6.88*s,0,0.24,8.4)
            wall(4*s,4.08,6,0.24)
        }
        wall(-5.80,4.39,2.20,0.38)
        c.addWall(OBB(point(0,4.07),V2(2.13,0.26),yaw),0.05,base,3)
    }
}
