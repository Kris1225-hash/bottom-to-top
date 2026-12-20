import Foundation
import simd

struct BodyRing {
    let x:Float
    let h:Float
    let a:Float
    let b:Float
    let cut:Float
    init(_ x:Float,_ h:Float,_ a:Float,_ b:Float,_ cut:Float=0.17){
        self.x=x;self.h=h;self.a=a;self.b=b;self.cut=cut
    }
    func point(_ i:Int)->V3 {
        switch i%8 {
        case 0:return V3(-x+cut,h,a)
        case 1:return V3(x-cut,h,a)
        case 2:return V3(x,h,a+cut)
        case 3:return V3(x,h,b-cut)
        case 4:return V3(x-cut,h,b)
        case 5:return V3(-x+cut,h,b)
        case 6:return V3(-x,h,b-cut)
        default:return V3(-x,h,a+cut)
        }
    }
}
extension Mesh {
    func belt(_ a:BodyRing,_ b:BodyRing,_ color:V3,_ mat:Paint,cap:Bool=false) {
        for i in 0..<8 {
            let v=t.at(a.point(i)),u=t.at(a.point(i+1)),w=t.at(b.point(i)),q=t.at(b.point(i+1))
            quad(v,w,q,u,color,mat)
            if cap {tri(t.at(V3(0,b.h,(b.a+b.b)*0.5)),q,w,color,mat,normal:unit(t.y))}
        }
    }
    func motor(_ model:Vehicle,_ color:Int,_ root:Basis,detail:Int=0,steer:Float=0,spin:Float=0,stop:Bool=false,lights:Bool=false,time:Float=0,hp:Float=100,number:Int=7,suspension:V2 = .zero) {
        let rig=Chassis(root,suspension,steer,spin*0.35)
        guard let asset=ArtLibrary.shared?[model.asset,detail] else {return}
        let tint=ArtPaint(paint:rgb(color)*(hp<30 ? 0.78:1),car:true,lights:lights,stop:stop,clock:time)
        bodywork(model,asset,rig,tint,detail,number)
    }
    func human(_ p:V3,_ yaw:Float,_ phase:Float,_ pace:Float,_ skin:Int,_ scale:Float=1,hero:Bool=false,jump:Float=0,detail:Bool=true,time:Float=0,deck:Basis?=nil) {
        let stride=sin(phase)*sat(pace/2.4),run=sat((pace-2)/4)
        let bob=abs(cos(phase))*sat(pace/5)*0.066
        let tan=rgb([0xa86844,0x844a32,0xe2a276,0xb87d55,0x683727,0xe1b38e][skin%6])
        let hair=rgb([0x211e26,0x3f2b27,0x7a4830,0xc28a4e,0x201e24][skin%5])
        let jacket=hero ? rgb(0xf9a32b):rgb([0x91403e,0x266971,0x456394,0x28384a,0xe6993e,0x735078,0xe4d1a7,0x517b3c,0x424155][skin%9])
        let denim=hero ? rgb(0x203146):rgb([0x303e4b,0x2b3640,0x485979,0x795741][skin%4])
        let asset=hero ? "courier":"walker"+String(skin%4)
        if let actor=ArtLibrary.shared?[asset,hero || detail ? 0:1] {
            let palette=ArtPaint(skin:tan,hair:hair,coat:jacket,trousers:denim)
            let origin=(deck ?? Basis(p,yaw)).scaled(V3(repeating:scale))
            pose(actor,origin,phase,pace,jump,palette,time)
            return
        }
        let sneaker=rgb(0xf6e9cf),navy=rgb(0x19283b),black=rgb(0x171e26)
        let r=Basis(p+up*bob,yaw)
        let root=Basis(p:r.p,x:r.x*scale,y:r.y*scale,z:r.z*scale)
        t=root
        let lean=run*0.24+0.046
        let upper=root.moved(V3(0,0.93,0),0,-lean)
        let swing=jump>0.04 ? Float(0.41):stride*(0.41+0.36*run)
        for side:Float in [-1,1] {
            let a=side*swing
            let ankle=V3(0.118*side,0.135+abs(swing)*0.024+max(0,-a)*0.35,a*0.65)
            let knee=V3(0.121*side,0.523+max(0,a)*0.235,a*0.27+0.081+abs(a)*0.14)
            let hip=V3(0.108*side,0.945,0)
            beam(hip,knee,0.191,denim)
            beam(knee,ankle,0.159,denim*0.95)
            box(ankle+V3(0,-0.042,0.059),V3(0.18,0.135,0.302),hero ? rgb(0xbb502d):black)
            box(ankle+V3(0,-0.113,0.064),V3(0.193,0.054,0.33),sneaker)
            if hero {
                box(ankle+V3(0,0.092,0),V3(0.174,0.106,0.16),navy)
                box(ankle+V3(0,0.052,0),V3(0.175,0.051,0.17),sneaker)
            }
        }
        t=upper
        box(V3(0,-0.02,0),V3(0.425,0.212,0.288),denim)
        belt(BodyRing(0.213,0.02,-0.155,0.143,0.056),BodyRing(0.269,0.453,-0.187,0.165,0.083),jacket,.matte,cap:true)
        belt(BodyRing(0.269,0.45,-0.185,0.162,0.084),BodyRing(0.202,0.561,-0.126,0.132,0.052),jacket,.matte,cap:true)
        cylinder(V3(0,0.577,0),0.106,0.184,tan,7)
        for s:Float in [-1,1] {
            let a=s*swing
            let shoulder=V3(s*0.257,0.452,0)
            let elbow=V3(s*0.348,0.162+abs(a)*0.116,-a*0.39-0.068)
            let hand=V3(s*0.314,-0.112+run*0.21+abs(a)*0.15,-a*0.61+0.127)
            beam(shoulder,elbow,0.17,jacket)
            beam(elbow,hand,0.152,jacket*0.91)
            crown(shoulder,V3(0.107,0.109,0.108),jacket,6,.matte)
            crown(hand,V3(0.072,0.097,0.072),hero ? navy:tan,5,.matte)
            if hero {
                let mid=lerp(shoulder,elbow,0.62)
                beam(mid,mid+unit(elbow-shoulder)*0.062,0.18,navy)
                box(V3(s*0.138,0.724,-0.004),V3(0.043,0.084,0.054),tan)
            }
        }
        let head=V3(0,0.745,0.017)
        crown(head,V3(0.158,0.204,0.157),tan,8,.matte)
        crown(head+V3(0,0.104,-0.04),V3(0.177,0.155,0.173),hair,8,.matte)
        if hero || detail {
            for side:Float in [-1,1] {
                box(head+V3(0.066*side,0.004,0.139),V3(0.029,0.019,0.02),black)
                box(head+V3(0.066*side,0.034,0.139),V3(0.046,0.012,0.021),hair)
            }
            box(head+V3(0,-0.026,0.156),V3(0.043,0.037,0.035),tan)
            box(head+V3(0,-0.088,0.131),V3(0.072,0.015,0.018),hair)
        }
        if hero {
            let orange=rgb(0xe85732)
            cylinder(head+V3(0,0.15,-0.015),0.181,0.134,navy,12,.matte,top:0.14)
            box(head+V3(0,0.104,0.145),V3(0.314,0.036,0.237),navy)
            box(head+V3(0,0.14,-0.187),V3(0.17,0.044,0.028),orange)
            cylinder(V3(0,0.55,-0.041),0.185,0.13,navy,9)
            crown(V3(0,0.467,-0.141),V3(0.246,0.15,0.151),jacket,8,.matte)
            beam(V3(0,0.012,0.159),V3(0,0.504,0.172),0.031,black)
            box(V3(0,0.039,0),V3(0.436,0.056,0.332),navy)
            beam(V3(0.2,0.48,-0.195),V3(-0.206,0.056,-0.175),0.072,navy)
            beam(V3(0.2,0.48,0.148),V3(-0.206,0.056,0.158),0.068,navy)
            box(V3(-0.029,0.23,-0.237),V3(0.409,0.28,0.108),navy)
            box(V3(-0.029,0.294,-0.295),V3(0.415,0.141,0.044),rgb(0x295259))
            box(V3(-0.029,0.233,-0.323),V3(0.382,0.042,0.015),orange,.paint)
            box(V3(-0.092,0.286,-0.324),V3(0.121,0.046,0.026),sneaker)
        }
        t = .identity
    }
}
