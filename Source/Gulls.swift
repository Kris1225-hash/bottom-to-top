import Foundation
import simd

struct GullPose {
    var p:V3
    var yaw:Float
    var pitch:Float=0,bank:Float=0
    var look:Float=0,nod:Float=0,stroke:Float=0,flex:Float=0,twist:Float=0
    var fold:Float=0
    var standing=false
    var velocity=V3.zero
    // Use a point on the same bone across the two meshes. Their origins
    // differ by the leg length, which would otherwise cause a Doppler kick.
    var trunk:V3 {standing ? p+up*(0.216*(1-fold)):p}
    var head:V3 {standing ? p+v3(dir(yaw)*0.121,0.403*(1-fold)):p+v3(dir(yaw)*0.231,0.035)}
    mutating func wings(_ clock:Float,_ energy:Float,_ lift:Float=0) {
        // The outer primaries lag the downstroke, fold on recovery and
        // change incidence at the top. A glide holds a little dihedral.
        let wave=cos(clock)
        stroke=clamp(0.074+energy*(wave*0.565+0.055)+lift,-0.45,0.709)
        flex=clamp(-0.035+energy*(sin(clock)*0.33-0.075),-0.462,0.438)
        twist=energy*(0.097*sin(clock)-0.031)
        p.y-=0.027*wave*energy
        pitch+=0.027*energy*sin(clock)
    }
}

