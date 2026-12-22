import Foundation
import simd

/// The tailored shell has cut-in shoulders and a gathered elastic skirt.
/// Its templates are local metres and contain no world or GPU resources.
enum CairnCanvas {
    struct Point {
        let p:V3
        let grain:Float
        let outer:Float
    }
    struct Net {
        let vertices:[Point]
        let columns,rows:Int
        subscript(_ row:Int,_ column:Int)->Point {vertices[row*columns+column]}
    }
    private struct Section {
        let z,width,roof,top,belt:Float
        init(_ z:Float,_ width:Float,_ roof:Float,_ top:Float,_ belt:Float) {
            self.z=z;self.width=width;self.roof=roof;self.top=top;self.belt=belt
        }
    }
    // The long estate roof and the bonnet break follow Cairn's authored
    // proportions. The shoulder lugs keep the cover off the mirrors.
    private static let profile=[
        Section(-2.52,0.91,0.65,0.58,0.49),
        Section(-2.42,0.98,0.67,1.115,0.87),
        Section(-2.30,1.01,0.67,1.464,0.941),
        Section(-2.14,1.025,0.65,1.48,0.974),
        Section(-1.84,1.038,0.66,1.50,0.980),
        Section(-1.51,1.050,0.67,1.50,0.983),
        Section(-1.13,1.042,0.67,1.51,0.975),
        Section(-0.69,1.034,0.68,1.52,0.951),
        Section(-0.30,1.028,0.68,1.50,0.938),
        Section(0.10,1.038,0.66,1.465,0.941),
        Section(0.39,1.085,0.67,1.315,0.975),
        Section(0.61,1.090,0.72,1.195,1.015),
        Section(0.83,1.055,0.75,1.081,0.939),
        Section(1.11,1.038,0.79,1.001,0.926),
        Section(1.50,1.045,0.80,0.964,0.911),
        Section(1.88,1.018,0.79,0.914,0.851),
        Section(2.19,0.991,0.76,0.833,0.748),
        Section(2.40,0.947,0.72,0.727,0.637),
        Section(2.50,0.879,0.65,0.49,0.426)
    ]
    private static let rows=[
        Array(profile.indices),[0,2,3,5,7,9,11,12,14,16,18],[0,2,4,7,9,12,15,18]
    ]
    private static let spokes=[
        Array(0...14),[0,2,4,6,7,8,10,12,14],[0,3,6,7,8,11,14]
    ]
    private static let nets:[Net]=CairnSheets.sites.flatMap { site in
        (0...2).map{bake(site,$0)}
    }

    private static func extra(_ shape:CairnSheets.Shape,_ x:Float,_ z:Float)->V2 {
        switch shape {
        case .plain:return .zero
        case .box:
            let span=ease(-1.73,-1.47,z)*(1-ease(-0.25,0.08,z))
            return V2(0.32*span*(1-ease(0.38,0.59,abs(x))),0)
        case .canoe:
            let span=ease(-2.45,-1.60,z)*(1-ease(0.24,1.24,z))
            return V2(0.34*span*(1-ease(0.11,0.45,abs(x+0.15))),0)
        case .ladder:
            let span=ease(-2.17,-1.83,z)*(1-ease(0.01,0.56,z))
            let rail=1-ease(0.045,0.23,abs(abs(x-0.11)-0.22))
            let rung=0.004*max(0,cos(z*19))
            return V2((0.117+7*rung)*span*rail,0)
        case .spoiler:
            let lip=(1-ease(0.05,0.31,abs(z+2.22)))*(1-ease(0.66,0.91,abs(x)))
            return V2(0.18*lip,-0.032*lip)
        case .lifebelt:
            let band=1-ease(0.058,0.21,abs(abs(x)-0.255))
            return V2(0,-0.177*band*(1-ease(-2.46,-2.19,z)))
        case .wrappedRails:
            let band=1-ease(0.027,0.18,abs(abs(x)-0.51))
            return V2(0.093*band*ease(-1.97,-1.62,z)*(1-ease(-0.17,0.18,z)),0)
        }
    }

