import Foundation
import simd

extension PipComb {
    struct Cuff {
        let sleeve,glove,bare,open,thumb:ArtPart
        let offset:V3

        init(_ lower:ArtPart,_ side:Float) {
            let wrist=Self.wristFromElbow(side)
            offset=wrist
            let rubber=lower.pieces.filter{$0.material == .rubber}
            let cloth=lower.pieces.filter{$0.material != .rubber}
            sleeve=ArtPart(name:lower.name,pivot:lower.pivot,pieces:cloth)
            func gloveBatch(_ batch:ArtBatch)->ArtBatch {
                let faces=batch.faces.map {
                    ArtFace(a:$0.a-wrist,b:$0.b-wrist,c:$0.c-wrist,n:$0.n)
                }
                return ArtBatch(channel:batch.channel,material:batch.material,color:batch.color,faces:faces)
            }
            let gloveMesh=ArtPart(name:"yellow glove",pivot:.zero,pieces:rubber.map(gloveBatch))
            glove=gloveMesh
            func hand(_ manner:Hand)->ArtPart {
                let faces=gloveMesh.pieces.flatMap(\.faces).map {triangle in
                    func slimmer(_ p:V3)->V3 {
                        let forearm=ease(0.018,0.077,p.y)
                        let spread=ease(0.087,0.140,-p.y)
                        let roll=manner == .open ? spread:0
                        let thumb=manner == .thumb ? ease(0.040,0.080,p.z)*ease(0.055,0.105,-p.y):0
                        return V3(p.x*(0.91-forearm*0.15)-side*0.004*roll-side*0.003*thumb,
                                  p.y-0.008*roll-0.009*thumb,
                                  p.z*(0.95+0.07*roll)+0.005*thumb)
                    }
                    let a=slimmer(triangle.a),b=slimmer(triangle.b),c=slimmer(triangle.c)
                    let n=unit(cross(b-a,c-a))
                    return ArtFace(a:a,b:b,c:c,n:dot(n,triangle.n)>0 ? n:-n)
                }
                let skin=ArtBatch(channel:4,material:.matte,color:rgb(0xe9c3a8),faces:faces)
                return ArtPart(name:"bare hand",pivot:.zero,pieces:[skin])
            }
            bare=hand(.gripping)
            open=hand(.open)
            thumb=hand(.thumb)
        }
        private static func wristFromElbow(_ side:Float)->V3 {PipComb.wristFromElbow(side)}
    }

    struct Rig {
        let actor:ArtModel
        let portrait:ArtModel?
        let comb:ArtPart
        let left,right:Cuff
        static let levels=(0...1).map{level in ArtLibrary.shared.flatMap{Rig($0,level)}}

        init?(_ art:ArtLibrary,_ detail:Int) {
            let level=clamp(detail,0,1)
            guard let actor=art["loveday",level],let comb=art["comb",level] else {return nil}
            self.actor=actor
            portrait=level==0 ? art[Portrait.loveday.rawValue,0]:nil
            self.comb=comb[joint:"body"]
            left=Cuff(actor[joint:"forearmL"],-1)
            right=Cuff(actor[joint:"forearmR"],1)
        }

        struct Limb {
            let top,bottom,tip:Basis
            let error:V3
        }

        func arm(_ pose:Pose,_ side:Float)->Limb {
            let isLeft=side<0
            let suffix=isLeft ? "L":"R"
            let desired=isLeft ? pose.left:pose.right
            let upper=actor[joint:"arm"+suffix],lower=actor[joint:"forearm"+suffix]
            let cuff=isLeft ? left:right
            let humerus=lower.pivot-upper.pivot
            let shrug=isLeft ? 0:ease(31.93,32.40,pose.time)*(1-ease(34.45,34.70,pose.time))*pose.stillTurn
            let socket=pose.chest.at((upper.pivot-torsoPivot)*scale)+up*(0.049*shrug)
            let elbow=pose.chest.x*side*0.65-up*0.84-pose.chest.z*0.08
            let solved=Reach(socket,desired.frame.p,elbow,length(humerus)*scale,length(cuff.offset)*scale,pose.chest.z)
            let error=solved.end-desired.frame.p
            let tip=Basis(p:solved.end,x:desired.frame.x,y:desired.frame.y,z:desired.frame.z)
            return Limb(top:CourierSleeve.align(solved.upper,humerus),bottom:CourierSleeve.align(solved.lower,cuff.offset),
                        tip:tip,error:error)
        }

