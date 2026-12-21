import Foundation
import simd

// Who got home, in the order Jo dropped them off, and how long the small
// light has been running. Mix builds one with each picture. It is plain
// values throughout, so the audio thread never has to touch the game.
struct LastPostField {
    var clock:Float = -1            // SmallLight's age. Below zero there is no light
    var off:Float=3,on:Float=6.4    // When somebody works the switch
    var count=0                     // 0 to 6 replies
    var calls:UInt32=0              // Four bits each, first reply lowest. 0 is nobody, 1 to 6 a passenger
    init() {}
    init(_ light:SmallLight?) {
        guard let light else {return}
        clock=max(0,light.age);off=light.off;on=light.on
        count=min(6,light.replies.count)
        for place in 0..<count {
            let who=light.replies[place]
            if who>=0 && who<6 {calls|=UInt32(who+1)<<UInt32(place*4)}
        }
    }
    // The passenger in this place, 0 to 5, or -1 for nobody.
    func who(_ place:Int)->Int {Int((calls>>UInt32(place*4))&15)-1}
}

// Two pips back from everyone Jo got home, each from further down the road.
// Then somebody works the light switch. A call runs on its own clock once it
// has started, so a late picture can hold one up but never bend it.
struct LastPost {
    // Six cars. The notes are E, F sharp, G sharp, B and C sharp, taken from
    // the 335 Hz of Jo's own horn, so any order of passengers sounds friendly.
    // They are all a few cents out, because horns are.
    private struct Horn {
        let low:Float,high:Float                    // Hz
        let share:Float                             // How much of it is the low horn
        let reed:Float,nose:Float                   // Brightness, and how thin the bottom note is
        let bell:Float                              // Hz. The resonance of the metal
        let bite:Float                              // Seconds to speak
        let first:Float,rest:Float,second:Float     // Two presses and the gap
        let lean:Float                              // Weight of the first press against the second
        let trim:Float
        static func of(_ who:Int)->Horn {
            switch who {
            case 0:     // Maz, in a flower van. Quick and cheerful
                return Horn(low:418,high:503.6,share:0.52,reed:0.74,nose:0.25,bell:1480,bite:0.014,
                            first:0.12,rest:0.09,second:0.17,lean:0.88,trim:1)
            case 1:     // Kit, with one small horn out of the glove box. In a hurry
                return Horn(low:561,high:561,share:1,reed:0.78,nose:0.35,bell:2350,bite:0.009,
                            first:0.085,rest:0.075,second:0.10,lean:1,trim:0.85)
            case 2:     // Sal, in a bus. Broad, and dead even
                return Horn(low:250.6,high:335.9,share:0.5,reed:0.72,nose:0.22,bell:980,bite:0.030,
                            first:0.20,rest:0.12,second:0.20,lean:0.97,trim:1)
            case 3:     // Ray, in an old saloon. Round, and in no rush
                return Horn(low:279.9,high:334.2,share:0.54,reed:0.62,nose:0.10,bell:1150,bite:0.022,
                            first:0.15,rest:0.11,second:0.27,lean:0.85,trim:1)
            case 4:     // Joss, who has fitted something off a boat
                return Horn(low:188,high:280.9,share:0.5,reed:0.72,nose:0.15,bell:720,bite:0.045,
                            first:0.21,rest:0.11,second:0.24,lean:0.92,trim:1)
            default:    // Mags, in the baker's van. Soft, then held
                return Horn(low:334.4,high:419.6,share:0.52,reed:0.58,nose:0.06,bell:1050,bite:0.034,
                            first:0.17,rest:0.15,second:0.33,lean:0.78,trim:1)
            }
        }
    }

