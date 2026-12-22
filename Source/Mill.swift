import Foundation
import simd

// What the driver and the gearbox are doing in this picture.
struct MillField {
    var model:Int=0,gear:Int=0                      // Vehicle.rawValue, then -1, 0 or 1 to 6
    var rpm:Float=0,limit:Float=6400
    var throttle:Float=0,coast:Float=0              // 0 to 1. Coast is the engine holding the car back
    var speed:Float=0                               // Metres a second
    var gain:Float=0,hood:Float=0                   // On or off. Then 0 behind the car, 0.5 inside, 1 on its nose
    var pan:Float=0                                 // Camera-relative balance for the Cairn

    mutating func placeCairn(_ toCar:V2,_ listenerRight:V2) {
        let metres=length(toCar)
        pan=clamp(dot(toCar/max(0.1,metres),listenerRight),-1,1)
        gain*=1-0.78*ease(7,33,metres)
    }
}

// Every cylinder fires in its turn and lets go a pulse of gas, a
// bit stronger or weaker and a bit sooner or later than the last one. The pulses
// run down two manifolds into a tailpipe, and what you hear is mostly the pipes.
// A narrow filter tracks and softens sustained firing tones.
struct Mill {
    static let cairnModel=9
    // One engine, as it left the factory. The numbers given here are the Midge's.
    private struct Block {
        var cylinders=4,side:UInt32=0b1010          // Which manifold each one feeds, in firing order
        var idle:Float=865,lope:Float=0.35          // Rpm at rest, and how badly it rests
        var odd:Float=0,late:Float=0.00025          // The second manifold: firings out of step, and seconds behind
        var weak:Float=0.87,runner:Float=0.0002     // How strong it is, and how much single pipes differ, in seconds
        // Lanes: two manifolds, the tailpipe and the intake.
        var pipe=V4(0.0024,0.0028,0.0065,0.0021)    // Seconds to the far end and back
        var bounce=V4(0.42,0.42,0.34,0.5)           // How much comes back
        // Four places where the silencer and the body join in.
        var voice=V4(165,430,1000,3100)             // Hz
        var pulling=V4(0.5,0.95,1.25,1.5)           // How much, foot down
        var lifted=V4(0.75,0.75,0.45,0.35)          // How much, foot off
        var most:Float=1                            // The most of the sound its firing note may be. 1 leaves it alone
        var snap:Float=0.00012                      // Seconds for a pulse to arrive, foot down
        var rasp:Float=0.9,honk:Float=0.4           // Torn air in the exhaust, and the intake
        var clatter:Float=0.25,iron=V2(950,3200)    // Knock, and the two notes of what it knocks on
        var rattle=V2(0.7,0.64)                     // Something loose: how loose, and the share of the revs that finds it
        var whine:Float=0,teeth:Float=14            // Gears, and their Hz for each metre a second
        var boost:Float=0,surge:Float=0             // Turbo, and how it takes being shut off
        var pop:Float=0.006                         // Share of firings that go off in the pipe after a hard pull
        var brisk:Float=42,bite:Float=18            // How quickly revs and torque follow, a second
        var gap:Float=0.13                          // Seconds without torque in an upshift
        var wide:Float=0.45,loud:Float=0.95         // How far apart the manifolds sit, and its place in the mix
        var cruiseDuck:Float=0.2
    }
    private var block=Block(),model = -1
    private var cairn:CairnTurbos?

    // The driver's end of it, eased between pictures.
    private var rev:Float=0,pace:Float=0            // Rpm, and how fast that's changing
    private var load:Float=0,drag:Float=0           // Torque going out, and coming back
    private var nose:Float=0,gear=0,since:Float=9
    private var pause:Float=0,blip:Float=0          // Seconds left of an upshift, and of a downshift
    private var heat:Float=0,hot:Float=0            // Fuel left in the pipes, and how warm they are
    private var spool:Float=0,dump:Float=0,chuff:Float=0
    private var drift=V4.zero

    // The crank, counted in firings.
    private var crank:Float=0,due:Float=0.5,beat:Float=0
    private var slot=0,owed=false
    private var push:Float=0.5,suck:Float=0,knock:Float=0
    private var spread:Float=0,habit:Float=0,jitter:Float=0
    private var lag:Float=0,stagger:Float=0,odds:Float=0,miss:Float=0,faint:Float=0.87

