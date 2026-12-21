import Foundation
import simd

// Breakers 105.8, broadcast from the yard office at Blackbird Salvage.
// An original two-step and broken beat piece in F minor. Eighty bars at
// 128 bpm come round after two and a half minutes, eight bars to a scene.
//
// The call sign is the dial read as scale degrees. One, oh, five, point,
// eight becomes root, rest, fifth, a wheel over a rail joint, octave.
// SCORE.md has the chart, the tune and a way to check all of it.
//
// sample() returns centre and side like the other stations, so the left
// ear is x-y and the right ear is x+y. The score is code and the state is
// a fixed set of numbers. Neither init() nor sample() allocates or locks,
// and there are no library sines or exponentials in here.
struct Breakers {
    static var tempo:Double {128}
    static var bars:Int {80}
    // The share of each eighth note given to its first sixteenth.
    static var swing:Double {0.58}

    // One bar. Every hex digit is a sixteenth, read from the left, and a
    // zero leaves whatever is sounding alone.
    //   kick, snare, hat   Velocity. Snares from A up get the clap. Hats
    //                      from C up are open.
    //   metal   1-5 loose plate, 6-A rail joint, B-F hubcap, soft to loud
    //   sub     1 root, 2 fifth, 3 octave, 5 or 6 a semitone below or above
    //           the next bar's root, F stop
    //   keys    1-7 closed voicing, 9-F open voicing, soft to loud
    //   bird    A note from pitch()
    private struct Measure {
        var kick:UInt64=0,snare:UInt64=0,hat:UInt64=0,metal:UInt64=0
        var sub:UInt64=0,keys:UInt64=0,bird:UInt64=0
    }
    private struct Voicing {
        let root:Float,open:V4,closed:V4
        init(_ root:Float,_ open:V4,_ closed:V4) {
            self.root=root;self.open=open;self.closed=closed
        }
    }
    // The mixing desk for one scene. The last three are how brightly the
    // keys speak, then how fast the keys and the bird die away per second.
    private struct Blend {
        let drums:V4,tune:V4,shine:Float,damp:Float,fade:Float
        init(_ drums:V4,_ tune:V4,_ shine:Float,_ damp:Float,_ fade:Float) {
            self.drums=drums;self.tune=tune
            self.shine=shine;self.damp=damp;self.fade=fade
        }
    }

    // Transport. The first sample turns over from here to bar 0, step 0.
    private(set) var bar=Breakers.bars-1,step=15
    private var clock:Double=0,due:Double=0
    private var measure=Measure()
    private var blend=Breakers.desk(0)
    private var drumFaders=V4(repeating:1),tuneFaders=V4(repeating:1)
    // The latest sample of each layer after its fader, for meters and tests.
    private(set) var drums=V4.zero   // kick, snare, hats, metal
    private(set) var tune=V4.zero    // sub, keys, bird, echo

    private var kick:Float=0,punch:Float=0,duck:Float=0,pump:Float=0
    private var snare:Float=0,head:Float=0
    private var clap:Float=0,clapWait:Float=0,clapsLeft=0
    private var hat:Float=0,hatFall:Float=64,hatPan:Float=0.26,air:Float=0
    private var ring=V4.zero,ringPhase=V4.zero
    private var ringHz=V4(repeating:1400),ringFall=V4(repeating:80)
    private var grit:Float=0,ringPan:Float=0.4
    private var jointWait:Float=0,jointForce:Float=0
    // What a restarted drum was still playing, bled away in a millisecond.
    private var kickTone:Float=0,headTone:Float=0,seam:Float=0

    private var slowPhase=V4.zero    // kick, drum head, sub, pan sway
    private var fastPhase=V4.zero    // bird, echo, vibrato, unused
    private var subHz:Float=43.654,subGoal:Float=43.654,subGlide:Float=150
    private var subGate:Float=0,subLevel:Float=0
    private var keyHz=V4(repeating:220),keyPhase=V4(0,0.31,0.57,0.82)
    private var keyLevel=V4.zero,keyGate:Float=0,tine:Float=0,glint:Float=0
    private var birdHz:Float=1396.913,birdGoal:Float=1396.913
    private var birdGate:Float=0,birdLevel:Float=0,shake:Float=0
    private var echoHz:Float=1396.913,echoGate:Float=0,echoLevel:Float=0
    private var echoSide:Float=0.6,echoPan:Float=0.6
    private var trailHz=V3.zero,trailForce=V3.zero   // one, two, three steps ago

