import Foundation
import simd

// The rest of the scanner: Kite's own call, and two rare ones that belong to the
// story. It reads the same field as Squelch, leaves units 0 to 3 alone and plays
// 4 to 6, so the two can be mixed side by side. Nobody speaks here either.
struct BackChannel {
    private var heard=0,listening=false             // The last serial seen, and whether we were tuned
    private var waiting=false,caller=4,fresh=false  // A call about to start, once the old one is quiet
    private var taken=false                         // One of Squelch's units has the air
    private var unit=4,named=false                  // 4 Kite, 5 the cry, 6 the hum, and whether we caught the start
    private var age:Float=0,before:Float = -1       // Seconds into the call, now and 32 samples ago
    private var over:Float = -1                     // When the caption went. Below zero it hasn't
    private var hush:Float=0                        // How much hiss there was when it did
    private var gate:Float=0,hold:Float=0,haste:Float=60

    // The set itself. It is Squelch's, number for number, so that a click here
    // is the same click. Lanes: hiss, open microphone, and Kite's sign.
    private var level=V3.zero,want=V3.zero
    private var place=V4.zero,speed=V4.zero         // Four damped springs for the relay
    private var soft=V2.zero,deep=V2.zero,hollow=V2.zero
    private var band=V2.zero,low=V2.zero            // The little speaker
    private var corner=V4.zero,box:Float=0
    private var beat:Float=0                        // Kite's blades, in turns

    // A voice in a house. Lanes: the voice, then three walls, each later and
    // duller than the last. Kite's sign borrows the first.
    private var turn=V4.zero,hz=V4.zero
    private var reed=V4.zero                        // Brightness
    private var echo=V4.zero                        // What each lane is still giving back
    private var walls=V4.zero,wantWalls=V4.zero
    private var ring=V4.zero,rest=V4.zero           // Two resonances of the head, left and right
    private var cut=V4.zero,damp=V4(repeating:1),shape=V3.zero
    private var near=V2.zero,far=V2.zero,door:Float=0   // The doorway takes the top off
    private var puff:Float=0,rough:Float=0,grain:Float=0
    private var singing=false

    private var drift=V4.zero                       // Weather, flicker, wander and shake
    private var seed:UInt32=88675123                // Squelch's again
    private var tick=0,asleep=true

    // Squelch's knocks. They add speed and never position, so a click can't put
    // a step in the waveform.
    private static var relay:V4 {V4(0.022,0.010,0.024,0.020)}
    private static var drop:V4 {V4(0.028,0.014,0.016,0.010)}
    private static var thumb:V4 {V4(0.004,0.006,0.010,0.008)}
    private static var grit:V4 {V4(0,0.003,0.010,0.014)}

    init() {}

    // Left and right, all but mono like the speaker it is. Always under 0.1.
    @inline(__always) mutating func sample(_ dt:Float,_ f:SquelchField)->V2 {
        if tick==0 {steer(dt,f)}
        tick=(tick+1)&31
        if asleep {return .zero}
        return speak(dt)
    }

    // Squelch.speak, with room for a voice.
    private mutating func speak(_ dt:Float)->V2 {
        gate+=(hold-gate)*(dt*haste)
        level+=(want-level)*(dt*900)
        turn+=hz*dt
        turn-=floor(turn)
        let s:V4=Self.sine(turn)
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let core:Float=Float(seed>>16)/32768-1
        let edge:Float=Float(seed&65535)/131072-0.25
        let white=V2(core-edge,core+edge)
        soft+=(white-soft)*corner.x
        deep+=(soft-deep)*corner.y
        hollow+=(deep-hollow)*corner.z
        var x:V2=(soft-deep)*level.x+(deep-hollow)*level.y+V2(repeating:s.x*level.z)
        if singing {x+=sing(dt,s,white)}
        band+=(x-low-band*0.8)*box
        low+=band*box

        let spin:V4=V4(205,640,1480,3050)*(tau*dt),loss:V4=V4(210,520,900,1300)*dt
        speed-=place*spin+speed*loss
        place+=speed*spin
        let click=V2(dot(place,V4(1,1,1.05,0.92)),dot(place,V4(1,1,0.95,1.08)))
        let out:V2=(x*0.6+band*0.5+click)*gate
        return out/(V2(repeating:1)+out*out*100).squareRoot()
    }

