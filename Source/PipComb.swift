import Foundation
import simd

/// Loveday's quiet interval. Times are seconds since the first flash and poses
/// are metres in the parked Midge's shell. This sampler does not drive Jo.
enum PipComb {
    static let begins:Float=26, offer:Float=35, ends:Float=39
    static let firstStroke:ClosedRange<Float>=32.42...32.92
    static let secondStroke:ClosedRange<Float>=33.21...33.75
    static let pat:ClosedRange<Float>=34.10...34.47
    static let scale:Float=1.56/1.7562
    static let entry=V3(-2.31,0,-0.94), exit=V3(-2.26,0,-0.98)
    static let entryYaw:Float=1.11, exitYaw:Float=1.12
    static let joMark=PipCar.endFeet+V3(0,0,-0.62)
    static let joYaw:Float=0.24
    static let joDip:Float=0.085
    static let beltPrint=V3(0.158,0.947,0.103)
    static let pocket=V3(-0.1196,1.2877,0.1091)
    static let pocketUp=unit(V3(-0.060,0.985,-0.164))
    static let pocketOut=unit(V3(-0.524,0.108,0.844))
    static let combPinch=V3(-0.0095,0.030,0)
    static let tooth=V3(0.0155,0.000,0)
    static let printPinch=V3(0,-0.053,0)

    enum Lady {
        /// Angle at the end of the preceding shot, plus current leg tuck.
        case seated(door:Float = 0,tuck:Float = 1)
        case standing
        case taken
    }
    enum Print {case loveday, jo, wiper, post}
    enum Touch:Equatable {case none, wipe, thumb, first, second, pat}
    enum Hand:Equatable {case resting, gripping, thumb, open}
    enum Phase:Equatable {case gloves, retrieve, dry, inspect, comb, offer, leave}

    struct Head:Codable {
        /// Actual Jo neck joint, in shell coordinates. Axes are unit length.
        let frame:Basis
        var scale:Float=1.02
        var still:Float=1

        init(_ frame:Basis,scale:Float=1.02,still:Float=1) {
            self.frame=Basis(p:frame.p,x:unit(frame.x),y:unit(frame.y),z:unit(frame.z))
            self.scale=scale;self.still=still
        }
        fileprivate var valid:Bool {
            frame.p.x.isFinite && frame.p.y.isFinite && frame.p.z.isFinite &&
            abs(dot(cross(frame.x,frame.y),frame.z)-1)<0.012 &&
            scale.isFinite && (0.86...1.14).contains(scale)
        }
        init(world frame:Basis,in shell:Basis,scale:Float=1.02,still:Float=1) {
            func into(_ q:V3)->V3 {V3(dot(q,shell.x),dot(q,shell.y),dot(q,shell.z))}
            self.init(Basis(p:shell.localPoint(frame.p),x:into(frame.x),y:into(frame.y),z:into(frame.z)),
                      scale:scale,still:still)
        }
    }
    struct Attention:Codable {
        fileprivate var head:Head?
        fileprivate var amount:Float=0
        fileprivate var side:Float = -1
        fileprivate var brushed:Float=0
        fileprivate var engaged=false

        var inReach:Bool {engaged && amount>0.9}
        var imprint:Float {1-brushed}
        var valid:Bool {
            (0...1).contains(amount) && (0...1).contains(brushed) && abs(side)==1 &&
            (head?.valid != false) && (head.map{abs($0.frame.p).max()<4} ?? (amount==0))
        }

