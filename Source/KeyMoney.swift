import Foundation
import simd

// Key money. The score for Demonstrator.
//
// There is one tune in here. It is eight bars long and the singers on the
// office telly get it first, in C, where it sounds like a man selling a car.
// Put an A underneath and the very same notes sound like a man stealing one.
// Nothing in this file ever changes a note of it. It goes twice as fast or
// half as fast, the bass moves house, and somebody else gets to play it. Two
// of them, both the same, and one of them is lying.
//
// Every line of the tune ends on two notes, "beep beep", and those get about
// as well: a car horn, a key fob in the dark, a stab, a heartbeat, a till.
//
// sample() returns left and right. The score is code, the sound is sums, and
// the state is one fixed block of numbers. Nothing allocates or locks, init
// included. KeyMoney.md has the scenes, the cues, the levels and the checks.
struct KeyMoney {
    static let bpm:Double=162
    static let loopBeats:Double=512
    private static var steps:Int {2048}

    /// Beats from the top of the loop, from 0 up to loopBeats and round again.
    private(set) var beat:Double=0
    /// Left lamp and right lamp, 0...1, for anything that ought to flash.
    private(set) var blinker=SIMD2<Float>.zero

    private typealias V2=SIMD2<Float>
    private typealias V4=SIMD4<Float>
    private typealias V8=SIMD8<Float>
    private typealias V16=SIMD16<Float>
    private typealias Row=UInt64

    // MARK: What gets written down

    // One bar. A row is sixteen hex digits, one to a sixteenth, read from the
    // left, and a nought leaves whatever is going on alone.
    //   chord         1-F, see chord()
    //   tune, beep,   Semitones up from the D above middle C, so 2 is E, 5 is
    //   under, bass   G, 7 is A, A is C and E is the next E. F is stop. Under
    //                 is an octave below that and the bass is three, and being
    //                 the same digits is why the bass can play the tune
    //   comp          1-3 short, 4-6 held, 7-9 left to ring, A-D one note of
    //                 the chord, E the root down low, F hands off
    //   stab          The same first nine, on saws, and F to choke them
    //   sing          1-3 ba, 4-6 doo, 7-9 aah, A-C ooh, D-E yow, F stop
    //   cut           1 baby, 2 chirp, 3 transformer, 4 drag, 5 let it go,
    //                 6 flare, 7 spin it back, 8 stretch it, 9 scribble
    //   fx            1 crash, 2 crash and boom, 3 a swell to the bar line,
    //                 4 a riser to the one after, 5-6 dub siren, 7 boom, 8 the
    //                 till, 9 a fall, A find a station, B through the telly,
    //                 C thumb on the record, D splash, E everybody stop
    //   chop          Jump to a slice of the break, 1-F, an eighth each, and
    //                 carry on from there
    //   tone          Pitch of that slice, 8 is as played, a digit a semitone
    //   rush          How many times to hit it before the next eighth
    //   kick          Loudness of the big bass drum
    //   snare         1-9 a snare, A-F a pair of hands
    //   hat           1-5 shut, 6-9 shaker, A-C open, D-F ride
    //   perc          1-2 rim, 3-4 high conga, 5-6 low conga, 7 cowbell,
    //                 8 claves, 9 tambourine, A-B a flam on either conga,
    //                 C vibraslap, D-E indicator on and off, F a drip
    private struct Page {
        var chord:Row=0
        var tune:Row=0,beep:Row=0,under:Row=0,bass:Row=0,comp:Row=0
        var chop:Row=0,tone:Row=0,rush:Row=0
        var kick:Row=0,snare:Row=0,hat:Row=0,perc:Row=0
        var stab:Row=0,sing:Row=0,cut:Row=0,fx:Row=0
        // Who has the tune, who says beep beep, and what the comping and the
        // other tune are played on.
        var cast=0,reply=0
        var band=Patch.nylon,second=Patch.mallet
        // The bass: 0 plucked, 1 only the bottom, 2 a garage organ, 3 teeth,
        // 4 plucked and warm.
        var low=0
        // Semitones up. This is a car game, so of course it changes gear.
        var gear=0
        // The choir says "ooh" and "doo" instead of "ba" and "da".
        var soft=false
        // How late every other sixteenth sits, in beats.
        var lean:Double=0
        // How bright the far wall is and how often the tape comes round again.
        var damp:Float=0.6,dub:Float=0.42
        var desk=Desk()
    }

    // The desk. Everything on it slides and nothing on it jumps.
    private struct Desk {
        var a=V8.zero,b=V8.zero,c=V8.zero
        init() {}
        init(_ a:V8,_ b:V8,_ c:V8) {self.a=a;self.b=b;self.c=c}
        // Loudness.
        var kit:Float {get {a[0]} set {a[0]=newValue}}
        var hands:Float {get {a[1]} set {a[1]=newValue}}
        var sub:Float {get {a[2]} set {a[2]=newValue}}
        var growl:Float {get {a[3]} set {a[3]=newValue}}
        var stab:Float {get {a[4]} set {a[4]=newValue}}
        var lead:Float {get {a[5]} set {a[5]=newValue}}
        var harp:Float {get {a[6]} set {a[6]=newValue}}
        var choir:Float {get {a[7]} set {a[7]=newValue}}
        var pad:Float {get {b[0]} set {b[0]=newValue}}
        var deck:Float {get {b[1]} set {b[1]=newValue}}
        var fx:Float {get {b[2]} set {b[2]=newValue}}
        var stone:Float {get {b[3]} set {b[3]=newValue}}
        var park:Float {get {b[4]} set {b[4]=newValue}}
        var tape:Float {get {b[5]} set {b[5]=newValue}}
        var box:Float {get {b[6]} set {b[6]=newValue}}
        var wet:Float {get {b[7]} set {b[7]=newValue}}
        // Colour. The cuts are in kHz and time is the car park's, in seconds.
        var kitCut:Float {get {c[0]} set {c[0]=newValue}}
        var growlCut:Float {get {c[1]} set {c[1]=newValue}}
        var stabCut:Float {get {c[2]} set {c[2]=newValue}}
        var leadCut:Float {get {c[3]} set {c[3]=newValue}}
        var padCut:Float {get {c[4]} set {c[4]=newValue}}
        var telly:Float {get {c[5]} set {c[5]=newValue}}
        var grit:Float {get {c[6]} set {c[6]=newValue}}
        var time:Float {get {c[7]} set {c[7]=newValue}}

        mutating func slide(_ to:Desk,_ ease:Float) {
            a+=(to.a-a)*ease
            b+=(to.b-b)*ease
            c+=(to.c-c)*ease
            // A fader that is nearly shut is shut.
            KeyMoney.still(&a)
            KeyMoney.still(&b)
            KeyMoney.still(&c)
        }
    }

    // Everybody who can carry the tune, or answer it.
    private enum Who {
        static var choir:Int {1}
        static var vibes:Int {2}
        static var glock:Int {4}
        static var hoover:Int {8}
        static var piano:Int {16}
        // One minor chord, sampled off nobody, moved about under the tune.
        static var rave:Int {32}
        // The chord we are actually on, with the tune on top of it.
        static var stabs:Int {64}
        static var tines:Int {128}
        static var chime:Int {256}
        static var organ:Int {512}
        static var horn:Int {1024}
        static var fob:Int {2048}
        // The choir, played back at the wrong speed.
        static var squeak:Int {4096}
        static var hands:Int {8192}
        static var heart:Int {16384}
    }

    // A root for the bass and four notes for everybody else, as MIDI numbers.
    private struct Chord {
        let root:Float,notes:V4
        init(_ root:Float,_ notes:V4) {self.root=root;self.notes=notes}
    }

    // MARK: What makes the noise

    // Sixteen partials, each a point going round a circle. Pitch lives in turn
    // and decay in keep.
    private struct Wire {
        var swing=V16.zero,rush=V16.zero,turn=V16.zero,keep=V16.zero

        @inline(__always) mutating func move() {
            swing+=turn*rush
            rush-=turn*swing
            swing*=keep
            rush*=keep
        }
        // Anything too quiet to hear is nothing at all.
        mutating func settle() {
            let size:V16=swing*swing+rush*rush
            let gone=size .< 1e-16
            swing.replace(with:0,where:gone)
            rush.replace(with:0,where:gone)
        }
    }

    private enum Patch {
        case piano,nylon,pluck,tines,vibes,glock,chime,organ,horn,fob,mallet,pump
    }

    // Sixteen notes at once, on anything that is hit, plucked or has a key to
    // hold down.
    private struct Harp {
        var s0=Wire(),s1=Wire(),s2=Wire(),s3=Wire()
        var s4=Wire(),s5=Wire(),s6=Wire(),s7=Wire()
        var s8=Wire(),s9=Wire(),s10=Wire(),s11=Wire()
        var s12=Wire(),s13=Wire(),s14=Wire(),s15=Wire()
        // Each note's two ears, how long until the damper, how long until there
        // is nothing left, and how hard the damper comes down.
        var left=V16.zero,right=V16.zero
        var hold=V16.zero,rest=V16.zero,damp=V16(repeating:30)
        var live:UInt32=0,shut:UInt32=0,turn=0,seam=V2.zero

        subscript(_ n:Int)->Wire {
            get {
                switch n {
                case 0:return s0
                case 1:return s1
                case 2:return s2
                case 3:return s3
                case 4:return s4
                case 5:return s5
                case 6:return s6
                case 7:return s7
                case 8:return s8
                case 9:return s9
                case 10:return s10
                case 11:return s11
                case 12:return s12
                case 13:return s13
                case 14:return s14
                default:return s15
                }
            }
            set {
                switch n {
                case 0:s0=newValue
                case 1:s1=newValue
                case 2:s2=newValue
                case 3:s3=newValue
                case 4:s4=newValue
                case 5:s5=newValue
                case 6:s6=newValue
                case 7:s7=newValue
                case 8:s8=newValue
                case 9:s9=newValue
                case 10:s10=newValue
                case 11:s11=newValue
                case 12:s12=newValue
                case 13:s13=newValue
                case 14:s14=newValue
                default:s15=newValue
                }
            }
        }

        @inline(__always) mutating func sound(_ fade:Float)->V2 {
            var l=V16.zero,r=V16.zero
            if live&0x000f != 0 {
                s0.move();s1.move();s2.move();s3.move()
                l+=s0.swing*left[0];r+=s0.swing*right[0]
                l+=s1.swing*left[1];r+=s1.swing*right[1]
                l+=s2.swing*left[2];r+=s2.swing*right[2]
                l+=s3.swing*left[3];r+=s3.swing*right[3]
            }
            if live&0x00f0 != 0 {
                s4.move();s5.move();s6.move();s7.move()
                l+=s4.swing*left[4];r+=s4.swing*right[4]
                l+=s5.swing*left[5];r+=s5.swing*right[5]
                l+=s6.swing*left[6];r+=s6.swing*right[6]
                l+=s7.swing*left[7];r+=s7.swing*right[7]
            }
            if live&0x0f00 != 0 {
                s8.move();s9.move();s10.move();s11.move()
                l+=s8.swing*left[8];r+=s8.swing*right[8]
                l+=s9.swing*left[9];r+=s9.swing*right[9]
                l+=s10.swing*left[10];r+=s10.swing*right[10]
                l+=s11.swing*left[11];r+=s11.swing*right[11]
            }
            if live&0xf000 != 0 {
                s12.move();s13.move();s14.move();s15.move()
                l+=s12.swing*left[12];r+=s12.swing*right[12]
                l+=s13.swing*left[13];r+=s13.swing*right[13]
                l+=s14.swing*left[14];r+=s14.swing*right[14]
                l+=s15.swing*left[15];r+=s15.swing*right[15]
            }
            seam-=seam*fade
            // The partials of a note are spread out a little, odd ones one way
            // and even ones the other, so one note is already as wide as a box.
            let lean:V16=KeyMoney.spread
            let one:Float=KeyMoney.total(l-l*lean),two:Float=KeyMoney.total(r+r*lean)
            return V2(one,two)+seam
        }

        // pan is -1 to 1 and hold is how long the finger stays down.
        mutating func strike(_ kind:Patch,_ hz:Float,_ force:Float,_ pan:Float,
                             _ finger:Float,_ dt:Float) {
            // Whoever is free, or whoever was nearly finished anyway.
            var n=0,least:Float=1000
            for i in 0..<16 {
                if live&(1<<UInt32(i))==0 {n=i;break}
                if rest[i]<least {least=rest[i];n=i}
            }
            let bit:UInt32=1<<UInt32(n)
            var wire=self[n]
            if live&bit != 0 {
                // It was still sounding, so let that go gently.
                let was:Float=KeyMoney.total(wire.swing)
                seam+=V2(was*left[n],was*right[n])
            }
            wire.swing=V16.zero
            var slow:Float=1000
            for i in 0..<16 {
                let p:V4=KeyMoney.partial(kind,i,hz,force)
                let spin:Float=hz*p.x*dt
                if p.y<=0 || spin>0.42 {
                    wire.rush[i]=0;wire.turn[i]=0;wire.keep[i]=0
                    continue
                }
                wire.rush[i]=force*p.y
                wire.turn[i]=2*sin(Float.pi*spin)
                wire.keep[i]=exp(-dt*p.z)
                slow=min(slow,p.z)
            }
            self[n]=wire
            let side:Float=min(max(pan,-1),1)*0.6
            left[n]=1-side;right[n]=1+side
            damp[n]=KeyMoney.damper(kind)
            hold[n]=finger
            rest[n]=slow<0.4 ? finger+9/damp[n]:min(9/slow,18)
            live|=bit;shut &= ~bit
        }

        mutating func tidy(_ on:Float,_ dt:Float) {
            KeyMoney.still(&seam)
            if live==0 {return}
            for n in 0..<16 {
                let bit:UInt32=1<<UInt32(n)
                if live&bit==0 {continue}
                hold[n]-=on
                rest[n]-=on
                if rest[n]<=0 {
                    live &= ~bit
                    self[n]=Wire()
                } else if hold[n]<=0 && shut&bit==0 {
                    shut|=bit
                    var wire=self[n]
                    wire.keep*=exp(-dt*damp[n])
                    self[n]=wire
                    rest[n]=min(rest[n],9/damp[n])
                }
            }
            turn=(turn+1)&15
            if live&(1<<UInt32(turn)) != 0 {
                var wire=self[turn]
                wire.settle()
                self[turn]=wire
            }
        }
        // Everybody's hands off.
        mutating func hush() {
            for n in 0..<16 {hold[n]=min(hold[n],0)}
        }
    }

    private enum Hit:Int32 {
        case boot,snare,tick,wash,ride,drum,clap,hand,crash,splash,rim
        case high,low,bell,wood,on,off,drip,shake,jingle,till
    }

    // Partials in Hz, how fast each dies per second, how loud each is, and how
    // long until there is nothing left worth working out.
    private struct Stuff {
        let hz:V4,fall:V4,loud:V4,last:Float
        init(_ hz:V4,_ fall:V4,_ loud:V4,_ last:Float) {
            self.hz=hz;self.fall=fall;self.loud=loud;self.last=last
        }
    }

    // Four things to hit, four partials each. Thing n has lanes n, n+4, n+8
    // and n+12. A knock only ever pushes a partial, so nothing jumps.
    private struct Rack {
        var wire=Wire()
        var l=V4(repeating:1),r=V4(repeating:1),busy:Float=0

        @inline(__always) mutating func ring()->V4 {
            wire.move()
            let half:V8=wire.swing.lowHalf+wire.swing.highHalf
            return half.lowHalf+half.highHalf
        }
        mutating func strike(_ thing:Int,_ stuff:Stuff,_ force:Float,_ pitch:Float,_ dt:Float) {
            for p in 0..<4 {
                let i=thing+4*p
                let spin:Float=min(stuff.hz[p]*pitch*dt,0.42)
                wire.turn[i]=2*sin(Float.pi*spin)
                wire.keep[i]=exp(-dt*stuff.fall[p])
                wire.rush[i]+=force*stuff.loud[p]
            }
            busy=max(busy,stuff.last)
        }
        mutating func stand(_ thing:Int,_ pan:Float) {l[thing]=1-pan;r[thing]=1+pan}
        mutating func tidy(_ on:Float) {
            if busy<=0 {return}
            busy-=on
            if busy<=0 {
                wire.swing=V16.zero;wire.rush=V16.zero
            } else {
                wire.settle()
            }
        }
    }