    // Every harmonic at once, each quieter than the last by reed, as the horns
    // do it in LastPost. Then the head it comes out of, then the doorway.
    @inline(__always) private mutating func sing(_ dt:Float,_ s:V4,_ white:V2)->V2 {
        let c:V4=Self.sine(turn+V4(repeating:0.25))
        let one=V4(repeating:1),square:V4=reed*reed
        let tone:V4=s*(one-square)/(one+square-reed*c*2)
        walls+=(wantWalls-walls)*(dt*600)
        grain+=(white.x-grain)*(dt*1100)
        let given:V4=tone*walls
        let left=dot(given,V4(1,1.2,0.8,1.1)),right=dot(given,V4(1,0.8,1.2,0.9))
        let throat:V2=V2(left,right)*(1+rough*grain)+white*puff
        let both=V4(throat.x,throat.y,throat.x,throat.y)
        ring+=(both-rest-ring*damp)*cut
        rest+=ring*cut
        let head:V2=throat*shape.x+V2(ring.x,ring.y)*shape.y+V2(ring.z,ring.w)*shape.z
        near+=(head-near)*door
        far+=(near-far)*door
        return far
    }

    // The timetable, once every 32 samples.
    @inline(never) private mutating func steer(_ dt:Float,_ f:SquelchField) {
        // Squelch's rules. A new number is a new call, and tuning in halfway
        // joins Kite without the sign. The story can't be joined halfway.
        let ours=f.unit>=4 && f.unit<=6
        let changed=f.serial != heard
        let late = !listening && f.active && f.unit==4
        heard=f.serial;listening=f.tuned
        if f.tuned && f.active && f.serial != 0 && (changed || late) {
            waiting=ours;taken = !ours
            caller=f.unit;fresh=changed
        }
        if !f.tuned {waiting=false}
        if asleep && !waiting {return}

        // Anything still sounding is hushed first, in about 8 ms.
        let step=dt*32
        if waiting && (asleep || gate<0.0005) {
            clear()
            waiting=false;asleep=false;gate=1
            unit=caller;named=fresh
            age = -step;over = -1;hush=0
            // Starting the walls here gives both notes of the hum the same room.
            turn=V4(0,0.894,0.745,0.463);hz = .zero
        }
        let staying=f.tuned && !taken
        if !staying && gate<0.0005 {clear();asleep=true;return}
        hold=staying && !waiting ? 1:0
        haste=waiting || taken ? 900:60
        before=age;age+=step

        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let dice=V4(Float(seed&255),Float((seed>>8)&255),Float((seed>>16)&255),Float(seed>>24))
        let roll:V4=dice/127.5-V4(repeating:1),pace:V4=V4(1.1,22,7,90)*step
        drift+=(roll-drift)*pace

        var air:Float=0,room:Float=0,sign=V3.zero
        var top:Float=3400,middle:Float=1300
        switch unit {
        case 4:
            // The clock stops at half a minute, so a caption can stay up for as
            // long as it likes. However short it is, the sign gets to finish.
            if over<0 {age=min(age,30)}
            if over<0 && !f.active && age>=(named ? 0.5:0.12) {
                over=age
                knock(Self.thumb,0.8)
            }
            if passed(0) {knock(Self.relay,named ? 1:0.6)}

            // Kite is high up and in plain sight, so there is little hiss.
            // Weather drifts through it, and when that clears you can hear the
            // cabin, with the blades going round.
            let haze=ease(-1.1,1.4,drift.x*90)
            beat+=step*25
            beat-=floor(beat)
            let thrum=sq(0.5+0.5*cos(beat*tau))
            top=mix(2800,4200,haze);middle=mix(1150,1650,haze)
            if over<0 {
                if named {sign=Self.kite(age-0.075)}
                let settled=ease(0.05,0.3,age)
                let flicker:Float=clamp(1+drift.y*6,0.4,1.6)
                let sky:Float=(0.05+0.17*haze*haze)*flicker*(1-0.25*thrum)
                air=0.9*(1-ease(0.026,0.08,age))
                air+=settled*sky*(1-0.7*sign.x)+sign.x*sign.z*0.4
                room=settled*(1.5-0.8*haze)*(0.3+0.7*thrum)
                let rate:Float=0.5+1.5*haze
                if Float(seed>>16)<rate*step*65536 {
                    let bite=Float(seed&255)/255
                    knock(Self.grit,settled*(0.15+0.4*bite*bite))
                }
                hush=air
            } else {
                let v=age-over,sink=1-ease(0.02,0.3,v)
                air=mix(hush,0.42,ease(0,0.02,v))*sink*sink
                room=0.5*sink*(0.3+0.7*thrum)
                if passed(over+0.18) {knock(Self.drop,0.35)}
                if v>0.55 {clear();asleep=true;return}
            }
        case 5:
            // Unit 3's two squeezes of the key, to the sample.
            let v=age<0.25 ? age:age-0.25
            air=v<0.012 ? 0.7:v<0.06 ? 0.1:v<0.105 ? 1.1:0
            if passed(0) || passed(0.25) {knock(Self.relay,0.9)}
            if passed(0.06) || passed(0.31) {knock(Self.thumb,1)}
            if passed(0.105) || passed(0.355) {knock(Self.drop,0.9)}
            // Long enough to think that was all. Then there's a house behind it.
            let house=ease(0.7,0.95,age)*(1-ease(2.3,2.62,age))
            air+=0.03*house
            room=0.55*house
            if age>0.9 {voice(dt,age-1.02,house)}
            if age>2.66 {clear();asleep=true;return}
        default:
            // Nobody presses anything. The house is just there, and so is he.
            let house=ease(0,0.3,age)*(1-ease(3.4,3.66,age))
            air=0.03*house
            room=0.55*house
            voice(dt,age,house)
            if age>3.685 {clear();asleep=true;return}
        }

        let w:V4=V4(top,middle,380,1650)*(tau*dt)
        corner=w/(V4(repeating:1)+w);box=w.w
        want=V3(air*0.085,room*0.02,sign.x*0.055)
        if sign.y>0 {hz.x=sign.y}
    }

