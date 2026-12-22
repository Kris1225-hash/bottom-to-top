import Foundation
import simd

// What's going on in the arcade in this picture.
struct PierField {
    var gain:Float=0,pan:Float=0                    // On or off, and which way it all leans
    var power:Float=0,wheel:Float=0                 // The mains, and the shelf: 0 is back, 0.5 is right out
    var moving:Bool=false,hand:Bool=false           // Is the shelf going, and is somebody winding it
    var coat:Float=0,load:Float=0,phone:Float=0     // Win walking, pennies in the van, and the change booth
    var serial:Int=0,event:Int=0                    // A new serial sets off the event
    var spread:Float=0,count:Int=1                  // Where along the shelf, and how many pennies
}

// Win's arcade: a penny pusher, a knife switch, an old organ, a telephone and a
// coat. Nearly all of it is one thing hitting another, so there's a rack of
// things that ring, and the rest is deciding what gets hit and when.
struct PierSound {
    private typealias Eight = SIMD8<Float>
    private typealias Sixteen = SIMD16<Float>
    private enum Thing:Int {
        case bell,gong,other,box,cup,key,tag,blade      // One of each, so these always ring out
        case penny,pin,tooth,hook,bulb,sewn             // These share twelve places
    }
    // Partials in Hz, how long each lasts, how loud in hundredths, and the click of contact.
    private struct Stuff {
        var hz:V4,last:V4,loud:V4,click:Float
        init(_ hz:V4,_ last:V4,_ loud:V4,_ click:Float) {
            self.hz=hz;self.last=last;self.loud=loud;self.click=click
        }
    }
    // Four things that can ring. Thing n has lanes n, n+4, n+8 and n+12.
    private struct Rack {
        var now=Sixteen.zero,last=Sixteen.zero,bend=Sixteen.zero,keep=Sixteen.zero
        var l=V4.zero,r=V4.zero,busy:Float=0
        @inline(__always) mutating func ring()->V2 {
            let next:Sixteen=bend*now-keep*last
            last=now;now=next
            let half=next.lowHalf+next.highHalf
            let each:V4=half.lowHalf+half.highHalf
            return V2(dot(each,l),dot(each,r))
        }
    }
    // Something that takes a while: which event, how far along, and when its next knock is due.
    private struct Act {
        var kind=0,step=0,count=1
        var wait:Float=0,gap:Float=0,size:Float=1,place:Float=0
    }

    private var racks=[Rack](repeating:Rack(),count:5)
    private var until=[Float](repeating:0,count:20),ranks=[Int](repeating:0,count:20)
    private var acts=[Act](repeating:Act(),count:8)
    private var tap=V2.zero,seen=0
    private var slide:Float=0,arc:Float=0,byHand=false,answered=false

    // Noise through eight holes, from a hiss to a handful of gravel. Lanes: motor,
    // shelf, organ, pennies sliding, and then the van: floor, sides, clatter, wash.
    private var often=Eight.zero,heap=Eight.zero,tune=Eight.zero,band=Eight.zero,low=Eight.zero
    private var bedL=Eight(0.57,0.66,0.7,0.5,0.4,0.56,0.28,0.69)
    private var bedR=Eight(0.42,0.74,0.9,0.5,0.4,0.43,0.41,0.5)
    private static var width:Eight {Eight(0.5,0.7,0.8,0.5,0.4,0.5,0.35,0.6)}

    // The mains, the motor, and the shelf as far as anybody can tell from here.
    private var live:Float=0,mains:Float=0,spin:Float=0,rotor:Float=0
    private var turn:Float=0,pace:Float=0,front=false,cue=false
    private var cog:Float=0,odd=false,oil:Float=0.6
    private var phase=V4.zero,rate=V4.zero,level=V4.zero    // Lanes: mains, gears, a dry bearing
    private var bright=false,lit=0,peep=0,lamp:Float=0      // The bulbs

    // The organ. Lanes: the tune, the bass, and the two that answer it.
    private var drive:Float=0,wind:Float=0,sag:Float=0,puff:Float=0,breath:Float=0,blowing:Float=0
    private var rest:Float=0,beat:Float=0,grace:Float=0,phrase=0,playing=false,tongued=false
    private var hertz=V4(repeating:540),note=V4.zero,pipe=V4.zero,upper=V4.zero
    private var valve=V4.zero,speak=V4.zero,early=V4.zero
    private static var stops:V4 {V4(1,0.5,0.28,0.28)}

    // Win's coat, the van and the telephone.
    private var wool:Float=0,stride:Float=0,foot:Float=1
    private var mass:Float=0,rush:Float=0,crest:Float=0
    private var ringing:Float=0,clap:Float=0,second=false

