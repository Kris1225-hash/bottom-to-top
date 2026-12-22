import Foundation
import simd

extension PipCar {
    static func sleepView(shell:Basis)->Viewpoint {
        Viewpoint(eye:shell.at(V3(-1.438,1.260,0.300)),target:shell.at(V3(-0.485,1.279,-0.134)),fov:0.431)
    }

    struct Trim {
        let model:ArtModel
        let skin:BodySkin
        let windscreen,port,starboard:ArtPart
        let chair,panel,cabin,wheel:ArtPart?
        init?(_ art:ArtLibrary) {
            guard let car=art["hatch",0] else {return nil}
            model=car
            skin=BodySkin(.hatch,car[joint:"body"])
            windscreen=skin.glass
            port=Skipper.Cab.clear(skin.upperL)
            starboard=skin.upperR
            chair=art["seat_road",0].map{$0[joint:"body"]}
            panel=art["panel_road",0].map{$0[joint:"body"]}
            cabin=art["cabin_road",0].map{$0[joint:"body"]}
            wheel=art["cabin_road",0].map{$0[joint:"wheel"]}
        }
        static let stock=ArtLibrary.shared.flatMap(Trim.init)

        static func doorPanel(_ leaf:Basis,_ side:Float)->Basis {
            let shape=PipCar.shape
            let p=V3(side*(shape.x-0.074),shape.sill+0.007,(shape.hinge+shape.back)*0.5)
            return leaf.moved(p).scaled(V3(side,(shape.belt-shape.sill-0.043)/0.536,(shape.swing-0.015)/0.900))
        }
    }

    struct JoRig {
        let coat,legs:ArtModel
        let paint:ArtPaint
        let portrait:ArtModel?
        let pressed:(head:ArtPart,mark:ArtPart)?
        init?(_ outfit:RigOut,_ art:ArtLibrary) {
            guard let coat=art[outfit.coat.asset,0],let legs=art[outfit.legs.asset,0] else {return nil}
            self.coat=coat;self.legs=legs
            paint=outfit.fabric
            portrait=art[Portrait.courier.rawValue,0]
            pressed=portrait.map{Self.press($0[joint:"head"])}
        }

        // Separate part transforms also give the CPU geometry check the
        // actual boot, sleeve, shoulder and eye geometry seen in the shot.
        func pose(_ jo:Jo)->[(ArtPart,Basis,ArtPaint)] {
            let pelvis=legs[joint:"body"],torso=coat[joint:"torso"],head=coat[joint:"head"]
            let s=jo.scale,k=V3(repeating:s)
            let origin=V3(0,(legs[joint:"thighL"].pivot.y+legs[joint:"thighR"].pivot.y)*0.5,0)
            // The head has an independent window mark. Lean the jacket
            // and its shoulder sockets up to the stock neck pivot.
            let neckline=jo.head.p-jo.hips.p
            let upJacket=unit(neckline)
            let right=unit(cross(upJacket,jo.chest.z))
            let lengthRatio=length(neckline)/((head.pivot.y-origin.y)*s)
            let chest=Basis(p:jo.hips.p,x:right,y:upJacket*lengthRatio,z:cross(right,upJacket))
            let garment=chest.moved((torso.pivot-origin)*s)
            var parts:[(ArtPart,Basis,ArtPaint)]=[
                (pelvis,jo.hips.moved((pelvis.pivot-origin)*s).scaled(k),paint),(torso,garment.scaled(k),paint)
            ]
            if let portrait {
                let skin=Portrait.courier.colours(paint)
                let mark=jo.imprint*(1-ease(0.02,0.43,abs(jo.head.p.x+0.48)))
                if mark>0.002,let pressed {
                    var cheek=skin
                    cheek.skin*=lerp(V3(repeating:1),V3(1.05,0.78,0.73),mark*0.78)
                    parts.append((pressed.head,jo.head.scaled(k),skin))
                    parts.append((pressed.mark,jo.head.scaled(k),cheek))
                } else {parts.append((portrait[joint:"head"],jo.head.scaled(k),skin))}
                let blink=jo.eyes<0.53
                let lids=portrait[joint:blink ? "closed":"eyes"]
                parts.append((lids,jo.head.scaled(k),skin))
            } else {parts.append((head,jo.head.scaled(k),paint))}
            for side:Float in [-1,1] {
                let left=side<0,suffix=left ? "L":"R"
                let thigh=legs[joint:"thigh"+suffix],shin=legs[joint:"shin"+suffix],boot=legs[joint:"shoe"+suffix]
                let a=shin.pivot-thigh.pivot,b=boot.pivot-shin.pivot
                let hip=jo.hips.at((thigh.pivot-origin)*s)
                let foot=left ? jo.left:jo.right
                let recline=ease(0.793,1.183,foot.p.y)
                let pole=jo.hips.z*(1-2.2*max(recline,jo.swivel))+jo.hips.x*(0.24*side)+up*jo.tuck
                let flex=Reach(hip,foot.p,pole,length(a)*s,length(b)*s,foot.frame.z)
                let footAt=Basis(p:flex.end,x:foot.frame.x,y:foot.frame.y,z:foot.frame.z)
                parts.append((thigh,CourierSleeve.align(flex.upper,a).scaled(k),paint))
                parts.append((shin,CourierSleeve.align(flex.lower,b).scaled(k),paint))
                parts.append((boot,footAt.scaled(k),paint))

                let arm=coat[joint:"arm"+suffix],sleeve=coat[joint:"forearm"+suffix]
                let humerus=sleeve.pivot-arm.pivot,e=CourierSleeve.seam(side)
                let shoulder=garment.at((arm.pivot-torso.pivot)*s)
                // The stock forearm includes hand and cuff. The end mark
                // is the centre of that hand, just beyond its seam.
                let palm=left ? jo.handL:jo.handR
                let reach=Reach(shoulder,palm,chest.x*(side*mix(0.30,-0.40,1-jo.eyes))-up,
                                length(humerus)*s,(length(e)+0.045)*s,jo.chest.z)
                parts.append((arm,CourierSleeve.align(reach.upper,humerus).scaled(k),paint))
                parts.append((sleeve,CourierSleeve.align(reach.lower,e).scaled(k),paint))
            }
            return parts
        }
        // Split the original cheek into a slender pressure mark. The
        // triangles share the same surface, depth and artist normals.
        private static func press(_ part:ArtPart)->(ArtPart,ArtPart) {
            let strip=[V4(0,1,0,-0.067),V4(0,-1,0,0.118),V4(0,0,1,-0.044),
                       V4(-1,0,0,-0.038),V4(1,0.74,0.46,-0.010),V4(-1,-0.74,-0.46,0.019)]
            var clear=[ArtBatch](),red=[ArtBatch]()
            for batch in part.pieces {
                if batch.channel != 4 {clear.append(batch);continue}
                var skin=[ArtFace](),edge=[ArtFace]()
                for face in batch.faces {BodySkin.trim(face,strip,&edge,&skin)}
                func with(_ faces:[ArtFace])->ArtBatch {
                    ArtBatch(channel:batch.channel,material:batch.material,color:batch.color,faces:faces)
                }
                if !skin.isEmpty {clear.append(with(skin))}
                if !edge.isEmpty {red.append(with(edge))}
            }
            return (ArtPart(name:part.name,pivot:part.pivot,pieces:clear),
                    ArtPart(name:"cheek",pivot:part.pivot,pieces:red))
        }
        static let stock=ArtLibrary.shared.flatMap{JoRig(RigOut(),$0)}

    }
}

