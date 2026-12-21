import Foundation
import simd

extension TileBuilder {
    // Paint in road coordinates, including the shoulder camber. A projected
    // quadrilateral follows the asphalt even where the road changes grade.
    private func chalk(_ a:V2,_ b:V2,_ c:V2,_ d:V2,_ lift:Float,_ tint:V3) {
        let n=unit(V3(0,1,-gradeSlope(a.y)))
        mesh.quad(w.asphalt(a,lift),w.asphalt(b,lift),w.asphalt(c,lift),w.asphalt(d,lift),tint,.mark,normal:n)
    }
    private func line(_ a:V2,_ b:V2,_ width:Float,_ lift:Float,_ tint:V3) {
        let x=right(unit(b-a))*(width*0.5)
        chalk(a-x,b-x,b+x,a+x,lift,tint)
    }
    func stripes() {
        guard let crossings=atlas.zebraTiles[tile],let library=ArtLibrary.shared else {return}
        let white=rgb(0xf5edda)
        for z in crossings {
            let road=w.roads[z.id]
            let lift=road.surfaceLift+0.033
            let bars=Int(round(z.half/0.55))
            let step=(2*z.half-0.62)/Float(2*bars+1)
            for k in 0..<bars {
                let width=Float(2*k+1)*step-z.half+0.31
                chalk(z.point(width,-Zebra.paint),z.point(width,Zebra.paint),
                      z.point(width+step,Zebra.paint),z.point(width+step,-Zebra.paint),lift,white)
            }
            for side:Float in [-1,1] {
                let from=z.beacon(side)
                let yaw=yawOf(z.f)+(side<0 ? pi:0)
                if let model=library["belisha",lod] {
                    let stem=Basis(v3(from,atlas.contactY(from)),yaw)
                    mesh.drawModel(model,stem,ArtPaint(beacon:true))
                }
                // Tactile paving on the landings. Its top matches the
                // footway on the approach side to within 15 mm.
                if detail {
                    for j in 0...3 {
                        let left=Float(j)*0.89-1.78,right=left+0.871
                        let a=side*(z.half+0.24),b=side*(z.half+1.11)
                        let pad=rgb(j%2==0 ? 0xcbab7c:0xc2a071)
                        let y=road.surfaceLift+0.088
                        chalk(z.point(a,left),z.point(b,left),z.point(b,right),z.point(a,right),y,pad)
                        for row in 0...4 {for col in 0...4 {
                            let along=left+0.09+Float(row)*0.17
                            let across=a+side*(0.09+Float(col)*0.17)
                            let p=z.point(across,along)
                            mesh.t=Basis(w.asphalt(p,y),yaw)
                            mesh.cylinder(.zero,0.032,0.016,pad*0.86,4,.stone,top:0.024,cap:true)
                        }}
                    }
                }
                let back=side*Zebra.stop
                line(z.point(side*0.22,back),z.point((z.half-0.34)*side,back),0.26,lift,white)
                if !detail {continue}
                for column in [Float(0),z.half-0.72,-z.half+0.72] {
                    var previous:V2?
                    for k in 0...7 {
                        let pos=z.s+side*(4.71+Float(k)*1.72)
                        let sway:Float=k.isMultiple(of:2) ? -0.21:0.21
                        let q=road.sample(pos,offset:column+sway).p
                        if let p=previous {line(p,q,0.107,lift,white)}
                        previous=q
                    }
                }
                for k in -3...3 {
                    let p=z.point(z.half*Float(k)/4,side*(Zebra.paint+0.25))
                    mesh.t=Basis(w.asphalt(p,lift),yaw)
                    mesh.box(.zero,V3(0.104,0.025,0.106),white,.trim)
                }
            }
        }
        mesh.t = .identity
    }

