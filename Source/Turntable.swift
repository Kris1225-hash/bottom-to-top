import Foundation
import simd

// The tram depot round the back of Platers' Hall: a nine metre turntable with
// a red cab on it, a blue van in the road and a foundry over the wall.
//
// It is made sixteen samples at a time and sample() hands them out one by one,
// which is why it is cheap. There are no filters. A struck thing is a slap and
// four partials dying away, a rumble or a hiss is noise moved up to the right
// pitch, and a groan, a buzzer and a voice are all one small resonance that is
// set off again every time round.
//
// Tell it where things are and how fast they are going. The rail joints, the
// ratchet, the slats and the parcels all come from that. Nothing allocates or
// locks, init included. TURNTABLE.md has the wiring, the levels and the checks.
struct Turntable {
    struct Field {
        /// How much of the depot gets to you, 0...1. Zero fades and sleeps.
        var yard:Float=0
        /// A gain 0...1 and a pan -1...1 for each of these.
        var works:V2 = .zero
        var table:V2 = .zero
        var van:V2 = .zero
        var gate:V2 = .zero
        var hand:V2=V2(1,0)
        /// Where it is, and how fast it is going per second. The table is in
        /// radians, the van in metres, the shutter from 0 shut to 1 open.
        var turn:V2 = .zero
        var push:V2 = .zero
        var lift:V2 = .zero
        var events:Int=0
        var id:Int=0
    }

    private typealias V4=SIMD4<Float>
    private typealias V8=SIMD8<Float>
    private typealias V16=SIMD16<Float>
    private typealias V64=SIMD64<Float>
    private typealias Dice=SIMD16<UInt32>

    private enum Thing:Int32 {
        case tup=1,anvil,tap,plate,gun
        case joint,pawl,bolt,rail,relay,tin
        case panel,bottle,shard,box
        case slat,drum,iron,gong,tock
    }

    // Partials in Hz, how fast each dies per second, how loud each is, and how
    // much of a slap there is on the front. The first has to die slowest.
    private struct Stuff {
        let hz:V4,fall:V4,loud:V4,slap:Float
        init(_ hz:V4,_ fall:V4,_ loud:V4,_ slap:Float) {
            self.hz=hz;self.fall=fall;self.loud=loud;self.slap=slap
        }
    }

    // The first sixteen samples of one partial, by doubling, the sixteen there
    // would have been before those, and what makes the next lot out of them.
    private struct Arc {
        let now:V16,before:V16,c:Float,s:Float
        init(_ turns:Float,_ keep:Float) {
            let angle:Float=2*Float.pi*turns
            let c1:Float=keep*cos(angle),s1:Float=keep*sin(angle)
            let c2:Float=c1*c1-s1*s1,s2:Float=2*c1*s1
            let c4:Float=c2*c2-s2*s2,s4:Float=2*c2*s2
            let c8:Float=c4*c4-s4*s4,s8:Float=2*c4*s4
            let a1=V2(1,c1),b1=V2(0,s1)
            let a2=V4(lowHalf:a1,highHalf:a1*c2-b1*s2)
            let b2=V4(lowHalf:b1,highHalf:b1*c2+a1*s2)
            let a4=V8(lowHalf:a2,highHalf:a2*c4-b2*s4)
            let b4=V8(lowHalf:b2,highHalf:b2*c4+a2*s4)
            let run=V16(lowHalf:a4,highHalf:a4*c8-b4*s8)
            let rise=V16(lowHalf:b4,highHalf:b4*c8+a4*s8)
            let c16:Float=c8*c8-s8*s8,s16:Float=2*c8*s8
            let size:Float=c16*c16+s16*s16
            now=rise
            before=(rise*c16-run*s16)/size
            c=2*c16;s=size
        }
    }

    // One struck thing. Each partial is sixteen samples and the sixteen before
    // them, and the next sixteen are so much of one less so much of the other,
    // so a long ring costs very little. It always starts from nothing, so it
    // never clicks.
    private struct Bell {
        var x0=V16.zero,x1=V16.zero,x2=V16.zero,x3=V16.zero
        var w0=V16.zero,w1=V16.zero,w2=V16.zero,w3=V16.zero
        var c=V4.zero,s=V4.zero,ears=V2.zero
        // It is never louder than level, and level says when to stop.
        var level:Float=0,fade:Float=0,tune:Float=0,who:Int32=0
        // Makes it nine sixty-fours exactly, so a row of them has no gaps.
        var spare=0

        @inline(__always) mutating func ring(_ l:inout V16,_ r:inout V16) {
            let low:V16=x0+x1,high:V16=x2+x3
            let all:V16=low+high
            l+=all*ears.x
            r+=all*ears.y
            Self.go(&x0,&w0,c.x,s.x);Self.go(&x1,&w1,c.y,s.y)
            Self.go(&x2,&w2,c.z,s.z);Self.go(&x3,&w3,c.w,s.w)
            level*=fade
        }
        @inline(__always) private static func go(_ x:inout V16,_ w:inout V16,_ c:Float,_ s:Float) {
            let next:V16=x*c-w*s
            w=x
            x=next
        }
        mutating func clear() {
            x0=V16.zero;x1=V16.zero;x2=V16.zero;x3=V16.zero
            w0=V16.zero;w1=V16.zero;w2=V16.zero;w3=V16.zero
            level=0
        }
        mutating func strike(_ stuff:Stuff,_ force:V4,_ pitch:Float,_ dt:Float) {
            let turns:V4=stuff.hz*(pitch*dt)
            let a=Arc(turns.x,exp(-dt*stuff.fall.x)),b=Arc(turns.y,exp(-dt*stuff.fall.y))
            let d=Arc(turns.z,exp(-dt*stuff.fall.z)),e=Arc(turns.w,exp(-dt*stuff.fall.w))
            x0+=a.now*force.x;w0+=a.before*force.x
            x1+=b.now*force.y;w1+=b.before*force.y
            x2+=d.now*force.z;w2+=d.before*force.z
            x3+=e.now*force.w;w3+=e.before*force.w
            c=V4(a.c,b.c,d.c,e.c);s=V4(a.s,b.s,d.s,e.s)
            fade=a.s.squareRoot()
            tune=pitch
        }
    }
    private struct Belfry {
        var a=Bell(),b=Bell(),c=Bell(),d=Bell(),e=Bell(),f=Bell()
        var g=Bell(),h=Bell(),i=Bell(),j=Bell(),k=Bell(),m=Bell()
    }
    // How many of those can ring at once. Fewer is cheaper, and there is not
    // room for more than twelve.
    private static var atOnce:Int {12}

    // A gain for each ear that never jumps.
    private struct Ears {
        var now=V2.zero,to=V2.zero
        var on:Bool {now.x+now.y+to.x+to.y>0.000002}
        @inline(__always) mutating func add(_ sound:V16,_ ease:Float,_ l:inout V16,_ r:inout V16) {
            let next:V2=now+(to-now)*ease
            l+=sound*Turntable.slide(now.x,next.x)
            r+=sound*Turntable.slide(now.y,next.y)
            now=next
        }
    }

