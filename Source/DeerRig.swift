import Foundation
import simd

// The carpus points forwards in the swing phase. The rear hock points
// backwards. Both bones keep their original lengths and their real pivots.
struct HoofTarget {
    let thigh,shin:ArtPart
    let sole:V3
    let advance,lift,rise:Float
    let lengthA,lengthB,bend:Float
    let drop:Float
    init(_ model:ArtModel,_ name:String,_ deer:RedDeer,_ phase:Float,_ root:Basis,_ map:Catalog) {
        let front=name.hasSuffix("f")
        let a=model[joint:name],b=model[joint:name+"_lower"]
        thigh=a;shin=b;bend=front ? 1:-1
        let scale:Float=deer.track.stag ? 1:0.84
        sole=V3(b.pivot.x,0,(front ? 0.44:-0.385)*scale)
        lengthA=length(V2(a.pivot.y-b.pivot.y,b.pivot.z-a.pivot.z))
        lengthB=length(V2(b.pivot.y,sole.z-b.pivot.z))
        let speed=deer.speed
        let motion=ease(0,0.72,speed),trot=ease(1.35,5.5,speed)
        let plant=mix(0.54,0.199,trot)
        let u=phase/tau-floor(phase/tau)
        let swing=sat((u-plant*0.5)/(1-plant))
        advance=deer.stride/deer.track.scale*motion*(ease(0,1,swing)-u)
        lift=motion*(0.095+trot*0.152)*scale*sq(sin(pi*swing))
        let at=root.at(sole+V3(0,0,advance))
        let surface=map.groundMesh(xz(at))
        rise=lift+(surface-at.y)/root.y.y
        let dz=sole.z+advance-a.pivot.z
        let reach=lengthA+lengthB-0.00045
        drop=a.pivot.y-rise-sqrt(max(0,sq(reach)-sq(dz)))
    }
    func solve(_ body:Basis,_ lower:Float)->(Basis,Basis) {
        let hip=thigh.pivot,knee=shin.pivot
        let dz=sole.z+advance-hip.z,dy=hip.y-rise-lower
        let d=clamp(length(V2(dz,dy)),abs(lengthA-lengthB)+0.001,lengthA+lengthB)
        let axis=atan2(dz,dy)
        let angleA=acos(clamp((sq(lengthA)+sq(d)-sq(lengthB))/(2*lengthA*d),-1,1))
        let angleB=acos(clamp((sq(lengthB)+sq(d)-sq(lengthA))/(2*lengthB*d),-1,1))
        let pitch=axis+bend*angleA-atan2(knee.z-hip.z,hip.y-knee.y)
        let below=axis-bend*angleB-atan2(sole.z-knee.z,knee.y)
        let a=body.moved(hip,0,pitch)
        return (a,a.moved(knee-hip,0,below-pitch))
    }
}

struct DeerPose {
    let body,neck,head:Basis
    let legs:[HoofTarget]
    let drop:Float
    let grazing:Float
    init(_ model:ArtModel,_ deer:RedDeer,_ map:Catalog,_ clock:Float) {
        let p=deer.position,f=dir(deer.yaw),r=right(f)
        let size=deer.track.scale
        let pitch=atan((map.groundMesh(p+f*0.41)-map.groundMesh(p-f*0.41))/0.82)
        let slope=atan((map.groundMesh(p+r*0.22)-map.groundMesh(p-r*0.22))/0.44)
        let root=Basis(v3(p,map.groundMesh(p)+0.003),deer.yaw,pitch,slope).scaled(V3(repeating:size))
        let phase=deer.phase
        let hind=phase+mix(1.91,pi-0.22,ease(1.35,4.4,deer.speed))
        legs=[HoofTarget(model,"lf",deer,phase,root,map),HoofTarget(model,"rf",deer,phase+pi,root,map),
              HoofTarget(model,"lh",deer,hind,root,map),HoofTarget(model,"rh",deer,hind+pi,root,map)]
        let trot=ease(0.1,6.1,deer.speed)
        let bob=trot*(0.048*cos(phase*2)+0.028)
        drop=legs.reduce(max(0,bob)){max($0,$1.drop)}
        body=root.moved(V3(0,-drop,0))
        let breath=clock*(0.54+deer.track.seed*0.024)+deer.track.seed*2.71
        let browse=ease(-0.53,0.59,sin(breath)+sin(breath*1.37)*0.17)
        grazing=(1-deer.alert)*browse*(deer.track.stag ? 0.19:1)
        let a=model[joint:"neck"].pivot,b=model[joint:"head"].pivot
        let search=sin(breath*1.37)*0.108+sin(breath*0.39)*0.21
        let turn=deer.look+(1-deer.alert)*search
        let tilt=0.071*deer.alert+0.027*sin(2.6*breath)-grazing*2.09-trot*(0.38+cos(phase*2)*0.024)
        neck=body.moved(a,turn*0.41,tilt)
        let nod=0.035*sin(3.3*breath)+grazing*0.831+trot*0.21
        head=neck.moved(b-a,turn*0.59,nod,0.035*cos(1.2*breath))
    }
}
extension Mesh {
    func wildlife(_ game:Game,_ view:Viewpoint,_ time:Float) {
        guard view.eye.z>26300 && view.eye.z<34600 && view.eye.x>0 else {return}
        for group in game.herds where distance_squared(xz(view.eye),group.origin)<sq(194) {
            for deer in group.animals {
                let range=distance(xz(view.eye),deer.position)
                guard range<149,let model=ArtLibrary.shared?[deer.model,range*tan(view.fov*0.5)<23 ? 0:1] else {continue}
                let pose=DeerPose(model,deer,game.catalog,time)
                let paint=ArtPaint()
                drawPart(model[joint:"body"],pose.body,paint)
                drawPart(model[joint:"neck"],pose.neck,paint)
                drawPart(model[joint:"head"],pose.head,paint)
                for leg in pose.legs {
                    let (a,b)=leg.solve(pose.body,pose.drop)
                    drawPart(leg.thigh,a,paint)
                    drawPart(leg.shin,b,paint)
                }
            }
        }
    }
}
