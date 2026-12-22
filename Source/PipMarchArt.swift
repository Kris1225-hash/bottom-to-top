import simd

enum PipMarchArt {
    struct Lettering {
        let title,wick:Basis
        var rear:Float=0
        static let safe=V2(1.52,0.55)
        static let busSafeWidth=PipBus.titleSafeWidth
    }

    /// Lever the original single-piece tripod legs in towards the pole.
    /// All the camera parts above the crown retain their stock position.
    fileprivate static func stowedStand(_ part:ArtPart)->ArtPart {
        ArtPart(name:part.name,pivot:part.pivot,pieces:part.pieces.map{group in
            func fold(_ a:V3)->V3 {
                let u=ease(0.69,0.99,a.y+part.pivot.y)
                let travel=mix(0.245,1,u)
                return V3(a.x*travel,a.y,a.z*travel)
            }
            let faces=group.faces.map{face in
                let a=fold(face.a),b=fold(face.b),c=fold(face.c)
                let n=unit(cross(b-a,c-a))
                return ArtFace(a:a,b:b,c:c,n:dot(n,face.n)<0 ? -n:n)
            }
            return ArtBatch(channel:group.channel,material:group.material,color:group.color,faces:faces)
        })
    }

    static let tripod:[ArtPart?]=(0...1).map{lod in
        (ArtLibrary.shared?["portraitkit",lod]).map{stowedStand($0[joint:"stand"])}
    }

    static func ladyPose(_ progress:Float,compact:Bool=false)->PipLady.Pose {
        guard progress>0.001 else {return PipLady.upright(.identity)}
        let t=sat(progress)
        let hip=Basis(V3(0,mix(PipLady.hipHeight,compact ? 0.530:0.459,t),(compact ? 0.077:-0.051)*t),-0.035*t)
        let chest=hip.moved(.zero,0,(compact ? -0.06:0.096)*t,-0.019*t)
        return PipLady.Pose(hips:hip,chest:chest,
                            left:PipCar.Foot(p:V3(-0.115,0.106,(compact ? 0.323:0.381)*t),yaw:-0.089*t),
                            right:PipCar.Foot(p:V3(0.115,0.108,(compact ? 0.356:0.414)*t),yaw:0.024*t),
                            kneeBias:V3(0,0,1))
    }
    struct Ride {
        let frame:PipMarch.Frame
        let rear:Float
    }

    /// Keep the simulation’s boarding clock and the existing entrance block.
    /// Match only the interior path, handoff and seating to the visible bus.
    static func boarding(_ bus:PipBus,in shell:Basis,on route:PipMarch.Route,takingLady:Bool)->Ride? {
        guard let before=bus.boarding else {return nil}
        return boarding(before,age:bus.boardAge,in:shell,on:route,takingLady:takingLady)
    }