        /// Tick from simulation with the same current joint rendered by Jo.
        /// When Jo walks off, release toward the pocket without chasing them.
        mutating func follow(_ jo:Head?,sinceFlash time:Float,dt:Float,ground:Float=0) {
            engaged=false
            guard (31.62...34.60).contains(time) else {
                head=nil;amount=0;side = -1
                if time<31.62 {brushed=0}
                return
            }
            let step=dt.isFinite ? clamp(dt,0,0.10):0
            if let jo,let candidate=PipComb.fit(jo,ground) {
                if amount<0.04 {side=candidate}
                if candidate==side {
                    head=jo;amount=min(1,amount+step/0.24);engaged=true
                    if amount>0.90,stillTurn(at:time)>0.93 {
                        if firstStroke.contains(time) {brushed+=step*0.46/0.50}
                        if secondStroke.contains(time) {brushed+=step*0.46/0.54}
                        if pat.contains(time) {brushed+=step*0.08/0.37}
                        brushed=sat(brushed)
                    }
                    return
                }
            }
            amount=max(0,amount-step/0.21)
            if amount==0 {head=nil}
        }
    }
    struct Wrist {
        let frame:Basis
        let hand:Hand
        /// In hand-local metres before Loveday's scale.
        let anchor:V3
        var contact:V3 {frame.at(anchor*scale)}
    }
    struct Pose {
        let time:Float, phase:Phase
        let frame,chest,head:Basis
        let leftFoot,rightFoot:Basis
        let left,right:Wrist
        let lady:PipLady.Pose?
        let base:Basis?
        /// nil delegates the door back to the game.
        let door:Float?
        let gloves:(left:Basis?,right:Basis?)
        let bareLeft,bareRight:Bool
        let hanky:Basis?
        let comb:Basis
        let drain:Basis?
        let caughtPrint:Basis?
        let handover:Bool
        let touch:Touch
        let contact:V3?
        let stillTurn:Float
        let pressedHair:Float
    }

    /// Useful for the host's initial blocking and frame-by-frame checks.
    static func idealHead(ground:Float=0)->Head {
        Head(Basis(joMark+up*(1.50*1.02+ground-joDip),joYaw))
    }

    /// The fitted scalp is shared by the comb and close-up hair mesh.
    /// theta is azimuth from the nose; u is height from hairline to crown.
    static func hair(_ theta:Float,_ u:Float,pressed:Float)->V3 {
        let back=ease(0.51,2.58,abs(angle(theta)))
        let height=mix(0.171-0.063*back,0.263,ease(0,1,u))
        let v=clamp(u,0,1), dome=sqrt(max(0,1-pow(v,3.2)))
        let side=sin(theta), fore=cos(theta)
        let press=pressed*ease(0.16,0.91,-side)*ease(0.02,0.48,v)
        let width=(0.090+0.003*sin(pi*v)-0.009*press)*dome
        let depth=(mix(0.096,0.117,back)+0.004*sin(pi*v)-0.004*press)*dome
        return V3(side*width-0.008*v,height-0.010*press,fore*depth-0.009*v)
    }

    static func pocketFrame(_ torso:Basis)->Basis {
        let left=unit(cross(pocketUp,pocketOut))
        return Basis(p:torso.at((pocket-torsoPivot)*scale),
                     x:torso.rotate(left),y:torso.rotate(pocketUp),z:torso.rotate(cross(left,pocketUp)))
    }

    static func canOfferTurn(to head:Head,ground:Float=0)->Bool {
        var dipped=head.frame
        dipped.p.y-=joDip
        return fit(head,ground) != nil ||
            fit(Head(dipped,scale:head.scale,still:head.still),ground) != nil
    }

    /// The normal parked Midge continues to own the body, windows and door.
    /// Remove unposed title props while rendering this sample exactly once.
    static func midge(_ parked:PipCar.Sample,using quiet:Pose)->PipCar.Sample {
        PipCar.Sample(clock:parked.clock,elapsed:parked.elapsed,door:quiet.door ?? parked.door,
                      jo:parked.jo,lady:nil,platter:nil,handOff:parked.handOff,
                      impact:parked.impact,catchSound:parked.catchSound)
    }

    static func stillTurn(at time:Float)->Float {
        ease(31.64,32.22,time)*(1-ease(34.55,34.90,time))
    }
    static let torsoPivot=V3(0,0.91,0)
    static let neckPivot=V3(0,1.50,-0.005)
    static func wristFromElbow(_ side:Float)->V3 {V3(side*0.012,-0.235,0.026)}
    static func pinch(_ side:Float)->V3 {V3(-side*0.02344,-0.123,0.056)}
    static func pad(_ side:Float)->V3 {V3(-side*0.015,-0.119,0.042)}
    static func thumb(_ side:Float)->V3 {V3(-side*0.027,-0.108,0.062)}

