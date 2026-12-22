import Foundation
import simd

// Two pips and it goes. The noises off for the opening, and the little radio
// that the menu tune ends up in.
//
// Short, short, long. Loveday's camera does it, and so do the comb and the bus.
// It is how she rocks the ladder and pours the rain, and it is the tune she
// hums, which goes over the top of the one the menu already plays. The gap is
// as close together as the horn will let you have them, which is 0.55 of a
// second. That is near enough one beat of the menu tune.
//
// It is made sixteen samples at a time and sample() hands them out one by one.
// Nothing allocates or locks, init included. PILOTSOUND.md has the wiring, the
// times and the levels.
struct PilotSound {
    struct Field {
        /// How much of all this gets to you, 0...1. At zero it fades, goes to
        /// sleep and hands the tune straight back.
        var level:Float=0
        /// Where your ears are, and which way is right, on the game's own map.
        /// In a shot that is the camera, and after that it is Jo. Left alone,
        /// this is the first shot.
        var ear=SIMD2<Float>(-8.3,22.6)
        var across=SIMD2<Float>(-0.956,-0.292)
        /// 1 with your head inside the Midge.
        var cabin:Float=0

        // Where everything is. They start where the story puts them, so only
        // send the ones that move.
        var car=SIMD2<Float>(-5.38,15.5)
        var lady=SIMD2<Float>(-6.95,15)
        var ladder=SIMD2<Float>(-5.5,12.3)
        /// Loveday's camera, on its tripod.
        var lens=SIMD2<Float>(-8.3,22.6)
        /// Loveday.
        var her=SIMD2<Float>(-5.5,12.3)
        var radio=SIMD2<Float>(-5.5,12.3)
        var bus=SIMD2<Float>(-2,43)

        /// How hard she is pouring, 0...1.
        var pour:Float=0
        /// 1 while she is up the ladder and nobody has hold of it.
        var rock:Float=0
        /// 1 while she is humming along.
        var hum:Float=0

        /// 1 while the title is on the screen.
        var title:Float=0
        /// How much of my tune goes on top of the one on the radio.
        var lead:Float=1
        /// 1 with a record on, 0 between records.
        var record:Float=1
        /// 1 once the radio is shut in the bus.
        var aboard:Float=0
        /// Somebody is talking, 0...1.
        var talk:Float=0

        /// How many steps Loveday has taken. Each new one is a footfall.
        var feet:Int=0
        /// The bits are in PILOTSOUND.md. A new id fires them.
        var events:Int=0
        var id:Int=0
    }

    private typealias V2=SIMD2<Float>
    private typealias V4=SIMD4<Float>
    private typealias V8=SIMD8<Float>
    private typealias V16=SIMD16<Float>
    private typealias V32=SIMD32<Float>
    private typealias V64=SIMD64<Float>
    private typealias Dice=SIMD16<UInt32>
    private typealias Four=SIMD4<UInt32>

    // MARK: For the picture

    /// Where the ladder is: 0 on its good legs and 1 over on the short one.
    private(set) var lean:Float=0
    /// How far she has tipped the can, 0...1.
    private(set) var tip:Float=0

    /// Beats a second in the menu tune, and the gap between two pips.
    static var tempo:Float {1.85}
    static var gap:Float {0.55}
    /// How long the lady goes round for, and when she lands in the seat.
    static var settled:Float {1.8}
    static var landed:Float {2.05}

    /// Which way the lady is leaning, and how far, this long after the door
    /// catches her. 1 is as far over as she gets.
    static func wobble(_ t:Float)->SIMD2<Float> {
        if !(t>0 && t<settled) {return SIMD2<Float>(0,0)}
        let angle:Float=2*Float.pi*turns(t)
        let start:Float=min(1,12*t),end:Float=1-ease(1.5,1.8,t)
        let far:Float=pow(1-t/1.86,0.6)*start*end
        return SIMD2<Float>(cos(angle),sin(angle))*far
    }
    // How many times round that is. It gets quicker and quicker.
    private static func turns(_ t:Float)->Float {
        10.3*(1-pow(max(0,1-t/1.86),0.38))
    }
    /// Seconds until the next bar line of the menu tune, if you want to cut on it.
    static func untilBar(_ beat:Float)->Float {
        if !beat.isFinite {return 0}
        let into:Float=beat-4*floor(beat/4)
        return (4-into)/tempo
    }

    // MARK: The tune

    /// What the tune does on this beat of its thirty-two, in Hz. 0 is nothing new.
    static func note(_ beat:Int)->Float {
        let n=written(beat&31)
        return n>0 && n<15 ? hertz(n):0
    }

    // One hex digit to a beat and sixteen beats to a row, in semitones up from
    // the B below middle C. 0 leaves it alone and F is a rest. The menu goes
    // round A, F, C and G, all of them minor, twice in thirty-two beats. The
    // first row goes over that and so does the second, so they can swap.
    private static func written(_ k:Int)->Int {
        digit(k<16 ? 0x55A0119011803360:0x55D00B968064300F,k)
    }
    // Loveday doesn't know all of it, and she has to breathe.
    private static func hummed(_ k:Int)->Int {
        digit(k<16 ? 0x55A0119F1180336F:0x55D0F09080F0300F,k)
    }
    private static func digit(_ row:UInt64,_ k:Int)->Int {
        Int((row>>UInt64(60-4*(k&15)))&15)
    }
    private static func hertz(_ n:Int)->Float {246.942*pow(2,Float(n)/12)}
    // How many beats until something else happens.
    private static func beats(_ k:Int,_ hers:Bool=false)->Int {
        var n=1
        while n<4 {
            let next=(k+n)&31
            if (hers ? hummed(next):written(next)) != 0 {break}
            n+=1
        }
        return n
    }
    // Two the same in a row are two pips.
    private static func short(_ k:Int)->Bool {
        let n=written(k)
        return n==written((k+1)&31) || n==written((k+31)&31)
    }

    // MARK: What makes the noise

    private enum Thing:Int32 {
        case leg=1,slab,tread,sole
        case rim,body,shin
        case thump,glass,shell
        case ply,head
    }

    // Partials in Hz, how fast each dies per second, and how loud each is. The
    // first has to die slowest.
    private struct Stuff {
        let hz:V4,fall:V4,loud:V4
        init(_ hz:V4,_ fall:V4,_ loud:V4) {self.hz=hz;self.fall=fall;self.loud=loud}
    }

    // The first sixteen samples of something ringing, by doubling, the sixteen
    // there would have been before those, and what makes the next lot out of
    // them. late is how many samples in it starts. It is nonsense until then,
    // so cover that up.
    private struct Arc {
        let now:V16,before:V16,c:Float,s:Float,early:Float
        init(_ turns:Float,_ drop:Float,_ late:Float) {
            let angle:Float=2*Float.pi*turns,keep:Float=exp(-drop)
            let c1:Float=keep*cos(angle),s1:Float=keep*sin(angle)
            let c2:Float=c1*c1-s1*s1,s2:Float=2*c1*s1
            let c4:Float=c2*c2-s2*s2,s4:Float=2*c2*s2
            let c8:Float=c4*c4-s4*s4,s8:Float=2*c4*s4
            let back:Float=exp(drop*late)
            let p:Float=back*cos(angle*late)
            let q:Float = -back*sin(angle*late)
            let a1=V2(p,p*c1-q*s1),b1=V2(q,p*s1+q*c1)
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
            early=back
        }
    }

    // One struck thing. It always starts from nothing, so it never clicks.
    private struct Bell {
        var x0=V16.zero,x1=V16.zero,x2=V16.zero,x3=V16.zero
        var w0=V16.zero,w1=V16.zero,w2=V16.zero,w3=V16.zero
        var c=V4.zero,s=V4.zero,ears=V2.zero
        // It is never louder than level, and level says when to stop. The
        // spare ones fill it up to a round number, so a row has no gaps in it.
        var level:Float=0,fade:Float=0,tune:Float=0,who:Int32=0,spare=V2.zero

        @inline(__always) mutating func ring(_ l:inout V16,_ r:inout V16) {
            let low:V16=x0+x1,high:V16=x2+x3
            let all:V16=low+high
            l+=all*ears.x
            r+=all*ears.y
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
            let turns:V4=stuff.hz*(pitch*dt),drop:V4=stuff.fall*dt
            let a=Arc(turns.x,drop.x,0),b=Arc(turns.y,drop.y,0)
            let d=Arc(turns.z,drop.z,0),e=Arc(turns.w,drop.w,0)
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
        var a=Bell(),b=Bell(),c=Bell(),d=Bell(),e=Bell()
        var f=Bell(),g=Bell(),h=Bell(),i=Bell(),j=Bell()
    }
    // How many of those can ring at once. There isn't room for more than ten.
    private static var atOnce:Int {10}

    // One small tick: a drop landing, a tooth of a comb, a bit of grit. It is a
    // note that dies at once, with some fluff in it.
    private struct Fleck {
        var x=V16.zero,w=V16.zero
        var ears=V2.zero,c:Float=0,s:Float=0
        var level:Float=0,fade:Float=0,rough:Float=0,spare:Float=0
        // Lots of sixteen samples to wait, and then the odd ones.
        var late:Int32=0,odd:Int32=0
        // The same again. These make it a hundred and ninety-two bytes.
        var pad=V2.zero,more=V4.zero

