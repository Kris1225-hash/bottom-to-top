import Foundation
import simd

// The noises off in Demonstrator. A brass key, the two cars on other floors
// that answer it, the twenty-nine under sheets that were not supposed to, the
// pebbles in the door, the height bar, and the chair that was on the roof.
// There are ducks as well, and a shutter.
//
// It is made sixteen samples at a time and sample() hands them out one by one.
// The alarms run on the game's own clock, so a car goes off on the frame its
// lamps do. Everything that beeps does it twice, as in the tune.
//
// Nothing allocates or locks, init included. PLIP.md has the wiring, the
// levels and the checks.
struct Plip {
    /// The cars under the sheets, one lane each. Lane n is CairnSheets site n.
    /// Lanes 29, 30 and 31 are spare.
    struct Fleet {
        /// Metres to your right, and metres ahead of you.
        var right=SIMD32<Float>.zero
        var ahead=SIMD32<Float>.zero
        /// When each one goes off, in seconds on the same clock as alarm.
        var due=SIMD32<Float>.zero
        /// 1 in the open, less behind something, 0 if it isn't there.
        var clear=SIMD32<Float>.zero
        /// CairnSheets.Response: flutter 0, peel 1, reverse 2, door 3.
        var does=SIMD32<Int32>.zero
    }

    struct Field {
        /// How much of all this gets to you, 0...1. Zero fades and sleeps.
        var level:Float=0
        /// 0 out in the street, 1 inside the car park.
        var concrete:Float=0

        // A gain 0...1 and a pan -1...1 for each of these.
        /// The key in Jo's hand. Leave it and it is in front of you.
        var key=SIMD2<Float>(1,0)
        /// The two cars inside, the first to answer and the second.
        var carA=SIMD2<Float>.zero
        var carB=SIMD2<Float>.zero
        /// The door with the pebbles in it.
        var door=SIMD2<Float>.zero
        /// The height bar, and the chair wherever it has got to.
        var bar=SIMD2<Float>.zero
        var chair=SIMD2<Float>.zero
        var gate=SIMD2<Float>.zero
        var ducks=SIMD2<Float>.zero

        /// Floors up from you to carA and to carB. Below you is negative.
        var floors=SIMD2<Float>.zero
        /// How fast the car with the pebbles is going, in metres a second.
        var speed:Float=0
        /// The shutter, 0 shut to 1 open, and how much of that it does a second.
        var lift=SIMD2<Float>.zero
        /// How hard things hit, 0...1. Only read when an event arrives.
        var force:Float=1
        /// How the key feels about it. 0 is sorry and 1 is sure.
        var hope:Float=0.5

        /// CairnSheets.Scene.seconds while the mode is .alarm. Below nought is
        /// no alarm at all.
        var alarm:Float = -1
        /// How fast you are going, metres a second to your right and ahead.
        var move=SIMD2<Float>.zero
        var cars=Fleet()

        var events:Int=0
        var id:Int=0
    }

    private typealias V2=SIMD2<Float>
    private typealias V4=SIMD4<Float>
    private typealias V8=SIMD8<Float>
    private typealias V16=SIMD16<Float>
    private typealias V64=SIMD64<Float>
    private typealias Dice=SIMD16<UInt32>

    // MARK: What makes the noise

    private enum Thing:Int32 {
        case button=1,brass,ring,lock
        case tube,pole,roof,panel,chain,leg,seat
        case stone,skin,slat,drum
    }
    // Out in the world, in your hand, or in the door next to you.
    private enum Side {case world,hand,door}

    // Partials in Hz, how fast each dies per second, and how loud each is. The
    // first has to die slowest.
    private struct Stuff {
        let hz:V4,fall:V4,loud:V4
        init(_ hz:V4,_ fall:V4,_ loud:V4) {self.hz=hz;self.fall=fall;self.loud=loud}
    }

    // The first sixteen samples of one partial, by doubling, the sixteen there
    // would have been before those, and what makes the next lot out of them.
    private struct Arc {
        let now:V16,before:V16,c:Float,s:Float
        init(_ turns:Float,_ keep:Float) {
            let angle:Float=2*Float.pi*turns
            let c1:Float=keep*cos(angle),s1:Float=keep*sin(angle)
            let c2:Float=c1*c1-s1*s1,s2:Float=2*c1*s1
            let c4:Float=c2*c2-s2*s2,s4:Float=2*c2*s2
            let c8:Float=c4*c4-s4*s4,s8:Float=2*c4*s4
            let a1=V2(1,c1),b1=V2(0,s1)
            let a2=V4(lowHalf:a1,highHalf:a1*c2-b1*s2)
            let b2=V4(lowHalf:b1,highHalf:b1*c2+a1*s2)
            let a4=V8(lowHalf:a2,highHalf:a2*c4-b2*s4)
            let b4=V8(lowHalf:b2,highHalf:b2*c4+a2*s4)
            let run=V16(lowHalf:a4,highHalf:a4*c8-b4*s8)
            let rise=V16(lowHalf:b4,highHalf:b4*c8+a4*s8)
            let c16:Float=c8*c8-s8*s8,s16:Float=2*c8*s8
            let size:Float=c16*c16+s16*s16
            now=rise
            before=(rise*c16-run*s16)/size
            c=2*c16;s=size
        }
    }

    // One struck thing. It always starts from nothing, so it never clicks.
    private struct Bell {
        var x0=V16.zero,x1=V16.zero,x2=V16.zero,x3=V16.zero
        var w0=V16.zero,w1=V16.zero,w2=V16.zero,w3=V16.zero
        var c=V4.zero,s=V4.zero,ears=V2.zero
        // It is never louder than level, and level says when to stop. wet is
        // how much of it the concrete gets, and close is 1 for anything that
        // is in the car with you.
        var level:Float=0,fade:Float=0,tune:Float=0,wet:Float=0
        var who:Int32=0,close:Int32=0

        @inline(__always) mutating func ring(_ l:inout V16,_ r:inout V16,_ far:inout V16) {
            let low:V16=x0+x1,high:V16=x2+x3
            let all:V16=low+high
            l+=all*ears.x
            r+=all*ears.y
            far+=all*((ears.x+ears.y)*0.5*wet)
            Self.go(&x0,&w0,c.x,s.x);Self.go(&x1,&w1,c.y,s.y)
            Self.go(&x2,&w2,c.z,s.z);Self.go(&x3,&w3,c.w,s.w)
            level*=fade
        }
        @inline(__always) private static func go(_ x:inout V16,_ w:inout V16,_ c:Float,_ s:Float) {
            let next:V16=x*c-w*s
            w=x
            x=next
        }
        mutating func clear() {
            x0=V16.zero;x1=V16.zero;x2=V16.zero;x3=V16.zero
            w0=V16.zero;w1=V16.zero;w2=V16.zero;w3=V16.zero
            level=0
        }
        mutating func strike(_ stuff:Stuff,_ force:V4,_ pitch:Float,_ dt:Float) {
            let turns:V4=stuff.hz*(pitch*dt)
            let a=Arc(turns.x,exp(-dt*stuff.fall.x)),b=Arc(turns.y,exp(-dt*stuff.fall.y))
            let d=Arc(turns.z,exp(-dt*stuff.fall.z)),e=Arc(turns.w,exp(-dt*stuff.fall.w))
            x0+=a.now*force.x;w0+=a.before*force.x
            x1+=b.now*force.y;w1+=b.before*force.y
            x2+=d.now*force.z;w2+=d.before*force.z
            x3+=e.now*force.w;w3+=e.before*force.w
            c=V4(a.c,b.c,d.c,e.c);s=V4(a.s,b.s,d.s,e.s)
            fade=a.s.squareRoot()
            tune=pitch
        }
    }
    private struct Belfry {
        var a=Bell(),b=Bell(),c=Bell(),d=Bell(),e=Bell(),f=Bell(),g=Bell(),h=Bell()
        var i=Bell(),j=Bell(),k=Bell(),m=Bell(),n=Bell(),o=Bell(),p=Bell(),q=Bell()
    }
    // How many of those can ring at once. There isn't room for more than
    // sixteen.
    private static var atOnce:Int {16}

    // A buzz with two resonances in it that are set off again every time
    // round. That is near enough what a car horn is, and a duck. tone is how
    // many times faster than the buzz each of them goes, and it only changes
    // at the top of a round, where there is nothing to hear yet.
    private struct Reed {
        var phase:Float=0,step:Float=0.008
        var tone=V2(2,7),next=V2(2,7)
        // They have died away after four milliseconds, however slow it gets.
        // The spare one makes this thirty-two bytes and a car a hundred and
        // forty-four, so a row of cars has no gaps in it.
        var tight:Float=1,spare:Float=0