    static func sample(sinceFlash time:Float,lady state:Lady,ground:Float=0,jo head:Head?=nil,
                       attention:Attention?=nil,print owner:Print = .loveday,
                       height:((V2)->Float)?=nil)->Pose? {
        guard time.isFinite,ground.isFinite,(begins...ends).contains(time) else {return nil}
        let t=time-begins
        let jo=head.flatMap{$0.valid ? $0:nil}
        let occupied:Bool
        switch state {case .taken:occupied=false;default:occupied=true}
        let phase:Phase
        switch t {
        case ..<1.02:phase = .gloves
        case ..<3.10:phase = .retrieve
        case ..<5.60:phase = .dry
        case ..<6.24:phase = .inspect
        case ..<9:phase = .comb
        case ..<12.14:phase = .offer
        default:phase = .leave
        }

        let move=acting(t,state,ground,height)
        let frame=move.root, torso=move.chest
        let pocket=pocketFrame(torso)
        let quiet=attention?.amount ?? (jo.flatMap{fit($0,ground)} == nil ? 0:1)
        let watch=attention == nil ? jo:attention?.head
        let side=attention?.side ?? (watch.flatMap{fit($0,ground)} ?? -1)
        let binding=occupied ? sat(quiet)*stillTurn(at:time):0
        let picture=offerPose(t,frame,jo:jo ?? watch,owner:owner)
        let figure=figure(t,state,ground,height?(PipCar.ladyMark))
        let lady=figure.pose
        let look=lady.map{$0.chest.at(V3(0.02,0.62,0.065))}
        let eyesAt=lerp(look ?? frame.at(V3(0.38,1.31,0.72)),
                        watch?.frame.p ?? frame.at(V3(0.23,1.50,0.42)),binding)
        let checkComb=ease(5.64,5.97,t)*(1-ease(6.09,6.38,t))
        let eyeTarget=lerp(eyesAt,frame.at(V3(0.14,1.35,0.28)),checkComb)
        let head=lookAt(torso,eyeTarget,t,offer:picture)

        let restL=Wrist(frame.moved(V3(-0.267,0.881,0.041)*scale,0,-0.03,-0.05),
                        .resting,pad(-1))
        let restR=Wrist(frame.moved(V3(0.272,0.887,0.068)*scale,0,-0.06,0.08),
                        .resting,pad(1))
        let strip=gloves(t,frame,restL,restR)
        var left=strip.left, right=strip.right
        var touch=Touch.none, target:V3?, cloth:Basis?
        if let lady,occupied, t>=0.93, t<5.49 {
            let task=tidy(t,state,lady,frame,torso,figure.door)
            left=blend(restL,task.left,task.weight)
            right=blend(restR,task.right,task.weight)
            touch=task.touch;target=task.point;cloth=task.hanky
        }

        let fullHair=binding>0.005 ? watch.map{ stroke(time,$0,side) }:nil
        let comb=combTask(time:time,pocket:pocket,frame:frame,hair:fullHair,bind:binding)
        let usingComb=comb.hold
        if usingComb>0 {right=blend(right,comb.wrist,usingComb)}
        if let hair=fullHair, hair.weight>0, binding>0.90, attention?.engaged ?? true {
            touch=hair.touch;target=hair.point
        }
        if let hair=fullHair, hair.touch == .pat, binding>0.005 {
            right=blend(right,hair.wrist,hair.weight*binding)
        }
        if let picture {
            let presenting=ease(9.00,9.45,t)*(1-ease(11.83,12.25,t))
            let pinchAt=picture.at(printPinch)
            let hand=frame.moved(.zero,-0.18,0.97,-0.37)
            left=blend(left,at(pinchAt,.gripping,pinch(-1),hand),presenting)
        }

        let drained=draining(t,state)
        let drain=drained && occupied ? figure.pose?.chest.moved(V3(0.096,0.681,-0.035)):nil
        let ordinal=0.46*ease(6.42,6.92,t)+0.46*ease(7.21,7.75,t)+0.08*ease(8.1,8.47,t)
        let brushed=occupied ? (attention?.brushed ?? ordinal*quiet):0
        let hairRest=1-sat(brushed)
        return Pose(time:time,phase:phase,frame:frame,chest:torso,head:head,
                    leftFoot:move.left,rightFoot:move.right,left:left,right:right,
                    lady:lady,base:figure.base,door:figure.door,
                    gloves:(strip.gloveL,strip.gloveR),bareLeft:strip.bareL,bareRight:strip.bareR,
                    hanky:cloth,comb:comb.model,drain:drain,
                    caughtPrint:picture,handover:time>=35.45 && time<38.14,
                    touch:touch,contact:target,stillTurn:binding,pressedHair:hairRest)
    }