    // Noise around one pitch. How often it is given somewhere new to head for
    // sets how wide it is: every block is a scrape, every four is a rumble.
    private struct Band {
        var now=V2.zero,by=V2.zero,phase:Float=0,step:Float=0.002
        var on:Bool {
            let here:Float=abs(now.x)+abs(now.y),there:Float=abs(by.x)+abs(by.y)
            return here+there>0.0000005
        }
        mutating func aim(_ to:V2,_ blocks:Float) {by=(to-now)/blocks}
        @inline(__always) mutating func blow(_ l:inout V16,_ r:inout V16) {
            let tone:V16=Turntable.wave(Turntable.spin(&phase,step))
            let next:V2=now+by
            l+=tone*Turntable.slide(now.x,next.x)
            r+=tone*Turntable.slide(now.y,next.y)
            now=next
        }
    }

    // The same with a new number every four samples, which is a hiss.
    private struct Hiss {
        var last:Float=0,phase:Float=0,step:Float=0.05,ears=Ears()
        @inline(__always) mutating func blow(_ knots:V4,_ ease:Float,_ l:inout V16,_ r:inout V16) {
            let grain:V16=Turntable.draw(last,knots)
            last=knots.w
            let sound:V16=grain*Turntable.wave(Turntable.spin(&phase,step))
            ears.add(sound,ease,&l,&r)
        }
    }

    // Every time round it rings two resonances and lets them die. tone is how
    // many times faster than the round each of them goes, and it only changes
    // at the top of a round, where there is nothing to hear yet.
    private struct Throat {
        var phase:Float=0,step:Float=0.002,tone=V2(4,11),toneTo=V2(4,11)
        var share:Float=0.7,ears=Ears()
        @inline(__always) mutating func hum()->V16 {
            let before=phase
            let turns:V16=Turntable.spin(&phase,step)
            // Nought until it comes round again, and one after that.
            let round:V16=Turntable.down(turns)
            let x:V16=turns-round
            let low:V16=V16(repeating:tone.x)+round*(toneTo.x-tone.x)
            let high:V16=V16(repeating:tone.y)+round*(toneTo.y-tone.y)
            if phase<before {tone=toneTo}
            let left:V16=V16(repeating:1)-x
            let both:V16=Turntable.wave(x*low)+Turntable.wave(x*high)*share
            return left*left*both
        }
    }

    // Something that happens a few times over. left is how many are to come,
    // and whoever asks says when the next one is.
    private struct Run {
        var left=0,wait:Float=0
        mutating func due(_ on:Float)->Bool {
            if left<=0 {return false}
            wait-=on
            if wait>0 {return false}
            left-=1
            return true
        }
    }

    // 4096 floats held inside the struct, for the yard walls. No heap.
    private struct Bay {var a=V64.zero,b=V64.zero,c=V64.zero,d=V64.zero}
    private struct Row {var a=Bay(),b=Bay(),c=Bay(),d=Bay()}
    private struct Brick {var a=Row(),b=Row(),c=Row(),d=Row()}

    // What the game says, and where we have got to.
    private var yard:Float=0,gate:Float=0
    private var worksTo=V2.zero,works=V2.zero,tableTo=V2.zero,table=V2.zero
    private var vanTo=V2.zero,van=V2.zero,doorTo=V2.zero,door=V2.zero
    private var handTo=V2(1,0),hand=V2(1,0)
    // The same five as a gain for each ear.
    private var byWorks=V2.zero,byTable=V2.zero,byVan=V2.zero
    private var byDoor=V2.zero,byHand=V2.zero
    private var turnTo=V2.zero,pushTo=V2.zero,liftTo=V2.zero
    private var seen=0,due=0,asleep=true,fresh=true

    // Sixteen samples for each ear, and which of them is next. Above 64k it
    // runs at half the rate and shift says so.
    private struct Pair {var l=V16.zero,r=V16.zero}
    private var out=Pair(),at=0,wrap=15,shift=0,was=V2.zero
    private var given:Float=0,pace:Float=0,quick:Float=0.1,beat=0
    private var seed:UInt32=118_457
    private var dice=Dice(
        lowHalf:SIMD8<UInt32>(0x1d872b41,0x8f3a90c7,0x52e6d113,0xc40b7f6d,
                              0x27d5a8e9,0x9b61433f,0x6e0cf285,0xf1947abb),
        highHalf:SIMD8<UInt32>(0x38aa5d07,0xa57e16d3,0x0bc3e92f,0x7d18b465,
                               0xe2f60f9b,0x4695cc71,0xb02d37ad,0x19e8813d))

    // smack is the slap on the front of whatever was hit last, for each ear.
    private var bells=Belfry(),smack=V2.zero,smackHz:Float=2200
    private var brick=Brick(),wallAt=0,walls=SIMD8<Int32>(repeating:300)
    private var backL:Float=0,backR:Float=0
    private var dc=V2.zero,dcEase:Float=0

    // The table. face is how far round it is, in turns, and go is 1 at full
    // speed. rock is the cab on its springs.
    private var face:Float=0,go:Float=0,strain:Float=0,held:Float=0
    private var jointA=0,jointB=0,notch=0,wheel:Float=0,tread:Float=0
    private let rough=V8(0.7,0.85,0.6,1,0.75,1.35,0.8,0.65)
    private var live:Float=0,liveFor:Float=0,motor=Ears(),blend=V4.zero
    private var ringAt:Float=0,ringBy:Float=0,meshAt:Float=0,meshBy:Float=0
    private var barsAt:Float=0,barsBy:Float=0,humAt:Float=0,humBy:Float=0
    private var pivot=Throat(),pivotHz:Float=70
    private var rock:Float=0,rockBy:Float=0
    private var squeak=Ears(),squeakAt:Float=0,squeakBy:Float=0
    private var starter=Run(),latch=Run(),latchHard:Float=0,skid=Run()
    private var rumble=Band()

    // The van. load is how fast each of four boxes is going, slid is how far
    // it has got along the floor and space is how far it can go.
    private var along:Float=0,rolling:Float=0,rollTop:Float=0,trundle:Float=0
    private var clackA=0,clackB=0,chatter=0
    private var load=V4.zero,slid=V4.zero,slip:Float=0,drag:Float=0
    private let grip=V4(2.4,3.2,4.1,2.8),space=V4(0.35,0.22,0.5,0.28)
    private var crash:Float=0,smash=Run(),doors=Run(),foam:Float=0

    // The shutter.
    private var rise:Float=0,wind:Float=0,windTop:Float=0,moving=false,slat=0
    private var judder=Run(),gripe:Float=0,grate:Float=0,shutter=Throat()

