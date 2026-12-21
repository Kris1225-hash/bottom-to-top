import Foundation
import simd

// Coordinates in pennybank.blend. z runs out into Little Ope.
// The stone sill sits uphill of the pavement by nearly half a metre.
enum PennyBank {
    static let centre=V2(374.41028,1515.4769)
    static let yaw:Float = -2.9103343
    static let level:Float=16.58
    static let front=dir(yaw),across=right(front)
    static let cabinetZ:Float = -2.265
    static let meet=point(2.28,4.16),knife=point(-1.23,3.56),side=point(3.94,0.71)
    static let play=point(0,-1.12),phone=point(-1.83,0.5),strongroom=point(-2.34,-1.27)
    static let back=point(2.25,-2.21)
    static func point(_ x:Float,_ z:Float)->V2 {centre+across*x+front*z}
    static func local(_ p:V2)->V2 {
        let q=p-centre
        return V2(dot(across,q),dot(front,q))
    }
    static func inside(_ p:V2)->Bool {
        if distance_squared(centre,p)>sq(4.7) {return false}
        let q=abs(local(p))
        return q.x<3.43 && q.y<2.96
    }
    static func sheltered(_ p:V3)->Bool {p.y<level+3.17 && inside(xz(p))}
    static func blockedCamera(_ p:V3)->Bool {
        guard distance_squared(centre,xz(p))<sq(5.2) else {return false}
        let q=local(xz(p)),h=p.y-level
        if abs(q.x)>3.67 || abs(q.y)>3.31 {return false}
        if h>2.83 || h<0.13 {return true}
        if q.y>2.62 && (abs(q.x)>0.87 || h>2.27) {return true}
        if q.y < -2.62 && (abs(q.x-2.25)>0.62 || h>2.10) {return true}
        return q.x < -3.12 || (q.x>3.12 && (abs(q.y-0.69)>0.62 || h>2.10))
    }
    static func doorway(_ index:Int)->OBB {
        switch index {
        case 1:return OBB(point(3.38,0.69),V2(0.24,1.56),yaw)
        case 2:return OBB(point(2.25,-2.88),V2(1.56,0.24),yaw)
        default:return OBB(point(0,2.88),V2(2.08,0.24),yaw)
        }
    }
    static func install(_ c:Catalog) {
        let tile=Tile(centre)
        func wall(_ x:Float,_ z:Float,_ width:Float,_ depth:Float) {
            c.addWall(OBB(point(x,z),V2(width,depth),yaw),7.32,level-0.87)
        }
        wall(-3.38,0,0.24,6)
        wall(3.38,-1.535,0.24,2.93)
        wall(3.38,2.225,0.24,1.55)
        wall(-1.005,-2.88,4.99,0.24)
        wall(3.255,-2.88,0.49,0.24)
        for s:Float in [-1,1] {wall(s*2.255,2.88,2.49,0.24)}
        for i in 0...2 {c.addWall(doorway(i),0.1,level-0.06,3)}
        // Deliberately seal the gaps between machines, strongroom and wall.
        func furniture(_ x:Float,_ z:Float,_ w:Float,_ d:Float,_ h:Float) {
            c.addWall(OBB(point(x,z),V2(w,d),yaw),h,level,5)
        }
        furniture(0,-2.285,3.19,0.97,2.24)
        furniture(-2.43,-2.368,1.66,0.80,2.33)
        furniture(-2.842,0.46,0.845,1.76,1.28)
        for s:Float in [-1,1] {furniture(2.18*s,2.566,1.91,0.402,0.82)}
        func paving(_ o:V2,_ f:V2,_ w:Float,_ d:Float,_ room:Bool=false) {
            let a=o-right(f)*w*0.5,b=a+f*d,e=a+right(f)*w,h=e+f*d
            func foot(_ p:V2)->V3 {
                v3(p,room ? level:min(level,max(c.contactY(p),c.groundMesh(p))+0.044))
            }
            let slab=Forecourt(a:v3(a,level),b:foot(b),c:foot(h),d:v3(e,level),f:f,
                width:w,left:d,rightDepth:d,stone:0x92897c,capLeft:true,capRight:true,capEnd:true)
            if room {c.walkSurface(slab)} else {c.install(slab,tile)}
        }
        paving(point(0,-3),front,7,6,true)
        paving(point(0,3),front,7,2.75)
        paving(point(3.5,0.69),across,2.16,1.84)
        paving(point(2.25,-3),-front,2.18,1.43)
    }
}

extension PennyBank {
    static let job=17, van=9711, car=9712
    static let start="ope", main="ope/mains", crank="ope/side", push="ope/harbour"
    static let call="ope/receiver", vault="ope/vault", key="ope/key", exit="ope/exit"
    static let first="ope/parcel", second="ope/kestrel", bay="ope/bay", gate="ope/gate"
    static let title="Small change"
    static func sites(_ c:Catalog) {
        guard let yard=c.shillingYard,let lane=c.keastLane else {return}
        c.mark(start,.job,title,meet,yaw,job)
        func stop(_ id:String,_ title:String,_ p:V2) {c.mark(id,.board,title,p,yaw,job)}
        stop(main,"Big switch",knife)
        stop(crank,"Side door",side)
        stop(push,"Safe Harbour",play)
        stop(call,"Change booth",phone)
        stop(vault,"Strongroom",strongroom)
        stop(key,"Keys on the nail",strongroom)
        stop(exit,"Yard door",back)
        stop(first,"Parcel 83   /   The money",yard.van)
        stop(second,"Kestrel   /   Win",yard.kestrel)
        stop(bay,"Lay-by opposite the blue gate",lane.bay)
        stop(gate,"Mr Keast",lane.footGate)
    }
}