    // Sixteen things that have been told to wait a moment.
    private struct Queue {
        var wait=V16.zero,hard=V16.zero,tone=V16.zero
        var what=SIMD16<Int32>.zero,live:UInt32=0

        mutating func add(_ thing:Hit,_ after:Float,_ force:Float,_ pitch:Float) {
            for n in 0..<16 {
                let bit:UInt32=1<<UInt32(n)
                if live&bit != 0 {continue}
                live|=bit
                what[n]=thing.rawValue
                wait[n]=after;hard[n]=force;tone[n]=pitch
                return
            }
        }
    }

    // A state variable filter for each ear.
    private struct Filter {
        var a=V2.zero,b=V2.zero,band=V2.zero,c=V4(1,0,0,1)

        mutating func set(_ hz:Float,_ loose:Float,_ dt:Float) {
            let g:Float=tan(Float.pi*min(max(hz*dt,0.0001),0.45))
            let top:Float=1/(1+g*(g+loose))
            c=V4(top,g*top,g*g*top,loose)
        }
        // Hands back the bottom and leaves the middle in band.
        @inline(__always) mutating func pass(_ v:V2)->V2 {
            let d:V2=v-b
            band=a*c.x+d*c.y
            let under:V2=b+a*c.y+d*c.z
            a=band*2-a
            b=under*2-b
            return under
        }
        mutating func settle() {
            KeyMoney.still(&a)
            KeyMoney.still(&b)
        }
    }

    // The delays are sixteen bit, like the samplers were. It is half the size,
    // and a tail that has got down to nothing really is nothing. No heap.
    private typealias W64=SIMD64<Int16>
    private struct Bay {var a=W64.zero,b=W64.zero,c=W64.zero,d=W64.zero}
    private struct Storey {var a=Bay(),b=Bay(),c=Bay(),d=Bay()}
    private struct CarPark {
        var a=Storey(),b=Storey(),c=Storey(),d=Storey()
        var e=Storey(),f=Storey(),g=Storey(),h=Storey()
    }
    private struct Tape {var a=Storey(),b=Storey(),c=Storey(),d=Storey()}

    // MARK: Where we have got to

    private var step=0,due:Double=0,bar=0,pass=0,tick=0
    private var pace:Float=0,span:Float=0,beatStep:Double=0
    private var seed:UInt32=0x1d872b41
    private var page=Page(),desk=Desk(),key:Float=0
    // The scene we are in, the one that was asked for and where they swap.
    private var now=0,next=0,turnAt = -1,fresh=false,running=false
    private var harmony=Chord(36,V4(57,62,64,67))

    // The kit. kick is loudness, pitch, the beater and how far it ducks the
    // rest. puff is eight sorts of noise: the snare's middle and its top, shut
    // and open hats, a crash for each ear, a shaker and a pair of hands.
    private var kick=V4.zero,kickRate=V4.zero
    private var kickPhase:Float=0,kickLow:Float=52,kickSpan:Float=150
    private var kickTone:Float=0,seam:Float=0,pump:Float=0
    private var puff=V8.zero,puffRate=V8.zero,gust=V8.zero,gustRate=V8.zero
    private var bankHz=V8(1750,4300,7800,7000,4800,5600,6400,1180),bankStale=true
    private var bankA=V8.zero,bankB=V8.zero
    private var bank1=V8.zero,bank2=V8.zero,bank3=V8.zero
    private var rattle=V8(0.1,0.6,0.3,0.8,0.45,0.05,0.7,0.25),rattleStep=V8.zero
    private var thick:Float=1,grab:Float=0,crushed=V2.zero
    private var kitFilter=Filter(),kitOpen:Float=1
    // skins is snare shell, rim, high conga, low conga. tins is cowbell, wood
    // and relays, bells, and water.
    private var skins=Rack(),tins=Rack(),queue=Queue()
    // Where the drummer is in his two bars, or -1, and how sped up he is.
    private var slot = -1,bend:Float=1
    private var slaps=0,slapWait:Float=0

    // The bottom: one sine you feel and four saws you hear.
    private var subPhase:Float=0,subStep:Float=0.001,subHz:Float=55,subTo:Float=55
    private var subLevel:Float=0,subGate:Float=0,subGlide:Float=90,subLeft:Float=0
    private var teethPhase=V4(0,0.4,0.7,0.2),teethStep=V4(repeating:0.001)
    private var teethSlope=V4(repeating:1000),teethOpen:Float=0,teethThin=V2.zero
    private var teethFilter=Filter()

    // Stabs, the hoover and the pads. Eight saws each, four to an ear.
    private var stabPhase=V8(0,0.31,0.62,0.17,0.5,0.83,0.09,0.71)
    private var stabHz=V8(repeating:220),stabStep=V8(repeating:0.005),stabSlope=V8(repeating:200)
    private var stabAmp:Float=0,stabGain:Float=0,stabRate:Float=0.001
    private var stabOpen:Float=0,stabBend:Float=0,stabFilter=Filter()
    private var leadPhase=V8(0,0.4,0.2,0.7,0.5,0.95,0.3,0.6)
    private var leadStep=V8(repeating:0.005),leadSlope=V8(repeating:200)
    private var leadHz:Float=440,leadTo:Float=440,leadLevel:Float=0,leadGate:Float=0
    private var leadBend:Float=0,leadLeft:Float=0,leadThin=V2.zero,leadFilter=Filter()
    private var padPhase=V8(0.2,0.7,0.45,0.9,0.05,0.55,0.3,0.8)
    private var padHz=V4(repeating:220),padTo=V4(repeating:220)
    private var padStep=V8(repeating:0.005),padSlope=V8(repeating:200)
    private var padLevel:Float=0,padFilter=Filter()
    // How far everything has sagged. One is somebody's thumb on the record.
    private var sag:Float=0,sagTo:Float=0

    // The singers. Four parts, two of each, through one very bright smile. No
    // words, they are not on enough money for words.
    private var songPhase=V8(0,0.43,0.21,0.68,0.5,0.87,0.34,0.12)
    private var songHz=V4(repeating:330),songTo=V4(repeating:330)
    private var songStep=V8(repeating:0.005),songSlope=V8(repeating:200)
    private var songLevel:Float=0,songGate:Float=0,songForce:Float=0
    private var songLeft:Float=0,songWait:Float=0,songAge:Float=0,songSize:Float=1
    private var songTilt=V2.zero
    private var mouth=KeyMoney.vowel(0),mouthTo=KeyMoney.vowel(0)
    private var mouthA=V8.zero,mouthB=V8.zero
    private var lip1=V4.zero,lip2=V4.zero,lip3=V4.zero

    // The deck: which move, how far into it and how long it is, then where the
    // needle is in seconds of record.
    private var move=0,moveAge:Float=0,moveLong:Float=0.2
    private var needle:Float=0,needleStep:Float=0,fader:Float=0,faderTo:Float=0
    private var pull:Float=0,deckThin:Float=0,recordHz:Float=220

    // A gale through a hole, a boom and a dub siren.
    private var gale=0,galeAge:Float=0,galeLong:Float=1,galeForce:Float=0
    private var galeLevel:Float=0,galeTo:Float=0,galeFilter=Filter()
    private var boomPhase:Float=0,boomStep:Float=0,boomHz:Float=40,boomLevel:Float=0
    private var boomNow:Float=0
    private var sirenPhase:Float=0,sirenStep:Float=0,sirenHz:Float=440,sirenAge:Float=0
    private var sirenLevel:Float=0,sirenTo:Float=0

    // The concrete. Sixteen notes it would like to be, and the chord decides.
    private var stone=Wire()

    private var harp=Harp()

    // A room for the drums, the car park, and a loop of tape.
    private var cell=Storey(),cellAt=0,cellTap=SIMD4<Int32>(repeating:100)
    private var cellDull=V4.zero,cellIn:Float=0,cellOut=V2.zero,cellSlide=V2.zero
    private var park=CarPark(),parkAt=0,parkLong=V8(repeating:300),parkTap=V8(repeating:300)
    private var parkDull=V8.zero,parkIn=V2.zero,parkOut=V2.zero,parkSlide=V2.zero
    private var parkKeep=V8(repeating:0.8),parkDamp:Float=0.6
    private var parkTick=0,parkSkip=2
    private var tape=Tape(),tapeAt=0,tapeFar=3333,tapeNear=2222
    private var tapeDull:Float=0,tapeThin:Float=0,tapeIn:Float=0,tapeFeed:Float=0.45
    private var tapeOut=V2.zero,tapeSlide=V2.zero,tapeTick=0,tapeSkip=4

    private var sway=V4(0,0.3,0.6,0.1)
    // The office telly, then the last bit of glue.
    private var tellyTop=Filter(),tellyLow=Filter()
    private var power:Float=0,glue:Float=1,drift=V2.zero
    // An indicator that is on stays on until the relay says otherwise.
    private var lit=V2.zero

    init(beat:Double=0,scene:Int=0) {
        let length=Self.loopBeats
        var from=beat.isFinite ? beat.truncatingRemainder(dividingBy:length):0
        if from<0 {from+=length}
        if from>=length {from=0}
        self.beat=from
        now=Self.known(scene);next=now
        // The first sixteenth that has not been and gone.
        step=Int((from*4).rounded(.up))
        due=step<Self.steps ? Double(step)*0.25:Double.infinity
        let here=min(step,Self.steps-1)
        bar=here>>4
        page=Self.page(now,bar,0,false)
        desk=page.desk;key=Float(page.gear)
        catchUp(here&15)
        padHz=padTo
    }

    // Left and right. Neither can reach 0.87.
    mutating func sample(_ dt:Float,_ noise:Float,_ scene:Int)->SIMD2<Float> {
        // These limits keep every filter in here stable whatever comes in.
        let dt:Float=min(max(0.000005,dt),0.000125)
        if tick==0 {tend(dt,scene)}
        tick=(tick+1)&15

        // Four noises for the price of one, with yours in the first of them.
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        let more=seed &* 2654435769
        let dice=V4(Float(seed&65535),Float(seed>>16),Float(more&65535),Float(more>>16))
        var white:V4=dice/32768-V4(repeating:1)
        white.x=(white.x+min(max(-1,noise),1))*0.707

        let kit:V2=drums(white,dt)*desk.kit
        var hands=V2.zero
        if tins.busy>0 {
            let odd:V4=tins.ring()
            hands=V2(dot(odd,tins.l),dot(odd,tins.r))*desk.hands
        }
        var strings=V2.zero
        if harp.live != 0 {strings=harp.sound(dt*500)*(0.05*desk.harp)}

        // Everybody else gets out of the way of the bass drum.
        pump+=(kick.w-pump)*(dt*300)
        let bass:V2=lows(dt)
        let room:Float=1-0.3*pump
        let brass:V2=stabs(dt)*(0.11*desk.stab)
        let lead:V2=hoover(dt)*(0.085*desk.lead)
        let pad:V2=pads(dt)*(0.045*desk.pad)
        let choir:V2=singers(white.z,dt)*(0.14*desk.choir)
        let record:V2=V2(0.8,1.15)*(scratch(white.w,dt)*0.17*desk.deck)
        let whoop:Float=siren(dt)*(0.05*desk.fx)
        let tricks:V2=weather(white,dt)*desk.fx+V2(repeating:whoop)
        let band:V2=(strings+brass+lead+pad+choir)*room
        var whole:V2=kit+hands+bass+band+record+tricks

        // Everything hums a bit in there, and the concrete picks what.
        if desk.stone>0.002 {
            let knock:V2=hands*2.5+strings*0.8+choir*0.6+kit*0.12
            let feel:Float=(knock.x+knock.y)*0.5+white.x*thick*0.4
            stone.rush+=Self.grain*(feel*(dt*5))
            stone.move()
            let low:Float=Self.total(stone.swing.lowHalf)
            let high:Float=Self.total(stone.swing.highHalf)
            whole+=V2(low*0.9+high*0.4,low*0.6+high)*(0.8*desk.stone)
        }

        // Out into the car park, and round the tape.
        let near:V2=kit*0.08+hands*0.35+record*0.2+tricks*0.25
        let far:V2=strings*0.28+brass*0.3+lead*0.24+pad*0.35+choir*0.32
        parkIn+=(near+far)*desk.wet
        let looped:V2=brass*0.3+lead*0.16+hands*0.12+choir*0.12+record*0.3
        tapeIn+=looped.x+looped.y+whoop*0.8
        parkTick+=1
        if parkTick>=parkSkip {parkTick=0;rooms()}
        parkOut+=parkSlide
        cellOut+=cellSlide
        tapeTick+=1
        if tapeTick>=tapeSkip {tapeTick=0;spool()}
        tapeOut+=tapeSlide
        whole+=parkOut*desk.park+tapeOut*desk.tape

        // The office telly has got one speaker, and it is not a good one.
        if desk.telly>0.002 {
            let mono=V2(repeating:(whole.x+whole.y)*0.5)
            let cone:V2=mono+(whole-mono)*0.2
            let dull:V2=tellyTop.pass(cone)+tellyTop.band*0.45
            let under:V2=tellyLow.pass(dull)
            let thin:V2=(dull-under-tellyLow.band*tellyLow.c.w)*1.7
            let tinny:V2=thin/(V2(repeating:1)+abs(thin)*0.6)
            whole+=(tinny-whole)*desk.telly
        }

        power+=(dot(whole,whole)*0.5-power)*(dt*7)
        drift+=(whole-drift)*(dt*110)
        let clean:V2=(whole-drift)*glue
        return V2(Self.ceiling(clean.x),Self.ceiling(clean.y))
    }

    // Everything you can hit, in one small tiled room, through a compressor
    // that is working too hard and a sampler that only listens half the time.
    @inline(__always) private mutating func drums(_ white:V4,_ dt:Float)->V2 {
        kick-=kick*kickRate
        let drop:Float=kick.y*kick.y
        kickPhase+=(kickLow+kickSpan*drop)*dt
        kickPhase-=floor(kickPhase)
        let skin:Float=Self.sine(kickPhase)
        kickTone=skin*(1.12-0.24*skin*skin)*kick.x
        seam-=seam*(dt*700)
        let thump:Float=kickTone+seam+white.y*kick.z

        // Eight puffs of noise, quick at the front and slower after. The hats
        // have eight square waves in with them that have never met.
        puff-=puff*puffRate
        gust+=(puff-gust)*gustRate
        let burst:V8=gust*(V8(repeating:0.35)+gust*gust*0.65)
        rattle+=rattleStep
        rattle-=Self.whole(rattle)
        let edge:V4=Self.squares(rattle.lowHalf)+Self.squares(rattle.highHalf)
        let tin:Float=(edge.x+edge.y+edge.z+edge.w)*0.22
        let other=V4(white.z,-white.w,white.y,-white.x)
        let air:V8=V8(lowHalf:white,highHalf:other)*thick+Self.bankTin*tin
        let feed:V8=air*burst
        let b3:V8=feed-bankB
        let b1:V8=bankA*bank1+b3*bank2
        let b2:V8=bankB+bankA*bank2+b3*bank3
        bankA=b1*2-bankA
        bankB=b2*2-bankB
        let top:V8=feed-b1*Self.bankLoose-b2
        let brush:V8=b1*Self.bankBand+top*Self.bankHigh
        var kit=V2(Self.total(brush*Self.bankLeft),Self.total(brush*Self.bankRight))
        if skins.busy>0 {
            let each:V4=skins.ring()
            kit+=V2(dot(each,skins.l),dot(each,skins.r))
        }

        cellIn+=(kit.x+kit.y)*0.5+thump*0.3
        kit+=V2(repeating:thump)+cellOut*desk.box
        let loudest:Float=max(abs(kit.x),abs(kit.y))
        grab+=(loudest-grab)*(dt*(loudest>grab ? 700:16))
        kit*=1.55/(1+2.2*grab)
        if parkTick==0 {crushed=kit}
        kit+=(crushed-kit)*desk.grit
        let dark:V2=kitFilter.pass(kit)
        return dark+(kit-dark)*kitOpen
    }

