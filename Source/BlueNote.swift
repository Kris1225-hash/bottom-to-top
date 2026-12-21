import Foundation
import simd

// The chase as the player hears it: the two patrol cars that matter most.
// Mix builds one with each picture on the game thread. It is plain values
// throughout, so the audio thread never has to touch the game.
struct BlueField {
    struct Patrol {
        // Where the car is in the world. Police carries no number, and its
        // array is reshuffled as units come and go, so this is also how
        // BlueNote knows the same car again in the next picture.
        var place=V2.zero
        var level:Float=0     // 0 to 1. Exactly 0 is an empty place
        var pan:Float=0       // Left is negative
        var bend:Float=1      // Doppler ratio
        var open:Float=0      // 0 is muffled, 1 is clear and pointing at you
        var rush:Float=0      // 1 is going past at speed
        var urge:Float=0      // 1 is close, with eyes on you
    }
    static let reach:Float=150
    var near=Patrol(),far=Patrol()
    init() {}
    init(_ g:Game,_ view:Viewpoint?) {
        let s=g.state,f=s.direction
        guard !s.law.cops.isEmpty,g.mode == .street,g.passage==nil else {return}
        // As with the traffic, the ear rides with the player and only the
        // stereo axis follows the camera. In the driver's seat it moves over
        // to the right of the cabin, and the bodywork narrows the picture.
        let axis=view.map{unit(xz($0.horizontal))} ?? right(f)
        let gaze=view.map{unit(xz($0.forward))} ?? f
        var ear=s.pos,width:Float=0.72
        if let seat=view?.seat {
            ear+=right(f)*seat.model.eye.x+f*seat.model.eye.z
            width=0.54
        }
        let velocity=s.driving ? f*s.speed+right(f)*s.slide:s.velocity
        let inside=OldFerry.inside(s.pos) || Coinage.underRoof(s.pos) || SoundWatch.inside(s.pos) || MeltShop.inside(s.pos) || g.catalog.studio(s.pos)?.inside(s.pos)==true
        var most:Float=0,next:Float=0
        for cop in s.law.cops {
            let delta=cop.p-ear,range=length(delta)
            if range>=Self.reach {continue}
            let toward=delta/max(0.25,range),nose=dir(cop.yaw)
            let relative=velocity-nose*cop.speed
            let closing=clamp(dot(relative,toward),-70,70)
            // The horns point down the bonnet, so a siren is loud and bright
            // coming at you and dull once it has gone by.
            let facing=0.5-0.5*dot(toward,nose)
            let ahead=0.5+0.5*dot(toward,gaze)
            // Buildings take the edge off. So does a crew that has lost you.
            let clear=g.catalog.clear(cop.p,s.pos)
            let watching=1-ease(1,6,cop.lost)
            var car=Patrol()
            car.place=cop.p
            car.pan=dot(toward,axis)*width
            // Six tenths of the real shift. A whole one is a comedy trombone.
            car.bend=343/(343-0.6*closing)
            car.level=(1-ease(84,Self.reach,range))/sqrt(1+sq(range/26))
            car.level*=mix(0.64,1,facing)*mix(0.74,1,watching)
            car.open=mix(0.4,1,facing)*mix(0.76,1,ahead)
            car.open*=1-0.62*ease(18,130,range)
            if !clear {car.level*=0.58;car.open*=0.42}
            if inside {car.level*=0.4;car.open*=0.4}
            car.rush=(1-ease(16,44,range))*ease(9,24,length(relative))
            car.urge=cop.lost<0.5 ? 1-ease(14,38,range):0
            // A car about to go past outranks one that is merely close, or a
            // roadblock would slip by unheard behind two cars on the bumper.
            let claim=car.level*(1+1.5*car.rush)
            if claim>most {far=near;next=most;near=car;most=claim}
            else if claim>next {far=car;next=claim}
        }
    }
}

// Two sirens and a reflection of each off the street, sharing one score so
// that they take turns. No noise, tables, arrays or random numbers, and
// nothing here ever restarts a phase.
struct BlueNote {
    // One siren. It stays with its car through every overtake, and takes on
    // a different car only after it has faded right out.
    private struct Voice {
        let tune:Float
        var place=V2.zero
        var here:Float=0                   // 0 is free, 1 has fully arrived
        var level:Float=0,pan:Float=0,bend:Float=1,open:Float=0
        var rush:Float=0,urge:Float=0
        var call=0,last=0                  // This slot of the score, and the one before
        var greeted=false                  // Has had its first turn
        init(tune:Float) {self.tune=tune}

        var heard:Float {level*here}

        // Squared metres to a car, capped at the furthest jump between two
        // pictures that could still be the same one.
        func gap(_ car:BlueField.Patrol)->Float {
            if car.level<=0 {return 0}
            return here>0 ? min(64,distance_squared(place,car.place)):64
        }

