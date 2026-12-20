import Foundation
import simd

extension TileBuilder {
    func countryside() {
        guard medium else {return}
        let fields=atlas.fields(tile)
        let pitch=Float(4 << atlas.terrainLOD(tile,lod))
        func height(_ p:V2)->Float {atlas.groundMesh(p,pitch)}
        for q in fields.pieces {
            let a=v3(q.a,height(q.a)),b=v3(q.b,height(q.b))
            let slope=atan2(b.y-a.y,q.span)
            let root=Basis((a+b)*0.5,q.yaw,0,slope)
            switch q.kind {
            case .hedge:mesh.hedge(a,b,root,q.seed,detail)
            case .dyke:mesh.dyke(a,b,root,q.seed,detail)
            case .fivebar,.stile,.bale:
                let id=q.kind == .fivebar ? "fivebar":q.kind == .stile ? "stile":"bale"
                guard let model=ArtLibrary.shared?[id,detail ? 0:1] else {continue}
                let trims=[0x67806c,0xbdc5ba,0x87a3a0,0x595f5a,0xc1b499]
                let paint=ArtPaint(trim:rgb(trims[(q.seed & 1023)%trims.count]),accent:rgb(0xe7b439))
                let floor=height(q.center)
                let tilt=q.kind == .bale ? atan((height(q.center+xz(root.z)*0.38)-height(q.center-xz(root.z)*0.38))/0.76):0
                let y=q.kind == .bale ? floor-0.028:min(root.p.y,floor+0.064)
                let frame=Basis(v3(q.center,y),q.yaw,tilt,slope)
                mesh.drawModel(model,frame,paint)
            }
        }
        for s in fields.flock {
            let d=dir(s.yaw)
            let pitch=atan((height(s.p+d*0.35)-height(s.p-d*0.35))/0.7)
            let roll=atan((height(s.p+right(d)*0.23)-height(s.p-right(d)*0.23))/0.46)
            let pose=Basis(v3(s.p,height(s.p)+0.01),s.yaw,pitch,roll).scaled(V3(repeating:s.scale))
            if detail {
                mesh.flock.append(PastureAnimal(root:pose,phase:s.phase,paint:s.paint))
            } else if let model=ArtLibrary.shared?[s.phase>3.8 ? "ewe":"cropping",1] {
                mesh.drawModel(model,pose,ArtPaint(accent:rgb(s.paint)))
            }
        }
        mesh.t = .identity
    }
}

extension Mesh {
    func hedge(_ a:V3,_ b:V3,_ root:Basis,_ seed:Int,_ close:Bool) {
        var dice=RNG(seed)
        let green=lerp(rgb(0x3b552a),rgb(0x668334),dice.range(0.12,0.91))
        let leg=unit(b-a)*0.073
        let height=dice.range(0.92,1.18)
        segment(a-leg+up*0.31,b+leg+up*0.31,1.04,green*0.81,.leaf,height+0.47)
        guard close else {return}
        let span=distance(a,b)
        let count=max(1,Int(ceil(span/1.55)))
        let width=span/Float(count)
        t=root
        for i in 0..<count {
            let x=(Float(i)+0.5)*width-span*0.5,h=dice.range(0.51,0.81)
            crown(V3(x,0.74,dice.range(-0.09,0.09)),V3(0.78*width,h,dice.range(0.61,0.88)),green*dice.range(0.86,1.22),6,.leaf)
            if dice.chance(0.28) {
                crown(V3(x,0.48,dice.chance(0.5) ? -0.57:0.57),V3(0.5,0.58,0.41),green*1.26,5)
            }
        }
    }
    func dyke(_ a:V3,_ b:V3,_ root:Basis,_ seed:Int,_ close:Bool) {
        let slate=a.z>15800 && a.z<27800
        var dice=RNG(seed)
        let hue=slate ? rgb(0x817f71):rgb(0x928b75)
        let color=hue*dice.range(0.87,1.04)
        let along=unit(b-a),length=distance(a,b)
        let post=along*0.054
        segment(a-post+up*0.12,b+post+up*0.12,0.55,color*0.7,.crag,1.18)
        if !close {
            segment(a+up*0.76,b+up*0.76,0.62,color,.crag,0.23)
            return
        }
        let n=max(1,Int(ceil(length/0.71)))
        t=root
        // Flattened flags laid in staggered courses on a dark rubble core.
        for row in 0..<3 {
            let count=row==0 ? n+1:row==1 ? n:max(1,Int(ceil(length/0.43)))
            let step=length/Float(count)
            for k in 0..<count {
                let coping=row==2
                let x=(Float(k)+0.5)*step-length*0.5
                let h=coping ? dice.range(0.25,0.36):dice.range(0.288,0.33)
                let z=dice.range(-0.027,0.027)
                let p=V3(x,(coping ? 0.657:Float(row)*0.307+0.067)+h*0.5,z)
                let shade=lerp(color,rgb(0x9a995f),dice.chance(0.081) ? 0.52:0.02)
                box(p,V3(step*0.954,h,coping ? 0.693:dice.range(0.57,0.68)),shade*dice.range(0.84,1.2),.crag,base:false)
            }
        }
    }
}

extension Mesh {
    // Both Blender poses have identical topology and hooves. Only the
    // neck, ears and head change between a grazing and a watchful pose.
    func browse(_ sheep:PastureAnimal,_ distance:Float,_ focus:Float,_ seconds:Float) {
        let level=distance<27 ? 0:1
        guard let library=ArtLibrary.shared,let upPose=library["ewe",level],let down=library["cropping",level],
              let a=down.parts.first,let b=upPose.parts.first else {return}
        let paint=ArtPaint(accent:rgb(sheep.paint))
        let t=seconds*(0.53+sheep.phase*0.035)+sheep.phase*2
        let lift=max(focus,ease(0.18,0.72,sin(t)+0.17*sin(t*1.87)))
        let root=sheep.root
        if lift<=0 || lift>=1 || distance>54 {
            drawModel(lift>0.5 ? upPose:down,root,paint)
            return
        }
        for (lo,hi) in zip(a.pieces,b.pieces) {
            let (shade,mat)=paint.resolve(lo)
            for (u,v) in zip(lo.faces,hi.faces) {
                let x=lerp(u.a,v.a,lift),y=lerp(u.b,v.b,lift),z=lerp(u.c,v.c,lift)
                tri(root.at(x),root.at(y),root.at(z),shade,mat)
            }
        }
    }
}
