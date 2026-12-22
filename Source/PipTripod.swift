import Foundation
import simd

/// The interval between the ladder and Loveday's return to the Midge.
/// All input times are seconds relative to the first flash.
enum PipTripod {
    static let from=Float(2)+PipLadder.descentHandoff
    static let arrive:Float=10.86
    static let canDown:Float=12.29
    static let atRollers:Float=13.67
    static let packed:Float=21.37
    static let finish:Float=25.96
    static let cameraMark=V2(-8.75,22.60)
    static let lensYaw:Float=2.86
    static let giftMark=V3(-2.31,0,-0.94)
    static let canMark=V2(-9.36,23.25)
    static let tiltPin=V3(0,0.975,-0.016)
    static let plateCentre=V3(0,1.0225,-0.014)
    static let lens=V3(0,1.10,0.0965)
    static let paperSize=V2(0.088,0.107)

    static let savedLadder=PipLadder.sample(clock:PipLadder.descentHandoff+0.002,climbAt:0)

    struct Layout {
        let ladder,midge,camera,canRest,finishMark:Basis
        let approach,around,back:Path
        let height:(V2)->Float
        let first,gather,work:Basis
        init(ladder:Basis,midge:Basis,camera:Basis,height:@escaping (V2)->Float) {
            self.ladder=ladder;self.midge=midge;self.camera=camera;self.height=height
            func floor(_ point:V3,_ yaw:Float)->Basis {
                let p=xz(point)
                return Basis(v3(p,height(p)),yaw)
            }
            let p=PipLadder.handoff(ladder)
            first=Basis(p.p,p.yaw)
            let rest=floor(v3(canMark),-0.30)
            canRest=rest.moved(V3(0,0.004,0))
            let staging=floor(camera.at(V3(0.78,0,-0.38)),-0.18)
            gather=staging
            let station=floor(camera.at(V3(0.49,0,0.29)),yawOf(xz(camera.x))+pi)
            work=station
            let end=floor(midge.at(Self.giftLocal),yawOf(xz(midge.z))+1.28)
            finishMark=end
            let west=midge.at(V3(-2.33,0,-1.30))
            let midpoint=midge.at(V3(-2.98,0,3.76))
            approach=Path([first.p,west,midpoint,staging.p],height:height)
            around=Path([staging.p,camera.at(V3(0.69,0,-0.045)),station.p],height:height)
            back=Path([station.p,midpoint,midge.at(V3(-2.42,0,1.02)),end.p],height:height)
        }
        private static let giftLocal=PipTripod.giftMark
    }

    struct Look {
        let target:V3
        let begins,ends:Float
        func weight(at f:Float)->Float {
            guard ends>begins else {return 0}
            return ease(begins,begins+0.26,f)*(1-ease(ends-0.38,ends,f))
        }
    }
    struct Gaze {let target:V3;let weight:Float}
    enum Beat {case approach,can,rollers,compare,pencil,stow,returning,ready}
    struct Paper {
        let number:Int
        /// The picture side faces +Z and the top of the picture is +Y.
        let face:Basis
        let exposed,writing:Float
        let backwards:Bool
        var back:Basis {face.moved(V3(0,0,-0.001),pi)}
    }
    struct Camera {
        let stand,head:Basis
        let reduced:Float
        let lit:Float
        var lensPoint:V3 {head.at(lens)}
    }
    struct Sample {
        let f:Float
        let beat:Beat
        let root:Basis
        let actor:PipLadder.Actor
        let camera:Camera
        let can:Basis
        let pencil:Basis?
        let papers:[Paper]
        let joLook:Gaze?
        let joPrint:Paper?
        let footfalls:Int
        var ready:Bool {beat == .ready}
    }

