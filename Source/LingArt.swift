import Foundation
import simd

extension Ling {
    static let yaw:Float=pi
    static var frame:Basis {Basis(v3(SaleRoom.bath,SaleRoom.level+0.052),yaw)}
    static var handoff:Viewpoint {
        let mark=frame
        return Viewpoint(eye:mark.at(V3(-1.88,1.87,0.78)),target:mark.at(V3(0.37,1.18,0.198)),fov:0.97)
    }
    var view:Viewpoint {
        let mark=Self.frame
        // The same side of the playing axis throughout the hold. A slight
        // correction on the release keeps the bill and fish in the insert.
        let release=handRelease
        let eye=V3(-1.83-0.22*release,2.29+0.13*release,-0.29-0.13*release)
        let aim=V3(0.037*balance,0.91+0.088*release,0.76-0.24*release)
        return Viewpoint(eye:mark.at(eye),target:mark.at(aim),fov:0.96+0.12*release)
    }
}

private enum LingColours {
    static let belly=rgb(0xe3d8b8),side=rgb(0xa89a6c),ridge=rgb(0x50523a)
    static let line=rgb(0x7c6a46),lip=rgb(0x6b503c),iris=rgb(0xd2a460),pupil=rgb(0x191717)
    static let rod=rgb(0xa88b5b),fin=rgb(0x867454),finLight=rgb(0xb29962)
}

extension Mesh {
    /// Adds the complete dressed player, the ling and the bird in the moving
    /// batch. The caller suppresses the ordinary walking pose during the shot.
    func lingScene(_ scene:Ling,models:ArtLibrary?=ArtLibrary.shared) {
        let previous=t,portrait=eyeForPortraits
        defer {t=previous;eyeForPortraits=portrait}
        let base=Ling.frame
        if let models,let actor=models[joRig.coat.asset,0] {
            if eyeForPortraits==nil {eyeForPortraits=scene.view.eye}
            lingJo(scene,actor,base)
        }
        let gull=scene.bird
        if scene.result != .lost && !gull.hide {lingFish(scene.fish,base)}
        if let models,!gull.hide {lingBird(gull,base,models)}
    }

    func lingJo(_ scene:Ling,_ actor:ArtModel,_ base:Basis) {
        let saved=t
        defer {t=saved}
        let scale:Float=1.02
        let sw=V3(repeating:scale)
        let paint=joRig.fabric
        let hand=scene.handFish
        let release=scene.handRelease,shift=scene.balance
        let shape=actor[joint:"torso"],hat=actor[joint:"head"]
        let kneeBend=0.027+0.031*ease(0.44,1.17,abs(shift))+0.009*sin(scene.time*2.3)
        let hips=Basis(V3(0.041*shift,-kneeBend,-0.024+release*0.016),shift*0.032)
        let lean:Float = -0.113+0.071*release+0.015*cos(scene.time*2.2)
        let chest=hips.moved(shape.pivot*scale,-shift*0.19,lean,-shift*0.112)
        let body=actor[joint:"body"]
        drawPart(body,base.applied(to:hips.moved(body.pivot*scale)).scaled(sw),paint)
        drawPart(shape,base.applied(to:chest).scaled(sw),paint)
        let notice=scene.cue.side?.sign ?? (scene.result == .held ? 1:0)
        let head=chest.moved((hat.pivot-shape.pivot)*scale,notice*0.53-shift*0.13,
                             -0.252+release*0.39+notice*notice*0.07,shift*0.12)
        drawHead(hat,base.applied(to:head).scaled(sw),paint,.courier,0,scene.time)
        for side:Float in [-1,1] {
            let k=side<0 ? "L":"R"
            let thigh=actor[joint:"thigh"+k],shin=actor[joint:"shin"+k],boot=actor[joint:"shoe"+k]
            let upper=shin.pivot-thigh.pivot,lower=boot.pivot-shin.pivot
            let stance=boot.pivot*scale+V3(0.033*side,0,0.021*side)
            let leg=Reach(hips.at(thigh.pivot*scale),stance,V3(side*0.21,0,1),
                          length(upper)*scale,length(lower)*scale,V3(0,0,1))
            let knee=CourierSleeve.align(leg.upper,upper)
            let ankle=CourierSleeve.align(leg.lower,lower)
            drawPart(thigh,base.applied(to:knee).scaled(sw),paint)
            drawPart(shin,base.applied(to:ankle).scaled(sw),paint)
            drawPart(boot,base.moved(leg.end,side*0.076).scaled(sw),paint)

            let arm=actor[joint:"arm"+k],sleeve=actor[joint:"forearm"+k]
            let centre=side<0 ? Float(0.169):-0.180
            let radius=Ling.Fish.radius(centre)
            let wrist=hand.at(V3(-0.103,-radius.y*0.97,centre))
            let empty=V3(0.315*side,0.989+0.059*sin(release*pi),0.269+0.11*release)
            let wish=lerp(wrist,empty,release)
            let shoulder=chest.at((arm.pivot-shape.pivot)*scale)
            let seam=CourierSleeve.seam(side)
            let reach=Reach(shoulder,wish,V3(0.49*side,-1,-0.092),length(sleeve.pivot-arm.pivot)*scale,
                            length(seam)*scale,V3(0,0,1))
            drawPart(arm,base.applied(to:CourierSleeve.align(reach.upper,sleeve.pivot-arm.pivot)).scaled(sw),paint)
            drawPart(CourierSleeve.jacket(sleeve),base.applied(to:CourierSleeve.align(reach.lower,seam)).scaled(sw),paint)
            lingPalm(hand,centre,side,radius,release,reach.end,base,paint.skin)
        }
    }

