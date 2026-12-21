import Foundation
import simd

/// A sample of a reversible kerb-to-cushion animation. The simulation owns
/// the clock so paused games, replays and exits all sample the same joints.
struct Pillion {
    let skin:Int
    let progress:Float

    init(_ skin:Int,_ seated:Float) {
        self.skin=max(0,skin)
        progress=sat(seated)
    }

    static func supports(_ model:Vehicle)->Bool {Lift.supports(model)}
    static func wait(_ model:Vehicle)->V2 {Lift.step(model)}

    var angle:Float {
        1.128*(ease(0.045,0.265,progress)-ease(0.79,0.975,progress))
    }

    var palette:ArtPaint {
        if let outfit=Self.uniform[skin] {return outfit}
        // Match Mesh.human on the pavement, including the coat's accent.
        return ArtPaint(skin:rgb([0xa86844,0x844a32,0xe2a276,0xb87d55,0x683727,0xe1b38e][skin%6]),
                 hair:rgb([0x211e26,0x3f2b27,0x7a4830,0xc28a4e,0x201e24][skin%5]),
                 coat:rgb([0x91403e,0x266971,0x456394,0x28384a,0xe6993e,0x735078,0xe4d1a7,0x517b3c,0x424155][skin%9]),
                 trousers:rgb([0x303e4b,0x2b3640,0x485979,0x795741][skin%4]),
                 accent:rgb([0xf8bb44,0x95483e,0x398d8a,0x83bdb8,0xf1d5a8][(skin/4)%5]))
    }

    func draw(_ mesh:Mesh,_ root:Basis,_ model:Vehicle,_ time:Float) {
        guard Self.supports(model) else {return}
        let d=DoorShape(model)
        figure(mesh,root,d,V3(-d.hip.x,d.hip.y,d.hip.z),d.deck,d.roof,time)
    }

    func cabin(_ mesh:Mesh,_ seat:DrivingSeat,_ time:Float) {
        guard Self.supports(seat.model) else {return}
        let d=DoorShape(seat.model),eye=seat.model.eye
        // The cockpit's separate cushion is centred at (-.768,-.534,.012)
        // in eye coordinates, with its top at -.45 and the roof at +.28.
        let pelvis=eye+V3(-0.768,-0.365,-0.032)
        let previous=mesh.eyeForPortraits
        mesh.eyeForPortraits=seat.offset
        defer {mesh.eyeForPortraits=previous}
        figure(mesh,Basis(-eye),d,pelvis,eye.y-0.867,eye.y+0.273,time)
    }

    /// Apply to the first-person left door card and wing-mirror vertices
    /// immediately after appending each part, leaving the A/B pillars fixed.
    func swingCabinPanel(_ mesh:Mesh,from first:Int) {
        guard angle>0 else {return}
        let pivot=V3(-1.172,-0.235,0.859)
        let hinge=Basis(pivot,angle).moved(-pivot)
        for i in first..<mesh.v.count {
            mesh.v[i].pos=hinge.at(mesh.v[i].pos)
            let packed=mesh.v[i].normal
            let n=hinge.rotate(V3(Float(packed.x),Float(packed.y),Float(packed.z)))
            mesh.v[i].normal=SIMD4(Int16(clamping:Int(n.x)),Int16(clamping:Int(n.y)),Int16(clamping:Int(n.z)),packed.w)
        }
    }

