import Foundation
import simd

// The Wrapper, free with chips. Getting hold of one, going through it too
// fast, tearing a bit out, pinning it up, the crossword, and your pocket.
//
// Paper makes a noise when a bit of it that was bent one way decides to be
// bent the other. Most of those are small and a few are not. Nearly all of
// this is made of them, one at a time. The rest is tin, glass, cork and a
// pencil.
//
// It is made sixteen samples at a time and sample() hands them out one by
// one. Nothing allocates or locks, init included. FOLIO.md has the wiring,
// the levels and the checks.
struct Folio {
    struct Field {
        /// How much of all this gets to you, 0...1. Zero fades and sleeps.
        var level:Float=0
        /// 0 in the open, 1 under something: a bus shelter, a chip shop.
        var roof:Float=0

        // A gain 0...1 and a pan -1...1 for each of these. Leave them and they
        // are in front of you.
        /// The paper, and the hands it is in.
        var hands=SIMD2<Float>(1,0)
        /// Where it comes from: the cabinet, the ticket window or the counter.
        var hatch=SIMD2<Float>(1,0)
        /// The board the clippings go on.
        var board=SIMD2<Float>(1,0)

        /// Which page it is open at, from 0. Change it and the pages turn. One
        /// for each turn, whatever it says in the corner.
        var page:Int=0
        /// How many of those there are.
        var pages:Int=8
        /// The letter going in, 0 for A to 25 for Z, and how far across the
        /// crossword it goes, -1...1.
        var letter:Int=0
        var square:Float=0

        /// How wet the paper is, and how much of the pie has got into it.
        var damp:Float=0
        var grease:Float=0
        /// How hard it is raining, and how much wind has got hold of it.
        var rain:Float=0
        var wind:Float=0
        /// How hard things are done, 0...1. Only read when an event arrives.
        var force:Float=0.6

        var events:Int=0
        var id:Int=0
    }

    private typealias V2=SIMD2<Float>
    private typealias V4=SIMD4<Float>
    private typealias V8=SIMD8<Float>
    private typealias V16=SIMD16<Float>
    private typealias V64=SIMD64<Float>
    private typealias Dice=SIMD16<UInt32>
    private typealias Four=SIMD4<UInt32>
    private typealias Strokes=SIMD8<UInt8>

    // MARK: What makes the noise

    private enum Thing:Int32 {
        case flap=1,sheet,box,handle
        case tray,glass,sill,parcel
        case leaf,pad,wood,board,tin,coat
    }

    // Partials in Hz, how fast each dies per second, and how loud each is. The
    // first has to die slowest.
    private struct Stuff {
        let hz:V4,fall:V4,loud:V4
        init(_ hz:V4,_ fall:V4,_ loud:V4) {self.hz=hz;self.fall=fall;self.loud=loud}
    }

    // The first sixteen samples of something ringing, by doubling, the sixteen
    // there would have been before those, and what makes the next lot out of
    // them. late is how many samples in it starts. It is nonsense until then,
    // so cover that up.
    private struct Arc {
        let now:V16,before:V16,c:Float,s:Float,early:Float
        init(_ turns:Float,_ drop:Float,_ late:Float) {
            let angle:Float=2*Float.pi*turns,keep:Float=exp(-drop)
            let c1:Float=keep*cos(angle),s1:Float=keep*sin(angle)
            let c2:Float=c1*c1-s1*s1,s2:Float=2*c1*s1
            let c4:Float=c2*c2-s2*s2,s4:Float=2*c2*s2
            let c8:Float=c4*c4-s4*s4,s8:Float=2*c4*s4
            let back:Float=exp(drop*late)
            let p:Float=back*cos(angle*late)
            let q:Float = -back*sin(angle*late)
            let a1=V2(p,p*c1-q*s1),b1=V2(q,p*s1+q*c1)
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
            early=back
        }
    }

    // One struck thing. It always starts from nothing, so it never clicks.
    private struct Bell {
        var x0=V16.zero,x1=V16.zero,x2=V16.zero,x3=V16.zero
        var w0=V16.zero,w1=V16.zero,w2=V16.zero,w3=V16.zero
        var c=V4.zero,s=V4.zero,ears=V2.zero
        // It is never louder than level, and level says when to stop. The
        // spare ones fill it up to a round number, so a row has no gaps in it.
        var level:Float=0,fade:Float=0,tune:Float=0,who:Int32=0,spare=V2.zero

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
            let turns:V4=stuff.hz*(pitch*dt),drop:V4=stuff.fall*dt
            let a=Arc(turns.x,drop.x,0),b=Arc(turns.y,drop.y,0)
            let d=Arc(turns.z,drop.z,0),e=Arc(turns.w,drop.w,0)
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
        var a=Bell(),b=Bell(),c=Bell(),d=Bell(),e=Bell()
        var f=Bell(),g=Bell(),h=Bell(),i=Bell(),j=Bell()
    }
    // How many of those can ring at once. There isn't room for more than ten.
    private static var atOnce:Int {10}

    // One bit of paper changing its mind, or a grain of salt, or a drop of
    // rain. It is a note that dies at once, with some fibres in it.
    private struct Fleck {
        var x=V16.zero,w=V16.zero
        var ears=V2.zero,c:Float=0,s:Float=0
        var level:Float=0,fade:Float=0,rough:Float=0,spare:Float=0
        // Lots of sixteen samples to wait, and then the odd ones.
        var late:Int32=0,odd:Int32=0
        // The same again. These make it a hundred and ninety-two bytes.
        var pad=V2.zero,more=V4.zero

        mutating func start(_ arc:Arc,_ force:Float,_ ears:V2,_ rough:Float,_ wait:Int) {
            x=arc.now*force;w=arc.before*force
            c=arc.c;s=arc.s
            fade=arc.s.squareRoot()
            // By rights it was louder than that before it started.
            level=force*arc.early
            self.ears=ears;self.rough=rough
            late=Int32(wait>>4);odd=Int32(wait&15)
        }
        @inline(__always) mutating func ring(_ grain:V16,_ l:inout V16,_ r:inout V16) {
            if late>0 {late-=1;return}
            var sound:V16=x+x*grain*rough
            if odd>0 {
                let early=Folio.count .< Float(odd)
                sound.replace(with:0,where:early)
                odd=0
            }
            l+=sound*ears.x
            r+=sound*ears.y
            let next:V16=x*c-w*s
            w=x
            x=next
            level*=fade
        }
    }
    private struct Eight {
        var a=Fleck(),b=Fleck(),c=Fleck(),d=Fleck(),e=Fleck(),f=Fleck(),g=Fleck(),h=Fleck()
    }
    private struct Flurry {var a=Eight(),b=Eight(),c=Eight()}
    private static var inFlight:Int {24}

    // Four brushes, which are all noise through a filter. The first two are
    // the left and right halves of the paper. The third is whatever is being
    // rubbed and the last is whatever is being slid.
    private struct Brush {
        var a=V4.zero,b=V4.zero,g=V4(repeating:0.1),k=V4(repeating:1.5)
        var left=V4.zero,right=V4.zero,leftTo=V4.zero,rightTo=V4.zero
        var dice=Four(0x1b873593,0x9e3779b1,0x5a17c06d,0xe6546b64)
        var on:Bool {
            let now:Float=Folio.four(left+right),next:Float=Folio.four(leftTo+rightTo)
            return now+next>0.00001
        }

        mutating func tune(_ i:Int,_ hz:Float,_ wide:Float,_ dt:Float) {
            let turn:Float=min(max(20,hz)*dt,0.42)
            g[i]=tan(Float.pi*turn)
            k[i]=wide
        }
        mutating func aim(_ i:Int,_ ears:V2) {leftTo[i]=ears.x;rightTo[i]=ears.y}