    static func boarding(_ socket:PipBus.Boarding,age:Float,in shell:Basis,on route:PipMarch.Route,
                         takingLady:Bool)->Ride {
        let old=PipMarch.boarding(socket,in:shell,on:route,takingLady:takingLady)
        let t=clamp(age.isFinite ? age:0,0,PipBus.boardingDuration)
        guard t>2.07 else {return Ride(frame:old,rear:0)}
        let sitting=ease(4.03,4.60,t)
        let lane=ease(2.08,3.75,t)
        let cross=ease(3.80,4.34,t)
        let nearSeat=PipBusArt.rearSeats[0]
        let station=mix(2.392,-3.019,lane)
        let climb=0.329+0.226*ease(-0.91,-1.34,station)+0.239*ease(-1.35,-1.64,station)
        let aisle=V3(mix(-0.42,0.013,ease(2.07,2.36,t)),climb,station)
        var pos=lerp(aisle,nearSeat.p,cross)
        pos.z=mix(aisle.z,nearSeat.p.z,ease(4.04,4.60,t))
        let headTurn=mix(yawOf(xz(socket.loveday.z)),pi,ease(2.08,2.69,t))
        let feet=shell.applied(to:Basis(pos,headTurn))
        let lastStep=ease(2.08,2.19,t)*(1-ease(3.59,3.83,t))
        let truePace=distance(xz(aisle),V2(-0.42,2.392))<0.08 ? 0:socket.pace*lastStep
        let setLady=ease(3.75,4.42,t)
        let liftLady=ease(3.26,3.72,t)
        let carry=feet.moved(V3(-0.185,0.048-0.039*liftLady+0.07*smoothBump(t,2.8,3.25),0.219-0.392*liftLady),0.24,-0.05)
        let setDown=PipBusArt.rearSeats[1].moved(V3(0,0.03*(1-setLady),0.27*(1-ease(4.14,4.60,t))))
        let lady=takingLady ? blend(carry,shell.applied(to:setDown),setLady):nil

        let rail=ease(2.95,3.60,t)
        let raised=ease(2.86,3.46,t)
        let across=ease(3.83,4.12,t)
        let shelf=ease(4.03,4.36,t)
        let tip=ease(4.28,4.58,t)
        let dock=ease(4.40,4.59,t)
        let oldCentre=shell.localPoint(old.board.at(up))
        let clear=ease(2.08,2.39,t)
        let lift=ease(2.98,3.40,t)
        var centre=V3(mix(oldCentre.x,0.010,clear),mix(oldCentre.y,2.185,lift),mix(oldCentre.z,-2.47,rail))
        centre=lerp(centre,V3(0.005,2.177,-3.090),shelf)
        let pitch=1.515*raised*(1-tip)
        // The trailing edge follows the lining while the sign tips down.
        let slot=PipBusArt.rearPanel.at(up)
        centre=lerp(centre,slot+V3(0,0,0.406*sin(pitch)),dock)
        let face=Basis(centre,mix(-pi*0.5,0,across),pitch)
        let newBoard=shell.applied(to:face.moved(-up))
        let board=blend(old.board,newBoard,ease(2.07,2.26,t))
        let mark=ease(4.39,4.58,t)
        let through=ease(2.08,2.36,t)
        let lap=ease(3.83,4.56,t)
        let getUp=smoothBump(t,2.82,3.28)
        let radio=blend(old.radio,feet.moved(V3(0.042,0.98-0.42*lap+0.05*getUp,
                                              0.194+0.035*lap),0.73,0.04,-0.13),through)
        let onBack=blend(old.tripod,feet.moved(V3(-0.052,0.564,-0.138),0,-0.39,0.13),through)
        let tripod=blend(onBack,shell.moved(V3(0.024,0.915,-1.755),0,-pi*0.5),
                         ease(3.22,3.99,t))
        let shoulder=feet.at(V3(0.206,1.03-0.31*sitting,0.081))
        let at=board.localPoint(shoulder)
        let stay=ease(3.10,3.36,t)
        let side=clamp(at.x,-0.807,0.807)
        let edge=V3(side,at.y<1 ? 0.626:1.383,0.035)
        let near=V3(side,clamp(at.y,0.626,1.383),-0.026)
        let trim=lerp(near,edge,ease(4.06,4.32,t))
        let held=lerp(board.at(PipMarch.grip),board.at(trim),stay)
        let reach=distance(shoulder,held)
        let right=reach<0.575 && t<4.44 ? held:nil
        let left=takingLady && setLady<0.91 ? lady?.at(up*PipLady.hipHeight+PipLady.carryGrip):nil
        let glance=0.24*ease(4.34,4.60,t)
        let base=PipMarch.Frame(feet:feet,lady:lady,board:board,skids:old.skids,
                                radio:radio,tripod:tripod,leftHand:left,rightHand:right,
                                pace:truePace,phase:old.phase,carry:1-dock,glance:glance,
                                sit:sitting,ladySit:ease(3.09,4.52,t),takingBoard:true,hasLiftedLady:takingLady)
        return Ride(frame:base,rear:mark)
    }

    private static func smoothBump(_ t:Float,_ first:Float,_ last:Float)->Float {
        let a=sat((t-first)/(last-first))
        return sq(sin(pi*a))
    }

    private static func blend(_ a:Basis,_ b:Basis,_ t:Float)->Basis {
        if t<=0 {return a}
        if t>=1 {return b}
        let x=simd_quatf(simd_float3x3(a.x,a.y,a.z)),y=simd_quatf(simd_float3x3(b.x,b.y,b.z))
        let r=simd_float3x3(simd_slerp(x,y,t)).columns
        return Basis(p:lerp(a.p,b.p,t),x:r.0,y:r.1,z:r.2)
    }

}

