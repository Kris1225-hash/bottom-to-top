import Foundation
import simd

/// The Watering Take. Every point is in metres relative to the foot of the
/// opened ladder. The director owns the clock, holds and post-step blocking.
enum PipLadder {
    static let bay=V2(-5.70,12.30)
    static let yaw:Float=0
    static let figureScale:Float=0.882
    static let pin=V3(0,1.455,-0.075)
    static let heelA=V3(-0.235,0,0.430)
    static let heelB=V3(0.222,0,-0.470)
    static let heelC=V3(0.234,0.017,0.425)
    static let heelD=V3(-0.222,0,-0.470)
    static let fulcrum=unit(heelB-heelA)
    static let fullRock=atan2(heelC.y,-cross(fulcrum,heelC-heelA).y)
    static let period:Float=2.68
    private static let motionEnd:Float=5.96
    private static let motionRate:Float=0.74
    static let descentHandoff:Float=motionEnd*motionRate
    static let walkMark=V3(-0.885,0,0.944)
    static let walkYaw:Float = -0.24
    static let rose=V3(0,0.3223,0.3824)
    static let roseAxis=unit(V3(0,0.500,0.866))
    static let radius:Float=0.037
    static let topGrip=V3(0,0.352,-0.025)
    static let rearGrip=V3(0,0.1835,-0.2070)
    static let rearAcross=unit(V3(0,0.8173,-0.5762))
    static let rearKnuckles=unit(V3(0,0.5762,0.8173))

    // The source hand and sleeve use walker0's pivots. The 24 mm handle
    // passes through the open space between her thumb and fingers.
    static let gripX:Float=0.266
    static let wristX:Float=0.28344
    static let wristHeight:Float=0.866
    static let wristDepth:Float=0.030
    static let wristFromGrip=V3(wristX-gripX,wristHeight-0.756,wristDepth-0.047)*figureScale
    static let armReach:Float=0.458

    enum Hold {case top,rear,rail,easy}
    struct Hand {
        var handle:Basis
        var hold:Hold
        var side:Float
        var wrist:V3 {
            handle.at(V3(side*wristFromGrip.x,wristFromGrip.y,wristFromGrip.z))
        }
    }
    struct Foot {
        /// At the footprint directly under ankle, not at the shoe pivot.
        var sole:Basis
        var planted:Bool
        var tread:Int
        var ankle:Basis {sole.moved(V3(0,0.13*figureScale,0))}
    }
    struct Actor {
        let hips,chest,head:Basis
        let left,right:Foot
        let takeL,takeR:Hand
        let sleepEyes:Bool
    }
    struct Sample {
        let clock:Float
        let ladder:Basis
        let can:Basis
        let actor:Actor
        let flow:Float
        let tapIndex:Int
        let footfalls:Int
        let shake:Float
        let handoff:Bool
        let elapsed:Float?
        var pouring:Bool {flow>0.001}
        func pour(shell:Basis)->PipRain.Pour? {
            guard pouring else {return nil}
            let vessel=shell.applied(to:can)
            return PipRain.Pour(centre:vessel.at(rose),normal:unit(vessel.rotate(roseAxis)),
                                radius:radius,flow:flow)
        }
    }
    struct BraceMarks {
        let feet,leftHand,rightHand:V3
        let yaw:Float
    }

    static func footing(height:(V2)->Float)->Basis {
        let x=dir(yaw+pi*0.5),z=dir(yaw)
        let scale:Float=0.49
        let tiltX=(height(bay+x*scale)-height(bay-x*scale))/(2*scale)
        let tiltZ=(height(bay+z*scale)-height(bay-z*scale))/(2*scale)
        let p=v3(bay,height(bay))
        let axisX=unit(v3(x,tiltX))
        let normal=unit(cross(v3(z,tiltZ),axisX))
        return Basis(p:p,x:axisX,y:normal,z:cross(axisX,normal))
    }

    static func braceMarks(_ shell:Basis)->BraceMarks {
        // Jo holds the prop from behind. The climbing side remains clear.
        let y:Float=1.08,z = -0.470+0.2715*y
        let x:Float=0.222-0.0495*y
        return BraceMarks(feet:shell.at(V3(0,0,-0.714)),
                          leftHand:shell.at(V3(-x,y,z-0.026)),rightHand:shell.at(V3(x,y,z-0.026)),
                          yaw:yawOf(xz(shell.z)))
    }

