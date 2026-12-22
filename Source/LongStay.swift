import Foundation
import simd

/// The quiet inboard basin on Marina. Local X points toward the street
/// and local Z along the northbound near lane.
enum LongStay {
    static let centre=V2(6066.16,8717.87)
    static let yaw:Float = -0.234
    static let forward=dir(yaw), across=right(forward)
    static let tile=Tile(centre)
    static let water:Float=14.30, bed:Float=13.22
    static let paving:Float=15.075
    static let farPaving:Float=15.228
    static let basin=Rect(-22.9,-13, -14.6,13)
    static let bay=Rect(-3.6,-7.4,3.6,7.4)
    static let slot=Rect(-1.4,-3,1.4,3)
    static let stand=V2(6064,8718.2)
    static let lookout=at(-13.55,-3.15)
    // The Blender origin is the midpoint of the design waterline.
    // +Z is the bow, local +X is the side against the coping.
    static let berth=v3(at(-15.87,0),water)
    static let berthYaw=yaw
    static let designHull=V2(2.08,16.5)

    struct Rect {
        let low,high:V2
        init(_ x0:Float,_ z0:Float,_ x1:Float,_ z1:Float) {
            low=V2(x0,z0);high=V2(x1,z1)
        }
        var size:V2 {high-low}
        var mid:V2 {(low+high)*0.5}
        var shape:OBB {OBB(LongStay.at(mid.x,mid.y),size,LongStay.yaw)}
        func contains(_ q:V2)->Bool {all(q .>= low) && all(q .<= high)}
    }

    struct Hardscape {
        let slab:Forecourt
        let paint:Int
        init(_ x0:Float,_ x1:Float,_ west:ClosedRange<Float>,_ east:ClosedRange<Float>,
             _ low:Float,_ high:Float,_ paint:Int,drive:Bool=false) {
            slab=Forecourt(a:v3(at(x0,west.lowerBound),low),b:v3(at(x0,west.upperBound),low),
                           c:v3(at(x1,east.upperBound),high),d:v3(at(x1,east.lowerBound),high),
                           f:forward,width:x1-x0,left:west.upperBound-west.lowerBound,
                           rightDepth:east.upperBound-east.lowerBound,stone:paint,capLeft:false,capRight:false,
                           service:drive)
            self.paint=paint
        }
        init(_ r:Rect,_ paint:Int,drive:Bool=false) {
            let span=r.low.y...r.high.y
            self.init(r.low.x,r.high.x,span,span,paving,paving,paint,drive:drive)
        }
        var reservation:OBB {
            let a=local(xz(slab.a)),b=local(xz(slab.b)),c=local(xz(slab.c)),d=local(xz(slab.d))
            return Rect(a.x,min(a.y,d.y),c.x,max(b.y,c.y)).shape
        }
    }

    static let hardscape=[
        Hardscape(bay,0x585756,drive:true),
        // Diagonal connections stop on the raised inboard sidewalk.
        // Preserve the lane, kerb, striping and through footway.
        Hardscape(2.24,5.12,-7.38 ... -3.02,-12.50 ... -6.48,15.079,15.181,0x65625d,drive:true),
        Hardscape(2.24,5.12,3.02 ... 7.38,6.48 ... 12.50,15.079,15.181,0x65625d,drive:true),
        Hardscape(Rect(-7.58,-1.62,-3.60,1.62),0xa29581),
        Hardscape(Rect(-12.42,-3.48,-7.58,3.48),0x9f9180),
        Hardscape(Rect(-14.61,-9.14,-12.42,9.14),0xb2977d),
        Hardscape(-23.85,-22.9,-13.88 ... 13.88,-13.88 ... 13.88,farPaving,farPaving,0x85827f),
        Hardscape(-22.9,-14.6,-13.88 ... -13,-13.88 ... -13,farPaving,paving,0x918d84),
        Hardscape(-22.9,-14.6,13 ... 13.88,13 ... 13.88,farPaving,paving,0x918d84)
    ]

    // Near-bank ballast strip leaves the paving clear in front of both benches.
    static let lamps=[V2(-12.12,-5.15),V2(-12.12,5.15),V2(-6.12,2.12)]
    static let benches=[V2(-10.62,2.85),V2(-10.62,-2.85)]
    static let bin=V2(-8.30,2.81),board=V2(-5.23,-2.13)
    static let bollards:[V2]=[-6.1,-3.05,3.05,6.1].map{V2(-4.02,$0)}
    static let cleats:[V2]=[-6.75,6.20].map{V2(-14.28,$0)}

