import Foundation
import simd

// Slipway 98.5, live from the Platers' Hall on the banks of the Clyde.
// "Just the Wan" by Senga Quinn and the Aye Rights, an original dancehall
// funk and post-punk gig in A dorian with a ceilidh in the middle of it.
// Ninety-six bars at 118 bpm, eight bars to a scene, 195 seconds a loop.
//
// The joke is the hook. The fiddles say "jist the WAN" and the horn never
// believes them. It says "aye, right" on the same two notes all night, sour
// in A minor, and then the coda turns to C and they are the sweetest notes
// in the room.
//
// channels is the desk: 1 bass, 2 guitar, 4 fiddles and horn. The kit, the
// feet and the hall are not on it, so they always play. Take all three out
// in the last scene and the hall carries on singing without the band.
//
// sample() returns centre and side like Breakers, so left is x-y and right
// is x+y. The score is code and the state is a fixed block of numbers,
// reverb included. Nothing here allocates or locks. CLYDE-NOTES.md has the
// chart, the words, the levels and a way to check all of it.
struct Clyde {
    static var tempo:Double {118}
    static var bars:Int {96}
    private static var length:Double {Double(bars*4)}
    // How late every second sixteenth sits, in beats.
    private static var lean:Double {0.018}

    private typealias V4=SIMD4<Float>
    private typealias V8=SIMD8<Float>
    private typealias V16=SIMD16<Float>
    private typealias V64=SIMD64<Float>

    // One bar. Every hex digit is a sixteenth, read from the left, and a
    // zero leaves whatever is sounding alone.
    //   kick, snare, hat   Loudness. Hats from C up are open.
    //   kit      1-3 sticks, 4-6 cowbell, 7-9 high tom, A-C low tom,
    //            D-E tambourine, F crash
    //   feet     1-4 stomp, 5-8 clap, 9 three even stomps across the bar,
    //            A the same with a clap on top, B-F stomp and clap
    //   bass     1 root, 2 second, 3 the chord's third, 4 fourth, 5 fifth,
    //            6 sixth, 7 flat seventh, 8 octave, 9 ninth, A tenth, B or C
    //            a semitone under or over the next bar's root, D low fifth,
    //            E low flat seventh, F stop
    //   chop     1-3 muted, 4-6 up, 7-9 down, A-B held, C-D left to ring,
    //            E palm-muted low pair, F choke
    //   line     Single guitar notes, the horn's scale an octave down
    //   fiddle, second, third   Steps up from E4, the third an octave lower
    //   horn, hall              Steps up from A3
    //   lips     1 aye, 2 right, 3 scoop, 4 fall, 5 growl, 6 soft, 7 wah
    //   words    1 jist, 2 the, 3 wan, 4 aye, 5 right, 6 hey, 7 two,
    //            8 three, 9 fower, A oh
    private struct Measure {
        var kick:UInt64=0,snare:UInt64=0,hat:UInt64=0,kit:UInt64=0,feet:UInt64=0
        var bass:UInt64=0,chop:UInt64=0,line:UInt64=0
        var fiddle:UInt64=0,second:UInt64=0,third:UInt64=0
        var horn:UInt64=0,lips:UInt64=0,hall:UInt64=0,words:UInt64=0
    }
    private struct Chord {
        let root:Float,third:Float,open:Float,low:V4,high:V2
        init(_ root:Float,_ third:Float,_ open:Float,_ low:V4,_ high:V2) {
            self.root=root;self.third=third;self.open=open
            self.low=low;self.high=high
        }
    }
    // The desk for one scene: bass, guitar, fiddles, horn, then the guitar's
    // drive, the open fiddle string, how fast a fiddle slides and the roof.
    private struct Blend {
        let mix:V4,bite:Float,drone:Float,slip:Float,roof:Float
        init(_ mix:V4,_ bite:Float,_ drone:Float,_ slip:Float,_ roof:Float) {
            self.mix=mix;self.bite=bite;self.drone=drone
            self.slip=slip;self.roof=roof
        }
    }

    // Sixteen partials of one string, each a point going round a circle.
    // Pitch lives in turn and decay in keep, so a hand can come down on a
    // string without upsetting its phase.
    private struct Wire {
        var swing=V16.zero,rush=V16.zero,turn=V16.zero,keep=V16.zero

        @inline(__always) mutating func move()->V16 {
            swing+=turn*rush
            rush-=turn*swing
            swing*=keep
            rush*=keep
            return swing
        }
        // Picks the string at a share of its length. Hands back what it was
        // still playing, so the caller can let that go gently.
        mutating func pick(_ hz:Float,_ first:Int,_ dt:Float,_ force:Float,
                           _ spot:Float,_ hold:Float,_ dull:Float)->Float {
            let left=Clyde.total(swing)
            swing=V16.zero
            for i in 0..<16 {
                let n=Float(first+i)
                let f:Float=hz*n*(1+0.00005*n*n)
                let spin:Float=f*dt
                if spin>0.42 {
                    rush[i]=0;turn[i]=0;keep[i]=0
                    continue
                }
                let x:Float=f/dull
                let shape:Float=sin(Float.pi*spot*n)
                rush[i]=force*shape/(n*(1+0.5*x*x))
                turn[i]=2*sin(Float.pi*spin)
                keep[i]=exp(-dt*(1+1.5*x*x)/hold)
            }
            return left
        }
        // Rings one lane of a rack of percussion, on top of what is there.
        mutating func ring(_ i:Int,_ hz:Float,_ dt:Float,_ force:Float,_ fall:Float) {
            turn[i]=2*sin(Float.pi*min(hz*dt,0.42))
            keep[i]=exp(-dt*fall)
            rush[i]+=force
        }
        mutating func damp(_ share:Float) {keep*=share}
    }

    // Three numbers for each of four state variable filters.
    private struct Coils {
        var a=V4.zero,b=V4.zero,c=V4.zero
        init() {}
        init(_ hz:V4,_ loose:V4,_ dt:Float) {
            let x:V4=hz*(Float.pi*dt)
            let g:V4=x*(V4(repeating:1)+x*x*0.34)
            a=V4(repeating:1)/(V4(repeating:1)+g*(g+loose))
            b=g*a
            c=g*b
        }
    }

    // 4096 floats held inside the struct, for the roof. No heap.
    private struct Bay {var a=V64.zero,b=V64.zero,c=V64.zero,d=V64.zero}
    private struct Row {var a=Bay(),b=Bay(),c=Bay(),d=Bay()}
    private struct Loft {var a=Row(),b=Row(),c=Row(),d=Row()}

    // Where the song is, in quarter beats from the top.
    private(set) var beat:Double=0
    // Kit and hall, bass, guitar, lead after the desk, for meters and tests.
    private(set) var stems=SIMD4<Float>.zero
    private var step=0,due:Double=0,bar=0,mode=0,tick=0
    private var measure=Measure(),blend=Clyde.desk(0)
    private var pace:Float=0,span:Float=0,beatStep:Double=0
    private var seed:UInt32=0x1d872b41
    private var faders=V4(repeating:1),wanted=V4(repeating:1)
    private var level=Clyde.desk(0).mix,bite:Float=1,roof:Float=1
    private var drift=V2.zero

    // Kit. hits is kick, punch, snare, head. puffs is hat, crash, jingle, clap.
    private var hits=V4.zero,puffs=V4.zero,puffFall=V4(70,2.6,34,90)
    private var drumPhase=V4.zero,duck:Float=0,pump:Float=0
    private var thud:Float=0,stamp:Float=0
    private var kickTone:Float=0,headTone:Float=0,seam:Float=0
    private var air:Float=0,slapTop:Float=0,slapLow:Float=0
    private var hatPan:Float=0.24,slapPan:Float=0.3
    private var rack=Wire()
    private var clapsLeft=0,clapWait:Float=0,clapForce:Float=0
    private var feetLeft=0,feetWait:Float=0,feetForce:Float=0
    private var trio=0,trioDue:Double=0,trioClap=false

    // Bass and guitar.
    private var bassLow=Wire(),bassHigh=Wire(),bassSeam:Float=0
    private var bassDeep:Float=0,bassTone:Float=0
    private var strings=(Wire(),Wire(),Wire(),Wire(),Wire(),Wire())
    private var strumLeft=0,strumAt=0,strumBy=1,strumWait:Float=0,strumGap:Float=0
    private var strumForce:Float=0,strumHold:Float=1,strumDull:Float=2600
    private var shape=Clyde.harmony(0),chopLeft:Float=0,chopSeam:Float=0
    private var cabA:Float=0,cabB:Float=0,cabLow:Float=0,cab=V4.zero

    // Fiddle one, fiddle two, the big fiddle and an open string.
    private var bowPhase=V4(0,0.37,0.71,0.13),bowStep=V4(repeating:0.01)
    private var bowSlope=V4(repeating:100),bowHz=V4(repeating:440)
    private var bowGoal=V4(repeating:440),bow=V4.zero,bowAim=V4.zero
    private var bowRate=V4(repeating:0.001),nick=V4.zero,nickSoft=V4.zero
    private var bowAge=V4.zero,bowSway=V4(0,0.4,0.7,0.2)
    private var bowWait=V4(repeating:-1),bowNext=V4.zero
    private var wood=Coils(),woodA=V8.zero,woodB=V8.zero,silk=V2.zero

    // The horn.
    private var hornPhase:Float=0,hornStep:Float=0,hornHz:Float=391.995
    private var hornGoal:Float=391.995,hornGlide:Float=60,hornGate:Float=0
    private var hornLevel:Float=0,hornAge:Float=0,hornSway:Float=0
    private var hornSoft:Float=0,hornGrowl:Float=0,growlPhase:Float=0
    private var hornRough:Float=1,hornPush:Float=2,hornFall:Float=0
    private var tongue:Float=0,tongueSoft:Float=0
    private var mouth=Clyde.vowel(9),mouthTo=Clyde.vowel(9),mouthThen=Clyde.vowel(9)
    private var mouthWait:Float=0,brass=Coils(),brassA=V4.zero,brassB=V4.zero

    // The hall: two low voices and two high ones, and everybody's chatter.
    private var hallPhase=V4(0.1,0.6,0.3,0.8),hallStep=V4.zero
    private var hallSlope=V4(repeating:100),hallHz:Float=220,hallGoal:Float=220
    private var hallGate:Float=0,hallLevel:Float=0,hallStop:Float=0
    private var hallSway=V4(0,0.3,0.6,0.8)
    private var lips=Clyde.vowel(8),lipsTo=Clyde.vowel(8),lipsThen=Clyde.vowel(8)
    private var lipsWait:Float=0,throat=Coils(),throatA=V8.zero,throatB=V8.zero
    private var roar:Float=0,roarTo:Float=0.4
    private var babble=V8(repeating:0.3),babbleTo=V8(repeating:0.3),babbleWait:Float=0

    // The roof.
    private var loft=Loft(),loftAt=0,taps=SIMD8<Int32>(repeating:300)
    private var roofDull=V8.zero,roofIn=V2.zero,roofOut=V2.zero,roofSlide=V2.zero
    private var roofTick=0,roofSkip=2

    init() {}
    // Start from another bar, counted from zero, to audition one scene.
    init(bar first:Int) {
        let from=(first%Self.bars+Self.bars)%Self.bars
        step=from*16;beat=Double(from*4);due=beat
    }

    /// Start at an exact transport position with the selected desk mask.
    /// Already-sounding notes and room tails are silent after a seek.
    init(beat first:Double, channels:Int) {
        let wrapped=first.isFinite ? first.truncatingRemainder(dividingBy:Self.length):0
        beat=wrapped<0 ? wrapped+Self.length:wrapped
        if beat>=Self.length {beat=0}
        step=Int(beat*4)
        bar=step>>4
        mode=Self.mode(bar);measure=Self.score(bar);blend=Self.desk(bar>>3)
        level=blend.mix;bite=blend.bite;roof=blend.roof;roarTo=Self.crowd(bar)
        due=Double(step)*0.25+((step&1)==0 ? 0:Self.lean)
        if due<beat {
            step+=1
            due=step<Self.bars*16 ? Double(step)*0.25+((step&1)==0 ? 0:Self.lean):Double.infinity
        }
        let mask=V4((channels&1)==0 ? 0:1,(channels&2)==0 ? 0:1,(channels&4)==0 ? 0:1,1)
        faders=mask;wanted=mask
    }