    // The voice as it is now, and as it was when it left for each wall. House is
    // how much of the place we can hear at all.
    private mutating func voice(_ dt:Float,_ t:Float,_ house:Float) {
        let step=dt*32,small=unit==5
        let late:V4=small ? V4(0.004,0.021,0.047,0.089):V4(0,0.012,0.029,0.061)
        let fall:V4=small ? V4(60,24,12,6.5):V4(90,30,16,9)
        let wander:Float=drift.z*(small ? 0.35:0.11)
        let shake:Float=drift.w*(small ? 0.05:0.012)
        var extra:Float=0
        for i in 0..<4 {
            let now:V4=small ? Self.cry(t-late[i]):Self.hum(t-late[i])
            let duller:Float=1-0.1*Float(i)
            let rate:Float=now.x>echo[i] ? 120:fall[i]
            echo[i]+=(now.x-echo[i])*min(1,step*rate)
            hz[i]=now.y*(1+wander*duller+shake)
            reed[i]=now.z*duller
            if i==0 {extra=now.w}
        }
        let size:V4=small ? V4(0.0099,0.0108,0.009,0.0081):V4(0.056,0.0123,0.0101,0.0084)
        wantWalls=echo*size*(house*(1+drift.y*0.8))

        let first:Float,second:Float,through:Float
        if small {
            // A small head with its mouth open, and a wall in the way. The walls
            // are as loud as the voice, which is what puts it in another room.
            first=620+520*extra;second=first*2.55
            damp=V4(0.28,0.28,0.22,0.22);shape=V3(0.3,0.7,0.3)
            puff=echo.x*0.0032*house;rough=4.7;through=950
        } else {
            // A grown one with its mouth shut, a few feet from the microphone.
            first=200+0.55*hz.x;second=760+1.8*hz.x
            damp=V4(0.6,0.6,0.22,0.22);shape=V3(0.55,0.55,0.25)
            puff=extra*0.056*house;rough=0.5;through=2600
        }
        cut=V4(first,first,second,second)*(tau*dt)
        let w=tau*through*dt
        door=w/(1+w)
        singing=true
    }

    private func passed(_ t:Float)->Bool {before<t && age>=t}
    private mutating func knock(_ how:V4,_ force:Float) {speed+=how*force}
    private mutating func clear() {
        level = .zero;want = .zero;place = .zero;speed = .zero
        soft = .zero;deep = .zero;hollow = .zero;band = .zero;low = .zero
        echo = .zero;walls = .zero;wantWalls = .zero;ring = .zero;rest = .zero
        near = .zero;far = .zero
        puff=0;grain=0;singing=false
    }