    static func handoff(_ shell:Basis)->(p:V3,yaw:Float) {
        (shell.at(walkMark),yawOf(xz(shell.z))+walkYaw)
    }

    static func rock(_ angle:Float)->Basis {
        let q=simd_quatf(angle:angle,axis:fulcrum)
        return Basis(p:heelA-q.act(heelA),x:q.act(V3(1,0,0)),y:q.act(up),z:q.act(V3(0,0,1)))
    }

    static func sample(clock:Float,climbAt:Float?=nil,supported:Float=0,pourUntil:Float?=nil)->Sample {
        let time=clock.isFinite ? clamp(clock,0,7200):0
        let start=climbAt.flatMap{$0.isFinite ? max(0,$0):nil}
        let descent=start.flatMap{time >= $0 ? time-$0:nil}
        let hold=supported.isFinite ? sat(supported):0
        let startSample=start ?? time
        let wave=(time.truncatingRemainder(dividingBy:period))*tau/period
        let settle=descent.map{1-ease(0,0.65,$0)} ?? 1
        let shake=(1-hold)*settle
        let swing=(0.5-0.5*cos(wave))*shake
        let ladder=rock(fullRock*swing)
        let cutoff=min(pourUntil.flatMap{$0.isFinite ? $0:nil} ?? .infinity,start ?? .infinity)
        let flow=1-ease(0,0.43,time-cutoff)
        let local=standing(min(time,startSample),pour:1-ease(0,0.43,min(time,startSample)-cutoff))
        let rig:Rig
        let steps:Int
        if let descent {
            let phase=descent/motionRate
            rig=climb(phase,from:local)
            steps=footCount(phase)
        } else {rig=local;steps=0}
        return Sample(clock:time,ladder:ladder,can:ladder.applied(to:rig.can),actor:rig.actor.on(ladder),
                      flow:flow,tapIndex:Int(floor(time*2/period+0.00001)),footfalls:steps,
                      shake:shake,handoff:(descent ?? 0)>=descentHandoff,elapsed:descent)
    }

    private struct Rig {
        let actor:Actor
        let can:Basis
    }

    private static func standing(_ t:Float,pour flow:Float)->Rig {
        let localTime=t.truncatingRemainder(dividingBy:period)
        let phase=localTime*tau/period
        let motion=sin(phase),bounce=1-cos(phase)
        let boots=standFeet()
        let base=V3(-0.051+0.036*motion,2.276+0.004*bounce,0.087-0.045*(1-flow))
        let pelvis=hips(base,0.18+0.085*motion,boots.0,boots.1)
        let torso=Basis(pelvis.p,0.34+0.12*motion,-0.66-0.07*motion+0.30*(1-flow),-0.08+0.039*motion)
        let face=Basis(torso.at(V3(0,0.586,-0.005)*figureScale),-0.12+0.19*motion,-0.15-0.09*motion,-0.032)
        let visible=Portrait.reg.blinking(t,16)
        let flick=ease(0.73,0.84,localTime)-ease(1.18,1.73,localTime)
        let rise=ease(0.65,0.76,localTime)-ease(1.17,1.58,localTime)
        let centre=V3(0.02+0.10*motion+0.09*(1-flow),2.60+0.026*bounce-0.17*(1-flow),
                      1.15+0.14*max(0,motion)+0.033*sin(2*phase)-0.19*(1-flow)+0.217*flick)
        let aim=unit(V3(-0.06,-0.12,0.99))
        let pitch=asin(aim.y)-asin(roseAxis.y)+0.11*motion+0.22*rise+0.66*(1-flow)
        let roll=0.058*motion
        let raw=Basis(centre,yawOf(xz(aim))+0.18*motion,pitch,roll).moved(-rose)
        let can=fitCan(raw,torso,hands:2)
        return Rig(actor:Actor(hips:pelvis,chest:torso,head:face,left:boots.0,right:boots.1,
                               takeL:bracingHand(can),takeR:rearHand(can),sleepEyes:visible),can:can)
    }

