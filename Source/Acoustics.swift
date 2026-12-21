import Foundation
import simd

// The listener rides with the player. Only the stereo axis follows the
// camera, so an orbit or a glance back cannot shift an engine's pitch.
struct PassingCar {
    var key:UInt64=0
    var pitch:Float=62
    var body:Float=0
    var spray:Float=0
    var side:Float=0
    var weight:Float {body+spray*0.25}
    init() {}
    init(_ car:Traffic,_ s:Run,_ axis:V2) {
        let delta=car.p-s.pos
        let separation=length(delta)
        guard separation<74 else {return}
        let toward=delta/max(0.25,separation)
        let velocity=s.driving ? s.direction*s.speed+right(s.direction)*s.slide:s.velocity
        let listener=343+dot(toward,velocity)
        let source=343+dot(toward,dir(car.yaw))*car.speed
        let bend=clamp(listener/max(200,source),0.64,1.62)
        let motion=ease(0.6,27,car.speed)
        let range=(1-ease(44,74,separation))/sqrt(1+sq(separation/6.75))
        let level=range*(s.driving ? 0.61:1)
        // These two per-driver values survive lane and junction changes.
        key=1+(UInt64(car.wanted.bitPattern)<<24)+UInt64(car.color & 0xffffff)
        side=dot(toward,axis)*0.84
        pitch=(42+min(car.speed,42)*2.43)*car.model.tone*bend
        body=level*(0.014+0.025*motion)*(car.model == .truck ? 1.26:1)
        spray=level*ease(1.1,22,car.speed)*(0.084+s.wet*0.092)
    }
}

// Two independent passing engines, rain on the road and breaking surf.
// Nothing in this block runs on the real-time audio thread.
struct SoundField {
    var near=PassingCar(),far=PassingCar()
    var surf:Float=0,rain:Float=0
    var sounds=LocalSounds()
    var works=ForgeSound()
    var plane=Propellers()
    var rail=BranchAudio()
    init() {}
    init(_ g:Game,_ view:Viewpoint?) {
        let s=g.state
        let axis=view.map{unit(xz($0.horizontal))} ?? right(s.direction)
        if g.passage != nil {surf=0.87;return}
        guard g.desk==nil && g.recorder==nil else {return}
        works=ForgeSound(g,axis)
        if SteelEnd.near(s.pos,164) {rail=BranchAudio(s,axis)}
        if Scilly.owns(s.pos),s.dispatched != nil {plane=Propellers(g,axis)}
        let inside=OldFerry.inside(s.pos) || Coinage.underRoof(s.pos) || SoundWatch.inside(s.pos) || MeltShop.inside(s.pos) || g.catalog.studio(s.pos)?.inside(s.pos)==true
        let shelter:Float=inside ? 0.08:s.driving ? 0.68:1
        rain=s.rain*shelter
        surf=(1-ease(13,125,inlet(s.pos)))*shelter
        sounds=LocalSounds(g,axis,shelter)
        guard !inside else {return}
        for car in g.traffic {
            if distance_squared(s.pos,car.p)>=sq(74) {continue}
            let voice=PassingCar(car,s,axis)
            if voice.weight>near.weight {far=near;near=voice}
            else if voice.weight>far.weight {far=voice}
        }
    }
}

// Smooth the oscillator, gain and pan independently. Swapping distance
// order must never restart either car or pitch-bend one into the other.
private struct PassingVoice {
    var target=PassingCar()
    var pitch:Float=60,phase:Float=0
    var body:Float=0,spray:Float=0,side:Float=0
    var low:Float=0,high:Float=0
    var random:UInt32=0
    mutating func aim(_ car:PassingCar) {
        if car.key != target.key && car.key != 0 && body<0.0002 {
            pitch=car.pitch;side=car.side
        }
        target=car
    }
    mutating func next(_ dt:Float)->V2 {
        if target.key==0 && body<0.00001 && spray<0.00003 {return .zero}
        body+=(target.body-body)*0.00112
        spray+=(target.spray-spray)*0.00113
        if target.key != 0 {
            pitch+=(target.pitch-pitch)*0.002
            side+=(target.side-side)*0.00148
        }
        random=random &* 1664525 &+ 1013904223
        let white=Float(random>>9)*(1/4194304)-1
        low+=(white-low)*0.058
        high+=(white-high)*0.36
        phase+=pitch*dt
        if phase>=1 {phase-=1}
        let piston=sin(tau*phase)+0.41*sin(2*tau*phase)+0.23*sin(3*tau*phase+low*0.3)
        let tone=piston*body+(high-low)*spray
        return V2(tone*(1-side),tone*(1+side))
    }
}