    mutating func sample(_ dt:Float,_ noise:Float,_ mid:Float,_ channels:Int)->V2 {
        // These limits keep every filter below stable whatever comes in.
        let dt=min(max(dt,0.000005),0.000125)
        let white=min(max(noise,-1),1),warm=min(max(mid,-1),1)
        if dt != pace {fit(dt)}
        if beat>=due {play()}
        if tick==0 {tend(channels)}
        tick=(tick+1)&15
        beat+=beatStep
        if beat>=Self.length {beat-=Self.length;step=0;due=0}
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let dust:Float=Float(Int32(bitPattern:seed))*4.656613e-10

        // Kit. Every envelope loses a small share of itself each sample.
        hits-=hits*(V4(11.5,36,17,27)*dt)
        puffs-=puffs*(puffFall*dt)
        stamp-=stamp*dt*17;thud+=(stamp-thud)*dt*420;seam-=seam*dt*700
        duck-=duck*dt*8;pump+=(duck-pump)*dt*260
        let drop:Float=hits.y*hits.y
        let kickHz:Float=47+108*drop,headHz:Float=186+38*hits.w
        let bootHz:Float=58+46*thud
        drumPhase+=V4(kickHz,headHz,333,bootHz)*dt
        drumPhase-=floor(drumPhase)
        let skin:V4=Self.sine(drumPhase)
        kickTone=skin.x*(1.08-0.2*skin.x*skin.x)*hits.x*0.15
        headTone=(skin.y*0.6+skin.z*0.4)*hits.w*0.06
        let beater:Float=(white-warm)*hits.x*drop*drop*0.04
        let crack:Float=(white-warm)*0.6+warm*0.85
        let snap:Float=crack*hits.z*0.08+headTone
        air+=(white-air)*min(1,dt*26000)
        let wash:Float=puffs.y*(0.35+0.65*puffs.y)
        let brush:Float=puffs.x*0.054+wash*0.046+puffs.z*0.036
        let hiss:Float=(white-air)*brush
        slapTop+=(dust-slapTop)*min(1,dt*15000)
        slapLow+=(slapTop-slapLow)*min(1,dt*4600)
        let slap:Float=(slapTop-slapLow)*puffs.w*0.2
        let bits:V16=rack.move()
        let tin:Float=Self.total(bits.lowHalf),oak:Float=Self.total(bits.highHalf)
        let boots:Float=skin.w*thud*0.08+oak
        let kit:Float=kickTone+seam+beater+snap+hiss+slap+tin+boots
        let kitSide:Float=hiss*hatPan+slap*slapPan+tin*0.2-oak*0.08

        // Bass. Clean underneath, and an amp that has seen some nights.
        bassSeam-=bassSeam*dt*420
        let gut:V16=bassLow.move()+bassHigh.move()
        let pluck:Float=Self.total(gut)+bassSeam
        bassDeep+=(pluck-bassDeep)*min(1,dt*1500)
        let warmed:Float=pluck*1.9
        let dirt:Float=warmed/(1+abs(warmed))
        bassTone+=(dirt-bassTone)*min(1,dt*17000)
        let thick:Float=bassDeep*0.5+bassTone*0.66
        let lows:Float=thick*(1-0.28*pump)*0.085

        // Guitar. Six strings, one small amp and its cabinet.
        chopSeam-=chopSeam*dt*600
        let pairA:V16=strings.0.move()+strings.1.move()
        let pairB:V16=strings.2.move()+strings.3.move()
        let pairC:V16=strings.4.move()+strings.5.move()
        let wires:V16=pairA+pairB+pairC
        let hot:Float=(Self.total(wires)+chopSeam)*bite
        let amp:Float=hot/(1+abs(hot))
        let c3:Float=amp-cabB
        let c1:Float=cab.x*cabA+cab.y*c3
        let c2:Float=cabB+cab.y*cabA+cab.z*c3
        cabA=2*c1-cabA;cabB=2*c2-cabB
        let speaker:Float=c2+c1*0.4
        cabLow+=(speaker-cabLow)*dt*800
        let chop:Float=(speaker-cabLow)*0.11

        // Fiddles. Saws under the bow, then four resonances of the box.
        bowPhase+=bowStep
        bowPhase-=floor(bowPhase)
        bow+=(bowAim-bow)*bowRate
        nick-=nick*(dt*75)
        nickSoft+=(nick-nickSoft)*(dt*950)
        let stroke:V4=bow*(V4(repeating:1)-nickSoft*0.6)
        let saw:V4=Self.saws(bowPhase,bowSlope)*stroke
        let rosin:Float=dust*dot(nickSoft*bow,V4(0.5,0.4,0.4,0))
        let bowMid:Float=dot(saw,V4(1,0.84,0.9,0.42))+rosin
        let bowSide:Float=dot(saw,V4(-0.34,0.4,0.06,0.02))
        let feed=V8(lowHalf:V4(repeating:bowMid),highHalf:V4(repeating:bowSide))
        let woodC=V8(lowHalf:wood.a,highHalf:wood.a)
        let woodD=V8(lowHalf:wood.b,highHalf:wood.b)
        let woodE=V8(lowHalf:wood.c,highHalf:wood.c)
        let w3:V8=feed-woodB
        let w1:V8=woodA*woodC+w3*woodD
        let w2:V8=woodB+woodA*woodD+w3*woodE
        woodA=w1*2-woodA;woodB=w2*2-woodB
        silk+=(V2(bowMid,bowSide)-silk)*min(1,dt*21000)
        let box=V4(0.42,0.5,0.62,0.5)
        let reel:Float=(dot(w1.lowHalf,box)+silk.x*0.34)*0.036
        let reelSide:Float=(dot(w1.highHalf,box)+silk.y*0.34)*0.036

        // Horn. A bent sine for the reed, breath in time with it, and a
        // mouth in front that can nearly talk.
        hornPhase+=hornStep
        hornPhase-=floor(hornPhase)
        hornLevel+=(hornGate-hornLevel)*(dt*(hornGate>hornLevel ? 75:26))
        let reed:Float=Self.sine(hornPhase)
        let bent:Float=reed*hornPush+0.6
        let cane:Float=bent/(1+abs(bent))-0.2
        let gap:Float=max(reed,0),windy:Float=0.12+0.4*hornSoft
        let gust:Float=dust*(0.25+0.75*gap)*windy
        let blown:Float=(cane*(1-0.4*hornSoft)+gust)*hornLevel*hornRough
        let h3:V4=V4(repeating:blown)-brassB
        let h1:V4=brassA*brass.a+h3*brass.b
        let h2:V4=brassB+brassA*brass.b+h3*brass.c
        brassA=h1*2-brassA;brassB=h2*2-brassB
        let horn:Float=(dot(h1,V4(0.44,0.4,0.26,0.14))+blown*0.2)*0.062

        // The hall sings through the same kind of mouth, and mutters.
        hallPhase+=hallStep
        hallPhase-=floor(hallPhase)
        hallLevel+=(hallGate-hallLevel)*(dt*(hallGate>hallLevel ? 48:20))
        let chests:V4=Self.saws(hallPhase,hallSlope)*hallLevel
        let sung:Float=dot(chests,V4(0.34,0.3,0.3,0.26))+dust*hallLevel*0.16
        let sungSide:Float=dot(chests,V4(-0.24,0.24,0.26,-0.26))
        let talkA=V4(repeating:dust*roar),talkB=V4(repeating:white*roar)
        let voices=V8(lowHalf:V4(repeating:sung),highHalf:V4(repeating:sungSide))
        let crowd:V8=babble*V8(lowHalf:talkA,highHalf:talkB)+voices
        let thrA=V8(lowHalf:throat.a,highHalf:throat.a)
        let thrB=V8(lowHalf:throat.b,highHalf:throat.b)
        let thrC=V8(lowHalf:throat.c,highHalf:throat.c)
        let t3:V8=crowd-throatB
        let t1:V8=throatA*thrA+t3*thrB
        let t2:V8=throatB+throatA*thrB+t3*thrC
        throatA=t1*2-throatA;throatB=t2*2-throatB
        let words=V4(0.3,0.26,0.15,0.07)
        let hall:Float=dot(t1.lowHalf,words)*0.2
        let hallSide:Float=dot(t1.highHalf,words)*0.2

        // The desk. The kit and the hall are not on it.
        faders+=(wanted-faders)*(dt*110)
        let desk:V4=level*V4(faders.x,faders.y,faders.z,faders.z)
        let bassOut:Float=lows*desk.x,chopOut:Float=chop*desk.y
        let lead:Float=reel*desk.z+horn*desk.w
        let leadSide:Float=reelSide*desk.z+horn*desk.w*0.14
        stems=SIMD4<Float>(kit+hall,bassOut,chopOut,lead)

        let dry:Float=kit*0.24+bassOut*0.05+chopOut*0.34
        let sent:Float=(dry+lead*0.5+hall*0.7)*roof
        let sentSide:Float=(leadSide*0.6+hallSide*0.7-chopOut*0.2)*roof
        roofIn+=V2(sent,sentSide)
        roofTick+=1
        if roofTick>=roofSkip {roofTick=0;echo()}
        roofOut+=roofSlide

        let centre:Float=kit+hall+bassOut+chopOut+lead+roofOut.x
        let side:Float=kitSide+hallSide-chopOut*0.4+leadSide+roofOut.y
        let whole=V2(centre,side)
        drift+=(whole-drift)*(dt*107)
        let clean:V2=whole-drift
        let near=Self.ceiling(clean.x-clean.y),far=Self.ceiling(clean.x+clean.y)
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
    @inline(__always) private static func sine(_ turns:Float)->Float {
        let x:Float=turns-floor(turns+0.5)
        let arch:Float=x*(8-abs(x)*16)
        return arch*(0.775+abs(arch)*0.225)
    }

    // Four saws with the corners taken off, so nothing whistles up top.
    // slope is one over the phase step.
    @inline(__always) private static func saws(_ at:V4,_ slope:V4)->V4 {
        let one=V4(repeating:1),less=V4(repeating:-1)
        let start:V4=one-simd_min(at*slope,one)
        let finish:V4=one+simd_max((at-one)*slope,less)
        let ramp:V4=at*2-one
        return ramp+start*start-finish*finish
    }

    @inline(__always) private static func total(_ v:V8)->Float {
        let a:V4=v.lowHalf+v.highHalf
        return (a.x+a.y)+(a.z+a.w)
    }
    @inline(__always) private static func total(_ v:V16)->Float {
        let a:V8=v.lowHalf+v.highHalf
        return total(a)
    }

    @inline(__always) private static func digit(_ row:UInt64,_ step:Int)->Int {
        Int((row>>UInt64(60-4*step))&15)
    }

    // From nought to one.
    @inline(__always) private mutating func luck()->Float {
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        return Float(seed>>8)*5.9604645e-8
    }

    // Eight walls, heard at half the sample rate or a quarter of it, with a
    // straight line drawn between one answer and the next.
    @inline(__always) private mutating func echo() {
        let share:Float=1/Float(roofSkip)
        let shout:V2=roofIn*share
        roofIn=V2.zero
        let at=loftAt,reach=taps
        var ears=V8.zero,dull=roofDull
        withUnsafeMutableBytes(of:&loft) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let cells=raw.bindMemory(to:Float.self)
            for i in 0..<8 {
                let from=(at-Int(reach[i]))&511
                ears[i]=cells[from*8+i]
            }
            dull+=(ears-dull)*0.66
            let a:V4=dull.lowHalf,b:V4=dull.highHalf
            let p:V4=(a+b)*0.6364,q:V4=(a-b)*0.6364
            let sumP:Float=(p.x+p.y+p.z+p.w)*0.5
            let sumQ:Float=(q.x+q.y+q.z+q.w)*0.5
            let inP:V4=V4(1,-0.8,0.9,0.7)*shout.x+V4(0.7,0.7,-0.5,-0.6)*shout.y
            let inQ:V4=V4(0.8,0.9,-0.7,1)*shout.x+V4(-0.6,0.5,0.7,-0.7)*shout.y
            let backP:V4=p-V4(repeating:sumP)+inP
            let backQ:V4=q-V4(repeating:sumQ)+inQ
            for i in 0..<4 {
                cells[at*8+i]=backP[i]
                cells[at*8+4+i]=backQ[i]
            }
        }
        roofDull=dull
        loftAt=(at+1)&511
        let near:V4=ears.lowHalf,far:V4=ears.highHalf
        let mid:Float=dot(near,V4(1,-0.9,0.8,-1))+dot(far,V4(0.9,1,-0.8,0.9))
        let wide:Float=dot(near,V4(0.9,1,-0.9,-0.8))+dot(far,V4(1,-0.8,0.9,-1))
        roofSlide=(V2(mid*0.055,wide*0.05)-roofOut)*share
    }

    // Everything that depends on the sample rate and nothing else.
    @inline(never) private mutating func fit(_ dt:Float) {
        pace=dt;span=dt*16
        beatStep=Double(dt)*(Self.tempo/60)
        wood=Coils(V4(285,470,1180,2750),V4(0.62,0.5,0.55,0.7),dt)
        let box=Coils(V4(repeating:3300),V4(repeating:0.95),dt)
        cab=V4(box.a.x,box.b.x,box.c.x,0)
        roofSkip=dt<0.0000155 ? 4:(dt<0.000042 ? 2:1)
        // Past 96k the walls come in a little so they still fit.
        let rate:Float=min(1/(dt*Float(roofSkip)),24080)
        for i in 0..<8 {taps[i]=Int32(max(Self.wall(i)*rate,1))}
    }
    private static func wall(_ i:Int)->Float {
        switch i {
        case 0:return 0.0112
        case 1:return 0.0127
        case 2:return 0.0139
        case 3:return 0.0151
        case 4:return 0.0167
        case 5:return 0.0181
        case 6:return 0.0197
        default:return 0.0212
        }
    }

    // Where a mouth resonates, in Hz.
    private static func vowel(_ i:Int)->V4 {
        switch i {
        case 0:return V4(730,1160,2500,3500)    // ah
        case 1:return V4(340,2150,2850,3700)    // ee
        case 2:return V4(340,820,2350,3400)     // oo
        case 3:return V4(500,900,2400,3400)     // oh
        case 4:return V4(560,1750,2500,3500)    // eh
        case 5:return V4(430,1150,1650,3200)    // r
        case 6:return V4(270,1250,2250,3300)    // n
        case 7:return V4(420,1900,2600,3600)    // i
        case 8:return V4(540,1250,2450,3450)    // uh
        default:return V4(540,1320,2550,3600)   // a horn with nothing to say
        }
    }