        func leg(_ pose:Pose,_ side:Float)->Limb {
            let suffix=side<0 ? "L":"R"
            let thigh=actor[joint:"thigh"+suffix],shin=actor[joint:"shin"+suffix],shoe=actor[joint:"shoe"+suffix]
            let sole=side<0 ? pose.leftFoot:pose.rightFoot
            let a=shin.pivot-thigh.pivot,b=shoe.pivot-shin.pivot
            let hip=pose.frame.at(thigh.pivot*scale)
            let ankle=sole.p+sole.y*(shoe.pivot.y*scale)
            let solved=Reach(hip,ankle,pose.frame.z*0.95+pose.frame.x*side*0.16,
                             length(a)*scale,length(b)*scale,pose.frame.z)
            let tip=Basis(p:solved.end,x:sole.x,y:sole.y,z:sole.z)
            return Limb(top:CourierSleeve.align(solved.upper,a),bottom:CourierSleeve.align(solved.lower,b),
                        tip:tip,error:solved.end-ankle)
        }
    }

    struct JoHair {
        let face,pressed,neat,eyes,closed:ArtPart
        let blend:[ArtPart]
        static let close=ArtLibrary.shared.flatMap(JoHair.init)

        init?(_ art:ArtLibrary) {
            guard let portrait=art[Portrait.courier.rawValue,0] else {return nil}
            let head=portrait[joint:"head"]
            let cap=[0x1b2f4a,0x22395a,0x398d8a,0xe4472b,0x344754].map(rgb)
            let keep=head.pieces.filter{batch in
                batch.channel != 0 || !cap.contains(where:{distance_squared(batch.color,$0)<0.00003})
            }
            face=ArtPart(name:head.name,pivot:head.pivot,pieces:keep)
            eyes=portrait[joint:"eyes"]
            closed=portrait[joint:"closed"]
            pressed=Self.shortHair(1)
            neat=Self.shortHair(0)
            blend=(1...5).map{Self.shortHair(Float($0)/6)}
        }

        private static func shortHair(_ pressed:Float)->ArtPart {
            let n=24,m=7
            var dark=[ArtFace](),pale=[ArtFace]()
            func face(_ a:V3,_ b:V3,_ c:V3,_ flash:Bool) {
                let direction=(a+b+c)/3-V3(0,0.176,-0.009)
                let n=unit(cross(b-a,c-a))
                guard length_squared(n)>0.1 else {return}
                let f=dot(n,direction)>0 ? ArtFace(a:a,b:b,c:c,n:n):ArtFace(a:a,b:c,c:b,n:-n)
                if flash {pale.append(f)} else {dark.append(f)}
            }
            for row in 0..<m {
                let y0=Float(row)/Float(m),y1=Float(row+1)/Float(m)
                for slot in 0..<n {
                    let a=Float(slot)*tau/Float(n),b=Float(slot+1)*tau/Float(n)
                    let crest:Float=slot.isMultiple(of:4) && row>1 ? 0.002:0
                    let a0=hair(a,y0,pressed:pressed)
                    let a1=hair(a,y1,pressed:pressed)
                    let b0=hair(b,y0,pressed:pressed)+V3(sin(b),0,cos(b))*crest
                    let b1=hair(b,y1,pressed:pressed)
                    face(a0,b0,a1,false)
                    face(a1,b0,b1,crest>0)
                }
            }
            return ArtPart(name:"title hair",pivot:neckPivot,pieces:[
                ArtBatch(channel:5,material:.matte,color:rgb(0x3b281c),faces:dark),
                ArtBatch(channel:12,material:.matte,color:rgb(0x5f4230),faces:pale)
            ])
        }
    }

