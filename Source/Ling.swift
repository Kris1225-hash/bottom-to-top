import Foundation
import simd

/// The front-door hold in the Penryn auction. Coordinates are relative to
/// Jo's planted feet, facing into the hall. Positive steer is Jo's right.
struct Ling:Codable {
    enum Side:Int,Codable,CaseIterable {
        case left = -1, right = 1
        var sign:Float {Float(rawValue)}
        var other:Side {self == .left ? .right:.left}
        var biteZ:Float {self == .left ? 0.350:-0.337}
    }
    enum Result:UInt8,Codable {case held,lost}
    enum Phase:UInt8 {
        case settling,balance,warning,leap,recover,departure,done
    }
    enum Event:UInt8 {
        case landing,warning,leap,miss,snatched,slipped,held,lost
    }
    struct Cue {
        let phase:Phase,side:Side?
        let balance:Float,load:Float,velocity:Float,strain:Float
        let urgency:Float,remaining:Float
    }

    /// Spine coordinates. +z is the ling's nose. A grip or a bite resolves
    /// against this bent spine, the same one that supplies the artist mesh.
    struct Fish {
        var p:V3,yaw:Float,pitch:Float,roll:Float
        let phase:Float,writhing:Float

        static let jaw:Float=0.439
        static let tail:Float = -0.463
        static func radius(_ z:Float)->V2 {
            let taper=ease(Self.tail,-0.19,z)
            let cap=1-ease(0.264,Self.jaw,z)
            return V2(mix(0.009,0.046,taper)*mix(0.37,1,cap),
                      mix(0.014,0.060,taper)*mix(0.34,1,cap))
        }
        var axes:(x:V3,y:V3,z:V3) {
            let f=v3(dir(yaw)),r=v3(right(xz(f)))
            let y=up*cos(pitch)-f*sin(pitch)
            return (r*cos(roll)+y*sin(roll),y*cos(roll)-r*sin(roll),f*cos(pitch)+up*sin(pitch))
        }
        func offset(_ z:Float)->V3 {
            let tail=ease(0.015,Self.tail,z)
            let nearHead=ease(0.20,0.47,z)
            let sweep=phase+z*9.3
            return V3(sin(sweep)*tail*0.079*writhing+nearHead*sin(phase-0.22)*0.006*writhing,
                      cos(sweep*0.81)*tail*0.032*writhing-0.015*tail,z)
        }
        func at(_ local:V3)->V3 {
            let a=axes,q=offset(local.z)+V3(local.x,local.y,0)
            return p+a.x*q.x+a.y*q.y+a.z*q.z
        }
        func bite(_ side:Side)->V3 {at(V3(radiusX(side)*0.63,0.009,side.biteZ))}
        private func radiusX(_ side:Side)->Float {Self.radius(side.biteZ).x}
    }

    /// Airborne samples are in the clamp of the bill, standing samples are
    /// at the soles. Art rotates the head and plants the appropriate origin.
    struct Bird {
        var p:V3,yaw:Float,pitch:Float=0,bank:Float=0
        var air=false,step:Float=0,walk:Float=0,look:Float=0,nod:Float=0
        var crouch:Float=0,beat:Float=0,spread:Float=1,bill:Float=0,hide=false
    }

    private enum Loss:UInt8,Codable {case bite,slip}
    private struct Aim:Codable {let attack:Int,point:V3;var settled=false}
    private struct Capture:Codable {
        let reason:Loss,side:Side
        let time:Float
        let p:V3,yaw:Float,pitch:Float,roll:Float
        let velocity:V3
        let birdStart:V3
        let birdYaw:Float
        let birdAir:Bool
    }

    let seed:UInt32
    let assisted:Bool
    private(set) var time:Float=0
    private(set) var balance:Float=0
    private var velocity:Float=0,steer:Float=0,strain:Float=0
    private var capture:Capture?
    private var aim:Aim?
    private(set) var result:Result?