    struct Rail {
        let a,b:V2
        let chains:Bool
        var base:Float {min(bankHeight(a.x),bankHeight(b.x))}
        var shape:OBB {
            let p=at(a.x,a.y),q=at(b.x,b.y)
            return OBB((p+q)*0.5,V2(chains ? 0.192:0.157,distance(p,q)+0.052),yawOf(q-p))
        }
    }
    static let rails=[
        Rail(a:V2(-14.51,-12.95),b:V2(-14.51,-8.75),chains:false),
        Rail(a:V2(-14.51,-8.75),b:V2(-14.51,-6.495),chains:true),
        Rail(a:V2(-14.51,-5.255),b:V2(-14.51,8.75),chains:true),
        Rail(a:V2(-14.51,8.75),b:V2(-14.51,12.95),chains:false),
        Rail(a:V2(-22.98,13.09),b:V2(-14.51,13.09),chains:false),
        Rail(a:V2(-22.98,-13.09),b:V2(-14.51,-13.09),chains:false),
        Rail(a:V2(-22.98,-13.09),b:V2(-22.98,13.09),chains:false)
    ]
    private static let waterBox=basin.shape
    static let bankBlock=OBB(waterBox.p,basin.size+0.40,yaw)

    @inline(__always) static func at(_ x:Float,_ z:Float)->V2 {centre+x*across+z*forward}
    @inline(__always) static func local(_ p:V2)->V2 {
        let v=p-centre
        return V2(dot(v,across),dot(v,forward))
    }
    static func bankHeight(_ x:Float)->Float {
        mix(paving,farPaving,sat((basin.high.x-x)/basin.size.x))
    }
    @inline(__always) static func near(_ p:V2,_ margin:Float=0)->Bool {
        abs(p.x-centre.x)<29+margin && abs(p.y-centre.y)<23+margin
    }
    static func isWater(_ p:V2)->Bool {near(p) && basin.contains(local(p))}
    static let boarding:Float = -5.875
    static let gangway=at(-13.04,boarding)
    static let stern=at(-15.94,boarding)
    // The raised lip spans the small gap behind the starboard rail. A
    // pedestrian can walk onto the aft deck, but a parked bicycle, a car,
    // a roadside spawn and a summoned vehicle still see an enclosed basin.
    @inline(__always) static func inGate(_ q:V2)->Bool {
        q.x >= -16.499 && q.x <= -13.70 && abs(q.y-boarding)<0.268
    }
    static func aboard(_ p:V2)->Bool {
        guard near(p) else {return false}
        let q=local(p)
        return q.x < -15.12 && inGate(q)
    }
    static func step(_ a:V2,_ b:V2)->V2? {
        guard near(a) else {return nil}
        let start=local(a),next=local(b)
        if inGate(start) {
            let z=clamp(next.y,boarding-0.24,boarding+0.24)
            if next.x > -13.70 {return at(next.x,z)}
            return at(max(-16.411,next.x),z)
        }
        if start.x >= -13.705 && next.x < -13.70 && abs(next.y-boarding)<0.235 {
            return at(next.x,next.y)
        }
        return nil
    }
    static func walkHeight(_ p:V2)->Float? {
        guard near(p) else {return nil}
        let q=local(p)
        guard inGate(q) else {return nil}
        let board=water+0.881
        if q.x > -14.78 {return mix(paving,board,sat((-13.73-q.x)/1.05))}
        return mix(board,water+0.641,sat((-14.868-q.x)/0.365))
    }
    static func inCabin(_ p:V3)->Bool {
        guard near(xz(p)),p.y<water+2.086 else {return false}
        let q=local(xz(p))
        return abs(q.x+15.87)<1.03 && q.y > -5.484 && q.y<5.23
    }
    static func blocks(_ p:V2,_ radius:Float)->Bool {
        near(p,radius) && bankBlock.distanceTo(p)<radius
    }
    static func waterPush(_ p:V2,_ radius:Float)->V2 {
        guard near(p,radius) else {return .zero}
        return bankBlock.push(p,radius:radius)
    }

    static func install(_ c:Catalog) {
        // Install after seeded lots, parked cars, streets and routes so
        // the new reservation only affects local scenery and placement.
        c.reserve(bankBlock)
        for floor in hardscape {
            c.reserve(floor.reservation)
            c.walkSurface(floor.slab)
        }
        for rail in rails {
            let range=abs(bankHeight(rail.a.x)-bankHeight(rail.b.x))
            c.addWall(rail.shape,(rail.chains ? 0.78:0.97)+range,rail.base,5)
        }
        func object(_ q:V2,_ size:V2,_ height:Float) {
            c.addWall(OBB(at(q.x,q.y),size,yaw),height,paving,5)
        }
        for lamp in lamps {object(lamp,V2(0.20,0.20),2.59)}
        for bench in benches {object(bench,V2(0.63,1.63),0.83)}
        for bollard in bollards {object(bollard,V2(repeating:0.19),0.78)}
        for cleat in cleats {object(cleat,V2(0.19,0.24),0.25)}
        object(bin,V2(0.37,0.37),0.79)
        object(board,V2(0.13,1.0),1.43)
        c.landmarks.append(Landmark(name:"Marina Basin",p:centre,level:1))
    }
}