    private func figure(_ mesh:Mesh,_ frame:Basis,_ d:DoorShape,_ cushion:V3,
                        _ floor:Float,_ roof:Float,_ time:Float) {
        guard let actor=ArtLibrary.shared?[walker,0] else {return}
        let a=progress,paint=palette
        let standing=v3(Self.wait(d.vehicle),0.91)
        let settle=ease(0.40,0.68,a)
        let duck=ease(0.215,0.418,a)-ease(0.53,0.72,a)
        let step=d.vehicle == .van ? Float(0.248):0
        let threshold=V3(-d.x-0.105,max(0.65+step,cushion.y-0.031),d.back+0.155)
        let approach=lerp(standing,threshold,ease(0.235,0.422,a))
        let pelvis=lerp(approach,cushion,settle)
        let yaw=mix(0.595,-0.88,ease(0.21,0.48,a))*(1-ease(0.49,0.76,a))
        let hips=Basis(pelvis,yaw)
        let scale=mix(1,min(1,(roof-cushion.y)/0.91),ease(0.22,0.42,a))
        let stretch=V3(repeating:scale)
        let breathing=sin(time*1.71+Float(skin%19))
        let lean=0.121*settle-0.83*duck-0.026+0.009*breathing
        let chest=hips.moved(.zero,0,lean,-duck*0.31)
        let spine=actor[joint:"torso"].pivot
        func emit(_ part:ArtPart,_ pose:Basis,_ size:V3?=nil) {
            mesh.drawPart(part,frame.applied(to:pose.scaled(size ?? stretch)),paint)
        }
        emit(actor[joint:"body"],hips.moved(-spine*scale))
        emit(actor[joint:"torso"],chest)
        let bodyFrame=frame.applied(to:chest.scaled(stretch))
        clothing(mesh,bodyFrame)
        let head=actor[joint:"head"]
        let glance=ease(0.18,0.96,sin(time*0.57+Float(skin%31)))*settle
        let neck=chest.moved((head.pivot-spine)*scale,0.47*glance+0.24*duck,
                             -lean*0.64+0.03*breathing)
        headwear(mesh,head,frame.applied(to:neck.scaled(stretch)),paint,time)
        let door=d.leaf(.identity,-1,angle)
        let outer=V3(-d.x-0.022,d.belt-0.112,d.back+0.17)
        let pull=V3(-d.x+0.135,d.belt-0.13,d.back+d.swing*0.61)
        for sign:Float in [-1,1] {
            let k=sign<0 ? "L":"R"
            let thigh=actor[joint:"thigh"+k],shin=actor[joint:"shin"+k],shoe=actor[joint:"shoe"+k]
            let joint=hips.at((thigh.pivot-spine)*scale)
            let bend=sign>0 ? ease(0.28,0.56,a):ease(0.46,0.773,a)
            let ankle=V3(standing.x+0.09*sign,shoe.pivot.y,standing.z-0.057*sign)
            var launch=ankle
            if let board=d.steps(-1).first {
                let climb=sign>0 ? ease(0.10,0.27,a):ease(0.19,0.40,a)
                launch=lerp(ankle,board+V3(0,shoe.pivot.y,0.065*sign),climb)
                launch.y+=sin(pi*climb)*0.117
            }
            // Roof clearance shortens the seated upper body. The knees still need
            // full-length thighs to bridge the cushion and reach the footwell.
            let legScale=mix(1,max(scale,0.97),settle)
            let legSize=V3(max(0.87,scale),legScale,max(0.87,scale))
            // Low sports-car floors run up towards the firewall; stretch
            // forwards there instead of tucking the knees under the chin.
            let footRoom=mix(0.688,0.406,ease(0.21,0.48,cushion.y-floor))
            let boot=V3(cushion.x+sign*0.119,floor+shoe.pivot.y*legScale,
                        min(d.kneeRoom-0.193,cushion.z+footRoom+sign*0.019))
            let target=lerp(launch,boot,bend)+up*(sin(pi*bend)*(0.246+0.26*d.sill))
            let leg=Reach(joint,target,hips.z+hips.x*(sign*0.11),distance(thigh.pivot,shin.pivot)*legScale,
                          distance(shin.pivot,shoe.pivot)*legScale,hips.z)
            emit(thigh,leg.upper,legSize);emit(shin,leg.lower,legSize)
            emit(shoe,Basis(leg.end,yaw+0.075*sign,-sin(pi*bend)*0.24),V3(repeating:legScale))

            let arm=actor[joint:"arm"+k],sleeve=actor[joint:"forearm"+k]
            let shoulder=chest.at((arm.pivot-spine)*scale)
            let hanging=shoulder+hips.rotate(V3(sign*0.052,-0.571,0.055))*scale
            let lap=lerp(joint,leg.lower.p,sign>0 ? 0.62:0.74)+up*(0.081*legSize.z)
                + hips.x*(0.009*sign)
            var hand=lerp(hanging,lap,settle)
            if sign<0 {
                let grasp=ease(0,0.054,a)*(1-ease(0.93,1,a))
                hand=lerp(hand,door.at(lerp(outer,pull,ease(0.30,0.62,a))),grasp)
            }
            let reach=Reach(shoulder,hand,hips.x*(sign*0.43)-up+hips.z*0.12,
                            distance(arm.pivot,sleeve.pivot)*scale,0.352*scale,hips.z)
            emit(arm,reach.upper);emit(sleeve,reach.lower)
            sleeveDetail(mesh,frame.applied(to:reach.upper.scaled(stretch)),sign)
        }
        let fasten=ease(0.935,1,a)
        if fasten>0 {
            // Pull the webbing from the nearside shoulder towards the
            // buckle above the tunnel. The folds follow the breathing chest.
            let outside=chest.at(V3(-0.185,0.495,0.065)*scale)
            let collar=chest.at(V3(-0.131,0.448,0.131)*scale)
            let sternum=chest.at(V3(-0.004,0.297,0.158)*scale)
            let buckle=hips.at(V3(0.158,0.025,0.139)*scale)
            let hipAnchor=hips.at(V3(-0.169,0.025,0.104)*scale)
            let lap=hips.at(V3(0,0.045,0.149)*scale)
            let upper=[outside,collar,sternum,buckle]
            let lower=[hipAnchor,lap,buckle]
            let web=rgb(0x303338)
            let saved=mesh.t
            mesh.t=frame
            for path in [upper,lower] {
                for i in 1..<path.count {
                    let u=sat(fasten*Float(path.count-1)-Float(i-1))
                    if u<=0 {break}
                    let p=path[i-1],q=lerp(p,path[i],u)
                    let delta=path[i]-p
                    let edge=unit(V3(-delta.y,delta.x,0))*0.021*scale
                    mesh.panel(p-edge,q-edge,q+edge,p+edge,web,.rubber)
                    mesh.panel(p+edge,q+edge,q-edge,p-edge,web,.rubber)
                }
            }
            mesh.box(buckle,V3(0.055,0.045,0.033)*scale,rgb(0x272b2e))
            mesh.box(buckle+up*(0.025*scale),V3(0.029,0.009,0.022)*scale,rgb(0xac4035))
            mesh.t=saved
        }
    }
}