    // The room: lino, enamel, a high ceiling, and four dull echoes because of all the coats.
    private var room=[V4](repeating:.zero,count:4096),head=0
    private var far=SIMD4<Int>(1,1,1,1),stale=V4.zero,dull:Float=0.4,roomy:Float=1

    private var side=V2(repeating:1),lean=V2(repeating:1)
    private var gate:Float=0,hold:Float=0,dt:Float=1/48000
    private var seed:UInt32=105309                  // One for every penny in the van
    private var tick=0,asleep=true

    init() {}

    // Left and right. Neither can reach 0.17, whatever the field says.
    @inline(__always) mutating func sample(_ dt:Float,_ f:PierField)->V2 {
        if tick==0 {steer(dt,f)}
        tick=(tick+1)&31
        if asleep {return .zero}
        return run(dt)
    }

    private mutating func run(_ dt:Float)->V2 {
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let more=seed &* 2654435769
        let dice=V4(Float(seed&65535),Float(seed>>16),Float(more&65535),Float(more>>16))
        let white:V4=dice/32768-V4(repeating:1)

        var out:V2=tap*white.w
        tap-=tap*(dt*600)
        for i in racks.indices where racks[i].busy>0 {out+=racks[i].ring()}

        if blowing>0.00001 {
            // Small pipes, and a smaller one on top of each that never quite agrees with it
            pipe+=note
            pipe-=floor(pipe)
            upper+=note*2.0032
            upper-=floor(upper)
            speak+=(valve-speak)*(dt*45)
            early+=(valve-early)*(dt*150)
            let one=Self.wave(pipe),two=Self.wave(upper)
            let body:V4=one*(V4(repeating:1.3)-one*one*0.72)
            let sung:Float=dot(body,speak)+dot(two,early)*0.5
            out+=V2(0.87,1.12)*(sung*blowing)
        }

        // Knocks and tunes go round the room. The hum and the hiss stay where they are.
        let back=V4(heard(far.x,0),heard(far.y,1),heard(far.z,2),heard(far.w,3))
        stale+=(back-stale)*dull
        let shared:Float=stale.sum()*0.5,sent:Float=(out.x+out.y)*0.5*roomy
        room[head]=(stale-V4(repeating:shared))*0.74+V4(repeating:sent)
        head=(head+1)&4095
        out+=V2(stale.x-stale.z,stale.y-stale.w)*0.2

        let size:V4=abs(white)
        let fine:V4=white*simd_max(size-often.lowHalf,V4.zero)
        let rough:V4=white*simd_max(size-often.highHalf,V4.zero)
        let gust:Eight=Eight(lowHalf:fine,highHalf:rough)*heap
        band+=(gust-low-band*Self.width)*tune
        low+=band*tune
        let bl:Eight=band*bedL,br:Eight=band*bedR
        out+=V2((bl.lowHalf+bl.highHalf).sum(),(br.lowHalf+br.highHalf).sum())

        phase+=rate
        phase-=floor(phase)
        let s=Self.wave(phase),q:V4=s*s
        let hum:Float=s.x*(1.2-0.8*q.x)+0.3-0.6*q.x
        let cry:Float=s.z*(1.9-1.2*q.z)+0.5-q.z
        let drone:V4=V4(hum,s.y,cry,0)*level
        out+=V2(dot(drone,V4(1,1.12,1.1,0)),dot(drone,V4(1,0.87,0.9,0)))

        side+=(lean-side)*(dt*20)
        gate+=(hold-gate)*(dt*16)
        let all:V2=out*side*gate
        let tall:V2=all*all*35
        return all/(V2(repeating:1)+tall*tall).squareRoot().squareRoot()
    }