    struct Path {
        struct Node {let p:V2,s,y:Float}
        let nodes:[Node]
        var length:Float {nodes.last!.s}
        let height:(V2)->Float
        init(_ points:[V3],height:@escaping (V2)->Float) {
            let knots=points.map(xz)
            var nodes=[Node(p:knots[0],s:0,y:height(knots[0]))]
            let tangent=knots.indices.map { i in
                if i==0 {return (knots[1]-knots[0])*0.72}
                if i==knots.count-1 {return (knots[i]-knots[i-1])*0.72}
                return (knots[i+1]-knots[i-1])*0.44
            }
            for i in 0..<(knots.count-1) {
                for j in 1...18 {
                    let t=Float(j)/18,t2=t*t,t3=t2*t
                    let a=knots[i]*(2*t3-3*t2+1)+tangent[i]*(t3-2*t2+t)
                    let b=knots[i+1]*(-2*t3+3*t2)+tangent[i+1]*(t3-t2)
                    let next=a+b,prior=nodes.last!
                    nodes.append(Node(p:next,s:prior.s+distance(prior.p,next),y:height(next)))
                }
            }
            self.nodes=nodes;self.height=height
        }
        func at(_ s:Float)->Basis {
            let d=clamp(s,0,length)
            var low=0,high=nodes.count-1
            while high-low>1 {
                let middle=(low+high)/2
                if nodes[middle].s<d {low=middle} else {high=middle}
            }
            let a=nodes[low],b=nodes[high]
            let u=sat((d-a.s)/max(0.001,b.s-a.s))
            let p=lerp(a.p,b.p,u)
            let prev=nodes[max(0,low-1)],next=nodes[min(nodes.count-1,high+1)]
            let yaw=yawOf(lerp(b.p-prev.p,next.p-a.p,u))
            // The hips travel over the 54 mm edge on a continuous grade.
            // Planted toes still query the exact paving below their soles.
            return Basis(v3(p,mix(a.y,b.y,u)),yaw)
        }
    }

    private struct Boots {
        let left,right:PipLadder.Foot
        let count:Int
        let bounce:Float
    }
    private static func stance(_ root:Basis,_ side:Float,_ planted:Bool=true)->PipLadder.Foot {
        PipLadder.Foot(sole:root.moved(V3(side*0.099,0,-side*0.052),side*0.18),planted:planted,tread:0)
    }
    private static func map(_ f:PipLadder.Foot,_ shell:Basis)->PipLadder.Foot {
        PipLadder.Foot(sole:shell.applied(to:f.sole),planted:f.planted,tread:f.tread)
    }
    private static func route(_ path:Path,_ f:Float,_ a:Float,_ b:Float,_ start:Basis,_ end:Basis,
                              stepSize:Float,_ first:(PipLadder.Foot,PipLadder.Foot)?=nil)->(Basis,Boots) {
        let u=sat((f-a)/(b-a))
        if u==0 {
            return (start,Boots(left:first?.0 ?? stance(start,-1),right:first?.1 ?? stance(start,1),count:0,bounce:0))
        }
        // Linear at walking pace, with soft acceleration and braking at each end.
        let margin:Float=0.065
        let d:Float
        if u<margin {d=u*u/(2*margin)}
        else if u>1-margin {d=1-margin-sq(1-u)/(2*margin)}
        else {d=u-margin*0.5}
        let s=path.length*d/(1-margin)
        let base=path.at(s)
        let pivotA=ease(0,0.83,s),pivotB=ease(path.length-0.56,path.length,s)
        let routeYaw=yawOf(xz(base.z))
        let enters=yawOf(xz(start.z)),leaves=yawOf(xz(end.z))
        let angleOn=enters+angle(routeYaw-enters)*pivotA
        let root=Basis(base.p,angleOn+angle(leaves-angleOn)*pivotB)
        let lead=min(0.29,path.length*0.24),finish=min(0.26,path.length*0.23)
        let ordinary=max(1,Int(ceil((path.length-lead-finish)/stepSize)))
        let span=(path.length-lead-finish)/Float(ordinary)
        let n=ordinary+2
        if u==1 {return (end,Boots(left:stance(end,-1),right:stance(end,1),count:n,bounce:0))}
        let slot:Float
        if s<lead {slot=s/lead}
        else if s>=path.length-finish {slot=Float(n-1)+(s-(path.length-finish))/finish}
        else {slot=1+(s-lead)/span}
        let nth=min(n,Int(floor(slot+0.000001)))
        let fraction=sat(slot-Float(nth))
        let onLeft=nth.isMultiple(of:2)
        func placed(_ side:Float,_ k:Int)->PipLadder.Foot {
            if k<0 {return side<0 ? first?.0 ?? stance(start,side):first?.1 ?? stance(start,side)}
            if k>=n-2 {return stance(end,side)}
            let at=path.at(lead+(Float(k)+0.43)*span)
            let foot=stance(at,side)
            return PipLadder.Foot(sole:Basis(v3(xz(foot.sole.p),path.height(xz(foot.sole.p))),yawOf(xz(foot.sole.z))),
                                  planted:true,tread:0)
        }
        if nth==n {return (root,Boots(left:stance(end,-1),right:stance(end,1),count:n,bounce:0))}
        func foot(_ side:Float,_ moving:Bool)->PipLadder.Foot {
            guard moving else {return placed(side,nth-1)}
            let from=placed(side,nth-2),to=placed(side,nth)
            if fraction<=0 {return from}
            let t=ease(0,1,fraction),swing=sin(pi*t)
            var rest=PipLadder.blend(from.sole,to.sole,t)
            let floor=path.height(xz(rest.p))
            let stepUp=abs(from.sole.p.y-to.sole.p.y)
            let lift=0.077+0.037*ease(0.022,0.055,stepUp)
            rest.p.y=max(floor,rest.p.y)+lift*swing
            rest=rest.moved(.zero,0,0.135*sin(tau*t)*swing)
            return PipLadder.Foot(sole:rest,planted:false,tread:-1)
        }
        return (root,Boots(left:foot(-1,onLeft),right:foot(1,!onLeft),count:nth,bounce:sin(pi*fraction)))
    }

