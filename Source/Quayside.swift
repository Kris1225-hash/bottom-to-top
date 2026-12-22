import Foundation
import simd

// The canting basin at night. An old steam puffer on her chains, two doocots
// on stilts, and a wee grey pigeon with work to do.
//
// There are three ways to make a noise in here. Sixteen bands of filtered
// noise do anything made of air or water. Two racks of things to hit do iron,
// wood and tin. A few sines do anything with a throat. All of it goes out
// over the water and comes back off the far wall, which is what makes it one
// place and not a box of effects.
//
// Nothing allocates or locks, init included. The same calls with the same
// noise always give the same sound. QUAY-NOTES.md has the levels and checks.
struct Quayside {
    // What is going on, sixty times a second. Each V2 is a gain and a pan,
    // apart from sweep, which is how hard bird A and bird B are pulling down.
    struct Field {
        var basin:Float=0
        var boat:V2 = .zero
        var loft:V2 = .zero
        var birdA:V2 = .zero
        var birdB:V2 = .zero
        var sweep:V2 = .zero
        var events:Int=0
        var id:Int=0
    }

    private typealias V4=SIMD4<Float>
    private typealias V8=SIMD8<Float>
    private typealias V16=SIMD16<Float>
    private typealias V64=SIMD64<Float>

    // Anything that takes a while. Each has a lane in wait, stage and size.
    private enum Act:Int {
        case whistle,tin,rival,burstA,burstB,startle,near,far
        case board,proud,chain,yard,creak,shuffle,boiler,lap
    }

    // Partials in Hz, how fast each dies per second, how loud each is, and
    // how long until there is nothing left worth working out.
    private struct Stuff {
        let hz:V4,fall:V4,loud:V4,last:Float
        init(_ hz:V4,_ fall:V4,_ loud:V4,_ last:Float) {
            self.hz=hz;self.fall=fall;self.loud=loud;self.last=last
        }
    }

    // Four things to hit, four partials each. Thing n has lanes n, n+4, n+8
    // and n+12. A partial is a point going round a circle and a knock only
    // ever pushes it, so the sound bends but never jumps.
    private struct Rack {
        var swing=V16.zero,rush=V16.zero,turn=V16.zero,keep=V16.zero
        var l=V4(repeating:1),r=V4(repeating:1)
        var lTo=V4(repeating:1),rTo=V4(repeating:1),busy:Float=0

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
        // A thing that has finished ringing can move at once. A claw is over in
        // a few milliseconds, so it cannot wait for its pan to catch up.
        mutating func stand(_ thing:Int,_ at:V2) {
            lTo[thing]=at.x;rTo[thing]=at.y
            var left:Float=0
            for p in 0..<4 {left+=abs(swing[thing+4*p])+abs(rush[thing+4*p])}
            if left<0.0003 {l[thing]=at.x;r[thing]=at.y}
        }
        mutating func tidy(_ on:Float) {
            let share=min(1,on*50)
            l+=(lTo-l)*share
            r+=(rTo-r)*share
            if busy>0 {
                busy-=on
                if busy<=0 {swing=V16.zero;rush=V16.zero}
            }
        }
    }

    // Four sines, each with a level and a place of its own.
    private struct Choir {
        var phase=V4.zero,step=V4.zero,now=V4.zero,goal=V4.zero
        var l=V4(repeating:1),r=V4(repeating:1),on=false

        @inline(__always) mutating func move(_ ease:Float) {
            phase+=step
            phase-=floor(phase)
            now+=(goal-now)*ease
        }
        @inline(__always) mutating func hum(_ ease:Float)->V2 {
            move(ease)
            let v:V4=Quayside.wave(phase)*now
            return V2(dot(v,l),dot(v,r))
        }
        // A pigeon is nearly a pure tone. This is the nearly.
        @inline(__always) mutating func coo(_ ease:Float)->V2 {
            move(ease)
            let s:V4=Quayside.wave(phase),t:V4=Quayside.wave(phase*2)
            let body:V4=s*(V4(repeating:1.12)-s*s*0.3)+t*0.1
            let v:V4=body*now
            return V2(dot(v,l),dot(v,r))
        }
        // Slides over while it is sounding and moves at once when it is not.
        mutating func stand(_ i:Int,_ at:V2) {
            let share:Float=now[i]>0.0001 ? 0.15:1
            l[i]+=(at.x-l[i])*share
            r[i]+=(at.y-r[i])*share
        }
        mutating func tidy() {
            on=Quayside.most(goal)>0 || Quayside.most(now)>0.000003
            if !on {now=V4.zero}
        }
    }

    // One syllable of a coo. The pitches are shares of the bird's own note.
    private struct Note {
        let long:Float,gap:Float,from:Float,peak:Float,to:Float,roll:Float,loud:Float
        init(_ long:Float,_ gap:Float,_ from:Float,_ peak:Float,_ to:Float,_ roll:Float,_ loud:Float) {
            self.long=long;self.gap=gap;self.from=from;self.peak=peak
            self.to=to;self.roll=roll;self.loud=loud
        }
    }

    // 4096 floats held inside the struct, for the far wall. No heap.
    private struct Bay {var a=V64.zero,b=V64.zero,c=V64.zero,d=V64.zero}
    private struct Row {var a=Bay(),b=Bay(),c=Bay(),d=Bay()}
    private struct Wall {var a=Row(),b=Row(),c=Row(),d=Row()}

    // Where the game says everything is, and where we have got to.
    private var basinTo:Float=0,basin:Float=0
    private var boatTo=V2.zero,boat=V2.zero,loftTo=V2.zero,loft=V2.zero
    private var birdATo=V2.zero,birdA=V2.zero,birdBTo=V2.zero,birdB=V2.zero
    private var strokeTo=V2.zero,stroke=V2.zero,strokeLeft:Float=0
    private var seen=0,asleep=true,woken=false,heard=false
    private var alive:Float=0,open:Float=1,door:Float=0
    private var tick=0,pace:Float=0,seed:UInt32=150_052