    enum Shot {case profile,hands,print}
    static func view(_ shot:Shot,_ pose:Pose,shell:Basis)->Viewpoint {
        let eye:V3,target:V3,fov:Float
        switch shot {
        case .profile:
            eye=V3(-3.21,1.73,1.817)
            target=V3(-1.57,1.19,-0.635)
            fov=0.70
        case .hands:
            eye=pose.touch == .wipe || pose.touch == .thumb ? V3(-0.898,1.64,-1.082):V3(-1.025,1.905,0.158)
            target=pose.contact ?? pose.right.contact
            fov=0.58
        case .print:
            target=pose.caughtPrint?.p ?? pose.left.contact
            eye=pose.caughtPrint?.at(V3(-0.085,0.064,0.296)) ?? V3(-2.04,1.57,0.054)
            fov=0.58
        }
        return Viewpoint(eye:shell.at(eye),target:shell.at(target),fov:fov)
    }

    static func lod(_ pose:Pose,shell:Basis,view:Viewpoint)->Int? {
        let p=shell.at(pose.frame.p+up*0.78)
        let d2=distance_squared(view.eye,p)
        if d2<9 {return 0}
        guard d2<sq(38),dot(p-view.eye,view.forward) > -1.65 else {return nil}
        return d2<sq(10.5) ? 0:1
    }
}

extension Mesh {
    /// One draw source for Loveday, prop lady, platter, comb and her print.
    /// Supply a picture closure for the photographed front, in print coords.
    func pipComb(_ pose:PipComb.Pose,shell:Basis,panes:Mesh?,eye:V3,lod:Int,
                 heldLadder:Bool=false,rig supplied:PipComb.Rig?=nil,
                 picture:((Mesh,Basis)->Void)?=nil) {
        let level=clamp(lod,0,1)
        if let lady=pose.lady {pipLady(lady,shell:shell,panes:panes,detail:level)}
        if let base=pose.base {pipLadyBase(shell.applied(to:base),detail:level)}
        guard let rig=supplied ?? PipComb.Rig.levels[level] else {return}
        let tint=ArtPaint(skin:rgb(0xe9c3a8))
        let scaled=V3(repeating:PipComb.scale)
        func draw(_ part:ArtPart,_ frame:Basis,_ custom:ArtPaint=tint) {
            drawPart(part,shell.applied(to:frame).scaled(scaled),custom)
        }
        let body=rig.actor[joint:"body"]
        draw(body,pose.frame.moved(body.pivot*PipComb.scale))
        draw(rig.actor[joint:"torso"],pose.chest)
        if let portrait=rig.portrait {
            draw(portrait[joint:"head"],pose.head,tint)
            let blink=Portrait.loveday.blinking(pose.time,3)
            draw(portrait[joint:blink ? "closed":"eyes"],pose.head,tint)
        } else {draw(rig.actor[joint:"head"],pose.head)}

        let left=rig.arm(pose,-1),right=rig.arm(pose,1)
        for side:Float in [-1,1] {
            let isLeft=side<0
            let s=isLeft ? "L":"R"
            let arm=isLeft ? left:right
            let cuff=isLeft ? rig.left:rig.right
            let wanted=isLeft ? pose.left:pose.right
            draw(rig.actor[joint:"arm"+s],arm.top)
            draw(cuff.sleeve,arm.bottom)
            if isLeft ? pose.bareLeft:pose.bareRight {
                let hand=wanted.hand == .open ? cuff.open:wanted.hand == .thumb ? cuff.thumb:cuff.bare
                draw(hand,arm.tip,tint)
            }
            let glove=isLeft ? pose.gloves.left:pose.gloves.right
            if var glove {
                let belonged=isLeft ? pose.time<26.45:pose.time<26.78
                glove.p+=belonged ? arm.error:(isLeft ? right.error:left.error)
                draw(cuff.glove,glove)
            }
            let leg=rig.leg(pose,side)
            draw(rig.actor[joint:"thigh"+s],leg.top)
            draw(rig.actor[joint:"shin"+s],leg.bottom)
            draw(rig.actor[joint:"shoe"+s],leg.tip)
        }
        var comb=pose.comb
        let pin=comb.at(PipComb.combPinch)
        let at=distance(pin,pose.right.contact)
        comb.p+=right.error*(1-ease(0.008,0.042,at))
        drawPart(rig.comb,shell.applied(to:comb),tint)
        if var cloth=pose.hanky {
            cloth.p+=right.error
            pipHanky(shell.applied(to:cloth),pose.time,level)
        }
        if var print=pose.caughtPrint {
            print.p+=left.error*(1-ease(0.012,0.075,distance(print.at(PipComb.printPinch),pose.left.contact)))
            pipCombPrint(shell.applied(to:print),heldLadder:heldLadder,drawPencil:level==0,picture:picture)
        }
        if let drain=pose.drain,level==0 {
            (panes ?? self).pipCombDrips(shell.applied(to:drain),eye:eye,time:pose.time)
        }
    }

