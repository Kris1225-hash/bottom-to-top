import Foundation
import simd

/// Foreground clock for the title's parked Midge. All pose coordinates are
/// sprung-body metres, +x right, +z forward. Nothing writes to Run or Game.
enum PipCar {
    enum Wake {case stepOut, slideAcross}
    enum Lady {case cue, empty, standing, seated}

    static let bay=V2(-5.38,15.50)
    static let ladyMark=V2(-1.68,-0.20)
    static let shape=DoorShape(.hatch)
    static let joHandoff:Float=1.48
    static let slideHandoff:Float=0.91
    static let boltAt:Float=1.25
    static let caughtAt:Float=2.56
    static let stillAt:Float=3.08
    static let wideDoor:Float=1.33
    static let restDoor:Float=0.899
    static let endFeet=V3(-1.408,0,-0.472)
    static let endYaw:Float=2.845
    static let sleepSeat=V3(-0.378,0.618,-0.010)
    static let boardFeet=bay+ladyMark
    // The bent heel stay is the first part of the base the opening leaf
    // can hit. The disk sits under the sill until the stay is disturbed.
    static let contactPoint=V3(-1.472,0.326,-0.015)
    static let earMark=V3(-0.465,1.211,-0.171)
    static let contactAngle:Float={
        let h=shape.pivot(-1),q=contactPoint-h
        // The projected side of the production leaf leads the hinge line.
        return atan2(-q.x,-q.z)-0.0506
    }()
    static let hitAt:Float={
        // Invert the door ease once for the cue and its audio marker.
        var low:Float=0.13,high:Float=0.67
        for _ in 0..<24 {
            let middle=(low+high)*0.5
            if open(at:middle)<contactAngle {low=middle}
            else {high=middle}
        }
        return (low+high)*0.5
    }()

    struct Foot {
        var p:V3,yaw:Float,pitch:Float=0,bank:Float=0
        var frame:Basis {Basis(p,yaw,pitch,bank)}
    }
    struct Jo {
        var hips:Basis,chest:Basis,head:Basis
        var left:Foot,right:Foot
        var handL,handR:V3
        var eyes:Float,imprint:Float
        var scale:Float=1
        var tuck:Float=0
        var swivel:Float=0
        var asleep:Bool {eyes<0.002}
    }
    struct Sample {
        let clock:Float,elapsed:Float?
        let door:Float
        let jo:Jo?
        let lady:PipLady.Pose?
        let platter:Basis?
        let handOff:Bool
        let impact:Bool
        let catchSound:Bool
        var dryCircle:V2 {ladyMark}
    }

    static func sample(clock:Float,wokeAt:Float?=nil,wake:Wake = .stepOut,
                       settledAt:Float?=nil,lady:Lady = .cue,ground:Float=0)->Sample {
        let time=clock.isFinite ? max(0,clock):0
        let elapsed=wokeAt.flatMap {$0.isFinite && time >= $0 ? time-$0:nil}
        let packing=settledAt.flatMap{$0.isFinite ? max(0,time-$0):nil}
        let tuck=packing.map{ease(0.10,0.50,$0)} ?? 0
        let latch=packing.map{ease(0.46,0.74,$0)} ?? 0
        let relief=packing.map{0.221*ease(0,0.14,$0)} ?? 0
        let handOff=(elapsed ?? -1)>=(wake == .stepOut ? joHandoff:slideHandoff)
        var door:Float=0,prop:PipLady.Pose?,disc:Basis?
        let jo:Jo?
        if let t=elapsed {
            jo=handOff ? nil:wake == .stepOut ? step(t,time,ground):slide(t,time)
            if wake == .stepOut {
                door=open(at:t)
                if t>=hitAt && t<boltAt {
                    let roll=wobble(t,ground)
                    disc=roll
                    prop=PipLady.upright(roll.moved(V3(0,0.047,0)))
                } else if t>=boltAt {
                    disc=discard(t,ground)
                    prop=PipLady.fall(t,from:wobble(boltAt,ground).moved(V3(0,0.047,0)))
                }
            }
        } else {
            jo=sleep(time)
        }
        if prop==nil {
            let base=Basis(v3(ladyMark,ground),pi-0.12)
            disc=base
            prop=PipLady.upright(base.moved(V3(0,0.047,0)))
        }
        switch lady {
        case .empty:prop=nil;disc=nil
        case .standing:
            let base=Basis(v3(ladyMark,ground),pi-0.12)
            disc=base;prop=PipLady.upright(base.moved(V3(0,0.047,0)))
        case .seated:
            prop=PipLady.seat(tuck:tuck);disc=nil
            door=mix(restDoor+relief,0,latch)
        case .cue:
            if (packing ?? 0)>0 && wake == .stepOut && (elapsed ?? -1)>caughtAt {
                prop=PipLady.seat(tuck:tuck)
                door=mix(door+relief,0,latch)
            }
        }
        return Sample(clock:time,elapsed:elapsed,door:door,jo:jo,lady:prop,platter:disc,handOff:handOff,
                      impact:wake == .stepOut && (elapsed ?? -1)>=hitAt,
                      catchSound:wake == .stepOut && (elapsed ?? -1)>=caughtAt)
    }

