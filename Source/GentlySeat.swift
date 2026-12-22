import Foundation
import simd

/// Jo on the fisherlift, in the same floor-relative axes as the truck pack.
enum GentlySeat {
    static let pivot=V3(0,1.120,0.205)
    static let column=V3(0,cos(pi/9),-sin(pi/9))
    static let spinnerRest=V3(-0.140,1.182,0.236)
    static let lever=V3(0.223,1.139,0.252)
    static let leverAxis=unit(V3(0,0.50,-0.87))
    static let boardingAxis=unit(V3(0.004,0.270,-0.052))
    static let hips=V3(0,0.944,-0.220)
    static let floor:Float=0.439
    static let shoePivot:Float=0.130

    private static let forward=V3(0,0,1)
    private static let palmCuff=PloverArm.seam
    private static let wheelRadius:Float=0.150

    /// The steering part's vertices are already tipped 20 degrees. Pass
    /// this frame directly to drawPart, including the original pivot once.
    static func wheelFrame(_ root:Basis,handwheel:Float)->Basis {
        let spin=simd_quatf(angle:handwheel.isFinite ? handwheel:0,axis:column)
        return root.applied(to:Basis(p:pivot,x:spin.act(V3(1,0,0)),y:spin.act(up),z:spin.act(forward)))
    }

    static func spinner(_ handwheel:Float)->V3 {
        wheelFrame(.identity,handwheel:handwheel).at(spinnerRest-pivot)
    }

    enum GripKind:Int,CaseIterable {
        case spinner,rim,lever,bar

        var radius:Float {
            switch self {
            case .spinner:return 0.023
            case .rim:return 0.0125
            case .lever:return 0.019
            case .bar:return 0.0115
            }
        }
    }

    struct Contact {
        let p,axis:V3
        let kind:GripKind
        func towards(_ other:Contact,_ fraction:Float,arc:Float=0)->Contact {
            Contact(p:lerp(p,other.p,fraction)+up*(arc*sin(pi*fraction)),
                    axis:unit(lerp(axis,other.axis,fraction)),
                    kind:fraction<0.5 ? kind:other.kind)
        }
    }

    struct Pose {
        let hip,chest,head:Basis
        let leftShoe,rightShoe:Basis
        let leftContact,rightContact:Contact
        let rightLever:Float
        let phase:Float
        let stepping:Bool

