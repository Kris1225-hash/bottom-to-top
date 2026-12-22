import Foundation
import simd

extension Mesh {
    /// Draw before the car panes, in the existing transparent pass. Each
    /// triangle follows measured ground height and excludes both dry shapes.
    func pipWetGround(_ rain:PipRain.Frame,yard:PipRain.Yard,detail:Int=0) {
        let version=detail>=2 ? 2:0
        let cached=rain.wetVisual
        if let previous=cached.geometry[version] {v.append(contentsOf:previous);return}
        let film=cached.film
        guard let extent=film.patches else {return}
        let cutouts=[PipWetCut(film.shadow),PipWetCut(film.dryDisc)].compactMap{$0}
        let near=clamp(detail,0,2)
        let lo=V2(Float(extent.x),Float(extent.y))
        let hi=V2(Float(extent.z),Float(extent.w))
        let stride=near==2 ? 2:1
        let threshold:Float=near==2 ? 0.032:0.009
        let tint=V3(0.127,0.153,0.177)
        let first=v.count
        for z in Swift.stride(from:Int(lo.y),through:Int(hi.y),by:stride) {
            for x in Swift.stride(from:Int(lo.x),through:Int(hi.x),by:stride) {
                let a=film.sample(x,z),b=film.sample(x+stride,z)
                let c=film.sample(x+stride,z+stride),d=film.sample(x,z+stride)
                if max(a,b,c,d)<threshold {continue}
                let points=[PipWetPoint(film.point(x,z),a),PipWetPoint(film.point(x+stride,z),b),
                            PipWetPoint(film.point(x+stride,z+stride),c),PipWetPoint(film.point(x,z+stride),d)]
                var pieces=[points]
                for cut in cutouts {pieces=pieces.flatMap{cut.carve($0)}}
                for piece in pieces where piece.count>=3 {
                    let corners=piece.map {corner -> Vertex in
                        let p=v3(corner.p,yard.height(corner.p)+0.0026)
                        let dapple=0.89+0.11*sin(dot(corner.p,V2(8.7,-11.4)))
                        let alpha=0.53*ease(0.006,0.55,corner.weight)*dapple
                        return pipWaterVertex(p,up,tint,alpha)
                    }
                    for i in 2..<corners.count {
                        pipFilmTriangle(corners[0],corners[i],corners[i-1],yard)
                    }
                }
            }
        }
        cached.geometry[version]=Array(v[first...])
    }

