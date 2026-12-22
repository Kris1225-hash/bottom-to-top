import Foundation
import simd

typealias V2 = SIMD2<Float>
typealias V3 = SIMD3<Float>
typealias V4 = SIMD4<Float>
let pi = Float.pi, tau = 2 * Float.pi
let up = V3(0,1,0)
@inline(__always) func clamp<T:Comparable>(_ x:T,_ a:T,_ b:T)->T { min(b,max(a,x)) }
@inline(__always) func sat(_ x:Float)->Float {clamp(x,0,1)}
@inline(__always) func lerp<T:SIMD>(_ a:T,_ b:T,_ t: Float)->T where T.Scalar == Float { a+(b-a)*t }
@inline(__always) func mix(_ a:Float,_ b:Float,_ t:Float)->Float {a+(b-a)*t}
@inline(__always) func ease(_ a:Float,_ b:Float,_ x:Float)->Float {let u=sat((x-a)/(b-a));return u*u*(3-2*u)}
@inline(__always) func dir(_ yaw:Float)->V2 {V2(sin(yaw),cos(yaw))}
@inline(__always) func right(_ v:V2)->V2 {V2(v.y,-v.x)}
@inline(__always) func yawOf(_ v:V2)->Float {atan2(v.x,v.y)}
@inline(__always) func angle(_ a:Float)->Float {atan2(sin(a),cos(a))}
@inline(__always) func unit(_ v:V2)->V2 {v/max(length(v),0.00001)}
@inline(__always) func unit(_ v:V3)->V3 {v/max(length(v),0.00001)}
@inline(__always) func v3(_ xz:V2,_ y:Float=0)->V3 {V3(xz.x,y,xz.y)}
@inline(__always) func xz(_ p:V3)->V2 {V2(p.x,p.z)}
@inline(__always) func sq(_ n: Float)->Float {n*n}
@inline(__always) func rgb(_ h:Int)->V3 { V3(Float((h>>16)&255),Float((h>>8)&255),Float(h&255))/255 }
@inline(__always) func cross2(_ a:V2,_ b:V2)->Float {a.x*b.y-a.y*b.x}
@inline(__always) func nearestT(_ p:V2,_ a:V2,_ b:V2)->Float {let l=b-a;return sat(dot(p-a,l)/max(1e-6,length_squared(l)))}
func projection(_ fov:Float, _ ratio:Float, _ near:Float, _ far:Float)->simd_float4x4 {
    let y = 1/tan(fov/2), depth=far/(far-near)
    return simd_float4x4(V4(y/ratio,0,0,0),V4(0,y,0,0),V4(0,0,depth,1),V4(0,0,-near*depth,0))
}
func look(_ from:V3,_ at:V3,_ above:V3=up)->simd_float4x4 {
    let z=unit(at-from), x=unit(cross(above,z)), y=cross(z,x)
    return simd_float4x4(V4(x,-dot(x,from)),V4(y,-dot(y,from)),V4(z,-dot(z,from)),V4(0,0,0,1)).transpose
}
struct RNG {
    private var n:UInt64
    init(resuming state:UInt64){n=state}
    init(_ seed:Int){n=UInt64(truncatingIfNeeded:seed) &+ 0xda3e39cb94b95bdb}
    mutating func next()->UInt32 {
        n = n &* 6364136223846793005 &+ 1442695040888963407
        let x = UInt32(truncatingIfNeeded:((n >> 18) ^ n) >> 27)
        let r = UInt32(n >> 59)
        return (x &>> r) | (x &<< ((0 &- r) & 31))
    }
    mutating func f()->Float {Float(next() >> 8)*(1/16777216)}
    mutating func range(_ a:Float,_ b:Float)->Float {mix(a,b,f())}
    mutating func int(_ top:Int)->Int {Int(next()) % top}
    mutating func pick<T>(_ a:[T])->T { a[int(a.count)] }
    mutating func chance(_ p:Float)->Bool {f()<p}
}
struct Tile:Hashable,Comparable {
    let x:Int
    let z:Int
    static let side:Float=128
    init(_ x:Int,_ z:Int){self.x=x;self.z=z}
    init(_ p:V2, _ side:Float=Tile.side){x=Int(floor(p.x/side));z=Int(floor(p.y/side))}
    var lo:V2 {V2(Float(x),Float(z))*Tile.side}
    var mid:V2 {lo+Tile.side*0.5}
    var seed:Int { x &* 73856093 ^ z &* 19349663 ^ 428903 }
    static func <(a:Tile,b:Tile)->Bool { a.z == b.z ? a.x < b.x : a.z < b.z }
    func offset(_ dx:Int,_ dz:Int)->Tile {Tile(x+dx,z+dz)}
}
struct OBB {
    var p:V2
    var half:V2
    var r:V2
    init(_ p:V2,_ size:V2,_ yaw:Float=0){self.p=p;half=size*0.5;r=right(dir(yaw))}
    func local(_ pos:V2)->V2 {let d=pos-p;return V2(dot(d,r),dot(d,-right(r)))}
    func distanceTo(_ pos:V2)->Float {
        let d=abs(local(pos))-half
        return length(simd_max(d,V2.zero))+min(max(d.x,d.y),0)
    }
    // Minimum overlap across both rectangles' local axes. A negative
    // result gives a separating direction, including on diagonal streets.
    func penetration(_ other:OBB)->Float {
        func reach(_ b:OBB,_ d:V2)->Float {
            abs(dot(b.r,d))*b.half.x+abs(dot(right(b.r),d))*b.half.y
        }
        var closest=Float.greatestFiniteMagnitude
        for axis in [r,right(r),other.r,right(other.r)] {
            let span=reach(self,axis)+reach(other,axis)
            closest=min(closest,span-abs(dot(axis,p-other.p)))
        }
        return closest
    }
    func push(_ pos:V2,radius:Float)->V2 {
        let v=local(pos)
        let d=abs(v)-half
        if max(d.x,d.y)>=radius {return .zero}
        let inner = v - simd_clamp(v,-half,half)
        var shift:V2
        if length_squared(inner)>0.000001 {shift=unit(inner)*max(0,radius-length(inner))}
        else if d.x>d.y {shift=V2((radius-d.x)*(v.x < 0 ? -1:1),0)}
        else {shift=V2(0,(radius-d.y)*(v.y < 0 ? -1:1))}
        return shift.x*r-shift.y*right(r)
    }
}

