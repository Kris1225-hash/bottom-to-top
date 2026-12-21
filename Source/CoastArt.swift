import Foundation
import simd

extension TileBuilder {
    func northEnd(_ site:HeadKeeper) {
        let saved=mesh.t
        defer {mesh.t=saved}
        for s in site.parking {mesh.quad(s.a,s.b,s.c,s.d,rgb(s.stone),.gravel)}
        let root=Basis(site.foot,pi)
        guard let model=ArtLibrary.shared?["coastbook",min(2,lod)],
              let body=model.parts.first(where:{$0.name=="body"}) else {return}
        mesh.drawPart(body,root,ArtPaint())
        drystone(site)
        if !medium {return}
        mesh.t=root
        if detail {
            mesh.label("BIG LIGHT’S FOR SHIPS",V3(0,1.97,0.021),V2(1.197,0.116),0xffedc3,0)
            mesh.label("SMALL ONE’S FOR YOU",V3(0,1.81,0.021),V2(1.242,0.123),0xffedc3,0)
            mesh.label("TWO PIPS WHEN YOU’RE IN",V3(0,1.637,0.021),V2(1.215,0.103),0xffc14d,0)
            mesh.label("WALKERS",V3(0.655,0.905,0.277),V2(0.284,0.063),0x263238,0)
            mesh.label("TIDE FM",V3(0,1.80,-0.223),V2(0.302,0.079),0xffe5b1,0,back:true)
        }

        mesh.t=Basis(site.foot)
        let dark=rgb(0x383a37),salt=rgb(0xb7af9a),timber=rgb(0x57483c)
        func ground(_ x:Float,_ z:Float,_ lift:Float)->V3 {
            let p=site.point(x,z)
            return v3(p,HeadKeeper.level(atlas,p)+lift)
        }
        func line(_ x0:Float,_ z0:Float,_ x1:Float,_ z1:Float,_ width:Float,_ tint:V3,_ lifted:Bool=false) {
            let y:Float=lifted ? 0.082:0.014
            let a=ground(x0,z0,y),b=ground(x1,z1,y)
            let step=unit(cross(up,b-a))*width*0.5
            mesh.quad(a-step,b-step,b+step,a+step,tint,.mark,normal:up)
        }
        let chalk=rgb(0xd9d2b7)
        for side:Float in [-1,1] {
            for k in 0..<4 {
                let z=Float(k)*2.75-14.54
                line(6.18*side,z,10.75*side,z,0.097,chalk)
                line(6.18*side,z-0.29,6.18*side,z+0.29,0.097,chalk)
            }
            for k in 0..<3 {
                let z=Float(k)*2.75-13.16
                mesh.segment(ground(10.18*side,z-0.77,0.081),ground(10.18*side,z+0.77,0.081),0.164,salt,.stone,0.211)
                for off:Float in [-0.56,0.56] {
                    mesh.segment(ground(10.18*side,z+off-0.083,0.084),ground(10.18*side,z+off+0.083,0.084),0.174,dark,.metal,0.219)
                }
            }
        }
        if detail {
            let joint=rgb(0x686157)
            for i in 0...7 {
                let z=Float(i)*0.746-3.09
                line(-3.38,z,5.64,z,0.014,joint,true)
                for j in 0..<6 where i<7 {
                    let x=Float(j)*1.496-3.17+Float(i%2)*0.74
                    line(x,z,x,z+0.74,0.014,joint,true)
                }
            }
            for j in 0..<13 {
                let x=5.78+0.77*Float(j)
                line(x,-2.04,x,0.24,0.016,joint,true)
            }
            for j in 0..<26 {
                let x=mix(-3.4,5.67,Float(j)/26)
                mesh.segment(ground(x,-3.14,0.044),ground(x+0.342,-3.14,0.044),0.121,j%5==0 ? chalk:salt,.stone,0.09)
            }
        }
        let foot=v3(site.pole,atlas.contactY(site.pole))
        let wire=rgb(0x282826),top=foot+up*4.58
        mesh.t=Basis(foot)
        mesh.cylinder(V3(0,2.31,0),0.125,4.76,timber,9,.matte,top:0.086)
        mesh.box(V3(0,4.34,0),V3(0.108,0.19,0.84),timber)
        for h:Float in [0.24,2.61,4.33] {mesh.cylinder(V3(0,h,0),0.137,0.108,dark,8,.metal)}
        mesh.cylinder(V3(0,4.49,0),0.084,0.18,salt,8,.paint)
        func span(_ a:V3,_ b:V3,_ sag:Float) {
            let n=detail ? 10:5
            var last=a
            for j in 1...n {
                let t=Float(j)/Float(n)
                let next=lerp(a,b,t)-up*(4*t*(1-t)*sag)
                mesh.segment(last,next,detail ? 0.024:0.036,wire,.rubber)
                last=next
            }
        }
        span(root.at(V3(0,2.611,-0.14)),top,0.434)
        span(top,v3(site.cottage,atlas.contactY(site.cottage)+3.14),0.606)
    }
}