        init(handwheel:Float,speed:Float,clock:Float,lookingBack:Bool,lifting:Float,step:Float=1) {
            let angle=handwheel.isFinite ? clamp(handwheel,-4.34,4.34):0
            let motion=speed.isFinite ? clamp(speed,-4.5,4.5):0
            let time=clock.isFinite ? clock:0
            let reach=lifting.isFinite ? sat(abs(lifting)):0
            phase=step.isFinite ? sat(step):1
            stepping=phase<1

            let brass=Contact(p:spinner(angle),axis:column,kind:.spinner)
            // Let the right palm feed the rim within its own quadrant.
            // The spinner provides the locked hand for full turns.
            let rimAngle=0.47+tanh(angle*0.42)*0.56
            let radial=simd_quatf(angle:rimAngle,axis:column).act(V3(wheelRadius,0,0))
            let rim=Contact(p:pivot+radial,axis:unit(cross(column,radial)),kind:.rim)
            let valve=Contact(p:lever,axis:leverAxis,kind:.lever)
            let clearance=distance(rim.p,brass.p)
            let releaseRim=1-ease(0.107,0.180,clearance)
            let leverCue=max(ease(0.02,0.90,reach),releaseRim)
            let valveReach=rim.towards(valve,leverCue)
            // Come away from the rim before reaching the control bank.
            // This carries the two palms past one another at full lock.
            let sweep=V3(0.105,0.035,-0.092)*sin(pi*leverCue)
            let working=Contact(p:valveReach.p+sweep,axis:valveReach.axis,kind:valveReach.kind)
            rightLever=leverCue

            let planted=ease(0.73,1,phase)
            let backing=ease(0.06,2.9,-motion)
            let pulse=sin(time*(3.4+abs(motion)*2.5))
            let bob=0.0036*sin(time*2.7)+backing*0.0054*pulse
            let brace=ease(-0.08,0.12,brass.p.x)
            let seated=hips+V3(0,bob,0)
            let pelvis=stepping ? Self.boardingHip(phase,seated):seated
            let boardYaw=(1-ease(0.39,0.84,phase))*1.33
            let crouch=ease(0.18,0.47,phase)*(1-ease(0.66,0.98,phase))
            hip=Basis(pelvis,boardYaw)
            let bow:Float=mix(0.061,0.238+0.058*brace,planted)+0.37*crouch
            let look:Float=lookingBack ? -0.126:0.035*tanh(angle*0.45)
            let roll = -0.093*brace*planted-crouch*0.106+backing*0.011*pulse
            chest=hip.moved(.zero,look*planted,-bow,roll)
            let turn:Float=lookingBack ? -1.52+0.091*sin(time*1.6):-0.13*tanh(angle*0.37)
            head=chest.moved(V3(0,0.590,-0.005),turn*planted,bow-0.057-0.17*crouch,-roll*0.53)

            leftShoe=Self.foot(-1,phase)
            rightShoe=Self.foot(1,phase)
            if stepping {
                let hold=Contact(p:Gently.mountHandle,axis:boardingAxis,kind:.bar)
                let freeLeft=Contact(p:hip.at(V3(-0.250,0.045,0.056)),axis:boardingAxis,kind:.bar)
                let freeRight=Contact(p:hip.at(V3(0.250,0.028,0.045)),axis:leverAxis,kind:.lever)
                let reachRail=ease(0.045,0.243,phase)
                let leaveRail=ease(0.534,0.981,phase)
                let getControls=ease(0.588,1,phase)
                leftContact=freeLeft.towards(hold,reachRail,arc:0.025)
                    .towards(brass,leaveRail,arc:0.082)
                rightContact=freeRight.towards(working,getControls,arc:0.045)
            } else {
                leftContact=brass
                rightContact=working
            }
        }

        private static func boardingHip(_ a:Float,_ seat:V3)->V3 {
            let gather=ease(0.030,0.355,a)
            let upToStep=lerp(V3(-0.925,0.895,0.010),V3(-0.739,0.846,0.011),gather)
            let cross=ease(0.349,0.669,a)
            let onMat=lerp(upToStep,V3(-0.460,1.055,-0.082),cross)
            return lerp(onMat,seat,ease(0.749,1,a))
        }

        /// Basis at the shoe joint, with the outsole held on the support.
        private static func foot(_ side:Float,_ t:Float)->Basis {
            let seated=V3(side*0.114,floor,0.205)
            let yaw=side*0.073
            if t>=1 {return Basis(seated+up*shoePivot,yaw)}

            if side<0 {
                let ground=V3(-0.816,0,0.110)
                let tread=V3(-0.591,Gently.mountTread.y,Gently.mountTread.z)
                let cross=ease(0.160,0.337,t)
                var p=lerp(ground,tread,cross)
                p.y=0.303*ease(0.053,0.197,t)-0.067*ease(0.232,0.337,t)
                // Pull the toe out of the tread before lifting above the
                // deck nosing. The step itself sits under the steel floor.
                let clear=lerp(p,V3(-0.783,0.255,0.135),ease(0.637,0.727,t))
                let lifted=lerp(clear,V3(-0.790,0.520,0.148),ease(0.712,0.839,t))
                let inside=ease(0.825,0.984,t)
                let boot=lerp(lifted,seated,inside)
                return Basis(boot+up*shoePivot,mix(pi*0.5,yaw,inside))
            }
            let ground=V3(-1.011,0,-0.125)
            let outside=lerp(ground,V3(-0.801,0.526,0.115),ease(0.347,0.497,t))
            let inside=ease(0.487,0.692,t)
            let boot=lerp(outside,seated,inside)
            return Basis(boot+up*shoePivot,mix(pi*0.5,yaw,inside))
        }
    }

    struct Arm {
        let shoulder,elbow,wrist:V3
        let upper,forearm,palm:Basis
        let contact:Contact
        let humerus,radius:Float