    // Everything slower than a waveform, once every 32 samples.
    @inline(never) private mutating func steer(_ dt:Float,_ f:PierField) {
        let step=dt*32
        hold=clamp(f.gain,0,1)
        if asleep {
            // Whatever happened while nobody could hear has been and gone.
            if hold<=0 {seen=f.serial;return}
        } else if hold<=0 && gate<0.0004 {
            clear()
            seen=f.serial;asleep=true
            return
        }
        self.dt=dt;byHand=f.hand
        let p=clamp(f.pan,-1,1)*0.7
        lean=V2((1-p).squareRoot(),(1+p).squareRoot())
        if asleep {
            // It all starts from nothing, so the door can open at once.
            asleep=false
            side=lean;gate=hold
        }

        if f.serial != seen {
            seen=f.serial
            if seen != 0 {begin(f)}
        }
        for i in acts.indices where acts[i].kind>0 {
            acts[i].wait-=step
            if acts[i].wait<=0 {play(i)}
        }
        machine(step,f)
        lamps(step)
        organ(step,f.moving)
        let shake=walk(step,clamp(f.coat,0,1)),tumble=van(step,clamp(f.load,0,1))
        gravel(shake,tumble)
        ringer(step,clamp(f.phone,0,1))

        // It all fits up to 98 kHz. Past that the room shrinks, so two echoes never land together.
        let walls:V4=V4(0.0193,0.0269,0.0341,0.0417)*min(1/dt,98000),top:Float=tau*5000*dt
        far=SIMD4<Int>(Int(walls.x),Int(walls.y),Int(walls.z),Int(walls.w))
        dull=top/(1+top)
        roomy+=((tumble>0.01 ? 0.15:1)-roomy)*min(1,step*4)    // The van's a much smaller room
        for i in racks.indices where racks[i].busy>0 {
            racks[i].busy-=step
            if racks[i].busy<=0 {racks[i].now = .zero;racks[i].last = .zero}
        }
        for i in 8..<20 {until[i]=max(0,until[i]-step)}

        // The motor and the shelf hiss, and sliding pennies are gravel.
        let speed:Float=min(1.3,max(0,pace)/0.385),glide:Float=abs(sin(tau*turn))*speed
        let few:Float=900*dt
        heap[0]=0.046*spin*(1+0.4*sin(tau*rotor))
        heap[1]=0.061*glide
        often[3]=1-few
        heap[3]=0.45*slide/(few*48000*dt)
        if arc>0.02 {
            // The switch borrows their hole to spit through. It's solid fizz, because
            // grains go off like caps, and it swells a hundred times a second.
            let spit:Float=0.25+0.75*sq(sin(pi*phase.x))
            often[3]=0
            heap[3]=0.1*arc*spit+0.067*slide
        }
        slide-=slide*min(1,step*9)
        arc-=arc*min(1,step*40)
        let motorHz:Float=1150*(0.35+0.65*spin),shelfHz:Float=480+200*glide
        let airHz:Float=1.7*hertz.x,slideHz:Float=3400+1500*arc
        tune=Eight(motorHz,shelfHz,airHz,slideHz,78,390,2250,5600)*(tau*dt)
    }

    // The shelf, and whoever or whatever is pushing it.
    private mutating func machine(_ step:Float,_ f:PierField) {
        live=f.hand ? 0:clamp(f.power,0,1)
        let motor:Float=f.moving ? live:0,manual=live<0.5
        mains+=(live-mains)*min(1,step*9)
        spin+=(motor-spin)*min(1,step*(motor>spin ? 2.5:1.6))
        rotor+=23*spin*step
        rotor-=floor(rotor)

        // Where it's got to only comes once a picture, so it's followed and not read.
        var gap=f.wheel-turn
        gap-=gap.rounded()
        if abs(gap)>0.15 {turn=f.wheel-floor(f.wheel);front=turn>=0.5;gap=0}
        pace+=gap*200*step
        if !f.moving {pace-=pace*min(1,step*25)}
        turn+=(pace+gap*28)*step
        turn-=floor(turn)
        let speed=max(0,pace)/0.385
        cue=false
        if f.moving && speed>0.1 {
            if !front && turn>=0.5 && turn<0.75 {
                // Right out, and the front row leans over for a look
                front=true;cue=true
                hit(.tooth,manual ? 0.3:0.42,0.1,1.15)
                hit(.penny,0.09,0.4*roll())
            } else if front && turn<0.25 {
                front=false
                hit(.tooth,manual ? 0.35:0.5,-0.15,0.8);hit(.box,0.15,-0.1,1.3)
                oil=0.6+0.4*roll()
            }
            // A ratchet by hand, a chain when there's a motor
            cog+=pace*step*(manual ? 16:12)
            if cog>=1 {
                cog-=1;odd.toggle()
                let tick:Float=(manual ? 0.24:0.1)*(odd ? 0.6:1),pitch:Float=manual ? 1.3:0.85
                hit(.tooth,tick,-0.25,pitch+0.06*roll())
            }
        }

        // By hand there's a bearing that wants oil, once on the push and once on the pull.
        let push=clamp((turn-0.15)/0.05,-1,1),pull=clamp((turn-0.66)/0.035,-1,1)
        let dry:Float=sq(1-push*push)+0.6*sq(1-pull*pull)
        let cry:Float=f.moving && manual ? 0.0055*dry*oil*min(1,speed*1.6):0
        let gears:Float=0.0035*spin*(1+0.4*sin(tau*rotor)),hum:Float=0.0101*mains
        level+=(V4(hum,gears,cry,0)-level)*min(1,step*120)
        let gearHz:Float=253*spin,cryHz:Float=1180+330*dry-160*push
        rate=V4(100,gearHz,cryHz,0)*dt
    }