    func giveWay(_ road:Road,_ start:Bool,_ ring:Bool) {
        let half=road.style.width*0.5
        let direction:Float=start ? -1:1
        let lift=road.surfaceLift+0.033
        func centre(_ d:Float,_ x:Float)->V2 {
            let q=road.sample(start ? d:road.meters-d)
            return q.p+right(q.f)*(x*direction)
        }
        let white=rgb(0xeee9d9)
        let begin:Float=ring ? 6.45:7.54
        let lanes=road.style.dual ? 2:1
        let laneWidth=(half-(lanes==2 ? 0.54:0))/Float(lanes)
        for lane in 0..<lanes {
            let x = -half+laneWidth*(Float(lane)+0.5)
            for k in 0...4 {
                let left=x+(Float(k)/5-0.5)*laneWidth+0.065
                let right=left+laneWidth*0.131
                for t in [begin,begin+0.56] {
                    chalk(centre(t,left),centre(t+0.23,left),centre(t+0.23,right),centre(t,right),lift,white)
                }
            }
            guard detail else {continue}
            let a=centre(begin+3.66,x-0.72),b=centre(begin+3.66,x+0.72),c=centre(begin+7.7,x)
            line(a,b,0.23,lift,white)
            line(b,c,0.16,lift,white)
            line(c,a,0.16,lift,white)
        }
        let stance:Float=begin+3.25
        let f=road.sample(start ? stance:road.meters-stance).f*direction
        let yaw=yawOf(f)+pi
        let p=centre(stance,-half-0.98)
        if w.edgeDistance(p)>0.47,atlas.obstruction(p,0.51)==V2.zero,
           let post=ArtLibrary.shared?["yieldpost",lod] {
            let y=atlas.contactY(p)
            mesh.t=Basis(v3(p,y),yaw)
            mesh.drawModel(post,mesh.t,ArtPaint())
            mesh.label("GIVE",V3(0,2.593,0.058),V2(0.58,0.208),0x161f28,0)
            mesh.label("WAY",V3(0,2.384,0.058),V2(0.407,0.182),0x161f28,0)
        }
        if ring && road.style.dual,let arrow=ArtLibrary.shared?["refuge",lod] {
            let point=centre(11.12,0)
            mesh.t=Basis(w.asphalt(point,lift),yaw)
            mesh.box(V3(0,0.061,-1.23),V3(0.86,0.128,2.57),rgb(0xb1a997),.stone)
            mesh.cylinder(V3(0,0.061,0),0.43,0.128,rgb(0xb1a997),10,.stone)
            mesh.drawModel(arrow,mesh.t.moved(V3(0,0.124,-0.24)),ArtPaint())
        }
    }

    func boundary(_ start:V2,_ end:V2,_ stone:Bool,_ index:Int) {
        let pitch=Float(4 << atlas.terrainLOD(tile,lod))
        let p=v3(start,atlas.groundMesh(start,pitch)),q=v3(end,atlas.groundMesh(end,pitch))
        let roll=atan2(q.y-p.y,distance(start,end))
        let root=Basis((p+q)*0.5,yawOf(unit(end-start))-pi*0.5,0,roll)
        if stone {mesh.dyke(p,q,root,index,detail)}
        else {mesh.hedge(p,q,root,index,detail)}
    }
}