    // Six places, each further off. They start either side of the road and
    // close in on the point where it disappears.
    private struct Spot {
        let level:Float,pan:Float
        let haze:Float                              // Hz. Lower is duller
        let delay:Float,wet:Float,fall:Float        // What comes back off the land, and how fast it dies
        let gust:Float                              // How much of it the wind can take
        let smear:Float                             // How soft the edges have gone
        static func of(_ place:Int)->Spot {
            switch place {
            case 0:return Spot(level:0.042,pan:-0.46,haze:1900,delay:0.17,wet:0.20,fall:9,gust:0.10,smear:1)
            case 1:return Spot(level:0.0355,pan:0.40,haze:1500,delay:0.22,wet:0.25,fall:8.2,gust:0.15,smear:1.15)
            case 2:return Spot(level:0.030,pan:-0.30,haze:1200,delay:0.19,wet:0.30,fall:7.4,gust:0.20,smear:1.35)
            case 3:return Spot(level:0.026,pan:0.22,haze:960,delay:0.27,wet:0.36,fall:6.6,gust:0.25,smear:1.6)
            case 4:return Spot(level:0.0225,pan:-0.14,haze:780,delay:0.25,wet:0.43,fall:5.8,gust:0.30,smear:1.85)
            default:return Spot(level:0.020,pan:0.06,haze:640,delay:0.33,wet:0.50,fall:5,gust:0.34,smear:2.1)
            }
        }
    }

    // One call. Lanes in every V4: the low horn, the high horn, then the same
    // two coming back off the land.
    private struct Caller {
        var active=false,leaving=false
        var horn=Horn.of(0),spot=Spot.of(0)
        var age:Float=0,phase:Float=0,fade:Float=1
        var second:Float=0,over:Float=0             // Length of the second press, and when the last echo lets go
        var air:Float=0                             // The reflection, which dies away slowly
        var turn=V4(0,0.37,0.61,0.13)               // Phase in turns
        var hz=V4.zero,aim=V4.zero
        var reed=V4.zero,wantReed=V4.zero,bright=V4.zero,nose=V4.zero
        var low=V4.zero,band=V4.zero,bell=V4.zero   // One fixed resonance per lane
        var left=V4.zero,right=V4.zero,wantLeft=V4.zero,wantRight=V4.zero

        mutating func start(_ who:Int,_ place:Int,_ last:Bool,_ visit:Int) {
            horn=Horn.of(who);spot=Spot.of(place)
            // Whoever answers last leans on it a bit longer.
            second=horn.second*(last ? 1.3:1)
            over=horn.first+horn.rest+second+spot.delay
            age=0;air=0;fade=1;leaving=false
            phase=Float((visit*5+place*3+who)&63)
            // Distance takes the top off a high horn sooner than a low one.
            let low=horn.reed*exp(-horn.low/spot.haze),high=horn.reed*exp(-horn.high/spot.haze)
            bright=V4(low,high,low*0.7,high*0.7)
            nose=V4(1,1,0.4,0.4)*(horn.nose*(1-0.16*Float(place)))
            bell=V4(1,1,0.3,0.3)*(0.8*exp(-horn.bell/spot.haze))
            if !active {
                hz=V4(horn.low,horn.high,horn.low,horn.high)*0.972
                aim=hz;reed=bright*0.62;wantReed=reed
            }
            active=true
        }

        // One press, t seconds in. It sags a little as the battery feels it.
        func hold(_ t:Float,_ length:Float)->Float {
            ease(0,horn.bite*spot.smear,t)*(1-ease(0,0.038*spot.smear,t-length))*(1-0.12*ease(0.03,0.22,t))
        }
        func press(_ t:Float)->Float {
            horn.lean*hold(t,horn.first)+hold(t-horn.first-horn.rest,second)
        }
        func wind(_ from:Float)->Float {
            let x=0.62*sin(age*14+from)+0.38*sin(age*33+from*2.3)
            return 1-spot.gust*(0.5+0.5*x)
        }

