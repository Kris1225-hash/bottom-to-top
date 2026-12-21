import Foundation
import simd

// Blade through the wheel well. Clip each skin triangle to the two side
// faces of a tyre, then test the resulting polygon against the rolling
// circle in that slab. This also catches a floor with every vertex outside.
enum WheelWells {
    static func gap(_ face:ArtFace,_ centre:V3,_ yaw:Float,_ half:Float)->Float {
        let front=dir(yaw),across=right(front)
        func local(_ p:V3)->V3 {
            let delta=p-centre
            return V3(dot(xz(delta),across),delta.y,dot(xz(delta),front))
        }
        var points=[local(face.a),local(face.b),local(face.c)]
        for side:Float in [1,-1] {
            guard var a=points.last else {return 100}
            var inside=[V3]()
            for b in points {
                let u=half-side*a.x,v=half-side*b.x
                if u*v<0 {inside.append(lerp(a,b,u/(u-v)))}
                if v>=0 {inside.append(b)}
                a=b
            }
            points=inside
        }
        guard let last=points.last else {return 100}
        var m:Float=100,lo:Float=100,hi:Float = -100
        var prev=V2(last.y,last.z)
        for p in points {
            let q=V2(p.y,p.z)
            let edge=q-prev
            let sign=prev.x*q.y-prev.y*q.x
            lo=min(lo,sign);hi=max(hi,sign)
            let t=sat(-dot(prev,edge)/max(0.0000001,length_squared(edge)))
            m=min(m,length_squared(prev+edge*t))
            prev=q
        }
        if lo>0.0000001 || hi < -0.0000001 {return 0}
        return sqrt(m)
    }

    static func check(_ model:ArtModel)throws {
        let skin=model[joint:"body"].pieces.flatMap{$0.faces}
        for name in ["frontL","frontR","rearL","rearR"] {
            let axle=model[joint:name].pivot
            let fore=name.hasPrefix("front")
            for steer:Float in fore ? [-1,0,1]:[0] {
                let yaw=atan2(tan(steer*0.41),1-tan(steer*0.41)*axle.x/max(1.6,axle.z*2))
                var smallest:Float=100
                for f in skin {
                    let reach:Float=0.64
                    if max(f.a.y,f.b.y,f.c.y) < -0.001 || min(f.a.y,f.b.y,f.c.y)>0.936 {continue}
                    if max(f.a.z,f.b.z,f.c.z)<axle.z-reach || min(f.a.z,f.b.z,f.c.z)>axle.z+reach {continue}
                    let d=gap(f,axle,yaw,steer==0 ? 0.104:0.094)
                    smallest=min(smallest,d)
                }
                let needed:Float=steer==0 ? 0.388:0.365
                if smallest<needed {
                    throw GameError.message("Bodywork crosses "+name+" at steering "+String(steer)+" within "+String(smallest)+" m")
                }
            }
        }
    }
}