    // They come on along the top from left to right, each with a chirrup. One of
    // them never quite settles. When they go off, the glass ticks as it cools.
    private mutating func lamps(_ step:Float) {
        let on=live>0.5
        if on != bright {
            bright=on;peep=0;lamp=on ? 0.1:0.5
            if on {lit=0;rest=max(rest,2.2)}
        }
        lamp-=step
        if lamp>0 || (!on && lit==0) {return}
        if on {
            let place:Float=lit<9 ? 0.2*Float(lit)-0.8:0.5
            let pitch:Float=0.85+0.14*Float(peep)+0.02*Float(lit)
            hit(.bulb,0.6,place,pitch)
            peep=(peep+1)&3
            if peep>0 {lamp=0.027;return}
            lamp=lit<9 ? 0.11+0.06*roll():9+5*roll()
            lit=min(9,lit+1)
        } else {
            hit(.bulb,0.3,0.9*roll(),1.95+0.2*roll())
            lit=min(5,lit)-1
            lamp=0.55+0.4*roll()
        }
    }

    // One motor turns the barrel and pushes the shelf, so the tune keeps time with
    // the pennies. It asks, and the next time round it answers itself.
    private mutating func organ(_ step:Float,_ moving:Bool) {
        drive+=(live-drive)*min(1,step*(live>drive ? 3:1.5))
        if playing {
            // A waltz hurries to two and takes its time over three. A beat is a sixth of the shelf's round trip.
            let was=floor(beat),lilt:Float=1+0.09*sin(tau*beat/3)
            beat+=step*drive*lilt/0.4333
            let at=floor(beat),part=beat-at,n=Int(at)
            if at != was && n>=0 && n<30 {keys(n)}
            if part>0.5 {valve.z=0;valve.w=0}
            if part>0.88 {
                valve.y=0
                if tongued {valve.x=0}
            }
            if n>=30 {phrase=1-phrase}
            if n>=30 || drive<0.08 {playing=false;valve = .zero;rest=35+5*roll()}
        } else {
            // It waits for the shelf to come right out, unless the shelf isn't coming.
            rest-=step
            if live>0.5 && rest<=0 && (cue || !moving || rest < -3) {playing=true;beat = -3;puff=0.02}
        }
        wind+=((playing ? drive:0)-wind)*min(1,step*(playing ? 4:2.5))
        sag+=(valve.sum()*0.003-sag)*min(1,step*18)
        puff-=puff*min(1,step*28)
        grace-=step
        let pump=sin(tau*beat)                      // The bellows, once a beat
        let droop:Float=0.42*sq(1-wind)+sag         // Short of breath is flat
        let flat:Float=1-droop+0.0022*pump
        note=hertz*(flat*dt)
        if grace>0 {note.x*=1.1225}
        blowing=0.02*wind*(1+0.07*pump)
        heap[2]=1.29*wind*(0.008+breath*early.x+puff)
    }

    // The pins on the barrel lift the keys.
    private mutating func keys(_ n:Int) {
        let row=Self.bar(phrase*10+n/3),third=n%3,sing=Int(row[third])
        if sing<0 {valve.x=0}
        press(0,sing%100)
        if sing>100 {grace=0.065}
        if third==0 {press(1,Int(row[3]))} else {
            press(2,Int(row[2+2*third]))
            press(3,Int(row[3+2*third]))
        }
        // A pipe has to stop before it can speak again, so look ahead.
        tongued=n<29 && Self.bar(phrase*10+(n+1)/3)[(n+1)%3] != 0
    }

    private mutating func press(_ lane:Int,_ n:Int) {
        if n<=0 {return}
        // No two pipes quite agree, and the top one is nearly gone. It's more breath than note.
        let sour:Float=Float(n*37%11-5)*0.0006,gone=n==86
        let octaves:Float=Float(n-60)/12,high:Float=pow(2,octaves)
        hertz[lane]=270*high*(1+sour)
        valve[lane]=gone ? 0.5:Self.stops[lane]
        if lane==0 {breath=gone ? 0.09:0}
        puff=max(puff,lane==0 ? 0.045:0.018)
        tap+=V2(0.9,1.1)*0.0015
    }