    init(seed:UInt32=47,assisted:Bool=false) {
        self.seed=seed
        self.assisted=assisted
    }

    var duration:Float {assisted ? 14.85:14.30}
    private var swing:Float {Float(seed%109)*0.0731}
    private var first:Side {seed.isMultiple(of:2) ? .left:.right}
    private func side(_ i:Int)->Side {i==1 ? first.other:first}
    private func strike(_ i:Int)->Float {
        let base:Float=i==0 ? 4.46:i==1 ? 8.48:12.36
        return base+(assisted ? 0.15+Float(i)*0.12:0)
    }
    private let landAt:Float=1.04
    private func prior(_ i:Int)->Float {i==0 ? landAt:strike(i-1)+0.63}
    private func warning(_ i:Int)->Float {strike(i)-(assisted ? 1.64:1.34)}
    private func liftoff(_ i:Int)->Float {strike(i)-0.53}
    private var index:Int {
        if time<strike(0)+0.63 {return 0}
        if time<strike(1)+0.63 {return 1}
        return 2
    }

    private var load:Float {
        let t=time
        let drag=0.68*sin(t*0.963+swing*0.87)
        let thrash=0.48*sin(t*2.51+swing)+0.20*sin(t*4.87-swing*0.67)+0.11*cos(t*7.01+swing)
        let wriggle=drag+thrash
        let i=index
        let alarm=ease(warning(i)-0.27,liftoff(i),t)*(1-ease(strike(i),strike(i)+0.30,t))
        return (wriggle*0.71+side(i).sign*alarm*0.38)*(assisted ? 0.66:1)
    }
    var cue:Cue {
        let remaining=max(0,duration-time)
        let phase:Phase
        let threat:Side?
        let urgency:Float
        let i=index
        if result != nil {phase = .done;threat=nil;urgency=0}
        else if capture != nil {phase = .departure;threat=nil;urgency=0}
        else if time<landAt {phase = .settling;threat=nil;urgency=0}
        else if time<warning(i) {phase = .balance;threat=nil;urgency=0}
        else if time<liftoff(i) {
            phase = .warning;threat=side(i)
            urgency=sat((time-warning(i))/max(0.01,liftoff(i)-warning(i)))
        } else if time<strike(i) {
            phase = .leap;threat=side(i);urgency=1
        } else if time<strike(i)+0.63 {
            phase = .recover;threat=side(i);urgency=0
        } else {phase = .balance;threat=nil;urgency=0}
        return Cue(phase:phase,side:threat,balance:balance,load:load,velocity:velocity,
                   strain:strain,urgency:urgency,remaining:remaining)
    }

    var valid:Bool {
        guard time>=0 && time<18,abs(balance)<=1.28,abs(velocity)<=4.1,
              abs(steer)<=1,(0...1.001).contains(strain) else {return false}
        if let aim,(!(0...2).contains(aim.attack) || !Self.finite(aim.point,2)) {return false}
        if result == .held && (capture != nil || time<duration-0.1) {return false}
        if result == .lost && capture==nil {return false}
        if let capture {
            guard capture.time>=0 && capture.time<=time,
                  Self.finite(capture.p,3),Self.finite(capture.velocity,4),Self.finite(capture.birdStart,4),
                  abs(capture.yaw)<5,abs(capture.pitch)<2,abs(capture.roll)<2,
                  abs(capture.birdYaw)<=pi else {return false}
        }
        return true
    }
    private static func finite(_ p:V3,_ cap:Float)->Bool {
        abs(p.x)<=cap && abs(p.y)<=cap && abs(p.z)<=cap
    }
    private enum CodingKeys:String,CodingKey {case seed,assisted,time,balance,velocity,steer,strain,capture,aim,result}
    init(from decoder:Decoder)throws {
        let row=try decoder.container(keyedBy:CodingKeys.self)
        seed=try row.decode(UInt32.self,forKey:.seed)
        assisted=try row.decode(Bool.self,forKey:.assisted)
        time=try row.decode(Float.self,forKey:.time)
        balance=try row.decode(Float.self,forKey:.balance)
        velocity=try row.decode(Float.self,forKey:.velocity)
        steer=try row.decode(Float.self,forKey:.steer)
        strain=try row.decode(Float.self,forKey:.strain)
        capture=try row.decodeIfPresent(Capture.self,forKey:.capture)
        aim=try row.decodeIfPresent(Aim.self,forKey:.aim)
        result=try row.decodeIfPresent(Result.self,forKey:.result)
        guard valid else {
            throw DecodingError.dataCorrupted(.init(codingPath:decoder.codingPath,debugDescription:"Invalid front-door ling run"))
        }
    }