        @inline(__always) mutating func sweep(_ l:inout V16,_ r:inout V16) {
            let one=V4(repeating:1),quick=V4(0.25,0.25,0.5,0.4)
            let c1:V4=one/(one+g*(g+k))
            let c2:V4=g*c1
            let c3:V4=g*c2
            var nextL:V4=left+(leftTo-left)*quick
            var nextR:V4=right+(rightTo-right)*quick
            // One that has stopped is stopped, and not very nearly stopped.
            let sizeL:V4=nextL*nextL,sizeR:V4=nextR*nextR
            let goneL=sizeL .< 1e-16
            let goneR=sizeR .< 1e-16
            nextL.replace(with:0,where:goneL)
            nextR.replace(with:0,where:goneR)
            let stepL:V4=(nextL-left)*0.0625
            let stepR:V4=(nextR-right)*0.0625
            var p=a,q=b,x=left,y=right,die=dice
            var outL=V16.zero,outR=V16.zero
            for i in 0..<16 {
                die=die &* Four(repeating:1664525) &+ Four(repeating:1013904223)
                let bits:Four=(die &>> Four(repeating:9)) | Four(repeating:0x40000000)
                let white:V4=unsafeBitCast(bits,to:V4.self)-V4(repeating:3)
                let d:V4=white-q
                let v:V4=p*c1+d*c2
                let w:V4=q+p*c2+d*c3
                p=v*2-p
                q=w*2-q
                let sound:V4=v*k
                x+=stepL
                y+=stepR
                outL[i]=Folio.four(sound*x)
                outR[i]=Folio.four(sound*y)
            }
            a=p;b=q;dice=die
            left=nextL;right=nextR
            l+=outL
            r+=outR
        }
    }

    // One small whistle that leans on itself. The harder it leans the more it
    // squeaks.
    private struct Pip {
        var phase:Float=0,step:Float=0.02,level:Float=0,to:Float=0,bite:Float=0
        var on:Bool {level+to>0.00005}
        @inline(__always) mutating func chirp()->V16 {
            let x:V16=Folio.spin(&phase,step)
            let next:Float=level+(to-level)*0.3
            let tone:V16=Folio.wave(x+Folio.wave(x)*bite)
            let sound:V16=tone*Folio.ramp(level,next)
            level=next
            return sound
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

    // A page on its way over. u is how far it has got, v is how fast, and way
    // is 1 for forwards. It bends one way until snap and the other way after.
    private struct Leaf {
        var live=false,popped=false
        var u:Float=0,v:Float=3,way:Float=1,snap:Float=0.5,weight:Float=1
        var age:Float=0,wait:Float=0
    }

    // The pencil: which stroke it is on, how far along it, and how long until
    // it touches the paper again. x is how far across the square it has got.
    private struct Pencil {
        var strokes=Strokes.zero,n=0,writing=false
        var u:Float=0,air:Float=0,haste:Float=1,press:Float=1,x:Float=0
    }

    // Floats held inside the struct, for whatever is over your head. No heap.
    private struct Bay {var a=V64.zero,b=V64.zero,c=V64.zero,d=V64.zero}
    private struct Eaves {var a=Bay(),b=Bay(),c=Bay(),d=Bay()}

    // MARK: Where we have got to

    // What the game says. Each place is a gain and a pan.
    private var level:Float=0,last:Float=0,gate:Float=0,roof:Float=0,hard:Float=0.6
    private var hands=V2(1,0),hatch=V2(1,0),board=V2(1,0)
    private var here=0,pages:Float=8,letter=0,square:Float=0
    private var rain:Float=0,gust:Float=0
    private var seen=0,due=0,asleep=true,fresh=true,away=false

    // What state the paper is in: how limp, how sticky, how crisp it still
    // is, how bright that sounds, and how much it has to say.
    private var limp:Float=0,tack:Float=0,crisp:Float=1,bright:Float=1,chatty:Float=1

    // Sixteen samples for each ear, and which of them is next. Above 64k it
    // runs at half the rate and shift says so.
    private struct Pair {var l=V16.zero,r=V16.zero}
    private var out=Pair(),at=0,wrap=15,shift=0,was=V2.zero
    private var given:Float=0,pace:Float=0,beat=0
    private var seed:UInt32=40_126
    private var dice=Dice(
        lowHalf:SIMD8<UInt32>(0x1b873593,0x9e3779b1,0x5a17c06d,0xe6546b64,
                              0x38b34ae5,0x85ebca6b,0x6f1d9a27,0xc2b2ae3d),
        highHalf:SIMD8<UInt32>(0x27d4eb2f,0xa4093822,0x165667b1,0x7ed55d16,
                               0xfd7046c5,0x4b1f62c9,0xb55a4f09,0x0d2c9f71))
    private var bells=Belfry(),flecks=Flurry(),crackling=false
    private var fuzz:Float=0,fuzzSoak:Float=0.5
    private var brush=Brush(),squeak=Pip(),squeakAt=V2.zero

    // What the brushes have been asked for this time round. hush is the two
    // halves of the paper. rub and slide are how loud, what pitch, how wide
    // and where from.
    private var hush=V2.zero,hushHz:Float=0,rub=V4.zero,slide=V4.zero
    // A slap, and the paper settling down after one.
    private var slap:Float=0,slapHz:Float=900,slapPan:Float=0
    private var rest:Float=0,restAt=V2.zero,restWait:Float=0

    // The pages in the air, newest first. How long since the last one was
    // asked for, how long until the next, and how many are still to go.
    private var leafA=Leaf(),leafB=Leaf(),leafC=Leaf()
    private var owed=0,since:Float=9,gap:Float=0,riffling=false

    // Which hatch it is coming out of, and how far on that has got. The flap
    // comes down more than once, and the glass is loose.
    private var route=0,routeAge:Float=9,drawn:Float=0,creak:Float=0
    private var clatter=Run(),bounce:Float=0,bang:Float=0,pane=Run()

    // The tear: how long it takes, which way it goes and how badly.
    private var tearAge:Float=9,tearLong:Float=0.36,tearFat:Float=0,tearWay:Float=1
    private var tearBad:Float=0,tearBeat:Float=50,tearOff:Float=0,tearWait:Float=0

    // 1 is a pin going in and -1 is one coming out. That one ends up in a tin.
    private var pinning=0,pinAge:Float=0,pinTune:Float=1
    private var pinDrop=Run(),pinHard:Float=0,pinGap:Float=0

    // The crossword, and changing your mind about it.
    private var pen=Pencil(),penSince:Float=9
    private var rubs=0,rubU:Float=0,rubWay:Float=1,crumbs:Float=0,crumbWait:Float=0

    // 1 is folding it up and -1 is shaking it out.
    private var folding=0,foldAge:Float=0,foldWait:Float=0

    // The wind in it.
    private var flapping:Float=0,flapSide:Float=1,gustWait:Float=0

    // Whatever is over your head, and how much of it there is.
    private var eaves=Eaves(),under:Float=0,roofAt=0,roofLeft:Float=0
    private var taps=SIMD4<Int32>(254,340,571,700)
    private var roofDull:Float=0,roofSoak:Float=0.4

    init() {}

    // MARK: In and out

    mutating func set(_ field:Field) {
        let wanted:Float=Self.within(field.level,0,1)
        var bits=0
        if field.id != seen {seen=field.id;bits=field.events&1023}
        if wanted<0.0005 {
            // You can shut it and walk off. It will see itself into your
            // pocket.
            if bits&256 != 0 && !asleep {
                due|=256
                level=last
            } else if folding<=0 && due&256 == 0 {
                level=0
            }
            away=true
            return
        }
        level=wanted;last=wanted
        roof=Self.within(field.roof,0,1)
        hands=Self.spot(field.hands);hatch=Self.spot(field.hatch);board=Self.spot(field.board)
        rain=Self.within(field.rain,0,1);gust=Self.within(field.wind,0,1)
        let damp:Float=Self.within(field.damp,0,1),fat:Float=Self.within(field.grease,0,1)
        limp=max(damp,fat*0.6);tack=min(1,fat*0.7+damp*0.5)
        crisp=1-0.6*limp;bright=1-0.42*limp;chatty=1-0.5*limp
        square=Self.within(field.square,-1,1)
        if bits != 0 {
            hard=Self.within(field.force,0,1)
            letter=field.letter
        }
        pages=Float(min(max(1,field.pages),400))
        let page=min(max(-9999,field.page),9999)
        if asleep || away || bits&(1|2|4|256|512) != 0 {
            // It has only just turned up, or it is on its way out, so it is
            // open wherever they say it is.
            here=page;owed=0
        } else if page != here {
            owed=min(max(-7,owed+page-here),7)
            here=page
        }
        away=false
        if asleep {asleep=false;fresh=true;at=0;beat=0}
        due|=bits
    }

    /// Left and right.
    @inline(__always) mutating func sample(_ dt:Float,_ noise:Float,_ mid:Float)->SIMD2<Float> {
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
        let dt:Float=min(max(0.000005,rate),0.000125)
        if dt != given {fit(dt)}
        if beat==0 {
            steer(pace*64)
            if asleep {return}
        }
        beat=(beat+1)&3
        var l=V16.zero,r=V16.zero
        if crackling {
            let grain:V16=fibres()
            var alive=false
            withUnsafeMutableBytes(of:&flecks) {(raw:UnsafeMutableRawBufferPointer)->Void in
                let fleck=raw.bindMemory(to:Fleck.self)
                for i in 0..<Self.inFlight where fleck[i].level>0.00004 {
                    fleck[i].ring(grain,&l,&r)
                    alive=true
                }
            }
            crackling=alive
        }
        withUnsafeMutableBytes(of:&bells) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let bell=raw.bindMemory(to:Bell.self)
            for i in 0..<Self.atOnce where bell[i].level>0.00004 {bell[i].ring(&l,&r)}
        }
        if brush.on {brush.sweep(&l,&r)}
        if squeak.on {
            let sound:V16=squeak.chirp()
            let by:V2=Self.ears(squeakAt)
            l+=sound*by.x
            r+=sound*by.y
        }
        if under>0 || roofLeft>0 {
            let feed:V16=(l+r)*(0.5*under)
            reflect(feed,&l,&r)
        }
        let next:Float=gate+(level-gate)*min(1,pace*16*14)
        let swell:V16=Self.ramp(gate*Self.volume,next*Self.volume)
        gate=next
        out.l=Self.soft(l*swell)
        out.r=Self.soft(r*swell)
    }