    private static func printSlide(_ camera:Camera,_ out:Float)->Basis {
        let native=Basis(p:plateCentre+V3(0,0,out),x:V3(-1,0,0),y:V3(0,0,1),z:up)
        return camera.head.applied(to:native)
    }
    private static func cameraPose(_ f:Float,_ layout:Layout)->Camera {
        let compact=ease(20.24,packed,f)
        let nod = mix(-0.039,0.082,ease(1.57,1.70,f)) - 0.11*ease(19.98,21.05,f)
        let housing=layout.camera.moved(tiltPin-up*(0.296*compact),0,nod).moved(-tiltPin)
        return Camera(stand:layout.camera,head:housing,reduced:compact,lit:1-ease(13.78,14.10,f))
    }

    static func sample(_ age:Float,layout l:Layout,look:Look?=nil)->Sample {
        let f=age.isFinite ? clamp(age,-120,120):0
        let gaze=look.flatMap { cue -> Gaze? in
            guard cue.target.x.isFinite,cue.target.y.isFinite,cue.target.z.isFinite else {return nil}
            let weight=cue.weight(at:f)
            return weight>0 ? Gaze(target:cue.target,weight:weight):nil
        }
        let lookWeight=gaze?.weight ?? 0
        let camera=cameraPose(f,l)
        let original=savedLadder.actor
        let startBoots=(map(original.left,l.ladder),map(original.right,l.ladder))
        let planned=route(l.approach,f,from,arrive,l.first,l.gather,stepSize:0.67,startBoots)
        let side=route(l.around,f,canDown,atRollers,l.gather,l.work,stepSize:0.26)
        let home=route(l.back,f,packed,finish,l.work,l.finishMark,stepSize:0.56)
        let root:Basis,boots:Boots,beat:Beat
        if f<arrive {(root,boots)=planned;beat = .approach}
        else if f<canDown {(root,boots)=planned;beat = .can}
        else if f<16.03 {(root,boots)=side;beat = .rollers}
        else if f<18.12 {(root,boots)=side;beat = .compare}
        else if f<20.22 {(root,boots)=side;beat = .pencil}
        else if f<packed {(root,boots)=side;beat = .stow}
        else {(root,boots)=home;beat = f<finish ? .returning:.ready}

        let seam=ease(from,from+0.34,f)
        let crouch=ease(arrive,11.70,f)*(1-ease(11.81,canDown,f))
        let fold=ease(20.05,20.58,f)*(1-ease(20.99,packed,f))
        let work=ease(atRollers,14.17,f)*(1-ease(15.84,16.03,f))
        let knee=max(crouch,fold)
        let shift=unit(xz(l.canRest.p-root.p))
        let hipWorld=root.at(V3(0,0.797-0.33*knee-0.052*work-0.022*boots.bounce,-0.052*knee)) + v3(shift*(0.045*crouch))
        var pelvis=PipLadder.blend(l.ladder.applied(to:original.hips),Basis(hipWorld,yawOf(xz(root.z))),seam)
        let lengthLimit:Float=0.686
        for _ in 0..<4 {
            for (i,boot) in [(-1 as Float,boots.left),(1,boots.right)] {
                let limb=pelvis.at(V3(i*0.0988*PipLadder.figureScale,0,0))-boot.ankle.p
                pelvis.p-=unit(limb)*max(0,length(limb)-lengthLimit)*seam
            }
        }
        let turnToTow=gaze.map {clamp(angle(yawOf(xz($0.target-pelvis.p))-yawOf(xz(pelvis.z))),-0.53,0.53)} ?? 0
        let swivel=0.22*work+0.32*fold+turnToTow*lookWeight*(1-0.68*knee)
        let forward = -0.058-0.53*knee-0.27*work
        var torso=PipLadder.blend(l.ladder.applied(to:original.chest),pelvis.moved(.zero,swivel,forward,-0.035*knee),seam)
        torso.p=pelvis.p
        let skull=torso.at(V3(0,0.586,-0.005)*PipLadder.figureScale)
        let preview=ease(14.20,14.75,f)*(1-ease(19.88,20.24,f))
        let defaultYaw=yawOf(xz(torso.z))-0.09*preview
        let canYaw=yawOf(xz(l.canRest.p-skull))
        let targetYaw=gaze.map{yawOf(xz($0.target-skull))} ?? defaultYaw
        let yaw=defaultYaw+clamp(angle(canYaw-defaultYaw),-1.06,1.06)*crouch*(1-lookWeight) +
            clamp(angle(targetYaw-defaultYaw),-1.15,1.15)*lookWeight
        let neutralPitch=0.04-0.49*preview-0.41*knee-0.18*work
        let eyePitch=gaze.map {clamp(atan2($0.target.y-skull.y,length(xz($0.target-skull))),-0.55,0.39)} ?? neutralPitch
        let headNext=Basis(skull,yaw,mix(neutralPitch,eyePitch,lookWeight),0.018*preview)
        let head=PipLadder.blend(l.ladder.applied(to:original.head),headNext,seam)

        let handL=torso.moved(V3(-0.247,-0.155,0.075+0.045*boots.bounce),-0.11,0.04,-0.15)
        let handR=torso.moved(V3(0.225,-0.153,0.058-0.058*boots.bounce),0.08,0.02,0.18)
        let carry=torso.moved(V3(0.355,0.059,0.103),0.17,-0.036,0.125).moved(-PipLadder.topGrip)
        let canStart=l.ladder.applied(to:savedLadder.can)
        let current=PipLadder.blend(canStart,carry,seam)
        let setDown=ease(11.03,11.86,f)
        var can=PipLadder.blend(current,l.canRest,setDown)
        let outside=sin(pi*setDown)
        can.p+=torso.x*(0.145*outside)+up*(0.035*outside)
        let touching=f<11.90
        if touching && seam>0.999 {can=fitProp(can,grip:PipLadder.topGrip,side:1,chest:torso)}
        let takeCan=can.moved(PipLadder.topGrip,0.09,0,0.07)
        let sideGrip=ease(11.81,12.11,f)
        var left=handL,right=PipLadder.blend(takeCan,handR,sideGrip)
        let releaseArc=sin(pi*sideGrip)
        right.p+=(up*0.130+torso.x*0.028)*releaseArc
        let reachOne=ease(13.82,14.38,f),reachTwo=ease(14.72,15.39,f)
        let makeStack=ease(17.75,18.11,f),store=ease(19.68,20.21,f)
        let stroll=ease(21.39,21.97,f)
        let studyLeft=torso.moved(V3(-0.120,0.233,0.302),pi-0.21,1.02,0.13)
        let studyRight=torso.moved(V3(0.102,0.232,0.294),pi+0.22,1.04,-0.14)
        let closeRight=torso.moved(V3(-0.028,0.213,0.278),pi+0.13,1.00,-0.13)
        let writing=torso.moved(V3(-0.066,0.225,0.281),0.21,-1.035,-0.12)
        let tucked=torso.moved(V3(-0.105,0.288,0.096),0.05,-0.19,-0.19)
        let takeHome=torso.moved(V3(-0.206,0.039,0.156),-0.13,0.36,-0.20)
        let firstEject=0.092*ease(0.73,1.595,f)+0.022*ease(14.16,14.42,f)
        let firstPivot=printSlide(camera,firstEject)
        let secondPivot=printSlide(camera,mix(-0.005,0.113,ease(14.58,15.40,f)))
        let one=PipLadder.blend(firstPivot,studyLeft,ease(14.38,15.12,f))
        let two=PipLadder.blend(secondPivot,studyRight,ease(15.40,16.00,f))
        let under=writing.moved(V3(0.004,-0.004,0.004))
        let stacked=PipLadder.blend(PipLadder.blend(one,under,makeStack),tucked,store)
        let turned=PipLadder.blend(PipLadder.blend(two,closeRight,makeStack),writing,ease(18.04,18.33,f))
        let ready=torso.moved(V3(-0.155,0.211,0.314),0.13,0.22,-0.13)
        let keep=PipLadder.blend(turned,PipLadder.blend(takeHome,ready,ease(25.57,finish,f)),stroll)
        let first=fitPaper(stacked,grip:V3(-0.043,0.039,0),side:-1,chest:torso,when:ease(14.30,14.55,f)*(1-store))
        let sideOfPaper:Float=f<18.16 ? 1:-1
        let second=fitPaper(keep,grip:V3(sideOfPaper*0.039,-0.022,0),side:sideOfPaper,chest:torso,
                            when:ease(15.21,15.55,f))
        var papers=[Paper]()
        if f<20.21 {papers.append(Paper(number:0,face:first,exposed:ease(13.19,17.57,f),writing:0,backwards:false))}
        let ink=ease(18.84,19.57,f)
        let card=Paper(number:1,face:second,exposed:ease(14.57,17.80,f),writing:ink,backwards:f>=18.25)
        if f>=14.58 {papers.append(card)}

        let keepOne=reachOne*(1-ease(18.08,18.29,f))
        let keepTwo=ease(18.07,18.32,f)
        let takeOne=pinch(first,V3(-0.043,0.039,0),-1)
        let takeTwo=pinch(second,V3(0.039,-0.022,0),1)
        let leftTwo=pinch(second,V3(-0.039,-0.019,0),-1)
        left=PipLadder.blend(left,takeOne,keepOne)
        left=PipLadder.blend(left,leftTwo,keepTwo)
        right=PipLadder.blend(right,takeTwo,reachTwo*(1-ease(17.90,18.16,f)))

        let pencilAge=ease(18.12,18.29,f)*(1-ease(19.64,19.94,f))
        let pencil:Basis?
        if pencilAge>0.001 {
            let lip=head.at(V3(0.013,-0.126,0.077))
            let line=sin(ink*pi*7)
            let point=card.back.at(V3(mix(-0.028,0.027,ink),-0.012+0.004*line,0.003))
            let direction = -card.back.z+card.back.x*0.72+card.back.y*0.37
            let tip=lerp(lip,point,ease(18.41,18.82,f))
            let z=unit(direction),x=unit(cross(up,z))
            let pen=Basis(p:tip,x:x,y:cross(z,x),z:z)
            let held=fitProp(pen,grip:V3(0,0,-0.032),side:1,chest:torso)
            pencil=held
            right=PipLadder.blend(right,held.moved(V3(0,0,-0.032),0,-0.58,0.23),pencilAge)
        } else {pencil=nil}
        let pack=ease(20.05,20.39,f)*(1-ease(21.04,packed,f))
        let knob=camera.head.at(V3(0.080,0.903,-0.202))
        right=PipLadder.blend(right,Basis(knob,yawOf(xz(torso.z)),-0.48,0.19),pack)
        left=PipLadder.blend(l.ladder.applied(to:original.takeL.handle),left,seam)
        right=PipLadder.blend(l.ladder.applied(to:original.takeR.handle),right,seam)
        let actor=PipLadder.Actor(hips:pelvis,chest:torso,head:head,left:boots.left,right:boots.right,
                                  takeL:hand(left,-1,chest:torso),takeR:hand(right,1,chest:torso),
                                  sleepEyes:Portrait.reg.blinking(f,7))
        let steps=planned.1.count+side.1.count+home.1.count
        return Sample(f:f,beat:beat,root:root,actor:actor,camera:camera,can:can,pencil:pencil,papers:papers,
                      joLook:gaze,joPrint:f>=finish ? card:nil,footfalls:steps)
    }

