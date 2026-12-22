import Foundation
import simd

// The Platers' Hall with people in it, for "Just the Wan" on Slipway 98.5.
//
// There is no recording of a crowd in here. There are sixteen throats, and
// talking, laughing, rising, roaring and singing are all things the same
// sixteen people do. When they want another go they sing the hook at you,
// because "just the one" is what the tune is about.
//
// The band is in Clyde and nothing here keeps time for it. The room claps
// with the snare or with the hall on the record, and sings only the bars that
// hall sings, once you have mixed it well enough for them to join in.
//
// Nothing allocates or locks, init included. ENCORE-NOTES.md has the wiring,
// the levels and the checks.
struct Encore {
    // audience is how much of the room gets to you. stage is the PA, a gain
    // and a pan. energy is how into it they are.
    struct Field {
        var audience:Float=0
        var stage:V2 = .zero
        var energy:Float=0
        var beat:Float=0
        var playing:Bool=false
        var events:Int=0
        var id:Int=0
    }

    private typealias V4=SIMD4<Float>
    private typealias V8=SIMD8<Float>
    private typealias V16=SIMD16<Float>
    private typealias V64=SIMD64<Float>

    // Partials in Hz, how fast each dies per second, how loud each is, and
    // how long until there is nothing left worth working out.
    private struct Stuff {
        let hz:V4,fall:V4,loud:V4,last:Float
        init(_ hz:V4,_ fall:V4,_ loud:V4,_ last:Float) {
            self.hz=hz;self.fall=fall;self.loud=loud;self.last=last
        }
    }

    // Four things to hit, four partials each. Thing n has lanes n, n+4, n+8
    // and n+12. A knock only ever pushes a partial, so nothing jumps.
    private struct Rack {
        var swing=V16.zero,rush=V16.zero,turn=V16.zero,keep=V16.zero
        var l=V4(repeating:1),r=V4(repeating:1),busy:Float=0

        @inline(__always) mutating func ring()->V4 {
            swing+=turn*rush
            rush-=turn*swing
            swing*=keep
            rush*=keep
            let half:V8=swing.lowHalf+swing.highHalf
            return half.lowHalf+half.highHalf
        }
        mutating func strike(_ thing:Int,_ stuff:Stuff,_ force:Float,_ pitch:Float,_ dt:Float) {
            for p in 0..<4 {
                let i=thing+4*p
                let spin:Float=min(stuff.hz[p]*pitch*dt,0.42)
                turn[i]=2*sin(Float.pi*spin)
                keep[i]=exp(-dt*stuff.fall[p])
                rush[i]+=force*stuff.loud[p]
            }
            busy=max(busy,stuff.last)
        }
        mutating func stand(_ thing:Int,_ at:V2) {l[thing]=at.x;r[thing]=at.y}
        mutating func tidy(_ on:Float) {
            if busy>0 {
                busy-=on
                if busy<=0 {swing=V16.zero;rush=V16.zero}
            }
        }
    }

    // Three people who can whistle with their fingers, and one microphone
    // that has started to.
    private struct Pipes {
        var phase=V4.zero,step=V4.zero,now=V4.zero,goal=V4.zero
        var l=V4(repeating:1),r=V4(repeating:1),on=false

        @inline(__always) mutating func hum(_ ease:Float)->V2 {
            phase+=step
            phase-=floor(phase)
            now+=(goal-now)*ease
            let v:V4=Encore.wave(phase)*now
            return V2(dot(v,l),dot(v,r))
        }
        mutating func stand(_ i:Int,_ at:V2) {l[i]=at.x;r[i]=at.y}
        mutating func tidy() {
            on=Encore.most(goal)>0 || Encore.most(now)>0.000003
            if !on {now=V4.zero}
        }
    }

    // 4096 floats held inside the struct, for the walls. No heap.
    private struct Bay {var a=V64.zero,b=V64.zero,c=V64.zero,d=V64.zero}
    private struct Row {var a=Bay(),b=Bay(),c=Bay(),d=Bay()}
    private struct Hall {var a=Row(),b=Row(),c=Row(),d=Row()}

    // What the game says, and where we have got to.
    private var audience:Float=0,close:Float=0,gate:Float=0
    private var stageTo=V2.zero,stage=V2.zero
    private var energyTo:Float=0,energy:Float=0
    private var playing=false,beatTo:Float=0,pulse:Float=0,counted=0
    private var seen=0,due=0,asleep=true
    private var tick=0,pace:Float=0,thick:Float=1,seed:UInt32=118_118

    // The mood. night is 0 before the tune, 1 during it and 2 after.
    private var night=0,hush:Float=0,chat:Float=0
    private var roar:Float=0,roarHold:Float=0,roarFade:Float=0.5
    private var applause:Float=0,clapHold:Float=0
    private var lift:Float=0,liftTo:Float=0,glow:Float=0,after:Float=0
    // Something they are singing without the band: 1 asking, 2 humming.
    private var own=0,ownAt:Float=0,ownStep=0