    // Every sixteenth sample: faders, feet, hands, bows and mouths. Slow
    // things live here so that sample() only has to make the noise.
    @inline(never) private mutating func tend(_ channels:Int) {
        let on=span
        let one:Float=(channels&1)==0 ? 0:1
        let two:Float=(channels&2)==0 ? 0:1
        let four:Float=(channels&4)==0 ? 0:1
        wanted=V4(one,two,four,1)
        let ease=min(1,on*14)
        level+=(blend.mix-level)*ease
        bite+=(blend.bite-bite)*ease
        roof+=(blend.roof-roof)*ease

        // Nobody in a room full of people lands at quite the same time.
        if trio>0,beat>=trioDue {
            trio-=1;trioDue+=4.0/3
            tread(0.8)
            if trioClap {applaud(0.6)}
        }
        if feetLeft>0 {
            feetWait-=on
            if feetWait<=0 {
                feetLeft-=1;feetWait=0.005+0.011*luck()
                let force:Float=feetForce*(0.5+0.5*luck())
                stamp=max(stamp,force)
                rack.ring(12,84,pace,0.021*force,24)
                rack.ring(13,131,pace,0.017*force,28)
                rack.ring(14,197,pace,0.013*force,36)
                rack.ring(15,312,pace,0.007*force,48)
            }
        }
        if clapsLeft>0 {
            clapWait-=on
            if clapWait<=0 {
                clapsLeft-=1;clapWait=0.004+0.009*luck()
                puffs.w=max(puffs.w,clapForce*(0.55+0.45*luck()))
                slapPan=0.9*luck()-0.45
            }
        }
        // Somebody puts a glass down.
        if luck()<on*0.8*min(roar,0.6) {
            let hz:Float=2100+1500*luck()
            rack.ring(0,hz,pace,0.004,30)
            rack.ring(1,hz*1.61,pace,0.003,42)
        }

        if strumLeft>0 {
            strumWait-=on
            if strumWait<=0 {
                strumWait+=strumGap;strumLeft-=1
                fret(strumAt)
                strumAt+=strumBy
            }
        }
        if chopLeft>0 {
            chopLeft-=on
            if chopLeft<=0 {hush(75,measure.line != 0)}
        }

        for i in 0..<3 where bowWait[i]>=0 {
            bowWait[i]-=on
            if bowWait[i]<0 {draw(i)}
        }
        bowAge+=V4(repeating:on)
        bowSway+=V4(5.3,5.9,4.8,5.5)*on
        bowSway-=floor(bowSway)
        bowHz+=(bowGoal-bowHz)*min(1,on*blend.slip)
        let since:V4=(bowAge-V4(repeating:0.14))*3.5
        let late:V4=simd_clamp(since,V4.zero,V4(repeating:1))
        let shake:V4=Self.sine(bowSway)*late*0.0062+V4(repeating:1)
        // Three people tuned by ear, so never quite the same A.
        let apart=V4(1,1.0017,0.9986,1.0004)
        bowStep=bowHz*shake*apart*pace
        bowSlope=V4(repeating:1)/bowStep

        hornAge+=on
        hornHz+=(hornGoal-hornHz)*min(1,on*hornGlide)
        hornSway+=5.1*on;hornSway-=floor(hornSway)
        growlPhase+=29*on;growlPhase-=floor(growlPhase)
        let swell:Float=min(max((hornAge-0.2)*3,0),1)
        let wave:Float=Self.sine(hornSway),gargle:Float=Self.sine(growlPhase)
        hornStep=hornHz*(1+0.0078*swell*wave)*pace
        tongue-=tongue*min(1,on*70)
        tongueSoft+=(tongue-tongueSoft)*min(1,on*600)
        let rasp:Float=hornGrowl*0.24*(1+gargle)
        let tongued:Float=1-0.6*tongueSoft,full:Float=1+0.1*swell
        hornRough=(1-rasp)*tongued*full
        if hornFall>0 {
            hornFall-=on
            if hornFall<=0 {hornGoal*=0.79;hornGlide=8;hornGate=0}
        }
        if mouthWait>0 {
            mouthWait-=on
            if mouthWait<=0 {mouthTo=mouthThen}
        }
        mouth+=(mouthTo-mouth)*min(1,on*32)
        brass=Coils(mouth,V4(0.36,0.32,0.28,0.28),pace)

        if hallStop>0 {
            hallStop-=on
            if hallStop<=0 {hallGate=0}
        }
        hallHz+=(hallGoal-hallHz)*min(1,on*40)
        hallSway+=V4(0.71,0.93,4.7,5.4)*on
        hallSway-=floor(hallSway)
        let drunk:V4=Self.sine(hallSway)*V4(0.005,0.006,0.007,0.006)
        let crowd:V4=V4(0.5,0.503,1,1.006)*(V4(repeating:1)+drunk)
        hallStep=crowd*(hallHz*pace)
        hallSlope=V4(repeating:1)/hallStep
        if lipsWait>0 {
            lipsWait-=on
            if lipsWait<=0 {lipsTo=lipsThen}
        } else if hallGate==0,hallLevel<0.02 {
            // Between songs it is mumbling, or cheering with its mouth open.
            lipsTo=Self.vowel(roarTo>1 ? 0:8)
        }
        lips+=(lipsTo-lips)*min(1,on*30)
        throat=Coils(lips,V4(0.2,0.16,0.14,0.16),pace)
        roar+=(roarTo-roar)*min(1,on*(roarTo>roar ? 7:1.4))
        babbleWait-=on
        if babbleWait<0 {
            babbleWait=0.05+0.11*luck()
            for i in 0..<8 {
                let r=luck()
                babbleTo[i]=0.12+1.1*r*r
            }
        }
        babble+=(babbleTo-babble)*min(1,on*24)
    }

    // Runs once a sixteenth, muted or not, so nobody loses their place.
    @inline(never) private mutating func play() {
        let at=step&15
        if at==0 {
            bar=step>>4;mode=Self.mode(bar)
            measure=Self.score(bar);blend=Self.desk(bar>>3)
            roarTo=Self.crowd(bar)
        }
        playKit(at)
        playFeet(at)
        playBass(at)
        playGuitar(at)
        playFiddles(at)
        playHorn(at)
        playHall(at)
        step+=1
        let late:Double=(step&1)==0 ? 0:Self.lean
        due=step<Self.bars*16 ? Double(step)*0.25+late:Double.infinity
    }

    private mutating func playKit(_ at:Int) {
        let boot=Self.digit(measure.kick,at)
        if boot>0 {
            let force=Float(boot)*(1/15)
            seam+=kickTone;drumPhase.x=0
            hits.x=force;hits.y=1
            duck=max(duck,force)
        }
        let hit=Self.digit(measure.snare,at)
        if hit>0 {
            let human:Float=0.94+0.06*luck()
            let force:Float=Float(hit)*(1/15)*human
            seam+=headTone;drumPhase.y=0;drumPhase.z=0
            hits.w=force;hits.z=max(hits.z,force)
        }
        let tap=Self.digit(measure.hat,at)
        if tap>0 {
            puffs.x=Float(tap)*(1/15);puffFall.x=tap>11 ? 11:72
            hatPan=(((at>>2)+bar)&1)==0 ? -0.22:0.22
        }
        let bit=Self.digit(measure.kit,at)
        switch bit {
        case 0:break
        case 1...3:
            let f=Float(bit)*0.33
            rack.ring(0,1720,pace,0.044*f,95)
            rack.ring(1,2650,pace,0.034*f,120)
            rack.ring(2,3900,pace,0.020*f,160)
            rack.ring(3,5200,pace,0.010*f,210)
        case 4...6:
            let f=Float(bit-3)*0.33
            rack.ring(4,562,pace,0.024*f,18)
            rack.ring(5,845,pace,0.026*f,16)
            rack.ring(6,1370,pace,0.010*f,28)
            rack.ring(7,2210,pace,0.005*f,40)
        case 7...9:
            let f=Float(bit-6)*0.33
            rack.ring(10,152,pace,0.074*f,10)
            rack.ring(11,243,pace,0.030*f,15)
            hits.z=max(hits.z,0.16*f)
        case 10...12:
            let f=Float(bit-9)*0.33
            rack.ring(8,101,pace,0.082*f,9)
            rack.ring(9,162,pace,0.032*f,13)
            hits.z=max(hits.z,0.16*f)
        case 13,14:
            puffs.z=bit==13 ? 0.6:1
        default:
            puffs.y=1
        }
    }

    private mutating func playFeet(_ at:Int) {
        let foot=Self.digit(measure.feet,at)
        switch foot {
        case 0:break
        case 1...4:tread(Float(foot)*0.25)
        case 5...8:applaud(Float(foot-4)*0.25)
        case 9,10:
            // Three across the bar while the kick has four.
            trio=2;trioDue=Double(step)*0.25+4.0/3;trioClap=foot==10
            tread(0.9)
            if trioClap {applaud(0.6)}
        default:
            tread(Float(foot-7)*0.125)
            applaud(Float(foot-7)*0.125)
        }
    }
    private mutating func tread(_ force:Float) {
        feetLeft=4;feetWait=0;feetForce=force
    }
    private mutating func applaud(_ force:Float) {
        clapsLeft=4;clapWait=0;clapForce=force
    }

    private mutating func playBass(_ at:Int) {
        let note=Self.digit(measure.bass,at)
        if note==0 {return}
        if note==15 {
            let share=exp(-pace*75)
            bassLow.damp(share);bassHigh.damp(share)
            return
        }
        let now=Self.harmony(bar*2+(at>>3)),next=Self.harmony(bar*2+2)
        var hz=now.root
        switch note {
        case 1:break
        case 2:hz*=1.122462
        case 3:hz*=now.third
        case 4:hz*=1.334840
        case 5:hz*=1.498307
        case 6:hz*=1.681793
        case 7:hz*=1.781797
        case 8:hz*=2
        case 9:hz*=2.244924
        case 10:hz*=now.third*2
        case 11:hz=next.root*0.943874
        case 12:hz=next.root*1.059463
        case 13:hz*=0.749154
        default:hz*=0.890899
        }
        // There is no string under the bottom E.
        if hz<40 {hz*=2}
        let force:Float=(at&3)==0 ? 1:0.86
        let spot:Float=0.17+0.03*luck()
        let low=bassLow.pick(hz,1,pace,force,spot,1.1,1500)
        let high=bassHigh.pick(hz,17,pace,force,spot,1.1,1500)
        bassSeam+=low+high
    }

    private mutating func playGuitar(_ at:Int) {
        let note=Self.digit(measure.line,at)
        if note==15 {
            hush(90)
        } else if note>0 {
            // The riff has one string to itself, muted a little at the bridge.
            let share=exp(-pace*160)
            strings.0.damp(share);strings.2.damp(share)
            let hz=Self.low(note,mode)*0.5
            chopSeam+=strings.1.pick(hz,1,pace,0.62,0.12,0.34,2300)
        }
        let hit=Self.digit(measure.chop,at)
        if hit==0 {return}
        chopLeft=0
        if hit==15 {strumLeft=0;hush(110);return}
        // A strum on the last two sixteenths already has the next chord.
        shape=Self.harmony(at>13 ? bar*2+2:bar*2+(at>>3))
        // Three strings are plenty while the riff is on the others.
        let first=measure.line==0 ? 0:3
        if first==0 {hush(200)}
        strumBy=1;strumAt=first;strumLeft=6-first
        strumWait=0;strumGap=0.0024;strumHold=0.9;strumDull=2600
        switch hit {
        case 1...3:
            strumForce=0.10+0.04*Float(hit)
            strumHold=0.011;strumDull=3400;strumGap=0.0015
        case 4...6:
            strumForce=0.13+0.035*Float(hit-3)
            strumBy = -1;strumAt=5;strumLeft=4
            chopLeft=0.075
        case 7...9:
            strumForce=0.15+0.035*Float(hit-6)
            chopLeft=0.088
        case 10,11:
            strumForce=hit==10 ? 0.21:0.26
            chopLeft=0.21
        case 12,13:
            strumForce=hit==12 ? 0.19:0.24
            strumHold=1.6;strumGap=0.007
        default:
            strumForce=0.3
            strumAt=0;strumLeft=2;strumHold=0.09;strumDull=1300
        }
    }
    private mutating func fret(_ i:Int) {
        let open:Float=i<4 ? shape.low[i]:shape.high[i-4]
        let hz:Float=open*(1+0.0014*(luck()-0.5))
        let force:Float=strumForce*(0.86+0.24*luck())
        let hold=strumHold,dull=strumDull
        switch i {
        case 0:chopSeam+=strings.0.pick(hz,1,pace,force,0.13,hold,dull)
        case 1:chopSeam+=strings.1.pick(hz,1,pace,force,0.13,hold,dull)
        case 2:chopSeam+=strings.2.pick(hz,1,pace,force,0.13,hold,dull)
        case 3:chopSeam+=strings.3.pick(hz,1,pace,force,0.13,hold,dull)
        case 4:chopSeam+=strings.4.pick(hz,1,pace,force,0.13,hold,dull)
        default:chopSeam+=strings.5.pick(hz,1,pace,force,0.13,hold,dull)
        }
    }
    // The flat of a hand, on all six strings or only the top three.
    private mutating func hush(_ rate:Float,_ top:Bool=false) {
        let share=exp(-pace*rate)
        if !top {
            strings.0.damp(share);strings.1.damp(share);strings.2.damp(share)
        }
        strings.3.damp(share);strings.4.damp(share);strings.5.damp(share)
    }

    private mutating func playFiddles(_ at:Int) {
        tune(0,Self.digit(measure.fiddle,at),1)
        tune(1,Self.digit(measure.second,at),1)
        tune(2,Self.digit(measure.third,at),0.5)
        if (at&7)==0 {
            // One open string under them all, whichever suits the chord.
            let hz=Self.harmony(bar*2+(at>>3)).open
            if bow.w<0.02 {bowHz.w=hz}
            // It has to stop with the band, both times the hall is left alone.
            let alone=(bar==87 || bar==95) && at>7
            bowGoal.w=hz;bowAim.w=alone ? 0:blend.drone
            bowRate.w=pace*(alone ? 30:9)
        }
    }
    // The second and third players are a few milliseconds behind the first.
    private mutating func tune(_ i:Int,_ note:Int,_ octave:Float) {
        if note==0 {return}
        bowNext[i]=note==15 ? 0:Self.note(note,mode)*octave
        bowWait[i]=i==0 ? 0:0.002+0.011*luck()
    }
    private mutating func draw(_ i:Int) {
        let hz=bowNext[i]
        if hz==0 {bowAim[i]=0;bowRate[i]=pace*30;return}
        let quick=blend.slip>100
        let same=abs(bowGoal[i]-hz)<1 && bowAim[i]>0
        if bow[i]<0.05 {
            bowHz[i]=hz*(quick ? 0.985:0.965)
            nick[i]=0.4
        } else {
            // A repeated note in a reel gets cut with the finger above it.
            if same && quick {bowHz[i]=hz*1.122}
            nick[i]=1
        }
        bowGoal[i]=hz;bowAim[i]=0.82+0.18*luck()
        bowRate[i]=pace*(30+blend.slip);bowAge[i]=0
    }

    private mutating func playHorn(_ at:Int) {
        let note=Self.digit(measure.horn,at)
        if note==0 {return}
        if note==15 {hornGate=0;return}
        let hz=Self.low(note,mode)
        if hornLevel<0.06 {hornHz=hz*0.965} else {tongue=0.8}
        hornGoal=hz;hornGlide=75;hornGate=0.9;hornAge=0;hornFall=0
        hornGrowl=0;hornSoft=0;hornPush=2.6
        mouthTo=Self.vowel(9);mouthWait=0
        switch Self.digit(measure.lips,at) {
        case 1:                             // aye
            mouth=Self.vowel(0);mouthTo=mouth
            mouthThen=Self.vowel(1);mouthWait=0.12
            // Words need more edge on the reed, or there is no "ee" to hear.
            hornPush=4.4;hornSoft=0.2
        case 2:                             // right
            mouth=Self.vowel(5);mouthTo=Self.vowel(0)
            mouthThen=Self.vowel(1);mouthWait=0.17
            hornPush=4.4;hornSoft=0.2
        case 3:                             // up into it
            hornHz=hz*0.88;hornGlide=15
        case 4:                             // and off the end of it
            hornFall=0.17
        case 5:
            hornGrowl=1;hornPush=4.6;hornGate=1
        case 6:
            hornSoft=1;hornPush=1.4;hornGate=0.8
        case 7:
            mouth=Self.vowel(2);mouthTo=Self.vowel(0);hornPush=3.6
        default:break
        }
    }