    init() {}
    // Start from another bar, counted from zero, to audition one scene.
    init(bar first:Int) {
        let wanted=(first%Self.bars+Self.bars)%Self.bars
        bar=(wanted+Self.bars-1)%Self.bars
    }

    @inline(__always) mutating func sample(_ dt:Float,_ noise:Float,_ mid:Float)->V2 {
        // These limits keep every filter below stable whatever comes in.
        let dt=clamp(dt,0.000005,0.000125)
        let white=clamp(noise,-1,1),warm=clamp(mid,-1,1)
        // Carry the remainder over so the tempo never drifts.
        let period=Double(dt)
        if clock+period*0.5>=due {
            clock-=due
            advance()
        }
        clock+=period
        if clapsLeft>0 {
            clapWait-=dt
            if clapWait<=0 {clapsLeft-=1;clapWait=0.0115;clap=snare}
        }
        if jointWait>0 {
            jointWait-=dt
            if jointWait<=0 {strike(1,jointForce)}
        }

        // Every envelope loses a small share of itself each sample.
        kick-=kick*dt*12;punch-=punch*dt*34;seam-=seam*dt*700
        snare-=snare*dt*21;head-=head*dt*30;clap-=clap*dt*130
        hat-=hat*dt*hatFall;grit-=grit*dt*70;ring-=ring*(ringFall*dt)
        duck-=duck*dt*8;pump+=(duck-pump)*dt*260
        subGate-=subGate*dt*0.22
        let lift:Float=subGate>subLevel ? 170:48
        subLevel+=(subGate-subLevel)*dt*lift
        subHz+=(subGoal-subHz)*dt*subGlide
        birdGate-=birdGate*dt*blend.fade
        birdLevel+=(birdGate-birdLevel)*dt*240
        birdHz+=(birdGoal-birdHz)*dt*140
        echoGate-=echoGate*dt*5.2
        echoLevel+=(echoGate-echoLevel)*dt*200
        echoPan+=(echoSide-echoPan)*dt*120

        // Eight oscillators in two registers. The sub's own second harmonic
        // takes the spare lane, which keeps the line audible on a laptop.
        let drop=punch*punch
        let kickHz:Float=50+135*drop,headHz:Float=176+64*head
        slowPhase+=V4(kickHz,headHz,subHz,0.533333)*dt
        slowPhase-=floor(slowPhase)
        let lilt:Float=1+0.006*shake*(1-birdGate)
        fastPhase+=V4(birdHz*lilt,echoHz,5.3,0)*dt
        fastPhase-=floor(fastPhase)
        let slow=Self.sine(slowPhase)
        let fast=Self.sine(V4(fastPhase.x,fastPhase.y,fastPhase.z,slowPhase.z*2))
        shake=fast.z

        kickTone=slow.x*kick*0.168
        headTone=slow.y*head*0.06
        let beater:Float=(white-warm)*kick*drop*drop*0.045
        let boom:Float=kickTone+beater+seam
        let crack:Float=(white-warm)*0.6+warm*0.85
        let snap:Float=crack*(snare*0.082+clap*0.062)+headTone
        air+=(white-air)*min(1,dt*26000)
        let hiss:Float=(white-air)*hat*0.078
        ringPhase+=ringHz*dt
        ringPhase-=floor(ringPhase)
        let chime:Float=dot(Self.sine(ringPhase),ring)*0.024
        let iron:Float=chime+grit*(white*0.018+warm*0.06)

        // Four electric piano notes. A tine at nine times the pitch puts
        // its first overtones at eight and ten, clear above the siren.
        let bloom:V4=V4(1100,820,640,520)*dt
        keyGate-=keyGate*dt*blend.damp
        keyLevel+=(V4(repeating:keyGate)-keyLevel)*bloom
        tine-=tine*dt*14
        glint+=(tine-glint)*dt*1600
        keyPhase+=keyHz*dt
        keyPhase-=floor(keyPhase)
        let body:V4=Self.sine(keyPhase)*(keyLevel*0.045)
        let bell:V4=Self.sine(keyPhase*9)*(0.09*glint)
        let piano:V4=Self.sine(keyPhase+body+bell)*keyLevel
        let room:Float=0.034*(1-0.2*pump)

        // The kick leans on the sub, and the sub floats back up after it.
        let deep:Float=slow.z*(1-0.26*slow.z*slow.z)+0.17*fast.w
        let sub:Float=deep*subLevel*(1-0.55*pump)*0.118
        let chord:Float=dot(piano,V4(repeating:1))*room
        let song:Float=fast.x*(1-0.2*fast.x*fast.x)*birdLevel*0.044
        let answer:Float=fast.y*echoLevel*0.044

        drumFaders+=(blend.drums-drumFaders)*(dt*20)
        tuneFaders+=(blend.tune-tuneFaders)*(dt*20)
        drums=V4(boom,snap,hiss,iron)*drumFaders
        tune=V4(sub,chord,song,answer)*tuneFaders
        let centre:Float=dot(drums,V4(repeating:1))+dot(tune,V4(repeating:1))
        let sway=slow.w
        var side:Float=dot(piano,V4(-0.6,0.22,-0.22,0.6))*room*tuneFaders.y
        side+=(tune.y*0.16+tune.z*0.24)*sway+tune.w*echoPan
        side+=drums.z*hatPan+drums.w*ringPan
        let near=Self.ceiling(centre-side),far=Self.ceiling(centre+side)
        return V2((near+far)*0.5,(far-near)*0.5)
    }

