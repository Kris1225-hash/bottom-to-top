import Foundation
import simd

/// Seat, pedals, music stands and the player's feet share the band's
/// floor frame. Right on stage is the musician's right, screen left.
enum PlayerRole:Int,CaseIterable {
    case bass,drums,rhythm,horn,fiddle
    var name:String {["senga","rafferty","aggie","donnie","maryhill"][rawValue]}
    var instrument:String {["boxbass","raffkit","boxguitar","boxhorn","boxfiddle"][rawValue]}
    var stand:Basis {
        let locations=[V3(1.535,0,1.26),V3(0.067,0,-1.713),V3(-1.917,0,1.224),
                       V3(-4.223,0,0.532),V3(4.196,0,0.499)]
        let p=locations[rawValue]
        return Platers.stage.moved(p+V3(0,0.852,0),-p.x*0.057)
    }
    var portrait:Portrait? {self == .bass ? .senga:self == .drums ? .rafferty:nil}
    var seed:Int {rawValue*22+33}
}

struct BandMeasure {
    var beat:Float=0,level:Float=0
    var playing=false
    var hands=Clyde.StageHands()
    var nearTip:V3 {hands.drums.left.tip}
    var farTip:V3 {hands.drums.right.tip}
    var pump:Float {1-ease(0,0.56,beat-floor(beat))}
    init(_ s:Run) {
        if let b=s.boxOffice,b.stage == .song,!b.panel.countDown {
            self.init(Float(b.panel.beat),b.panel.energy,true)
        } else {self.init(s.clock*0.418,0.124,false)}
    }
    init(_ b:Float,_ energy:Float,_ active:Bool) {
        beat=b;level=energy;playing=active
        if active {hands=Clyde.hands(at:Double(b))}
    }
}

private extension Reach {
    // The palm on a closed fist lies ahead of the wrist. Solve the elbow
    // against the grip radius first, then rotate about it to seat the mesh.
    init(gripping aim:V3,from shoulder:V3,pole:V3,upperSpan:Float,palm:V3,forward:V3) {
        let span=length(palm)
        let target=Reach(shoulder,aim,pole,upperSpan,span,forward)
        let arc=simd_quatf(from:palm/span,to:V3(0,-1,0))
        upper=target.upper
        let axes=target.lower
        lower=Basis(p:axes.p,x:axes.rotate(arc.act(V3(1,0,0))),
                    y:axes.rotate(arc.act(up)),z:axes.rotate(arc.act(V3(0,0,1))))
        end=lower.at(V3(0,palm.y,0))
    }
}

