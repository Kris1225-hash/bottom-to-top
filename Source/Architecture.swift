import Foundation
import simd

extension Mesh {
    func decorate(_ lot:Lot) {
        var rng=RNG(lot.seed)
        let size=lot.size
        let width=size.x,height=size.y,depth=size.z
        let x=width*0.5,z=depth*0.5
        let kind=lot.kind
        let root=Basis(v3(lot.p,lot.height),lot.yaw)
        if frontage(lot,root) || coastalBuilding(lot,root) || roadsideBuilding(lot,root) {return}
        t=root
        let slate=rgb(0x364653),cream=rgb(0xf1e3c9),white=rgb(0xf8f0da),trim=rgb(0x293942)
        let dark=rgb(0x182933),rust=rgb(0xbd4e2f),metal=rgb(0x68777c)
        let stone=rgb(0x928b78),red=rgb(0xce3d28),wood=rgb(0x6f4930)
        let blue=rgb(0x2d6676),yellow=rgb(0xf7ad33)
        let palette=[0xd6b98b,0xebe3cb,0xe8caac,0xb56851,0xa6553a,0xdabfa0,0xf9eacc,0x7faca3,0xc19e7f,0xdbcdae]
        let paint=rgb(rng.pick(palette))
        let close=lod==0
        let mid=lod<2
        let n=close ? 16:8
        switch kind {
        case .oak,.tree,.pine:
            let pine=kind == .pine
            let crownColor=pine ? rgb(rng.pick([0x184039,0x265d46,0x396648,0x214b36])):rgb(rng.pick([0x537628,0x739438,0x7f9c42,0x97ad3d,0x527829,0x375f38]))
            cylinder(V3(0,height*0.21,0),height*0.034,height*0.68,wood,6,.matte,top:height*0.019)
            if pine {
                for j in 0..<(mid ? 3:1) {
                    let i=Float(j)
                    let r=x*(1-i*0.19)
                    cylinder(V3(0,height*(0.43+i*0.17),0),r,height*(0.66-i*0.061),crownColor*(0.91+i*0.09),7,.leaf,top:0)
                }
            } else {
                crown(V3(0,height*0.69,0),V3(x,height*0.4,z),crownColor,mid ? 7:5)
                if close {
                    for j in 0..<3 {
                        let a=Float(j)*tau/3
                        let p=V3(x*sin(a)*0.61,height*rng.range(0.52,0.73),z*cos(a)*0.61)
                        beam(V3(0,height*0.27,0),p,height*0.047,wood)
                        crown(p,V3(x*0.75,height*0.23,z*0.66),crownColor*rng.range(0.78,1.17),6)
                    }
                }
            }
        case .cottage,.pub,.croft,.chapel,.shed,.station:
            let pub=kind == .pub || kind == .station
            let chapel=kind == .chapel
            let wall=chapel ? stone:kind == .croft ? cream:kind == .station ? rgb(0xbdd4cb):paint
            let roofHeight=min(height*0.57,depth*0.38)
            let roofTint=rng.chance(0.27) ? rgb(0x994b37):slate*rng.range(0.8,1.23)
            box(V3(0,height*0.5-0.76,0),V3(width,height+1.52,depth),wall,chapel ? .stone:.matte,base:false)
            box(V3(0,0.12,0),V3(width+0.18,0.87,depth+0.18),stone,.stone,base:false)
            gable(width,depth,height,roofHeight,wall,roofTint)
            if chapel {
                box(V3(-x+2.2,height*0.8,0),V3(5.1,height*1.79,6.3),stone,.stone)
                cylinder(V3(-x+2.2,height*2.31,0),4.5,height*1.33,slate,4,.roof,top:0)
                box(V3(-x+2.2,height*3,0),V3(0.13,2.2,0.13),metal)
                box(V3(-x+2.2,height*3.03,0),V3(1.1,0.13,0.13),metal)
            }
            if !mid {break}
            if !chapel {
                let c=V3(x*0.61,height+roofHeight*0.88,-z*0.28)
                box(c,V3(1.15,roofHeight*0.93,0.84),rust,.stone)
                box(c+up*(roofHeight*0.49),V3(1.36,0.22,1.03),stone)
                for u:Float in [-0.29,0.29] {cylinder(c+V3(u,roofHeight*0.5+0.27,0),0.18,0.62,rust,7)}
            }
            let count=max(2,Int(width/2.91))
            let floors=chapel ? 1:max(1,Int((height+0.84)/2.84))
            let doorTint=rgb(rng.pick([0x934533,0x234955,0x486b53,0x184458,0x1f3536]))
            let signColor=pub ? (kind == .pub ? rgb(0x16443d):rgb(0x9a442e)):slate
            for level in 0..<floors {
                let h=height/Float(floors)
                for i in 0..<count {
                    let px=(Float(i)+0.5)*width/Float(count)-x
                    let py=h*Float(level)+h*0.55
                    let wz=z+0.055
                    if i==count/2 && level==0 {
                        box(V3(px,1.16,wz),V3(1.68,2.48,0.2),cream)
                        box(V3(px,1.09,wz+0.12),V3(1.34,2.3,0.08),doorTint)
                        box(V3(px,1.64,wz+0.174),V3(0.88,0.76,0.045),blue,.window)
                        box(V3(px+0.47,1.04,wz+0.213),V3(0.12,0.19,0.09),yellow,.metal)
                        box(V3(px,0.12,wz+0.3),V3(1.9,0.24,0.63),stone,.stone)
                        continue
                    }
                    let ww:Float=pub && level==0 ? 2:1.39
                    let wh:Float=chapel ? h*0.63:min(1.65,h*0.52)
                    box(V3(px,py,wz),V3(ww+0.26,wh+0.26,0.14),chapel ? trim:white)
                    box(V3(px,py,wz+0.078),V3(ww,wh,0.06),blue,.window)
                    if close {
                        box(V3(px,py,wz+0.13),V3(0.073,wh,0.05),white)
                        box(V3(px,py+0.06,wz+0.13),V3(ww,0.069,0.05),white)
                        box(V3(px,py-wh/2-0.1,wz+0.15),V3(ww+0.43,0.13,0.31),cream)
                        if level==0 && rng.chance(0.52) {
                            box(V3(px,py-wh/2-0.07,wz+0.33),V3(ww+0.23,0.26,0.34),wood)
                            for flower in 0..<5 {
                                let shift=Float(flower-2)*ww*0.18
                                crown(V3(px+shift,py-wh/2+0.14,wz+0.36),V3(0.18,0.18,0.14),flower%2==0 ? red:yellow,4,.leaf)
                            }
                        }
                    }
                }
            }
            if !lot.sign.isEmpty {
                let y=min(height-0.3,3.24)
                box(V3(0,y,z+0.18),V3(width*0.92,1.14,0.24),signColor,.sign)
                box(V3(0,y+0.61,z+0.15),V3(width*0.96,0.14,0.46),dark)
                label(lot.sign,V3(0,y,z+0.31),V2(width*0.83,0.77),0xffe3ad)
                if close && pub {
                    for i in 0..<16 {
                        let dx=width*0.87/16,px=(Float(i)-7.5)*dx
                        t=root.moved(V3(px,y-0.72,z+0.77),0,-0.24)
                        let tint=i%2==0 ? cream:signColor
                        box(.zero,V3(dx,0.086,1.18),tint)
                        box(V3(0,-0.11,0.56),V3(dx,0.26,0.08),tint)
                    }
                    t=root
                }
            }
            if close {
                for side:Float in [-1,1] {
                    box(V3(x*side,2.25,0),V3(0.14,1.52,1.55),trim,.window)
                    box(V3((x+0.079)*side,2.25,0),V3(0.036,1.52,0.095),cream)
                    box(V3((x+0.08)*side,2.25,0),V3(0.036,0.1,1.55),cream)
                }
                box(V3(0,height*0.58,-z-0.04),V3(width*0.8,1.52,0.1),blue,.office)
            }
        case .office,.city,.works,.mill,.warehouse,.garage:
            let modern=kind == .office || kind == .city
            let facade=modern ? rgb(rng.pick([0x829594,0x5d7f83,0x6b8b9b,0xa79084,0x6c707a,0xa8b2a9])):rgb(rng.pick([0x93533b,0xae694e,0x835341,0x99938a]))
            let glass=kind == .office
            box(V3(0,height*0.5-0.66,0),V3(width,height+1.32,depth),facade,modern ? .office:.stone,base:false)
            box(V3(0,height,0),V3(width+0.38,0.56,depth+0.38),modern ? cream:trim,.metal)
            box(V3(0,height+0.61,0),V3(width*0.54,1.15,depth*0.42),slate,.metal)
            if !mid {break}
            if modern || kind == .mill {
                let floors=max(1,Int(height/3.55))
                let floorH=height/Float(floors)
                for j in 0..<floors {
                    let y=(Float(j)+0.5)*floorH
                    let col=modern ? (glass ? cream:trim):rust
                    box(V3(0,y+floorH*0.42,0),V3(width+0.27,glass ? 0.2:0.66,depth+0.27),col)
                    if !modern {
                        for s:Float in [-1,1] {
                            box(V3(0,y,z*s),V3(width-1.54,floorH*0.57,0.12),slate,.office)
                        }
                    }
                }
                let cnt=min(10,max(2,Int(width/4.2)))
                for i in 0...cnt {
                    let px=mix(-x,x,Float(i)/Float(cnt))
                    box(V3(px,height*0.5,z+0.1),V3(glass ? 0.24:0.44,height,0.27),glass ? slate:paint)
                }
                box(V3(0,1.27,z+0.1),V3(width*0.81,2.56,0.26),dark,.window)
                box(V3(0,2.82,z+0.69),V3(width*0.86,0.19,1.59),trim,.metal)
            } else {
                let count=max(1,Int(width/5.6))
                for i in 0..<count {
                    let px=(Float(i)+0.5)*width/Float(count)-x
                    let gap=width/Float(count)*0.82
                    box(V3(px,1.69,z+0.115),V3(gap,3.55,0.22),kind == .garage ? rgb(0x2a6469):metal,.metal)
                    if close {
                        for k in 1...7 {box(V3(px,Float(k)*0.41,z+0.24),V3(gap,0.06,0.042),trim)}
                        box(V3(px,2.4,z+0.26),V3(gap*0.83,0.55,0.052),dark,.window)
                    }
                }
                if kind != .garage {gable(width,depth,height,2,paint,metal)}
            }
            if !lot.sign.isEmpty {
                let y=kind == .garage ? height-0.42:3.9
                let tint=kind == .garage ? rgb(0xf3b042):modern ? trim:rust
                box(V3(0,y,z+0.25),V3(width*0.88,1.35,0.34),tint,.sign)
                label(lot.sign,V3(0,y,z+0.43),V2(width*0.78,0.97),kind == .garage ? 0x153339:0xfff6e2)
            }
            if close && height>14 {
                for j in 0..<4 {
                    let p=V3(Float(j)*2-3,height+1.29,0)
                    box(p,V3(1.4,1.36,1.5),metal,.metal)
                    cylinder(p+up*0.78,0.47,0.13,trim,8)
                }
            }
        case .lighthouse:
            cylinder(V3(0,height*0.38,0),x,height*0.81,white,n,.stone,top:x*0.69)
            for i in 0..<2 {
                let y=height*(0.25+Float(i)*0.29)
                let r=x*(0.995-y/height*0.375)
                cylinder(V3(0,y,0),r+0.15,height*0.115,red,n,.matte,top:r+0.03)
            }
            let deck=height*0.785
            cylinder(V3(0,deck,0),x*0.98,0.54,trim,n,.metal)
            cylinder(V3(0,deck+1.92,0),x*0.57,3.4,blue,n,.window)
            cylinder(V3(0,deck+2.21,0),x*0.58,1.73,rgb(0xffce64),n,.lamp)
            cylinder(V3(0,deck+3.81,0),x*0.76,0.42,red,n)
            cylinder(V3(0,deck+4.64,0),x*0.79,1.34,red,n,.roof,top:0.48)
            cylinder(V3(0,deck+5.68,0),0.11,1.66,trim,6)
            for i in 0..<12 {
                let a=Float(i)*tau/12
                let u=dir(a),v=dir(a+tau/12)
                let s=v3(u*(x*0.92),deck+1.3),e=v3(v*(x*0.92),deck+1.3)
                beam(s,s-up*1.2,0.08,trim)
                beam(s,e,0.11,trim)
                if i%2==0 {beam(v3(u*x*0.59,deck),v3(u*x*0.59,deck+3.72),0.14,trim)}
            }
            for j in 0..<4 {
                let dy=Float(j)*3.7
                box(V3(0,1.5+dy,x-0.38*Float(j)),V3(j==0 ? 1.83:0.91,j==0 ? 3:1.26,0.23),trim,.window)
            }
        case .windmill:
            cylinder(V3(0,height*0.5,0),1.82,height,cream,10,.metal,top:0.86)
            box(V3(0,height,0),V3(3.5,3.2,6),white,.metal)
            for i in 0..<3 {
                t=root.moved(V3(0,height,3.35),0,0,Float(i)*tau/3+Float(lot.seed%11)*0.2)
                let len=height*0.42
                beam(.zero,V3(0,len,0),1.03,cream,.metal,0.63)
                box(V3(0,len*0.93,0),V3(1.06,len*0.069,0.67),red)
            }
        case .tower,.pylon,.crane:
            let tint=kind == .crane ? yellow:red
            let width:Float=kind == .crane ? 3.45:2.31
            let sections=max(3,Int(height/4.6))
            for j in 0..<sections {
                let y=Float(j)*height/Float(sections),h=height/Float(sections)
                for k in 0..<4 {
                    t=root.moved(V3(0,y,0),Float(k)*pi/2)
                    let x=width*0.5
                    let c=j%2==0 || kind == .crane ? tint:white
                    beam(V3(-x,0,x),V3(-x,h,x),0.21,c,.metal)
                    beam(V3(-x,0,x),V3(x,h,x),0.13,c,.metal)
                    if mid {beam(V3(-x,0,x),V3(x,0,x),0.15,c,.metal)}
                }
            }
            t=root
            if kind == .crane {
                box(V3(10,height,0),V3(44,1.38,1.78),yellow,.metal)
                box(V3(-9,height-0.9,0),V3(5.3,2.3,3.2),stone)
                box(V3(2,height-1.43,0),V3(3.34,2.6,2.9),blue,.window)
                beam(V3(25,height,0),V3(25,height*0.44,0),0.11,trim)
            } else {
                cylinder(V3(0,height+1.7,0),0.15,4.7,white,6)
                cylinder(V3(0,height+4.1,0),0.35,0.54,red,7,.tail)
            }
        default:
            accessory(lot,root,&rng)
        }
        t = .identity
    }
    func gable(_ width:Float,_ depth:Float,_ y:Float,_ h:Float,_ wall:V3,_ roof:V3) {
        let x=width*0.5,z=depth*0.5
        for s:Float in [-1,1] {
            let u=t.at(V3(s*x,y,-z)),v=t.at(V3(s*x,y,z)),w=t.at(V3(s*x,y+h,0))
            tri(u,v,w,wall,normal:t.x*s)
            let a=t.at(V3(0,y-0.14,s*(z+0.3))),b=t.at(V3(0,y+h+0.13,0))
            let pitch=unit(b-a),n=unit(cross(t.x,pitch))*s
            block((a+b)*0.5,t.x*(x+0.32),n*0.13,pitch*distance(a,b)*0.5,roof,.roof)
        }
        box(V3(0,y+h,0),V3(width+0.68,0.29,0.34),roof*0.81,.roof)
    }
}