    private mutating func playHall(_ at:Int) {
        let note=Self.digit(measure.hall,at),word=Self.digit(measure.words,at)
        if note==15 {
            hallGate=0
        } else if note>0 {
            hallGoal=Self.low(note,mode)
            if hallLevel<0.05 {hallHz=hallGoal*0.93}
            hallGate=bar>87 ? 1.15:0.75;hallStop=0
        } else if word==6 {
            // A shout has no note of its own, it just falls off one.
            hallHz=560;hallGoal=390;hallGate=0.9;hallStop=0.2
        }
        if word>0 {say(word)}
    }
    private mutating func say(_ word:Int) {
        // The vowel it opens on, the one it closes on and when that comes.
        var opens=8,closes=8,after:Float=0
        switch word {
        case 1:lips=Self.vowel(1);opens=7                       // jist
        case 2:opens=8                                          // the
        case 3:lips=Self.vowel(2);opens=0;closes=6;after=0.62   // wan
        case 4:opens=0;closes=1;after=0.15                      // aye
        case 5:lips=Self.vowel(5);opens=0;closes=1;after=0.21   // right
        case 6:lips=Self.vowel(4);opens=4;closes=1;after=0.13   // hey
        case 7:lips=Self.vowel(1);opens=2                       // two
        case 8:lips=Self.vowel(5);opens=1                       // three
        case 9:lips=Self.vowel(3);opens=0;closes=8;after=0.14   // fower
        default:opens=3;closes=2;after=0.4                      // oh
        }
        lipsTo=Self.vowel(opens);lipsThen=Self.vowel(closes);lipsWait=after
    }

    // E4 and up, a digit to a step. Mode 0 is A dorian, 1 has the major
    // third in for the choruses and the ceilidh, 2 is C and home.
    private static func note(_ d:Int,_ mode:Int)->Float {
        let f:Float=mode==2 ? 1:1.059463
        let c:Float=mode==1 ? 1.059463:1
        switch d {
        case 1:return 329.628
        case 2:return 349.228*f
        case 3:return 391.995
        case 4:return 440
        case 5:return 493.883
        case 6:return 523.251*c
        case 7:return 587.330
        case 8:return 659.255
        case 9:return 698.456*f
        case 10:return 783.991
        case 11:return 880
        case 12:return 987.767
        case 13:return 1046.502*c
        default:return 1174.659
        }
    }
    // The same steps starting from A3, for the horn and the hall.
    private static func low(_ d:Int,_ mode:Int)->Float {
        d<5 ? note(d+3,mode)*0.5:note(d-4,mode)
    }
    private static func mode(_ bar:Int)->Int {
        switch bar {
        case 20,21,34,66,67:return 2
        case 24...31,40...63,72...87:return 1
        case 88...95:return 2
        default:return 0
        }
    }

    // Two chords to a bar and eight bars to a scene, as digits for harmony().
    private static func chart(_ scene:Int)->UInt64 {
        switch scene {
        case 0:return 0x0000_0000_0011_2233
        case 1:return 0x0011_2233_0011_2233
        case 2:return 0x0011_2233_4444_2222
        case 4:return 0x0000_4455_0011_3355
        case 7:return 0x7766_2288_7766_2266
        case 8:return 0x0000_4444_1122_3388
        case 10:return 0x6622_7788_9922_7766
        case 11:return 0xAABB_CCDD_AAEE_CDAA
        default:return 0x6622_7788_6622_7766
        }
    }

    // Counted in half bars from the top. Root for the bass, the size of its
    // third, an open fiddle string, then six guitar strings from the bottom.
    private static func harmony(_ half:Int)->Chord {
        let at=half%(bars*2)
        switch digit(chart(at>>4),at&15) {
        case 0:    // Am7
            return Chord(55,1.189207,440,V4(110,164.814,195.998,261.626),V2(329.628,440))
        case 1:    // C
            return Chord(65.406,1.259921,391.995,V4(130.813,164.814,195.998,261.626),V2(329.628,391.995))
        case 2:    // G
            return Chord(48.999,1.259921,391.995,V4(97.999,146.832,195.998,246.942),V2(293.665,391.995))
        case 3:    // D9
            return Chord(73.416,1.259921,440,V4(110,146.832,184.997,261.626),V2(329.628,440))
        case 4:    // Fmaj7
            return Chord(43.654,1.259921,440,V4(87.307,130.813,220,261.626),V2(329.628,440))
        case 5:    // E7#9
            return Chord(41.203,1.259921,493.883,V4(82.407,123.471,164.814,207.652),V2(293.665,391.995))
        case 6:    // A7
            return Chord(55,1.259921,440,V4(110,164.814,195.998,277.183),V2(329.628,440))
        case 7:    // D
            return Chord(73.416,1.259921,440,V4(110,146.832,220,293.665),V2(369.994,440))
        case 8:    // E7sus
            return Chord(41.203,1.189207,493.883,V4(82.407,123.471,164.814,246.942),V2(293.665,440))
        case 9:    // F#m7
            return Chord(46.249,1.189207,440,V4(92.499,138.591,164.814,220),V2(277.183,369.994))
        case 10:   // Cadd9
            return Chord(65.406,1.259921,391.995,V4(97.999,130.813,164.814,195.998),V2(293.665,391.995))
        case 12:   // Fadd9
            return Chord(43.654,1.259921,440,V4(87.307,130.813,174.614,220),V2(261.626,391.995))
        case 14:   // E7
            return Chord(41.203,1.259921,493.883,V4(82.407,123.471,164.814,207.652),V2(293.665,329.628))
        default:   // G with a D on top
            return Chord(48.999,1.259921,391.995,V4(97.999,123.471,146.832,195.998),V2(293.665,391.995))
        }
    }

    private static func desk(_ scene:Int)->Blend {
        switch scene {
        case 0:return Blend(V4(1,0.9,0.8,0.8),0.9,0,45,0.9)
        case 1:return Blend(V4(1,0.9,0.95,1),1,0,60,0.5)
        case 2:return Blend(V4(1,0.95,1,0.85),1,0,45,0.6)
        case 4:return Blend(V4(1.1,1.15,0.8,1.05),1.9,0,60,0.35)
        case 6,7:return Blend(V4(0.95,0.85,1.25,0.8),0.8,0.6,160,0.55)
        case 8:return Blend(V4(1.15,0.8,0.7,1.1),0.7,0,40,1.2)
        case 9:return Blend(V4(1,1,1,1.05),1.1,0.3,150,0.5)
        case 11:return Blend(V4(0.95,1,1,1),0.7,0.25,90,1)
        default:return Blend(V4(1,1,1.05,1),1.25,0.35,55,0.5)
        }
    }

    // How loud the room is being about it.
    private static func crowd(_ bar:Int)->Float {
        switch bar {
        case 0,1:return 0.4
        case 2:return 0.45
        case 3:return 0.6
        case 4:return 1.3
        case 5...7:return 0.35
        case 8...22:return 0.14
        case 23...30:return 0.3
        case 31:return 0.6
        case 32...39:return 0.12
        case 40...46:return 0.35
        case 47:return 1.2
        case 48...62:return 0.35
        case 63:return 1.1
        case 64...69:return 0.28
        case 70,71:return 0.6
        case 72...86:return 0.42
        case 87:return 2.2
        case 88...94:return 0.55
        default:return 2
        }
    }

    private static func score(_ bar:Int)->Measure {
        let line=bar&7
        switch bar>>3 {
        case 0:return doors(line)
        case 1:return firstRound(line)
        case 2:return sameAgain(line)
        case 3:return chorus(line,false)
        case 4:return roundTheBack(line)
        case 5:return chorus(line,true)
        case 6:return ceilidh(line)
        case 7:return stripTheWillow(line)
        case 8:return lastOrders(line)
        case 9:return oneForTheRoad(line)
        case 10:return everybody(line)
        default:return hame(line)
        }
    }

    // The bed for the verses. The kick skips after two and the bass leaves
    // the back beat to the guitar.
    private static func groove(_ line:Int)->Measure {
        var m=Measure()
        m.hat=0x7050_7050_7050_70C0
        m.snare=0x0000_E002_0200_E003
        m.kick=(line&1)==0 ? 0xF000_0090_00D0_0000:0xF000_0080_00D0_0090
        switch line&3 {
        case 0:
            m.bass=line==4 ? 0x1800_1070_5004_050B:0x1800_0070_5004_050B
            m.chop=0x0021_9015_0181_2061
        case 1:
            m.bass=0x1800_0060_5003_050B
            m.chop=0x0021_9015_0108_1061
        case 2:
            m.bass=0x1800_0060_5003_050B
            m.chop=0x0021_9015_0181_2061
        default:
            m.bass=line==7 ? 0x1800_A080_7050_302B:0x1020_3050_7050_3020
            m.chop=0x0021_9015_0198_0616
        }
        return m
    }

    // "Jist the wan." A question, a better question, a boast and a stop.
    private static func hook(_ line:Int)->UInt64 {
        switch line {
        case 0,4:return 0x4000_0000_F000_0012
        case 1:return 0x5000_0000_F000_0004
        case 2:return 0x7900_8000_7000_2400
        case 3:return 0x5000_F000_0000_0012
        case 5:return 0x7000_0000_F000_0004
        case 6:return 0x7900_8000_7000_1200
        default:return 0x4000_0000_F000_0000
        }
    }
    private static func thirds(_ line:Int)->UInt64 {
        switch line {
        case 0,4:return 0x6000_0000_F000_0034
        case 1:return 0x7000_0000_F000_0006
        case 2:return 0x9B00_A000_9000_4600
        case 3:return 0x7000_F000_0000_0034
        case 5:return 0xA000_0000_F000_0006
        case 6:return 0x9B00_A000_9000_3400
        default:return 0x6000_0000_F000_0000
        }
    }
    // The hook in the horn's digits, which are the hall's as well.
    private static func chant(_ line:Int)->UInt64 {
        switch line {
        case 0,4:return 0x8000_0000_F000_0056
        case 1:return 0x9000_0000_F000_0008
        case 2:return 0xBD00_C000_B000_6800
        case 3:return 0x9000_F000_0000_0056
        case 5:return 0xB000_0000_F000_0008
        case 6:return 0xBD00_C000_B000_5600
        default:return 0x8000_0000_F000_0000
        }
    }

    // The bed for the choruses: four on the floor, claps on the back beat,
    // and everybody landing on the tune together every third and seventh bar.
    private static func dance(_ line:Int)->Measure {
        var m=Measure()
        switch line&3 {
        case 0,1:
            m.kick=0xF000_E000_F000_E080
            m.snare=0x0000_F000_0000_F002
            m.hat=0x50D0_50D0_50D0_50D0
            m.feet=0x0000_8000_0000_8000
            m.bass=(line&1)==0 ? 0x1018_0304_5060_50C0:0x1018_0304_5060_50B0
            m.chop=0xC002_9012_6021_9062
            if (line&3)==0 {m.kit=0xF000_0000_0000_0000}
        case 2:
            m.kick=0xFC00_E000_F000_EC00
            m.snare=0x0900_F000_9000_F900
            m.hat=0x5050_5050_5050_5050
            m.feet=0x4000_4000_4000_4000
            m.bass=0x1800_5000_3000_2B00
            m.chop=0xA900_A000_A000_A900
        default:
            m.kick=0xF000_0000_0000_0000
            m.snare=0xF000_0000_0056_789A
            m.hat=0x0000_4000_4000_4000
            m.bass=line==3 ? 0x1F00_0000_0000_123B:0x1018_0705_8F00_0000
            m.chop=0xA0F0_0000_0000_0021
        }
        return m
    }

    // Stop time. The horn and the hall get the last word.
    private static func ayeRight(_ m:inout Measure,_ stop:Bool) {
        if stop {
            m.horn=0x0000_7000_5000_F000
            m.lips=0x0000_1000_2000_0000
            m.hall=0x0000_7000_5000_F000
            m.words=0x0000_4000_5000_0000
            m.feet=0x0000_B000_B000_0000
        } else {
            m.horn=0x0000_0000_7005_00F0
            m.lips=0x0000_0000_1002_0000
        }
    }

    // 0:49 and 1:21  Just the Wan.
    private static func chorus(_ line:Int,_ again:Bool)->Measure {
        var m=dance(line)
        m.fiddle=hook(line);m.third=hook(line)
        m.second=again ? thirds(line):hook(line)
        if (line&3)==3 {
            ayeRight(&m,true)
        } else if (line&3)<2 {
            ayeRight(&m,false)
        }
        // Second time round the hall has learnt it.
        if again,line>3,line<7 {
            m.hall=chant(line);m.words=lyric(line)
        } else if again,line==3 {
            m.hall=0x0000_7000_5000_F056
            m.words=0x0000_4000_5000_0012
        } else if again,line==7 {
            // Clear the floor, there is a ceilidh coming.
            m.snare=0xF000_0000_5566_789A
            m.kit=0x0000_0000_0000_D0E0
            m.hall=0x8000_7000_5000_0000
            m.words=0x3000_4000_5000_6000
        }
        return m
    }

    // Jist the wan. Oh, I'm only in for jist the wan. Aye, right.
    private static func lyric(_ line:Int)->UInt64 {
        switch line {
        case 0,4:return 0x3000_0000_0000_0012
        case 1,5:return 0x3000_0000_0000_000A
        case 2,6:return 0xA800_1000_9000_1200
        case 3:return 0x3000_4000_5000_0012
        default:return 0x3000_0000_0000_0000
        }
    }

    // 0:00  Doors. They tune to each other, the fiddle plays the frequency,
    // Senga counts two and then four and starts it by herself.
    private static func doors(_ line:Int)->Measure {
        if line>3 {
            var m=groove(line)
            if line==4 {
                m.kit=0xF000_0000_0000_0000
                m.hall=0xF000_0000_0000_0000
            }
            if line<6 {
                m.chop=0
            } else if line==6 {
                m.chop=0x0020_1020_0020_1020
            }
            return m
        }
        var m=Measure()
        m.feet=0x2000_2000_2000_2000
        switch line {
        case 0:
            m.hat=0x0000_3000_0000_3000
            m.second=0x4000_0000_0000_0000
            m.third=0x0000_7000_0000_0000
            m.fiddle=0x0000_0000_8000_0000
        case 1:
            // Nine, eight, point, five.
            m.kick=0x7000_0000_0000_0000
            m.hat=0x0000_3000_0000_3000
            m.kit=0x0000_0000_2000_0000
            m.fiddle=0xC000_B000_F000_8000
        case 2:
            m.kick=0x7000_0000_0000_0000
            m.hat=0x3030_3030_3030_3030
            m.kit=0x3000_0000_3000_0000
            m.fiddle=0x0000_F000_0000_0000
            m.second=0xF000_0000_0000_0000
            m.third=0xF000_0000_0000_0000
            m.hall=0x5000_F000_5000_F000
            m.words=0x3000_0000_7000_0000
        default:
            m.kick=0x7000_0000_7000_0000
            m.hat=0x4040_4040_4040_4040
            m.kit=0x3000_3000_3000_3000
            m.snare=0x0000_0000_0000_0046
            m.bass=0x0000_0000_0000_005B
            m.hall=0x50F0_50F0_50F0_7000
            m.words=0x3000_7000_8000_9000
        }
        return m
    }

