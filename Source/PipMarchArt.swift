import simd

enum PipMarchArt {
    struct Lettering {
        let title,wick:Basis
        static let safe=V2(1.52,0.55)
        static let busSafeWidth=PipBus.titleSafeWidth
    }

    /// Lever the original single-piece tripod legs in towards the pole.
    /// All the camera parts above the crown retain their stock position.
    private static func stowedStand(_ part:ArtPart)->ArtPart {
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

    static func ladyPose(_ progress:Float)->PipLady.Pose {
        guard progress>0.001 else {return PipLady.upright(.identity)}
        let t=sat(progress)
        let hip=Basis(V3(0,mix(PipLady.hipHeight,0.459,t),-0.051*t),-0.035*t)
        let chest=hip.moved(.zero,0,0.096*t,-0.019*t)
        return PipLady.Pose(hips:hip,chest:chest,
                            left:PipCar.Foot(p:V3(-0.115,0.106,0.381*t),yaw:-0.089*t),
                            right:PipCar.Foot(p:V3(0.115,0.108,0.414*t),yaw:0.024*t),
                            kneeBias:V3(0,0,1))
    }
}

extension Mesh {
    /// Draw the moving troupe or reuse it on the actual bus sockets.
    /// The caller supplies lettering, ghosts and title inserts on the
    /// returned faces. Those axes stay attached to the supported board.
    @discardableResult
    func pipMarch(_ pose:PipMarch.Frame,eye:V3,panes:Mesh?,
                  seconds:Float,showSkids:Bool=true)->PipMarchArt.Lettering {
        let faces=PipMarchArt.Lettering(title:pose.titleFace,wick:pose.wickFace)
        guard let art=ArtLibrary.shared else {return faces}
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
                pipLady(PipMarchArt.ladyPose(pose.ladySit),shell:feet,panes:panes,detail:lod)
            }
            drawMarchRadio(art,pose,seconds,lod)
            drawMarchTripod(art,pose,lod)
        }
        if distance_squared(eye,pose.titleFace.p)<sq(138) {
            drawMarchFlat(pose.board,showSkids ? pose.skids:nil,in:art,lod:lod)
        }
        return faces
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
            let part=piece.name=="stand" ? PipMarchArt.tripod[lod] ?? piece:piece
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
