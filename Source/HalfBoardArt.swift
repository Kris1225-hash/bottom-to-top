import Foundation
import simd

extension TileBuilder {
    func halfBoardScenery() {
        guard HalfBoard.near(tile.mid,Tile.side/2+5),let camp=atlas.halfBoard else {return}
        mesh.halfBoardGround(camp,tile,lod)
        let saved=mesh.t
        for hut in camp.huts {
            if Tile(hut.hull.p)==tile {mesh.halfBoardHut(hut,lod)}
            if Tile(hut.spa.p)==tile {mesh.halfBoardSpa(hut.spa,lod)}
        }
        for fence in camp.fences where Tile((fence.a+fence.b)*0.5)==tile {
            mesh.halfBoardFence(fence,camp,lod)
        }
        for pair in camp.lightLines where Tile((pair.a.p+pair.b.p)*0.5)==tile {
            mesh.halfBoardLights(pair,lod)
        }
        if Tile(camp.sign.p)==tile {mesh.halfBoardSign(camp.sign,lod)}
        if Tile(camp.entryphone.p)==tile {mesh.halfBoardPhone(camp.entryphone,lod)}
        if Tile(camp.keysafe.p)==tile {mesh.halfBoardSafe(camp.keysafe,lod)}
        if Tile(camp.vanBay.p)==tile && lod==0 {mesh.halfBoardHardstanding(camp)}
        mesh.t=saved
    }
}

private extension Mesh {
    func halfBoardGround(_ camp:HalfBoard,_ tile:Tile,_ lod:Int) {
        let pitch:Float=lod==0 ? 1.85:3.00
        // Clip the overlay to the drive and courts so the verge keeps its soft edge.
        func edge(_ a:V2,_ b:V2,_ aInside:Bool)->V2 {
            var first=a,last=b
            for _ in 0..<6 {
                let m=(first+last)*0.5
                if (camp.surface(m) != nil)==aInside {first=m} else {last=m}
            }
            return aInside ? first:last
        }
        func draw(_ a:V2,_ b:V2,_ c:V2,_ tint:Float) {
            guard let material=camp.surface((a+b+c)/3) else {return}
            let shade:V3
            switch material {
            case .entrance:shade=rgb(0x8b8173)
            case .gravel:shade=rgb(0x9a8975)
            case .workyard:shade=rgb(0x817060)
            }
            let aa=v3(a,camp.grade(at:a)+0.022)
            let bb=v3(b,camp.grade(at:b)+0.022)
            let cc=v3(c,camp.grade(at:c)+0.022)
            guard length_squared(cross(bb-aa,cc-aa))>0.0000001 else {return}
            tri(aa,bb,cc,shade*tint,.gravel)
        }
        func clip(_ a:V2,_ b:V2,_ c:V2,_ tint:Float) {
            let ia=camp.surface(a) != nil,ib=camp.surface(b) != nil,ic=camp.surface(c) != nil
            switch (ia,ib,ic) {
            case (true,true,true):draw(a,b,c,tint)
            case (true,false,false):draw(a,edge(a,b,true),edge(c,a,false),tint)
            case (false,true,false):draw(b,edge(b,c,true),edge(a,b,false),tint)
            case (false,false,true):draw(c,edge(c,a,true),edge(b,c,false),tint)
            case (false,true,true):
                let d=edge(a,b,false),e=edge(c,a,true)
                draw(d,b,c,tint);draw(d,c,e,tint)
            case (true,false,true):
                let d=edge(b,c,false),e=edge(a,b,true)
                draw(d,c,a,tint);draw(d,a,e,tint)
            case (true,true,false):
                let d=edge(c,a,false),e=edge(b,c,true)
                draw(d,a,b,tint);draw(d,b,e,tint)
            case (false,false,false):break
            }
        }
        let nx=Int(56/pitch)+1,nz=Int(64/pitch)+1
        var rng=RNG(84871)
        for j in 0..<nz {for i in 0..<nx {
            let x=Float(i)*pitch-23,z=Float(j)*pitch-40
            let tint=mix(0.94,1.06,rng.f())
            guard Tile(camp.point(x+pitch*0.5,z+pitch*0.5))==tile else {continue}
            let a=camp.point(x,z),b=camp.point(x,z+pitch)
            let c=camp.point(x+pitch,z+pitch),d=camp.point(x+pitch,z)
            clip(a,b,c,tint)
            clip(a,c,d,tint*0.99)
        }}
    }