    /// Draw after the panes, also in the ordinary transparent pass. The
    /// camera controls only ribbon facing/culling, never a drop's position.
    func pipRainAir(_ rain:PipRain.Frame,eye:V3,forward:V3,detail:Int=0) {
        let lod=clamp(detail,0,2),stride=1<<lod
        let clock=rain.clock
        let radius:Float=lod==2 ? 34:26
        let tint=V3(0.77,0.86,0.93)
        if lod==0,let source=rain.source,distance_squared(eye,source.centre)<sq(3.1) {
            let entry=source.flow
            for i in 0..<24 {
                let jet=PipRain.Jet(i,source)
                let phase=sin(Float(i)*1.76+clock*12.6)
                let speed=source.speed*(0.91+0.08*phase)
                func point(_ t:Float)->V3 {
                    jet.origin+(jet.direction*speed+rain.sourceVelocity)*t-up*(PipRain.gravity*0.5*t*t)
                }
                let breakup=0.058+0.044*(0.5+0.5*phase)
                let a=point(0.001),b=point(breakup*0.41),c=point(breakup)
                pipStreak(a,b,eye,0.00155,tint,entry*0.63,entry*0.46)
                pipStreak(b,c,eye,0.00120,tint,entry*0.46,0)
            }
        }
        for drop in rain.drops where drop.seed.isMultiple(of:stride) && drop.birth<=clock && drop.end>clock {
            let p=drop.point(clock)
            let offset=p-eye,d2=length_squared(offset)
            if d2>sq(radius) || dot(offset,forward)<0.086 {continue}
            let distance=sqrt(d2)
            let velocity=drop.movement(clock)
            let near=ease(0.30,2.80,distance)
            let exposure=mix(0.020,lod==2 ? 0.037:0.043,near)
            let t=max(drop.birth,clock-exposure)
            let q=drop.point(t)
            let gleam=0.85+0.15*sin(clock*9.4+Float(drop.seed%157)*0.167)
            let width=max(drop.diameter,mix(0.0023,0.0045,near))
            let birthFade=ease(0.006,0.037,clock-drop.birth)
            let cameraFade=ease(0.082,0.18,distance)
            let alpha=(drop.runoff ? 0.69:0.77)*gleam*birthFade*cameraFade
            self.pipStreak(q,p+unit(velocity)*width,eye,width,tint,alpha*0.16,alpha)
            if lod==0,distance<1.6 && drop.seed.isMultiple(of:3) {
                pipStreak(lerp(q,p,0.65),p,eye,width*0.73,V3(0.97,0.99,1),alpha*0.15,alpha*0.64)
            }
        }

        if lod<2 {
            for impact in rain.impacts where abs(impact.seed%5)<(lod==0 ? 3:2) {
                let age=clock-impact.clock
                if age<0 || age>0.21 || distance_squared(eye,impact.point)>sq(15) {continue}
                var rng=RNG(impact.seed &+ 411)
                let damping=1-ease(0.015,0.215,age)
                let n=impact.normal
                let x=unit(cross(n,abs(n.z)<0.90 ? V3(0,0,1):up))
                let z=cross(x,n)
                let strength=sat(length(impact.velocity)/7)
                for _ in 0..<(lod==0 ? 3:2) {
                    let direction=dir(rng.range(0,tau))
                    let radial=x*direction.x+z*direction.y
                    let v=radial*rng.range(0.35,0.93)+n*rng.range(0.44,1.16)
                    let drift=up*(-gravityHalf*age*age)
                    let p=impact.point+n*0.006+v*age+drift
                    if dot(p-impact.point,n)<=0 {continue}
                    let q=p-(v-up*(PipRain.gravity*age))*0.025
                    pipStreak(q,p,eye,0.0024,tint,0,0.44*damping*strength)
                }
                if impact.surface == .ground && lod==0 {
                    pipRainRing(impact,age,rain.film,0.24*damping*strength)
                }
            }
        }
    }

    private var gravityHalf:Float {PipRain.gravity*0.5}

    private func pipRainRing(_ impact:PipRain.Impact,_ age:Float,_ film:PipRain.Film,_ alpha:Float) {
        let n=impact.normal,side=unit(cross(n,V3(0,0,1))),front=cross(side,n)
        let p=impact.point+n*0.0045,wide:Float=0.024+0.38*age
        let color=V3(0.52,0.65,0.73)
        let points=ringTables[8]
        for i in 0..<8 where (i+impact.seed)%4 != 0 {
            let d0=side*points[i].x+front*points[i].y,d1=side*points[i+1].x+front*points[i+1].y
            let a=p+d0*wide,b=p+d1*wide
            if film.sheltered(xz(a)) || film.sheltered(xz(b)) {continue}
            let c=p+d1*(wide-0.0036),d=p+d0*(wide-0.0036)
            let a0=pipWaterVertex(a,n,color,alpha),a1=pipWaterVertex(b,n,color,alpha)
            let a2=pipWaterVertex(c,n,color,0),a3=pipWaterVertex(d,n,color,0)
            v.append(contentsOf:[a0,a1,a2,a0,a2,a3])
        }
    }