// A settled bird has a real foothold. Its first flight starts at those
// feet, climbs along the coast and joins a turn with the same tangent.
// The final half turn has its own approach and flare back to that spot.
struct Roost {
    let feet:V3
    let out:V2
    let length,radius,high,pace,hand,beat,phase:Float
    let facing:Float
    var time:Float?=nil
    var landing:Float?=nil
    var turn:Float=0
    var previous:V3?
    var look:Float=0
    var airborne:Bool {time != nil}
    var side:V2 {right(out)*hand}
    var runTime:Float {(length+2.72)/pace}
    var period:Float {tau*radius/pace}
    var wait:Float {runTime+period*1.5}
    var descent:Float {(length+radius*1.57)/(pace*0.78)}
    init(_ p:V3,_ out:V2,_ run:Float,_ handed:Float,_ k:Float,_ face:Float?=nil) {
        feet=p;self.out=unit(out);length=run;hand=handed
        facing=face ?? yawOf(out)
        radius=11.2+2.6*k;high=7.1+2.5*k;pace=9.8+0.8*k
        beat=3.16+0.23*k;phase=k*3.86
    }
    mutating func rest(_ clock:Float,_ dt:Float,_ who:V2,_ alert:Float)->GullPose {
        let yaw=facing+turn
        let t=clock+phase
        var pose=GullPose(p:feet,yaw:yaw,standing:true)
        let peck=ease(0.85,1,cos(1.38*t))*ease(-0.1,0.45,sin(t*0.59))*(1-alert)
        let aim=angle(yawOf(who-xz(feet))-yaw)
        // One eye follows a passer-by. The bill does not track like a gun.
        let watch=clamp(aim-sign(aim)*0.64,-0.74,0.74)
        let idle:Float=0.42*tanh(4.1*sin(t*1.8))+0.21*cos(t)
        look=mix(look,mix(idle,watch,alert),min(1,dt*13))
        pose.look=look
        pose.nod=0.05*sin(4.35*t)-0.38*peck+0.09*alert
        if let t=time {
            let ready=ease(0,0.12,t)
            pose.yaw+=angle(yawOf(out)-yaw)*ready
            pose.fold=sin(ready*pi)*0.18
            pose.look*=1-ready
            pose.nod*=1-ready
            pose.p.y+=ease(0.09,0.16,t)*0.078
        }
        return pose
    }
    func soar(_ seconds:Float)->GullPose {
        let t=max(0,seconds-0.16)
        let along=pace*t-2.72*(1-exp(-2.55*t))
        let around=max(0,along-length)/radius
        let head=out*cos(around)+side*sin(around)
        let x=radius*(1-cos(around))
        let z=min(length,along)+radius*sin(around)
        let bank = -hand*atan(sq(pace)/(9.81*radius))*ease(length-3,length+4,along)
        let climb=1-exp(-t*0.58)
        let path=xz(feet)+side*x+out*z
        let height=feet.y+0.32+high*climb+climb*0.66*sin(t*0.99+phase)
        let nose=0.33*exp(-t*0.81)+0.045*climb*cos(t*0.99+phase)
        var pose=GullPose(p:v3(path,height),yaw:yawOf(head),pitch:nose,bank:bank)
        let duty=max(1-ease(1.79,2.33,t),ease(0.32,0.8,sin(t*1.25+phase)))
        pose.wings(t*tau*beat,duty)
        pose.look=hand*0.26*ease(0,0.62,around)
        pose.nod = -0.15*climb
        return pose
    }
    func approach(_ seconds:Float,_ from:Float)->GullPose {
        // Leave the circle when heading back towards shore. The first
        // handle lies on that tangent and the second turns into the wind.
        let t=sat(seconds/descent),v=1-t
        let left=side*radius*2
        let a=out*length+left,b=a-out*(descent*pace/3),c=out*4.68
        let offset=a*(v*v*v)+b*(3*v*v*t)+c*(3*v*t*t)
        let delta=(b-a)*(v*v)+(c-b)*(2*v*t)-c*(t*t)
        let start=soar(from)
        let height=mix(start.p.y,feet.y+0.221,ease(0.02,1.01,t))
        let flare=ease(0.75,0.99,t)
        let nose=mix(start.pitch,-0.14,ease(0,0.22,t))+0.44*flare
        let roll=start.bank*(1-ease(0,0.18,t))-hand*0.21*sin(t*tau)
        var pose=GullPose(p:v3(xz(feet)+offset,height),yaw:yawOf(delta),pitch:nose,bank:roll)
        let flap=max(1-ease(0,0.16,t),ease(0.58,0.81,t))
        pose.wings((from+seconds-0.16)*tau*beat,flap*(1-0.64*flare),0.22*flare)
        pose.nod = -0.32
        return pose
    }
    mutating func update(_ dt:Float,_ clock:Float,_ who:V2,_ trigger:Float,_ loud:Bool)->(GullPose,Bool) {
        let range=distance(who,xz(feet))
        let danger=range<max(trigger,loud ? 38:0)
        let away=range>max(14,trigger+4)
        let start=time==nil && danger
        if start {time=0;landing=nil}
        var pose:GullPose
        if let t=time,t>=0.16 {
            let limit=0.16+wait
            if landing==nil && away && t>=limit && (t-limit).truncatingRemainder(dividingBy:period)<dt+0.0005 {
                landing=limit+floor((t-limit)/period)*period
            }
            if let from=landing {
                if t-from>=descent {
                    time=nil;landing=nil
                    turn=angle(yawOf(-out)-facing)
                    pose=rest(clock,dt,who,0)
                } else {pose=approach(t-from,from)}
            } else {pose=soar(t)}
        } else {
            let rate=dt*2.42
            turn-=clamp(turn,-rate,rate)
            pose=rest(clock,dt,who,1-ease(4,11,range))
        }
        if let t=time {time=t+dt}
        if let last=previous,dt>0 {pose.velocity=(pose.trunk-last)/dt}
        previous=pose.trunk
        return (pose,start)
    }
}