    // 0:16  First round. The horn tells you about its week and the fiddles
    // are not having it.
    private static func firstRound(_ line:Int)->Measure {
        var m=groove(line)
        switch line {
        case 0:
            m.kit=0xF000_0000_0000_0000
            m.horn=0x0050_7080_0000_A080
            m.lips=0x0030_0000_0000_3000
        case 1:
            m.horn=0x7000_5000_F000_0000
            m.lips=0x0000_4000_0000_0000
            m.fiddle=0x0000_0000_80A8_7604
        case 2:
            m.fiddle=0xF000_0000_0000_0000
            m.horn=0x0040_5070_0000_9070
            m.lips=0x0030_0000_0000_7000
        case 3:
            m.horn=0x6000_4000_F000_0000
            m.fiddle=0x0000_0000_90B9_8705
        case 4:
            m.fiddle=0xF000_0000_0000_0000
            m.horn=0x0050_7080_00A0_C0A0
            m.lips=0x0030_0000_0030_0000
        case 5:
            m.horn=0xB0A0_7000_F000_0000
            m.lips=0x0000_4000_0000_0000
            m.fiddle=0x0000_0000_A0BA_8678
        case 6:
            m.fiddle=0xF000_0000_0000_0000
            m.horn=0x0090_9070_5040_5000
            m.lips=0x0070_0000_0000_6000
        default:
            m.horn=0x4005_0060_F000_0000
            m.lips=0x0000_0030_0000_0000
            m.fiddle=0x0000_0000_9098_90B0
            m.kit=0x0000_0000_0000_0D0E
        }
        m.second=line==7 ? 0x0000_0000_7076_7090:m.fiddle
        return m
    }

    // 0:33  Same again. The fiddles take the story in double stops, then
    // everything climbs up F and G and stops dead at the top.
    private static func sameAgain(_ line:Int)->Measure {
        var m=groove(line)
        if line>3 {
            m.kick=0xF000_E000_F000_E000
            m.snare=0x0000_F000_0000_F000
            m.hat=0x5050_5050_5050_5050
            m.bass=0x1080_1080_1080_1080
            m.chop=0x7151_7151_7151_7151
        }
        switch line {
        case 0:
            m.fiddle=0xF080_A0B0_0000_D0B0
            m.second=0xF060_8080_0000_8080
        case 1:
            m.fiddle=0xA000_8000_F000_0000
            m.second=0x8000_6000_F000_0000
            m.horn=0x0000_0000_5070_8075
            m.lips=0x0000_0000_6000_0000
        case 2:
            m.horn=0xF000_0000_0000_0000
            m.fiddle=0x0070_80A0_0000_C0A0
            m.second=0x0050_5070_0000_A070
        case 3:
            m.fiddle=0x9000_7000_F000_0000
            m.second=0x7000_4000_F000_0000
            m.horn=0x0000_0000_6080_B086
            m.lips=0x0000_0000_3000_0000
        case 4:
            m.kit=0xF000_0000_0000_0000
            m.fiddle=0x6964_6964_6964_6964
            m.second=0x4000_0000_6000_0000
            m.third=0x9000_0000_0000_0000
            m.horn=0x8000_0000_0000_0000
            m.lips=0x6000_0000_0000_0000
        case 5:
            m.fiddle=0x9B96_9B96_9B96_9B96
            m.second=0x6000_0000_9000_0000
            m.horn=0xA000_0000_0000_0000
            m.lips=0x6000_0000_0000_0000
        case 6:
            m.snare=0x0000_F000_0000_F033
            m.fiddle=0x7A75_7A75_7A75_7A75
            m.second=0x5000_0000_7000_0000
            m.third=0xA000_0000_0000_0000
            m.horn=0x9000_0000_0000_0000
        default:
            m.kick=0xF000_E000_F000_0000
            m.snare=0x4040_5060_7089_F000
            m.bass=0x1080_1080_1085_F000
            m.chop=0x7151_7151_7171_F000
            m.fiddle=0xACA7_ACA7_ACA7_F012
            m.second=0x7000_0000_A000_F012
            m.third=0xC000_0000_0000_F012
            m.horn=0xB000_0000_0000_F000
        }
        return m
    }

    // 1:05  Round the back. Bass and guitar on one riff in a close with no
    // light in it, and then the horn follows them out there.
    private static func roundTheBack(_ line:Int)->Measure {
        var m=Measure()
        m.kick=0xF000_E000_F000_E000
        m.snare=0x0000_F000_0000_F002
        m.hat=0x30D3_30D3_30D3_30D3
        m.chop=0x0000_9000_0000_9000
        switch line {
        case 0:
            m.kit=0xF000_0000_0000_0000
            m.line=0x8087_080A_0807_5070
            m.bass=0x101E_0103_010E_D0E0
        case 1:
            m.line=0x8087_080A_0B0A_8070
            m.bass=0x101E_0103_0403_10E0
            m.fiddle=0x0000_0000_0706_40F0
        case 2:
            m.line=0x8086_080A_0806_5060
            m.bass=0x1011_0105_0101_00B0
        case 3:
            m.snare=0x0000_F000_0202_F046
            m.line=0x5057_0509_050B_0900
            m.bass=0x1018_0107_0108_0705
            m.fiddle=0x0000_0000_0007_0500
        case 4:
            m.kit=0xF000_4000_5000_4040
            m.line=0x8087_080A_0807_5070
            m.bass=0x101E_0103_010E_D0E0
            m.horn=0xC000_0A00_8007_0080
            m.lips=0x5000_0000_0000_0030
            m.fiddle=0x4000_0000_0000_0000
            m.third=0x8000_0000_0000_0000
        case 5:
            m.kit=0x5000_4000_5000_4040
            m.line=0x7075_070A_0707_5070
            m.bass=0x1013_0105_0101_5060
            m.horn=0xA000_7000_F000_0000
            m.lips=0x0000_4000_0000_0000
            m.fiddle=0x3000_0000_0000_0000
        case 6:
            m.kit=0x5000_4000_5000_4040
            m.line=0x6064_0608_0A08_6060
            m.bass=0x1013_0105_0107_3010
            m.horn=0xB000_0A00_8006_0080
            m.lips=0x5000_0000_0000_0030
            m.fiddle=0x4000_0000_0000_0000
            m.third=0x9000_0000_0000_0000
        default:
            m.kick=0xF000_E000_F000_0000
            m.snare=0x0000_F000_0056_789A
            m.line=0x5057_0509_050B_0900
            m.bass=0x1018_0107_0108_0705
            m.horn=0x9000_7090_B000_F000
            m.lips=0x0000_0000_5000_0000
            m.fiddle=0x5000_0000_0000_F012
            m.third=0x8000_0000_0000_F012
        }
        if line==1 || line==3 {
            m.second=m.fiddle
        } else if line==4 || line==6 {
            m.second=0x6000_0000_0000_0000
        } else if line==7 {
            m.second=0x3000_0000_0000_F034
        }
        return m
    }

    // Two tunes for the ceilidh. The first has the chorus's chords under it
    // on purpose, so it can come back later on top of the chorus.
    private static func reel(_ line:Int)->UInt64 {
        switch line {
        case 0,4:return 0x8BBC_DCB9_8646_89B9
        case 1,5:return 0x7AAB_CBA8_7535_78AC
        case 2,6:return 0x9BEB_979B_C9B8_9786
        case 3:return 0x5898_C898_B986_5689
        default:return 0xDCB9_89B8_6856_4044
        }
    }
    private static func turn(_ line:Int)->UInt64 {
        switch line {
        case 0,4:return 0xE0B9_79B9_E0B9_79BC
        case 1,5:return 0xD0B8_68B8_D0B8_68BC
        case 2,6:return 0xC0A7_57A7_C0A7_57AB
        case 3:return 0xB085_89B9_CB98_6856
        default:return 0xDCB9_89B8_6856_4044
        }
    }
    // Boom, chuck, and a "hey" from the hall every fourth bar.
    private static func floorboards(_ line:Int)->Measure {
        var m=Measure()
        m.kick=0xF000_C000_F000_C000
        m.hat=0x4060_4060_4060_4060
        m.chop=0xE0B0_E0B0_E0B0_E0B0
        m.bass=0x1000_5000_1000_5000
        if line==0 {m.kit=0xF000_0000_0000_0000}
        if line==3 {
            m.bass=0x1050_1050_1020_30B0
            m.words=0x0000_0000_0000_6000
        } else if line==7 {
            m.bass=0x1000_5000_8050_10B0
            m.words=0x0000_0000_0000_6000
        }
        return m
    }
    // The big fiddle holds the roots and fifths under both.
    private static func lowReel(_ chord:Int)->UInt64 {
        switch chord {
        case 6:return 0x4000_0000_8000_0000     // A
        case 2:return 0x3000_0000_7000_0000     // G
        case 7:return 0x7000_0000_4000_0000     // D
        default:return 0x8000_0000_5000_0000    // E
        }
    }

    // 1:38  The ceilidh, first tune. One fiddle, then two.
    private static func ceilidh(_ line:Int)->Measure {
        var m=floorboards(line)
        m.snare=(line&3)==3 ? 0x2292_2292_2292_99BC:0x2292_2292_2292_22A4
        m.feet=0x5000_6000_5000_6000
        m.fiddle=reel(line)
        m.third=lowReel(digit(chart(6),line*2))
        if line>3 {
            m.second=m.fiddle
            m.kit=line==4 ? 0xF000_0000_0000_0000:0x00D0_00D0_00D0_00E0
            m.lips=0x0070_0070_0070_0070
        }
        switch line {
        case 0:m.second=0x6000_0000_0000_0000
        case 1:m.second=0x5000_0000_0000_0000
        case 2:m.second=0x4000_0000_0000_0000
        case 3:m.second=0x5000_0000_7000_0000
        case 4,6:m.horn=0x0080_F080_F080_F0A0
        case 5:m.horn=0xF090_F090_F090_F0B0
        default:m.horn=0xF0A0_F0A0_F080_F000
        }
        return m
    }

    // 1:54  Strip the Willow, second tune. Both fiddles, the horn on a line
    // of its own, and the floor stamping three across everybody's four.
    private static func stripTheWillow(_ line:Int)->Measure {
        var m=floorboards(line)
        m.snare=(line&3)==3 ? 0x0090_0090_0290_99BC:0x0090_0090_0090_0092
        m.feet=line==7 ? 0xA000_6000_6000_6000:0x9000_6000_6000_6000
        m.fiddle=turn(line);m.second=m.fiddle
        if line>0 {m.kit=0x00D0_00D0_00D0_00E0}
        let chord=digit(chart(7),line*2)
        m.third=lowReel(chord)
        switch chord {
        case 7:m.horn=0x8000_0000_0000_9000
        case 6:m.horn=0xA000_0000_0000_9000
        case 2:m.horn=0x9000_0000_0000_8000
        default:m.horn=0x9000_0000_8000_6000
        }
        if line==7 {m.horn=0xA000_0000_F000_0000}
        m.lips=0x6000_0000_0000_0000
        return m
    }

    // 2:10  Last orders. The feet keep the three going and the band gets out
    // of the way. Senga has the tune, the horn has the regrets, and then
    // somebody counts it in again.
    private static func lastOrders(_ line:Int)->Measure {
        var m=Measure()
        m.kick=0x9000_0000_0000_0000
        m.hat=0x2020_2020_2020_2020
        m.feet=0x9000_6000_6000_6000
        switch line {
        case 0:
            m.kit=0xF000_0000_0000_0000
            m.fiddle=0xF000_0000_0000_0000
            m.second=0xF000_0000_0000_0000
            m.third=0xF000_0000_0000_0000
            m.bass=0x800A_0908_0070_5000
            m.chop=0xC000_0000_0000_0000
        case 1:
            m.bass=0x4005_0070_8000_0000
            m.horn=0x0000_0000_0050_8000
            m.lips=0x0000_0000_0060_6000
        case 2:
            m.bass=0x800A_0908_0050_3000
            m.chop=0xC000_0000_0000_0000
            m.horn=0xC000_0000_00B0_A000
            m.lips=0x3000_0000_0060_6000
            m.fiddle=0x4000_0000_0000_0000
            m.second=0x6000_0000_0000_0000
            m.third=0x9000_0000_0000_0000
        case 3:
            m.bass=0x1003_0050_8000_00B0
            m.horn=0x8000_0000_0070_8000
            m.lips=0x6000_0000_0060_0000
        case 4:
            m.bass=0x1003_0050_6050_3020
            m.chop=0xC000_0000_0000_0000
            m.horn=0xA000_00B0_C000_00E0
            m.lips=0x0000_0000_3000_0000
            m.fiddle=0x3000_0000_0000_0000
            m.second=0x8000_0000_0000_0000
            m.third=0x6000_0000_0000_0000
        case 5:
            m.bass=0x1003_0050_6050_3010
            m.chop=0xC000_0000_00D0_0000
            m.horn=0xB000_0000_9000_7000
            m.lips=0x0000_0000_6000_6000
            m.fiddle=0x5000_0000_0000_0000
            m.second=0x7000_0000_0000_0000
            m.third=0x3000_0000_0000_0000
        case 6:
            m.kick=0x9000_9000_9000_9000
            m.snare=0x0000_5000_0000_6000
            m.hat=0x3030_3030_3030_3030
            m.kit=0x3000_0000_3000_0000
            m.bass=0x1010_1010_1030_50B0
            m.chop=0x7151_7151_7151_7151
            m.horn=0x8000_00A0_B000_0000
            m.lips=0x0000_0000_5000_0000
            m.fiddle=0x9090_9090_9999_9999
            m.second=0x6060_6060_6666_6666
            m.third=0x7000_0000_0000_0000
            m.hall=0x5000_F000_5000_F000
            m.words=0x3000_0000_7000_0000
        default:
            m.kick=0xA000_A000_B000_0000
            m.snare=0x4040_6060_7878_9ABC
            m.hat=0x4040_4040_4040_4040
            m.kit=0x3000_3000_3000_3000
            m.bass=0x1010_1010_1111_123B
            m.chop=0x7171_7171_7777_7F00
            m.horn=0xC000_0000_F000_0056
            m.lips=0x5000_0000_0000_0000
            m.fiddle=0x5858_5858_5858_F000
            m.second=0x5858_5858_5858_F000
            m.third=0x8000_0000_0000_F012
            m.hall=0x50F0_50F0_50F0_7000
            m.words=0x3000_7000_8000_9000
        }
        return m
    }