    static func open(at t:Float)->Float {
        let swing=wideDoor*ease(0.13,0.67,t)
        let bounce=0.031*sin(t*31.4)*ease(0.51,0.69,t)*(1-ease(0.87,1.30,t))
        let close=ease(2.13,2.96,t)
        return mix(swing+bounce,restDoor,close)
    }
    static func leftDoor(_ shell:Basis,_ angle:Float)->Basis {shape.leaf(shell,-1,angle)}

    private static func wobble(_ t:Float,_ floor:Float)->Basis {
        let age=max(0,t-hitAt),limit=boltAt-hitAt
        let u=sat(age/limit)
        let rim=0.28*ease(0.20,0.72,u)+0.089*sin(u*4.3*pi)*sin(u*pi)*ease(0.20,0.41,u)
            - 0.10*sin(pi*ease(0,0.415,u))
        let yaw=pi-0.12+0.215*sin(1.79*pi*u)
        let pitch=0.12*sin(pi*u*2.6)*sin(pi*u)
        let crest=PipLady.diskRadius*hypot(sin(rim),sin(pitch)*cos(rim))
        let drift=V2(-0.098*ease(0,0.42,u),0.089*ease(0.09,1,u))
        return Basis(v3(ladyMark+drift,floor+crest),yaw,pitch,rim)
    }
    static func landedBase(ground:Float=0)->Basis {discard(caughtAt+0.21,ground)}

    private static func discard(_ t:Float,_ floor:Float)->Basis {
        let start=wobble(boltAt,floor)
        let drift=ease(boltAt,caughtAt+0.21,t)
        let elapsed=max(0,t-boltAt)
        let roll=(0.28+0.094*sin(elapsed*26.1))*(1-drift)
        let yaw=yawOf(xz(start.z))+2.16*drift
        let pitch=0.097*sin(elapsed*25.3)*(1-drift)
        let y=floor+PipLady.diskRadius*hypot(sin(roll),sin(pitch)*cos(roll))
        return Basis(v3(xz(start.p)+V2(-0.101,0.215)*drift,y),yaw,pitch,roll)
    }

    private static func sleep(_ clock:Float)->Jo {
        let breath=sin(clock*1.71)
        let pelvis=sleepSeat+V3(-0.009,0.003*breath,0)
        let torso=Basis(pelvis,-0.24,0.246,0.317+0.012*breath)
        let head=Basis(earMark+V3(0.004,0.0032*breath,0.001),-0.78,-0.082,0.36+0.008*breath)
        let a=Foot(p:V3(-0.500,1.194,0.346),yaw:0.93,pitch:0.046)
        let b=Foot(p:V3(-0.298,1.194,0.338),yaw:0.89,pitch:0.044)
        return Jo(hips:Basis(pelvis,-0.17),chest:torso,head:head,left:a,right:b,
                  handL:V3(-0.565,0.935,0.208),handR:V3(-0.329,0.975,0.211),
                  eyes:0,imprint:0,scale:0.985)
    }

    // Stages of the step rather than a collisionless lerp across the door.
    // The shins pass the sill before the pelvis shifts, and the head remains
    // below the upper aperture until the shoulders are out in the yard.
    private static func along(_ t:Float,_ knots:[(Float,V3)])->V3 {
        if t<=knots[0].0 {return knots[0].1}
        for i in 1..<knots.count where t<knots[i].0 {
            let (a,x)=knots[i-1],(b,y)=knots[i]
            return lerp(x,y,ease(a,b,t))
        }
        return knots[knots.count-1].1
    }