    // Turns the whole lot up or down.
    private static var volume:Float {1}

    // Whatever is over your head, twice for each ear. It is not very far up.
    private mutating func reflect(_ feed:V16,_ l:inout V16,_ r:inout V16) {
        if Self.total(feed*feed)>0.0000000001 {roofLeft=0.3}
        if roofLeft<=0 {return}
        let spot=roofAt,far=taps,soak=roofSoak
        var left=V16.zero,right=V16.zero,dark=roofDull
        withUnsafeMutableBytes(of:&eaves) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let cell=raw.bindMemory(to:Float.self)
            for i in 0..<16 {
                let n=spot+i
                let a:Float=cell[(n-Int(far.x))&1023],b:Float=cell[(n-Int(far.y))&1023]
                let c:Float=cell[(n-Int(far.z))&1023],d:Float=cell[(n-Int(far.w))&1023]
                left[i]=a*0.3+c*0.18
                right[i]=b*0.28+d*0.19
                dark+=(feed[i]-dark)*soak
                let x:Float=dark+(c-d)*0.17
                cell[n&1023]=abs(x)<0.000000001 ? 0:x
            }
        }
        roofDull=abs(dark)<0.000000001 ? 0:dark
        roofAt=(spot+16)&1023
        l+=left
        r+=right
    }

    // MARK: What happens when

    // Everything slower than a waveform, once every 64 samples.
    @inline(never) private mutating func steer(_ on:Float) {
        if level==0 && gate<0.0002 {forget();return}
        if fresh {gate=level;under=roof}
        under+=(roof-under)*min(1,on*12)
        if abs(roof-under)<0.0005 {under=roof}
        roofLeft=max(0,roofLeft-on)
        // Nobody is rubbing or sliding anything until they say so.
        hush=V2.zero;hushHz=0;rub=V4.zero;slide=V4.zero
        squeak.to=0
        if due != 0 {
            let bits=due
            due=0
            fire(bits)
        }
        theHatch(on)
        theLeaves(on)
        theTear(on)
        thePin(on)
        thePencil(on)
        theRubber(on)
        theFold(on)
        theWeather(on)
        settle(on)
        fresh=false
    }

    private mutating func fire(_ bits:Int) {
        if bits&256 != 0 {
            still()
            folding=1;foldAge=0
            return
        }
        if bits&(1|2|4|512) != 0 {still()}
        if bits&7 != 0 {
            route=bits&1 != 0 ? 1:(bits&2 != 0 ? 2:3)
            routeAge=0
        }
        if bits&512 != 0 {folding = -1;foldAge=0}
        if bits&8 != 0 {rip(0.36,0)}
        if bits&48 != 0 {
            pinning=bits&16 != 0 ? 1:-1
            // If it is still being torn out, wait for that.
            pinAge=bits&8 != 0 ? -tearLong-0.09:0
            // No two bits of the board sound the same.
            pinTune=0.9+0.24*luck()
        }
        if bits&64 != 0 {write()}
        if bits&128 != 0 {
            if rubs==0 {rubU=0}
            rubs=rubs>0 ? min(6,rubs+3):5
            crumbs=0;pen.writing=false
        }
    }
    // Everything else stops what it is doing.
    private mutating func still() {
        // Except the flap, which still has to come down.
        if route==1 && routeAge<0.66 {routeAge=max(routeAge,0.6)} else {route=0}
        leafA.live=false;leafB.live=false;leafC.live=false
        owed=0;gap=0;riffling=false
        tearAge=9;pinning=0
        pen.writing=false;rubs=0;crumbs=0
        folding=0
    }

    // MARK: The pages

    private mutating func theLeaves(_ on:Float) {
        since=min(since+on,9)
        gap=max(0,gap-on)
        if owed != 0 && gap==0 {turn()}
        leafA=fly(leafA,on)
        leafB=fly(leafB,on)
        leafC=fly(leafC,on)
    }