    // Whatever is in your hand. puff is paper, wire, glass and air.
    private var puff=V4.zero,grit=Hiss(),pageHz:Float=3300
    private var scrape=Band(),scrapeTo=V2.zero,rub:Float=0,rubHz:Float=900
    private var buzz:Float=0,ringing:Float=0,call:Float=0,talk=Run(),ajar=false
    private var wire=Throat(),wireHz:Float=100,wireGoal:Float=235
    private var said:Float=0,murmur:Float=0
    private var wireTone=V2(830,2270),wireTo=V2(560,1350)
    private var coil:Float=0,coilGoal:Float=0,coilAge:Float=0,coilKeep:Float=1
    private var coilA:Float=0,coilB:Float=0,coilBy:Float=0
    private var drawn=Run(),cushion=Run(),clock=Run(),pages=Run()

    // The foundry. You get everybody once in the first twelve seconds, and
    // after that they please themselves.
    private var roar=Band(),flame:Float=1,flare:Float=0
    private var fizz=Hiss(),steam:Float=0,vent:Float=0
    private var weld:Float=0,weldRest:Float=2,mains:Float=0
    private var blows=Run(left:4,wait:0.9),smiths=Run(left:9,wait:0.3)
    private var swing:Float=0.33,rivets=Run(left:17,wait:4.6),rivetAt:Float=0.75
    private var clatter=Run(left:7,wait:7.7),bounce:Float=0.23,clatterAt:Float = -0.5
    private var sheet=Run(left:3,wait:11)

    init() {}

    mutating func set(_ field:Field) {
        yard=Self.within(field.yard,0,1)
        worksTo=Self.spot(field.works);tableTo=Self.spot(field.table)
        vanTo=Self.spot(field.van);doorTo=Self.spot(field.gate)
        handTo=Self.spot(field.hand)
        // In here the table goes in turns.
        let round:Float=1/(2*Float.pi)
        let angle:Float=Self.within(field.turn.x,-100000,100000)*round
        turnTo=V2(angle-angle.rounded(.down),Self.within(field.turn.y,-6,6)*round)
        pushTo=V2(Self.within(field.push.x,-1000,1000),Self.within(field.push.y,-8,8))
        liftTo=V2(Self.within(field.lift.x,0,1),Self.within(field.lift.y,-4,4))
        var bits=0
        if field.id != seen {seen=field.id;bits=field.events&2047}
        if yard<0.0005 {yard=0;return}
        if asleep {asleep=false;fresh=true;at=0;beat=0}
        due|=bits
    }

    // Left and right. Neither can reach 0.18.
    @inline(__always) mutating func sample(_ dt:Float,_ noise:Float,_ mid:Float)->V2 {
        if asleep {return V2.zero}
        if at==0 {
            render(dt)
            if asleep {return V2.zero}
        }
        let n=at
        at=(n+1)&wrap
        let i=n&>>shift
        let now:V2=withUnsafeMutableBytes(of:&out) {(raw:UnsafeMutableRawBufferPointer)->V2 in
            let one=raw.bindMemory(to:Float.self)
            return V2(one[i],one[i+16])
        }
        if shift==0 {return now}
        // A straight line from the last one.
        let many=1&<<shift
        let part=(n&(many-1))+1
        let between:V2=was+(now-was)*(Float(part)/Float(many))
        if part==many {was=now}
        return between
    }

    @inline(never) private mutating func render(_ rate:Float) {
        let dt:Float=rate.isFinite && rate>0
            ? min(max(0.000005,rate),0.000125)
            : (given>0 ? given:1/48_000)
        if dt != given {fit(dt)}
        if beat==0 {
            steer(pace*64)
            if asleep {return}
        }
        beat=(beat+1)&3
        let chance:V16=toss(),half=V16(repeating:0.5)
        var l=V16.zero,r=V16.zero

        // Over the wall.
        if roar.on {roar.blow(&l,&r)}
        if fizz.ears.on {fizz.blow(chance.lowHalf.lowHalf,0.25,&l,&r)}

        // The ring gear, the gears that drive it, the brushes and the mains.
        if motor.on {
            let ring:V16=Self.wave(Self.spin(&ringAt,ringBy))
            let mesh:V16=Self.wave(Self.spin(&meshAt,meshBy)+ring*0.12)
            let bars:V16=Self.wave(Self.spin(&barsAt,barsBy)+mesh*0.07)
            let hum:V16=Self.wave(Self.spin(&humAt,humBy))
            let growl:V16=mesh+(mesh*mesh-half)*0.55
            let drone:V16=hum+(hum*hum-half)*0.6
            var sound:V16=growl*blend.x+ring*blend.y
            sound+=bars*blend.z+drone*blend.w
            motor.add(sound,quick,&l,&r)
        }
        if rumble.on {rumble.blow(&l,&r)}
        if pivot.ears.on {
            let sound:V16=pivot.hum()
            pivot.ears.add(sound,quick,&l,&r)
        }
        if squeak.on {
            let tone:V16=Self.wave(Self.spin(&squeakAt,squeakBy))
            let sound:V16=tone+(tone*tone-half)*0.5
            squeak.add(sound,quick,&l,&r)
        }

        if shutter.ears.on {
            let sound:V16=shutter.hum()
            shutter.ears.add(sound,quick,&l,&r)
        }
        if wire.ears.on {
            let sound:V16=wire.hum()
            wire.ears.add(sound,quick,&l,&r)
        }
        scrape.aim(scrapeTo*chance.highHalf[0],1)
        if scrape.on {scrape.blow(&l,&r)}
        if grit.ears.on {grit.blow(chance.lowHalf.highHalf,0.45,&l,&r)}
        if coil+coilGoal>0.0005 {
            // One long spring, letting go of thirty years of fares.
            let next:Float=coilGoal>coil ? coilGoal:coil*coilKeep
            coilGoal=0
            let bend:V16=Self.wave(Self.spin(&coilB,coilBy*1.47))*(next*0.35)
            let tone:V16=Self.wave(Self.spin(&coilA,coilBy)+bend)
            let sound:V16=tone*Self.slide(coil,next)
            l+=sound*(byHand.x*0.042)
            r+=sound*(byHand.y*0.042)
            coil=next
        }

        withUnsafeMutableBytes(of:&bells) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let bell=raw.bindMemory(to:Bell.self)
            for i in 0..<Self.atOnce where bell[i].level>0.00004 {bell[i].ring(&l,&r)}
        }

