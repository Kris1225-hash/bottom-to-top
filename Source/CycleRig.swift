import Foundation
import simd

// Align the specific forearm on the courier rig. Its centreline leans
// slightly forward from elbow to wrist. The cuff also acts as the socket
// when a task replaces the open palm with an articulated hand.
enum CourierSleeve {
    static func seam(_ side:Float)->V3 {V3(0.012*side,-0.238,0.026)}
    static func align(_ lower:Basis,_ cuff:V3)->Basis {
        let q=simd_quatf(from:unit(cuff),to:-up)
        let rotation=Basis(p:.zero,x:q.act(V3(1,0,0)),y:q.act(up),z:q.act(V3(0,0,1)))
        return lower.applied(to:rotation)
    }
    static func jacket(_ arm:ArtPart)->ArtPart {
        ArtPart(name:arm.name,pivot:arm.pivot,pieces:arm.pieces.filter{$0.channel != 4})
    }
}

// A cycling mitt is a separate contact mesh. Rotation around the bar
// leaves the fingers where the artist put them. Solve against the cuff
// seam, then account for the sleeve's slight taper and forward sweep.
struct PloverArm {
    static let seam=V3(0,0.015,-0.092)
    let upper,lower,grip:Basis
    let cuff:V3
    init(_ start:V3,_ bar:Basis,_ s:Float) {
        let pole=V3(s*0.65,-1,-0.33)
        let front=V3(0,0,1)
        let span=Reach(start,bar.p,pole,0.291,0.336,front)
        let offset=bar.localPoint(span.lower.p)
        // Rotate towards the elbow while keeping fingers off the lever.
        let drop=clamp(atan2(-offset.y,-offset.z)+0.16,-0.36,0.37)
        var palm=bar.moved(.zero,0,drop).scaled(V3(s,1,1))
        cuff=CourierSleeve.seam(s)
        let target=palm.at(Self.seam)
        let reach=Reach(start,target,pole,0.291,length(cuff),front)
        // On the way onto the saddle the far hand is initially out of
        // reach. Keep it on the cuff until it can close around the bar.
        palm.p+=reach.end-target
        grip=palm
        upper=reach.upper
        lower=CourierSleeve.align(reach.lower,cuff)
    }
}

