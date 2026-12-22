import Foundation
import simd

extension Skipper.Cab {
    static func splitMirrors(_ shell:ArtPart)->(body:ArtPart,faces:[ArtFace]) {
        var lenses=[ArtFace]()
        let pieces=shell.pieces.compactMap { batch -> ArtBatch? in
            guard batch.material == .metal else {return batch}
            let solid=batch.faces.filter { face in
                let plate=face.n.z < -0.97 && [face.a,face.b,face.c].allSatisfy {
                    abs(abs($0.x)-1.09)<0.034 && (1.439...1.663).contains($0.y) && abs($0.z-1.482)<0.001
                }
                if plate {lenses.append(face)}
                return !plate
            }
            return solid.isEmpty ? nil:ArtBatch(channel:batch.channel,material:batch.material,color:batch.color,faces:solid)
        }
        return (ArtPart(name:shell.name,pivot:shell.pivot,pieces:pieces),lenses)
    }

    static func mirrorPoint(_ side:Float)->V3 {V3(1.09*side,1.550,1.482)}

    static func mirrors(_ mesh:Mesh,_ eye:V3) {
        guard let stock=Skipper.fleet[0] else {return}
        for face in stock.mirrorFaces {
            for p in [face.a,face.b,face.c] {
                let side:Float=p.x<0 ? -1:1
                let q=p-mirrorPoint(side)
                let uv=V3(sat(0.5-q.x/0.06),sat(0.5+q.y/0.22),side<0 ? 0.5:1)
                mesh.v.append(Vertex(p-eye,face.n,uv,Paint.mirror.rawValue))
            }
        }
    }

    static func windowSeal(_ mesh:Mesh,_ leaf:Basis) {
        // Inside the original belt molding, with a black guide either side
        // of the pane. The edge follows the leaf during ordinary boarding.
        let prev=mesh.t
        defer {mesh.t=prev}
        mesh.t=leaf
        for x:Float in [-0.942,-0.917] {
            mesh.box(V3(x,windowSill-0.002,0.869),V3(0.009,0.016,0.689),rgb(0x333833),.rubber,base:false)
        }
    }

    struct RiderPose {
        let hips,chest,head:Basis
        let scale:Float
        let reach:Float
        let rightTouch:V3?
        let lookingBack:Bool

        init(_ cab:Skipper.Cab,_ clock:Float,_ spine:V3,_ crown:V3) {
            let dace=cab.rider == .dace
            scale=dace ? 0.911:0.977
            let beat=clock.isFinite ? clock:0
            let breath=sin(beat*1.77+(dace ? 0.37:1.71))
            let retreat=Skipper.fraction(cab.recoil)
            reach=dace && cab.action != .ride ? Skipper.fraction(cab.reach)*(1-0.94*retreat):0
            lookingBack=cab.action == .listen && dace
            let lean=ease(0,0.58,reach)
            let exercise=lookingBack ? Float(0):lean
            let twist=lookingBack ? lean:0
            let hipsPoint=Skipper.Cab.passenger+V3(0.035*retreat+0.021*twist,0.006*breath,0.099*exercise-0.079*twist)
            hips=Basis(hipsPoint,0.065*retreat+0.24*twist)
            let yaw=0.11+1.59*twist-0.19*exercise+0.31*retreat+0.030*sin(beat*0.81)
            let pitch=0.028+0.23*twist-0.57*exercise-0.018*breath
            chest=Basis(hipsPoint,yaw,pitch,-0.086*twist+0.038*exercise-0.14*retreat)
            let neck=chest.at((crown-spine)*scale)
            head=Basis(neck,yaw+0.65*twist+0.18*exercise+0.44*retreat,
                       0.022-0.33*exercise-0.17*twist+0.05*retreat,-0.033*sin(beat*1.1))
            rightTouch=reach>0.001 ? (lookingBack ? Skipper.Cab.port:Skipper.Cab.practice):nil
        }
    }

    struct HandCut {
        static let cuff=V3(0.012,-0.235,0.026)
        let sleeve,hand:ArtPart
        let thumb:V3
        init(_ lower:ArtPart) {
            let split=[V4(0,1,0,-Self.cuff.y)]
            var sleeve=[ArtBatch](),hand=[ArtBatch]()
            var points=[V3]()
            for group in lower.pieces {
                var cuffSide=[ArtFace](),handSide=[ArtFace]()
                for face in group.faces {BodySkin.trim(face,split,&cuffSide,&handSide)}
                if !cuffSide.isEmpty {
                    sleeve.append(ArtBatch(channel:group.channel,material:group.material,color:group.color,faces:cuffSide))
                }
                if !handSide.isEmpty {
                    hand.append(ArtBatch(channel:group.channel,material:group.material,color:group.color,faces:handSide))
                    if group.color.x>0.65 && group.color.y>0.47 {
                        for f in handSide {points += [f.a,f.b,f.c].filter{$0.y < -0.285 && $0.z > 0.059}}
                    }
                }
            }
            self.sleeve=ArtPart(name:lower.name,pivot:lower.pivot,pieces:sleeve)
            self.hand=ArtPart(name:"thumbGlove",pivot:lower.pivot+Self.cuff,pieces:hand)
            thumb=(points.max{$0.z<$1.z} ?? V3(-0.008,-0.319,0.097))-Self.cuff
        }
    }

    static let handCuts:[HandCut?]=(0...1).map { lod in
        ArtLibrary.shared?["dace",lod].map{HandCut($0[joint:"forearmR"])}
    }

    struct ArmPose {
        let upper,lower:Basis
        let hand:Basis?
        let thumb:V3?
    }

