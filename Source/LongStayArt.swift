import Foundation
import simd

/// Clip the existing terrain at the quay's actual wet face. This retains
/// the unmodified triangle planes on the dry side at all stream LODs.
enum LongStayTerrain {
    static let shape=LongStay.basin.shape
    private static let extent=abs(shape.r)*shape.half.x+abs(right(shape.r))*shape.half.y
    private static let min=shape.p-extent,max=shape.p+extent
    static func crosses(_ tile:Tile)->Bool {
        let lo=tile.lo,hi=lo+Tile.side
        return all(hi .>= min) && all(lo .<= max)
    }

    static func replace(_ a:TerrainPoint,_ b:TerrainPoint,_ c:TerrainPoint,_ d:TerrainPoint,
                        in mesh:Mesh)->Bool {
        if any(xz(c.p) .< min) || any(xz(a.p) .> max) {return false}
        cut([a,b,c],in:mesh);cut([a,c,d],in:mesh)
        return true
    }

    static func replaceSkirt(_ a:TerrainPoint,_ b:TerrainPoint,in mesh:Mesh)->Bool {
        let start=LongStay.local(xz(a.p)),delta=LongStay.local(xz(b.p))-start
        let box=LongStay.basin
        var enter:Float=0,leave:Float=1
        for i in 0...1 {
            if abs(delta[i])<0.00001 {
                if start[i]<box.low[i] || start[i]>box.high[i] {return false}
            } else {
                let u=(box.low[i]-start[i])/delta[i],v=(box.high[i]-start[i])/delta[i]
                enter=Swift.max(enter,Swift.min(u,v));leave=Swift.min(leave,Swift.max(u,v))
            }
        }
        guard leave-enter>0.00001 else {return false}
        func skirt(_ u:Float,_ v:Float) {
            let p=lerp(a.p,b.p,u),q=lerp(a.p,b.p,v)
            let tint=(lerp(a.color,b.color,u)+lerp(a.color,b.color,v))*0.46
            mesh.quad(p,q,q-up*9,p-up*9,tint,.field,normal:up)
        }
        if enter>0.00001 {skirt(0,enter)}
        if leave<0.99999 {skirt(leave,1)}
        return true
    }

    private static func cut(_ triangle:[TerrainPoint],in mesh:Mesh) {
        let rect=LongStay.basin
        var inside=triangle
        for (axis,limit,sense) in [(0,rect.low.x,Float(1)),(0,rect.high.x,-1),
                                   (1,rect.low.y,1),(1,rect.high.y,-1)] {
            guard let last=inside.last,inside.count>=3 else {return}
            var next=[TerrainPoint](),outside=[TerrainPoint]()
            var prior=last
            var u=sense*(LongStay.local(xz(prior.p))[axis]-limit)
            for p in inside {
                let v=sense*(LongStay.local(xz(p.p))[axis]-limit)
                if (u<0) != (v<0) {
                    let t=u/(u-v)
                    let at=TerrainPoint(p:lerp(prior.p,p.p,t),color:lerp(prior.color,p.color,t))
                    next.append(at);outside.append(at)
                }
                if v<0 {outside.append(p)} else {next.append(p)}
                prior=p;u=v
            }
            if outside.count>=3 {
                let a=outside[0]
                for i in 1..<(outside.count-1) {
                    let b=outside[i],c=outside[i+1]
                    guard length_squared(cross(b.p-a.p,c.p-a.p))>0.0000001 else {continue}
                    mesh.facet(a.p,b.p,c.p,a.color,b.color,c.color,.field)
                }
            }
            inside=next
        }
    }
}

private enum MarinaColours {
    static let mortar=rgb(0x575149),iron=rgb(0x35443f),cap=rgb(0xaaa18c)
    static let cream=rgb(0xe9d9ae),lamp=rgb(0xffcf83),wood=rgb(0x765444)
    static let damp=rgb(0x51453a),brick=rgb(0x926252),trim=rgb(0x486157)
    static let enamel=rgb(0x17372e)
}

extension Mesh {
    private typealias S=LongStay
    private typealias C=MarinaColours