    // What's pinned to the barrel, a bar of three to a row: the tune on each beat,
    // the bass, a pair for the second beat and a pair for the third. 60 is the
    // lowest do. 0 leaves things alone, -1 stops the tune, and 100 more has a
    // grace note. It climbs an octave and never gets there. The answer comes
    // down again, and its last note is always late, because that pin's worn.
    private static func bar(_ n:Int)->SIMD8<Int16> {
        switch n {
        case 1: return SIMD8<Int16>(74,0,72,60,64,67,64,67)
        case 2: return SIMD8<Int16>(79,0,76,59,64,67,64,67)
        case 3: return SIMD8<Int16>(77,0,76,57,69,72,64,69)
        case 4: return SIMD8<Int16>(181,0,0,57,65,69,65,72)
        case 5: return SIMD8<Int16>(79,0,77,53,62,69,62,69)
        case 6: return SIMD8<Int16>(84,0,81,54,62,69,62,69)
        case 7: return SIMD8<Int16>(83,0,81,55,62,67,62,67)
        case 8: return SIMD8<Int16>(86,0,0,55,65,71,65,71)
        case 9: return SIMD8<Int16>(0,-1,0,0,0,0,0,0)

        case 11:return SIMD8<Int16>(86,0,84,53,65,69,65,69)
        case 12:return SIMD8<Int16>(81,0,77,57,65,72,65,72)
        case 13:return SIMD8<Int16>(184,0,80,56,65,72,65,72)
        case 14:return SIMD8<Int16>(79,0,76,55,64,72,64,72)
        case 15:return SIMD8<Int16>(77,0,76,53,62,69,62,69)
        case 16:return SIMD8<Int16>(74,0,79,55,65,71,65,71)
        case 17:return SIMD8<Int16>(76,0,74,55,64,67,65,71)
        case 18:return SIMD8<Int16>(0,72,0,0,0,0,64,67)
        case 19:return SIMD8<Int16>(0,0,-1,60,0,0,0,0)
        default:return SIMD8<Int16>(0,0,0,60,64,67,64,67)   // Both of them wait a bar before they start
        }
    }

    // Pennies sewn to wool: a shake for the foot, and a smaller one for the hem
    // coming after it. She's the only person in Truro who sounds like a sleigh.
    private mutating func walk(_ step:Float,_ coat:Float)->Float {
        if coat>0.01 && wool<0.01 {stride=0}
        wool+=(coat-wool)*min(1,step*(coat>wool ? 40:7))
        if wool<0.004 {return 0}
        stride+=step*(1.6+0.5*wool)
        if stride>=1 {stride-=1;foot = -foot}
        let after:Float=stride<0.5 ? stride+0.5:stride-0.5
        let heel:Float=exp(-8*stride),hem:Float=exp(-10*after)
        let shake:Float=wool*(heel+0.55*hem),chance:Float=shake*110*step
        if 0.5+0.5*roll()<chance {
            let luck=0.5+0.5*roll(),force:Float=(0.16+0.5*luck*luck)*(0.4+0.6*wool)
            hit(.sewn,force,foot*0.3+0.45*roll(),1+0.16*roll())
        }
        return shake
    }

    // Three quarters of a ton of pennies. They slide, pile up at the end, and come back.
    private mutating func van(_ step:Float,_ load:Float)->Float {
        let was=rush
        rush+=((load-mass)*70-rush*6)*step
        mass+=rush*step
        crest=max(crest,abs(rush))
        if rush*was<0 {
            if crest>1 {hit(.box,min(0.9,crest*0.16),0,0.8)}
            crest=0
        }
        if load==0 && abs(rush)+mass*mass<0.01 {rush=0;mass=0;return 0}
        let tumble:Float=min(1,load*0.85+0.1*abs(rush)),chance:Float=tumble*20*step
        if 0.5+0.5*roll()<chance {
            let force:Float=(0.3+0.2*roll())*(0.4+0.6*tumble)
            hit(.penny,force,0.9*roll(),1+0.12*roll())
        }
        return tumble
    }

    // Too many to count, so it's gravel: how often there's a bit of it, and how big.
    private mutating func gravel(_ shake:Float,_ tumble:Float) {
        let rolling:V4=V4(40,260,1100,3400)*tumble,swaying:V4=V4(0,0,500,1900)*shake
        let chance:V4=(rolling+swaying+V4(repeating:20))*dt
        let heavy:V4=V4(13,1.9,0.5,0.125)*tumble.squareRoot(),light:V4=V4(0,0,0.1,0.055)*shake.squareRoot()
        let bits:V4=(heavy+light)/(chance*(48000*dt))
        for i in 0..<4 {often[i+4]=1-chance[i];heap[i+4]=bits[i]}
    }