    private struct Stance {
        let root,chest,left,right:Basis
    }
    private static func acting(_ t:Float,_ state:Lady,_ floor:Float,_ height:((V2)->Float)?=nil)->Stance {
        let passing:Bool
        switch state {case .seated:passing=true;default:passing=false}
        let approach=passing ? ease(1.04,1.82,t):0
        let carry=passing ? ease(2.29,2.95,t):0
        let strength=approach*(1-carry)
        let inStep=ease(0.81,2.44,t), outStep=ease(11.87,13,t)
        let work=V3(-2.012,0,-0.48)
        let threshold=V3(-1.972,0,-0.58)
        let pick=V3(-1.49,0,-0.166)
        let styling=V3(-1.755,0,-0.865)
        let headTurn=ease(5.28,6.25,t)
        let pivot=mix(mix(mix(entryYaw,1.32,approach),0.87,passing ? carry:inStep),1.94,headTurn)
        let yaw=pivot+angle(exitYaw-pivot)*outStep
        let first=Basis(entry+up*floor,entryYaw)
        let pause=Basis(threshold+up*floor,1.10)
        let lifting=Basis(pick+up*floor,1.32)
        let last=Basis(exit+up*floor,exitYaw)
        let middle=Basis(work+up*floor,0.93)
        let comb=Basis(styling+up*floor,1.94)
        func plant(_ side:Float)->(Basis,Float) {
            func at(_ f:Basis,_ p:V3)->V3 {
                var q=f.at(p)
                if let value=height?(xz(q)),value.isFinite {q.y=value}
                return q
            }
            let x=0.095*side
            let near=side<0
            let start=at(first,V3(x,0,-side*0.077))
            let wait=at(pause,V3(x,0,-side*0.077))
            let pick=at(lifting,V3(x,0,-side*0.105))
            let target=at(middle,V3(x,0,-side*0.107))
            let style=at(comb,V3(x,0,-side*0.095))
            let end=at(last,V3(x,0,-side*0.098))
            let porch=passing ? ease(near ? 0.66:1.01,near ? 1.01:1.35,t):0
            let reach=passing ? ease(near ? 1.35:1.66,near ? 1.66:1.98,t):0
            let stepIn=passing ? ease(near ? 2.57:2.25,near ? 2.95:2.56,t)
                :ease(near ? 1.62:0.79,near ? 2.43:1.61,t)
            let stepStyle=ease(near ? 5.77:5.31,near ? 6.28:5.75,t)
            let stepOut=ease(near ? 11.92:12.49,near ? 12.48:13,t)
            let stride=sin(pi*porch)+sin(pi*reach)+sin(pi*stepIn)+sin(pi*stepStyle)+sin(pi*stepOut)
            let a=lerp(lerp(start,wait,porch),pick,reach)
            let b=lerp(lerp(a,target,stepIn),style,stepStyle)
            let place=lerp(b,end,stepOut)
            let heading=mix(mix(mix(mix(mix(entryYaw,1.10,porch),1.32,reach),0.93,stepIn),1.94,stepStyle),exitYaw,stepOut)
            return (Basis(place+up*(0.075*stride),heading,0.12*stride),place.y)
        }
        let (left,yL)=plant(-1),(right,yR)=plant(1)
        let mid=v3((xz(left.p)+xz(right.p))*0.5+V2(0.070,0.013)*strength,(yL+yR)*0.5)
        let pelvis=Basis(mid,yaw)
        func drop(_ foot:Basis,_ side:Float)->Float {
            let hip=pelvis.at(V3(side*0.0988,0.91,0)*scale)
            let ankle=foot.p+foot.y*(0.13*scale)
            let reach:Float=0.779*scale
            let lengthXZ=distance(xz(hip),xz(ankle))
            return hip.y-ankle.y-sqrt(max(0.04,sq(reach)-sq(lengthXZ)))
        }
        let breath=sin(t*2.7)*0.003
        let crouch=max(0.024+strength*0.220,drop(left,-1)+0.006,drop(right,1)+0.006)
        let root=Basis(mid+up*(breath-crouch),yaw)
        let combLean=ease(5.86,6.38,t)*(1-ease(8.43,8.91,t))
        let lean=0.080+0.53*strength+0.26*combLean
        let torso=root.moved(torsoPivot*scale,0,-lean,0.074*strength+0.012*sin(t*1.95))
        return Stance(root:root,chest:torso,left:left,right:right)
    }