struct StreetSound {
    private var a=PassingVoice(random:6137),b=PassingVoice(random:18467)
    private var sky=V2.zero,water=V2.zero,foam=V2.zero
    private var seed:UInt32=995431
    private var surf:Float=0,rain:Float=0,lfo:Float=0
    private var places=PlaceVoice()
    private var works=ForgeVoice()
    private var plane=TwinVoice()
    private var rail=BranchVoice()
    mutating func set(_ field:SoundField) {
        let sameA=field.near.key != 0 && field.near.key==a.target.key
        let sameB=field.near.key != 0 && field.near.key==b.target.key
        if sameB || (!sameA && field.far.key != 0 && a.target.key==field.far.key) {
            a.aim(field.far);b.aim(field.near)
        } else {a.aim(field.near);b.aim(field.far)}
        places.set(field.sounds)
    }
    mutating func next(_ field:SoundField,_ dt:Float)->V2 {
        let traffic=a.next(dt)+b.next(dt)
        var out=traffic+places.next(dt)+works.next(field.works,dt)
        out+=plane.next(field.plane,dt)+rail.next(field.rail,dt)
        surf+=(field.surf-surf)*0.000126
        rain+=(field.rain-rain)*0.00018
        guard surf>0.0001 || rain>0.0001 else {return out}
        seed=seed &* 1664525 &+ 1013904223
        let left=Float(seed>>9)*(1/4194304)-1
        seed=seed &* 1664525 &+ 1013904223
        let white=V2(left,Float(seed>>9)*(1/4194304)-1)
        sky+=(white-sky)*0.43
        water+=(white-water)*0.023
        foam+=(white-foam)*0.15
        lfo+=dt*0.112
        if lfo>1 {lfo-=1}
        let cycle=V2(sin(lfo*tau),sin(lfo*tau-0.57))*0.5+0.5
        let tide=cycle*cycle
        out+=((0.046+0.052*tide)*water+0.024*tide*(foam-water))*surf
        out+=((sky-water)*0.026+(white-sky)*0.011)*rain
        return out
    }
}

// The wheel cadence follows the same shaft angle the GPU sees. The
// clock towers strike their quarters in local game time. Store event
// counters in the frame snapshot, never in a mutable audio callback.
struct LocalSounds {
    var bells=V2.zero,iron=V2.zero
    var quarter=0,tooth=0
    init() {}
    init(_ g:Game,_ axis:V2,_ shelter:Float) {
        let s=g.state
        func level(_ p:V2,_ distance:Float,_ inner:Float)->V2 {
            let delta=p-s.pos
            if length_squared(delta)>sq(distance) {return .zero}
            let pan=dot(axis,unit(delta))*0.71
            let volume=(1-ease(inner,distance,length(delta)))*shelter
            return V2(1-pan,1+pan)*volume
        }
        for p in g.catalog.bells {bells+=level(p,164,22)}
        iron=level(g.catalog.windingHouse,69,13)
        tooth=Int(s.clock*Catalog.wheelRate*(8/tau))
        quarter=Int(s.hours*4)%96
    }
}

