import Foundation
import simd

extension HedleyBoarding {
    // Locate the last ring of sleeve cloth on the supplied Hedley model.
    // The rest of the mesh stays with his hand when the wrist turns over.
    struct Cuff {
        let sleeve,stockHand:ArtPart
        let pivot:V3

        init(_ arm:ArtPart,_ side:Float) {
            pivot=V3(0.012*side,-0.232,0.026)
            let cut=[V4(0,1,0,-pivot.y)]
            var above=[ArtBatch](),below=[ArtBatch]()
            for batch in arm.pieces {
                var a=[ArtFace](),b=[ArtFace]()
                for f in batch.faces {BodySkin.trim(f,cut,&a,&b)}
                if !a.isEmpty {
                    above.append(ArtBatch(channel:batch.channel,material:batch.material,color:batch.color,faces:a))
                }
                if !b.isEmpty {
                    below.append(ArtBatch(channel:batch.channel,material:batch.material,color:batch.color,faces:b))
                }
            }
            sleeve=ArtPart(name:arm.name,pivot:arm.pivot,pieces:above)
            stockHand=ArtPart(name:arm.name,pivot:arm.pivot,pieces:below)
        }
    }

    struct Wardrobe {
        let actor:ArtModel
        let torso:ArtPart
        let cuffs:[Cuff]

        init(_ actor:ArtModel) {
            self.actor=actor
            let pocket=actor[joint:"torso"]
            let kept=pocket.pieces.compactMap {batch -> ArtBatch? in
                let fin=rgb(0x9fa79c)
                let faces=batch.faces.filter {face in
                    // The baked-in pocket whiting has already been left on the van seat.
                    // Keep the cloth, the pocket lip and the scattered scales beyond it.
                    guard batch.material == .metal || distance_squared(batch.color,fin)<0.0004 else {return true}
                    let q=(face.a+face.b+face.c)/3+pocket.pivot
                    return q.x > -0.086 || q.x < -0.231 || q.y < 1.234 || q.y > 1.375 || q.z < 0.075
                }
                guard !faces.isEmpty else {return nil}
                return ArtBatch(channel:batch.channel,material:batch.material,color:batch.color,faces:faces)
            }
            torso=ArtPart(name:pocket.name,pivot:pocket.pivot,pieces:kept)
            cuffs=[Cuff(actor[joint:"forearmL"],-1),Cuff(actor[joint:"forearmR"],1)]
        }

        static let levels:[Wardrobe?]=(0...1).map { ArtLibrary.shared?["hedley",$0].map(Wardrobe.init) }
    }

    struct JointArm {
        let upper,lower:Basis
        let skin:Basis
        let active:Contact
        let miss:Float
    }

    struct JointLeg {
        let upper,lower,shoe:Basis
        let miss:Float
    }

    struct Skeleton {
        let pelvis,chest,neck:Basis
        let arms:[JointArm]
        let legs:[JointLeg]