    private static func ladyFeet(_ floor:Float)->Basis {
        Basis(v3(PipCar.ladyMark,floor),pi-0.12)
    }
    private static func figure(_ t:Float,_ state:Lady,_ floor:Float,_ place:Float?)->(pose:PipLady.Pose?,base:Basis?,door:Float?) {
        let stand=place.flatMap{$0.isFinite ? $0:nil} ?? floor
        let upright=ladyFeet(stand)
        let placed=upright.moved(V3(0,0.047,0))
        let tipped=(1-ease(3.28,3.65,t))*ease(2.93,3.30,t)
        let standing=PipLady.upright(placed.moved(V3(0,0.022*tipped,0),0,-0.15*tipped,0.12*tipped))
        switch state {
        case .taken:return (nil,nil,nil)
        case .standing:return (standing,upright,nil)
        case let .seated(originalDoor,tuck):
            let first=originalDoor.isFinite ? clamp(originalDoor,0,PipCar.wideDoor):0
            let open=mix(first,PipCar.wideDoor,ease(1.23,1.66,t))
            let close=ease(3.13,3.97,t)
            let door=mix(open,1.10,close)
            let untuck=ease(1.48,1.92,t)
            let withdraw=ease(1.89,2.94,t)
            let baseMix=ease(1.92,2.65,t)
            let oldBase=PipCar.landedBase(ground:floor)
            let base=blend(oldBase,upright,baseMix)
            if t<1.91 {
                return (PipLady.seat(tuck:mix(clamp(tuck.isFinite ? tuck:1,0,1),0,untuck)),base,door)
            }
            if t<2.94 {
                let initial=placed.moved(V3(0,0.024*sin(pi*withdraw),0))
                let phase=mix(PipCar.caughtAt,PipCar.boltAt,withdraw)
                return (PipLady.fall(phase,from:initial),base,door)
            }
            return (standing,base,door)
        }
    }

    private static func draining(_ t:Float,_ state:Lady)->Bool {
        if case .taken=state {return false}
        return (3.14...3.60).contains(t)
    }

    private static func lookAt(_ torso:Basis,_ target:V3,_ t:Float,offer:Basis?)->Basis {
        let h=torso.at((neckPivot-torsoPivot)*scale)
        let y=angle(yawOf(xz((offer?.p ?? target)-h))-yawOf(xz(torso.z)))
        let d=(offer?.p ?? target)-h
        let pitch=atan2(d.y,max(0.20,length(xz(d))))
        return torso.moved((neckPivot-torsoPivot)*scale,clamp(y,-0.80,0.80),clamp(pitch,-0.37,0.30),0.024*sin(t*2.6))
    }

    private struct Gloves {
        let left,right:Wrist
        let gloveL,gloveR:Basis?
        let bareL,bareR:Bool
    }
    private static func gloves(_ t:Float,_ frame:Basis,_ restL:Wrist,_ restR:Wrist)->Gloves {
        var left=restL,right=restR
        var gL:Basis?,gR:Basis?
        let palms=frame.moved(.zero,0,1.36,-0.28)
        let leftUp=ease(0.02,0.18,t)*(1-ease(0.86,1.05,t))
        let rightUp=ease(0.01,0.20,t)*(1-ease(0.93,1.08,t))
        let l=frame.at(V3(-0.088,1.133,0.241)*scale)
        let r=frame.at(V3(0.074,1.088,0.245)*scale)
        left=blend(left,at(l,.open,pad(-1),palms),leftUp)
        right=blend(right,at(r,.gripping,pinch(1),palms),rightUp)
        let stripL=ease(0.18,0.45,t)
        let stripR=ease(0.47,0.74,t)
        if t<0.45 {
            let start=left.frame.moved(V3(0,-0.163,0.016)*(stripL*scale))
            let cuff=start.at(V3(0,0.053,0)*scale)
            right=blend(right,at(cuff,.gripping,pinch(1),palms),ease(0.095,0.18,t))
            gL=start
        } else if t<1.05 {gL=right.frame.moved(V3(-0.017,-0.132,0.10)*scale,0,0.24,0.28)}
        if t>=0.44,t<0.78 {
            let start=right.frame.moved(V3(0,-0.164,0.018)*(stripR*scale))
            let cuff=start.at(V3(0,0.054,0)*scale)
            left=blend(left,at(cuff,.gripping,pinch(-1),palms),ease(0.44,0.51,t))
            gR=start
        } else if t<0.44 {gR=right.frame}
        else if t<1.05 {gR=left.frame.moved(V3(0.021,-0.118,0.085)*scale,0,0.42,-0.24)}
        let tuck=ease(0.90,1.05,t)
        let outer=frame.moved(V3(-0.186,0.858,0.08)*scale,0,0.14)
        gL=gL.map{blend($0,outer,tuck)}
        gR=gR.map{blend($0,outer.moved(V3(-0.02,0,0)),tuck)}
        return Gloves(left:left,right:right,gloveL:gL,gloveR:gR,bareL:t>=0.27,bareR:t>=0.55)
    }