    /// Override for the live courier's usual head draw during the title only.
    @discardableResult
    func pipJoHair(_ neck:Basis,_ paint:ArtPaint,pressed:Float,time:Float,
                   seed:Int=0,asset supplied:PipComb.JoHair?=nil)->Bool {
        guard let hair=supplied ?? PipComb.JoHair.close else {return false}
        let colour=Portrait.courier.colours(paint)
        drawPart(hair.face,neck,colour)
        drawPart(hair.eyesOrClosed(time,seed),neck,colour)
        let band=pressed.isFinite ? Int((sat(pressed)*6).rounded()):6
        let top=band==0 ? hair.neat:band==6 ? hair.pressed:hair.blend[band-1]
        drawPart(top,neck,colour)
        return true
    }

    /// The same print mesh can follow Jo's hand socket or lie under the wiper.
    /// Camera pixels go in the 79 mm square on its +Z side.
    func pipCombPrint(_ frame:Basis,heldLadder:Bool=false,drawPencil:Bool=true,picture:((Mesh,Basis)->Void)?=nil) {
        let prior=t;t=frame
        defer {t=prior}
        box(.zero,V3(0.091,0.111,0.00135),rgb(0xe0d9c0))
        box(V3(0,0.008,0.00074),V3(0.079,0.079,0.0004),rgb(0x3a4140),.paint)
        if let picture {picture(self,frame.moved(V3(0,0.008,0.00111)))}
        guard drawPencil else {return}
        t=frame.moved(V3(0,0,-0.00088),pi,0,0.06)
        Self.pencil(self,"FEBRUARY",at:V2(-0.036,0.016),size:0.0088)
        if heldLadder {Self.pencil(self,"HELD THE LADDER",at:V2(-0.033,-0.005),size:0.0050)}
    }