    private static func bake(_ site:CairnSheets.Site,_ lod:Int)->Net {
        let rows=Self.rows[lod],spokes=Self.spokes[lod]
        var points=[Point]()
        points.reserveCapacity(rows.count*spokes.count)
        let phase=Float(site.stitch)*0.971
        for row in rows {
            let r=profile[row]
            for col in spokes {
                let k=abs(col-7),side:Float=col<7 ? -1:1
                let xs:[Float]=[0,r.roof*0.32,r.roof*0.66,r.roof*0.94,
                                 mix(r.roof,r.width,0.44),r.width,r.width+0.031,r.width-0.067]
                let ys:[Float]=[r.top,r.top-0.007,r.top-0.019,r.top-0.045,
                                 mix(r.belt,r.top,0.47),r.belt-0.037,r.belt*0.53+0.019,0.178]
                let x=xs[k]*side,y=ys[k]
                let warp=sin(r.z*10.9+side*0.81+phase)+0.54*sin(r.z*18.1-Float(k)*0.92+phase)
                let pinch=sin(r.z*6.92-side*1.36-phase)*sin(Float(k)*0.94)
                let fold=ease(3.4,7,Float(k))
                let set=extra(site.shape,x,r.z)
                let wrinkle=(0.009*warp+0.012*pinch)*(0.25+fold)
                let bottom=k==7 ? 0.016*sin(r.z*19.6+phase):0
                let end=(r.z<0 ? -1:1)*0.026*sin(Float(k)*0.8+phase)
                let v=V3(x+side*wrinkle*fold,y+set.x+wrinkle+bottom,r.z+set.y+end*fold)
                let grain=0.95+0.09*sin(r.z*7.73+Float(k)*0.83+phase)*fold+0.027*warp
                points.append(Point(p:v,grain:grain,outer:fold))
            }
        }
        return Net(vertices:points,columns:spokes.count,rows:rows.count)
    }

    static func net(_ site:CairnSheets.Site,_ lod:Int)->Net {nets[site.id*3+clamp(lod,0,2)]}
    static func deformed(_ node:Point,_ pose:CairnSheets.Pose,_ seconds:Float,_ empty:Bool)->V3 {
        let p=node.p
        let loose=ease(0.25,1,node.outer)
        let flutter=sin(p.z*9.24+seconds*12.3+p.x*2.1)*pose.ripple
        let sway=V3(0.059*sign(p.x)*loose,0.018+loose*0.042,0.025*loose)*flutter
        guard pose.peel>0.001 else {return p+sway}
        let draw=sat(pose.peel+(0.17-p.z*0.07)*sin(pi*pose.peel))
        let fold=sin(p.z*11.4+p.x*14.8)
        let space=empty ? Float(0.91):0.23
        let edge=empty ? Float(0.20):1.33
        let target=V3(p.x*space+pose.foldSide*edge,
                      0.019+0.054*(0.5+0.5*fold)+0.023*node.outer,
                      p.z*(empty ? 0.93:0.63)-0.36*(empty ? 0:1))
        var q=lerp(p,target,draw)+sway*(1-draw)
        q.y+=0.36*sin(pi*draw)*loose
        return q
    }
}

struct CairnSheetView {
    private let eye,f,x,y:V3
    private let sx,sy:Float
    init(_ view:Viewpoint,aspect:Float) {
        eye=view.eye;f=view.forward;x=view.horizontal;y=view.vertical
        sy=tan(view.fov*0.5);sx=sy*max(0.5,aspect)
    }
    func sees(_ centre:V3,radius:Float)->Bool {
        let q=centre-eye,z=dot(q,f)
        return z > -radius && abs(dot(q,x))<=z*sx+radius*(1+sx)
            && abs(dot(q,y))<=z*sy+radius*(1+sy)
    }
}

struct CairnSheetDrawStats {
    var close=0,middle=0,far=0,culled=0,beacons=0
}