    private struct Tidy {
        let left,right:Wrist
        let weight:Float
        let touch:Touch
        let point:V3?
        let hanky:Basis?
    }
    private static func toward(_ target:V3,_ torso:Basis,_ side:Float,_ hand:Hand,_ anchor:V3)->Wrist {
        let shoulder=torso.at((V3(0.24944*side,1.39,0)-torsoPivot)*scale)
        let y=unit(shoulder-target)
        let front=abs(dot(y,torso.z))>0.93 ? torso.x*side:torso.z
        let x=unit(cross(y,front)),z=cross(x,y)
        return at(target,hand,anchor,Basis(p:.zero,x:x,y:y,z:z))
    }

    private static func tidy(_ t:Float,_ state:Lady,_ lady:PipLady.Pose,_ frame:Basis,
                             _ torso:Basis,_ door:Float?)->Tidy {
        let chest=lady.chest
        let close=chest.at(V3(0.176,0.263,0.084))
        let steady=chest.at(V3(0.179,0.410,0.074))
        let brim=chest.at(V3(0.143,0.443,0.077))
        let activeWipe=(3.90...4.64).contains(t)
        let clothWeight=ease(3.43,3.79,t)*(1-ease(4.64,4.99,t))
        let point=chest.at(V3(mix(0.058,0.079,ease(4.23,4.62,t)),
                             0.611-0.063*ease(3.90,4.64,t),mix(0.064,0.044,ease(4.25,4.58,t))))
        let clothAxis=Basis(p:point,x:chest.x,y:chest.y,z:chest.z)
        let clothPocket=frame.moved(V3(0.162,0.920,0.112)*scale,0,0.15,0.43)
        let cloth=blend(clothPocket,clothAxis,clothWeight)
        let wipe=toward(cloth.at(V3(0.024,-0.019,0.038)),torso,1,.gripping,pinch(1))
        let bare=ease(4.71,4.94,t)*(1-ease(5.39,5.53,t))
        let mouth=torso.at((V3(0.016,1.590,0.108)-torsoPivot)*scale)
        let dab=chest.at(V3(0.076,0.563+0.027*ease(5.18,5.38,t),0.045))
        let lick=lerp(mouth,dab,ease(5.03,5.25,t))
        let thumbWrist=toward(lick,torso,1,.thumb,thumb(1))
        let stand=ease(2.67,3.12,t)
        let support=toward(lerp(close,brim,stand),torso,-1,.open,pad(-1))
        var baseL=support,baseR=toward(steady,torso,1,.open,pad(1))
        var weight=ease(2.50,3.09,t)
        if let door {
            let edge=PipCar.leftDoor(.identity,door).at(V3(-0.874,0.815,-0.390))
            let doorPull=edge-V3(0,0,0.105*ease(0.46,1.04,door))
            func shin(_ side:Float,_ u:Float)->V3 {
                let hip=lady.hips.at(V3(side*PipLady.legWidth,0,0))
                let foot=side<0 ? lady.left:lady.right
                let knee=Reach(hip,foot.p,lady.kneeBias+lady.hips.x*side*0.22,
                               PipLady.thighLength,PipLady.shinLength,foot.frame.z).lower.p
                return lerp(knee,foot.p,u)+V3(-0.045,0.046,-0.042)
            }
            let calf=shin(-1,0.53),farCalf=shin(1,0.33)
            let high=chest.at(V3(chest.x.x>0 ? -0.168:0.168,0.147,0.063))
            let take=ease(1.58,1.94,t)
            let rotate=ease(2.06,2.30,t)
            let lift=ease(2.48,2.78,t)
            let gripL=lerp(lerp(calf,farCalf,rotate),high,lift)
            let gripR=lerp(lerp(shin(-1,0.18),shin(1,0.13),rotate),
                           chest.at(V3(chest.x.x>0 ? -0.151:0.151,0.265,0.055)),lift)
            let holdingL=toward(lerp(doorPull,gripL,take),torso,-1,.gripping,pinch(-1))
            let holdingR=toward(gripR,torso,1,.gripping,pinch(1))
            let lap=frame.at(V3(0.184,0.856,0.126)*scale)
            let rest=toward(lap,torso,1,.resting,pad(1))
            // Release the trailing edge as the leaf swings forward. The
            // other hand keeps the weight until the higher grip comes up.
            let leftSocket=torso.at((V3(-0.24944,1.39,0)-torsoPivot)*scale)
            let disengage=ease(0.407,0.467,distance(holdingL.frame.p,leftSocket))
            let ready=frame.at(V3(-0.176,0.984,0.166)*scale)
            let guide=toward(ready,torso,-1,.open,pad(-1))
            let left=blend(holdingL,guide,disengage)
            baseL=blend(left,support,ease(2.79,3.02,t))
            baseR=blend(blend(rest,holdingR,ease(1.70,2.02,t)),baseR,ease(2.70,3.02,t))
            weight=ease(1.03,1.45,t)
        }
        let right=blend(blend(baseR,wipe,clothWeight),thumbWrist,bare)
        weight*=1-ease(5.33,5.55,t)
        let thumbActive=(5.25...5.39).contains(t)
        return Tidy(left:baseL,right:right,weight:weight,touch:activeWipe ? .wipe:thumbActive ? .thumb:.none,
                    point:activeWipe ? point:thumbActive ? dab:nil,hanky:clothWeight>0.025 ? cloth:nil)
    }