    private func lingPalm(_ fish:Ling.Fish,_ mark:Float,_ side:Float,_ radius:V2,_ open:Float,
                          _ wrist:V3,_ base:Basis,_ complexion:V3) {
        t=base
        // A cupped palm, four independently curved fingers and a shorter
        // opposed thumb. In the release, digits straighten from the cuff.
        let offset=wrist-fish.at(V3(-0.103,-radius.y*0.97,mark))
        func point(_ x:Float,_ y:Float,_ z:Float)->V3 {
            let tight=fish.at(V3(x,y,mark+z))+offset
            let loose=wrist+V3(z*side*0.91,0.020-y*0.69,0.111+x*0.65)
            return lerp(tight,loose,open)
        }
        let palm=point(-0.064,-radius.y*0.94,0)
        beam(wrist,palm,0.030,complexion,.complexion,0.043)
        beam(palm,point(-0.016,-radius.y*0.86,0),0.043,complexion,.complexion,0.039)
        for i in 0..<4 {
            let k=Float(i),z=(k-1.5)*0.019
            let grade:Float=[0.85,1.0,0.97,0.78][i]
            let begin=point(-0.026,-radius.y*0.89,z)
            let link=point(0.008,-radius.y*0.91,z)
            let curl=point(radius.x*0.75,-radius.y*0.72,z+0.007*side)
            let tip=point(radius.x*(0.79+grade*0.15),-radius.y*(0.71-grade*0.25),z+0.011*side)
            beam(begin,link,0.011,complexion,.complexion,0.0101)
            beam(link,curl,0.0102,complexion,.complexion,0.0094)
            beam(curl,tip,0.0094,complexion,.complexion,0.0069)
        }
        let thumb=0.043*side
        let joint=point(-radius.x*1.08,-radius.y*0.48,thumb*1.12)
        beam(palm,joint,0.014,complexion,.complexion,0.012)
        beam(joint,point(-radius.x*1.13,-radius.y*0.20,thumb*0.72),0.012,complexion,.complexion,0.0083)
    }