    private static func standFeet()->(Foot,Foot) {
        let a=Foot(sole:Basis(V3(-0.085,1.5006,-0.038),0.12),planted:true,tread:6)
        let b=Foot(sole:Basis(V3(0.086,1.5006,-0.041),0.22),planted:true,tread:6)
        return (a,b)
    }
    private static func bracingHand(_ can:Basis)->Hand {
        // The rear handle takes the weight. Her left glove steadies the
        // outside of the tank during the far, stretched-out throw.
        Hand(handle:can.moved(V3(-0.130,0.236,-0.082),0.20,0,0.25),hold:.easy,side:-1)
    }
    private static func carryHand(_ can:Basis)->Hand {
        Hand(handle:can.moved(topGrip,0.09,0,0.07),hold:.top,side:1)
    }
    private static func hips(_ p:V3,_ yaw:Float,_ left:Foot,_ right:Foot)->Basis {
        var frame=Basis(p,yaw)
        // The two shoe contacts determine how high her pelvis can reach.
        let length:Float=0.686
        for _ in 0..<6 {
            for (side,foot) in [(-1 as Float,left),(1,right)] {
                let start=frame.at(V3(0.0988*side*figureScale,0,0))
                let reach=start-foot.ankle.p
                let excess=simd_length(reach)-length
                if excess>0 {frame.p-=unit(reach)*excess}
            }
        }
        return frame
    }
    private static func rearHand(_ can:Basis)->Hand {
        let grip=Basis(p:rearGrip,x:V3(1,0,0),y:-rearKnuckles,z:rearAcross)
        return Hand(handle:can.applied(to:grip),hold:.rear,side:1)
    }
    private static func fitCan(_ raw:Basis,_ chest:Basis,hands:Int)->Basis {
        var can=raw
        for _ in 0..<6 {
            let take=[rearHand(can),bracingHand(can)]
            for q in take.prefix(hands) {
                let shoulder=chest.at(V3(q.side*0.24944,0.480,0)*figureScale)
                let v=q.wrist-shoulder
                let over=length(v)-armReach
                if over>0 {can.p-=unit(v)*over}
            }
        }
        return can
    }

    private struct Move {
        let start,end:Float
        let a,b:Foot
        let lift,out:Float
        func sample(_ time:Float)->Foot {
            let u=sat((time-start)/(end-start))
            let f=ease(0,1,u)
            let falling=b.sole.p.y<a.sole.p.y-0.12
            let fall=falling ? ease(0.31,0.95,u):f
            let bow=sin(pi*ease(0,1,u))
            var p=lerp(a.sole.p,b.sole.p,f)
            p.y=mix(a.sole.p.y,b.sole.p.y,fall)+lift*bow
            p.z+=out*bow
            let yaw=yawOf(xz(a.sole.z))
            let turn=angle(yawOf(xz(b.sole.z))-yaw)
            let pitch:Float=(falling ? 0.30*bow:0.12*sin(tau*f)*bow)
            return Foot(sole:Basis(p,yaw+turn*f,pitch),planted:false,tread:-1)
        }
    }
    private static let rightMoves:[Move]={
        let top=standFeet().1
        let shifted=Foot(sole:Basis(V3(0.074,1.5006,-0.072),1.10),planted:true,tread:6)
        return [
            Move(start:0.32,end:0.70,a:top,b:shifted,lift:0.075,out:0.028),
            Move(start:1.26,end:1.78,a:shifted,b:rung(5,1),lift:0.095,out:0.235),
            Move(start:2.38,end:2.92,a:rung(5,1),b:rung(3,1),lift:0.082,out:0.203),
            Move(start:3.46,end:4.04,a:rung(3,1),b:rung(1,1),lift:0.082,out:0.203),
            Move(start:4.63,end:5.15,a:rung(1,1),b:Foot(sole:Basis(V3(-0.437,0,0.732),-2.04),planted:true,tread:0),lift:0.075,out:0.11),
            Move(start:5.55,end:5.92,a:Foot(sole:Basis(V3(-0.437,0,0.732),-2.04),planted:true,tread:0),
                 b:Foot(sole:Basis(V3(-0.803,0,1.02),walkYaw),planted:true,tread:0),lift:0.048,out:0.031)
        ]
    }()
    private static let leftMoves:[Move]={
        let top=standFeet().0
        let crossed=Foot(sole:Basis(V3(0.076,1.5006,0.057),pi),planted:true,tread:6)
        return [
            Move(start:0.75,end:1.20,a:top,b:crossed,lift:0.109,out:0.015),
            Move(start:1.83,end:2.36,a:crossed,b:rung(4,-1),lift:0.082,out:0.203),
            Move(start:2.94,end:3.44,a:rung(4,-1),b:rung(2,-1),lift:0.082,out:0.203),
            Move(start:4.06,end:4.61,a:rung(2,-1),b:rung(0,-1),lift:0.078,out:0.195),
            Move(start:5.18,end:5.54,a:rung(0,-1),b:Foot(sole:Basis(V3(-0.982,0,0.861),-1.0),planted:true,tread:0),lift:0.066,out:0.035)
        ]
    }()

