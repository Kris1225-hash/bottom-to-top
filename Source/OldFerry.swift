import Foundation
import simd

// Room coordinates match the inn in shore.blend. The sign faces the
// water. The floor is 15 mm above the pavement, level across the room.
enum OldFerry {
    static let id="oldFerry"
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
    // Place the cork in front of the ebony backing. An observer at the
    // throwing line sees +X on their right and +Y pointing up the board.
    static let caseX:Float=6.738
    static let boardX:Float=caseX-0.119
    static let boardZ:Float = -1.45
    static let bull:Float=1.73
    static let line:Float=boardX-2.37
    static let stand=point(line-0.17,boardZ)
    static let door=point(0,5.4)
    static func inReach(_ p:V2)->Bool {inside(p) && distance_squared(stand,p)<sq(1.38)}
    static let counter=point(-3.55,-2.693)
    static let nook=point(-4.906,2.874)
    static let stools:[Float]=[-5.12,-3.63,-2.08]
    static let seatZ:Float = -0.972
    static let isla=point(1.48,-2.69)
    static let lamps=[V2(-3.33,-0.16),V2(-5.441,2.46),V2(2.94,1.76)]
    static func install(_ c:Catalog) {
        func wall(_ x:Float,_ z:Float,_ width:Float,_ depth:Float) {
            c.addWall(OBB(point(x,z),V2(width,depth),yaw),10.28,base-0.04)
        }
        c.mark(id,.board,"The Old Ferry  /  Darts",stand,yaw+pi/2)
        wall(0,-4.08,14,0.24)
        for s:Float in [-1,1] {
            wall(6.88*s,0,0.24,8.4)
            wall(4*s,4.08,6,0.24)
        }
        wall(-5.80,4.39,2.20,0.38)
        // Close narrow cleaning gaps between the furniture and walls.
        c.addWall(OBB(point(-3.81,-2.75),V2(5.92,2.61),yaw),1.14,level,5)
        c.addWall(OBB(point(-5.00,3.11),V2(3.60,1.78),yaw),1.4,level,5)
        c.addWall(OBB(point(4.97,3.11),V2(3.60,1.78),yaw),1.4,level,5)
        for x in stools {c.addWall(OBB(point(x,seatZ-0.112),V2(0.51,0.80),yaw),0.76,level,5)}
        c.addWall(OBB(isla,V2(0.448,0.431),yaw),1.81,level,5)
        c.addWall(OBB(point(6.66,boardZ),V2(0.21,1.70),yaw),2.39,level,5)
        c.addWall(OBB(point(0,4.07),V2(2.13,0.26),yaw),0.05,base,3)
    }
}

// All distances are in metres. Both the painted beds and scoring logic
// use these radii. Angles increase clockwise from the middle of the 20.
enum Board {
    static let wedges=[20,1,18,4,13,6,10,15,2,17,3,19,7,16,8,11,14,9,12,5]
    static let sector=pi/10
    static let bull:Float=0.00635,outer:Float=0.0159
    static let treble:Float=0.099,trebleOut:Float=0.107
    static let double:Float=0.162,rim:Float=0.170
    static let edge:Float=0.226
    static func at(_ theta:Float,_ r:Float)->V2 {V2(sin(theta),cos(theta))*r}
}