    // Straight through below 0.32, then a smooth bend that cannot pass 0.48.
    @inline(__always) private static func ceiling(_ x:Float)->Float {
        let size=abs(x)
        if size<=0.32 {return x}
        let over=size-0.32
        let held=0.32+over*0.16/(over+0.16)
        return x<0 ? -held:held
    }

    // A parabolic sine of a phase in turns, within 0.0012 of the real one.
    @inline(__always) private static func sine(_ turns:V4)->V4 {
        let x:V4=turns-floor(turns+V4(repeating:0.5))
        let arch:V4=x*(V4(repeating:8)-abs(x)*16)
        return arch*(V4(repeating:0.775)+abs(arch)*0.225)
    }

    @inline(__always) private static func digit(_ row:UInt64,_ step:Int)->Int {
        Int((row>>UInt64(60-4*step))&15)
    }

    // Everything below runs once a sixteenth, never once a sample.
    @inline(never) private mutating func advance() {
        step+=1
        if step>15 {
            step=0;bar=(bar+1)%Self.bars
            measure=Self.score(bar);blend=Self.desk(bar>>3)
        }
        let eighth=30/Self.tempo
        due=(step&1)==0 ? eighth*Self.swing:eighth*(1-Self.swing)
        playDrums()
        playTune()
    }

    private mutating func playDrums() {
        let boot=Self.digit(measure.kick,step)
        if boot>0 {
            seam+=kickTone;slowPhase.x=0
            kick=Float(boot)*(1/15);punch=1
            duck=max(duck,kick)
        }
        let hit=Self.digit(measure.snare,step)
        if hit>0 {
            seam+=headTone;slowPhase.y=0
            head=Float(hit)*(1/15);snare=max(snare,head)
            if hit>9 {clap=snare;clapWait=0.0105;clapsLeft=2}
        }
        let tick=Self.digit(measure.hat,step)
        if tick>0 {
            // Swap ears every beat, and start each bar on the other side.
            hat=Float(tick)*(1/15);hatFall=tick>11 ? 12:64
            hatPan=(((step>>2)+bar)&1)==0 ? -0.26:0.26
        }
        let metal=Self.digit(measure.metal,step)
        if metal>0 {
            let kind=(metal-1)/5,force=Float((metal-1)%5+1)*0.2
            strike(kind,force)
            // Two axles 2.22 m apart at 64 mph cross a joint 78 ms apart, a
            // sixteenth triplet at this tempo, so it rubs against the swing.
            if kind==1 {jointWait=0.078125;jointForce=force*0.7}
        }
    }

    // Every partial sits above the siren. The hubcap is tuned to F.
    private mutating func strike(_ kind:Int,_ force:Float) {
        switch kind {
        case 0:
            ringHz=V4(2113,3467,5231,7019);ringFall=V4(80,96,124,160)
        case 1:
            ringHz=V4(1283,1949,3109,4637);ringFall=V4(31,40,55,80)
        default:
            ringHz=V4(1396.913,2071.6,2982.4,4009.1);ringFall=V4(6.2,8.4,13,21)
        }
        ring=V4(1,0.78,0.6,0.42)*force
        grit=kind==1 ? force:force*0.5
        ringPan = -ringPan
    }