    // 2:26  One for the road. The horn finally believes it and takes the
    // hook, the big fiddle goes with it, and the reel comes back over them.
    // The hall has to do its "aye, right" for it.
    private static func oneForTheRoad(_ line:Int)->Measure {
        var m=dance(line)
        m.fiddle=line==7 ? 0xDCB9_89B8_6856_4012:reel(line)
        m.third=line==7 ? 0x4000_0000_F000_0012:hook(line)
        m.horn=line==7 ? 0x8000_0000_F000_0056:chant(line)
        m.lips=0x7000_0000_0000_0000
        switch line&3 {
        case 0:m.second=line==0 ? 0xF000_0000_0000_0000:0x6000_0000_8000_0000
        case 1:m.second=line==1 ? 0:0x7000_0000_5000_0000
        case 2:m.second=line==2 ? 0:0x9000_0000_7000_0000
        default:m.second=line==3 ? 0:0x6000_0000_0000_F034
        }
        if (line&3)==3 {
            // The band stops, the reel does not.
            m.hall=line==3 ? 0x0000_7000_5000_F000:0x0000_7000_5000_F056
            m.words=line==3 ? 0x0000_4000_5000_0000:0x0000_4000_5000_0012
            m.feet=0x0000_B000_B000_0000
        } else if (line&3)<2 {
            m.hall=line==0 ? 0xF000_0000_7005_00F0:0x0000_0000_7005_00F0
            m.words=0x0000_0000_4005_0000
        }
        return m
    }

    // 2:43  Everybody. The lot of them, until bar 88 stops on a sixpence.
    // Then nothing but the hall, picking it up again in a kinder key.
    private static func everybody(_ line:Int)->Measure {
        var m=dance(line)
        m.fiddle=hook(line);m.second=thirds(line);m.third=hook(line)
        m.hall=chant(line);m.words=lyric(line)
        switch line {
        case 0,1,4,5:
            ayeRight(&m,false)
            if line==0 {m.horn=0xF000_0000_7005_00F0}
        case 2,6:
            m.horn=chant(line);m.lips=0
        case 3:
            ayeRight(&m,true)
            m.horn=0x9000_7000_5000_F000
            m.hall=0x9000_7000_5000_F056
            m.words=lyric(line)
        default:
            m.kick=0xF000_F000_0000_0000
            m.snare=0xF000_F000_0000_0000
            m.kit=0xF000_F000_0000_0000
            m.hat=0x0000_0000_3000_3000
            m.feet=0x0000_0000_5000_6000
            m.bass=0x1000_1F00_0000_0000
            m.chop=0xA000_AF00_0000_0000
            m.fiddle=0x4000_4F00_0000_0000
            m.second=0x6000_6F00_0000_0000
            m.third=0x4000_4F00_0000_0000
            m.horn=0x8000_8F00_0000_0000
            m.lips=0
            m.hall=0x8000_8F00_0000_0078
            m.words=0x3000_3000_0000_0012
        }
        return m
    }

    // 2:59  Hame. The same tune in C with every beat stamped on, and "aye,
    // right" on the same two notes it always had. Now they agree with it.
    private static func hame(_ line:Int)->Measure {
        var m=Measure()
        m.kick=0xF000_00A0_E000_00A0
        m.snare=0xB000_F000_B000_F000
        m.hat=0x5050_5050_5050_50C0
        m.kit=(line&3)==0 ? 0xF0D0_00E0_00D0_00E0:0x00D0_00E0_00D0_00E0
        m.feet=0x0000_8000_0000_8008
        m.chop=0xC000_C0D0_00D0_C0D0
        m.words=lyric(line)
        switch line {
        case 0,4:
            m.hall=0xA000_0000_F000_0078
            m.third=0x6000_0000_F000_0034
        case 1,5:
            m.hall=0xB000_0000_F000_0008
            m.third=0x7000_0000_F000_0004
        case 2,6:
            m.hall=0xDE00_C000_B000_7800
            m.third=0x9A00_8000_7000_3400
        case 3:
            m.hall=0xB000_7000_5000_0078
            m.third=0x7000_F000_0000_0034
        default:
            m.hall=0xA000_7000_5000_F000
            m.third=0x6000_F000_0000_0000
            m.words=0x3000_4000_5000_0000
        }
        switch line {
        case 0:
            m.bass=0x1030_5060_8050_6050
            m.fiddle=0x8000_0000_A000_8000
            m.second=0x6000_0000_8000_6000
        case 1:
            m.bass=0x3050_8050_3050_10C0
            m.fiddle=0x7000_0000_A000_C000
            m.second=0x5000_0000_7000_A000
        case 2:
            m.bass=0x1800_5000_3000_5B00
            m.fiddle=0xD000_0000_B000_9000
            m.second=0xB000_0000_9000_6000
            m.horn=0xC000_A000_8000_A000
        case 3:
            m.bass=0x1030_5060_5030_20B0
            m.fiddle=0xA0B0_C0A0_7000_5070
            m.second=0x7090_A070_5000_0000
            m.horn=0x0070_90B0_C0B0_9070
        case 4:
            m.bass=0x1030_5060_8050_30B0
            m.fiddle=0x68AD_A868_ABDB_A868
            m.second=0x6000_0000_8000_6000
        case 5:
            m.bass=0x1030_5070_8070_50B0
            m.fiddle=0x58C8_58C8_8CEC_8C8C
            m.second=0x5000_0000_7000_8000
        case 6:
            m.bass=0x1050_8000_1050_8000
            m.fiddle=0x9BDB_96B9_ACEC_A7CA
            m.second=0xB000_0000_A000_C000
            m.horn=0xD000_0000_B000_9000
        default:
            // Everybody off the last word but the people in the room.
            m.kick=0xF000_C000_F000_0000
            m.snare=0xF000_0000_0000_0000
            m.hat=0x3000_3000_3000_3000
            m.kit=0xF000_0000_0000_0000
            m.feet=0x0000_B000_B000_0000
            m.chop=0xD000_0000_0000_0000
            m.bass=0x1000_F000_0000_0000
            m.fiddle=0xD000_F000_0000_0000
            m.second=0xA000_F000_0000_0000
            m.horn=0xA000_7000_5000_F000
            m.lips=0x0000_1000_2000_0000
        }
        if line==0 || line==1 || line==4 || line==5 {ayeRight(&m,false)}
        return m
    }
}

// StageHands. Append this to the end of Clyde.swift, because it reads the
// private score. Clyde.hands(at:) says where everybody's hands are at a beat.
//
// The same beat always gives the same answer and nothing is kept between
// calls, so you can look ahead, skip about or run it backwards. Each call
// reads eight bars of the score once and then looks along them.
extension Clyde {
    /// Everybody's hands at one moment. Places are metres in that instrument's
    /// own axes, the ones at the top of aye.py. Everything moves smoothly but
    /// Stick.on, and is on the string, the valve or the skin when you hear it.
    ///
    /// active is 0 at rest and 1 playing, for blending to your own idle pose.
    struct StageHands {
        struct Bass {
            var active:Float=0
            /// Left hand. fret is frets from the nut and string is 0 for the
            /// lowest. press is 1 with the string held down, and 0 for an open
            /// string or a rest. left is the fingertip.
            var fret:Float=5,string:Float=0,press:Float=0
            var left=V3(-0.4955,0.0189,0.018)
            /// Right hand. pluck is -1 drawn back, 0 on the string and 1 through
            /// it. mute is 1 with the hand resting on the strings to stop them.
            var pluck:Float = -1,touch:Float=0,mute:Float=0
            var right=V3(0.005,0.0172,0.012)
            /// How much each string is moving, lowest first.
            var ring=SIMD4<Float>(repeating:0)
        }
        struct Guitar {
            var active:Float=0
            /// Left hand. fret is where the hand is. frets is what each string is
            /// stopped at, lowest first, 0 for open. Only six are used.
            var fret:Float=5,string:Float=2.5,press:Float=0
            var frets=SIMD8<Float>(repeating:5)
            var left=V3(-0.4354,0,0.018)
            /// Right hand. strum counts strings: 0 to 5 are the strings, less is
            /// above them and more is below. mute is the palm.
            var strum:Float=2.5,touch:Float=0,mute:Float=0
            var right=V3(0.008,0,0.022)
            var ring=SIMD8<Float>(repeating:0)
        }
        struct Horn {
            /// active is the horn up at the lips, blow is air going through it.
            var active:Float=0,blow:Float=0
            /// First, second and third, 1 is all the way down.
            var valves=V3(repeating:0)
            /// Where the top of a valve is, 0 to 2, for the finger on it.
            func button(_ i:Int)->V3 {
                V3(-0.013,0.0442-0.016*valves[i],0.172+0.026*Float(i))
            }
        }
        struct Fiddle {
            var active:Float=0
            /// Left hand. finger is 0 for an open string, then 1 to 4.
            var finger:Float=0,press:Float=0
            var left=V3(-0.294,0,-0.0044)
            /// Right hand. bow is the bit of hair on the string, 0 at the frog
            /// and 1 at the tip. string is 0 for G to 3 for E. touch is 1 with
            /// the hair on the string.
            var bow:Float=0.2,string:Float=1.5,touch:Float=0
            /// Where boxbow's own origin goes, and which way its stick points.
            var right=V3(-0.021,-0.146,0.063),stick=V3(0,1,0)
        }
        /// What a stick is on, or on its way to. click is one on the other.
        enum Drum {case snare,rim,rack,floor,hat,crash,click,air}
        struct Stick {
            var tip=V3(repeating:0),touch:Float=0,force:Float=0,on=Drum.air
        }
        struct Drums {
            var active:Float=0
            var left=Stick(tip:V3(-0.16,0.80,0.36)),right=Stick(tip:V3(0.06,0.80,0.36))
            /// kick is 1 with the beater on the head. hat is 1 with the hats shut.
            var kick:Float=0,hat:Float=1
            var leftToe=V3(-0.280,0.110,0.680),rightToe=V3(0.140,0.120,0.750)
        }
        var bass=Bass(),guitar=Guitar(),horn=Horn(),fiddle=Fiddle(),drums=Drums()
    }

    /// beat is Clyde's own, quarter beats from the top. Any size, it wraps.
    static func hands(at beat:Double)->StageHands {
        let pages=Pages(beat)
        var all=StageHands()
        all.bass=pages.bassist()
        all.guitar=pages.guitarist()
        all.horn=pages.trumpeter()
        all.fiddle=pages.fiddler()
        all.drums=pages.drummer()
        return all
    }

    // One digit of the score and when it sounds. With nothing there the code
    // is nought and the time is a long way off.
    private struct Cue {
        let step:Int,code:Int,at:Double
        var isNote:Bool {code>0 && code<15}
    }
    // Where a left hand is and how hard it is pressing. finger is for the
    // fiddle and frets are for the guitar.
    private struct Place {
        var fret:Float,string:Float,held:Float=0,finger:Float=0
        var frets=SIMD8<Float>(repeating:5)
    }
    // One thing the guitarist's right hand does, in strings and beats.
    private struct Strum {
        var from:Float=2.5,to:Float=2.5,way:Float=0,swing:Float=0
        var sweep:Float=0,palm:Float=0
    }
    private struct Hit {
        var on=StageHands.Drum.air,force:Float=0
    }
    // The hat pedal on one sixteenth: how shut it is as it sounds, what it
    // settles to, and whether that was a foot coming down on it.
    private struct Pedal {
        var used=false,at:Float=1,after:Float=1,stamp=false
    }

    // Eight bars of the score, a lane to a bar, with now in the fifth.
    private struct Pages {
        typealias Lanes=SIMD8<UInt64>
        let now:Double,step:Int,from:Int
        var kick=Lanes(repeating:0),snare=Lanes(repeating:0)
        var hat=Lanes(repeating:0),kit=Lanes(repeating:0)
        var bass=Lanes(repeating:0),chop=Lanes(repeating:0)
        var line=Lanes(repeating:0),fiddle=Lanes(repeating:0)
        var horn=Lanes(repeating:0),lips=Lanes(repeating:0)

        init(_ beat:Double) {
            // The same wrap as Clyde's own seek.
            let long=Clyde.length
            var at=beat.isFinite ? beat.truncatingRemainder(dividingBy:long):0
            if at<0 {at+=long}
            if at>=long {at=0}
            // step is the last sixteenth that has sounded, late ones included.
            var s=Int(at*4)
            if Pages.time(s)>at {s-=1}
            let bar=(s>>4)-4
            now=at;step=s;from=bar*16
            for i in 0..<8 {
                let m=Clyde.score((bar+i+Clyde.bars)%Clyde.bars)
                kick[i]=m.kick;snare[i]=m.snare;hat[i]=m.hat;kit[i]=m.kit
                bass[i]=m.bass;chop[i]=m.chop;line[i]=m.line
                fiddle[i]=m.fiddle;horn[i]=m.horn;lips[i]=m.lips
            }
        }

        // Looking along the score.

        static func time(_ step:Int)->Double {
            Double(step)*0.25+((step&1)==0 ? 0:Clyde.lean)
        }
        func code(_ row:Lanes,_ s:Int)->Int {
            let at=s-from
            if at<0 || at>127 {return 0}
            return Clyde.digit(row[at>>4],at&15)
        }
        // The last thing in a row at or before a sixteenth.
        func last(_ s:Int,_ row:Lanes)->Cue {
            let at=min(s-from,127)
            var i=at>>4,k=at&15
            while i>=0 {
                let bits=row[i]>>UInt64(60-4*k)
                if bits != 0 {
                    let back=bits.trailingZeroBitCount>>2
                    let t=from+i*16+k-back
                    let digit=Int((bits>>UInt64(4*back))&15)
                    return Cue(step:t,code:digit,at:Pages.time(t))
                }
                i-=1;k=15
            }
            return Cue(step:from-1,code:0,at:-1e6)
        }
        // And the first thing after one.
        func next(_ s:Int,_ row:Lanes)->Cue {
            let at=max(s+1-from,0)
            var i=at>>4,k=at&15
            while i<8 {
                let bits=row[i]<<UInt64(4*k)
                if bits != 0 {
                    let on=bits.leadingZeroBitCount>>2
                    let t=from+i*16+k+on
                    let digit=Int((bits<<UInt64(4*on))>>UInt64(60))
                    return Cue(step:t,code:digit,at:Pages.time(t))
                }
                i+=1;k=0
            }
            return Cue(step:from+128,code:0,at:1e6)
        }
        // Beats since one thing, until another and from one to the other.
        func since(_ c:Cue)->Float {Float(now-c.at)}
        func until(_ c:Cue)->Float {Float(c.at-now)}
        static func gap(_ a:Cue,_ b:Cue)->Float {Float(b.at-a.at)}

