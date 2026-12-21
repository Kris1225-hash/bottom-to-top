import Foundation
import simd

// Cut a convex, clockwise road panel against the triangles already used
// for the park. Interpolate their height so there are no buried white
// lines, even across tile boundaries or through the lip of the footway.
private struct RedPanel {
    let mesh:Mesh
    let floor:ForestFloor
    let detail:Bool
    func draw(_ a:V2,_ b:V2,_ c:V2,_ d:V2,_ color:V3,_ material:Paint,_ lift:Float,_ lip:Int?=nil) {
        let lo=(simd_min(simd_min(a,b),simd_min(c,d))-floor.origin)/floor.pitch
        let hi=(simd_max(simd_max(a,b),simd_max(c,d))-floor.origin)/floor.pitch
        let n=floor.steps
        guard lo.max()<Float(n),hi.min()>0 else {return}
        let x0=max(0,Int(lo.x)),x1=min(n-1,Int(hi.x))
        let z0=max(0,Int(lo.y)),z1=min(n-1,Int(hi.y))
        let rim=[a,b,c,d,a]
        func emit(_ aa:V3,_ bb:V3,_ cc:V3) {
            var poly=[aa,bb,cc]
            func clip(_ point:V2,_ normal:V2,_ keep:Bool=true) {
                guard var prev=poly.last else {return}
                var out=[V3]()
                var h=dot(xz(prev)-point,normal)
                for q in poly {
                    let m=dot(xz(q)-point,normal)
                    if m*h<0 {out.append(lerp(prev,q,h/(h-m)))}
                    if keep ? m>=0:m<=0 {out.append(q)}
                    prev=q;h=m
                }
                poly=out
            }
            for i in 0..<4 {
                clip(rim[i],right(rim[i+1]-rim[i]))
                if poly.count<3 {return}
            }
            func at(_ p:V3)->V3 {v3(xz(p),Redway.surface(xz(p),p.y)+lift)}
            func submit() {
                guard poly.count>=3 else {return}
                if let lip {
                    let start=rim[lip],edge=unit(rim[lip+1]-start)
                    var prev=poly.last!
                    for q in poly {
                        defer {prev=q}
                        if abs(cross2(xz(prev)-start,edge))>0.0016 ||
                           abs(cross2(xz(q)-start,edge))>0.0016 ||
                           distance_squared(q,prev)<0.000009 {continue}
                        mesh.quad(at(prev),prev-up*0.012,q-up*0.012,at(q),color*0.81,.stone)
                    }
                }
                let u=at(poly[0])
                for i in 2..<poly.count {
                    let v=at(poly[i-1]),w=at(poly[i])
                    if cross(v-u,w-u).y>0.000004 {
                        mesh.tri(u,v,w,color,material)
                    }
                }
            }
            if a.x<5447 && a.y>8580 {
                for seam:Float in [8584.32,8587.84] {
                    let save=poly
                    clip(V2(0,seam),V2(0,1),false)
                    submit()
                    poly=save
                    clip(V2(0,seam),V2(0,1))
                }
            }
            submit()
        }
        for z in z0...z1 {for x in x0...x1 {
            let k=z*(n+1)+x
            let aa=floor.nodes[k].p,bb=floor.nodes[k+n+1].p,cc=floor.nodes[k+n+2].p,dd=floor.nodes[k+1].p
            emit(aa,bb,cc);emit(aa,cc,dd)
        }}
    }
    let white=rgb(0xf8e9c4)
    func stroke(_ a:V2,_ b:V2,_ width:Float) {
        let side=right(unit(b-a))*(width*0.5)
        draw(a-side,b-side,b+side,a+side,white,.mark,0.012)
    }
    func badge(_ p:V2,_ f:V2) {
        let r=right(f)
        func at(_ x:Float,_ y:Float)->V2 {p+r*x+f*y}
        // Hollow painted wheels, top tube, bars and saddle.
        for tail:Float in [-0.642,0.642] {
            let o=at(0,tail)
            for j in 0..<12 {
                let a=dir(Float(j)*tau/12),b=dir(Float(j+1)*tau/12)
                draw(o+a*0.356,o+b*0.356,o+b*0.269,o+a*0.269,white,.mark,0.012)
            }
        }
        let rear=at(0,-0.642),nose=at(0,0.642),bb=at(-0.153,-0.158)
        let top=at(0.382,-0.284),stem=at(0.37,0.435)
        stroke(rear,top,0.079);stroke(rear,bb,0.079);stroke(bb,top,0.084)
        stroke(bb,stem,0.079);stroke(top,stem,0.079);stroke(nose,at(0.56,0.375),0.087)
        stroke(at(0.52,0.21),at(0.52,0.46),0.077)
        stroke(at(0.48,-0.52),at(0.48,-0.16),0.088)
        stroke(top,at(0.49,-0.33),0.085)
    }
    func sew(_ lane:Redway.Branch) {
        let nodes=lane.nodes
        let stripe=rgb(0xceaf97)
        let edge=rgb(0x744438)
        let red=rgb(0xa64434)
        func miter(_ i:Int)->V2 {
            let a=nodes[max(0,i-1)],b=nodes[i],c=nodes[min(i+1,nodes.count-1)]
            let first=unit(b-a),next=unit(c-b),bisect=unit(first+next)
            return right(bisect)/max(0.68,dot(bisect,i>0 ? first:next))
        }
        var arc:Float=0,paint:Float=3.89,bike:Float=lane == .entry ? 17.3:20.15
        for i in 1..<nodes.count {
            let a=nodes[i-1],b=nodes[i],r=miter(i-1),s=miter(i)
            let wa=Redway.width(a),wb=Redway.width(b)
            let f=unit(b-a),span=distance(a,b)
            let junction=(lane == .cut || lane == .avenue) && arc<9.5
            draw(a-r*wa,b-s*wb,b+s*wb,a+r*wa,red,.road,0)
            for sign:Float in [-1,1] {
                if junction && (lane == .cut ? sign<0:sign>0) {continue}
                func trim(_ lower:Float,_ upper:Float,_ tint:V3,_ h:Float,_ m:Paint) {
                    let u=sign>0 ? upper:lower,v=sign>0 ? lower:upper
                    draw(a+r*((wa-u)*sign),b+s*((wb-u)*sign),
                         b+s*((wb-v)*sign),a+r*((wa-v)*sign),tint,m,h,m == .stone ? (sign>0 ? 2:0):nil)
                }
                trim(-0.072,0.027,edge,0.004,.stone)
                if detail {trim(0.048,0.112,stripe,0.008,.mark)}
            }
            if detail {
                while paint<arc+span {
                    if !junction && (abs(bike-paint)>1.6) {
                        let o=a+f*(paint-arc)
                        stroke(o-f*0.39,o+f*0.39,0.074)
                    }
                    paint+=3.66
                }
                while bike<arc+span {
                    let p=a+f*(bike-arc)
                    if abs(p-floor.origin-V2(repeating:64)).max()<67 {
                        badge(p-right(f)*0.87,f)
                        badge(p+right(f)*0.87,-f)
                    }
                    bike+=47.58
                }
            }
            arc+=span
        }
    }
}

