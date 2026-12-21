import Foundation
import simd

// What the picture knows about the gull that is calling. A new number is a new
// call, and 0 is nobody.
struct GullMic {
    var gain:Float=0,pan:Float=0,bend:Float=1   // 0 to 1, -1 left to 1 right, and Doppler
    var serial:Int=0,kind:Int=0                 // 0 laughs far off, 1 yelps close by, 2 mews going over
}

// One gull. The number picks the bird, so each call has its own size, pace and
// mood, and the same number always says the same thing.
struct GullCall {
    // A syllable. They are all one shape, up fast, hang there and fall. What
    // makes it a laugh, a grumble or a complaint is how fast, how rough, and
    // how many.
    private struct Note {
        var at:Float=99,long:Float=1                // Start and length, seconds
        var top:Float=1000                          // Hz at its highest
        var from:Float=0.7,to:Float=0.6             // Where it starts and ends, as shares of that
        var rise:Float=0.2                          // Share of its length spent getting there
        var bite:Float=0.02                         // Seconds to full voice
        var force:Float=0,rasp:Float=0
    }
    private var first=Note(),second=Note(),third=Note()

    private var heard=0                             // The last number seen
    private var waiting=false,leaving=false         // A call about to start, and one being hushed
    private var age:Float=0,over:Float=0            // Seconds into the call, and when the last echo has gone
    private var gate:Float=0,hold:Float=0,haste:Float=0
    private var power:Float=0,pan:Float=0,bend:Float=1  // What the game asked for, eased between pictures

    // The bird, and how far away it is.
    private var build:Float=1                       // A small one is higher all through
    private var gape:Float=1,bright:Float=0.7       // How wide the beak goes, and how hard the edge is
    private var torn:Float=0,shiver:Float=0         // How far the voice cracks, and how much it wavers
    private var gusty:Float=0,through:Float=2300    // What the wind takes, and the Hz where distance starts to

    // Lanes: straight to you, up off the water, then two walls or a cliff.
    private var late=V4.zero,share=V4.zero,fall=V4.zero
    private var turn=V4.zero,hz=V4.zero             // Phase, from 0 to 2 turns
    private var reed=V4.zero,wantReed=V4.zero       // Brightness
    private var echo=V4.zero                        // What each lane is still giving back
    private var left=V4.zero,right=V4.zero,wantLeft=V4.zero,wantRight=V4.zero

    private var ring=V4.zero,rest=V4.zero,cut=V4.zero   // Two resonances of the throat, left and right
    private var near=V2.zero,far=V2.zero,door:Float=0   // Distance
    private var puff=V2.zero,grain:Float=0
    private var split:Float=0,rough:Float=0
    private var drift=V4.zero                       // Shake, wander and wind
    private var seed:UInt32=1
    private var tick=0,asleep=true

    init() {}

    // Left and right. Neither can reach 0.09, whatever the field says.
    @inline(__always) mutating func sample(_ dt:Float,_ f:GullMic)->V2 {
        if tick==0 {steer(dt,f)}
        tick=(tick+1)&31
        if asleep {return .zero}
        return sound(dt)
    }

    private mutating func sound(_ dt:Float)->V2 {
        gate+=(hold-gate)*(dt*haste)
        turn+=hz*dt
        turn-=floor(turn*0.5)*2
        reed+=(wantReed-reed)*(dt*800)
        left+=(wantLeft-left)*(dt*600)
        right+=(wantRight-right)*(dt*600)

        // Every harmonic at once, each quieter than the last by reed. When the
        // bird strains, every other cycle comes out weaker, and that is the
        // crack in a gull's voice.
        let s:V4=Self.sine(turn),c:V4=Self.sine(turn+V4(repeating:0.25))
        let half:V4=Self.sine(turn*0.5)
        let one=V4(repeating:1),square:V4=reed*reed
        let tone:V4=s*(one-square)/(one+square-reed*c*2)
        let cracked:V4=tone*(one+half*split)

        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let white:Float=Float(seed>>16)/32768-1
        grain+=(white-grain)*(dt*1100)
        let throat:V2=V2(dot(cracked,left),dot(cracked,right))*(1+rough*grain)+puff*white

        // The throat and beak, which move with every syllable. Then the air.
        let both=V4(throat.x,throat.y,throat.x,throat.y),damp=V4(0.4,0.4,0.35,0.35)
        ring+=(both-rest-ring*damp)*cut
        rest+=ring*cut
        let low:V2=V2(ring.x,ring.y)*0.9,high:V2=V2(ring.z,ring.w)*0.45
        let head:V2=throat*0.3+low+high
        near+=(head-near)*door
        far+=(near-far)*door

        // A ceiling that leaves everything alone until it gets close.
        let out:V2=far*gate
        let push:V2=out*out*124
        return out/(V2(repeating:1)+push*push).squareRoot().squareRoot()
    }

