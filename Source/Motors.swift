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
        if let asset=ArtLibrary.shared?[model.asset,detail] {
            let tint=ArtPaint(paint:rgb(color)*(hp<30 ? 0.78:1),car:true,lights:lights,stop:stop,clock:time)
            bodywork(model,asset,rig,tint,detail)
            return
        }
        let root=rig.shell
        t=root
        let hero=detail==0,near=detail<=1
        let tint=rgb(color)
        let x=model.width*0.5,z=model.length*0.5,h=model.height
        let compact=model == .hatch || model == .rally
        let long=model == .van || model == .truck
        let sporty=model == .coupe || model == .classic
        let classic=model == .classic,police=model == .patrol
        let rubber=rgb(0x191b21),dark=rgb(0x111c26),silver=rgb(0xbec9c9),rim=rgb(0x65747c)
        let cream=rgb(0xf0e6c7)
        let black=rgb(0x242934)
        let glass=rgb(0x214053)
        let beltY:Float=long ? 1.21:classic ? 0.88:max(0.77,h*0.595)
        let wheel:Float=model == .truck ? 0.515:long ? 0.398:model == .rally ? 0.367:0.337
        let sideY:Float=long ? 0.44:0.27
        let wheelZ=z*(model == .truck ? 0.67:long ? 0.64:0.625)
        let rear:Float=compact ? -z*0.93:classic ? -z*0.67:-z*0.69
        let front:Float=classic ? z*0.34:compact ? z*0.54:z*0.51
        let roofF:Float=classic ? z*0.08:sporty ? z*0.105:z*0.212
        let roofR:Float=compact ? -z*0.806:sporty ? -z*0.307:-z*0.42
        let archColor=model == .rally || long ? rubber:tint*0.96
        let paint=hp<30 ? tint*0.78:tint
        if !near {
            box(V3(0,beltY*0.65,0),V3(2*x,beltY*0.88,2*z),tint,.auto)
            if long {box(V3(0,(h+beltY)*0.5,-z*0.29),V3(2*x,h-beltY,z*1.42),cream)}
            else {box(V3(0,(h+beltY)*0.5,(front+rear)*0.5),V3(x*1.72,h-beltY,(front-rear)*0.81),glass,.window)}
            for s:Float in [-1,1] {
                box(V3(s*x*0.62,0.65,-z),V3(0.44,0.18,0.07),rgb(0xe53325),.tail)
                box(V3(s*x*0.62,0.65,z),V3(0.44,0.18,0.07),cream,lights ? .lamp:.mark)
                for u:Float in [-1,1] {box(V3(s*x*0.92,wheel,wheelZ*u),V3(0.24,2*wheel,1.83*wheel),rubber,.rubber)}
            }
            t = .identity;return
        }
        box(V3(0,sideY+0.06,0),V3(x*1.77,0.23,z*1.76),rubber,.rubber)
        let low=BodyRing(x*0.91,sideY,-z+0.12,z-0.13,0.2)
        let lower=BodyRing(x*0.986,sideY+0.16,-z,z,0.135)
        let middle=BodyRing(x,beltY-0.14,-z+0.027,z-0.031,0.155)
        let top=BodyRing(x*0.93,beltY,-z+0.126,z-0.23,0.168)
        belt(low,lower,classic ? silver:black,classic ? .metal:.trim)
        belt(lower,middle,paint,.auto)
        belt(middle,top,paint,.auto,cap:true)
        if long {
            let cargo=model == .truck
            let finish:Float = cargo ? -z*0.02:z*0.21
            let truckPaint=cargo ? rgb(0xe4d6b8):paint
            box(V3(0,(h+0.68)/2,(-z+finish)/2),V3(x*1.97,h-0.68,z+finish),truckPaint,.auto)
            box(V3(0,h-0.018,(-z+finish)/2),V3(x*1.934,0.096,z+finish-0.05),cream,.trim)
            let cab=BodyRing(x*0.95,beltY,finish-0.01,z-0.29,0.13)
            let cabHeight=cargo ? h*0.79:h*0.96
            let wind=BodyRing(x*0.89,cabHeight-0.09,finish,z*0.68,0.16)
            belt(cab,wind,glass,.window)
            belt(wind,BodyRing(x*0.86,cabHeight,finish,z*0.656),paint,.auto,cap:true)
            for s:Float in [-1,1] {
                let centre=V3(s*x*0.49,(h+0.78)/2,-z-0.031)
                box(centre,V3(x*0.91,h-0.83,0.076),rim,.metal)
                box(centre-V3(0,0,0.047),V3(x*0.85,h-0.94,0.045),truckPaint,.auto)
                box(V3(s*x*0.18,1.15,-z-0.107),V3(0.18,0.07,0.062),dark)
                box(V3(s*x*0.99,h*0.63,-z*0.44),V3(0.043,0.39,z*0.94),rgb(0xf49d33),.paint)
                beam(V3(s*x*0.92,beltY,z*0.86),V3(s*x*0.84,cabHeight,z*0.69),0.104,paint,.auto)
            }
            label(cargo ? "ATLAS":"COAST",V3(0,h-0.42,-z-0.14),V2(1.54,0.31),0x294449,0,back:true)
        } else {
            let a=BodyRing(x*0.926,beltY+0.018,rear,front,0.11)
            let b=BodyRing(x*0.76,h-0.122,roofR,roofF,0.115)
            belt(a,b,glass,.window)
            let roofColor=model == .hatch || model == .rally ? dark:classic ? cream:paint
            belt(b,BodyRing(x*0.705,h-0.025,roofR+0.07,roofF-0.07,0.142),roofColor,.auto,cap:true)
            for side:Float in [-1,1] {
                let p0=V3(side*x*0.859,beltY,rear+0.05)
                let p1=V3(side*x*0.69,h-0.08,roofR+0.028)
                beam(p0,p1,compact ? 0.155:0.196,paint,.auto)
                beam(V3(side*x*0.836,beltY-0.04,front-0.012),V3(side*x*0.69,h-0.084,roofF-0.019),0.105,paint,.auto)
                beam(V3(side*x*0.936,beltY,roofR*0.3),V3(side*x*0.757,h-0.098,roofR*0.262),0.109,dark)
                if hero {
                    beam(V3(side*x*0.94,beltY+0.026,rear+0.106),V3(side*x*0.94,beltY+0.026,front-0.11),0.047,classic ? silver:rubber,.trim)
                    box(V3(side*x*1.005,beltY-0.176,-0.23),V3(0.03,0.063,0.25),classic ? silver:dark,.metal)
                    box(V3(side*x*0.974,sideY+0.137,0),V3(0.123,0.106,z*0.94),dark,.trim)
                }
                if police {
                    for j in 0...4 {
                        for row in 0...1 {
                            let zPos=Float(j-2)*0.58
                            let c=(j+row)%2==0 ? rgb(0xe5ef40):rgb(0x1951a2)
                            box(V3(side*(x+0.008),0.54+Float(row)*0.21,zPos),V3(0.04,0.208,0.572),c,.paint)
                        }
                    }
                }
            }
            if hero {
                let base=V3(0,beltY+0.08,rear-0.013)
                let end=V3(0,h-0.157,roofR-0.02)
                for k in 0..<5 {
                    let at=lerp(base,end,Float(k+1)*0.15)
                    box(at,V3(1.15,0.009,0.018),rim*0.57,.trim)
                }
                beam(base,base+V3(0.45,0.16,0.036),0.026,black)
                box(V3(0,h-0.148,roofR-0.013),V3(0.53,0.063,0.09),stop ? rgb(0xff3326):rgb(0x9a181a),stop ? .tail:.auto)
            }
            if compact || model == .coupe {
                let lift:Float=compact ? h-0.036:beltY+0.12
                let z0:Float=compact ? roofR-0.072:-z+0.176
                box(V3(0,lift,z0),V3(x*1.68,0.08,0.31),dark,.auto)
                for s:Float in [-1,1] {box(V3(s*x*0.56,lift-0.086,z0),V3(0.073,0.16,0.14),dark,.trim)}
            }
            if model == .rally || model == .hatch {
                let stripe=model == .rally ? rgb(0xffc730):cream
                for v:Float in [-0.123,0.123] {
                    box(V3(v,beltY+0.012,(front+z-0.24)/2),V3(0.155,0.019,z-front-0.232),stripe,.paint)
                    box(V3(v,h-0.018,(roofR+roofF)/2),V3(0.155,0.018,roofF-roofR-0.135),stripe,.paint)
                    box(V3(v,0.643,-z+0.012),V3(0.15,0.37,0.034),stripe,.paint)
                }
            }
        }
        if police || model == .taxi {
            box(V3(0,h+0.049,0),V3(1.38,0.119,0.33),black,.rubber)
            if police {
                for s:Float in [-1,1] {
                    let on=sin(time*19)*s>0
                    box(V3(0.43*s,h+0.156,0),V3(0.54,0.162,0.29),on ? rgb(0x3282ff):rgb(0x183585),on ? .police:.auto)
                }
                label("POLICE",V3(0,0.718,-z-0.046),V2(0.96,0.189),0x183ca1,0,back:true)
            } else {
                box(V3(0,h+0.17,0),V3(0.94,0.25,0.28),rgb(0xffc456),.lamp)
                label("TAXI",V3(0,h+0.17,-0.162),V2(0.72,0.19),0x16343e,0,back:true)
            }
        }
        let rearY:Float=long ? 0.975:beltY-0.236
        let bumper=classic ? silver:dark
        box(V3(0,sideY+0.159,-z),V3(x*1.83,0.154,0.102),bumper,.trim)
        box(V3(0,sideY+0.137,z),V3(x*1.79,0.16,0.099),bumper,.trim)
        box(V3(0,rearY,-z-0.038),V3(1.71*x,0.232,0.075),rubber,.trim)
        box(V3(0,rearY+0.002,z-0.003),V3(0.77*x,0.218,0.094),rubber,.rubber)
        let plateH:Float=long ? 0.62:rearY-0.126
        box(V3(0,plateH,-z-0.09),V3(0.633,0.181,0.044),dark,.trim)
        box(V3(0,plateH,-z-0.118),V3(0.595,0.142,0.021),rgb(0xffc338),.mark)
        box(V3(0,plateH,z+0.057),V3(0.556,0.133,0.024),cream,.mark)
        if hero {
            let tag=["BT 06 TOP","MR 52 SKY","KM 83 VAN","NH 19 RX","TX 67 CAB","KR 71 SUN","BL 06 LUE","TR 52 UK"][model.rawValue]
            label(tag,V3(0,plateH,-z-0.135),V2(0.529,0.115),0x141919,0,back:true)
            for i in 0..<8 {box(V3(Float(i-4)*0.096,rearY,z+0.052),V3(0.031,0.206,0.033),rim,.metal)}
            box(V3(0,beltY-0.124,-z-0.05),V3(0.119,0.063,0.038),silver,.metal)
        }
        for side:Float in [-1,1] {
            let tail=V3(side*x*0.66,rearY+0.009,-z-0.084)
            let frontLight=V3(side*x*0.615,rearY+0.018,z+0.012)
            let rearColor=stop ? rgb(0xff2b1c):rgb(0xbf1f20)
            box(tail,V3(x*0.441,0.167,0.05),rearColor,stop || lights ? .tail:.auto)
            box(tail+V3(0.136*side,0.027,-0.027),V3(0.094,0.09,0.017),rgb(0xf99227),.auto)
            box(frontLight,V3(0.432,0.17,0.063),cream,lights ? .lamp:.mark)
            if hero {
                box(tail+V3(-0.125*side,-0.03,-0.03),V3(0.084,0.055,0.033),cream,.mark)
                box(V3(side*x*0.713,sideY+0.117,-z-0.061),V3(0.204,0.044,0.025),rearColor,.tail)
                let center=V3(side*0.626,sideY+0.031,-z+0.008)
                t=root.moved(center,0,pi/2)
                cylinder(.zero,0.088,0.156,rim,10,.metal)
                cylinder(V3(0,-0.085,0),0.066,0.017,rubber,10,.rubber)
                t=root
            }
            let mirror=V3(side*(x+0.092),beltY+0.117,long ? z*0.565:front-0.254)
            beam(mirror-V3(side*0.19,0.125,0),mirror,0.049,dark)
            box(mirror,V3(0.232,0.132,0.134),paint,.auto)
            if hero {box(mirror-V3(0,0,0.078),V3(0.19,0.092,0.032),silver,.window)}
            for end:Float in [-1,1] {
                let hub=V3(side*(x-0.088),wheel,wheelZ*end)
                if hero {
                    for k in 0..<9 {
                        let a=pi*Float(k)/9,b=pi*Float(k+1)/9
                        let radius=wheel+0.049
                        let pa=V3(side*0.074,sin(a)*radius,cos(a)*radius)
                        let pb=V3(side*0.074,sin(b)*radius,cos(b)*radius)
                        beam(hub+pa,hub+pb,0.118,archColor,.trim,0.083)
                    }
                }
                t=root.moved(hub,end>0 ? steer*0.39:0)
                let n=hero ? 18:9
                axle(.zero,wheel,0.265,rubber,n,.rubber)
                axle(V3(side*0.139,0,0),wheel*0.687,0.035,classic ? silver:rim,n,.metal)
                axle(V3(side*0.164,0,0),wheel*0.56,0.027,dark,n,.trim)
                if hero {
                    for k in 0..<6 {
                        let a=Float(k)*tau/6+spin
                        beam(V3(side*0.186,0,0),V3(side*0.186,sin(a)*wheel*0.622,cos(a)*wheel*0.622),0.056,silver,.metal)
                    }
                    axle(V3(side*0.196,0,0),wheel*0.205,0.045,silver,10,.metal)
                }
                t=root
            }
        }
        t = .identity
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