    private mutating func playTune() {
        let now=Self.harmony(bar*2+(step>>3)),next=Self.harmony(bar*2+2)
        switch Self.digit(measure.sub,step) {
        case 0:break
        case 1:playSub(now.root,150)
        case 2:playSub(now.root*1.498307,70)
        case 3:playSub(now.root*2,46)
        case 5:playSub(next.root*0.943874,60)
        case 6:playSub(next.root*1.059463,60)
        default:subGate=0
        }
        // Stabs on the last two sixteenths already have the next bar's chord.
        let stab=Self.digit(measure.keys,step)
        if stab>0 {
            let chord=step>13 ? next:now,force=Float(stab&7)*(1/7)
            keyHz=stab>7 ? chord.open:chord.closed
            keyGate=0.35+0.65*force
            tine=force*force*blend.shine
        }
        // The echo is played rather than delayed. A note comes back three
        // sixteenths later in the other ear, then writes itself down again
        // at half strength until there is nothing left of it.
        let back=trailForce.z
        var hz=trailHz.z,force:Float=0
        if back>0.05 {
            echoHz=hz;echoGate=back;echoSide = -echoSide
            force=back*0.46
        }
        let note=Self.digit(measure.bird,step)
        if note>0 {
            let scene=bar>>3
            hz=Self.pitch(note,scene==4 || scene==5)
            if birdLevel<0.04 {birdHz=hz*0.944}   // chirp up into a fresh note
            birdGoal=hz
            birdGate=(step&1)==0 ? 1:0.86
            force=birdGate*0.44
        }
        trailHz=V3(hz,trailHz.x,trailHz.y)
        trailForce=V3(force,trailForce.x,trailForce.y)
    }

    // Glide is the share of the gap closed per second. Lower is a longer slide.
    private mutating func playSub(_ hz:Float,_ glide:Float) {
        if subLevel<0.03 {subHz=hz}
        subGoal=hz;subGlide=glide;subGate=1
    }

    // Degrees of F minor, or of F major over the flyover. The digits for
    // F, G, B flat and C match, so the call sign is spelled one way in both.
    private static func pitch(_ degree:Int,_ major:Bool)->Float {
        switch degree {
        case 1:return major ? 1174.659:1244.508    // D, E flat
        case 2:return 1396.913                     // F
        case 3:return 1567.982                     // G
        case 4:return major ? 1760:1661.219        // A, A flat
        case 5:return 1864.655                     // B flat
        case 6:return 2093.005                     // C
        case 7:return major ? 2349.318:2217.461    // D, D flat
        case 8:return major ? 2637.020:2489.016    // E, E flat
        case 9:return 2793.826                     // F
        default:return 3135.963                    // G
        }
    }

    // Two chords to a bar and eight bars to a scene, as digits for harmony().
    private static func chart(_ scene:Int)->UInt64 {
        switch scene {
        case 0:return 0x0011_2277_0011_2273
        case 1:return 0x0011_2273_0044_1253
        case 2:return 0x0011_2273_0044_1255
        case 3:return 0x2266_4411_2233_0477
        case 4:return 0x8899_AABB_88CC_AD73
        case 5:return 0x88CC_AAEE_88CC_AD73
        case 6:return 0x00FF_00FF_2266_7733
        case 7:return 0x0011_2273_0044_1253
        case 8:return 0x0011_2273_0044_1255
        default:return 0x0011_2255_0011_5533
        }
    }