extension TileBuilder {
    func redway(_ nodes:[TerrainPoint],_ steps:Int) {
        guard Redway.near(tile.mid,66) else {return}
        let panel=RedPanel(mesh:mesh,floor:ForestFloor(nodes,tile,steps),detail:detail)
        Redway.Branch.allCases.forEach(panel.sew)
        let floor=panel.floor
        for link in atlas.redwayWalks where abs(link.p-tile.mid).max()<85 {
            let tint=rgb(link.half<1.13 ? 0xa69e92:0xb0a899)
            YardStrip(p:link.p,f:link.f,half:link.half,depth:link.depth,color:tint).draw(floor,mesh,0.019)
            if !detail {continue}
            for sign:Float in [-1,1] {
                let rim=link.p+right(link.f)*((link.half-0.076)*sign)
                YardStrip(p:rim,f:link.f,half:0.049,depth:link.depth,color:rgb(0x7d7263)).draw(floor,mesh,0.024)
            }
        }
    }
}

extension Mesh {
    func filmCan(_ at:Basis,_ far:Bool,_ level:Int=0) {
        guard let tin=ArtLibrary.shared?["filmcan",level] else {return}
        let tone=ArtPaint(paint:rgb(far ? 0xb73629:0x116c72),accent:rgb(0xffecca))
        drawModel(tin,at,tone)
    }

