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