        @inline(__always) mutating func buzz(_ share:Float)->V16 {
            let before=phase
            let turns:V16=Plip.spin(&phase,step)
            // Nought until it comes round again, and one after that.
            let round:V16=Plip.down(turns)
            let x:V16=turns-round
            let low:V16=V16(repeating:tone.x)+round*(next.x-tone.x)
            let high:V16=V16(repeating:tone.y)+round*(next.y-tone.y)
            // It leans to one side, so that much comes off it.
            let mean:Float=0.159155*(1/tone.x+share/tone.y)
            if phase<before {tone=next}
            let left:V16=Plip.above(V16(repeating:1)-x*tight)
            let both:V16=Plip.wave(x*low)+Plip.wave(x*high)*share
            return left*left*both-V16(repeating:mean)
        }
        // The note, and the two things it sets off, all in Hz.
        mutating func pitch(_ hz:Float,_ low:Float,_ high:Float,_ dt:Float) {
            let f:Float=max(30,hz)
            step=min(f*dt,0.06)
            next=V2(low/f,high/f)
            tight=max(1,250/f)
        }
    }

    // What a car is up to.
    private struct Act {
        // The horn: how loud, how many times its own note, and what sort of
        // tin it is made of.
        var horn:Float=0,tune:Float=1,colour:Float=1
        // Whatever else it has been fitted with: how loud, what note, how many
        // times higher the other half of it is, and how much of that there is.
        var pipe:Float=0,hz:Float=2000,times:Float=3,over:Float=0.3
    }

    private struct Car {
        // A gain for each ear, how much of the top end is left, and Doppler.
        var ears=V2.zero,to=V2.zero
        var air:Float=1,bend:Float=1,bendTo:Float=1,due:Float=0
        var one=Reed(),two=Reed()
        var blare:Float=0,blareTo:Float=0,shrill:Float=0,shrillTo:Float=0
        var p:Float=0,q:Float=0,pBy:Float=0,qBy:Float=0
        var over:Float=0,bright:Float=0,does:Int32=0,spare:Int32=0

        var quiet:Bool {(blare+blareTo)+(shrill+shrillTo)<0.0001}

        // bare is how much of the sheet is off it, and shade is how much gets
        // through whatever you are standing in.
        mutating func follow(_ act:Act,_ note:V2,_ bare:Float,_ shade:Float,_ ease:Float,_ dt:Float) {
            // Nobody hears it move while it isn't saying anything.
            let k:Float=quiet ? 1:ease
            ears+=(to-ears)*k
            bend+=(bendTo-bend)*k
            bright=air*shade*(0.4+0.6*bare)
            blareTo=act.horn*shade*(0.72+0.28*bare)
            shrillTo=act.pipe*shade*(0.6+0.4*bare)*(0.3+0.7*air)
            let hz:V2=note*act.tune,by:Float=bend*dt
            one.pitch(hz.x,830*act.colour,2750*act.colour,by)
            two.pitch(hz.y,900*act.colour,2950*act.colour,by)
            pBy=min(act.hz*by,0.4)
            qBy=act.hz*act.times*by
            over=qBy<0.42 ? act.over*bright:0
            // One at a time. Together, the last crumbs of each would keep the
            // other one awake for good.
            if blare+blareTo<=0.0001 {blare=0}
            if shrill+shrillTo<=0.0001 {shrill=0}
        }
        @inline(__always) mutating func sound(_ l:inout V16,_ r:inout V16,_ far:inout V16) {
            var all=V16.zero
            if blare+blareTo>0.0001 {
                let next:Float=blare+(blareTo-blare)*0.12
                let both:V16=one.buzz(bright)+two.buzz(bright)
                all+=both*Plip.slide(blare,next)
                blare=next
            }
            if shrill+shrillTo>0.0001 {
                let next:Float=shrill+(shrillTo-shrill)*0.12
                let low:V16=Plip.wave(Plip.spin(&p,pBy))
                let high:V16=Plip.wave(Plip.spin(&q,qBy))
                all+=(low+high*over)*Plip.slide(shrill,next)
                shrill=next
            }
            l+=all*ears.x
            r+=all*ears.y
            far+=all*((ears.x+ears.y)*0.5)
        }
    }
    private struct Four {var a=Car(),b=Car(),c=Car(),d=Car()}
    private struct Rank {
        var a=Four(),b=Four(),c=Four(),d=Four(),e=Four(),f=Four(),g=Four(),h=Four()
    }

    // One small whistle that leans on itself. The harder it leans the more
    // like brass it is.
    private struct Pip {
        var phase:Float=0,step:Float=0.04,level:Float=0,to:Float=0,bite:Float=0
        var on:Bool {level+to>0.00005}
        @inline(__always) mutating func chirp()->V16 {
            let x:V16=Plip.spin(&phase,step)
            let next:Float=level+(to-level)*0.2
            let tone:V16=Plip.wave(x+Plip.wave(x)*bite)
            let sound:V16=tone*Plip.slide(level,next)
            level=next
            return sound
        }
    }

    // Noise through one filter: a roof coming off, a scrape, a shutter or some
    // water, depending on where the middle of it is and how wide it gets.
    private struct Air {
        var a:Float=0,b:Float=0,g:Float=0.1,k:Float=1
        var ears=V2.zero,to=V2.zero
        var on:Bool {(ears.x+ears.y)+(to.x+to.y)>0.000004}

        mutating func tune(_ hz:Float,_ wide:Float,_ dt:Float) {
            let turn:Float=min(max(20,hz)*dt,0.42)
            g=tan(Float.pi*turn)
            k=wide
        }
        @inline(__always) mutating func blow(_ white:V16,_ quick:Float,_ l:inout V16,
                                             _ r:inout V16,_ far:inout V16) {
            let c1:Float=1/(1+g*(g+k)),c2:Float=g*c1,c3:Float=g*c2
            var sound=V16.zero,p=a,q=b
            for i in 0..<16 {
                let d:Float=white[i]-q
                let v:Float=p*c1+d*c2
                let w:Float=q+p*c2+d*c3
                p=2*v-p
                q=2*w-q
                sound[i]=v*k
            }
            a=p;b=q
            let next:V2=ears+(to-ears)*quick
            l+=sound*Plip.slide(ears.x,next.x)
            r+=sound*Plip.slide(ears.y,next.y)
            far+=sound*((next.x+next.y)*0.5)
            ears=next
        }
    }

    // A gain for each ear that never jumps.
    private struct Ears {
        var now=V2.zero,to=V2.zero
        var on:Bool {(now.x+now.y)+(to.x+to.y)>0.000004}
        @inline(__always) mutating func add(_ sound:V16,_ quick:Float,_ l:inout V16,_ r:inout V16) {
            let next:V2=now+(to-now)*quick
            l+=sound*Plip.slide(now.x,next.x)
            r+=sound*Plip.slide(now.y,next.y)
            now=next
        }
    }

    // A duck, or as much of one as you need: how long it has been on this
    // quack, how long the quack is, how loud and what note.
    private struct Duck {
        var reed=Reed(),ears=V2.zero,loud:Float=0,loudTo:Float=0
        var age:Float=9,long:Float=0.1,force:Float=0,hz:Float=240
        var calls=Run(left:2,wait:1.2)
        var quiet:Bool {loud+loudTo<0.0001}

        mutating func say(_ force:Float,_ long:Float,_ hz:Float) {
            self.force=force;self.long=long;self.hz=hz
            age=0
        }
        // It opens its beak and it shuts its beak.
        mutating func quack(_ on:Float,_ dt:Float,_ wobble:Float) {
            if quiet {loud=0}
            if age>long {loudTo=0;return}
            age+=on
            let u:Float=age/long
            let open:Float=Plip.ease(0,0.3,u)*(1-Plip.ease(0.55,1,u))
            let swell:Float=Plip.ease(0,0.15,u)*(1-Plip.ease(0.72,1,u))
            loudTo=force*swell*(0.75+0.5*wobble)
            let bent:Float=0.9+0.15*Plip.ease(0,0.3,u)-0.2*Plip.ease(0.5,1,u)
            reed.pitch(hz*bent*(0.95+0.1*wobble),600+560*open,1650+800*open,dt)
        }
        @inline(__always) mutating func talk(_ l:inout V16,_ r:inout V16) {
            let next:Float=loud+(loudTo-loud)*0.15
            let sound:V16=reed.buzz(0.7)*Plip.slide(loud,next)
            loud=next
            l+=sound*ears.x
            r+=sound*ears.y
        }
    }

    // Something that happens a few times over. left is how many are to come,
    // and whoever asks says when the next one is.
    private struct Run {
        var left=0,wait:Float=0
        mutating func due(_ on:Float)->Bool {
            if left<=0 {return false}
            wait-=on
            if wait>0 {return false}
            left-=1
            return true
        }
    }