    @discardableResult
    mutating func step(_ seconds:Float,steer input:Float)->Event? {
        guard result==nil,seconds.isFinite,seconds>0,input.isFinite else {return nil}
        let dt=min(seconds,0.0667),previous=time
        time+=dt
        if let capture {
            let exit:Float=capture.reason == .bite ? 1.38:2.46
            if time-capture.time>=exit {result = .lost;return .lost}
            return nil
        }

        steer=mix(steer,clamp(input,-1,1),1-exp(-12.8*dt))
        let force=load*(assisted ? 1.46:1.89)+steer*1.49
        let resistance=balance*(assisted ? 1.74:1.15)+velocity*(assisted ? 2.34:1.83)
        velocity=clamp(velocity+(force-resistance)*dt,-4,4)
        balance=clamp(balance+velocity*dt,-1.26,1.26)
        let slip=ease(assisted ? 0.80:0.63,1.12,abs(balance))
        let pressure=slip*3.65
        strain=clamp(strain+dt*(pressure-(1-slip)*1.92),0,1)
        let i=index
        if strain>=1 {
            record(.slip,side(i))
            return .slipped
        }
        for attack in 0..<3 {
            if previous<strike(attack) && time>=strike(attack) {
                let target=side(attack)
                let reach=assisted ? Float(0.077):0.104
                let point=bitePoint(attack)
                aim=Aim(attack:attack,point:point,settled:true)
                if distance(heldFish.bite(target),point)<reach {
                    record(.bite,target)
                    return .snatched
                }
                return .miss
            }
        }
        if time>=duration {
            time=duration
            result = .held
            return .held
        }
        if previous<landAt && time>=landAt {return .landing}
        if previous<warning(i) && time>=warning(i) {
            let spot=side(i)
            let centre=neutralBite(spot),observed=heldFish.bite(spot)
            let x=clamp((observed.x-centre.x)*0.23,-0.015,0.015)
            aim=Aim(attack:i,point:centre+V3(x,0,0))
            return .warning
        }
        if previous<liftoff(i) && time>=liftoff(i) {return .leap}
        return nil
    }

    private func bitePoint(_ attack:Int)->V3 {
        guard let aim,aim.attack==attack else {return neutralBite(side(attack))}
        if aim.settled {return aim.point}
        // The body commits to the side of the hold. The neck can still
        // follow a bouncing fish up or down through its short lunge.
        let focus=ease(liftoff(attack)-0.13,strike(attack),time)
        let delta=heldFish.bite(side(attack))-aim.point
        return aim.point+V3(0,clamp(delta.y,-0.20,0.20),clamp(delta.z,-0.065,0.065))*focus
    }
    private func neutralBite(_ side:Side)->V3 {
        let neutral=Fish(p:V3(0,1.162,0.455),yaw:-pi/2,pitch:0,roll:0,phase:0,writhing:0)
        return neutral.bite(side)
    }
    private var heldFish:Fish {
        let b=balance,t=time
        let struggle=ease(0.31,1.04,abs(b))
        let wiggle=0.45+0.22*sin(t*2.25+swing)+struggle*0.42+0.13*abs(steer)
        let lift=0.017*sin(t*3.52+swing)-0.034*struggle+0.024*abs(steer)
        return Fish(p:V3(0.162*steer+0.076*b,1.162+lift,0.455-0.023*abs(steer)),
                    yaw:-pi/2+0.115*steer+0.059*b,pitch:0.49*b+0.036*sin(t*5.2+swing),
                    roll:0.12*steer+0.045*cos(t*3.7),phase:tau*t*2.19+swing,writhing:wiggle)
    }
    private mutating func record(_ reason:Loss,_ side:Side) {
        let fish=heldFish,bird=ordinaryBird
        capture=Capture(reason:reason,side:side,time:time,p:fish.p,yaw:fish.yaw,pitch:fish.pitch,roll:fish.roll,
                        velocity:V3(0.14*velocity+0.16*steer,0.03,0.16),
                        birdStart:bird.p,birdYaw:angle(bird.yaw),birdAir:bird.air)
    }
    var handRelease:Float {
        guard let capture else {return 0}
        return ease(0,0.33,time-capture.time)
    }

