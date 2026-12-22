import Foundation
import simd

/// Pure, sampled stage business for Hedley at Harbour Parade.
enum HedleyBoarding {
    enum Phase:Equatable {case waiting,exchange,walk,stairs,aisle,seated}
    enum BagOwner:Equatable {case jo,hedley}
    enum Contact:Equatable {case loose,bag,letter,rail,acknowledge}
    enum Shot {case exchange,stairs,glass}
    enum FootSide:Int {case left,right}

    static let handle=V3(0,0.2165,0)
    static let latch:Float=0.62
    static let leaveQueue:Float=1.14
    static let doorOpens:Float=5.15
    static let reachesStair:Float=6.35
    static let treadTimes:[Float]=[6.82,7.37,7.92,8.47]
    static let seatedAt:Float=11.52
    static let departure:Float=12.44
    static let glassShot:Float=15
    static let acknowledgment:Float=15.49
    static let duration:Float=16.32
    static let windowRow=2
    static let windowPlace=0

    struct Foot {
        let frame:Basis
        let planted:Bool
    }

    struct Hand {
        let target:Basis
        let contact:Contact
        /// Blend from a hanging wrist to the contact frame.
        let bind:Float
    }

    struct Pose {
        let time:Float
        let acted:Float
        let phase:Phase
        let frame:Basis
        let leftFoot,rightFoot:Foot
        let leftHand,rightHand:Hand
        let bag:Basis
        let letter:Basis?
        let bagOwner:BagOwner
        let seat:Float
        let lean,twist,roll,glance,nod:Float
        let handToJo:Basis?
        let wave:Float

        var feet:[Foot] {[leftFoot,rightFoot]}
        var hands:[Hand] {[leftHand,rightHand]}
    }

    private struct Landing {
        let p:V3
        let yaw:Float
        var pitch:Float=0
        var frame:Basis {Basis(p,yaw,pitch)}
    }

    private struct Stride {
        let side:FootSide
        let from,to:Landing
        let start,end,lift:Float

        func foot(_ t:Float)->(Landing,Bool) {
            let u=sat((t-start)/(end-start))
            if u<=0 {return (from,true)}
            if u>=1 {return (to,true)}
            let carryingUp=lift>0.17
            let slide=carryingUp ? ease(0.19,0.96,u):ease(0,1,u)
            let p=lerp(from.p,to.p,slide)+up*(lift*pow(sin(pi*u),1.18))
            let yaw=from.yaw+angle(to.yaw-from.yaw)*slide
            let swing:Float=lift>0.093 ? 0.248:0.132
            let arc=pi*u
            let pitch=swing*sin(2*arc)*sin(arc)
            return (Landing(p:p,yaw:yaw,pitch:pitch),false)
        }
    }

    private struct Walk {
        private let points:[V3]
        private let lengths:[Float]

        init(_ points:[V3]) {
            self.points=points
            var prefix:[Float]=[0]
            for i in 1..<points.count {
                prefix.append(prefix.last!+distance(xz(points[i-1]),xz(points[i])))
            }
            lengths=prefix
        }

        func at(_ u:Float)->V3 {
            let along=lengths.last!*sat(u)
            let i=lengths.firstIndex(where:{$0>along}) ?? lengths.count-1
            let f=(along-lengths[i-1])/max(0.001,lengths[i]-lengths[i-1])
            return lerp(points[i-1],points[i],f)
        }

        func heading(_ u:Float)->Float {
            yawOf(xz(at(u+0.037)-at(u-0.037)))
        }
    }

    /// Construct once for this stop. No history is needed to seek, pause or repeat the insert.
    struct Plan {
        let parked:Basis
        private let wait:Landing
        private let walk:Walk
        private let steps:[Stride]
        private let initial:[Landing]
        private let footStart:V3
        private let seatPoint:V3
        private let neckStart:Float
        let jo:Basis