    // Floats held inside the struct, for the walls to come back off. No heap.
    private struct Bay {var a=V64.zero,b=V64.zero,c=V64.zero,d=V64.zero}
    private struct Row {var a=Bay(),b=Bay(),c=Bay(),d=Bay()}
    private struct Brick {var a=Row(),b=Row(),c=Row(),d=Row()}
    private struct Nook {var a=Bay(),b=Bay()}

    // MARK: Where we have got to

    // What the game says. Each place is a gain and a pan.
    private var level:Float=0,gate:Float=0,concrete:Float=0,blow:Float=1,hope:Float=0.5
    private var keyAt=V2(1,0),carA=V2.zero,carB=V2.zero,doorAt=V2.zero
    private var barAt=V2.zero,chairAt=V2.zero,gateAt=V2.zero,duckAt=V2.zero
    private var floors=V2.zero,speed:Float=0,lift=V2.zero
    private var seen=0,due=0,asleep=true,fresh=true

    // Sixteen samples for each ear, out in the world and then close to, and
    // which of them is next. Above 64k it runs at half the rate and shift says
    // so.
    private struct Quad {var l=V16.zero,r=V16.zero,nl=V16.zero,nr=V16.zero}
    private var out=Quad(),at=0,wrap=15,shift=0,was=V4.zero
    private var given:Float=0,pace:Float=0,beat=0,inside:Float=0
    private var seed:UInt32=199_301
    private var dice=Dice(
        lowHalf:SIMD8<UInt32>(0x1b873593,0x9e3779b1,0x5a17c06d,0xe6546b64,
                              0x38b34ae5,0x85ebca6b,0x6f1d9a27,0xc2b2ae3d),
        highHalf:SIMD8<UInt32>(0x27d4eb2f,0xa4093822,0x165667b1,0x7ed55d16,
                               0xfd7046c5,0x4b1f62c9,0xb55a4f09,0x0d2c9f71))
    private var bells=Belfry()

    // The key, and how much of a hurry it is in.
    private var pip=Pip(),press=Run(),keyAge:Float=9,mood:Float=1

    // The two inside, and how long since each was asked.
    private var first=Car(),second=Car(),ageA:Float=9,ageB:Float=9

    // The twenty-nine, on the game's clock.
    private var rank=Rank(),singing=false
    private var clock:Float = -1,heard:Float = -1,stale:Float=0,alarmed=false

    // Six pebbles: how long until each one lands, and how hard. slip is how
    // fast they are sliding along the door, and slid is how far they have got.
    private var flight=V8.zero,hits=V8.zero,steady:Float=0,rough:Float=1
    private var slip:Float=0,slid:Float=0,grind=Air()

    // The height bar, and how long it has been swinging.
    private var smash:Float=0,blast:Float=0,swung:Float=9,swings=0
    private var crunch=Run(),chains=Run(),bang=Air()

    // The chair. It comes down on one leg, and then on another.
    private var tumble=Run(),heel=Run(),chairHard:Float=1,heelHard:Float=0
    private var scuff:Float=0,skid=Air()

    // The shutter, and the motor that has to lift it.
    private var rise:Float=0,slat=0,wind:Float=0,windTop:Float=0,moving=false
    private var judder=Run(),motor=Ears(),motorAt:Float=0,motorBy:Float=0,roll=Air()

    // The ducks, and what they are sitting on.
    private var hen=Duck(),drake=Duck(calls:Run(left:2,wait:2.7)),cackle=Run()
    private var pond=V2.zero,swell:Float=0.5,swash=Air()
    private var drop=Pip(),dropAge:Float=9,dropHz:Float=500,drips=Run(left:1,wait:0.7)

    // The car park is four corridors and two corners. The street is one long
    // wait with four sheds in it.
    private var park=Brick(),nooks=Nook(),town=Brick()
    private var parkAt=0,townAt=0,parkLeft:Float=0,townLeft:Float=0
    private var halls=SIMD4<Int32>(repeating:400),sheds=SIMD4<Int32>(repeating:900)
    private var corners=SIMD2<Int32>(73,128)
    private var parkKeep=V4(repeating:0.8),parkSoak:Float=0.8,townSoak:Float=0.7
    private var parkDull=V4.zero,townDull:Float=0,parkEnd=V2.zero,townEnd=V2.zero

    init() {}

    // MARK: In and out

    mutating func set(_ field:Field) {
        level=Self.within(field.level,0,1)
        var bits=0
        if field.id != seen {seen=field.id;bits=field.events&255}
        if level<0.0005 {level=0;return}
        concrete=Self.within(field.concrete,0,1)
        keyAt=Self.spot(field.key);carA=Self.spot(field.carA);carB=Self.spot(field.carB)
        doorAt=Self.spot(field.door);barAt=Self.spot(field.bar);chairAt=Self.spot(field.chair)
        gateAt=Self.spot(field.gate);duckAt=Self.spot(field.ducks)
        floors=V2(Self.within(field.floors.x,-6,6),Self.within(field.floors.y,-6,6))
        speed=abs(Self.within(field.speed,-90,90))
        lift=V2(Self.within(field.lift.x,0,1),Self.within(field.lift.y,-4,4))
        hope=Self.within(field.hope,0,1)
        if bits != 0 {blow=Self.within(field.force,0,1)}
        if asleep {asleep=false;fresh=true;at=0;beat=0}
        due|=bits
        aim(field)
    }

    /// Left and right, all of it.
    @inline(__always) mutating func sample(_ dt:Float,_ noise:Float,_ mid:Float)->SIMD2<Float> {
        let all=split(dt,noise,mid)
        return all.lowHalf+all.highHalf
    }

    /// The same in two halves, left and right each. lowHalf is out in the
    /// world and never passes 0.24. highHalf is in the car with you, which is
    /// the key and the pebbles, and never passes 0.12.
    @inline(__always) mutating func split(_ dt:Float,_ noise:Float,_ mid:Float)->SIMD4<Float> {
        if asleep {return V4.zero}
        if at==0 {
            render(dt)
            if asleep {return V4.zero}
        }
        let n=at
        at=(n+1)&wrap
        let i=n&>>shift
        let now:V4=withUnsafeMutableBytes(of:&out) {(raw:UnsafeMutableRawBufferPointer)->V4 in
            let one=raw.bindMemory(to:Float.self)
            return V4(one[i],one[i+16],one[i+32],one[i+48])
        }
        if shift==0 {return now}
        // A straight line from the last one.
        let many=1&<<shift
        let part=(n&(many-1))+1
        let between:V4=was+(now-was)*(Float(part)/Float(many))
        if part==many {was=now}
        return between
    }

