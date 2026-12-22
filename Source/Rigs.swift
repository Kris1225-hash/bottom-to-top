import Foundation
import simd

// The sprung shell rocks around the roll centre. The axles stay on the
// carriageway, even under emergency braking or on a cambered roundabout.
struct Chassis {
    let road:Basis
    let shell:Basis
    let steer:Float
    let travel:Float

    init(_ road:Basis, _ movement:V2, _ steer:Float, _ travel:Float) {
        self.road=road
        self.steer=steer
        self.travel=travel
        if movement == .zero {shell=road}
        else {
            let centre=V3(0,0.43,0)
            shell=road.moved(centre,0,movement.x*0.69,movement.y*0.72).moved(-centre)
        }
    }

    func wheel(_ pivot:V3,front:Bool,lock:Float=0.41)->Basis {
        // Turn the inner front wheel more sharply. Both wheels share
        // the turn centre in the horizontal plane (Ackermann steering).
        let angle=steer*lock
        let yaw=front ? atan2(tan(angle),1-tan(angle)*pivot.x/max(1.6,pivot.z*2)):0
        let pitch = -travel/max(0.20,pivot.y)
        return road.moved(pivot,yaw,pitch)
    }
}

extension Vehicle {
    var asset:String {
        switch self {
        case .hatch:return "hatch"
        case .coupe:return "coupe"
        case .van:return "van"
        case .rally:return "rally"
        case .taxi:return "taxi"
        case .classic:return "classic"
        case .patrol:return "patrol"
        case .truck:return "truck"
        case .wren:return "wren"
        case .cairn:return "cairn"
        }
    }
    // Fixed exhibition plates for hero cars. Other parked and passing
    // vehicles carry a persistent fleet number, independent of position.
    func plate(_ number:Int)->String {
        if number<=7 || number==Vane.clone || self == .wren || self == .cairn {return registration}
        let prefix=["BT","MR","KM","NH","TX","KR","BL","TR","SV"][rawValue]
        let suffix=["TOP","SKY","VAN","RLY","CAB","SUN","LUE","BOX","WRE"][rawValue]
        let digits=String(number%1000)
        return prefix+" "+String(repeating:"0",count:3-digits.count)+digits+" "+suffix
    }
    var registration:String {
        if self == .cairn {return CairnSix.registration}
        return ["BT 06 TOP","MR 52 SKY","KM 83 VAN","NH 19 RX","TX 67 CAB","KR 71 SUN","BL 06 LUE","TR 52 UK","SV 24 WRE"][rawValue]
    }
}
extension Mesh {
    func bodywork(_ vehicle:Vehicle,_ model:ArtModel,_ rig:Chassis,_ tint:ArtPaint,_ detail:Int,_ number:Int,_ cab:CarTrim?=nil,rim:Int=0,customVan:Bool=false,
                  pipBus:PipBusArt.Appearance?=nil) {
        for part in model.parts {
            switch part.name {
            case "frontL","frontR","rearL","rearR":
                let front=part.name=="frontL" || part.name=="frontR"
                let axle=rig.wheel(part.pivot,front:front,lock:vehicle == .cairn ? CairnSix.wheelLock:0.41)
                if rim != 0 && detail==0,let style=WorkshopWheel.design(rim),
                   let fit=WorkshopWheel.fleet[vehicle]?[part.name] {
                    drawPart(fit.tyre,axle,tint)
                    drawPart(style,axle.applied(to:fit.mount),tint)
                } else {drawPart(part,axle,tint)}
            case "entryFore","entryAft":WrenDoor.draw(part,rig.shell,cab?.entry ?? pipBus?.door ?? 0,tint,self,cab?.glass)
            case "body":
                if let cab {cab.assemble(self,rig,tint)}
                else {drawPart(part,rig.shell.moved(part.pivot),tint)}
            default:drawPart(part,rig.shell.moved(part.pivot),tint)
            }
        }
        if vehicle == .wren && detail<2 {
            t=rig.shell
            let service=pipBus?.service ?? cab?.service ?? "24  STEEL END"
            label(service,V3(0,2.58,3.528),V2(1.63,0.287),0xffb437,0)
            label(service,V3(0,2.58,-3.680),V2(1.29,0.237),0xffb437,0,back:true)
        }
        if vehicle == .patrol && detail<2 {
            let bonnet=rig.shell.moved(V3(0,0.835,1.855),0,atan(5 as Float))
            t=bonnet
            label("POLICE",V3(0,0,0.008),V2(0.812,0.313),0xf7f6e6,0)
            t=rig.shell
        }
        if detail==0 {
            t=rig.shell
            let registration=pipBus?.registration ?? vehicle.plate(number)
            for plate in model.plates where !customVan || !plate.back {
                label(registration,plate.center,plate.size,0x141919,0,back:plate.back)
            }
            // All decals ride the sprung body. Sign quads use real depth
            // so doors, mirrors and the far flank still occlude the ink.
            func sideMark(_ text:String,_ centre:V3,_ area:V2,_ ink:Int) {
                for side:Float in [-1,1] {
                    let frame=vehicle == .rally ? cab?.door(rig.shell,side) ?? rig.shell:rig.shell
                    t=frame.moved(V3(centre.x*side,centre.y,centre.z),pi*0.5*side)
                    label(text,.zero,area,ink,0)
                }
            }
            switch vehicle {
            case .rally:sideMark("19",V3(0.869,0.69,-0.10),V2(0.37,0.26),0x17273c)
            case .van where !customVan:sideMark("PARCEL 83",V3(0.935,1.94,-0.185),V2(0.80,0.23),0x152937)
            case .wren:sideMark(pipBus?.operatorName ?? "STEEL VALLEY",V3(1.159,0.863,-1.175),V2(0.971,0.149),0x12383b)
            case .truck:sideMark("ATLAS",V3(1.158,2.665,-0.51),V2(1.30,0.40),0x173349)
            case .patrol:
                label("POLICE",V3(0,0.50,-2.357),V2(0.68,0.105),0xf3f3db,0,back:true)
                for side:Float in [-1,1] {
                    t=rig.shell.moved(V3(0.92*side,0.645,0.232),pi*0.5*side,0.036)
                    label("POLICE",.zero,V2(0.392,0.113),0xf7f6e6,0)
                }
            case .taxi:
                label("TAXI",V3(0,1.63,0.18),V2(0.37,0.105),0x171918,0)
                label("TAXI",V3(0,1.63,0.02),V2(0.37,0.105),0x171918,0,back:true)
            default:break
            }
        }
        t = .identity
    }
}