        init(_ stop:HarbourStop,_ c:Catalog) {
            let stand=ParadeCoach.parked(stop)
            let parked=stand.basis
            self.parked=parked
            let points=ParadeCoach.boarding(stop,c)
            func local(_ p:V3)->V3 {parked.localPoint(p)}
            func grounded(_ p:V3)->V3 {
                let world=xz(parked.at(p))
                return local(v3(world,c.contactY(world)+0.004))
            }
            let waiting=grounded(local(stop.queue.world))
            let waitingYaw:Float=pi*0.5
            wait=Landing(p:waiting,yaw:waitingYaw)
            let forwardWait=Basis(waiting,waitingYaw)
            let pad=grounded(forwardWait.at(V3(-0.065,0,0.82)))
            jo=parked.applied(to:Basis(pad,waitingYaw+pi))
            neckStart=waitingYaw
            footStart=grounded(local(points.foot))
            // A short curved approach is built from two intermediate cutbacks around the existing board mark.
            let centre=local(points.board)
            let bend=local(points.kerb)
            let curve=[waiting,
                       lerp(waiting,centre,0.87),
                       centre+V3(-0.063,0,0.09),
                       lerp(centre,bend,0.88),
                       bend+V3(0.073,0,-0.055),footStart].map(grounded)
            let walk=Walk(curve)
            self.walk=walk
            let seat=ParadeCoach.passengerSeat(stand,row:HedleyBoarding.windowRow,place:HedleyBoarding.windowPlace)!
            seatPoint=local(seat.p)+V3(0.024,0,0)

            func groundFoot(_ p:V3,_ yaw:Float,_ side:Float,_ advance:Float=0)->Landing {
                let frame=Basis(p,yaw)
                return Landing(p:grounded(frame.at(V3(side*0.119,0,advance))),yaw:yaw+0.057*side)
            }
            let ready=[groundFoot(waiting,waitingYaw,-1,0.058),groundFoot(waiting,waitingYaw,1,-0.036)]
            initial=ready
            var last=ready,steps=[Stride]()
            func add(_ side:FootSide,_ to:Landing,_ start:Float,_ end:Float,_ lift:Float) {
                steps.append(Stride(side:side,from:last[side.rawValue],to:to,start:start,end:end,lift:lift))
                last[side.rawValue]=to
            }

            let floorStride=(HedleyBoarding.reachesStair-HedleyBoarding.leaveQueue)/13
            for i in 0..<13 {
                let side:FootSide=i%2==0 ? .right:.left
                let s:Float=side == .left ? -1:1
                let u=sat(Float(i+1)/12)
                let yaw=u<0.84 ? walk.heading(u):pi*0.5
                let target=groundFoot(walk.at(u),yaw,s,i>10 ? -0.021:0.058)
                let when=HedleyBoarding.leaveQueue+Float(i)*floorStride
                add(side,target,when+0.023,when+floorStride,0.075+(i%3==0 ? 0.018:0))
            }
            let z=ParadeCoach.landingZ
            let y=ParadeCoach.saloon
            for (i,tread) in ParadeCoach.treads.enumerated() {
                let side:FootSide=i%2==0 ? .left:.right
                let s:Float=side == .left ? 1:-1
                let p=V3(tread.middle-0.063,tread.height+0.004,z+s*0.108)
                let start=i==0 ? HedleyBoarding.reachesStair+0.035:HedleyBoarding.treadTimes[i-1]+0.066
                let shoeLift:[Float]=[0.229,0.231,0.217,0.208]
                add(side,Landing(p:p,yaw:pi*0.5-s*0.035),start,HedleyBoarding.treadTimes[i],shoeLift[i])
            }

            // Two deliberate turning steps, four along the aisle and two into the seat pocket.
            add(.left,Landing(p:V3(0.091,y+0.004,3.930),yaw:2.32),8.50,8.93,0.112)
            add(.right,Landing(p:V3(-0.103,y+0.004,3.366),yaw:pi+0.05),8.94,9.30,0.080)
            add(.left,Landing(p:V3(0.115,y+0.004,2.814),yaw:pi-0.06),9.32,9.68,0.077)
            add(.right,Landing(p:V3(-0.115,y+0.004,2.193),yaw:pi+0.08),9.71,10.07,0.082)
            add(.left,Landing(p:V3(0.106,y+0.004,1.596),yaw:pi-0.08),10.09,10.45,0.075)
            add(.right,Landing(p:V3(-0.218,y+0.004,1.209),yaw:-pi*0.54),10.47,10.79,0.086)
            add(.left,Landing(p:seatPoint+V3(-0.137,0.004,0.384),yaw:-0.12),10.80,11.14,0.094)
            add(.right,Landing(p:seatPoint+V3(0.151,0.004,0.417),yaw:0.14),11.15,11.47,0.078)
            self.steps=steps
        }