        // Brick on four sides. It all comes back a bit later and a bit duller,
        // because the walls only keep one number in four.
        let sum:V16=l+r
        let a:V8=sum.lowHalf,b:V8=sum.highHalf
        let frame=V4(Self.four(a.lowHalf),Self.four(a.highHalf),
                     Self.four(b.lowHalf),Self.four(b.highHalf))*0.125
        let spot=wallAt,far=walls
        var echoL=V4.zero,echoR=V4.zero
        withUnsafeMutableBytes(of:&brick) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let cell=raw.bindMemory(to:V4.self)
            let one=cell[(spot-Int(far[0]))&1023],two=cell[(spot-Int(far[1]))&1023]
            let three=cell[(spot-Int(far[2]))&1023]
            let four=cell[(spot-Int(far[3]))&1023],five=cell[(spot-Int(far[4]))&1023]
            echoL=one*0.24+four*0.2
            echoR=two*0.22+five*0.17
            cell[spot]=frame+three*0.3
        }
        wallAt=(spot+1)&1023
        l+=Self.draw(backL,echoL);backL=echoL.w
        r+=Self.draw(backR,echoR);backR=echoR.w

        // Remove slow bias from the pulsed resonators and their reflections.
        let mean=V2(Self.total(l),Self.total(r))*0.0625
        let nextDC=dc+(mean-dc)*dcEase
        l-=Self.slide(dc.x,nextDC.x)
        r-=Self.slide(dc.y,nextDC.y)
        dc=nextDC

        let next:Float=gate+(yard-gate)*min(1,pace*16*14)
        let swell:V16=Self.slide(gate,next)
        gate=next
        l=l*swell
        r=r*swell
        // Below this no single sample is loud enough to need holding down.
        let loud:Float=Self.total(l*l)+Self.total(r*r)
        if loud>0.004 {l=Self.soft(l);r=Self.soft(r)}
        out.l=l;out.r=r
    }

    // Straight through when it is quiet, and it can never get past 0.1796.
    @inline(__always) private static func soft(_ x:V16)->V16 {
        let tall:V16=x*x*31
        let q:V16=V16(repeating:1)+tall*tall
        return x/q.squareRoot().squareRoot()
    }
    // Sixteen dice, each from minus one to one.
    @inline(__always) private mutating func toss()->V16 {
        dice=dice &* Dice(repeating:1664525) &+ Dice(repeating:1013904223)
        let bits:Dice=(dice &>> Dice(repeating:9)) | Dice(repeating:0x40000000)
        return unsafeBitCast(bits,to:V16.self)-V16(repeating:3)
    }
    @inline(__always) private static var count:V16 {
        V16(lowHalf:V8(0,1,2,3,4,5,6,7),highHalf:V8(8,9,10,11,12,13,14,15))
    }
    // The next sixteen places of something going round, in turns.
    @inline(__always) private static func spin(_ phase:inout Float,_ step:Float)->V16 {
        let turns:V16=V16(repeating:phase)+count*step
        phase+=step*16
        phase-=floor(phase)
        return turns
    }
    // A sine of a phase in turns, good to one part in fifty thousand.
    @inline(__always) private static func wave(_ turns:V16)->V16 {
        let one=V16(repeating:1),half=V16(repeating:0.5)
        let x:V16=(turns-down(turns+half))*2
        let w:V16=x*x
        let c:V16=V16(repeating:0.518064)-w*0.063616
        let b:V16=w*c-V16(repeating:2.025244)
        let a:V16=w*b+V16(repeating:3.141593)
        return x*(one-w)*a
    }
    @inline(__always) private static func down(_ v:V16)->V16 {
        let a:V8=v.lowHalf,b:V8=v.highHalf
        let low=V8(lowHalf:floor(a.lowHalf),highHalf:floor(a.highHalf))
        let high=V8(lowHalf:floor(b.lowHalf),highHalf:floor(b.highHalf))
        return V16(lowHalf:low,highHalf:high)
    }
    // A straight line from one number to another, a sixteenth at a time.
    @inline(__always) private static func slide(_ from:Float,_ to:Float)->V16 {
        let part:V16=(count+V16(repeating:1))*0.0625
        return V16(repeating:from)+part*(to-from)
    }
    // The same through four numbers, a quarter at a time.
    @inline(__always) private static func draw(_ from:Float,_ to:V4)->V16 {
        let p=V4(repeating:from),q=V4(repeating:to.x),s=V4(repeating:to.y)
        let t=V4(repeating:to.z),u=V4(repeating:to.w)
        let a=V16(lowHalf:V8(lowHalf:p,highHalf:q),highHalf:V8(lowHalf:s,highHalf:t))
        let b=V16(lowHalf:V8(lowHalf:q,highHalf:s),highHalf:V8(lowHalf:t,highHalf:u))
        let k=V4(0.25,0.5,0.75,1)
        let part=V16(lowHalf:V8(lowHalf:k,highHalf:k),highHalf:V8(lowHalf:k,highHalf:k))
        return a+(b-a)*part
    }
    @inline(__always) private static func four(_ v:V4)->Float {(v.x+v.y)+(v.z+v.w)}
    @inline(__always) private static func total(_ v:V16)->Float {
        let a:V8=v.lowHalf+v.highHalf
        return four(a.lowHalf+a.highHalf)
    }
    // Good enough for anything slow.
    private static func sway(_ turns:Float)->Float {
        let x:Float=turns-floor(turns+0.5)
        return x*(8-abs(x)*16)
    }
    // Anything that is not a number is nothing.
    private static func within(_ x:Float,_ low:Float,_ high:Float)->Float {
        x.isFinite ? min(max(x,low),high):0
    }
    private static func spot(_ v:V2)->V2 {V2(within(v.x,0,1),within(v.y,-1,1))}
    // A pan as a gain for each ear. Straight ahead is one in both.
    private static func place(_ pan:Float)->V2 {
        let p:Float=min(max(-1,pan),1)*0.85
        return V2((1-p).squareRoot(),(1+p).squareRoot())
    }
    private static func ears(_ spot:V2)->V2 {place(spot.y)*spot.x}
    // From nought to one.
    @inline(__always) private mutating func luck()->Float {
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        return Float(seed>>8)*5.9604645e-8
    }

    // Everything that depends on the sample rate and nothing else.
    private mutating func fit(_ dt:Float) {
        given=dt
        shift=dt<0.0000078 ? 2:(dt<0.0000155 ? 1:0)
        wrap=(16<<shift)-1
        pace=dt*Float(1<<shift)
        let block:Float=pace*16
        quick=min(1,block*300)
        dcEase=1-exp(-2*Float.pi*16*block)
        coilKeep=1-min(1,block*3.1)
        humBy=100*pace
        for i in 0..<5 {walls[i]=Int32(min(max(Self.wall(i)/block,1),1020))}
        beat=0
    }
    // There and back, in seconds.
    private static func wall(_ i:Int)->Float {
        switch i {
        case 0:return 0.061
        case 1:return 0.094
        case 2:return 0.143
        case 3:return 0.187
        default:return 0.268
        }
    }

    // Hits something. from is where it is, a gain and a pan.
    private mutating func knock(_ thing:Thing,_ force:Float,_ tune:Float,_ from:V2) {
        let loud:Float=force*from.x
        if loud<0.00004 {return}
        let stuff=Self.stuff(thing),who=thing.rawValue,dt=pace
        // Further off is duller as well as quieter.
        let near:Float=0.35+0.65*from.x
        var blow:V4=stuff.loud*V4(1,near,near*near,near*near*near)
        blow*=loud
        for p in 0..<4 where stuff.hz[p]*tune*dt>0.45 {blow[p]=0}
        let push=blow,size=Self.four(blow),ears=Self.place(from.y)
        // Only the loudest slap counts, and it is gone in no time.
        let slap:V2=ears*(loud*near*stuff.slap)
        if slap.x+slap.y>smack.x+smack.y {
            smack=slap
            smackHz=min(max(1400,stuff.hz.w*tune),6500)
        }
        withUnsafeMutableBytes(of:&bells) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let bell=raw.bindMemory(to:Bell.self)
            // On top of the same thing if that is still ringing in the same
            // place, or else instead of whichever is quietest.
            var best=0,least=Float.infinity,same=false
            for i in 0..<Self.atOnce {
                let level:Float=bell[i].level
                if level>0.00004 && bell[i].who==who && bell[i].tune==tune {
                    let gap:V2=bell[i].ears-ears
                    if abs(gap.x)+abs(gap.y)<0.15 {
                        best=i;same=true
                        break
                    }
                }
                if level<least {least=level;best=i}
            }
            if !same {
                // Everything else is louder, so nobody will miss it.
                if size<least {return}
                bell[best].clear()
            }
            bell[best].strike(stuff,push,tune,dt)
            bell[best].ears=ears
            bell[best].level+=size
            bell[best].who=who
        }
    }

    // Everything slower than a waveform, once every 64 samples.
    @inline(never) private mutating func steer(_ on:Float) {
        if yard==0 && gate<0.0002 {
            // Keep the dice and the last event. Forget everything else.
            var empty=Turntable()
            empty.seen=seen;empty.seed=seed;empty.dice=dice
            self=empty
            return
        }
        // Everything starts from silence, so the first time it can all just be
        // where it is.
        let ease:Float=fresh ? 1:min(1,on*14)
        if fresh {gate=yard}
        works+=(worksTo-works)*ease
        table+=(tableTo-table)*ease
        van+=(vanTo-van)*ease
        door+=(doorTo-door)*ease
        hand+=(handTo-hand)*ease
        byWorks=Self.ears(works);byTable=Self.ears(table);byVan=Self.ears(van)
        byDoor=Self.ears(door);byHand=Self.ears(hand)
        if due != 0 {
            let bits=due
            due=0
            fire(bits)
        }
        theTable(on)
        theVan(on)
        theGate(on)
        theHand(on)
        theWorks(on)
        fresh=false

        // One rumble, one scrape and one hiss between them all.
        let under:V2=byTable*tread+byVan*trundle
        rumble.aim(V2(under.x*(2*luck()-1),under.y*(2*luck()-1)),4)
        rumble.step=(72+48*go+55*min(2,rolling))*pace
        scrapeTo=byHand*rub+byVan*drag+byDoor*grate
        var hz:Float=430+90*min(3,slip)
        if grate>drag {hz=1350}
        if rub>0 {hz=rubHz}
        scrape.step=hz*pace

        let paper:V2=byHand*(puff.x+puff.y)
        let glass:V2=byVan*puff.z,brake:V2=byTable*puff.w
        grit.ears.to=smack+paper+glass+brake
        // It is pitched for whichever is loudest.
        var top:Float=smack.x+smack.y,pitch:Float=smackHz
        if paper.x+paper.y>top {top=paper.x+paper.y;pitch=puff.x>puff.y ? pageHz:2200}
        if glass.x+glass.y>top {top=glass.x+glass.y;pitch=6100}
        if brake.x+brake.y>top {pitch=3900}
        grit.step=pitch*pace
        smack-=smack*min(1,on*170)
    }

    private mutating func fire(_ bits:Int) {
        if bits&1 != 0 {starter=Run(left:2,wait:0);liveFor=3;held=0}
        if bits&2 != 0 {latch=Run(left:4,wait:0);latchHard=max(0.35,min(1,go))}
        if bits&4 != 0 {skid=Run(left:11,wait:0)}
        if bits&8 != 0 {
            knock(.panel,0.02,1.12,van);knock(.box,0.016,1.2,van)
            knock(.tin,0.008,1,van)
        }
        if bits&16 != 0 {
            crash=0.5+0.5*min(1,rollTop*0.45)
            knock(.bolt,0.06*crash,1.27,van);knock(.panel,0.05*crash,1,van)
            knock(.joint,0.03*crash,0.8,van)
            smash=Run(left:26,wait:0.03);doors=Run(left:6,wait:0.05)
        }
        if bits&32 != 0 {buzz=0.85;call=0;ringing=0}
        if bits&64 != 0 {
            // If you have only just pressed it, give the woman a second.
            if bits&32 != 0 {ringing=1.2} else {answer()}
        }
        if bits&128 != 0 {drawn=Run(left:22,wait:0);rub=0}
        if bits&256 != 0 {
            coilGoal=1;coilAge=0
            knock(.relay,0.016,0.8,hand)
            cushion=Run(left:2,wait:0.07)
        }
        if bits&512 != 0 {clock=Run(left:18,wait:0)}
        if bits&1024 != 0 {pages=Run(left:26,wait:0)}
    }

    // Nine metres of iron with a taxi on it.
    private mutating func theTable(_ on:Float) {
        turnTo.x+=turnTo.y*on
        turnTo.x-=floor(turnTo.x)
        var off:Float=turnTo.x-face
        off-=off.rounded()
        let jump=fresh || abs(off)>0.08
        face=jump ? turnTo.x:face+turnTo.y*on+off*min(1,on*12)
        face-=floor(face)

        // 6.4 seconds a turn is full speed. The catch stops it dead.
        held=max(0,held-on)
        let told:Float=held>0 ? 0:min(abs(turnTo.y)*6.4,1.6)
        // If you walk in on it, it has been going for a while.
        if fresh {go=told}
        let before=go
        go+=(told-go)*min(1,on*(held>0 ? 70:22))
        let haul:Float=(go-before)/on
        strain+=(min(2,max(0,haul))-strain)*min(1,on*9)

        // Eight lengths of rail under it, and two pairs of wheels twelve
        // degrees apart. The sixth joint has needed seeing to for years. They
        // all keep clear of the catch, because that is the one to listen for.
        let back=turnTo.y<0
        let a=Int((face+0.055)*8)&7,b=Int((face+0.0885)*8)&7
        if a != jointA {jointA=a;if !jump {joint(back ? (a+1)&7:a,1)}}
        if b != jointB {jointB=b;if !jump {joint(back ? (b+1)&7:b,0.7)}}
        var tooth:Float=face-Self.slot
        tooth-=floor(tooth)
        let n=Int(tooth*96)%96
        if n != notch {
            notch=n
            if !jump {ratchet(back ? 23-n%24:n%24)}
        }

        // The motor whines hardest when it is getting the thing moving.
        if go>0.02 {liveFor=max(liveFor,0.3)}
        liveFor=max(0,liveFor-on)
        let current:Float=liveFor>0 ? 1:0
        live+=(current-live)*min(1,on*20)
        let turning:Float=min(1,go*7),pull:Float=min(1,strain)
        let growl:Float=turning*(0.011+0.012*go+0.02*pull)
        blend=V4(growl,0.014*go,turning*(0.002+0.0035*go),0.005*live)
        motor.to=live+go>0.001 ? byTable:V2.zero

        // One of the wheels has a flat on it, and the motor can feel it.
        wheel+=2.4*go*on
        wheel-=floor(wheel)
        let flat:Float=Self.sway(wheel)
        tread=0.062*go*(0.4+0.6*go)*(1+0.4*flat)
        let whirl:Float=go*(1-0.008*flat)*pace
        ringBy=45*whirl;meshBy=204*whirl;barsBy=1061*whirl

        // The pivot is dry on one side, so it groans there every time round,
        // and it groans anywhere if you go slowly enough.
        var past:Float=face-0.62
        past-=past.rounded()
        let dry:Float=max(0,1-abs(past)*8),slow:Float=max(0,go*(1-go*2.6))
        let moan:Float=dry*dry*min(1,go*3)*0.035+slow*0.3
        let drift:Float=64+30*go+30*(luck()-0.5)
        pivotHz+=(drift-pivotHz)*min(1,on*30)
        pivot.step=pivotHz*pace
        let bent:Float=Self.sway(face*3)
        pivot.toneTo=V2(330+140*bent,940+260*bent)/pivotHz
        pivot.ears.to=byTable*moan

        // The cab on its springs leans when the table starts and rocks when
        // it stops.
        rockBy+=(-72*rock-2.2*rockBy)*on+(go-before)*5
        rock+=rockBy*on
        let creak:Float=min(0.014,max(0,abs(rockBy)-0.9)*0.005)
        squeak.to=byTable*creak
        let way:Float=rockBy>0 ? 735:640
        squeakBy=(way+80*rock)*pace

        if starter.due(on) {
            if starter.left==1 {
                knock(.relay,0.034,1,table)
                starter.wait=0.08
            } else {
                // The brake lets go.
                knock(.bolt,0.018,1.42,table)
                puff.w=max(puff.w,0.02)
            }
        }
        if latch.due(on) {
            switch latch.left {
            case 3:
                // The lever.
                knock(.relay,0.03,0.9,table)
                latch.wait=0.03
            case 2:
                // The bolt drops home and every rail in the yard hears it.
                let hard:Float=0.6+0.4*latchHard
                knock(.bolt,0.075*hard,1,table);knock(.rail,0.015*hard,1,table)
                held=0.45;liveFor=0
                latch.wait=0.07
            case 1:
                knock(.bolt,0.028*latchHard,1,table);knock(.tin,0.012*latchHard,0.9,table)
                latch.wait=0.055
            default:
                knock(.bolt,0.011*latchHard,1,table);knock(.tin,0.006*latchHard,1.15,table)
            }
        }
        if skid.due(on) {
            // It hits the slot, does not fall in, and skips along the rim.
            let n=Float(skid.left)
            if skid.left==10 {knock(.relay,0.026,0.85,table)}
            knock(.pawl,0.0022*(n+2),0.7+0.03*n,table)
            skid.wait=0.036-0.002*n
        }
    }
    private mutating func joint(_ j:Int,_ hard:Float) {
        let size:Float=rough[j]*hard*go*(0.6+0.4*go)
        knock(.joint,0.03*size,0.94+0.017*Float((j*5)&7),table)
        // Half the time something on the cab answers it.
        if luck()<0.5 {knock(.tin,0.007*size,luck()<0.5 ? 0.9:1.15,table)}
    }
    // There is a slot every quarter turn, and slot is where the first one is,
    // in turns. For the last thirty degrees before one the catch runs along a
    // row of teeth, so you can hear it coming and stop the table with your
    // eyes shut.
    private static var slot:Float {0}
    private mutating func ratchet(_ m:Int) {
        if go<0.02 {return}
        let hard:Float=0.4+0.6*min(1,go)
        if m==0 {
            knock(.pawl,0.02*hard,0.62,table);knock(.joint,0.01*hard,1.9,table)
        } else if m>15 {
            let near=Float(m-15)
            knock(.pawl,0.0045*hard*(0.5+0.1*near),1+0.025*near,table)
        }
    }

    // A van that nobody has the keys for.
    private mutating func theVan(_ on:Float) {
        let v:Float=pushTo.y
        pushTo.x+=v*on
        let off:Float=pushTo.x-along
        let jump=fresh || abs(off)>0.7
        along=jump ? pushTo.x:along+v*on+off*min(1,on*12)
        rolling+=(abs(v)-rolling)*min(1,on*30)
        rollTop=max(rolling,rollTop-rollTop*min(1,on*1.5))
        let r:Float=min(1.4,rolling*0.5)
        trundle=0.05*min(1,r)
        let a=Int(floor(along/0.62)),b=Int(floor((along+0.21)/0.62))
        let c=Int(floor(along*17))
        if a != clackA {clackA=a;if !jump {clack(1,r)}}
        if b != clackB {clackB=b;if !jump {clack(0.75,r)}}
        if c != chatter {
            chatter=c
            // Three loose things on the carriage, and they calm down with it.
            let which=0.8+0.2*Float(Int(3*luck()))
            if !jump {knock(.tin,0.009*r*(0.2+0.8*luck()),which,van)}
        }

        // Four boxes in the back. They keep going when the van does not, until
        // the floor or the bulkhead stops them.
        let floorBy=V4(repeating:v)
        if jump {
            load=floorBy;slid=V4.zero;slip=0
        } else {
            let most:V4=grip*on
            load+=simd_clamp(floorBy-load,-most,most)
            let past:V4=load-floorBy
            slid+=past*on
            for i in 0..<4 where abs(slid[i])>space[i] {
                let hit=abs(past[i])
                slid[i]=slid[i]>0 ? space[i]:-space[i]
                load[i]=v
                if hit>0.2 {knock(.box,0.013*min(2.5,hit),0.8+0.17*Float(i),van)}
            }
            slip=Self.four(abs(load-floorBy))
        }
        drag=0.03*slip/(1+0.6*slip)

        if smash.due(on) {
            let done:Float=1-Float(smash.left)/26
            let big:Float=(1-0.8*done)*(0.3+0.7*luck())
            knock(.shard,0.034*crash*big,0.72+0.11*Float(Int(8*luck())),van)
            if done<0.3 {
                puff.z=max(puff.z,0.05*crash);foam=1
                smash.wait=0.003+0.012*luck()
            } else {
                // The last of it takes its time coming down.
                smash.wait=0.015+0.17*done*luck()
            }
        }
        if doors.due(on) {
            knock(.tin,0.0035*crash*Float(doors.left+1),(doors.left&1)==0 ? 0.8:1.2,van)
            doors.wait=0.045+0.05*luck()
        }
    }
    private mutating func clack(_ hard:Float,_ r:Float) {
        knock(.joint,0.024*hard*r*(0.35+0.65*r),1.62,van)
        // There is a crate of bottles in there. Remember that.
        if luck()<0.55 {knock(.bottle,0.005*r,0.9+0.11*Float(Int(3*luck())),van)}
    }

    // The shutter. Thirty-eight slats, and none of them wants to.
    private mutating func theGate(_ on:Float) {
        let v:Float=liftTo.y
        liftTo.x=min(max(0,liftTo.x+v*on),1)
        let off:Float=liftTo.x-rise
        let jump=fresh || abs(off)>0.2
        rise=jump ? liftTo.x:rise+v*on+off*min(1,on*12)
        let told:Float=min(2,abs(v)*4)
        if fresh {wind=told;moving=told>0.06}
        wind+=(told-wind)*min(1,on*18)
        windTop=max(windTop,told)
        let n=Int(floor(rise*38)),part:Float=min(1,wind)
        if n != slat {
            slat=n
            let force:Float=0.02*(0.3+0.7*part)*(0.4+0.6*luck())
            if !jump {knock(.slat,force,0.9+0.1*Float(Int(3*luck())),door)}
        }
        if told>0.06 && !moving {
            // The chain takes up the slack.
            moving=true
            knock(.drum,0.014,1,door);knock(.tin,0.012,0.9,door)
        } else if told<0.01 && moving {
            moving=false
            knock(.drum,0.045*min(1,windTop),1,door)
            windTop=0
            judder=Run(left:5,wait:0.04)
        }
        if judder.due(on) {
            knock(.slat,0.004*Float(judder.left+1),0.9+0.1*Float(judder.left%3),door)
            judder.wait=0.035+0.04*luck()
        }
        // It complains in time with the drum going round.
        let turns:Float=rise*6.5
        let lean:Float=Self.sway(turns)
        gripe+=(luck()-0.5)*0.03-gripe*min(1,on*3)
        let hz:Float=max(25,(56+24*wind)*(1+0.12*lean+gripe))
        shutter.step=hz*pace
        shutter.toneTo=V2(330+130*lean,880+210*Self.sway(turns*0.73+0.2))/hz
        shutter.ears.to=byDoor*(0.034*part*(0.6+0.4*lean))
        grate=0.014*part
    }

    // Things you have hold of, and the woman at the other end of the wire.
    private mutating func theHand(_ on:Float) {
        puff-=puff*simd_min(V4(110,260,15,11)*on,V4(repeating:1))
        var loud:Float=0
        if ringing>0 {
            ringing-=on
            if ringing<=0 {answer()}
        }
        if buzz>0 {
            buzz-=on
            wireHz=100;wireTone=V2(830,2270)
            loud=0.05*(0.75+0.5*luck())
            puff.y=max(puff.y,0.007)
            if buzz<=0 {loud=0;knock(.relay,0.008,1.5,hand)}
        } else if call>0 {
            loud=phone(on)
        }
        wire.step=wireHz*pace
        wire.toneTo=wireTone/wireHz
        wire.ears.to=byHand*loud

        if drawn.due(on) {
            let n=22-drawn.left
            if n<3 {
                knock(.iron,0.022/Float(n),1.36,hand)
                drawn.wait=0.09
            } else if n<18 {
                // Rust all the way up.
                rub=0.03;rubHz=850+60*Float(n)
                knock(.iron,0.003+0.004*luck(),1.22,hand)
                drawn.wait=0.018+0.016*luck()
            } else if n==18 {
                rub=0
                knock(.iron,0.06,0.84,hand);knock(.bolt,0.026,1.5,hand)
                drawn.wait=0.15
            } else {
                // The chain it hangs on.
                if n==19 {knock(.iron,0.02,0.84,hand)}
                knock(.tin,0.003*Float(23-n),1.1,hand)
                drawn.wait=0.05+0.05*luck()
            }
        }

        if coil+coilGoal>0.0005 {
            coilAge+=on
            let wobble:Float=0.24*max(coil,coilGoal)*Self.sway(coilAge*8.2)
            coilBy=176*(1+wobble)*pace
        }
        if cushion.due(on) {
            knock(.box,cushion.left==1 ? 0.024:0.01,0.88,hand)
            puff.x=max(puff.x,0.008)
            cushion.wait=0.26
        }

        if clock.due(on) {
            let n=18-clock.left
            switch n {
            case 1:
                // The flag goes down.
                knock(.relay,0.026,0.9,hand);knock(.tin,0.008,1,hand)
                clock.wait=0.075
            case 2:
                knock(.gong,0.024,1,hand)
                clock.wait=0.17
            case 18:
                // And that is another tanner.
                knock(.relay,0.016,1.2,hand)
            default:
                knock(.tock,0.008,(n&1)==0 ? 1:1.13,hand)
                clock.wait=0.08+0.006*Float(n)
            }
        }

        if pages.due(on) {
            let n=26-pages.left
            if n==1 {
                knock(.box,0.014,1.7,hand)
                pages.wait=0.13
            } else if n<26 {
                // A thumb down the edge of it, quicker and quicker.
                puff.x=0.018+0.018*luck();pageHz=3200+65*Float(n)
                pages.wait=max(0.015,0.056-0.0019*Float(n))*(0.8+0.4*luck())
                if n==25 {pages.wait=0.11}
            } else {
                knock(.box,0.03,1.5,hand)
                puff.x=0.045
            }
        }

        // There was ginger in some of those bottles.
        if foam>0.002 {
            foam-=foam*min(1,on*0.9)
            puff.z=max(puff.z,0.006*foam*(0.3+0.7*luck()))
        }
    }
    private mutating func answer() {
        buzz=0;ringing=0;call=2.7;ajar=false;said=0;murmur=0
        wireHz=235;wireGoal=235
        talk=Run(left:99,wait:0.3)
        knock(.relay,0.02,1.3,hand)
    }
    // Mrs Rafferty, through a carbon microphone and a lot of old wire. It is a
    // voice with no words in it. She has her back to you.
    private mutating func phone(_ on:Float)->Float {
        call-=on
        if call<=0 {
            knock(.relay,0.014,1.3,hand)
            return 0
        }
        puff.y=max(puff.y,0.005)
        if luck()<on*24 {
            let pop=luck()
            puff.y=max(puff.y,0.05*pop*pop)
        }
        if talk.due(on) {
            ajar = !ajar
            if ajar {
                wireTo=Self.vowel(Int(5*luck()))
                // Down like an answer, then up at the end like a question.
                let tune:Float=call<0.8 ? 285:205+28*(call-0.8)
                wireGoal=tune+24*(luck()-0.5)
                said=0.045*(0.6+0.4*luck())
                talk.wait=0.08+0.09*luck()
            } else {
                said=0.005
                talk.wait=luck()<0.25 ? 0.15:0.03+0.04*luck()
            }
        }
        if call<0.3 {said=0}
        wireHz+=(wireGoal-wireHz)*min(1,on*13)
        wireTone+=(wireTo-wireTone)*min(1,on*28)
        murmur+=(said-murmur)*min(1,on*80)
        return murmur
    }
    private static func vowel(_ n:Int)->V2 {
        switch n {
        case 0:return V2(640,1190)
        case 1:return V2(430,2020)
        case 2:return V2(520,1760)
        case 3:return V2(480,980)
        default:return V2(560,1350)
        }
    }

    // The foundry. Everybody in there is busy and nobody is in time.
    private mutating func theWorks(_ on:Float) {
        flame+=(luck()-0.5)*0.05-(flame-1)*min(1,on*2)
        flame=min(max(0.4,flame),1.7)
        flare-=flare*min(1,on*6)
        let heat:V2=byWorks*(0.02*flame+0.03*flare)
        roar.aim(V2(heat.x*(2*luck()-1),heat.y*(2*luck()-1)),4)
        roar.step=(100+45*flame)*pace

        // The big hammer. It drops, and then the steam gets out.
        if blows.due(on) {
            if blows.left==0 {
                // Back in the fire with it.
                blows=Run(left:5+Int(5*luck()),wait:5+5*luck())
            } else {
                knock(.tup,0.036*(0.8+0.3*luck()),1,over(-0.35))
                flare=1;steam=0.11
                blows.wait=0.92+0.1*luck()
            }
        }
        if steam>0 {
            steam-=on
            if steam<=0 {vent=0.024}
        }
        vent-=vent*min(1,on*4.5)

        // Two smiths on one anvil, little hammer and big hammer, until one of
        // them lets his bounce to a stop.
        if smiths.due(on) {
            let n=smiths.left
            if n==0 {
                smiths=Run(left:12+2*Int(6*luck()),wait:1.5+5*luck())
                swing=0.3+0.08*luck()
            } else if n<5 {
                knock(.tap,0.0022*Float(n),1,over(0.3))
                smiths.wait=0.04+0.02*Float(n)
            } else {
                let little=(n&1)==0
                let force:Float=(little ? 0.007:0.013)*(0.75+0.45*luck())
                knock(little ? .tap:.anvil,force,1,over(little ? 0.3:0.42))
                smiths.wait=swing*(0.96+0.08*luck())*(little ? 0.84:1.16)
            }
        }

        // Somebody riveting, on one side or the other.
        if rivets.due(on) {
            if rivets.left==0 {
                rivets=Run(left:12+Int(22*luck()),wait:6+11*luck())
                rivetAt=luck()<0.5 ? -0.8:0.75
            } else {
                knock(.gun,0.007*(0.7+0.5*luck()),1,over(rivetAt))
                rivets.wait=0.043+0.003*luck()
            }
        }
        // Somebody drops a spanner, and somebody puts down a sheet of steel.
        if clatter.due(on) {
            let n=clatter.left
            if n==0 {
                clatter=Run(left:7,wait:9+14*luck())
                bounce=0.23;clatterAt=1.6*luck()-0.8
            } else {
                knock(.iron,0.0024*Float(n),1.72,over(clatterAt))
                clatter.wait=bounce
                bounce*=0.7
            }
        }
        if sheet.due(on) {
            if sheet.left==0 {
                sheet=Run(left:3,wait:13+18*luck())
            } else {
                knock(.plate,sheet.left==2 ? 0.018:0.008,0.9,over(-0.1))
                sheet.wait=0.19
            }
        }

        // And somebody welding, off the mains.
        weldRest-=on
        if weldRest<=0 {
            weld=0.4+1.9*luck()
            weldRest=weld+3+8*luck()
        }
        var hiss:Float=vent
        if weld>0 {
            weld-=on
            mains+=100*on
            mains-=floor(mains)
            hiss+=0.02*(1-mains)*(0.3+0.7*luck())
        }
        // The top end is the first thing to go with distance.
        hiss*=0.3+0.7*works.x
        fizz.ears.to=Self.ears(over(0.12))*hiss
        fizz.step=(weld>0 ? 5300:3500)*pace
    }
    // Somewhere in the foundry, off to one side of the middle of it. The
    // further away you are the closer together they all get.
    private func over(_ side:Float)->V2 {
        let near:Float=works.x
        return V2(near,works.y*(1-0.35*near)+side*(0.3+0.7*near))
    }

    // What everything is made of.
    private static func stuff(_ thing:Thing)->Stuff {
        switch thing {
        // The foundry.
        case .tup:
            return Stuff(V4(43,68,121,206),V4(9,12,19,30),V4(1,0.8,0.45,0.2),0.1)
        case .anvil:
            return Stuff(V4(1187,2563,3940,5480),V4(4.5,6,9,14),V4(0.55,1,0.6,0.35),0.2)
        case .tap:
            return Stuff(V4(1655,3390,4870,6620),V4(7,9,13,18),V4(0.7,1,0.5,0.25),0.18)
        case .plate:
            return Stuff(V4(173,287,451,742),V4(2.2,2.8,3.9,5.5),V4(1,0.9,0.7,0.5),0.3)
        case .gun:
            return Stuff(V4(410,930,1720,2890),V4(45,55,70,95),V4(0.7,1,0.7,0.4),0.5)
        // The table.
        case .joint:
            return Stuff(V4(97,213,418,1130),V4(16,22,30,38),V4(1,0.9,0.5,0.22),0.3)
        case .pawl:
            return Stuff(V4(880,1730,2950,4300),V4(70,85,110,150),V4(0.8,1,0.5,0.3),0.25)
        case .bolt:
            return Stuff(V4(64,151,327,689),V4(9,12,15,20),V4(1,1,0.8,0.45),0.45)
        case .rail:
            return Stuff(V4(1094,1716,2388,3527),V4(3.2,4,5,7),V4(0.5,0.6,0.45,0.3),0)
        case .relay:
            return Stuff(V4(284,655,1480,3100),V4(60,75,95,130),V4(1,0.9,0.6,0.35),0.4)
        case .tin:
            return Stuff(V4(540,1270,2140,3620),V4(38,46,60,80),V4(0.7,1,0.7,0.4),0.3)
        // The van.
        case .panel:
            return Stuff(V4(83,139,226,371),V4(7,9,12,16),V4(1,0.9,0.7,0.5),0.4)
        case .bottle:
            return Stuff(V4(2310,4180,6240,8700),V4(16,22,30,42),V4(1,0.6,0.4,0.2),0.08)
        case .shard:
            return Stuff(V4(3150,5230,7480,10300),V4(26,34,45,60),V4(0.8,1,0.7,0.4),0.35)
        case .box:
            return Stuff(V4(92,176,290,455),V4(40,48,60,80),V4(1,0.8,0.5,0.3),0.5)
        // The shutter.
        case .slat:
            return Stuff(V4(365,824,1533,2710),V4(30,38,52,75),V4(0.8,1,0.6,0.35),0.4)
        case .drum:
            return Stuff(V4(58,117,190,334),V4(6,8,11,17),V4(1,0.8,0.6,0.35),0.25)
        // The bolt, the meter's bell and its works.
        case .iron:
            return Stuff(V4(436,1064,1987,3204),V4(10,13,18,26),V4(1,0.9,0.7,0.4),0.3)
        case .gong:
            return Stuff(V4(1980,4310,6150,8420),V4(3.8,6,9,14),V4(1,0.55,0.3,0.15),0.08)
        case .tock:
            return Stuff(V4(1350,2480,3900,6100),V4(160,190,230,300),V4(0.7,1,0.7,0.5),0.2)
        }
    }
}