    // Counted in half bars from the top. No key goes over A flat 4, 415 Hz,
    // which leaves the siren its own space from 478 to 1052 Hz.
    private static func harmony(_ half:Int)->Voicing {
        let at=half%(bars*2)
        switch digit(chart(at>>4),at&15) {
        case 0:    // Fm9
            return Voicing(43.654,V4(207.652,261.626,311.127,391.995),V4(155.563,195.998,207.652,261.626))
        case 1:    // Dbmaj9
            return Voicing(69.296,V4(207.652,261.626,311.127,349.228),V4(174.614,207.652,261.626,311.127))
        case 2:    // Bbm9
            return Voicing(58.270,V4(207.652,261.626,277.183,349.228),V4(174.614,207.652,261.626,277.183))
        case 3:    // C7#5#9
            return Voicing(65.406,V4(164.814,233.082,311.127,415.305),V4(164.814,207.652,233.082,311.127))
        case 4:    // Abmaj9
            return Voicing(51.913,V4(233.082,261.626,311.127,391.995),V4(195.998,233.082,261.626,311.127))
        case 5:    // Gbmaj9#11
            return Voicing(46.249,V4(233.082,261.626,349.228,415.305),V4(174.614,207.652,233.082,261.626))
        case 6:    // Eb13sus
            return Voicing(77.782,V4(207.652,261.626,277.183,349.228),V4(174.614,233.082,277.183,311.127))
        case 7:    // C9sus
            return Voicing(65.406,V4(233.082,293.665,349.228,391.995),V4(174.614,195.998,233.082,293.665))
        case 8:    // Bbmaj9
            return Voicing(58.270,V4(220,261.626,293.665,349.228),V4(174.614,220,261.626,293.665))
        case 9:    // Am9
            return Voicing(55,V4(195.998,246.942,261.626,329.628),V4(164.814,195.998,246.942,261.626))
        case 10:   // Dm9
            return Voicing(73.416,V4(174.614,220,261.626,329.628),V4(164.814,220,261.626,293.665))
        case 11:   // G13
            return Voicing(48.999,V4(174.614,220,246.942,329.628),V4(174.614,220,246.942,293.665))
        case 12:   // A7#5#9
            return Voicing(55,V4(138.591,195.998,261.626,349.228),V4(138.591,174.614,195.998,261.626))
        case 13:   // Dbmaj9#11
            return Voicing(69.296,V4(207.652,261.626,349.228,391.995),V4(174.614,195.998,261.626,311.127))
        case 14:   // Gm9
            return Voicing(48.999,V4(220,233.082,293.665,349.228),V4(174.614,220,233.082,293.665))
        default:   // Gbmaj9#11 over an F pedal
            return Voicing(43.654,V4(233.082,261.626,349.228,415.305),V4(174.614,207.652,233.082,261.626))
        }
    }

    // Faders for kick, snare, hats, metal, then sub, keys, bird, echo.
    private static func desk(_ scene:Int)->Blend {
        switch scene {
        case 0:return Blend(V4(0.86,0.76,0.76,1.00),V4(0.86,0.94,1.00,1.00),0.70,3.6,4.2)
        case 1:return Blend(V4(1.00,1.00,1.00,0.90),V4(1.00,1.00,0.92,0.80),0.90,5.4,5.0)
        case 2:return Blend(V4(1.00,1.00,1.00,0.90),V4(1.00,0.92,1.00,0.80),0.95,5.6,5.0)
        case 3:return Blend(V4(1.00,1.00,1.04,0.92),V4(1.00,0.96,0.94,0.90),1.00,5.2,4.6)
        case 4:return Blend(V4(0.96,0.92,0.94,0.76),V4(0.92,1.00,0.94,1.00),0.80,2.5,3.8)
        case 5:return Blend(V4(1.00,0.96,0.98,0.80),V4(0.92,0.94,1.00,1.00),0.90,2.7,2.6)
        case 6:return Blend(V4(0.92,0.80,0.82,1.00),V4(0.92,1.06,1.04,1.20),0.66,1.9,3.6)
        case 7:return Blend(V4(1.00,1.00,1.06,0.94),V4(1.00,0.96,1.00,0.80),1.05,5.6,5.0)
        case 8:return Blend(V4(1.00,1.04,1.10,1.00),V4(1.00,0.96,1.06,0.90),1.15,5.2,4.8)
        default:return Blend(V4(0.92,0.86,0.86,1.00),V4(0.92,0.94,0.96,1.10),0.78,3.4,4.2)
        }
    }

    private static func score(_ bar:Int)->Measure {
        let line=bar&7
        switch bar>>3 {
        case 0:return slipRoad(line)
        case 1:return openRoad(line)
        case 2:return outsideLane(line)
        case 3:return climbingLane(line)
        case 4:return flyover(line)
        case 5:return upperDeck(line)
        case 6:return weighbridge(line)
        case 7:return rejoin(line)
        case 8:return fullBeam(line)
        default:return hardShoulder(line)
        }
    }

    // One, oh, five, point, eight.
    private static func callSign(_ m:inout Measure) {
        m.bird=0x2000_0060_0000_9000
        m.metal=0x0002_0000_0900_0000
    }

    // The tune. Bars one and three rhyme, bar seven walks back down.
    private static func refrain(_ line:Int)->UInt64 {
        switch line {
        case 0,4:return 0x0006_0080_0605_0040
        case 1:return 0x0002_0040_0005_0060
        case 2:return 0x0006_0070_0605_0030
        case 3:return 0x0005_0000_0040_0030
        case 5:return 0x0008_0060_0005_0060
        case 6:return 0x0009_0080_0706_0040
        default:return 0x0005_0040_0050_0060
        }
    }