        func coach(_ stop:HarbourStop,_ c:Catalog,elapsed:Float?)->ParadeCoach.Pose {
            guard let t=elapsed,t.isFinite else {return ParadeCoach.parked(stop)}
            if t<HedleyBoarding.doorOpens {return ParadeCoach.parked(stop)}
            if t<HedleyBoarding.seatedAt {
                return ParadeCoach.door(stop,elapsed:t-HedleyBoarding.doorOpens)
            }
            if t<HedleyBoarding.departure {
                return ParadeCoach.door(stop,elapsed:t-HedleyBoarding.seatedAt,closing:true)
            }
            return ParadeCoach.moving(stop,c,ParadeCoach.departure,elapsed:t-HedleyBoarding.departure)
        }

        func sample(elapsed:Float?,idleClock:Float=0,coach:ParadeCoach.Pose?=nil)->Pose {
            let t=elapsed.flatMap{$0.isFinite ? max(0,$0):nil} ?? -1
            let beat=t<0 ? (idleClock.isFinite ? idleClock:0):t
            let base=t>=HedleyBoarding.departure ? coach?.basis ?? parked:parked
            let stage=phase(t)
            let left=foot(.left,t),right=foot(.right,t)
            let seated=ease(11.04,HedleyBoarding.seatedAt,t)
            let climb=ease(6.28,6.77,t)*(1-ease(8.56,9.27,t))
            let carrying=ease(HedleyBoarding.latch,0.96,t)
            let walking=ease(1.08,1.48,t)*(1-ease(6.14,6.50,t))
            let jostle=walking*sin((t-HedleyBoarding.leaveQueue)*pi*2/0.803)
            let settle=0.035*climb+0.037*carrying+0.010*jostle
            let breath=0.007*sin(beat*2.09+0.19)
            let stamp=HedleyBoarding.treadTimes.reduce(Float(0)) { prior,when in
                max(prior,ease(when-0.018,when+0.047,t)*(1-ease(when+0.047,when+0.18,t)))
            }
            var frame=body(t,left.0,right.0,seat:seated)
            frame.p.y+=breath*(1-0.7*walking)-settle*(1-seated)-0.035*stamp
            // Ease the pelvis down as a boot gets to the edge of its stride.
            // The larger bend happens in the knee, leaving the sole at its mark.
            for (i,sole) in [left.0,right.0].enumerated() {
                let s:Float=i==0 ? -1:1
                let hip=frame.at(V3(s*0.101,0.91,0))
                let span=distance(xz(hip),xz(sole.p))
                let roof=sole.p.y+0.13+sqrt(max(0.06,0.769*0.769-span*span))-0.91
                frame.p.y=min(frame.p.y,roof)
            }
            let chin=sceneLook(t,beat)
            let turn=ease(12.23,13.22,t)*(1-ease(13.60,14.20,t))
            let acknowledge=ease(15.12,15.49,t)*(1-ease(15.79,16.17,t))
            let orbit=max(turn*0.83,acknowledge)
            let pocket=ease(4.62,5.43,t)
            let exchange=ease(0.05,0.52,t)*(1-ease(0.70,1.14,t))
            let load=ease(8.51,9.17,t)
            let lap=ease(10.85,11.56,t)
            let sway=sin((t-HedleyBoarding.leaveQueue)*8.04)
            let rise=ease(6.38,7.09,t)*(1-ease(8.28,8.64,t))
            let carryY:Float=0.817+0.016*sway*walking+0.054*rise
            let handOver=Basis(wait.frame.at(V3(0.13,0.993,0.357)),wait.yaw+0.06)
            let tucked=ease(5.72,6.31,t)*(1-ease(8.52,9.10,t))
            let hanging=frame.moved(V3(mix(0.376,0.282,tucked),carryY,0.142+0.034*sway*walking),
                                    pi*0.5+0.084*sway*walking,0.07*sway*walking,-0.076*climb)
            let high=frame.moved(V3(0.020,1.061,0.408),0.032*sway*walking,0.02,0)
            let restBag=Basis(seatPoint+V3(0.029,0.779,0.314),0.035)
            let walkBag=blend(hanging,high,load)
            let b=blend(blend(handOver,walkBag,ease(HedleyBoarding.latch,1.36,t)),restBag,lap)
            let bag=b.moved(-HedleyBoarding.handle)
            let letter=paper(frame,beat,pocket)
            let reach=ease(6.38,6.87,t)*(1-ease(8.22,8.55,t))
            let rail=railPoint(t)
            let rightLoose=frame.moved(V3(0.297,0.829,0.101),0,0,0.11)
            let rightAim=blend(rightLoose,b.moved(V3(load*0.031,0,0)),
                               max(exchange,ease(0.38,HedleyBoarding.latch,t)))
            let held:Contact=t>=0.34 ? .bag:.loose
            let holding=Hand(target:rightAim,contact:held,bind:t<0 ? 0:ease(0.14,0.55,t))

            var free=Hand(target:frame.moved(V3(-0.285,0.871,0.117),0,0,-0.072),contact:.loose,bind:0)
            if pocket<0.995 {
                let push=frame.moved(V3(-0.151,1.174,0.221),0.65,0.59,0.39)
                let pinch=blend(letter.moved(V3(-0.082,0.014,0.018)),push,pocket)
                free=Hand(target:pinch,contact:.letter,bind:1-ease(5.24,5.52,t))
            } else if reach>0.001 {
                free=Hand(target:rail,contact:.rail,bind:reach)
            } else if load>0.001 {
                let handOnBag=b.moved(V3(-0.044,0,0))
                let greet=Basis(seatPoint+V3(-0.190,1.202,0.211),-pi*0.52+0.10*sin((t-15.33)*12),0.19,0.14)
                let relax=Hand(target:handOnBag,contact:.bag,bind:load)
                free=acknowledge>0.002 ?
                    Hand(target:blend(handOnBag,greet,acknowledge),contact:.acknowledge,bind:acknowledge):relax
            }
            func inWorld(_ hand:Hand)->Hand {
                Hand(target:base.applied(to:hand.target),contact:hand.contact,bind:hand.bind)
            }
            let worldFrame=base.applied(to:frame)
            let sight=chin-1.17*orbit
            return Pose(time:beat,acted:t,phase:stage,frame:worldFrame,
                        leftFoot:Foot(frame:base.applied(to:left.0.frame),planted:left.1),
                        rightFoot:Foot(frame:base.applied(to:right.0.frame),planted:right.1),
                        leftHand:inWorld(free),rightHand:inWorld(holding),
                        bag:base.applied(to:bag),letter:pocket<0.998 ? base.applied(to:letter):nil,
                        bagOwner:t>=HedleyBoarding.latch ? .hedley:.jo,
                        seat:seated,lean:0.068+0.23*climb+0.12*exchange+0.042*jostle-0.081*seated,
                        twist:-0.080*carrying*(1-load)-0.36*orbit,
                        roll:0.063*carrying*(1-load)+0.029*jostle,
                        glance:sight,nod:-0.162*climb-0.086*stamp+0.079*orbit+0.036*sin(beat*1.4),
                        handToJo:t<=0.77 ? base.applied(to:handOver.moved(V3(-0.028,0,0))):nil,
                        wave:acknowledge)
        }