    func marinaBasin(_ lod:Int) {
        let before=t
        defer {t=before}
        t = .identity
        for item in S.hardscape {
            let s=item.slab
            let col=rgb(item.paint)
            quad(s.a,s.b,s.c,s.d,col,s.service ? .road:.flagstone)
            for (a,b) in [(s.a,s.b),(s.b,s.c),(s.c,s.d),(s.d,s.a)] {
                quad(a,a-up*0.28,b-up*0.28,b,col*0.69,.stone)
            }
        }
        t=Basis(v3(S.centre,S.paving),S.yaw)
        marinaCut(lod)
        marinaMarkings(lod)
        for rail in S.rails {marinaRail(rail,lod)}
        if lod<2 {
            let gate=t
            t=t.moved(V3(-14.402,0.045,S.boarding),0,0,-0.078)
            for i in -3...3 {
                box(V3(0,0,Float(i)*0.146),V3(1.108,0.049,0.139),C.wood,.matte)
            }
            for z:Float in [-0.499,0.499] {
                box(V3(0,0.023,z),V3(1.163,0.056,0.065),C.cream,.paint)
            }
            t=gate
        }
        if lod<2 {
            marinaFurniture(lod)
            if lod==0 {marinaPlanting()}
        }
    }

    private func marinaCut(_ lod:Int) {
        let r=S.basin,a=r.low,c=r.high
        let b=V2(a.x,c.y),d=V2(c.x,a.y)
        let water=S.water-S.paving,bottom=S.bed-S.paving
        func sheet(_ y:Float,_ mat:Paint,_ tint:V3) {
            panel(V3(a.x,y,a.y),V3(b.x,y,b.y),V3(c.x,y,c.y),V3(d.x,y,d.y),tint,mat)
        }
        sheet(bottom,.gravel,rgb(0x393e31))
        sheet(water,.canal,rgb(0x283b30))
        for (a,b) in [(a,b),(b,c),(c,d),(d,a)] {
            let along=unit(b-a),side=right(along)
            let base=water+0.2
            let n=max(1,Int(ceil(distance(a,b)/(lod==0 ? 1.08:4.8))))
            let length=distance(a,b)/Float(n)
            for j in 0..<n {
                let u=a+along*length*Float(j),v=u+along*length
                let colour=0.88+0.20*noise(V2(Float(j),a.x+a.y))
                panel(v3(v,bottom),v3(u,bottom),v3(u,base),v3(v,base),C.damp*colour,.redBrick)
                func top(_ p:V2,_ lift:Float)->V3 {v3(p,S.bankHeight(p.x)-S.paving+lift)}
                panel(v3(v,base),v3(u,base),top(u,-0.078),top(v,-0.078),C.brick*colour,.redBrick)
                let d:Float=lod==0 ? 0.008:0
                let p=u+along*d,q=v-along*d
                panel(top(p-side*0.21,0.012),top(q-side*0.21,0.012),top(q+side*0.088,0.012),
                      top(p+side*0.088,0.012),C.cap*colour,.graniteBlock)
                let hand=side*0.088
                panel(top(q+hand,-0.094),top(p+hand,-0.094),top(p+hand,0.012),top(q+hand,0.012),
                      C.cap*colour*0.86,.graniteBlock)
            }
        }
    }

    private func marinaMarkings(_ lod:Int) {
        let r=S.slot
        let ink=rgb(0xd8d2bd)
        func mark(_ a:V2,_ b:V2,_ width:Float) {
            let side=right(unit(b-a))*width*0.5
            panel(v3(a-side,0.008),v3(b-side,0.008),v3(b+side,0.008),v3(a+side,0.008),ink,.mark)
        }
        for x in [r.low.x,r.high.x] {
            for end:Float in [-1,1] {
                let z=end*r.high.y
                mark(V2(x,z-end*1.13),V2(x,z),0.105)
                mark(V2(x,z),V2(x-sign(x)*0.48,z),0.094)
            }
        }
        guard lod==0 else {return}
        for z:Float in [-1.45,1.45] {
            mark(V2(-7.58,z),V2(-3.66,z),0.08)
        }
    }