    // The bed for the A sections. No kick on three, a skip after it, and the
    // sub steps out of the way of both snares.
    private static func twoStep(_ line:Int)->Measure {
        var m=Measure()
        m.hat=line==0 ? 0xF0A4_30A6_30A4_30D5:0x30A4_30A6_30A4_30D5
        if (line&1)==0 {
            m.kick=0xF000_0000_00D0_0000
            m.snare=0x0000_F000_0000_F002
            m.metal=line==0 ? 0xC000_0007_0000_0000:0x0000_0007_0000_0000
            m.sub=0x1000_F002_0010_F300
            m.keys=(line&3)==0 ? 0xF00C_0050_00D0_00E0:0x00D0_0500_C005_00E0
        } else {
            m.kick=0xF000_0080_00D0_0000
            m.snare=line==7 ? 0x0000_F002_0004_F068:0x0000_F003_0200_F003
            m.metal=line==3 ? 0x0020_0000_0020_00C0:0x0020_0000_0020_0008
            m.sub=0x1000_F010_0013_F050
            m.keys=0x000D_0060_0B05_00E0
        }
        return m
    }

    // The bed for the B section. Every other bar the second snare comes a
    // sixteenth early, and the loose plates keep time like a ride cymbal.
    private static func broken(_ line:Int)->Measure {
        var m=Measure()
        m.hat=line==0 ? 0xF070_0070_0070_00C0:0x0070_0070_0070_00C0
        if (line&1)==0 {
            m.kick=0xF000_0090_0000_0080
            m.snare=0x0000_F000_000E_0002
            m.metal=0x3002_3002_3002_3007
            m.sub=0x1000_0020_0003_0060
            m.keys=line==0 ? 0xF000_0000_000B_00F0:0x0000_00D0_000B_00F0
        } else {
            m.kick=0xF007_0000_00C0_0000
            m.snare=0x0000_F002_0000_F030
            m.metal=0x3002_3002_3002_30B2
            m.sub=0x1000_F001_0030_0050
            m.keys=0x000C_0000_00D0_00F0
        }
        return m
    }

    // 0:00  Slip road. Keys and rails, the call sign, then the beat joins.
    private static func slipRoad(_ line:Int)->Measure {
        var m=Measure()
        m.kick=0xF000_0000_00B0_0000
        m.snare=0x0000_C000_0000_D002
        m.hat=0x2072_2074_2072_2075
        m.metal=0x0000_0007_0000_0000
        m.sub=0x1000_F002_0010_F000
        switch line {
        case 0:
            m.kick=0xF000_0000_0000_0000
            m.snare=0
            m.hat=0x0050_0070_0050_0070
            m.metal=0x7000_0000_0070_0000
            m.sub=0x1000_0000_0000_F000
            m.keys=0xB000_0000_0000_00C0
        case 1:
            callSign(&m)
            m.kick=0
            m.snare=0
            m.hat=0x0050_0070_0050_0070
            m.sub=0x1000_0000_0000_F000
            m.keys=0x0003_0000_0000_00C0
        case 2:
            m.snare=0x0000_3000_0000_4000
            m.keys=0x000B_0030_0000_00C0
        case 3:
            m.snare=0x0000_3000_0000_4000
            m.metal=0x0000_0000_0020_0008
            m.sub=0x1000_F000_0010_F050
            m.keys=0x000B_0030_0004_00D0
            m.bird=0x0000_0000_0000_5640
        case 4:
            m.keys=0xB00B_0040_00C0_00D0
        case 5:
            m.metal=0x0020_0000_0000_0008
            m.sub=0x1000_F000_0010_F050
            m.keys=0x000C_0040_0B04_00D0
        case 6:
            m.keys=0x00C0_0400_B004_00D0
        default:
            m.kick=0xF000_0000_0000_0000
            m.snare=0x0000_C000_0040_6078
            m.hat=0x2072_2074_3050_7090
            m.metal=0x0000_0000_0020_00D0
            m.sub=0x1000_F000_0000_F050
            m.keys=0x000C_0050_0D05_00F0
            m.bird=0x0000_0000_0000_5680
        }
        return m
    }

    // 0:15  Open road. The full groove, with the keys carrying the riff.
    private static func openRoad(_ line:Int)->Measure {
        var m=twoStep(line)
        if line==7 {m.bird=0x0000_0000_0000_5640}
        return m
    }