    private static func pinch(_ card:Basis,_ at:V3,_ side:Float)->Basis {
        let y=unit(card.x*side-card.y*0.50+card.z*0.12)
        let x=unit(cross(y,card.z))
        return Basis(p:card.at(at),x:x,y:y,z:cross(x,y))
    }
    private static func fitPaper(_ card:Basis,grip:V3,side:Float,chest:Basis,when:Float)->Basis {
        let mark=pinch(card,grip,side)
        let reached=hand(mark,side,chest:chest).handle
        var fitted=card
        fitted.p+=(reached.p-mark.p)*when
        return fitted
    }
    private static func hand(_ mark:Basis,_ side:Float,chest:Basis)->PipLadder.Hand {
        let reachable=fitProp(mark,grip:.zero,side:side,chest:chest)
        return PipLadder.Hand(handle:reachable,hold:.easy,side:side)
    }
    private static func fitProp(_ props:Basis,grip:V3,side:Float,chest:Basis,when:Float=1)->Basis {
        let hand=PipLadder.Hand(handle:props.moved(grip),hold:.easy,side:side)
        let shoulder=chest.at(V3(side*0.24944,0.48,0)*PipLadder.figureScale)
        let v=hand.wrist-shoulder
        var result=props
        result.p-=unit(v)*(max(0,length(v)-PipLadder.armReach)*when)
        return result
    }
}