        init(_ pose:Pose,_ clothes:Wardrobe) {
            let actor=clothes.actor,root=pose.frame
            let body=actor[joint:"body"],spine=clothes.torso,head=actor[joint:"head"]
            let pelvis=root.moved(body.pivot,0,0,pose.roll*0.59)
            self.pelvis=pelvis
            let chest=root.moved(spine.pivot,pose.twist,-pose.lean,pose.roll)
            self.chest=chest
            neck=chest.moved(head.pivot-spine.pivot,pose.glance,pose.nod,pose.roll*0.05)
            var arms=[JointArm](),legs=[JointLeg]()
            for i in 0..<2 {
                let side:Float=i==0 ? -1:1
                let k=i==0 ? "L":"R"
                let upper=actor[joint:"arm"+k],lower=actor[joint:"forearm"+k]
                let s=pose.hands[i]
                let pivot=chest.at(upper.pivot-spine.pivot)
                let descend=(upper.pivot-lower.pivot)
                let drift=mix(side*0.54,i==0 ? 0.41:0.44,pose.seat)
                let elbowPole=root.rotate(V3(drift,-1,-0.14))
                let relaxed=chest.at(V3(side*0.292,-0.080,0.112))
                let wrist:V3
                switch s.contact {
                case .loose: wrist=s.target.p
                case .bag,.rail: wrist=s.target.at(V3(side*0.007,0.101,-0.031))
                case .letter: wrist=s.target.at(V3(-0.014,0.065,-0.033))
                case .acknowledge:
                    // Uncurl from the handle in place, then turn the palm towards the window.
                    let lift=s.bind
                    wrist=s.target.p+root.rotate(lerp(V3(0,0.098,-0.030),V3(0,-0.064,-0.018),lift))
                }
                let contactWeight=s.contact == .acknowledge ? 1:s.bind
                let want=s.contact == .loose ? wrist:lerp(relaxed,wrist,contactWeight)
                let cuff=clothes.cuffs[i].pivot
                let reach=Reach(pivot,want,elbowPole,length(descend),length(cuff),root.z)
                let sleeve=CourierSleeve.align(reach.lower,cuff)
                let top=CourierSleeve.align(reach.upper,-descend)
                let stuck=s.contact != .loose && s.bind>0.35
                let skin:Basis
                if stuck {
                    let p=s.target.p+reach.end-wrist
                    skin=Basis(p:p,x:s.target.x,y:s.target.y,z:s.target.z)
                } else {skin=sleeve}
                arms.append(JointArm(upper:top,lower:sleeve,skin:skin,active:stuck ? s.contact:.loose,
                                     miss:distance(reach.end,want)))

                let thigh=actor[joint:"thigh"+k],shin=actor[joint:"shin"+k],shoe=actor[joint:"shoe"+k]
                let sole=pose.feet[i].frame
                let ankle=sole.p+sole.y*shoe.pivot.y
                let hip=root.at(thigh.pivot)
                let a=shin.pivot-thigh.pivot,b=shoe.pivot-shin.pivot
                let leg=Reach(hip,ankle,root.rotate(V3(side*0.13,0,1)),length(a),length(b),root.z)
                legs.append(JointLeg(upper:CourierSleeve.align(leg.upper,a),lower:CourierSleeve.align(leg.lower,b),
                                     shoe:Basis(p:leg.end,x:sole.x,y:sole.y,z:sole.z),miss:distance(leg.end,ankle)))
            }
            self.arms=arms;self.legs=legs
        }
    }

    /// The fish is discovered back in the van rather than riding in the coach actor's pocket.
    static func fishOnSeat(_ van:Basis)->Basis {
        van.moved(Skipper.Cab.passenger+V3(0.009,-0.082,0.075),-0.36,0.006,0)
    }

    static func lod(_ actor:Pose,view:Viewpoint)->Int? {
        let d=distance(actor.frame.p,view.eye)
        if d<3 {return 0}
        let toward=dot(actor.frame.p-view.eye,view.forward)
        guard d<66,toward > -1.7 else {return nil}
        return d<12 ? 0:d<28 ? 1:2
    }

    static func shot(_ shot:Shot,plan:Plan,stop:HarbourStop,actor:Pose,coach:ParadeCoach.Pose)->Viewpoint {
        let b=coach.basis
        switch shot {
        case .exchange:
            let queue=stop.queue.world
            let f=Basis(queue,stop.queue.yaw)
            let throat=f.at(V3(-2.27,1.54,1.07))
            let paired=(queue+plan.jo.p)*0.5+up*1.182
            return Viewpoint(eye:throat,target:lerp(paired,actor.bag.p+up*0.52,0.39),fov:0.69)
        case .stairs:
            let e=b.at(V3(-3.24,1.49,5.96))
            let aim=b.at(V3(-0.74,1.39,4.18))
            return Viewpoint(eye:e,target:aim,fov:0.79)
        case .glass:
            let seat=ParadeCoach.passengerSeat(coach,row:windowRow,place:windowPlace)!
            let e=seat.at(V3(-1.39,1.392,0.77))
            return Viewpoint(eye:e,target:seat.at(V3(-0.03,1.255,0.102)),fov:0.54)
        }
    }
}