    // 0:30  Outside lane. The tune, signed off with the frequency.
    private static func outsideLane(_ line:Int)->Measure {
        var m=twoStep(line)
        m.bird=refrain(line)
        if (line&3)==2 {m.sub=0x1000_F032_0010_F300}
        if line==7 {callSign(&m)}
        return m
    }

    // 0:45  Climbing lane. New changes, octaves in the sub, answers above.
    private static func climbingLane(_ line:Int)->Measure {
        var m=twoStep(line)
        let odd=(line&1)==1
        m.hat=0x52A4_52A6_52A4_52D6
        m.sub=odd ? 0x1000_F003_0010_F350:0x1000_F003_0010_F030
        m.keys=odd ? 0x000D_0060_0B05_00E0:0x00C0_0500_D005_00E0
        switch line {
        case 1:m.bird=0x0000_0000_5006_0080
        case 3:m.bird=0x0000_0000_4005_0060
        case 4:m.bird=0x0007_0060_0000_0000
        case 5:m.bird=0x0008_0070_0060_0040
        case 6:m.bird=0x0006_0080_0908_0060
        case 7:
            m.snare=0x0000_F000_4056_F89A
            m.hat=0x3040_5060_7080_90C0
            m.metal=0x0000_0000_0000_0009
            m.sub=0x1000_F003_0010_F050
            m.keys=0x000D_0060_D0B0_D0F0
            m.bird=0x0002_0030_0500_6090
        default:break
        }
        return m
    }

    // 1:00  Flyover. The B section, up in the major with the beat broken.
    private static func flyover(_ line:Int)->Measure {
        var m=broken(line)
        if line==4 {
            callSign(&m)
            m.metal=0x3002_3002_3902_3007
        } else if line==7 {
            m.snare=0x0000_F002_0040_F057
            m.bird=0x0000_0000_0000_6870
        }
        return m
    }

    // 1:15  Upper deck. A longer, straighter tune over the same beat.
    private static func upperDeck(_ line:Int)->Measure {
        var m=broken(line)
        m.hat=0x0072_0073_0072_00C3
        switch line {
        case 0:m.bird=0x0070_0060_4000_0060
        case 1:m.bird=0x0000_0020_3000_0040
        case 2:m.bird=0x0080_0070_6000_0070
        case 3:m.bird=0x0000_0050_4000_0090
        case 4:m.bird=0x0090_0070_4000_0060
        case 5:m.bird=0x0000_0020_3000_0040
        case 6:m.bird=0x0090_0080_6003_0070
        default:
            m.snare=0x0000_F002_0000_C000
            m.metal=0x3002_3002_0000_0008
            m.bird=0x0000_0060_8000_6000
        }
        return m
    }

    // 1:30  Weighbridge. An F pedal, the call sign both ways up, then a
    // climb of four bars that stops half a beat short.
    private static func weighbridge(_ line:Int)->Measure {
        var m=Measure()
        switch line {
        case 0:
            callSign(&m)
            m.kick=0xF000_0000_0000_0000
            m.metal=0xD002_0000_0900_0000
            m.sub=0x1000_0000_0000_0000
            m.keys=0xB000_00A0_0000_00B0
        case 1:
            m.metal=0x7000_0000_0070_0000
            m.sub=0x1000_0000_0000_0000
            m.keys=0x0002_0000_0A00_00B0
        case 2:
            callSign(&m)
            m.bird=0x9000_0060_0000_2000
            m.hat=0x0030_0040_0030_0050
            m.sub=0x1000_0000_0000_0000
            m.keys=0x0000_00B0_0002_00B0
        case 3:
            m.snare=0x0000_0000_0000_3000
            m.hat=0x0030_0040_0030_0050
            m.metal=0x7000_0000_0070_0007
            m.sub=0x1000_0000_0000_F000
            m.keys=0x0003_0000_0B00_00C0
        case 4:
            m.kick=0xD000_0000_0000_0000
            m.snare=0x0000_7000_0000_8000
            m.hat=0x0060_0070_0060_0080
            m.metal=0x0000_0007_0000_0200
            m.sub=0x1000_0000_0F10_0000
            m.keys=0x0003_00B0_0000_00C0
            m.bird=0x0006_0070_0000_0000
        case 5:
            m.kick=0xD000_0000_00A0_0000
            m.snare=0x0000_7000_0000_8000
            m.hat=0x0060_0070_0060_0080
            m.metal=0x0000_0007_0020_0200
            m.sub=0x1000_0000_0F10_0060
            m.keys=0x0004_00C0_0004_00D0
            m.bird=0x0006_0080_0000_0000
        case 6:
            m.kick=0xD000_B000_D000_B000
            m.snare=0x0000_9000_0050_9060
            m.hat=0x4070_4080_4090_40A0
            m.metal=0x0020_0007_0020_0208
            m.sub=0x1000_F000_1000_F000
            m.keys=0x00C0_0400_C005_00D0
            m.bird=0x0006_0090_0000_0000
        default:
            m.kick=0xD000_B000_D000_0000
            m.snare=0x3040_5060_7080_9A00
            m.hat=0x5162_7384_95A6_C000
            m.metal=0x0000_0007_0000_0000
            m.sub=0x1000_F000_3000_F050
            m.keys=0xD004_00D0_0500_00F0
            m.bird=0x0008_0070_0060_0030
        }
        return m
    }