    // Sixteen throats in eight pairs. Lane i is a low voice and lane i+8 is
    // whoever they came with, and a pair shares a mouth and a seat.
    private let born=V16(lowHalf:V8(104,118,97,126,110,133,101,121),
                         highHalf:V8(196,214,232,185,247,205,222,190))
    private let seats=V8(-0.95,-0.4,0.45,0.95,-0.7,-0.15,0.2,0.7)
    private var phase=V16(lowHalf:V8(0.03,0.61,0.27,0.84,0.45,0.12,0.73,0.38),
                          highHalf:V8(0.91,0.19,0.55,0.07,0.67,0.33,0.79,0.49))
    private var step=V16(repeating:0.003),slope=V16(repeating:83)
    private var bowlWas=V16.zero,loud=V16.zero,want=V16.zero
    private var pull=V16(repeating:70),pullStep=V16.zero
    private var pitch=V16(repeating:150),aim=V16(repeating:150)
    private var glide=V16(repeating:10),drift=V16.zero
    private var shape=V16(lowHalf:V8(repeating:500),highHalf:V8(repeating:1300))
    private var shapeTo=V16(lowHalf:V8(repeating:500),highHalf:V8(repeating:1300))
    private var tight=V16(lowHalf:V8(repeating:0.28),highHalf:V8(repeating:0.2))
    private var tightTo=V16(lowHalf:V8(repeating:0.28),highHalf:V8(repeating:0.2))
    private var breath=V8.zero,gust=V8(repeating:1),huff=V8.zero
    private var wait=V8(0.1,0.35,0.7,0.2,0.5,0.9,1.2,2.4)
    private var turn=SIMD8<Int32>(0,8,0,8,8,0,0,8)
    // left counts down a laugh or up a whoop, and over 20 it is a cough. ajar
    // is a mouth mid syllable.
    private var ajar=SIMD8<Int32>.zero,left=SIMD8<Int32>.zero
    private var singing=SIMD8<Int32>.zero,tuning=false
    private var lipsA=V16.zero,lipsB=V16.zero
    private var c1=V16.zero,c2=V16.zero,c3=V16.zero
    private var lefts=V16.zero,rights=V16.zero

    // Eight bands of noise. 0 to 4 are hands, 5 is paper, 6 is the PA and 7
    // is shoes on the floor.
    private let handPitch=V8(1180,1560,980,1890,1370,4300,1900,105)
    private let handLoose=V8(0.8,0.75,0.85,0.8,0.7,0.9,1.1,1)
    private let handSeat=V8(-0.85,0.8,-0.35,0.45,0.05,0.12,0,0)
    private let quick=V8(1600,1500,1700,1800,1500,2500,2600,160)
    private let fall=V8(190,165,210,180,200,150,420,22)
    private var handHz=V8(1180,1560,980,1890,1370,4300,1900,105)
    private var haste=V8.zero,dying=V8.zero,puff=V8.zero,gain=V8.zero
    private var handA=V8.zero,handB=V8.zero
    private var d1=V8.zero,d2=V8.zero,d3=V8.zero
    private var handL=V8.zero,handR=V8.zero
    private var clapLeft=SIMD8<Int32>.zero,clapDue=V8.zero,clapHard:Float=0

    // rack is the sticks, a plank, the desk and the floor. strings is the big
    // fiddle on its stand, C G D and A, singing back at whoever is loudest.
    private var rack=Rack(),strings=Rack()
    private let sympathy=V16(lowHalf:V8(1,1,0.8,0.6,0.7,0.6,0.5,0.35),
                             highHalf:V8(0.45,0.35,0.25,0.18,0.25,0.2,0.14,0.1))
    private var creakRest:Float=3,creakWait:Float=0,creakPitch:Float=1
    private var slip=0,slips=0,stamps=0,stampWait:Float=0,stampHard:Float=0
    private var crackle:Float=0,holes=0,holeWait:Float=0,howl:Float=0

    private var pipes=Pipes(),pipeHz=V4(repeating:1500),pipeTo=V4(repeating:1500)
    private var pipeLoud=V4.zero,tone=V4(repeating:1800),blowWait=V4.zero
    private var blown=SIMD4<Int32>.zero

    private var hall=Hall(),hallAt=0,taps=SIMD8<Int32>(repeating:300)
    private var hallDull=V8.zero,hallIn=V2.zero,hallOut=V2.zero,hallSlide=V2.zero
    private var hallTick=0,hallSkip=2
    private var power:Float=0,calm:Float=1,muffle=V2.zero,dull:Float=1

    init() {}

    mutating func set(_ field:Field) {
        audience=Self.within(field.audience,0,1)
        stageTo=V2(Self.within(field.stage.x,0,1),Self.within(field.stage.y,-1,1))
        energyTo=Self.within(field.energy,0,1)
        beatTo=Self.within(field.beat,-4,384)
        var bits=0
        if field.id != seen {seen=field.id;bits=field.events&511}
        // Out of earshot is out of earshot, whatever happens in there.
        if audience<0.0005 {audience=0;return}
        if asleep {
            asleep=false;tick=0
            stage=stageTo;energy=energyTo;close=audience
        }
        if field.playing != playing {
            playing=field.playing
            if playing {
                night=1;own=0;pulse=beatTo
                counted=Int((pulse*4).rounded(.down))-1
            } else {
                night=2;liftTo=0
            }
            rest()
        }
        due|=bits
    }

    // Left and right. Neither can reach 0.157.
    @inline(__always) mutating func sample(_ dt:Float,_ noise:Float,_ mid:Float)->V2 {
        if asleep {return V2.zero}
        return run(min(max(0.000005,dt),0.000125),noise,mid)
    }