extension Mesh {
    /// Draw Hedley and the letter. The shared bag enters this batch after the press.
    func hedleyBoarding(_ pose:HedleyBoarding.Pose,lod:Int,drawBag:Bool=true) {
        let index=min(1,max(0,lod))
        guard let wardrobe=HedleyBoarding.Wardrobe.levels[index] else {return}
        let actor=wardrobe.actor,rig=HedleyBoarding.Skeleton(pose,wardrobe)
        let paint=ArtPaint()
        let saved=t
        defer {t=saved}
        drawPart(actor[joint:"body"],rig.pelvis,paint)
        drawPart(wardrobe.torso,rig.chest,paint)
        if lod==0 {drawHead(actor[joint:"head"],rig.neck,paint,.hedley,23,pose.time)}
        else {drawPart(actor[joint:"head"],rig.neck,paint)}
        for i in 0..<2 {
            let k=i==0 ? "L":"R"
            let leg=rig.legs[i],arm=rig.arms[i]
            drawPart(actor[joint:"thigh"+k],leg.upper,paint)
            drawPart(actor[joint:"shin"+k],leg.lower,paint)
            drawPart(actor[joint:"shoe"+k],leg.shoe,paint)
            drawPart(actor[joint:"arm"+k],arm.upper,paint)
            drawPart(wardrobe.cuffs[i].sleeve,arm.lower,paint)
            if arm.active == .loose || lod>=2 {
                drawPart(wardrobe.cuffs[i].stockHand,arm.lower,paint)
            } else {
                t=arm.skin
                let side:Float=i==0 ? -1:1
                let cuffCentre=arm.lower.at(wardrobe.cuffs[i].pivot)
                boardingHand(arm.active,side:side,cuff:arm.skin.localPoint(cuffCentre),wave:pose.wave,lod:lod)
            }
        }
        if let art=ArtLibrary.shared {
            if drawBag,pose.phase != .waiting,let bag=art["swimbag",min(2,max(0,lod))] {drawModel(bag,pose.bag,paint)}
            if let letter=pose.letter,let envelope=art["airletter",index] {drawModel(envelope,letter,paint)}
        }
    }

    func lotBoardingFish(_ van:Basis,lod:Int) {
        if let model=ArtLibrary.shared?["fishback",min(1,max(0,lod))] {
            drawModel(model,HedleyBoarding.fishOnSeat(van),ArtPaint())
        }
    }

    private func boardingHand(_ kind:HedleyBoarding.Contact,side:Float,cuff:V3,wave:Float,lod:Int) {
        let hide=rgb(0xd98d74),shade=rgb(0xb4624f),nail=rgb(0xdd9c86)
        let facets=lod==0 ? 7:4
        func bone(_ a:V3,_ b:V3,_ radius:Float,_ taper:Float,_ color:V3) {
            let f=unit(b-a)
            if length_squared(f)<0.1 {return}
            let lateral=unit(cross(abs(f.x)>0.92 ? V3(0,0,1):V3(1,0,0),f))
            tube(t.at(a),t.at(b),t.rotate(lateral),t.rotate(cross(f,lateral)),radius,taper,color,facets,.complexion,true)
        }
        if kind == .acknowledge {
            // The palm rolls up as a single slow acknowledgment. Fingers
            // lift a little late, with the little finger still already curled.
            let open=ease(0.16,0.90,wave)
            let heel=V3(0,-0.037,-0.012),knuckle=V3(0,0.018,-0.015)
            bone(cuff,heel,0.032,0.038,hide)
            bone(heel,knuckle,0.039,0.041,hide)
            for i in 0..<4 {
                let u=Float(i),x=(-0.033+u*0.021)*side
                let span=1-abs(u-1.6)*0.16
                let lift=open*(i<2 ? 1:i==2 ? 0.58:0.25)
                let a=V3(x,0.014,-0.010),b=V3(x*(1+0.15*lift),0.048+0.026*span*lift,0.004)
                let c=V3(x*(1+0.18*lift),0.035+0.062*span*lift,0.021-0.028*lift)
                bone(a,b,0.012,0.010,hide)
                bone(b,c,0.010,0.008,nail)
            }
            bone(V3(-side*0.035,-0.031,-0.008),V3(-side*0.053,0.013,0.010),0.015,0.012,shade)
            return
        }
        let cp=V3(0,0.064,-0.019)
        let knuckle=V3(0,0.036,-0.006)
        bone(cuff,cp,0.031,0.039,hide)
        bone(cp,knuckle,0.039,0.041,hide)
        for i in 0..<4 {
            let x=(-0.031+Float(i)*0.020)*side
            let depth:Float=kind == .letter ? 0.024:0.035
            let elbow=V3(x,0.014,depth)
            let tip=V3(x,-0.019,depth*0.62)
            bone(V3(x,0.034,-0.005),elbow,0.012,0.010,hide)
            bone(elbow,tip,0.010,0.008,nail)
        }
        bone(V3(-side*0.030,0.067,-0.029),V3(-side*0.050,0.033,-0.031),0.016,0.013,shade)
        bone(V3(-side*0.050,0.033,-0.031),V3(-side*0.031,0.002,-0.018),0.013,0.009,hide)
    }
}
