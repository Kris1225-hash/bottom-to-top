import Foundation
import simd

extension PipLadder {
    struct Stock {
        let actor:ArtModel
        let portrait,ladder,can,mitten,comb,radio:ArtModel?
        let sleeves:[Sleeve]

        init?(_ models:ArtLibrary,_ detail:Int=0) {
            let lod=clamp(detail,0,1)
            guard let actor=models["loveday",lod] ?? models["loveday",0] else {return nil}
            self.actor=actor
            portrait=lod==0 ? models["portraitloveday",0]:nil
            ladder=models["ladder",lod] ?? models["ladder",0]
            can=models["rosecan",lod] ?? models["rosecan",0]
            mitten=lod==0 ? models["washmitt",0]:nil
            comb=models["comb",lod]
            radio=models["schoolradio",lod]
            sleeves=["L","R"].map{Sleeve(actor[joint:"forearm"+$0])}
        }
        static let levels:[Stock?]=ArtLibrary.shared.map {library in
            [Stock(library,0),Stock(library,1)]
        } ?? [nil,nil]
    }

    struct Sleeve {
        let upper,hand:ArtPart
        init(_ source:ArtPart) {
            var upper=[ArtBatch](),lower=[ArtBatch]()
            let split=V4(0,1,0,source.pivot.y-0.861)
            for batch in source.pieces {
                var a=[ArtFace](),b=[ArtFace]()
                for f in batch.faces {BodySkin.trim(f,[split],&a,&b)}
                if !a.isEmpty {upper.append(ArtBatch(channel:batch.channel,material:batch.material,color:batch.color,faces:a))}
                if !b.isEmpty {lower.append(ArtBatch(channel:batch.channel,material:batch.material,color:batch.color,faces:b))}
            }
            self.upper=ArtPart(name:"sleeve"+String(source.name.suffix(1)),pivot:source.pivot,pieces:upper)
            hand=ArtPart(name:"hand"+String(source.name.suffix(1)),pivot:source.pivot,pieces:lower)
        }
    }

    struct PartPose {
        let part:ArtPart
        let frame:Basis
        let paint:ArtPaint
        init(_ part:ArtPart,_ frame:Basis,_ paint:ArtPaint) {
            self.part=part;self.frame=frame;self.paint=paint
        }
    }

    /// These are matte label sockets on the actual packs. The director
    /// can put the Graves Only and pencil-check lettering on them.
    static func canInk(_ can:Basis)->Basis {
        can.applied(to:Basis(p:V3(0.1006,0.118,0),x:V3(0,0,-1),y:up,z:V3(1,0,0)))
    }
    static func gloveInk(_ can:Basis)->Basis {
        can.applied(to:Basis(p:V3(0.0483,0.1576,-0.2438),x:-rearKnuckles,y:rearAcross,z:V3(1,0,0)))
    }
    static func gloveView(shell:Basis,_ shot:Sample)->Viewpoint {
        let can=shell.applied(to:shot.can)
        return Viewpoint(eye:can.at(V3(0.62,0.086,-0.155)),
                         target:can.at(V3(0.018,0.129,0.038)),fov:0.87)
    }

    /// The exact centre of the closed back edge of the close-up sleeve.
    static let insertElbow:V3={
        let inset=rearGrip+V3(0.030,0,0)-rearAcross*0.001-rearKnuckles*0.093
        let back = -rearKnuckles
        let arm=unit(V3(0.060,-0.872,-0.495))
        return inset+back*0.018+unit(back+arm)*0.016+arm*(0.088+0.255)
    }()