// All three joints are measured in the artist's rest pose. Targets are
// expressed in the vertical plane of the hip, relative to the ground.
struct LegTarget {
    let thigh,knee,foot:V3
    let advance,rise,toe:Float
    let upper,lower:Float
    let minDrop:Float

    init(_ hip:V3,_ knee:V3,_ ankle:V3,_ gait:Gait,_ phase:Float,_ airborne:Float,_ side:Float) {
        thigh=hip;self.knee=knee;foot=ankle
        upper=length(V2(knee.y-hip.y,knee.z-hip.z))
        lower=length(V2(ankle.y-knee.y,ankle.z-knee.z))
        let plant=mix(0.51,0.205,gait.run)
        let u=phase/tau-floor(phase/tau)
        let swing=sat((u-plant*0.5)/(1-plant))
        // Linear during stance. Match velocity at both ends of the
        // swing curve to keep the ankle from snapping at toe-off.
        let stride=gait.stride*gait.moving
        let offset=stride*(ease(0,1,swing)-u)
        let lift=max(0,sin(pi*swing))
        advance=mix(offset,side*0.27,airborne)
        rise=mix((0.085+0.22*gait.run)*lift*lift*gait.moving,0.26+side*0.04,airborne)
        toe=mix(-lift*lift*(1-swing)*(0.39+gait.run*0.73)*gait.moving,-0.22+0.27*side,airborne)
        let reach=upper+lower-0.002
        let dz=advance+ankle.z-hip.z
        minDrop=hip.y-ankle.y-rise-sqrt(max(0,sq(reach)-sq(dz)))
    }