enum CairnSheetPreview {
    static var roof:Viewpoint {
        Viewpoint(eye:v3(MultiStorey.at(-25.8,-6.1),24.46),target:V3(5660,15,8558),fov:0.96)
    }
    static func threeQuarter(_ c:Catalog,_ site:CairnSheets.Site)->Viewpoint {
        let at=v3(site.p,c.contactY(site.p)),root=Basis(at,site.yaw)
        return Viewpoint(eye:root.at(V3(4.8,2.52,-6.3)),target:root.at(V3(0,0.72,0)),fov:0.79)
    }
}

extension Mesh {
    private static let sheetsSkin:BodySkin? = ArtLibrary.shared?[Vehicle.cairn.asset,1].map {
        BodySkin(.cairn,$0[joint:"body"])
    }
    private static let sheetGround=[0x646763,0x9a927f,0x8e8c85,0x8b826e]

    func cairnSaleCard(_ shell:Basis) {
        let old=t
        defer {t=old}
        // A clipped dealer card on the left rear side glass. It follows
        // the sprung body, including after the player takes the car.
        t=shell.moved(V3(-0.767,1.147,-1.21),-pi/2,0.49,0.056)
        let paper=rgb(0xdccca1),ink=0x294641
        box(.zero,V3(0.39,0.161,0.014),paper,.matte)
        for x:Float in [-0.163,0.163] {
            box(V3(x,0.071,0.011),V3(0.046,0.066,0.008),rgb(0xc4bfa1),.matte)
        }
        label("EX DEMO",V3(0,0.001,0.010),V2(0.331,0.097),ink,0xdccca1)
    }

    /// Draw pad treatment on the tile stream, once per LOD. The sheet
    /// itself is a dynamic actor and never lives in the tile mesh.
    func cairnSheetPads(_ c:Catalog,_ tile:Tile,_ lod:Int) {
        let before=t
        defer {t=before}
        t = .identity
        for site in CairnSheets.atlasSites(tile) {
            let slab=CairnSheets.surface(c,site)
            let tint=rgb(Self.sheetGround[site.pavement.rawValue])
            let material:Paint
            switch site.pavement {
            case .asphalt:material = .road
            case .paving:material = .paving
            case .setts:material = .flagstone
            case .gravel:material = .gravel
            }
            quad(slab.a,slab.b,slab.c,slab.d,tint,material)
            if lod==0 {
                for (a,b) in [(slab.a,slab.b),(slab.c,slab.d)] {
                    quad(a,a-up*0.19,b-up*0.19,b,tint*0.68,.stone)
                    segment(a+up*0.023,b+up*0.023,0.084,tint*1.13,.stone,0.044)
                }
                let along=unit(slab.b-slab.a)
                for j:Float in [0.14,0.34,0.66,0.86] {
                    let a=lerp(slab.a,slab.b,j)+up*0.004
                    quad(a,a+along*0.051,lerp(slab.d,slab.c,j)+along*0.051+up*0.004,
                         lerp(slab.d,slab.c,j)+up*0.004,tint*0.81,.matte,normal:up)
                }
            }
        }
    }

    /// The caller can pass the normal camera or the west rooftop test
    /// shot. A small near radius preserves mirror and contact shadows.
    @discardableResult func cairnCity(_ c:Catalog,_ scene:CairnSheets.Scene,_ motion:CairnSheets.Motion,
                                      _ cam:Viewpoint,aspect:Float=16/9,daylight:Float=0)->CairnSheetDrawStats {
        let before=t
        defer {t=before}
        let view=CairnSheetView(cam,aspect:aspect)
        let p=xz(cam.eye)
        var stats=CairnSheetDrawStats()
        guard abs(p.x-5420)<1550 && abs(p.y-8580)<1400 else {return stats}
        for site in CairnSheets.sites {
            let d=distance_squared(site.p,p)
            if d>sq(1100) {stats.culled+=1;continue}
            let pose=CairnSheets.pose(site,scene,motion)
            let centre=v3(site.p,16.0)
            let onCamera=view.sees(centre,radius:4.8)
            if !onCamera && d>sq(34) {stats.culled+=1;continue}
            let slab=CairnSheets.surface(c,site)
            let datum=slab.height(at:site.p) ?? 15.02
            if d<sq(245) {
                let level=d<sq(28) && onCamera ? 0:d<sq(89) && onCamera ? 1:2
                switch level {case 0:stats.close+=1;case 1:stats.middle+=1;default:stats.far+=1}
                let cover=sheetFrame(slab,site,site.p,datum)
                drawCanvas(site,pose,cover,scene,level)
                if pose.present && pose.peel>0.09 {
                    let at=sheetFrame(slab,site,pose.p,datum)
                    sheetVehicle(site,pose,at,level,scene.seconds)
                }
            } else {stats.culled+=1}
            if onCamera && pose.flash>0.008 {
                let at=v3(pose.p,slab.height(at:pose.p) ?? datum)
                sheetAlarm(site,pose,at,cam,daylight)
                stats.beacons+=1
            }
            if onCamera && daylight>0.55 && pose.flock>0.001 && d<sq(290) {
                let local=scene.seconds-CairnSheets.arrival(site,from:scene.source)
                sheetBirds(site,datum,local,pose.flock,d<sq(95) ? 4:3)
            }
        }
        return stats
    }

