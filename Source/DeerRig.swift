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
        for (index,group) in game.herds.enumerated() where distance_squared(xz(view.eye),group.origin)<sq(194) {
            let probe=game.lens?.shutter==true && game.lens?.ground==index
            for (i,deer) in group.animals.enumerated() {
                let range=distance(xz(view.eye),deer.position)
                guard range<149,let model=ArtLibrary.shared?[deer.model,range*tan(view.fov*0.5)<23 ? 0:1] else {continue}
                let pose=DeerPose(model,deer,game.catalog,time)
                let paint=ArtPaint()
                let start=count
                drawPart(model[joint:"body"],pose.body,paint)
                drawPart(model[joint:"neck"],pose.neck,paint)
                let head=count
                drawPart(model[joint:"head"],pose.head,paint)
                let feet=count
                for leg in pose.legs {
                    let (a,b)=leg.solve(pose.body,pose.drop)
                    drawPart(leg.thigh,a,paint)
                    let shin=count
                    drawPart(leg.shin,b,paint)
                    if probe {
                        // Classify triangles by height along the local bone.
                        // A wall across the hooves can leave most of a leg
                        // visible. A single ID for both lets those shots pass.
                        let axis=unit(b.y)
                        let hoof=b.at(leg.sole-leg.shin.pivot)
                        for k in stride(from:shin,to:count,by:3) {
                            let c=(v[k].pos+v[k+1].pos+v[k+2].pos)/3
                            if dot(c-hoof,axis)<0.081 {
                                for j in k..<k+3 {v[j].tint.w=UInt8(32+i*32)}
                            }
                        }
                    }
                }
                if probe {
                    // Only the accepted primary hit reaches the colour target.
                    // Body, head, leg and hoof occupy four tags per deer.
                    for k in start..<count {
                        v[k].normal.w=32767
                        if v[k].tint.w==255 {v[k].tint.w=UInt8(8+i*32+(k<head ? 0:k<feet ? 8:16))}
                    }
                }
            }
        }
    }
}

extension Canvas {
    func surveyPanel(_ game:Game,_ view:Viewpoint,_ ui:Panels,_ lens:SurveyLens) {
        let group=game.herds[lens.ground]
        let startled=group.alarm>0 || group.animals.contains{$0.speed>0.15}
        let recorded=game.state.sightings ?? 0
        let marks=recorded.nonzeroBitCount
        let accent=startled ? orange:mint
        let field=SurveyLens.names[lens.ground]
        let focal=Int((12/tan(view.fov*0.5)).rounded())
        let title=String(format:"%02d",lens.ground+1)+"   /   "+field.uppercased()
        fade(0,0,1600,183,0x06131b,0.78,0)
        fade(0,710,1600,190,0x06131b,0,0.87)
        // Corners of the capture area, third marks and a centre focus point.
        for sx:Float in [-1,1] {
            for sy:Float in [-1,1] {
                let p=V2(800+sx*744,450+sy*336)
                line(p,p-V2(42*sx,0),2,parchment,0.82)
                line(p,p-V2(0,38*sy),2,parchment,0.82)
                let cross=V2(800+sx*247,450+sy*113)
                line(cross-V2(8,0),cross+V2(8,0),1.4,parchment,0.54)
                line(cross-V2(0,8),cross+V2(0,8),1.4,parchment,0.54)
                let f=V2(800+sx*38,450+sy*28)
                line(f,f-V2(12*sx,0),2.1,accent,0.94)
                line(f,f-V2(0,12*sy),2.1,accent,0.94)
            }
        }
        disc(V2(800,450),2,accent)
        text("IONA    /    FORESTRY SURVEY",57,32,13,mint,.black,.left,1,1.42)
        text(title,56,57,24,parchment,.black)
        panel(608,34,384,44,7,tar,0.86)
        disc(V2(637,56),5.5,accent)
        text(startled ? "Herd moving   /   Stand back":"Frame one deer from ears to feet",808,47,16,parchment,.bold,.center)
        text("ROAD BOOK   /   \(marks) OF \(SurveyLens.opportunities)",1544,32,13,mint,.black,.right,1,1.27)
        var status=[String]()
        for stag in [false,true] where group.animals.contains(where:{$0.track.stag==stag}) {
            let seen=recorded&SurveyLens.mark(lens.ground,stag) != 0
            status.append((stag ? "Stag":"Hind")+(seen ? "  logged":stag ? "  £175":"  £110"))
        }
        text(status.joined(separator:"     /     "),1544,57,20,parchment,.bold,.right)
        if let job=game.state.job {
            let fieldBonus=job.id==6 && job.stage==1 && job.bits==0
            let label=duration(job.time)+(fieldBonus ? "   /   £250 photo bonus":"   /   "+job.contract.name)
            panel(76,137,291,38,6,tar,0.81)
            text(label,91,148,15,job.time<30 ? coral:lemon,.bold,.left,1,0,0,263)
        }
        if lens.feedbackTime>0 {
            let shade=lens.success ? mint:lemon
            let width=font.width(lens.feedback,18,.bold)+56
            panel(800-width/2,721,width,52,7,tar,0.92)
            text(lens.feedback,800,736,18,shade,.bold,.center)
        }
        if lens.cooldown>0.49 {box(0,0,1600,900,tar,0.6)}
        let controls=ui.padActive ?
            "RIGHT STICK   Aim       "+ui.padName("LT")+" / "+ui.padName("RT")+"   Zoom       "+ui.padName("Y")+"   Reset" :
            "A D   Pan       ↑ ↓   Tilt       W S   Zoom       0   Reset"
        text(controls,58,834,16,parchment,.bold)
        text("\(focal) mm",801,819,20,parchment,.mono,.center)
        box(723,855,154,2,parchment,0.35)
        let z=log(0.805/lens.fov)/log(0.805/0.05)
        box(723,855,z*154,2,accent)
        disc(V2(723+154*z,856),4,accent)
        text(ui.hint("E","A")+"   Take photo        "+ui.hint("ESC","B")+"   Put away",1542,834,16,mint,.black,.right)
    }
}