    func solve(_ root:Basis,_ drop:Float)->(Basis,Basis,Basis) {
        let dz=advance+foot.z-thigh.z
        let dy=thigh.y-foot.y-rise-drop
        let d=clamp(length(V2(dy,dz)),abs(upper-lower)+0.001,upper+lower)
        let axis=atan2(dz,dy)
        let a=acos(clamp((sq(upper)+sq(d)-sq(lower))/(2*upper*d),-1,1))
        let b=acos(clamp((sq(lower)+sq(d)-sq(upper))/(2*lower*d),-1,1))
        let hip=axis+a-atan2(knee.z-thigh.z,thigh.y-knee.y)
        let shin=axis-b-atan2(foot.z-knee.z,knee.y-foot.y)
        let one=root.moved(thigh,0,hip)
        let two=one.moved(knee-thigh,0,shin-hip)
        return (one,two,two.moved(foot-knee,0,toe-shin))
    }
}
extension ArtModel {
    subscript(joint name:String)->ArtPart {
        // Each rigid character is checked against the same named skeleton
        // in ArtLibrary before it can reach the animation path.
        parts.first{$0.name==name}!
    }
}
extension Mesh {
    func pose(_ model:ArtModel,_ origin:Basis,_ phase:Float,_ speed:Float,_ jump:Float,_ paint:ArtPaint,_ time:Float,_ glance:Float=0,_ carry:FlowerBox?=nil,_ helm:Float?=nil,_ perched:Bool=false,_ throwing:DartLeg?=nil,_ portrait:Portrait = .courier,_ seed:Int=0,_ cinema:Bool=false,_ busSeat:Int?=nil,_ sit:Float=1,_ tap:Float=0,_ staff:Bool=false,_ contact:String?=nil,_ prop:OpeHand?=nil,palms:(left:V3?,right:V3?)?=nil,quiet:Morning.Subject?=nil) {
        let gait=Gait(speed),air=ease(0,0.47,jump)
        let run=gait.run,motion=gait.moving
        let left=LegTarget(model[joint:"thighL"].pivot,model[joint:"shinL"].pivot,model[joint:"shoeL"].pivot,gait,phase,air,-1)
        let right=LegTarget(model[joint:"thighR"].pivot,model[joint:"shinR"].pivot,model[joint:"shoeR"].pivot,gait,phase+pi,air,1)
        let weight=(0.019+0.028*run)*motion
        let seated=cinema ? sat(sit):0
        let standing:Float=perched ? 0.044:max(0,left.minDrop,right.minDrop,weight*(1-air))
        let drop:Float=quiet?.drop ?? mix(standing,0.35,seated)
        let root=origin.moved(V3(0.025*cos(phase)*motion*(1-air),-drop,0))
        let body=model[joint:"body"]
        drawPart(body,root.moved(body.pivot),paint)
        let spine=model[joint:"torso"],head=model[joint:"head"]
        let breathing=sin(time*1.91+origin.p.x)*(1-motion)
        let turn=sin(phase)*motion*(1-air)
        let bend:Float=perched ? 0.189:helm == nil ? 0.034:0.101
        let settle=mix(bend,seed%3==0 ? 0.103:-0.008,seated)+0.12*sin(pi*seated)
        let lean=settle+0.19*run+air*0.12+breathing*0.012+tap*0.084
        let chest=root.moved(spine.pivot,turn*0.145,-lean,0.053*motion*cos(phase))
        drawPart(spine,chest,paint)
        let neck=chest.moved(head.pivot-spine.pivot,-turn*0.118+breathing*0.059+glance,lean*0.78+seated*0.183-tap*0.28-(prop?.dip ?? 0))
        if let still=quiet,pipJoHair(still.neck,paint,pressed:still.imprint,time:time) {}
        else if let contact {contactHead(contact,head,neck,paint,seed,time)}
        else {drawHead(head,neck,paint,portrait,seed,time)}
        let tray=Basis(V3(0,0.944,0.447+0.016*sin(phase)*motion),0,0.028*cos(phase)*motion,0.024*turn)
        if let carry {flowerCrate(root.applied(to:tray),carry)}
        for s:Float in [-1,1] {
            let l=s<0
            let limb=l ? left:right
            let a,b,c:Basis
            if cinema {
                // A 443 mm seat. Plant both soles on the slab, varying
                // ankle depth independently with a small natural splay.
                let stretch:Float
                if let n=busSeat {stretch=n<2 ? 0.369:n>=6 ? 0.329:0.418}
                else {stretch=0.477}
                let depth:Float=stretch+(busSeat == nil ? 0.025:0.012)*s*Float(seed%3-1)
                let height=length(origin.y)
                let ankle=V3(s*0.117,drop+0.130+seated*(height-1)*0.44/height,mix(limb.foot.z,depth,seated))
                let reach=Reach(limb.thigh,ankle,V3(s*0.096,0,1),length(limb.thigh-limb.knee),length(limb.knee-limb.foot),V3(0,0,1))
                a=root.applied(to:reach.upper);b=root.applied(to:reach.lower)
                c=root.moved(reach.end,s*0.069)
            } else if perched {
                let boot=V3(s*0.127,s<0 ? 0.428:0.176,s<0 ? 0.114:0.259)
                let reach=Reach(limb.thigh,boot,V3(s*0.173,0,1),length(limb.thigh-limb.knee),length(limb.knee-limb.foot),V3(0,0,1))
                a=root.applied(to:reach.upper);b=root.applied(to:reach.lower)
                c=root.moved(reach.end,s*0.135)
            } else {(a,b,c)=limb.solve(root,drop)}
            if portrait == .win && motion>0.001 && !cinema && !perched {
                if !l {
                    let (_,lb,lc)=left.solve(root,drop)
                    let seam=Pillion.Hem(.identity,root.moved(spine.pivot),lb.p,b.p,lc.p,c.p,length(root.y),0)
                    seam.sew(self,model[joint:"thighL"],paint)
                    seam.sew(self,model[joint:"thighR"],paint)
                }
            } else {drawPart(model[joint:l ? "thighL":"thighR"],a,paint)}
            drawPart(model[joint:l ? "shinL":"shinR"],b,paint)
            drawPart(model[joint:l ? "shoeL":"shoeR"],c,paint)
            let arm=model[joint:l ? "armL":"armR"],sleeve=model[joint:l ? "forearmL":"forearmR"]
            if let palms,let goal=l ? palms.left:palms.right {
                // The contact point is a world-space grip. Both bone
                // lengths come from the selected costume and actor scale.
                let span=sleeve.pivot-arm.pivot,hand=V3(0.012*s,-0.309,0.027)
                let shoulder=chest.at(arm.pivot-spine.pivot)
                let h=length(root.y),fit=V3(repeating:h)
                let reach=Reach(shoulder,goal,root.rotate(V3(0.58*s,-0.81,-0.24)),
                                length(span)*h,length(hand)*h,unit(root.z))
                drawPart(arm,CourierSleeve.align(reach.upper,span).scaled(fit),paint)
                drawPart(sleeve,CourierSleeve.align(reach.lower,hand).scaled(fit),paint)
                continue
            }
            if let prop,prop.draw(self,s,arm,sleeve,chest,spine.pivot,root,paint,time,motion) {continue}
            if let contact,contactArm(contact,s,arm,sleeve,chest,spine.pivot,paint,time) {continue}
            if !l && staff {
                let torso=Basis.identity.moved(spine.pivot,turn*0.145,-lean,0.053*motion*cos(phase))
                let shoulder=torso.at(arm.pivot-spine.pivot)
                let hold=StaffGrip(shoulder,turn,breathing,run,air)
                drawPart(arm,root.applied(to:hold.upper),paint)
                drawPart(CourierSleeve.jacket(sleeve),root.applied(to:hold.lower),paint)
                let hand=root.applied(to:hold.hand).scaled(V3(repeating:1/length(root.y)))
                carryStaff(hand,hand,0,paint)
                continue
            }
            if !l,let throwing {
                let origin=Basis.identity.moved(spine.pivot,turn*0.145,-lean,0.053*motion*cos(phase))
                let shoulder=origin.at(arm.pivot-spine.pivot)
                let hand=throwing.handPose
                let armAxis=Reach(shoulder,hand.p,V3(0.33,-0.79,0.96),0.287,0.355,V3(0,0,1))
                drawPart(arm,root.applied(to:armAxis.upper),paint)
                drawPart(sleeve,root.applied(to:armAxis.lower),paint)
                if throwing.phase == .aim,let dart=ArtLibrary.shared?["brassdart",0] {
                    drawModel(dart,root.applied(to:hand.moved(V3(0,0,0.056))),ArtPaint(paint:rgb(0x20c5a9)))
                }
                continue
            }
            if l && tap>0 {
                let upper=Basis.identity.moved(spine.pivot,turn*0.145,-lean,0.053*motion*cos(phase))
                let shoulder=upper.at(arm.pivot-spine.pivot)
                let height=length(origin.y)
                // The contactless target is on the left side of the console.
                let hand=lerp(shoulder+V3(-0.025,-0.57,0.116),V3(-0.198,1.221,0.416)/height,tap)
                let reach=Reach(shoulder,hand,V3(-0.28,-1,-0.14),0.291,0.352,V3(0,0,1))
                drawPart(arm,root.applied(to:reach.upper),paint)
                drawPart(sleeve,root.applied(to:reach.lower),paint)
                let saved=t
                t=root.moved(reach.end+V3(0,-0.021,0.036),0,-tap*0.49)
                box(.zero,V3(0.087,0.005,0.053),rgb(0x6fd8cb),.paint)
                box(V3(0,0.003,0.014),V3(0.085,0.002,0.011),rgb(0xffecb6),.paint)
                t=saved
                continue
            }
            if carry != nil || helm != nil || perched || cinema {
                let origin=Basis.identity.moved(spine.pivot,turn*0.145,-lean,0.053*motion*cos(phase))
                let shoulder=origin.at(arm.pivot-spine.pivot)
                let palm:V3
                if cinema {
                    palm=lerp(shoulder+V3(s*0.04,-0.59,0.068),V3(s*0.089,0.984+breathing*0.009,0.314+s*0.035),seated)
                } else if perched {
                    palm=V3(s*0.177,1.231+breathing*0.01,0.559)
                } else if let helm {
                    let a=0.24-s*helm*0.52
                    let lift=0.172*sin(a)
                    palm=V3(s*0.172*cos(a),1.073+lift,0.434-lift*0.12)
                } else {palm=tray.at(V3(s*0.361,0.144,0))}
                let pole=busSeat == nil ? V3(s*0.68,-1,-0.28):V3(-s*0.087,-1,-0.22)
                let reach=Reach(shoulder,palm,pole,0.291,0.352,V3(0,0,1))
                drawPart(arm,root.applied(to:reach.upper),paint)
                drawPart(sleeve,root.applied(to:reach.lower),paint)
                continue
            }
            if let fitting=joFitting {
                // Check a cuff, relax the other hand and open out again. The
                // shoulder carries the elbow, so the sleeves stay connected.
                let beat=max(0,sin(fitting*1.14-0.9*s))
                let inspect=ease(0.28,1,beat)
                let yaw=s*(0.12+0.263*inspect)
                let top=chest.moved(arm.pivot-spine.pivot,yaw,-0.28+0.31*inspect,
                                     s*(0.107+0.199*inspect+0.014*breathing))
                let bottom=top.moved(sleeve.pivot-arm.pivot,0,0.44+0.714*inspect,-s*(0.119+0.32*inspect))
                drawPart(arm,top,paint);drawPart(sleeve,bottom,paint)
                continue
            }
            let swing = -s*turn*(0.44+0.46*run)
            let shoulder=chest.moved(arm.pivot-spine.pivot,0,swing-0.12-run*0.23+air*0.37,s*(0.035+air*0.75))
            let elbow=shoulder.moved(sleeve.pivot-arm.pivot,0,0.185+0.17*motion+0.90*run+0.39*air)
            drawPart(arm,shoulder,paint)
            drawPart(sleeve,elbow,paint)
        }
    }
}