    // Where every car is, how loud that makes it and which way its pitch goes.
    private mutating func aim(_ field:Field) {
        let now:Float=field.alarm.isFinite ? min(field.alarm,600):-1
        alarmed=now>=0
        if !alarmed {clock = -1;heard = -1;return}
        if now != heard {
            // A little out is only two clocks disagreeing. A lot is a jump.
            let off:Float=now-clock
            clock=abs(off)>0.35 ? now:clock+off*0.15
            heard=now;stale=0
        }
        let mx:Float=Self.within(field.move.x,-80,80)
        let mz:Float=Self.within(field.move.y,-80,80)
        let cars=field.cars
        withUnsafeMutableBytes(of:&rank) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let car=raw.bindMemory(to:Car.self)
            for i in 0..<32 {
                // Not a place at all is not the same as right next to you.
                let real=(cars.right[i]+cars.ahead[i]).isFinite
                let clear:Float=real ? Self.within(cars.clear[i],0,1):0
                if clear==0 {car[i].to=V2.zero;continue}
                let x:Float=Self.within(cars.right[i],-9000,9000)
                let z:Float=Self.within(cars.ahead[i],-9000,9000)
                let d:Float=(x*x+z*z+9).squareRoot()
                // The cars stay where they are and you do the moving.
                let toward:Float=(mx*x+mz*z)/d
                car[i].bendTo=1+min(max(-80,toward),80)/343
                // They fade more slowly than they should, or you would never
                // hear it get to the edge of town. One has an air horn, and
                // that carries.
                let fade:Float=Self.extra(i) == .tune ? 0.42:0.55
                let near:Float=pow(30/max(6,d),fade)
                car[i].to=Self.place(x/d)*(0.06*near*clear)
                car[i].air=exp(-d/400)*(0.88+0.12*z/d)
                car[i].due=Self.within(cars.due[i],0,600)
                car[i].does=cars.does[i]
            }
        }
    }

    @inline(never) private mutating func render(_ rate:Float) {
        let dt:Float=min(max(0.000005,rate),0.000125)
        if dt != given {fit(dt)}
        if beat==0 {
            steer(pace*64)
            if asleep {return}
        }
        beat=(beat+1)&3
        var l=V16.zero,r=V16.zero,nl=V16.zero,nr=V16.zero
        // What the concrete gets, and what goes off down the street.
        var stone=V16.zero,road=V16.zero

        if singing {
            var far=V16.zero
            withUnsafeMutableBytes(of:&rank) {(raw:UnsafeMutableRawBufferPointer)->Void in
                let car=raw.bindMemory(to:Car.self)
                for i in 0..<32 where !car[i].quiet {car[i].sound(&l,&r,&far)}
            }
            stone+=far*(0.4*inside)
            road+=far*(0.55-0.3*inside)
        }
        // The more floors there are in the way, the more of it is building.
        if !first.quiet {
            var far=V16.zero
            first.sound(&l,&r,&far)
            stone+=far*(0.9+0.5*min(3,abs(floors.x)))
        }
        if !second.quiet {
            var far=V16.zero
            second.sound(&l,&r,&far)
            stone+=far*(0.9+0.5*min(3,abs(floors.y)))
        }
        if pip.on {
            let sound:V16=pip.chirp()
            let by:V2=Self.ears(keyAt)
            nl+=sound*by.x
            nr+=sound*by.y
            stone+=sound*(0.4*inside*keyAt.x)
        }
        withUnsafeMutableBytes(of:&bells) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let bell=raw.bindMemory(to:Bell.self)
            for i in 0..<Self.atOnce where bell[i].level>0.00004 {
                if bell[i].close==0 {
                    bell[i].ring(&l,&r,&stone)
                } else {
                    bell[i].ring(&nl,&nr,&stone)
                }
            }
        }
        if bang.on || skid.on || roll.on || swash.on || grind.on {
            let white:V16=toss()
            var far=V16.zero,lost=V16.zero
            if bang.on {bang.blow(white,0.5,&l,&r,&far)}
            if skid.on {skid.blow(white,0.4,&l,&r,&far)}
            if roll.on {roll.blow(white,0.2,&l,&r,&far)}
            if swash.on {swash.blow(white,0.1,&l,&r,&lost)}
            if grind.on {grind.blow(white,0.4,&nl,&nr,&lost)}
            stone+=far*(0.12+0.5*inside)
        }
        if motor.on {
            // The mains, and the teeth on two gears.
            let x:V16=Self.spin(&motorAt,motorBy)
            let hum:V16=Self.wave(x)+Self.wave(x*2)*0.6
            let whine:V16=Self.wave(x*7)*0.35+Self.wave(x*13)*0.18
            motor.add(hum+whine,0.2,&l,&r)
            let share:Float=(motor.now.x+motor.now.y)*(0.06+0.25*inside)
            stone+=(hum+whine)*share
        }
        if !hen.quiet {hen.talk(&l,&r)}
        if !drake.quiet {drake.talk(&l,&r)}
        if drop.on {
            let sound:V16=drop.chirp()
            let by:V2=Self.ears(pond)
            l+=sound*by.x
            r+=sound*by.y
        }
        corridor(stone,&l,&r)
        street(road,&l,&r)

        let next:Float=gate+(level-gate)*min(1,pace*16*14)
        let swell:V16=Self.slide(gate,next)
        gate=next
        out.l=Self.soft(l*swell,17.4)
        out.r=Self.soft(r*swell,17.4)
        out.nl=Self.soft(nl*swell,69.5)
        out.nr=Self.soft(nr*swell,69.5)
    }

    // Four long corridors that open into one another, with two corners on the
    // way in to break it up. It runs at a quarter of the rate, because
    // concrete is not bright.
    private mutating func corridor(_ feed:V16,_ l:inout V16,_ r:inout V16) {
        if Self.total(feed*feed)>0.0000000001 {parkLeft=5}
        if parkLeft<=0 {return}
        var thin:V4=Self.thin(feed)
        let spot=parkAt,one=Int(corners.x),two=Int(corners.y)
        withUnsafeMutableBytes(of:&nooks) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let cell=raw.bindMemory(to:Float.self)
            for i in 0..<4 {
                let n=spot+i
                let a:Float=cell[(n-one)&255]
                let x:Float=thin[i]-a*0.6
                cell[n&255]=abs(x)<0.000000001 ? 0:x
                let y:Float=a+x*0.6
                let b:Float=cell[256+((n-two)&255)]
                let z:Float=y-b*0.6
                cell[256+(n&255)]=abs(z)<0.000000001 ? 0:z
                thin[i]=b+z*0.6
            }
        }
        let far=halls,keep=parkKeep,soak=parkSoak
        var left=V4.zero,right=V4.zero,dull=parkDull
        withUnsafeMutableBytes(of:&park) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let cell=raw.bindMemory(to:Float.self)
            for i in 0..<4 {
                let n=spot+i,m=n&1023
                let a:Float=cell[(n-Int(far.x))&1023]
                let b:Float=cell[1024+((n-Int(far.y))&1023)]
                let c:Float=cell[2048+((n-Int(far.z))&1023)]
                let d:Float=cell[3072+((n-Int(far.w))&1023)]
                dull+=(V4(a,b,c,d)-dull)*soak
                left[i]=dull.x-dull.z
                right[i]=dull.y-dull.w
                // Some of each goes back down all the others.
                let half:Float=Self.four(dull)*0.5
                let new:Float=thin[i]*0.5
                var into:V4=(dull-V4(repeating:half))*keep
                into+=V4(new,-new,new,-new)
                let gone=into*into .< 1e-18
                into.replace(with:0,where:gone)
                cell[m]=into.x
                cell[1024+m]=into.y
                cell[2048+m]=into.z
                cell[3072+m]=into.w
            }
        }
        let faint=dull*dull .< 1e-18
        dull.replace(with:0,where:faint)
        parkDull=dull
        parkAt=(spot+4)&1023
        l+=Self.draw(parkEnd.x,left)*0.5
        r+=Self.draw(parkEnd.y,right)*0.5
        parkEnd=V2(left.w,right.w)
    }

    // The alarms come back off the sheds, a bit later and from somewhere else.
    private mutating func street(_ feed:V16,_ l:inout V16,_ r:inout V16) {
        if Self.total(feed*feed)>0.0000000001 {townLeft=5}
        if townLeft<=0 {return}
        let thin:V4=Self.thin(feed)
        let spot=townAt,far=sheds,soak=townSoak
        var left=V4.zero,right=V4.zero,dull=townDull
        withUnsafeMutableBytes(of:&town) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let cell=raw.bindMemory(to:Float.self)
            for i in 0..<4 {
                let n=spot+i
                let a:Float=cell[(n-Int(far.x))&4095],b:Float=cell[(n-Int(far.y))&4095]
                let c:Float=cell[(n-Int(far.z))&4095],d:Float=cell[(n-Int(far.w))&4095]
                left[i]=a*0.5+c*0.34
                right[i]=b*0.44+d*0.3
                dull+=(thin[i]-dull)*soak
                let x:Float=dull+d*0.3
                cell[n&4095]=abs(x)<0.000000001 ? 0:x
            }
        }
        townDull=abs(dull)<0.000000001 ? 0:dull
        townAt=(spot+4)&4095
        l+=Self.draw(townEnd.x,left)
        r+=Self.draw(townEnd.y,right)
        townEnd=V2(left.w,right.w)
    }

    // MARK: What happens when

    // Everything slower than a waveform, once every 64 samples.
    @inline(never) private mutating func steer(_ on:Float) {
        if level==0 && gate<0.0002 {forget();return}
        let ease:Float=fresh ? 1:min(1,on*14)
        if fresh {gate=level}
        inside+=(concrete-inside)*ease
        if concrete==0 && inside<0.0001 {inside=0}
        parkLeft=max(0,parkLeft-on)
        townLeft=max(0,townLeft-on)
        if due != 0 {
            let bits=due
            due=0
            fire(bits)
        }
        theKey(on)
        thePair(on)
        theCars(on)
        theDoor(on)
        theBar(on)
        theChair(on)
        theGate(on)
        theDucks(on)
        fresh=false
    }

    private mutating func fire(_ bits:Int) {
        let asked=bits&1 != 0
        if asked {
            press=Run(left:9,wait:0)
            keyAge=0
            // It is never quite the same twice.
            mood=1+0.02*(luck()-0.5)
        }
        // On the next beat of the tune, and then two beats after that. On
        // their own they are straight there.
        if bits&2 != 0 {ageA=asked ? -0.39:0}
        if bits&4 != 0 {ageB=asked ? -1.13:0}
        if bits&8 != 0 {
            // A long tube is two notes a hair apart, so it beats as it rings.
            smash=0.35+0.65*blow
            knock(.tube,0.06*smash,1,barAt);knock(.tube,0.036*smash,1.006,barAt)
            knock(.pole,0.036*smash,1,barAt);knock(.roof,0.075*smash,1,barAt)
            crunch=Run(left:9,wait:0.004);chains=Run(left:36,wait:0.1)
            swung=0;swings=0;blast=1
        }
        if bits&16 != 0 {
            chairHard=0.4+0.6*blow
            tumble=Run(left:10,wait:0.55)
        }
        if bits&32 != 0 {land(blow,false)}
        if bits&64 != 0 {
            // Everybody up.
            knock(.skin,0.05*blow,0.8,doorAt,.door)
            for i in 0..<6 {
                let up:Float=(0.8+0.9*luck())*(0.3+0.7*blow)
                hits[i]=up;flight[i]=up*0.204
            }
        }
        if bits&128 != 0 {cackle=Run(left:7,wait:0)}
    }

    // The key. It has been in a lot of pockets.
    private mutating func theKey(_ on:Float) {
        if press.due(on) {
            let n=9-press.left
            switch n {
            case 1:
                knock(.button,0.034,0.92,keyAt,.hand)
                press.wait=0.02
            case 2:
                knock(.brass,0.018,mood,keyAt,.hand)
                press.wait=0.185
            case 3:
                knock(.brass,0.026,mood,keyAt,.hand)
                press.wait=0.07
            case 4:
                // And the thumb comes off it.
                knock(.button,0.017,1.21,keyAt,.hand)
                press.wait=0.08
            default:
                // The rest of the bunch has something to say as well.
                let size:Float=0.0095-0.0014*Float(n-5)
                knock(.ring,size,0.84+0.08*Float(Int(5*luck())),keyAt,.hand,1)
                press.wait=0.03+0.08*luck()
            }
        }
        if keyAge<1 {
            keyAge+=on
            let c:V2=Self.chirp(keyAge-0.02,hope)
            let hz:Float=2093*mood*exp(c.y*0.0577623)
            pip.to=0.062*c.x
            pip.step=min(hz*pace,0.2)
            pip.bite=0.05+0.1*c.x
        }
    }
    // How loud the chirp is, and how many semitones off the C at the top of
    // the tune. The second one has a question on the end of it.
    private static func chirp(_ t:Float,_ hope:Float)->V2 {
        if t<0 {return V2(0,-5)}
        if t<0.185 {
            let off:Float=ease(0.052,0.075,t)
            let loud:Float=0.8*min(1,t*220)*(1-off)
            return V2(loud,-5*exp(-t*110)-0.7*off)
        }
        let u:Float=t-0.185
        let loud:Float=min(1,u*220)*(1-ease(0.085,0.12,u))
        let curl:Float=(11*hope-4)*ease(0.034,0.1,u)
        return V2(loud,curl-4*exp(-u*120))
    }

    // The two inside. The second one sounds like the echo of the first, except
    // that an echo isn't flat.
    private mutating func thePair(_ on:Float) {
        let dt=pace
        let clunkA=Self.answer(&first,&ageA,carA,floors.x,1,on,dt)
        let clunkB=Self.answer(&second,&ageB,carB,floors.y,0.98,on,dt)
        if clunkA {locks(carA,floors.x,1)}
        if clunkB {locks(carB,floors.y,0.88)}
    }
    // Beep beep. It says when the locks go.
    private static func answer(_ car:inout Car,_ age:inout Float,_ from:V2,_ up:Float,
                               _ flat:Float,_ on:Float,_ dt:Float)->Bool {
        if age>1 && car.quiet {return false}
        let before=age
        age=min(age+on,9)
        var act=Act()
        if age>=0 {
            let again=age>=0.185
            let u:Float=again ? age-0.185:age,long:Float=again ? 0.13:0.085
            let off:Float=ease(long,long+0.03,u)
            act.horn=min(1,u*90)*(1-off)
            act.tune=flat*(1-0.05*exp(-u*70)-0.05*off)
        }
        // Every floor in the way takes the top off it, and one underneath you
        // takes a bit more.
        let below=(up<0)
        let slabs:Float=abs(up),dim:Float=below ? 0.4:0.5
        act.colour=below ? 0.86:1
        car.to=ears(from)*(0.08*pow(0.82,slabs))
        car.air=pow(dim,slabs)
        car.follow(act,V2(392,523.25),1,1,1,dt)
        return before<0.31 && age>=0.31
    }
    private mutating func locks(_ from:V2,_ up:Float,_ tune:Float) {
        let size:Float=0.055*pow(0.7,abs(up))
        knock(.lock,size,tune,from)
        knock(.panel,size*0.12,tune*0.8,from)
    }

    // The twenty-nine.
    private mutating func theCars(_ on:Float) {
        if alarmed {
            stale+=on
            // If the game stops telling us the time, it has stopped.
            if stale<0.5 {clock+=on}
        }
        let live=alarmed && stale<0.5
        if !live && !singing {return}
        let now=clock,dt=pace,shade:Float=1-0.35*inside
        let glide:Float=fresh ? 1:min(1,on*18)
        var busy=false
        withUnsafeMutableBytes(of:&rank) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let car=raw.bindMemory(to:Car.self)
            for i in 0..<32 {
                let t:Float=now-car[i].due,does=car[i].does
                let up=live && t>=0 && t<Self.lasts(i,does) && car[i].to.x>0
                if !up && car[i].quiet {continue}
                busy=true
                let act=up ? Self.act(i,does,t):Act()
                // The sheet stays on until it comes off. The spare lanes
                // haven't got one.
                var bare:Float=i>28 ? 1:0
                if does>0 && i<29 {
                    bare=Self.ease(1.02,2.32,t)*(1-Self.ease(8.52,10.14,t))
                }
                car[i].follow(act,Self.horns(i),bare,shade,glide,dt)
            }
        }
        singing=busy
    }

    private enum Extra {case factory,whoop,cricket,bell,klaxon,flat,tune}
    // Six of them have been got at.
    private static func extra(_ i:Int)->Extra {
        switch i {
        case 4:return .whoop      // it has a spoiler, of course it does
        case 6:return .klaxon     // the one with the lifebelt
        case 9:return .cricket
        case 15:return .bell      // it has a ladder on it, so why not
        case 22:return .flat
        case 26:return .tune      // the furthest out, so usually the last
        default:return .factory
        }
    }
    // How long before each of them has nothing more to say, in seconds.
    private static func lasts(_ i:Int,_ does:Int32)->Float {
        var long:Float=1.9
        switch extra(i) {
        case .factory:break
        case .whoop:long=7.4
        case .cricket:long=5.5
        case .bell:long=6.3
        case .klaxon:long=4.9
        case .flat:long=3.4
        case .tune:long=2.7
        }
        if does==2 {long=max(long,5)}
        if does==3 {long=max(long,6.4)}
        return long
    }
    // The makers fitted one of two pairs, G and C or E and A. All four at once
    // is the chord the whole tune sits on, and they have had a good few winters
    // to wander off it.
    private static func horns(_ i:Int)->V2 {
        switch extra(i) {
        case .klaxon:return V2(262,265)
        case .tune:return V2(440,441.7)
        default:
            let off:Float=1+0.0024*Float((i*7+3)%11-5)
            let high=(i*5)%7<4
            return (high ? V2(392,523.25):V2(329.63,440))*off
        }
    }

    // What car i is doing, t seconds after it went off.
    private static func act(_ i:Int,_ does:Int32,_ t:Float)->Act {
        var a=Act()
        a.colour=0.94+0.02*Float((i*5)%7)
        switch extra(i) {
        case .factory:beep(&a,t)
        case .whoop:
            // It gets slower, because so does the battery.
            beep(&a,t)
            let x=part(log(1+0.05*t)*69)
            let mouth:Float=ease(0,0.05,x)*(1-ease(0.88,0.98,x))
            a.pipe=0.8*mouth*(1-ease(6.6,7.3,t))
            a.hz=1150*exp(0.85*x)
            a.over=0.28
        case .cricket:
            beep(&a,t)
            let y:Float=t/0.54,n=floor(y)
            let x:Float=(y-n)*9.64
            let c=part(x)
            if x<5 && t<5.4 {a.pipe=0.6*ease(0,0.12,c)*(1-ease(0.5,0.65,c))}
            a.hz=(part(n*0.5)<0.25 ? 2960:2640)*(1+0.03*c)
            a.over=0.25
        case .bell:
            // Off a fire station, and it still thinks it is on one.
            let x=part(t*21.5)
            let rung:Float=t<4.6 ? 0.3+0.7*exp(-5*x):0.5*exp((4.6-t)*4)
            a.pipe=0.75*rung*(1-ease(5.4,6.2,t))
            a.hz=1240;a.times=2.71;a.over=0.75
        case .klaxon:
            ahooga(&a,t)
        case .flat:
            // Somebody left the lights on.
            beep(&a,t)
            a.tune*=1-0.19*min(t,1.58)
            if t>1.58 {
                let u:Float=t-1.58
                a.horn=0.65*min(1,u*60)*(1-ease(0.9,1.7,u))
                a.tune=0.7*exp(-1.15*u)
            }
        case .tune:
            jingle(&a,t)
        }
        if does==2 && t>2.5 && t<4.9 {
            // It is backing out on its own, so it says so.
            let x=part((t-2.5)/0.6)
            a.pipe=0.32*ease(0,0.04,x)*(1-ease(0.5,0.54,x))
            a.hz=1174.66;a.over=0.12
        }
        if does==3 && t>3.26 && t<6.3 {
            // And this one has left its door open.
            let y:Float=(t-3.26)/0.76
            let x=part(y)
            a.pipe=0.16*min(1,x*40)*exp(-4*x)
            a.hz=part(y*0.5)<0.5 ? 659.26:523.25
            a.over=0.1
        }
        return a
    }
    // The four flashes CairnSheets gives the lamps, on a horn. It takes a
    // moment to find its note, and it lets go of it at the end.
    private static func beep(_ a:inout Act,_ t:Float) {
        var at:Float=1.58,long:Float=0.18,loud:Float=0.49
        if t<0.4 {at=0;long=0.17;loud=1}
        else if t<1.14 {at=0.4;long=0.21;loud=1}
        else if t<1.58 {at=1.14;loud=0.72}
        let u:Float=t-at,off:Float=ease(long,long+0.035,u)
        a.horn=loud*min(1,u*90)*(1-off)
        a.tune=1-0.05*exp(-u*70)-0.06*off
    }
    // Ah, oo, gah. Three times.
    private static func ahooga(_ a:inout Act,_ t:Float) {
        let y:Float=t/1.62
        if y>=3 {return}
        let u:Float=part(y)*1.62
        let climb:Float=0.56+0.2*ease(0,0.12,u)+0.62*ease(0.19,0.27,u)
        let fall:Float=0.5*ease(0.66,0.76,u)+0.36*ease(0.86,1.12,u)
        a.tune=climb-fall
        let one:Float=max(0,1-abs(u-0.2)*30),two:Float=max(0,1-abs(u-0.71)*25)
        let mouth:Float=1-0.5*one-0.8*two
        a.horn=1.15*mouth*ease(0,0.03,u)*(1-ease(1,1.14,u))
        a.colour=1.05
    }
    // The showroom jingle, or the first line of it, off a small tank of air
    // that does not quite last.
    private static func jingle(_ a:inout Act,_ t:Float) {
        let s:Float=t*10.8
        var at:Float=26,long:Float=1.7,note:Float=3
        if s<4 {at=0;long=3.4;note = -5}
        else if s<6 {at=4;long=1.7;note = -6}
        else if s<10 {at=6;long=3.4;note = -5}
        else if s<16 {at=10;long=5;note = -2}
        else if s<24 {at=16;long=7.2;note=0}
        else if s<26 {at=24;long=1.2}
        let u:Float=s-at
        let sag:Float=0.02*s+1.2*exp(-u*5)
        a.horn=1.1*min(1,u*9)*(1-ease(long-0.3,long,u))
        a.tune=exp((note-sag)*0.0577623)
    }

    // Six pebbles in the bottom of a door. Each one is in the air until it
    // lands, and then the road throws it up again.
    private mutating func theDoor(_ on:Float) {
        if fresh || abs(speed-steady)>12 {steady=speed}
        steady+=(speed-steady)*min(1,on*10)
        if speed==0 && steady<0.0001 {steady=0}
        if doorAt.x<0.001 {
            grind.to=V2.zero
            slip=0
            return
        }
        rough+=(luck()-0.5)*0.14-(rough-1)*min(1,on*2.5)
        rough=min(max(0.35,rough),1.8)
        let shake:Float=(0.08+0.021*speed)*rough*min(1,speed*0.4)
        for i in 0..<6 {
            flight[i]-=on
            if flight[i]>0 {continue}
            let hit:Float=hits[i]
            if hit>0.04 {rattle(hit,i)}
            let chance=luck(),spring:Float=0.3+0.3*luck()
            let up:Float=hit*spring+shake*chance*chance
            if up>0.05 {
                // This is how long it takes to go up and come down again.
                hits[i]=up;flight[i]=up*0.204
            } else {
                // It lies there until the road does something about it.
                hits[i]=0;flight[i]=0.02+0.12*chance
            }
        }

        // Brake, and they all run to the front.
        let pull:Float=(steady-speed)*10
        if abs(pull)>2.2 || slip != 0 {
            let before=slip
            let drag:Float=before>0 ? -1.9:(before<0 ? 1.9:0)
            slip=min(max(-4,slip+(pull+drag)*on),4)
            if abs(pull)<2.2 && before*slip<=0 {slip=0}
            slid+=slip*on
            if slid<0 || slid>0.7 {
                let hit=abs(slip)
                slid=slid<0 ? 0:0.7
                slip = -0.2*slip
                if hit<0.1 {slip=0}
                if hit>0.3 {
                    for i in 0..<3 {hits[i*2]=hit;flight[i*2]=0.03*luck()}
                }
            }
        }
        let run:Float=min(1,abs(slip)*0.7)
        grind.tune(1900+900*run,1.1,pace)
        grind.to=Self.ears(doorAt)*(0.06*run*(0.4+1.2*luck()))
    }
    // One stone, one door.
    private mutating func rattle(_ hit:Float,_ i:Int) {
        let hard:Float=min(hit,1.7),size:Float=0.7+0.12*Float(i)
        let tune:Float=1.2-0.14*Float(i>>1)
        knock(.stone,0.028*hard*size,tune,doorAt,.door,1)
        knock(.skin,0.038*hard*hard*size,1,doorAt,.door,1)
    }

    // It did say how high it was. A steel tube on two chains.
    private mutating func theBar(_ on:Float) {
        if blast>0.003 {
            blast-=blast*min(1,on*19)
            bang.tune(480+2900*blast*blast,1.5,pace)
            bang.to=Self.ears(barAt)*(0.17*smash*blast)
        } else if blast>0 {
            blast=0
            bang.to=V2.zero
        }
        if crunch.due(on) {
            // Rack, roof, leg, roof.
            let n=crunch.left,tin=(n&1)==0
            let size:Float=(tin ? 0.042:0.026)*smash*(0.4+0.075*Float(n))
            let tune:Float=0.8+0.09*Float(Int(5*luck()))
            knock(tin ? .panel:.leg,size,tune,barAt,.world,1)
            crunch.wait=0.005+0.014*luck()
        }
        if swung<6 {
            swung+=on
            // It comes back and touches the post, a bit less every time.
            let n=Int(swung/0.65)
            if n != swings {
                swings=n
                if n<6 {knock(.pole,0.035*smash*pow(0.55,Float(n)),0.98,barAt)}
            }
        }
        if chains.due(on) {
            // Loudest on the way through the middle.
            let way:Float=abs(cos(swung*4.83))*exp(-0.6*swung)
            let tune:Float=0.86+0.07*Float(Int(4*luck()))
            knock(.chain,0.022*smash*way,tune,barAt,.world,1)
            chains.wait=0.035+0.1*luck()
        }
    }

    // A plastic shell on four steel legs. It was only on the roof because
    // there was nowhere else to put it.
    private mutating func theChair(_ on:Float) {
        if tumble.due(on) {
            let n=10-tumble.left,hop=Self.hop(n)
            // The sixth time, it goes over on its back.
            land(hop.x*chairHard,n==6)
            tumble.wait=hop.y
        }
        if heel.due(on) {
            knock(.leg,0.04*heelHard,1.1+0.07*Float(heel.left),chairAt,.world,0.8)
            heel.wait=0.016+0.03*luck()
            heelHard*=0.6
        }
        if scuff>0.003 {
            scuff-=scuff*min(1,on*8)
            skid.tune(1900+900*scuff,0.9,pace)
            skid.to=Self.ears(chairAt)*(0.07*scuff*(0.3+1.4*luck()))
        } else if scuff>0 {
            scuff=0
            skid.to=V2.zero
        }
    }
    // How hard each bounce is, and how long until the next.
    private static func hop(_ n:Int)->V2 {
        switch n {
        case 1:return V2(1,0.48)
        case 2:return V2(0.62,0.24)
        case 3:return V2(0.42,0.13)
        case 4:return V2(0.3,0.08)
        case 5:return V2(0.22,0.2)
        case 6:return V2(0.4,0.15)
        case 7:return V2(0.16,0.1)
        case 8:return V2(0.11,0.07)
        case 9:return V2(0.08,0.05)
        default:return V2(0.05,0)
        }
    }
    private mutating func land(_ hard:Float,_ flat:Bool) {
        let tune:Float=0.92+0.06*Float(Int(3*luck()))
        knock(.leg,0.05*hard,tune,chairAt,.world,0.7)
        knock(.seat,(flat ? 0.1:0.055)*hard,flat ? 0.9:1,chairAt,.world,0.4)
        let next:Float=0.012+0.028*luck()
        heel=Run(left:2,wait:next)
        heelHard=hard*(0.5+0.4*luck())
        scuff=max(scuff,0.6*hard)
    }

    // The shutter on the way out. It has a motor, and the motor has had enough.
    private mutating func theGate(_ on:Float) {
        let v:Float=lift.y
        lift.x=min(max(0,lift.x+v*on),1)
        let off:Float=lift.x-rise
        let jump=fresh || abs(off)>0.2
        rise=jump ? lift.x:rise+v*on+off*min(1,on*12)
        // If nobody says how fast it is going, it can be worked out.
        let going:Float=v != 0 || jump ? v:off*12
        let told:Float=min(1.6,abs(going)*5)
        if fresh {wind=told;moving=told>0.05}
        wind+=(told-wind)*min(1,on*9)
        if told==0 && wind<0.0005 {wind=0}
        windTop=max(windTop,told)
        let part:Float=min(1,wind)
        let n=Int(floor(rise*44))
        if n != slat {
            slat=n
            if !jump {
                let size:Float=0.026*(0.35+0.65*part)*(0.5+0.5*luck())
                knock(.slat,size,0.88+0.08*Float(n&3),gateAt,.world,0.8)
            }
        }
        if told>0.05 && !moving {
            // The relay, and then the brake lets go.
            moving=true
            knock(.lock,0.03,1.3,gateAt);knock(.drum,0.02,1,gateAt)
        } else if told<0.01 && moving {
            moving=false
            let stop:Float=min(1,windTop)
            knock(.drum,0.07*stop,1,gateAt);knock(.lock,0.03*stop,1.1,gateAt)
            judder=Run(left:6,wait:0.035)
            windTop=0
        }
        if judder.due(on) {
            let left=Float(judder.left+1)
            knock(.slat,0.0045*left,0.88+0.08*Float(judder.left&3),gateAt,.world,0.8)
            judder.wait=0.03+0.04*luck()
        }
        // It works for a living going up. Coming down it only holds on.
        let load:Float=going>0 ? 1:0.6
        motorBy=(36+60*wind)*pace
        motor.to=Self.ears(gateAt)*(0.017*part*load)
        roll.tune(600+500*wind,1.3,pace)
        roll.to=Self.ears(gateAt)*(0.055*part*(0.5+luck()))
    }

    // Two ducks with nothing much on. One of them finds things funny.
    private mutating func theDucks(_ on:Float) {
        pond+=(duckAt-pond)*(fresh ? 1:min(1,on*16))
        if abs(duckAt.y-pond.y)<0.0001 {pond.y=duckAt.y}
        if pond.x<0.0005 {
            // Nobody there to laugh at, so it doesn't save it up.
            pond.x=0;cackle=Run()
            hen.loudTo=0;drake.loudTo=0;drop.to=0
            swash.to=V2.zero
            return
        }
        hen.ears=Self.ears(V2(pond.x,pond.y-0.16))*0.055
        drake.ears=Self.ears(V2(pond.x,pond.y+0.2))*0.055
        if cackle.due(on) {
            // Loud, louder, and then she runs out of breath.
            let n=Float(6-cackle.left)
            let fade:Float=pow(0.8,n),long:Float=0.26*pow(0.87,n)
            let first=cackle.left==6
            let held:Float=first ? 0.19:long
            hen.say(first ? 0.75:1.18*fade,held,first ? 262:290*pow(0.955,n))
            cackle.wait=held+0.075
        } else if cackle.left==0 && hen.calls.due(on) {
            if hen.calls.left==0 {
                // Enough said for now.
                hen.calls=Run(left:2+Int(3*luck()),wait:3+6*luck())
            } else {
                let force:Float=0.2+0.15*luck(),long:Float=0.07+0.04*luck()
                hen.say(force,long,225+30*luck())
                hen.calls.wait=0.15+0.07*luck()
            }
        }
        if drake.calls.due(on) {
            if drake.calls.left==0 {
                drake.calls=Run(left:2+Int(2*luck()),wait:4+7*luck())
            } else {
                let force:Float=0.13+0.1*luck(),long:Float=0.13+0.07*luck()
                drake.say(force,long,160+20*luck())
                drake.calls.wait=0.24+0.1*luck()
            }
        }
        let one=luck(),two=luck(),dt=pace
        hen.quack(on,dt,one)
        drake.quack(on,dt,two)

        // The water, and something going under it for a look.
        swell+=(luck()-0.5)*0.05-(swell-0.5)*min(1,on*1.2)
        swell=min(max(0.1,swell),1)
        swash.tune(520+260*swell,1.1,pace)
        swash.to=Self.ears(pond)*(0.014*swell)
        if drips.due(on) {
            dropAge=0;dropHz=420+260*luck()
            drips=Run(left:1,wait:0.25+2.6*luck())
        }
        if dropAge<0.4 {
            dropAge+=on
            drop.step=dropHz*(1+1.1*min(1,dropAge*22))*pace
            drop.to=0.02*exp(-dropAge*48)
        }
    }

    // MARK: Nuts and bolts

    // Hits something. from is where it is. loose is for things that never land
    // the same way twice.
    private mutating func knock(_ thing:Thing,_ force:Float,_ tune:Float,_ from:V2,
                                _ side:Side = .world,_ loose:Float=0) {
        let loud:Float=force*from.x
        if loud<0.00004 {return}
        let stuff=Self.stuff(thing),who=thing.rawValue,dt=pace
        // Further off is duller as well as quieter.
        let near:Float=0.35+0.65*from.x
        var push:V4=stuff.loud*V4(1,near,near*near,near*near*near)
        push*=loud
        if loose>0 {
            let deal=V4(luck(),luck(),luck(),luck())
            push*=V4(repeating:1-0.65*loose)+deal*(0.9*loose)
        }
        for p in 0..<4 where stuff.hz[p]*tune*dt>0.45 {push[p]=0}
        let hit=push,size=Self.four(push),ears=Self.place(from.y)
        var wet:Float=0
        switch side {
        case .world:wet=0.12+0.5*inside
        case .hand:wet=0.3*inside
        case .door:break
        }
        let echo=wet,close:Int32=side == .world ? 0:1
        withUnsafeMutableBytes(of:&bells) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let bell=raw.bindMemory(to:Bell.self)
            // On top of the same thing if that is still ringing in the same
            // place, or else instead of whichever is quietest.
            var best=0,least=Float.infinity,same=false
            for i in 0..<Self.atOnce {
                let level:Float=bell[i].level
                if level>0.00004 && bell[i].who==who && bell[i].tune==tune && bell[i].close==close {
                    let gap:V2=bell[i].ears-ears
                    if abs(gap.x)+abs(gap.y)<0.15 {
                        best=i;same=true
                        break
                    }
                }
                if level<least {least=level;best=i}
            }
            if !same {
                // Everything else is louder, so nobody will miss it.
                if size<least {return}
                bell[best].clear()
            }
            bell[best].strike(stuff,hit,tune,dt)
            bell[best].ears=ears
            bell[best].level+=size
            bell[best].who=who
            bell[best].close=close
            bell[best].wet=echo
        }
    }

    // Keep the dice and the last event. Forget everything else.
    private mutating func forget() {
        asleep=true;fresh=true
        gate=0;due=0;at=0;beat=0
        out=Quad();was=V4.zero
        bells=Belfry()
        pip=Pip();press=Run();keyAge=9
        first=Car();second=Car();ageA=9;ageB=9
        rank=Rank();singing=false
        clock = -1;heard = -1;stale=0;alarmed=false
        flight=V8.zero;hits=V8.zero;slip=0;slid=0;rough=1
        blast=0;swung=9;crunch=Run();chains=Run()
        tumble=Run();heel=Run();scuff=0
        wind=0;windTop=0;moving=false;judder=Run();motor=Ears()
        hen=Duck();drake=Duck(calls:Run(left:2,wait:2.7));cackle=Run()
        pond=V2.zero;drop=Pip();dropAge=9;drips=Run(left:1,wait:0.7)
        grind=Air();bang=Air();skid=Air();roll=Air();swash=Air()
        parkAt=0;townAt=0;parkLeft=0;townLeft=0
        parkDull=V4.zero;townDull=0;parkEnd=V2.zero;townEnd=V2.zero
        // Wiped where it is, so there is never a spare one on the stack.
        withUnsafeMutableBytes(of:&park) {Self.wipe($0)}
        withUnsafeMutableBytes(of:&nooks) {Self.wipe($0)}
        withUnsafeMutableBytes(of:&town) {Self.wipe($0)}
    }
    private static func wipe(_ raw:UnsafeMutableRawBufferPointer) {
        if let base=raw.baseAddress {memset(base,0,raw.count)}
    }

    // Straight through when it is quiet, and never past one over the root of k.
    @inline(__always) private static func soft(_ x:V16,_ k:Float)->V16 {
        let tall:V16=x*x*k
        // Below this no single sample is loud enough to need holding down.
        if total(tall)<0.04 {return x}
        let q:V16=V16(repeating:1)+tall*tall
        return x/q.squareRoot().squareRoot()
    }
    // Sixteen dice, each from minus one to one.
    @inline(__always) private mutating func toss()->V16 {
        dice=dice &* Dice(repeating:1664525) &+ Dice(repeating:1013904223)
        let bits:Dice=(dice &>> Dice(repeating:9)) | Dice(repeating:0x40000000)
        return unsafeBitCast(bits,to:V16.self)-V16(repeating:3)
    }
    @inline(__always) private static var count:V16 {
        V16(lowHalf:V8(0,1,2,3,4,5,6,7),highHalf:V8(8,9,10,11,12,13,14,15))
    }
    // The next sixteen places of something going round, in turns.
    @inline(__always) private static func spin(_ phase:inout Float,_ step:Float)->V16 {
        let turns:V16=V16(repeating:phase)+count*step
        phase+=step*16
        phase-=floor(phase)
        return turns
    }
    // A sine of a phase in turns, good to one part in fifty thousand.
    @inline(__always) private static func wave(_ turns:V16)->V16 {
        let one=V16(repeating:1),half=V16(repeating:0.5)
        let x:V16=(turns-down(turns+half))*2
        let w:V16=x*x
        let c:V16=V16(repeating:0.518064)-w*0.063616
        let b:V16=w*c-V16(repeating:2.025244)
        let a:V16=w*b+V16(repeating:3.141593)
        return x*(one-w)*a
    }
    @inline(__always) private static func down(_ v:V16)->V16 {
        let a:V8=v.lowHalf,b:V8=v.highHalf
        let low=V8(lowHalf:floor(a.lowHalf),highHalf:floor(a.highHalf))
        let high=V8(lowHalf:floor(b.lowHalf),highHalf:floor(b.highHalf))
        return V16(lowHalf:low,highHalf:high)
    }
    // Nothing below nought.
    @inline(__always) private static func above(_ v:V16)->V16 {
        let a:V8=v.lowHalf,b:V8=v.highHalf,none=V4.zero
        let low=V8(lowHalf:simd_max(a.lowHalf,none),highHalf:simd_max(a.highHalf,none))
        let high=V8(lowHalf:simd_max(b.lowHalf,none),highHalf:simd_max(b.highHalf,none))
        return V16(lowHalf:low,highHalf:high)
    }
    // A straight line from one number to another, a sixteenth at a time.
    @inline(__always) private static func slide(_ from:Float,_ to:Float)->V16 {
        let part:V16=(count+V16(repeating:1))*0.0625
        return V16(repeating:from)+part*(to-from)
    }
    // The same through four numbers, a quarter at a time.
    @inline(__always) private static func draw(_ from:Float,_ to:V4)->V16 {
        let p=V4(repeating:from),q=V4(repeating:to.x),s=V4(repeating:to.y)
        let t=V4(repeating:to.z),u=V4(repeating:to.w)
        let a=V16(lowHalf:V8(lowHalf:p,highHalf:q),highHalf:V8(lowHalf:s,highHalf:t))
        let b=V16(lowHalf:V8(lowHalf:q,highHalf:s),highHalf:V8(lowHalf:t,highHalf:u))
        let k=V4(0.25,0.5,0.75,1)
        let part=V16(lowHalf:V8(lowHalf:k,highHalf:k),highHalf:V8(lowHalf:k,highHalf:k))
        return a+(b-a)*part
    }
    // One for every four.
    @inline(__always) private static func thin(_ v:V16)->V4 {
        let a:V8=v.lowHalf,b:V8=v.highHalf
        let all=V4(four(a.lowHalf),four(a.highHalf),four(b.lowHalf),four(b.highHalf))
        return all*0.25
    }
    @inline(__always) private static func four(_ v:V4)->Float {(v.x+v.y)+(v.z+v.w)}
    @inline(__always) private static func total(_ v:V16)->Float {
        let a:V8=v.lowHalf+v.highHalf
        return four(a.lowHalf+a.highHalf)
    }
    @inline(__always) private static func part(_ x:Float)->Float {x-floor(x)}
    private static func ease(_ a:Float,_ b:Float,_ x:Float)->Float {
        let u:Float=min(max(0,(x-a)/(b-a)),1)
        return u*u*(3-2*u)
    }
    // Anything that is not a number is nothing.
    private static func within(_ x:Float,_ low:Float,_ high:Float)->Float {
        x.isFinite ? min(max(x,low),high):0
    }
    private static func spot(_ v:V2)->V2 {V2(within(v.x,0,1),within(v.y,-1,1))}
    // A pan as a gain for each ear. Straight ahead is one in both.
    private static func place(_ pan:Float)->V2 {
        let p:Float=min(max(-1,pan),1)*0.85
        return V2((1-p).squareRoot(),(1+p).squareRoot())
    }
    private static func ears(_ spot:V2)->V2 {place(spot.y)*spot.x}
    // From nought to one.
    @inline(__always) private mutating func luck()->Float {
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        return Float(seed>>8)*5.9604645e-8
    }

    // Everything that depends on the sample rate and nothing else.
    private mutating func fit(_ dt:Float) {
        given=dt
        shift=dt<0.0000078 ? 2:(dt<0.0000155 ? 1:0)
        wrap=(16<<shift)-1
        pace=dt*Float(1<<shift)
        beat=0
        // The walls run at a quarter of whatever that is.
        let slow:Float=pace*4
        let hall=V4(0.0394,0.0487,0.0563,0.0619),shed=V4(0.083,0.131,0.177,0.239)
        for i in 0..<4 {
            halls[i]=Int32(min(max(hall[i]/slow,2),1019))
            sheds[i]=Int32(min(max(shed[i]/slow,2),4091))
            parkKeep[i]=exp(-3.636*hall[i])
        }
        corners=SIMD2<Int32>(Int32(min(0.0061/slow,250)),Int32(min(0.0107/slow,250)))
        parkSoak=1-exp(-19300*slow)
        townSoak=1-exp(-16300*slow)
    }

    // What everything is made of.
    private static func stuff(_ thing:Thing)->Stuff {
        switch thing {
        // The key, and the rest of the bunch, and somebody else's locks.
        case .button:return Stuff(V4(1420,2650,4380,6900),V4(210,240,300,380),V4(0.8,1,0.6,0.4))
        case .brass:return Stuff(V4(2093,3480,5768,8240),V4(8,13,20,30),V4(1,0.35,0.45,0.15))
        case .ring:return Stuff(V4(3950,5620,7480,9900),V4(24,30,38,50),V4(0.8,1,0.7,0.4))
        case .lock:return Stuff(V4(118,243,512,1190),V4(34,42,58,80),V4(1,0.8,0.5,0.25))
        // The height bar and whatever has just met it.
        case .tube:return Stuff(V4(218,538,1001,1680),V4(2.6,3.6,5.5,8),V4(1,0.9,0.7,0.4))
        case .pole:return Stuff(V4(360,752,1290,2350),V4(3.2,4.4,7,11),V4(0.9,1,0.6,0.45))
        case .roof:return Stuff(V4(74,131,226,417),V4(11,15,20,28),V4(1,0.9,0.7,0.5))
        case .panel:return Stuff(V4(290,610,1120,1980),V4(26,34,46,66),V4(0.9,1,0.7,0.5))
        case .chain:return Stuff(V4(1730,2950,4420,6310),V4(30,38,48,66),V4(0.7,1,0.7,0.4))
        // The chair.
        case .leg:return Stuff(V4(742,1630,2890,4570),V4(22,30,42,60),V4(0.8,1,0.6,0.35))
        case .seat:return Stuff(V4(163,297,488,811),V4(28,36,48,70),V4(1,0.8,0.5,0.3))
        // A stone, and the door it is in.
        case .stone:return Stuff(V4(1900,3050,4400,6300),V4(130,170,220,300),V4(0.6,1,0.8,0.5))
        case .skin:return Stuff(V4(310,560,930,1480),V4(42,55,70,90),V4(0.8,1,0.7,0.5))
        // The shutter.
        case .slat:return Stuff(V4(365,824,1533,2710),V4(30,38,52,75),V4(0.8,1,0.6,0.35))
        case .drum:return Stuff(V4(58,117,190,334),V4(6,8,11,17),V4(1,0.8,0.6,0.35))
        }
    }
}