    // Two rings and a wait. The clapper's between two bells that were never quite a pair.
    private mutating func ringer(_ step:Float,_ loud:Float) {
        if loud<0.001 {answered=false;ringing=0;clap=0;return}
        if answered {return}
        let t=ringing
        ringing+=step
        if ringing>=3 {ringing-=3}
        if t<0.4 || (t>0.6 && t<1) {
            clap-=step
            if clap<=0 {
                clap+=0.02
                second.toggle()
                hit(second ? .other : .gong,(0.8+0.12*roll())*loud,second ? 0.15:-0.15)
            }
        }
    }

    // What the room was carrying n samples ago.
    @inline(__always) private func heard(_ n:Int,_ lane:Int)->Float {room[(head &- n)&4095][lane]}

    // A sine, near enough. x is in turns, from 0 to 1.
    @inline(__always) private static func wave(_ x:V4)->V4 {
        let u:V4=x*2-V4(repeating:1)
        let s:V4=u*(V4(repeating:4)-abs(u)*4)
        return s*(V4(repeating:0.775)+abs(s)*0.225)
    }

    // Pennies can overlap. Anything else that's still going starts again, and when
    // there's no room the least important gives way.
    private mutating func begin(_ f:PierField) {
        let kind=f.event
        if kind<1 || kind>9 {return}
        var slot = -1,least=kind
        for i in acts.indices where acts[i].kind<=least {least=acts[i].kind;slot=i}
        if kind>3 {for i in acts.indices where acts[i].kind==kind {slot=i}}
        if slot<0 {return}
        var a=Act()
        a.kind=kind;a.count=clamp(f.count,1,40)
        a.size=1+0.07*roll()
        a.place=kind<6 ? clamp(f.spread,-1,1):0
        acts[slot]=a
    }