    private func pipStreak(_ a:V3,_ b:V3,_ eye:V3,_ width:Float,_ tint:V3,_ start:Float,_ finish:Float) {
        let line=b-a
        guard length_squared(line)>0.0000006 else {return}
        let offset=eye-(a+b)*0.5
        var across=unit(cross(line,offset))
        if length_squared(across)<0.5 {across=unit(cross(line,V3(1,0,0)))}
        let acrossTip=across*(width*0.53)
        let acrossTail=across*(width*0.21)
        let n=unit(cross(across,line))
        let a0=pipWaterVertex(a-acrossTail,n,tint,start),a1=pipWaterVertex(a+acrossTail,n,tint,start)
        let b0=pipWaterVertex(b-acrossTip,n,tint,finish),b1=pipWaterVertex(b+acrossTip,n,tint,finish)
        v.append(contentsOf:[a0,a1,b1,a0,b1,b0])
    }

    private func pipWaterVertex(_ p:V3,_ n:V3,_ tint:V3,_ alpha:Float)->Vertex {
        // Existing plain alpha material, also used for the kite's rotor wash.
        var a=Vertex(p,n,tint,Paint.rotorWash.rawValue)
        a.tint.w=UInt8(clamp(Int(alpha*255),0,255))
        return a
    }

    private func pipFilmTriangle(_ a:Vertex,_ b:Vertex,_ c:Vertex,_ yard:PipRain.Yard,_ depth:Int=0) {
        // A dark sheet never bridges the height discontinuity at the
        // raised granite forecourt. Split only the affected short triangles.
        let height=max(a.pos.y,b.pos.y,c.pos.y)-min(a.pos.y,b.pos.y,c.pos.y)
        if height<0.031 {
            if length_squared(cross(b.pos-a.pos,c.pos-a.pos))>0.0000000001 {v.append(contentsOf:[a,b,c])}
            return
        }
        if depth>=3 {return}
        func midway(_ p:Vertex,_ q:Vertex)->Vertex {
            var m=p
            let p2=xz((p.pos+q.pos)*0.5)
            m.pos=v3(p2,yard.height(p2)+0.0026)
            m.tint.w=UInt8((Int(p.tint.w)+Int(q.tint.w))/2)
            return m
        }
        let ab=midway(a,b),bc=midway(b,c),ca=midway(c,a)
        pipFilmTriangle(a,ab,ca,yard,depth+1)
        pipFilmTriangle(ab,b,bc,yard,depth+1)
        pipFilmTriangle(ca,bc,c,yard,depth+1)
        pipFilmTriangle(ab,bc,ca,yard,depth+1)
    }
}

private struct PipWetPoint {
    let p:V2
    let weight:Float
    init(_ p:V2,_ weight:Float) {self.p=p;self.weight=weight}
}

private struct PipWetCut {
    let polygon:[V2]
    let lo,hi:V2
    init?(_ points:[V2]) {
        guard points.count>=3 else {return nil}
        self.polygon=points
        lo=points.reduce(V2(repeating:.infinity),simd_min)
        hi=points.reduce(V2(repeating:-.infinity),simd_max)
    }
    func carve(_ input:[PipWetPoint])->[[PipWetPoint]] {
        let low=input.reduce(V2(repeating:.infinity)){simd_min($0,$1.p)}
        let high=input.reduce(V2(repeating:-.infinity)){simd_max($0,$1.p)}
        if high.x<lo.x || high.y<lo.y || low.x>hi.x || low.y>hi.y {return [input]}
        var inside=input,output=[[PipWetPoint]]()
        for i in polygon.indices {
            let from=polygon[i],to=polygon[(i+1)%polygon.count]
            guard var last=inside.last else {return output}
            var side=PipRain.Hull.side(from,to,last.p)
            var keep=[PipWetPoint](),discard=[PipWetPoint]()
            for corner in inside {
                let next=PipRain.Hull.side(from,to,corner.p)
                if (next<0) != (side<0) {
                    let f=side/(side-next)
                    let hit=PipWetPoint(lerp(last.p,corner.p,f),mix(last.weight,corner.weight,f))
                    keep.append(hit);discard.append(hit)
                }
                if next<0 {discard.append(corner)}
                else {keep.append(corner)}
                last=corner;side=next
            }
            if discard.count>=3 {output.append(discard)}
            inside=keep
        }
        return output
    }
}