    // The bottom goes straight up the middle. The teeth are four saws a hair
    // apart, filtered, bitten, and with the bottom taken off so that they never
    // argue with the sine.
    @inline(__always) private mutating func lows(_ dt:Float)->V2 {
        subLevel+=(subGate-subLevel)*(dt*(subGate>subLevel ? 260:75))
        if subLevel<0.00002 {return V2.zero}
        subPhase+=subStep
        subPhase-=floor(subPhase)
        let low:Float=Self.sine(subPhase)
        // Bent a little, for people listening on a laptop.
        let fat:Float=low*1.7/(1+0.7*abs(low))+0.14*Self.sine(subPhase*2)
        let deep:Float=fat*subLevel*(1-0.55*pump)*(0.17*desk.sub)
        if desk.growl<0.002 {return V2(repeating:deep)}
        teethPhase+=teethStep
        teethPhase-=floor(teethPhase)
        let saw:V4=Self.saws(teethPhase,teethSlope)*subLevel
        let jaw=V2(saw.x+saw.z*0.6+saw.w*0.35,saw.y+saw.z*0.6-saw.w*0.35)
        let under:V2=teethFilter.pass(jaw)
        let chewed:V2=(under+teethFilter.band*0.5)*2.2
        let bitten:V2=chewed/(V2(repeating:1)+abs(chewed))
        teethThin+=(bitten-teethThin)*(dt*620)
        let bite:Float=0.1*desk.growl*(1-0.35*pump)
        return V2(repeating:deep)+(bitten-teethThin)*bite
    }

    // One chord, hit hard and let go.
    @inline(__always) private mutating func stabs(_ dt:Float)->V2 {
        stabAmp-=stabAmp*stabRate
        stabGain+=(stabAmp-stabGain)*(dt*1800)
        if stabGain<0.00001 {return V2.zero}
        stabPhase+=stabStep
        stabPhase-=Self.whole(stabPhase)
        let pile:V8=Self.saws(stabPhase,stabSlope)
        let one:Float=Self.total(pile.lowHalf),two:Float=Self.total(pile.highHalf)
        let raw=V2(one+two*0.3,two+one*0.3)*stabGain
        let under:V2=stabFilter.pass(raw)
        let warm:V2=(under+stabFilter.band*0.4)*0.6
        return warm/(V2(repeating:1)+abs(warm)*0.5)
    }

    // The hoover. Each pair is a saw and another one upside down and a shade
    // sharp, so the pulse between them never stops opening and closing.
    @inline(__always) private mutating func hoover(_ dt:Float)->V2 {
        leadLevel+=(leadGate-leadLevel)*(dt*(leadGate>leadLevel ? 170:50))
        if leadLevel<0.00002 {return V2.zero}
        leadPhase+=leadStep
        leadPhase-=Self.whole(leadPhase)
        let pile:V8=Self.saws(leadPhase,leadSlope)
        let a:V4=pile.lowHalf,b:V4=pile.highHalf
        let under:Float=(a.z-a.w)*0.8,over:Float=(b.z-b.w)*0.35
        let raw=V2(a.x-a.y+under+over,b.x-b.y+under-over)*leadLevel
        let low:V2=leadFilter.pass(raw)
        let hot:V2=(low+leadFilter.band*0.35)*0.8
        let bent:V2=hot/(V2(repeating:1)+abs(hot)*0.45)
        leadThin+=(bent-leadThin)*(dt*1100)
        return bent-leadThin
    }

    @inline(__always) private mutating func pads(_ dt:Float)->V2 {
        let wanted:Float=desk.pad>0.01 ? 1:0
        padLevel+=(wanted-padLevel)*(dt*3)
        if padLevel<0.0001 {return V2.zero}
        padPhase+=padStep
        padPhase-=Self.whole(padPhase)
        let cloud:V8=Self.saws(padPhase,padSlope)
        let raw=V2(Self.total(cloud.lowHalf),Self.total(cloud.highHalf))
        return padFilter.pass(raw)*padLevel
    }

    // Saws for throats, a tilt so they do not sound like a wasp, and then four
    // resonances for the mouth, which they all open and shut together.
    @inline(__always) private mutating func singers(_ breath:Float,_ dt:Float)->V2 {
        songLevel+=(songGate-songLevel)*(dt*(songGate>songLevel ? 140:42))
        if songLevel<0.00002 {return V2.zero}
        songPhase+=songStep
        songPhase-=Self.whole(songPhase)
        let throats:V8=Self.saws(songPhase,songSlope)*Self.parts
        let raw=V2(Self.total(throats.lowHalf),Self.total(throats.highHalf))
        songTilt+=(raw-songTilt)*min(1,dt*9000)
        let body:V2=(songTilt+raw*0.15)*songLevel
        let air:Float=breath*0.13*songLevel
        let feed=V8(lowHalf:V4(repeating:body.x+air),highHalf:V4(repeating:body.y-air))
        let c1=V8(lowHalf:lip1,highHalf:lip1)
        let c2=V8(lowHalf:lip2,highHalf:lip2)
        let c3=V8(lowHalf:lip3,highHalf:lip3)
        let m3:V8=feed-mouthB
        let m1:V8=mouthA*c1+m3*c2
        let m2:V8=mouthB+mouthA*c2+m3*c3
        mouthA=m1*2-mouthA
        mouthB=m2*2-mouthB
        let shape=V4(0.2,0.18,0.12,0.07)
        return V2(dot(m1.lowHalf,shape),dot(m1.highHalf,shape))+body*0.05
    }
    private static var parts:V8 {V8(1,0.9,0.45,0.6,1,0.45,0.9,0.6)}

    // Somebody else's record with a hand on it. A needle only hears movement,
    // so a hand that has stopped makes no noise at all.
    @inline(__always) private mutating func scratch(_ hiss:Float,_ dt:Float)->Float {
        if move==0 && fader<0.0001 {return 0}
        needle+=needleStep
        fader+=(faderTo-fader)*(dt*900)
        let speed:Float=min(abs(needleStep)/dt,8)
        pull+=(min(1,speed*1.4)-pull)*(dt*1200)
        let out:Float=(Self.record(needle,recordHz)+hiss*0.05)*pull*fader
        deckThin+=(out-deckThin)*(dt*900)
        return out-deckThin
    }

    // What is on it, worked out from where the needle is, so a hand can take
    // it any way and at any speed. It says "aah", with a scrape at the front.
    @inline(__always) private static func record(_ place:Float,_ hz:Float)->Float {
        let at:Float=place-floor(place*1.6666667)*0.6
        let turns:Float=at*hz,x:Float=turns-floor(turns)
        let open:Float=min(at*6,1),left:Float=1-x
        let low:Float=sine(x*(2.2+1.2*open)),mid:Float=sine(x*(4.6+1.1*open))
        let hum:Float=(low+0.75*mid+0.4*sine(x*11.6))*left*left
        let grain:Float=at*14000,slot:Float=floor(grain)
        let one:Float=dust(Int32(slot)),two:Float=dust(Int32(slot) &+ 1)
        let fuzz:Float=one+(two-one)*(grain-slot)
        let edge:Float=max(0,1-at*22)*min(at*400,1)
        let swell:Float=min(at*70,1)*min((0.6-at)*7,1)
        return hum*swell*0.9+fuzz*edge*0.6
    }
    @inline(__always) private static func dust(_ n:Int32)->Float {
        var h=UInt32(bitPattern:n) &* 2654435769
        h^=h>>15;h=h &* 2246822519;h^=h>>13
        return Float(h>>8)*1.1920929e-7-1
    }

    // Risers, swells, the end of the world.
    @inline(__always) private mutating func weather(_ white:V4,_ dt:Float)->V2 {
        var out=V2.zero
        if gale != 0 || galeLevel>0.00002 {
            galeLevel+=(galeTo-galeLevel)*(dt*500)
            let blow:V2=V2(white.z,white.w)*(thick*galeLevel)
            let under:V2=galeFilter.pass(blow)
            out+=galeFilter.band*0.3+under*0.05
        }
        if boomLevel>0.00002 {
            boomLevel-=boomLevel*(dt*1.9)
            boomNow+=(boomLevel-boomNow)*(dt*500)
            boomPhase+=boomStep
            boomPhase-=floor(boomPhase)
            let skin:Float=Self.sine(boomPhase)
            out+=V2(repeating:skin*(1.15-0.2*skin*skin)*boomNow*0.3)
        }
        return out
    }
    @inline(__always) private mutating func siren(_ dt:Float)->Float {
        sirenLevel+=(sirenTo-sirenLevel)*(dt*90)
        if sirenLevel<0.00002 {return 0}
        sirenPhase+=sirenStep
        sirenPhase-=floor(sirenPhase)
        let reed:Float=Self.sine(sirenPhase)*1.8
        return reed/(1+abs(reed))*sirenLevel
    }

    // The car park, eight delays into each other, and a tiled room about the
    // size of a van, four more.
    @inline(__always) private mutating func rooms() {
        let share:Float=1/Float(parkSkip)
        let shout:V2=parkIn*share,knock:Float=cellIn*share
        parkIn=V2.zero;cellIn=0

        let at=parkAt,reach=parkTap,keep=parkKeep,damp=parkDamp
        var ears=V8.zero,dull=parkDull
        withUnsafeMutableBytes(of:&park) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let cells=raw.bindMemory(to:Int16.self)
            for i in 0..<8 {
                let back:Float=reach[i]
                let n=Int(back)
                let part:Float=back-Float(n)
                let one=Float(cells[((at-n)&1023)*8+i])
                let two=Float(cells[((at-n-1)&1023)*8+i])
                ears[i]=one+(two-one)*part
            }
            ears*=1.0/16000
            dull+=(ears-dull)*damp
            let held:V8=dull*keep
            let a:V4=held.lowHalf,b:V4=held.highHalf
            let p:V4=(a+b)*0.70710678,q:V4=(a-b)*0.70710678
            let sumP:Float=(p.x+p.y+p.z+p.w)*0.5
            let sumQ:Float=(q.x+q.y+q.z+q.w)*0.5
            let inP:V4=V4(1,-0.8,0.9,0.7)*shout.x+V4(0.7,0.7,-0.5,-0.6)*shout.y
            let inQ:V4=V4(-0.6,0.5,0.7,-0.7)*shout.x+V4(0.8,0.9,-0.7,1)*shout.y
            let backP:V4=(p-V4(repeating:sumP)+inP)*16000
            let backQ:V4=(q-V4(repeating:sumQ)+inQ)*16000
            for i in 0..<4 {
                cells[at*8+i]=Int16(min(32000,max(-32000,backP[i])))
                cells[at*8+4+i]=Int16(min(32000,max(-32000,backQ[i])))
            }
        }
        parkDull=dull
        parkAt=(at+1)&1023
        let near:V4=ears.lowHalf,far:V4=ears.highHalf
        let mid:Float=dot(near,V4(1,-0.9,0.8,-1))+dot(far,V4(0.9,1,-0.8,0.9))
        let wide:Float=dot(near,V4(0.9,1,-0.9,-0.8))+dot(far,V4(1,-0.8,0.9,-1))
        parkSlide=(V2(mid-wide,mid+wide)*0.05-parkOut)*share