        func mode(_ c:Cue)->Int {
            Clyde.mode(((c.step>>4)+Clyde.bars)%Clyde.bars)
        }
        static func steps(_ hz:Float,_ over:Float)->Int {
            Int((12*log2(hz/over)).rounded())
        }

        // The shapes everything moves in.

        static func ease(_ x:Float)->Float {
            let t=min(max(x,0),1)
            return t*t*(3-2*t)
        }
        // Nought at both ends, quick off the first and gentle into the second.
        static func hop(_ x:Float)->Float {
            let t=min(max(x,0),1),s=1-t
            return 6.75*t*s*s
        }
        static func slide(_ a:Float,_ b:Float,_ t:Float)->Float {a+(b-a)*t}
        // Up in good time for the next thing, and down a while after the last.
        static func onstage(_ x:Float,_ y:Float)->Float {
            max(1-ease((x-3)/3),1-ease((y-1)/2.5))
        }
        // From nought to one as a hand comes back off the strings after a stop.
        static func calm(_ x:Float,_ all:Float)->Float {
            ease((x/min(all,1)-0.3)/0.45)
        }

        // A left hand between two notes. It keeps what it has for as long as it
        // can, lets go, moves, and is down again as the next one sounds.
        static func travel(_ a:Place,_ b:Place,_ grip:Float,_ y:Float,_ all:Float)->Place {
            let far=abs(b.fret-a.fret)+abs(b.string-a.string)
            let left=y/min(0.2+0.03*far,0.6*all)
            let go=ease((0.85-left)/0.65),land=ease(1-left*3)
            var c=b
            c.fret=slide(a.fret,b.fret,go)
            c.string=slide(a.string,b.string,go)
            c.finger=slide(a.finger,b.finger,go)
            c.frets=a.frets+(b.frets-a.frets)*go
            if far<0.01 {
                c.held=slide(grip,b.held,land)
            } else {
                let off=ease((1-left)*2.5)
                c.held=grip*(1-off)+b.held*land
            }
            return c
        }
        // Along a neck to just behind a fret.
        static func neck(_ nut:Float,_ scale:Float,_ fret:Float)->Float {
            nut+scale*(1-exp2((0.35-fret)/12))
        }
        // Across it to a string. They all spread out towards the bridge.
        static func bassString(_ s:Float,_ x:Float)->Float {
            slide(0.0285-0.0190*s,0.0160-0.01067*s,(0.168-x)/0.868)
        }
        static func guitarString(_ s:Float,_ x:Float)->Float {
            slide(0.02625-0.0105*s,0.0178-0.00712*s,(0.060-x)/0.650)
        }
        static func fiddleString(_ s:Float,_ x:Float)->Float {
            slide(0.0165-0.0110*s,0.0082-0.00547*s,-x/0.330)
        }

        // Bass.

        // Nothing is open but the bottom E, so the hand can nearly always stay
        // between the third fret and the seventh.
        func bassPlace(_ c:Cue)->Place {
            let bar=(c.step>>4)+Clyde.bars
            let chord=Clyde.harmony(bar*2+((c.step&15)>>3))
            let third=Self.steps(chord.third,1)
            var n=Self.steps(chord.root,41.203)
            switch c.code {
            case 2:n+=2
            case 3:n+=third
            case 4:n+=5
            case 5:n+=7
            case 6:n+=9
            case 7:n+=10
            case 8:n+=12
            case 9:n+=14
            case 10:n+=12+third
            case 11:n=Self.steps(Clyde.harmony(bar*2+2).root,41.203)-1
            case 12:n=Self.steps(Clyde.harmony(bar*2+2).root,41.203)+1
            case 13:n-=5
            case 14:n-=2
            default:break
            }
            // There is no string under the bottom E.
            if n<0 {n+=12}
            let string=n<8 ? 0:(n<13 ? 1:(n<18 ? 2:3))
            let fret=n-5*string
            // The hand waits over the third fret while the E rings.
            if fret==0 {return Place(fret:3,string:0)}
            return Place(fret:Float(fret),string:Float(string),held:1)
        }

        func bassist()->StageHands.Bass {
            let p=last(step,bass),n=next(step,bass),q=last(p.step-1,bass)
            let x=since(p),y=until(n),all=Self.gap(p,n)
            var hand=StageHands.Bass()
            hand.active=Self.onstage(x,y)

            // A stop lets go of whatever note was there.
            let held=p.isNote ? p:q
            var here=held.isNote ? bassPlace(held):Place(fret:5,string:0)
            let age=p.isNote ? x:Self.gap(q,p)
            var grip=here.held*(1-Self.ease((age-4)/1.5))
            if !p.isNote {grip*=1-Self.ease(x/0.15)}

            // The strings. A new note takes over from the old one.
            let fresh=p.isNote ? min(x/0.03,1):Self.ease(x/0.08)
            if p.isNote {hand.ring[Int(here.string)]=fresh*exp(-x/2.1)}
            if q.isNote {
                let old=Int(bassPlace(q).string)
                hand.ring[old]+=exp(-Self.gap(q,p)/2.1)*(1-fresh)
            }

            // Left hand.
            let idle=Self.ease((x-6)/4)
            here.fret=Self.slide(here.fret,5,idle)
            here.string=Self.slide(here.string,0,idle)
            var there=here
            there.held=grip
            if n.isNote {there=bassPlace(n)}
            let left=Self.travel(here,there,grip,y,all)
            let along=Self.neck(-0.699,0.864,left.fret)
            let across=Self.bassString(left.string,along)
            hand.fret=left.fret;hand.string=left.string;hand.press=left.held
            hand.left=V3(along,across,0.018-0.014*left.held)

            // Right hand. Up through the string, round and under the next one.
            let through=min(0.1,0.25*all),reach=min(0.14,0.3*all)
            let back=Self.ease((x-through)/min(0.3,0.35*all))
            var pluck:Float = -Self.calm(x,all),mute:Float=0,lift:Float=0
            if p.isNote {
                let u=min(x/through,1)
                pluck=u*(2-u)-2*back
                lift=0.04*back*(1-back)
            } else if p.code==15 {
                mute=1+pluck
            }
            let near=max(1-y/reach,0)
            hand.pluck=Self.slide(pluck,0,near*near)
            hand.mute=Self.slide(mute,n.code==15 ? 1:0,Self.ease(near))
            let tap=Self.slide(1-Self.ease(x/0.06),1,Self.ease(1-y/0.06))
            hand.touch=max(tap,hand.mute)
            let room=min(0.5,all-reach-through)
            let over=Self.ease(1-(y-reach)/room)
            let string=Self.slide(here.string,there.string,over)
            let high:Float=Self.bassString(string,0.005)+0.009*hand.pluck
            hand.right=V3(0.005,high,0.012*(1-hand.touch)+lift)
            return hand
        }

        // Guitar.

        // The riff in the fifth scene has the low strings to itself.
        func tuned(_ s:Int)->Bool {line[(s-from)>>4] != 0}
        static func tuning(_ i:Int)->Float {
            switch i {
            case 0:return 82.407
            case 1:return 110
            case 2:return 146.832
            case 3:return 195.998
            case 4:return 246.942
            default:return 329.628
            }
        }
        func guitarPlace(_ c:Cue)->Place {
            if tuned(c.step) {
                let hz:Float=Clyde.low(c.code,mode(c))*0.5
                let fret=Float(Self.steps(hz,110))
                return Place(fret:fret,string:1,held:1,frets:SIMD8<Float>(repeating:fret))
            }
            // A strum on the last two sixteenths already has the next chord.
            let bar=(c.step>>4)+Clyde.bars,at=c.step&15
            let chord=Clyde.harmony(at>13 ? bar*2+2:bar*2+(at>>3))
            var frets=SIMD8<Float>(repeating:0),sum:Float=0,count:Float=0
            for i in 0..<6 {
                let hz:Float=i<4 ? chord.low[i]:chord.high[i-4]
                let fret=Float(Self.steps(hz,Self.tuning(i)))
                frets[i]=fret
                if fret>0 {sum+=fret;count+=1}
            }
            // The middle of the fingers that are down.
            return Place(fret:sum/max(count,1),string:2.5,held:c.code<4 ? 0.35:1,frets:frets)
        }
        // How hard the left hand still presses, x beats into a strum. Letting go
        // is what stops the chord, so it goes when the sound does.
        func squeeze(_ c:Cue,_ x:Float)->Float {
            let tired=1-Self.ease((x-5)/1.5)
            if tuned(c.step) {return tired}
            var stop:Float=0.3
            switch c.code {
            case 1...3:return 0.35*tired
            case 4...6:stop=0.1475
            case 7...9:stop=0.173
            case 10,11:stop=0.413
            case 12,13:stop=5
            default:break
            }
            return Self.slide(1,0.35,Self.ease((x-stop)/0.08))*tired
        }
        func strum(_ c:Cue)->Strum {
            var k=Strum()
            if c.code==0 {return k}
            let hit=code(chop,c.step),note=code(line,c.step)
            if hit==15 || (hit==0 && note==15) {
                k.palm=1
                return k
            }
            let first:Float=tuned(c.step) ? 3:0
            k.from=first;k.to=5;k.way=1;k.sweep=(5-first)*0.00472
            switch hit {
            case 0:
                // One string of the riff, down on the even ones and up on the odd.
                k.from=1;k.to=1;k.sweep=0;k.swing=0.8
                if (c.step&1)==1 {k.way = -1}
            case 1...3:
                k.swing=1.2+0.3*Float(hit);k.sweep=(5-first)*0.00295
            case 4...6:
                k.from=5;k.to=2;k.way = -1
                k.swing=1.5+0.4*Float(hit-3);k.sweep=0.01416
            case 7...9:
                k.swing=2+0.6*Float(hit-6)
            case 10,11:
                k.swing=Float(hit)-6
            case 12,13:
                k.swing=Float(hit)-7.5;k.sweep=(5-first)*0.01377
            default:
                k.from=0;k.to=1;k.swing=1.2;k.sweep=0.00472;k.palm=1
            }
            // The riff and a stab together: its string first, then on through.
            if hit>0,note>0,note<15 {k.from=1}
            return k
        }
        // How much each string moves, x beats after a strum.
        func shimmer(_ c:Cue,_ x:Float)->SIMD8<Float> {
            var out=SIMD8<Float>(repeating:0)
            if !c.isNote {return out}
            var low=tuned(c.step) ? 3:0,high=5
            var each:Float=0.00472,hold:Float=1.77,stop:Float=99
            switch c.code {
            case 1...3:each=0.00295;hold=0.022
            case 4...6:low=2;stop=0.1475
            case 7...9:stop=0.173
            case 10,11:stop=0.413
            case 12,13:each=0.01377;hold=3.15
            default:low=0;high=1;hold=0.177
            }
            let upward=c.code>3 && c.code<7
            let choked:Float=exp(-max(x-stop,0)/0.03)
            for i in low...high {
                let order=upward ? high-i:i-low
                let t:Float=x-Float(order)*each
                if t>0 {out[i]=min(t/0.03,1)*exp(-t/hold)*choked}
            }
            return out
        }

        func guitarist()->StageHands.Guitar {
            let both=chop|line
            let p=last(step,both),n=next(step,both)
            let x=since(p),y=until(n),all=Self.gap(p,n)
            var hand=StageHands.Guitar()
            hand.active=Self.onstage(x,y)

            // Right hand. Over the strings as fast as you hear them, on past, and
            // back round to whichever side the next one starts from.
            let k=strum(p),j=strum(n)
            let past=min(0.12,0.22*all),reach=min(0.2,0.3*all)
            let on:Float=k.sweep>0 ? min(x/k.sweep,1):1
            let u=min(max((x-k.sweep)/past,0),1)
            let beyond:Float=k.way*k.swing*u*(2-u)
            var s=Self.slide(k.from,k.to,on)+beyond
            s=Self.slide(s,2.5,Self.ease((x-2)/2))
            let room=max(min(0.6,all-reach-past-k.sweep),0.05)
            let start:Float=j.from-j.way*j.swing
            s=Self.slide(s,start,Self.ease(1-(y-reach)/room))
            let near=max(1-y/reach,0)
            s+=j.way*j.swing*near*near
            let palm:Float=k.palm*(1-Self.calm(x,all))
            hand.mute=Self.slide(palm,j.palm,Self.ease(1-y/min(0.1,0.3*all)))
            let picked=1-Self.ease((x-k.sweep)/0.06)
            let tap=Self.slide(picked,1,Self.ease(1-y/0.05))
            hand.strum=s;hand.touch=max(tap,hand.mute)
            hand.right=V3(0.008,Self.guitarString(s,0.008),0.022*(1-hand.touch))

            // Left hand. It follows the riff while there is one, else the chords.
            var row=chop
            for i in 0..<8 where line[i] != 0 {row[i]=line[i]}
            let a=last(step,row),b=next(step,row),c=last(a.step-1,row)
            let t=since(a)
            let held=a.isNote ? a:c
            var here=held.isNote ? guitarPlace(held):Place(fret:5,string:2.5)
            var grip:Float=0
            if a.isNote {
                grip=squeeze(a,t)
            } else if a.code==15,c.isNote {
                grip=min(squeeze(c,Self.gap(c,a)),0.35)*(1-Self.ease(t-0.5))
            }
            let idle=Self.ease((t-6)/4)
            here.fret=Self.slide(here.fret,5,idle)
            here.string=Self.slide(here.string,2.5,idle)
            here.frets+=(SIMD8<Float>(repeating:5)-here.frets)*idle
            var there=here
            there.held=b.code==15 ? min(grip,0.35):grip
            if b.isNote {there=guitarPlace(b)}
            let left=Self.travel(here,there,grip,until(b),Self.gap(a,b))
            let along=Self.neck(-0.588,0.648,left.fret)
            let across=Self.guitarString(left.string,along)
            hand.fret=left.fret;hand.string=left.string
            hand.frets=left.frets;hand.press=left.held
            hand.left=V3(along,across,0.018-0.014*left.held)

            // The strings, from the chords and then from the riff.
            let d=last(step,chop),e=last(d.step-1,chop)
            let fading=1-Self.ease(since(d)/0.04)
            hand.ring=shimmer(d,since(d))+shimmer(e,Self.gap(e,d))*fading
            let f=last(step,line),g=last(f.step-1,line)
            var hum:Float=0
            if f.isNote {hum=min(since(f)/0.03,1)*exp(-since(f)/0.67)}
            if g.isNote {
                hum+=exp(-Self.gap(g,f)/0.67)*(1-Self.ease(since(f)/0.04))
            }
            if d.step>f.step,!tuned(d.step) {hum*=fading}
            hand.ring[1]+=hum
            return hand
        }