        mutating func start(_ arc:Arc,_ force:Float,_ ears:V2,_ rough:Float,_ wait:Int) {
            x=arc.now*force;w=arc.before*force
            c=arc.c;s=arc.s
            fade=arc.s.squareRoot()
            // By rights it was louder than that before it started.
            level=force*arc.early
            self.ears=ears;self.rough=rough
            late=Int32(wait>>4);odd=Int32(wait&15)
        }
        @inline(__always) mutating func ring(_ grain:V16,_ l:inout V16,_ r:inout V16) {
            if late>0 {late-=1;return}
            var sound:V16=x+x*grain*rough
            if odd>0 {
                let early=PilotSound.count .< Float(odd)
                sound.replace(with:0,where:early)
                odd=0
            }
            l+=sound*ears.x
            r+=sound*ears.y
            let next:V16=x*c-w*s
            w=x
            x=next
            level*=fade
        }
    }
    private struct Eight {
        var a=Fleck(),b=Fleck(),c=Fleck(),d=Fleck(),e=Fleck(),f=Fleck(),g=Fleck(),h=Fleck()
    }
    private struct Flurry {var a=Eight(),b=Eight(),c=Eight()}
    private static var inFlight:Int {24}

    // Four brushes, which are all noise through a filter. There is one lot for
    // water and one for everything else.
    private struct Brush {
        var a=V4.zero,b=V4.zero,g=V4(repeating:0.1),k=V4(repeating:1.5)
        var left=V4.zero,right=V4.zero,leftTo=V4.zero,rightTo=V4.zero
        var dice=Four(0x1b873593,0x9e3779b1,0x5a17c06d,0xe6546b64)
        var on:Bool {
            let now:Float=PilotSound.four(left+right),next:Float=PilotSound.four(leftTo+rightTo)
            return now+next>0.00001
        }

        mutating func tune(_ i:Int,_ hz:Float,_ wide:Float,_ dt:Float) {
            let turn:Float=min(max(20,hz)*dt,0.42)
            g[i]=tan(Float.pi*turn)
            k[i]=wide
        }
        mutating func aim(_ i:Int,_ ears:V2) {leftTo[i]=ears.x;rightTo[i]=ears.y}

        @inline(__always) mutating func sweep(_ l:inout V16,_ r:inout V16) {
            let one=V4(repeating:1),quick:Float=0.35
            let c1:V4=one/(one+g*(g+k))
            let c2:V4=g*c1
            let c3:V4=g*c2
            var nextL:V4=left+(leftTo-left)*quick
            var nextR:V4=right+(rightTo-right)*quick
            // One that has stopped is stopped, and not very nearly stopped.
            let sizeL:V4=nextL*nextL,sizeR:V4=nextR*nextR
            let goneL=sizeL .< 1e-16
            let goneR=sizeR .< 1e-16
            nextL.replace(with:0,where:goneL)
            nextR.replace(with:0,where:goneR)
            let stepL:V4=(nextL-left)*0.0625
            let stepR:V4=(nextR-right)*0.0625
            var p=a,q=b,x=left,y=right,die=dice
            var outL=V16.zero,outR=V16.zero
            for i in 0..<16 {
                die=die &* Four(repeating:1664525) &+ Four(repeating:1013904223)
                let bits:Four=(die &>> Four(repeating:9)) | Four(repeating:0x40000000)
                let white:V4=unsafeBitCast(bits,to:V4.self)-V4(repeating:3)
                let d:V4=white-q
                let v:V4=p*c1+d*c2
                let w:V4=q+p*c2+d*c3
                p=v*2-p
                q=w*2-q
                let sound:V4=v*k
                x+=stepL
                y+=stepR
                outL[i]=PilotSound.four(sound*x)
                outR[i]=PilotSound.four(sound*y)
            }
            a=p;b=q;dice=die
            left=nextL;right=nextR
            l+=outL
            r+=outR
        }
    }

    // Rain on a sheet of steel. A drop is a very short burst of noise, and the
    // steel rings a bit every time it gets one. The first eight are the roof
    // from outside, four to a side, and the last eight are the same roof from
    // underneath.
    private struct Sheet {
        var y=V16.zero,w=V16.zero,c=V16.zero,s=V16.zero,push=V16.zero
        var dice=Four(0x27d4eb2f,0xa4093822,0x165667b1,0x7ed55d16)
        var drop=V2.zero,dull=V2.zero,ears=V2(1,1)
        // One sample in how many has a drop in it, more or less.
        var rare:Float=1,fade:Float=0.96,wide:Float=1
        // The splash, the ring, and the ring from inside.
        var splash:Float=0,ring:Float=0,under:Float=0
        var splashTo:Float=0,ringTo:Float=0,underTo:Float=0
        var on:Bool {
            let now:Float=splash+ring+under,next:Float=splashTo+ringTo+underTo
            return now+next>0.000001
        }

        mutating func tune(_ dt:Float) {
            let hz=V16(lowHalf:V8(330,523,880,1397,311,587,784,1480),
                       highHalf:V8(110,165,262,392,98,165,294,440))
            let fall=V16(lowHalf:V8(42,50,64,90,42,50,64,90),
                         highHalf:V8(24,30,40,56,24,30,40,56))
            let loud=V16(lowHalf:V8(0.7,1,0.8,0.45,0.7,1,0.8,0.45),
                         highHalf:V8(1,1,0.7,0.4,1,1,0.7,0.4))
            for i in 0..<16 {
                let turn:Float=2*Float.pi*hz[i]*dt,keep:Float=exp(-fall[i]*dt)
                c[i]=2*keep*cos(turn)
                s[i]=keep*keep
                push[i]=sin(turn)*loud[i]
            }
            fade=exp(-2000*dt)
        }
        mutating func hush() {
            splashTo=0;ringTo=0;underTo=0
            if on {return}
            y=V16.zero;w=V16.zero;drop=V2.zero;dull=V2.zero
            splash=0;ring=0;under=0
        }

        @inline(__always) mutating func fall(_ l:inout V16,_ r:inout V16,
                                             _ il:inout V16,_ ir:inout V16) {
            splash+=(splashTo-splash)*0.2
            ring+=(ringTo-ring)*0.2
            under+=(underTo-under)*0.2
            var a=y,b=w,d=drop,soft=dull,die=dice
            if d.x<0.000001 {d.x=0}
            if d.y<0.000001 {d.y=0}
            // It can be a while until the next one, so stop these properly.
            if abs(soft.x)<0.000000001 {soft.x=0}
            if abs(soft.y)<0.000000001 {soft.y=0}
            let gone=(a*a+b*b) .< 1e-18
            a.replace(with:0,where:gone)
            b.replace(with:0,where:gone)
            var hitL=V16.zero,hitR=V16.zero
            var outL=V16.zero,outR=V16.zero,inL=V16.zero,inR=V16.zero
            for i in 0..<16 {
                die=die &* Four(repeating:1664525) &+ Four(repeating:1013904223)
                let bits:Four=(die &>> Four(repeating:9)) | Four(repeating:0x40000000)
                let white:V4=unsafeBitCast(bits,to:V4.self)-V4(repeating:3)
                if white.x>rare {d.x+=0.3+0.7*abs(white.z)}
                if white.y>rare {d.y+=0.3+0.7*abs(white.w)}
                let hit:V2=d*V2(white.z,white.w)
                d*=fade
                soft+=(hit-soft)*0.55
                let both=V8(lowHalf:V4(repeating:hit.x),highHalf:V4(repeating:hit.y))
                let feed=V16(lowHalf:both,highHalf:both)
                let next:V16=a*c-b*s+feed*push
                b=a
                a=next
                hitL[i]=soft.x;hitR[i]=soft.y
                outL[i]=PilotSound.four(next.lowHalf.lowHalf)
                outR[i]=PilotSound.four(next.lowHalf.highHalf)
                inL[i]=PilotSound.four(next.highHalf.lowHalf)
                inR[i]=PilotSound.four(next.highHalf.highHalf)
            }
            y=a;w=b;drop=d;dull=soft;dice=die
            let one:V16=outL*ring+hitL*splash
            let two:V16=outR*ring+hitR*splash
            // The further off it is the less there is between one side and the
            // other.
            let mine:Float=0.5+0.5*wide,other:Float=0.5-0.5*wide
            l+=(one*mine+two*other)*ears.x
            r+=(two*mine+one*other)*ears.y
            il+=inL*under
            ir+=inR*under
        }
    }

    // A drop going into some water. The bubble it makes gets smaller, so it
    // goes up.
    private struct Drip {
        var phase:Float=0,step:Float=0,climb:Float=1,level:Float=0,fade:Float=0.9,spare:Float=0
        var ears=V2.zero
        @inline(__always) mutating func ring(_ l:inout V16,_ r:inout V16) {
            let x:V16=PilotSound.spin(&phase,step)
            let next:Float=level*fade
            let sound:V16=PilotSound.wave(x)*PilotSound.ramp(level,next)
            l+=sound*ears.x
            r+=sound*ears.y
            level=next
            step*=climb
        }
    }
    private struct Puddle {
        var a=Drip(),b=Drip(),c=Drip(),d=Drip(),e=Drip(),f=Drip(),g=Drip(),h=Drip()
    }
    private static var inPuddle:Int {8}

    // One small whistle that leans on itself. The harder it leans the more there
    // is in it, so it can be a beep, a motor, a horn or somebody humming. quick
    // is how fast it does as it is told.
    private struct Pip {
        var phase:Float=0,step:Float=0.02,level:Float=0,to:Float=0
        var bite:Float=0,quick:Float=0.3,ears=V2.zero
        var on:Bool {level+to>0.00005}
        @inline(__always) mutating func chirp()->V16 {
            let x:V16=PilotSound.spin(&phase,step)
            let next:Float=level+(to-level)*quick
            let tone:V16=PilotSound.wave(x+PilotSound.wave(x)*bite)
            let sound:V16=tone*PilotSound.ramp(level,next)
            level=next
            return sound
        }
        @inline(__always) mutating func sing(_ l:inout V16,_ r:inout V16) {
            let sound:V16=chirp()
            l+=sound*ears.x
            r+=sound*ears.y
        }
    }