    private static func step(_ t:Float,_ clock:Float,_ floor:Float)->Jo {
        let start=sleep(clock)
        if t<=0 {return start}
        let rise=0.077*ease(0.61,0.73,t)*(1-ease(0.84,1.02,t))
        let hip=along(t,[(0,start.hips.p),(0.29,V3(-0.421,0.589,-0.060)),
                         (0.57,V3(-0.613,0.564,-0.020)),(0.77,V3(-0.889,0.620,-0.036)),
                         (1.04,V3(-1.153,0.752,-0.241)),(joHandoff,endFeet+up*(0.91+floor))])+up*rise
        let turn=ease(0.12,0.64,t)
        let away=ease(1.01,joHandoff,t)
        let yaw=(-0.17-1.42*turn)+angle(endYaw+1.59)*away
        let knees=ease(0.09,0.52,t)*(1-ease(0.82,1.30,t))
        let relax=ease(0.03,0.27,t)
        let lean=mix(0.246,-0.72,relax*knees)
        let pitch=mix(lean,-0.087,ease(0.55,1.18,t))
        let hips=Basis(hip,yaw)
        let chest=hips.moved(.zero,0,pitch,0.317*(1-relax)-0.11*knees)
        let upright=chest.at(V3(0,0.574,-0.008))
        let head=Basis(lerp(start.head.p,upright,ease(0.02,0.47,t)),
                       yaw-0.61*(1-relax)+0.37*away,
                       -0.082+0.48*knees-0.18*away,0.36*(1-relax)+0.105*knees)

        let left=along(t,[(0,start.left.p),(0.14,V3(-0.511,1.206,0.200)),(0.28,V3(-0.471,0.947,0.169)),
                          (0.45,V3(-0.697,0.626,0.193)),(0.69,V3(-0.979,0.487,-0.017)),
                          (0.98,V3(-1.238,0.130+floor,-0.320)),(joHandoff,V3(-1.274,0.130+floor,-0.516))])
        let right=along(t,[(0,start.right.p),(0.16,V3(-0.333,1.206,0.203)),(0.34,V3(-0.386,0.946,0.132)),
                           (0.50,V3(-0.529,0.703,0.152)),(0.77,V3(-0.783,0.592,0.040)),
                           (0.96,V3(-1.034,0.390,-0.327)),(joHandoff,V3(-1.536,0.130+floor,-0.409))])
        let swingY=yaw+0.13
        let bootL=Foot(p:left,yaw:mangle(start.left.yaw,swingY,ease(0.10,0.92,t)),pitch:-0.19*sin(pi*ease(0.20,0.96,t)))
        let bootR=Foot(p:right,yaw:mangle(start.right.yaw,swingY-0.20,ease(0.17,1.23,t)),pitch:-0.15*sin(pi*ease(0.27,1.24,t)))
        let slot=leftDoor(.identity,open(at:t)).at(V3(-0.605,0.898,-0.113))
        let catchLeft=V3(-1.061,1.069,-0.050)
        let catchRight=V3(-1.126,1.052,-0.377)
        let guideL=lerp(lerp(start.handL,slot,ease(0.11,0.33,t)),catchLeft,ease(0.39,0.83,t))
        let guideR=along(t,[(0,start.handR),(0.31,V3(-0.341,0.880,0.080)),
                            (0.72,V3(-0.712,0.858,-0.078)),(1.35,catchRight)])
        return Jo(hips:hips,chest:chest,head:head,left:bootL,right:bootR,handL:guideL,handR:guideR,
                  eyes:ease(0.015,0.24,t),imprint:ease(0.09,0.35,t),scale:mix(0.985,1.02,away),
                  tuck:1.05*ease(0.54,0.69,t)*(1-ease(0.78,1.02,t)))
    }

    private static func slide(_ t:Float,_ clock:Float)->Jo {
        let start=sleep(clock)
        if t<=0 {return start}
        let slide=ease(0.16,slideHandoff,t)
        let lift=sin(pi*slide)
        let clear=ease(0,0.29,t)*(1-slide)
        let hip=lerp(start.hips.p,V3(0.360,0.574,-0.141),slide)+V3(0.053*clear,0.051*lift,0)
        let hips=Basis(hip,-0.17*(1-slide)+0.32*lift)
        let chest=hips.moved(.zero,-0.07*(1-slide),0.246*(1-slide)-0.38*lift,0.317*(1-slide)-0.21*clear)
        let head=Basis(lerp(start.head.p,chest.at(V3(0,0.578,0)),ease(0.03,0.51,t))+V3(0.061*clear,0,0),
                       -0.78*(1-slide),-0.082*(1-slide)+0.17*lift,0.36*(1-slide))
        let l=along(t,[(0,start.left.p),(0.16,V3(-0.48,1.19,0.155)),(0.52,V3(-0.232,0.510,0.096)),
                       (slideHandoff,V3(0.236,0.429,0.348))])
        let r=along(t,[(0,start.right.p),(0.14,V3(-0.25,1.20,0.169)),(0.41,V3(0.015,0.520,0.088)),
                       (slideHandoff,V3(0.492,0.432,0.423))])
        return Jo(hips:hips,chest:chest,head:head,left:Foot(p:l,yaw:0.81*(1-slide)),
                  right:Foot(p:r,yaw:0.87*(1-slide)),handL:lerp(start.handL+V3(0.092*clear,0,-0.043*clear),V3(0.235,1.082,0.171),slide),
                  handR:lerp(start.handR,V3(0.487,1.082,0.167),slide),
                  eyes:ease(0.015,0.23,t),imprint:ease(0.09,0.35,t),
                  scale:mix(start.scale,1.02,slide),swivel:ease(0.06,0.23,t)*(1-ease(0.54,0.87,t)))
    }