    // Kite, u seconds in: strength, Hz and breath. A tug on the string, then it
    // climbs a fifth and sways there. The only sign that goes short, long.
    private static func kite(_ u:Float)->V3 {
        if u<0 || u>0.37 {return .zero}
        if u<0.1 {
            let force:Float=0.75*ease(0,0.004,u)*(1-ease(0.03,0.055,u))
            return V3(force,1340+900*u,0.15)
        }
        let v=u-0.1,swing:Float=(v-0.11)*tau*9.5
        let sway:Float=55*ease(0.08,0.14,v)*sin(swing)
        let force:Float=ease(0,0.016,v)*(1-ease(0.15,0.27,v))
        return V3(force,1340+670*ease(0,0.12,v)+sway,0.3)
    }

    // Somebody small, or a fox outside, t seconds in: strength, Hz, brightness,
    // and how open the mouth is. One long and one short, both hoarse, and it
    // isn't meant to be settled.
    private static func cry(_ t:Float)->V4 {
        if t<0.76 {
            let force:Float=ease(0,0.10,t)*(1-ease(0.36,0.68,t))
            let rise:Float=170*ease(0,0.17,t)
            let sink:Float=55*ease(0.2,0.42,t)+135*ease(0.42,0.68,t)
            let jaw:Float=ease(0,0.15,t)*(1-0.5*ease(0.38,0.68,t))
            return V4(force,470+rise-sink,0.42+0.22*force,jaw)
        }
        let v=t-0.86
        let force:Float=0.46*ease(0,0.07,v)*(1-ease(0.12,0.34,v))
        let bend:Float=110*ease(-0.02,0.09,v)-150*ease(0.1,0.34,v)
        let jaw:Float=0.5+0.3*ease(0,0.1,v)-0.3*ease(0.14,0.34,v)
        return V4(force,450+bend,0.42+0.22*force,jaw)
    }

    // A man humming, t seconds in: strength, Hz, brightness and breath. E, then
    // C sharp. They are Ray's two horns from LastPost an octave down, and the E
    // is Jo's. Ray sounds both at once. He takes them one at a time, twice, and
    // a little softer the second time.
    private static func hum(_ t:Float)->V4 {
        let again=t>1.9
        let on:Float=again ? 2.02:0.17                              // Start of the E
        let fall:Float=again ? 2.56:0.67,land:Float=again ? 2.71:0.78   // The slide down
        let end:Float=again ? 3.06:1.38,gone:Float=again ? 3.46:1.68    // Letting go

        let speak=ease(on,on+0.13,t),go=ease(end,gone,t),down=ease(fall,land,t)
        let held:Float=0.86+0.14*down-0.48*down*(1-down)
        let tire:Float=1-0.2*ease(fall+0.25,end+0.1,t)
        let force:Float=speak*(1-go)*held*tire*(again ? 0.86:1)

        // He slides up into the first note, sinks a hair past the second, and
        // sags as the breath runs out.
        let scoop:Float=0.03*(1-ease(on,on+0.15,t))
        let past:Float=0.006*ease(land-0.06,land,t)*(1-ease(land,land+0.16,t))
        let swing:Float=t*tau*5.1
        let sway:Float=0.0045*ease(land+0.15,land+0.45,t)*sin(swing)
        let pitch:Float=mix(167.5,139.9,down)*(1-scoop-past-0.012*go+sway)

        // In through the nose before each go, and a little out along with it.
        let before:Float=0.35*ease(0,0.05,t)*(1-ease(0.08,0.16,t))
        let between:Float=0.5*ease(1.66,1.8,t)*(1-ease(1.88,1.99,t))
        let edges:Float=0.2*speak*(1-speak)+0.3*go*(1-go)
        return V4(force,pitch,0.42+0.18*force,before+between+edges+0.13*force)
    }

    // A parabolic sine of a phase in turns, within 0.0012 of the real one.
    @inline(__always) private static func sine(_ turns:V4)->V4 {
        let x:V4=turns-floor(turns+V4(repeating:0.5))
        let arch:V4=x*(V4(repeating:8)-abs(x)*16)
        return arch*(V4(repeating:0.775)+abs(arch)*0.225)
    }
}