    // Somebody wants another page.
    private mutating func turn() {
        let way:Float=owed>0 ? 1:-1
        owed-=owed>0 ? 1:-1
        let more=owed != 0
        // How much of a hurry they are in, 0 to 1. The last of a lot of them
        // is put down properly.
        var rush:Float=1-min(1,max(0,since-0.09)*2.9)
        if more {rush=1} else if riffling {rush=0.6}
        let brisk:Float=exp(-1.291*rush)
        let long:Float=0.4*brisk*(0.92+0.16*luck())
        since=0
        gap=more ? 0.026+0.012*luck():0
        riffling=more
        if leafA.live && leafA.way != way {
            // It has not come down yet, so it is the same one going back.
            leafA.way=way;leafA.u=1-leafA.u
            leafA.v=max(leafA.v,1.144/long)
            leafA.popped=false;leafA.snap=leafA.u+0.35*(1-leafA.u)
            knock(.leaf,0.018,1.35,hands,0.4)
            for _ in 0..<4 {crackle(0.065,2400,hands,0.008*luck())}
            return
        }
        // Whatever is still up there had better come down. They go over in a
        // bunch, so there is less air in each of them.
        leafC=leafB;leafB=leafA
        leafB.v=max(leafB.v,11);leafC.v=max(leafC.v,24)
        leafB.weight*=0.75;leafC.weight*=0.75
        leafA=Leaf()
        leafA.live=true;leafA.way=way;leafA.v=1.144/long
        leafA.snap=0.4+0.22*luck();leafA.weight=1-0.5*rush
        // A finger along the edge of it first, or a thumb if it is your left
        // hand.
        let edge=V2(hands.x,hands.y+0.58*way)
        let skin:Float=bright*(way>0 ? 1:0.8)
        for i in 0..<6 {
            let when:Float=Float(i)*0.0026*(0.6+0.8*luck())
            let size:Float=0.017*(0.3+0.7*luck())*crisp
            spark(size,(3100+2600*luck())*skin,3,2,edge,when)
        }
    }

    private mutating func fly(_ old:Leaf,_ on:Float)->Leaf {
        if !old.live {return old}
        var leaf=old
        let speed:Float=leaf.v*(0.5+0.9*leaf.u)
        let u:Float=min(1,leaf.u+speed*on)
        leaf.u=u
        leaf.age+=on
        // One on its own goes at about 1, and a flick goes at 3 or 4. After
        // that it gets no louder, or a lot of them at once would be all hiss.
        let q:Float=speed*0.37
        let fast:Float=min(q,3)
        let quick:Float=pow(fast,0.65)
        let pan:Float=leaf.way*(0.56-1.12*u)
        let from=V2(hands.x,hands.y+pan)
        let arch:Float=sin(Float.pi*u)
        // Going back is the other hand, and that one is not as neat.
        let hand:Float=leaf.way>0 ? 1:0.88
        let air:Float=0.055*quick*leaf.weight*(0.4+0.6*arch)
        swish(air*(0.7+0.6*luck()),(1250+750*fast)*hand,pan)
        // It has most to say when it is most bent, and again as it goes flat.
        let bend:Float=Self.ease(0,0.25,u)*(1-Self.ease(0.4,0.75,u))
        let flat:Float=Self.ease(0.8,0.97,u)
        let rate:Float=230*quick*(0.35+1.3*bend+0.9*flat)
        let size:Float=0.06*quick.squareRoot()*(0.6+0.4*leaf.weight)
        leaf.wait=scatter(leaf.wait,rate,on,size,2700*hand,from,0.3)
        if tack>0.05 && leaf.age<0.08 {
            // It has stuck to the one underneath.
            rubbing(0.08*tack*(0.3+1.4*luck()),620+900*u,1.1,from)
        }
        if !leaf.popped && u>leaf.snap {
            // Bent one way, and then bent the other.
            leaf.popped=true
            knock(.leaf,0.02*min(2,q)*leaf.weight,1.3,from,0.4)
            for _ in 0..<4 {
                let near=V2(from.x,from.y+0.3*(luck()-0.5))
                crackle(0.06,2100,near,0.012*luck())
            }
        }
        if u>=1 {
            leaf.live=false
            landed(leaf,q,from)
        }
        return leaf
    }

    // Down it comes on top of the others, however many that is. A thin pile is
    // tight and a thick one is soft, so you can hear how far through you are.
    private mutating func landed(_ leaf:Leaf,_ q:Float,_ from:V2) {
        let done:Float=min(1,max(0,Float(here)/pages))
        let pile:Float=leaf.way>0 ? done:1-done
        let body:Float=(0.35+0.65*leaf.weight)*(1+0.25*limp)
        let force:Float=(0.5+0.32*min(q,2))*body
        let tune:Float=(1.2-0.32*pile+0.06*luck())*(1-0.16*limp)
        knock(.leaf,0.045*force,tune,from,0.4)
        swat(0.08*force,1250-450*pile,from.y-hands.y)
        stir(0.9*leaf.weight,from)
    }

    // MARK: Getting hold of one

    private mutating func theHatch(_ on:Float) {
        if clatter.due(on) {
            // Down it comes, and then down it comes again.
            knock(.box,0.05*bang*bang,1,hatch,0.3)
            knock(.flap,0.034*bang,1,hatch,0.5)
            knock(.sheet,0.021*bang,1,hatch,0.8)
            for _ in 0..<2 {spark(0.02*bang,2600+2600*luck(),9,1,hatch,0.004*luck())}
            bang*=0.56;bounce*=0.64
            clatter.wait=bounce
        }
        if pane.due(on) {
            // The glass is only held in by the paint.
            knock(.glass,0.006+0.009*luck(),1,hatch,0.7)
            pane.wait=0.016+0.022*luck()
        }
        if route==0 {return}
        let before=routeAge,now=before+on
        routeAge=now
        switch route {
        case 1:cabinet(before,now,on)
        case 2:window(before,now,on)
        default:chips(before,now,on)
        }
    }

    // A steel box on a pole. Up with the flap, out with a paper, let go.
    private mutating func cabinet(_ before:Float,_ now:Float,_ on:Float) {
        if Self.hit(0,before,now) {
            knock(.handle,0.02,1,hatch,0.4)
            spark(0.02,1900,8,1.2,hatch,0.002)
        }
        if now<0.205 {
            // The hinge has been out in all weathers.
            let pull:Float=Self.ease(0.01,0.06,now)*(1-Self.ease(0.165,0.205,now))
            creak+=(luck()-0.5)*0.5-creak*min(1,on*40)
            squeakAt=hatch
            squeak.step=max(120,440+1800*now+300*creak)*pace
            squeak.bite=0.26
            squeak.to=0.012*pull*(0.3+1.4*luck())
            if luck()<70*pull*on {
                spark(0.012,1700+2100*luck(),12,0.8,hatch,on*luck())
            }
        }
        if Self.hit(0.2,before,now) {
            // That is as far as it goes.
            knock(.flap,0.013,1.05,hatch,0.4)
            knock(.sheet,0.009,1.05,hatch,0.6)
        }
        if now>0.24 && now<0.5 {
            // Out from under the others and over the lip.
            let u:Float=(now-0.24)/0.26
            let v:Float=Self.ease(0,0.3,u)*(1-Self.ease(0.85,1,u))*(0.6+0.6*u)
            let from:V2=hatch+(hands-hatch)*u
            sliding(0.085*v*(0.5+luck()),1200+1500*u,1.4,from)
            drawn=scatter(drawn,300*v,on,0.05,2500,from,0.25)
        }
        if Self.hit(0.5,before,now) {flick(0.9,hands)}
        if Self.hit(0.66,before,now) {
            // And let go of it.
            bang=0.35+0.7*hard
            bounce=0.133
            clatter=Run(left:8,wait:0)
            route=0
        }
    }

    // Into the tray, under the glass, and it springs open on your side.
    private mutating func window(_ before:Float,_ now:Float,_ on:Float) {
        if Self.hit(0,before,now) {
            knock(.tray,0.028,1,hatch,0.4)
            knock(.leaf,0.014,1.15,hatch,0.4)
            for _ in 0..<3 {crackle(0.055,2200,hatch,0.01*luck())}
            pane=Run(left:9,wait:0.045)
        }
        if now>0.03 && now<0.28 {
            let u:Float=(now-0.03)/0.25
            let v:Float=Self.ease(0,0.2,u)*(1-Self.ease(0.88,1,u))*(0.45+0.75*u)
            let from:V2=hatch+(hands-hatch)*(0.7*u)
            sliding(0.08*v*(0.6+0.8*luck()),900+2300*u,1.3,from)
            drawn=scatter(drawn,170*v,on,0.045,2600,from,0.2)
        }
        if Self.hit(0.28,before,now) {
            knock(.glass,0.013,1,hatch,0.5)
            flick(1.1,hands)
        }
        if Self.hit(0.42,before,now) || Self.hit(0.5,before,now) {
            // Next, please.
            knock(.sill,0.018,1.1,hatch,0.4)
        }
        if now>0.52 {route=0}
    }