    private struct Stroke {
        let model:Basis, wrist:Wrist
        let touch:Touch
        let weight:Float
        let point:V3
    }
    private static func fit(_ head:Head,_ ground:Float)->Float? {
        guard head.valid,head.still.isFinite,head.still>=0.72 else {return nil}
        let work=V3(-1.755,ground+1.17,-0.865)
        let aim=head.frame.p-work
        let flank=dot(head.frame.x,aim)
        guard length(xz(aim))>=0.29,length(xz(aim))<=0.93,abs(flank)>0.17,
              head.frame.p.y-ground>1.36,head.frame.p.y-ground<1.68 else {return nil}
        let side:Float=flank>0 ? -1:1
        let stance=acting(6.8,.standing,ground)
        let shoulder=stance.chest.at((V3(0.24944,1.39,0)-torsoPivot)*scale)+up*0.041
        let check=[firstStroke.lowerBound,firstStroke.upperBound,secondStroke.lowerBound,secondStroke.upperBound,34.23]
        guard check.allSatisfy({distance(shoulder,stroke($0,head,side).wrist.frame.p)<0.462}) else {return nil}
        return side
    }

    private static func weightAt(_ time:Float,_ range:ClosedRange<Float>)->Float {
        ease(range.lowerBound-0.22,range.lowerBound,time)*(1-ease(range.upperBound,range.upperBound+0.20,time))
    }

    private static func stroke(_ time:Float,_ head:Head,_ side:Float)->Stroke {
        let isFirst=time<33.12
        let range=isFirst ? firstStroke:secondStroke
        let u=ease(range.lowerBound,range.upperBound,time)
        let active=range.contains(time)
        let patting=(34.01...34.55).contains(time)
        let close=ease(34.02,34.13,time)*(1-ease(34.43,34.55,time))
        let weight=weightAt(time,range)
        let azimuth=side*mix(isFirst ? 1.24:1.49,isFirst ? 1.54:1.88,u)
        let height=mix(isFirst ? 0.73:0.75,isFirst ? 0.17:0.10,u)
        let hair=Self.hair(azimuth,height,pressed:isFirst ? 0.91:0.45)
        let outward=unit(head.frame.rotate(V3(sin(azimuth),0.20,cos(azimuth))))
        let toothAt=head.frame.at(hair*head.scale)+outward*((1-weight)*0.048+0.0018)
        let x = -unit(head.frame.rotate(V3(sin(azimuth),0.52,cos(azimuth))))
        let along=unit(cross(x,head.frame.y))
        let upward=unit(head.frame.y-x*dot(head.frame.y,x))
        let y=unit(along-upward*0.19)
        let z=cross(x,y)
        let face=Basis(p:toothAt,x:x,y:y,z:z)
        let model=face.moved(-tooth)

        if patting {
            let q=head.frame.at(Self.hair(side*1.63,0.67,pressed:0.04)*head.scale)
            let n=unit(head.frame.rotate(V3(side,0.45,-0.05)))
            let fingers=unit(head.frame.y-n*dot(head.frame.y,n))
            let wrist=Basis(p:q,x:cross(fingers,n),y:-fingers,z:-n)
            let padAt=q+n*(0.008+0.043*(1-close))
            return Stroke(model:model,wrist:at(padAt,.open,pad(1),wrist),
                          touch:pat.contains(time) ? .pat:.none,weight:close,point:q)
        }
        return Stroke(model:model,wrist:combWrist(model),touch:active ? (isFirst ? .first:.second):.none,
                      weight:weight,point:toothAt)
    }