    // Sixteen bands of noise.
    //   0 water low   1 water lap     2 trickle        3 the yard
    //   4 exhaust     5 its breath    6 steam          7 board and chalk
    //   8 A's wings   9 A's feathers  10 B's wings     11 B's feathers
    //   12 the rest   13 their feathers  14 rival corn   15 our corn
    private var hz=V16(lowHalf:V8(230,640,1750,88,128,540,3300,500),
                       highHalf:V8(210,1500,290,2200,300,1700,4300,3300))
    private let loose=V16(lowHalf:V8(1.4,1.1,1.2,1.5,0.8,1.1,1.2,0.8),
                          highHalf:V8(1.1,0.9,1.1,0.9,1.1,0.9,0.9,0.9))
    // How fast each can swell and how fast a puff of it dies, per second.
    private let quick=V16(lowHalf:V8(5,11,14,2,90,120,30,300),
                          highHalf:V8(400,1500,400,1500,500,1500,1200,1200))
    private let fall=V16(lowHalf:V8(1.6,2.6,3,1,8,15,6,30),
                         highHalf:V8(40,110,40,110,26,60,45,38))
    private var base=V16.zero,puff=V16.zero,goal=V16.zero,gain=V16.zero
    private var haste=V16.zero,thick:Float=1
    private var bankA=V16.zero,bankB=V16.zero
    private var c1=V16.zero,c2=V16.zero,c3=V16.zero
    private var side=V16.zero,lefts=V16.zero,rights=V16.zero

    // iron is chain, wood, plate, claw. tins is ours, its dent, the rival's,
    // and the top end of ours.
    private var iron=Rack(),tins=Rack(),corn=V2.zero,dented=false
    private let grainsA=V16(lowHalf:V8(0.55,0,0,0.7,0.9,0,0,0.5),
                            highHalf:V8(1,0,0,0.35,0.7,0,0,0.2))
    private let grainsB=V16(lowHalf:V8(0,0,0.7,0,0,0,1,0),
                            highHalf:V8(0,0,0.8,0,0,0,0.5,0))

    // Throats and whistles. flock is four birds in the loft. solo is the grey,
    // the russet and two that got a fright. airs is a note off each bird's
    // wings and two for the air between them.
    private var flock=Choir(),solo=Choir(),steam=Choir(),drops=Choir(),airs=Choir()
    private var call=SIMD8<Int32>.zero,part=SIMD8<Int32>.zero
    private var age=V8.zero,roll=V8.zero,power=V8.zero
    private var rest=V8(0.4,1.9,3.1,4.6,2,2.6,0,0)
    private let voice=V8(288,322,251,305,336,268,372,318)
    private let gurgle=V8(26,29,23,27,28,21,33,31)
    private var cheer:Float=0,fright:Float=0,pride:Float=0

    private var wait=V16.zero,stage=SIMD16<Int32>.zero,size=V16.zero
    private var links=0,blows=0,slips=0,bubbles=0,drop=0,hammering=true
    private var chainRest:Float=2.5,yardRest:Float=7,deckRest:Float=3.5,looseRest:Float=5
    private var creakLoud:Float=0,creakPitch:Float=1,lapPan:Float=0
    private var flockPan=V2.zero,rivalPan:Float=0
    private var valve:Float=0,press:Float=0,blow:Float=0,wobble:Float=0
    private var scrape:Float=0,scraped:Float=0,along:Float=0,judder:Float=0
    private var dropHz=V4.zero,dropLoud=V4.zero,dropRise=V4.zero

    // How long since each bird last pulled down, and how together they are.
    private var still=V2.zero,edge=V2(repeating:9)
    private var usual=V2.zero,shared:Float=0,bond:Float=0

    // Out to the far wall and back.
    private var wall=Wall(),wallAt=0,taps=SIMD4<Int32>(repeating:900)
    private var dim:Float=0,dimRate:Float=0.3,wallIn:Float=0,wallDull:Float=0
    private var wallOut=V2.zero,wallSlide=V2.zero,wallTick=0,wallSkip=4

    init() {}

    mutating func set(_ field:Field) {
        basinTo=Self.within(field.basin,0,1)
        boatTo=Self.spot(field.boat);loftTo=Self.spot(field.loft)
        birdATo=Self.spot(field.birdA);birdBTo=Self.spot(field.birdB)
        let a=Self.within(field.sweep.x,0,1),b=Self.within(field.sweep.y,0,1)
        strokeTo=V2(a,b);strokeLeft=1.0/60
        var bits=0
        if field.id != seen {seen=field.id;bits=field.events&511}
        let places:Float=max(max(basinTo,boatTo.x),loftTo.x)
        heard=max(places,max(birdATo.x,birdBTo.x))>0.0005
        if !heard && bits==0 {return}
        open=1;alive=max(alive,1.2)
        if asleep {
            // It all starts from nothing, so the door can open at once.
            asleep=false;woken=true;door=1;tick=0
            boat.y=boatTo.y;loft.y=loftTo.y
            birdA.y=birdATo.y;birdB.y=birdBTo.y
        }
        if bits != 0 {fire(bits)}
    }

    // Left and right, already panned. Neither can reach 0.18.
    @inline(__always) mutating func sample(_ dt:Float,_ noise:Float,_ mid:Float)->V2 {
        if asleep {return V2.zero}
        return run(min(max(0.000005,dt),0.000125),noise,mid)
    }

