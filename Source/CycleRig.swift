import Foundation
import simd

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
        grip=bar.moved(.zero,0,drop).scaled(V3(s,1,1))
        cuff=V3(0.012*s,-0.238,0.026)
        let target=grip.at(Self.seam)
        let reach=Reach(start,target,pole,0.291,length(cuff),front)
        upper=reach.upper
        let q=simd_quatf(from:unit(cuff),to:-up)
        let rotation=Basis(p:.zero,x:q.act(V3(1,0,0)),y:q.act(up),z:q.act(front))
        lower=reach.lower.applied(to:rotation)
    }
}

struct PloverPose {
    static let hub=V3(0,0.345,0.535),bracket=V3(0,0.31,-0.11)
    let fork:Basis,front:Basis,back:Basis,crank:Basis
    let pelvis:Basis,chest:Basis,neck:Basis
    let planted:Float
    static let prop:Float=0.177
    static func support(_ speed:Float)->Float {1-ease(0.06,1.64,abs(speed))}
    init(_ bike:Bicycle,_ steering:Float,_ time:Float,_ speed:Float=6) {
        planted=Self.support(speed)
        let steer=steering*Bicycle.fullLock
        fork=Basis(Self.hub,steer)
        front=fork.moved(.zero,0,-bike.wheel)
        back=Basis(V3(0,0.345,-0.535),0,-bike.wheel)
        crank=Basis(Self.bracket,0,-bike.crank)
        let drive=sin(bike.crank)*bike.effort
        let breath=0.009*sin(2.3*time)
        let bend:Float=0.512+0.082*bike.effort+abs(steer)*0.24+breath
        let hip=V3(0.009*drive-0.031*planted,0.983-0.009*planted,-0.245)
        pelvis=Basis(hip-V3(0,0.91,0))
        chest=Basis(hip,steer*0.6+drive*0.046,-bend,-0.025*drive-bike.lean*0.19-0.09*planted)
        neck=chest.moved(V3(0,0.59,-0.005),steer*0.36,bend-0.08,-bike.lean*0.32)
    }
    func pedal(_ side:Float)->Basis {
        Basis(crank.at(V3(0.125*side,0,0.16*side)))
    }
    func arm(_ actor:ArtModel,_ side:Float)->PloverArm {
        let part=actor[joint:side<0 ? "armL":"armR"]
        let shoulder=chest.at(part.pivot-actor[joint:"torso"].pivot)
        let bar=fork.moved(V3(0.275*side,0.77,-0.11))
        return PloverArm(shoulder,bar,side)
    }
    func shoe(_ side:Float)->Basis {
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
    func leg(_ actor:ArtModel,_ side:Float)->Reach {
        let suffix=side<0 ? "L":"R"
        let hip=pelvis.at(actor[joint:"thigh"+suffix].pivot)
        let foot=shoe(side).p
        return Reach(hip,foot,V3(side*0.12,0,1),0.4102,0.3702,V3(0,0,1))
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
    static func ground(_ c:Catalog,_ p:V2,_ yaw:Float,_ roll:Float)->Basis {
        let offset=dir(yaw)*(Bicycle.wheelbase/2)
        let a=c.contactY(p+offset),b=c.contactY(p-offset)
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
            drawPart(actor[joint:"shoe"+suffix],body.applied(to:pose.shoe(side)),suit)
            drawPart(actor[joint:"arm"+suffix],body.applied(to:arm.upper),suit)
            var sleeve=actor[joint:"forearm"+suffix]
            if let mitt=ArtLibrary.shared?["cyclegrip",0] {
                sleeve=ArtPart(name:sleeve.name,pivot:sleeve.pivot,pieces:sleeve.pieces.filter{$0.channel != 4})
                drawPart(mitt[joint:"body"],body.applied(to:arm.grip),suit)
            }
            drawPart(sleeve,body.applied(to:arm.lower),suit)
        }
    }
    func plover(_ s:Run,_ c:Catalog,_ eye:V2,_ frame:inout FrameUniforms,_ power:Float) {
        let bike=s.plover,p=bike.stand ?? s.pos
        let d=distance_squared(eye,p)
        guard bike.mounted || d<sq(123) else {return}
        let near=bike.mounted || d<sq(23)
        guard let model=ArtLibrary.shared?["plover",near ? 0:1] else {return}
        let pose=PloverPose(bike,bike.mounted ? s.steer:0.235,s.clock,s.speed)
        let roll=mix(bike.lean,PloverPose.prop,pose.planted)
        let root=PloverPose.ground(c,p,bike.mounted ? s.yaw:bike.parkedYaw,bike.mounted ? roll:0.105)
        let paint=ArtPaint(paint:rgb(Bicycle.color),accent:rgb(0xf5b64a),car:true,
                           lights:bike.mounted && power>0.08,stop:false)
        for part in model.parts {drawPart(part,root.applied(to:pose.transform(part)),paint)}
        if bike.mounted {
            if let hero=ArtLibrary.shared?["courier",0] {cyclist(hero,root,pose,s.clock)}
            let head=root.applied(to:pose.fork)
            frame.beamL=V4(head.at(V3(0,0.455,0.146)),power*0.77)
            frame.beamR=V4(0,0,0,0.15)
            frame.forward=V4(head.z,-1)
            frame.across=V4(head.x,0)
        } else {
            t=root
            beam(V3(-0.044,0.276,-0.225),V3(-0.228,0.016,-0.41),0.018,rgb(0x33414a),.metal)
            beam(V3(-0.253,0.021,-0.41),V3(-0.21,0.021,-0.41),0.028,rgb(0x22252a),.rubber)
        }
        t = .identity
    }
}