    // Lanes: first manifold, second manifold, intake, metal.
    private var queue=V4.zero,charge=V4.zero,press=V4.zero
    private var fall=V4.zero,rise=V4.zero

    // Lanes: first manifold, second manifold, tailpipe, intake.
    private var ring=[V4](repeating:.zero,count:1024)
    private var head=0,span=SIMD4<Int>(1,1,1,1),part=V4.zero
    private var dull=V4.zero,loss=V4.zero
    private var torn=V4.zero,wantTorn=V4.zero

    private var band=V4.zero,low=V4.zero,tune=V4.zero   // The silencer
    private var voice=V4.zero,wantVoice=V4.zero
    // Lanes: the two notes of the block, gears, turbo.
    private var chime=V4.zero,rest=V4.zero,pitch=V4.zero,metal=V4.zero
    // Lanes: exhaust, intake, metal, and how far apart the manifolds sit.
    private var amount=V4.zero,wantAmount=V4.zero
    private var sway:Float=0,lean:Float=0,broad:Float=0
    private var airy:Float=0,thin:Float=0,grind:Float=1
    private var grit=V2.zero,soft:Float=0

    // The firing note, followed on its own, and how much of it to take back out.
    private var note:Float=0,noteLow:Float=0,noteAt:Float=0
    private var noteSum:Float=0,fullSum:Float=0,notePower:Float=0,fullPower:Float=0
    private var spare:Float=0,wantSpare:Float=0

    // It listens to itself, so that changing the tone never changes the level.
    private var tally:Float=0,power:Float=0.025,meter:Float=25
    private var trim:Float=0,wantTrim:Float=0
    private var slow:Float=0,still:Float=0
    private var gate:Float=0,hold:Float=0,haste:Float=16
    private var seed:UInt32=2891336453
    private var tick=0,asleep=true

    private static var damp:V4 {V4(0.85,0.8,0.55,0.8)}
    private static var tight:V4 {V4(0.16,0.22,0.045,0.2)}
    private static var flip:V4 {V4(1,-1,1,-1)}      // Neighbours pull opposite ways, or there'd be holes between them
    private static var habits:SIMD8<Float> {SIMD8<Float>(0,0.62,-0.48,0.91,-0.77,0.25,-0.15,0.44)}

    init() {}

    // Left and right. Neither can pass 0.185, whatever the field says.
    @inline(__always) mutating func sample(_ dt:Float,_ f:MillField)->V2 {
        if tick==0 {steer(dt,f)}
        tick=(tick+1)&31
        if asleep {return .zero}
        return run(dt)
    }

    private mutating func run(_ dt:Float)->V2 {
        // A firing hardly ever lands on a sample, so it's shared between two.
        charge=charge*fall+queue
        queue = .zero
        crank+=beat
        if crank>=due {fire()}
        press+=(charge-press)*rise

        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let white=V2(Float(seed&65535)/32768-1,Float(seed>>16)/32768-1)
        grit+=(white-grit)*soft
        voice+=(wantVoice-voice)*(dt*45)
        amount+=(wantAmount-amount)*(dt*45)
        torn+=(wantTorn-torn)*(dt*80)

        // A pipe sends back most of what it's given, upside down and without
        // its top. The gas tears as it goes, and hardest where it's thickest.
        let back=V4(sent(0,span.x),sent(1,span.y),sent(2,span.z),sent(3,span.w))
        dull+=(back-dull)*loss
        let hiss=V4(grit.x,grit.y,0,(grit.x-grit.y)*0.7)
        let gas=V4(press.x,press.y,0,-press.z)
        var wave:V4=gas+gas*hiss*torn-dull*block.bounce
        wave.z+=wave.x+wave.y
        ring[head]=wave
        head=(head+1)&1023

        // Out through the silencer, squeezed when there's a lot of it.
        let blast:Float=wave.z/(1+wave.z*wave.z*grind).squareRoot()
        band+=(V4(repeating:blast)-low-band*Self.damp)*tune
        low+=band*tune
        airy+=(wave.w-airy)*thin

        let tock:Float=press.w*(0.8+white.x),tack:Float=press.w*(0.8+white.y)
        let struck:V4=V4(tock,tack,white.x,white.y)*metal
        chime+=(struck-rest-chime*Self.tight)*pitch
        rest+=chime*pitch

        // One manifold leans left and the other right, and in mono that goes
        // away without leaving a hole.
        let sides:Float=(wave.x-wave.y)*amount.w
        sway+=(sides-lean-sway*1.3)*broad
        lean+=sway*broad

        let exhaust:Float=dot(band,voice)*amount.x
        let intake:Float=(wave.w-airy)*amount.y
        let machine:Float=chime.sum()*amount.z
        let air=cairn?.sample(white) ?? 0
        let full=exhaust+intake+machine+air

        // A narrow filter that turns with the crank hears the firing note and
        // not much else, so it can be taken out without touching its neighbours.
        note+=(full-noteLow-note*0.15)*noteAt
        noteLow+=note*noteAt
        let hum:Float=note*0.15
        noteSum+=hum*hum
        fullSum+=full*full
        spare+=(wantSpare-spare)*(dt*30)

        let centre=full-hum*spare
        let middle=cairn?.reduceBoom(centre) ?? centre
        let spread=sway*(cairn?.width ?? 1)
        let raw=V2(middle+spread,middle-spread)*(cairn?.ears ?? V2(repeating:1))
        tally+=dot(raw,raw)

        trim+=(wantTrim-trim)*(dt*60)
        gate+=(hold-gate)*(dt*haste)
        let out:V2=raw*(trim*gate)
        let tall:V2=out*out*29.2
        return out/(V2(repeating:1)+tall*tall).squareRoot().squareRoot()
    }