    // Floats held inside the struct, for what comes back off the pub. No heap.
    private struct Bay {var a=V64.zero,b=V64.zero,c=V64.zero,d=V64.zero}
    private struct Wall {var a=Bay(),b=Bay(),c=Bay(),d=Bay()}
    private struct Yard {var a=Wall(),b=Wall(),c=Wall(),d=Wall()}

    // MARK: Where we have got to

    private enum Place:Int {
        case car,lady,ladder,lens,her,radio,bus
        // The same places again, for things that carry differently.
        case mouth,can,flash
    }

    // What the game says. Each place is a gain and a pan.
    private var level:Float=0,gate:Float=0,cabin:Float=0,cab:Float=0
    private var pour:Float=0,rock:Float=0,hum:Float=0,title:Float=0,top:Float=1
    private var record:Float=1,aboard:Float=0,talk:Float=0,talking:Float=0
    private var places=V32.zero,placesTo=V32.zero
    // How much of the water lands on the car, and how clear the radio is, in Hz.
    private var tin:Float=1,bright:Float=7000
    private var seen=0,due=0,stepped=0,asleep=true,fresh=true

    // Sixteen samples for each ear and then for each side of what I put on the
    // radio, and which of them is next. Above 64k it runs at half the rate and
    // shift says so.
    private struct Reel {var l=V16.zero,r=V16.zero,p=V16.zero,q=V16.zero}
    private var out=Reel(),at=0,wrap=15,shift=0,was=V4.zero
    private var given:Float=0,pace:Float=0,slot=0
    private var seed:UInt32=19_520
    private var dice=Dice(
        lowHalf:SIMD8<UInt32>(0x1b873593,0x9e3779b1,0x5a17c06d,0xe6546b64,
                              0x38b34ae5,0x85ebca6b,0x6f1d9a27,0xc2b2ae3d),
        highHalf:SIMD8<UInt32>(0x27d4eb2f,0xa4093822,0x165667b1,0x7ed55d16,
                               0xfd7046c5,0x4b1f62c9,0xb55a4f09,0x0d2c9f71))
    private var bells=Belfry(),flecks=Flurry(),crackling=false
    private var fuzz:Float=0,fuzzSoak:Float=0.5
    private var wash=Brush(),sheet=Sheet(),puddle=Puddle(),dripping=false
    private var rub=Brush(dice:Four(0x38b34ae5,0x85ebca6b,0x6f1d9a27,0xc2b2ae3d))
    private var beep=Pip(),whine=Pip(),motor=Pip(),squeak=Pip()
    private var hornLow=Pip(),hornHigh=Pip()

    // What the second lot of brushes has been asked for this time round, four
    // numbers each: how loud, what pitch, how wide and where from. Each one only
    // does one thing at a time, so the loudest gets it.
    private var asks=V16.zero

    // How long ago each thing started, in seconds. 99 is not yet.
    private struct Ages {
        var boots:Float=99,lady:Float=99,beep:Float=99,flash:Float=99
        var gulls:Float=99,down:Float=99,prints:Float=99,pencil:Float=99
        var quiet:Float=99,comb:Float=99,board:Float=99,bus:Float=99
        var slosh:Float=99
    }
    private var ages=Ages()

    // The beat, 0 up to 32. flip is 16 when the two halves have changed places.
    private var pulse:Float=0,beatNow = -1,flip=0

    // The ladder. foot is which beat of the bar it goes on, or -1 when it isn't
    // going, and tapIn is how long until it lands.
    private var rocking:Float=0,foot = -1,tapIn:Float = -1,tapSecond=false,descending=false

    // The rain, how much of it is still on the car, and how much is still on the
    // ladder.
    private var wet:Float=0,roofWet:Float=0,soaked:Float=0
    private var dripIn:Float=1,dripAt=0
    private var sloshLoud:Float=1,sloshLong:Float=1,sloshAt=Place.car

    // Who is on the radio: what note it is on, where that is going, and how long
    // is left of it.
    private var leadA=Pip(quick:0.06),leadB=Pip(quick:0.06),leadGain:Float=0
    private var leadHz:Float=660,leadTo:Float=660,leadAge:Float=9,leadHold:Float=0,leadShort=false
    private var shown=false,boarding=false,leaving=false

    // And who is up the ladder.
    private var voice=Pip(quick:0.014)
    private var humHz:Float=330,humTo:Float=330,humAge:Float=9,humHold:Float=0
    private var humIn:Float = -1,humNext:Float=330,humLong:Float=0,humShort=false
    private var joined=false,breath:Float=0

    // Which flash this is, the pencil, the comb, and Loveday's feet.
    private var flashes=0,penSize:Float=1
    private var combWait:Float=0,teeth=0
    private var steps=0,footIn:Float=0,other=false,carrying=false

    // The radio. whole is how much of the tune gets out as it was, and speaker is
    // how much comes out of the little one for each ear.
    // The menu bed starts at unity before the prologue opens. The
    // radio's own surface noise must start at zero. Otherwise it leaks
    // through the dry path for several milliseconds on every wake.
    private var titleNoise:Float=0,titleNoiseTo:Float=0
    private var whole:Float=1,wholeTo:Float=1,disc:Float=1,discTo:Float=1
    private var speaker=V2.zero,speakerTo=V2.zero
    private var soon:Float=0.004,slow:Float=0.0002,soak:Float=0.5
    private var thin=V4.zero,warm=V4.zero
    private var thinA:Float=0,thinB:Float=0,warmA:Float=0,warmB:Float=0,dull:Float=0
    private var hiss:Float=0,crack:Float=0,groove:Float=0,playing=true

    // What comes back off the pub, and what gets through a car door.
    private var yard=Yard(),yardAt=0,yardLeft:Float=0,yardDull:Float=0,yardSoak:Float=0.4
    private var taps=SIMD4<Int32>(1104,1776,2352,2952)
    private var doorA=V2.zero,doorB=V2.zero,doorSoak:Float=0.08

    init() {}

    // MARK: In and out

    mutating func set(_ field:Field) {
        let wanted:Float=Self.within(field.level,0,1)
        var bits=0
        if field.id != seen {seen=field.id;bits=field.events&4095}
        if wanted<0.0005 {level=0;stepped=field.feet;return}
        level=wanted
        cabin=Self.within(field.cabin,0,1)
        pour=Self.within(field.pour,0,1);rock=Self.within(field.rock,0,1)
        hum=Self.within(field.hum,0,1);title=Self.within(field.title,0,1)
        top=Self.within(field.lead,0,1);record=Self.within(field.record,0,1)
        aboard=Self.within(field.aboard,0,1);talk=Self.within(field.talk,0,1)

        let ear=Self.tame(field.ear)
        var across=Self.tame(field.across)
        let long:Float=(across.x*across.x+across.y*across.y).squareRoot()
        across=long>0.001 ? across/long:V2(1,0)
        // The last number is how many metres off it has lost half of itself.
        put(.car,field.car,ear,across,7)
        put(.lady,field.lady,ear,across,7)
        put(.ladder,field.ladder,ear,across,7)
        put(.lens,field.lens,ear,across,7)
        put(.her,field.her,ear,across,7)
        put(.radio,field.radio,ear,across,7)
        put(.bus,field.bus,ear,across,14)
        put(.mouth,field.her,ear,across,3)
        put(.can,field.ladder,ear,across,1.5)
        put(.flash,field.lens,ear,across,12)

        // Further off is duller, and so is behind you.
        let to:V2=Self.tame(field.radio)-ear
        let metres:Float=(to.x*to.x+to.y*to.y).squareRoot()
        let front:Float=(to.y*across.x-to.x*across.y)/max(0.3,metres)
        bright=7500/(1+metres/25)*(front<0 ? 1+0.4*front:1)
        // It is only raining on the car while the car is still under it.
        let car:V2=Self.tame(field.car)-Self.tame(field.ladder)
        let clear:Float=(car.x*car.x+car.y*car.y).squareRoot()
        tin=1-Self.ease(4.7,6.7,clear)

        if asleep {
            asleep=false;fresh=true;at=0;slot=0
            stepped=field.feet
        }
        let more=field.feet &- stepped
        stepped=field.feet
        if more>0 {steps=min(3,steps+min(3,more))}
        due|=bits
    }
    private mutating func put(_ what:Place,_ at:V2,_ ear:V2,_ across:V2,_ half:Float) {
        let to:V2=Self.tame(at)-ear
        let metres:Float=(to.x*to.x+to.y*to.y).squareRoot()
        let u:Float=metres/half
        let side:Float=(to.x*across.x+to.y*across.y)/max(0.3,metres)
        let n=what.rawValue*2
        placesTo[n]=1/(1+u*u.squareRoot())
        placesTo[n+1]=side*Self.ease(0.2,2,metres)
    }
    private func spot(_ what:Place)->V2 {
        let n=what.rawValue*2
        return V2(places[n],places[n+1])
    }

    /// Left and right, with the tune in it. Give it the menu tune, use what comes
    /// back instead, and leave it wired in. beat is where the tune has got to, 0
    /// up to 32, or -1 if there isn't one.
    @inline(__always) mutating func sample(_ dt:Float,_ noise:Float,_ mid:Float,
                                           _ tune:SIMD2<Float> = SIMD2<Float>(0,0),
                                           _ beat:Float = -1)->SIMD2<Float> {
        if asleep {return tune}
        if at==0 {
            render(dt,beat)
            if asleep {return tune}
        }
        let n=at
        at=(n+1)&wrap
        let i=n&>>shift
        var now:V4=withUnsafeMutableBytes(of:&out) {(raw:UnsafeMutableRawBufferPointer)->V4 in
            let one=raw.bindMemory(to:Float.self)
            return V4(one[i],one[i+16],one[i+32],one[i+48])
        }
        if shift != 0 {
            // A straight line from the last one.
            let next=now
            let many=1&<<shift
            let part=(n&(many-1))+1
            now=was+(next-was)*(Float(part)/Float(many))
            if part==many {was=next}
        }
        return now.lowHalf+wireless(tune,now.highHalf)
    }