    static func rungCentre(_ y:Float)->V3 {
        V3(0,y,0.430-0.2792*y)
    }
    static func rungHeight(_ index:Int)->Float {
        index==6 ? 1.5006:index==0 ? 0:Float(index)*0.25+0.0030
    }
    private static func rung(_ index:Int,_ side:Float)->Foot {
        let y=rungHeight(index)
        let z=index==0 ? 0.564:rungCentre(y).z+0.105
        return Foot(sole:Basis(V3(-side*0.079,y,z),pi-side*0.066),planted:true,tread:index)
    }
    private static func foot(_ t:Float,_ moves:[Move])->Foot {
        if t<moves[0].start {return moves[0].a}
        for m in moves {
            if t<m.start {return m.a}
            if t<m.end {return m.sample(t)}
        }
        return moves.last!.b
    }
    private static func footCount(_ t:Float)->Int {
        rightMoves.count(where:{$0.end<=t})+leftMoves.count(where:{$0.end<=t})
    }

    private static func climb(_ t:Float,from initial:Rig)->Rig {
        if t<=0 {return initial}
        let start=initial.actor
        let left=foot(t,leftMoves),right=foot(t,rightMoves)
        let turn=ease(0.20,1.31,t),leave=ease(4.64,motionEnd,t)
        let stage=ease(0.43,1.68,t)
        let finish=ease(5.23,motionEnd,t)
        let facing=yawOf(xz(start.hips.z))+(pi-yawOf(xz(start.hips.z)))*turn+angle(walkYaw-pi)*leave
        let mean=(left.sole.p+right.sole.p)*0.5
        let low=min(left.sole.p.y,right.sole.p.y)
        let drop=V3(mean.x-0.031,low+mix(0.711,0.797,ease(4.51,5.44,t)),mean.z+0.252*(1-leave))
        let desired=lerp(lerp(start.hips.p,drop,stage),walkMark+up*(0.91*figureScale),finish)
        let platform=hips(desired,facing,left,right)
        let feet=platform.p
        let bend=mix(-0.32,-0.22,stage)*(1-leave)
        let upper=Basis(feet,facing+0.16*(1-stage),bend,-0.066*(1-leave))
        var chest=blend(start.chest,upper,ease(0,0.63,t))
        chest.p=feet
        let eye=chest.at(V3(0,0.586,-0.005)*figureScale)
        let head=Basis(lerp(start.head.p,eye,ease(0,0.46,t)),
                       facing-0.24*(1-stage)+0.16*leave,-0.16+0.43*stage-0.40*leave,0.027*(1-leave))
        let holdClear=ease(0.72,1.65,t)*(1-ease(4.80,5.72,t))
        let held=carryCan(platform,chest,holdClear)
        let tilt=ease(0.27,0.85,t)
        var raw=blend(initial.can,held,tilt)
        let around=sin(pi*tilt)
        raw.p+=platform.x*(0.245*around-0.034*sin(pi*ease(0.08,0.81,t)))
        raw.p+=platform.z*(0.140*around+0.225*sin(pi*ease(0.11,0.68,t)))
        let handSwap=ease(0.08,0.50,t)
        let swivel=ease(0.19,0.32,t)*(1-ease(0.58,0.78,t))
        raw=raw.moved(topGrip,0.76*swivel).moved(-topGrip)
        let arc=sin(pi*handSwap)
        let rear=rearHand(raw),top=carryHand(raw)
        var handle=blend(rear.handle,top.handle,handSwap)
        let lift:Float=0.143*arc
        handle.p+=raw.x*(0.119*arc)
        handle.p+=up*lift
        var handR=Hand(handle:handle,hold:handSwap>0.997 ? .top:.rear,side:1)
        let shoulder=chest.at(V3(0.24944,0.480,0)*figureScale)
        let d=handR.wrist-shoulder
        let trim=max(0,length(d)-armReach)
        var can=raw
        if trim>0 {
            let inward=unit(d)*trim
            can.p-=inward
            handR.handle.p-=inward
        }
        let leftStart=bracingHand(can)
        let brace=railHand(chest,leave)
        let getGrip=ease(0.24,0.71,t)
        let palm=blend(leftStart.handle,brace.handle,getGrip)
        var hand=Hand(handle:palm,hold:getGrip>=1 ? brace.hold:.easy,side:-1)
        let leftShoulder=chest.at(V3(-0.24944,0.480,0)*figureScale)
        let l=hand.wrist-leftShoulder
        if length(l)>armReach {hand.handle.p-=unit(l)*(length(l)-armReach)}
        return Rig(actor:Actor(hips:platform,chest:chest,head:head,left:left,right:right,
                               takeL:hand,takeR:handR,sleepEyes:Portrait.reg.blinking(t,7)),can:can)
    }

