import Foundation
import simd

extension TileBuilder {
    func biscuitStonework() {
        let old=mesh.t
        defer {mesh.t=old}
        for (i,chip) in BiscuitSites.chips.enumerated() where tile==Tile(chip.p) {
            let h=atlas.contactY(chip.p)-0.06
            mesh.t=Basis(v3(chip.p,h),BiscuitSites.gapYaw)
            mesh.biscuitChip(chip.half*2,i==0 ? 0.58:0.52,light:i==0)
        }
        for spot in atlas.biscuitSites where tile==Tile(spot.p) {
            mesh.t=Basis(v3(spot.p,spot.ground),spot.yaw)
            if spot.location == .carrick {mesh.biscuitWall(detail)}
            else {
                mesh.biscuitChip(V2(0.56,0.39),0.038,light:false)
                if detail {
                    mesh.box(V3(0.28,0.016,-0.12),V3(0.11,0.028,0.071),rgb(0x918d77),.stone)
                }
            }
        }
    }
}

extension Mesh {
    private func biscuitRim(_ w:Float,_ depth:Float,_ cut:Float)->[V2] {
        let x=w/2,z=depth/2
        return [V2(-x+cut,-z),V2(x-cut,-z),V2(x,-z+cut),V2(x,z-cut),
                V2(x-cut,z),V2(-x+cut,z),V2(-x,z-cut),V2(-x,-z+cut)]
    }

    private func biscuitPoint(_ p:V2,_ h:Float)->V3 {t.at(v3(p,h))}

    private func biscuitSide(_ lower:[V2],_ bottom:Float,_ upper:[V2],_ top:Float,
                             _ ink:V3,_ material:Paint,inward:Bool=false) {
        for i in lower.indices {
            let k=(i+1)%lower.count
            let a=biscuitPoint(lower[i],bottom),b=biscuitPoint(lower[k],bottom)
            let c=biscuitPoint(upper[k],top),d=biscuitPoint(upper[i],top)
            let shade:Float=i%2==0 ? 1:0.94
            if inward {quad(b,c,d,a,ink*shade,material)}
            else {quad(a,d,c,b,ink*shade,material)}
        }
    }

    private func biscuitCap(_ edge:[V2],_ y:Float,_ ink:V3,_ material:Paint) {
        let centre=biscuitPoint(.zero,y)
        for i in edge.indices {
            let next=(i+1)%edge.count
            tri(centre,biscuitPoint(edge[next],y),biscuitPoint(edge[i],y),ink,material)
        }
    }

    func biscuitChip(_ size:V2,_ h:Float,light:Bool) {
        let lower=biscuitRim(size.x,size.y,min(0.12,size.x*0.16))
        let upper=lower.enumerated().map {i,p in
            V2(p.x*(i%3==0 ? 0.68:0.93)-size.x*0.045,p.y*(i%2==0 ? 0.68:0.88))
        }
        let flint=rgb(light ? 0x969482:0x827e70)
        biscuitSide(lower,0,upper,h*0.67,flint*0.90,.stone)
        let cap=upper.map{$0*0.78+V2(size.x*0.062,-size.y*0.035)}
        biscuitSide(upper,h*0.67,cap,h,flint,.stone)
        biscuitCap(cap,h,flint*1.05,.stone)
    }