    private func sheetFrame(_ s:Forecourt,_ site:CairnSheets.Site,_ p:V2,_ datum:Float)->Basis {
        let y=s.height(at:p) ?? datum,f=site.f,r=right(f)
        let front=s.height(at:p+f*1.405) ?? y,back=s.height(at:p-f*1.405) ?? y
        let right=s.height(at:p+r*0.795) ?? y,left=s.height(at:p-r*0.795) ?? y
        return Basis(v3(p,(front+back)*0.5+0.008),site.yaw,atan((front-back)/2.81),atan((right-left)/1.59))
    }

    private func drawCanvas(_ site:CairnSheets.Site,_ pose:CairnSheets.Pose,_ base:Basis,
                            _ scene:CairnSheets.Scene,_ lod:Int) {
        let net=CairnCanvas.net(site,lod)
        let empty=scene.mode == .imogen || !pose.present && scene.mode != .comfort
        let shade=rgb(site.tint)
        func point(_ j:Int,_ i:Int)->(V3,V3) {
            let n=net[j,i]
            let p=pose.affected ? CairnCanvas.deformed(n,pose,scene.seconds,empty):n.p
            let heat=pose.flash*max(0,abs(p.z)-1.86)*0.36
            let colour=shade*n.grain+V3(1,0.58,0.13)*heat
            return (base.at(p),colour)
        }
        // Keep two reusable rows per call rather than recalculating the
        // moving cloth points for all six corners of each sewn face.
        var last=(0..<net.columns).map{point(0,$0)}
        var next=last
        for j in 1..<net.rows {
            for i in 0..<net.columns {next[i]=point(j,i)}
            for i in 1..<net.columns {
                let a=last[i-1],b=next[i-1],c=next[i],d=last[i]
                let dark:Float=i==1 || i==net.columns-1 ? 0.83:1
                clothFace(a,b,c,multiplier:dark);clothFace(a,c,d,multiplier:dark)
            }
            if lod<2 && (!empty || pose.flatten<0.98) {
                let width:Float=lod==0 ? 0.026:0.019
                for i in [0,net.columns-1] {
                    let sink=up*(pose.flatten>0.93 ? 0.006:0.025)
                    segment(last[i].0+sink,next[i].0+sink,width,shade*0.70,.matte,0.041)
                }
            }
            swap(&last,&next)
        }
        for (row,end) in [(0,Float(-1)),(net.rows-1,Float(1))] {
            var a=point(row,0).0
            for i in 1..<net.columns {
                let b=point(row,i).0
                let lift=0.153*(1-pose.flatten)+0.016
                let z=base.z*(end*mix(0.033,0.082,Float(i%3)*0.5))
                let p=base.at(V3(net[row,i-1].p.x*0.94,lift,net[row,i-1].p.z))+z
                let q=base.at(V3(net[row,i].p.x*0.94,lift,net[row,i].p.z))+z
                if pose.flatten<0.22 {
                    if end<0 {quad(a,b,q,p,shade*0.85,.matte)}
                    else {quad(b,a,p,q,shade*0.90,.matte)}
                }
                a=b
            }
        }
        guard lod==0,pose.peel<0.32 else {return}
        t=base.moved(V3(0.31,0.488,-2.545),pi,0.09)
        box(V3(0,0.043,0.005),V3(0.198,0.15,0.013),rgb(0x777971),.matte)
        label(site.tag,V3(0,0.043,0.016),V2(0.14,0.087),0xcdd3c3,0x777971)
        // Small brass staples crimp the carrier tape beneath the seam.
        for side:Float in [-1,1] {
            for z:Float in [-1.81,-1.42,0.54,1.18] {
                t=base.moved(V3(side*1.031,0.215,z),side*pi/2)
                box(.zero,V3(0.069,0.026,0.013),rgb(0x7d786c),.metal)
                box(V3(0,0.025,0.012),V3(0.026,0.068,0.015),shade*0.68,.matte)
            }
        }
    }