    private mutating func run(_ dt:Float,_ noise:Float,_ mid:Float)->V2 {
        if tick==0 {
            steer(dt)
            if asleep {return V2.zero}
        }
        tick=(tick+1)&31
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let more=seed &* 2654435769
        let dice=V4(Float(seed&65535),Float(seed>>16),Float(more&65535),Float(more>>16))
        var white:V4=dice/32768-V4(repeating:1)
        white.x=(white.x+min(max(-1,noise),1))*0.707

        // Air and water.
        let eight=V8(lowHalf:white,highHalf:white)
        var feed=V16(lowHalf:eight,highHalf:eight)
        feed[3]+=min(max(-1,mid),1)
        gain+=(goal-gain)*haste
        let v3:V16=feed*gain-bankB
        let v1:V16=bankA*c1+v3*c2
        let v2:V16=bankB+bankA*c2+v3*c3
        bankA=v1*2-bankA
        bankB=v2*2-bankB
        var out=V2(Self.total(v1*lefts),Self.total(v1*rights))
        var sent:Float=(out.x+out.y)*0.5

        // Iron, wood and tin.
        if iron.busy>0 {
            let each:V4=iron.ring()
            out+=V2(dot(each,iron.l),dot(each,iron.r))
            sent+=dot(each,V4(0.7,0.5,1.8,0.4))
        }
        if tins.busy>0 {
            corn-=corn*(dt*16)
            let chance:Float=(white.z+1)*0.5,hard:Float=white.y*0.6
            let knock:Float=hard<0 ? hard-0.4:hard+0.4
            // Each kernel that lands gives the tin a push of its own.
            if chance<corn.x*dt*1500 {
                tins.rush+=grainsA*(knock*(0.0017+0.0045*corn.x))
            }
            if white.w+1<corn.y*dt*4400 {
                tins.rush+=grainsB*(knock*(0.0015+0.0045*corn.y))
            }
            let each:V4=tins.ring()
            out+=V2(dot(each,tins.l),dot(each,tins.r))
            sent+=dot(each,V4(0.6,0.7,1.7,0.5))
        }

        // Throats, whistles and drips.
        var sung=V2.zero
        if flock.on {sung+=flock.coo(dt*500)}
        if solo.on {sung+=solo.coo(dt*500)}
        if drops.on {sung+=drops.hum(dt*900)}
        if airs.on {sung+=airs.hum(dt*350)}
        if steam.on {
            let blast:V2=steam.hum(dt*200)*(1+0.15*white.y)
            out+=blast
            sent+=(blast.x+blast.y)*0.8
        }
        out+=sung
        sent+=(sung.x+sung.y)*0.45

        // The far wall.
        dim+=(sent-dim)*dimRate
        wallIn+=dim
        wallTick+=1
        if wallTick>=wallSkip {wallTick=0;answer()}
        wallOut+=wallSlide
        out+=wallOut

        // Slow to shut. By then there is nothing left to jump when it opens.
        door+=(open-door)*(dt*(open>door ? 400:11))
        let all:V2=out*door
        let tall:V2=all*all*31
        return all/(V2(repeating:1)+tall*tall).squareRoot().squareRoot()
    }