    // The tune as it was, and the tune out of a speaker the size of a biscuit.
    @inline(__always) private mutating func wireless(_ tune:V2,_ air:V2)->V2 {
        whole+=(wholeTo-whole)*soon
        titleNoise+=(titleNoiseTo-titleNoise)*soon
        disc+=(discTo-disc)*slow
        speaker+=(speakerTo-speaker)*soon
        let x:Float=tune.x.isFinite ? min(max(-2,tune.x),2):0
        let y:Float=tune.y.isFinite ? min(max(-2,tune.y),2):0
        let bed=V2(x,y)*disc
        let show=bed+air
        // There is no bottom on it at all.
        let mono:Float=(show.x+show.y)*0.5
        let d:Float=mono-thinB
        let v:Float=thinA*thin.x+d*thin.y
        let w:Float=thinB+thinA*thin.y+d*thin.z
        thinA=v*2-thinA
        thinB=w*2-thinB
        // It isn't happy about being turned up, and there is not much top.
        let hot:Float=(mono-v*thin.w-w)*2.6
        let e:Float=hot/(1+abs(hot))-warmB
        let p:Float=warmA*warm.x+e*warm.y
        let q:Float=warmB+warmA*warm.y+e*warm.z
        warmA=p*2-warmA
        warmB=q*2-warmB
        dull+=(q-dull)*soak
        return bed*whole+air*titleNoise+speaker*dull
    }

    @inline(never) private mutating func render(_ rate:Float,_ theirs:Float) {
        let dt:Float=min(max(0.000005,rate),0.000125)
        if dt != given {fit(dt)}
        if slot==0 {
            steer(pace*64,theirs)
            if asleep {return}
        }
        slot=(slot+1)&3
        var l=V16.zero,r=V16.zero
        if crackling {
            let grain:V16=fibres()
            var alive=false
            withUnsafeMutableBytes(of:&flecks) {(raw:UnsafeMutableRawBufferPointer)->Void in
                let fleck=raw.bindMemory(to:Fleck.self)
                for i in 0..<Self.inFlight where fleck[i].level>0.00004 {
                    fleck[i].ring(grain,&l,&r)
                    alive=true
                }
            }
            crackling=alive
        }
        withUnsafeMutableBytes(of:&bells) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let bell=raw.bindMemory(to:Bell.self)
            for i in 0..<Self.atOnce where bell[i].level>0.00004 {bell[i].ring(&l,&r)}
        }
        if dripping {
            var alive=false
            withUnsafeMutableBytes(of:&puddle) {(raw:UnsafeMutableRawBufferPointer)->Void in
                let drip=raw.bindMemory(to:Drip.self)
                for i in 0..<Self.inPuddle where drip[i].level>0.00004 {
                    drip[i].ring(&l,&r)
                    alive=true
                }
            }
            dripping=alive
        }
        if wash.on {wash.sweep(&l,&r)}
        if rub.on {rub.sweep(&l,&r)}
        if beep.on {beep.sing(&l,&r)}
        if whine.on {whine.sing(&l,&r)}
        if motor.on {motor.sing(&l,&r)}
        if squeak.on {squeak.sing(&l,&r)}
        if hornLow.on {hornLow.sing(&l,&r)}
        if hornHigh.on {hornHigh.sing(&l,&r)}
        if voice.on {voice.sing(&l,&r)}
        var il=V16.zero,ir=V16.zero
        if sheet.on {sheet.fall(&l,&r,&il,&ir)}
        let feed:V16=(l+r)*(0.5*(1-cab))
        reflect(feed,&l,&r)
        if cab>0 {shut(&l,&r)}

        // And what goes on the radio.
        var p=V16.zero,q=V16.zero
        if leadA.on {p=leadA.chirp();q=leadB.chirp()}
        if hiss+crack>0 {
            let grain:V16=toss()*(hiss+crack)
            p+=grain
            q+=grain
            crack=crack<0.00002 ? 0:crack*0.8
        }
        let next:Float=gate+(level-gate)*min(1,pace*16*14)
        let swell:V16=Self.ramp(gate,next)
        gate=next
        let much:V16=swell*Self.volume
        out.l=Self.soft((l+il)*much)
        out.r=Self.soft((r+ir)*much)
        out.p=p*swell
        out.q=q*swell
    }

    // Turns everything but the radio up or down.
    private static var volume:Float {1}