        private func foot(_ side:FootSide,_ t:Float)->(Landing,Bool) {
            var result=(initial[side.rawValue],true)
            for step in steps where step.side==side {
                if t<step.start {return result}
                if t<step.end {return step.foot(t)}
                result=(step.to,true)
            }
            return result
        }

        private func phase(_ t:Float)->Phase {
            if t<0 {return .waiting}
            if t<HedleyBoarding.leaveQueue {return .exchange}
            if t<HedleyBoarding.reachesStair {return .walk}
            if t<8.79 {return .stairs}
            return t<HedleyBoarding.seatedAt ? .aisle:.seated
        }

        private func body(_ t:Float,_ left:Landing,_ right:Landing,seat:Float)->Basis {
            let travel=sat((t-HedleyBoarding.leaveQueue)/(HedleyBoarding.reachesStair-HedleyBoarding.leaveQueue))
            let p:V3, yaw:Float
            if t<HedleyBoarding.leaveQueue {
                let offer=ease(0,0.45,t)*(1-ease(0.68,1.12,t))
                p=wait.p+V3(0.041*offer,0,0.013*offer)
                yaw=neckStart
            } else if t<HedleyBoarding.reachesStair {
                p=walk.at(travel)
                let direction=walk.heading(travel)
                let entry=angle(direction-neckStart)*ease(0,0.105,travel)+neckStart
                yaw=entry+angle(pi*0.5-entry)*ease(0.89,1,travel)
            } else if t<8.79 {
                // The hips lag the climbing boot, then come forward over the last tread.
                let u=ease(HedleyBoarding.reachesStair,8.79,t)
                let x=mix(footStart.x,0.027,u)
                let y=mix(min(left.p.y,right.p.y),max(left.p.y,right.p.y),0.57)
                p=V3(x,y-0.081*sin(pi*u),mix(ParadeCoach.landingZ,3.91,ease(8.4,8.79,t)))
                yaw=mix(pi*0.5,2.31,ease(8.36,8.79,t))
            } else if t<10.78 {
                let mid=(left.p+right.p)*0.5
                let weighted=V3(mix(0.027,mid.x,0.37),ParadeCoach.saloon,mid.z-0.047)
                p=lerp(V3(0.027,ParadeCoach.saloon,3.91),weighted,ease(8.79,9.24,t))
                yaw=mix(2.31,pi,ease(8.79,9.33,t))+1.53*ease(10.39,10.78,t)
            } else {
                let mid=(left.p+right.p)*0.5
                let width=mix(0.37,0.99,ease(10.78,11.19,t))
                let turning=V3(mix(0.027,mid.x,width),ParadeCoach.saloon,mid.z-0.047)
                p=lerp(turning,seatPoint,ease(11.08,11.52,t))-up*(0.392*seat)
                yaw=mix(4.672,2*pi,ease(10.78,11.34,t))
            }
            return Basis(p,yaw)
        }