        let spot=cellAt,taps=cellTap
        var four=V4.zero,soft=cellDull
        withUnsafeMutableBytes(of:&cell) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let cells=raw.bindMemory(to:Int16.self)
            for i in 0..<4 {
                let from=(spot-Int(taps[i]))&255
                four[i]=Float(cells[from*4+i])
            }
            four*=1.0/16000
            soft+=(four-soft)*0.62
            let mean:Float=(soft.x+soft.y+soft.z+soft.w)*0.5
            let round:V4=(soft-V4(repeating:mean))*0.78
            let back:V4=(round+V4(1,-0.9,0.8,-1)*knock)*16000
            for i in 0..<4 {cells[spot*4+i]=Int16(min(32000,max(-32000,back[i])))}
        }
        cellDull=soft
        cellAt=(spot+1)&255
        let tiles=V2(four.x-four.y*0.8+four.z*0.4,four.w-four.z*0.8+four.y*0.4)
        cellSlide=(tiles*0.4-cellOut)*share
    }

    // A loop of tape, dotted eighths on the left and plain ones on the right.
    @inline(__always) private mutating func spool() {
        let share:Float=1/Float(tapeSkip)
        let given:Float=tapeIn*share
        tapeIn=0
        let at=tapeAt,far=tapeFar,near=tapeNear,again=tapeFeed
        var two:Float=0,dull=tapeDull,thin=tapeThin
        withUnsafeMutableBytes(of:&tape) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let cells=raw.bindMemory(to:Int16.self)
            let one:Float=Float(cells[(at-far)&4095])*(1.0/16000)
            two=Float(cells[(at-near)&4095])*(1.0/16000)
            dull+=(one-dull)*0.5
            thin+=(dull-thin)*0.07
            let back:Float=(given+(dull-thin)*again)*16000
            cells[at]=Int16(min(32000,max(-32000,back)))
        }
        tapeDull=dull;tapeThin=thin
        tapeAt=(at+1)&4095
        tapeSlide=(V2(dull-thin,two*0.8)-tapeOut)*share
    }

    // MARK: Sixteen samples at a time

    @inline(never) private mutating func tend(_ dt:Float,_ scene:Int) {
        if dt != pace {fit(dt)}
        let on=span
        listen(scene)
        if beat>=due {play()}
        beat+=beatStep
        if beat>=Self.loopBeats {
            beat-=Self.loopBeats
            step=0;due=0;pass=(pass+1)&3
            if turnAt>=Self.steps {turnAt-=Self.steps}
        }
        if queue.live != 0 {
            for n in 0..<16 {
                let bit:UInt32=1<<UInt32(n)
                if queue.live&bit==0 {continue}
                queue.wait[n]-=on
                if queue.wait[n]>0 {continue}
                queue.live &= ~bit
                let force=queue.hard[n],tone=queue.tone[n]
                if let thing=Hit(rawValue:queue.what[n]) {hit(thing,force,tone)}
            }
        }
        if slaps>0 {
            // A vibraslap, which is a box of loose teeth.
            slapWait-=on
            if slapWait<=0 {
                slapWait+=0.021+0.0007*Float(24-slaps)
                let tooth:Float=0.72+0.05*luck()
                hit(.wood,0.035*Float(slaps),tooth)
                slaps-=1
            }
        }
        harp.tidy(on,dt)
        skins.tidy(on);tins.tidy(on)

        sway+=V4(5.7,0.13,0.41,6.4)*on
        sway-=floor(sway)
        let wander:V4=Self.sine(sway)

        var to=page.desk
        if running {
            // The run up has to be heard, wherever it starts from.
            to.kitCut=max(to.kitCut,12)
            to.kit=max(to.kit,0.8)
        }
        desk.slide(to,min(1,on*9))
        sag+=(sagTo-sag)*min(1,on*9)
        let up:Float=(1-0.8*sag)*dt

        if subLeft>0 {
            subLeft-=on
            if subLeft<=0 {subGate=0}
        }
        subHz+=(subTo-subHz)*min(1,on*subGlide)
        subStep=subHz*up
        teethOpen-=teethOpen*min(1,on*7)
        teethStep=V4(0.9958,1.0044,1.0002,2.0035)*(subHz*up)
        teethSlope=V4(repeating:1)/teethStep
        let chew:Float=0.45+1.1*teethOpen+0.25*wander.z
        teethFilter.set(60+desk.growlCut*1000*chew,0.7,dt)

        stabOpen-=stabOpen*min(1,on*11)
        stabBend-=stabBend*min(1,on*80)
        stabStep=stabHz*(up*(1+0.06*stabBend))
        stabSlope=V8(repeating:1)/stabStep
        stabFilter.set(280+desk.stabCut*1000*(0.2+0.8*stabOpen),0.8,dt)

        if leadLeft>0 {
            leadLeft-=on
            if leadLeft<=0 {leadGate=0}
        }
        leadHz+=(leadTo-leadHz)*min(1,on*42)
        leadBend-=leadBend*min(1,on*16)
        // It leans into every note from underneath and shakes when it gets there.
        let shake:Float=1+0.007*wander.x-0.14*leadBend
        leadStep=Self.pairs*(leadHz*shake*up)
        leadSlope=V8(repeating:1)/leadStep
        leadFilter.set(300+desk.leadCut*1000*(1-0.4*leadBend),0.8,dt)

        padHz+=(padTo-padHz)*min(1,on*20)
        let drunk:V4=wander*0.0012
        let sour=V4(drunk.y,drunk.z,-drunk.y,drunk.w*0.3)
        padStep=V8(lowHalf:padHz*(V4(repeating:0.998)+sour),
                   highHalf:padHz*(V4(repeating:1.0021)-sour))*up
        padSlope=V8(repeating:1)/padStep
        padFilter.set(desk.padCut*1000*(1+0.3*wander.y),0.9,dt)

        if songWait>0 {
            // Lips together, and then not.
            songWait-=on
            if songWait<=0 {songGate=songForce}
        }
        if songLeft>0 {
            songLeft-=on
            if songLeft<=0 {songGate=0;songWait=0}
        }
        songAge=min(songAge+on,10)
        songHz+=(songTo-songHz)*min(1,on*55)
        let warm:Float=min(max((songAge-0.16)*4,0),1)*0.0065
        let quiver:V4=V4(wander.x,wander.w,-wander.x,wander.w)*warm
        let here:V4=songHz*(V4(repeating:0.9985)+quiver)
        let there:V4=songHz*(V4(1.0024,1.0017,1.0028,1.002)+quiver)
        songStep=V8(lowHalf:here,highHalf:there)*up
        songSlope=V8(repeating:1)/songStep
        mouth+=(mouthTo-mouth)*min(1,on*34)
        smile(dt)

        if move != 0 {
            moveAge+=on
            let u:Float=moveAge/moveLong
            if u>=1 {
                move=0;faderTo=0;needleStep=0
            } else {
                let hand:V2=Self.hand(move,u,moveAge)
                needleStep=(hand.x-needle)*0.0625
                faderTo=hand.y
            }
        }
        blow(on,wander)
        stone.settle()

        if bankStale {tuneBank()}
        kitFilter.set(desk.kitCut*1000,0.9,dt)
        kitOpen=min(1,max(0,(desk.kitCut-9)*0.17))
        // The walls breathe a bit, or eight delays start to sing.
        let breath=V4(wander.y,-wander.z,wander.z,-wander.y)*4
        parkTap=parkLong+V8(lowHalf:breath,highHalf:V4(breath.w,breath.x,breath.y,breath.z))
        let life:Float=max(desk.time,0.2)
        for i in 0..<8 {parkKeep[i]=exp(-6.9*Self.wall(i)/life)}
        parkDamp+=(page.damp-parkDamp)*min(1,on*5)
        tapeFeed+=(page.dub-tapeFeed)*min(1,on*8)
        glue=1.18/(1+26*power).squareRoot()
        blinker-=blinker*min(1,on*9)
        Self.still(&blinker)
        blinker=simd_max(blinker,lit)
        settle()
    }

    // Filters and envelopes left on their own never quite get to nothing, and
    // some processors take that badly.
    private mutating func settle() {
        Self.still(&puff);Self.still(&gust)
        Self.still(&bankA);Self.still(&bankB)
        Self.still(&kick);Self.still(&drift);Self.still(&crushed)
        if abs(seam)<1e-9 {seam=0}
        if pump<1e-9 {pump=0}
        if grab<1e-9 {grab=0}
        if abs(tapeThin)<1e-9 {tapeThin=0}
        if abs(tapeDull)<1e-9 {tapeDull=0}
        Self.still(&parkDull);Self.still(&cellDull)
        kitFilter.settle()
        tellyTop.settle();tellyLow.settle()
        if power<1e-12 {power=0}
        if subLevel<1e-9 {subLevel=0}
        if stabAmp<1e-9 {stabAmp=0}
        if stabGain<1e-9 {stabGain=0}
        if leadLevel<1e-9 {leadLevel=0}
        if padLevel<1e-9 {padLevel=0}
        if teethOpen<1e-9 {teethOpen=0}
        if stabOpen<1e-9 {stabOpen=0}
        if stabBend<1e-9 {stabBend=0}
        if leadBend<1e-9 {leadBend=0}
        if sag<1e-9 {sag=0}
        Self.still(&teethThin);Self.still(&leadThin)
        if songLevel<1e-9 {songLevel=0}
        Self.still(&songTilt);Self.still(&mouthA);Self.still(&mouthB)
        if fader<1e-9 {fader=0}
        if pull<1e-9 {pull=0}
        if abs(deckThin)<1e-9 {deckThin=0}
        if galeLevel<1e-9 {galeLevel=0}
        if boomLevel<1e-9 {boomLevel=0}
        if boomNow<1e-9 {boomNow=0}
        if sirenLevel<1e-9 {sirenLevel=0}
    }

    // How open the mouth is, in Hz, turned into three numbers for each of its
    // four resonances. Small people have small mouths.
    private mutating func smile(_ dt:Float) {
        let narrow=V4(0.22,0.19,0.16,0.18)
        let hz:V4=simd_min(mouth*(songSize*dt),V4(repeating:0.4))
        let x:V4=hz*Float.pi
        let g:V4=x*(V4(repeating:1)+x*x*0.42)
        lip1=V4(repeating:1)/(V4(repeating:1)+g*(g+narrow))
        lip2=g*lip1
        lip3=g*lip2
    }
    private static func vowel(_ i:Int)->V4 {
        switch i {
        case 0:return V4(780,1240,2650,3600)    // ah
        case 1:return V4(380,920,2500,3450)     // oo
        case 2:return V4(620,1950,2700,3700)    // eh
        case 3:return V4(270,780,2250,3250)     // shut, for a b
        case 4:return V4(300,1750,2650,3500)    // shut, for a d
        default:return V4(540,980,2550,3500)    // oh
        }
    }

    // Where the hand has got to, in seconds of record, and whether the fader
    // is open.
    private static func hand(_ move:Int,_ u:Float,_ age:Float)->V2 {
        let swing:Float=1-sine(u+0.25)
        switch move {
        case 1:return V2(0.09*swing,1)
        case 2:return V2(0.1*swing,abs(u-0.5)<0.11 ? 0:1)
        case 3:
            let gate:Float=u*6
            return V2(0.02+0.3*u,gate-floor(gate)<0.5 ? 1:0)
        case 4:return V2(0.24*u*(2-u),u<0.9 ? 1:0)
        case 5:return V2(age,u<0.86 ? 1:0)
        case 6:
            let click:Float=u*3
            return V2(0.1*swing,u>0.2 && click-floor(click)<0.16 ? 0:1)
        case 7:return V2(0.35-age*(0.6+5*age),u<0.92 ? 1:0)
        case 8:
            // Thirty-one thousandths of a second, again and again, moving on
            // slowly. It is how you made things longer in 1993.
            let grain:Float=age-floor(age*32.258)*0.031
            return V2(0.05+0.3*u+grain,grain<0.003 || u>0.95 ? 0:1)
        default:return V2(0.05+0.024*sine(u*5),1)
        }
    }
    private mutating func start(_ which:Int,_ steps:Float) {
        move=which;moveAge=0
        moveLong=max(steps,1)*Self.stepTime
        recordHz=pitch(57)
        if fader<0.01 {needle=Self.hand(which,0,0).x}
    }

    // gale: 1 a swell, 2 a riser, 3 between stations, 4 a fall.
    private mutating func blow(_ on:Float,_ wander:V4) {
        if gale != 0 {
            galeAge+=on
            let u:Float=galeAge/galeLong
            var hz:Float=1000,loose:Float=1
            if u>=1 {gale=0;galeTo=0}
            switch gale {
            case 0:break
            case 1:
                galeTo=galeForce*u*u*u
                hz=1500+6500*u;loose=1.2
            case 2:
                galeTo=galeForce*(0.12+0.88*u*u)
                hz=260*exp(3.3*u);loose=0.4
            case 3:
                galeTo=galeForce*(0.7+0.3*wander.w)
                hz=1700+1400*Self.sine(galeAge*2.7)
                loose=0.3
            default:
                galeTo=galeForce*(1-u)*(1-u)
                hz=6500*exp(-3*u);loose=0.8
            }
            if gale != 0 {galeFilter.set(hz,loose,pace)}
        }
        boomHz+=(31-boomHz)*min(1,on*5)
        boomStep=boomHz*pace
        if sirenTo>0 {
            sirenAge+=on
            // Up, up, up, and never quite the same height.
            let climb:Float=sirenAge*5.4
            let part:Float=climb-floor(climb)
            sirenStep=sirenHz*(0.75+0.75*part*part)*pace
            if sirenAge>0.74 {sirenTo=0}
        }
        galeFilter.settle()
    }
    private mutating func sweep(_ kind:Int,_ seconds:Float,_ force:Float) {
        gale=kind;galeAge=0;galeLong=max(seconds,0.05);galeForce=force
    }
    private mutating func boom(_ force:Float) {
        boomLevel=max(boomLevel,force)
        boomHz=92;boomPhase=0
    }
    private mutating func ring(_ till:Float) {
        // Drawer, bell, bell, change.
        hit(.rim,0.7*till,0.6)
        hit(.till,0.9*till,1)
        queue.add(.till,0.085,0.9*till,1.26)
        queue.add(.wood,0.11,0.3*till,1.7)
        queue.add(.wood,0.15,0.22*till,1.45)
        queue.add(.wood,0.2,0.18*till,1.85)
    }

    // The concrete wants to be whatever the chord is, over four octaves.
    private mutating func tuneStone() {
        for i in 0..<16 {
            let level=i>>2
            let hz:Float=pitch(harmony.notes[i&3]+12*Float(level)-12)
            stone.turn[i]=2*sin(Float.pi*min(hz*pace,0.4))
            stone.keep[i]=exp(-pace*(0.9+0.6*Float(level)))
        }
    }
    private static var grain:V16 {
        V16(lowHalf:V8(1,-0.9,0.8,-0.9,0.8,0.7,-0.8,0.7),
            highHalf:V8(0.5,-0.5,0.45,0.5,-0.3,0.3,0.28,-0.3))
    }
    // Two of these make one pulse, and the second pair is an octave down.
    private static var pairs:V8 {V8(1,1.0017,0.5,0.50115,1.0068,1.0087,1.9944,1.9985)}

    // Everything that depends on the sample rate and nothing else.
    @inline(never) private mutating func fit(_ dt:Float) {
        pace=dt;span=dt*16
        beatStep=Double(dt)*16*(Self.bpm/60)
        // Noise is thinner when there is more top end to spread it over.
        thick=(0.0000208333/dt).squareRoot()
        puffRate=V8(19,21,68,10,1.7,1.6,38,26)*dt
        gustRate=V8(3000,4000,6000,6000,900,900,260,3000)*dt
        gustRate.clamp(lowerBound:V8.zero,upperBound:V8(repeating:0.9))
        rattleStep=V8(2053,2437,3119,3677,4327,5119,6211,7393)*dt
        bankStale=true
        parkSkip=max(1,Int((1/(dt*24100)).rounded(.up)))
        let rate:Float=1/(dt*Float(parkSkip))
        for i in 0..<8 {parkLong[i]=max(Self.wall(i)*rate,8)}
        cellTap=SIMD4<Int32>(Int32(0.0031*rate),Int32(0.0047*rate),
                             Int32(0.0067*rate),Int32(0.0091*rate))
        for i in 0..<4 {cellTap[i]=max(cellTap[i],1)}
        tapeSkip=max(1,Int((1/(dt*12500)).rounded(.up)))
        let slow:Float=1/(dt*Float(tapeSkip)),quarter=Float(60/Self.bpm)
        tapeFar=Int(quarter*0.75*slow);tapeNear=Int(quarter*0.5*slow)
        tuneStone()
        tellyTop.set(3900,0.8,dt);tellyLow.set(330,0.9,dt)
        // Where everybody stands.
        skins.stand(0,0);skins.stand(1,0.25);skins.stand(2,-0.45);skins.stand(3,0.4)
        tins.stand(0,-0.4);tins.stand(1,0.35);tins.stand(2,0.2);tins.stand(3,-0.5)
    }
    private static func wall(_ i:Int)->Float {
        switch i {
        case 0:return 0.0201
        case 1:return 0.0233
        case 2:return 0.0263
        case 3:return 0.0291
        case 4:return 0.0317
        case 5:return 0.0353
        case 6:return 0.0383
        default:return 0.0409
        }
    }
    private mutating func tuneBank() {
        bankStale=false
        var x:V8=bankHz*pace
        x.clamp(lowerBound:V8.zero,upperBound:V8(repeating:0.4))
        x*=Float.pi
        let g:V8=x*(V8(repeating:1)+x*x*0.42)
        bank1=V8(repeating:1)/(V8(repeating:1)+g*(g+Self.bankLoose))
        bank2=g*bank1
        bank3=g*bank2
    }

    // Somebody wants another scene. Getting going waits for the bar line, with
    // a run up to it, and everything else goes on the next beat. Hiding is now.
    private mutating func listen(_ scene:Int) {
        let asked=Self.known(scene)
        if asked==next {return}
        // A riser with nowhere left to go comes back down.
        if running {sweep(4,0.4,0.3)}
        next=asked;running=false
        if next==now {turnAt = -1;return}
        if next==4 {
            turnAt=step
        } else if next==2 || next==3 || next==6 {
            turnAt=(step+15)&(~15)
            running=true
            let wait:Double=(Double(turnAt)*0.25-beat)*60/Self.bpm
            sweep(2,Float(max(wait,0.1)),0.8)
            start(2,2)
        } else {
            turnAt=(step+3)&(~3)
            sweep(4,0.5,0.5)
        }
    }

    // Here we are, then. Whoever was holding a note lets go of it.
    private mutating func arrive() {
        now=next;turnAt = -1
        fresh=true;running=false;slot = -1
        harp.hush()
        subGate=0;subLeft=0
        leadGate=0;leadLeft=0
        songGate=0;songLeft=0;songWait=0
        stabRate=max(stabRate,20*pace)
        sagTo=0;sirenTo=0
        lit=V2.zero
        switch now {
        case 0:sweep(3,0.37,0.5)
        case 1:boom(0.5)
        case 2:hit(.crash,0.8,1);boom(0.7)
        case 3:hit(.crash,1,1);boom(1)
        case 4:
            // The needle comes off, and it all goes on without you.
            boom(1);start(7,8)
        case 5:hit(.splash,0.7,1)
        default:hit(.crash,0.9,1);boom(0.8)
        }
    }

    // Runs once a sixteenth.
    @inline(never) private mutating func play() {
        let at=step&15
        let turning=step==turnAt
        if turning {arrive()}
        if at==0 {
            bar=step>>4;sagTo=0
            if (bar&7)==0 && !turning {fresh=false}
        }
        if at==0 || turning {
            page=Self.page(now,bar,pass,fresh)
            key=Float(page.gear)
            // Coming out of the telly is the one thing that is not gentle.
            if page.desk.telly==0 {desk.telly=0}
            if turning {catchUp(at)}
        }
        playChord(at)
        if running {runUp(at)} else {playBreak(at)}
        playKit(at)
        playBass(at)
        playTune(at)
        playBand(at)
        playTricks(at)
        step+=1
        let late:Double=(step&1)==0 ? 0:page.lean
        due=step<Self.steps ? Double(step)*0.25+late:Double.infinity
    }

    // Joining halfway through a bar, so find out what the chord is.
    private mutating func catchUp(_ at:Int) {
        for i in stride(from:at,through:0,by:-1) {
            let c=Self.digit(page.chord,i)
            if c>0 {harmony=Self.chord(c);break}
        }
        spreadOut()
    }
    private mutating func playChord(_ at:Int) {
        let c=Self.digit(page.chord,at)
        if c>0 {
            harmony=Self.chord(c)
            spreadOut()
        }
    }
    // The pads slide over to wherever the chord has gone, and the walls agree.
    private mutating func spreadOut() {
        for i in 0..<4 {padTo[i]=pitch(harmony.notes[i])}
        if pace>0 {tuneStone()}
    }

    private mutating func playBass(_ at:Int) {
        let d=Self.digit(page.bass,at)
        if d==0 {return}
        if d==15 {subGate=0;subLeft=0;return}
        let note=Float(26+d),long:Float=Float(Self.gap(page.bass,at))*Self.stepTime
        subTo=pitch(note)
        if subLevel<0.05 {subHz=subTo}
        subGate=1;teethOpen=1
        switch page.low {
        case 0:
            subLeft=long*0.7
            harp.strike(.pluck,pitch(note+12),0.95,0.05,long*0.85,pace)
        case 2:
            subLeft=min(long*0.8,0.17)
            harp.strike(.pump,pitch(note+12),0.85,-0.1,min(long*0.8,0.2),pace)
        case 4:
            subLeft=long*0.92
            harp.strike(.pluck,pitch(note+12),0.5,0.05,long*0.9,pace)
        default:
            subLeft=long*0.93
        }
    }

    // The break, two bars of it, as it was played. It is mine, nobody has ever
    // sampled it before. The second snare in the second bar comes too early and
    // the third one has to run to catch up.
    private static var boots:(Row,Row) {(0xF009_0000_50D0_0000,0xE009_00A0_000C_0007)}
    private static var snares:(Row,Row) {(0x0020_F014_0300_E025,0x0100_F204_03B0_0E40)}
    private static var hats:(Row,Row) {(0x9050_7050_9050_70C0,0x9050_7050_9030_C050)}

    // And the scissors. Each slice cuts off whatever was still ringing.
    private mutating func playBreak(_ at:Int) {
        if page.chop==0 {slot = -1;return}
        let jump=Self.digit(page.chop,at)
        if jump>0 {
            slot=(jump-1)*2
            let turned=Self.digit(page.tone,at)
            bend=turned==0 ? 1:exp(Float(turned-8)*0.057762265)
            puff*=V8(0.4,0.4,0.3,0.3,1,1,1,0.5)
        } else if slot>=0 {
            slot=(slot+1)&31
        } else {
            return
        }
        let second=slot>15,s=slot&15,tone:Float=1.1*bend
        let boot=Self.digit(second ? Self.boots.1:Self.boots.0,s)
        let snare=Self.digit(second ? Self.snares.1:Self.snares.0,s)
        let hat=Self.digit(second ? Self.hats.1:Self.hats.0,s)
        let many=min(Self.digit(page.rush,at),8)
        if many>1 {
            // The same slice again and again before the next eighth is up.
            let between:Float=2*Self.stepTime/Float(many)
            let what:Hit=boot>snare ? Hit.boot:Hit.snare
            for i in 0..<many {
                let along:Float=Float(i)/Float(many)
                let wait:Float=between*Float(i),force:Float=0.55+0.4*along
                queue.add(what,wait,force,tone*(1+0.12*along))
            }
            return
        }
        // Where he actually landed, which is never quite on it, and is the same
        // every time, because it is a record.
        let late:Float=Self.toss(slot,3)*0.005
        if boot>0 {hit(.boot,Float(boot)/15,tone)}
        if snare>6 {
            hit(.snare,Float(snare)/15,tone)
        } else if snare>0 {
            queue.add(.snare,late,Float(snare)/13,tone*0.97)
        }
        if hat>11 {
            hit(.wash,0.75,tone)
        } else if hat>0 {
            queue.add(.tick,late*0.6,Float(hat)/13,tone)
        }
    }

    // Somebody has put their foot down, so this bar is a run up to the next.
    private mutating func runUp(_ at:Int) {
        let left=max(turnAt-step,0)
        let force:Float=max(0.35,1-0.07*Float(left))
        let tone:Float=1.05+0.03*Float(16-min(left,16))
        if left<=6 || (at&1)==0 {hit(.snare,force*0.8,tone)}
        if left<=2 {queue.add(.snare,Self.stepTime*0.5,force*0.7,tone*1.05)}
        if (at&3)==0 {hit(.boot,force,1)}
    }

    private mutating func playKit(_ at:Int) {
        let big=Self.digit(page.kick,at)
        if big>0 {hit(.drum,Float(big)/15,1)}
        let back=Self.digit(page.snare,at)
        if back>9 {
            hit(.clap,Float(back-9)/6,1)
        } else if back>0 {
            hit(.snare,Float(back)/9,1.04)
        }
        let hat=Self.digit(page.hat,at)
        switch hat {
        case 0:break
        case 1...5:hit(.tick,0.15+0.15*Float(hat),1)
        case 6...9:hit(.shake,0.2+0.2*Float(hat-5),1)
        case 10...12:hit(.wash,0.35+0.2*Float(hat-9),1)
        default:hit(.ride,0.3+0.22*Float(hat-12),1)
        }
        let bit=Self.digit(page.perc,at)
        switch bit {
        case 1:hit(.rim,0.45,1)
        case 2:hit(.rim,0.9,1)
        case 3:hit(.high,0.45,1)
        case 4:hit(.high,0.9,1)
        case 5:hit(.low,0.45,1)
        case 6:hit(.low,0.9,1)
        case 7:hit(.bell,0.7,1)
        case 8:hit(.wood,0.7,1)
        case 9:hit(.jingle,0.8,1)
        case 10:
            hit(.high,0.4,1.03)
            queue.add(.high,Self.stepTime*0.5,0.7,1)
        case 11:
            hit(.low,0.4,1.03)
            queue.add(.low,Self.stepTime*0.5,0.7,1)
        case 12:slaps=24;slapWait=0
        case 13:hit(.on,0.9,1)
        case 14:hit(.off,0.8,1)
        case 15:drip()
        default:break
        }
    }
    // Water, always on one of the notes the concrete likes.
    private mutating func drip() {
        let which=Int(luck()*3.99)&3
        let side:Float=1.4*luck()-0.7,force:Float=0.5+0.5*luck()
        let hz:Float=pitch(harmony.notes[which]+24)
        tins.stand(3,side)
        hit(.drip,force,hz*0.001)
    }

    private mutating func hit(_ what:Hit,_ force:Float,_ tone:Float) {
        switch what {
        case .boot:
            seam+=kickTone;kickPhase=0
            kickLow=57*tone;kickSpan=150*tone
            kick=V4(0.3*force,1,0.13*force,max(kick.w,force*0.85))
            kickRate=V4(14,44,260,10)*pace
            flash(force,0)
        case .drum:
            seam+=kickTone;kickPhase=0
            kickLow=46*tone;kickSpan=190*tone
            kick=V4(0.36*force,1,0.18*force,max(kick.w,force))
            kickRate=V4(8.5,34,300,8)*pace
            flash(force,0)
        case .snare:
            bankHz[0]=1750*tone;bankHz[1]=4300*tone;bankStale=true
            puff[0]=max(puff[0],force);puff[1]=max(puff[1],force)
            skins.strike(0,Self.shell,force,tone,pace)
            if force>0.5 {flash(0,force)}
        case .tick:
            puff[2]=max(puff[2],force);puff[3]*=0.15
        case .wash:
            puff[3]=max(puff[3],force);puffRate[3]=9*pace
        case .ride:
            puff[3]=max(puff[3],force*0.5);puffRate[3]=5*pace
            tins.strike(2,Self.rideBell,force,1,pace)
        case .clap:
            puff[7]=max(puff[7],force*0.7)
            queue.add(.hand,0.011,force*0.8,1);queue.add(.hand,0.023,force,1)
            flash(0,force)
        case .hand:
            puff[7]=max(puff[7],force)
        case .crash:
            puff[4]=max(puff[4],force);puff[5]=max(puff[5],force*0.95)
            puffRate[4]=1.7*pace;puffRate[5]=1.6*pace
        case .splash:
            puff[4]=max(puff[4],force*0.6);puff[5]=max(puff[5],force)
            puffRate[4]=5*pace;puffRate[5]=4.6*pace
        case .rim:skins.strike(1,Self.rimshot,force,tone,pace)
        case .high:
            skins.strike(2,Self.congaHigh,force,tone,pace)
            puff[7]=max(puff[7],force*0.2)
        case .low:
            skins.strike(3,Self.congaLow,force,tone,pace)
            puff[7]=max(puff[7],force*0.14)
        case .bell:tins.strike(0,Self.cowbell,force,tone,pace)
        case .wood:tins.strike(1,Self.claves,force,tone,pace)
        case .on:
            tins.strike(1,Self.relay,force,1,pace)
            lit=V2(1,0)
        case .off:
            tins.strike(1,Self.relay,force,0.78,pace)
            lit=V2.zero
        case .drip:tins.strike(3,Self.water,force,tone,pace)
        case .shake:puff[6]=max(puff[6],force)
        case .jingle:
            puff[6]=max(puff[6],force)
            tins.strike(2,Self.rideBell,force*0.8,1.31,pace)
        case .till:tins.strike(2,Self.bells,force,tone,pace)
        }
    }
    private mutating func lamp(_ left:Float,_ right:Float) {
        blinker=SIMD2<Float>(max(blinker.x,left),max(blinker.y,right))
    }
    // The drums only get the lamps when they are really playing. In the garage
    // it is the key fob's go, and in hiding it is the indicator's.
    private mutating func flash(_ left:Float,_ right:Float) {
        if now==2 || now==3 || now==6 {lamp(left,right)}
    }

    private mutating func playTune(_ at:Int) {
        let d=Self.digit(page.tune,at)
        if d==15 {
            leadGate=0;leadLeft=0
            songGate=0;songLeft=0;songWait=0
        } else if d>0 {
            let long:Float=Float(Self.gap(page.tune,at))*Self.stepTime
            speak(d,page.cast,long*0.94,1)
        }
        let b=Self.digit(page.beep,at)
        if b>0 {
            speak(b,page.reply,0.11,1)
            if now != 4 {lamp(1,1)}
        }
        let u=Self.digit(page.under,at)
        if u>0 && u<15 {
            let long:Float=Float(Self.gap(page.under,at))*Self.stepTime
            let force:Float=(at&3)==0 ? 0.5:0.4
            harp.strike(page.second,pitch(Float(50+u)),force,0.35,long,pace)
        }
    }

    // One note of the tune, by whoever has been given it.
    private mutating func speak(_ d:Int,_ who:Int,_ long:Float,_ force:Float) {
        let note=Float(62+d)
        if who&Who.vibes != 0 {
            harp.strike(.vibes,pitch(note+12),0.75*force,-0.25,long+0.4,pace)
        }
        if who&Who.glock != 0 {
            harp.strike(.glock,pitch(note+24),0.32*force,0.3,1.2,pace)
        }
        if who&Who.piano != 0 {
            harp.strike(.piano,pitch(note),0.6*force,-0.15,long,pace)
            harp.strike(.piano,pitch(note+12),0.65*force,0.15,long,pace)
        }
        if who&Who.tines != 0 {
            harp.strike(.tines,pitch(note),0.8*force,-0.1,long+0.15,pace)
        }
        if who&Who.chime != 0 {
            harp.strike(.chime,pitch(note),0.8*force,0.2,2.6,pace)
        }
        if who&Who.organ != 0 {
            harp.strike(.organ,pitch(note),0.42*force,0.2,long,pace)
        }
        if who&Who.horn != 0 {
            // Two horns, like any car has, and the other one is in the chord.
            let other=Self.below(Int(note),harmony)
            harp.strike(.horn,pitch(note),0.42*force,0.3,min(long,0.12),pace)
            harp.strike(.horn,pitch(Float(other)),0.36*force,0.3,min(long,0.12),pace)
        }
        if who&Who.fob != 0 {
            harp.strike(.fob,pitch(note+24),0.2*force,0.55,0.055,pace)
        }
        if who&Who.rave != 0 {
            let low:Float=note-12
            stab(V4(low,low+3,low+7,low+12),force,long>0.3 ? 5:11)
        }
        if who&Who.stabs != 0 {
            let one=Self.below(Int(note),harmony)
            let two=Self.below(one,harmony)
            let three=Self.below(two,harmony)
            stab(V4(Float(three),Float(two),Float(one),note),force,long>0.3 ? 5:11)
        }
        if who&Who.hoover != 0 {
            leadTo=pitch(note)
            if leadLevel<0.05 {leadHz=leadTo}
            leadGate=force;leadLeft=long;leadBend=1
        }
        if who&Who.hands != 0 {hit(.clap,0.8*force,1)}
        if who&Who.heart != 0 {hit(.drum,0.5*force,0.9)}
        if who&Who.choir != 0 {
            // "Ba" on anything with room for it and "da" in between.
            let word=page.soft ? (long>0.3 ? 4:2):(long>0.3 ? 0:1)
            sing(note,word,0.95*force,long,1)
        }
        if who&Who.squeak != 0 {
            sing(note+12,long>0.3 ? 5:1,0.9*force,long,1.3)
        }
    }

    // kind: 0 ba, 1 da, 2 doo, 3 aah, 4 ooh, 5 yow. size is how much smaller
    // than a person they are.
    private mutating func sing(_ top:Float,_ kind:Int,_ force:Float,_ long:Float,_ size:Float) {
        let one=Self.below(Int(top),harmony),two=Self.below(one,harmony)
        let four=V4(top,Float(one),Float(two),top-12)
        for i in 0..<4 {songTo[i]=pitch(four[i])}
        if songLevel<0.06 {songHz=songTo*0.965}
        songForce=force;songLeft=long;songAge=0;songSize=size
        songGate=0.08;songWait=0.014
        switch kind {
        case 0:mouth=Self.vowel(3);mouthTo=Self.vowel(0)
        case 1:mouth=Self.vowel(4);mouthTo=Self.vowel(0)
        case 2:mouth=Self.vowel(4);mouthTo=Self.vowel(1)
        case 3:mouthTo=Self.vowel(0);songGate=force;songWait=0
        case 4:mouthTo=Self.vowel(1);songGate=force;songWait=0
        default:mouth=Self.vowel(2);mouthTo=Self.vowel(5)
        }
    }

    private mutating func stab(_ notes:V4,_ force:Float,_ fall:Float) {
        for i in 0..<4 {
            let hz:Float=pitch(notes[i])
            stabHz[i]=hz*0.9974
            stabHz[i+4]=hz*1.0033
        }
        stabAmp=force;stabRate=fall*pace
        stabOpen=1;stabBend=1
    }

    private mutating func playTricks(_ at:Int) {
        let which=Self.digit(page.cut,at)
        if which>0 && which<10 {
            let room=Self.gap(page.cut,at)
            var steps=2
            switch which {
            case 3,4,9:steps=4
            case 5,7,8:steps=8
            default:break
            }
            start(which,Float(min(steps,room)))
        }
        let toEnd:Float=Float(16-at)*Self.stepTime
        let trick=Self.digit(page.fx,at)
        switch trick {
        case 0:break
        case 1:hit(.crash,0.85,1)
        case 2:hit(.crash,1,1);boom(1)
        case 3:sweep(1,toEnd,0.7)
        case 4:sweep(2,toEnd+16*Self.stepTime,0.8)
        case 5,6:
            sirenAge=0;sirenTo=1
            sirenHz=pitch(trick==5 ? 69:76)
        case 7:boom(0.8)
        case 8:ring(1)
        case 9:sweep(4,0.7,0.6)
        case 10:sweep(3,0.37,0.6)
        case 11:desk.telly=1
        case 12:sagTo=1
        case 13:hit(.splash,0.7,1)
        case 14:
            harp.hush()
            subGate=0;subLeft=0
            leadGate=0;leadLeft=0
            songGate=0;songLeft=0;songWait=0
            stabRate=60*pace
        default:break
        }
    }

    private mutating func playBand(_ at:Int) {
        let voice=Self.digit(page.sing,at)
        if voice==15 {
            songGate=0;songLeft=0;songWait=0
        } else if voice>0 {
            let long:Float=Float(Self.gap(page.sing,at))*Self.stepTime
            let force:Float=0.6+0.17*Float((voice-1)%3)
            let kind=voice<4 ? 0:(voice<7 ? 2:(voice<10 ? 3:(voice<13 ? 4:5)))
            let held:Float=voice<7 ? min(long,0.16):long*0.97
            // Anybody shouting is an octave up and about nine years old.
            let up:Float=voice>12 ? 12:0,size:Float=voice>12 ? 1.25:1
            sing(harmony.notes.w+up,kind,force,held,size)
        }
        let s=Self.digit(page.stab,at)
        if s==15 {
            stabRate=60*pace
        } else if s>0 && s<10 {
            let force:Float=0.55+0.2*Float((s-1)%3)
            stab(harmony.notes,force,s<4 ? 14:(s<7 ? 7:3))
        }
        let d=Self.digit(page.comp,at)
        switch d {
        case 0:break
        case 1...9:
            let force:Float=0.3+0.13*Float((d-1)%3)
            let held:Float=d<4 ? 0.085:(d<7 ? 0.28:Float(Self.gap(page.comp,at))*Self.stepTime)
            for i in 0..<4 {
                let side:Float=0.2*Float(i)-0.5
                harp.strike(page.band,pitch(harmony.notes[i]),force,side,held,pace)
            }
        case 10...13:
            harp.strike(page.band,pitch(harmony.notes[d-10]),0.5,0.2*Float(d-11),0.4,pace)
        case 14:
            harp.strike(page.band,pitch(harmony.root+12),0.6,-0.2,0.3,pace)
        default:harp.hush()
        }
    }

    // The next note of the chord under this one, and never the one next door.
    // A note that is not in the chord is on its way to the one above it, so
    // everybody else slides in from underneath as well.
    private static func below(_ note:Int,_ chord:Chord)->Int {
        var mask=1<<(Int(chord.root)%12)
        for i in 0..<4 {mask|=1<<(Int(chord.notes[i])%12)}
        let missing=(mask>>(note%12))&1==0
        let passing=missing && (mask>>((note+1)%12))&1 != 0
        let from=passing ? note+1:note
        for k in 3...9 where (mask>>((from-k)%12))&1 != 0 {
            return passing ? from-k-1:from-k
        }
        return note-12
    }

    // A MIDI number to Hz, in whatever gear we are in.
    @inline(__always) private func pitch(_ note:Float)->Float {
        440*exp((note-69+key)*0.057762265)
    }

    // MARK: Instruments

    // One partial of one note: how many times the note it is, how loud, and how
    // fast it dies per second.
    private static func partial(_ kind:Patch,_ i:Int,_ hz:Float,_ force:Float)->V4 {
        let n=Float(i+1),life:Float=0.6+hz*0.0014
        switch kind {
        case .piano:
            // Ten partials, then a second string for the first six, a bit sharp.
            let other=i>9
            let m:Float=other ? n-10:n
            let r:Float=m*(1+0.0002*m*m)*(other ? 1.0011:1)
            let f:Float=hz*r
            let reach:Float=abs(sin(Float.pi*m*0.13))/(0.35+0.65*m)
            let felt:Float=exp(-f/(1500+3600*force))
            let loud:Float=reach*felt*(other ? 0.8:1.2)
            let fall:Float=1+0.0014*hz+0.45*m+0.0006*f
            return V4(r,loud,fall,0)
        case .nylon:
            let f:Float=hz*n
            let reach:Float=abs(sin(Float.pi*n*0.21))/n
            let loud:Float=1.4*reach*exp(-f/(1300+1500*force))
            let fall:Float=2.6+0.7*n+0.0013*f
            return V4(n,loud,fall,0)
        case .pluck:
            let f:Float=hz*n
            let reach:Float=abs(sin(Float.pi*n*0.17))/n
            let loud:Float=1.8*reach*exp(-f/(450+700*force))
            let fall:Float=1.4+0.35*n+0.0022*f
            return V4(n,loud,fall,0)
        case .horn:
            // The first thirteen are the horn and the last three are the other
            // horn, bolted on next to it and not quite the same.
            if i>12 {return V4((n-13)*1.006,0.3/(n-13),0,0)}
            let x:Float=(hz*n-1250)/800
            let shape:Float=0.3+1/(1+x*x)
            let loud:Float=shape*0.9/(0.5+0.5*n)
            return V4(n,loud,0,0)
        case .tines:
            switch i {
            case 0:return V4(1,0.9,1.4*life,0)
            case 1:return V4(1.0016,0.5,1.6*life,0)
            case 2:return V4(2,0.34*force*force,2.6*life,0)
            case 3:return V4(3,0.12*force*force,4*life,0)
            case 4:return V4(4.02,0.06*force,6*life,0)
            case 5:return V4(7.11,0.16*force,13,0)
            case 6:return V4(7.16,0.1*force,15,0)
            case 7:return V4(15.3,0.06*force,30,0)
            default:return V4.zero
            }
        case .vibes:
            switch i {
            case 0:return V4(1,0.95,life,0)
            // The motor. A second one 5.6 Hz off is a tremolo for nothing.
            case 1:return V4(1+5.6/hz,0.3,life,0)
            case 2:return V4(3.98,0.22,3.4,0)
            case 3:return V4(9.9,0.08*force,10,0)
            case 4:return V4(13.5,0.07*force,70,0)
            default:return V4.zero
            }
        case .glock:
            switch i {
            case 0:return V4(1,0.6,2,0)
            case 1:return V4(1.002,0.3,2.2,0)
            case 2:return V4(2.756,0.34,3.6,0)
            case 3:return V4(5.404,0.2*force,7,0)
            case 4:return V4(8.93,0.08*force,13,0)
            default:return V4.zero
            }
        case .chime:
            switch i {
            case 0:return V4(1,0.6,0.5,0)
            case 1:return V4(1.0048,0.5,0.55,0)
            case 2:return V4(0.5,0.22,0.7,0)
            case 3:return V4(2,0.12,1,0)
            case 4:return V4(2.756,0.2,1.1,0)
            case 5:return V4(2.772,0.16,1.2,0)
            case 6:return V4(5.404,0.08*force,3,0)
            default:return V4.zero
            }
        case .organ:
            switch i {
            case 0:return V4(0.5,0.22,0,0)
            case 1:return V4(1,0.46,0,0)
            case 2:return V4(1.5,0.13,0,0)
            case 3:return V4(2,0.34,0,0)
            case 4:return V4(3,0.22,0,0)
            case 5:return V4(4,0.2,0,0)
            case 6:return V4(5,0.07,0,0)
            case 7:return V4(6,0.09,0,0)
            case 8:return V4(8,0.1,0,0)
            case 9:return V4(1.0045,0.3,0,0)
            case 10:return V4(2.009,0.2,0,0)
            case 11:return V4(3.012,0.13,0,0)
            case 12:return V4(3.003,0.35,7,0)
            case 13:return V4(10.3,0.1,120,0)
            default:return V4.zero
            }
        case .fob:
            switch i {
            case 0:return V4(1,0.9,0,0)
            case 1:return V4(1.0025,0.35,0,0)
            case 2:return V4(2,0.08,0,0)
            case 3:return V4(3,0.06,0,0)
            default:return V4.zero
            }
        case .mallet:
            switch i {
            case 0:return V4(1,1,8*life,0)
            case 1:return V4(3.93,0.3,20,0)
            case 2:return V4(9.3,0.12*force,55,0)
            case 3:return V4(2,0.1,12,0)
            default:return V4.zero
            }
        case .pump:
            switch i {
            case 0:return V4(1,1,2.2,0)
            case 1:return V4(1.003,0.3,2.4,0)
            case 2:return V4(2,0.6,4,0)
            case 3:return V4(3,0.42,7,0)
            case 4:return V4(4,0.16,10,0)
            case 5:return V4(5,0.1,14,0)
            case 6:return V4(6,0.12*force,18,0)
            default:return V4.zero
            }
        }
    }
    // How hard the damper comes down, per second.
    private static func damper(_ kind:Patch)->Float {
        switch kind {
        case .piano:return 26
        case .nylon,.pluck:return 34
        case .tines:return 18
        case .vibes,.glock,.mallet:return 9
        case .chime:return 2.5
        case .organ:return 70
        case .horn:return 85
        case .fob:return 160
        case .pump:return 45
        }
    }

    private static var shell:Stuff {
        Stuff(V4(196,343,291,487),V4(20,30,25,46),V4(0.16,0.08,0.06,0.05),0.5)
    }
    private static var rimshot:Stuff {
        Stuff(V4(514,1190,1760,2630),V4(52,70,85,120),V4(0.07,0.1,0.08,0.05),0.2)
    }
    private static var congaHigh:Stuff {
        Stuff(V4(318,494,716,948),V4(13,26,38,55),V4(0.15,0.06,0.03,0.02),0.7)
    }
    private static var congaLow:Stuff {
        Stuff(V4(212,336,479,652),V4(10,22,34,50),V4(0.19,0.07,0.03,0.02),0.9)
    }
    private static var cowbell:Stuff {
        Stuff(V4(561,842,1427,2203),V4(15,14,30,44),V4(0.06,0.065,0.02,0.015),0.6)
    }
    private static var claves:Stuff {
        Stuff(V4(2470,3910,5230,6900),V4(55,80,110,150),V4(0.09,0.03,0.02,0.01),0.2)
    }
    private static var relay:Stuff {
        Stuff(V4(1870,2940,4380,6120),V4(140,160,210,260),V4(0.05,0.06,0.04,0.03),0.1)
    }
    private static var bells:Stuff {
        Stuff(V4(2637,4199,5940,7060),V4(5,7,10,14),V4(0.05,0.035,0.02,0.015),1.7)
    }
    private static var rideBell:Stuff {
        Stuff(V4(3170,4490,5780,8140),V4(9,11,14,20),V4(0.018,0.014,0.012,0.01),0.9)
    }
    private static var water:Stuff {
        Stuff(V4(1000,2030,3080,4700),V4(13,26,40,60),V4(0.08,0.02,0.01,0.01),0.7)
    }

    // The eight sorts of noise: how wide each is, how much of its middle and
    // its top gets through, how much tin is in it and which ear it is nearer.
    private static var bankLoose:V8 {V8(1.1,1,1,1,1.3,1.3,0.8,0.7)}
    private static var bankBand:V8 {V8(0.42,0.1,0.05,0.05,0.1,0.1,0.16,0.5)}
    private static var bankHigh:V8 {V8(0,0.17,0.085,0.075,0.05,0.05,0,0.02)}
    private static var bankTin:V8 {V8(0,0,0.9,1.1,0.7,0.7,0.15,0)}
    private static var bankLeft:V8 {V8(0.98,1.06,0.72,0.8,1,0.2,1.15,0.9)}
    private static var bankRight:V8 {V8(1.02,0.94,1.12,1.1,0.2,1,0.75,1.1)}

    // MARK: The tune

    // Not one note of this changes anywhere in the score. In eighths.
    private static func tune(_ line:Int)->Row {
        switch line&7 {
        case 0:return 0x2000_1020_0050_0000
        case 1:return 0x7000_0000_F000_0000
        case 2:return 0x3000_2030_0070_0000
        case 3:return 0x5000_0000_F000_0000
        case 4:return 0x7000_6070_00A0_0000
        case 5:return 0x6000_0000_F000_0000
        case 6:return 0x5000_2050_0070_0090
        default:return 0xA000_0000_F000_0000
        }
    }
    // Beep beep.
    private static func beep(_ line:Int)->Row {
        switch line&7 {
        case 1:return 0x0000_0000_A0A0_0000
        case 3:return 0x0000_0000_9090_0000
        case 5:return 0x0000_0000_C0C0_0000
        case 7:return 0x0000_0000_E0E0_0000
        default:return 0
        }
    }
    // What goes underneath it in the showroom.
    private static func major(_ line:Int)->Row {
        switch line&7 {
        case 1:return 0x9000_0000_0000_0000
        case 2:return 0xA000_0000_0000_0000
        case 3:return 0xB000_0000_0000_0000
        case 4:return 0xC000_0000_0000_0000
        case 5:return 0xD000_0000_0000_0000
        case 6:return 0xE000_0000_B000_0000
        default:return 0x8000_0000_0000_0000
        }
    }
    // And on the road. The last note of the tune is home in the showroom, and
    // out here it is the third of A minor, so it never quite stops.
    private static func minor(_ line:Int)->Row {
        switch line&7 {
        case 1,4:return 0x2000_0000_0000_0000
        case 2:return 0x3000_0000_0000_0000
        case 3:return 0x4000_0000_0000_0000
        case 5:return 0x5000_0000_0000_0000
        case 6:return 0x6000_0000_0000_0000
        default:return 0x1000_0000_0000_0000
        }
    }

    // Twice as fast: two bars in the space of one.
    private static func squash(_ a:Row,_ b:Row)->Row {
        var out:Row=0
        for i in 0..<8 {
            let one=Row(digit(a,i*2)),two=Row(digit(b,i*2))
            out|=one<<Row(60-4*i)
            out|=two<<Row(28-4*i)
        }
        return out
    }
    // Half as fast: half a bar in the space of a whole one.
    private static func stretch(_ a:Row,_ half:Int)->Row {
        var out:Row=0
        for i in 0..<8 {
            let one=Row(digit(a,half*8+i))
            out|=one<<Row(60-8*i)
        }
        return out
    }

    // MARK: Basslines

    // The showroom has a root and a fifth and says beep beep with everybody.
    private static func lounge(_ line:Int)->Row {
        switch line&7 {
        case 0:return 0xA000_0050_5000_0080
        case 1:return 0x7000_0020_7070_00B0
        case 2:return 0xC000_0070_7000_0060
        case 3:return 0x5000_00C0_5050_0020
        case 4:return 0x3000_00A0_A000_0030
        case 5:return 0x3000_00A0_3030_0040
        case 6:return 0x5000_0050_5000_0090
        default:return 0xA000_0050_A0A0_0000
        }
    }
    // On the road every bar is a root, and then the start of the tune at double
    // speed to get to the next one. Same rhythm, x.xx.x..x, same crooked step
    // down and back up in the middle of it.
    private static func rollers(_ line:Int)->Row {
        switch line&7 {
        case 0:return 0x7000_0070_A09A_0700
        case 1:return 0x3000_0030_7067_0A00
        case 2:return 0xC000_00C0_9089_0500
        case 3:return 0x2000_0020_A09A_0500
        case 4:return 0x3000_0030_A09A_0300
        case 5:return 0x2000_0020_6056_0C00
        case 6:return 0x5000_0050_2012_0500
        default:return 0x7000_0070_2012_0500
        }
    }
    // Four bars on one note. The second one says beep beep.
    private static func pedal(_ line:Int)->Row {
        switch line&3 {
        case 1:return 0x7000_0000_0000_A0A0
        case 3:return 0x7000_0000_A090_5020
        default:return 0x7000_0070_2012_0500
        }
    }
    // For when the chords are going at double speed as well.
    private static func halves(_ line:Int)->Row {
        switch line&3 {
        case 0:return 0x7007_0000_3003_0000
        case 1:return 0xC00C_0000_2002_0000
        case 2:return 0x3003_0000_2002_0060
        default:return 0x5005_0000_7002_0500
        }
    }
    // The bottom of the chord, and the same thing on every off beat.
    private static func root(_ line:Int,_ sunny:Bool)->Row {
        switch line&7 {
        case 0,7:return sunny ? 0xA:0x7
        case 1:return sunny ? 0x7:0x3
        case 2:return 0xC
        case 3:return sunny ? 0x5:0x2
        case 4:return 0x3
        case 5:return sunny ? 0x3:0x2
        default:return 0x5
        }
    }
    private static func offbeats(_ line:Int,_ sunny:Bool)->Row {
        root(line,sunny)*0x0010_0010_0010_0010
    }
    private static func deep(_ line:Int)->Row {root(line,false)<<60}
    // And going home, where nobody is in a hurry.
    private static func strolling(_ line:Int)->Row {
        switch line&7 {
        case 0:return 0xA000_0000_0050_0080
        case 1:return 0x7000_0000_0020_00B0
        case 2:return 0xC000_0000_0070_0060
        case 3:return 0x5000_0000_00C0_0020
        case 4:return 0x3000_0000_00A0_0030
        case 5:return 0x3000_0000_0030_0040
        case 6:return 0x5000_0000_5000_0090
        default:return 0xA000_0050_0000_0000
        }
    }

    // MARK: Cutting the break up

    // 0 is nearly how he played it, 1 and 2 are for running away to and 3 is
    // half the speed and twice the size.
    private static func carve(_ p:inout Page,_ style:Int,_ line:Int) {
        switch style {
        case 0:
            switch line&7 {
            case 3:p.chop=0x1000_3000_1000_70F0
            case 7:
                p.chop=0x1000_3030_B030_3300
                p.rush=0x0000_0000_0000_0040
            default:p.chop=(line&1)==0 ? 0x1000_3000_5000_7000:0x9000_B000_D000_F000
            }
        case 1:
            switch line&7 {
            case 0,4:p.chop=0x1000_3000_5000_70F0
            case 1:p.chop=0x10B0_0030_9000_B030
            case 2,6:p.chop=0x1000_3060_30C0_7080
            case 3:p.chop=0x10B0_6030_E000_3EE0
            case 5:p.chop=0x1010_3000_6030_7000
            default:
                p.chop=0x1030_6030_3030_3330
                p.tone=0x0000_0000_8090_ABD0
                p.rush=0x0000_0000_0000_0060
            }
        case 2:
            switch line&7 {
            case 0,4:p.chop=0x9000_B000_60B0_7000
            case 1,5:p.chop=0x1030_0050_30C0_70E0
            case 2:p.chop=0x9000_3000_60B0_0070
            case 3:p.chop=0x10E0_0030_C0B0_7030
            case 6:p.chop=0x1000_B000_9030_B0E0
            default:
                p.chop=0x9030_B030_1B1B_3330
                p.tone=0x0000_0000_0808_89B0
                p.rush=0x0000_0000_0000_0040
            }
        default:
            switch line&3 {
            case 1:p.chop=0x1060_D080_B000_D060
            case 3:
                p.chop=0x1060_D080_B030_3330
                p.rush=0x0000_0000_0000_0040
            default:p.chop=0x1020_D080_B0C0_D080
            }
        }
    }
    private static func congas(_ line:Int)->Row {
        (line&1)==0 ? 0x0300_4005_0340_0500:0x3004_0050_0A00_5600
    }
    private static func cuts(_ line:Int)->Row {
        switch line&7 {
        case 0:return 0x1010_2020_0050_0000
        case 1:return 0x0000_0000_3000_0000
        case 2:return 0x9000_1020_1000_5000
        case 3:return 0x6060_1000_0000_4000
        case 4:return 0x2020_1010_3000_0000
        case 5:return 0x5000_0000_0000_1010
        case 6:return 0x6000_9000_2020_1000
        default:return 0x1020_6020_7000_0000
        }
    }
    // Water comes through the roof in a different place every bar.
    private static func drips(_ bar:Int)->Row {
        let one=Int(toss(bar,1)*15.9),two=Int(toss(bar,2)*15.9)
        var out:Row=0xF<<Row(60-4*one)
        if toss(bar,3)>0.45 {out|=0xF<<Row(60-4*two)}
        return out
    }

    private static func chord(_ i:Int)->Chord {
        switch i {
        case 1:return Chord(33,V4(57,60,64,69))   // A minor
        case 2:return Chord(29,V4(57,60,65,69))   // F
        case 3:return Chord(38,V4(57,62,65,69))   // D minor
        case 4:return Chord(28,V4(55,59,64,67))   // E minor
        case 5:return Chord(28,V4(56,59,62,64))   // E7
        case 6:return Chord(31,V4(55,59,62,67))   // G
        case 7:return Chord(36,V4(55,60,64,67))   // C
        case 8:return Chord(36,V4(57,62,64,67))   // C6/9
        case 9:return Chord(33,V4(55,60,64,71))   // Am9
        case 10:return Chord(38,V4(57,60,64,65))  // Dm9
        case 11:return Chord(31,V4(53,57,59,64))  // G13
        case 12:return Chord(29,V4(57,60,64,67))  // Fmaj9
        case 13:return Chord(29,V4(56,60,62,65))  // Fm6
        case 14:return Chord(31,V4(55,60,64,67))  // C over G
        default:return Chord(33,V4(52,57,59,64))  // A, not saying which
        }
    }

    // MARK: Scenes

    // What is on the page for this bar. The scene and the beat decide, so a
    // restore lands in the same place. Every time round the loop deals the
    // sections in a different order. A getaway, a chase or a handoff you have
    // only just walked into opens with its first one, and the others carry on
    // from wherever the loop has got to.
    private static func page(_ scene:Int,_ bar:Int,_ pass:Int,_ fresh:Bool)->Page {
        let line=bar&7,part=(bar>>3)&15
        switch scene {
        case 0:return showroom(line,(part+pass)&3)
        case 1:return search(bar&15,((part>>1)+pass)&3)
        case 2:return getaway(line,fresh ? 0:(part+pass*3)&7)
        case 3:
            let dealt=(pass&1)==0 ? part:(part ^ 4)
            var p=pursuit(line,fresh ? 0:dealt)
            if dealt>11 {p.gear=2}
            return p
        case 4:return hiding(bar&15,((part>>1)+pass)&1)
        case 5:return home(line,fresh ? 0:(part+pass)&3)
        default:return radio(line,part)
        }
    }

    // Scene 0. The advert, eight bars, four ways, on the telly in the corner.
    private static func showroom(_ line:Int,_ kind:Int)->Page {
        var p=Page()
        let even=(line&1)==0
        p.desk=Self.desk(0);p.damp=0.7
        p.tune=tune(line);p.beep=beep(line)
        p.chord=major(line);p.bass=lounge(line)
        p.comp=even ? 0x2000_0020_0000_2000:0x0000_2000_3030_0000
        p.kick=0x9000_0050_9000_0050
        p.hat=0x6080_6080_6080_6080
        p.perc=even ? 0x2000_0020_0000_2000:0x0000_2000_0020_0000
        switch kind {
        case 0:
            p.cast=Who.choir|Who.glock;p.reply=Who.horn|Who.choir
            if line==7 {p.fx=0x0000_0000_0000_8000}
        case 1:
            // The band get eight bars while he looks for a pen.
            p.cast=Who.organ|Who.vibes;p.reply=Who.stabs|Who.hands
            p.perc=even ? 0x2040_0320_0040_2030:0x0040_2300_0520_4030
        case 2:
            // And this one is for talking over.
            p.cast=Who.vibes;p.reply=Who.glock
            p.kick=0;p.desk.harp=0.85;p.desk.pad=0.2
        default:
            // The big finish goes up a gear, because they always do.
            p.gear=2
            p.cast=Who.choir|Who.glock|Who.organ
            p.reply=Who.horn|Who.choir|Who.hands
            p.snare=0x0000_B000_0000_B000
            p.perc=0x0090_0090_0090_0090
            p.desk.pad=0.55
            if line==3 {p.perc=0x0090_0090_0000_C000}
            if line==7 {
                p.fx=0x0000_0000_0000_8000
                p.kick=0x9000_0050_9090_0000
                p.snare=0x0000_B000_0000_0000
                p.perc=0x0090_0000_0000_0000
            }
        }
        return p
    }

    // Scene 1. Sixteen bars to a turn, the tune at a walk. Answering it is a
    // key fob, a long way off, and never where you just looked.
    private static func search(_ line:Int,_ turn:Int)->Page {
        var p=Page()
        let n=line>>1,half=line&1
        p.desk=Self.desk(1);p.damp=0.33;p.dub=0.5
        p.chord=minor(n)
        p.low=1
        p.bass=half==0 ? deep(n):0
        p.perc=drips(line+turn*16)
        p.reply=Who.fob
        if (line&3)==3 {
            let d=Row(digit(beep(n),8))
            p.beep=d<<60|d<<52
        }
        switch turn {
        case 0:
            p.tune=stretch(tune(n),half);p.cast=Who.chime
            if half==1 {p.kick=0x4030_0000_0000_0000}
        case 1:
            // Two floors down, somebody has left a radio on in a car.
            carve(&p,1,line&7)
            p.desk.kit=0.4;p.desk.pad=0.5
            p.second=Patch.piano
            p.under=half==0 ? 0x7000_0000_2000_1020:0x5000_0000_0000_0000
        case 2:
            // Getting warmer.
            p.tune=stretch(tune(n),half);p.cast=Who.tines|Who.chime
            p.kick=0x4030_0000_0000_0000
            p.second=Patch.piano
            p.under=half==0 ? 0x7000_7000_7000_1020:0x7000_7000_7000_0000
            p.desk.pad=0.85;p.desk.padCut=0.6
            if line>13 {p.fx=line==14 ? 0x4000_0000_0000_0000:0}
        default:
            // Nothing at all. That is the worst one.
            p.desk.pad=0.45;p.desk.wet=1.6
            if (line&7)==0 {p.fx=0x7000_0000_0000_0000}
            if (line&7)==4 {p.cut=0x8000_0000_0000_0000}
            if (line&7)==6 {p.tune=stretch(tune(0),0);p.cast=Who.chime}
        }
        return p
    }

    // Scene 2. Wheels turning. The break, the organ, and everybody hinting.
    private static func getaway(_ line:Int,_ part:Int)->Page {
        var p=Page()
        p.desk=Self.desk(2)
        p.low=2;p.lean=0.012
        p.chord=0x1000_0000_0000_0000
        p.bass=pedal(line)
        carve(&p,0,line)
        let one=line*2,two=line*2+1
        let quick=squash(tune(one),tune(two)),answer=squash(beep(one),beep(two))
        p.reply=Who.stabs
        switch part {
        case 0:
            // First. Nothing but beep beep, and room round it.
            p.beep=beep(line);p.perc=congas(line)
            if line==4 {p.fx=0x1000_0000_0000_0000}
        case 1:
            // Second. The tune at double speed with a coat over its head.
            p.tune=quick;p.beep=answer;p.cast=Who.rave;p.reply=Who.rave|Who.horn
            p.desk.stabCut=1.3
            p.hat=0x0060_0060_0060_0070
        case 2:
            // The tune as it comes, over the road's chords.
            p.chord=minor(line);p.bass=rollers(line)
            p.tune=tune(line);p.beep=beep(line);p.cast=Who.tines|Who.vibes
            p.perc=congas(line);p.desk.pad=0.7;p.desk.harp=1
        case 3:
            build(&p,line)
            p.sing=line<4 ? 0x7000_0000_0000_0000:0x8000_0000_8000_0000
        case 4:
            p.low=3;p.desk.growl=0.75
            p.tune=quick;p.beep=answer;p.cast=Who.rave;p.reply=Who.horn|Who.hands
            carve(&p,1,line)
            if line==0 {p.fx=0x2000_0000_0000_0000}
        case 5:
            // Ninety something FM, from the top of a tower block. Two-step,
            // with the organ out of the showroom.
            p.chop=0;p.rush=0;p.lean=0.042
            p.kick=(line&1)==0 ? 0xF000_0000_00D0_0000:0xF000_0060_0D00_0030
            p.snare=0x0000_9000_0001_9002
            p.hat=0x40B1_40B0_41B0_40B2
            p.chord=minor(line);p.bass=halves(line&1)
            if (line&1)==1 {p.chord=0x3000_0000_4000_0000} else {p.chord=0x1000_0000_2000_0000}
            p.band=Patch.organ;p.comp=0x0020_0302_0020_0300
            p.sing=(line&3)==3 ? 0x0000_0000_00D0_0E00:0
            p.beep=beep(line);p.reply=Who.organ|Who.hands
            p.desk.stab=0.5
        case 6:
            // Somebody else has got it on, two streets away.
            p.chord=minor(line);p.bass=rollers(line)
            p.tune=tune(line);p.beep=beep(line);p.cast=Who.hoover
            p.desk.leadCut=1.4;p.desk.lead=0.6;p.desk.wet=1
            carve(&p,2,line)
        default:
            build(&p,line)
            p.tune=line<6 ? quick:0;p.beep=line<6 ? answer:0
            p.cast=Who.stabs;p.reply=Who.stabs
            p.cut=line==5 ? 0x0000_0000_2020_1000:0
        }
        if line==7 && p.fx==0 {p.fx=0x0000_0000_3000_0000}
        return p
    }
    // Eight bars of somebody winding the window up.
    private static func build(_ p:inout Page,_ line:Int) {
        p.kick=0xD000_D000_D000_D000
        switch line {
        case 0...3:p.snare=0x0000_5000_0000_5000
        case 4,5:p.snare=0x4040_5040_5050_5050
        case 6:p.snare=0x5050_5050_6060_6060
        default:
            p.snare=0x6666_6666_7777_8888
            p.kick=0xD000_D000_D0D0_0000
        }
        if line>3 {p.bass=0x7070_7070_7070_7070}
        if line>5 {p.chop=0;p.rush=0;p.bass=0xF000_0000_0000_0000}
        if line==6 {p.fx=0x4000_0000_0000_0000}
    }

    // Scene 3. All of it. Sixteen sections of eight bars and the last four are
    // up a gear.
    private static func pursuit(_ line:Int,_ part:Int)->Page {
        var p=Page()
        p.desk=Self.desk(3)
        p.low=3;p.lean=0.01
        p.gear=part>11 ? 2:0
        p.chord=minor(line);p.bass=rollers(line)
        carve(&p,(part&1)==0 ? 1:2,line)
        if line==0 {p.fx=(part&1)==0 ? 0x2000_0000_0000_0000:0x1000_0000_0000_0000}
        if line==7 {p.fx=0x0000_0000_3000_0000}
        let one=line*2,two=line*2+1
        let quick=squash(tune(one),tune(two)),answer=squash(beep(one),beep(two))
        let turns=squash(minor(one),minor(two))
        switch part {
        case 0:
            // The drop. One minor chord, shoved about, and the bass agreeing.
            p.chord=0x1000_0000_0000_0000;p.bass=pedal(line)
            p.tune=quick;p.beep=answer
            p.cast=Who.rave;p.reply=Who.rave|Who.horn
            p.perc=congas(line);p.desk.pad=0
        case 1:
            // The whole tune on the hoover, with somewhere to go.
            p.tune=tune(line);p.beep=beep(line)
            p.cast=Who.hoover;p.reply=Who.stabs|Who.hands
            p.hat=0x7060_7060_7060_7060;p.desk.pad=0.8
        case 2:
            // Drums, bass, and a man with a crossfader.
            p.chord=0x1000_0000_0000_0000;p.bass=pedal(line)
            p.cut=cuts(line);p.beep=answer;p.reply=Who.horn
            p.perc=congas(line);p.desk.pad=0;p.dub=0.55
            p.sing=(line&3)==1 ? 0x0000_00D0_0000_0000:0
        case 3:
            // The singers from the showroom, at the wrong speed.
            p.chord=turns;p.bass=halves(line)
            p.tune=quick;p.beep=answer
            p.cast=Who.squeak;p.reply=Who.squeak|Who.stabs
            p.band=Patch.piano;p.comp=0x0020_0020_0020_0020
        case 4,5:
            // The piano. The first time round it is the road underneath and
            // the second time it is the showroom, and nobody told the tune.
            let sunny=part==5
            p.chord=sunny ? major(line):minor(line)
            p.low=2;p.bass=offbeats(line,sunny)
            p.band=Patch.piano;p.comp=0x6003_0060_6003_0050
            p.tune=tune(line);p.beep=beep(line)
            p.cast=sunny ? Who.choir|Who.piano:Who.piano
            p.reply=sunny ? Who.choir|Who.horn:Who.stabs|Who.hands
            p.kick=0xF000_F000_F000_F000;p.snare=0x0000_D000_0000_D000
            p.hat=0x00B0_00B0_00B0_00B0
            carve(&p,0,line)
            p.desk.kit=0.95;p.desk.pad=0.8;p.desk.growl=0
        case 6:
            if line<4 {
                // The floor goes. The bass has the tune, all of it.
                carve(&p,3,line)
                p.bass=tune(line);p.beep=beep(line);p.reply=Who.rave
                p.cut=(line&1)==0 ? 0x0000_0000_8000_0000:0
                p.dub=0.62;p.desk.growl=1.15;p.desk.pad=0.3
            } else {
                p.tune=tune(line);p.beep=beep(line)
                p.cast=Who.hoover;p.reply=Who.rave|Who.horn
                if line==4 {p.fx=0x2000_0000_0000_0000}
            }
        case 7:
            p.chord=0x1000_0000_0000_0000;p.bass=pedal(line)
            p.tune=quick;p.beep=answer
            p.cast=Who.hoover;p.reply=Who.squeak|Who.hands
            p.hat=0xD0D0_E0D0_D0D0_E0D0;p.desk.pad=0
            p.cut=(line&3)==3 ? 0x0000_0000_1020_2000:0
        case 8:
            p.chord=turns;p.bass=halves(line)
            p.tune=quick;p.beep=answer
            p.cast=Who.stabs;p.reply=Who.squeak|Who.stabs
            p.hat=0x7060_7060_7060_7060;p.perc=congas(line)
        case 9:
            // Him, then her.
            p.tune=tune(line);p.beep=beep(line)
            p.cast=(line&3)<2 ? Who.hoover:Who.piano|Who.choir
            p.reply=(line&3)<2 ? Who.stabs:Who.horn|Who.hands
            p.band=Patch.piano;p.comp=(line&3)<2 ? 0:0x5003_0050_5003_0050
        case 10:
            // Back to the drums. The tape does the talking.
            p.chord=line<4 ? 0x1000_0000_0000_0000:0x5000_0000_0000_0000
            p.bass=line<4 ? pedal(line):0x2000_0020_6020_0C00
            p.perc=congas(line);p.dub=0.64;p.desk.pad=0.25
            p.cut=(line&3)==2 ? 0x8000_0000_0000_0000:0
            p.beep=answer;p.reply=Who.rave
            if line==1 {p.fx=0x5000_0000_0000_0000}
            if line==5 {p.fx=0x6000_0000_0000_0000}
        case 11:
            if line<6 {
                build(&p,line<4 ? line:line+1)
                p.tune=quick;p.beep=answer
                p.cast=Who.stabs;p.reply=Who.stabs
                p.sing=0x7000_0000_0000_0000
                p.fx=line==4 ? 0x4000_0000_0000_0000:0
            } else {
                // And it all goes back in the telly. This is the last line of
                // the jingle, which happens to be a very good run up.
                p=showroom(line,0)
                p.desk.telly=1;p.desk.kit=0.8;p.desk.box=0.3
                p.fx=line==6 ? 0xB000_0000_0000_0000:0x0000_0000_0000_3000
                if line==7 {p.rush=0;p.snare=0x0000_0000_0000_5578}
            }
        case 12:
            // Up a gear.
            p.tune=tune(line);p.beep=beep(line)
            p.cast=Who.hoover|Who.piano;p.reply=Who.stabs|Who.hands
            p.sing=0x8000_0000_0000_0000
            p.hat=0xD0D0_D0D0_D0D0_D0D0;p.desk.pad=0.9
        case 13:
            // The same, but it is the showroom's chords, and the sun is out.
            p.chord=major(line);p.bass=offbeats(line,true);p.low=2
            p.tune=tune(line);p.beep=beep(line)
            p.cast=Who.choir|Who.hoover|Who.glock;p.reply=Who.choir|Who.horn|Who.hands
            p.band=Patch.piano;p.comp=0x6003_0060_6003_0050
            p.kick=0xF000_F000_F000_F000;p.hat=0x00B0_00B0_00B0_00B0
            p.desk.pad=0.9;p.desk.growl=0;p.desk.lead=0.6
        case 14:
            // Everybody gets one.
            p.chord=turns;p.bass=halves(line)
            p.tune=quick;p.beep=answer
            switch line&3 {
            case 0:p.cast=Who.stabs;p.reply=Who.horn
            case 1:p.cast=Who.piano;p.reply=Who.piano|Who.hands
            case 2:p.cast=Who.squeak;p.reply=Who.squeak
            default:p.cast=Who.hoover;p.reply=Who.rave|Who.horn
            }
            p.hat=0x7060_7060_7060_7060
        default:
            // Take it down and wind it back.
            p.chord=0x1000_0000_0000_0000
            p.bass=line<6 ? pedal(line):deep(0)
            p.perc=congas(line);p.desk.pad=0.4
            p.cut=line<7 ? cuts(line+2):0x1010_2020_7000_0000
            p.beep=line<6 ? answer:0;p.reply=Who.horn|Who.stabs
            if line==7 {p.fx=0x0000_0000_C000_0000}
        }
        return p
    }

    // Scene 4. The engine is off. The indicator is not, and the chase is still
    // going on somewhere without you.
    private static func hiding(_ line:Int,_ turn:Int)->Page {
        var p=Page()
        let n=line>>1,half=line&1
        p.desk=Self.desk(4);p.damp=0.3;p.dub=0.55
        p.low=1
        switch n&3 {
        case 0:p.chord=0x1000_0000_0000_0000;p.bass=0x7000_0000_0000_0000
        case 1:p.chord=0x2000_0000_0000_0000;p.bass=0x3000_0000_0000_0000
        case 2:p.chord=0x3000_0000_0000_0000;p.bass=0xC000_0000_0000_0000
        default:p.chord=0x5000_0000_0000_0000;p.bass=0x2000_0000_0000_0000
        }
        if half==1 {p.bass=0}
        carve(&p,turn==0 ? 1:2,line&7)
        p.perc=0xD000_E000_D000_E000
        // Beep beep is your heart now.
        p.beep=half==1 ? 0x0000_0000_A0A0_0000:0
        p.reply=Who.heart
        p.cast=turn==0 ? Who.chime:Who.vibes
        // It cannot get to the end of the tune. Three notes, then four, then it
        // has another go, then somebody goes past.
        switch line {
        case 0:p.tune=0x2000_1020_0000_0000
        case 4:p.tune=0x2000_1020_0050_0000
        case 8:p.tune=0x3000_2030_0000_0000
        case 12:p.tune=turn==0 ? 0x7000_6070_0000_0000:0x2000_1020_0050_0000
        case 13:p.tune=turn==0 ? 0:0x6000_0000_0000_0000
        case 14:p.fx=0x9000_0000_0000_0000
        case 10:p.cut=turn==0 ? 0:0x8000_0000_0000_0000
        default:break
        }
        return p
    }

    // Scene 5. The same advert, and this time somebody means it.
    private static func home(_ line:Int,_ part:Int)->Page {
        var p=Page()
        let even=(line&1)==0
        p.desk=Self.desk(5);p.soft=true;p.dub=0.36
        p.low=4
        p.chord=major(line);p.bass=strolling(line)
        p.tune=tune(line);p.beep=beep(line)
        p.band=Patch.tines
        p.comp=even ? 0x8000_0000_0050_0000:0x0000_4000_0000_0050
        p.hat=0x6060_7060_6060_7060
        switch part {
        case 0:
            p.cast=Who.vibes;p.reply=Who.fob
            p.perc=0x0000_1000_0000_1000
            p.desk.kit=0.4
        case 1:
            carve(&p,0,even ? 0:1)
            p.cast=Who.choir|Who.vibes;p.reply=Who.glock
        case 2:
            // Something to do with the other hand.
            carve(&p,0,even ? 0:1)
            p.cast=Who.piano;p.reply=Who.choir
            p.second=Patch.glock;p.under=sparkle(line)
            p.desk.harp=0.85
        default:
            carve(&p,0,even ? 0:1)
            p.cast=Who.choir|Who.tines|Who.glock;p.reply=Who.choir|Who.fob
            p.desk.pad=0.95
            p.second=Patch.vibes;p.under=sparkle(line)
            if line==7 {
                // Sold.
                p.chop=0;p.hat=0
                p.comp=0x8000_0000_0000_0000
                p.under=0x0050_00A0_0000_0000
                p.fx=0x0000_0000_0000_8000
            }
        }
        return p
    }
    private static func sparkle(_ line:Int)->Row {
        switch line&7 {
        case 0:return 0x0050_00A0_00C0_00E0
        case 1:return 0x0050_00A0_00E0_00A0
        case 2:return 0x0030_0070_00A0_00C0
        case 3:return 0x0030_0070_0090_00E0
        case 4:return 0x0070_00A0_00E0_00A0
        case 5:return 0x0060_00A0_00C0_00A0
        case 6:return 0x0050_00A0_0030_0090
        default:return 0x0050_00A0_00E0_0000
        }
    }

    // Scene 6. All of it in the right order, for the car stereo. Three minutes
    // and nine seconds, and it goes round.
    private static func radio(_ line:Int,_ part:Int)->Page {
        var p:Page
        switch part {
        case 0:
            // It starts where it starts.
            p=showroom(line,0)
            p.desk.telly=1
            if line==0 {p.fx=0xA000_0000_0000_0000}
            if line==7 {p.fx=0x0000_0000_0000_C000;p.cut=0x0000_0000_0070_0000}
        case 1:
            // Then somebody opens a door.
            p=getaway(line,0)
            p.desk.kitCut=0.35+0.3*Float(line*line)
            p.desk.pad=0.8;p.desk.wet=1
            if line<4 {p.bass=deep(0);p.low=1}
            if line==0 {p.fx=0x2000_0000_0000_0000}
            p.tune=stretch(tune(line>>1),line&1);p.cast=Who.chime
        case 2:p=getaway(line,1)
        case 3:p=getaway(line,3)
        case 4:p=pursuit(line,0)
        case 5:p=pursuit(line,1)
        case 6:p=pursuit(line,2)
        case 7:p=pursuit(line,4)
        case 8:
            // Everything stops and it is just the tune, on its own, in the rain.
            p=home(line,0)
            p.chord=minor(line);p.bass=deep(line)
            p.cast=Who.tines;p.reply=Who.fob;p.hat=0;p.perc=0
            p.desk.park=1.1;p.desk.time=3.6;p.desk.wet=1.2
            if line==0 {p.fx=0x7000_0000_0000_0000}
            if line==6 {p.cut=0x8000_0000_0000_0000}
        case 9:p=pursuit(line,11)
        case 10:p=pursuit(line,12)
        case 11:p=pursuit(line,13)
        case 12:
            p=pursuit(line,6)
            p.gear=2
        case 13:p=pursuit(line,14)
        case 14:
            p=home(line,1)
            if line==0 {p.fx=0xD000_0000_0000_0000}
        default:p=home(line,3)
        }
        return p
    }

    // Where the faders sit for each scene, in the order Desk lists them.
    private static func desk(_ scene:Int)->Desk {
        switch scene {
        case 0:return Desk(V8(0.6,0.9,0.3,0,0.5,0,1,1),
                           V8(0.3,0.6,0.7,0,0.35,0.12,0.5,0.6),
                           V8(15,0.4,2.4,4,1.6,0.75,0.08,0.7))
        case 1:return Desk(V8(0.5,0.9,0.5,0,0.3,0.3,0.85,0.4),
                           V8(0.7,0.4,0.8,1,1.1,0.5,0.2,1.3),
                           V8(0.3,0.3,1,1.4,0.45,0,0,3.8))
        case 2:return Desk(V8(0.85,0.8,0.85,0.35,0.7,0.5,0.75,0.6),
                           V8(0.4,0.8,0.8,0,0.5,0.45,0.7,0.7),
                           V8(16,0.5,2.6,3,1.2,0,0.25,1.6))
        case 4:return Desk(V8(0.5,0.8,0.7,0.15,0.2,0.2,0.6,0.3),
                           V8(0.6,0.3,0.7,0.7,0.9,0.5,0.2,1.2),
                           V8(0.34,0.25,0.9,1.2,0.5,0,0,3))
        case 5:return Desk(V8(0.5,0.6,0.65,0,0.3,0.3,1,0.8),
                           V8(0.75,0.5,0.7,0.15,0.8,0.35,0.5,1),
                           V8(4.5,0.4,1.6,2.5,1.3,0,0.1,2.4))
        default:return Desk(V8(1,0.9,1,0.9,0.9,0.9,0.9,0.9),
                            V8(0.5,0.9,0.9,0,0.5,0.4,0.8,0.7),
                            V8(18,0.9,3.6,5,1.6,0,0.35,1.4))
        }
    }

    // MARK: Sums

    private static var stepTime:Float {Float(15/bpm)}
    private static func known(_ scene:Int)->Int {min(6,max(0,scene))}

    // From nought to one. luck is different every time and toss is the same
    // every time you ask it about the same thing.
    @inline(__always) private mutating func luck()->Float {
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        return Float(seed>>8)*5.9604645e-8
    }
    private static func toss(_ n:Int,_ salt:Int)->Float {
        let one=UInt32(truncatingIfNeeded:n &* 73856093)
        let two=UInt32(truncatingIfNeeded:salt &* 19349663)
        var h:UInt32=one ^ two
        h^=h>>13;h=h &* 1540483477;h^=h>>15
        return Float(h&65535)*0.00001525902
    }

    // Anything under a billionth is nothing.
    @inline(__always) private static func still(_ v:inout V2) {
        let size:V2=v*v
        v.replace(with:0,where:size .< 1e-18)
    }
    @inline(__always) private static func still(_ v:inout V4) {
        let size:V4=v*v
        v.replace(with:0,where:size .< 1e-18)
    }
    @inline(__always) private static func still(_ v:inout V8) {
        let size:V8=v*v
        v.replace(with:0,where:size .< 1e-18)
    }

    // A parabolic sine of a phase in turns, within 0.0012 of the real one.
    @inline(__always) private static func sine(_ turns:Float)->Float {
        let x:Float=turns-floor(turns+0.5)
        let arch:Float=x*(8-abs(x)*16)
        return arch*(0.775+abs(arch)*0.225)
    }
    @inline(__always) private static func sine(_ turns:V4)->V4 {
        let x:V4=turns-floor(turns+V4(repeating:0.5))
        let arch:V4=x*(V4(repeating:8)-abs(x)*16)
        return arch*(V4(repeating:0.775)+abs(arch)*0.225)
    }
    // Four saws with the corners taken off, so nothing whistles up top. slope
    // is one over the phase step.
    @inline(__always) private static func saws(_ at:V4,_ slope:V4)->V4 {
        let one=V4(repeating:1),less=V4(repeating:-1)
        let start:V4=one-simd_min(at*slope,one)
        let finish:V4=one+simd_max((at-one)*slope,less)
        let ramp:V4=at*2-one
        return ramp+start*start-finish*finish
    }
    @inline(__always) private static func saws(_ at:V8,_ slope:V8)->V8 {
        let low:V4=saws(at.lowHalf,slope.lowHalf)
        let high:V4=saws(at.highHalf,slope.highHalf)
        return V8(lowHalf:low,highHalf:high)
    }
    // Square waves with a bit of a slope on the sides.
    @inline(__always) private static func squares(_ at:V4)->V4 {
        let slope:V4=(V4(repeating:0.25)-abs(at-V4(repeating:0.5)))*14
        return simd_clamp(slope,V4(repeating:-1),V4(repeating:1))
    }
    @inline(__always) private static func whole(_ v:V8)->V8 {
        V8(lowHalf:floor(v.lowHalf),highHalf:floor(v.highHalf))
    }

    // Straight through below 0.55, then a smooth bend that cannot pass 0.86.
    @inline(__always) private static func ceiling(_ x:Float)->Float {
        let size=abs(x)
        if size<=0.55 {return x}
        let over=size-0.55
        let held=0.55+over*0.31/(over+0.31)
        return x<0 ? -held:held
    }

    private static var spread:V16 {
        V16(lowHalf:V8(0.08,-0.16,0.2,-0.24,0.28,-0.3,0.3,-0.3),
            highHalf:V8(0.3,-0.3,-0.45,0.45,-0.35,0.35,-0.3,0.3))
    }

    @inline(__always) private static func total(_ v:V4)->Float {
        (v.x+v.y)+(v.z+v.w)
    }
    @inline(__always) private static func total(_ v:V8)->Float {
        let a:V4=v.lowHalf+v.highHalf
        return (a.x+a.y)+(a.z+a.w)
    }
    @inline(__always) private static func total(_ v:V16)->Float {
        let a:V8=v.lowHalf+v.highHalf
        return total(a)
    }
    @inline(__always) private static func digit(_ row:Row,_ step:Int)->Int {
        Int((row>>Row(60-4*step))&15)
    }
    // How many sixteenths until something else happens on this row.
    private static func gap(_ row:Row,_ at:Int)->Int {
        var n=1
        while at+n<16 && digit(row,at+n)==0 {n+=1}
        return n
    }
}