// Identical voices at the physical source, in the headphones and on the
// sequencer. Strike intervals come from the local mechanism or the beat.
struct LocationInstrument {
    private var decay:Float=0,metal:Float=0
    private var bell=V4.zero,anvil=V2.zero
    private var hz:Float=228
    private var rattle:UInt32=1904
    mutating func bronze(_ frequency:Float) {
        hz=frequency;decay=1;bell = .zero
    }
    mutating func iron() {metal=1;anvil = .zero}
    mutating func next(_ dt:Float,_ idle:Bool=false)->V2 {
        var pair=V2.zero
        if decay>0.001 {
            bell+=V4(0.501,1,1.197,2.029)*(hz*dt)
            bell-=floor(bell)
            let spectrum=sin(bell*tau)
            let tone=dot(spectrum,V4(0.37,0.64,0.34*decay,0.39*decay))
            pair.y=tone*decay
            decay*=1-1.15*dt
        }
        if idle || metal>0.001 {
            rattle=rattle &* 1664525 &+ 1013904223
            let noise=Float(rattle>>9)*(1/4194304)-1
            anvil+=V2(112.2,734.6)*dt
            anvil-=floor(anvil)
            let ring=sin(anvil*tau)
            pair.x=(ring.x*0.69+ring.y*0.28+noise*metal*0.63)*metal
            if idle {pair.x+=ring.x*0.105}
            metal*=1-12.8*dt
        }
        return pair
    }
}

private struct PlaceVoice {
    private var last=LocalSounds()
    private var bellGain=V2.zero,gearGain=V2.zero
    private var started=false
    private var instrument=LocationInstrument()
    mutating func set(_ sounds:LocalSounds) {
        if started && sounds.quarter != last.quarter && sounds.bells.max()>0 {
            instrument.bronze((sounds.quarter&3)==0 ? 195.998:293.665)
        }
        if started && sounds.tooth != last.tooth && sounds.iron.max()>0 {instrument.iron()}
        started=true;last=sounds
    }
    mutating func next(_ dt:Float)->V2 {
        bellGain+=(last.bells-bellGain)*0.00176
        gearGain+=(last.iron-gearGain)*0.001
        if gearGain.max()<0.000001 && bellGain.max()<0.000001 {return .zero}
        let notes=instrument.next(dt,gearGain.max()>0.00001)
        return gearGain*(notes.x*0.065)+bellGain*(notes.y*0.058)
    }
}

struct Microphone {
    var iron=false
    var pan:Float=0,signal:Float=0
    var strike=0
    init(_ tape:FieldRecorder) {
        iron=tape.iron;pan=tape.side
        signal=tape.signal
        strike=tape.pulse
    }
}

struct Headphones {
    private var voice=LocationInstrument()
    private var last:Microphone?
    private var volume:Float=0,side:Float=0
    mutating func set(_ current:Microphone?) {
        defer {last=current}
        guard let current else {return}
        if last==nil || current.iron != last?.iron {voice=LocationInstrument()}
        if current.strike != last?.strike || current.iron != last?.iron {
            if current.iron {voice.iron()}
            else {voice.bronze(current.strike%2==0 ? 293.665:391.995)}
        }
    }
    mutating func next(_ dt:Float,_ hiss:Float)->V2 {
        guard last != nil || volume>0.0001 else {return .zero}
        volume+=((last?.signal ?? 0)-volume)*0.0012
        side+=((last?.pan ?? 0)-side)*0.0012
        let pair=voice.next(dt,last?.iron==true)
        let source=pair.x*0.29+pair.y*0.181
        let monitored=clamp(source*volume,-0.24,0.24)+hiss*min(1,volume)*0.012
        return V2(1-side,1+side)*monitored
    }
}