    /// For hand release animation the original hand positions cannot keep
    /// chasing the fish once it has left both palms.
    var handFish:Fish {
        guard let h=capture else {return heldFish}
        return Fish(p:h.p,yaw:h.yaw,pitch:h.pitch,roll:h.roll,phase:tau*h.time*2.19+swing,writhing:0.58)
    }
    var fish:Fish {
        guard let capture else {return heldFish}
        let age=time-capture.time
        if capture.reason == .slip && age<1.04 {return dropped(capture,age)}
        let spent=age-(capture.reason == .slip ? 1.04:0)
        let origin=capture.reason == .slip ? dropped(capture,1.04):handFish
        let bird=departure
        let pull=ease(0,0.22,spent)
        let facing=bird.yaw+(capture.side == .left ? 0:pi)
        let trail=origin.yaw+angle(facing-origin.yaw)*pull
        var fish=Fish(p:origin.p,yaw:trail,pitch:mix(origin.pitch,-0.77*capture.side.sign,pull),
                      roll:mix(origin.roll,0.12*sin(spent*9),pull),phase:tau*time*2.62+swing,
                      writhing:mix(0.54,0.90,1-ease(0.32,1.18,spent)))
        // The hooked lip and the hinge take the captured end with them.
        fish.p+=bird.p-fish.bite(capture.side)
        if spent<0.078 {fish.p=lerp(origin.p,fish.p,ease(0,0.078,spent))}
        return fish
    }

    private func dropped(_ loss:Capture,_ time:Float)->Fish {
        let t=min(1.04,time)
        let crouch=ease(0.04,0.48,t)
        let bounce=0.050*sin(ease(0.50,0.82,t)*pi)
        let p=V3(loss.p.x+loss.velocity.x*0.42*ease(0,0.76,t),
                 max(0.059,loss.p.y-4.3*t*t)+bounce,
                 loss.p.z+0.223*ease(0,0.81,t))
        return Fish(p:p,yaw:loss.yaw+0.51*crouch,pitch:loss.pitch*(1-crouch)+0.14*sin(pi*crouch),
                    roll:mix(loss.roll,pi/2.6,crouch),phase:tau*(loss.time+t)*2.5+swing,writhing:0.71-0.43*crouch)
    }

    private static func cubic(_ a:V3,_ b:V3,_ c:V3,_ d:V3,_ t:Float)->V3 {
        let s=1-t
        return a*(s*s*s)+b*(3*s*s*t)+c*(3*s*t*t)+d*(t*t*t)
    }
    static let birdScale:Float=0.86
    private static func standingBill(_ feet:V3,_ yaw:Float,_ nod:Float,_ crouch:Float)->V3 {
        let collar=V2(0.373,0.095)
        let dy:Float=0.0158,dz:Float=0.1065
        let z=collar.y+dz*cos(nod)-dy*sin(nod)
        let y=collar.x+dy*cos(nod)+dz*sin(nod)
        return feet+v3(dir(yaw)*z,y*(1-crouch))*birdScale
    }
    private func driveway(_ side:Side)->V3 {V3(side.sign*1.18,-0.052,1.21)}
    private func firstMark(_ side:Side)->V3 {V3(side.sign*1.42,-0.052,1.78)}
    private func turnout(_ side:Side)->V3 {V3(side.sign*1.39,-0.052,1.63)}