extension Mesh {
    func littleLamp(_ g:Game,_ eye:V2) {
        let site=g.catalog.keeper!,d=distance(site.post,eye)
        guard d<450,let asset=ArtLibrary.shared?["coastbook",d<83 ? 0:d<189 ? 1:2],
              let part=asset.parts.first(where:{$0.name=="bulb"}) else {return}
        let size=max(1,min(4,d*0.019))
        let position=Basis(site.lamp,pi).scaled(V3(repeating:size))
        drawPart(part,position,ArtPaint(lights:g.littleLight?.lit != false,bookBulb:true))
    }
}

extension TileBuilder {
    private func drystone(_ site:HeadKeeper) {
        guard let m=ArtLibrary.shared?["dyke",detail ? 0:1] else {return}
        var random=RNG(7512)
        // Keep roots flush to the mesh, including the stepped side roads.
        for wall in site.dykes {
            let p=wall.p,f=wall.across
            let y0=atlas.groundMesh(p-f*2),y1=atlas.groundMesh(p+f*2)
            var pose=Basis(v3(p,(y0+y1)*0.5),wall.yaw)
            pose.x.y=(y1-y0)*0.25
            let tint=random.range(0.92,1.05)
            let stone=ArtPaint(wall:rgb(0x837f72)*tint,stone:rgb(0xa29d8b)*tint,slate:rgb(0x464849),trim:rgb(0xb8ad96)*tint)
            mesh.drawModel(m,pose,stone)
        }
        guard medium else {return}
        for wall in site.dykes {
            let d=wall.p-site.post
            // Low moss and grass against the fence. Never put flowers
            // on the asphalt or in the approach to the signing desk.
            let outer:Float=d.y>=4.0 ? 1:d.x>0 ? -1:1
            let normal=abs(wall.across.y)>0.5 ? V2(d.x>0 ? 1:-1,0):V2(0,outer)
            for _ in 0..<4 {
                let p=wall.p+wall.across*random.range(-1.95,1.95)+normal*random.range(0.55,1.57)
                let name=random.chance(0.76) ? "heather":"gorse"
                let yaw=random.f()*tau,size=random.range(0.65,1.61),tone=random.range(0.11,0.96)
                if !atlas.paved(p) && w.edgeDistance(p)>1.32 &&
                    !atlas.markers.contains(where:{distance_squared($0.p,p)<4}) {
                    mesh.heath(name,v3(p,atlas.groundMesh(p)),yaw,size,tone,detail ? 0:1)
                }
            }
            if detail {
                for _ in 0..<16 {
                    let offset=random.range(-0.86,0.86)
                    let p=wall.p+wall.across*random.range(-1.96,1.96)+normal*(offset+(offset>0 ? 0.34:-0.34))
                    guard !atlas.paved(p),w.edgeDistance(p)>1.2 else {continue}
                    let colour=lerp(rgb(0x62662c),rgb(0xc4a766),random.f())
                    let name=random.chance(0.7) ? "bentgrass":"sedge"
                    mesh.meadow(name,v3(p,atlas.groundMesh(p)),random.range(-0.7,0.7),random.range(0.66,1.31),colour,rgb(0xdeb98a))
                }
            }
        }
    }
}