    static func arm(_ pose:RiderPose,_ actor:ArtModel,side:Float,time:Float,cut:HandCut?)->ArmPose {
        let k=side<0 ? "L":"R",scale=pose.scale
        let upper=actor[joint:"arm"+k],lower=actor[joint:"forearm"+k],torso=actor[joint:"torso"].pivot
        let delta=lower.pivot-upper.pivot
        let shoulder=pose.chest.at((upper.pivot-torso)*scale)
        let loose=V3(passenger.x+side*0.153+0.011*sin(time*1.33+side),1.132,0.998+0.029*side)
        let pole=V3(0.55*side,-1,0.011)
        let forward=V3(0,0,1)
        let small=V3(0.012*side,-0.235,0.026)
        let normal=Reach(shoulder,loose,pole,length(delta)*scale,length(small)*scale,forward)
        guard let cut,side>0 else {
            return ArmPose(upper:CourierSleeve.align(normal.upper,delta),
                           lower:CourierSleeve.align(normal.lower,small),hand:nil,thumb:nil)
        }
        let forearm=CourierSleeve.align(normal.lower,HandCut.cuff)
        var glove=forearm.moved(HandCut.cuff*scale)
        guard let touch=pose.rightTouch else {
            return ArmPose(upper:CourierSleeve.align(normal.upper,delta),lower:forearm,hand:glove,
                           thumb:glove.at(cut.thumb*scale))
        }
        let wristTurn=Basis(.zero,pose.lookingBack ? pi:0,pose.lookingBack ? 0:0.24)
        let target=touch-wristTurn.rotate(cut.thumb*scale)
        let t=ease(0.43,1,pose.reach)
        let intent=lerp(loose,target,t)
        let cuff=Reach(shoulder,intent,pose.lookingBack ? V3(0.76,-0.90,-0.12):pole,
                       length(delta)*scale,length(HandCut.cuff)*scale,forward)
        let elbow=CourierSleeve.align(cuff.lower,HandCut.cuff)
        let q0=simd_quatf(simd_float3x3(columns:(elbow.x,elbow.y,elbow.z)))
        let q1=simd_quatf(simd_float3x3(columns:(wristTurn.x,wristTurn.y,wristTurn.z)))
        let tilt=simd_slerp(q0,q1,t)
        glove=Basis(p:cuff.end,x:tilt.act(V3(1,0,0)),y:tilt.act(up),z:tilt.act(forward))
        return ArmPose(upper:CourierSleeve.align(cuff.upper,delta),lower:elbow,hand:glove,
                       thumb:glove.at(cut.thumb*scale))
    }
}

extension Mesh {
    func skipperRider(_ cab:Skipper.Cab,_ root:Basis,_ time:Float,_ lod:Int,
                      library:ArtLibrary?=ArtLibrary.shared) {
        guard let role=cab.rider,let actor=library?[role.rawValue,min(lod,1)] else {return}
        let shape=actor[joint:"torso"],head=actor[joint:"head"]
        let p=Skipper.Cab.RiderPose(cab,time,shape.pivot,head.pivot)
        let scale=V3(repeating:p.scale)
        let paint=ArtPaint()
        func draw(_ joint:ArtPart,_ basis:Basis) {
            drawPart(joint,root.applied(to:basis).scaled(scale),paint)
        }
        let body=actor[joint:"body"]
        draw(body,p.hips.moved((body.pivot-shape.pivot)*p.scale))
        draw(shape,p.chest)
        let face=root.applied(to:p.head).scaled(scale)
        if lod==0,let eye=eyeForPortraits,distance_squared(eye,face.p)<sq(5.0),let library,
           let portrait=library[role == .dace ? Portrait.dace.rawValue:Portrait.hedley.rawValue,0] {
            let who:Portrait=role == .dace ? .dace:.hedley
            let shade=who.colours(paint)
            drawPart(portrait[joint:"head"],face,shade)
            drawPart(portrait[joint:who.blinking(time,role == .dace ? 37:23) ? "closed":"eyes"],face,shade)
        } else {draw(head,p.head)}
        let cut=role == .dace ? Skipper.Cab.handCuts[min(lod,1)]:nil
        for side:Float in [-1,1] {
            let k=side<0 ? "L":"R"
            let thigh=actor[joint:"thigh"+k],shin=actor[joint:"shin"+k],shoe=actor[joint:"shoe"+k]
            let a=shin.pivot-thigh.pivot,b=shoe.pivot-shin.pivot
            let ankle=V3(Skipper.Cab.passenger.x+side*0.118,Skipper.Cab.floor+shoe.pivot.y*p.scale,1.031+side*0.013)
            let leg=Reach(p.hips.at((thigh.pivot-shape.pivot)*p.scale),ankle,V3(side*0.13,0,1),
                          length(a)*p.scale,length(b)*p.scale,V3(0,0,1))
            draw(thigh,CourierSleeve.align(leg.upper,a))
            draw(shin,CourierSleeve.align(leg.lower,b))
            draw(shoe,Basis(leg.end,side*0.12))
            let arm=Skipper.Cab.arm(p,actor,side:side,time:time,cut:cut)
            draw(actor[joint:"arm"+k],arm.upper)
            if let cut,let glove=arm.hand,side>0 {
                draw(cut.sleeve,arm.lower)
                drawPart(cut.hand,root.applied(to:glove.moved(-Skipper.Cab.HandCut.cuff*p.scale)).scaled(scale),paint)
            } else {draw(actor[joint:"forearm"+k],arm.lower)}
        }
    }
}