    // One step of something happening. It makes its noise and books the next one.
    private mutating func play(_ i:Int) {
        var a=acts[i]
        let n=a.step,k=a.kind,c=a.count,p=a.place,near=a.place*0.3
        let luck=0.5+0.5*roll(),other=0.5+0.5*roll(),stray=roll()
        var wait:Float=0                            // Nothing more to come
        a.step+=1
        switch k {
        case 1:     // In at the slot, down past the pins, and round on its edge until it lies flat
            if n==0 {hit(.pin,0.7,p,0.75,k);wait=0.05}
            else if n<6 {
                let sooner:Float=pow(0.86,Float(n))
                hit(.pin,0.35+0.4*luck,p+0.12*stray,1+0.12*stray,k)
                wait=0.09*sooner*(0.85+0.3*other)
            } else {
                if n==6 {hit(.box,0.14,p*0.5,1.5)}
                wait=settle(&a,n-6,1)
            }
        case 2:     // Over the edge. One rattles and lies down, forty come like a shelf giving way
            let crowd=min(1,Float(c)/12)
            if n==0 {
                slide=max(slide,0.3+0.7*crowd)
                bedL[3]=0.5*(1-0.8*p).squareRoot();bedR[3]=0.5*(1+0.8*p).squareRoot()
                wait=0.03
            } else if c==1 {wait=settle(&a,n-1,0.9)}
            else {
                let total=min(44,c+c/2+2),along:Float=Float(n)/Float(total)
                let force:Float=(0.35+0.6*luck)*(1-0.5*along),at:Float=p+(0.1+0.25*crowd)*stray
                hit(.penny,force,at,1+0.09*roll(),k)
                if n<4 && c>4 {hit(.box,0.1,p*0.5,1.5)}
                let gap:Float=0.006+0.055/(1+0.1*Float(c)),thin:Float=1+1.8*along*along*along
                if n<total {wait=gap*thin*(0.4+1.2*other)}
            }
        case 3:     // Into the cup. The first rings the tin, and the rest mostly land on each other
            let coins=min(c,30),coin=n/2
            if coin>=coins {
                let after=n-2*coins,faint:Float=pow(0.84,Float(after))
                hit(.cup,0.2*faint,near)
                wait=settle(&a,after,0.4)
            } else if n&1==0 {
                let empty:Float=1/(1+0.16*Float(coin))
                hit(.cup,(0.7+0.3*luck)*empty,near)
                hit(.penny,0.6+0.35*luck,near+0.12*stray,1+0.08*stray,k)
                wait=0.011+0.012*other
            } else {
                hit(.penny,0.28+0.2*luck,near-0.12*stray,1.05+0.08*stray,k)
                let gap:Float=0.012+0.08/(1+0.09*Float(coins))
                wait=coin==coins-1 ? 0.06:gap*(0.5+other)
            }
        case 4:     // The tag stands on its edge, thinks about it, and comes down the other way up
            switch n {
            case 0:hit(.tag,0.3,p);hit(.penny,0.2,p,1.1,k);wait=0.1
            case 1:hit(.key,0.2,p);wait=0.09
            case 2:hit(.tag,1,p);hit(.penny,0.45,p,0.95,k);hit(.box,0.08,p*0.5,1.5);wait=0.075
            case 3:hit(.tag,0.3,p);hit(.key,0.12,p);wait=0.045
            default:hit(.penny,0.15,p+0.1,1.06,k)
            }
        case 5:     // The key, the tin and the tag at once, and then the tag goes round the rim
            switch n {
            case 0:hit(.cup,1.15,near);hit(.key,1.1,near);hit(.box,0.3);wait=0.13
            case 1:hit(.key,0.55,near);hit(.cup,0.5,near);wait=0.07
            case 2:hit(.tag,0.7,near);wait=0.06
            case 3:hit(.key,0.25,near);hit(.cup,0.2,near);wait=0.05
            default:
                let fade:Float=pow(0.8,Float(n-4))
                a.gap=n==4 ? 0.06:a.gap*0.82
                hit(.tag,0.34*fade,near);hit(.cup,0.1*fade,near)
                if n<13 {wait=a.gap}
            }
        case 6:     // Knuckles on a big loose pane. It buzzes in its putty and the pennies shiver
            if n==0 {hit(.box,0.95+0.25*luck);hit(.hook,0.9,0,0.62,k);wait=0.021}
            else if n<7 {
                let fade:Float=pow(0.72,Float(n-1))
                hit(.hook,0.34*fade,0,1.5,k)
                wait=0.019+0.004*luck
            } else {
                hit(.penny,0.06+0.14*luck,stray*0.8,1+0.1*roll(),k)
                if n<18 {wait=0.018+0.05*other}
            }
        case 7:     // The catch, the blade and the jaws
            switch n {
            case 0:hit(.tooth,0.55,0.1,1,k);wait=0.085
            case 1:
                hit(.blade,1,0.1);hit(.box,0.5,0.1,1.2);wait=0.038
                arc=byHand ? 0:1
                bedL[3]=0.48;bedR[3]=0.52
            case 2:                                 // The blade bounces, and so does the spark
                hit(.blade,0.35,0.1);wait=0.07
                arc=byHand ? 0:0.4
            default:hit(.tooth,0.2,0.1,1.2,k)
            }
        case 8:     // A hammer, a gong, and a spring that's running down
            let tired:Float=1+0.12*Float(max(0,n-11))
            hit(.bell,0.75+0.2*luck)
            if n<16 {wait=0.098*tired*(0.96+0.08*other)}
        default:    // The receiver comes up, the cradle follows, and the bells get jogged
            switch n {
            case 0:hit(.hook,0.75,0,1,k);answered=true;wait=0.055
            case 1:hit(.hook,0.42,0,1.35,k);hit(.gong,0.16);wait=0.06
            case 2:hit(.tooth,0.22,0,1.1,k);hit(.other,0.08);wait=0.12
            default:                                // It's a bad line
                hit(.hook,0.05+0.06*luck,0,2.4,k)
                if n<9 {wait=0.02+0.08*other}
            }
        }
        if wait>0 {a.wait+=wait} else {a.kind=0}
        acts[i]=a
    }

    // A penny that has landed goes round on its edge, quicker and quieter, until it lies flat.
    private mutating func settle(_ a:inout Act,_ n:Int,_ force:Float)->Float {
        a.gap=n==0 ? 0.062:a.gap*0.8
        let fade:Float=pow(0.82,Float(n)),edge:Float=n&1==0 ? 1:1.025
        hit(.penny,force*fade*(n==0 ? 1:0.5),a.place,a.size*edge,a.kind)
        return n<11 ? a.gap:0
    }

