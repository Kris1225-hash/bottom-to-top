import Foundation
import simd

// The B cut of Rotor.swift. It declares the same four types, so it takes that
// file's place and can't be compiled next to it.

// Kite, the observation helicopter, as it should sound in this picture. Plain
// values, worked out by whoever is flying it.
struct RotorField {
    var gain:Float=0            // 0 is silent, 1 the loudest crossing overhead
    var pan:Float=0             // -1 left to 1 right
    var bend:Float=1            // Doppler ratio, 0.86 to 1.16
    var range:Float=420         // Metres, 25 to 420. Sets the tone. Loudness is gain's job
    var load:Float=0.4          // 0 is a calm hover, 1 a hard turn under power
}

// Four blades on a shaft that turns 6.25 times a second, four small ones on the
// tail at 36, and a pair of turbines that never quite agree. A blade's weight is
// a pulse and its whack is torn air. Close to, the air does most of the work,
// because a run of identical pulses is what an engine sounds like.
struct Rotor {
    // Lanes: main shaft, tail shaft, left turbine, right turbine.
    private var turn=V4(0,0.31,0.17,0.62)           // Phase in turns
    private var hz=V4(6.25,36,2310,2312),aim=V4(6.25,36,2310,2312)

    // What the game asked for, eased between pictures.
    private var power:Float=0,pan:Float=0,bend:Float=1,range:Float=420,load:Float=0.4
    private var drift=V4.zero                       // Slow wandering, so nothing holds still

    // Lanes: low chop, thud, snap, tail. Then rumble, hiss, breath and note.
    private var level=V4.zero,wantLevel=V4.zero
    private var bed=V4.zero,wantBed=V4.zero
    // Lanes: left and right for the lows, then for the highs.
    private var ears=V4(repeating:1),wantEars=V4(repeating:1)

    // Lanes: a blade in the left ear, in the right, then both off the ground.
    private var lagSin=V4.zero,lagCos=V4(repeating:1)
    private var edge=V4(repeating:200),rise=V4(repeating:28.4)  // Sharpness, and what keeps the peak at 1
    private var tailEdge:Float=5,tailRise:Float=4.9
    private var sway:Float=0.12,narrow:Float=0.6,blend:Float=0.4,crisp:Float=0.5

    // The whack, which is noise with a very short life.
    private var sweepSin=V2.zero,sweepCos=V2(repeating:1)       // When it reaches each ear
    private var bite:Float=80,fall=V2.zero,tilt:Float=0         // How fast it comes and goes, and to which side
    private var hit=V2.zero,crack=V2.zero                       // How much is left of the thud and the snap
    private var blade=0,luck=V2.zero                            // Whose turn it is, and how this one lands

    private var corner=V4.zero,sink:Float=0,ring:Float=0        // Filter speeds
    private var whirl:Float=0,dip:Float=0
    private var body=V2.zero,under=V2.zero                      // What the chop sets ringing
    private var soft=V2.zero,deep=V2.zero,thick=V2.zero,rumble=V2.zero  // Noise, sorted by pitch
    private var breath=V2.zero,throat=V2.zero                   // Noise, blown through the turbines
    private var veil=V2.zero                                    // Distance takes the top off
    private var gapBand=V2.zero,gapLow=V2.zero                  // Room for the sirens
    private var seed:UInt32=2463534242
    private var tick=0,asleep=true

    init() {}

    // Left and right. Neither can pass 0.16, whatever the field says.
    @inline(__always) mutating func sample(_ dt:Float,_ f:RotorField)->V2 {
        if tick==0 {steer(dt,f)}
        tick=(tick+1)&31
        if asleep {return .zero}
        return fly(dt)
    }