    static func pose(_ shot:Sample,_ stock:Stock,useInsert:Bool,comb:Bool,radio:Bool)->[PartPose] {
        let a=shot.actor,model=stock.actor
        let s=figureScale,k=V3(repeating:s)
        let torso=model[joint:"torso"]
        let origin=V3(0,0.91,0)
        let jacket=a.chest.moved((torso.pivot-origin)*s)
        let cloth=ArtPaint(skin:rgb(0xcb9e83),hair:rgb(0x827b77))
        var parts=[PartPose(model[joint:"body"],a.hips.moved(-origin*s).scaled(k),cloth),
                   PartPose(torso,jacket.scaled(k),cloth)]
        if let portrait=stock.portrait {
            let face=Portrait.reg.colours(cloth)
            parts.append(PartPose(portrait[joint:"head"],a.head.scaled(k),face))
            parts.append(PartPose(portrait[joint:a.sleepEyes ? "closed":"eyes"],a.head.scaled(k),face))
        } else {parts.append(PartPose(model[joint:"head"],a.head.scaled(k),cloth))}
        for side in 0..<2 {
            let l=side==0,end=l ? "L":"R"
            let foot=l ? a.left:a.right,hand=l ? a.takeL:a.takeR
            let femur=model[joint:"thigh"+end],shin=model[joint:"shin"+end],boot=model[joint:"shoe"+end]
            let nativeTop=shin.pivot-femur.pivot,nativeLower=boot.pivot-shin.pivot
            let start=a.hips.at((femur.pivot-origin)*s)
            let age=shot.elapsed ?? 0
            let descending=ease(0.71,1.18,age)*(1-ease(3.38,3.86,age))
            let knee=mix(0.13,0.88,descending)
            let bias=a.hips.z*mix(1,0.57,descending)+a.hips.x*(l ? -knee:knee)
            let leg=Reach(start,foot.ankle.p,bias,length(nativeTop)*s,length(nativeLower)*s,foot.sole.z)
            parts.append(PartPose(femur,CourierSleeve.align(leg.upper,nativeTop).scaled(k),cloth))
            parts.append(PartPose(shin,CourierSleeve.align(leg.lower,nativeLower).scaled(k),cloth))
            let shoe=foot.ankle
            parts.append(PartPose(boot,Basis(p:leg.end,x:shoe.x,y:shoe.y,z:shoe.z).scaled(k),cloth))

            let upper=model[joint:"arm"+end],fore=model[joint:"forearm"+end]
            let shoulder=jacket.at((upper.pivot-torso.pivot)*s)
            let humerus=fore.pivot-upper.pivot
            if !l,useInsert,let mitten=stock.mitten {
                let elbow=shot.can.at(insertElbow)
                let y=unit(shoulder-elbow)
                let x=unit(cross(y,a.chest.z))
                let limb=Basis(p:shoulder,x:x,y:y,z:cross(x,y))
                let stretch=clamp((distance(shoulder,elbow)+0.025)/(length(humerus)*s),0.74,1.16)
                parts.append(PartPose(upper,CourierSleeve.align(limb,humerus).scaled(V3(s,s*stretch,s)),cloth))
                parts.append(PartPose(mitten[joint:"body"],shot.can,ArtPaint()))
            } else {
                let side:Float=l ? -1:1
                let mark=V3(side*gripX,0.756,0.047)
                let pivot=V3(side*wristX,wristHeight,wristDepth)
                let cuff=pivot-fore.pivot
                let around=l ? 0:ease(0.075,0.21,age)*(1-ease(0.51,0.63,age))
                let elbowBias=lerp(a.chest.x*(side*0.62)-up*0.77,shot.can.x*1.1+up*0.30,around)
                let arm=Reach(shoulder,hand.wrist,elbowBias,length(humerus)*s,length(cuff)*s,a.chest.z)
                let sleeve=stock.sleeves[l ? 0:1]
                parts.append(PartPose(upper,CourierSleeve.align(arm.upper,humerus).scaled(k),cloth))
                parts.append(PartPose(sleeve.upper,CourierSleeve.align(arm.lower,cuff).scaled(k),cloth))
                var grip=hand.handle
                grip.p+=arm.end-hand.wrist
                parts.append(PartPose(sleeve.hand,grip.moved((fore.pivot-mark)*s).scaled(k),cloth))
            }
        }
        if comb,let part=stock.comb {
            let y=unit(V3(-0.060,0.985,-0.164)),z=unit(V3(-0.524,0.108,0.844))
            let mark=Basis(p:(V3(-0.1196,1.2877,0.1091)-torso.pivot)*s,
                           x:unit(cross(y,z)),y:y,z:z)
            parts.append(PartPose(part[joint:"body"],jacket.applied(to:mark).scaled(k),ArtPaint()))
        }
        if radio,let set=stock.radio {
            let mark=jacket.moved((V3(0.147,1.026,0.073)-torso.pivot)*s,0.945)
            for part in set.parts {
                let raised=part.name=="aerial2" ? Float(0.080):part.name=="aerial3" ? Float(0.150):0
                parts.append(PartPose(part,mark.moved(part.pivot+up*raised),ArtPaint()))
            }
        }
        return parts
    }
}

extension Mesh {
    /// The ladder and character are drawn in one moving pass. The stage
    /// can keep the ladder and leave the character/can to normal blocking
    /// once the sample has reached the final foot marks.
    func pipLadder(_ shot:PipLadder.Sample,shell:Basis,detail:Int=0,insertGlove:Bool=false,
                   character:Bool=true,showCan:Bool=true,comb:Bool=true,radio:Bool=false,
                   models:ArtLibrary?=ArtLibrary.shared) {
        guard let models else {return}
        let lod=clamp(detail,0,1)
        guard let stock=PipLadder.Stock.levels[lod] ?? PipLadder.Stock(models,lod) else {return}
        if let ladder=stock.ladder {
            drawModel(ladder,shell.applied(to:shot.ladder),ArtPaint())
        }
        if showCan,let can=stock.can {
            drawModel(can,shell.applied(to:shot.can),ArtPaint())
        }
        if character {
            let parts=PipLadder.pose(shot,stock,useInsert:insertGlove,comb:comb,radio:radio)
            for p in parts {drawPart(p.part,shell.applied(to:p.frame),p.paint)}
        }
    }
}