/// All the endpoints here are in the player's own frame. Limbs are built
/// at the mesh pivots so close-ups do not require a second character rig.
struct StagePose {
    let role:PlayerRole
    let hips,chest,neck:Basis
    var axe=Basis.identity,stick:Basis?
    var left=V3.zero,right=V3.zero
    var plug=V3.zero,strapL=V3.zero,strapR=V3.zero
    var legL:V3,legR:V3
    private var pedalPitch:V2 = .zero
    static let drumstickLength:Float=0.408
    init(_ role:PlayerRole,_ m:BandMeasure) {
        self.role=role
        let t=m.beat,power=m.playing ? 0.39+0.61*m.level:0.084
        let j=Float(role.rawValue),f=sin(pi*t+j*1.44)
        let rise=power*(0.017+0.019*cos(pi*t*2-0.3))
        let sway=power*(cos(pi*t*0.25+j)*0.51+0.49*f)
        let seat=role == .drums
        let shift:Float=seat ? -0.349:-0.035-rise
        let twist=seat ? sway*0.041:0.132*sway
        let front:Float=role == .horn ? 0.034:seat ? 0.19:0.084
        let lean=front+0.042*m.pump*power+0.007*f
        hips=Basis(V3((seat ? 0.022:0.041)*sway,shift,0),twist*0.47)
        chest=hips.moved(V3(0,0.91,0),twist,-lean,-0.053*sway)
        let headDip:Float=role == .fiddle ? -0.143:role == .bass ? -0.032:-0.07
        let turn:Float=role == .fiddle ? -0.36:role == .horn ? 0.03:0.108*sin(t*0.45+j)-twist*0.44
        neck=chest.moved(V3(0,0.59,-0.005),turn,lean+headDip-0.084*m.pump*power,role == .fiddle ? 0.14:sway*0.08)
        legL=V3(-0.163,0.13,-0.052);legR=V3(0.165,0.13,0.111)
        switch role {
        case .bass,.rhythm:
            let low=role == .bass
            let roll:Float=low ? -0.364:-0.245
            axe=chest.moved(V3(0.081,low ? 0.091:0.137,0.224),0.167,0.049,roll+0.037*f)
            let neckTouch=low ? m.hands.bass.left:m.hands.guitar.left
            left=axe.at(neckTouch+V3(0,-0.011,-0.012))
            let pick=low ? m.hands.bass.right:m.hands.guitar.right
            right=axe.at(pick+V3(0.013,0,0.021))
            plug=axe.at(low ? V3(0.202,-0.173,-0.037):V3(0.228,-0.148,-0.036))
            strapL=axe.at(low ? V3(-0.35,0.108,-0.035):V3(-0.266,0.121,-0.034))
            strapR=axe.at(low ? V3(0.268,0.092,-0.035):V3(0.241,0.06,-0.034))
        case .horn:
            let active=m.hands.horn.active
            let lip=neck.at(V3(0,0.067,0.11))
            let hang=chest.at(V3(0.083,0.261,0.236))
            let h=Basis(lerp(hang,lip,active),turn+twist*0.74,-1.12*(1-active)+0.018*f)
            axe=h
            left=h.at(V3(-0.067,-0.035,0.194))
            right=h.at(m.hands.horn.button(1)+V3(0.039,0.014,0.004))
        case .fiddle:
            let toward=unit(V3(0.644,0.028,-0.76))
            let front=unit(V3(-0.22,1,0.088))
            let across=unit(cross(front,toward))
            let cradle=Basis(p:.zero,x:toward,y:across,z:cross(toward,across))
            let contact=neck.at(V3(-0.056,0.024,0.064))
            let frame=Basis(p:contact-cradle.rotate(V3(0.112,0.054,-0.022)),x:toward,y:across,z:cradle.z)
            axe=frame
            let bow=m.hands.fiddle
            left=frame.at(bow.left+V3(0,0,-0.008))
            let grip=frame.at(bow.right)
            let direction=frame.rotate(bow.stick)
            stick=Basis(p:grip,x:direction,y:-frame.x,z:cross(frame.x,direction))
            right=grip
        case .drums:
            // Keep the sole over each treadle as the kick heel lifts.
            pedalPitch=V2(0.445-0.1*(1-m.hands.drums.hat),0.398-0.13*(1-m.hands.drums.kick))
            let sole=V3(0,-0.130,0.125)
            legL=V3(-0.280,0.090,0.626)-Basis(.zero,0,pedalPitch.x).rotate(sole)
            legR=V3(0.140,0.083,0.660)-Basis(.zero,0,pedalPitch.y).rotate(sole)
            func grip(_ pos:V3,_ target:V3)->V3 {
                pos+unit(target-pos)*(Self.drumstickLength-0.076)
            }
            left=grip(m.nearTip,V3(-0.334,0.817,0.18))
            right=grip(m.farTip,V3(0.306,0.853,0.184))
        }
    }
    func arm(_ actor:ArtModel,_ l:Bool)->Reach {
        let side:Float=l ? -1:1
        let upper=actor[joint:l ? "armL":"armR"].pivot
        let lower=actor[joint:l ? "forearmL":"forearmR"].pivot
        let shoulder=chest.at(upper-V3(0,0.91,0))
        let aim=l ? left:right
        let picking = !l && (role == .bass || role == .rhythm)
        let pole=picking ? V3(0.58,-0.30,1.10):V3(0.55*side,-0.978,role == .drums ? 0.061:-0.466)
        let forward=unit(V3(-side*0.61,0,1))
        return Reach(gripping:aim,from:shoulder,pole:pole,upperSpan:length(upper-lower),
                     palm:V3(-0.003*side,-0.343,0.042),forward:forward)
    }
    func shoe(_ leg:Reach,_ l:Bool)->Basis {
        if role == .drums {return Basis(leg.end,0,l ? pedalPitch.x:pedalPitch.y)}
        return Basis(leg.end,l ? -0.12:0.12)
    }
    func drumstick(_ arm:Reach,_ tip:V3)->(base:V3,tip:V3) {
        let grip=arm.lower.at(V3(0,-0.343,0.042))
        return (tip+Self.drumstickLength*unit(grip-tip),tip)
    }
    func leg(_ actor:ArtModel,_ l:Bool)->Reach {
        let top=actor[joint:l ? "thighL":"thighR"].pivot
        let mid=actor[joint:l ? "shinL":"shinR"].pivot
        let foot=actor[joint:l ? "shoeL":"shoeR"].pivot
        return Reach(hips.at(top),l ? legL:legR,V3(l ? -0.14:0.14,0,1),length(top-mid),length(mid-foot),V3(0,0,1))
    }
}