    // Everything slower than a waveform, once every 32 samples.
    @inline(never) private mutating func steer(_ dt:Float,_ f:GullMic) {
        if f.serial != heard {
            heard=f.serial
            waiting=heard != 0
            leaving = !asleep
        }
        if asleep && !waiting {return}

        // One bird at a time. The old one is hushed in about 8 ms if another
        // wants to start, and in about 60 if nobody does.
        let step=dt*32
        if waiting && (asleep || gate<0.0005) {begin(f,step)}
        age+=step
        if (leaving && gate<0.0005) || age>over {
            clear()
            asleep=true;leaving=false
            return
        }
        hold=leaving ? 0:1
        haste=waiting ? 900:120
        // Once it's leaving, the field is about some other bird.
        if !leaving {
            power+=(clamp(f.gain,0,1)-power)*min(1,step*30)
            pan+=(clamp(f.pan,-1,1)-pan)*min(1,step*18)
            bend+=(clamp(f.bend,0.8,1.25)-bend)*min(1,step*16)
        }

        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let dice=V4(Float(seed&255),Float((seed>>8)&255),Float((seed>>16)&255),Float(seed>>24))
        let roll:V4=dice/127.5-V4(repeating:1),pace:V4=V4(240,9,5,1)*step
        drift+=(roll-drift)*pace

        // The bird as it is now, and as it was when it set off for each wall.
        // It's moving, so no two ways round arrive at quite the same pitch.
        let now=bird(age)
        let shake:Float=1+drift.x*(0.018+0.086*now.w)+drift.y*0.23
        let paths=V4(1,0.9965,1.0015,0.998)
        for i in 0..<4 {
            let was:V4=i==0 ? now:bird(age-late[i])
            let rate:Float=was.x>echo[i] ? 400:fall[i]
            echo[i]+=(was.x-echo[i])*min(1,step*rate)
            hz[i]=was.y*bend*shake*paths[i]
            wantReed[i]=bright*(0.62+0.38*was.x)*(1-0.07*Float(i))
        }

        let ending=1-ease(over-0.3,over-0.03,age)
        let size:Float=power*ending*(1+drift.z*gusty)
        let p=pan*0.8
        // The echoes come back from either side, and lean away from the bird.
        let place=V4(p,p,0.3-p*0.35,-0.3-p*0.35)
        let all:V4=echo*share*size
        wantLeft=all*(V4(repeating:1)-place).squareRoot()
        wantRight=all*(V4(repeating:1)+place).squareRoot()
        let air:Float=now.x*now.w*share.x*size*0.3
        puff=V2((1-p).squareRoot(),(1+p).squareRoot())*air
        split=torn*now.w;rough=4*now.w

        let beak=now.z*gape,scale=build*bend
        let one:Float=(1050+900*beak)*scale,two:Float=(2900+800*beak)*scale
        cut=V4(one,one,two,two)*(tau*dt)
        let w=tau*through*dt
        door=w/(1+w)
    }