// Fixed transformers behind the brick piers and a moving three-phase
// motor. The camera hears the wire rope pan with the bridge's trolley.
struct ForgeSound {
    var furnaces:Float=0
    var motor:Float=0
    var side:Float=0
    var lift:Float=0
    init() {}
    init(_ g:Game,_ axis:V2) {
        let p=g.state.pos
        guard distance_squared(p,MeltShop.center)<sq(47) else {return}
        let opening=MeltShop.door
        let outside=(1-ease(0,32,distance(p,opening)))*(1-ease(5,15,abs(p.x-opening.x)))
        furnaces=MeltShop.inside(p) ? 1:0.56*outside
        guard let machine=g.crane else {return}
        side=clamp(dot(machine.trolley,axis)*0.091,-0.75,0.75)
        motor=sat(length(machine.velocity)/5.42)
        if machine.operating {lift=sin(machine.cycle*pi)*(machine.carried ? 1:0.79)}
    }
}
private struct ForgeVoice {
    var bed:Float=0,motor:Float=0,lift:Float=0,side:Float=0
    var hum:Float=0,phase:Float=0,lfo:Float=0
    var seed:UInt32=57321
    var rumble=V2.zero,metal=V2.zero
    mutating func next(_ target:ForgeSound,_ dt:Float)->V2 {
        guard target.furnaces>0 || bed>0.00001 else {return .zero}
        bed+=(target.furnaces-bed)*dt*6.4
        motor+=(target.motor-motor)*dt*31
        lift+=(target.lift-lift)*dt*52
        side+=(target.side-side)*dt*23
        hum+=dt*50;hum-=floor(hum)
        lfo+=dt*0.361;lfo-=floor(lfo)
        phase+=dt*(66+motor*79+lift*154);phase-=floor(phase)
        seed=seed &* 1664525 &+ 1013904223
        let noise=V2(Float(seed&65535)/32768-1,Float(seed>>16)/32768-1)
        rumble+=(noise-rumble)*0.022
        metal+=(noise-metal)*0.25
        let flame=rumble*(0.19+sin(tau*lfo)*0.057)+metal*0.014
        let transformer:Float=0.012*sin(tau*hum)+0.007*sin(2*tau*hum)
        let whine:Float=0.042*sin(tau*phase)+0.014*sin(tau*phase*4)
        let wheel=(whine+0.031*metal)*(motor+lift)
        return (flame+transformer+wheel*V2(1-side,1+side))*bed
    }
}

// A two-blade beat and separate firing harmonics for the two piston
// engines. Use the relative radial speed of the plane and the listener.
struct Propellers {
    var pitch:Float=39
    var gain=V2.zero
    init(){}
    init(_ g:Game,_ rightward:V2){
        let s=g.state,f=s.flight
        guard f.rpm>0 else {return}
        let ear=g.flightView ? f.tower.eye:v3(s.pos,g.catalog.contactY(s.pos)+1.59)
        let rel=f.p-ear
        let d=length(rel)
        if d>692 {return}
        let closing=dot((g.flightView ? .zero:s.driving ? s.direction*s.speed:s.velocity)-dir(f.yaw)*f.speed,unit(xz(rel)))
        pitch=f.rpm/30*343/(343-clamp(closing,-94,94))
        let level=(1-ease(287,692,d))*43/max(48,d+23)*(0.053+0.096*f.rpm/2400)*ease(0,845,f.rpm)
        let pan=dot(rightward,unit(xz(rel)))*0.78
        gain=V2(1-pan,1+pan)*level
    }
}
private struct TwinVoice {
    var phase=V2.zero
    var hz:Float=38
    var gain=V2.zero
    mutating func next(_ t:Propellers,_ dt:Float)->V2 {
        if t.gain == .zero && gain.x+gain.y<0.00001 {return .zero}
        gain+=(t.gain-gain)*(dt*54)
        hz+=(t.pitch-hz)*(dt*74)
        phase+=V2(1,1.009)*hz*dt
        if phase.x>=2 {phase.x-=2}
        if phase.y>=2 {phase.y-=2}
        func blade(_ phase:Float)->Float {
            let a=phase*tau
            let pulse=sin(a)+0.45*sin(a*2+0.12)+0.203*sin(a*4+0.38)
            return pulse+0.42*sin(a*1.5)+0.224*sin(a*3)
        }
        let left=blade(phase.x),right=blade(phase.y)
        return gain*(V2(left,right)*0.16+V2(repeating:(left+right)*0.34))
    }
}

