import Foundation
import simd

// The two cleats take up slack in opposite directions. The physical
// cargo and the HUD sample the same clock, including after a reload.
struct FlowerBox:Codable,Equatable {
    static let job=12
    let east:Bool
    private(set) var straps=0
    private(set) var travelling=false
    private(set) var timer:Float=0
    private(set) var jam:Float=0
    private(set) var lean=V2.zero
    private(set) var spring=V2.zero
    private(set) var stress:Float=0
    var width:Float {straps==0 ? 0.155:0.122}
    var line:Float {straps==0 ? 0.318:0.693}
    var cursor:Float {0.5-0.49*cos(timer*(straps==0 ? 2.97:3.64))}
    var green:Bool {jam<=0 && abs(cursor-line)<=width}
    var secure:Bool {straps>=2}
    init(east:Bool){self.east=east}
    mutating func mount() {travelling=true;timer=0;jam=0;straps=0}
    mutating func release() {
        travelling=false;straps=0;timer=0;jam=0
        stress=0;lean = .zero;spring = .zero
    }
    mutating func tug()->Bool {
        guard travelling && !secure && jam<=0 else {return false}
        if !green {jam=0.474;return false}
        straps+=1;timer=0;jam=0.125
        return true
    }
    // Acceleration is in chassis coordinates, left/right then fore/aft.
    // A latched strap can resist lateral load (roll) and another restrains
    // lengthwise slip. Treat impacts separately in Game.impact.
    mutating func update(_ dt:Float,_ force:V2,_ speed:Float,_ loose:Float)->Float {
        guard travelling else {return 0}
        jam=max(0,jam-dt)
        if abs(speed)<0.86 {timer+=dt}
        let buckle:Float=Float(straps)*0.5
        let forceLimit=V2(straps>0 ? 19.2:5.6,secure ? 27:11.4)
        let load=simd_clamp(force/forceLimit,V2(repeating:-2.4),V2(repeating:2.4))
        let flutter=ease(16,32,abs(speed))*(1-buckle)
        let target=load*(1-0.59*buckle)
        let k=44+92*buckle
        spring+=dt*((target-lean)*k-spring*(7.7+9*buckle))
        lean+=spring*dt
        let stressNow=length(lean)+flutter*0.78+loose*0.74
        stress=mix(stress,stressNow,1-exp(-dt*9))
        let bruise=max(0,stress-0.71)
        let rattle=ease(6,18,abs(speed))*(1-buckle)
        return (bruise*bruise*17+bruise*3.8+rattle*0.72+flutter*3.8)*dt
    }
}

extension Game {
    var securingFlowers:Bool {
        guard state.driving,let box=state.job?.flowers else {return false}
        return box.travelling && !box.secure && abs(state.speed)<0.86
    }
    func fastenStrap(){
        guard var job=state.job,var box=job.flowers,box.jam<=0 else {return}
        if box.tug() {
            sound?(.couple)
            emit("Strap \(box.straps)/2 secured")
            say(box.secure ? "Straps tight • make for the airfield":"One secure • catch the second band",1.48)
        } else {
            say("Slipped • wait for the green band",1.12)
            sound?(.wrong)
        }
        job.flowers=box;state.job=job
    }
    func jostle(_ dt:Float,_ sideways:Float,_ braking:Float,_ bounce:Float){
        guard var task=state.job,task.id==FlowerBox.job,var box=task.flowers else {return}
        let last=box.stress
        let loss=box.update(dt,V2(sideways,braking),state.speed,bounce)
        if last<0.89 && box.stress>=0.89 && noticeClock<=0 {
            say(box.secure ? "Easy on the bends • petals bruising":"Flowers working loose • stop and tie down",1.84)
            sound?(.wrong)
        }
        task.quality=max(0,task.quality-loss)
        task.flowers=box;state.job=task
    }
}

// The island post twin does a circuit after dispatch. Time is in the
// road book. No per-frame integrator can drift out of sync with the strip.
struct PostFlight {
    enum Phase:String {
        case parked="ON STAND",taxi="TAXI",roll="TAKEOFF",out="CLIMB",air="OVER THE SOUND"
        case final="FINAL",brake="LANDING",back="TAXI IN"
    }
    static let taxi:Float=9,runway:Float = -538,stand:Float = -488
    static let start:Float=1.45,west:Float=906,east:Float=1182
    static let turnTime:Float=pi*25/taxi
    static let turnOut:Float=start+7.8
    static let roll:Float=turnOut+turnTime
    static let lift:Float=roll+10
    static let radius:Float=650,cruise:Float=58,high:Float=149
    static let turnAir:Float=pi*radius/cruise
    // 12 seconds at 36...58 m/s plus 12 seconds at 58. Approach
    // decelerates from 58 to 34 over a 1256 metre final straight.
    static let westArc:Float = -376,eastArc:Float=2391
    static let first:Float=lift+24
    static let second:Float=first+turnAir+(eastArc-westArc)/cruise
    static let approach:Float=second+turnAir
    static let touch:Float=approach+1256/46
    static let braking:Float=(east-880)/21.5
    static let turnIn:Float=touch+braking
    static let returnLeg:Float=turnIn+turnTime
    static let stop:Float=returnLeg+(east-960)/taxi+2
    static let duration:Float=stop+3

    let p:V3
    let yaw,pitch,bank,rpm,speed,rotor:Float
    let phase:Phase