    var bird:Bird {capture==nil ? ordinaryBird:departure}

    private var ordinaryBird:Bird {
        let i=index,k=side(i),s=k.sign,t=time
        if t<landAt {
            let u=sat(t/landAt)
            let feet=firstMark(k),yawEnd=yawOf(-xz(feet))
            let from=V3(s*0.16,1.84,3.02),to=Self.standingBill(feet,yawEnd,-0.08,0.13)
            let p=Self.cubic(from,V3(s*0.46,1.37,2.62),to+up*0.48,to,ease(0,1,u))
            if u>0.97 {
                return Bird(p:firstMark(k),yaw:yawOf(-xz(firstMark(k))),look:0,nod:-0.08,crouch:0.13)
            }
            let yaw=yawOf(xz(firstMark(k)-from))
            return Bird(p:p,yaw:yaw+angle(yawEnd-yaw)*ease(0.36,1,u),
                        pitch:mix(-0.23,0.11,u),bank:s*0.29*sin(pi*u),air:true,
                        beat:3.1*t*tau,spread:1-0.65*ease(0.60,0.99,u))
        }

        if t<liftoff(i) {
            let from=i==0 ? firstMark(k):turnout(side(i-1))
            let to=driveway(k)
            let stop=liftoff(i)-0.30
            let u=sat((t-prior(i))/max(0.01,stop-prior(i)))
            let curve=ease(0,1,u)
            let arc=i==0 ? Float(0.12):0.41
            let p=lerp(from,to,curve)+V3(0,0,arc*sin(pi*curve))
            let tangent=to-from+V3(0,0,arc*pi*cos(pi*curve))
            let toward=yawOf(xz(tangent)),face=yawOf(xz(bitePoint(i)-to))
            let watch=ease(0.02,0.19,u)*(1-ease(0.56,0.98,u))
            let yaw=face+angle(toward-face)*watch
            let step=curve*(i==0 ? 2.65:10.05)*tau
            let load=ease(liftoff(i)-0.35,liftoff(i),t)
            let strut=ease(0,0.16,u)*(1-ease(0.78,1,u))
            let nod=0.20*sin(step-0.56)*strut-0.28*load
            return Bird(p:p,yaw:yaw,step:step,walk:strut,look:0.23*sin(t*2.04)*watch,
                        nod:nod,crouch:load*0.24,bill:0.43*load)
        }

        let aim=bitePoint(i)
        if t<strike(i) {
            let u=sat((t-liftoff(i))/(strike(i)-liftoff(i)))
            let foot=driveway(k),facing=yawOf(xz(aim-foot))
            let from=Self.standingBill(foot,facing,-0.28,0.24)
            let p=Self.cubic(from,from+V3(-s*0.14,0.63,-0.20),aim+V3(s*0.20,0.04,0.116),aim,u)
            return Bird(p:p,yaw:facing,pitch:0.42*sin(pi*u)-0.058*u,bank:s*0.23*sin(pi*u),
                        air:true,beat:tau*(t-liftoff(i))*4.6,spread:mix(0.58,1,sin(pi*u)),
                        bill:ease(0.20,0.79,u))
        }

        let u=sat((t-strike(i))/0.63)
        let feet=turnout(k)
        let yaw0=yawOf(xz(aim-driveway(k))),yaw1=yawOf(-xz(feet))
        let goal=Self.standingBill(feet,yaw1,0.08,0)
        if u>0.96 {
            return Bird(p:feet,yaw:yaw1,nod:0.08,crouch:0.15*(1-u))
        }
        let p=Self.cubic(aim,aim+V3(s*0.15,0.21,0.05),goal+V3(-s*0.11,0.42,-0.11),goal,u)
        return Bird(p:p,yaw:yaw0+angle(yaw1-yaw0)*ease(0.15,1,u),
                    pitch:0.22*sin(pi*u),bank:-s*0.46*sin(pi*u),
                    air:true,beat:tau*(t-strike(i))*4.3,spread:1-0.59*ease(0.59,0.98,u),
                    bill:1-ease(0,0.31,u))
    }