    // What a pipe was carrying n samples ago.
    @inline(__always) private func sent(_ lane:Int,_ n:Int)->Float {
        let a=ring[(head &- n)&1023][lane],b=ring[(head &- n &- 1)&1023][lane]
        return a+(b-a)*part[lane]
    }

    // One cylinder goes off.
    @inline(never) private mutating func fire() {
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let a=Float(seed&1023)/511.5-1,b=Float((seed>>10)&1023)/511.5-1,c=Float(seed>>20)/4095
        let second=(block.side>>UInt32(slot))&1==1

        // Its luck this time, and its habit every time.
        var force:Float=push*(1+spread*a+habit*Self.habits[7-slot])
        if second {force*=faint}
        if let burst=cairn?.afterfire(),burst>0 {
            // A hot collector catches one of the lean pulses on the lift.
            force+=burst*(0.88+0.24*c)
            torn.x=1.7;torn.y=1.7
        } else if owed || c<odds {
            // This one waited until it was in the pipe.
            owed=false
            force=push*(1.5+0.35*b)
            torn.x=3;torn.y=3
            let loudest:V4=block.pulling*Self.damp*Self.flip
            voice+=(loudest-voice)*0.6
        } else if c>1-miss {force*=0.3}

        let late:Float=min(1,(crank-due)/max(beat,0.000001))
        let gasp:Float=suck*(1+0.15*b),clack:Float=knock*(0.65+0.7*c)
        let hit=second ? V4(0,force,gasp,clack):V4(force,0,gasp,clack)
        charge+=hit*late
        queue=hit*(1-late)

        slot+=1
        if slot>=block.cylinders {slot=0;crank-=Float(block.cylinders)}
        let next=(block.side>>UInt32(slot))&1==1
        let shift:Float=(next ? lag:0)+stagger*Self.habits[slot]+jitter*b
        due=Float(slot)+clamp(shift,-0.45,0.6)
    }

