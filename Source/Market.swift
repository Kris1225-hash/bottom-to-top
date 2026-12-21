import Foundation
import simd

// The opening between Pear & Pip and the post office is addressed in
// metres from the floor centre. Facing out of the hall points due east.
enum Coinage {
    static let centre=V2(361.5,1426)
    static let level:Float=15.12
    static let yaw=pi/2
    static let tile=Tile(centre)
    static let floor=OBB(centre,V2(15,15.8),yaw)
    static let posts=[V2(-2.31,8.08),V2(-0.78,8.08),V2(0.78,8.08),V2(2.31,8.08),
                      V2(7.66,-0.74),V2(7.66,0.74),V2(-7.66,-0.74),V2(-7.66,0.74)]
    static func point(_ x:Float,_ z:Float)->V2 {centre+V2(z,-x)}
    static func local(_ p:V2)->V2 {V2(centre.y-p.y,p.x-centre.x)}
    static func inside(_ p:V2)->Bool {
        abs(p.y-centre.y)<7.49 && abs(p.x-centre.x)<7.89
    }
    static func underRoof(_ p:V2)->Bool {
        abs(p.y-centre.y)<7.82 && abs(p.x-centre.x)<8.22
    }
    static func overhang(_ p:V3)->Bool {
        let q=abs(local(xz(p)))
        if q.x>=7.84 || q.y>=8.24 {return false}
        let h=p.y-level
        if h>4.91 {return true}
        if p.x<centre.x-6.38 && h>2.80 {return true}
        return h>3.04 && (q.x>6.85 || q.y>7.36)
    }
    static func install(in c:Catalog) {
        c.reserve(OBB(centre,V2(21.4,19.2),yaw))
        // Front and side jambs, plus the back wall. Short posts keep
        // cars out while leaving each central approach open.
        func wall(_ x:Float,_ z:Float,_ w:Float,_ d:Float) {
            c.addWall(OBB(point(x,z),V2(w,d),yaw),5.61,level-0.08)
        }
        wall(0,-7.70,15,0.40)
        for side:Float in [-1,1] {
            wall(side*5.31,7.70,4.38,0.40)
            for end:Float in [-1,1] {wall(side*7.30,end*4.56,0.40,5.88)}
        }
        for post in posts {c.addWall(OBB(point(post.x,post.y),V2(repeating:0.20)),0.89,level,5)}
        pave(c)
        // Installed after all seeded lots and parking have been catalogued.
        c.mark("marketClock",.board,"Voss & Son  /  Ask for the sleeve",Trader.escapement.approach,pi,1)
        c.mark("flipSide",.board,"Flip Side  /  Cue the record",Trader.recordfair.approach,0,1)
        for stall in Trader.allCases {
            c.addWall(stall.counter,1.26,level,5)
            // A 17 cm service gap sits behind each shelf. Carry its
            // collision all the way through the wall so a courier is
            // always ejected into the aisle or the outside lane.
            let back=stall.shelves-dir(stall.yaw)*0.285
            c.addWall(OBB(back,V2(3.84,1.03),stall.yaw),2.63,level)
            c.addWall(OBB(stall.seller,V2(repeating:0.47)),1.72,level,5)
            for x:Float in [-1.26,1.26] {
                c.addWall(OBB(stall.point(x,stall == .recordfair ? -0.495:0.31),V2(repeating:0.07)),2.51,level)
            }
        }
    }
    private static func pave(_ c:Catalog) {
        let w=c.world
        // One flat deck under the whole building. The two lanes slope
        // into it independently and the forecourt follows the road bend.
        let xs:[Float]=[-11.42,-10,-8,-7,-5,-3,-1,1,3,5,7,8,9.5,10.99]
        func column(_ x:Float)->[V3] {
            var lo:Float=10,hi:Float=15.4
            for _ in 0..<14 {
                let mid=(lo+hi)/2
                if w.edgeDistance(point(x,mid))>2.39 {lo=mid} else {hi=mid}
            }
            return [-11,-9,-8,0,8.23,10,11.4,lo].map{z in
                let p=point(x,z),edge=w.edgeDistance(p)
                let contact=c.contactY(p)
                let base=max(c.groundMesh(p),contact)
                let join=base+(edge<2.62 ? 0.012:0.036)
                let alley=sat((abs(x)-8)/((x<0 ? 11.42:10.99)-8))
                let lip=sat((z-8.23)/(lo-8.23))
                let back=sat((-z-8)/3)
                let mixIn=max(max(lip,alley),back)
                return v3(p,max(mix(level,join,mixIn),join))
            }
        }
        // Compute the edges before adding any contact surfaces, otherwise
        // adjacent rows could accumulate their neighbour's paving height.
        let columns=xs.map(column)
        for i in 1..<xs.count {
            let left=columns[i-1],right=columns[i]
            for j in 1..<left.count {
                let a=left[j-1],b=left[j],cc=right[j],d=right[j-1]
                let paving=Forecourt(a:a,b:b,c:cc,d:d,f:V2(1,0),width:xs[i]-xs[i-1],
                                     left:b.x-a.x,rightDepth:cc.x-d.x,
                                     stone:0xaba699,capLeft:i==1,capRight:i==xs.count-1,
                                     capEnd:j==left.count-1)
                c.install(paving,tile)
            }
        }
    }
}

enum Trader:String,CaseIterable {
    case recordfair,escapement,pasties,posies
    var name:String {
        switch self {
        case .recordfair:return "FLIP SIDE"
        case .escapement:return "VOSS & SON"
        case .pasties:return "PENPOL PASTIES"
        case .posies:return "FLORA ON THE FAL"
        }
    }
    var position:V2 {
        switch self {
        case .recordfair:return V2(4.38,4.22)
        case .escapement:return V2(-4.38,-4.22)
        case .pasties:return V2(4.38,-4.22)
        case .posies:return V2(-4.38,4.22)
        }
    }
    var origin:V2 {Coinage.point(position.x,position.y)}
    var yaw:Float {position.x>0 ? 0:pi}
    var counter:OBB {OBB(origin,V2(3.84,1.12),yaw)}
    var seller:V2 {point(0,-1.057)}
    var shelves:V2 {point(0,-2.32)}
    func point(_ x:Float,_ z:Float)->V2 {
        let f=dir(yaw)
        return origin+right(f)*x+f*z
    }
    var approach:V2 {point(0,1.52)}
    func atCounter(_ p:V2)->Bool {
        let q=counter.local(p)
        return abs(q.x)<2.04 && q.y>0.53 && q.y<2.46
    }
}

// Ground-plane measurements of the Flip Side deck in metres, relative to
// its spindle. Find the intersection of the tonearm and groove circles.
enum PickupArm {
    static let pivot=V2(0.38,-0.17)
    static let reach:Float=0.335
    static let rest:Float = -0.092
    static func angle(_ radius:Float)->Float {
        let d=length(pivot)
        let x=(sq(d)+sq(reach)-sq(radius))/(2*d*reach)
        return yawOf(-pivot)+acos(clamp(x,-1,1))
    }
    static func contact(_ angle:Float)->V2 {pivot+dir(angle)*reach}
}