    private func marinaRail(_ rail:S.Rail,_ lod:Int) {
        let root=t
        let count=max(1,Int(ceil(distance(rail.a,rail.b)/(rail.chains ? 2.22:2.8))))
        let postY:Float=rail.chains ? 0.66:0.87
        func onBank(_ q:V2,_ h:Float)->V3 {v3(q,S.bankHeight(q.x)-S.paving+h)}
        func point(_ i:Int,_ y:Float)->V3 {
            onBank(lerp(rail.a,rail.b,Float(i)/Float(count)),y)
        }
        for i in 0...count {
            t=root.moved(point(i,0))
            if rail.chains {
                cylinder(V3(0,0.046,0),0.105,0.080,C.iron,6,.metal)
                cylinder(V3(0,0.348,0),0.076,0.68,C.iron,7,.metal,top:0.055)
                cylinder(V3(0,0.700,0),0.082,0.088,C.iron,7,.metal,top:0.053)
            } else {
                box(V3(0,postY*0.5,0),V3(0.098,postY,0.098),C.iron,.metal)
                box(V3(0,postY+0.019,0),V3(0.123,0.044,0.123),C.trim,.metal)
            }
        }
        t=root
        if rail.chains {
            for i in 0..<count {
                let a=point(i,postY),b=point(i+1,postY)
                let count=lod==0 ? 8:3
                var last=a
                for j in 1...count {
                    let u=Float(j)/Float(count)
                    let q=lerp(a,b,u)-up*(0.21*4*u*(1-u))
                    beam(last,q,0.030,C.iron,.metal)
                    last=q
                }
            }
        } else {
            for y:Float in [0.36,postY] {
                beam(point(0,y),point(count,y),0.054,C.iron,.metal)
            }
            if lod==0 {
                let ticks=max(1,Int(ceil(distance(rail.a,rail.b)/0.56)))
                for i in 1..<ticks {
                    let q=lerp(rail.a,rail.b,Float(i)/Float(ticks))
                    beam(onBank(q,0.31),onBank(q,0.885),0.030,C.iron,.metal)
                }
            }
        }
    }

    private func marinaFurniture(_ lod:Int) {
        let root=t
        for lamp in S.lamps {
            t=root.moved(v3(lamp))
            let sides=lod==0 ? 10:6
            cylinder(V3(0,0.10,0),0.098,0.20,C.iron,sides,.metal,top:0.066)
            cylinder(V3(0,1.12,0),0.054,2.05,C.iron,sides,.metal,top:0.036)
            cylinder(V3(0,1.99,0),0.071,0.078,C.trim,sides,.metal)
            cylinder(V3(0,2.283,0),0.118,0.27,C.lamp,6,.lamp,top:0.170)
            cylinder(V3(0,2.442,0),0.198,0.069,C.iron,6,.metal,top:0.173)
            cylinder(V3(0,2.510,0),0.164,0.080,C.iron,6,.metal,top:0.046)
            cylinder(V3(0,2.57,0),0.031,0.066,C.iron,7,.metal,top:0.012)
            lamps.append(t.at(V3(0,2.26,0)))
            if lod==0 {
                for u in ringTables[6].dropLast() {
                    beam(V3(u.x*0.124,2.143,u.y*0.124),V3(u.x*0.175,2.422,u.y*0.175),0.017,C.iron,.metal)
                }
            }
        }
        for seat in S.benches {
            t=root.moved(v3(seat),-pi/2)
            for x:Float in [-0.615,0.615] {
                box(V3(x,0.197,0.037),V3(0.084,0.40,0.53),C.iron,.metal)
                beam(V3(x,0.36,-0.23),V3(x,0.82,-0.30),0.070,C.iron,.metal)
            }
            for z:Float in [-0.21,-0.067,0.067,0.21] {
                box(V3(0,0.445,z),V3(1.60,0.046,0.117),C.wood,.matte)
            }
            for y:Float in [0.605,0.760] {
                box(V3(0,y,-0.267-(y-0.61)*0.24),V3(1.60,0.117,0.048),C.wood,.matte)
            }
        }
        t=root.moved(v3(S.bin))
        cylinder(V3(0,0.39,0),0.177,0.75,C.iron,10,.metal,top:0.184)
        cylinder(V3(0,0.773,0),0.192,0.043,C.trim,10,.metal,top:0.155)
        for q in S.bollards {
            t=root.moved(v3(q))
            cylinder(V3(0,0.350,0),0.088,0.7,C.iron,8,.metal,top:0.073)
            cylinder(V3(0,0.723,0),0.086,0.054,C.trim,8,.metal,top:0.055)
            cylinder(V3(0,0.63,0),0.076,0.076,C.cream,8,.mark)
        }
        for q in S.cleats {
            t=root.moved(v3(q))
            cylinder(V3(0,0.10,0),0.063,0.20,C.iron,8,.metal)
            beam(V3(0,0.205,-0.123),V3(0,0.205,0.123),0.081,C.iron,.metal)
        }
        t=root.moved(v3(S.board),pi/2)
        for x:Float in [-0.387,0.387] {box(V3(x,0.62,0),V3(0.062,1.25,0.079),C.iron,.metal)}
        box(V3(0,1.18,0.013),V3(1.03,0.49,0.103),C.cap,.metal)
        box(V3(0,1.18,0.072),V3(0.96,0.42,0.029),C.enamel,.paint)
        label("MARINA",V3(0,1.26,0.09),V2(0.79,0.103),0xefe1bf,0x17372e)
        label("LONG STAY",V3(0,1.11,0.09),V2(0.79,0.093),0xefe1bf,0x17372e)
        t=root
    }