    func lingFish(_ fish:Ling.Fish,_ base:Basis) {
        let saved=t
        defer {t=saved}
        t = .identity
        let rings:[Float]=[-0.428,-0.391,-0.351,-0.286,-0.213,-0.139,-0.060,
                           0.030,0.113,0.190,0.244,0.292,0.341,0.381,0.414,0.439]
        let meridians=14,tones=LingColours.self
        let q:(V3)->V3={base.at(fish.at($0))}
        func shell(_ z:Float,_ i:Int)->V3 {
            let theta=Float(i%meridians)*tau/Float(meridians)
            let cx=cos(theta),cy=sin(theta),r=Ling.Fish.radius(z)
            let brow=ease(0.276,0.425,z)
            let x=cx*r.x*(1-0.11*max(0,cy)*brow)
            return V3(x,cy*r.y-max(0,brow-0.23)*0.011,z)
        }
        func color(_ z:Float,_ i:Int)->V3 {
            let a=Float(i%meridians)*tau/Float(meridians)
            let height=sin(a)
            let stripe=sin(z*81+cos(a*3)*2.9)+0.31*sin(z*163-a*11)
            let side=mix(0.93,1.08,0.5+0.5*cos(z*14))*tones.side
            let back=tones.ridge*(0.88+0.12*stripe)
            return lerp(lerp(tones.belly,side,ease(-0.86,-0.12,height)),back,ease(-0.03,0.84,height))
        }
        for j in 0..<rings.count-1 {
            let z=rings[j],w=rings[j+1]
            for i in 0..<meridians {
                let a=q(shell(z,i)),b=q(shell(z,i+1)),c=q(shell(w,i+1)),d=q(shell(w,i))
                let ca=color(z,i),cb=color(z,i+1),cc=color(w,i+1),cd=color(w,i)
                facet(a,b,c,ca,cb,cc,.auto)
                facet(a,c,d,ca,cc,cd,.auto)
            }
        }
        for i in 0..<meridians {
            let start=rings[0],end=rings[rings.count-1]
            tri(q(V3(0,0,start-0.002)),q(shell(start,i+1)),q(shell(start,i)),tones.fin)
            tri(q(V3(0,-0.012,end+0.001)),q(shell(end,i)),q(shell(end,i+1)),tones.lip,.auto)
        }
        func keel(_ at:Float,_ y:Float)->V3 {
            V3(0,y*Ling.Fish.radius(at).y,at)
        }
        func fin(_ a:V3,_ b:V3,_ c:V3,_ shade:V3) {
            let p=q(a),r=q(b),s=q(c)
            tri(p,r,s,shade,.trim);tri(p,s,r,shade*0.91,.trim)
        }
        // Short high first dorsal and the long second dorsal/anal pair
        // give a ling its silhouette rather than a cod's three lobes.
        let first:[(Float,Float)]=[(0.248,0),(0.194,0.047),(0.151,0.033),(0.101,0.017),(0.066,0)]
        for i in 0..<first.count-1 {
            let (a,y)=first[i],(b,w)=first[i+1]
            let start=keel(a,0.95),end=keel(b,0.95)
            fin(start,end,end+up*w,tones.fin)
            fin(start,end+up*w,start+up*y,tones.finLight)
            if y>0 {beam(q(start),q(start+up*y),0.00125,tones.rod,.trim)}
        }
        for sign:Float in [-1,1] {
            let start:Float=sign>0 ? 0.043:-0.059
            for i in 0..<9 {
                let u=Float(i)/9,w=Float(i+1)/9
                let a=mix(start,-0.412,u),b=mix(start,-0.412,w)
                let x=keel(a,sign*0.97),y=keel(b,sign*0.97)
                let rise:Float=mix(0.019,0.041,sin(pi*u))*ease(0,0.14,u)*(1-ease(0.87,1,u))
                let cap:Float=mix(0.019,0.041,sin(pi*w))*ease(0,0.14,w)*(1-ease(0.87,1,w))
                let tip=x+V3(0,sign*rise,-0.018),edge=y+V3(0,sign*cap,-0.018)
                fin(x,y,edge,tones.fin);fin(x,edge,tip,tones.finLight)
                if rise>0 {beam(q(x),q(tip),0.00114,tones.rod,.trim)}
            }
        }
        let tail=V3(0,0,-0.411)
        let caudal=[V3(0,0.064,-0.472),V3(0,0.058,-0.501),V3(0,0.031,-0.514),
                    V3(0,-0.012,-0.514),V3(0,-0.042,-0.504),V3(0,-0.055,-0.476)]
        for i in 0..<caudal.count-1 {
            fin(tail,caudal[i],caudal[i+1],i.isMultiple(of:2) ? tones.fin:tones.finLight)
            beam(q(tail),q(caudal[i]),0.00133,tones.rod,.trim)
        }
        for s:Float in [-1,1] {
            let hinge=V3(0.042*s,-0.008,0.215)
            let rays=[V3(0.088*s,-0.018,0.151),V3(0.076*s,-0.037,0.116),
                      V3(0.058*s,-0.052,0.134)]
            for i in 0..<rays.count-1 {
                fin(hinge,rays[i],rays[i+1],tones.finLight)
                beam(q(hinge),q(rays[i]),0.0014,tones.rod,.trim)
            }
            fin(V3(s*0.022,-0.046,0.266),V3(s*0.048,-0.093,0.178),V3(s*0.020,-0.081,0.207),tones.belly)
            let gill=[V3(s*0.019,0.042,0.298),V3(s*0.038,0.028,0.273),
                      V3(s*0.045,0,0.263),V3(s*0.038,-0.031,0.275),V3(s*0.021,-0.048,0.300)]
            for i in 0..<gill.count-1 {beam(q(gill[i]),q(gill[i+1]),0.00255,tones.line,.trim)}
            let mouth=[V3(s*0.005,-0.022,0.437),V3(s*0.014,-0.023,0.421),V3(s*0.024,-0.022,0.391)]
            for i in 0..<mouth.count-1 {beam(q(mouth[i]),q(mouth[i+1]),0.00295,tones.lip,.trim)}
            let centre=q(V3(s*0.031,0.020,0.352))
            let normal=unit(q(V3(s*0.055,0.025,0.356))-centre)
            let u=unit(cross(up,normal)),v=cross(normal,u)
            tube(centre-normal*0.0016,centre+normal*0.0054,u,v,0.012,0.0105,tones.iris,12,.auto,true)
            let lens=centre+normal*0.0054+up*0.0019
            tube(lens,lens+normal*0.0012,u,v,0.0069,0.0061,tones.pupil,10,.auto,true)
            let pin=lens+normal*0.0015+up*0.0024+u*0.0021
            segment(pin,pin+v*0.00134,0.00205,rgb(0xeeeecc),.auto,0.00187)
        }
        segment(q(V3(0,-0.023,0.425)),q(V3(0,-0.039,0.416)),0.0038,tones.belly,.trim,0.0024)
        segment(q(V3(0,-0.039,0.416)),q(V3(0,-0.049,0.404)),0.0024,tones.belly,.trim,0.0009)
    }