    func halfBoardHut(_ hut:HalfBoard.Hut,_ lod:Int) {
        let root=Basis(v3(hut.hull.p,hut.hull.h),hut.hull.yaw)
        t=root
        let paint=rgb(hut.paint),cream=rgb(0xcdc2a9),wood=rgb(0x453c34)
        let widths:[Float]=[1,0.98,0.87,0.70,0.48,0.24,0]
        let depths:[Float]=[2.86,2.79,2.55,2.15,1.61,0.91,0]
        let heights:[Float]=[0.00,0.18,0.36,0.57,0.74,0.91,1]
        let steps=lod==0 ? 10:6
        let tip=V3(hut.lean,hut.height,0.84)
        func section(_ row:Int,_ j:Int)->V3 {
            if row==heights.count-1 {return tip}
            let u=heights[row],angle=Float(j)/Float(steps)*pi
            let centre=hut.lean*u*u
            let face=mix(1.40,tip.z,u*u)
            return V3(centre-cos(angle)*hut.width*widths[row]*0.5,hut.height*u,face-sin(angle)*depths[row])
        }
        let top=heights.count-1
        // The floor is the sawn midships section. The whole keel and two
        // rounded shoulders still run up to the original pointed stem.
        for row in 0..<top {
            let stripe:V3
            switch row {
            case 0:stripe=paint*0.75
            case 1:stripe=lerp(paint,cream,0.33)
            case 2:stripe=paint*1.07
            case 3:stripe=paint*0.92
            default:stripe=paint
            }
            for j in 0..<steps {
                let a=section(row,j),b=section(row,j+1),c=section(row+1,j+1),d=section(row+1,j)
                let col=stripe*(0.94+0.085*Float((j+row)%3))
                if row==top-1 {tri(root.at(b),root.at(a),root.at(d),col,.paint)}
                else {panel(b,a,d,c,col,.paint)}
                if lod==0 && (j==2 || j==steps-2) {
                    beam(a,d,0.035,paint*0.57,.trim,0.028)
                }
            }
            let left=section(row,0),right=section(row,steps)
            let leftTop=section(row+1,0),rightTop=section(row+1,steps)
            if row==top-1 {tri(root.at(left),root.at(right),root.at(tip),cream)}
            else {panel(left,right,rightTop,leftTop,cream*((row&1)==0 ? 1:0.92))}
            if lod<2 {
                beam(left,leftTop,0.086,wood)
                beam(right,rightTop,0.086,wood)
            }
        }

        // Raised cabin door, round brass port and two short sleeper feet.
        box(V3(0,1.073,1.39),V3(0.97,2.14,0.15),wood,.trim)
        box(V3(0,1.054,1.488),V3(0.78,1.98,0.065),paint*0.69)
        box(V3(0,1.972,1.525),V3(0.76,0.17,0.06),paint*0.72)
        box(V3(0,0.028,1.46),V3(1.15,0.145,0.65),rgb(0x64645e),.stone)
        box(V3(hut.width*0.33,-0.055,0.40),V3(0.25,0.20,1.60),wood)
        box(V3(-hut.width*0.33,-0.055,0.40),V3(0.25,0.20,1.60),wood)
        t=root.moved(V3(hut.lean*0.28,hut.height*0.56,1.27),0,pi/2)
        let rim=lod==0 ? 14:8
        cylinder(.zero,0.338,0.075,rgb(0x393731),rim,.trim)
        cylinder(V3(0,-0.06,0),0.297,0.080,rgb(0xb18a47),rim,.metal)
        cylinder(V3(0,-0.106,0),0.235,0.048,rgb(0xb4ad88),rim,.window)
        t=root
        if lod==0 {
            for x in [-0.25,-0.125,0,0.125,0.25] as [Float] {
                box(V3(x,0.99,1.524),V3(0.012,1.72,0.009),wood*0.8)
            }
            box(V3(0.267,1.037,1.553),V3(0.071,0.105,0.021),rgb(0xb09053),.metal)
            beam(V3(0.260,1.070,1.567),V3(0.336,1.068,1.580),0.023,rgb(0xb09053),.metal)
            for h in [Float(0.45),1.60] {
                box(V3(-0.358,h,1.539),V3(0.076,0.057,0.026),rgb(0x474542),.metal)
            }
            label(hut.name.uppercased(),V3(0,2.184,1.504),V2(0.80,0.19),0xe7d6b6,0x403528)
            for k in 0...4 {
                let f=Float(k)/4,x=(f-0.5)*1.24
                let y=2.38-0.12*sin(f*pi)
                if k>0 {
                    let old=Float(k-1)/4
                    beam(V3((old-0.5)*1.24,2.38-0.12*sin(old*pi),1.48),V3(x,y,1.48),0.012,wood)
                }
                box(V3(x,y-0.024,1.484),V3(0.043,0.060,0.046),rgb(k%2==0 ? 0xffc57c:0xffe8b3),.lamp)
            }
        }
    }