        // Everything slower than a waveform, once every 32 samples.
        mutating func steer(_ step:Float,_ shake:V2) {
            age+=step
            // The two horns on a car never start quite together.
            let one=press(age),two=press(age-0.006)
            let back=0.25*press(age-0.03)+0.75*press(age-spot.delay)
            air+=(back-air)*min(1,step*(back>air ? 34:spot.fall))
            if leaving {
                fade-=fade*min(1,step*12)
                if fade<0.002 {fade=0}
            }
            let size=spot.level*horn.trim*fade*(1-ease(over+0.5,over+0.95,age))
            let share=V2(horn.share,1-horn.share)*size
            let echo=share*(air*spot.wet)
            // The wind takes a little from each horn, and never the same from both.
            let mid=V4(share.x*one*wind(phase),share.y*two*wind(phase+2.1),echo.x,echo.y)
            let side=mid*V4(spot.pan-0.04,spot.pan+0.04,0.16-spot.pan*0.7,-0.16-spot.pan*0.7)
            wantLeft=mid-side;wantRight=mid+side

            // A horn starts flat and dull, and goes the same way when let go.
            let speak=V4(one,two,1,1)
            let notes=V4(horn.low*(1+0.016*shake.x),horn.high*(1+0.016*shake.y),
                         horn.low*0.9985,horn.high*0.9985)
            aim=notes*(V4(repeating:0.972)+speak*0.028)
            wantReed=bright*(V4(repeating:0.62)+speak*0.38)

            if (age>over+0.95 || fade==0) && max(left.max(),right.max())<0.0000005 {
                active=false
                left = .zero;right = .zero;low = .zero;band = .zero
            }
        }

        @inline(__always) mutating func next(_ dt:Float)->V2 {
            hz+=(aim-hz)*(dt*240)
            turn+=hz*dt
            turn-=floor(turn)
            reed+=(wantReed-reed)*(dt*240)
            left+=(wantLeft-left)*(dt*600)
            right+=(wantRight-right)*(dt*600)
            // Every harmonic at once, each quieter than the last by reed. Then
            // nose takes some of the bottom one away. Neither can pass 1.
            let s:V4=LastPost.sine(turn),c:V4=LastPost.sine(turn+V4(repeating:0.25))
            let one=V4(repeating:1),square:V4=reed*reed
            let edge:V4=(one-square)/(one+square-reed*c*2)
            let tone:V4=s*(edge-nose)
            // The metal rings at its own pitch, whatever note it is playing.
            let cut=horn.bell*(tau*dt)
            band+=(tone-low-band*0.7)*cut
            low+=band*cut
            let voice:V4=tone+band*bell
            return V2(dot(voice,left),dot(voice,right))
        }
    }

    // An old light switch: four damped springs and a pinch of grit. A knock
    // adds speed and never position, so it can't put a step in the waveform.
    // Off is quick and dry. On is rounder, and rings on the E of Jo's horn.
    private struct Latch {
        static var lead:Float {0.045}               // From waking up to the snap
        var active=false,warm=false
        var age:Float=0,part=0
        var place=V4.zero,speed=V4.zero
        var grit:Float=0,snap:Float=0,soft:Float=0,deep:Float=0

        mutating func flip(_ on:Bool) {warm=on;age=0;part=0;active=true}

        // A finger on the lever, the snap, then one small bounce.
        mutating func steer(_ step:Float) {
            age+=step
            while part<3 {
                let at:Float,force:Float
                switch part {
                case 0:at=warm ? 0.004:0.016;force=0.14
                case 1:at=Self.lead;force=1
                default:at=Self.lead+(warm ? 0.012:0.0085);force=0.3
                }
                if age<at {break}
                let knock=warm ? V4(0.040,0.034,0.022,0.008):V4(0.024,0.034,0.030,0.015)
                speed+=knock*force
                grit+=(warm ? 0.05:0.085)*force
                part+=1
            }
            if age>1.2 {
                active=false
                place = .zero;speed = .zero;grit=0;snap=0
            }
        }

        @inline(__always) mutating func next(_ dt:Float,_ white:Float)->V2 {
            let hz=warm ? V4(167.5,335,702,1480):V4(236,742,1610,3150)
            let loss=warm ? V4(36,44,90,190):V4(150,210,300,420)
            let turn:V4=hz*(tau*dt)
            speed-=place*turn+speed*loss*dt
            place+=speed*turn
            soft+=(white-soft)*(dt*21000)
            deep+=(soft-deep)*(dt*5200)
            grit-=grit*(dt*(warm ? 380:620))
            snap+=(grit-snap)*(dt*9000)
            let dust=(soft-deep)*snap
            return V2(dot(place,V4(1,0.9,1.06,0.88))+dust,dot(place,V4(1,1.1,0.94,1.12))+dust)
        }
    }