extension Mesh {
    func accessory(_ lot:Lot,_ root:Basis,_ rng:inout RNG) {
        let size=lot.size,x=size.x/2,z=size.z/2,h=size.y
        let cream=rgb(0xebe2c4),trim=rgb(0x263842),metal=rgb(0x667a7c),stone=rgb(0x858578),red=rgb(0xd33a2d)
        let n=lod==0 ? 14:8
        switch lot.kind {
        case .dish:
            cylinder(V3(0,h*0.34,0),0.5,h*0.8,metal,8,.metal)
            t=root.moved(V3(0,h*0.7,0),0,1.08)
            cylinder(.zero,0.69,1.33,cream,n,.metal,top:x)
            cylinder(V3(0,0.68,0),x,0.1,rgb(0xb6c5bc),n,.metal)
            for a:Float in [0,2.09,4.18] {beam(v3(dir(a)*x*0.93,0.7),V3(0,3.3,0),0.12,trim)}
            cylinder(V3(0,3.18,0),0.46,0.59,red,6,.tail)
        case .silo:
            let tower=h>40
            let tint=tower ? rgb(0x989389):rgb(0xb0b8b0)
            cylinder(V3(0,h*0.3,0),x,h*0.66,tint,n,.stone,top:x*(tower ? 0.7:1))
            cylinder(V3(0,h*0.79,0),x*(tower ? 0.7:1),h*0.38,tint,n,.stone,top:x*(tower ? 0.81:1))
            cylinder(V3(0,h,0),x*(tower ? 0.823:1.06),0.9,metal,n,.metal)
            if tower {cylinder(V3(0,h+0.5,0),x*0.775,0.28,trim,n)}
            else {cylinder(V3(0,h+1.73,0),x,3.54,metal,n,.metal,top:0.24)}
        case .stone,.rock:
            if h<7 {box(V3(0,h*0.46,0),size,stone*rng.range(0.88,1.15),.stone)}
            else {crown(V3(0,h*0.27,0),size*0.58,stone,7,.stone)}
        case .arch:box(.zero,size,stone,.stone)
        case .chimney:
            cylinder(V3(0,h*0.47,0),x,h*1.06,rgb(0xa1583e),n,.stone,top:x*0.57)
            cylinder(V3(0,h*0.93,0),x*0.67,0.6,trim,n,.stone)
            cylinder(V3(0,h,0),x*0.67,0.83,rgb(0x834637),n,.stone)
        case .castle,.keepTower:
            box(V3(0,h*0.31,0),V3(size.x,h*0.82,size.z),stone,.stone)
            for a:Float in [-1,1] {for b:Float in [-1,1] {
                let p=V3(a*x*0.83,0,b*z*0.87)
                let r=min(x,z)*0.25
                cylinder(p+up*(h*0.5),r,h*1.05,stone*1.09,10,.stone)
                cylinder(p+up*h,r*1.18,1.7,stone,10,.stone)
                if lot.kind == .keepTower {cylinder(p+up*(h*1.13),r*1.4,h*0.3,trim,8,.roof,top:0)}
                for i in 0..<8 {box(p+v3(dir(Float(i)*tau/8)*r*0.92,h+1.09),V3(r*0.45,1.45,r*0.45),stone*1.05)}
            }}
            for i in 0..<11 {
                let dx=x*Float(i-5)*0.18
                box(V3(dx,h*0.73,z),V3(x*0.092,1.67,1.32),stone)
                box(V3(dx,h*0.48,z),V3(x*0.052,2.24,0.31),trim,.window)
            }
            box(V3(0,2.3,z),V3(3.9,5.86,0.31),trim)
        case .stadium:
            let r=min(x,z)
            cylinder(V3(0,h*0.43,0),r,h,trim,24,.office,top:r*1.1)
            cylinder(V3(0,h,0),r*1.21,2.64,cream,24,.metal,top:r*1.17)
            for i in 0..<22 {
                let a=Float(i)*tau/22
                beam(v3(dir(a)*r,-2),v3(dir(a)*r*1.18,h),1.23,cream)
            }
            label(lot.sign,V3(0,h,r*1.2),V2(28,2))
        case .phone:
            box(V3(0,h*0.5,0),size,red)
            box(V3(0,h*0.51,0),V3(size.x*0.84,h*0.71,size.z+0.07),trim,.window)
            box(V3(0,h*0.51,0),V3(size.x+0.06,h*0.71,size.z*0.81),trim,.window)
            for i in 1..<7 {box(V3(0,Float(i)*0.31+0.15,0),V3(size.x+0.08,0.036,size.z+0.082),red)}
            box(V3(0,h,0),V3(size.x+0.16,0.29,size.z+0.14),red)
            box(V3(0,h-0.16,0),V3(size.x*0.88,0.21,size.z+0.09),cream,.lamp)
        case .sculpture:
            box(V3(0,0.96,0.15),V3(0.88,0.92,1.84),stone,.stone)
            for a:Float in [-1,1] {for b:Float in [-1,1] {
                box(V3(0.29*a,0.4,0.68*b),V3(0.21,0.98,0.22),stone,.stone)
            }}
            box(V3(0,1.32,1.11),V3(0.59,0.66,0.69),stone,.stone)
            for a:Float in [-1,1] {beam(V3(a*0.2,1.42,1.14),V3(a*0.56,1.66,1.21),0.11,cream)}
        case .monument:
            box(V3(0,h/2,0),V3(0.21,h,0.21),cream)
            box(V3(0,h*0.78,0),V3(3.3,0.58,0.19),trim)
            label(lot.sign,V3(0,h*0.78,0.108),V2(3.09,0.42))
            label(lot.sign,V3(0,h*0.78,-0.108),V2(3.09,0.42),back:true)
        case .pier:
            box(.zero,size,rgb(0x7f6445))
            for i in -4...4 {for s:Float in [-1,1] {cylinder(V3(x*s,-2.28,Float(i)*z/4),0.42,7,trim,7)}}
        default:box(V3(0,h*0.5,0),size,cream)
        }
        t=root
    }
}