    // Everything slower than a waveform, once every 32 samples.
    @inline(never) private mutating func steer(_ dt:Float,_ f:MillField) {
        let step=dt*32,wanted=clamp(f.gain,0,1)
        if asleep {
            if wanted==0 {return}
            asleep=false
            build(f)
        }
        // For another car, the old one gets out of the way first.
        if f.model != model && gate<0.001 {build(f)}
        let swapping=f.model != model
        hold=swapping ? 0:wanted
        haste=swapping ? 110:16
        if wanted==0 && gate<0.0004 {
            clear()
            asleep=true
            return
        }

        // The flywheel is on the springy end of a driveshaft, so it lands a
        // shade past where it's going and comes back.
        let limit=max(1000,f.limit),goal=clamp(f.rpm,0,limit*1.04)
        let brisk=block.brisk
        pace+=((goal-rev)*brisk-pace*1.5)*(brisk*step)
        rev=max(0,rev+pace*step)
        let share=rev/limit

        since+=step
        if f.gear != gear {
            if gear>0 && f.gear>0 && since>0.35 {
                since=0
                if f.gear>gear {
                    pause=block.gap
                    owed=load>0.6 && block.pop>0.02
                } else {blip=0.1}
            }
            gear=f.gear
        }
        pause=max(0,pause-step)
        blip=max(0,blip-step)

        var foot=clamp(f.throttle,0,1)
        if pause>0 {foot*=0.08}
        if blip>0 {foot=max(foot,0.5)}
        let gulp=max(0,foot-load),letting:Float=pause>0 ? 55:26
        load+=(foot-load)*min(1,step*(foot>load ? block.bite:letting))
        drag+=(clamp(f.coast,0,1)*(1-load)-drag)*min(1,step*14)
        nose+=(clamp(f.hood,0,1)-nose)*min(1,step*20)
        let work=load*share
        heat+=(work-heat)*min(1,step*(work>heat ? 2.5:0.9))
        hot+=(load-hot)*min(1,step*1.5)

        let blown=load*ease(0.2,0.65,share)
        spool+=(blown-spool)*min(1,step*(blown>spool ? 2.2:3))
        if block.surge>0 && foot<0.2 && spool>0.4 {dump=spool;spool*=0.3}
        dump=max(0,dump-step*2.8)
        chuff+=step*(11+13*dump)
        chuff-=floor(chuff)

        // How close it is to just sitting there.
        let calm=(1-ease(block.idle*1.05,block.idle*1.7,rev))*(1-load)
        let restless=calm*block.lope
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let dice=V4(Float(seed&255),Float((seed>>8)&255),Float((seed>>16)&255),Float(seed>>24))
        let roll:V4=dice/127.5-V4(repeating:1),stroll:V4=V4(14,3,1.1,5)*step
        drift+=(roll-drift)*stroll

        let quiver:Float=drift.x*(0.03+0.2*restless)
        let hunt:Float=drift.y*(0.08+0.9*restless)
        let rate:Float=rev*Float(block.cylinders)/120*(1+quiver+hunt)
        beat=rate*dt

        // When the pipes and the crank agree on a pitch, the firing note can
        // drown everything else, and that's a whistle. Hold it to its share.
        noteAt=min(0.3,tau*beat)
        let heed=min(1,step*8)
        notePower+=(noteSum/32-notePower)*heed
        fullPower+=(fullSum/32-fullPower)*heed
        noteSum=0;fullSum=0
        wantSpare=0
        if block.most<1 {
            let others=max(fullPower-notePower,fullPower*0.01)
            let fair:Float=others*block.most/(1-block.most)
            if notePower>fair {wantSpare=1-(fair/notePower).squareRoot()}
        }

        // A pulse comes sooner and goes sooner under power.
        let one=V4(repeating:1),now=V4(repeating:dt)
        let apart=1/max(rate,8)
        let long:Float=min(0.0032,0.00045+0.1*apart)*(1.25-0.35*load)
        let quick:Float=block.snap*(3.6-2.6*load)
        let gasp:Float=0.0005+min(0.0015,0.06*apart)
        fall=one/(one+now/V4(long,long,gasp,0.0013))
        let start:V4=now/V4(quick,quick,0.0002,0.00006)
        rise=start/(one+start)

        push=0.36+0.64*load+0.14*calm
        suck=0.1+0.9*load
        let loose:Float=block.rattle.x*max(0,1-abs(share-block.rattle.y)*8)
        knock=(block.clatter*(0.8+0.2*load)+loose)*(1-0.3*share)
        // With nothing to burn, one half of it all but gives up. That lopsided
        // gurgle is the overrun, and without it you'd get a hum.
        faint=block.weak*(1-0.35*drag)*(1-0.15*restless)
        spread=0.08+0.2*restless+0.28*drag
        habit=0.07+0.24*restless+0.1*drag
        jitter=0.007+0.03*restless+0.012*drag
        lag=block.odd+block.late*rate
        stagger=block.runner*rate
        miss=0.03*restless
        odds=block.pop*drag*min(1,heat*1.7)

        // Sound goes faster in a hot pipe, so they all rise a little on a pull.
        let n:V4=simd_min(block.pipe*((1-0.05*hot)/dt),V4(repeating:1020))
        let whole:V4=floor(n)
        part=n-whole
        span=SIMD4<Int>(Int(whole.x),Int(whole.y),Int(whole.z),Int(whole.w))
        let ends:V4=V4(2300,2300,950,2800)*(tau*dt)
        loss=ends/(one+ends)
        let rough:Float=block.rasp*(0.42+0.33*load)*(0.85+0.3*share)
        wantTorn=V4(rough,rough,0,1.5)
        grind=0.6+0.9*load

        // The mouth of it opens with the revs, and with the hills, because no
        // road is flat enough to hold one tone for long.
        let effort:Float=clamp(load*(1+drift.z*8+drift.w*2),0,1.15)
        let sung:V4=block.lifted+(block.pulling-block.lifted)*effort
        let wider=V4(1,1,0.8+0.4*ease(0.35,0.95,share),0.7+0.5*share)
        wantVoice=sung*wider*Self.damp*Self.flip
        let bend:V4=one+V4(0,0.05,0.22,0.06)*(share-0.6)
        tune=block.voice*bend*(tau*dt)

        let breath:Float=block.honk*mix(0.3,1.1,nose)*(1+1.2*gulp)
        let apparent:Float=block.wide*mix(1.3,0.8,nose)
        wantAmount=V4(mix(1,0.55,nose),breath,mix(0.45,1.3,nose),apparent)

        // Gears and turbo are noise with a very narrow opinion about pitch.
        let rolling=abs(f.speed)
        var whirr=block.teeth*rolling
        var sing:Float=block.whine*(0.016+0.037*max(foot,drag))*ease(0.5,5,rolling)
        if model==Self.cairnModel && gear>0 {whirr+=0.045*rev}
        if gear<0 {
            // Reverse is cut straight, and it has never been quiet about it.
            whirr=58*rolling
            sing=0.053*ease(0.2,2,rolling)
        }
        var jet:Float=2600+3800*spool,puff:Float=block.boost*0.047*spool*spool
        if dump>0 {
            let flap=0.5+0.5*cos(chuff*tau)
            jet=700+400*dump
            puff=block.surge*0.2*dump*flap*flap
        }
        metal=V4(0.3,0.4,sing,puff)
        pitch=V4(block.iron.x,block.iron.y,clamp(whirr,60,3000),jet)*(tau*dt)

        broad=tau*500*dt
        let w=V2(150,3000)*(tau*dt)
        let corner:V2=w/(V2(repeating:1)+w)
        thin=corner.x;soft=corner.y

        // Once nothing has changed for a while it steps back, because on a long
        // straight you stop hearing your own engine.
        slow+=(goal-slow)*min(1,step*0.8)
        still+=step
        if abs(goal-slow)>limit*0.02 || abs(foot-load)>0.1 {still=0}
        cairn?.steer(dt,step,field:f,share:share,load:load,heat:heat,nose:nose,steady:still,
                     shifting:pause>0,audible:hold>0)
        let easy=mix(0.0135,0.0195,ease(0.2,0.95,share))
        let hard=mix(0.025,0.0325,ease(0.12,0.55,share))
        let back:Float=1-block.cruiseDuck*ease(4,14,still),cut:Float=pause>0 ? 0.7:1
        let aim:Float=mix(easy,hard,load*(1.6-0.6*load))*block.loud*back*cut
        let mean=tally/(64*push*push)
        tally=0
        if abs(foot-load)>0.15 {meter=max(meter,9)}     // Listen harder while things are changing
        // Nothing can be learned from an engine that isn't turning.
        if rate>10 {power+=(mean-power)*min(1,step*meter)}
        meter+=(3-meter)*min(1,step*3)
        wantTrim=min(1.2,aim/(push*max(power,0.0004).squareRoot()))
    }