    init(_ clock:Float) {
        let t=clamp(clock,0,Self.duration)
        var x:Float=960,z=Self.stand,y:Float=0
        var v:Float=0,nose:Float=0,lean:Float=0
        var bearing:Float = -pi/2
        var stage:Phase = .parked
        let start=Self.start,lift=Self.lift,roll=Self.roll,end=Self.stop
        let ground=Self.taxi
        if t<start {
            stage = .parked
        } else if t<Self.turnOut {
            stage = .taxi
            let d=t-start
            v=ground*sat(d/3.6)
            x-=d<3.6 ? v*d*0.5:ground*(d-1.8)
        } else if t<roll {
            stage = .taxi
            let angle=pi*(t-Self.turnOut)/Self.turnTime
            x=Self.west-25*sin(angle);z = -513+25*cos(angle)
            v=ground;bearing = -pi/2-angle
        } else if t<lift {
            stage = .roll
            let d=t-roll
            v=ground+2.7*d;x=Self.west+0.5*(ground+v)*d
            z=Self.runway;bearing=pi/2
            nose=0.104*ease(lift-2.23,lift,t)
        } else if t<Self.first {
            stage = .out
            let d=t-lift
            v=36+min(1,d/12)*22
            x=1131+(d<12 ? (36+v)*0.5*d:564+(d-12)*58)
            bearing=pi/2;z=Self.runway
            let a:Float=Self.high/20
            // Blend the vertical rate at rotation and at cruise level.
            y=d<2 ? d*d*a/4:d<18 ? (d-1)*a:Self.high-sq(24-d)*a/12
            nose=0.104+0.087*ease(0,3.4,d)-0.166*ease(14,24,d)
        } else if t<Self.approach {
            stage = .air
            let a=Self.first,b=Self.second,turn=Self.turnAir
            v=Self.cruise;y=Self.high;nose=0.025
            if t>=a+turn && t<b {
                x=Self.eastArc-(t-a-turn)*v
                z=Self.runway+2*Self.radius;bearing = -pi/2
            } else {
                let right=t<b
                let d=t-(right ? a:b),angle=d*pi/turn
                let sign:Float=right ? 1:-1
                x=(right ? Self.eastArc:Self.westArc)+sign*Self.radius*sin(angle)
                z=Self.runway+Self.radius*(1-sign*cos(angle))
                bearing=sign*pi/2-angle
                lean=atan(v*v/(9.81*Self.radius))*ease(0,2.8,d)*ease(0,2.8,turn-d)
            }
        } else if t<Self.touch {
            stage = .final
            let d=Self.touch-t,u=d/(Self.touch-Self.approach)
            v=34+24*u
            x=880-d*(34+v)*0.5
            z=Self.runway;bearing=pi/2
            // Cubic flare, with continuous velocity at either end.
            y=Self.high*u*u*(3-2*u)
            nose=0.077-0.156*ease(0,0.45,u)+0.104*ease(0.51,1,u)
        } else if t<Self.turnIn {
            stage = .brake
            let d=t-Self.touch
            v=34-25*d/Self.braking
            x=880+(34+v)*0.5*d
            z=Self.runway;bearing=pi/2
            nose=0.077*(1-ease(0.23,2.56,d))
        } else if t<Self.returnLeg {
            stage = .back
            let angle=pi*(t-Self.turnIn)/Self.turnTime
            x=Self.east+25*sin(angle);z = -513-25*cos(angle)
            v=ground;bearing=pi/2-angle
        } else if t<end {
            stage = .back
            let d=end-t
            v=ground*sat(d/4)
            x+=d<4 ? d*v*0.5:ground*(d-2)
        }
        let idle=ease(0,start,t)*(1-ease(end,end+3,t))
        let power=ease(roll-1.1,roll+1.5,t)*(1-ease(lift+13,lift+22,t))
        let cruise=ease(lift+12,lift+23,t)*(1-ease(Self.approach,Self.touch,t))
        let brake=0.39*ease(Self.touch-8,Self.touch-2,t)*(1-ease(Self.touch+2,Self.turnIn,t))
        let r=idle*1050+power*1340+cruise*930+brake*1060
        // Time integral of smoothstep. Render a lower apparent rotation
        // rate at 60 Hz to keep opposite blades from aliasing backwards.
        func spun(_ x:Float,_ w:Float)->Float {
            let u=sat(x/w)
            return w*u*u*u*(1-0.5*u)+max(x-w,0)
        }
        let turn=spun(t,start)-spun(t-end,3)
        let full=spun(t-roll+1.1,2.6)-spun(t-lift-13,9)
        let flight=spun(t-lift-12,11)-spun(t-Self.approach,Self.touch-Self.approach)
        let arrival=spun(t-Self.touch+8,6)-spun(t-Self.touch-2,Self.braking-2)
        rotor=(turn*5.1+full*6.53+flight*4.52+arrival*2.01)*tau
        p=v3(Scilly.centre+V2(x,z),IslandStrip.h+y)
        yaw=angle(bearing);pitch=nose;bank=lean;rpm=r;speed=v;phase=stage
    }
}

extension Run {
    var flightTime:Float {max(0,clock-(dispatched ?? clock))}
    var flight:PostFlight {PostFlight(flightTime)}
}
extension Game {
    var atAirfield:Bool {
        !state.driving && state.job==nil && state.law.level==0 && Scilly.owns(state.pos) &&
        distance_squared(state.pos,IslandStrip.threshold)<sq(137)
    }
    var departureInView:Bool {
        guard atAirfield,let time=state.dispatched else {return false}
        let t=state.clock-time
        return t>=0 && (t<PostFlight.lift+12.8 || (t>PostFlight.touch-12 && t<PostFlight.duration))
    }
    func trackFlight(_ input:Control) {
        if flightView && (!departureInView || abs(input.gas)+abs(input.steer)>0.16 || input.jump || input.run || length(input.movement ?? .zero)>0.14) {
            flightView=false
        }
    }
}