        mutating func follow(_ target:BlueField.Patrol,_ step:Float) {
            var car=target
            car.level=clamp(car.level,0,1);car.open=clamp(car.open,0,1)
            car.pan=clamp(car.pan,-0.72,0.72);car.bend=clamp(car.bend,0.8,1.25)
            if car.level>0 && here==0 {
                // Nobody can hear a free voice, so take the car as it stands.
                place=car.place;here=0.01;greeted=false;call=0;last=0
                level=car.level;pan=car.pan;bend=car.bend;open=car.open
            }
            guard car.level>0 && gap(car)<64 else {
                // Gone, or this is a stranger waiting for a voice. Fade out
                // where the car was last heard, sooner if someone is waiting.
                here-=here*step*(car.level>0 ? 14:5)
                if here<0.004 {here=0}
                rush=0;urge=0
                return
            }
            place=car.place
            here+=(1-here)*step*9
            level+=(car.level-level)*step*16
            pan+=(car.pan-pan)*step*22
            bend+=(car.bend-bend)*step*22
            open+=(car.open-open)*step*8
            rush=car.rush;urge=car.urge
        }

        // True once, when a new car becomes loud enough to matter.
        mutating func arrives()->Bool {
            if greeted || heard<0.12 {return false}
            greeted=true
            return true
        }

        // A wail is always sung to its end and never joined halfway. Yelps
        // are for a car right behind you, and nobody goes past in silence.
        mutating func take(_ written:Int) {
            var next=written
            if call==2 || call==3 {next=call+1}
            else if next==3 || next==4 {next=0}
            else if next==5 && urge<0.4 {next=6}
            if next==0 && rush>0.35 {next=1}
            last=call;call=next
        }

        // Pitch of the siren and its reflection, then the force of each. The
        // reflection runs 0.11 s late, and off a wall its Doppler is milder.
        func sing(_ through:Float)->V4 {
            let late=through-0.12
            let then=late<0 ? last:call
            let back=late<0 ? late+1:late
            let direct=BlueNote.pitch(call,through)*tune*bend
            let echo=BlueNote.pitch(then,back)*tune*(1.0017+(bend-1)*0.75)
            return V4(direct,echo,BlueNote.force(call),BlueNote.force(then))
        }
    }

    // A whole tone apart, so you can tell the two cars from each other.
    private var a=Voice(tune:1),b=Voice(tune:0.8909)
    private var leads=true                          // a is the nearer of the two
    private var slot=0,through:Float=0              // Place in the score, and how far through it
    // Lanes in every V4 below: a, b, a's reflection, b's reflection.
    private var turn=V4.zero                        // Phase in turns
    private var hz=V4(repeating:622),aim=V4(repeating:622)
    private var body=V4.zero,cut=V4.zero            // Low pass for horn, distance and walls
    private var loud=V4.zero,lean=V4.zero           // Middle and side levels as they sound
    private var wantLoud=V4.zero,wantLean=V4.zero   // and where they are heading
    private var tick=0,asleep=true

    init() {}

    // Middle and side, like the stations. Left is x minus y, right x plus y.
    // The middle cannot pass 0.084, nor either ear 0.145, whatever the field
    // says. That is arithmetic and not a limiter, so nothing here distorts.
    @inline(__always) mutating func sample(_ dt:Float,_ field:BlueField)->V2 {
        if tick==0 {steer(dt,field)}
        tick=(tick+1)&31
        if asleep {return .zero}
        hz+=(aim-hz)*(dt*170)
        turn+=hz*dt
        turn-=floor(turn)
        // One sine and one cosine make all five harmonics, so they stay
        // locked together through every sweep. Peaks at 0.986.
        let s:V4=Self.sine(turn),c:V4=Self.sine(turn+V4(repeating:0.25))
        let q:V4=s*s
        let odd:V4=V4(repeating:2.243)-q*2.991+q*q*1.495
        let even:V4=c*(V4(repeating:0.486)-q*0.374)
        let tone:V4=s*(odd+even)
        body+=(tone-body)*cut
        // Every lane shares this one rate, which is what keeps the ceiling.
        loud+=(wantLoud-loud)*(dt*45)
        lean+=(wantLean-lean)*(dt*45)
        return V2(dot(body,loud),dot(body,lean))
    }