    func biscuitWall(_ detail:Bool) {
        let mortar=rgb(0x575449)
        box(V3(0,0.32,0),V3(1.08,0.64,0.52),mortar,.stone)
        for row in 0..<4 {
            let edges:[Float]=row%2==0 ? [-0.55,-0.20,0.16,0.55]:[-0.55,-0.31,0.05,0.38,0.55]
            for i in 0..<(edges.count-1) {
                let a=edges[i],b=edges[i+1]
                let ink=rgb([0x8e8774,0xa09987,0x918a78,0x716d60,0x9a907d][(i*3+row)%5])
                box(V3((a+b)/2,0.079+0.161*Float(row),0.007),V3(b-a-0.014,0.148,0.552),
                    ink,.gritstone)
            }
        }
        let coping=biscuitRim(1.17,0.61,0.085)
        let upper=biscuitRim(1.13,0.57,0.071)
        biscuitSide(coping,0.636,upper,0.745,rgb(0xa29b87),.graniteBlock)
        biscuitCap(upper,0.745,rgb(0xb2aa94),.stone)
        if detail {
            let moss=rgb(0x666c4c)
            for k in 0..<6 {
                let u=Float(k)
                box(V3(-0.51+0.049*u,0.7455,-0.21+sin(u*2.4)*0.04),
                    V3(0.034,0.0013,0.020+0.009*cos(u)),moss,.matte)
            }
        }
    }

    func drawBiscuitTins(_ g:Game,_ camera:Viewpoint) {
        let eye=xz(camera.eye),forward=xz(camera.forward)
        for spot in g.catalog.biscuitSites {
            let d=spot.p-eye
            let range=length_squared(d)
            guard range<sq(25),dot(d,forward) > -2 else {continue}
            let v=g.biscuitVisit
            let displayed=g.visible.biscuits ?? BiscuitBook()
            let face=BiscuitDisplay.make(spot.location,displayed,g.visible.cash)
            let lift=v?.location==spot.location ? (v?.lift ?? 0):0
            biscuitTin(spot,face,lift:lift,lod:range<sq(7) ? 0:1)
        }
    }