// Free birds wheel in opposite directions at different altitudes. Centres
// sit over water. The ferry birds keep alongside the working side of the ship.
struct GullOrbit {
    var centre:V3
    let axis:V2
    let reach:Float,span:Float,rate:Float,phase:Float,lift:Float
    init(_ p:V3,_ axis:V2,_ r:Float,_ span:Float,_ pace:Float,_ phase:Float,_ rise:Float=1.2) {
        centre=p;self.axis=axis;reach=r;self.span=span;rate=pace/r;self.phase=phase;lift=rise
    }
    func pose(_ t:Float)->GullPose {
        let a=rate*t+phase,w=t*0.79+phase*1.4
        let f=axis,r=right(f),ca=cos(a),sa=sin(a)
        let p=centre+v3(f*(reach*sa)+r*(span*ca),lift*sin(w))
        let delta=(f*(reach*ca)-r*(span*sa))*rate
        let height=lift*0.79*cos(w)
        let yaw=yawOf(delta)
        let radius=reach*span
        let bank=atan((radius*rate*rate*rate)/(9.81*max(1,length(delta))))
        var bird=GullPose(p:p,yaw:yaw,pitch:atan2(height,length(delta)),bank:bank)
        bird.velocity=v3(delta,height)
        bird.look = -sign(rate)*0.25
        bird.nod = -bird.pitch-0.21-0.13*cos(a*3+phase)
        let flap=ease(0.18,0.92,0.84*sin(w*1.34)+0.3*cos(a*2.5))
        bird.wings(tau*t*(2.65+0.28*sin(phase))+phase,flap)
        return bird
    }
}

struct GullGround {
    let place:String,origin:V2
    let rests:[Roost]
    let flying:[GullOrbit]
    init(_ place:String,_ p:V3,_ f:V2,_ away:Float,_ rests:[Roost],_ phase:Float=0) {
        self.place=place;self.rests=rests;origin=xz(p)
        let at=p+v3(f*away),across=v3(right(f))
        flying=[
            GullOrbit(at+across*2+up*7.3,f,17.5,15,11.4,phase+0.42,1.44),
            GullOrbit(at-across*9+up*10.5,f,13,13.7,-9.45,phase+3.15),
            GullOrbit(at+across*4+up*15.7,f,23,23.3,11.35,phase+5,1.84),
            GullOrbit(at+across*10+up*5.3,f,19,14.6,-10.4,phase+1.9,0.95)
        ]
    }
    static func places(_ c:Catalog)->[GullGround] {
        var list=[GullGround]()
        func yard(_ x:Float,_ z:Float)->V3 {V3(x,grade(z)+LizardYard.lift(V2(x,z))+0.003,z)}
        let south=V2(0,-1),north=V2(0,1)
        let lizard=[Roost(yard(-6.18,11.28),south,46,-1,0.51,-2.66),
                    Roost(yard(-8.65,4.98),V2(-0.21,-1),42,1,1.33)]
        list.append(GullGround("Lizard Point",yard(-6.18,4.48),south,55,lizard))
        let end=c.keeper!
        var northBirds=[Roost]()
        // Both feet sit across the top of the eighth full flag. Match
        // the stepped wall mesh and its turn, including alternating slabs.
        for slab in end.dykes where abs(slab.p.y-end.post.y-14.7)<0.02 {
            let x=slab.p.x-end.post.x
            if !(abs(x-8.5)<0.1 || abs(x+3.5)<0.1) {continue}
            let f=slab.across
            let a=c.groundMesh(slab.p-f*2),b=c.groundMesh(slab.p+f*2)
            let feet=v3(slab.p-f*0.049,mix(a,b,0.48775)+1.0658)
            let sign:Float=x<0 ? -1:1
            northBirds.append(Roost(feet,north,41,sign,sign<0 ? 1.1:0.23,pi*0.5*sign))
        }
        list.append(GullGround("Dunnet Head",v3(end.point(0,14.7),end.height),north,47,northBirds,1.35))
        for j in c.world.landings {
            let a=Roost(j.at(1.588,3.84,0.097),j.outward,25,1,0.31)
            let b=Roost(j.at(1.588,-3.36,0.097),j.outward,30,-1,1.5)
            let quay:[Roost]=j.port == .penryn ? FishQuay.gullFeet.enumerated().map {i,p in
                // Follow the inlet southeast past the two high headlands.
                let aim=V2(i==0 ? 1.15:i==2 ? 0.19:-0.06,-1)
                return Roost(p,aim,23.0+Float(i)*4,i==2 ? 1:-1,0.21+Float(i)*0.58)
            }:[]
            list.append(GullGround(j.title,j.at(0),j.outward,38,[a,b]+quay,Float(list.count)))
        }
        for d in c.world.districts {
            for (place,p,out) in [(d.port,d.mainBoat,d.mainOut),(d.localPier,d.origin+d.boat,d.outward)] {
                let f=unit(out)
                // When there's a jetty it has its own lower flight line.
                let alongside=c.world.landings.contains{distance_squared($0.point,p)<sq(72)}
                if !alongside {
                    list.append(GullGround(place,v3(p,0.95),f,43,[],Float(list.count)))
                }
            }
        }
        return list
    }
}