    // Put another engine in, already doing what the field says.
    private mutating func build(_ f:MillField) {
        clear()
        model=f.model
        block=Self.block(model)
        cairn=model==Self.cairnModel ? CairnTurbos():nil
        rev=clamp(f.rpm,0,max(1000,f.limit)*1.04);pace=0;slow=rev;still=0
        load=clamp(f.throttle,0,1);drag=0;nose=clamp(f.hood,0,1)
        gear=f.gear;since=9;pause=0;blip=0
        heat=0;hot=load;spool=0;dump=0;owed=false
        slot=0;crank=0;due=0.5
        power=0.025;meter=25;trim=0.12
    }

    private mutating func clear() {
        for i in ring.indices {ring[i] = .zero}
        queue = .zero;charge = .zero;press = .zero;dull = .zero;torn = .zero
        band = .zero;low = .zero;voice = .zero;amount = .zero
        chime = .zero;rest = .zero;grit = .zero;drift = .zero
        sway=0;lean=0;airy=0;tally=0;gate=0
        note=0;noteLow=0;noteSum=0;fullSum=0;notePower=0;fullPower=0
        spare=0;wantSpare=0
    }

    // In the order of Vehicle.rawValue.
    private static func block(_ model:Int)->Block {
        var b=Block()
        switch model {
        case 1:     // Vesper S. A straight six that growls, then howls
            b.cylinders=6;b.side=0b101010;b.lope=0.3
            b.late=0.0003;b.weak=0.87;b.runner=0.00015
            b.pipe=V4(0.0029,0.0035,0.0085,0.00205);b.bounce=V4(0.42,0.42,0.34,0.58)
            b.voice=V4(120,315,790,2900)
            b.pulling=V4(0.55,0.85,1.5,1.6);b.lifted=V4(0.8,0.7,0.42,0.28)
            b.most=0.6
            b.snap=0.00012;b.rasp=0.8;b.honk=0.6
            b.clatter=0.18;b.iron=V2(980,3300);b.rattle = .zero
            b.pop=0.022;b.brisk=46;b.bite=18;b.gap=0.085
            b.wide=0.6;b.loud=1
        case 2:     // Parcel 83. A diesel, and it wants you to know
            b.lope=0.5;b.late=0.0004;b.weak=0.92
            b.pipe=V4(0.0033,0.0038,0.0092,0.0027);b.bounce=V4(0.36,0.36,0.3,0.4)
            b.voice=V4(98,235,620,2900)
            b.pulling=V4(0.6,0.95,1.15,0.95);b.lifted=V4(0.8,0.75,0.5,0.35)
            b.snap=0.0002;b.rasp=0.55;b.honk=0.25
            b.clatter=2.1;b.iron=V2(880,2950);b.rattle=V2(0.7,0.3)
            b.pop=0;b.brisk=28;b.bite=8;b.gap=0.24
            b.wide=0.35;b.loud=0.95
        case 3:     // Marten RX. Flat four, pipes of four different lengths, one turbo
            b.side=0b1100;b.lope=0.85
            b.late=0.0015;b.weak=0.85;b.runner=0.0011
            b.pipe=V4(0.0036,0.0049,0.0078,0.0024);b.bounce=V4(0.46,0.46,0.34,0.45)
            b.voice=V4(115,290,740,2800)
            b.pulling=V4(0.75,0.95,1.3,1.5);b.lifted=V4(0.85,0.75,0.5,0.4)
            b.snap=0.00013;b.rasp=1;b.honk=0.35
            b.clatter=0.25;b.iron=V2(900,3100);b.rattle = .zero
            b.whine=1;b.teeth=14;b.boost=0.8;b.surge=1
            b.pop=0.045;b.brisk=48;b.bite=14;b.gap=0.07
            b.wide=0.65;b.loud=1.04
        case 4:     // Harbour Cab. A quiet four, and an electric motor doing the pulling away
            // Its old pipes all rang at about 180 Hz, and flat out it fires at
            // 177. These ring above that, and the tailpipe favours the overtones.
            b.lope=0.15;b.late=0.0002;b.weak=0.9;b.runner=0.0001
            b.pipe=V4(0.0019,0.0024,0.0077,0.0024);b.bounce=V4(0.3,0.3,0.26,0.35)
            b.voice=V4(112,265,640,2600)
            b.pulling=V4(0.5,0.9,1.1,0.5);b.lifted=V4(0.8,0.7,0.4,0.2)
            b.most=0.6
            b.snap=0.0002;b.rasp=0.45;b.honk=0.18
            b.clatter=0.12;b.rattle = .zero
            b.whine=0.8;b.teeth=21
            b.pop=0;b.brisk=26;b.bite=5;b.gap=0.16
            b.wide=0.3;b.loud=0.82
        case 5:     // Kestrel '71. An old V8, each bank out of step with itself
            b.cylinders=8;b.side=0b10010110;b.idle=740;b.lope=1
            b.late=0.0009;b.weak=0.8;b.runner=0.0005
            b.pipe=V4(0.0044,0.0053,0.0108,0.0033);b.bounce=V4(0.46,0.46,0.36,0.5)
            b.voice=V4(84,180,410,2500)
            b.pulling=V4(0.95,1.05,1.1,1);b.lifted=V4(1,0.85,0.45,0.25)
            b.most=0.6
            b.snap=0.00018;b.rasp=0.85;b.honk=0.5
            b.clatter=0.3;b.iron=V2(700,2800);b.rattle = .zero
            b.pop=0.014;b.brisk=32;b.bite=13;b.gap=0.24
            b.wide=0.7;b.loud=1.06
        case 6:     // Division 6. A V6 that fires long, short, long, short
            b.cylinders=6;b.side=0b101010;b.lope=0.4
            b.odd=0.22;b.late=0.0003;b.weak=0.9;b.runner=0.0002
            b.pipe=V4(0.0033,0.0038,0.0082,0.0023);b.bounce=V4(0.42,0.42,0.34,0.45)
            b.voice=V4(104,255,630,2750)
            b.pulling=V4(0.75,0.95,1.25,1.2);b.lifted=V4(0.85,0.75,0.4,0.25)
            b.snap=0.00015;b.rasp=0.75;b.honk=0.4
            b.clatter=0.16;b.iron=V2(900,3000);b.rattle = .zero
            b.pop=0.01;b.brisk=42;b.bite=16;b.gap=0.1
            b.wide=0.5;b.loud=1
        case 7:     // Atlas Freight. Six big slow cylinders and a turbo that takes its time
            b.cylinders=6;b.side=0b101010;b.idle=685;b.lope=0.5
            b.late=0.0006;b.weak=0.9;b.runner=0.0004
            b.pipe=V4(0.0058,0.0066,0.0135,0.0037);b.bounce=V4(0.34,0.34,0.24,0.35)
            b.voice=V4(68,158,430,2700)
            b.pulling=V4(0.7,0.95,1.15,0.95);b.lifted=V4(0.85,0.75,0.45,0.35)
            b.snap=0.00025;b.rasp=0.7;b.honk=0.25
            b.clatter=1.7;b.iron=V2(640,2750);b.rattle=V2(0.5,0.32)
            b.whine=0.35;b.teeth=16;b.boost=0.9;b.surge=0.5
            b.pop=0;b.brisk=15;b.bite=4;b.gap=0.38
            b.wide=0.4;b.loud=1.06
        case 8:     // Wren 24. The bus. Half engine, half windows
            b.cylinders=6;b.side=0b101010;b.idle=655;b.lope=0.6
            b.late=0.0007;b.weak=0.88;b.runner=0.0004
            b.pipe=V4(0.0051,0.0059,0.0125,0.0034);b.bounce=V4(0.34,0.34,0.24,0.35)
            b.voice=V4(74,172,470,2850)
            b.pulling=V4(0.7,1,1.2,0.9);b.lifted=V4(0.85,0.8,0.5,0.35)
            b.snap=0.00022;b.rasp=0.6;b.honk=0.2
            b.clatter=1.3;b.iron=V2(760,2950);b.rattle=V2(0.8,0.22)
            b.whine=0.7;b.teeth=15;b.boost=0.5
            b.pop=0;b.brisk=14;b.bite=4.5;b.gap=0.32
            b.wide=0.42;b.loud=1.02
        case Self.cairnModel:
            // An even-fire inline six (1-5-3-6-2-4). The front/rear
            // three-cylinder collectors alternate into one long silencer.
            b.cylinders=6;b.side=0b101010;b.idle=780;b.lope=0.2
            b.late=0.00023;b.weak=0.94;b.runner=0.00025
            b.pipe=V4(0.0033,0.0039,0.0106,0.0027)
            b.bounce=V4(0.38,0.49,0.41,0.44)
            b.voice=V4(97,234,615,2640)
            b.pulling=V4(0.76,1.22,0.95,0.53);b.lifted=V4(0.92,0.90,0.39,0.13)
            b.most=0.46
            b.snap=0.00014;b.rasp=0.71;b.honk=0.52
            b.clatter=0.13;b.iron=V2(888,2970);b.rattle = .zero
            b.whine=0.20;b.teeth=13
            b.pop=0;b.brisk=45;b.bite=19;b.gap=0.115
            b.wide=0.50;b.loud=1.04;b.cruiseDuck=0.26
        default:break   // Midge GT. Small, buzzy, and louder than it is fast
        }
        return b
    }
}