    // Lightly sagging festoons hang alongside, never through the throw.
    func festoon(_ a:V3,_ b:V3,_ n:Int) {
        let dark=rgb(0x172d30)
        t = .identity
        var previous=a
        for i in 1...n {
            let f=Float(i)/Float(n)
            let p=lerp(a,b,f)-up*(1.71*f*(1-f))
            segment(previous,p,0.019,dark,.rubber)
            previous=p
            if i<n {
                let tint=[0xffe0a0,0xffce75,0xff8450,0xffdfa4,0x5accc7][i%5]
                if lod==0 {cylinder(p-up*0.041,0.033,0.088,dark,5,.rubber)}
                cylinder(p-up*0.117,0.059,0.091,rgb(tint),lod==0 ? 6:4,.lamp,top:0.047)
            }
        }
    }
}
extension TileBuilder {
    func redwayGarden(_ props:[Redway.Prop]) {
        guard let book=ArtLibrary.shared else {return}
        defer {mesh.t = .identity}
        for item in props {
            let p=item.p
            if !medium && item.item != .limetree {continue}
            var root=Basis(v3(p,atlas.contactY(p)),item.yaw)
            var name=item.item.rawValue
            var tone=ArtPaint()
            switch item.item {
            case .hebe:
                tone.accent=rgb([0xb0c360,0xcb7f57,0xa4b343,0xc08e47,0x60975e][item.tint%5])
                if item.tint%2==0 {root=root.moved(.zero,pi)}
            case .maytree:
                var dice=RNG(item.tint)
                let diameter=dice.range(0.92,1.067)
                root=root.scaled(V3(diameter,dice.range(0.956,1.1),diameter))
                let mass=lerp(rgb(0x536d31),rgb(0x76924a),dice.f())
                tone.wall=mass
                tone.trim=lerp(mass,rgb(0xb9c465),0.57)
                tone.door=mass*0.61
                tone.highland=true
                tone.paint=rgb([0xf6aaa8,0xfff7da,0xe6808b,0xfcb2b8][item.tint%4])
            case .limetree:
                let pitch=Float(4 << atlas.terrainLOD(tile,lod))
                root.p.y=atlas.groundMesh(p,pitch)
                var dice=RNG(item.tint)
                let lime=item.tint%4 != 0
                let level=dice.range(0.06,0.9)
                let green=lime ? lerp(rgb(0x364e27),rgb(0x7e9347),level):lerp(rgb(0x1f4530),rgb(0x537e36),level)
                let sun=lerp(green,rgb(lime ? 0xd0dd72:0x9bcc53),0.42)
                tone=ArtPaint(wall:green,stone:lerp(rgb(0x544131),rgb(0x846546),level),
                              door:green*0.53+0.012,trim:sun,accent:sun*1.17,highland:true)
                if !lime {name="hornbeam"}
                let wide=dice.range(0.89,1.24)
                root=root.scaled(V3(wide,dice.range(0.78,1.34),wide))
            case .lantern:continue
            case .clubseat:tone.paint=rgb(item.tint)
            case .rushbox:
                tone.paint=rgb(item.tint);tone.accent=rgb(0xf6bc5a)
                mesh.t=root
                mesh.label(item.text,V3(0,1.863,0.45),V2(1.31,0.171),0x162737)
                if let locker=book[name,lod] {
                    mesh.drawPart(locker[joint:"body"],root,tone)
                }
                continue
            case .reelpost:
                mesh.t=root
                mesh.label(item.text,V3(0,1.5935,0.081),V2(0.965,0.185),0xffefcc)
            case .streetlamp:
                name="courtlamp"
                mesh.lamps.append(root.at(V3(0,3.62,0)))
            case .planter:
                name="courtbed"
                root=root.scaled(V3(0.995,1,0.991))
                tone.paint=rgb([0x926ea7,0xb46254,0x6d6493,0xaf91ba][Int(p.x*4)%4])
            case .bench:
                if p.y>8475 {
                    mesh.filmCan(root.moved(V3(0.29,0.471,0.076),0.16),false,lod)
                    mesh.filmCan(root.moved(V3(-0.168,0.471,0.079),-0.48),true,lod)
                }
            default:break
            }
            if let model=book[name,lod] {mesh.drawModel(model,root,tone)}
        }
        if medium && Tile(Redway.lantern)==tile {
            let y=Redway.hall+3.45
            for x:Float in [5469.55,5480.76] {
                mesh.festoon(V3(x,y,8464.6),V3(x,y,8473.75),12)
                mesh.festoon(V3(x,y,8473.75),V3(x,y,8481.4),10)
            }
            mesh.festoon(V3(5469.55,y,8481.4),V3(5480.76,y,8481.4),15)
        }
    }
}