    private mutating func begin(_ f:GullMic,_ step:Float) {
        clear()
        waiting=false;leaving=false;asleep=false
        age = -step;gate=1
        power=clamp(f.gain,0,1);pan=clamp(f.pan,-1,1);bend=clamp(f.bend,0.8,1.25)

        var n=UInt32(truncatingIfNeeded:heard) &* 2654435769
        n^=n>>15
        n=n &* 2246822519
        n^=n>>13
        seed=n|1
        let luck=V4(Float(n&255),Float((n>>8)&255),Float((n>>16)&255),Float(n>>24))/255
        let size=mix(0.93,1.07,luck.x),pace=mix(0.92,1.1,luck.y)
        build=mix(0.95,1.05,luck.x)

        second=Note();third=Note()
        switch f.kind {
        case 1:
            // One sharp word on the way up, then a grumble or two.
            first=Note(at:0,long:0.20*pace,top:1320*size,from:0.45,to:0.51,
                       rise:0.2,bite:0.006,force:1,rasp:0.9)
            second=Note(at:0.29*pace,long:0.12*pace,top:1230*size,from:0.62,to:0.62,
                        rise:0.2,bite:0.006,force:0.5,rasp:0.8)
            if luck.w<0.5 {
                third=Note(at:0.47*pace,long:0.10*pace,top:1120*size,from:0.64,to:0.64,
                           rise:0.2,bite:0.006,force:0.34,rasp:0.7)
            }
            late=V4(0,0.0045,0.068,0.121);fall=V4(250,120,18,11)
            share=V4(0.048,0.016,0.0065,0.0045)
            gape=1.15;bright=0.62;torn=0.69;shiver=0.013;gusty=0;through=8000
        case 2:
            // Drawn out, and sorry for itself. Some say it again, smaller.
            first=Note(at:0,long:0.78*pace,top:1110*size,from:0.70,to:0.69,
                       rise:0.2,bite:0.07,force:1,rasp:0.15)
            if luck.w<0.3 {
                second=Note(at:1.02*pace,long:0.46*pace,top:1050*size,from:0.72,to:0.62,
                            rise:0.24,bite:0.06,force:0.5,rasp:0.1)
            }
            late=V4(0,0.008,0.105,0.19);fall=V4(120,60,12,7)
            share=V4(0.018,0.0055,0.0033,0.0022)
            gape=0.5;bright=0.46;torn=0.32;shiver=0.024;gusty=3;through=4200
        default:
            // Kyow, kyow, kyow, each a bit lower and shorter than the last.
            let middle=1040*size*mix(0.94,1,luck.z)
            first=Note(at:0,long:0.29*pace,top:1040*size,from:0.64,to:0.56,
                       rise:0.13,bite:0.022,force:1,rasp:0.56)
            second=Note(at:0.37*pace,long:0.27*pace,top:middle,from:0.66,to:0.56,
                        rise:0.13,bite:0.02,force:0.9,rasp:0.52)
            third=Note(at:0.71*pace,long:0.25*pace,top:930*size,from:0.68,to:0.56,
                       rise:0.14,bite:0.02,force:0.79,rasp:0.4)
            late=V4(0,0.011,0.137,0.243);fall=V4(150,70,21,14)
            share=V4(0.044,0.013,0.0074,0.0051)
            gape=0.92;bright=0.66;torn=0.59;shiver=0.021;gusty=3.5;through=2510
        }
        var last=first
        if second.force>0 {last=second}
        if third.force>0 {last=third}
        over=last.at+last.long+late.w+0.45
    }

    // The bird t seconds in: strength, Hz, how open the beak is, and rasp.
    private func bird(_ t:Float)->V4 {
        var n=first
        if t>=third.at {n=third} else if t>=second.at {n=second}
        let u=t-n.at,x=u/n.long
        let up=ease(0,n.rise,x),down=ease(0.42,1,x)
        let hang:Float=0.05*ease(n.rise,0.5,x)+0.088*n.rasp*ease(0.15,0.21,x)*(1-ease(0.21,0.32,x))
        let swing:Float=t*tau*12.5
        let waver:Float=shiver*ease(0.1,0.4,x)*sin(swing)
        let pitch:Float=n.from+(1-n.from)*up-hang-(0.95-n.to)*down+0.03*n.rasp*sin(t*tau*31)
        let force:Float=n.force*ease(0,n.bite,u)*(1-ease(0.38,1,x))
        let beak:Float=up*(1-0.85*ease(0.42,0.95,x))
        let rasp:Float=n.rasp*(1-0.7*ease(0.25,0.8,x))
        return V4(force,n.top*(pitch+waver),beak,rasp)
    }

    private mutating func clear() {
        turn = .zero;hz = .zero;reed = .zero;wantReed = .zero;echo = .zero
        left = .zero;right = .zero;wantLeft = .zero;wantRight = .zero
        ring = .zero;rest = .zero;near = .zero;far = .zero
        puff = .zero;drift = .zero
        grain=0;split=0;rough=0
    }

    // A parabolic sine of a phase in turns, within 0.0012 of the real one.
    @inline(__always) private static func sine(_ turns:V4)->V4 {
        let x:V4=turns-floor(turns+V4(repeating:0.5))
        let arch:V4=x*(V4(repeating:8)-abs(x)*16)
        return arch*(V4(repeating:0.775)+abs(arch)*0.225)
    }
}
