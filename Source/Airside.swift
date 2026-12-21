import Foundation
import simd

// The strip is cut into ordinary streaming tiles. Road contact and both
// shadow paths see the same painted surface, fence and tower.
extension TileBuilder {
    func airfield(){
        guard IslandStrip.limits.distanceTo(tile.mid)<131 else {return}
        let m=mesh,o=Scilly.centre,h=IslandStrip.h
        let lo=tile.lo-o,hi=lo+V2(repeating:Tile.side)
        let edge=rgb(0xe4dcc7),runway=rgb(0x454b50),asphalt=rgb(0x626867)
        let yellow=rgb(0xf3b33a),steel=rgb(0x606969),lamp=rgb(0xbfe0ef)
        func slab(_ x:Float,_ z:Float,_ w:Float,_ d:Float,_ c:V3,_ paint:Paint = .mark,_ lift:Float=0.021) {
            let a=simd_max(lo,V2(x-0.5*w,z-0.5*d)),b=simd_min(hi,V2(x+0.5*w,z+0.5*d))
            if a.x>=b.x || a.y>=b.y {return}
            let y=h+lift
            m.quad(v3(o+a,y),v3(o+V2(a.x,b.y),y),v3(o+b,y),v3(o+V2(b.x,a.y),y),c,paint,normal:up)
        }
        // 09/27, two loop exits and an apron by the freight office.
        let z=PostFlight.runway
        slab(1095,z,602,24,runway,.road,0)
        slab(1044,-488,298,12,asphalt,.road,-0.008)
        slab(962,-489,67,28,rgb(0x797e7b),.paving,0.002)
        slab(1044,-488,276,0.18,yellow)
        for sign:Float in [-1,1] {
            let line=z+11.18*sign
            slab(1095,line,598,0.31,edge)
            for i in 0...20 {
                let p=o+V2(797+30*Float(i),line+1.15*sign)
                if Tile(p)==tile {
                    m.t=Basis(v3(p,h))
                    m.box(V3(0,-0.02,0),V3(0.21,0.42,0.21),yellow)
                    m.box(V3(0,0.235,0),V3(0.207,0.129,0.207),lamp,.glow)
                }
            }
            for s:Float in [-1,1] {
                slab(960+s*9.2,-488+sign*7.2,1.6,0.26,edge)
                slab(960+s*9.88,-488+sign*6.52,0.24,1.58,edge)
            }
            let left=sign<0
            let x=left ? PostFlight.west:PostFlight.east
            for i in 0..<20 {
                let a=Float(i)*pi/20,b=Float(i+1)*pi/20
                func q(_ turn:Float,_ r:Float)->V2 {o+V2(x+sign*sin(turn)*r,-513+cos(turn)*r)}
                let mid=q((a+b)*0.5,25)
                if Tile(mid) != tile {continue}
                func stripe(_ r:Float,_ w:Float,_ c:V3,_ offset:Float,_ mat:Paint) {
                    m.quad(v3(q(a,r-w),h+offset),v3(q(b,r-w),h+offset),
                           v3(q(b,r+w),h+offset),v3(q(a,r+w),h+offset),c,mat,normal:up)
                }
                stripe(25,6,asphalt,-0.016,.road)
                stripe(25,0.094,yellow,0.015,.mark)
                if i%3==1 {
                    m.t=Basis(v3(q(a,31.33),h))
                    m.box(V3(0,-0.024,0),V3(0.13,0.42,0.13),yellow)
                    m.box(V3(0,0.211,0),V3(0.16,0.156,0.16),rgb(0x3277ff),.glow)
                }
            }
            let end:Float=left ? 794:1396
            slab(end-sign*2.1,z,0.66,21,edge)
            for r in -5...5 where r != 0 {
                let off=Float(r)*1.973
                slab(end-sign*10.6,z+off,13,1.11,edge)
            }
            for r:Float in [-1,1] {
                slab(end-sign*92,z+r*7,22,2.6,edge)
                slab(end-sign*127,z+r*7,10,0.83,edge)
            }
            // Meter-wide bars form each runway number, viewed along its approach.
            for (j,n) in (left ? [0,9]:[2,7]).enumerated() {
                let mask=[119,36,93,109,46,107,123,37,127,111][n]
                for k in 0...6 where mask & (1<<k) != 0 {
                    let long=k==1 || k==2 || k==4 || k==5
                    let cross:Float=(k==1 || k==4) ? -1.97:(k==2 || k==5) ? 1.97:0
                    let along:Float=[5.4,2.7,2.7,0,-2.7,-2.7,-5.4][k]
                    slab(end-sign*(31+along),z+sign*((Float(j)-0.5)*6.3+cross),long ? 5.4:1.145,long ? 1.12:5.05,edge)
                }
            }
        }
        for i in -10...10 {
            slab(1095+Float(i)*24,z,13,0.42,edge)
        }
        m.t = .identity
        IslandStrip.fence {a,b in
            guard Tile((a+b)*0.5)==tile else {return}
            let low=v3(a,h-0.46),pa=v3(a,h+1.89),pb=v3(b,h+1.89)
            m.segment(low,pa+up*0.15,0.093,steel,.metal)
            m.segment(pa,pb,0.069,steel,.metal)
            if medium {
                for y:Float in [0.44,1.01,1.56] {
                    m.segment(pa-up*y,pb-up*y,0.032,steel,.metal)
                }
                if detail {
                    m.segment(pa,v3(b,h+0.27),0.032,steel,.metal)
                    m.segment(pb,v3(a,h+0.27),0.032,steel,.metal)
                }
            }
        }
        let tower=IslandStrip.watch
        if Tile(tower)==tile {
            let base=Basis(v3(tower,h))
            m.t=base
            let plaster=rgb(0xe7e0c7),ink=rgb(0x203540),glass=rgb(0x436776)
            m.box(V3(0,1.21,0),V3(8.4,11.9,7.4),plaster,.stone)
            m.box(V3(0,7.04,0),V3(10,0.38,9.92),ink,.trim)
            m.box(V3(0,7.4,0),V3(7.36,0.59,6.56),edge)
            m.box(V3(0,8.62,0),V3(7.04,2.01,6.22),glass,.window)
            m.box(V3(0,9.79,0),V3(8.29,0.42,7.33),ink)
            m.box(V3(0,10.04,0),V3(7.95,0.095,7.15),edge)
            if medium {
                for n:Float in [-1,1] {
                    for x:Float in [-3.5,-1.72,0,1.72,3.5] {
                        m.box(V3(x,8.6,n*3.11),V3(0.132,2.16,0.132),ink)
                        m.box(V3(n*3.52,8.6,x*0.86),V3(0.132,2.16,0.132),ink)
                    }
                    for x:Float in [-4.88,-2.44,0,2.44,4.88] {
                        m.box(V3(x,7.72,n*4.86),V3(0.06,1.09,0.06),edge,.metal)
                        m.box(V3(n*4.88,7.72,x),V3(0.06,1.09,0.06),edge,.metal)
                    }
                    for y:Float in [7.71,8.23] {
                        m.box(V3(0,y,n*4.86),V3(9.8,0.055,0.055),edge,.metal)
                        m.box(V3(n*4.88,y,0),V3(0.055,0.055,9.77),edge,.metal)
                    }
                    for y:Float in [1.63,4.42] {
                        m.box(V3(4.2*n,y,0),V3(0.12,1.34,4.28),ink,.window)
                        m.box(V3(1.93*n,4.42,3.71),V3(2.52,1.42,0.09),ink,.window)
                        m.box(V3(-1.935*n,y,-3.71),V3(2.51,1.21,0.09),ink,.window)
                    }
                }
                m.box(V3(-2,1.14,3.73),V3(1.83,2.5,0.12),ink)
                m.box(V3(-2,2.58,4.09),V3(2.18,0.16,1.04),ink)
                m.label("ST MARY’S",V3(0,6.03,3.733),V2(6.66,0.811),0xffeac6,0x1b5053)
                m.label("ISC    09   /   27",V3(0,6.03,-3.733),V2(6.66,0.811),0xf8c443,0x203540,back:true)
            }
            m.cylinder(V3(-2.4,12.5,1.7),0.12,4.95,steel,6,.metal,top:0.072)
            m.box(V3(-2.4,15.05,1.7),V3(0.19,0.22,0.19),rgb(0xff3b26),.glow)
            m.box(V3(1.21,10.58,1.85),V3(1.95,1,1.46),edge)
        }
        // The windsock stands between the taxiway and the edge of the strip.
        if Tile(IslandStrip.sock)==tile {
            m.t=Basis(v3(IslandStrip.sock,h))
            for i in 0..<6 {
                m.cylinder(V3(0,Float(i)*1.25+0.55,0),0.074,1.254,i%2==0 ? edge:rgb(0xd84125),8)
            }
        }
        m.t = .identity
    }
}