    func halfBoardSpa(_ spa:HalfBoard.Mark,_ lod:Int) {
        t=Basis(v3(spa.p,spa.h),spa.yaw)
        let pool=rgb(0x2d6688),lip=rgb(0x518ca3)
        let shape:[V2]=[V2(-0.74,-0.48),V2(-0.57,-0.67),V2(0.57,-0.67),V2(0.74,-0.48),
                        V2(0.74,0.48),V2(0.57,0.67),V2(-0.57,0.67),V2(-0.74,0.48)]
        func vertex(_ p:V2,_ y:Float,_ scale:Float)->V3 {V3(p.x*scale,y,p.y*scale)}
        for j in shape.indices {
            let a=shape[j],b=shape[(j+1)%shape.count]
            panel(vertex(a,0.045,0.88),vertex(a,0.658,1),vertex(b,0.658,1),vertex(b,0.045,0.88),pool,.paint)
            panel(vertex(a,0.658,1),vertex(a,0.736,1.024),vertex(b,0.736,1.024),vertex(b,0.658,1),lip,.paint)
            panel(vertex(a,0.736,1.024),vertex(a,0.736,0.885),vertex(b,0.736,0.885),vertex(b,0.736,1.024),lip,.paint)
            panel(vertex(a,0.736,0.885),vertex(a,0.607,0.854),vertex(b,0.607,0.854),vertex(b,0.736,0.885),pool*0.82)
            tri(t.at(V3(0,0.619,0)),t.at(vertex(b,0.619,0.892)),t.at(vertex(a,0.619,0.892)),
                rgb(0x386d7a),.window,normal:up)
        }
        if lod==0 {
            for s:Float in [-1,1] {
                box(V3(s*0.36,0.043,0),V3(0.16,0.102,0.96),rgb(0x383b3a),.rubber)
                box(V3(s*0.738,0.562,0),V3(0.088,0.062,0.36),pool*0.8,.paint)
            }
            box(V3(0.315,0.149,0.604),V3(0.092,0.092,0.039),rgb(0x9a473d),.trim)
            for j in 0...2 {
                let z=Float(j)*0.22-0.22,y:Float=0.620
                panel(V3(-0.32,y,z),V3(-0.34,y,z+0.016),V3(0.27,y,z+0.10),V3(0.32,y,z+0.081),
                      rgb(0x709899),.window)
            }
        }
    }

    func halfBoardFence(_ fence:HalfBoard.Fence,_ camp:HalfBoard,_ lod:Int) {
        t = .identity
        let length=distance(fence.a,fence.b)
        let bays=max(1,Int(ceil(length/(lod==0 ? 2.95:5.7))))
        let a=camp.grade(at:fence.a),b=camp.grade(at:fence.b)
        let timber=rgb(0x756d54)
        var last=v3(fence.a,a)
        for i in 0...bays {
            let f=Float(i)/Float(bays),p=lerp(fence.a,fence.b,f)
            let next=v3(p,i==bays ? b:camp.grade(at:p))
            box(next+V3(0,0.400,0),V3(0.134,1.00,0.134),timber)
            if i>0 {
                segment(last+V3(0,0.689,0),next+V3(0,0.689,0),0.085,timber,.matte,0.118)
                if lod==0 {segment(last+V3(0,0.327,0),next+V3(0,0.327,0),0.075,timber*0.94,.matte,0.104)}
            }
            last=next
        }
    }