    private mutating func fly(_ dt:Float)->V2 {
        let glide=dt*40
        level+=(wantLevel-level)*glide
        bed+=(wantBed-bed)*glide
        ears+=(wantEars-ears)*glide
        hz+=(aim-hz)*(dt*60)
        turn+=hz*dt
        turn-=floor(turn)
        let s:V4=Self.sine(turn),c:V4=Self.sine(turn+V4(repeating:0.25))
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5

        // Each blade draws its luck halfway between the last one and itself,
        // where it's quiet.
        let nearest=Int(turn.x*4+0.5)&3
        if nearest != blade {
            blade=nearest
            let draw=V2(Float((seed>>8)&255),Float((seed>>16)&255))/255
            luck=(draw-V2(repeating:0.5))*V2(0.4,0.5)
        }

        // No two blades are quite alike. Each hits a bit harder or softer than
        // the last, and a bit early or late. Twice the shaft angle is half of a
        // blade's, and half is all the pulse needs.
        let twice=2*s.x*c.x,other=1-2*s.x*s.x
        let early:Float=0.03*s.x-0.02*c.x+drift.x*0.2
        let force:Float=1+sway*(c.x-0.36*s.x)+0.1*other+drift.x
        let keen:Float=1+sway*(s.x+0.36*c.x)-0.12*other+luck.y
        let sinB=twice+other*early,cosB=other-twice*early

        // The weight of it. Every harmonic of 25 Hz at once, for the price of a
        // divide.
        let h:V4=lagCos*sinB+lagSin*cosB
        let g:V4=lagCos*cosB-lagSin*sinB
        let pulse:V4=h*g*rise/(V4(repeating:1)+h*h*edge)
        let ground:V2=V2(pulse.z,pulse.w)*0.4
        let slap:V2=(V2(pulse.x,pulse.y)+ground)*force
        body+=(slap-under-body)*ring
        under+=body*ring

        var white=V2(Float(seed&65535)/32768-1,Float(seed>>16)/32768-1)
        let middle=(white.x+white.y)*0.5
        white+=(V2(repeating:middle)-white)*narrow
        soft+=(white-soft)*corner.x
        deep+=(soft-deep)*corner.y
        thick+=(deep-thick)*corner.z
        rumble+=(thick-rumble)*sink

        // The whack. Air is torn all at once and takes its time to close. The
        // thud is the low half of that and the snap the high half, and one
        // blade throws it a little left, the next a little right.
        let e:V2=sweepCos*sinB+sweepSin*cosB
        let arrive:V2=V2(repeating:1)/(V2(repeating:1)+e*e*bite)
        hit=simd_max(arrive,hit*fall.x)
        crack=simd_max(arrive,crack*fall.y)
        let lean=(blade&1)==0 ? tilt:-tilt
        let across=V2(1-lean,1+lean)
        let thud:V2=(thick-rumble)*(hit+V2(repeating:0.05))*(level.y*(force+luck.x))
        let snap:V2=(soft-deep)*(crack+V2(repeating:0.07))*(level.z*keen)

        // The turbines breathe more than they whine, and dip under each blade.
        breath+=(white-throat-breath*0.32)*whirl
        throat+=breath*whirl
        let chop=(hit.x+hit.y)*0.5
        let note:V2=V2(mix(s.z,s.w,blend),mix(s.w,s.z,blend))*bed.w
        let wind:V2=(breath*bed.z+(white-soft)*bed.y+note)*(1-0.25*chop)

        // The tail. Four blades again, so the same half angle, 144 passes a
        // second. That beats at 6 Hz with the main rotor's sixth harmonic.
        let fan=2*s.y*c.y,still=1-2*s.y*s.y
        let tone:Float=fan*still*(tailRise/(1+fan*fan*tailEdge)-0.5)
        let buzz:Float=tone*(1+0.12*c.y)*(0.8+0.5*chop)

        let high=V2(ears.z,ears.w),wide=V2(ears.x,ears.y)
        let bright:V2=slap*(crisp*level.x)+snap*across+wind
        veil+=(bright*high-veil)*corner.w
        let thump:V2=(body*0.9-under*0.5)*level.x
        let steady:V2=V2(repeating:buzz*level.w)+rumble*bed.x
        let all:V2=veil+(thump+thud*across+steady)*wide

        // Nine decibels out of the middle of Blue Note's range, four at its
        // edges. Then a soft ceiling, which also gives the blades their weight.
        gapBand+=(all-gapLow-gapBand*1.2)*dip
        gapLow+=gapBand*dip
        let out:V2=all-gapBand*0.78
        return out/(V2(repeating:1)+out*out*39.1).squareRoot()
    }