    func biscuitTin(_ spot:BiscuitSite,_ display:BiscuitDisplay,lift:Float,lod:Int) {
        let old=t
        defer {t=old}
        let close=lod==0
        let root=Basis(v3(spot.p,spot.h),spot.yaw)
        let blue=spot.location == .carrick
        let enamel=rgb(blue ? 0x274860:0x752e30)
        let rim=rgb(blue ? 0x8b9b95:0xaa8563)
        let cream=rgb(0xe9d6ac),raw=rgb(0x878179)
        t=root
        let foot=biscuitRim(0.317,0.226,0.034),wall=biscuitRim(0.335,0.241,0.041)
        let opening=biscuitRim(0.307,0.213,0.030)
        let pan=biscuitRim(0.298,0.204,0.027)
        biscuitSide(foot,0.006,wall,0.023,enamel*0.85,.paint)
        biscuitSide(wall,0.023,wall,0.096,enamel,.paint)
        biscuitSide(wall,0.096,wall,0.105,rim,.metal)
        if close {
            for i in wall.indices {
                let next=(i+1)%wall.count
                panel(v3(wall[i],0.105),v3(opening[i],0.105),v3(opening[next],0.105),v3(wall[next],0.105),rim,.metal)
            }
            biscuitSide(pan,0.024,opening,0.105,raw,.metal,inward:true)
        }
        biscuitCap(pan,0.024,raw*0.73,.metal)

        // The hinge lies on the rear seam. Rotating around local X
        // keeps the lid lip seated when the object is closed.
        let hinge:Float = -0.119
        if close {
            for x:Float in [-0.081,0.081] {
                axle(V3(x,0.108,hinge),0.007,0.061,rim,8,.metal)
            }
        }
        let angle=ease(0,1,lift)*1.91
        let hinged=root.moved(V3(0,0.106,hinge),0,angle)
        let cover=hinged.moved(V3(0,0,0.119))
        t=cover
        let lip=biscuitRim(0.350,0.253,0.045)
        let bevel=biscuitRim(0.343,0.247,0.039)
        biscuitSide(lip,-0.008,lip,0.010,enamel*0.98,.paint)
        biscuitSide(lip,0.010,bevel,0.022,rim,.metal)
        biscuitCap(bevel,0.022,enamel,.paint)
        if close && lift>0.015 {
            // The underside faces Jo when raised.
            let under=cover.moved(.zero,pi,0,pi)
            t=under
            biscuitCap(bevel,0.009,enamel*0.75,.matte)
            t=cover
        }
        let enamelPanel=biscuitRim(0.281,0.189,0.036)
        biscuitCap(enamelPanel,0.0228,cream*0.91,.matte)
        biscuitCap(biscuitRim(0.270,0.178,0.032),0.0234,enamel*0.96,.paint)
        if close {
            if blue {
                for z:Float in [-0.061,-0.054,0.041,0.048] {
                    box(V3(0,0.0239,z),V3(0.218,0.001,0.0023),cream*0.84,.matte)
                }
                box(V3(-0.083,0.024,0.059),V3(0.032,0.0012,0.023),cream*0.73,.matte)
                box(V3(-0.083,0.0249,0.040),V3(0.017,0.0011,0.023),cream,.matte)
            } else {
                for x:Float in [-0.107,0.107] {
                    beam(V3(x,0.024,-0.053),V3(x*0.80,0.024,0.062),0.003,cream,.matte)
                    for i in 0..<4 {
                        let z=Float(i)*0.025-0.037
                        beam(V3(x*0.90,0.024,z),V3(x*0.70,0.024,z+0.011),0.005,
                             cream*Float(0.84+0.035*Double(i)),.matte)
                    }
                }
            }
            let flat=t.moved(.zero,0,pi/2)
            t=flat
            label(blue ? "TEA ON THE QUAY":"PLAIN SHORTBREAD",V3(0,0.017,0.0249),
                  V2(blue ? 0.218:0.226,0.023),0xe9d6ac,0)
            label(blue ? "FIFTEENS":"BUTTER BISCUITS",V3(0,-0.016,0.0249),V2(0.154,0.014),0xc7b58f,0)
        }

        guard lift>0.24 else {return}
        if close {
            let underside=cover.moved(V3(0,-0.009,0.006),0,0,pi)
            t=underside
            box(V3(0,0,-0.007),V3(0.213,0.003,0.124),rgb(0xeee2bf),.matte)
            box(V3(-0.071,0.002,-0.054),V3(0.052,0.002,0.012),rgb(0x9b8056),.matte)
            let note=underside.moved(.zero,0,pi/2,pi)
            t=note
            let lines=biscuitCaption(display.head)
            for (i,line) in lines.enumerated() {
                label(line,V3(0,0.002-Float(i)*0.027,0.0022),V2(0.191,0.023),0x302941,0)
            }
        }
        t=root
        if display.sterling>0 {
            let count=display.sterling/20
            for i in 0..<count {
                let layer=Float(i)
                t=root.moved(V3(layer*0.019-0.031,0.028+layer*0.006,layer*0.024-0.016),
                             0.13*layer-0.18)
                box(.zero,V3(0.128,0.004,0.064),rgb(0x8397a0),.matte)
                box(V3(-0.033,0.0025,0),V3(0.035,0.0012,0.053),rgb(0xbcc7ad))
                if close {
                    t=t.moved(.zero,0,pi/2)
                    label("20",V3(0.035,0,0.0033),V2(0.034,0.022),0x3c5162,0)
                }
            }
        }
        for (i,gift) in display.gifts.enumerated() {
            t=root.moved(V3(Float(i)*0.092-0.003,0.026,0.008),Float(i)*0.19-0.08)
            biscuitGift(gift,close:close)
        }
    }

    private func biscuitCaption(_ s:String)->[String] {
        var lines=[String]()
        var line=""
        for word in s.split(separator:" ").map(String.init) {
            if !line.isEmpty && line.count+word.count+1>16 {lines.append(line);line=""}
            if !line.isEmpty {line+=" "}
            line+=word
        }
        if !line.isEmpty {lines.append(line)}
        return lines
    }