    // Hot, heavy and wrapped twice. You only want the outside.
    private mutating func chips(_ before:Float,_ now:Float,_ on:Float) {
        if Self.hit(0,before,now) {
            knock(.parcel,0.03+0.035*hard,1,hatch,0.2)
            knock(.sill,0.012,0.8,hatch,0.4)
        }
        if now<0.3 {
            sliding(0.06*exp(-55*now),380,1.1,hatch)
            drawn=scatter(drawn,420*exp(-13*now),on,0.055,1500,hatch,0.35)
        }
        salt(now-0.15,on)
        salt(now-0.27,on)
        if Self.hit(0.42,before,now) {
            rip(0.34,0.35)
            route=0
        }
    }
    // Shk, and then down it comes on the paper.
    private mutating func salt(_ t:Float,_ on:Float) {
        if t<0 || t>0.1 {return}
        let shake:Float=Self.ease(0,0.008,t)*(1-Self.ease(0.03,0.05,t))
        sliding(0.045*shake,4800,0.9,hatch)
        let fall:Float=Self.ease(0.01,0.03,t)*(1-Self.ease(0.05,0.1,t))
        for _ in 0..<2 {
            if luck()>0.85*fall {continue}
            let size:Float=0.011*(0.3+0.7*luck())
            let from=V2(hatch.x,hatch.y+0.4*(luck()-0.5))
            spark(size,5200+3600*luck(),3,1,from,on*luck())
        }
    }

    // MARK: Taking bits out of it

    // Riiip. Newsprint goes easily one way and badly the other.
    private mutating func rip(_ long:Float,_ fat:Float) {
        tearLong=long*(0.9+0.25*luck())
        tearAge=0;tearFat=fat
        tearWay=luck()<0.5 ? -1:1
        tearBad=luck()
        tearBeat=40+22*luck();tearOff=6.28*luck()
    }
    private mutating func theTear(_ on:Float) {
        if tearAge>=tearLong {return}
        let before=tearAge,now=before+on
        tearAge=now
        let u:Float=min(1,now/tearLong)
        let from=V2(hands.x,hands.y+tearWay*(0.34*u-0.14))
        if before==0 {
            // Starting it is the hard part.
            spark(0.045,1500,5,2,from,0)
            spark(0.03,3300,4,2,from,0.003)
        }
        let jerk:Float=1+(0.2+0.3*tearBad)*sin(tearBeat*now+tearOff)
        let pull:Float=Self.ease(0,0.16,u)*(1-Self.ease(0.93,1,u))
        let v:Float=pull*(0.4+0.8*u)*jerk
        let soft:Float=1-0.45*max(limp,tearFat)
        let loud:Float=0.075*v*soft*(0.5+luck())
        rubbing(loud,(1200+2200*v)*soft,1.2,from)
        let size:Float=0.045+0.02*tearBad
        tearWait=scatter(tearWait,240+1500*v,on,size,3000*soft,from,0.1)
        if u>=1 {
            // The last thread, and then there is a loose bit.
            tearAge=9
            spark(0.04,1700,5,2,from,0)
            flick(0.8,from)
        }
    }

    // MARK: The board

    private mutating func thePin(_ on:Float) {
        if pinDrop.due(on) {
            // The spare ones live in a tobacco tin.
            let tin=V2(hands.x,hands.y+0.3)
            knock(.tin,0.016*pinHard,1,tin,1)
            spark(0.012*pinHard,4900,10,0.6,tin,0)
            pinHard*=0.58
            pinDrop.wait=pinGap;pinGap*=0.6
        }
        if pinning==0 {return}
        let before=pinAge,now=before+on
        pinAge=now
        if now<=0 {return}
        if pinning>0 {pushing(before,now,on)} else {pulling(before,now,on)}
    }

    // Through the paper, into the cork, and home with your thumb.
    private mutating func pushing(_ before:Float,_ now:Float,_ on:Float) {
        if Self.hit(0,before,now) {
            for i in 0..<3 {crackle(0.04,3300,board,0.004*Float(i)*luck())}
        }
        if Self.hit(0.012,before,now) {
            spark(0.04,4700+900*luck(),9,0.6,board,0)
            spark(0.026,2300,6,1.5,board,0)
        }
        if now>0.014 && now<0.06 {
            let u:Float=(now-0.014)/0.046
            let v:Float=(1-0.4*u)*(0.4+1.2*luck())
            rubbing(0.07*v,980-380*u,1,board)
            if luck()<230*on {
                let hz:Float=(900-250*u)*(0.8+0.4*luck())
                spark(0.016,hz,4,1.5,board,on*luck())
            }
        }
        if Self.hit(0.06,before,now) {
            let force:Float=0.6+0.65*hard
            knock(.board,0.05*force,pinTune,board)
            spark(0.02*force,1250,4,1.5,board,0)
            stir(0.5,board)
            pinning=0
        }
    }
    // Cork does not like to let go.
    private mutating func pulling(_ before:Float,_ now:Float,_ on:Float) {
        if now<0.05 {
            let u:Float=now*20
            squeakAt=board
            squeak.step=(780+900*u*u)*pinTune*pace
            squeak.bite=0.14
            squeak.to=0.009*Self.ease(0,0.3,u)*(0.4+1.2*luck())
            rubbing(0.04*u*(0.4+1.2*luck()),900+700*u,1,board)
        }
        if Self.hit(0.05,before,now) {
            knock(.board,0.02,1.4*pinTune,board)
            spark(0.045,620,4,0.5,board,0)
            spark(0.02,1900,4,2,board,0)
            pinDrop=Run(left:4,wait:0.14)
            pinHard=1;pinGap=0.055
        }
        if now>0.06 && now<0.2 {
            // And the paper comes away in your hand.
            let u:Float=(now-0.06)/0.14
            let v:Float=sin(Float.pi*u)
            let from:V2=board+(hands-board)*u
            sliding(0.04*v*(0.6+0.8*luck()),1500+500*u,1.5,from)
            drawn=scatter(drawn,190*v,on,0.045,2600,from,0.25)
        }
        if now>=0.2 {
            stir(0.5,hands)
            pinning=0
        }
    }

    // MARK: The crossword