struct PloverPose {
    static let hub=V3(0,0.345,0.535),bracket=V3(0,0.31,-0.11)
    let fork:Basis,front:Basis,back:Basis,crank:Basis
    let pelvis:Basis,chest:Basis,neck:Basis
    let planted,phase,near,roll:Float
    static let prop:Float=0.177
    static func support(_ speed:Float)->Float {1-ease(0.06,1.64,abs(speed))}
    init(_ bike:Bicycle,_ steering:Float,_ time:Float,_ speed:Float=6,_ step:Mounting?=nil) {
        let t=step?.seated ?? 1,side=step?.side ?? -1
        phase=t;near=side
        planted=Self.support(speed)
        let working=mix(bike.lean,Self.prop,planted)
        let heel=step==nil ? working:mix(0.105,-side*0.18,ease(0,0.32,t))
        roll=mix(heel,working,ease(0.51,0.94,t))
        let steer=steering*Bicycle.fullLock
        fork=Basis(Self.hub,steer)
        front=fork.moved(.zero,0,-bike.wheel)
        back=Basis(V3(0,0.345,-0.535),0,-bike.wheel)
        crank=Basis(Self.bracket,0,-bike.crank)
        let drive=sin(bike.crank)*bike.effort
        let breath=0.009*sin(2.3*time)
        let bend:Float=0.512+0.082*bike.effort+abs(steer)*0.24+breath
        var hip=V3(0.009*drive-0.031*planted,0.983-0.009*planted,-0.245)
        let gather=ease(0,0.31,t),load=ease(0.27,0.84,t)
        let swing=gather*(1-ease(0.54,0.96,t))
        if t<1 {
            let level=Basis(.zero,0,0,-roll)
            let base=V3(side*mix(0.677,0.467,gather),mix(0.895,0.865,gather),-0.23)
            hip=lerp(level.at(base),hip,load)
            hip.y+=0.026*sin(load*pi)
        }
        let lean=mix(-roll,-0.025*drive-bike.lean*0.19-0.09*planted,load)
        let tilt=mix(0.03,bend,gather)+0.397*swing
        let facing=(steer*0.6+drive*0.046)*load-side*0.318*swing
        pelvis=Basis(hip-V3(0,0.91,0))
        chest=Basis(hip,facing,-tilt,lean+side*0.268*swing)
        neck=chest.moved(V3(0,0.59,-0.005),steer*0.36,tilt-0.08-0.22*swing,-bike.lean*0.32)
    }
    func pedal(_ side:Float)->Basis {
        Basis(crank.at(V3(0.125*side,0,0.16*side)))
    }
    func arm(_ actor:ArtModel,_ side:Float)->PloverArm {
        let part=actor[joint:side<0 ? "armL":"armR"]
        let shoulder=chest.at(part.pivot-actor[joint:"torso"].pivot)
        var bar=fork.moved(V3(0.275*side,0.77,-0.11))
        if phase<0.51 {
            let hold=side==near ? ease(0.012,0.25,phase):ease(0.09,0.51,phase)
            let loose=shoulder+V3(0.025*side,-0.582,0.098)
            bar.p=lerp(loose,bar.p,hold)
            bar=bar.moved(.zero,0,-1.18*(1-hold))
        }
        return PloverArm(shoulder,bar,side)
    }
    private func onPedal(_ side:Float)->Basis {
        let foot=pedal(side).p+V3(0,0.135,-0.082)
        if side>0 || planted==0 {return Basis(foot)}
        // At a stop put the left toe down, leaving the right foot on
        // its pedal. The sole rises 12 mm at the toe, 186 mm forward.
        let pitch:Float = -0.36
        let y:Float=0.118*cos(pitch)-0.186*sin(pitch)
        let support=V3(-0.263,(y-0.004+0.263*sin(Self.prop))/cos(Self.prop),-0.229)
        var p=lerp(foot,support,planted)
        let lift=sin(pi*planted)
        p.x-=0.084*lift;p.y+=0.068*lift
        return Basis(p,0,0,-planted*Self.prop).moved(.zero,0,pitch*planted)
    }
    func shoe(_ side:Float)->Basis {
        let end=onPedal(side)
        if phase>=1 {return end}
        let step=side==near ? ease(0.018,0.301,phase):0
        let u=sat((phase-0.181)/0.731)
        // Even speed over the carrier, with a short ease at each end.
        let cruise=(u<0.1 ? 5*u*u:u>0.9 ? 0.9-5*sq(1-u):u-0.05)/0.9
        let t=side==near ? ease(0.43,0.982,phase):cruise
        let height=0.127+0.087*sin(step*pi)
        let wait=V3(near*0.677+side*0.095-near*step*0.357,height,-0.23)
        let start=Basis(.zero,0,0,-roll).at(wait)
        let rise=sin(t*pi)
        var goal=lerp(start,end.p,t)
        let prop=side<0 ? planted*t:0
        var pitch:Float = -0.36*prop
        if side==near {
            goal.y+=rise*0.079
            goal.x+=near*0.078*rise
        } else {
            // Extend the leg backwards as the chest comes down over
            // the stem. A short arc tucked under the hip would force
            // the knee up into the courier bag. Swing past the rack
            // with enough height for a strapped film tin.
            let hip=pelvis.at(V3(0.095*side,0.91,0))
            let x=side*mix(-0.335,0.47,ease(0.15,0.80,t))
            let lift=ease(0.09,0.376,t)*(1-ease(0.58,0.875,t))
            let y=mix(-0.287,0.141,lift)
            let z = -sqrt(max(0.08,sq(0.774)-sq(x)-sq(y)))
            let out=ease(0.002,0.35,t)*(1-ease(0.60,0.994,t))
            goal=lerp(goal,hip+V3(x,y,z),out)
            pitch-=0.726*rise
        }
        return Basis(goal,0,0,mix(-roll,-Self.prop*prop,t)).moved(.zero,0,pitch)
    }
    func leg(_ actor:ArtModel,_ side:Float)->Reach {
        let suffix=side<0 ? "L":"R"
        let hip=pelvis.at(actor[joint:"thigh"+suffix].pivot)
        let foot=shoe(side).p
        var pole=V3(side*0.12,0,1)
        if phase<1 && side != near {
            let spread=ease(0.19,0.44,phase)*(1-ease(0.756,0.934,phase))
            let cross=pi*ease(0.389,0.669,phase)
            pole=lerp(pole,V3(-side*cos(cross),0.05+sin(cross),0.18),spread)
        }
        return Reach(hip,foot,pole,0.4102,0.3702,V3(0,0,1))
    }
    func transform(_ part:ArtPart)->Basis {
        switch part.name {
        case "fork":return fork
        case "wheelF":return front
        case "wheelB":return back
        case "crank":return crank
        case "pedalR":return pedal(1)
        case "pedalL":return pedal(-1)
        default:return Basis(part.pivot)
        }
    }
    static func ground(_ c:Catalog,_ p:V2,_ yaw:Float,_ roll:Float,_ support:MultiStorey.Support?=nil)->Basis {
        let offset=dir(yaw)*(Bicycle.wheelbase/2)
        let a=c.floorProbe(p+offset,p,support),b=c.floorProbe(p-offset,p,support)
        let grade=clamp(atan2(a-b,Bicycle.wheelbase),-0.34,0.34)
        return Basis(v3(p,(a+b)*0.5+0.004),yaw,grade,roll)
    }
}
extension Mesh {
    func cyclist(_ actor:ArtModel,_ body:Basis,_ pose:PloverPose,_ time:Float) {
        let suit=ArtPaint(skin:rgb(0xa86844),hair:rgb(0x211e26),coat:rgb(0xf9a32b),
                          trousers:rgb(0x203146),accent:rgb(0x288c85))
        let hips=actor[joint:"body"]
        drawPart(hips,body.applied(to:pose.pelvis.moved(hips.pivot)),suit)
        drawPart(actor[joint:"torso"],body.applied(to:pose.chest),suit)
        let neck=body.applied(to:pose.neck)
        drawHead(actor[joint:"head"],neck,suit,.courier,0,time)
        if let lid=ArtLibrary.shared?["cyclelid",0] {drawPart(lid[joint:"head"],neck,suit)}
        for side:Float in [-1,1] {
            let suffix=side<0 ? "L":"R"
            let leg=pose.leg(actor,side),arm=pose.arm(actor,side)
            drawPart(actor[joint:"thigh"+suffix],body.applied(to:leg.upper),suit)
            drawPart(actor[joint:"shin"+suffix],body.applied(to:leg.lower),suit)
            var boot=pose.shoe(side)
            boot.p=leg.end
            drawPart(actor[joint:"shoe"+suffix],body.applied(to:boot),suit)
            drawPart(actor[joint:"arm"+suffix],body.applied(to:arm.upper),suit)
            var sleeve=actor[joint:"forearm"+suffix]
            if let mitt=ArtLibrary.shared?["cyclegrip",0] {
                sleeve=CourierSleeve.jacket(sleeve)
                drawPart(mitt[joint:"body"],body.applied(to:arm.grip),suit)
            }
            drawPart(sleeve,body.applied(to:arm.lower),suit)
        }
    }
    func plover(_ s:Run,_ c:Catalog,_ eye:V2,_ frame:inout FrameUniforms,_ power:Float,_ mounting:Mounting?) {
        let bike=s.plover,p=bike.stand ?? s.pos
        let d=distance_squared(eye,p)
        guard bike.mounted || d<sq(123) else {return}
        let near=bike.mounted || d<sq(23)
        guard let model=ArtLibrary.shared?["plover",near ? 0:1] else {return}
        let t=mounting?.seated ?? (bike.mounted ? 1:0)
        let pose=PloverPose(bike,mix(0.235,s.steer,ease(0,0.63,t)),s.clock,s.speed,mounting)
        let yaw=bike.mounted ? s.yaw:bike.parkedYaw
        let root=PloverPose.ground(c,p,yaw,t>0 ? pose.roll:0.105,bike.storey)
        let paint=ArtPaint(paint:rgb(Bicycle.color),accent:rgb(0xf5b64a),car:true,
                           lights:bike.mounted && power>0.08,stop:false)
        for part in model.parts {drawPart(part,root.applied(to:pose.transform(part)),paint)}
        if let cut=s.job?.film,s.job?.stage==1,let far=cut.far {
            let tin=root.moved(V3(0,0.753,-0.656))
            filmCan(tin,far,near ? 0:1)
            self.t=tin
            for x:Float in [-0.089,0.089] {
                let band=rgb(0xffb039)
                beam(V3(x,0.085,-0.127),V3(x,0.085,0.127),0.015,band,.rubber)
                for z:Float in [-1,1] {
                    beam(V3(x,0.085,z*0.127),V3(x,-0.018,z*0.159),0.015,band,.rubber)
                }
            }
            self.t = .identity
        }
        if let change=mounting,change.approaching {
            let local=change.ground
            var at=p+right(dir(yaw))*local.x+dir(yaw)*local.y
            let u=sat(change.towards/max(0.00001,change.approach))
            if !change.entering {at=lerp(s.pos,at,u)}
            let turn=yaw+change.yaw*(1-ease(0,1,u))
            let angle=u*change.walk*2.94
            human(v3(at,c.floorProbe(at,p,bike.storey,walking:true)+0.008),turn,angle,3.38*sin(pi*u),0,1.02,hero:true,time:s.clock)
        } else if bike.mounted || mounting != nil,let hero=ArtLibrary.shared?["courier",0] {
            cyclist(hero,root,pose,s.clock)
        }
        if bike.mounted {
            let head=root.applied(to:pose.fork)
            frame.beamL=V4(head.at(V3(0,0.455,0.146)),power*0.77)
            frame.beamR=V4(0,0,0,0.15)
            frame.forward=V4(head.z,-1)
            frame.across=V4(head.x,0)
        }
        if t<0.34 {
            self.t=root.moved(V3(-0.044,0.276,-0.225),0,-ease(0,0.34,t)*0.99).moved(V3(0.044,-0.276,0.225))
            beam(V3(-0.044,0.276,-0.225),V3(-0.228,0.016,-0.41),0.018,rgb(0x33414a),.metal)
            beam(V3(-0.253,0.021,-0.41),V3(-0.21,0.021,-0.41),0.028,rgb(0x22252a),.rubber)
        }
        self.t = .identity
    }
}