extension Mesh {
    /// Complete parked set-piece. Pass the same translucent batch used for
    /// normal vehicle panes, and omit the parked Midge from the normal pass.
    /// After the player can drive, use their normal car and pipLadySeat.
    func pipMidge(_ shot:PipCar.Sample,shell:Basis,panes:Mesh,number:Int=0,
                  colour:Int=Vehicle.hatch.paint,lamps:Bool=false,outfit:RigOut=RigOut(),
                  detail:Int=0,models:ArtLibrary?=ArtLibrary.shared) {
        guard let models else {return}
        let old=t
        defer {t=old}
        if let car=PipCar.Trim.stock ?? PipCar.Trim(models) {
            var paint=ArtPaint(paint:rgb(colour),car:true,lights:lamps)
            paint.clock=shot.clock
            let leaf=PipCar.leftDoor(shell,shot.door)
            let skin=car.skin
            drawPart(skin.body,shell,paint)
            drawPart(skin.left,leaf,paint)
            drawPart(skin.right,shell,paint)
            panes.drawPart(car.windscreen,shell,paint)
            panes.drawPart(car.port,leaf,paint)
            panes.drawPart(car.starboard,shell,paint)

            let road=Chassis(shell,.zero,0,0)
            for part in car.model.parts where part.name != "body" {
                let wheel=["frontL","frontR","rearL","rearR"].contains(part.name)
                let frame=wheel ? road.wheel(part.pivot,front:part.pivot.z>0):shell.moved(part.pivot)
                drawPart(part,frame,paint)
            }
            let eye=shell.moved(Vehicle.hatch.eye)
            if let cabin=car.cabin {drawPart(cabin,eye,paint)}
            if let wheel=car.wheel {drawPart(wheel,eye.applied(to:DrivingSeat.wheelBasis(0)),paint)}
            for s:Float in [-1,1] {
                let door=PipCar.shape,hip=door.hip
                if let seat=car.chair {
                    let frame=shell.moved(V3(s*hip.x,hip.y,hip.z)).scaled(V3(s,1,1))
                    drawPart(seat,frame,paint)
                }
                if let panel=car.panel {
                    let frame=PipCar.Trim.doorPanel(s<0 ? leaf:shell,s)
                    drawPart(panel,frame,paint)
                }
            }
            t=shell
            if detail==0 {
                let twine=rgb(0xc7b593)
                for j in 0..<22 {
                    func coil(_ j:Int)->V3 {
                        let f=Float(j)*tau/12
                        return V3(0.080+cos(f)*0.055,0.961+Float(j)*0.00045,-0.887+sin(f)*0.035)
                    }
                    beam(coil(j),coil(j+1),0.0032,twine)
                }
                beam(V3(0.106,0.963,-0.920),V3(0.218,0.969,-0.954),0.0032,twine)
            }
            for plate in car.model.plates {
                label(Vehicle.hatch.plate(number),plate.center,plate.size,0x141919,0,back:plate.back)
            }
        }
        if let jo=shot.jo {
            let outfitRig=outfit == RigOut() ? PipCar.JoRig.stock:PipCar.JoRig(outfit,models)
            outfitRig.map{pipJo(jo,shell:shell,rig:$0)}
        }
        if let prop=shot.lady {pipLady(prop,shell:shell,panes:panes,detail:detail)}
        if let disk=shot.platter {pipLadyBase(shell.applied(to:disk),detail:detail)}
    }

    func pipJo(_ jo:PipCar.Jo,shell:Basis,rig:PipCar.JoRig) {
        for (part,frame,paint) in rig.pose(jo) {
            drawPart(part,shell.applied(to:frame),paint)
        }
    }
}