        private func sceneLook(_ t:Float,_ beat:Float)->Float {
            if t<0 {return 0.15*sin(beat*0.54)-0.23*cos(beat*0.31)}
            let downRoad=0.43*ease(1.37,1.8,t)*(1-ease(2.3,2.85,t))
            let downStairs = -0.17*ease(6.1,6.6,t)*(1-ease(8.22,8.75,t))
            return 0.101*sin(beat*0.82)+downRoad+downStairs
        }

        private func paper(_ f:Basis,_ t:Float,_ pocket:Float)->Basis {
            let scan=0.072*sin(t*1.03)
            let shown=f.moved(V3(-0.236,1.133,0.323),0.13,-0.17+scan,-0.16)
            // Turn it edge-on and slip it behind the open lapel.
            let tucked=f.moved(V3(-0.104,1.179,0.077),pi*0.5,0.72,1.22)
            return blend(shown,tucked,pocket)
        }

        private func railPoint(_ t:Float)->Basis {
            let span=ease(6.41,8.32,t)
            let p=lerp(V3(-1.100,1.246,ParadeCoach.doorFront-0.007),
                       V3(-0.383,1.973,ParadeCoach.doorFront-0.007),span)
            let x=unit(V3(0.717,0.727,0))
            return Basis(p:p,x:x,y:V3(-x.y,x.x,0),z:V3(0,0,1))
        }

        private func blend(_ a:Basis,_ b:Basis,_ weight:Float)->Basis {
            if weight<=0 {return a}
            if weight>=1 {return b}
            let from=simd_quatf(simd_float3x3(columns:(a.x,a.y,a.z)))
            let to=simd_quatf(simd_float3x3(columns:(b.x,b.y,b.z)))
            let q=simd_slerp(from,to,weight)
            return Basis(p:lerp(a.p,b.p,weight),x:q.act(V3(1,0,0)),y:q.act(up),z:q.act(V3(0,0,1)))
        }
    }
}