    // 1:45  Rejoin. The tune and the two-step come back at full strength.
    private static func rejoin(_ line:Int)->Measure {
        var m=twoStep(line)
        m.bird=refrain(line)
        m.hat=line==0 ? 0xF2A4_52A6_52A4_52D6:0x52A4_52A6_52A4_52D6
        if (line&1)==0 {m.sub=0x1000_F032_0010_F300}
        if line==0 {m.metal=0xE000_0007_0020_0200}
        return m
    }

    // 2:00  Full beam. The tune reaches higher and folds the call sign into
    // its own rhythm, then sings it plain.
    private static func fullBeam(_ line:Int)->Measure {
        var m=twoStep(line)
        m.hat=0x52A4_62A6_52A4_63D6
        if (line&1)==0 {
            m.metal=line==0 ? 0xE020_0007_0020_0200:0x0020_0007_0020_0200
            m.sub=0x1000_F032_0010_F300
            m.keys=(line&3)==0 ? 0xF00C_0050_0BD0_03E0:0x00D0_0500_C005_03E0
        } else {
            m.metal=0x0020_0200_0020_0308
            m.sub=0x1000_F010_0013_F350
            m.keys=0x000D_0360_0B05_00E0
        }
        switch line {
        case 0:m.bird=0x0006_0080_0908_0060
        case 1:m.bird=0x0004_0060_0008_0070
        case 2:m.bird=0x0007_0060_0705_0030
        case 3:m.bird=0x0005_0060_0040_0030
        case 4:m.bird=0x2006_0090_0608_0060
        case 5:m.bird=0x0008_0060_0005_0060
        case 6:m.bird=0x0009_0080_0706_0040
        default:callSign(&m)
        }
        return m
    }

    // 2:15  Hard shoulder. Lights off a layer at a time, back to the top.
    private static func hardShoulder(_ line:Int)->Measure {
        var m=twoStep(line)
        let odd=(line&1)==1
        m.hat=0x30A4_30A6_30A4_30C5
        m.sub=odd ? 0x1000_F010_0010_F050:0x1000_F002_0010_F000
        if line>3 {
            m.kick=0xF000_0000_00B0_0000
            m.snare=0x0000_B000_0000_B000
            m.hat=0x2072_2074_2072_2075
            m.metal=0x0000_0007_0000_0000
        }
        switch line {
        case 0,4:
            m.keys=0xE00C_0040_00C0_00D0
        case 1:
            m.keys=0x000C_0050_0004_00D0
            m.bird=0x0000_0000_4005_0060
        case 2:
            m.keys=0x00C0_0400_B004_00D0
        case 3:
            callSign(&m)
            m.keys=0x000C_0050_0004_00D0
        case 5:
            m.keys=0x000C_0050_0004_00D0
            m.bird=0x0000_0000_0000_5640
        case 6:
            m.kick=0xF000_0000_0000_0000
            m.snare=0x0000_5000_0000_4000
            m.hat=0x0050_0070_0050_0070
            m.metal=0x7000_0000_0070_0000
            m.sub=0x1000_0000_0000_F000
            m.keys=0xB000_0000_0A00_00C0
        default:
            m.kick=0
            m.snare=0x0000_0000_0000_3000
            m.hat=0x0050_0070_0050_0070
            m.metal=0x7000_0000_0070_0007
            m.sub=0x1000_0000_0000_F050
            m.keys=0x0003_0000_0B00_00C0
        }
        return m
    }
}