// Fit light emitters to the painted glass once. The taxi's roof box and
// the high centre brake strip share these materials but are not beams.
struct LampRig {
    let front,back:V3
    static let fleet:[LampRig?]=Vehicle.allCases.map { vehicle in
        guard let body=ArtLibrary.shared?[vehicle.asset,0]?.parts.first(where:{$0.name=="body"}) else {return nil}
        return LampRig(body,vehicle)
    }
    init?(_ body:ArtPart,_ vehicle:Vehicle) {
        func find(_ paint:Paint,_ sign:Float)->V3? {
            var w:Float=0
            var location=V3.zero
            for batch in body.pieces where batch.material==paint {
                for f in batch.faces where abs(f.n.z)>0.72 {
                    let p=body.pivot+(f.a+f.b+f.c)/3
                    if min(f.a.x,f.b.x,f.c.x)+body.pivot.x<0 {continue}
                    if p.z*sign<vehicle.length*0.42 || p.x<0.14 || p.y<0.26 {continue}
                    let area=abs(cross(f.b-f.a,f.c-f.a).z)
                    location+=area*p
                    w+=area
                }
            }
            return w>0.0001 ? location/w:nil
        }
        guard let head=find(.lamp,1),let rear=find(.tail,-1) else {return nil}
        front=head
        back=rear
    }
    func emitters(_ shell:Basis,_ length:Float)->(V3,V3,V3) {
        // Project the source just in front of the bumper. The car must
        // not eclipse its own lamp on a pitch or a tight corner.
        let p=shell.at(V3(0,front.y,max(front.z,length*0.5)+0.045))
        let q=shell.at(V3(0,back.y,min(back.z,-length*0.5)-0.03))
        return (p-shell.x*front.x,p+shell.x*front.x,q)
    }
}

extension Mesh {
    func drawHead(_ old:ArtPart,_ neck:Basis,_ paint:ArtPaint,_ face:Portrait,_ seed:Int,_ time:Float) {
        guard let eye=eyeForPortraits,distance_squared(eye,neck.p)<sq(face == .courier ? 17:11.4),
              let model=ArtLibrary.shared?[face.rawValue,0] else {drawPart(old,neck,paint);return}
        let colour=face.colours(paint)
        drawPart(model[joint:"head"],neck,colour)
        drawPart(model[joint:face.blinking(time,seed) ? "closed":"eyes"],neck,colour)
    }
}