        // Horn.

        // Fingers for a B flat trumpet, by semitones over the A below middle C.
        func fingers(_ c:Cue)->V3 {
            switch Self.steps(Clyde.low(c.code,mode(c)),220) {
            case 2:return V3(1,1,1)                 // B
            case 3:return V3(1,0,1)                 // C
            case 4,9,21:return V3(0,1,1)            // C sharp, F sharp
            case 5,10,14,22:return V3(1,1,0)        // D, G, B
            case 0,7,12,16,19:return V3(0,1,0)      // A, E, upper C sharp
            case 15:return V3(1,0,0)                // upper C
            default:return V3(0,0,0)                // F, upper D
            }
        }
        // The horn x beats into a note, if nothing else comes along.
        func blown(_ c:Cue,_ x:Float)->StageHands.Horn {
            var out=StageHands.Horn(active:1,blow:1,valves:fingers(c))
            if code(lips,c.step)==4 {
                // Off the end of it with the valves half down.
                let over=Self.ease((x-0.33)/0.15)
                out.blow=1-over
                out.valves+=(V3(repeating:0.5)-out.valves)*over
                out.valves*=1-Self.ease((x-0.9)/0.4)
                out.active=1-Self.ease((x-2)/1.5)
            }
            return out
        }
        func trumpeter()->StageHands.Horn {
            let p=last(step,horn),n=next(step,horn),q=last(p.step-1,horn)
            let x=since(p),y=until(n),all=Self.gap(p,n)
            var out=StageHands.Horn()
            if p.isNote {
                out=blown(p,x)
            } else if p.code==15,q.isNote {
                out=blown(q,Self.gap(q,p))
                out.blow*=1-Self.ease(x/0.12)
                out.valves*=1-Self.ease((x-0.4)/0.4)
                out.active*=1-Self.ease((x-1.5)/1.5)
            }
            if n.isNote {
                // Valves just ahead of the note, and a tongue between two of them.
                let move=Self.ease(1-y/min(0.12,0.5*all))
                out.valves+=(fingers(n)-out.valves)*move
                out.blow*=1-0.35*Self.hop(y/0.12)
                out.blow=Self.slide(out.blow,1,Self.ease(1-y/0.06))
                out.active=max(out.active,1-Self.ease((y-0.5)/1.5))
            }
            return out
        }

        // Fiddle. This is the first fiddle's line.

        func fiddlePlace(_ c:Cue)->Place {
            let n=Self.steps(Clyde.note(c.code,mode(c)),195.998)
            let string=n<14 ? 1:(n<21 ? 2:3)
            let stop=n-7*string
            // First finger waits over the string while it is open.
            if stop==0 {return Place(fret:2,string:Float(string))}
            let finger=min((stop+1)/2,4)
            return Place(fret:Float(stop),string:Float(string),held:1,finger:Float(finger))
        }
        // Which way the bow goes, 1 for down. The first note of a bar is down
        // and it is turn about from there. An odd bar slurs its last two, so the
        // next can start down as well, and long lone notes take a bar each way.
        func bowing(_ c:Cue)->(way:Float,slurred:Bool) {
            let row=fiddle[(c.step-from)>>4],k=c.step&15
            // One bit for every digit that is there, and one for every F.
            var some=row|(row>>1),full=row&(row>>1)
            some|=some>>2
            full&=full>>2
            let ones:UInt64=0x1111_1111_1111_1111
            let marks=some&ones,stops=full&ones
            let notes=marks&(~stops)
            let count=notes.nonzeroBitCount
            if count==1,k==0,stops==0 {
                return (((c.step>>4)&1)==0 ? 1:-1,false)
            }
            // Both of these can shift the whole row away, which leaves nothing.
            let before=(notes>>UInt64(64-4*k)).nonzeroBitCount
            let rest=marks<<UInt64(4*k+4)
            let odd=(count&1)==1 && before>0 && rest==0
            let slurred=odd && last(c.step-1,fiddle).isNote
            let turns=slurred ? before-1:before
            return ((turns&1)==0 ? 1:-1,slurred)
        }
        // How much of the bow a note this long gets.
        static func share(_ beats:Float)->Float {0.9*beats/(beats+1.8)}
        // Where on the bow a ends and b begins. It is the same place, unless the
        // bow has to come off the string and go the same way again.
        func turn(_ a:Cue,_ b:Cue,_ c:Cue)->(end:Float,start:Float,lifted:Bool) {
            let before=min(Self.gap(a,b),8),after=min(Self.gap(b,c),8)
            let middle:Float=0.45
            if a.isNote,b.isNote {
                let one=bowing(a),two=bowing(b)
                if two.slurred {return (middle,middle,false)}
                let half:Float=0.5*Self.share(0.5*(before+after))
                return (middle+one.way*half,middle-two.way*half,one.way==two.way)
            }
            var end:Float=0.2,start:Float=0.2
            if a.isNote {end=middle+0.5*bowing(a).way*Self.share(before)}
            if b.isNote {start=middle-0.5*bowing(b).way*Self.share(after)}
            return (end,start,false)
        }

        func fiddler()->StageHands.Fiddle {
            let p=last(step,fiddle),n=next(step,fiddle)
            let q=last(p.step-1,fiddle),m=next(n.step,fiddle)
            let x=since(p),y=until(n),all=Self.gap(p,n)
            var hand=StageHands.Fiddle()
            hand.active=p.isNote ? 1:Self.onstage(x,y)

            // Left hand. A note is held for as long as it is tied.
            let held=p.isNote ? p:q
            var here=held.isNote ? fiddlePlace(held):Place(fret:2,string:1.5)
            var grip=here.held
            if !p.isNote {
                grip*=1-Self.ease(x/0.15)
                let idle=Self.ease((x-6)/4)
                here.fret=Self.slide(here.fret,2,idle)
                here.string=Self.slide(here.string,1.5,idle)
                here.finger*=1-idle
            }
            var there=here
            there.held=grip
            if n.isNote {there=fiddlePlace(n)}
            let left=Self.travel(here,there,grip,y,all)
            let along:Float = -0.330*exp2(-left.fret/12)
            let board:Float = -0.013+0.0364*(along+0.200)
            hand.finger=left.finger;hand.press=left.held
            hand.left=V3(along,Self.fiddleString(left.string,along),board+0.012*(1-left.held))

            // The bow.
            let old=turn(q,p,n),new=turn(p,n,m)
            var bow:Float=0,string=here.string,touch:Float=1
            if p.isNote {
                let off=min(0.3,0.4*all)
                let u=min(x/(new.lifted ? all-off:all),1)
                bow=Self.slide(old.start,new.end,0.5*u+0.5*Self.ease(u))
                if n.isNote {
                    let cross=Self.ease(1-y/min(0.12,0.5*all))
                    string=Self.slide(string,there.string,cross)
                }
                if new.lifted {
                    let back=Self.ease(1-y/off)
                    bow=Self.slide(bow,new.start,back)
                    touch=1-min(6*back*(1-back),1)
                }
            } else {
                let drift=Self.ease((x-2)/2)
                bow=Self.slide(old.end,0.2,drift)
                string=Self.slide(string,1.5,drift)
                touch=1-Self.ease(x/0.1)
                if n.isNote {
                    let ready=Self.ease((1-y/min(0.6,0.5*all))*1.25)
                    bow=Self.slide(bow,new.start,ready)
                    string=Self.slide(string,there.string,ready)
                    touch=Self.slide(touch,1,Self.ease(1-y/min(0.12,0.3*all)))
                }
            }
            hand.bow=bow;hand.string=string;hand.touch=touch

            // It tips over the bridge to miss the strings on either side.
            let side=string-1.5
            let tilt:Float=side*0.326
            let way=V3(0,cos(tilt),sin(tilt))
            let up=V3(0,-way.z,way.y)
            let dip:Float=0.0016+0.002*side*side
            let meet=V3(-0.021,-0.01065*side,-dip)
            let hair:Float=0.020+0.630*bow,clear:Float=0.0246+0.04*(1-touch)
            hand.stick=way
            hand.right=meet+up*clear-way*hair
            return hand
        }

        // Drums.

        // Is this a bar where the sticks are counting? That is any 1, 2 or 3.
        func counting(_ s:Int)->Bool {
            let at=s-from
            if at<0 || at>127 {return false}
            let row=kit[at>>4]
            let some=row|(row>>1)
            let small=some&(~(some>>2))
            let ones:UInt64=0x1111_1111_1111_1111
            return (small&ones) != 0
        }
        // Who hits what on one sixteenth. Two snares running make a roll, right
        // hand on the even ones. Otherwise the left has the snare and the right
        // has the hats, unless it is counting. The cowbell is a stick on the rim,
        // and a stick click on top of a snare is a rim shot.
        func hits(_ s:Int)->(left:Hit,right:Hit) {
            let drum=code(snare,s),tap=code(hat,s),bit=code(kit,s)
            let roll=drum>0 && (code(snare,s-1)>0 || code(snare,s+1)>0)
            var left=Hit(),right=Hit()
            switch bit {
            case 1...3:
                if drum==0 {
                    right=Hit(on:.click,force:0.33*Float(bit))
                    left=right
                }
            case 4...6:right=Hit(on:.rim,force:0.33*Float(bit-3))
            case 7...9:right=Hit(on:.rack,force:0.33*Float(bit-6))
            case 10...12:right=Hit(on:.floor,force:0.33*Float(bit-9))
            case 15:right=Hit(on:.crash,force:1)
            default:break
            }
            let free=right.on == .air
            if drum>0 {
                var hit=Hit(on:.snare,force:Float(drum)*(1/15))
                if bit>0,bit<4 {hit.on = .rim}
                if roll,free,(s&1)==0 {right=hit} else {left=hit}
            }
            if tap>0,free,!roll,!counting(s) {
                right=Hit(on:.hat,force:Float(tap)*(1/15))
            }
            return (left,right)
        }
        func hit(_ s:Int,_ right:Bool)->Hit {
            let both=hits(s)
            return right ? both.right:both.left
        }
        // Where the tip lands. The two hands keep a little apart on the snare.
        static func spot(_ h:Hit,_ right:Bool)->V3 {
            let side:Float=right ? 0.022:-0.022
            switch h.on {
            case .snare:return V3(side-0.070,0.662,0.450)
            case .rim:return V3(side-0.070,0.672,0.325)
            case .rack:return V3(side+0.030,0.848,0.890)
            case .floor:return V3(0.470,0.602,0.440)
            case .hat:
                // Loud ones on the edge and quiet ones on the flat.
                return h.force>0.36 ? V3(-0.420,0.918,0.330):V3(-0.440,0.926,0.400)
            case .crash:return V3(-0.330,1.176,0.715)
            case .click:
                return right ? V3(-0.045,1.130,0.420):V3(0.045,1.115,0.430)
            case .air:
                return right ? V3(0.06,0.80,0.36):V3(-0.16,0.80,0.36)
            }
        }
        func stick(_ right:Bool)->StageHands.Stick {
            var a=step,b=step+1
            while a>step-9,hit(a,right).on == .air {a-=1}
            while b<step+9,hit(b,right).on == .air {b+=1}
            let p=hit(a,right),n=hit(b,right)
            var x:Float=99,y:Float=99
            if p.on != .air {x=Float(now-Self.time(a))}
            if n.on != .air {y=Float(Self.time(b)-now)}

            // Off the last one and on to the next, by way of home if there is time.
            let r=min(0.9,x+y)
            let after=1-Self.ease(x/r),before=1-Self.ease(y/r)
            let home=Self.spot(Hit(),right)
            var out=StageHands.Stick(tip:home)
            out.tip+=(Self.spot(p,right)-home)*after
            out.tip+=(Self.spot(n,right)-home)*before
            // Loud ones come from higher up.
            let bounce:Float=0.02+0.12*p.force,windup:Float=0.03+0.2*n.force
            let room=min(1.1*(x+y),1)
            let up:Float=bounce*Self.hop(x/r)+windup*Self.hop(y/r)
            out.tip+=V3(0,1,-0.45)*(up*room)
            out.touch=Self.slide(1-Self.ease(x/0.07),1,Self.ease(1-y/0.03))
            out.force=p.force*after+n.force*before
            if before>after {out.on=n.on} else if after>0.5 {out.on=p.on}
            return out
        }
        // The left foot. It has the tambourine, which hangs on the hat stand,
        // and any hat on an eighth that both hands are too busy for.
        func pedal(_ s:Int)->Pedal {
            let tap=code(hat,s),bit=code(kit,s)
            let shake=bit==13 || bit==14
            let rest:Float=tap>11 ? 0:1
            if tap>0,hits(s).right.on == .hat {
                return Pedal(used:true,at:rest,after:rest,stamp:shake && tap<12)
            }
            if shake || (tap>0 && (s&1)==0) {
                return Pedal(used:true,at:1,after:rest,stamp:true)
            }
            return Pedal()
        }
        func hats()->Float {
            var a=step,b=step+1
            while a>step-16,!pedal(a).used {a-=1}
            while b<step+12,!pedal(b).used {b+=1}
            let p=pedal(a),n=pedal(b)
            var x:Float=99,y:Float=99
            if p.used {x=Float(now-Self.time(a))}
            if n.used {y=Float(Self.time(b)-now)}
            let all=x+y
            // Open until the next one, though nobody holds them open for ever.
            var shut=Self.slide(p.at,p.after,Self.ease(x/0.1))
            shut=Self.slide(shut,1,Self.ease(x-2))
            shut=Self.slide(shut,n.at,Self.ease(1-y/min(0.2,0.5*all)))
            if n.stamp {shut*=1-0.8*Self.hop(y/min(0.45,0.8*all))}
            return shut
        }

        func drummer()->StageHands.Drums {
            var out=StageHands.Drums()
            let skins=kick|snare,tin=hat|kit
            let struck=skins|tin
            out.active=Self.onstage(since(last(step,struck)),until(next(step,struck)))
            out.left=stick(false);out.right=stick(true)

            // The toe lifts, and is back on the pedal as the beater lands.
            let p=last(step,kick),n=next(step,kick)
            let x=since(p),y=until(n),all=Self.gap(p,n)
            let gone=max(1-x/min(0.35,0.5*all),0)
            let near=max(1-y/min(0.2,0.4*all),0)
            out.kick=Self.slide(gone*gone,1,near*near)
            let lift:Float=Self.hop(y/min(0.45,0.8*all))*min(1.5*all,1)
            out.rightToe=V3(0.140,0.120+0.035*lift,0.750)

            out.hat=hats()
            out.leftToe=V3(-0.280,0.110+0.030*(1-out.hat),0.680)
            return out
        }
    }
}