extension Mesh {
    func pictureShow(_ s:Run,_ eye:V2) {
        guard let book=ArtLibrary.shared else {return}
        let old=t
        defer {t=old}
        for (box,yaw,height,far) in [(Redway.westBox,pi,Float(15.128),false),
                                    (Redway.eastBox,pi/2,Float(15.151),true)] {
            let d=distance_squared(eye,box)
            guard d<sq(288) else {continue}
            let at=Basis(v3(box,height),yaw)
            let lod=d<sq(29) ? 0:1
            if let m=book["rushbox",lod] {
                let part=m[joint:"shutter"]
                let cut=s.job?.film
                let reveal=cut?.far==far && s.job?.stage==0 ? ease(0,0.49,cut?.shutter ?? 0):0
                drawPart(part,at.moved(part.pivot+up*reveal*0.533),ArtPaint())
                if reveal>0 {filmCan(at.moved(V3(0,1.012,0.121),0.24),far,lod)}
            }
        }
        if eye.y>Redway.screen.y && distance_squared(eye,Redway.screen)<sq(133) {pictureLettering(s)}
        let d=distance_squared(eye,Redway.lantern)
        if d<sq(82) {
            let full=s.show != nil || s.job?.film != nil || s.hasReel
            for (i,item) in Redway.audience.enumerated() where full || i<6 {
                let k=[16,5,33,11,2,15,9,0,19,27,6,17,24,10,1,28,8,13][i]
                let p=item.p-dir(item.yaw)*0.071
                let height:Float=0.952+Float(k%5)*0.019
                let head=clamp(angle(yawOf(Redway.screen-p)-item.yaw),-0.37,0.37)
                let eyes=head+sin(s.clock*0.71+Float(k))*0.048
                let y=Redway.hall+(1-height)*0.44
                human(v3(p,y),item.yaw,0,0,k,height,detail:d<sq(18),time:s.clock,glance:eyes,seated:true)
            }
        }
        if d<sq(224),let lamp=book["lantern",d<sq(32) ? 0:1] {
            let at=Basis(v3(Redway.lantern,Redway.hall))
            let turns=(s.show?.frames ?? 0)*0.217
            for part in lamp.parts {
                let spin:Float=part.name=="body" ? 0:part.name=="feed" ? turns:turns*1.28
                drawPart(part,at.moved(part.pivot,0,spin),ArtPaint())
            }
        }
    }
}

extension Mesh {
    // Use only the unbroken walls behind the recessed ground-floor
    // arcade. Each side terminates 2.2 m short of the street face.
    func gardenLobby(_ lot:Lot,_ plan:StreetPlan,_ bay:Int,_ tone:ArtPaint) {
        guard let book=ArtLibrary.shared else {return}
        var trim=tone
        trim.trim=lerp(tone.wall,rgb(0x577280),0.48)
        trim.rooms=true
        for face in Redway.panels(lot,plan,bay) {
            guard let panel=book[face.work.rawValue,lod] else {continue}
            let fitX=face.fitX,fitY=face.fitY
            let root=Basis(v3(face.p+face.f*0.007,lot.height),yawOf(face.f))
            drawModel(panel,root.scaled(V3(fitX,fitY,1)),trim)
            t=root
            if face.work != .lobby {
                box(V3(0,3.46*fitY+0.04,0.074),V3(fitX*9.56,0.11,0.185),rgb(0x293338),.metal)
                box(V3(0,3.46*fitY-0.024,0.132),V3(fitX*9.33,0.018,0.053),rgb(0xffe4a3),.lamp)
                lamps.append(root.at(V3(0,3.46*fitY-0.051,0.286)))
            } else if lod==0 {
                // Dark rain hood with a pale soffit and a brass drip.
                box(V3(0,2.315*fitY,0.438),V3(2.61*fitX,0.095,0.91),rgb(0x32414d),.metal)
                box(V3(0,2.304*fitY,0.894),V3(2.59*fitX,0.045,0.055),rgb(0xcb9d5c),.metal)
                box(V3(0,2.261*fitY,0.39),V3(1.884*fitX,0.024,0.4),rgb(0xffdfa5),.lamp)
            }
        }
        t = .identity
    }
}