    private func marinaPlanting() {
        let root=t
        var rng=RNG(17786)
        for (x,z) in [(-23.38,9.80),(-23.38,-9.15),(-19.4,13.58),(-20.43,-13.57)] as [(Float,Float)] {
            t=root.moved(V3(x,S.bankHeight(x)-S.paving,z))
            for _ in 0..<17 {
                let p=V3(rng.range(-0.25,0.25),0,rng.range(-0.31,0.31))
                let tip=p+V3(rng.range(-0.104,0.104),rng.range(0.23,0.62),rng.range(-0.116,0.116))
                let tint=mix(0.64,1.12,rng.f())
                beam(p,tip,0.010,rgb(0x777a4d)*tint,.grass,0.008)
                if rng.chance(0.41) {beam(tip-up*0.08,tip,0.024,rgb(0x684a35)*tint,.grass,0.021)}
            }
        }
        t=root
    }
}

extension LongStay {
    static func hull(_ clock:Float)->Basis {
        let u=sin(clock*0.878+0.333)
        return Basis(berth+up*(0.012*u),berthYaw,0.0021*sin(clock*0.639),0.0111*cos(clock*0.829-0.633))
    }
}

extension Mesh {
    func longStay(_ s:Run,_ eye:V3) {
        let dist=distance_squared(eye,LongStay.berth)
        guard dist<sq(240),let model=ArtLibrary.shared?["longstay",dist>sq(96) ? 2:dist>sq(33) ? 1:0] else {return}
        let old=t
        defer {t=old}
        let hull=LongStay.hull(s.clock)
        drawModel(model,hull,ArtPaint())
        if dist>sq(78) {return}
        for dir:Float in [-1,1] {
            t=hull.moved(V3(0.849*dir,1.348,-3.55),dir*pi/2,0.129)
            label("LONG STAY",.zero,V2(1.836,0.244),0x214537,0,highway:true)
            let post=dir>0 ? V3(0,1.246,7.28):V3(0.957,0.907,-6.75)
            let tie=v3(LongStay.at(-14.28,dir<0 ? -6.75:6.20),15.28)
            t = .identity
            let a=hull.at(post),b=dir>0 ? hull.at(V3(0.873,1.105,6.911)):a
            let colour=rgb(0xb49c70)
            if dir>0 {beam(a,b,0.026,colour,.matte)}
            var last=b
            for j in 1...8 {
                let x=Float(j)/8,step=lerp(b,tie,x)-up*(x*(1-x)*0.311)
                beam(last,step,0.024,colour,.matte)
                last=step
            }
            beam(tie,tie+V3(0,0.01,0.073),0.096,colour,.matte)
        }
    }
}