    func halfBoardLights(_ line:HalfBoard.LightLine,_ lod:Int) {
        t = .identity
        let a=v3(line.a.p,line.a.h+4.64),b=v3(line.b.p,line.b.h+4.64)
        let timber=rgb(0x736353),wire=rgb(0x323631)
        for p in [a,b] {
            box(p-V3(0,2.31,0),V3(0.135,4.66,0.135),timber)
            box(p+V3(0,0.022,0),V3(0.17,0.053,0.17),timber*0.84)
        }
        let bulbs=lod==0 ? 22:12
        let colours=[0xffd095,0xf8a298,0xffe8ba,0xbce1c8,0xffcc89]
        var last=a
        for i in 1...bulbs {
            let f=Float(i)/Float(bulbs)
            let p=lerp(a,b,f)-V3(0,0.51*sin(f*pi),0)
            segment(last,p,0.018,wire)
            if i<bulbs {
                box(p-V3(0,0.041,0),V3(0.065,0.091,0.064),rgb(colours[i%colours.count]),.lamp)
            }
            last=p
        }
        lamps.append(lerp(a,b,0.24)-V3(0,0.64,0))
        lamps.append(lerp(a,b,0.76)-V3(0,0.64,0))
    }

    func halfBoardSign(_ sign:HalfBoard.Mark,_ lod:Int) {
        t=Basis(v3(sign.p,sign.h),sign.yaw)
        let pine=rgb(0x73674e),blue=rgb(0x233b4b)
        for x:Float in [-0.82,0.82] {box(V3(x,0.971,0),V3(0.172,2.00,0.19),pine)}
        box(V3(0,1.551,0.034),V3(1.82,0.81,0.172),blue)
        box(V3(0,1.166,0.114),V3(1.76,0.031,0.028),rgb(0xbaa986))
        box(V3(0,1.939,0.114),V3(1.76,0.031,0.028),rgb(0xbaa986))
        if lod<2 {
            label("HALF BOARD",V3(0,1.677,0.126),V2(1.62,0.32),0xf0dfb0,0x233b4b)
            label("SLEEP IN A BOAT",V3(0,1.364,0.126),V2(1.57,0.168),0xebd4a4,0x233b4b)
        }
    }

    func halfBoardPhone(_ post:HalfBoard.Mark,_ lod:Int) {
        t=Basis(v3(post.p,post.h),post.yaw)
        box(V3(0,0.66,0),V3(0.148,1.36,0.148),rgb(0x655b49))
        box(V3(0,1.238,0.071),V3(0.254,0.318,0.166),rgb(0x5a5c54),.metal)
        box(V3(0,1.309,0.162),V3(0.16,0.10,0.025),rgb(0x424944),.trim)
        box(V3(0,1.202,0.176),V3(0.06,0.054,0.033),rgb(0xa33c3a),.lamp)
        if lod==0 {
            for j in -2...2 {
                box(V3(0,1.31+Float(j)*0.014,0.178),V3(0.126,0.006,0.006),rgb(0x212b29),.trim)
            }
        }
        if lod<2 {
            box(V3(0,0.990,0.091),V3(0.33,0.19,0.039),rgb(0x324958))
            label("PRESS FOR",V3(0,1.028,0.116),V2(0.30,0.049),0xf2dfb6,0x324958)
            label("RECEPTION",V3(0,0.959,0.116),V2(0.30,0.049),0xf2dfb6,0x324958)
        }
    }

    func halfBoardSafe(_ post:HalfBoard.Mark,_ lod:Int) {
        t=Basis(v3(post.p,post.h),post.yaw)
        box(V3(0,0.543,0),V3(0.116,1.12,0.134),rgb(0x6b5b49))
        box(V3(0,1.012,0.073),V3(0.212,0.303,0.164),rgb(0x315777),.paint)
        box(V3(0,0.98,0.161),V3(0.137,0.140,0.02),rgb(0x23313f),.trim)
        if lod==0 {
            for row in 0..<3 {for col in -1...1 {
                box(V3(Float(col)*0.043,0.937+Float(row)*0.043,0.179),V3(0.028,0.026,0.010),rgb(0x70838b),.metal)
            }}
        }
    }

    func halfBoardHardstanding(_ camp:HalfBoard) {
        let bay=camp.vanBay
        t = .identity
        let corners=[V2(-1.48,2.98),V2(1.48,2.98),V2(-1.48,-2.98),V2(1.48,-2.98)]
        for q in corners {
            let p=bay.at(q.x,q.y)
            t=Basis(v3(p,camp.grade(at:p)+0.031),bay.yaw)
            box(V3(0,0.027,0),V3(0.205,0.066,0.59),rgb(0x96917d),.stone)
        }
    }
}