    private var departure:Bird {
        guard let loss=capture else {return ordinaryBird}
        let age=max(0,time-loss.time),s=loss.side.sign
        if loss.reason == .slip && age<1.04 {
            let fish=dropped(loss,1.04)
            let home=driveway(loss.side)
            let facing=yawOf(xz(fish.bite(loss.side)-home))
            if loss.birdAir && age<0.32 {
                let u=ease(0,0.32,age)
                let next=Self.standingBill(home,facing,0,0)
                return Bird(p:lerp(loss.birdStart,next,u),yaw:loss.birdYaw+angle(facing-loss.birdYaw)*u,
                            air:true,beat:tau*age*4.3,spread:mix(0.78,0.31,u))
            }
            let start=age<0.32 ? lerp(loss.birdStart,home,ease(0,0.32,age)):home
            let t=ease(0.33,1.04,age)
            let d=fish.bite(loss.side)
            let step=t*3.9*tau
            let ready=V3(s*0.46,-0.052,0.98)
            if age<0.74 {
                let legs=age>0.32 ? lerp(start,ready,t):start
                let yaw=yawOf(xz(d-legs))
                return Bird(p:legs,yaw:yaw,step:step,walk:ease(0.23,0.41,age),nod:0.32*t,crouch:0.36*t)
            }
            let u=sat((age-0.74)/0.30)
            let p=lerp(ready+V3(-s*0.102,0.21,-0.085),d,ease(0,1,u))
            return Bird(p:p,yaw:yawOf(xz(d-ready)),pitch:-0.40,air:true,
                        beat:t*tau*2.5,spread:0.18,bill:0.9*ease(0,1,u))
        }
        let t=age-(loss.reason == .slip ? 1.04:0)
        let from=loss.reason == .slip ? dropped(loss,1.04).bite(loss.side):handFish.bite(loss.side)
        if loss.reason == .bite && t<0.075 {
            let p=lerp(loss.birdStart,from,ease(0,0.075,t))
            return Bird(p:p,yaw:loss.birdYaw,pitch:0.09,air:true,beat:tau*t*4.6,spread:0.94,bill:1-ease(0,0.075,t)*0.65)
        }
        let u=sat((t-(loss.reason == .bite ? 0.075:0))/1.305)
        let turn=V3(s*1.02,1.91,0.63)
        let exit=V3(s*0.92,2.33,-3.22)
        let path:V3
        if u<0.33 {
            path=Self.cubic(from,from+V3(s*0.36,0.08,0.21),turn+V3(0,-0.22,0.21),turn,u/0.33)
        } else {
            path=Self.cubic(turn,turn+V3(s*0.02,0.32,-0.69),exit+V3(s*0.01,-0.12,1.08),exit,(u-0.33)/0.67)
        }
        let yaw0=loss.reason == .bite ? loss.birdYaw:yawOf(xz(from-driveway(loss.side)))
        let yaw=yaw0+angle(s*pi-yaw0)*ease(0.024,0.43,u)+s*0.40*sin(u*pi)
        let rise=loss.reason == .slip ? ease(0,0.14,u):1
        return Bird(p:path,yaw:yaw,pitch:mix(-0.42,0.30*(1-u),rise),bank:s*0.62*sin(pi*u),air:true,
                    beat:t*tau*4.7,spread:mix(0.18,mix(0.98,0.45,ease(0.28,0.63,u)),rise),bill:0.33,hide:u>0.99)
    }
}