    // Everything slower than a waveform, once every 32 samples.
    @inline(never) private mutating func steer(_ dt:Float,_ f:RotorField) {
        let step=dt*32,target=clamp(f.gain,0,1)
        let waking=asleep
        if waking {
            if target==0 {return}
            // Nobody could hear it, so take the machine as it stands.
            asleep=false
            pan=f.pan;bend=f.bend;range=f.range;load=f.load
        }
        power+=(target-power)*step*(target>power ? 10:7)
        if target==0 && power<0.0002 {power=0}
        pan=clamp(pan+(f.pan-pan)*step*18,-1,1)
        bend=clamp(bend+(f.bend-bend)*step*16,0.8,1.25)
        range=clamp(range+(f.range-range)*step*8,25,420)
        load=clamp(load+(f.load-load)*step*5,0,1)

        // Lanes: blades, gusts, the turbines, and a distant machine coming and
        // going on the wind.
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let dice=V4(Float(seed&255),Float((seed>>8)&255),Float((seed>>16)&255),Float(seed>>24))
        let roll:V4=dice/127.5-V4(repeating:1),pace:V4=V4(60,7,4,10)*step
        drift+=(roll-drift)*pace

        // Close to, it is torn air with some weight under it. Far off, mostly
        // chop. The tail is clearest in between.
        let near=exp((25-range)/120),far=1-near
        let drive:Float=0.62+0.55*load
        let chop:Float=(0.085+0.045*near)*drive*(1+drift.w*6*far)
        let thud:Float=(0.083+0.655*near)*drive*(1+drift.y*3)
        let snap:Float=(0.034+0.108*near)*(0.76+0.3*load)*(1+drift.y*5)
        let whir:Float=0.0125+near*(0.022*far-0.005*near)
        let tail:Float=whir*(0.8+0.4*load)
        wantLevel=V4(chop,thud,snap,tail)*power
        let blow:Float=1+drift.z*9
        let low:Float=0.07+0.07*near
        let hiss:Float=(0.001+0.0125*near*near)*blow
        let gale:Float=(0.0025+0.0125*near)*(0.9+0.25*load)*blow
        let note:Float=0.0006+0.001*near
        wantBed=V4(low,hiss,gale,note)*power

        let k:Float=(110+420*near)*(0.55+1.6*load)
        edge=V4(k,k,k*0.3,k*0.3)
        rise=(V4(repeating:1)+edge).squareRoot()*2
        // Soft, because its overtones from 576 Hz up are in the sirens' way.
        tailEdge=4.5+1.5*near
        tailRise=2*(1+tailEdge).squareRoot()
        sway=0.1+0.06*load
        narrow=0.7*far
        blend=0.15+0.35*far
        crisp=0.75*far*far
        tilt=0.12*near

        // A blade working hard tears the air faster. It closes sooner close to,
        // where there's nothing in the way to smear it.
        bite=40+90*near*(0.55+0.7*load)
        let thudGoes:Float=95-35*far,snapGoes:Float=260-120*far
        fall=V2(1-dt*thudGoes,1-dt*snapGoes)

        // The nearer ear hears each blade up to 0.64 ms sooner. The ground
        // sends it back later the higher the machine stands over you, which is
        // the hollow sweep of something flying over.
        let shaft=bend*(1-0.012*load),engine=bend*(1+0.01*load)
        let side=0.004*pan*shaft,back=4.25/max(38,range)*shaft
        let lag=V4(-side,side,-side-back,side-back)
        lagSin=Self.sine(lag);lagCos=Self.sine(lag+V4(repeating:0.25))
        // The tear follows just behind the weight, one ear and then the other.
        let spread=0.004+0.006*near
        let sweep=V4(spread-0.012-side,side-spread-0.012,0,0)
        let sinS=Self.sine(sweep),cosS=Self.sine(sweep+V4(repeating:0.25))
        sweepSin=V2(sinS.x,sinS.y);sweepCos=V2(cosS.x,cosS.y)
        // Lows wrap round your head and highs do not.
        let lean:V4=V4(-0.45,0.45,-0.8,0.8)*pan
        wantEars=(V4(repeating:1)+lean).squareRoot()

        let w:V4=V4(3300,1100,430,1100+7000*near)*(tau*dt)
        corner=w/(V4(repeating:1)+w)
        sink=tau*130*dt
        ring=tau*(160-70*near)*dt
        whirl=tau*2310*engine*dt;dip=tau*710*dt

        // The turbines sit about 2 Hz apart and wander.
        let second:Float=2310*engine*(1.0009+drift.z*0.02)
        aim=V4(6.25*shaft,36*shaft,2310*engine,second)
        if waking {hz=aim;ears=wantEars}

        if power==0 && level.max()<0.0000005 {
            asleep=true
            level = .zero;bed = .zero;hit = .zero;crack = .zero
            body = .zero;under = .zero;soft = .zero;deep = .zero
            thick = .zero;rumble = .zero;breath = .zero;throat = .zero
            veil = .zero;gapBand = .zero;gapLow = .zero
        }
    }