extension Mesh {
    private func musician(_ role:PlayerRole,_ music:BandMeasure,_ cam:Viewpoint,_ time:Float,_ onStage:Bool) {
        let root=role.stand
        let far=distance_squared(cam.eye,root.p)>sq(17)
        guard let source=ArtLibrary.shared,let actor=source[role.name,far ? 1:0] else {return}
        let live=StagePose(role,music)
        let brass=rgb(0xcf964b),ink=rgb(0x201d26),leather=rgb(0x55292a)
        let plain=ArtPaint()
        func item(_ name:String,_ b:Basis) {
            if let part=source[name,far ? 1:0] {drawModel(part,root.applied(to:b),plain)}
        }
        if role == .drums {
            item(role.instrument,.identity)
            t=root
            box(V3(0,0.398,0),V3(0.6,0.115,0.411),leather,.paint)
            box(V3(0,0.779,-0.199),V3(0.54,0.756,0.117),leather,.paint)
            for x:Float in [-0.231,0.231] {
                for z:Float in [-0.113,0.113] {box(V3(x,0.213,z),V3(0.031,0.42,0.03),brass,.metal)}
            }
            label("AYE",V3(0.14,0.385,1.252),V2(0.262,0.131),0x3e3541)
            label("RIGHTS",V3(0.14,0.234,1.252),V2(0.387,0.1),0x82303b)
        } else if role == .bass {
            item("boxvoice",Basis(V3(-0.115,0,0.582)))
        }
        t = .identity
        if !onStage {return}
        func part(_ name:String,_ b:Basis) {
            drawPart(actor[joint:name],root.applied(to:b),plain)
        }
        part("body",live.hips);part("torso",live.chest)
        if let face=role.portrait {
            drawHead(actor[joint:"head"],root.applied(to:live.neck),plain,face,role.seed,time)
        } else {part("head",live.neck)}
        for l in [true,false] {
            let suffix=l ? "L":"R"
            let arm=live.arm(actor,l)
            part("arm"+suffix,arm.upper);part("forearm"+suffix,arm.lower)
            let leg=live.leg(actor,l)
            part("thigh"+suffix,leg.upper);part("shin"+suffix,leg.lower)
            part("shoe"+suffix,live.shoe(leg,l))
            if role == .drums {
                let tip=l ? music.nearTip:music.farTip
                let stick=live.drumstick(arm,tip)
                t=root
                beam(stick.base,stick.tip,0.017,rgb(0xfac893),.paint)
                t = .identity
            }
        }
        if role != .drums {item(role.instrument,live.axe)}
        if let bow=live.stick {item("boxbow",bow)}
        if role == .bass || role == .rhythm {
            t=root
            let crown=live.chest.at(V3(-0.182,0.535,-0.011))
            let back=live.chest.at(V3(0.165,0.341,-0.158))
            beam(live.strapL,crown,0.048,leather,.paint,0.014)
            beam(crown,back,0.054,leather,.paint,0.016)
            beam(back,live.strapR,0.049,leather,.paint,0.016)
            let tip=V3(0.313,0.022,0.266)
            beam(live.plug,tip,0.016,ink,.rubber)
            beam(tip,V3(0.614,0.017,0.074),0.016,ink,.rubber)
            beam(V3(0.614,0.017,0.074),V3(0.691,0.017,-0.518),0.016,ink,.rubber)
            t = .identity
        }
    }

    func ayeRights(_ s:Run,_ cam:Viewpoint) {
        let whereFrom=Platers.local(xz(cam.eye))
        guard abs(whereFrom.x)<34 && abs(whereFrom.y)<33 else {return}
        let b=s.boxOffice,window=b?.stage == .window
        let meet=b==nil && !s.motoring && s.job==nil
        let manning=window || meet
        let room=abs(whereFrom.x)<15.5 && whereFrom.y<9.7
        if room || abs(whereFrom.x)<10 && whereFrom.y<18 {
            let music=BandMeasure(s)
            for role in PlayerRole.allCases {
                musician(role,music,cam,s.clock,role == .bass ? !meet:role == .drums ? !window:true)
            }
            t=Platers.stage
            label("THE",V3(0,3.493,-2.022),V2(0.661,0.209),0x452431)
            label("AYE",V3(0,3.051,-2.022),V2(1.453,0.512),0x721b31)
            label("RIGHTS",V3(0,2.627,-2.022),V2(1.473,0.265),0x452431)
            t = .identity
        }
        if manning {
            let name=window ? "rafferty":"senga",at=window ? Platers.at(4.86,9.82):Platers.senga
            let head:Portrait=window ? .rafferty:.senga
            let r=distance(at,xz(cam.eye)),p=v3(at,Platers.level+0.009)
            let glance=clamp(angle(yawOf(s.pos-at)-pi),-0.73,0.73)
            if let figure=ArtLibrary.shared?[name,r<14 ? 0:1] {
                let scale:Float=window ? 0.945:1.011
                let root=Basis(p,pi+glance*0.38).scaled(V3(repeating:scale))
                pose(figure,root,s.clock*1.3,0,0,ArtPaint(),s.clock,glance*0.71,
                     nil,nil,false,nil,head,window ? 22:12)
            }
        }
    }
}