    // Everything slower than a waveform, once every 32 samples.
    @inline(never) private mutating func steer(_ dt:Float,_ field:BlueField) {
        let near=field.near,far=field.far,step=dt*32
        let empty=near.level<=0 && far.level<=0
        let waking=asleep
        if waking {
            if empty {return}
            asleep=false;slot=0;through=0;leads=true
        }
        // The pairing that moves the voices least is the right one, whatever
        // order the cars were listed in.
        let crossed=a.gap(far)+b.gap(near)<a.gap(near)+b.gap(far)
        a.follow(crossed ? far:near,step)
        b.follow(crossed ? near:far,step)
        let overtaken=leads ? b.heard>a.heard*1.2:a.heard>b.heard*1.2
        if overtaken {leads.toggle()}
        // A car new to the chase sings in the next slot, as the near part
        // or the far one. Slot 3 leads into the first reply.
        if a.arrives() && a.call==0 {slot=leads ? 31:3}
        if b.arrives() && b.call==0 {slot=leads ? 3:31}

        through+=step/0.92
        if waking {deal()}
        else if through>=1 {through-=1;slot=(slot+1)&31;deal()}
        if a.call==0 && a.rush>0.35 {a.call=1}
        if b.call==0 && b.rush>0.35 {b.call=1}

        // A rest keeps its last pitch, so no tail ever slides away.
        let x=a.sing(through),y=b.sing(through)
        if x.x>0 {aim.x=x.x}
        if y.x>0 {aim.y=y.x}
        if x.y>0 {aim.z=x.y}
        if y.y>0 {aim.w=y.y}

        // Both cars share one allowance. The street answers more, and the
        // siren itself less, as a car gets further off or out of sight.
        let first=a.heard,second=b.heard
        let total=first*max(x.z,x.w)+second*max(y.z,y.w)
        let room=0.084/max(1,total)
        let wetA=0.3-0.14*a.open,wetB=0.3-0.14*b.open
        let direct=V2(first*x.z*(1-wetA),second*y.z*(1-wetB))
        let echo=V2(first*x.w*wetA,second*y.w*wetB)
        let wallA=0.2-0.4*a.pan,wallB = -0.2-0.4*b.pan
        wantLoud=V4(direct.x,direct.y,echo.x,echo.y)*room
        wantLean=wantLoud*V4(a.pan,b.pan,wallA,wallB)

        let clear=V4(a.open,b.open,a.open*0.5,b.open*0.5)
        let corner:V4=(V4(repeating:1000)+clear*clear*4600)*(tau*dt)
        cut=corner/(V4(repeating:1)+corner)

        if empty && a.here==0 && b.here==0 && loud.max()<0.0000005 {
            asleep=true;a.call=0;b.call=0
            loud = .zero;lean = .zero;body = .zero
        }
    }

    // Hands each car its call for the slot. Alone, a car has the lone part
    // with its own rests. In company the two interlock, one at a time.
    private mutating func deal() {
        let pair=min(a.heard,b.heard)>0.1
        let lead=Self.score(pair ? 1:0,slot),reply=Self.score(2,slot)
        a.take(leads ? lead:reply)
        b.take(leads ? reply:lead)
    }

    // Thirty-two slots of 0.92 s, one digit each. 0 rest, 1 two-tone, 2 to 4
    // the three thirds of one wail, 5 yelp, 6 an easier two-tone.
    private static func score(_ part:Int,_ slot:Int)->Int {
        let row:UInt64
        switch part*2+(slot>>4) {
        case 0:row=0x1111_0234_0666_0550     // Alone
        case 1:row=0x0666_6023_4066_6600
        case 2:row=0x1111_0002_3400_0550     // Near
        case 3:row=0x6660_0001_1110_0660
        case 4:row=0x0000_1110_0066_6000     // Far
        default:row=0x0002_3400_0006_6000
        }
        return Int((row>>UInt64(60-4*(slot&15)))&15)
    }

    // G and E flat, a major third, falling. The wail and yelp stay inside
    // the gap that Breakers leaves, from 478 to 1052 Hz.
    private static func pitch(_ call:Int,_ through:Float)->Float {
        switch call {
        case 1,6:return through<0.5 ? 783.991:622.254
        case 2,3,4:
            let u=(Float(call-2)+through)/3
            return 545+385*ease(0,0.42,u)*(1-ease(0.48,1,u))
        case 5:
            let u=through*3-floor(through*3)
            return 600+300*ease(0,0.42,u)*(1-ease(0.42,1,u))
        default:return 0
        }
    }

    private static func force(_ call:Int)->Float {
        switch call {
        case 0:return 0
        case 1:return 1
        case 5:return 0.8
        case 6:return 0.7
        default:return 0.86
        }
    }

    // A parabolic sine of a phase in turns, within 0.0012 of the real one.
    @inline(__always) private static func sine(_ turns:V4)->V4 {
        let x:V4=turns-floor(turns+V4(repeating:0.5))
        let arch:V4=x*(V4(repeating:8)-abs(x)*16)
        return arch*(V4(repeating:0.775)+abs(arch)*0.225)
    }
}