    // A parabolic sine of a phase in turns, within 0.0012 of the real one and
    // exact where it crosses zero, which is where the blades are.
    @inline(__always) fileprivate static func sine(_ turns:V4)->V4 {
        let x:V4=turns-floor(turns+V4(repeating:0.5))
        let arch:V4=x*(V4(repeating:8)-abs(x)*16)
        return arch*(V4(repeating:0.775)+abs(arch)*0.225)
    }
}

// The police scanner, as the captions want it.
struct SquelchField {
    var tuned:Bool=false        // Listening at all
    var serial:Int=0            // Goes up by one for each transmission. 0 is none
    var unit:Int=0              // 0 Nettle, 1 Burdock, 2 Dandelion, 3 Thistle
    var active:Bool=false       // True while the caption is up
}

// An old scanner at night. A relay closes, the speaker coughs, and whoever it is
// gives their sign. Then the signal takes hold and it goes nearly dry, but for
// the odd slip, until the key comes up. Nobody speaks, and nothing here copies a
// real signal.
struct Squelch {
    private var heard=0,listening=false             // The last serial seen, and whether we were tuned
    private var waiting=false,caller=0,fresh=false  // A call about to start, once the old one is quiet
    private var unit=0,named=false                  // Who is on, and whether we caught their sign
    private var age:Float=0,before:Float = -1       // Seconds into the call, now and 32 samples ago
    private var over:Float = -1                     // When the caption went. Below zero it hasn't
    private var done:Float=0,next:Float=0           // When the sign is finished, and when the signal next slips
    private var slip=V3(-9,1,0)                     // That slip: its start, length and depth
    private var hush:Float=0                        // How much hiss there was when the key came up
    private var gate:Float=0,hold:Float=0,haste:Float=60
    // Lanes: hiss, open microphone, sign, and how much the sign burrs.
    private var level=V4.zero,want=V4.zero
    private var turn=V4.zero,hz=V4(1760,58,0,0)     // Lanes: sign, burr
    private var place=V4.zero,speed=V4.zero         // Four damped springs for the relay
    private var soft=V2.zero,deep=V2.zero,hollow=V2.zero
    private var band=V2.zero,low=V2.zero            // The little speaker
    private var corner=V4.zero,box:Float=0
    private var drift=V2.zero                       // Fading, slow and quick
    private var seed:UInt32=88675123
    private var tick=0,asleep=true

    // Knocks for the springs. They add speed and never position, so a click
    // can't put a step in the waveform.
    private static var relay:V4 {V4(0.022,0.010,0.024,0.020)}
    private static var drop:V4 {V4(0.028,0.014,0.016,0.010)}
    private static var thumb:V4 {V4(0.004,0.006,0.010,0.008)}
    private static var grit:V4 {V4(0,0.003,0.010,0.014)}
    private static var cloth:V4 {V4(0.012,0.005,0,0)}           // A sleeve, or a change of grip

    init() {}

    // Left and right, all but mono like the speaker it is. Always under 0.1.
    @inline(__always) mutating func sample(_ dt:Float,_ f:SquelchField)->V2 {
        if tick==0 {steer(dt,f)}
        tick=(tick+1)&31
        if asleep {return .zero}
        return speak(dt)
    }