    // Straight in, whatever it was in the middle of. It goes as fast as it has
    // to if it is going to keep up with you.
    private mutating func write() {
        let which=letter>=0 && letter<26 ? letter:Int(25.9*luck())
        let strokes=Self.strokes(which)
        var long:Float=0
        for i in 0..<8 where strokes[i] != 0 {
            let s=Int(strokes[i])
            long+=Self.time(s)
            if i>0 && s&64 != 0 {long+=0.045}
        }
        let lately:Float=max(0.02,penSince)
        penSince=0
        pen=Pencil()
        pen.strokes=strokes;pen.writing=true
        if lately<0.7 {pen.haste=min(max(1,1.18*long/lately),3.6)}
        pen.press=(0.75+0.4*hard)*(0.9+0.2*luck())
        rubs=0;rubU=0;crumbs=0
        tap()
    }
    private func penAt()->V2 {V2(hands.x,hands.y+0.3*square+pen.x)}
    // The point goes down on the paper, and the paper is on your knee.
    private mutating func tap() {
        let from=penAt()
        let force:Float=pen.press*(0.7+0.5*luck())
        // You never hold it in quite the same place.
        let grip=Int(4*luck())
        let tune:Float=0.94+0.04*Float(grip)
        spark(0.022*force,(2900+900*luck())*bright,5,0.8,from,0)
        knock(.wood,0.007*force,tune,from,0.5)
        knock(.pad,0.018*force,1,from)
    }
    private mutating func thePencil(_ on:Float) {
        penSince=min(penSince+on,9)
        if !pen.writing {return}
        if pen.air>0 {
            pen.air-=on
            if pen.air>0 {return}
            tap()
        }
        let s=Int(pen.strokes[pen.n]),way=s&7
        let before=pen.u
        let u:Float=min(1,before+on*pen.haste/Self.time(s))
        pen.u=u
        // It slows right down for a corner, and not so much for a bend.
        let arch:Float=max(0.001,sin(Float.pi*u))
        var v:Float=0.62+0.38*arch
        if s&128 == 0 {v=pow(arch,0.6)}
        // Down the page is hard work and up it is not.
        var push:Float=0.95
        if way>4 {push=0.72} else if way>0 && way<4 {push=1.15}
        let lead:Float=push*pen.press*crisp*(0.35+1.3*luck())
        let quick:Float=v*pen.haste.squareRoot()
        let from=penAt()
        rubbing(0.045*v*lead,(900+2600*quick)*bright,1.1,from)
        if luck()<120*v*on {
            // There are still bits of wood in newsprint.
            spark(0.009,(3500+3000*luck())*bright,3,2.2,from,on*luck())
        }
        let long=Float((s>>3)&7),across:Float=cos(0.785398*Float(way))
        pen.x+=0.013*long*across*(u-before)
        if u<1 {return}
        pen.u=0;pen.n+=1
        if pen.n>7 || pen.strokes[pen.n]==0 {
            pen.writing=false
            return
        }
        if pen.strokes[pen.n]&64 != 0 {
            pen.air=0.045/pen.haste
            pen.x*=0.3
        }
    }

    // How each letter is written, a stroke at a time. The last figure is which
    // way it goes, clockwise in eighths from 0, which is to the right. The
    // middle one is how far. The first is 1 if the pencil comes off the paper
    // before it, 2 if it bends and 3 if it does both.
    private static func strokes(_ letter:Int)->Strokes {
        switch letter {
        case 0:return line(0o143,0o141,0o120)
        case 1:return line(0o142,0o321,0o223,0o221,0o223)
        case 2:return line(0o324,0o232,0o220)
        case 3:return line(0o142,0o321,0o222,0o223)
        case 4:return line(0o142,0o130,0o120,0o130)
        case 5:return line(0o142,0o130,0o120)
        case 6:return line(0o324,0o232,0o220,0o016,0o014)
        case 7:return line(0o142,0o142,0o130)
        case 8:return line(0o142)
        case 9:return line(0o132,0o224)
        case 10:return line(0o142,0o133,0o031)
        case 11:return line(0o142,0o030)
        case 12:return line(0o146,0o031,0o037,0o042)
        case 13:return line(0o146,0o041,0o046)
        case 14:return line(0o323,0o221,0o227,0o225)
        case 15:return line(0o142,0o321,0o223)
        case 16:return line(0o323,0o221,0o227,0o225,0o121)
        case 17:return line(0o142,0o321,0o223,0o031)
        case 18:return line(0o324,0o221,0o223)
        case 19:return line(0o140,0o142)
        case 20:return line(0o332,0o220,0o236)
        case 21:return line(0o141,0o047)
        case 22:return line(0o141,0o037,0o031,0o047)
        case 23:return line(0o141,0o143)
        case 24:return line(0o121,0o143)
        default:return line(0o130,0o043,0o030)
        }
    }
    private static func line(_ a:UInt8,_ b:UInt8=0,_ c:UInt8=0,_ d:UInt8=0,_ e:UInt8=0)->Strokes {
        Strokes(a,b,c,d,e,0,0,0)
    }
    // How long one of those takes, in seconds.
    private static func time(_ s:Int)->Float {
        let t:Float=0.030+0.022*Float((s>>3)&7)
        return s&128 != 0 ? t*1.15:t
    }

    private mutating func theRubber(_ on:Float) {
        if rubs>0 {
            let u:Float=min(1,rubU+on*17)
            rubU=u
            let v:Float=sin(Float.pi*u)
            let from=V2(hands.x,hands.y+0.3*square+rubWay*0.07*(u-0.5))
            rubbing(0.08*v*(0.55+0.9*luck()),(460+620*v)*(1-0.2*limp),0.9,from)
            squeakAt=from
            squeak.step=(330+130*v)*pace
            squeak.bite=0.2
            squeak.to=0.0035*v*luck()
            if u>=1 {
                // And back the other way.
                rubU=0;rubs-=1
                rubWay = -rubWay
                knock(.pad,0.02,0.9,from,0.5)
                if rubs==0 {crumbs=0.12}
            }
            return
        }
        if crumbs>0 {
            // Off they go, with the side of your hand.
            crumbs=max(0,crumbs-on)
            let u:Float=1-crumbs/0.12
            let pan:Float=0.3*square+0.5*u
            swish(0.05*sin(Float.pi*u)*(0.6+0.8*luck()),3300,pan)
            crumbWait=scatter(crumbWait,130,on,0.014,3800,V2(hands.x,hands.y+pan),0.2)
        }
    }

    // MARK: Your pocket

    private mutating func theFold(_ on:Float) {
        if folding==0 {return}
        let before=foldAge,now=before+on
        foldAge=now
        if folding>0 {stowing(before,now,on)} else {opening(before,now,on)}
    }

    private mutating func stowing(_ before:Float,_ now:Float,_ on:Float) {
        let pocket=V2(hands.x,hands.y+0.3)
        if now<0.16 {
            let u:Float=now/0.16
            waft(u,0.07,1700,340,0.5-0.7*u,on)
        }
        if Self.hit(0.16,before,now) {
            // In half.
            knock(.leaf,0.04,1,V2(hands.x,hands.y-0.2),0.3)
            swat(0.05,950,-0.2)
        }
        if now>0.19 && now<0.31 {
            let u:Float=(now-0.19)/0.12
            waft(u,0.055,1250,240,0.4*u-0.3,on)
        }
        if Self.hit(0.31,before,now) {
            // And in half again. It is getting thick.
            knock(.leaf,0.036,0.8,hands,0.3)
            swat(0.045,650,0.1)
        }
        if now>0.33 && now<0.46 {
            // Your thumb down the fold.
            let u:Float=(now-0.33)/0.13
            let v:Float=Self.ease(0,0.2,u)*(1-Self.ease(0.8,1,u))
            let from=V2(hands.x,hands.y-0.25+0.5*u)
            rubbing(0.085*v*(0.5+luck()),(1500+2500*u)*bright,0.8,from)
            foldWait=scatter(foldWait,260*v,on,0.026,3800,from,0.1)
        }
        if now>0.5 && now<0.66 {
            let u:Float=(now-0.5)/0.16
            let v:Float=sin(Float.pi*u)
            sliding(0.09*v*(0.6+0.8*luck()),820-330*u,1.1,pocket)
            foldWait=scatter(foldWait,70*v,on,0.032,1500,pocket,0.1)
        }
        if Self.hit(0.7,before,now) {knock(.coat,0.045,1,pocket)}
        if now>0.7 && now<0.715 {sliding(0.04,420,1.2,pocket)}
        if now>0.76 {
            folding=0
            if away {level=0}
        }
    }