    private static let pipPencilForms:[Character:[[V2]]]=[
            "A":[[V2(0,0),V2(0.36,1),V2(0.86,0)],[V2(0.15,0.36),V2(0.65,0.41)]],
            "B":[[V2(0,0),V2(0.02,1),V2(0.55,0.94),V2(0.68,0.74),V2(0.53,0.51),V2(0.10,0.52),V2(0.56,0.51),V2(0.74,0.29),V2(0.62,0.06),V2(0,0)]],
            "D":[[V2(0,0),V2(0.02,1),V2(0.56,0.92),V2(0.81,0.61),V2(0.73,0.23),V2(0.47,0.03),V2(0,0)]],
            "E":[[V2(0.79,0.95),V2(0.04,0.98),V2(0,0),V2(0.80,0.02)],[V2(0.05,0.52),V2(0.62,0.54)]],
            "F":[[V2(0.83,0.97),V2(0.03,0.93),V2(0,0)],[V2(0.05,0.53),V2(0.63,0.56)]],
            "H":[[V2(0,0),V2(0.05,1)],[V2(0.07,0.51),V2(0.72,0.55)],[V2(0.72,0),V2(0.77,1)]],
            "L":[[V2(0.06,0.99),V2(0,0.06),V2(0.75,0)]],
            "R":[[V2(0,0),V2(0.03,1),V2(0.57,0.94),V2(0.76,0.76),V2(0.63,0.54),V2(0.07,0.5)],[V2(0.35,0.49),V2(0.87,0)]],
            "T":[[V2(0,0.92),V2(0.88,1)],[V2(0.49,0.96),V2(0.43,0)]],
            "U":[[V2(0.03,1),V2(0,0.25),V2(0.21,0),V2(0.56,0.06),V2(0.73,0.28),V2(0.77,1)]],
            "Y":[[V2(0,0.97),V2(0.41,0.50),V2(0.87,1)],[V2(0.41,0.5),V2(0.38,0)]]
        ]

    private static func pencil(_ mesh:Mesh,_ word:String,at origin:V2,size:Float) {
        for (i,c) in word.enumerated() {
            let offset=origin+V2(Float(i)*size*0.99,0.00032*sin(Float(i)*2.31))
            func point(_ p:V2)->V3 {
                let q=offset+(p+V2(0.10*p.y,0))*size
                return V3(-q.x,q.y,0)
            }
            for path in pipPencilForms[c] ?? [] {
                for j in 1..<path.count {
                    let a=point(path[j-1]),b=point(path[j])
                    let r=unit(V3(a.y-b.y,b.x-a.x,0))*(size*0.031)
                    mesh.quad(mesh.t.at(a-r),mesh.t.at(b-r),mesh.t.at(b+r),mesh.t.at(a+r),rgb(0x665e53))
                }
            }
        }
    }

    private func pipHanky(_ frame:Basis,_ time:Float,_ lod:Int) {
        let prior=t;t=frame
        defer {t=prior}
        let n=lod==0 ? 4:2
        func corner(_ u:Float,_ v:Float)->V3 {
            let x=(u-0.50)*0.108,y=(v-0.50)*0.086
            let stage=0.004*sin(u*9+v*4+time*9)-0.009*sq(2*v-1)
            return frame.at(V3(x,y-0.013*sq(2*u-1),stage))
        }
        for j in 0..<n {for i in 0..<n {
            let u=Float(i)/Float(n),v=Float(j)/Float(n),d=1/Float(n)
            let a=corner(u,v),b=corner(u+d,v),c=corner(u+d,v+d),e=corner(u,v+d)
            let stripe=i==0 || i==n-1 || j==0
            let linen=rgb(stripe ? 0xabb7b3:0xd9d6c2)
            quad(a,b,c,e,linen);quad(e,c,b,a,linen*0.91)
        }}
    }

    private func pipCombDrips(_ frame:Basis,eye:V3,time:Float) {
        let prior=t;t = .identity
        defer {t=prior}
        for i in 0..<9 {
            let j=Float(i)
            let age=time-(29.13+j*0.016)
            if age<0 || age>0.30 {continue}
            let offset=V3(0.001*j,0,0.004*j-0.014)
            let origin=frame.at(offset)
            func drop(_ t:Float)->V3 {
                origin+frame.x*(0.23*t)+frame.z*(0.045*sin(j*2.7)*t)-up*(0.29*t+4.9*t*t)
            }
            let a=drop(max(0,age-0.018)),b=drop(age)
            let side=unit(cross(b-a,eye-b))*0.0011
            tri(a,b-side,b+side,rgb(0x9caeb8),.clearCab)
        }
    }
}

private extension PipComb.JoHair {
    func eyesOrClosed(_ time:Float,_ seed:Int)->ArtPart {
        Portrait.courier.blinking(time,seed) ? closed:eyes
    }
}