    private func biscuitGift(_ kind:BiscuitGift,close:Bool) {
        let paper=rgb(0xeee1c0),graphite=rgb(0x454449),brass=rgb(0xc1a75c)
        switch kind {
        case .busStub,.stampedCard,.dogDrawing,.bridgeTag:
            let card=kind == .busStub ? V3(0.079,0.002,0.049):V3(0.135,0.0025,0.083)
            let shade=kind == .busStub ? rgb(0xbb826e):kind == .bridgeTag ? rgb(0x748b9a):paper
            box(V3(0,0.006,0),card,shade,.matte)
            guard close else {return}
            if kind == .dogDrawing {
                beam(V3(-0.039,0.008,-0.013),V3(0.018,0.008,-0.013),0.004,graphite,.matte)
                for x:Float in [-0.029,0.013] {beam(V3(x,0.008,-0.013),V3(x+0.006,0.008,-0.027),0.003,graphite,.matte)}
                beam(V3(0.019,0.008,-0.014),V3(0.030,0.008,0.021),0.0036,graphite,.matte)
                beam(V3(0.030,0.008,0.021),V3(0.048,0.008,0.006),0.004,graphite,.matte)
                beam(V3(-0.039,0.008,-0.013),V3(-0.049,0.008,0.009),0.004,graphite,.matte)
                return
            }
            if kind == .stampedCard {
                box(V3(0.044,0.008,0.025),V3(0.025,0.001,0.022),rgb(0x964e49),.matte)
                for i in 0..<3 {
                    box(V3(-0.013,0.008,-0.010-0.009*Float(i)),V3(0.052,0.001,0.0014),graphite,.matte)
                }
                return
            }
            let flat=t.moved(.zero,0,pi/2)
            t=flat
            label(kind == .bridgeTag ? "TWO SHORES":"24",V3(0,0,0.0084),
                  kind == .bridgeTag ? V2(0.114,0.018):V2(0.042,0.021),
                  kind == .bridgeTag ? 0xece2be:0x392939,0)
        case .spareButton,.chinaButton:
            let blue=kind == .chinaButton
            cylinder(V3(0,0.009,0),0.029,0.013,blue ? rgb(0x53789a):rgb(0x886e4d),close ? 16:8,.trim,top:0.027)
            if close {
                for x:Float in [-0.008,0.008] {
                    cylinder(V3(x,0.016,0),0.0036,0.0015,graphite,6,.matte)
                }
            }
        case .seaGlass:
            let e=biscuitRim(0.077,0.063,0.017)
            biscuitSide(e,0.001,e.map{$0*0.79},0.026,rgb(0x5b8174),.trim)
            biscuitCap(e.map{$0*0.79},0.026,rgb(0x83ad9b),.trim)
        case .wrenPin:
            cylinder(V3(0,0.010,0),0.038,0.012,brass,close ? 16:8,.metal)
            if close {
                let brown=rgb(0x6f4534)
                cylinder(V3(-0.008,0.017,-0.002),0.019,0.002,brown,10,.paint)
                cylinder(V3(0.010,0.017,0.007),0.010,0.002,brown,8,.paint)
                beam(V3(-0.022,0.018,-0.001),V3(-0.032,0.018,0.014),0.007,brown,.paint)
            }
        case .fifteen:
            box(V3(0,0.004,0),V3(0.119,0.003,0.107),paper)
            cylinder(V3(0,0.019,0),0.041,0.027,rgb(0xdcbc91),close ? 15:8,.matte,top:0.040)
            if close {
                let dots:[(V2,V3)]=[(V2(0.012,0.010),rgb(0xaf4b4b)),(V2(-0.017,-0.013),rgb(0xc05960)),
                                    (V2(0.000,-0.016),rgb(0xebd9bb)),(V2(-0.016,0.013),rgb(0xf2dfc9)),
                                    (V2(0.015,-0.011),rgb(0xc19f75))]
                for (p,ink) in dots {cylinder(v3(p,0.0327),0.008,0.0011,ink,6,.matte)}
            }
        }
    }
}