// Compute source positions per picture, leaving the audio thread with
// three oscillators and one filtered noise stream. The two bogies on each
// car cross the same joints, 2.22 m between the axles in a pair.
struct BranchAudio {
    var gain=V2.zero,horn=V2.zero
    var pitch:Float=39,run:Float=0,joint:Float=0,air:Float=0
    init(){}
    init(_ s:Run,_ axis:V2) {
        let train=BranchTrain(s.railAge)
        guard train.here else {return}
        let t=train.elapsed
        let ramp=train.returning ? BranchTrain.returnAt+BranchTrain.travel-t:t-1.64
        let speed=clamp(ramp*1.25,0,15)
        let velocity=V2(train.returning ? speed:-speed,0)
        let listener=s.driving ? s.direction*s.speed:s.velocity
        func stereo(_ d:V2)->V2 {
            let pan=dot(axis,unit(d))*0.67
            let level=(1-ease(76,166,length(d)))*15/max(15,length(d)+8)
            return V2(1-pan,1+pan)*level*(s.driving ? 0.62:1)
        }
        let dir=train.centre(!train.returning)-s.pos
        let closing=dot(listener-velocity,unit(dir))
        let doppler=343/(343-clamp(closing,-85,85))
        run=ease(0,13,speed)
        let pull=train.returning ? 0.37:1-ease(10,13,ramp)
        pitch=(39+pull*ease(0.1,3.3,ramp)*25+17*run)*doppler
        let tunnel=1-ease(77,125,train.offset)
        for lead in [true,false] {
            let car=train.centre(lead)
            gain+=stereo(car-s.pos)*(0.014+0.032*run+0.013*sat(ramp)*pull)*tunnel
            if speed<0.3 {continue}
            for z:Float in [-6.95,-4.73,4.73,6.95] {
                let u=abs((car.x+z)/16.1)
                let far=abs(u-u.rounded())*16.1
                joint+=exp(-far*2.97)*min(1,speed/4)*0.61
            }
        }
        if train.running {
            let q=train.returning ? t-BranchTrain.finish+1.12:t-0.28
            air=ease(0,0.06,q)*(1-ease(0.48,0.94,q))
            if !train.returning {
                // Give a short two-tone before entering the portal.
                let a=t-6.24
                let envelope=ease(0,0.064,a)*(1-ease(0.48,0.571,a))
                let b=ease(0.599,0.642,a)*(1-ease(0.893,1.006,a))
                horn=stereo(dir)*(envelope+b)*0.062
            }
        }
    }
}
private struct BranchVoice {
    var phase:Float=0,whistle=V2.zero,hz:Float=39
    var gain=V2.zero,horn=V2.zero,low:Float=0,hiss:Float=0,click:Float=0
    var seed:UInt32=49263
    mutating func next(_ field:BranchAudio,_ dt:Float)->V2 {
        if field.gain == .zero && (gain.x+gain.y+horn.x+horn.y)<0.00001 {return .zero}
        gain+=(field.gain-gain)*(dt*33)
        horn+=(field.horn-horn)*(dt*87)
        hz+=(field.pitch-hz)*(dt*52)
        click+=(field.joint-click)*(dt*142)
        phase+=dt*hz
        if phase>=1 {phase-=1}
        whistle+=V2(312,411)*dt
        if whistle.x>=1 {whistle.x-=1}
        if whistle.y>=1 {whistle.y-=1}
        seed=seed &* 1664525 &+ 1013904223
        let noise=Float(seed>>9)*(1/4194304)-1
        low+=(noise-low)*0.041;hiss+=(noise-hiss)*0.272
        let a=tau*phase
        let rumble=sin(a)+0.44*sin(2*a+0.91)+0.17*sin(4*a)
        let axle=click*(low*5.1+sin(6*a)*0.47)+field.run*(hiss-low)*0.61
        let breath=field.air*((hiss-low)*2.06+0.71*(noise-hiss))
        let signal=sin(tau*whistle.x)+0.78*sin(tau*whistle.y)+0.194*sin(2*tau*whistle.x)
        return gain*(0.62*rumble+0.45*low+axle+breath)+horn*signal
    }
}