    private struct CombTask {
        let model:Basis
        let wrist:Wrist
        let hold:Float
    }
    private static func combWrist(_ model:Basis)->Wrist {
        let axes=Basis(p:.zero,x:model.x,y:model.z,z:-model.y)
        return at(model.at(combPinch),.gripping,pinch(1),axes)
    }
    private static func combTask(time:Float,pocket:Basis,frame:Basis,hair:Stroke?,bind:Float)->CombTask {
        let t=time-begins
        let tug=ease(5.59,5.93,t)
        let check=ease(5.91,6.19,t)
        let returnAt=mix(6.34,7.84,bind)
        let align=ease(returnAt,returnAt+0.16,t)
        let tuck=ease(returnAt+0.12,returnAt+0.26,t)
        let clear=pocket.moved(V3(0,0.087*tug*(1-tuck),0))
        let look=frame.moved(V3(0.105,1.29,0.294)*scale,0.89,0.61,0.43)
        let examine=blend(clear,look,check*(1-align))
        let brushing=hair?.touch == .pat ? 0:(hair?.weight ?? 0)*bind
        let act=hair.map{blend(examine,$0.model,brushing)} ?? examine
        let model=blend(act,pocket,tuck)
        let hold=ease(5.38,5.64,t)*(1-ease(returnAt+0.23,returnAt+0.33,t))
        return CombTask(model:model,wrist:combWrist(model),hold:hold)
    }

    private static func offerPose(_ t:Float,_ frame:Basis,jo:Head?,owner:Print)->Basis? {
        guard owner == .loveday, (9.00...12.25).contains(t) else {return nil}
        let drawer=frame.moved(beltPrint*scale,0,-1.19,0.04)
        let chin=jo?.frame.p ?? frame.at(V3(0.05,1.57,0.85))
        let toward=unit(xz(chin-frame.p))
        let defaultDir=unit(xz(frame.z))
        let inFront=dot(toward,defaultDir)>0.42 && distance(xz(chin),xz(frame.p))<3
        let f=inFront ? toward:defaultDir
        let table=v3(xz(frame.p)+f*0.433,frame.p.y+1.066)
        let display=Basis(table,yawOf(f),-0.57,-0.11)
        let raise=ease(9.04,9.63,t)*(1-ease(11.80,12.25,t))
        return blend(drawer,display,raise)
    }

    static func blend(_ a:Basis,_ b:Basis,_ u:Float)->Basis {
        if u<=0 {return a}
        if u>=1 {return b}
        let qa=simd_quatf(simd_float3x3(a.x,a.y,a.z))
        let qb=simd_quatf(simd_float3x3(b.x,b.y,b.z))
        let q=simd_float3x3(simd_slerp(qa,qb,u)).columns
        return Basis(p:lerp(a.p,b.p,u),x:q.0,y:q.1,z:q.2)
    }
    private static func at(_ p:V3,_ hand:Hand,_ anchor:V3,_ axis:Basis)->Wrist {
        Wrist(Basis(p:p-axis.rotate(anchor*scale),x:axis.x,y:axis.y,z:axis.z),hand,anchor)
    }
    private static func blend(_ a:Wrist,_ b:Wrist,_ u:Float)->Wrist {
        Wrist(blend(a.frame,b.frame,u),u>0.5 ? b.hand:a.hand,lerp(a.anchor,b.anchor,u))
    }
}

private extension PipComb.Wrist {
    init(_ frame:Basis,_ hand:PipComb.Hand,_ anchor:V3) {
        self.init(frame:frame,hand:hand,anchor:anchor)
    }
}