    private mutating func run(_ dt:Float,_ noise:Float,_ mid:Float)->V2 {
        if tick==0 {
            steer(dt)
            if asleep {return V2.zero}
        }
        tick=(tick+1)&63
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let more=seed &* 2654435769
        let dice=V4(Float(seed&65535),Float(seed>>16),Float(more&65535),Float(more>>16))
        var white:V4=dice/32768-V4(repeating:1)
        white.x=(white.x+min(max(-1,noise),1))*0.707
        white.w=white.w*0.8+min(max(-1,mid),1)*0.7

        // Sixteen throats, each the slope of a row of parabolas, which is a
        // saw with no edge on it to fold back down from the top. Two of them
        // share a mouth, and a mouth is a pair of resonances.
        phase+=step
        phase-=Self.down(phase)
        let ramp:V16=phase*2-V16(repeating:1)
        let bowl:V16=ramp*ramp
        let buzz:V16=(bowl-bowlWas)*slope
        bowlWas=bowl
        loud+=(want-loud)*pullStep
        let said:V16=buzz*loud
        let air:V8=V8(lowHalf:white,highHalf:white)*breath
        let mouths:V8=said.lowHalf+said.highHalf+air
        let m3:V16=V16(lowHalf:mouths,highHalf:mouths)-lipsB
        let m1:V16=lipsA*c1+m3*c2
        let m2:V16=lipsB+lipsA*c2+m3*c3
        lipsA=m1*2-lipsA
        lipsB=m2*2-lipsB
        var out=V2(Self.total(m1*lefts),Self.total(m1*rights))

        // Hands, paper, the PA and shoes.
        puff-=puff*dying
        gain+=(puff*thick-gain)*haste
        let other=V4(lowHalf:white.highHalf,highHalf:white.lowHalf)
        let h3:V8=V8(lowHalf:other,highHalf:white)*gain-handB
        let h1:V8=handA*d1+h3*d2
        let h2:V8=handB+handA*d2+h3*d3
        handA=h1*2-handA
        handB=h2*2-handB
        out+=V2(Self.total(h1*handL),Self.total(h1*handR))

        if rack.busy>0 {
            let each:V4=rack.ring()
            out+=V2(dot(each,rack.l),dot(each,rack.r))
        }
        if pipes.on {out+=pipes.hum(dt*120)*(1+0.2*white.y)}

        // Nobody is playing it. A loud room is enough to set it off.
        if glow>0.005 {
            strings.rush+=sympathy*((out.x+out.y)*glow*(dt*4.8))
            let each:V4=strings.ring()*min(1,glow*8)
            out+=V2(dot(each,strings.l),dot(each,strings.r))
        }

        // The same eight walls as Clyde, so the band and the crowd are in one
        // room. In and out as middle and side.
        hallIn+=V2(out.x+out.y,out.y-out.x)*0.3
        hallTick+=1
        if hallTick>=hallSkip {hallTick=0;answer()}
        hallOut+=hallSlide
        let whole=V2(out.x+hallOut.x-hallOut.y,out.y+hallOut.x+hallOut.y)

        power+=(dot(whole,whole)*0.5-power)*(dt*5)
        gate+=(audience*calm-gate)*(dt*14)
        muffle+=(whole*gate-muffle)*dull
        let tall:V2=muffle*muffle*41
        return muffle/(V2(repeating:1)+tall*tall).squareRoot().squareRoot()
    }