// Enamel artwork. The source panels face local +Z, so the horizontal
// coordinate increases to the driver's right along local -X. Base ink,
// overprint and type are slightly separated for the long lens and RT.
private struct SignWriter {
    let mesh:Mesh
    let face:Basis
    let ground:Int
    let cream=0xfff9eb, maize=0xffcf3b, blue=0x125093
    private func point(_ p:V2,_ depth:Float)->V3 {face.at(V3(-p.x,p.y,0.133+depth))}
    private func wedge(_ a:V2,_ b:V2,_ c:V2,_ tint:Int,_ d:Float=0) {
        mesh.tri(point(a,d),point(b,d),point(c,d),rgb(tint),.reflectiveInk,normal:face.z)
    }
    private func patch(_ a:V2,_ b:V2,_ c:V2,_ e:V2,_ tint:Int,_ d:Float=0) {
        mesh.quad(point(a,d),point(b,d),point(c,d),point(e,d),rgb(tint),.reflectiveInk,normal:face.z)
    }
    private func line(_ a:V2,_ b:V2,_ width:Float,_ tint:Int,_ depth:Float=0) {
        let offset=right(unit(b-a))*(width*0.5)
        patch(a-offset,b-offset,b+offset,a+offset,tint,depth)
    }
    private func disk(_ p:V2,_ radius:Float,_ tint:Int,_ d:Float=0) {
        let ring=ringTables[16]
        for k in 0..<16 {wedge(p,p+ring[k]*radius,p+ring[k+1]*radius,tint,d)}
    }
    private func arrow(_ a:V2,_ b:V2,_ width:Float) {
        let f=unit(b-a), end=b-f*width*1.52, wing=right(f)*width*1.41
        line(a,end,width,cream)
        wedge(end-wing,end+wing,b,cream)
    }
    private func text(_ title:String,_ x:Float,_ y:Float,_ w:Float,_ h:Float,_ ink:Int) {
        mesh.label(title,V3(-x,y,0.155),V2(w,h),ink,ground,highway:true)
    }
    private func road(_ name:String,_ x:Float,_ y:Float,_ w:Float,_ h:Float) {
        let refs=name.components(separatedBy:" / ")
        if refs.count==2 {
            for k in 0...1 {
                let side:Float=k==0 ? 1:-1
                if x==0 {road(refs[k],side*0.868,y,1.522,h)}
                else {road(refs[k],x,y+side*0.225,w,h*0.795)}
            }
            return
        }
        let motorway=name.hasPrefix("M") && name.dropFirst().first?.isNumber==true || name.contains("(M)")
        if motorway {
            let radius=min(w*0.5,h*Float(name.count)*0.48+0.115)
            line(V2(x-radius,y),V2(x+radius,y),h*1.42,blue)
            text(name,x,y,2*radius-0.13,h,cream)
        } else {
            let numbered=name.contains(where:{$0.isNumber})
            text(numbered ? name:name.capitalized,x,y,w,h,numbered ? maize:cream)
        }
    }
    func diagram(_ title:String,_ exits:[String]) {
        let p=V2(0,3.20)
        let a=ringTables[24]
        // Break in the lower right quadrant indicates clockwise travel.
        for k in 0..<24 where !(8...10).contains(k) {
            patch(p+a[k]*0.293,p+a[k]*0.419,p+a[k+1]*0.419,p+a[k+1]*0.293,cream)
        }
        line(V2(0,2.43),V2(0,2.87),0.139,cream)
        arrow(V2(-0.355,p.y),V2(-1.01,p.y),0.132)
        arrow(V2(0.355,p.y),V2(1.01,p.y),0.132)
        arrow(V2(0,3.553),V2(0,3.858),0.124)
        road(exits[0],-1.872,p.y,1.48,0.344)
        road(exits[1],0,4.119,2.59,0.268)
        road(exits[2],1.872,p.y,1.48,0.344)
        text(title,0,4.642,5.08,0.411,cream)
    }
    func town(_ title:String,_ ref:String) {
        arrow(V2(-1.97,2.82),V2(-1.97,4.58),0.248)
        text(title,0.51,4.146,4.12,0.576,cream)
        road(ref,0.51,3.113,4.12,0.519)
    }
    func span(_ town:String,_ ref:String,_ next:String) {
        arrow(V2(-4.95,6.04),V2(-4.95,8.00),0.253)
        arrow(V2(4.95,6.04),V2(4.95,8.00),0.253)
        text(town,-1.31,7.584,5.52,0.69,cream)
        text(next,-1.31,6.438,5.52,0.52,cream)
        line(V2(1.814,5.891),V2(1.814,8.157),0.05,cream)
        text(ref,3.138,6.423,2.205,0.525,cream)
        for side:Float in [-1,1] {
            line(V2(3.138+side*0.236,7.09),V2(3.138+side*0.135,8.059),0.114,cream)
            line(V2(3.138+side*0.42,7.408),V2(3.138+side*0.42,7.719),0.075,cream)
        }
        line(V2(2.54,7.674),V2(3.736,7.674),0.103,cream)
    }
    // Small regional badges, redrawn as solid shapes so they also appear
    // in mirrors and in the ray scene. All share the same baseline.
    func region(_ i:Int) {
        let (county,district)=RoadGuide.counties[i]
        let x:Float = -1.255
        line(V2(-0.535,1.65),V2(-0.535,3.01),0.025,cream)
        text(county,0.735,2.64,2.28,0.334,cream)
        line(V2(0.058,2.30),V2(1.411,2.30),0.023,maize)
        text(district,0.735,1.994,2.29,0.181,0xffd786)
        let mist=0x9cd8cb
        func waves() {
            for k in 0..<6 {
                let dx=Float(k)*0.175
                let dy=Float(k%2)*0.086
                line(V2(x-0.525+dx,1.786+dy),V2(x-0.35+dx,1.872-dy),0.068,mist)
            }
        }
        switch i {
        case 0,14:
            waves()
            patch(V2(x-0.195,1.998),V2(x-0.108,2.622),V2(x+0.108,2.622),V2(x+0.195,1.998),cream)
            line(V2(x-0.217,2.571),V2(x+0.217,2.571),0.07,cream)
            line(V2(x,2.665),V2(x,2.816),0.17,maize)
            wedge(V2(x-0.171,2.87),V2(x,3.029),V2(x+0.171,2.87),cream)
            if i==14 {line(V2(x-0.161,2.283),V2(x+0.161,2.283),0.137,0xe55135,0.006)}
            for s:Float in [-1,1] {
                wedge(V2(x+s*0.17,2.735),V2(x+s*0.54,2.618),V2(x+s*0.54,2.86),maize)
            }
        case 2:
            for s:Float in [-1,1] {line(V2(x+s*0.305,1.957),V2(x+s*0.268,2.729),0.216,cream)}
            line(V2(x-0.484,2.837),V2(x+0.484,2.837),0.178,cream)
            line(V2(x-0.542,1.882),V2(x+0.542,1.882),0.094,mist)
        case 3:
            // Horse on the chalk escarpment.
            line(V2(x-0.401,2.52),V2(x+0.233,2.411),0.166,cream)
            line(V2(x+0.199,2.377),V2(x+0.314,2.772),0.124,cream)
            line(V2(x+0.279,2.761),V2(x+0.542,2.659),0.132,cream)
            for s:Float in [-1,1] {
                line(V2(x+s*0.19,2.424),V2(x+s*0.402,2.118),0.083,cream)
            }
            line(V2(x-0.518,1.854),V2(x+0.525,2.009),0.104,mist)
        case 4:
            let p=V2(x,2.351)
            for k in 0..<16 {
                let a=ringTables[16]
                patch(p+a[k]*0.228,p+a[k]*0.343,p+a[k+1]*0.343,p+a[k+1]*0.228,cream)
            }
            for d in ringTables[4].prefix(4) {line(p+d*0.286,p+d*0.542,0.108,cream)}
            disk(p,0.138,maize)
        case 5,6:
            for k in 0...2 {
                let a=x-0.404+0.284*Float(k)
                wedge(V2(a,2.278),V2(a+0.292,2.493),V2(a+0.292,2.274),cream)
            }
            line(V2(x-0.433,2.105),V2(x+0.454,2.105),0.372,cream)
            line(V2(x-0.313,2.315),V2(x-0.313,2.897),0.129,cream)
            line(V2(x-0.398,2.872),V2(x-0.219,2.872),0.093,cream)
            for k in 0...2 {
                let a=x-0.264+0.28*Float(k)
                line(V2(a,2.051),V2(a,2.216),0.126,ground,0.005)
            }
            if i==6 {line(V2(x-0.533,1.817),V2(x+0.534,1.817),0.071,maize)}
        case 7:
            let p=V2(x,2.338)
            for d in ringTables[5].prefix(5) {disk(p+d*0.281,0.238,cream)}
            disk(p,0.247,ground,0.005);disk(p,0.164,maize,0.012)
        case 9:
            line(V2(x-0.426,2.013),V2(x+0.428,2.704),0.127,cream)
            line(V2(x-0.426,2.704),V2(x+0.428,2.013),0.127,cream)
        case 10,13:
            waves()
            patch(V2(x-0.39,1.996),V2(x-0.559,2.24),V2(x+0.531,2.24),V2(x+0.328,1.996),maize)
            wedge(V2(x-0.434,2.321),V2(x-0.04,2.991),V2(x-0.04,2.321),cream)
            wedge(V2(x+0.038,2.321),V2(x+0.038,2.834),V2(x+0.412,2.321),mist)
        default:
            disk(V2(x-0.312,2.698),0.158,maize)
            wedge(V2(x-0.397,2.127),V2(x+0.132,2.896),V2(x+0.562,2.127),cream)
            wedge(V2(x-0.555,2.037),V2(x-0.229,2.486),V2(x+0.224,2.037),mist,0.005)
            if i==8 || i==12 {waves()}
            else {line(V2(x-0.472,1.884),V2(x+0.444,1.884),0.064,maize)}
        }
    }
}

extension Mesh {
    func directionBoard(_ board:GuideSign) {
        guard let model=ArtLibrary.shared?[board.form.rawValue,lod] else {return}
        let ground:Int
        switch board.legend {
        case .county(let i):
            ground=[0x1a2f3b,0x155756,0x245245,0x24495f,0x224b71,
                    0x61322d,0x263752,0x214568,0x254739,0x125595,
                    0x17526a,0x2a5341,0x304861,0x234f59,0x253750][i]
        case .portal:ground=0x154c82
        default:ground=0x095241
        }
        let root=Basis(board.root,board.yaw)
        t=root
        defer {t = .identity}
        drawModel(model,root,ArtPaint(paint:rgb(ground)))
        let position=board.cantilever ? root.moved(V3(0,3.25,0)):root
        t=position
        let writer=SignWriter(mesh:self,face:position,ground:ground)
        switch board.legend {
        case .route(let title,let ref):writer.town(title,ref)
        case .portal(let title,let ref,let next):writer.span(title,ref,next)
        case .circle(let title,let exits):writer.diagram(title,exits)
        case .county(let i):writer.region(i)
        }
    }
}