    private mutating func speak(_ dt:Float)->V2 {
        gate+=(hold-gate)*(dt*haste)
        level+=(want-level)*(dt*900)
        turn+=hz*dt
        turn-=floor(turn)
        let s:V4=Rotor.sine(turn)
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let core:Float=Float(seed>>16)/32768-1
        let edge:Float=Float(seed&65535)/131072-0.25
        soft+=(V2(core-edge,core+edge)-soft)*corner.x
        deep+=(soft-deep)*corner.y
        hollow+=(deep-hollow)*corner.z
        let sign:Float=s.x*(1-level.w*(0.5+0.5*s.y))*level.z
        let x:V2=(soft-deep)*level.x+(deep-hollow)*level.y+V2(repeating:sign)
        band+=(x-low-band*0.8)*box
        low+=band*box

        let spin:V4=V4(205,640,1480,3050)*(tau*dt),loss:V4=V4(210,520,900,1300)*dt
        speed-=place*spin+speed*loss
        place+=speed*spin
        let click=V2(dot(place,V4(1,1,1.05,0.92)),dot(place,V4(1,1,0.95,1.08)))
        let out:V2=(x*0.6+band*0.5+click)*gate
        return out/(V2(repeating:1)+out*out*100).squareRoot()
    }

    // The timetable, once every 32 samples.
    @inline(never) private mutating func steer(_ dt:Float,_ f:SquelchField) {
        // A new number is a new call. Tuning in halfway joins it without the
        // sign, and tuning in after it has finished does nothing.
        let changed=f.serial != heard
        let late = !listening && f.active && f.unit != 3
        heard=f.serial;listening=f.tuned
        if f.tuned && f.active && f.serial != 0 && (changed || late) {
            waiting=true;caller=clamp(f.unit,0,3);fresh=changed
        }
        if !f.tuned {waiting=false}
        if asleep && !waiting {return}

        // Anything still sounding is hushed first, in about 8 ms.
        let step=dt*32
        if waiting && (asleep || gate<0.0005) {
            clear()
            waiting=false;asleep=false;gate=1
            unit=caller;named=fresh
            age = -step;over = -1
            // It holds for a while before it first slips.
            done=named ? Self.finish(unit):0.1
            next=done+0.3+Float(seed&255)/1020
            slip=V3(-9,1,0);hush=0
        }
        if !f.tuned && gate<0.0005 {clear();asleep=true;return}
        hold=f.tuned && !waiting ? 1:0
        haste=waiting ? 900:60
        before=age;age+=step

        let w:V4=V4(3400,1300,380,1650)*(tau*dt)
        corner=w/(V4(repeating:1)+w);box=w.w
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let dice=V2(Float(seed&65535)/32768-1,Float(seed>>16)/32768-1)
        drift+=(dice-drift)*(V2(13,90)*step)

        var air:Float=0,room:Float=0,sign=V4.zero
        if unit==3 {
            // Two squeezes of the key, and that is the whole message.
            let v=age<0.25 ? age:age-0.25
            air=v<0.012 ? 0.7:v<0.06 ? 0.1:v<0.105 ? 1.1:0
            if passed(0) || passed(0.25) {knock(Self.relay,0.9)}
            if passed(0.06) || passed(0.31) {knock(Self.thumb,1)}
            if passed(0.105) || passed(0.355) {knock(Self.drop,0.9)}
            if age>0.8 {clear();asleep=true;return}
        } else {
            // Whatever the caption does, the sign gets time to finish.
            if over<0 && !f.active && age>=(named ? 0.46:0.12) {over=age}
            if passed(0) {knock(Self.relay,named ? 1:0.6)}
            let weather=Self.weather(unit),habit=Self.habit(unit)
            if over<0 {
                if named {sign=Self.sign(unit,age-0.075)}
                // The speaker coughs, then settles, and the sign ducks the hiss.
                // Once the sign is done the signal takes hold and it all dries up.
                let settled=ease(0.05,0.25,age),dry=ease(done,done+0.08,age)
                let flutter:Float=0.8+drift.x*7*weather.y+drift.y*1.6
                let fading=clamp(flutter,0.2,1.5)
                air=0.9*(1-ease(0.026,0.08,age))
                air+=settled*weather.x*fading*(1-0.7*sign.x)*(1-dry)
                air+=sign.x*sign.w*0.4

                // Now and then it slips, and a little of the night leaks in.
                if age>=next {
                    let a=Float(seed&255)/255,b=Float((seed>>8)&255)/255,c=Float((seed>>16)&255)/255
                    slip=V3(age,mix(habit.x,habit.y,a),0.34+0.3*b)
                    next=age+slip.y+mix(0.3,0.8,c)*habit.w
                    if b>0.55 {knock(Self.cloth,0.5+0.5*c)}
                }
                let u=(age-slip.x)/slip.y
                let shape:Float=ease(0,0.35,u)*(1-ease(0.35,1,u))
                let shiver:Float=1-habit.z*(0.5+0.5*sin(age*tau*27))
                let leak=shape*slip.z*shiver
                air+=(0.045+leak)*dry
                room=settled*weather.z*mix(1,0.35*(1-leak),dry)
                let rate=weather.w*mix(1,0.35+2*leak,dry)
                if Float(seed>>16)<rate*step*65536 {
                    let bite=Float(seed&255)/255
                    knock(Self.grit,settled*(0.15+0.5*bite*bite))
                }
                hush=air
            } else {
                // The key comes up, the night breathes out, and the relay lets
                // go underneath.
                let length=Self.release(unit),v=age-over
                if passed(over) {knock(Self.thumb,0.8)}
                let sink=1-ease(0.02,length,v)
                air=mix(hush,0.5,ease(0,0.02,v))*sink*sink
                room=0.35*weather.z*sink
                if passed(over+length*0.6) {knock(Self.drop,0.35)}
                if v>length+0.25 {clear();asleep=true;return}
            }
        }
        want=V4(air*0.085,room*0.02,sign.x*0.055,sign.z)
        if sign.y>0 {hz.x=sign.y}
    }