    // Calls take turns with three voices, so each has 2.34 s before it is
    // wanted again. The longest call is gone in about 2.05.
    private var a=Caller(),b=Caller(),c=Caller()
    private var latch=Latch()
    private var time:Float=0,guide:Float=0          // Our clock, and where the picture says it should be
    private var seen:Float=0,stale:Float=0          // The last age we were given, and for how long
    private var next=0,flips=0,visit=0              // Next call, times the switch has gone, times round
    private var live=false,asleep=true
    private var tick=0
    private var seed:UInt32=20149

    init() {}

    // The same times as SmallLight.off, which allows 1.44 s for the last one.
    private static func start(_ place:Int)->Float {1.4+Float(place)*0.78}

    // Left and right, ready to add to the mix after the cabin filter.
    @inline(__always) mutating func sample(_ dt:Float,_ field:LastPostField)->V2 {
        if tick==0 {steer(dt,field)}
        tick=(tick+1)&31
        if asleep {return .zero}
        var out=V2.zero
        if a.active {out+=a.next(dt)}
        if b.active {out+=b.next(dt)}
        if c.active {out+=c.next(dt)}
        if latch.active {
            seed=seed &* 1664525 &+ 1013904223
            out+=latch.next(dt,Float(seed>>9)*(1/4194304)-1)
        }
        return out
    }

    @inline(never) private mutating func steer(_ dt:Float,_ field:LastPostField) {
        let step=dt*32
        if field.clock<0 {
            if asleep {return}
            // Jo has moved off, or the light has finished. Let go of any calls.
            if live {live=false;a.leaving=true;b.leaving=true;c.leaving=true}
        } else {
            // An age that runs backwards is somebody giving two pips again.
            if !live || field.clock<seen-0.1 {begin(field)}
            follow(field.clock,step)
            cue(field)
        }
        seed=seed &* 1664525 &+ 1013904223
        let shake=V2(Float(seed&65535)/32768-1,Float(seed>>16)/32768-1)
        if a.active {a.steer(step,shake)}
        if b.active {b.steer(step,shake)}
        if c.active {c.steer(step,shake)}
        if latch.active {latch.steer(step)}
        asleep = !live && !a.active && !b.active && !c.active && !latch.active
    }

    // Joining late, never answer for something that has already gone.
    private mutating func begin(_ field:LastPostField) {
        live=true;visit&+=1
        time=field.clock;guide=time;seen=time;stale=0
        next=0
        while next<6 && Self.start(next)<time-0.1 {next+=1}
        flips=time>field.on+0.1 ? 2:time>field.off+0.1 ? 1:0
    }

    // A picture can hitch, so carry on without one for a quarter of a second
    // and then wait. Small errors are eased out and large ones jumped. Nothing
    // that has started is touched by either.
    private mutating func follow(_ clock:Float,_ step:Float) {
        if clock != seen {seen=clock;guide=clock;stale=0} else {stale+=step}
        if stale<0.25 {guide+=step;time+=step}
        let error=guide-time
        time+=abs(error)>0.12 ? error:error*min(1,step*6)
    }

    // Each thing happens once, in order. If we were away for it, it's missed.
    private mutating func cue(_ field:LastPostField) {
        while next<6 && time>=Self.start(next) {
            let who=field.who(next),late=time-Self.start(next)
            if who>=0 && late<0.4 {
                let last=next==field.count-1
                switch next%3 {
                case 0:a.start(who,next,last,visit)
                case 1:b.start(who,next,last,visit)
                default:c.start(who,next,last,visit)
                }
            }
            next+=1
        }
        if flips==0 && time>=field.off-Latch.lead {
            flips=1
            if time<field.off+0.3 {latch.flip(false)}
        }
        if flips==1 && time>=field.on-Latch.lead {
            flips=2
            if time<field.on+0.3 {latch.flip(true)}
        }
    }

    // A parabolic sine of a phase in turns, within 0.0012 of the real one.
    @inline(__always) private static func sine(_ turns:V4)->V4 {
        let x:V4=turns-floor(turns+V4(repeating:0.5))
        let arch:V4=x*(V4(repeating:8)-abs(x)*16)
        return arch*(V4(repeating:0.775)+abs(arch)*0.225)
    }
}
