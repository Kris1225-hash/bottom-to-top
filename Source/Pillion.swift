import Foundation
import simd

/// A sample of a reversible kerb-to-cushion animation. The simulation owns
/// the clock so paused games, replays and exits all sample the same joints.
struct Pillion {
    let skin:Int
    let progress:Float
    let win:Bool
    let imogen:Bool
    let floor:Float

    init(_ skin:Int,_ seated:Float,win:Bool=false,floor:Float=0,imogen:Bool=false) {
        self.skin=max(0,skin)
        progress=sat(seated)
        self.win=win;self.floor=floor;self.imogen=imogen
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

    func draw(_ mesh:Mesh,_ root:Basis,_ model:Vehicle,_ time:Float,detail:Int=0) {
        guard Self.supports(model) else {return}
        let d=DoorShape(model)
        let seat=V3(-d.hip.x-(win ? 0.037:0),d.hip.y,d.hip.z)
        figure(mesh,root,d,seat,d.deck,d.roof,time,detail)
    }

    func cabin(_ mesh:Mesh,_ seat:DrivingSeat,_ time:Float) {
        guard Self.supports(seat.model) else {return}
        let d=DoorShape(seat.model),eye=seat.model.eye
        // The cockpit's separate cushion is centred at (-.768,-.534,.012)
        // in eye coordinates, with its top at -.45 and the roof at +.28.
        let cairn=seat.model == .cairn
        let pelvis=cairn ? V3(-d.hip.x,d.hip.y,d.hip.z):eye+V3(-0.768,-0.365,-0.032)
        let previous=mesh.eyeForPortraits
        mesh.eyeForPortraits=seat.offset
        defer {mesh.eyeForPortraits=previous}
        figure(mesh,Basis(-eye),d,pelvis,cairn ? d.deck:eye.y-0.867,cairn ? d.roof:eye.y+0.273,time,0)
    }

    /// Apply to the first-person left door card and wing-mirror vertices
    /// immediately after appending each part, leaving the A/B pillars fixed.
    func swingCabinPanel(_ mesh:Mesh,from first:Int,seat:DrivingSeat) {
        guard angle>0 else {return}
        let pivot=seat.model == .cairn ? DoorShape(.cairn).pivot(-1)-seat.model.eye:V3(-1.172,-0.235,0.859)
        let hinge=Basis(pivot,angle).moved(-pivot)
        for i in first..<mesh.v.count {
            mesh.v[i].pos=hinge.at(mesh.v[i].pos)
            let packed=mesh.v[i].normal
            let n=hinge.rotate(V3(Float(packed.x),Float(packed.y),Float(packed.z)))
            mesh.v[i].normal=SIMD4(Int16(clamping:Int(n.x)),Int16(clamping:Int(n.y)),Int16(clamping:Int(n.z)),packed.w)
        }
    }

    private func figure(_ mesh:Mesh,_ frame:Basis,_ d:DoorShape,_ cushion:V3,
                        _ deck:Float,_ roof:Float,_ time:Float,_ detail:Int) {
        let bespoke=win || imogen
        let model=imogen ? "imogen":win ? "wincardy":walker
        guard let actor=ArtLibrary.shared?[model,bespoke ? detail:0] else {return}
        let a=progress,paint=bespoke ? ArtPaint():palette
        let height:Float=imogen ? 0.936:win ? 0.924:1
        let standing=v3(Self.wait(d.vehicle),0.91*height+floor)
        let settle=ease(0.40,0.68,a)
        let duck=ease(0.215,0.418,a)-ease(0.53,0.72,a)
        let step=d.vehicle == .van ? Float(0.248):0
        let threshold=V3(-d.x-0.105,max(0.65+step,cushion.y-0.031),d.back+0.155)
        let approach=lerp(standing,threshold,ease(0.235,0.422,a))
        let pelvis=lerp(approach,cushion,settle)
        let yaw=mix(0.595,-0.88,ease(0.21,0.48,a))*(1-ease(0.49,0.76,a))
        let hips=Basis(pelvis,yaw)
        // Win's coiffure is higher than the standing walker heads.
        let headroom:Float=imogen ? 0.99:win ? 1.034:0.91
        let scale=mix(height,min(height,(roof-cushion.y)/headroom),ease(0.22,0.42,a))
        let stretch=V3(repeating:scale)
        let breathing=sin(time*1.71+Float(skin%19))
        let lean=(win ? 0.03:0.121)*settle-0.83*duck-0.026+0.009*breathing
        let chest=hips.moved(.zero,0,lean,-duck*0.31)
        let spine=actor[joint:"torso"].pivot
        func emit(_ part:ArtPart,_ pose:Basis,_ size:V3?=nil) {
            mesh.drawPart(part,frame.applied(to:pose.scaled(size ?? stretch)),paint)
        }
        // The central skirt shell hangs past the knees in the walking
        // mesh. Gather the folds at the back of the seat as she sits.
        let hem=win ? V3(scale,scale*mix(1,0.28,settle),scale):stretch
        emit(actor[joint:"body"],hips.moved(-spine*hem),hem)
        emit(actor[joint:"torso"],chest)
        let bodyFrame=frame.applied(to:chest.scaled(stretch))
        if !bespoke {clothing(mesh,bodyFrame)}
        let head=actor[joint:"head"]
        let glance=ease(0.18,0.96,sin(time*0.57+Float(skin%31)))*settle
        let neck=chest.moved((head.pivot-spine)*scale,0.47*glance+0.24*duck,
                             -lean*0.64+0.03*breathing)
        let face=frame.applied(to:neck.scaled(stretch))
        if imogen {mesh.drawHead(head,face,paint,.imogen,24,time)}
        else if win {mesh.drawHead(head,face,paint,.win,17,time)}
        else {headwear(mesh,head,face,paint,time)}
        let door=d.leaf(.identity,-1,angle)
        let outer=V3(-d.x-0.022,d.belt-0.112,d.back+0.17)
        let pull=V3(-d.x+0.135,d.belt-0.13,d.back+d.swing*0.61)
        var leftShin=V3.zero,leftFoot=V3.zero
        for sign:Float in [-1,1] {
            let k=sign<0 ? "L":"R"
            let thigh=actor[joint:"thigh"+k],shin=actor[joint:"shin"+k],shoe=actor[joint:"shoe"+k]
            let joint=hips.at((thigh.pivot-spine)*scale)
            // Win sits sideways on the sill, then swings both feet in together.
            let bend=win ? ease(0.35-sign*0.033,0.732-sign*0.033,a):
                (sign>0 ? ease(0.28,0.56,a):ease(0.46,0.773,a))
            let ankle=V3(standing.x+0.09*sign,shoe.pivot.y*height+floor,standing.z-0.057*sign)
            var launch=ankle
            if let board=d.steps(-1).first {
                let climb=sign>0 ? ease(0.10,0.27,a):ease(0.19,0.40,a)
                launch=lerp(ankle,board+V3(0,shoe.pivot.y,0.065*sign),climb)
                launch.y+=sin(pi*climb)*0.117
            }
            // Roof clearance shortens the seated upper body. The knees still need
            // full-length thighs to bridge the cushion and reach the footwell.
            let legScale=mix(height,max(scale,(win ? 0.852:0.97)*height),settle)
            let hemWidth=win ? mix(1,0.83,settle):1
            let legSize=V3(max(0.87*height,scale)*hemWidth,legScale,max(0.87*height,scale))
            // Low sports-car floors run up towards the firewall; stretch
            // forwards there instead of tucking the knees under the chin.
            let footRoom=mix(0.688,0.406,ease(0.21,0.48,cushion.y-deck))
            let boot=V3(cushion.x+sign*(win ? 0.098:0.119),deck+shoe.pivot.y*legScale,
                        min(d.kneeRoom-0.193,cushion.z+footRoom+sign*0.019))
            let arc=sin(pi*bend)
            let target=lerp(launch,boot,bend)+up*(arc*(win ? 0.13:0.246+0.26*d.sill))
            let leg=Reach(joint,target,hips.z+hips.x*(sign*(win ? 0.077:0.11)),distance(thigh.pivot,shin.pivot)*legScale,
                          distance(shin.pivot,shoe.pivot)*legScale,hips.z)
            if win {
                if sign<0 {leftShin=leg.lower.p;leftFoot=leg.end}
                else {
                    let seam=Hem(frame,hips,leftShin,leg.lower.p,leftFoot,leg.end,scale,settle)
                    seam.sew(mesh,actor[joint:"thighL"],paint)
                    seam.sew(mesh,thigh,paint)
                }
            } else {emit(thigh,leg.upper,legSize)}
            if win {
                // Stockings disappear into a full-length double-lined skirt.
                // Only the twelve centimetres above the shoe are exposed.
                let visible=V3(legSize.x,legSize.y*0.35,legSize.z)
                let rise=leg.lower.y*(distance(shin.pivot,shoe.pivot)*visible.y)
                var calf=leg.lower
                calf.p=leg.end+rise
                emit(shin,calf,visible)
            } else {emit(shin,leg.lower,legSize)}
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
            if !bespoke {sleeveDetail(mesh,frame.applied(to:reach.upper.scaled(stretch)),sign)}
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

extension Pillion {
    // Skin the two overlapping Blender panels to the same curve. A ribbon
    // down the front of the skirt passes across the lap, over both knees
    // and down to the ankle. Its cross-section keeps the woven gold bands.
    struct Hem {
        let root:Basis
        let hip,knee,heel,thigh,shin,side:V3
        let upperWidth,lowerWidth,depth,lap,rest:Float
        init(_ frame:Basis,_ hips:Basis,_ l:V3,_ r:V3,_ a:V3,_ b:V3,_ scale:Float,_ seat:Float) {
            root=frame
            hip=hips.p
            knee=(l+r)*0.5
            heel=(a+b)*0.5
            side=unit(hips.x*2+unit(r-l)+unit(b-a))
            // Resolve forward in the plane normal to the bend. Neither the
            // thigh nor the calf is a suitable rigid axis for this garment.
            thigh=unit(cross(side,hip-knee))
            shin=unit(cross(side,knee-heel))
            upperWidth=max(0.16*scale,0.5*distance(l,r)+0.072*scale)
            lowerWidth=max(0.184*scale,0.5*distance(a,b)+0.086*scale)
            depth=scale
            lap=seat
            rest=mix(0.995,0.876,seat)
        }
        private func point(_ p:V3)->V3 {
            let s=sat((0.91-p.y)/0.41)
            let u=sat((0.50-p.y)/0.37)
            let body=lerp(hip,knee,s)+(heel-knee)*(u*rest)
            let waist=ease(0.56,0.91,p.y)
            let radius=mix(0.187,0.247,1-ease(0.118,0.82,p.y))
            let width=mix(mix(upperWidth,lowerWidth,u),0.187*depth,waist)
            let w=mix(depth,width/radius,0.92)
            let turn=ease(0.33,0.64,p.y)
            let forward=unit(lerp(shin,thigh,turn))
            let lapTurn=lerp(forward,unit(cross(side,up)),waist*lap)
            let fold=mix(1,0.48+0.14*waist,lap)
            return root.at(body+side*(p.x*w)+lapTurn*(p.z*depth*fold))
        }
        func sew(_ mesh:Mesh,_ panel:ArtPart,_ palette:ArtPaint) {
            for batch in panel.pieces {
                let (color,paint)=palette.resolve(batch)
                for f in batch.faces {
                    let a=point(f.a+panel.pivot),b=point(f.b+panel.pivot),c=point(f.c+panel.pivot)
                    mesh.tri(a,b,c,color,paint)
                }
            }
        }
    }
}