    func lingBird(_ bird:Ling.Bird,_ base:Basis,_ models:ArtLibrary) {
        guard let model=models[bird.air ? "gull":"quaygull",0] else {return}
        let scale=Ling.birdScale
        let collar=model[joint:"head"].pivot
        let sw=V3(scale,scale*(1-bird.crouch),scale)
        var frame=Basis(bird.p,bird.yaw,bird.pitch,bird.bank).scaled(sw)
        let lip=bird.air ? V3(0,0.0174,0.301):V3(0,0.3888,0.2015)
        if bird.air {
            // Preserve physical clamp location through the flap and turn.
            frame.p-=frame.rotate(lip)
        } else {
            frame.p.y+=0.012*bird.walk*cos(2*bird.step)
        }
        let world=base.applied(to:frame)
        let head=world.moved(collar,bird.look,bird.nod,bird.air ? -bird.bank*0.23:-bird.look*0.17)
        let paint=ArtPaint()
        for part in model.parts {
            switch part.name {
            case "head":
                lingGullJaw(part,head,bird.air,bird.bill,paint)
            case "body":
                if bird.air || bird.walk<0.001 {drawPart(part,world,paint)}
                else {lingGullFeet(part,world,bird,paint)}
            default:
                let side:Float=part.pivot.x<0 ? -1:1
                let shoulder=GullRig.shoulder*V3(side,1,1)
                let fold=(1-bird.spread)*1.27
                let wave=clamp(0.18+0.60*cos(bird.beat),-0.44,0.71)
                let arm=world.moved(shoulder,side*fold,0,side*wave*bird.spread)
                if part.name.hasPrefix("arm") {drawPart(part,arm,paint)}
                else {
                    let flick=clamp(sin(bird.beat)*0.32-0.09,-0.45,0.43)
                    let joint=arm.moved(part.pivot-shoulder,side*fold*0.16,0.09*sin(bird.beat),side*flick*bird.spread)
                    drawPart(part,joint,paint)
                }
            }
        }
    }
    private func lingGullJaw(_ part:ArtPart,_ root:Basis,_ airborne:Bool,_ gape:Float,_ paint:ArtPaint) {
        if gape<0.015 {drawPart(part,root,paint);return}
        let baseY:Float=airborne ? 0.009:0.024
        let baseZ:Float=airborne ? 0.040:0.016
        let hinge=V3(0,baseY-0.002,baseZ+0.025)
        let hingeFrame=root.moved(hinge,0,-0.593*gape).moved(-hinge)
        for batch in part.pieces {
            let (tint,material)=paint.resolve(batch)
            for f in batch.faces {
                let lower=min(f.a.z,f.b.z,f.c.z)>baseZ+0.026 &&
                          max(f.a.y,f.b.y,f.c.y)<=baseY+0.0002 &&
                          min(f.a.y,f.b.y,f.c.y)<baseY-0.0054
                let pose=lower ? hingeFrame:root
                tri(pose.at(f.a),pose.at(f.b),pose.at(f.c),tint,material,normal:unit(pose.rotate(f.n)))
            }
        }
    }
    private func lingGullFeet(_ part:ArtPart,_ root:Basis,_ bird:Ling.Bird,_ paint:ArtPaint) {
        let walk=bird.walk
        func walkPoint(_ p:V3)->V3 {
            let wave=bird.step+(p.x<0 ? 0:pi)
            let flex=(1-ease(0.032,0.150,p.y))*(1-ease(0.045,0.080,abs(p.z)))
            let swing=max(0,sin(wave))
            return root.at(p+V3(0,0.057*swing*swing*walk-0.013*cos(2*bird.step)*walk,
                                0.075*cos(wave)*walk)*flex)
        }
        for batch in part.pieces {
            let (tint,material)=paint.resolve(batch)
            for f in batch.faces {
                let a=walkPoint(f.a),b=walkPoint(f.b),c=walkPoint(f.c)
                let n=cross(b-a,c-a)
                let no=unit(root.rotate(f.n))
                tri(a,b,c,tint,material,normal:length_squared(n)<0.00000001 ? no:unit(n)*sign(dot(n,no)))
            }
        }
    }
}