    private func clothFace(_ a:(V3,V3),_ b:(V3,V3),_ c:(V3,V3),multiplier:Float) {
        let d=cross(b.0-a.0,c.0-a.0)
        guard length_squared(d)>0.00000002 else {return}
        let n=unit(d)
        v.append(Vertex(a.0,n,a.1*multiplier,Paint.matte.rawValue))
        v.append(Vertex(b.0,n,b.1*multiplier,Paint.matte.rawValue))
        v.append(Vertex(c.0,n,c.1*multiplier,Paint.matte.rawValue))
    }

    private func sheetVehicle(_ site:CairnSheets.Site,_ p:CairnSheets.Pose,_ at:Basis,_ lod:Int,_ seconds:Float) {
        let level=lod==0 ? 1:2
        if let model=ArtLibrary.shared?[Vehicle.cairn.asset,level] {
            let paint=ArtPaint(paint:rgb(0x0b6f95),car:true,lights:p.flash>0.33,stop:false,clock:seconds)
            let rig=Chassis(at,.zero,0,-p.reverse)
            if lod==0,p.opening>0.001,let skin=Self.sheetsSkin {
                let leaf=skin.shape.leaf(rig.shell,1,p.opening)
                for part in model.parts where part.name != "body" {
                    let front=part.name=="frontL" || part.name=="frontR"
                    drawPart(part,rig.wheel(part.pivot,front:front),paint)
                }
                for part in [skin.body,skin.glass,skin.left,skin.upperL] {drawPart(part,rig.shell,paint)}
                for part in [skin.right,skin.upperR] {drawPart(part,leaf,paint)}
            } else {
                bodywork(.cairn,model,rig,paint,level,7)
            }
        } else {
            // Used by CPU-only fixtures without the local BTM packs.
            t=at
            box(V3(0,0.56,0),V3(1.89,0.71,4.67),rgb(0x0b6f95),.auto)
            box(V3(0,1.124,-0.89),V3(1.53,0.51,2.40),rgb(0x385663),.window)
        }
        t=at
        sheetAccessory(site.shape,lod)
    }