extension Mesh {
    /// Draw the moving troupe or reuse it on the actual bus sockets.
    /// The caller supplies lettering, ghosts and title inserts on the
    /// returned faces. Those axes stay attached to the supported board.
    @discardableResult
    func pipMarch(_ pose:PipMarch.Frame,eye:V3,panes:Mesh?,
                  seconds:Float,showSkids:Bool=true,rear:Float=0,models:ArtLibrary?=ArtLibrary.shared)->PipMarchArt.Lettering {
        let faces=PipMarchArt.Lettering(title:pose.titleFace,wick:pose.wickFace,rear:rear)
        guard let art=models else {return faces}
        let p=pose.feet.p,d=distance_squared(eye,p)
        let lod=d<sq(30) ? 0:1
        let saved=t
        defer {t=saved}
        if d<sq(123) {
            if let loveday=art["loveday",lod] {
                self.pose(loveday,pose.feet.scaled(V3(repeating:PipMarch.height)),pose.phase,pose.pace,0,
                          ArtPaint(),seconds,pose.glance,nil,nil,false,nil,.loveday,63,
                          pose.sit>0.001,6,pose.sit,palms:(pose.leftHand,pose.rightHand))
            }
            if let feet=pose.lady {
                pipLady(PipMarchArt.ladyPose(pose.ladySit,compact:pose.ladySit>0),shell:feet,panes:panes,detail:lod)
            }
            drawMarchRadio(art,pose,seconds,lod)
            drawMarchTripod(art,pose,lod)
        }
        if distance_squared(eye,pose.titleFace.p)<sq(138) {
            drawMarchFlat(pose.board,showSkids ? pose.skids:nil,in:art,lod:lod)
            if rear>0.98 {
                t=pose.board
                for x:Float in [-0.59,0.59] {
                    box(V3(x,0.508,0.003),V3(0.058,0.236,0.043),rgb(0x514c42))
                    box(V3(x,0.601,0.003),V3(0.079,0.039,0.065),rgb(0x343b38))
                }
            }
        }
        return faces
    }

    func pipMarchWords(_ lettering:PipMarchArt.Lettering) {
        let saved=t
        defer {t=saved}
        let rear=sat(lettering.rear)
        t=lettering.title
        label("HARD SHOULDER",V3(0,mix(0.112,0.280,rear),0.005),
              V2(mix(1.503,1.30,rear),mix(0.195,0.111,rear)),0xfff0cb,0)
        label("F M",V3(0,mix(-0.135,0.145,rear),0.005),
              V2(mix(0.502,0.442,rear),mix(0.172,0.095,rear)),0xffb441,0)
        t=lettering.wick
        label("WICK",V3(0,0,0.006),V2(1.297,0.438),0x152126,0)
    }

    func drawMarchFlat(_ board:Basis,_ skids:Basis?,in art:ArtLibrary,lod:Int) {
        guard let sign=art["wickflat",min(1,lod)] else {return}
        let paint=ArtPaint()
        let sheet=sign[joint:"board"]
        drawPart(sheet,board.moved(sheet.pivot),paint)
        if let skids {
            for leg in ["legL","legR"].map({sign[joint:$0]}) {
                drawPart(leg,skids.moved(leg.pivot),paint)
            }
        }
    }

    private func drawMarchRadio(_ art:ArtLibrary,_ pose:PipMarch.Frame,_ seconds:Float,_ lod:Int) {
        guard let radio=art["schoolradio",lod] else {return}
        let root=pose.radio,paint=ArtPaint()
        let aerial=0.014*sin(pose.phase)*ease(0,2.6,pose.pace)
        for part in radio.parts {
            switch part.name {
            case "dial":drawPart(part,root.moved(part.pivot,0,0,0.016*sin(seconds*1.5)),paint)
            case "aerial","aerial2","aerial3":
                let extensionY:Float=part.name=="aerial2" ? 0.052:part.name=="aerial3" ? 0.090:0
                drawPart(part,root.moved(part.pivot,0,aerial,-0.042).moved(up*extensionY),paint)
            default:drawPart(part,root.moved(part.pivot),paint)
            }
        }
        if lod==0 {
            t = .identity
            let clip=root.at(V3(0,0.048,-0.007))
            let sleeve=pose.feet.at(V3(0.228,1.021-0.13*pose.sit,0.145))
            beam(clip,sleeve,0.013,rgb(0x4a5047),.matte,0.009)
        }
    }

    private func drawMarchTripod(_ art:ArtLibrary,_ pose:PipMarch.Frame,_ lod:Int) {
        guard let camera=art["portraitkit",lod] else {return}
        let root=pose.tripod.scaled(V3(0.964,0.881,0.964)),paint=ArtPaint()
        for piece in camera.parts where piece.name != "print" {
            let part=piece.name=="stand" ? PipMarchArt.tripod[lod] ?? PipMarchArt.stowedStand(piece):piece
            drawPart(part,root.moved(part.pivot),paint)
        }
        if lod==0 && pose.sit<0.21 {
            // The short strap carries the collapsed feet instead of
            // letting the original open tripod rake across her knees.
            t = .identity
            for side:Float in [-1,1] {
                let on=pose.feet.at(V3(side*0.168,1.365,-0.062))
                let around=pose.feet.at(V3(side*0.146,1.258,0.115))
                let bottom=pose.feet.at(V3(side*0.21,0.95,-0.03))
                beam(on,around,0.028,rgb(0x47382f),.matte,0.014)
                beam(around,bottom,0.028,rgb(0x47382f),.matte,0.012)
                beam(bottom,root.at(V3(0,0.38,0.004)),0.028,rgb(0x47382f),.matte,0.012)
            }
        }
    }
}