        init(_ pose:Pose,_ actor:ArtModel,_ side:Float) {
            let suffix=side<0 ? "L":"R"
            let part=actor[joint:"arm"+suffix]
            let lower=actor[joint:"forearm"+suffix]
            let bone=lower.pivot-part.pivot
            let cuff=CourierSleeve.seam(side)
            humerus=length(bone);radius=length(cuff)
            shoulder=pose.chest.at(part.pivot-actor[joint:"torso"].pivot)
            let targetContact=side<0 ? pose.leftContact:pose.rightContact
            contact=targetContact
            let pole=V3(side*0.76,-1,-0.37)
            let first=Reach(shoulder,contact.p,pole,humerus,radius+0.071,forward)
            func orient(_ elbow:V3)->Basis {
                let axis=targetContact.axis
                let line=targetContact.p-elbow
                let z=unit(line-axis*dot(line,axis))
                let yaw=length_squared(z)>0.5 ? z:unit(forward-axis*dot(forward,axis))
                return Basis(p:targetContact.p,x:axis,y:unit(cross(yaw,axis)),z:yaw).scaled(V3(side,1,1))
            }
            let initial=orient(first.lower.p)
            let provisional=Reach(shoulder,initial.at(palmCuff),pole,humerus,radius,forward)
            var hand=orient(provisional.lower.p)
            let target=hand.at(palmCuff)
            let reach=Reach(shoulder,target,pole,humerus,radius,forward)
            hand.p+=reach.end-target
            palm=hand
            elbow=reach.lower.p
            wrist=reach.end
            upper=CourierSleeve.align(reach.upper,bone)
            forearm=CourierSleeve.align(reach.lower,cuff)
        }
    }

    struct Leg {
        let thigh,shin,shoe:Basis
        let knee,ankle:V3
        let upper,lower:Float

        init(_ pose:Pose,_ model:ArtModel,_ side:Float) {
            let suffix=side<0 ? "L":"R"
            let femur=model[joint:"thigh"+suffix]
            let tibia=model[joint:"shin"+suffix]
            let foot=model[joint:"shoe"+suffix]
            let a=tibia.pivot-femur.pivot,b=foot.pivot-tibia.pivot
            upper=length(a);lower=length(b)
            let joint=pose.hip.at(femur.pivot-V3(0,0.91,0))
            var boot=side<0 ? pose.leftShoe:pose.rightShoe
            let travel=ease(0.36,0.92,pose.phase)
            let pole=lerp(pose.hip.z,V3(side*0.072,0,1),travel)
            let leg=Reach(joint,boot.p,pole,upper,lower,forward)
            thigh=CourierSleeve.align(leg.upper,a)
            shin=CourierSleeve.align(leg.lower,b)
            knee=leg.lower.p;ankle=leg.end
            boot.p=leg.end;shoe=boot
        }
    }
}