extension LongStay {
    /// The straight reaches and the two turning circles form a constant-speed
    /// swim lane. Offsets in the wake follow the arc instead of cutting it.
    static func lane(_ metres:Float,_ separation:Float=0)->(V3,Float) {
        let radius:Float=1.677,straight:Float=17.96,turn=pi*radius
        let circuit=2*(straight+turn)
        var run=metres.truncatingRemainder(dividingBy:circuit)
        if run<0 {run+=circuit}
        let sign:Float=run<straight+turn ? 1:-1
        if sign<0 {run-=straight+turn}
        let a=clamp((run-straight)/radius,0,pi)
        let x=cos(a)*(radius+separation),z=min(run,straight)-straight/2+sin(a)*(radius+separation)
        let p=at(-19.9+sign*x,sign*z)
        return (v3(p,water),yaw+(sign>0 ? 0:pi)-a)
    }
    static func mallard(_ i:Int,_ clock:Float)->(Basis,Float,Float) {
        let male=i==0,small=i>=2
        let phase=clock+Float(i)*3.615
        let t=clock*0.475+0.209*sin(clock*0.677)
        let trail:Float=male ? 0:i==1 ? 1.15:1.726+0.329*Float(i-2)
        let offset:Float=male ? 0.166:!small ? -0.22:(i%2==1 ? 0.199:-0.18)
        let (p,course)=lane(t-trail-9,offset+0.078*sin(phase*1.635))
        let stroke=phase*(small ? 11.316:6.273)
        let dabble:Float=small ? 0:ease(0.876,0.976,sin(phase*0.452))
        let lift=0.0071*sin(2*stroke)+0.004*cos(1.33*phase)-0.023*dabble
        let pose=Basis(p+up*lift,course+0.118*sin(stroke*0.352),0.033*cos(2*stroke)-1.193*dabble,0.037*sin(stroke))
        return (pose,stroke,dabble)
    }
}

extension Mesh {
    func familyOnWater(_ clock:Float,_ eye:V3) {
        guard distance_squared(LongStay.berth,eye)<sq(54) else {return}
        let old=t
        defer {t=old}
        for i in 0..<6 {
            let (pose,phase,dive)=LongStay.mallard(i,clock)
            let far=distance_squared(eye,pose.p)
            if far>sq(i>1 ? 24:42) {continue}
            let name=i==0 ? "drake":i==1 ? "henmallard":"duckling"
            let lod=far>sq(i>1 ? 9:17) ? 1:0
            guard let bird=ArtLibrary.shared?[name,lod] else {continue}
            let ruffle=0.103+ease(0.712,0.985,cos(phase*0.12))*0.351*(1+sin(4*phase))
            let neck=0.204*sin(phase*0.419)+0.455*dive
            let gaze=(i==0 ? 0.623:0.417)*sin(0.391*phase)*(1-dive)
            for part in bird.parts {
                let base=pose.moved(part.pivot),sign:Float=part.name.hasSuffix("R") ? 1:-1
                let joint:Basis
                switch part.name {
                case "head":joint=base.moved(.zero,gaze,-neck)
                case "armR","armL":joint=base.moved(.zero,ruffle*sign*(-0.257),0,ruffle*sign)
                case "footR","footL":joint=base.moved(.zero,0,0.64*sin(phase)*sign-0.117)
                default:joint=base
                }
                drawPart(part,joint,ArtPaint())
            }
            if far>sq(26) {continue}
            // Two short broken crests either side of a moving breast.
            let stem=v3(xz(pose.p),LongStay.water+0.006)
            t=Basis(stem,yawOf(xz(pose.z)))
            let scale:Float=i<2 ? 1:0.426
            for side:Float in [-1,1] {
                var last=V3(0.068*side,0,0.135)*scale
                for n in 1...7 {
                    let u=Float(n)/7
                    let x=0.068+0.213*sqrt(u)+0.026*sin(3*phase+u*8)
                    let next=V3(side*x,0,0.135-u*0.888)*scale
                    let gap=V3((0.019-0.015*u)*scale*side,0,0)
                    if n != 5 {panel(last,last+gap,next+gap,next,rgb(0xb8c4bb),.windscreen)}
                    last=next
                }
            }
        }
    }
}