    private static func mangle(_ a:Float,_ b:Float,_ t:Float)->Float {a+angle(b-a)*t}

    static func handoff(shell:Basis,ground:Float=0)->(position:V3,yaw:Float) {
        (shell.at(endFeet+up*ground),yawOf(xz(shell.z))+endYaw)
    }
}

enum PipLady {
    static let diskRadius:Float=0.259
    static let shoeWidth:Float=0.083
    static let hipHeight:Float=0.812
    static let thighLength:Float=0.348
    static let shinLength:Float=0.361
    static let soleBelowAnkle:Float=0.103
    static let legWidth:Float=0.114
    static let carryGrip=V3(0.115,0.217,-0.013)

    struct Pose {
        var hips,chest:Basis
        var left,right:PipCar.Foot
        var kneeBias:V3
        var shaped:Bool=true
    }

    static func upright(_ feet:Basis) -> Pose {
        let hips=feet.moved(V3(0,hipHeight,0))
        let yaw=yawOf(xz(feet.z))
        return Pose(hips:hips,chest:hips,
                    left:PipCar.Foot(p:feet.at(V3(-legWidth,soleBelowAnkle,0)),yaw:yaw),
                    right:PipCar.Foot(p:feet.at(V3(legWidth,soleBelowAnkle,0.004)),yaw:yaw-0.045),
                    kneeBias:feet.z,shaped:false)
    }

    static func seat(tuck progress:Float) -> Pose {
        let fold=sat(progress)
        let hips=Basis(V3(-0.400,0.579,-0.138),mix(-1.01,0.042,fold))
        let chest=hips.moved(.zero,0,mix(0.143,0.205,fold),mix(0.18,-0.052,fold))
        let clearance=up*(0.058*sin(pi*fold))
        let a=lerp(V3(-1.076,0.389,0.174),V3(-0.525,0.404,0.432),fold)+clearance
        let b=lerp(V3(-1.039,0.359,0.401),V3(-0.300,0.409,0.438),fold)+clearance
        return Pose(hips:hips,chest:chest,left:PipCar.Foot(p:a,yaw:mix(-1.31,-0.085,fold),pitch:0.103*(1-fold)),
                    right:PipCar.Foot(p:b,yaw:mix(-1.26,0.14,fold),pitch:0.047*(1-fold)),kneeBias:hips.z)
    }

    static func fall(_ t:Float,from feet:Basis)->Pose {
        let initial=upright(feet)
        let final=seat(tuck:0)
        let a=ease(PipCar.boltAt,1.76,t)
        let b=ease(1.76,2.15,t)
        let c=ease(2.15,PipCar.caughtAt,t)
        let p=lerp(initial.hips.p,V3(-0.851,0.574,0.022),a)
        let set=lerp(p,V3(-0.515,0.565,0.014),b)
        let origin=lerp(set,final.hips.p,c)
        let yaw=mix(mix(yawOf(xz(initial.hips.z)),pi-0.21,a),pi-0.51,b)
        let roll=mix(0.28,1.12,a)-0.38*b
        let plank=Basis(origin,yaw,0.06*a,roll)
        let facing=yaw+angle(yawOf(xz(final.hips.z))-yaw)*c
        let hips=Basis(origin,facing,plank.z.y*(1-c),roll*(1-c))
        let chest=Basis(origin,facing,mix(0.06*a,0.143,c),mix(roll,0.18,c))
        func toe(_ original:PipCar.Foot,_ target:PipCar.Foot,_ side:Float)->PipCar.Foot {
            let q=plank.p-plank.y*0.759+plank.x*side*legWidth
            let dangler=lerp(original.p,q,a)
            let curve=ease(1.60,PipCar.caughtAt,t)
            let lift=0.211*ease(1.75,2.00,t)*(1-ease(2.13,2.41,t))
            let shoulder=0.145*ease(1.63,1.94,t)*(1-ease(2.13,2.39,t))
            let foot=lerp(dangler,target.p,curve)+V3(0,lift,shoulder)
            let yaw=original.yaw+angle(target.yaw-original.yaw)*curve
            return PipCar.Foot(p:foot,yaw:yaw,pitch:mix(0,target.pitch,curve),bank:roll*(1-curve))
        }
        return Pose(hips:hips,chest:chest,left:toe(initial.left,final.left,-1),right:toe(initial.right,final.right,1),
                    kneeBias:unit(lerp(plank.z,final.kneeBias,c)),shaped:true)
    }
}