fileprivate extension GentlySeat {
    struct Clothes {
        let actor:ArtModel
        let sleeves:[ArtPart]
        init(_ model:ArtModel) {
            actor=model
            sleeves=["forearmL","forearmR"].map{GentlySeat.sleeve(model[joint:$0])}
        }
    }

    static let costumes:[Clothes?]=[Outfit.courier,.breakwater,.marshal,.charcoal].map {
        ArtLibrary.shared?[$0.asset,0].map(Clothes.init)
    }

    static let palms:[[ArtPart?]]=[false,true].map {wool in
        GripKind.allCases.map {kind in
            // The contact frame mirrors the left palm around its grip axis.
            ArtLibrary.shared?["cyclegrip",0].map{fitPalm($0[joint:"body"],kind.radius,wool)}
        }
    }

    static func sleeve(_ part:ArtPart)->ArtPart {
        let sill:Float = -0.238
        let pieces=part.pieces.compactMap {piece -> ArtBatch? in
            if piece.channel==4 {return nil}
            var faces=[ArtFace]()
            for face in piece.faces {
                let points=[face.a,face.b,face.c]
                var poly=[V3](),last=face.c
                for p in points {
                    if (p.y<sill) != (last.y<sill) {
                        poly.append(lerp(last,p,(sill-last.y)/(p.y-last.y)))
                    }
                    if p.y>=sill {poly.append(p)}
                    last=p
                }
                if poly.count>2 {
                    for j in 2..<poly.count {
                        let clipped=ArtFace(a:poly[0],b:poly[j-1],c:poly[j],n:face.n)
                        if BodySkin.area(clipped)>0.000000002 {faces.append(clipped)}
                    }
                }
            }
            if faces.isEmpty {return nil}
            return ArtBatch(channel:piece.channel,material:piece.material,color:piece.color,faces:faces)
        }
        return ArtPart(name:part.name,pivot:part.pivot,pieces:pieces)
    }

    static func fitPalm(_ source:ArtPart,_ radius:Float,_ wool:Bool)->ArtPart {
        func move(_ p:V3)->V3 {
            // Reuse the closed fingers and their thumb. Change the bore
            // near the grip but keep the sleeve socket at its stock size.
            let q=V2(p.y,p.z),r=length(q)
            let bite=ease(-0.079,-0.034,p.z)
            let falloff=1-0.68*ease(0.020,0.043,r)
            let shifted=q+unit(q)*((radius-0.017)*bite*falloff)
            return V3(p.x,shifted.x,shifted.y)
        }
        var fingers=[ArtFace](),cuffs=[ArtFace]()
        for group in source.pieces {
            for face in group.faces {
                let a=move(face.a),b=move(face.b),c=move(face.c)
                let n=unit(cross(b-a,c-a))
                let f=ArtFace(a:a,b:b,c:c,n:dot(n,face.n)<0 ? -n:n)
                let middle=(face.a.z+face.b.z+face.c.z)/3
                if middle > -0.067 {fingers.append(f)} else {cuffs.append(f)}
            }
        }
        let wood=ArtBatch(channel:wool ? 0:4,material:.matte,color:rgb(0xddd0b4),faces:fingers)
        let cuff=ArtBatch(channel:13,material:.matte,color:rgb(0x6a6f5a),faces:cuffs)
        return ArtPart(name:source.name,pivot:source.pivot,pieces:[wood,cuff])
    }
}

extension Mesh {
    func gentlyDriver(_ truck:Gently,root:Basis,lod:Int,clock:Float,lookingBack:Bool,lifting:Float,step:Float=1) {
        guard let coat=GentlySeat.costumes[joRig.coat.cut],
              let trousers=GentlySeat.costumes[joRig.legs.cut] else {return}
        let time=clock.isFinite ? clock:0
        let pose=GentlySeat.Pose(handwheel:truck.wheels.handwheel,speed:truck.speed,clock:time,
                                 lookingBack:lookingBack,lifting:lifting,step:step)
        let coatPaint=joRig.fabric
        var legsPaint=coatPaint
        legsPaint.accent=rgb(joRig.legs.dyes.1)
        let base=trousers.actor[joint:"body"]
        drawPart(base,root.applied(to:pose.hip.moved(base.pivot-up*0.91)),legsPaint)
        drawPart(coat.actor[joint:"torso"],root.applied(to:pose.chest),coatPaint)
        let oldFace=coat.actor[joint:"head"],head=root.applied(to:pose.head)
        if lod==0 {drawHead(oldFace,head,coatPaint,.courier,0,time)}
        else {drawPart(oldFace,head,coatPaint)}
        for side:Float in [-1,1] {
            let left=side<0,tag=left ? "L":"R"
            let leg=GentlySeat.Leg(pose,trousers.actor,side)
            drawPart(trousers.actor[joint:"thigh"+tag],root.applied(to:leg.thigh),legsPaint)
            drawPart(trousers.actor[joint:"shin"+tag],root.applied(to:leg.shin),legsPaint)
            drawPart(trousers.actor[joint:"shoe"+tag],root.applied(to:leg.shoe),legsPaint)
            let arm=GentlySeat.Arm(pose,coat.actor,side)
            drawPart(coat.actor[joint:"arm"+tag],root.applied(to:arm.upper),coatPaint)
            drawPart(coat.sleeves[left ? 0:1],root.applied(to:arm.forearm),coatPaint)
            if let palm=GentlySeat.palms[joRig.coat.cut==1 ? 1:0][arm.contact.kind.rawValue] {
                drawPart(palm,root.applied(to:arm.palm),coatPaint)
            }
        }
    }
}