    private func passed(_ t:Float)->Bool {before<t && age>=t}
    private mutating func knock(_ how:V4,_ force:Float) {speed+=how*force}
    private mutating func clear() {
        level = .zero;want = .zero;place = .zero;speed = .zero
        soft = .zero;deep = .zero;hollow = .zero;band = .zero;low = .zero
    }

    // Who it is, u seconds in: strength, Hz, burr and breath. Told apart by
    // rhythm first, then by how rough they are, then by pitch.
    private static func sign(_ unit:Int,_ u:Float)->V4 {
        if u<0 {return .zero}
        switch unit {
        case 0:     // Nettle. Three quick stings, each flicking upwards
            let n=min(3,Int(u/0.058)),v=u-Float(n)*0.058
            if n==3 {return .zero}
            let last=n==2
            let force:Float=ease(0,0.0025,v)*exp(-v*58)*(last ? 0.9:0.72)
            let pitch:Float=(last ? 2080:1760)*(1+0.16*ease(0,0.03,v))
            return V4(force,pitch,0,0.1)
        case 1:     // Burdock. Two rough burrs that catch and hold
            let n=min(2,Int(u/0.135)),v=u-Float(n)*0.135
            if n==2 {return .zero}
            let force:Float=ease(0,0.006,v)*(1-ease(0.07,0.1,v))
            return V4(force,1235-1150*v,0.85,0.15)
        default:    // Dandelion. One breath, and the seeds go
            if u>0.3 {return .zero}
            let seeds:Float=0.62+0.38*cos(u*tau*27)
            let force:Float=ease(0,0.018,u)*(1-ease(0.07,0.3,u))*seeds
            return V4(force,2380-1050*ease(0,0.3,u),0,0.8)
        }
    }

    // Seconds into the call when each sign is finished, with a little to spare.
    private static func finish(_ unit:Int)->Float {
        switch unit {
        case 0:return 0.26
        case 1:return 0.32
        default:return 0.385
        }
    }

    // Before the signal takes hold: hiss, how much it fades, open microphone,
    // and crackles a second.
    private static func weather(_ unit:Int)->V4 {
        switch unit {
        case 0:return V4(0.50,0.5,0.7,3)
        case 1:return V4(0.56,0.4,1.6,8)
        default:return V4(0.54,1.1,0.5,3.5)
        }
    }

    // How each one slips: the shortest and longest, how much it shakes, and how
    // well it holds in between.
    private static func habit(_ unit:Int)->V4 {
        switch unit {
        case 0:return V4(0.05,0.12,0.15,0.9)
        case 1:return V4(0.10,0.22,0.6,0.75)
        default:return V4(0.22,0.42,0.25,1.1)
        }
    }

    // How long the hiss takes to go once the key is up.
    private static func release(_ unit:Int)->Float {
        switch unit {
        case 0:return 0.20
        case 1:return 0.26
        default:return 0.36
        }
    }
}