    // The pub, and whatever is over the road. It is very early and there is
    // nobody about, so you can hear it.
    private mutating func reflect(_ feed:V16,_ l:inout V16,_ r:inout V16) {
        if Self.total(feed*feed)>0.0000000001 {yardLeft=0.5}
        if yardLeft<=0 {return}
        let from=yardAt,far=taps,soft=yardSoak
        var left=V16.zero,right=V16.zero,dark=yardDull
        withUnsafeMutableBytes(of:&yard) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let cell=raw.bindMemory(to:Float.self)
            for i in 0..<16 {
                let n=from+i
                let a:Float=cell[(n-Int(far.x))&4095],b:Float=cell[(n-Int(far.y))&4095]
                let c:Float=cell[(n-Int(far.z))&4095],d:Float=cell[(n-Int(far.w))&4095]
                left[i]=a*0.17+c*0.1
                right[i]=b*0.15+d*0.09
                dark+=(feed[i]-dark)*soft
                let x:Float=dark+(c-d)*0.2
                cell[n&4095]=abs(x)<0.000000001 ? 0:x
            }
        }
        yardDull=abs(dark)<0.000000001 ? 0:dark
        yardAt=(from+16)&4095
        l+=left
        r+=right
    }

    // What gets in with the door closed, which is the bottom half of it.
    private mutating func shut(_ l:inout V16,_ r:inout V16) {
        let soft:Float=doorSoak,much:Float=cab
        var x=doorA,y=doorB
        for i in 0..<16 {
            let dry=V2(l[i],r[i])
            x+=(dry-x)*soft
            y+=(x-y)*soft
            let now:V2=dry+(y*0.8-dry)*much
            l[i]=now.x;r[i]=now.y
        }
        doorA=x;doorB=y
    }

    // MARK: What happens when

    // Everything slower than a waveform, once every 64 samples.
    @inline(never) private mutating func steer(_ on:Float,_ theirs:Float) {
        if level==0 && gate<0.0002 && whole==1 && disc==1 {forget();return}
        // It is a cut and not a fade, so it was all going on already.
        if fresh {gate=level;places=placesTo;cab=cabin;talking=talk;wet=pour}
        // Everything in here that slides gets where it is going. If it only got
        // nearer and nearer it would end up too small to count.
        let glide:Float=min(1,on*80)
        let far:V32=placesTo-places
        let near=(far*far) .< 1e-10
        places+=far*glide
        places.replace(with:placesTo,where:near)
        cab+=(cabin-cab)*glide
        if abs(cabin-cab)<0.0005 {cab=cabin}
        talking+=(talk-talking)*min(1,on*9)
        if abs(talk-talking)<0.0005 {talking=talk}
        yardLeft=max(0,yardLeft-on)
        // Nobody is making a noise until they say so.
        asks=V16.zero
        beep.to=0;whine.to=0;motor.to=0;squeak.to=0
        hornLow.to=0;hornHigh.to=0
        if due != 0 {
            let bits=due
            due=0
            fire(bits)
        }
        keepTime(on,theirs)
        theLadder(on)
        theRain(on)
        theDrips(on)
        theTune(on)
        theBoots(on)
        theLady(on)
        theCamera(on)
        theGulls(on)
        theClimb(on)
        thePrints(on)
        thePencil(on)
        theQuiet(on)
        theComb(on)
        theBoard(on)
        theFeet(on)
        theBus(on)
        theSlosh(on)
        theRadio(on)
        settle()
        fresh=false
    }

    private mutating func fire(_ bits:Int) {
        if bits&1 != 0 {ages.boots=0}
        if bits&2 != 0 {ages.lady=0}
        if bits&4 != 0 {ages.beep=0}
        if bits&8 != 0 {
            // If it was still filling up then this is the one nobody expects.
            let again=flashes==1 && ages.flash<5
            flashes=again ? 2:1
            ages.flash=0
        }
        if bits&16 != 0 {ages.gulls=0}
        if bits&32 != 0 {ages.down=0;descending=true}
        if bits&64 != 0 {ages.prints=0}
        if bits&128 != 0 {ages.pencil=0}
        if bits&256 != 0 {ages.quiet=0}
        if bits&512 != 0 {ages.comb=0}
        if bits&1024 != 0 {ages.board=0;boarding=true;carrying=true}
        if bits&2048 != 0 {ages.bus=0}
    }

    // The game's beat if there is one, and ours if there isn't.
    private mutating func keepTime(_ on:Float,_ theirs:Float) {
        var next:Float=pulse+on*Self.tempo
        var jumped=false
        if theirs>=0 && theirs<100000 {
            let there:Float=theirs-32*floor(theirs/32)
            var off:Float=there-next
            off-=32*(off/32).rounded()
            jumped=abs(off)>0.1
            next=there
        }
        if next>=32 {next-=32}
        pulse=next
        let b=Int(next)&31
        if b==beatNow {return}
        beatNow=b
        // Turning up in the middle of a beat is not a beat.
        if jumped && next-floor(next)>0.1 {return}
        onBeat(b)
    }
    private mutating func onBeat(_ b:Int) {
        // She rocks on an even beat, so you never wait more than a second.
        if rock>0.5 && !descending {
            if foot<0 && (b&1)==0 {foot=b&3}
            let u=(b-foot)&3
            if foot>=0 && u<2 {
                tapIn=0.003+0.018*luck()
                tapSecond=u==1
            }
        }
        if boarding && (b&3)==0 {
            // The tune goes with her, from the next bar line.
            boarding=false;leaving=true
            turn(0)
        }
        let k=(b+flip)&31
        if title>0.5 || leaving {lead(k)}
        sing(b,k)
    }

    // MARK: The ladder

    // One leg is short. She leans out over it and down it goes, she leans back
    // and down go the others, and then she pours. Short, short, long.
    private mutating func theLadder(_ on:Float) {
        let free=rock>0.5 && !descending
        if rock<=0.5 {descending=false}
        rocking+=((free ? 1:0)-rocking)*min(1,on*11)
        if !free {
            foot = -1;tapIn = -1
            if rocking<0.0005 {rocking=0}
        }
        if tapIn>=0 {
            tapIn-=on
            if tapIn<0 {tap()}
        }
        var over:Float=0,swell:Float=0.4
        if foot>=0 {
            let v:Float=pulse-Float(foot)+32
            let u:Float=v-4*floor(v/4)
            over=u>3.5 ? Self.ease(3.5,4,u):1-Self.ease(0.6,1,u)
            swell=Self.ease(1.1,2.2,u)*(1-Self.ease(3,3.9,u))
        }
        lean+=(over*rocking-lean)*min(1,on*45)
        if over==0 && lean<0.0005 {lean=0}
        let pouring:Float=pour*(0.4+(swell-0.4)*rocking)
        tip+=(pouring-tip)*min(1,on*20)
        if pouring==0 && tip<0.0005 {tip=0}
    }
    // Tock. The first is a C and the second is the G underneath it, and those two
    // go with all four chords.
    private mutating func tap() {
        let from=spot(.ladder)
        let force:Float=(tapSecond ? 0.04:0.05)*(0.85+0.3*luck())
        knock(.leg,force,tapSecond ? 0.7492:1,from,0.12)
        knock(.slab,0.6*force,tapSecond ? 0.9:1,from,0.2)
        spark(0.4*force,2000+600*luck(),3.5,1.4,from,0)
    }

    // Down she comes. The treads get wider on the way, so they get lower.
    private mutating func theClimb(_ on:Float) {
        if ages.down>2.2 {return}
        let before=ages.down,now=before+on
        ages.down=now
        let from=spot(.ladder)
        for n in 0..<3 {
            let at:Float=Self.gap*Float(n)
            if Self.hit(at,before,now) {
                let tune:Float=n==0 ? 1:(n==1 ? 0.9439:0.8909)
                knock(.tread,0.06,tune,from,0.1)
                knock(.sole,0.025,1.1,from,0.3)
                spark(0.02,1600,3,1.5,from,0)
            }
            // That leg again, if nobody has hold of it.
            if rock>0.5 && Self.hit(at+0.1,before,now) {
                knock(.leg,0.022,n==1 ? 0.7492:1,from,0.2)
                knock(.slab,0.014,1,from,0.2)
            }
        }
        if Self.hit(3*Self.gap,before,now) {
            knock(.sole,0.05,0.9,from,0.2)
            knock(.slab,0.035,1,from,0.2)
        }
    }

    // MARK: The rain

    private mutating func theRain(_ on:Float) {
        wet+=(pour-wet)*min(1,on*(pour>wet ? 12:6))
        if pour==0 && wet<0.0005 {wet=0}
        if wet==0 {
            sheet.hush()
            for i in 0..<4 {wash.aim(i,V2.zero)}
            return
        }
        let hard:Float=wet*(0.72+0.5*tip),outside:Float=1-0.7*cab
        let car=spot(.car),can=spot(.can),ground=spot(.ladder)

        // On the roof. With your nose in the can you can't hear the car.
        let steel:Float=tin*car.x*(1-0.55*can.x)*outside
        sheet.rare=1-310*min(1.3,hard)*pace
        sheet.splashTo=0.11*steel
        sheet.ringTo=0.018*steel
        sheet.underTo=0.0135*tin*cab
        sheet.ears=Self.place(car.y)
        sheet.wide=min(1,1.5*car.x)
        let hissing:Float=0.05*hard*steel
        let ears=Self.place(car.y),mine:Float=0.5+0.5*sheet.wide
        wash.tune(0,2250,1.5,pace);wash.tune(1,2700,1.5,pace)
        wash.aim(0,V2(ears.x*mine,ears.y*(1-mine))*hissing)
        wash.aim(1,V2(ears.x*(1-mine),ears.y*mine)*hissing)

        // Out of the rose, and what is left in the can.
        wash.tune(2,5600,1.1,pace)
        wash.aim(2,Self.place(can.y)*(0.1*hard*can.x*outside))
        if luck()<9*hard*can.x*on {
            plip(0.012+0.03*luck(),250+230*luck(),0.08,1.4,can)
        }

        // If there is no car it all goes on the floor. She doesn't stop.
        let body:Float=0.06*hard*can.x*outside
        let splat:Float=0.08*hard*(1-tin)*ground.x*outside
        let sum:Float=body+splat
        wash.tune(3,sum>0.000001 ? (900*body+1900*splat)/sum:900,1.1,pace)
        wash.aim(3,Self.place(can.y)*body+Self.place(ground.y)*splat)

        // And if you drive off, everything on the roof goes down the back.
        if tin>0.9 {
            roofWet=min(1,roofWet+on*0.4)
        } else if tin<0.5 && roofWet>0.5 {
            roofWet=0
            slosh(0.9,0.9,.car)
        }
    }

    // A lot of water in one go: how loud, how long and off what.
    private mutating func slosh(_ loud:Float,_ long:Float,_ off:Place) {
        ages.slosh=0
        sloshLoud=loud;sloshLong=long;sloshAt=off
    }
    private mutating func theSlosh(_ on:Float) {
        if ages.slosh>sloshLong {return}
        let now=ages.slosh+on
        ages.slosh=now
        let from=spot(sloshAt)
        let u:Float=now/sloshLong
        let fall:Float=Self.ease(0,0.12,u)*(1-Self.ease(0.2,1,u))
        rubbing(3,0.1*sloshLoud*fall*(0.7+0.6*luck()),2300-1300*u,1.2,from)
        if luck()<120*fall*sloshLoud*on {spark(0.02*luck(),900+2600*luck(),5,0.8,from,on*luck())}
        if luck()<26*fall*on {plip(0.02*sloshLoud,420+700*luck(),0.07,1.3,from)}
    }

    // Once she has stopped, the ladder drips. It has the tune as well, a note at
    // a time and in no hurry, until there is nothing left to drip.
    private mutating func theDrips(_ on:Float) {
        if wet>0.05 {
            soaked=min(1,soaked+on*0.5)
            dripIn=1.3
            return
        }
        if soaked<0.03 {soaked=0;return}
        soaked-=soaked*min(1,on/75)
        dripIn-=on
        if dripIn>0 {return}
        let from=spot(.ladder)
        let hz:Float=4*Self.hertz(Self.written(dripAt))
        plip(0.034*(0.45+0.55*soaked)*(0.8+0.4*luck()),0.97*hz,0.17,1.06,from)
        spark(0.006,3200+1500*luck(),4,1.2,from,0)
        let long=Self.beats(dripAt)
        dripAt=(dripAt+long)&31
        if Self.written(dripAt)==15 {dripAt=(dripAt+1)&31}
        dripIn=Self.gap*Float(long)*(0.94+0.12*luck())
        // It waits at the end of a line, and for longer every time.
        if long>1 {dripIn+=1+luck()+5*(1-soaked)}
    }

    // MARK: Who has the tune

    // The two halves of it go over the same chords, so they can change places.
    private mutating func turn(_ half:Int) {flip=(max(0,beatNow)&16)==half ? 0:16}

    // The title is up, so it had better have got to the good bit.
    private mutating func enter() {
        let b=max(0,beatNow)
        turn((b&15)<8 ? 16:0)
        // Come in on whatever note it is in the middle of.
        var k=(b+flip)&31,into=0
        while into<4 && Self.written(k)==0 {k=(k+31)&31;into+=1}
        let n=Self.written(k)
        if n==0 || n==15 {return}
        let left:Float=Float(Self.beats(k)-into)-(pulse-floor(pulse))
        leadTo=2*Self.hertz(n);leadHz=0.94*leadTo
        leadShort=false;leadAge=0
        leadHold=left/Self.tempo-0.05
    }
    private mutating func lead(_ k:Int) {
        let n=Self.written(k)
        if n==0 {return}
        if n==15 {leadHold=0;return}
        leadTo=2*Self.hertz(n)
        leadShort=Self.short(k)
        leadAge=0
        // A pip on the horn is a third of a second.
        leadHold=leadShort ? 0.34:Float(Self.beats(k))/Self.tempo-0.05
        if leadShort {leadHz=leadTo}
    }
    // Loveday, with her mouth shut.
    private mutating func sing(_ b:Int,_ k:Int) {
        if hum<0.5 || talk>0.5 {return}
        // She waits for the beginning of a line.
        if (b&3)==0 {joined=true}
        let n=Self.hummed(k)
        if !joined || n==0 {return}
        if n==15 {humHold=0;breath=0.32;return}
        // A bit flat, and always a bit behind.
        humNext=Self.hertz(n)*(0.991+0.007*luck())
        humShort=Self.short(k)
        humLong=humShort ? 0.36:Float(Self.beats(k,true))/Self.tempo-0.08
        humIn=0.025+0.04*luck()
    }

    private mutating func theTune(_ on:Float) {
        if title>0.5 && !shown {shown=true;enter()}
        if title<=0.5 {shown=false}
        let going:Float=max(title,leaving ? 1:0)
        let wanted:Float=going*record*top*(1-0.6*talking)
        leadGain+=(wanted-leadGain)*min(1,on*(wanted>leadGain ? 40:7))
        if wanted==0 && leadGain<0.0004 {leadGain=0}
        leadAge=min(99,leadAge+on)
        leadHold=max(-1,leadHold-on)
        // Up to the long ones and down off them, like something with a handle.
        leadHz+=(leadTo-leadHz)*min(1,on*(leadShort ? 300:26))
        let sway:Float=leadShort ? 0:0.0065*Self.ease(0.3,0.9,leadAge)*sin(33*leadAge)
        let hz:Float=leadHz*(1+sway)
        leadA.step=0.9985*hz*pace;leadB.step=1.0015*hz*pace
        leadA.bite=0.13;leadB.bite=0.13
        let shape:Float=leadShort ? 0.85:0.6+0.4*Self.ease(0,0.35,leadAge)
        let loud:Float=leadHold>0 ? 0.05*shape*leadGain:0
        leadA.to=loud;leadB.to=loud

        if hum<0.5 || talk>0.5 {joined=false;humIn = -1;humHold=0;breath=0}
        if humIn>=0 {
            humIn-=on
            if humIn<0 {
                // She goes up to it from underneath.
                humTo=humNext;humHz=humNext*(humShort ? 0.975:0.95)
                humAge=0;humHold=humLong
            }
        }
        humAge=min(99,humAge+on)
        humHold=max(-1,humHold-on)
        humHz+=(humTo-humHz)*min(1,on*22)
        let wobbly:Float=humShort ? 0:0.007*Self.ease(0.35,0.9,humAge)*sin(32*humAge)
        let swell:Float=0.75+0.25*Self.ease(0,0.3,humAge)-0.25*Self.ease(0.5,1.5,humAge)
        let mouth=spot(.mouth)
        voice.step=humHz*(1+wobbly)*pace
        voice.bite=0.1+0.03*swell
        voice.ears=Self.place(mouth.y)
        voice.to=humHold>0 ? 0.055*swell*mouth.x:0
        if breath>0 {
            breath-=on
            let u:Float=1-max(0,breath)/0.32
            rubbing(3,0.014*sin(Float.pi*u),1500,1.2,mouth)
        }
    }

    // MARK: Jo gets up

    // Two boots in a puddle, one after the other.
    private mutating func theBoots(_ on:Float) {
        if ages.boots>0.7 {return}
        let before=ages.boots,now=before+on
        ages.boots=now
        let from=spot(.lady)
        for n in 0..<2 {
            let at:Float=0.17*Float(n)
            if Self.hit(at,before,now) {
                knock(.sole,0.05,n==0 ? 1:0.89,from,0.2)
                knock(.slab,0.025,1,from,0.2)
                plip(0.035,300+70*Float(n),0.09,1.5,from)
                for _ in 0..<8 {
                    let near=V2(from.x,from.y+0.4*(luck()-0.5))
                    spark(0.022*luck(),700+2400*luck()*luck(),5,0.8,near,0.015*luck())
                }
            }
            let t:Float=now-at
            if t<=0 || t>0.45 {continue}
            // Up it goes, and then down it comes.
            rubbing(3,0.12*exp(-24*t)*(0.7+0.6*luck()),700+1500*exp(-18*t),1.2,from)
            if t>0.06 && luck()<70*exp(-7*t)*on {
                let near=V2(from.x,from.y+0.7*(luck()-0.5))
                spark(0.012*luck(),1100+2600*luck(),6,0.6,near,on*luck())
            }
        }
    }

    private mutating func theLady(_ on:Float) {
        if ages.lady>3.6 {return}
        let before=ages.lady,now=before+on
        ages.lady=now
        let from=spot(.lady)
        if Self.hit(0,before,now) {
            // The corner of the door.
            knock(.rim,0.02,1,from,0.3)
            knock(.shell,0.02,0.8,from,0.3)
        }
        if now<Self.settled {rolling(before,now,on,from)}
        // Then a quarter of a second of thinking it is going to be all right.
        if Self.hit(Self.landed,before,now) {
            knock(.body,0.09,1,from)
            knock(.slab,0.04,0.7,from)
            // That's her hat.
            for _ in 0..<5 {spark(0.014,3200+2800*luck(),5,1.5,from,0.02*luck())}
        }
        // The door comes back on to her shins, one and then the other, twice.
        for n in 0..<2 {
            let at:Float=2.45+Self.gap*Float(n)
            let force:Float=n==0 ? 0.03:0.016
            if Self.hit(at,before,now) {
                knock(.shin,force,1,from,0.2)
                knock(.slab,0.5*force,0.8,from,0.3)
            }
            if Self.hit(at+0.045,before,now) {knock(.shin,0.8*force,0.89,from,0.2)}
        }
    }
    // Round and round on the edge of it, like a dropped lid.
    private mutating func rolling(_ before:Float,_ now:Float,_ on:Float,_ from:V2) {
        let was:Float=Self.turns(before),turn:Float=Self.turns(now)
        let loud:Float=pow(1-now/1.86,0.4)*min(1,25*now)
        // It is loudest when the bit that is touching comes past you.
        let u:Float=turn-floor(turn)
        let near:Float=0.5+0.5*cos(2*Float.pi*u)
        let fast:Float=min(14,(turn-was)/on)
        let much:Float=loud*(0.2+0.8*near*near)*(0.7+0.6*luck())
        rubbing(0,0.055*much,1350+70*fast+700*near,0.6,from)
        if floor(turn*2) != floor(was*2) {
            let odd=(Int(turn*2)&1) != 0
            let force:Float=loud*(odd ? 0.55:1)
            knock(.rim,0.016*force,1,from,0.25)
            knock(.slab,0.018*force,1.1,from,0.2)
        }
    }

    // MARK: Her camera

    private mutating func theCamera(_ on:Float) {
        if ages.beep<1 {
            let now=ages.beep+on
            ages.beep=now
            // As far apart as they are on the horn, and two octaves above it.
            let from=spot(.lens)
            let along:Float=now<Self.gap ? now:now-Self.gap
            beep.step=1340*pace
            beep.bite=0.2
            beep.ears=Self.place(from.y)
            beep.to=along<0.11 ? 0.085*from.x:0
        }
        if ages.flash<6 {theFlash(on)}
    }
    private mutating func theFlash(_ on:Float) {
        let before=ages.flash,now=before+on
        ages.flash=now
        let wide=spot(.flash),from=spot(.lens)
        if Self.hit(0,before,now) {
            knock(.thump,0.16,1,wide)
            knock(.glass,0.012,1,wide,0.4)
            for _ in 0..<5 {spark(0.045,1400+3000*luck(),2.5,2.2,wide,0.003*luck())}
        }
        if now<0.06 {rubbing(2,0.16*exp(-60*now),620,0.9,wide)}
        let t:Float=now-0.1
        if t<=0 {return}
        var hz:Float=740,loud:Float=0
        if flashes<2 {
            // It fills up again, and when it is full, off it goes. That is 1.6 s,
            // and it has got to an A, which is where two pips go.
            let u:Float=min(1,(1-exp(-2.3*t))/0.9683)
            hz=740+2833*u
            loud=Self.ease(0,0.5,t)*(1-Self.ease(1.7,2.6,t))
        } else {
            // It gets some of the way and thinks better of it.
            hz=740+1100*Self.ease(0,0.8,t)-1250*Self.ease(0.6,1.7,t)
            loud=0.6*Self.ease(0,0.3,t)*(1-Self.ease(0.9,1.7,t))
        }
        whine.step=hz*(1+0.0025*sin(50*now))*pace
        whine.bite=0.05
        whine.ears=Self.place(from.y)
        whine.to=0.026*loud*from.x
    }

    // Three of them off the roof, and no two in step.
    private mutating func theGulls(_ on:Float) {
        if ages.gulls>3 {return}
        let now=ages.gulls+on
        ages.gulls=now
        var loud:Float=0
        for n in 0..<3 {
            let t:Float=now-0.08*Float(n*n)
            if t<=0 {continue}
            let u:Float=t*(6.4-0.45*Float(n))
            let part:Float=u-floor(u)
            if part>0.42 {continue}
            let flap:Float=sin(Float.pi*part/0.42)
            loud+=flap*flap*exp(-1.3*t)*(1-0.2*Float(n))
        }
        if loud<=0 {return}
        let from=V2(0.8,-0.5+0.4*now)
        rubbing(0,0.07*loud*(0.75+0.5*luck()),700+420*loud,1.1,from)
    }

    // One motor and two prints. The batteries are a semitone down by the second.
    private mutating func thePrints(_ on:Float) {
        if ages.prints>2.6 {return}
        let before=ages.prints,now=before+on
        ages.prints=now
        let from=spot(.lens)
        for n in 0..<2 {
            let at:Float=1.35*Float(n),u:Float=now-at
            let tune:Float=n==0 ? 1:0.9439
            if Self.hit(at,before,now) {knock(.shell,0.035,tune,from,0.3)}
            if u>0.03 && u<0.95 {
                let go:Float=Self.ease(0.03,0.12,u)*(1-Self.ease(0.88,0.95,u))
                // It is squeezing something.
                let load:Float=Self.ease(0.12,0.24,u)*(1-Self.ease(0.7,0.85,u))
                let hz:Float=220*tune*(1-0.045*load)*(0.75+0.25*go)
                motor.step=hz*pace
                motor.bite=0.5
                motor.ears=Self.place(from.y)
                motor.to=0.022*go*(0.85+0.3*luck())*from.x
                rubbing(2,0.035*go*(0.5+luck()),2900*tune,0.7,from)
            }
            if Self.hit(at+0.95,before,now) {
                knock(.shell,0.022,1.2*tune,from,0.3)
                for _ in 0..<3 {spark(0.02,1700+1500*luck(),4,2,from,0.012*luck())}
            }
        }
    }

    // A lick, a sum, and two lines under what it comes to.
    private mutating func thePencil(_ on:Float) {
        if ages.pencil>2.8 {return}
        let before=ages.pencil,now=before+on
        ages.pencil=now
        let from=spot(.her)
        if Self.hit(0,before,now) {
            spark(0.012,1500,9,0.3,from,0)
            spark(0.01,2300,7,0.3,from,0.012)
        }
        if now>0.42 && now<1.5 {
            let t:Float=(now-0.42)/0.135
            let n:Float=floor(t),u:Float=t-n
            if n != floor((before-0.42)/0.135) {
                penSize=0.6+0.6*luck()
                point(0.8*penSize,from)
            }
            if u<0.72 {
                let v:Float=sin(Float.pi*u/0.72)
                let across=V2(from.x,from.y+0.02*(n-4))
                rubbing(1,0.055*v*penSize*(0.4+1.2*luck()),2100+1900*v,1.1,across)
            }
        }
        for n in 0..<2 {
            let at:Float=1.65+Self.gap*Float(n),t:Float=now-at
            if Self.hit(at,before,now) {point(1,from)}
            if t>0 && t<0.3 {
                let v:Float=sin(Float.pi*t/0.3)
                rubbing(1,0.07*v*(0.4+1.2*luck()),1500+2200*v,1.1,from)
            }
        }
    }
    private mutating func point(_ force:Float,_ from:V2) {
        spark(0.022*force,2900+900*luck(),5,0.8,from,0)
        spark(0.012*force,900,4,1,from,0)
    }

    // MARK: The quiet

    // She stands the lady up and makes her presentable.
    private mutating func theQuiet(_ on:Float) {
        if ages.quiet>6 {return}
        let before=ages.quiet,now=before+on
        ages.quiet=now
        let from=spot(.lady)
        if Self.hit(0,before,now) {
            // One edge of her, and then the rest.
            knock(.rim,0.01,1,from,0.3)
            knock(.slab,0.03,1.1,from,0.2)
        }
        if Self.hit(0.12,before,now) {
            knock(.rim,0.014,1,from,0.3)
            knock(.slab,0.045,1,from,0.2)
            knock(.body,0.02,1,from)
        }
        // What was in the hat.
        if Self.hit(1,before,now) {slosh(0.5,0.55,.lady)}
        // A hanky.
        for n in 0..<3 {
            let t:Float=now-2.2-0.36*Float(n)
            if t<=0 || t>=0.2 {continue}
            let v:Float=sin(Float.pi*t/0.2)
            rubbing(1,0.035*v*(0.6+0.8*luck()),850,1.1,from)
        }
        // A thumb. Paint squeaks.
        for n in 0..<2 {
            let t:Float=now-3.7-Self.gap*Float(n)
            if t<=0 || t>=0.13 {continue}
            let u:Float=t/0.13
            squeak.step=1318.5*(0.9+0.1*u)*pace
            squeak.bite=0.12
            squeak.ears=Self.place(from.y)
            squeak.to=0.014*sin(Float.pi*u)*from.x
        }
        // The comb comes out, and the same thumb goes along it.
        if now>5.2 && now<5.42 {
            let n=Int((now-5.2)/0.05)
            if before<=5.2 || n != Int((before-5.2)/0.05) {
                spark(0.016,Self.tooth(n),30,0.2,from,0)
                spark(0.01,3600,3,1.5,from,0)
            }
        }
    }
    // The teeth of it are on A, C, D and then E, which is where the tune starts.
    private static func tooth(_ n:Int)->Float {
        switch n {
        case 0:return 880
        case 1:return 1046.5
        case 2:return 1174.7
        default:return 1318.5
        }
    }

    // Two strokes and a pat, which is how the tune goes: E, E, and then A.
    private mutating func theComb(_ on:Float) {
        if ages.comb>3 {return}
        let before=ages.comb,now=before+on
        ages.comb=now
        for n in 0..<2 {
            let at:Float=2*Self.gap*Float(n),t:Float=now-at
            if Self.hit(at,before,now) {teeth=0;combWait=0}
            if t<=0 || t>=0.76 {continue}
            let u:Float=t/0.76
            let v:Float=pow(sin(Float.pi*u),0.7)
            // It is flat on the left, because that is the cheek that was on the
            // window. She goes back past your ear.
            let from=V2(1,-0.65+0.45*u)
            rubbing(1,0.045*v*(0.5+luck()),2300+2100*v,1.2,from)
            combWait-=on*(8+42*v)
            if combWait>0 {continue}
            combWait+=0.6+0.8*luck()
            spark(0.02*(0.4+0.6*luck()),2900+2600*luck(),3,1.6,from,on*luck())
            if teeth%3==0 {spark(0.014,Self.tooth(teeth/3),32,0.1,from,0)}
            teeth+=1
        }
        let pat:Float=4*Self.gap,near=V2(1,-0.3)
        if Self.hit(pat,before,now) {
            knock(.head,0.06,1,near)
            spark(0.008,880,60,0,near,0)
        }
        if now>pat && now<pat+0.03 {rubbing(1,0.04,520,1.2,near)}
    }

    // MARK: And it goes

    private mutating func theBoard(_ on:Float) {
        if ages.board>1 {return}
        let before=ages.board,now=before+on
        ages.board=now
        let from=spot(.her)
        // Two legs that have been stood in the wet, and then a lot of thin wood.
        if now<0.13 {
            let drag:Float=Self.ease(0,0.04,now)*(0.5+luck())
            rubbing(0,0.05*drag,640+900*now,0.9,from)
        }
        for n in 0..<4 {
            let at:Float=0.14+0.15*Float(n)-0.012*Float(n*n)
            if Self.hit(at,before,now) {
                knock(.ply,0.05*pow(0.6,Float(n)),1+0.03*Float(n),from,0.15)
            }
        }
    }

    // Flat lace-ups on a wet road, and a lady under one arm.
    private mutating func theFeet(_ on:Float) {
        footIn=max(0,footIn-on)
        if steps==0 || footIn>0 {return}
        steps-=1
        footIn=0.1
        other.toggle()
        let from=spot(.her)
        knock(.sole,0.045,other ? 1:0.89,from,0.25)
        spark(0.018,1900+700*luck(),3,1.8,from,0)
        if carrying && other {knock(.body,0.012,1.5,from,0.4)}
    }

    // Two pips, and it pulls out. It is the horn that Sal's has.
    private mutating func theBus(_ on:Float) {
        if ages.bus>1 {return}
        let now=ages.bus+on
        ages.bus=now
        let from=spot(.bus),second=now>=Self.gap
        let along:Float=second ? now-Self.gap:now
        let long:Float=second ? 0.24:0.2
        // A horn starts flat.
        let speak:Float=1-0.03*exp(-40*along)
        let loud:Float=along<long ? 0.036*from.x:0
        hornLow.step=250.6*speak*pace;hornHigh.step=335.9*speak*pace
        hornLow.bite=0.42;hornHigh.bite=0.38
        hornLow.quick=0.06;hornHigh.quick=0.06
        hornLow.ears=Self.place(from.y-0.03);hornHigh.ears=Self.place(from.y+0.03)
        hornLow.to=loud;hornHigh.to=loud
    }

    // MARK: The radio

    private mutating func theRadio(_ on:Float) {
        // With the title up you get all of it, like the pictures.
        let full:Float=title*(1-0.4*talking)
        wholeTo=1-level*(1-full)
        titleNoiseTo=full
        discTo=1-level*(1-record)
        let from=spot(.radio)
        let shut:Float=(1-0.5*cab)*(1-0.55*aboard)
        let loud:Float=level*(1-title)*shut*(1-0.3*talking)
        speakerTo=Self.place(from.y)*(loud*from.x)
        let clear:Float=bright*(1-0.86*cab)*(1-0.82*aboard)
        soak=1-exp(-6.2832*clear*given)
        if record>0.5 {
            // Down goes the needle.
            if !playing {playing=true;crack=0.05}
            hiss=0.0007
            groove=1.1
        } else {
            // Whoever is on has nodded off, and it is going round at the end of
            // the record.
            playing=false
            hiss=0.0013
            groove+=on
            if groove>1.8 {groove-=1.8;crack=0.02}
        }
    }

    // MARK: Nuts and bolts

    private mutating func settle() {
        for i in 0..<4 {
            let n=i*4
            if asks[n]>0 {rub.tune(i,asks[n+1],asks[n+2],pace)}
            rub.aim(i,Self.place(asks[n+3])*asks[n])
        }
        // Near enough is there.
        if abs(titleNoiseTo-titleNoise)<0.0002 {titleNoise=titleNoiseTo}
        if abs(wholeTo-whole)<0.0002 {whole=wholeTo}
        if abs(discTo-disc)<0.0005 {disc=discTo}
        let short:V2=speakerTo-speaker
        if abs(short.x)+abs(short.y)<0.0001 {speaker=speakerTo}
        // Anything too small to hear is nothing.
        if abs(thinA)+abs(thinB)<0.000000000001 {thinA=0;thinB=0}
        if abs(warmA)+abs(warmB)<0.000000000001 {warmA=0;warmB=0}
        if abs(dull)<0.000000000001 {dull=0}
        if abs(doorA.x)+abs(doorA.y)<0.000000000001 {doorA=V2.zero}
        if abs(doorB.x)+abs(doorB.y)<0.000000000001 {doorB=V2.zero}
    }
    private mutating func rubbing(_ lane:Int,_ loud:Float,_ hz:Float,_ wide:Float,_ from:V2) {
        let much:Float=loud*from.x,n=lane*4
        if much<=asks[n] {return}
        asks[n]=much;asks[n+1]=hz;asks[n+2]=wide;asks[n+3]=from.y
    }

    // Hits something. from is where it is. loose is for things that never land
    // the same way twice.
    private mutating func knock(_ thing:Thing,_ force:Float,_ tune:Float,_ from:V2,_ loose:Float=0) {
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
        let blow=push,size=Self.four(push),ears=Self.place(from.y)
        withUnsafeMutableBytes(of:&bells) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let bell=raw.bindMemory(to:Bell.self)
            // On top of the same thing if that is still ringing in the same
            // place, or else instead of whichever is quietest.
            var best=0,least=Float.infinity,same=false
            for i in 0..<Self.atOnce {
                let level:Float=bell[i].level
                if level>0.00004 && bell[i].who==who && bell[i].tune==tune {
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
            bell[best].strike(stuff,blow,tune,dt)
            bell[best].ears=ears
            bell[best].level+=size
            bell[best].who=who
        }
    }
    // Sets off one fleck. ring is how long it goes on for, where 3 is a tick
    // and 20 is a ping, and rough is how much of it is fluff. when is seconds
    // from now, and not many.
    private mutating func spark(_ force:Float,_ hz:Float,_ ring:Float,_ rough:Float,
                                _ from:V2,_ when:Float) {
        let loud:Float=force*from.x
        if loud<0.00006 {return}
        let dt=pace
        let turns:Float=min(max(20,hz)*dt,0.42)
        let drop:Float=min(0.5,Float.pi*turns/max(1,ring))
        let wait=min(max(0,Int(when/dt)),1023)
        let arc=Arc(turns,drop,Float(wait&15))
        let ears=Self.place(from.y)
        withUnsafeMutableBytes(of:&flecks) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let fleck=raw.bindMemory(to:Fleck.self)
            var best=0,least=Float.infinity
            for i in 0..<Self.inFlight {
                let level:Float=fleck[i].level
                if level<least {least=level;best=i}
            }
            if least>loud {return}
            fleck[best].start(arc,loud,ears,rough,wait)
        }
        crackling=true
    }
    // One drop. long is how many seconds until it has gone, and rise is how far
    // up it goes on the way. If they are all busy it goes without.
    private mutating func plip(_ force:Float,_ hz:Float,_ long:Float,_ rise:Float,_ from:V2) {
        let loud:Float=force*from.x
        if loud<0.00006 {return}
        let step:Float=min(0.4,hz*pace),part:Float=16*pace/long
        let climb:Float=pow(rise,part),fade:Float=exp(-6.9*part)
        let ears=Self.place(from.y)
        withUnsafeMutableBytes(of:&puddle) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let drip=raw.bindMemory(to:Drip.self)
            for i in 0..<Self.inPuddle where drip[i].level<=0.00004 {
                drip[i]=Drip(phase:0,step:step,climb:climb,level:loud,fade:fade,spare:0,ears:ears)
                return
            }
        }
        dripping=true
    }

    // Keep the dice and the last event. Forget everything else.
    private mutating func forget() {
        asleep=true;fresh=true
        gate=0;due=0;at=0;slot=0
        out=Reel();was=V4.zero
        bells=Belfry();flecks=Flurry();crackling=false;fuzz=0
        puddle=Puddle();dripping=false
        let one=wash.dice,two=rub.dice,three=sheet.dice
        wash=Brush();wash.dice=one
        rub=Brush();rub.dice=two
        sheet=Sheet();sheet.dice=three
        sheet.tune(pace)
        beep=Pip();whine=Pip();motor=Pip();squeak=Pip()
        hornLow=Pip();hornHigh=Pip()
        ages=Ages()
        pulse=0;beatNow = -1;flip=0
        lean=0;tip=0;rocking=0;foot = -1;tapIn = -1;descending=false
        wet=0;roofWet=0;soaked=0;dripIn=1;dripAt=0
        leadA=Pip(quick:0.06);leadB=Pip(quick:0.06)
        leadGain=0;leadAge=9;leadHold=0
        shown=false;boarding=false;leaving=false
        voice=Pip(quick:0.014)
        humAge=9;humHold=0;humIn = -1;joined=false;breath=0
        flashes=0;combWait=0;teeth=0
        steps=0;footIn=0;other=false;carrying=false
        whole=1;disc=1;speaker=V2.zero;titleNoise=0;titleNoiseTo=0
        thinA=0;thinB=0;warmA=0;warmB=0;dull=0
        hiss=0;crack=0;groove=0;playing=true
        doorA=V2.zero;doorB=V2.zero
        yardAt=0;yardLeft=0;yardDull=0
        // Wiped where it is, so there is never a spare one on the stack.
        withUnsafeMutableBytes(of:&yard) {Self.wipe($0)}
    }
    private static func wipe(_ raw:UnsafeMutableRawBufferPointer) {
        if let base=raw.baseAddress {memset(base,0,raw.count)}
    }

    // Straight through when it is quiet, and never past 0.42.
    @inline(__always) private static func soft(_ x:V16)->V16 {
        let tall:V16=x*x*5.67
        // Below this no single sample is loud enough to need holding down.
        if total(tall)<0.04 {return x}
        let q:V16=V16(repeating:1)+tall*tall
        return x/q.squareRoot().squareRoot()
    }
    // Noise with the top taken off, for the fluff.
    @inline(__always) private mutating func fibres()->V16 {
        let white:V16=toss(),soak=fuzzSoak
        var soft=V16.zero,x=fuzz
        for i in 0..<16 {
            x+=(white[i]-x)*soak
            soft[i]=x
        }
        fuzz=x
        return soft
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
    // A straight line from one number to another, a sixteenth at a time.
    @inline(__always) private static func ramp(_ from:Float,_ to:Float)->V16 {
        let part:V16=(count+V16(repeating:1))*0.0625
        return V16(repeating:from)+part*(to-from)
    }
    @inline(__always) private static func four(_ v:V4)->Float {(v.x+v.y)+(v.z+v.w)}
    @inline(__always) private static func total(_ v:V16)->Float {
        let a:V8=v.lowHalf+v.highHalf
        return four(a.lowHalf+a.highHalf)
    }
    // Whether it happens this time round.
    private static func hit(_ at:Float,_ before:Float,_ now:Float)->Bool {
        before<=at && now>at
    }
    private static func ease(_ a:Float,_ b:Float,_ x:Float)->Float {
        let u:Float=min(max(0,(x-a)/(b-a)),1)
        return u*u*(3-2*u)
    }
    // Anything that is not a number is nothing.
    private static func within(_ x:Float,_ low:Float,_ high:Float)->Float {
        x.isFinite ? min(max(x,low),high):0
    }
    private static func tame(_ v:V2)->V2 {V2(within(v.x,-1e6,1e6),within(v.y,-1e6,1e6))}
    // A pan as a gain for each ear. Straight ahead is one in both.
    private static func place(_ pan:Float)->V2 {
        let p:Float=min(max(-1,pan),1)*0.85
        return V2((1-p).squareRoot(),(1+p).squareRoot())
    }
    // From nought to one.
    @inline(__always) private mutating func luck()->Float {
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        return Float(seed>>8)*5.9604645e-8
    }
    // The numbers for a filter: where it cuts, and how wide it is.
    private static func sieve(_ hz:Float,_ wide:Float,_ dt:Float)->V4 {
        let g:Float=tan(Float.pi*min(0.42,hz*dt))
        let one:Float=1/(1+g*(g+wide))
        return V4(one,g*one,g*g*one,wide)
    }

    // Everything that depends on the sample rate and nothing else.
    private mutating func fit(_ dt:Float) {
        given=dt
        shift=dt<0.0000078 ? 2:(dt<0.0000155 ? 1:0)
        wrap=(16<<shift)-1
        pace=dt*Float(1<<shift)
        slot=0
        let far=V4(0.023,0.037,0.049,0.0615)
        for i in 0..<4 {taps[i]=Int32(min(max(far[i]/pace,1),4079))}
        fuzzSoak=1-exp(-30000*pace)
        yardSoak=1-exp(-19000*pace)
        doorSoak=1-exp(-4080*pace)
        soon=1-exp(-170*dt);slow=1-exp(-9*dt)
        thin=Self.sieve(420,1.2,dt)
        warm=Self.sieve(3000,0.9,dt)
        sheet.tune(pace)
    }

    // What everything is made of.
    private static func stuff(_ thing:Thing)->Stuff {
        switch thing {
        // The ladder: its short leg, the stone that lands on, and the treads,
        // which are on the long notes of the tune. And a pair of shoes.
        case .leg:return Stuff(V4(261.6,694,1290,2140),V4(38,55,90,150),V4(1,0.55,0.35,0.2))
        case .slab:return Stuff(V4(92,151,238,402),V4(60,75,95,130),V4(1,0.7,0.4,0.2))
        case .tread:return Stuff(V4(440,1166,2190,3500),V4(30,46,75,120),V4(1,0.5,0.3,0.15))
        case .sole:return Stuff(V4(148,262,455,810),V4(62,78,100,140),V4(1,0.8,0.5,0.3))
        // The lady: the steel she stands on, the rest of her, which is hollow,
        // and her legs.
        case .rim:return Stuff(V4(659,1290,2140,3390),V4(20,26,34,48),V4(0.8,1,0.7,0.4))
        case .body:return Stuff(V4(110,187,342,610),V4(15,22,34,52),V4(1,0.8,0.5,0.3))
        case .shin:return Stuff(V4(330,592,985,1610),V4(40,52,70,100),V4(1,0.7,0.5,0.25))
        // The camera: the flash, the glass in front of it and the case.
        case .thump:return Stuff(V4(55,88,147,262),V4(15,21,34,56),V4(1,0.8,0.45,0.25))
        case .glass:return Stuff(V4(2637,4190,5900,8300),V4(22,30,42,60),V4(0.8,1,0.6,0.3))
        case .shell:return Stuff(V4(310,720,1350,2400),V4(70,90,120,170),V4(1,0.8,0.6,0.35))
        // The board, and Jo.
        case .ply:return Stuff(V4(73.4,131,220,370),V4(11,16,26,42),V4(1,0.8,0.5,0.3))
        case .head:return Stuff(V4(110,165,262,420),V4(34,46,66,95),V4(1,0.6,0.35,0.2))
        }
    }
}