extension PostFlight {
    var frame:Basis {Basis(p,yaw,pitch,bank)}
    var tower:Viewpoint {
        // Stand on the seaward side of the balcony, outside the rail.
        let eye=v3(IslandStrip.watch+V2(0,-5.4),IslandStrip.h+9.06)
        let target=p+up*1.95
        let width=atan2(12.5,distance(eye,target))*1.5
        return Viewpoint(eye:eye,target:target,fov:clamp(width,0.071,0.82))
    }
}

extension Canvas {
    func flightCard(_ g:Game,_ ui:Panels) {
        let f=g.visible.flight
        panel(41,749,396,110,9,tar,0.95)
        text("ST MARY’S     /     "+f.phase.rawValue,63,765,14,mint,.black,.left,1,1.16)
        let knots=Int((f.speed*1.94384).rounded())
        let feet=Int((f.p.y*3.28084).rounded())
        text("ISC   09     \(knots) KT      \(feet) FT",62,791,17,parchment,.mono,.left)
        let width=key(ui.hint("E","A"),63,819,lemon,22)
        text("Back to the freight desk",76+width,823,14.6,parchment,.bold)
    }
}

extension Mesh {
    func airTraffic(_ g:Game,_ cam:Viewpoint) {
        let s=g.visible
        let wind=s.clock
        if distance_squared(xz(cam.eye),IslandStrip.sock)<sq(264) {
            let yaw=1.99+0.49*sin(wind*0.24)+0.13*sin(wind*1.74)
            let a=Basis(v3(IslandStrip.sock,IslandStrip.h+7.35),yaw,-0.266+0.217*s.rain)
            let nodes=(0...6).map{i -> V3 in
                let u=Float(i)/6
                let shift=sin(5*wind-11*u)*u
                return a.at(V3(shift*0.121,-u*u*0.67+0.13*shift,0.13+u*3.14))
            }
            for j in 0..<6 {
                let rad=0.45-Float(j)*0.043
                tube(nodes[j],nodes[j+1],a.x,a.y,rad,rad-0.043,rgb(j%2==0 ? 0xff5b32:0xfeefcc),10,.matte,false)
            }
        }
        let jet=s.flight
        let gap=distance(jet.p,cam.eye)
        if gap>1040 {return}
        let screen=gap*min(1,cam.fov*1.2)
        let detail=screen<69 ? 0:screen<232 ? 1:2
        guard let twin=ArtLibrary.shared?["postplane",detail] else {return}
        let root=jet.frame
        let finish=ArtPaint(paint:rgb(0xffefcc),trim:rgb(0x18485f),accent:rgb(0xea6b32))
        for part in twin.parts {
            let left=part.name=="propL"
            let spin=part.name=="body" ? 0:left ? jet.rotor+1.16:jet.rotor*1.009+0.23
            drawPart(part,root.moved(part.pivot,0,0,spin),finish)
        }
        t=root
        let lit=jet.rpm>20
        for side:Float in [-1,1] {
            let color=rgb(side>0 ? 0x39e394:0xff3d24)
            box(V3(side*7.55,2.16,0.85),V3(0.135,0.106,0.174),color,lit ? .glow:.trim)
            if lit {
                box(V3(side*7.527,2.16,0.672),V3(0.17,0.122,0.151),rgb(0xf9ffff),cos(wind*5.74)>0.96 ? .glow:.trim)
            }
        }
        box(V3(0,2.13,-1.45),V3(0.152,0.156,0.163),rgb(0xff3c21),lit && sin(wind*5.44)>0.85 ? .glow:.trim)
        t = .identity
    }
}