    // Two stone walls 52 metres apart. It takes 0.3 seconds to go over and
    // back, and it is a good bit duller every time. Worked out at about 12 kHz
    // with a straight line drawn between one answer and the next.
    @inline(__always) private mutating func answer() {
        let share:Float=1/Float(wallSkip)
        let said:Float=wallIn*share
        wallIn=0
        let at=wallAt,reach=taps
        var back=V4.zero,dull=wallDull
        withUnsafeMutableBytes(of:&wall) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let cells=raw.bindMemory(to:Float.self)
            for i in 0..<4 {back[i]=cells[(at-Int(reach[i]))&4095]}
            dull+=(back.w-dull)*0.42
            cells[at]=said+dull*0.36
        }
        wallDull=dull
        wallAt=(at+1)&4095
        let left:Float=dot(back,V4(0.15,-0.06,0.13,0.20))
        let right:Float=dot(back,V4(-0.05,0.14,0.18,0.16))
        wallSlide=(V2(left,right)-wallOut)*share
    }

    // A parabolic sine of a phase in turns, within 0.0012 of the real one.
    @inline(__always) private static func wave(_ turns:V4)->V4 {
        let x:V4=turns-floor(turns+V4(repeating:0.5))
        let arch:V4=x*(V4(repeating:8)-abs(x)*16)
        return arch*(V4(repeating:0.775)+abs(arch)*0.225)
    }
    @inline(__always) private static func wave(_ turns:Float)->Float {
        let x:Float=turns-floor(turns+0.5)
        let arch:Float=x*(8-abs(x)*16)
        return arch*(0.775+abs(arch)*0.225)
    }
    @inline(__always) private static func total(_ v:V16)->Float {
        let a:V8=v.lowHalf+v.highHalf
        let b:V4=a.lowHalf+a.highHalf
        return (b.x+b.y)+(b.z+b.w)
    }
    @inline(__always) private static func most(_ v:V4)->Float {
        max(max(v.x,v.y),max(v.z,v.w))
    }
    // Anything that is not a number is nothing.
    @inline(__always) private static func within(_ x:Float,_ low:Float,_ high:Float)->Float {
        x.isFinite ? min(max(x,low),high):0
    }
    @inline(__always) private static func spot(_ at:V2)->V2 {
        V2(within(at.x,0,1),within(at.y,-1,1))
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

    // Everything slower than a waveform, once every 32 samples.
    @inline(never) private mutating func steer(_ dt:Float) {
        let on=dt*32
        if dt != pace {fit(dt)}
        if heard {alive=max(alive,1.2)} else {alive-=on}
        if alive<=0 {open=0}
        if open==0 && door<0.0003 {
            // Keep the dice and the last event. Forget everything else.
            var fresh=Quayside()
            fresh.seen=seen;fresh.seed=seed
            self=fresh
            return
        }

        let ease=min(1,on*14)
        basin+=(basinTo-basin)*ease
        boat+=(boatTo-boat)*ease
        loft+=(loftTo-loft)*ease
        birdA+=(birdATo-birdA)*ease
        birdB+=(birdBTo-birdB)*ease

        follow(on)
        for i in 0..<16 where stage[i]>0 {
            wait[i]-=on
            if wait[i]<=0,let act=Act(rawValue:i) {perform(act)}
        }
        // The last few kernels land before the tin goes quiet, not after.
        if corn.x<0.012 {corn.x=0}
        if corn.y<0.012 {corn.y=0}
        if corn.x+corn.y>0 {tins.busy=max(tins.busy,0.25)}
        idle(on)
        wings()
        coos(on)
        whistle(on)
        drips(on)

        // What each band should be doing by now.
        puff-=puff*(fall*on)
        goal=(base+puff)*thick
        let x:V16=hz*(Float.pi*dt),one=V16(repeating:1)
        let g:V16=x*(one+x*x*0.34)
        let below:V16=one+g*(g+loose)
        c1=one/below
        c2=g*c1
        c3=g*c2
        // Every pan is held between the ears here, whoever set it. Any wider
        // and the root below has no answer, which would spoil both for good.
        var lean=V16.zero
        for i in 0..<16 {lean[i]=min(max(-1,side[i]),1)*0.85}
        let toLeft:V16=(one-lean).squareRoot()*loose
        let toRight:V16=(one+lean).squareRoot()*loose
        let drag:Float=woken ? 1:min(1,on*30)
        woken=false
        lefts+=(toLeft-lefts)*drag
        rights+=(toRight-rights)*drag

        iron.tidy(on);tins.tidy(on)
        flock.tidy();solo.tidy();steam.tidy();drops.tidy();airs.tidy()
    }

    // Everything that depends on the sample rate and nothing else.
    private mutating func fit(_ dt:Float) {
        pace=dt
        haste=quick*dt
        // Noise is spread thinner the higher the rate, so put some back.
        thick=min(2,(1/(48000*dt)).squareRoot())
        wallSkip=dt<0.0000145 ? 8:(dt<0.00003 ? 4:2)
        let rate:Float=min(1/(dt*Float(wallSkip)),13400)
        let far:V4=V4(0.097,0.151,0.211,0.303)*rate
        for i in 0..<4 {taps[i]=Int32(max(far[i],1))}
        dimRate=min(1,dt*15000)
    }

    // The game sends a wingbeat sixty times a second. Draw a line through it.
    private mutating func follow(_ on:Float) {
        let before=stroke
        if strokeLeft>0 {
            stroke+=(strokeTo-stroke)*min(1,on/strokeLeft)
            strokeLeft-=on
        } else {
            stroke=strokeTo
        }
        edge+=V2(repeating:on)
        still+=V2(repeating:on)
        if stroke.x>0.08 {still.x=0}
        if stroke.y>0.08 {still.y=0}
        if before.x<0.3 && stroke.x>=0.3 {edge.x=0;pull(0)}
        if before.y<0.3 && stroke.y>=0.3 {edge.y=0;pull(1)}
        // On the way back up the feathers open and let the air through.
        if before.x>0.22 && stroke.x<=0.22 {puff[9]+=0.022*birdA.x}
        if before.y>0.22 && stroke.y<=0.22 {puff[11]+=0.024*birdB.x}

        // Are they pulling together more than they would by accident?
        let slow=min(1,on*1.8)
        usual+=(stroke-usual)*slow
        shared+=(stroke.x*stroke.y-shared)*slow
        let accident:Float=usual.x*usual.y+0.004
        let match:Float=min(max((shared/accident-1)*2.2,0),1)
        let pair:Float=max(0,birdA.x*birdB.x).squareRoot()
        let flying:Float=min(1,(usual.x+usual.y)*3)
        bond+=(match*pair*flying-bond)*min(1,on*1.6)
    }

    // A wing coming down in earnest. Straight off the perch, it claps.
    private mutating func pull(_ bird:Int) {
        let i=Act.burstA.rawValue+bird
        if stage[i]>0 {clap(bird,pow(0.9,Float(stage[i])))}
    }
    private mutating func clap(_ bird:Int,_ force:Float) {
        let near:Float=0.35+0.65*(bird==0 ? birdA.x:birdB.x)
        let hard:Float=force*near*(0.85+0.3*luck())
        puff[8+2*bird]+=0.13*hard
        puff[9+2*bird]+=0.17*hard
    }

    private mutating func wings() {
        let a:Float=max(0,stroke.x),b:Float=max(0,stroke.y)
        let nearA=birdA.x,nearB=birdB.x
        let rough:Float=0.7+0.3*luck()
        let bodyA:Float=0.22*a*a.squareRoot()+0.006
        let bodyB:Float=0.19*b*b.squareRoot()+0.006
        let cubeA:Float=a*a*a,cubeB:Float=b*b*b
        base[8]=nearA*bodyA
        base[9]=nearA*cubeA*rough*0.052
        base[10]=nearB*bodyB
        base[11]=nearB*cubeB*(1.7-rough)*0.06
        // The grey is soft and low. The russet is sharper, with a quill that
        // whistles a fifth above the grey's.
        hz[8]=170+190*a;hz[9]=1250+900*a
        hz[10]=225+255*b;hz[11]=1850+1350*b
        side[8]=birdA.y;side[9]=birdA.y
        side[10]=birdB.y;side[11]=birdB.y
        let together:Float=a*b,middle:Float=(birdA.y+birdB.y)*0.5
        let quillA:Float=1180*(0.8+0.32*a),quillB:Float=1770*(0.8+0.32*b)
        // Once they have been pulling as one for a bit, the air between them
        // hums on every stroke. That is a G and a D, under the quills' E and B.
        let held:Float=188+8*together
        airs.step=V4(quillA,quillB,held,held*1.5)*pace
        let thrum:Float=bond*together
        let breathA:Float=0.0045*nearA*cubeA,breathB:Float=0.0055*nearB*cubeB
        airs.goal=V4(breathA,breathB,0.016*thrum,0.013*thrum)
        airs.stand(0,Self.place(birdA.y))
        airs.stand(1,Self.place(birdB.y))
        airs.stand(2,Self.place(middle))
        airs.stand(3,Self.place(middle))
    }

    private mutating func sing(_ i:Int,_ what:Int32,_ loud:Float) {
        call[i]=what;part[i]=0;age[i]=0;power[i]=loud
    }
    private mutating func coos(_ on:Float) {
        cheer-=cheer*min(1,on*0.35)
        // The loft talks to itself the whole time.
        if loft.x>0.002 {
            for i in 0..<4 where call[i]==0 {
                rest[i]-=on
                if rest[i]<=0 {
                    rest[i]=2+6*luck()
                    let pick=luck()
                    let what:Int32=pick<0.4 ? 3:(pick<0.75 ? 4:5)
                    sing(i,what,0.65+0.35*luck())
                }
            }
        }
        // Nobody sings with their arms full. The two of them only call when
        // their wings have been still for a while.
        let boasting=stage[Act.proud.rawValue]>0
        if birdA.x>0.05 && still.x>2.5 && call[4]==0 && !boasting {
            rest[4]-=on
            if rest[4]<=0 {rest[4]=5+6*luck();pride=0;sing(4,1,0.8)}
        }
        if birdB.x>0.05 && still.y>2.5 && call[5]==0 {
            rest[5]-=on
            if rest[5]<=0 {rest[5]=4+6*luck();sing(5,2,0.85)}
        }

        let loftLoud:Float=0.021*max(loft.x,cheer)
        let greyLoud:Float=0.045*max(birdA.x,pride),russetLoud:Float=0.045*birdB.x
        let others=V4(greyLoud,russetLoud,0.04*fright,0.034*fright)
        let near=V8(lowHalf:V4(repeating:loftLoud),highHalf:others)
        for i in 0..<8 where call[i]>0 {
            guard let n=Self.note(Int(call[i]),Int(part[i])) else {
                call[i]=0
                if i<4 {flock.goal[i]=0} else {solo.goal[i-4]=0}
                continue
            }
            age[i]+=on
            roll[i]+=on*gurgle[i]
            roll[i]-=floor(roll[i])
            let t=age[i],u:Float=min(1,t/n.long)
            let up:Float=min(1,t/0.045),down:Float=min(1,max(0,(n.long-t)/0.07))
            let swell:Float=up*up*(3-2*up),sink:Float=down*down*(3-2*down)
            let r:Float=Self.wave(roll[i])
            let purr:Float=1-n.roll*0.42*(1+r)
            let bend:Float=n.peak-0.5*(n.from+n.to)
            let line:Float=n.from+(n.to-n.from)*u+bend*4*u*(1-u)
            let step:Float=voice[i]*line*(1+0.035*n.roll*r)*pace
            let shape:Float=swell*sink*purr*n.loud
            let loud:Float=shape*power[i]*near[i]
            if i<4 {
                flock.step[i]=step;flock.goal[i]=loud
            } else {
                solo.step[i-4]=step;solo.goal[i-4]=loud
            }
            if t>=n.long+n.gap {part[i]+=1;age[i]=0}
        }
        flock.stand(0,Self.place(loft.y-0.28))
        flock.stand(1,Self.place(loft.y+0.1))
        flock.stand(2,Self.place(loft.y+0.3))
        flock.stand(3,Self.place(loft.y-0.08))
        solo.stand(0,Self.place(pride>0 ? loft.y*0.5:birdA.y))
        solo.stand(1,Self.place(birdB.y))
        solo.stand(2,Self.place(flockPan.x))
        solo.stand(3,Self.place(flockPan.y))
    }

    // A call is a number and its syllables are numbered from nought.
    private static func note(_ what:Int,_ n:Int)->Note? {
        switch what*8+n {
        // 1, the grey: oo, ROO, c'too, cooo
        case 8:return Note(0.15,0.05,0.92,0.98,0.97,0.2,0.6)
        case 9:return Note(0.46,0.03,0.98,1.18,1.04,0.85,1)
        case 10:return Note(0.16,0.05,1.05,1.34,1.38,0.15,0.8)
        case 11:return Note(0.5,0,1.22,1.16,0.9,0.45,0.95)
        // 2, the russet: hrrroo, hoo, HOO
        case 16:return Note(0.58,0.1,0.88,1.02,0.98,1,0.9)
        case 17:return Note(0.15,0.07,1.2,1.25,1.2,0,0.75)
        case 18:return Note(0.52,0,1.46,1.5,1.1,0.25,1)
        // 3, somebody on eggs
        case 24:return Note(1.15,0,0.9,1.06,0.88,0.5,0.8)
        // 4, somebody asking
        case 32:return Note(0.2,0.06,0.95,1,0.97,0.1,0.6)
        case 33:return Note(0.62,0,1.02,1.1,0.86,0.6,0.9)
        // 5, somebody showing off, but quietly
        case 40:return Note(0.3,0.04,0.96,1.1,1,0.8,0.8)
        case 41:return Note(0.12,0.04,1.05,1.2,1.2,0.1,0.6)
        case 42:return Note(0.36,0,1.1,1.06,0.88,0.4,0.8)
        // 6, somebody who did not see you there
        case 48:return Note(0.09,0.03,1.25,1.35,1.1,0,0.8)
        case 49:return Note(0.2,0,1.3,1.2,0.8,0.9,1)
        // 7, the grey again, chest out
        case 56:return Note(0.17,0.05,0.93,1,0.98,0.2,0.7)
        case 57:return Note(0.6,0.03,0.99,1.22,1.06,0.95,1)
        case 58:return Note(0.17,0.05,1.07,1.36,1.42,0.15,0.85)
        case 59:return Note(0.34,0.05,1.26,1.22,1.05,0.5,0.95)
        case 60:return Note(0.66,0,1.12,1.16,0.84,0.6,1)
        default:return nil
        }
    }

    // Two bells a third apart. The pitch climbs as the pressure comes up and
    // sags when somebody eases the cord.
    private mutating func whistle(_ on:Float) {
        if stage[Act.whistle.rawValue]==0 && press<0.002 {
            press=0;steam.goal=V4.zero
            return
        }
        press+=(valve-press)*min(1,on*(valve>press ? 6:9))
        wobble+=(luck()-0.5-wobble)*min(1,on*30)
        let p:Float=max(0,press),root:Float=p.squareRoot()
        let tune:Float=(0.86+0.14*root)*(1+0.12*wobble)
        let loud:Float=0.10*blow*p*root*(1+2*wobble)
        steam.step=V4(392,494,1176,1482)*(tune*pace)
        steam.goal=V4(0.46,0.40,0.07,0.05)*loud
        let at=Self.place(boat.y)
        for i in 0..<4 {steam.stand(i,at)}
        base[5]+=0.03*blow*p
        base[6]+=0.022*blow*p
    }

    // A bubble rings higher as it gets smaller. All four share a choir, so an
    // empty lane goes back to nought and waits. Left to climb, it would spoil
    // the next bubble along. Real ones stop short of 2.2 kHz.
    private mutating func drips(_ on:Float) {
        let fade:Float=min(1,on*30)
        for i in 0..<4 {
            dropLoud[i]-=dropLoud[i]*fade
            if dropLoud[i]<0.00002 {dropLoud[i]=0;dropHz[i]=0;dropRise[i]=0}
            dropHz[i]=min(dropHz[i]*(1+dropRise[i]*on),3000)
        }
        drops.goal=dropLoud
        drops.step=dropHz*pace
    }

    // What the game asked for. Events have a floor under them, so one that
    // comes before its bird or boat has faded in can still be heard.
    private mutating func fire(_ bits:Int) {
        // Anything landing on the wood stops it creaking.
        if bits&(8|32|64|128) != 0 {stage[Act.creak.rawValue]=0}
        if bits&1 != 0 {
            blow=0.35+0.65*boatTo.x
            begin(.whistle,0,1,6.5)
        }
        if bits&2 != 0 {begin(.tin,0,1,3.4)}
        if bits&4 != 0 {
            // If they come together this one is the answer, so it waits.
            rivalPan=0.5*birdBTo.y
            begin(.rival,bits&2 != 0 ? 1.25:0,1,4.4)
        }
        if bits&8 != 0 {
            begin(.burstA,0,1,3.4)
            begin(.burstB,0.045,1,3.4)
        }
        if bits&16 != 0 {
            fright=0.5+0.5*max(loftTo.x,birdATo.x)
            flockPan=V2(repeating:loftTo.y)
            begin(.startle,0,fright,3.6)
        }
        if bits&32 != 0 {begin(.near,0,1,3)}
        if bits&64 != 0 {
            // There is one piece of wood in here, so two landings take turns.
            begin(.far,bits&32 != 0 ? 0.17:0,0.4+0.6*birdBTo.x,2.6)
        }
        if bits&128 != 0 {begin(.board,0,1,3.4)}
        if bits&256 != 0 {begin(.proud,0,1,7)}
    }
    private var woodFree:Bool {
        let creaking:Int32=stage[Act.creak.rawValue]+stage[Act.board.rawValue]
        let landing:Int32=stage[Act.near.rawValue]+stage[Act.far.rawValue]
        return creaking+landing==0
    }
    private mutating func begin(_ act:Act,_ after:Float,_ loud:Float,_ lasts:Float) {
        let i=act.rawValue
        stage[i]=1;wait[i]=after;size[i]=loud
        alive=max(alive,lasts)
    }

    // One step of something that takes a while.
    private mutating func perform(_ act:Act) {
        let i=act.rawValue,n=Int(stage[i]),loud=size[i]
        stage[i]+=1
        switch act {
        case .whistle:
            // One long one, leaning off the cord in the middle and on again.
            valve=n==2 ? 0.42:(n<4 ? 1:0)
            switch n {
            case 1:wait[i]+=1.9
            case 2:wait[i]+=0.34
            case 3:wait[i]+=1.05
            default:stage[i]=0
            }
        case .tin:
            // Forward on to the good side, back on to the dent.
            let loose:Float=0.94+0.12*luck()
            switch n {
            case 1:shake(0.95,false);wait[i]+=0.125
            case 2:shake(0.8,true);wait[i]+=0.15*loose
            case 3:shake(0.85,false);wait[i]+=0.12
            case 4:shake(0.9,true);wait[i]+=0.17*loose
            case 5:shake(0.55,false);wait[i]+=0.085
            case 6:shake(0.75,false);wait[i]+=0.11
            case 7:shake(1,true);wait[i]+=0.19
            default:corn.x=max(corn.x,0.16);stage[i]=0
            }
        case .rival:
            // A newer tin, nearly full, and shaken in better time than ours.
            tins.stand(2,Self.place(rivalPan))
            if n<5 {
                let hard:Float=n==4 ? 0.8:0.6
                corn.y=max(corn.y,hard)
                puff[14]+=0.036*hard
                tins.strike(2,Self.rivalTin,0.015*hard,0.99+0.02*luck(),pace)
                wait[i]+=n==4 ? 0.2:0.108
            } else {
                // Two taps on the lid, which is how you know whose it is.
                tins.strike(2,Self.rivalTin,0.02,0.79,pace)
                wait[i]+=0.15
                if n>5 {stage[i]=0}
            }
        case .burstA,.burstB:
            let bird=i-Act.burstA.rawValue
            if n==1 {
                // Off the board with both feet.
                let at=Self.place(bird==0 ? birdA.y:birdB.y)
                iron.stand(1,at);iron.stand(3,at)
                iron.strike(1,Self.oldWood,0.02,1.1,pace)
                iron.strike(3,Self.claws,0.01,1+0.1*luck(),pace)
            }
            // While the game is sending wingbeats, those do the clapping.
            if (bird==0 ? edge.x:edge.y)>0.3 {clap(bird,pow(0.9,Float(n)))}
            wait[i]+=0.094+0.004*Float(n)
            if n>=11 {stage[i]=0}
        case .startle:
            // Three or four of them, all going at once and all going wide.
            let fade:Float=pow(0.925,Float(n))
            let f:Float=loud*fade*(0.6+0.6*luck())
            puff[12]+=0.17*f
            puff[13]+=0.13*f
            let wide:Float=min(0.85,0.05*Float(n))
            flockPan=V2(max(-1,loft.y-wide),min(1,loft.y+wide))
            if n==1 || n==4 {
                sing(n==1 ? 6:7,6,0.8+0.2*luck())
                iron.stand(3,Self.place(loft.y))
                iron.strike(3,Self.claws,0.01*loud,0.9+0.2*luck(),pace)
            }
            wait[i]+=0.028+0.026*luck()
            if n>=34 {stage[i]=0}
        case .near:
            iron.stand(3,Self.place(loft.y*0.5))
            switch n {
            case 1:
                flockPan=V2(repeating:loft.y*0.5)
                iron.stand(1,Self.place(loft.y*0.5))
                iron.strike(1,Self.oldWood,0.05,0.92,pace)
                iron.strike(3,Self.claws,0.014,1,pace)
                puff[12]+=0.14
                wait[i]+=0.075
            case 2...4:
                // Wings out until the feet are sure.
                let f:Float=0.62-0.13*Float(n)
                puff[12]+=0.34*f
                puff[13]+=0.12*f
                iron.strike(3,Self.claws,0.006,0.9+0.3*luck(),pace)
                wait[i]+=0.088
            case 5...9:
                iron.strike(3,Self.claws,0.003+0.006*luck(),0.85+0.35*luck(),pace)
                wait[i]+=0.035+0.07*luck()
            default:
                // And everything folded away.
                puff[12]+=0.05
                puff[13]+=0.03
                stage[i]=0
            }
        case .far:
            // The russet's own wings finish this one off.
            if n==1 {
                iron.stand(1,Self.place(birdB.y))
                iron.strike(1,Self.oldWood,0.016*loud,0.8,pace)
            }
            puff[10]+=0.07*loud/Float(n)
            puff[11]+=0.006*loud
            wait[i]+=0.1
            if n>=4 {stage[i]=0}
        case .board:
            iron.stand(1,Self.place(loft.y*0.5))
            iron.stand(3,Self.place(loft.y*0.5))
            switch n {
            case 1:
                scrape=1;along=0
                wait[i]+=0.5
            case 2:
                scrape=0
                iron.strike(1,Self.oldWood,0.036,1.3,pace)
                wait[i]+=0.085
            case 3:
                iron.strike(1,Self.oldWood,0.015,1.42,pace)
                wait[i]+=0.42
            default:
                // One more on the tally.
                hz[7]=3000+300*Float(n-4)
                puff[7]+=0.045
                iron.strike(3,Self.claws,0.005,0.8,pace)
                wait[i]+=0.19
                if n>=5 {stage[i]=0}
            }
        case .proud:
            pride=1
            switch n {
            case 1:
                sing(4,7,1.6)
                wait[i]+=2.35
            case 2:
                sing(4,1,1.3)
                wait[i]+=1.2
            default:
                // The rest of the loft agrees.
                cheer=0.6
                sing(1,4,0.9)
                sing(3,5,0.8)
                stage[i]=0
            }
        case .chain:
            if n==1 {
                links=3+Int(5*luck())
                iron.stand(0,Self.place(1.2*luck()-0.6))
            }
            let heavy:Float=(0.5+0.5*luck())*basin
            iron.strike(0,Self.chainLink,0.016*heavy,0.88+0.24*luck(),pace)
            let quicker:Float=pow(0.88,Float(n))
            wait[i]+=(0.05+0.15*luck())*quicker
            if n>=links {
                stage[i]=0
                // The weight comes on, and the old wood has something to say.
                if woodFree {
                    creakLoud=0.009*basin
                    iron.stand(1,Self.place(-0.3))
                    begin(.creak,0.25,1,0)
                }
            }
        case .yard:
            if n==1 {
                hammering=luck()<0.7
                blows=hammering ? 3+Int(4*luck()):2
                iron.stand(2,Self.place(1.4*luck()-0.7))
            }
            let hard:Float=(0.7+0.3*luck())*basin
            if hammering {
                iron.strike(2,Self.shipPlate,0.0065*hard,0.98+0.04*luck(),pace)
                wait[i]+=0.46+0.03*luck()
            } else {
                // Something small dropped on a rail, a long way off.
                iron.strike(2,Self.shipPlate,0.004*hard,1.52,pace)
                wait[i]+=0.11
            }
            if n>=blows {stage[i]=0}
        case .creak:
            // Wood holding on and letting go, faster and then slower.
            if n==1 {
                slips=14+Int(24*luck())
                creakPitch=0.85+0.4*luck()
            }
            let u:Float=Float(n)/Float(slips),arch:Float=4*u*(1-u)
            let grip:Float=creakLoud*(0.3+0.7*arch)*(0.7+0.3*luck())
            iron.strike(1,Self.oldWood,grip,creakPitch*(1+0.12*u),pace)
            wait[i]+=1/(26+52*arch+10*luck())
            if n>=slips {stage[i]=0}
        case .shuffle:
            // Somebody wants somebody else's place on the perch.
            if stage[Act.startle.rawValue]==0 {
                flockPan=V2(repeating:loft.y)
            }
            let f:Float=loft.x*(0.4+0.6*luck())
            puff[12]+=0.05*f
            puff[13]+=0.012*f
            iron.stand(3,Self.place(loft.y))
            iron.strike(3,Self.claws,0.003*f,0.8+0.4*luck(),pace)
            wait[i]+=0.08+0.03*luck()
            if n>=4 {stage[i]=0}
        case .boiler:
            // Two cylinders, so every other breath is the bigger one.
            let strong:Float=n<3 ? 1:0.62
            if n==1 || n==3 {
                let f:Float=strong*boat.x*(0.85+0.3*luck())
                puff[4]+=0.36*f
                puff[5]+=0.07*f
                wait[i]+=0.32+0.03*luck()
            } else {
                iron.stand(3,Self.place(boat.y))
                iron.strike(3,Self.claws,0.0035*strong*boat.x,0.62,pace)
                wait[i]+=0.285+0.02*luck()
                if n>=4 {stage[i]=1}
            }
            if boat.x<0.002 {stage[i]=0}
        case .lap:
            if n==1 {
                let f:Float=(0.45+0.55*luck())*basin
                lapPan=1.3*luck()-0.65
                puff[0]+=0.10*f
                puff[1]+=0.075*f
                puff[2]+=0.016*f
                bubbles=Int(4*luck())
                wait[i]+=0.25+0.3*luck()
            } else if n<=bubbles+1 {
                drip(0.25+0.75*luck())
                wait[i]+=0.05+0.16*luck()
            } else {
                stage[i]=1
                wait[i]+=0.6+1.6*luck()
            }
            if basin<0.002 {stage[i]=0}
        }
    }

    // Corn hits the end of the tin all at once, then the stragglers. On the
    // back stroke the dent pops in, and the next time it pops out again.
    private mutating func shake(_ force:Float,_ dent:Bool) {
        let hard:Float=force*(0.9+0.2*luck()),pitch:Float=0.985+0.03*luck()
        let here=Self.place(0.1)
        tins.stand(0,here);tins.stand(1,here);tins.stand(3,here)
        corn.x=max(corn.x,force)
        puff[15]+=0.052*hard
        tins.strike(0,Self.ourTin,0.021*hard,pitch,pace)
        tins.strike(3,Self.ourLid,0.009*hard,pitch,pace)
        if dent {
            dented.toggle()
            tins.strike(1,Self.ourDent,0.042*hard,dented ? 1:1.19,pace)
        }
    }

    private mutating func drip(_ force:Float) {
        drop=(drop+1)&3
        dropHz[drop]=260+420*luck()
        dropRise[drop]=1.5+4*luck()
        dropLoud[drop]=0.010*force*basin
        drops.stand(drop,Self.place(lapPan+0.3*(luck()-0.5)))
    }

    // What goes on when nobody has asked it to.
    private mutating func idle(_ on:Float) {
        base[0]=0.016*basin
        base[1]=0.004*basin
        base[2]=0.0011*basin
        base[3]=0.07*basin
        base[4]=0.02*boat.x
        base[5]=0
        base[6]=0.0022*boat.x

        // The board drags, catches and drags in its groove.
        scraped+=(scrape-scraped)*min(1,on*(scrape>scraped ? 40:70))
        base[7]=0
        if scraped>0.005 {
            along=min(1,along+on*2)
            judder+=on*(62+55*along)
            judder-=floor(judder)
            hz[7]=420+270*along
            base[7]=0.21*scraped*(0.6+0.4*Self.wave(judder))
        }

        side[0] = -0.25;side[1]=lapPan;side[2] = -lapPan
        side[4]=boat.y;side[5]=boat.y;side[6]=boat.y
        side[7]=loft.y*0.5
        side[12]=flockPan.x;side[13]=flockPan.y
        side[14]=rivalPan;side[15]=0.1

        if basin>0.002 {
            if stage[Act.lap.rawValue]==0 {begin(.lap,0.1,1,0)}
            chainRest-=on
            if chainRest<=0 {chainRest=7+9*luck();begin(.chain,0,1,0)}
            yardRest-=on
            if yardRest<=0 {yardRest=16+18*luck();begin(.yard,0,1,0)}
        }
        if boat.x>0.002 {
            if stage[Act.boiler.rawValue]==0 {begin(.boiler,0.1,1,0)}
            deckRest-=on
            if deckRest<=0 && woodFree {
                deckRest=5+7*luck()
                creakLoud=0.011*boat.x
                iron.stand(1,Self.place(boat.y))
                begin(.creak,0,1,0)
            }
        }
        if loft.x>0.05 {
            looseRest-=on
            if looseRest<=0 {looseRest=6+9*luck();begin(.shuffle,0,1,0)}
        }
    }

    // What everything is made of.
    private static var chainLink:Stuff {
        Stuff(V4(263,571,987,1660),V4(15,20,28,40),V4(0.5,1,0.8,0.4),0.8)
    }
    private static var oldWood:Stuff {
        Stuff(V4(174,383,842,1490),V4(52,64,90,140),V4(1,0.75,0.4,0.2),0.25)
    }
    private static var shipPlate:Stuff {
        Stuff(V4(487,1236,2190,3410),V4(6,7,10,16),V4(0.6,1,0.7,0.35),2)
    }
    private static var claws:Stuff {
        Stuff(V4(1720,2630,3480,5100),V4(240,300,360,430),V4(0.8,1,0.6,0.3),0.06)
    }
    private static var ourTin:Stuff {
        Stuff(V4(512,868,1391,2117),V4(46,56,70,92),V4(0.55,0.9,1,0.7),0.35)
    }
    private static var ourLid:Stuff {
        Stuff(V4(2950,4180,5460,6900),V4(120,150,190,240),V4(0.7,0.5,0.35,0.2),0.35)
    }
    private static var ourDent:Stuff {
        Stuff(V4(391,1079,1840,2960),V4(32,44,70,110),V4(1,0.55,0.3,0.15),0.45)
    }
    private static var rivalTin:Stuff {
        Stuff(V4(1180,1893,2741,3902),V4(85,100,125,160),V4(0.7,1,0.8,0.5),0.35)
    }
}