private struct PipPane {
    let face:[ArtFace]
    let side:Bool

    /// Schlick-free geometric contact. The eye sees a thin rivulet lying
    /// on the stock pane itself, including its slope and diagonal edges.
    func point(y:Float,along:Float)->V3? {
        let a=side ? V3(-1.4,y,along):V3(along,y,2.7)
        let d=side ? V3(1,0,0):V3(0,0,-1)
        var best:Float=3
        for f in face {
            let u=f.b-f.a,v=f.c-f.a,x=cross(d,v),det=dot(u,x)
            if abs(det)<0.00000001 {continue}
            let o=a-f.a,s=dot(o,x)/det
            if s<0 || s>1 {continue}
            let r=cross(o,u),t=dot(d,r)/det
            if t<0 || s+t>1 {continue}
            let distance=dot(v,r)/det
            if distance>0 && distance<best {best=distance}
        }
        return best<3 ? a+d*(best-0.0017):nil
    }

    static let panes:(PipPane,PipPane)? = {
        guard let car=ArtLibrary.shared?["hatch",0] else {return nil}
        let stock=BodySkin(.hatch,car[joint:"body"])
        let port=stock.upperL.pieces.flatMap(\.faces)
        let front=stock.glass.pieces.flatMap(\.faces).filter{min($0.a.z,$0.b.z,$0.c.z)>0.04}
        return (PipPane(face:port,side:true),PipPane(face:front,side:false))
    }()
}

extension Mesh {
    /// Add after the glazing. Rivulets from the earlier take and the
    /// continued roof strikes fade after the rose stops. This pass is
    /// optional for distant shots and never replaces the pane.
    func pipRainOnCar(_ rain:PipRain.Frame,eye:V3,detail:Int=0) {
        guard detail<2,let car=rain.car,let pane=PipPane.panes,distance_squared(eye,car.shell.p)<sq(10) else {return}
        let earlier=rain.film.priorWet
        let film=0.44*earlier+0.76*ease(0,440,Float(rain.condition.body+rain.condition.glass))
        let water=film*(1-ease(0.40,6.0,rain.sincePour))
        if water<0.014 {return}
        let port=DoorShape(.hatch).leaf(car.shell,-1,car.door)
        let count=detail==0 ? 16:9
        let color=V3(0.76,0.84,0.88)
        let localEye=car.shell.localPoint(eye)
        let paneList=[(pane.0,port,localEye.x < -0.30),(pane.1,car.shell,localEye.z>0.20)]
        for (sheet,frame,visible) in paneList where visible {
            for i in 0..<count {
                var rng=RNG(i*83+(sheet.side ? 91:71))
                let along=sheet.side ? rng.range(-0.316,0.155):rng.range(-0.538,0.538)
                let speed=rng.range(0.42,0.71)
                let length=rng.range(0.035,0.156)
                let life=(rain.clock*speed+rng.f()).truncatingRemainder(dividingBy:1)
                let head=1.45-life*0.62
                let phase=ease(0,0.13,life)*(1-ease(0.84,1,life))
                var last:V3?
                for j in 0...5 {
                    let u=Float(j)/5
                    let y=head+u*length
                    let drift=0.008*sin(y*24.2+Float(i))+0.004*sin(y*42.0+Float(i)*2)
                    if let hit=sheet.point(y:y,along:along+drift) {
                        let p=frame.at(hit)
                        if let a=last {
                            let alpha=phase*water*(0.30-0.24*u)
                            pipStreak(a,p,eye,0.0028-0.0012*u,color,alpha,alpha*0.76)
                        }
                        last=p
                    } else {last=nil}
                }
            }
        }
    }
}