    @inline(__always) private mutating func answer() {
        let share:Float=1/Float(hallSkip)
        let shout:V2=hallIn*share
        hallIn=V2.zero
        let straight=V8(1,-0.8,0.9,0.7,0.8,0.9,-0.7,1)
        let across=V8(0.7,0.7,-0.5,-0.6,-0.6,0.5,0.7,-0.7)
        let fresh:V8=straight*shout.x+across*shout.y
        let at=hallAt,reach=taps
        var ears=V8.zero,soft=hallDull
        withUnsafeMutableBytes(of:&hall) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let cells=raw.bindMemory(to:Float.self)
            for i in 0..<8 {
                let from=(at-Int(reach[i]))&511
                ears[i]=cells[from*8+i]
            }
            soft+=(ears-soft)*0.66
            // Every wall hears all the others, and loses a tenth each time.
            let mean:Float=Encore.total(soft)*0.25
            let back:V8=(soft-V8(repeating:mean))*0.9+fresh
            for i in 0..<8 {cells[at*8+i]=back[(i+3)&7]}
        }
        hallDull=soft
        hallAt=(at+1)&511
        let one=V8(1,-0.9,0.8,-1,0.9,1,-0.8,0.9)
        let two=V8(0.9,1,-0.9,-0.8,1,-0.8,0.9,-1)
        let middle:Float=Self.total(ears*one),wide:Float=Self.total(ears*two)
        hallSlide=(V2(middle,wide)*0.1-hallOut)*share
    }

    // A parabolic sine of a phase in turns, within 0.0012 of the real one.
    @inline(__always) private static func wave(_ turns:V4)->V4 {
        let x:V4=turns-floor(turns+V4(repeating:0.5))
        let arch:V4=x*(V4(repeating:8)-abs(x)*16)
        return arch*(V4(repeating:0.775)+abs(arch)*0.225)
    }
    @inline(__always) private static func down(_ v:V16)->V16 {
        let a:V8=v.lowHalf,b:V8=v.highHalf
        let low=V8(lowHalf:floor(a.lowHalf),highHalf:floor(a.highHalf))
        let high=V8(lowHalf:floor(b.lowHalf),highHalf:floor(b.highHalf))
        return V16(lowHalf:low,highHalf:high)
    }
    @inline(__always) private static func total(_ v:V8)->Float {
        let a:V4=v.lowHalf+v.highHalf
        return (a.x+a.y)+(a.z+a.w)
    }
    @inline(__always) private static func total(_ v:V16)->Float {
        let a:V8=v.lowHalf+v.highHalf
        return total(a)
    }
    @inline(__always) private static func most(_ v:V4)->Float {
        max(max(v.x,v.y),max(v.z,v.w))
    }
    // Anything that is not a number is nothing.
    @inline(__always) private static func within(_ x:Float,_ low:Float,_ high:Float)->Float {
        x.isFinite ? min(max(x,low),high):0
    }
    // A pan as a gain for each ear. Straight ahead is one in both.
    @inline(__always) private static func place(_ pan:Float)->V2 {
        let p:Float=min(max(-1,pan),1)*0.85
        return V2((1-p).squareRoot(),(1+p).squareRoot())
    }
    // From nought to one.
    @inline(__always) private mutating func luck()->Float {
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        return Float(seed>>8)*5.9604645e-8
    }

    // With the PA right down you can still hear the stage, just less of it.
    private var desk:Float {0.4+0.6*stage.x}

    // Everything slower than a waveform, once every 64 samples.
    @inline(never) private mutating func steer(_ dt:Float) {
        let on=dt*64
        if dt != pace {fit(dt)}
        if audience==0 && gate<0.0002 {
            // Keep the dice and the last event. Forget everything else.
            var fresh=Encore()
            fresh.seen=seen;fresh.seed=seed
            self=fresh
            return
        }
        stage+=(stageTo-stage)*min(1,on*12)
        energy+=(energyTo-energy)*min(1,on*2)
        close+=(audience-close)*min(1,on*12)
        if due != 0 {
            let bits=due
            due=0
            fire(bits)
        }
        follow(on)
        mood(on)
        people(on)
        hands(on)
        boards(on)
        gear(on)

        // Mouths.
        let one=V16(repeating:1),half=V8(repeating:1)
        let x:V16=shape*(Float.pi*dt)
        let g:V16=x*(one+x*x*0.34)
        let below:V16=one+g*(g+tight)
        c1=one/below
        c2=g*c1
        c3=g*c2
        // Every pan is held between the ears before its root is taken.
        var lean=seats,front=V8(repeating:0.5)
        if tuning {
            lean[6]=stage.y-0.08;lean[7]=stage.y+0.08
            front[6]=0.9;front[7]=0.9
        }
        for i in 0..<8 {lean[i]=min(max(-1,lean[i]),1)*0.85}
        let l:V8=(half-lean).squareRoot(),r:V8=(half+lean).squareRoot()
        let toLeft:V16=V16(lowHalf:l,highHalf:l*front)*tight
        let toRight:V16=V16(lowHalf:r,highHalf:r*front)*tight
        let drag:Float=min(1,on*18)
        lefts+=(toLeft-lefts)*drag
        rights+=(toRight-rights)*drag

        // Hands and the rest.
        let y:V8=handHz*(Float.pi*dt)
        let k:V8=y*(half+y*y*0.34)
        let under:V8=half+k*(k+handLoose)
        d1=half/under
        d2=k*d1
        d3=k*d2
        let speaker:V2=Self.place(stage.y)*handLoose[6]
        handL[6]=speaker.x;handR[6]=speaker.y

        // A roomful can only be so loud next to a band.
        let most:Float=0.0175*0.0175
        let fair:Float=power>most ? (most/power).squareRoot():1
        calm+=(fair-calm)*min(1,on*6)
        // From outside it is all wall.
        let ear:Float=900+17000*close*close
        dull=min(1,dt*6.2832*ear)
        rack.tidy(on);pipes.tidy()
    }

    // Everything that depends on the sample rate and nothing else.
    private mutating func fit(_ dt:Float) {
        pace=dt
        // Noise is spread thinner the higher the rate, so put some back.
        thick=min(2,(1/(48000*dt)).squareRoot())
        haste=quick*dt;dying=fall*dt
        let ramp:V16=phase*2-V16(repeating:1)
        bowlWas=ramp*ramp
        hallSkip=dt<0.0000155 ? 4:(dt<0.000042 ? 2:1)
        let rate:Float=min(1/(dt*Float(hallSkip)),24080)
        for i in 0..<8 {
            taps[i]=Int32(max(Self.wall(i)*rate,1))
            let at:V2=Self.place(handSeat[i])*handLoose[i]
            handL[i]=at.x;handR[i]=at.y
        }
        for n in 0..<4 {
            strings.strike(n,Self.gut(n),0,1,dt)
            strings.stand(n,Self.place(0.25*Float(n)-0.375))
        }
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

    // The tune is the clock. This only fills in between updates.
    private mutating func follow(_ on:Float) {
        if playing {
            beatTo+=on*1.9666667
            let off:Float=beatTo-pulse
            if abs(off)>0.5 {
                pulse=beatTo;counted=Int((pulse*4).rounded(.down))
            } else {
                pulse+=on*1.9666667+off*min(1,on*8)
            }
            let at=Int((pulse*4).rounded(.down))
            if at>counted {
                counted=at
                if at>=0 {stepped(at)}
            }
        }
        if own>0 {
            // Still at 118 when they are asking. Slower on the way to the bar.
            ownAt+=on*(own==1 ? 7.8666667:6.2)
            let at=Int(ownAt)
            if at>ownStep {ownStep=at;carryOn(at)}
        }
    }

    // A sixteenth has gone by in the tune.
    private mutating func stepped(_ at:Int) {
        let bar=at>>4,s=at&15
        let keen:Float=min(1,max(0,(energy-0.25)*1.5))
        if (s&3)==0 && keen>0 {
            let beats=Self.claps(bar)
            // A few hands in the verses. The choruses are for everybody.
            if ((beats>>(s>>2))&1)==1 {clap(bar<24 ? keen*0.5:keen,0.03)}
        }
        let d=Self.digit(Self.known(bar),s)
        if d>0 {
            if energy>0.45 {sing(d,bar>87,energy,0.015,false)} else {rest()}
        }
        // The room lifts into a chorus.
        if s==6 && (bar==23 || bar==39 || bar==71) {liftTo=0.8*energy}
        if s<6 && liftTo>0 {crest();cheer(0.45*energy,0.3,1.5)}
        // Somebody always does this at a ceilidh, and after "aye, right".
        var gap=false
        switch bar {
        case 49,53,57,61:gap=s==12
        case 27,31,43,75,83:gap=s==11
        default:break
        }
        if gap && luck()<energy*0.75 {whoop()}
    }

    // Which beats of a bar have a clap on them. The first beat is bit 0.
    private static func claps(_ bar:Int)->Int {
        switch bar {
        case 27,31,43,75,79,83,95:return 6
        case 4...22,24...30,40...46,48...55,72...86,88...94:return 10
        case 56...71:return 14
        case 87:return 12
        default:return 0
        }
    }
    // The bars everybody knows, a sixteenth to a digit, in steps up from A3
    // with 5 for E4. F is a breath.
    private static func known(_ bar:Int)->UInt64 {
        switch bar {
        case 43:return 0x0000_0000_0000_0056
        case 44,80,84:return 0x8000_0000_F000_0056
        case 45,85:return 0xB000_0000_F000_0008
        case 46,86:return 0xBD00_C000_B000_5600
        case 47:return 0x8000_7000_5000_F000
        case 79:return 0x0000_7000_5000_F056
        case 81:return 0x9000_0000_F000_0008
        case 82:return 0xBD00_C000_B000_6800
        case 83:return 0x9000_7000_5000_F056
        case 87:return 0x8000_8F00_0000_0078
        case 88,92:return 0xA000_0000_F000_0078
        case 89,93:return 0xB000_0000_F000_0008
        case 90,94:return 0xDE00_C000_B000_7800
        case 91:return 0xB000_7000_5000_0078
        case 95:return 0xA000_7000_5000_F000
        default:return 0
        }
    }
    // "Just the one", up a step each time they ask, and then "aye, right".
    private static func plea(_ bar:Int)->UInt64 {
        switch bar {
        case 0:return 0x0000_0000_0000_0078
        case 1:return 0xA000_0F00_0000_0078
        case 2:return 0xB000_0F00_0000_0078
        case 3:return 0xC000_0F00_0000_0000
        case 4:return 0x0000_7000_5000_F000
        default:return 0
        }
    }
    // What is left of it in your head.
    private static func echoes(_ bar:Int)->UInt64 {
        switch bar {
        case 0:return 0x0000_0000_0000_0078
        case 1:return 0xA000_0000_F000_0078
        case 2:return 0xB000_0000_F000_0078
        case 3:return 0xA000_7000_5000_0000
        case 4:return 0xF000_0000_0000_0000
        default:return 0
        }
    }
    @inline(__always) private static func digit(_ row:UInt64,_ s:Int)->Int {
        Int((row>>UInt64(60-4*s))&15)
    }
    private static func note(_ d:Int,_ home:Bool)->Float {
        switch d {
        case 5:return 329.628
        case 6:return home ? 349.228:369.994
        case 7:return 391.995
        case 8:return 440
        case 9:return 493.883
        case 10:return home ? 523.251:554.365
        case 11:return 587.330
        case 12:return 659.255
        case 13:return home ? 698.456:739.989
        default:return 783.991
        }
    }

    // The room with no band to follow.
    private mutating func carryOn(_ at:Int) {
        let bar=at>>4,s=at&15,asking=own==1
        if bar>4 {
            own=0;rest()
            if asking {cheer(0.65,0.9,0.5);applaud(0.7,1);pipe(0.2)}
            return
        }
        let d=Self.digit(asking ? Self.plea(bar):Self.echoes(bar),s)
        if d>0 {
            if asking {
                sing(d,true,0.3+0.24*Float(bar),0.017,false)
            } else {
                sing(d,true,0.15+0.25*glow,0.015*glow,true)
            }
        }
        if asking && bar>0 {
            let on=bar==4 ? (s==4 || s==8):(s==8 || s==12)
            if on {
                clap(0.4+0.15*Float(bar),0.05)
                stamps=3+bar;stampWait=0;stampHard=0.006+0.002*Float(bar)
            }
        }
    }

    private mutating func mood(_ on:Float) {
        hush=max(0,hush-on)
        // Wound up with no band to show for it, they let it go again.
        if hush<=0 && !playing {liftTo=max(0,liftTo-on*0.6)}
        if roarHold>0 {roarHold-=on} else {roar-=roar*min(1,on*roarFade)}
        if clapHold>0 {clapHold-=on} else {applause-=applause*min(1,on*0.4)}
        if hush>0 {
            roar-=roar*min(1,on*5)
            applause-=applause*min(1,on*4)
        }
        // Mix it badly and they talk over it. Nobody talks over a good one.
        var talk:Float=night==2 ? 0.8:1
        if playing {talk=max(0.05,0.42-0.45*energy)}
        if hush>0 {talk=0.04}
        if own>0 {talk*=0.45}
        talk*=1-0.8*min(1,roar*2)
        chat+=(talk-chat)*min(1,on*(talk<chat ? 4:0.7))
        lift+=(liftTo-lift)*min(1,on*(liftTo>lift ? 2.6:9))
        let keen:Float=playing ? 0.05*energy*energy:0
        if luck()<on*(keen+0.4*roar) {pipe(0)}
        // There is always one, and it always waits until you could hear a pin.
        if hush>1.5 && luck()<on*0.22 {
            let i=Int(8*luck())
            if singing[i]==0 && left[i]==0 {left[i]=22;wait[i]=0}
        }
        // Once the band is on, the big fiddle is not on its stand any more.
        if night==1 {glow-=glow*min(1,on*2)}
        if night==2 {
            // Somebody is still singing it. Then somebody else is.
            after+=on
            glow-=glow*min(1,on*0.035)
            let quiet=own==0 && hush<=0 && roar<0.2 && !playing
            if after>9 && glow>0.25 && quiet {
                after = -6-7*luck()
                own=2;ownAt=13;ownStep=13
            }
        }
    }

    // What the game asked for.
    private mutating func fire(_ bits:Int) {
        if bits&3 != 0 {
            // Four soft clicks. The talking stops at the first one, and then
            // you can hear them breathe in.
            let last=bits&2 != 0
            let hard:Float=last ? 0.042:0.026
            rack.stand(0,Self.place(stageTo.y))
            rack.strike(0,Self.stick,hard*desk,last ? 1:0.94,pace)
            night=1;own=0;rest()
            hush=1.3
            liftTo=last ? 0.9:min(0.55,liftTo+0.16)
        }
        if bits&4 != 0 {
            rack.strike(2,Self.fader,0.012,0.95+0.1*luck(),pace)
            crackle=0.17+0.12*luck()
        }
        if bits&8 != 0 {
            night=1;hush=0;own=0
            crest();rest()
            cheer(0.6,0.4,1.1);applaud(0.45,0.5)
            whoop();pipe(0.45)
        }
        if bits&16 != 0 {
            let room:Float=playing ? 0.55:1
            hush=0
            // If they were asking, that was a yes.
            if own>0 {own=0;rest()}
            crest()
            cheer((0.7+0.2*energy)*room,1.2,0.55);applaud(0.8*room,1.6)
            pipe(0.2);pipe(1.1)
        }
        if bits&32 != 0 {
            // As big as you have earned, but nobody goes home to silence.
            night=2;hush=0;own=0
            crest();rest()
            cheer(0.65+0.35*energy,1.8+1.6*energy,0.27)
            applaud(0.7+0.3*energy,2.5+2*energy)
            glow=0.6+0.4*energy;after=0
            pipe(0.35);pipe(1.5);pipe(3.4)
        }
        if bits&64 != 0 {
            // Sent along with the finish, it waits for the roar to come down.
            let early=bits&32 != 0
            night=2;hush=0
            crest()
            if early {roarFade=1.2} else {roar*=0.35;roarHold=0;applause=0}
            glow=max(glow,0.5);after=0
            own=1;ownAt=early ? -20:13;ownStep=13
        }
        if bits&128 != 0 {
            // It squeals, somebody laughs, and then nobody makes a sound.
            howl=0.0001;hush=7;own=0
            crest();rest()
        }
        if bits&256 != 0 {
            holes=16;holeWait=0;hush=max(hush,3)
        }
    }
    private mutating func cheer(_ much:Float,_ hold:Float,_ fade:Float) {
        roar=max(roar,much);roarHold=hold;roarFade=fade
        // Some people are quicker off the mark than others.
        for i in 0..<8 where singing[i]==0 {wait[i]=min(wait[i],0.02+0.24*luck())}
    }
    private mutating func applaud(_ much:Float,_ hold:Float) {
        applause=max(applause,much);clapHold=hold
    }
    // Whatever they were winding up to, this is it.
    private mutating func crest() {lift=0;liftTo=0}

    // Moves everybody on a little.
    private mutating func people(_ on:Float) {
        // Before the tune, two of the eight seats belong to the fiddlers.
        let quiet=hush<=0 && lift<0.05 && roar<0.25
        let warming=night==0 && quiet
        if warming != tuning {lend(warming)}
        let risen=Int(lift*8+0.5)
        for i in 0..<8 where singing[i]==0 {
            if i<risen {
                rise(i)
            } else {
                wait[i]-=on
                if wait[i]<=0 {speak(i)}
            }
        }
        // No throat holds still, and a shouting one is all over the place.
        let shaky:Float=0.0035+0.009*roar
        for p in 0..<16 {drift[p]+=(luck()-0.5)*shaky-drift[p]*0.06}
        if tuning {drift[6]=0;drift[7]=0;drift[14]=0;drift[15]=0}
        pitch+=(aim-pitch)*(glide*on)
        let hz:V16=pitch*(V16(repeating:1)+drift)
        step=hz*pace
        slope=V16(repeating:0.25)/step
        shape+=(shapeTo-shape)*min(1,on*26)
        tight+=(tightTo-tight)*min(1,on*12)
        pullStep=pull*pace
        // Everybody else is behind these sixteen, and all you get is the air.
        let bed:Float=0.011*chat+0.044*roar+0.026*lift
        huff-=huff*min(1,on*24)
        breath+=((gust*bed+huff)*thick-breath)*min(1,on*60)
    }

    // The noise a room makes when it knows what is coming. One or two start
    // it and the rest pile in, further up and further open.
    private mutating func rise(_ i:Int) {
        let keen:Float=0.75+0.07*Float((i*5)&7)
        let strong:Float=0.014*lift*keen
        want[i]=strong;want[i+8]=strong*0.6
        aim[i]=born[i]*(1.05+0.95*lift);aim[i+8]=born[i+8]*(1+0.8*lift)
        glide[i]=5;glide[i+8]=4;pull[i]=20;pull[i+8]=20
        shapeTo[i]=350+400*lift;shapeTo[i+8]=850+400*lift
        gust[i]=1;wait[i]=0.02*Float(i);left[i]=0
    }

    // One pair gets on with its evening. Only one of them talks at once.
    private mutating func speak(_ i:Int) {
        if tuning && i>5 {draw(i);return}
        let p=i+Int(turn[i]),q=i+8-Int(turn[i])
        pull[i]=70;pull[i+8]=70
        gust[i]=0.4+1.2*luck()
        if left[i]>20 {
            // A cough, and then the other half of it.
            let first=left[i]==22
            left[i]=first ? 21:0
            want[i]=0;want[i+8]=0;ajar[i]=0
            huff[i]=first ? 0.09:0.055
            say(i,7,1)
            wait[i]=first ? 0.19:1
            return
        }
        if left[i]<0 {
            // The second half of a whoop is falling off the first.
            left[i]+=1
            if left[i]==0 {want[p]=0;wait[i]=0.4+luck();return}
            aim[p]=300;glide[p]=8;want[p]*=0.7
            say(i,7,1.1)
            wait[i]=0.24
            return
        }
        if luck()<roar*1.3 {
            // Both of them, at the top of their voices, no words in it.
            left[i]=0
            let strong:Float=0.027*roar*(0.55+0.45*luck())
            want[i]=strong*(0.4+0.6*luck());want[i+8]=strong*(0.25+0.4*luck())
            aim[i]=born[i]*(1.55+0.75*luck());aim[i+8]=born[i+8]*(1.5+0.65*luck())
            glide[i]=5+9*luck();glide[i+8]=5+9*luck()
            let pick=luck()
            say(i,pick<0.45 ? 0:(pick<0.75 ? 4:3),1.06)
            wait[i]=0.25+0.7*luck()
            return
        }
        want[q]=0
        if left[i]>0 {
            // Ha, ha, ha, a little lower every time.
            left[i]-=1
            if (left[i]&1)==1 {
                want[p]=0.02;aim[p]=born[p]*(1.3+0.08*Float(left[i]))
                glide[p]=22;huff[i]=0.03
                say(i,luck()<0.5 ? 0:7,1.05)
                wait[i]=0.075
            } else {
                want[p]=0.002;wait[i]=0.095
            }
            return
        }
        if ajar[i]>0 {
            // Lips together for a moment, or it would be one long vowel.
            ajar[i]=0
            want[p]*=0.25
            shapeTo[i]=290;shapeTo[i+8]=1150+300*luck()
            wait[i]=0.03+0.035*luck()
            if luck()<0.16 {
                // A breath, and half the time it is the other one's turn.
                want[p]=0;wait[i]=0.15+0.7*luck()
                if luck()<0.5 {turn[i]=8-turn[i]}
                if luck()<(night==2 ? 0.12:0.05) && hush<=0 {left[i]=10}
            }
        } else {
            ajar[i]=1
            let size:Float=p>7 ? 1.14:1
            if luck()<0.35 {huff[i]=0.014*chat}
            want[p]=0.024*chat*(0.35+0.65*luck())
            if p>7 {want[p]*=0.7}
            aim[p]=born[p]*(0.88+0.34*luck());glide[p]=14
            say(i,Int(8*luck()),size)
            wait[i]=0.07+0.11*luck()
        }
    }
    private mutating func say(_ i:Int,_ vowel:Int,_ size:Float) {
        let v:V2=Self.vowel(vowel)*size
        shapeTo[i]=v.x;shapeTo[i+8]=v.y
    }
    private static func vowel(_ n:Int)->V2 {
        switch n {
        case 0:return V2(730,1160)    // ah
        case 1:return V2(310,2200)    // ee
        case 2:return V2(340,860)     // oo
        case 3:return V2(500,900)     // oh
        case 4:return V2(560,1750)    // eh
        case 5:return V2(470,1300)    // er
        case 6:return V2(400,1900)    // ih
        default:return V2(610,1220)   // uh
        }
    }

    // Heeeuch. A grown man, an octave and a half above where he talks.
    private mutating func whoop() {
        let i=Int(8*luck())
        if singing[i]>0 {return}
        turn[i]=0;left[i] = -2;ajar[i]=0
        pull[i]=70;want[i]=playing ? 0.026:0.032;want[i+8]=0
        pitch[i]=430;aim[i]=740;glide[i]=17
        say(i,1,1.1)
        wait[i]=0.13
    }

    // Everybody who knows it, the low voices an octave down. They slide into
    // each note, some quicker than others, which is what makes it a crowd.
    private mutating func sing(_ d:Int,_ home:Bool,_ many:Float,_ hard:Float,_ hum:Bool) {
        if d==15 {rest();return}
        let hz=Self.note(d,home),joined=max(1,Int(many*8+0.3))
        for i in 0..<8 {
            if i>=joined {
                if singing[i]>0 {hold(i)}
                continue
            }
            if singing[i]==0 {pitch[i]=hz*0.47;pitch[i+8]=hz*0.94}
            singing[i]=1;left[i]=0;ajar[i]=0
            let sour:Float=0.012*(luck()-0.5),late:Float=13+16*luck()
            aim[i]=hz*0.5*(1+sour);aim[i+8]=hz*(1-sour)
            glide[i]=late;glide[i+8]=late*1.2
            pull[i]=28;pull[i+8]=24
            let strong:Float=hard*(0.7+0.3*luck())
            want[i]=strong;want[i+8]=strong*0.5
            say(i,hum ? 2:((i&1)==0 ? 3:0),1)
        }
    }
    private mutating func hold(_ i:Int) {
        singing[i]=0;want[i]=0;want[i+8]=0;wait[i]=0.25+0.6*luck()
    }
    private mutating func rest() {
        for i in 0..<8 where singing[i]>0 {hold(i)}
    }

    // A fiddler has two strings where everybody else has two people.
    private mutating func lend(_ on:Bool) {
        tuning=on
        for i in 6..<8 {
            hold(i)
            left[i]=0;ajar[i]=0
            wait[i]=on ? 0.6+1.9*Float(i-6):0.3
            tightTo[i]=on ? 1.3:0.28;tightTo[i+8]=on ? 1.1:0.2
            if on {
                shapeTo[i]=i==6 ? 620:430;shapeTo[i+8]=i==6 ? 2100:1500
                pull[i]=16;pull[i+8]=14;gust[i]=0.3
            }
        }
    }
    // They bow two strings a fifth apart, one of them out, and turn the peg
    // until the beating stops.
    private mutating func draw(_ i:Int) {
        let stroke=Int(left[i])
        if stroke>1 {
            left[i]=0;want[i]=0;want[i+8]=0
            wait[i]=1.6+4*luck()
            return
        }
        if stroke==0 {
            let low=Self.gut(Int(3*luck())+(i==6 ? 1:0)).hz.x
            pitch[i]=low;aim[i]=low;glide[i]=8
            aim[i+8]=low*1.5;glide[i+8]=0.9+0.9*luck()
            pitch[i+8]=low*1.5*(1+0.032*(luck()-0.7))
        }
        left[i]+=1
        let bow:Float=(0.008+0.005*luck())*desk
        want[i]=bow;want[i+8]=bow*0.8
        wait[i]=0.8+0.9*luck()
    }

    private mutating func clap(_ force:Float,_ hard:Float) {
        clapHard=hard*force
        for i in 0..<5 where luck()<0.3+0.7*force {
            clapLeft[i]=force>0.6 ? 2:1
            clapDue[i]=0.018*(luck()+luck())
        }
    }
    private mutating func hands(_ on:Float) {
        let rate:Float=applause*150*on
        for i in 0..<5 {
            if luck()<rate {
                puff[i]+=0.036*(0.3+0.7*luck())
                handHz[i]=handPitch[i]*(0.84+0.32*luck())
            }
            if clapLeft[i]>0 {
                clapDue[i]-=on
                if clapDue[i]<=0 {
                    clapLeft[i]-=1;clapDue[i]=0.007+0.017*luck()
                    puff[i]+=clapHard*(0.5+0.5*luck())
                }
            }
        }
    }

    // Planks over joists. They talk when people move about.
    private mutating func boards(_ on:Float) {
        creakRest-=on*(playing ? 0.4+1.2*energy:0.8)
        if creakRest<=0 {
            creakRest=5+7*luck();creakWait=0;creakPitch=0.8+0.5*luck()
            slip=0;slips=12+Int(22*luck())
            rack.stand(1,Self.place(1.4*luck()-0.7))
        }
        if slip<slips {
            creakWait-=on
            if creakWait<=0 {
                slip+=1
                let u:Float=Float(slip)/Float(slips),arch:Float=4*u*(1-u)
                let grip:Float=0.0065*(0.3+0.7*arch)*(0.7+0.3*luck())
                rack.strike(1,Self.plank,grip,creakPitch*(1+0.1*u),pace)
                creakWait=1/(24+46*arch+10*luck())
            }
        }
        let shoes:Float=playing ? 3*energy:0.9
        if luck()<on*shoes {puff[7]+=0.045+0.065*luck()}
        if stamps>0 {
            stampWait-=on
            if stampWait<=0 {
                stamps-=1;stampWait=0.005+0.012*luck()
                let force:Float=stampHard*(0.5+0.5*luck())
                rack.strike(3,Self.joist,force,0.94+0.12*luck(),pace)
                puff[7]+=force*4.4
            }
        }
    }

    // Things with a plug on them, and a raffle ticket.
    private mutating func gear(_ on:Float) {
        if crackle>0 {
            // Dust in the fader, going out through the whole PA.
            crackle-=on
            if luck()<on*60 {puff[6]+=0.07*desk*(0.15+0.85*luck())}
        }
        if holes>0 {
            holeWait-=on
            if holeWait<=0 {
                holes-=1
                let through:Float=1-Float(holes)/16
                handHz[5]=3400+2300*through
                puff[5]+=0.045*(0.5+0.5*luck())
                holeWait=0.027-0.016*through+0.006*luck()
                // And it comes away in your hand.
                if holes==0 {puff[5]+=0.06}
            }
        }
        if howl>0 {
            let before=howl
            howl+=on
            let up:Float=min(1,howl/0.6)
            if howl<0.66 {
                pipeLoud[3]=0.024*up*up*up*desk
                pipeHz[3]=2310+46*up
            } else {
                pipeLoud[3]-=pipeLoud[3]*min(1,on*11)
                pipeHz[3]-=pipeHz[3]*(on*0.09)
            }
            pipeTo[3]=pipeHz[3]
            pipes.stand(3,Self.place(stage.y))
            if before<0.74 && howl>=0.74 {
                rack.stand(2,Self.place(stage.y))
                rack.strike(2,Self.thumb,0.03*desk,1,pace)
            }
            if before<1.15 && howl>=1.15 {turn[2]=0;left[2]=10;wait[2]=0}
            if howl>2 {howl=0;pipeLoud[3]=0;rack.stand(2,Self.place(0.05))}
        }
        for i in 0..<3 where blown[i]>0 {
            blowWait[i]-=on
            if blowWait[i]<=0 {blow(i)}
            pipeHz[i]*=1+0.012*(luck()-0.5)
        }
        pipeHz+=(pipeTo-pipeHz)*min(1,on*24)
        pipes.goal=pipeLoud
        pipes.step=pipeHz*pace
    }
    private mutating func pipe(_ later:Float) {
        for i in 0..<3 where blown[i]==0 {
            blown[i]=1;blowWait[i]=later;tone[i]=1500+800*luck()
            pipes.stand(i,Self.place(1.8*luck()-0.9))
            return
        }
    }
    // A short one up, and then a long one.
    private mutating func blow(_ i:Int) {
        let n=blown[i],room:Float=playing ? 0.6:1
        blown[i]=n+1
        switch n {
        case 1:
            pipeHz[i]=tone[i]*0.7;pipeTo[i]=tone[i]*1.2
            pipeLoud[i]=0.013*room;blowWait[i]=0.11+0.05*luck()
        case 2:
            pipeLoud[i]=0;blowWait[i]=0.05+0.04*luck()
        case 3:
            pipeHz[i]=tone[i]*0.95;pipeTo[i]=tone[i]*1.32
            pipeLoud[i]=0.017*room;blowWait[i]=0.2+0.4*luck()
        case 4:
            pipeTo[i]=tone[i]*0.85;pipeLoud[i]=0;blowWait[i]=0.15
        default:
            blown[i]=0
        }
    }

    // What everything is made of.
    private static var stick:Stuff {
        Stuff(V4(1720,2650,3900,5200),V4(95,120,160,210),V4(1,0.77,0.45,0.23),0.12)
    }
    private static var plank:Stuff {
        Stuff(V4(148,331,702,1190),V4(40,52,80,130),V4(1,0.7,0.35,0.15),0.35)
    }
    private static var fader:Stuff {
        Stuff(V4(1950,3300,4700,6100),V4(420,480,560,700),V4(0.8,1,0.5,0.25),0.05)
    }
    private static var thumb:Stuff {
        Stuff(V4(88,140,233,410),V4(42,50,64,90),V4(1,0.8,0.5,0.3),0.3)
    }
    private static var joist:Stuff {
        Stuff(V4(61,97,168,286),V4(19,24,34,50),V4(1,0.8,0.45,0.2),0.6)
    }
    // The open strings of the big fiddle. The top three are a fiddle's too.
    private static func gut(_ n:Int)->Stuff {
        let hz:Float=n<2 ? (n==0 ? 130.813:195.998):(n==2 ? 293.665:440)
        return Stuff(V4(hz,hz*2,hz*3,hz*4),V4(0.8,1.1,1.6,2.4),V4.zero,0)
    }
}