final class Seabirds {
    let places:[GullGround]
    private(set) var active:Int?
    private(set) var perches=[Roost]()
    private(set) var birds=[GullPose]()
    private(set) var serial=0
    private(set) var caller:Int?
    private(set) var kind=0
    private(set) var quiet:Float=0
    private var dice=RNG(44973)
    private var afloat=false
    var hidden=false
    init(_ c:Catalog) {
        places=GullGround.places(c)
        birds.reserveCapacity(10)
    }
    func reset() {
        quiet=0;caller=nil;active=nil;afloat=false
        perches.removeAll(keepingCapacity:true)
        birds.removeAll(keepingCapacity:true)
        dice=RNG(44973)
    }
    func choose(_ who:V2) {
        if let id=active,distance_squared(who,places[id].origin)<sq(220) {return}
        active=nil
        for (i,ground) in places.enumerated() where abs(who.y-ground.origin.y)<188 &&
            distance_squared(who,ground.origin)<sq(188) {
            active=i
            perches=ground.rests
            quiet=dice.range(1.9,5.7);caller=nil
            break
        }
    }
    func castOff(_ trip:Passage,_ clock:Float) {
        let p=trip.boat,f=trip.direction
        let r=right(f)
        // Stay outside the wheelhouse and the funnel, bank into the wake.
        for i in 0..<4 {
            let sign:Float=i%2==0 ? -1:1
            let k=Float(i)
            let pos=p+r*(sign*(13.8+1.5*k))-f*(11.8-3*k)
            let orbit=GullOrbit(v3(pos,5.4+1.9*k),f,16.5,5.6,sign*(10.3+0.55*k),1.7*k,1.14)
            birds.append(orbit.pose(clock))
        }
    }
    private func call(_ id:Int,_ voice:Int,_ delay:Float) {
        serial=serial==Int.max ? 1:serial+1
        caller=id;kind=voice;quiet=delay
    }
    func step(_ g:Game,_ dt:Float) {
        if hidden {return}
        let who=g.state.pos
        let clock=g.state.clock
        birds.removeAll(keepingCapacity:true)
        quiet=max(-1,quiet-dt)
        if let trip=g.passage {
            if !afloat {afloat=true;caller=nil;quiet=2.71;active=nil}
            castOff(trip,clock)
        } else {
            afloat=false
            choose(who)
            guard let zone=active else {
                caller=nil
                if !perches.isEmpty {perches.removeAll(keepingCapacity:true)}
                return
            }
            let near=g.state.driving ? min(21,7+abs(g.state.speed)*0.59):2.34+min(4,length(g.state.velocity))*0.52
            let loud=g.hornClock>0.15
            var newVoice:Int?
            for i in perches.indices {
                let (pose,lift)=perches[i].update(dt,clock,who,near,loud)
                if lift && newVoice==nil {newVoice=i}
                birds.append(pose)
            }
            if let i=newVoice {call(i,1,dice.range(7.9,13.5))}
            for orbit in places[zone].flying {birds.append(orbit.pose(clock))}
        }
        if quiet<=0 && !birds.isEmpty {
            let dark=g.state.hours<5 || g.state.hours>21.5
            let skip=dark && dice.chance(0.79)
            if skip {quiet=dice.range(10,17)}
            else {
                let n=dice.int(birds.count)
                call(n,birds[n].standing || dice.chance(0.56) ? 0:2,dice.range(8.8,17.4))
            }
        }
    }
}