    private static func carryCan(_ hips:Basis,_ chest:Basis,_ clearance:Float)->Basis {
        let reach=hips.at(V3(0.360+0.218*clearance,0.073+0.179*clearance,0.167))
        let aim=yawOf(xz(chest.z))+0.23
        return Basis(reach,aim,-0.055,0.13).moved(-topGrip)
    }

    private static func railHand(_ chest:Basis,_ leave:Float)->Hand {
        let shoulder=chest.at(V3(-0.24944,0.480,0)*figureScale)
        let y=clamp(shoulder.y-0.145,0.69,1.39)
        let z=rungCentre(y).z+0.052
        let p=V3(0.265-0.0429*y,y,z)
        let rail=unit(V3(-0.0429,1,-0.2792))
        let handY=unit(V3(0,0,1)-rail*rail.z)
        let grip=Basis(p:p,x:cross(handY,rail),y:handY,z:rail)
        let loose=chest.moved(V3(-0.275,-0.072,0.121),-0.10,-0.24,-0.09)
        let railReach=length(Hand(handle:grip,hold:.rail,side:-1).wrist-shoulder)
        let free=max(leave,ease(0.447,0.654,railReach))
        let yoke=blend(grip,loose,free)
        var hand=Hand(handle:yoke,hold:free<0.002 ? .rail:.easy,side:-1)
        let reach=hand.wrist-shoulder
        if length(reach)>armReach {hand.handle.p-=unit(reach)*(length(reach)-armReach)}
        return hand
    }

    static func blend(_ a:Basis,_ b:Basis,_ t:Float)->Basis {
        let q=simd_quatf(simd_float3x3(columns:(a.x,a.y,a.z)))
        let r=simd_quatf(simd_float3x3(columns:(b.x,b.y,b.z)))
        let turn=simd_slerp(q,r,t)
        return Basis(p:lerp(a.p,b.p,t),x:turn.act(V3(1,0,0)),y:turn.act(up),z:turn.act(V3(0,0,1)))
    }
}

private extension PipLadder.Actor {
    func on(_ ladder:Basis)->PipLadder.Actor {
        func foot(_ f:PipLadder.Foot)->PipLadder.Foot {
            PipLadder.Foot(sole:ladder.applied(to:f.sole),planted:f.planted,tread:f.tread)
        }
        func hand(_ h:PipLadder.Hand)->PipLadder.Hand {
            PipLadder.Hand(handle:ladder.applied(to:h.handle),hold:h.hold,side:h.side)
        }
        return PipLadder.Actor(hips:ladder.applied(to:hips),chest:ladder.applied(to:chest),
                               head:ladder.applied(to:head),left:foot(left),right:foot(right),
                               takeL:hand(takeL),takeR:hand(takeR),sleepEyes:sleepEyes)
    }
}