    private mutating func opening(_ before:Float,_ now:Float,_ on:Float) {
        if now<0.14 {
            let u:Float=now/0.14
            let v:Float=sin(Float.pi*u)
            let from=V2(hands.x,hands.y+0.3*(1-u))
            sliding(0.08*v*(0.6+0.8*luck()),500+420*u,1.1,from)
            foldWait=scatter(foldWait,70*v,on,0.03,1600,from,0.1)
        }
        if now>0.15 && now<0.3 {
            let u:Float=(now-0.15)/0.15
            waft(u,0.07,1500+400*u,330,0.3-0.5*u,on)
        }
        if Self.hit(0.3,before,now) {knock(.leaf,0.02,1.1,hands,0.3)}
        if Self.hit(0.36,before,now) {crack(1)}
        if Self.hit(0.47,before,now) {
            crack(0.45)
            folding=0
        }
    }
    // The noise that says whoever is behind it does not want to talk.
    private mutating func crack(_ force:Float) {
        knock(.leaf,0.055*force,1.35,hands,0.2)
        for _ in 0..<9 {
            let near=V2(hands.x,hands.y+1.2*(luck()-0.5))
            crackle(0.065*force,2300,near,0.016*luck())
        }
        swat(0.1*force,1500,0)
        stir(force,hands)
    }
    // Half of it going over. u is how far and pan is where that has got to.
    private mutating func waft(_ u:Float,_ loud:Float,_ hz:Float,_ rate:Float,_ pan:Float,_ on:Float) {
        let v:Float=sin(Float.pi*min(max(0,u),1))
        swish(loud*v*(0.7+0.6*luck()),hz,pan)
        let from=V2(hands.x,hands.y+pan)
        foldWait=scatter(foldWait,rate*(0.25+0.75*v),on,0.055,2500,from,0.35)
    }

    // MARK: The weather

    private mutating func theWeather(_ on:Float) {
        if rain>0 {
            // A page held open is a drum, and not a very good one. If you are
            // under something you only get what comes off the edge of it.
            let often:Float=36*rain*rain.squareRoot()*(1-0.95*under)
            if luck()<often*on {
                let size:Float=0.25+0.75*luck()*luck(),when:Float=on*luck()
                let from=V2(hands.x,hands.y+1.3*(luck()-0.5))
                let drum:Float=(210+260*luck())*(1-0.3*limp)
                spark(0.034*size,drum,2.8,0.2,from,when)
                spark(0.018*size,(1500+2400*luck())*bright,2.2,2.2,from,when)
            }
            if luck()<0.4*rain*under*on {
                let from=V2(hands.x,hands.y+0.9*(luck()-0.5))
                knock(.leaf,0.014,1.4+0.2*luck(),from,0.6)
                spark(0.03,290,3.2,0.3,from,0)
                spark(0.02,1900*bright,2.4,2.2,from,0)
            }
        }
        if gust>0.01 {
            flapping+=on*(2.2+3.6*gust)*(0.7+0.6*luck())
            if flapping>=1 {
                flapping-=1
                flapSide = -flapSide
                let from=V2(hands.x,hands.y+0.5*flapSide)
                knock(.leaf,0.012*gust*(0.5+luck()),1.15+0.25*luck(),from,0.5)
                stir(0.5*gust,from)
            }
            let lift:Float=sin(Float.pi*flapping)
            swish(0.04*gust*lift*(0.6+0.8*luck()),1000+500*gust,0.5*flapSide)
            let from=V2(hands.x,hands.y+0.5*flapSide)
            gustWait=scatter(gustWait,70*gust*lift,on,0.03,2400,from,0.4)
        }
    }

    // MARK: Things paper does

    // One crackle. Most of them are small and a few are not, and the big ones
    // are lower because they are bigger bits of paper. size is as big as it
    // can be and hardly any of them are.
    private mutating func crackle(_ size:Float,_ hz:Float,_ from:V2,_ when:Float) {
        let odds:Float=1-0.909*luck()
        let big:Float=0.05*pow(odds,-1.25)
        let lower:Float=pow(9*big,-0.2)
        let off:Float=luck()+luck()-1
        let stray:Float=exp(0.9*off)
        let ring:Float=3.4+3.2*luck()
        spark(size*big*crisp,hz*bright*lower*stray,ring,2.2,from,when)
    }
    // So many crackles a second, whenever they feel like it. Hand it back the
    // number it gave you last time.
    private mutating func scatter(_ wait:Float,_ rate:Float,_ on:Float,_ size:Float,
                                  _ hz:Float,_ from:V2,_ wide:Float)->Float {
        let dose:Float=rate*chatty*on
        if dose<=0 {return wait}
        var next=wait,n=0
        while next<dose && n<6 {
            let pan:Float=from.y+wide*(luck()+luck()-1)
            crackle(size,hz,V2(from.x,pan),on*next/dose)
            next-=log(luck()+0.0001)
            n+=1
        }
        return max(0,next-dose)
    }
    // The air a sheet moves, and where it is moving it. Pan is across the
    // paper and not across the world.
    private mutating func swish(_ loud:Float,_ hz:Float,_ pan:Float) {
        let p:Float=min(max(-1,pan),1)
        hush+=V2(1-p,1+p)*(0.5*loud)
        hushHz+=loud*hz
    }
    private mutating func swat(_ loud:Float,_ hz:Float,_ pan:Float) {
        if loud>slap {slap=loud;slapHz=hz;slapPan=pan}
    }
    private mutating func stir(_ much:Float,_ from:V2) {
        if much>rest {rest=much;restAt=from}
    }
    // A loose sheet, saying so.
    private mutating func flick(_ force:Float,_ from:V2) {
        knock(.leaf,0.03*force,1.15+0.15*luck(),from,0.4)
        for _ in 0..<5 {
            let near=V2(from.x,from.y+0.5*(luck()-0.5))
            crackle(0.06*force,2300,near,0.014*luck())
        }
        swat(0.06*force,1300,from.y-hands.y)
        stir(0.7*force,from)
    }
    // The last two brushes only do one thing at a time, so the loudest gets it.
    private mutating func rubbing(_ loud:Float,_ hz:Float,_ wide:Float,_ from:V2) {
        let much:Float=loud*from.x
        if much>rub.x {rub=V4(much,hz,wide,from.y)}
    }
    private mutating func sliding(_ loud:Float,_ hz:Float,_ wide:Float,_ from:V2) {
        let much:Float=loud*from.x
        if much>slide.x {slide=V4(much,hz,wide,from.y)}
    }

    private mutating func settle(_ on:Float) {
        if slap>0 {
            swish(slap,slapHz,slapPan)
            slap*=max(0,1-on*110)
            if slap<0.0005 {slap=0}
        }
        if rest>0 {
            restWait=scatter(restWait,150*rest,on,0.036,2600,restAt,0.4)
            rest-=rest*min(1,on*10)
            if rest<0.01 {rest=0}
        }
        // And now everybody gets a brush.
        let sum:Float=hush.x+hush.y
        if sum>0 {
            let hz:Float=bright*hushHz/sum
            brush.tune(0,hz*0.96,1.5,pace)
            brush.tune(1,hz*1.05,1.5,pace)
        }
        let heavy:Float=1+0.15*limp
        brush.aim(0,Self.ears(V2(hands.x,hands.y-0.5))*(hush.x*heavy))
        brush.aim(1,Self.ears(V2(hands.x,hands.y+0.5))*(hush.y*heavy))
        if rub.x>0 {brush.tune(2,rub.y,rub.z,pace)}
        brush.aim(2,Self.place(rub.w)*rub.x)
        if slide.x>0 {brush.tune(3,slide.y,slide.z,pace)}
        brush.aim(3,Self.place(slide.w)*slide.x)
    }