    // Hit something. Harder is louder and brighter.
    private mutating func hit(_ thing:Thing,_ force:Float,_ place:Float=0,_ pitch:Float=1,_ rank:Int=0) {
        if force<0.002 {return}
        var n=thing.rawValue
        let shared=n>7
        if shared {
            // Whatever is nearest to done gives way, but never to something that matters less.
            var least:Float=100
            n = -1
            for i in 8..<20 {
                let score:Float=until[i]+(until[i]>0 && ranks[i]>rank ? 100:0)
                if score<least {least=score;n=i}
            }
            if n<0 {return}
            ranks[n]=rank
        }
        let s=Self.stuff(thing),i=n>>2,lane=n&3
        let hard=min(1,force),was:Float=shared ? 0:0.75     // A hammer half stops a bell as it starts it
        let tone:V4=s.loud*V4(1,1,0.4+0.6*hard,0.2+0.8*hard)*(force*0.01)
        for p in 0..<4 {
            let k=p*4+lane,bend=tau*min(0.45,s.hz[p]*pitch*dt),keep=exp(-dt/s.last[p])
            racks[i].bend[k]=2*keep*cos(bend)
            racks[i].keep[k]=keep*keep
            racks[i].last[k]*=was
            racks[i].now[k]=racks[i].now[k]*was+tone[p]*sin(bend)
        }
        until[n]=s.last.max()*7
        racks[i].busy=max(racks[i].busy,until[n])
        let p=clamp(place,-1,1)*0.8,l=(1-p).squareRoot(),r=(1+p).squareRoot()
        racks[i].l[lane]=l;racks[i].r[lane]=r
        tap+=V2(l,r)*(s.click*force*0.01)
    }

    private mutating func roll()->Float {           // -1 to 1
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        return Float(seed>>16)/32767.5-1
    }

    private mutating func clear() {
        for i in racks.indices {racks[i].now = .zero;racks[i].last = .zero;racks[i].busy=0}
        for i in until.indices {until[i]=0}
        for i in acts.indices {acts[i].kind=0}
        tap = .zero;slide=0;arc=0;answered=false
        band = .zero;low = .zero;heap = .zero;level = .zero
        mains=0;spin=0;pace=0;bright=false;lit=0
        if playing {playing=false;rest=31}
        drive=0;wind=0;puff=0;blowing=0;valve = .zero;speak = .zero;early = .zero
        wool=0;mass=0;rush=0;crest=0;ringing=0;clap=0
        for i in room.indices {room[i] = .zero}
        stale = .zero
    }

    // The tuned ones agree with the organ. The cup, the key and its tag make one
    // chord between them, and the telephone is always asking for it.
    private static func stuff(_ thing:Thing)->Stuff {
        switch thing {
        case .bell: return Stuff(V4(540,543.4,1404,2590),V4(1.9,1.7,0.9,0.45),V4(2.6,1.8,2.1,1.1),1)
        case .gong: return Stuff(V4(1019,2780,5140,7900),V4(0.34,0.2,0.09,0.04),V4(2.2,1.1,0.4,0.15),0.6)
        case .other:return Stuff(V4(1212,3290,6060,8900),V4(0.3,0.18,0.08,0.04),V4(2,1,0.35,0.12),0.6)
        case .box:  return Stuff(V4(76,148,267,540),V4(0.085,0.065,0.045,0.02),V4(5,4,3,1.6),1)
        case .cup:  return Stuff(V4(405,1080,1910,3260),V4(0.15,0.13,0.09,0.05),V4(2.6,2.4,1.8,1),1)
        case .key:  return Stuff(V4(1361,3750,7350,11300),V4(0.28,0.17,0.08,0.03),V4(2.4,2,1,0.3),1.2)
        case .tag:  return Stuff(V4(2160,3620,5500,8300),V4(0.16,0.12,0.08,0.05),V4(1.6,1.5,1,0.5),1)
        case .blade:return Stuff(V4(290,810,1720,3260),V4(0.04,0.05,0.035,0.022),V4(4,3.6,2.6,2),2.5)
        case .penny:return Stuff(V4(1650,3100,5360,7220),V4(0.007,0.036,0.024,0.014),V4(3,2.4,1.7,1),2.5)
        case .pin:  return Stuff(V4(2300,4600,6900,9700),V4(0.008,0.02,0.016,0.01),V4(1.4,1.6,1.2,0.6),1.5)
        case .tooth:return Stuff(V4(980,2150,3700,5600),V4(0.009,0.011,0.008,0.005),V4(2,1.7,1,0.5),1.5)
        case .hook: return Stuff(V4(560,1240,2380,3900),V4(0.014,0.012,0.008,0.005),V4(2.8,2.2,1.4,0.7),1.5)
        case .bulb: return Stuff(V4(2350,3180,4700,7100),V4(0.012,0.009,0.006,0.004),V4(1,0.4,0.2,0.1),0)
        case .sewn: return Stuff(V4(3900,6750,9090,12100),V4(0.1,0.07,0.05,0.03),V4(1.3,1,0.7,0.3),0.4)
        }
    }
}