    private func sheetAccessory(_ shape:CairnSheets.Shape,_ lod:Int) {
        let rack=rgb(0x2a3538),rubber=rgb(0x2b292b)
        switch shape {
        case .plain:break
        case .box:
            for z:Float in [-1.34,-0.60] {
                box(V3(0,1.483,z),V3(1.22,0.040,0.083),rack,.metal)
            }
            box(V3(0,1.538,-0.93),V3(0.84,0.151,1.49),rubber,.roof)
            crown(V3(0,1.610,-0.94),V3(0.438,0.157,0.775),rgb(0x4c5153),10,.paint)
        case .canoe:
            for z:Float in [-1.46,-0.48] {
                box(V3(0,1.483,z),V3(1.18,0.054,0.089),rack,.metal)
            }
            let red=rgb(0x7d4335)
            for side:Float in [-1,1] {
                let rail=side*0.264-0.15
                panel(V3(-0.15,1.58,-2.23),V3(rail,1.54,-1.44),V3(rail,1.54,-0.19),
                      V3(-0.15,1.57,1.11),red,.paint)
                beam(V3(-0.15,1.60,-2.23),V3(rail,1.63,-1.44),0.029,red*1.25,.paint)
                beam(V3(rail,1.63,-1.44),V3(rail,1.63,-0.19),0.029,red*1.25,.paint)
                beam(V3(rail,1.63,-0.19),V3(-0.15,1.60,1.11),0.029,red*1.25,.paint)
            }
        case .ladder:
            let zinc=rgb(0x98988b)
            for x:Float in [-0.113,0.333] {box(V3(x,1.532,-0.77),V3(0.055,0.044,2.54),zinc,.metal)}
            for i in 0..<(lod==0 ? 8:4) {
                let z=Float(i)*Float(lod==0 ? 0.313:0.634)-1.871
                box(V3(0.11,1.533,z),V3(0.46,0.033,0.039),zinc,.metal)
            }
        case .spoiler:
            for x:Float in [-0.57,0.57] {box(V3(x,1.490,-2.04),V3(0.09,0.14,0.084),rack,.metal)}
            box(V3(0,1.564,-2.05),V3(1.62,0.043,0.224),rgb(0x0b6f95),.paint)
        case .lifebelt:
            let steps=lod==0 ? 20:12
            let hoop=ringTables[steps]
            for i in 1...steps {
                let a=hoop[i-1]*0.25,b=hoop[i]*0.25
                let red=i%(steps/4)==0
                beam(V3(a.x,a.y+0.926,-2.444),V3(b.x,b.y+0.926,-2.444),
                     0.081,red ? rgb(0xbc5d41):rgb(0xd6c5a2),.matte,0.067)
            }
        case .wrappedRails:
            for x:Float in [-0.51,0.51] {
                beam(V3(x,1.52,-1.76),V3(x,1.49,-0.24),0.06,rack,.metal)
            }
        }
    }

    private func sheetAlarm(_ site:CairnSheets.Site,_ p:CairnSheets.Pose,_ at:V3,
                            _ camera:Viewpoint,_ daylight:Float) {
        let d=distance(at,camera.eye)
        let shade=rgb(0xff922d)*p.flash*mix(1,0.58,daylight)
        let source=Basis(at,p.yaw)
        if d<76 {
            t=source
            for side:Float in [-1,1] {
                let nearNose:Float=p.peel<0.5 ? 2.53:2.405
                let nearTail:Float=p.peel<0.5 ? -2.61:-2.41
                box(V3(side*0.741,0.565,nearNose),V3(0.186,0.071,0.019),shade,.glow)
                box(V3(side*0.71,0.645,nearTail),V3(0.152,0.079,0.025),shade,.glow)
            }
        } else {
            let h=camera.horizontal*clamp(d*0.0013,0.15,0.69),v=camera.vertical*clamp(d*0.00067,0.095,0.38)
            let toward=unit(camera.eye-at)
            let end:Float=dot(toward,source.z)<0 ? -1:1
            for s:Float in [-1,1] {
                let a=source.at(V3(s*0.62,0.84,end*2.54))+toward*0.057
                quad(a-h,a+v,a+h,a-v,shade,.lamp,normal:toward)
            }
        }
    }

    private func sheetBirds(_ site:CairnSheets.Site,_ y:Float,_ seconds:Float,_ alpha:Float,_ count:Int) {
        for i in 0..<count {
            let age=seconds-Float(i)*0.085
            if age<0.19 {continue}
            let r=age*age,phase=Float(i+site.id)*1.832
            let heading=dir(site.yaw+1.42+Float(i)*0.43)
            let p=v3(site.p+heading*(0.84+1.88*r),y+0.82+1.38*r)+up*Float(i)*0.106
            let wing=sin(17.2*age+phase)*0.135
            let forward=v3(heading),rside=v3(right(heading))
            let tint=rgb(i%3==0 ? 0xbdbab1:0x5e625f)*(0.79+0.21*alpha)
            for s:Float in [-1,1] {
                tri(p+forward*0.143,p-forward*0.101,p+rside*(s*0.216)+up*wing,tint,.matte)
                tri(p+rside*(s*0.216)+up*wing,p-forward*0.101,p-forward*0.107+rside*(s*0.29)+up*(wing*1.09),
                    tint*0.83,.matte)
            }
        }
    }
}