    // MARK: Nuts and bolts

    // Hits something. from is where it is. loose is for things that never land
    // the same way twice.
    private mutating func knock(_ thing:Thing,_ force:Float,_ tune:Float,_ from:V2,_ loose:Float=0) {
        let loud:Float=force*from.x
        if loud<0.00004 {return}
        let stuff=Self.stuff(thing),who=thing.rawValue,dt=pace
        // Further off is duller as well as quieter.
        let near:Float=0.35+0.65*from.x
        var push:V4=stuff.loud*V4(1,near,near*near,near*near*near)
        push*=loud
        if loose>0 {
            let deal=V4(luck(),luck(),luck(),luck())
            push*=V4(repeating:1-0.65*loose)+deal*(0.9*loose)
        }
        for p in 0..<4 where stuff.hz[p]*tune*dt>0.45 {push[p]=0}
        let blow=push,size=Self.four(push),ears=Self.place(from.y)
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
            bell[best].strike(stuff,blow,tune,dt)
            bell[best].ears=ears
            bell[best].level+=size
            bell[best].who=who
        }
    }
    // Sets off one fleck. ring is how long it goes on for, where 3 is a tick
    // and 20 is a ping, and rough is how much of it is fibres. when is seconds
    // from now, and not many.
    private mutating func spark(_ force:Float,_ hz:Float,_ ring:Float,_ rough:Float,
                                _ from:V2,_ when:Float) {
        let loud:Float=force*from.x
        if loud<0.00006 {return}
        let dt=pace
        let turns:Float=min(max(20,hz)*dt,0.42)
        let drop:Float=min(0.5,Float.pi*turns/max(1,ring))
        let wait=min(max(0,Int(when/dt)),1023)
        let arc=Arc(turns,drop,Float(wait&15))
        let ears=Self.place(from.y)
        withUnsafeMutableBytes(of:&flecks) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let fleck=raw.bindMemory(to:Fleck.self)
            var best=0,least=Float.infinity
            for i in 0..<Self.inFlight {
                let level:Float=fleck[i].level
                if level<least {least=level;best=i}
            }
            if least>loud {return}
            fleck[best].start(arc,loud,ears,rough,wait)
        }
        crackling=true
    }

    // Keep the dice and the last event. Forget everything else.
    private mutating func forget() {
        asleep=true;fresh=true
        gate=0;due=0;at=0;beat=0
        out=Pair();was=V2.zero
        bells=Belfry();flecks=Flurry();crackling=false;fuzz=0
        let die=brush.dice
        brush=Brush();brush.dice=die
        squeak=Pip();creak=0
        slap=0;rest=0;restWait=0
        leafA=Leaf();leafB=Leaf();leafC=Leaf()
        owed=0;since=9;gap=0;riffling=false
        route=0;routeAge=9;drawn=0;clatter=Run();pane=Run()
        tearAge=9;tearWait=0
        pinning=0;pinDrop=Run()
        pen=Pencil();penSince=9;rubs=0;crumbs=0;crumbWait=0
        folding=0;foldWait=0
        flapping=0;gustWait=0
        roofAt=0;roofLeft=0;roofDull=0
        // Wiped where it is, so there is never a spare one on the stack.
        withUnsafeMutableBytes(of:&eaves) {Self.wipe($0)}
    }
    private static func wipe(_ raw:UnsafeMutableRawBufferPointer) {
        if let base=raw.baseAddress {memset(base,0,raw.count)}
    }

    // Straight through when it is quiet, and never past 0.2.
    @inline(__always) private static func soft(_ x:V16)->V16 {
        let tall:V16=x*x*25.1
        // Below this no single sample is loud enough to need holding down.
        if total(tall)<0.04 {return x}
        let q:V16=V16(repeating:1)+tall*tall
        return x/q.squareRoot().squareRoot()
    }
    // Noise with the top taken off, for the fibres.
    @inline(__always) private mutating func fibres()->V16 {
        let white:V16=toss(),soak=fuzzSoak
        var soft=V16.zero,x=fuzz
        for i in 0..<16 {
            x+=(white[i]-x)*soak
            soft[i]=x
        }
        fuzz=x
        return soft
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
    @inline(__always) private static func ramp(_ from:Float,_ to:Float)->V16 {
        let part:V16=(count+V16(repeating:1))*0.0625
        return V16(repeating:from)+part*(to-from)
    }
    @inline(__always) private static func four(_ v:V4)->Float {(v.x+v.y)+(v.z+v.w)}
    @inline(__always) private static func total(_ v:V16)->Float {
        let a:V8=v.lowHalf+v.highHalf
        return four(a.lowHalf+a.highHalf)
    }
    // Whether it happens this time round.
    private static func hit(_ at:Float,_ before:Float,_ now:Float)->Bool {
        before<=at && now>at
    }
    private static func ease(_ a:Float,_ b:Float,_ x:Float)->Float {
        let u:Float=min(max(0,(x-a)/(b-a)),1)
        return u*u*(3-2*u)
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
        beat=0
        let far=V4(0.0053,0.0071,0.0119,0.0146)
        for i in 0..<4 {taps[i]=Int32(min(max(far[i]/pace,1),1007))}
        fuzzSoak=1-exp(-30000*pace)
        roofSoak=1-exp(-25000*pace)
    }

    // What everything is made of.
    private static func stuff(_ thing:Thing)->Stuff {
        switch thing {
        // The cabinet: the flap in its two halves, what it hits, and what you
        // lift it by.
        case .flap:return Stuff(V4(187,332,561,905),V4(9,12,17,26),V4(1,0.85,0.6,0.4))
        case .sheet:return Stuff(V4(1240,1870,2690,3950),V4(20,27,38,55),V4(0.8,1,0.7,0.45))
        case .box:return Stuff(V4(88,141,233,389),V4(15,19,26,38),V4(1,0.7,0.5,0.3))
        case .handle:return Stuff(V4(1650,2870,4420,6900),V4(60,80,110,150),V4(0.7,1,0.7,0.4))
        // The ticket window and the chip shop.
        case .tray:return Stuff(V4(410,790,1370,2240),V4(28,36,50,70),V4(0.9,1,0.6,0.4))
        case .glass:return Stuff(V4(620,1340,2480,4100),V4(30,36,44,60),V4(0.6,1,0.8,0.4))
        case .sill:return Stuff(V4(230,455,810,1330),V4(48,60,80,110),V4(1,0.8,0.5,0.3))
        case .parcel:return Stuff(V4(68,118,196,320),V4(24,32,44,60),V4(1,0.8,0.5,0.3))
        // A page, the whole paper on your knee, and the pencil.
        case .leaf:return Stuff(V4(112,204,331,548),V4(42,55,74,102),V4(1,0.8,0.55,0.35))
        case .pad:return Stuff(V4(142,266,471,820),V4(80,95,120,160),V4(1,0.8,0.5,0.3))
        case .wood:return Stuff(V4(1480,2620,4270,6350),V4(170,210,270,360),V4(0.7,1,0.6,0.35))
        // The board, the tin the pins live in, and your coat.
        case .board:return Stuff(V4(132,247,402,690),V4(42,54,72,100),V4(1,0.85,0.55,0.3))
        case .tin:return Stuff(V4(2130,3370,5240,7750),V4(26,34,46,64),V4(0.8,1,0.7,0.4))
        case .coat:return Stuff(V4(84,143,231,362),V4(60,75,95,130),V4(1,0.7,0.4,0.2))
        }
    }
}