// Joint and vehicle frames, also used for collision and motion tests.
struct Basis:Codable {
    var p:V3
    var x:V3
    var y:V3
    var z:V3
    static let identity=Basis(.zero,0)
    init(_ p:V3,_ yaw:Float=0,_ pitch:Float=0,_ roll:Float=0) {
        self.p=p
        let right=V3(cos(yaw),0,-sin(yaw)),forwards=V3(sin(yaw),0,cos(yaw))
        let above=up*cos(pitch)-forwards*sin(pitch)
        x=right*cos(roll)+above*sin(roll)
        y=above*cos(roll)-right*sin(roll)
        z=forwards*cos(pitch)+up*sin(pitch)
    }
    init(p:V3,x:V3,y:V3,z:V3){self.p=p;self.x=x;self.y=y;self.z=z}
    @inline(__always) func at(_ q:V3)->V3 {p+x*q.x+y*q.y+z*q.z}
    @inline(__always) func rotate(_ q:V3)->V3 {x*q.x+y*q.y+z*q.z}
    func moved(_ pos:V3,_ yaw:Float=0,_ pitch:Float=0,_ roll:Float=0)->Basis {
        let r=Basis(pos,yaw,pitch,roll)
        return Basis(p:at(pos),x:rotate(r.x),y:rotate(r.y),z:rotate(r.z))
    }
}

extension Basis {
    func applied(to child:Basis)->Basis {
        Basis(p:at(child.p),x:rotate(child.x),y:rotate(child.y),z:rotate(child.z))
    }
    func localPoint(_ q:V3)->V3 {
        let d=q-p
        return V3(dot(d,x),dot(d,y),dot(d,z))
    }
}

extension Basis {
    func scaled(_ amount:V3)->Basis {Basis(p:p,x:x*amount.x,y:y*amount.y,z:z*amount.z)}
}

// Reuse the artist's full walking skeleton. The knee and elbow point
// toward separate poles, so turns and tall footboards remain articulated.
struct Reach {
    let upper,lower:Basis
    let end:V3
    init(_ start:V3,_ target:V3,_ pole:V3,_ u:Float,_ l:Float,_ forward:V3) {
        let q=target-start
        let f=length_squared(q)<0.00001 ? -up:unit(q)
        let span=clamp(length(q),abs(u-l)+0.004,u+l-0.001)
        let proj=(u*u+span*span-l*l)/(2*span)
        let radius=sqrt(max(0,u*u-proj*proj))
        var axis=unit(pole-f*dot(f,pole))
        if length_squared(axis)<0.5 {axis=unit(cross(f,abs(f.y)<0.8 ? up:V3(1,0,0)))}
        let joint=start+f*proj+axis*radius
        end=start+f*span
        func bone(_ start:V3,_ finish:V3)->Basis {
            let y=unit(start-finish)
            let basis=abs(dot(y,forward))<0.987 ? forward:(y.z<0 ? up:-up)
            let x=unit(cross(y,basis))
            return Basis(p:start,x:x,y:y,z:cross(x,y))
        }
        upper=bone(start,joint);lower=bone(joint,end)
    }
}