// Two parallel small compressors. Their envelopes follow load and residual
// pressure, so holding one RPM does not wind a fixed oscillator up with it.
private struct CairnTurbos {
    private var spool=V2.zero
    private var low=V2.zero,high=V2.zero
    private var lowStep=V2.zero,highStep=V2.zero
    private var level=V2.zero,target=V2.zero,step:Float=0
    private var vent:Float=0
    private var blowing=false,shifting=false,armed=false
    private var fuel:Float=0,wait:Float=0
    private var shots=0
    private var bass:Float=0,boom:Float=0,boomStep:Float=0
    private var relief:Float=0,wantRelief:Float=0
    private(set) var ears=V2(repeating:1)
    private(set) var width:Float=1

    mutating func steer(_ dt:Float,_ span:Float,field:MillField,share:Float,load:Float,
                        heat:Float,nose:Float,steady:Float,shifting cut:Bool,audible:Bool) {
        let pedal=sat(field.throttle)
        let drive=audible && field.gear>0
        let pressure=spool.sum()*0.5
        let open=drive && pedal>0.30
        if drive && pressure>0.31 && ((blowing && !open) || (cut && !shifting)) {
            // The short shift breath is less open than a deliberate lift.
            vent=max(vent,pressure*(cut ? 0.47:0.79))
        }
        blowing=open;shifting=cut

        let demand=drive ? load*ease(0.19,0.66,share):0
        let rates=demand>pressure ? V2(5.3,3.8):V2(2.9,2.2)
        spool+=(V2(repeating:demand)-spool)*rates*span
        vent*=max(0,1-span*17)

        if heat<0.19 || pressure<0.20 {armed=false}
        if drive && !cut && pedal>0.56 && pressure>0.37 && heat>0.27 {armed=true}
        if armed && pedal<0.19 && field.coast>0.34 && share>0.31 && drive && !cut {
            fuel=clamp(heat*1.6,0.43,1)
            shots=heat>0.49 ? 3:2
            wait=0.045
            armed=false
        }
        if !drive || pedal>0.31 || cut || share<0.24 {
            shots=0
            if !drive || cut || share<0.24 {armed=false}
        }
        wait=max(0,wait-span)

        // A breath at the front, with two broad, related bands of torn air.
        // Leave the radio's speech band to the radio.
        let listener=mix(0.28,1.08,nose)
        let resolved=spool*spool
        target=(resolved*V2(0.126,0.106)+V2(0.195,0.162)*vent)*listener
        let l=(V2(2700,3030)+spool*V2(430,580))*(tau*dt)
        let h=(V2(5300,6400)+spool*V2(1090,1140))*(tau*dt)
        lowStep=l/(V2(repeating:1)+l)
        highStep=h/(V2(repeating:1)+h)
        step=min(1,dt*190)
        // The long back box has a 154 Hz boom at two different crank orders.
        // Relieve it on a held pedal while leaving a pull through it intact.
        boomStep=tau*154*dt
        wantRelief=0.48*ease(0.35,1.1,steady)

        let balance=clamp(field.pan,-1,1)*0.64
        let panEase=min(1,span*22)
        ears+=(V2(1-balance,1+balance).squareRoot()-ears)*panEase
        // Move the whole car towards the listener's ear, with less stereo
        // separation when the exhaust ports are seen on the same side.
        width+=(1-abs(balance)*0.94-width)*panEase
    }

    @inline(__always) mutating func sample(_ white:V2)->Float {
        low+=(white-low)*lowStep
        high+=(white-high)*highStep
        level+=(target-level)*step
        return dot(high-low,level)
    }

    @inline(__always) mutating func reduceBoom(_ signal:Float)->Float {
        boom+=(signal-bass-boom*0.23)*boomStep
        bass+=boom*boomStep
        relief+=(wantRelief-relief)*step
        return signal-boom*0.23*relief
    }

    @inline(__always) mutating func afterfire()->Float {
        guard shots>0 && wait<=0 else {return 0}
        shots-=1
        wait=shots==2 ? 0.073:0.11
        let burst=fuel
        fuel*=0.69
        return burst
    }
}
