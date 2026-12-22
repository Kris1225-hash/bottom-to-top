import Foundation
import simd

extension LotGulls.Sample {
    /// The cockpit has its own close bonnet and mirrors. Map the same bird
    /// onto that geometry near contact so only one bird enters the scene,
    /// its shadows and all three mirror passes.
    func root(_ shell:Basis,cockpit:Bool=false)->Basis {
        var at=p,heading=yaw,nose=pitch,roll=bank
        if local,cockpit,let spot {
            let van=Vehicle.van
            let blend=ease(0.32,0.99,contact)
            switch spot {
            case .leftMirror,.rightMirror:
                let side:Float=spot == .leftMirror ? -1:1
                let centre=DrivingSeat.wingPoint(side)+van.eye
                let direction=side*(side>0 ? 0.47:0.74)
                let mirror=Basis(centre,direction,-0.075)
                // Upper bevel runs along local X. Orient the webs along it
                // and set them into the bevel plane, with claws over its lip.
                let toes=mirror.at(V3(-0.012*side,0.076,0.028))
                at+=(toes-spot.feet)*blend
                heading+=angle(direction-spot.yaw)*blend
                nose-=0.265*blend
                roll-=0.021*side*blend
            case .bonnet:
                let eye=van.eye
                let q=spot.feet
                let z=sat((q.z-eye.z-0.878)/(van.bonnetLength-0.878))
                let half=van.width*0.468*(1-0.08*z)
                let x=abs(q.x/half)
                let swell=ease(0.55,0.83,x)*(1-ease(0.87,1,x))*0.038
                let y=eye.y-0.68+0.076+swell-0.103*z*z-x*0.026
                at.y+=(y+0.002-q.y)*blend
                nose+=(0.088-spot.pitch)*blend
                roll+=(0.028-spot.bank)*blend
            case .dash:
                let dash=V3(-0.674,1.120,0.832)
                at+=(dash-spot.feet)*ease(0.68,0.98,contact)
            case .roof:break
            }
        }
        // A grounded gull flattens its knees and puffs out its neck. Keep
        // the foot plane fixed. The airborne body only bobs well off a perch.
        let wave=clock*tau*(3.38+Float(id%4)*0.19)
        if !standing {
            at.y-=0.022*cos(wave)*energy*(1-tuck)
            nose+=0.028*sin(wave)*energy*(1-tuck)
        }
        let frame=Basis(at,heading,nose,roll)
        var base=local ? shell.moved(at,heading,nose,roll):frame
        if let approachPoint {
            base.p=lerp(approachPoint+up*(at.y-p.y),base.p,ease(0,0.34,contact))
        }
        return base.scaled(V3(size,size*(1-crouch),size*mix(1,0.70,tuck)))
    }

    func part(_ joint:ArtPart,_ root:Basis)->Basis {
        switch joint.name {
        case "body":return root
        case "head":return root.moved(joint.pivot,look,nod,-look*0.16)
        default:
            let sign:Float=joint.pivot.x<0 ? -1:1
            let shoulder=GullRig.shoulder*V3(sign,1,1)
            let wave=tau*(3.38+Float(id%4)*0.19)*clock
            let strike=clamp(0.074+energy*(0.565*cos(wave)+0.055),-0.45,0.709)
            let curl=clamp(-0.035+energy*(0.33*sin(wave)-0.075),-0.462,0.438)
            let torque=energy*(0.097*sin(wave)-0.031)
            // Sweep wings back around their shoulders when flaring or
            // slipping through the window. The tips stay on their wrists.
            let arm=root.moved(shoulder,1.45*sign*tuck,0,sign*mix(strike,0.11,tuck))
            if joint.name == "armL" || joint.name == "armR" {return arm}
            return arm.moved(joint.pivot-shoulder,0.09*sign*tuck,torque*(1-tuck),
                             sign*mix(curl,0.064,tuck))
        }
    }
}

extension Mesh {
    func lotGulls(_ flock:LotGulls,shell:Basis,eye:V3,seat:DrivingSeat?=nil,
                  models:ArtLibrary?=ArtLibrary.shared) {
        guard flock.count>0,distance_squared(shell.p,eye)<sq(161),let models else {return}
        let birds=flock.samples()
        // A maximum of two close silhouettes use the full feather rig.
        // Keep all the birds in the scene for shadow and mirror coverage.
        var first:(id:UInt32,score:Float)?,second:(id:UInt32,score:Float)?
        for bird in birds {
            let p=bird.local ? shell.at(bird.p):bird.p
            let d=distance_squared(p,eye)
            if d>sq(10.5) {continue}
            let score=d*(bird.standing ? 0.54:1)
            if score<first?.score ?? .infinity {
                second=first;first=(bird.id,score)
            } else if score<second?.score ?? .infinity {second=(bird.id,score)}
        }
        for bird in birds {
            let frame=bird.root(shell,cockpit:seat?.model == .van)
            let d=distance_squared(frame.p,eye)
            if d>sq(113) || (bird.standing && d>sq(49)) {continue}
            if bird.local && bird.spot == .dash && d>sq(14) {continue}
            let close=bird.id==first?.id || bird.id==second?.id
            let lod=close ? 0:d<sq(29) || bird.standing ? 1:2
            guard let model=models[bird.standing ? "quaygull":"gull",lod] else {continue}
            for part in model.parts {drawPart(part,bird.part(part,frame),ArtPaint())}
        }
    }
}
