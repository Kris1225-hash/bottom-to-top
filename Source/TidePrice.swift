import Foundation
import simd

// Tide price. The score for Lot 47, and the phone that is in it.
//
// There is one tune, a hornpipe, and it has eight bars. The first note of each
// bar goes down the scale, eight, seven, six, five, four, three, two, and then
// it stops, because whoever put it on the phone left the last bar off. It goes
// round and round with the one missing. The auction clock counts the same way
// and so, later on, does Hedley.
//
// The phone never changes a note of it. Everybody else does the changing.
//
// sample() returns left and right. The score is code, the sound is sums, and
// the state is one fixed block of numbers. Nothing allocates or locks, init
// included. TIDEPRICE.md has the scenes, the cues, the levels and the checks.
struct TidePrice {
    static let bpm:Double=180
    static let loopBeats:Double=512
    private static var steps:Int {2048}

    /// Beats from the top of the loop, from 0 up to loopBeats and round again.
    private(set) var beat:Double=0
    /// Jumps up when something knocks and then settles, 0...1.
    private(set) var knock:Float=0

    /// What is going on. Send it once a buffer. It all has a default.
    struct Field {
        /// The auction clock, 300 down to 0, and -1 when it isn't going.
        var hand:Float = -1
        /// The forklift's battery, 1 down to 0.
        var charge:Float=1
        /// How fast whatever you are driving is going, 0 to 1.
        var speed:Float=1
        /// How badly somebody wants to catch you, 0 to 1.
        var heat:Float=0
        /// How much he has got left, 1 down to 0.
        var air:Float=1
        /// The coin of daylight in scene 4. 1 is open and 0 is bunged up.
        var light:Float=1
        /// How far on you are in this scene.
        var stage=0
        /// phone.beat, or -1 when it isn't ringing.
        var ring:Double = -1
        /// Somebody is talking, 0 to 1.
        var talk:Float=0
        /// A new id fires the bits. 1 is you stopping the clock, 2 is not you.
        var events=0
        var id=0
        init() {}
    }

    private typealias V2=SIMD2<Float>
    private typealias V4=SIMD4<Float>
    private typealias V8=SIMD8<Float>
    private typealias V16=SIMD16<Float>
    private typealias Row=UInt64

    // MARK: What gets written down

    // One bar. A row is sixteen hex digits, one to a sixteenth, read from the
    // left, and a nought leaves whatever is going on alone.
    //   tune, duo  Notes of the scale, 1 to E, up from the D above middle C. F
    //              is stop. The tune is his and duo is hers
    //   bass       The same, three octaves down
    //   chord      See chord()
    //   comp       That chord, plucked or hit: 1-3 short, 4-6 held, 7-9 left to
    //              ring, A-D one note of it, F hands off
    //   squeeze    That chord on the box: 1-3 short, 4-6 longer, 7-9 to the end
    //              of the bar and on into the next one, F stop
    //   horns      The same, on brass
    //   sing       1-3 ba, 4-6 ooh, 7-9 aah, A-C mm, D-E hey, F stop
    //   kick       1-9 the big drum, A-C boots, D-E the two halves of a heart
    //   snare      1-9 a stroke, A-C a flam, D-F a roll
    //   wood       1-2 spoons, 3 both pairs, 4-5 washboard down and up, 6-7
    //              wood block, 8 triangle, 9 tambourine, A hands, B a tea cup,
    //              C a rope on a mast, D water
    //   tick       1-3 tick, 4-6 tock, 7 hand bell, 8-9 a fish box, A-C a
    //              knock, F church bell
    //   fx         1 clash, 2 clash and boom, 3 a swell to the bar line, 5 a
    //              wave, 8 a small clash, 9 breath in, A breath out, B push the
    //              saw, C pull it, E everybody stop dead
    private struct Page {
        var chord:Row=0
        var tune:Row=0,duo:Row=0,bass:Row=0
        var comp:Row=0,squeeze:Row=0,horns:Row=0,sing:Row=0
        var kick:Row=0,snare:Row=0,wood:Row=0,tick:Row=0,fx:Row=0
        // Who has the tune, and who has her part.
        var cast=0,pair=0
        // What the comping is played on, and how many semitones up.
        var band=Patch.pizz,lift=0
        // The bottom: 0 a tuba, 1 plucked, 2 both of them, 3 bowed.
        var low=0
        // The reeds: 0 a concertina, 1 a clarinet, 2 a melodeon, 3 a duck. And
        // how far their part is moved, in semitones.
        var reed=0,reach=0
        // Semitones that everything has gone up, and notes that have gone down.
        var gear=0,flats=0
        // How early the short half of a long and short comes, in beats. The
        // phone has none of this. The phone is exactly three to one.
        var lilt:Double=0
        // How late he is, in seconds, and how much of each note he holds.
        var late:Float=0.012,legato:Float=0.92
        // The box breathes in and out like a harmonium, or it doesn't.
        var slow=false
        // How bright the far wall is, and which side the tune is on.
        var damp:Float=0.5,side:Float=0
        // How hard all of it is driven. It is the last thing before the limit,
        // so twice this is twice as loud and the balance stays where it was.
        var push:Float=1.18
        var desk=Desk()
    }

    // The desk. Everything on it slides and nothing on it jumps.
    private struct Desk {
        var a=V8.zero,b=V8.zero,c=V8.zero
        init() {}
        init(_ a:V8,_ b:V8,_ c:V8) {self.a=a;self.b=b;self.c=c}
        // Loudness.
        var kit:Float {get {a[0]} set {a[0]=newValue}}
        var tins:Float {get {a[1]} set {a[1]=newValue}}
        var tuba:Float {get {a[2]} set {a[2]=newValue}}
        var harp:Float {get {a[3]} set {a[3]=newValue}}
        var bow:Float {get {a[4]} set {a[4]=newValue}}
        var pipe:Float {get {a[5]} set {a[5]=newValue}}
        var reed:Float {get {a[6]} set {a[6]=newValue}}
        var box:Float {get {a[7]} set {a[7]=newValue}}
        var brass:Float {get {b[0]} set {b[0]=newValue}}
        var choir:Float {get {b[1]} set {b[1]=newValue}}
        var lungs:Float {get {b[2]} set {b[2]=newValue}}
        var fx:Float {get {b[3]} set {b[3]=newValue}}
        // The shed, the inside of a tub, and how much gets sent to the shed.
        var park:Float {get {b[4]} set {b[4]=newValue}}
        var tub:Float {get {b[5]} set {b[5]=newValue}}
        var wet:Float {get {b[6]} set {b[6]=newValue}}
        // How much of the bow is only bow.
        var scratch:Float {get {b[7]} set {b[7]=newValue}}
        // Colour. The cuts are in kHz and time is the shed's, in seconds.
        var kitCut:Float {get {c[0]} set {c[0]=newValue}}
        var reedCut:Float {get {c[1]} set {c[1]=newValue}}
        var boxCut:Float {get {c[2]} set {c[2]=newValue}}
        var blare:Float {get {c[3]} set {c[3]=newValue}}
        var wall:Float {get {c[4]} set {c[4]=newValue}}
        var telly:Float {get {c[5]} set {c[5]=newValue}}
        var time:Float {get {c[6]} set {c[6]=newValue}}
        var shiver:Float {get {c[7]} set {c[7]=newValue}}

        mutating func slide(_ to:Desk,_ ease:Float) {
            a+=(to.a-a)*ease
            b+=(to.b-b)*ease
            c+=(to.c-c)*ease
            // A fader that is nearly shut is shut.
            TidePrice.still(&a)
            TidePrice.still(&b)
            TidePrice.still(&c)
        }
    }

    // Everything a page needs to know before it can be written.
    private struct Here {
        // bar never comes round again, since is bars since we got here, or -1
        // for the end of a bar we came in on, and line is which one of eight.
        var stage=0,bar=0,since=0,line=0
        // Notes that have gone flat, 0 to 5. How hot it is, 0 to 2. How far down
        // the hand is, 0 to 8. How many bars it has been dark.
        var flats=0,heat=0,fall = -1,night = -1
        var ring=false,tired=false,moving=true
    }

    // Everybody who can be given a line, and a line can go to several of them.
    private enum Who {
        static var fiddle:Int {1}
        static var second:Int {2}
        static var whistle:Int {4}
        // A hand saw, played with a bow.
        static var saw:Int {8}
        // Two people on concertinas, or whatever the reeds are this time.
        static var squeeze:Int {16}
        static var other:Int {32}
        static var cornet:Int {64}
        static var flugel:Int {128}
        static var euph:Int {256}
        static var piano:Int {512}
        static var pizz:Int {1024}
        static var banjo:Int {2048}
        static var glass:Int {4096}
        static var bells:Int {8192}
        static var vibes:Int {16384}
        // One man with his mouth shut.
        static var hum:Int {32768}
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
        case upright,pizz,pluck,banjo,glass,bell,church,tines,vibes
    }

    // Sixteen notes at once, on anything that is hit or plucked.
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
            let lean:V16=TidePrice.spread
            let one:Float=TidePrice.total(l-l*lean),two:Float=TidePrice.total(r+r*lean)
            return V2(one,two)+seam
        }

        // pan is -1 to 1 and finger is how long it stays down.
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
                let was:Float=TidePrice.total(wire.swing)
                seam+=V2(was*left[n],was*right[n])
            }
            wire.swing=V16.zero
            var slow:Float=1000
            for i in 0..<16 {
                let p:V4=TidePrice.partial(kind,i,hz,force)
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
            damp[n]=TidePrice.damper(kind)
            hold[n]=finger
            rest[n]=min(9/slow,18)
            live|=bit;shut &= ~bit
        }

        mutating func tidy(_ on:Float,_ dt:Float) {
            TidePrice.still(&seam)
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
        // Everybody's hands flat on the strings, even the ones that had already
        // let go.
        mutating func sawn() {
            shut=0
            for n in 0..<16 {hold[n]=min(hold[n],0);damp[n]=max(damp[n],140)}
        }
    }

    // Four players with a note each: where it is, where it is going, how hard,
    // and for how much longer.
    private struct Four {
        var hz=V4(repeating:220),to=V4(repeating:220)
        var gate=V4.zero,level=V4.zero,rate=V4.zero
        var force=V4.zero,shut=V4.zero,left=V4.zero,age=V4.zero
        var live=false

        @inline(__always) mutating func move() {level+=(gate-level)*rate}

        // lead is where the note starts, as a share of where it ends up, and
        // tongue is how long it is stopped for first, because two notes that
        // are the same ought to be two notes.
        mutating func play(_ n:Int,_ pitch:Float,_ hard:Float,_ long:Float,
                           _ lead:Float,_ tongue:Float) {
            to[n]=pitch
            if level[n]<0.03 || lead != 1 {hz[n]=pitch*lead}
            force[n]=hard;left[n]=max(long,0.02);age[n]=0
            shut[n]=tongue
            gate[n]=tongue>0 ? 0.1*hard:hard
            live=true
        }
        mutating func hush() {
            gate=V4.zero;force=V4.zero;left=V4.zero;shut=V4.zero
        }
        mutating func tend(_ on:Float,_ dt:Float,_ up:V4,_ down:V4,_ glide:V4) {
            if !live {return}
            for n in 0..<4 {
                if left[n]>0 {
                    left[n]-=on
                    if left[n]<=0 {gate[n]=0;shut[n]=0}
                }
                if shut[n]>0 {
                    shut[n]-=on
                    if shut[n]<=0 {gate[n]=force[n]}
                }
                rate[n]=min(dt*(gate[n]>level[n] ? up[n]:down[n]),0.5)
                age[n]=min(age[n]+on,10)
                if gate[n]<=0 && level[n]<0.00002 {level[n]=0}
            }
            let ease:V4=simd_min(glide*on,V4(repeating:1))
            hz+=(to-hz)*ease
            let sounding:Float=TidePrice.total(level),asked:Float=TidePrice.total(gate)
            live=sounding+asked>0
        }
    }

    private enum Hit:Int32 {
        case drum,heart,stamp,snare,hand,clash,splash
        case spoon,board,block,triangle,jingle,cup,rope,drip,box,knock,tick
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

    // Sixteen things that have been told to wait a moment. For a note, tone is
    // in Hz, and lead is where it slides from.
    private struct Queue {
        var wait=V16.zero,hard=V16.zero,tone=V16.zero,long=V16.zero,lead=V16.zero
        var what=SIMD16<Int32>.zero,live:UInt32=0

        // False if there is no room, and then it had better happen now.
        mutating func add(_ thing:Int32,_ after:Float,_ force:Float,_ pitch:Float,
                          _ last:Float,_ from:Float)->Bool {
            for n in 0..<16 {
                let bit:UInt32=1<<UInt32(n)
                if live&bit != 0 {continue}
                live|=bit
                what[n]=thing
                wait[n]=after;hard[n]=force;tone[n]=pitch
                long[n]=last;lead[n]=from
                return true
            }
            return false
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
            TidePrice.still(&a)
            TidePrice.still(&b)
        }
    }

    // Air going through a hole. That is a wave, a cymbal, a lung and a saw.
    private struct Gust {
        var kind=0,age:Float=0,long:Float=1,force:Float=0
        var level:Float=0,to:Float=0,teeth:Float=0,turn:Float=0,hole=Filter()

        // 1 a swell, 3 a wave, 4 a fall, 5 in, 6 out, 7 push, 8 pull, 9 a gasp.
        mutating func blow(_ which:Int,_ seconds:Float,_ hard:Float) {
            kind=which;long=max(seconds,0.05);force=hard;age=0
        }
        mutating func hush() {kind=0;to=0}

        mutating func tend(_ on:Float,_ dt:Float) {
            if kind != 0 {
                age+=on
                let u:Float=min(age/long,1),arch:Float=4*u*(1-u)
                var hz:Float=1000,loose:Float=1
                teeth=0
                switch kind {
                case 1:to=force*u*u*u;hz=2600+5200*u;loose=1.3
                case 3:
                    // Up the shingle, and then all the little stones go back.
                    to=force*(u<0.3 ? u/0.3:(1-u)/0.7)
                    hz=480+700*arch+2700*u*u;loose=1.3
                case 4:to=force*(1-u)*(1-u);hz=6000*exp(-3*u);loose=0.9
                case 5:to=force*arch;hz=1500+1300*u;loose=0.7
                case 6:to=force*(1-u)*min(1,u*8);hz=950-420*u;loose=0.8
                case 7:to=force*(0.35+0.65*arch);hz=1700+900*u;loose=0.5;teeth=0.75
                case 8:to=force*(0.35+0.65*arch);hz=2500-900*u;loose=0.5;teeth=0.75
                default:to=force*min(1,u*5)*(1-u*u);hz=1100+2300*u;loose=0.6
                }
                if u>=1 {kind=0;to=0}
                hole.set(hz,loose,dt)
            }
            hole.settle()
            if level<1e-9 {level=0}
        }
        @inline(__always) mutating func sound(_ white:V2,_ dt:Float)->V2 {
            level+=(to-level)*(dt*400)
            if level<0.00002 {return V2.zero}
            var loud:Float=level
            if teeth>0 {
                turn+=88*dt
                turn-=floor(turn)
                loud*=1-teeth*turn
            }
            let under:V2=hole.pass(white*loud)
            return hole.band*hole.c.w+under*0.06
        }
    }

    // The delays are sixteen bit. It is half the size, and a tail that has got
    // down to nothing really is nothing. No heap.
    private typealias W64=SIMD64<Int16>
    private struct Bay {var a=W64.zero,b=W64.zero,c=W64.zero,d=W64.zero}
    private struct Storey {var a=Bay(),b=Bay(),c=Bay(),d=Bay()}
    private struct Shed {
        var a=Storey(),b=Storey(),c=Storey(),d=Storey()
        var e=Storey(),f=Storey(),g=Storey(),h=Storey()
    }

    // MARK: Where we have got to

    // press is who has hit the button, and pressAt is where that will land.
    private var field=Field(),seen=0,press=0,pressAt = -1
    private var step=0,due:Double=0,bar=0,pass=0,tick=0,woken=false
    private var pace:Float=0,span:Float=0,beatStep:Double=0,thick:Float=1
    private var seed:UInt32=0x2f6a41c7
    private var page=Page(),desk=Desk(),key:Float=0,flats=0,harmony=1
    // The scene we are in, the one that was asked for and where they swap, and
    // the same again for how far into it we are.
    private var now=0,next=0,turnAt = -1,running=false
    private var stage=0,stageNext=0,stageAt = -1
    // Bars since we got here, and since the light went out, or -1.
    private var since=0,night = -1
    // Where the hand is, how many bars the phone is ahead of us, and whether
    // the page needs writing again before the next bar line.
    private var fall = -1,lag=0,ringing=false,rewrite=false
    // Somebody has stopped the clock. Who it was, and how many sixteenths ago.
    private var sold=0,soldAt=0,round=0

    // The kit. kick is loudness, pitch, the beater and how far it ducks the
    // rest. puff is the eight sorts of noise.
    private var kick=V4.zero,kickRate=V4.zero
    private var kickPhase:Float=0,kickLow:Float=52,kickSpan:Float=150
    private var kickTone:Float=0,seam:Float=0,pump:Float=0
    private var puff=V8.zero,puffRate=V8.zero,gust=V8.zero,gustRate=V8.zero
    private var bankA=V8.zero,bankB=V8.zero
    private var bank1=V8.zero,bank2=V8.zero,bank3=V8.zero
    private var rattle=V8(0.1,0.6,0.3,0.8,0.45,0.05,0.7,0.25),rattleStep=V8.zero
    private var grab:Float=0,kitFilter=Filter(),kitOpen:Float=1
    // skins is the side drum, boots, a fish box and a knock. tins is spoons,
    // wood and clockwork, things that ring, and water.
    private var skins=Rack(),tins=Rack(),taps=Queue(),notes=Queue()

    // The bottom. Lips are how much of a tuba it is.
    private var tubaPhase=V4(0,0.3,0.6,0.1),tubaStep=V4(repeating:0.001)
    private var tubaSlope=V4(repeating:1000),tubaFilter=Filter()
    private var tubaHz:Float=55,tubaTo:Float=55,tubaGate:Float=0,tubaLevel:Float=0
    private var tubaLeft:Float=0,tubaOpen:Float=0,tubaRise:Float=75
    private var tubaLips:Float=1,tubaLipsTo:Float=1

    // Two fiddles down one box.
    private var bow=Four(),bowPhase=V4(0,0.4,0.7,0.2),bowStep=V4(repeating:0.005)
    private var bowSlope=V4(repeating:200),bowShake:Float=1,quake:Float=0
    private var bodyA=V4.zero,bodyB=V4.zero
    private var body1=V4.zero,body2=V4.zero,body3=V4.zero

    // Things that are nearly a sine: a tin whistle, a hand saw, a coin of
    // daylight, and a ringing in your ears.
    private var pipe=Four(),pipePhase=V4(0,0.3,0.1,0.7),pipeStep=V4(repeating:0.01)
    private var pipeAir=Filter()

    // Reeds. Two saws each, one of them upside down.
    private var reed=Four(),reedPhase=V8(0,0.4,0.2,0.7,0.3,0.7,0.5,0)
    private var reedStep=V8(repeating:0.005),reedSlope=V8(repeating:200)
    private var reedMate:Float=0.6,reedFilter=Filter()
    private var box=Four(),boxPhase=V8(0,0.4,0.2,0.7,0.5,0.95,0.3,0.6)
    private var boxStep=V8(repeating:0.005),boxSlope=V8(repeating:200)
    private var boxFilter=Filter()

    // Brass: a cornet, another one, a horn and a euphonium, two of each.
    private var horn=Four(),hornPhase=V8(0,0.31,0.62,0.17,0.5,0.83,0.09,0.71)
    private var hornStep=V8(repeating:0.005),hornSlope=V8(repeating:200)
    private var hornA=V4.zero,hornB=V4.zero
    private var horn1=V4.zero,horn2=V4.zero,horn3=V4.zero

    // The men from the net loft. Four parts, two of each. shut is mouths.
    private var songPhase=V8(0,0.43,0.21,0.68,0.5,0.87,0.34,0.12)
    private var songHz=V4(repeating:220),songTo=V4(repeating:220)
    private var songStep=V8(repeating:0.005),songSlope=V8(repeating:200)
    private var songCrew=TidePrice.parts,songCrewTo=TidePrice.parts
    private var songLevel:Float=0,songGate:Float=0,songForce:Float=0
    private var songLeft:Float=0,songWait:Float=0,songAge:Float=0,songSize:Float=1
    private var songRise:Float=140,songFall:Float=42,songGlide:Float=40
    private var songShut:Float=0,songShutTo:Float=0,songAlone:Float=0
    private var songTilt=V2.zero,songShape=V4(0.2,0.18,0.12,0.07),songDull:Float=9000
    private var mouth=TidePrice.vowel(0),mouthTo=TidePrice.vowel(0)
    private var mouthA=V8.zero,mouthB=V8.zero
    private var lip1=V4.zero,lip2=V4.zero,lip3=V4.zero

    // Whoever is breathing, the sea, and something very big falling over.
    private var lungs=Gust(),gale=Gust()
    private var boomPhase:Float=0,boomStep:Float=0,boomHz:Float=40
    private var boomLevel:Float=0,boomNow:Float=0

    private var harp=Harp()

    // The inside of a tub, and a tin shed.
    private var cell=Storey(),cellAt=0,cellTap=SIMD4<Int32>(repeating:100)
    private var cellDull=V4.zero,cellIn:Float=0,cellOut=V2.zero,cellSlide=V2.zero
    private var shed=Shed(),shedAt=0,shedLong=V8(repeating:300),shedTap=V8(repeating:300)
    private var shedDull=V8.zero,shedIn=V2.zero,shedOut=V2.zero,shedSlide=V2.zero
    private var shedKeep=V8(repeating:0.8),shedDamp:Float=0.5
    private var shedTick=0,shedSkip=2

    // chop is how much longer anything that lets go has to do it at once.
    private var sway=V4(0,0.3,0.6,0.1),side:Float=0,tired:Float=0,chop:Float=0
    // The side of the tub, a cheap speaker, and then the last bit of glue.
    private var wallOne=Filter(),wallTwo=Filter(),wallOpen:Float=1
    private var tellyTop=Filter(),tellyLow=Filter()
    private var power:Float=0,glue:Float=1,push:Float=1.18,drift=V2.zero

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
        bar=min(step,Self.steps-1)>>4
        // As if it had been this scene since the top of the loop, so that the
        // same beat always comes back as the same music.
        since=(step&15)==0 ? bar-1:bar
    }

    /// Once a buffer. Anything silly in it is made sensible here.
    mutating func set(_ field:Field) {
        var f=field
        f.hand=min(300,max(-1,f.hand))
        f.charge=Self.unit(f.charge);f.speed=Self.unit(f.speed)
        f.heat=Self.unit(f.heat);f.air=Self.unit(f.air)
        f.light=Self.unit(f.light);f.talk=Self.unit(f.talk)
        let rings=f.ring>=0 && f.ring<32
        if !rings {f.ring = -1}
        self.field=f

        var down = -1
        if f.hand>=0 {down=min(8,Int((300-f.hand)*(8.0/300)))}
        if down != fall {
            fall=down
            if now==1 || now==5 || now==9 {rewrite=true}
        }
        if rings {lag=Int(((f.ring-beat)*0.25).rounded())}
        if rings != ringing {
            ringing=rings;rewrite=true
            if rings {hushTune()}
        }
        if f.id != seen {
            seen=f.id
            if f.events&1 != 0 {press=1} else if f.events&2 != 0 {press=2}
        }
    }

    /// Left and right. Neither can reach 0.87.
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
        white*=thick

        let kit:V2=drums(white,dt)*desk.kit
        pump+=(kick.w-pump)*(dt*300)
        let room:Float=1-0.15*pump
        let lean=V2(1-side,1+side)
        var strings=V2.zero
        if harp.live != 0 {strings=harp.sound(dt*500)*lean*(0.05*desk.harp)}
        let deep:V2=bottom(dt)*(0.15*desk.tuba)
        let fiddle:V2=fiddles(white.y,dt)*(0.18*desk.bow)
        let squeezed:V2=bellows()*(0.034*desk.box)
        let concert:V2=reeds()*(0.06*desk.reed)
        let brass:V2=silver()*(0.065*desk.brass)
        let band:V2=(strings+fiddle+squeezed+concert+brass)*room
        var whole:V2=kit+deep+band

        // All of that is outside. This is the side of the tub.
        if wallOpen<1 {
            let dull:V2=wallTwo.pass(wallOne.pass(whole))
            whole=dull+(whole-dull)*wallOpen
        }

        // And all of this is in here with you.
        var close:V2=pipes(white.z,dt)*lean*(0.04*desk.pipe)
        if tins.busy>0 {
            let odd:V4=tins.ring()
            close+=V2(dot(odd,tins.l),dot(odd,tins.r))*desk.tins
        }
        close+=singers(white.z,dt)*(0.14*desk.choir)
        close+=lungs.sound(V2(white.w,white.x),dt)*(0.17*desk.lungs)
        let wind:V2=gale.sound(V2(white.x,white.z),dt)*0.22
        let sea:V2=(wind+thunder(dt))*desk.fx

        // Out into the shed, and round the inside of the tub.
        let outside:Float=0.1+0.2*wallOpen,rap:Float=0.1+0.25*wallOpen
        let far:V2=band*outside+close*0.35
        shedIn+=(far+kit*0.08+sea*0.12)*desk.wet
        cellIn+=(kit.x+kit.y)*rap+(close.x+close.y)*0.5
        whole+=close+sea
        shedTick+=1
        if shedTick>=shedSkip {shedTick=0;rooms()}
        shedOut+=shedSlide
        cellOut+=cellSlide
        whole+=shedOut*desk.park+cellOut*desk.tub

        // A holiday camp has one speaker, and it is on a pole.
        if desk.telly>0.002 {
            let mono=V2(repeating:(whole.x+whole.y)*0.5)
            let cone:V2=mono+(whole-mono)*0.5
            let dull:V2=tellyTop.pass(cone)+tellyTop.band*0.45
            let under:V2=tellyLow.pass(dull)
            let thin:V2=(dull-under-tellyLow.band*tellyLow.c.w)*1.7
            let tinny:V2=thin/(V2(repeating:1)+abs(thin)*0.6)
            whole+=(tinny-whole)*desk.telly
        }

        power+=(dot(whole,whole)*0.5-power)*(dt*7)
        drift+=(whole-drift)*(dt*110)
        let clean:V2=(whole-drift)*glue
        return SIMD2<Float>(Self.ceiling(clean.x),Self.ceiling(clean.y))
    }

    // MARK: Players

    // Everything you can hit, with somebody leaning on the faders.
    @inline(__always) private mutating func drums(_ white:V4,_ dt:Float)->V2 {
        kick-=kick*kickRate
        let drop:Float=kick.y*kick.y
        kickPhase+=(kickLow+kickSpan*drop)*dt
        kickPhase-=floor(kickPhase)
        let skin:Float=Self.sine(kickPhase)
        kickTone=skin*(1.12-0.24*skin*skin)*kick.x
        seam-=seam*(dt*700)
        let thump:Float=kickTone+seam+white.y*kick.z

        // Eight puffs of noise, quick at the front and slower after. Anything
        // tin has eight square waves in with it that have never met.
        puff-=puff*puffRate
        gust+=(puff-gust)*gustRate
        let burst:V8=gust*(V8(repeating:0.35)+gust*gust*0.65)
        rattle+=rattleStep
        rattle-=Self.whole(rattle)
        let edge:V4=Self.squares(rattle.lowHalf)+Self.squares(rattle.highHalf)
        let tin:Float=(edge.x+edge.y+edge.z+edge.w)*0.22
        let other=V4(white.z,-white.w,white.y,-white.x)
        let air:V8=V8(lowHalf:white,highHalf:other)+Self.bankTin*tin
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
        kit+=V2(repeating:thump)
        let loudest:Float=max(abs(kit.x),abs(kit.y))
        grab+=(loudest-grab)*(dt*(loudest>grab ? 700:16))
        kit*=1.4/(1+1.8*grab)
        let dark:V2=kitFilter.pass(kit)
        return dark+(kit-dark)*kitOpen
    }

    // The bottom goes straight up the middle. A tuba is two saws with their
    // mouths full, and under that is a sine for people with proper speakers.
    @inline(__always) private mutating func bottom(_ dt:Float)->V2 {
        tubaLevel+=(tubaGate-tubaLevel)*(dt*(tubaGate>tubaLevel ? tubaRise:48))
        if tubaLevel<0.00002 {return V2.zero}
        tubaPhase+=tubaStep
        tubaPhase-=floor(tubaPhase)
        let lips:V4=Self.saws(tubaPhase,tubaSlope)
        let blown:Float=(lips.x+lips.y*0.6+lips.z*0.35)*tubaLevel
        let low:V2=tubaFilter.pass(V2(blown,blown))
        let bell:V2=(low+tubaFilter.band*0.7)*(0.55*tubaLips)
        let deep:Float=Self.sine(tubaPhase.x),over:Float=Self.sine(tubaPhase.x*2)
        // Bent a little, for people without.
        let bent:Float=deep*1.5/(1+0.7*abs(deep))
        let fat:Float=(bent+0.12*over)*(0.85-0.35*tubaLips)
        return bell+V2(repeating:fat*tubaLevel)
    }

    @inline(__always) private mutating func fiddles(_ hiss:Float,_ dt:Float)->V2 {
        if !bow.live {return V2.zero}
        bow.move()
        bowPhase+=bowStep
        bowPhase-=floor(bowPhase)
        let strings:V4=Self.saws(bowPhase,bowSlope)*bow.level
        let one:Float=strings.x+strings.y,two:Float=strings.z+strings.w
        // Rosin, and the more frightened they are the more of it there is.
        let rub:Float=hiss*(0.12+0.5*desk.scratch)*Self.total(bow.level)
        let raw:Float=((one+two)*(1-0.4*desk.scratch)+rub)*bowShake
        let feed=V4(repeating:raw)
        let d:V4=feed-bodyB
        let b1:V4=bodyA*body1+d*body2
        let b2:V4=bodyB+bodyA*body2+d*body3
        bodyA=b1*2-bodyA
        bodyB=b2*2-bodyB
        let wood:Float=dot(b1,Self.bodyMix)+raw*0.09
        let apart:Float=(one-two)*0.05*bowShake
        return V2(wood*1.12+apart,wood*0.88-apart)
    }

    @inline(__always) private mutating func pipes(_ hiss:Float,_ dt:Float)->V2 {
        if !pipe.live {return V2.zero}
        pipe.move()
        pipePhase+=pipeStep
        pipePhase-=floor(pipePhase)
        let over:V4=Self.sine(pipePhase*2)*V4(0.2,0.05,0.02,0)
        let each:V4=(Self.sine(pipePhase)+over)*pipe.level
        // Most of a tin whistle is somebody blowing.
        let blown:Float=hiss*pipe.level.x
        _=pipeAir.pass(V2(blown,-blown))
        let l:Float=dot(each,V4(0.8,1.05,0.9,1)),r:Float=dot(each,V4(1.2,0.95,1.1,1))
        return V2(l,r)+pipeAir.band*0.16
    }

    @inline(__always) private mutating func reeds()->V2 {
        if !reed.live {return V2.zero}
        reed.move()
        reedPhase+=reedStep
        reedPhase-=Self.whole(reedPhase)
        let pile:V8=Self.saws(reedPhase,reedSlope)
        let each:V4=(pile.lowHalf-pile.highHalf*reedMate)*reed.level
        // He is on your left and she is on your right.
        let l:Float=dot(each,V4(1.2,0.7,1,1)),r:Float=dot(each,V4(0.8,1.3,1,1))
        let low:V2=reedFilter.pass(V2(l,r))
        return low+reedFilter.band*0.35
    }

    @inline(__always) private mutating func bellows()->V2 {
        if !box.live {return V2.zero}
        box.move()
        boxPhase+=boxStep
        boxPhase-=Self.whole(boxPhase)
        let pile:V8=Self.saws(boxPhase,boxSlope)
        let each:V4=(pile.lowHalf+pile.highHalf*0.75)*box.level
        let l:Float=dot(each,V4(1.25,0.8,1.15,0.8)),r:Float=dot(each,V4(0.75,1.2,0.85,1.2))
        let low:V2=boxFilter.pass(V2(l,r))
        return low+boxFilter.band*0.25
    }

    // The harder you blow, the more of it gets out of the end.
    @inline(__always) private mutating func silver()->V2 {
        if !horn.live {return V2.zero}
        horn.move()
        hornPhase+=hornStep
        hornPhase-=Self.whole(hornPhase)
        let pile:V8=Self.saws(hornPhase,hornSlope)
        let raw:V4=(pile.lowHalf+pile.highHalf*0.7)*horn.level
        let d:V4=raw-hornB
        let b1:V4=hornA*horn1+d*horn2
        let b2:V4=hornB+hornA*horn2+d*horn3
        hornA=b1*2-hornA
        hornB=b2*2-hornB
        let bell:V4=b2+b1*0.55
        let l:Float=dot(bell,V4(0.8,1.25,1.1,0.9)),r:Float=dot(bell,V4(1.2,0.75,0.9,1.1))
        return V2(l,r)
    }

    // Saws for throats, a tilt so they do not sound like a wasp, and then four
    // resonances for the mouth, which they all open and shut together.
    @inline(__always) private mutating func singers(_ breath:Float,_ dt:Float)->V2 {
        songLevel+=(songGate-songLevel)*(dt*(songGate>songLevel ? songRise:songFall))
        if songLevel<0.00002 {return V2.zero}
        songPhase+=songStep
        songPhase-=Self.whole(songPhase)
        let throats:V8=Self.saws(songPhase,songSlope)*songCrew
        var raw=V2(Self.total(throats.lowHalf),Self.total(throats.highHalf))
        raw.y+=(raw.x-raw.y)*songAlone
        songTilt+=(raw-songTilt)*min(1,dt*songDull)
        let open:Float=1-songShut
        let body:V2=(songTilt+raw*(0.15*open))*songLevel
        let air:Float=breath*(0.03+0.09*open)*songLevel
        let feed=V8(lowHalf:V4(repeating:body.x+air),highHalf:V4(repeating:body.y-air))
        let c1=V8(lowHalf:lip1,highHalf:lip1)
        let c2=V8(lowHalf:lip2,highHalf:lip2)
        let c3=V8(lowHalf:lip3,highHalf:lip3)
        let m3:V8=feed-mouthB
        let m1:V8=mouthA*c1+m3*c2
        let m2:V8=mouthB+mouthA*c2+m3*c3
        mouthA=m1*2-mouthA
        mouthB=m2*2-mouthB
        let through=V2(dot(m1.lowHalf,songShape),dot(m1.highHalf,songShape))
        return through+body*(0.05+0.12*songShut)
    }
    private static var parts:V8 {V8(1,0.9,0.6,0.7,1,0.6,0.9,0.7)}

    @inline(__always) private mutating func thunder(_ dt:Float)->V2 {
        if boomLevel<=0.00002 {return V2.zero}
        boomLevel-=boomLevel*(dt*1.9)
        boomNow+=(boomLevel-boomNow)*(dt*500)
        boomPhase+=boomStep
        boomPhase-=floor(boomPhase)
        let skin:Float=Self.sine(boomPhase)
        let big:Float=skin*(1.15-0.2*skin*skin)
        return V2(repeating:big*boomNow*0.28)
    }

    // The shed is eight delays into each other. The tub is four more, and they
    // are as long as a tub is.
    @inline(__always) private mutating func rooms() {
        let share:Float=1/Float(shedSkip)
        let shout:V2=shedIn*share,rap:Float=cellIn*share
        shedIn=V2.zero;cellIn=0

        let at=shedAt,reach=shedTap,keep=shedKeep,damp=shedDamp
        var ears=V8.zero,dull=shedDull
        withUnsafeMutableBytes(of:&shed) {(raw:UnsafeMutableRawBufferPointer)->Void in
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
        shedDull=dull
        shedAt=(at+1)&1023
        let near:V4=ears.lowHalf,far:V4=ears.highHalf
        let mid:Float=dot(near,V4(1,-0.9,0.8,-1))+dot(far,V4(0.9,1,-0.8,0.9))
        let wide:Float=dot(near,V4(0.9,1,-0.9,-0.8))+dot(far,V4(1,-0.8,0.9,-1))
        shedSlide=(V2(mid-wide,mid+wide)*0.12-shedOut)*share

        let spot=cellAt,taps=cellTap
        var four=V4.zero,soft=cellDull
        withUnsafeMutableBytes(of:&cell) {(raw:UnsafeMutableRawBufferPointer)->Void in
            let cells=raw.bindMemory(to:Int16.self)
            for i in 0..<4 {
                let from=(spot-Int(taps[i]))&255
                four[i]=Float(cells[from*4+i])
            }
            four*=1.0/16000
            soft+=(four-soft)*0.42
            let mean:Float=(soft.x+soft.y+soft.z+soft.w)*0.5
            let round:V4=(soft-V4(repeating:mean))*0.84
            let back:V4=(round+V4(1,-0.9,0.8,-1)*rap)*16000
            for i in 0..<4 {cells[spot*4+i]=Int16(min(32000,max(-32000,back[i])))}
        }
        cellDull=soft
        cellAt=(spot+1)&255
        let sides=V2(four.x-four.y*0.8+four.z*0.4,four.w-four.z*0.8+four.y*0.4)
        cellSlide=(sides*0.4-cellOut)*share
    }

    // MARK: Sixteen samples at a time

    @inline(never) private mutating func tend(_ dt:Float,_ scene:Int) {
        if dt != pace {fit(dt)}
        let on=span
        if !woken {wake()}
        listen(scene)
        if beat>=due {play()}
        beat+=beatStep
        if beat>=Self.loopBeats {
            beat-=Self.loopBeats
            step=0;due=0;pass=(pass+1)&1023
            if turnAt>=Self.steps {turnAt-=Self.steps}
            if stageAt>=Self.steps {stageAt-=Self.steps}
            if pressAt>=Self.steps {pressAt-=Self.steps}
        }
        release(on)
        harp.tidy(on,dt)
        skins.tidy(on);tins.tidy(on)
        knock-=knock*min(1,on*7)
        if knock<0.001 {knock=0}

        if chop>0 {chop-=on}
        mix(on)
        sway+=V4(5.7,0.13,0.41,6.4)*on
        sway-=floor(sway)
        let wander:V4=Self.sine(sway)
        blowers(on,dt,wander)
        bowers(on,dt,wander)
        throats(on,dt,wander)
        lungs.tend(on,dt);gale.tend(on,dt)
        boomHz+=(31-boomHz)*min(1,on*5)
        boomStep=boomHz*dt

        kitFilter.set(desk.kitCut*1000,0.9,dt)
        kitOpen=min(1,max(0,(desk.kitCut-9)*0.17))
        wallOpen=min(1,max(0,(desk.wall-9)*0.17))
        if wallOpen<1 {
            wallOne.set(desk.wall*1000,1.2,dt)
            wallTwo.set(desk.wall*1100,0.8,dt)
        }
        // The walls breathe a bit, or eight delays start to sing.
        let breath=V4(wander.y,-wander.z,wander.z,-wander.y)*4
        shedTap=shedLong+V8(lowHalf:breath,highHalf:V4(breath.w,breath.x,breath.y,breath.z))
        let life:Float=max(desk.time,0.2)
        for i in 0..<8 {shedKeep[i]=exp(-6.9*Self.wall(i)/life)}
        shedDamp+=(page.damp-shedDamp)*min(1,on*5)
        glue=push/(1+26*power).squareRoot()
        settle()
    }

    // Where the faders are going, and who is making them.
    private mutating func mix(_ on:Float) {
        var to=page.desk
        // Whoever has the tune shuts up a bit when somebody is talking.
        let quiet:Float=1-0.65*field.talk
        to.bow*=quiet;to.pipe*=quiet;to.reed*=quiet
        to.brass*=quiet;to.choir*=0.4+0.6*quiet
        if now==7 {to.harp*=0.3+0.7*quiet}
        if now==2 || now==3 {
            // Stop, and most of it stops with you.
            let going:Float=0.35+0.65*field.speed
            to.kit*=going;to.tins*=0.5+0.5*going
            if now==3 {to.brass*=going;to.harp*=going}
        }
        if now==4 {
            let light=field.light
            to.wall=0.13+1.1*light*light
        }
        if running {
            to.kit=max(to.kit,0.8);to.kitCut=max(to.kitCut,12)
            to.tuba=max(to.tuba,0.8);to.wall=20
        }
        // Three big notes for a sale can't wait for people to find their faders.
        let hurried:Float=sold != 0 && soldAt<4 ? 40:9
        desk.slide(to,min(1,on*hurried))
        // Up quickly, so that a landing is as loud as it is going to be, and down
        // in its own time. The run up is louder already.
        let aim:Float=running ? max(page.push,1.5):page.push
        push+=(aim-push)*min(1,on*(aim>push ? 40:9))
        // Boots go past a hole a lot quicker than that.
        if now==4 && !running {desk.wall+=(to.wall-desk.wall)*min(1,on*30)}
        side+=(page.side-side)*min(1,on*60)
        if abs(side)<0.0001 {side=0}

        // It was unplugged so that they could have a cup of tea.
        let flat:Float=now==2 ? max(0,1-field.charge*3):0
        tired+=(flat*flat*1.6-tired)*min(1,on*2)
        if tired<0.0001 {tired=0}

        // The coin of daylight is a note, and it goes out when that does.
        var coin:Float=0,ears:Float=0
        if now==4 && field.light>0.02 {coin=0.75*field.light}
        if now==5 {ears=0.16*(1-field.air)}
        if now==6 && stage==0 {ears=0.14/(1+0.25*Float(max(since,0)))}
        hold(2,880*(0.95+0.05*field.light),coin)
        hold(3,2349.3,ears)
    }
    private mutating func hold(_ n:Int,_ hz:Float,_ loud:Float) {
        if loud<=0 && pipe.gate[n]<=0 {return}
        if pipe.level[n]<0.001 {pipe.hz[n]=hz}
        pipe.to[n]=hz;pipe.gate[n]=loud
        if loud>0 {pipe.live=true}
    }

    private mutating func blowers(_ on:Float,_ dt:Float,_ wander:V4) {
        let one=V4(repeating:1)
        if tubaLeft>0 {
            tubaLeft-=on
            if tubaLeft<=0 {tubaGate=0}
        }
        tubaHz+=(tubaTo-tubaHz)*min(1,on*70)
        tubaStep=V4(1,1.0019,2.0007,0.5)*(tubaHz*dt)
        tubaSlope=one/tubaStep
        tubaOpen-=tubaOpen*min(1,on*7)
        tubaLips+=(tubaLipsTo-tubaLips)*min(1,on*50)
        let lungful:Float=300+500*desk.blare
        let mouthful:Float=140+2*tubaHz+lungful*tubaOpen
        tubaFilter.set(mouthful,0.6,dt)

        if horn.live {
            let up:Float=page.legato<1 ? 48:14
            horn.tend(on,dt,V4(repeating:up),V4(repeating:38),V4(repeating:60))
            let grown:V4=simd_clamp((horn.age-V4(repeating:0.3))*3,V4.zero,one)
            let shake:V4=V4(wander.x,wander.w,-wander.x,-wander.w)*grown*0.004
            let hz:V4=horn.hz*(one+shake)*dt
            hornStep=V8(lowHalf:hz,highHalf:hz*1.0026)
            hornSlope=V8(repeating:1)/hornStep
            let hard:V4=horn.level*horn.level*(4200*desk.blare)
            let cut:V4=simd_min((V4(repeating:350)+horn.hz*1.4+hard)*dt,V4(repeating:0.4))
            let x:V4=cut*Float.pi
            let g:V4=x*(one+x*x*0.42)
            horn1=one/(one+g*(g+V4(repeating:0.75)))
            horn2=g*horn1
            horn3=g*horn2
        }

        if pipe.live {
            let off:Float=chop>0 ? 120:5
            pipe.tend(on,dt,V4(150,10,9,5),V4(80,off,45,5),V4(95,9,20,20))
            let grown:V4=simd_clamp((pipe.age-V4(0.25,0.12,0,0))*3,V4.zero,one)
            let shake:V4=V4(wander.w,wander.x,wander.z,0)*grown*V4(0.003,0.013,0.0015,0)
            pipeStep=pipe.hz*(one+shake)*dt
            pipeAir.set(pipe.hz.x*1.4,0.6,dt)
        }

        if box.live {
            let slow=page.slow
            box.tend(on,dt,V4(repeating:slow ? 5:130),V4(repeating:slow ? 3:65),
                     V4(repeating:slow ? 14:300))
            let hz:V4=box.hz*dt
            boxStep=V8(lowHalf:hz,highHalf:hz*(slow ? 1.0013:1.005))
            boxSlope=V8(repeating:1)/boxStep
            boxFilter.set(desk.boxCut*1000*(1+0.2*wander.y),0.9,dt)
        }
        if reed.live {tuneReeds(on,dt)}
    }
    private mutating func tuneReeds(_ on:Float,_ dt:Float) {
        let kind=page.reed
        let up:Float=page.legato<1 ? 95:20
        reed.tend(on,dt,V4(repeating:up),V4(repeating:50),V4(repeating:160))
        // A concertina, a clarinet, a melodeon and a duck.
        var mate:Float=0.6,width:Float=0.28,cut:Float=1
        switch kind {
        case 1:mate=1;width=0.5;cut=0.75
        case 2:mate = -0.75;cut=1.1
        case 3:mate=1;width=0.1;cut=0.9
        default:break
        }
        reedMate+=(mate-reedMate)*min(1,on*20)
        let hz:V4=reed.hz*dt
        reedStep=V8(lowHalf:hz,highHalf:hz*(kind==2 ? 1.0046:1))
        reedSlope=V8(repeating:1)/reedStep
        if kind != 2 {
            // How far apart the two of them are is what sort of reed it is.
            var gap:V4=reedPhase.highHalf-reedPhase.lowHalf
            gap-=floor(gap)
            var top:V4=reedPhase.highHalf+(V4(repeating:width)-gap)*min(1,on*25)
            top-=floor(top)
            reedPhase=V8(lowHalf:reedPhase.lowHalf,highHalf:top)
        }
        reedFilter.set(desk.reedCut*1000*cut,0.85,dt)
    }

    private mutating func bowers(_ on:Float,_ dt:Float,_ wander:V4) {
        quake+=13.3*on
        quake-=floor(quake)
        bowShake=1-desk.shiver*(0.5+0.5*Self.sine(quake))
        if !bow.live {return}
        let one=V4(repeating:1)
        let up:Float=page.legato<1 ? 120:18
        bow.tend(on,dt,V4(repeating:up),V4(repeating:55),V4(repeating:75))
        let grown:V4=simd_clamp((bow.age-V4(repeating:0.2))*3,V4.zero,one)
        let shake:V4=V4(wander.x,wander.x,wander.w,wander.w)*grown*0.0055
        bowStep=bow.hz*(one+shake)*dt
        bowSlope=one/bowStep
    }

    private mutating func throats(_ on:Float,_ dt:Float,_ wander:V4) {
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
        songHz+=(songTo-songHz)*min(1,on*songGlide)
        let warm:Float=min(max((songAge-0.16)*4,0),1)*0.006
        let quiver:V4=V4(wander.x,wander.w,-wander.x,wander.w)*warm
        let here:V4=songHz*(V4(repeating:0.9985)+quiver)
        let there:V4=songHz*(V4(1.0024,1.0017,1.0028,1.002)+quiver)
        songStep=V8(lowHalf:here,highHalf:there)*dt
        songSlope=V8(repeating:1)/songStep
        let solo:Float=songCrewTo[1]>0 ? 0:1
        songCrew+=(songCrewTo-songCrew)*min(1,on*20)
        songAlone+=(solo-songAlone)*min(1,on*20)
        songShut+=(songShutTo-songShut)*min(1,on*20)
        let open:Float=1-songShut
        songShape=V4(0.2,0.03+0.15*open,0.01+0.11*open,0.07*open)
        songDull=2400+6600*open
        mouth+=(mouthTo-mouth)*min(1,on*28)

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
        case 0:return V4(740,1180,2550,3450)    // ah
        case 1:return V4(360,850,2400,3300)     // oo
        case 2:return V4(600,1850,2600,3500)    // eh
        case 3:return V4(270,780,2250,3250)     // shut, for a b
        case 4:return V4(260,1100,2200,3100)    // shut, and staying shut
        default:return V4(360,2050,2700,3500)   // the end of "hey"
        }
    }

    // Filters and envelopes left on their own never quite get to nothing, and
    // some processors take that badly.
    private mutating func settle() {
        Self.still(&puff);Self.still(&gust)
        Self.still(&bankA);Self.still(&bankB)
        Self.still(&kick);Self.still(&drift)
        if abs(seam)<1e-9 {seam=0}
        if pump<1e-9 {pump=0}
        if grab<1e-9 {grab=0}
        if tubaLevel<1e-9 {tubaLevel=0}
        if tubaOpen<1e-9 {tubaOpen=0}
        if tubaLips<1e-9 {tubaLips=0}
        Self.still(&bodyA);Self.still(&bodyB)
        Self.still(&hornA);Self.still(&hornB)
        if songLevel<1e-9 {songLevel=0}
        if songShut<1e-9 {songShut=0}
        if songAlone<1e-9 {songAlone=0}
        Self.still(&songTilt);Self.still(&songCrew)
        Self.still(&mouthA);Self.still(&mouthB)
        if boomLevel<1e-9 {boomLevel=0}
        if boomNow<1e-9 {boomNow=0}
        Self.still(&shedDull);Self.still(&cellDull)
        kitFilter.settle();tubaFilter.settle();pipeAir.settle()
        reedFilter.settle();boxFilter.settle()
        wallOne.settle();wallTwo.settle()
        tellyTop.settle();tellyLow.settle()
        if power<1e-12 {power=0}
    }

    // Everything that depends on the sample rate and nothing else.
    @inline(never) private mutating func fit(_ dt:Float) {
        pace=dt;span=dt*16
        beatStep=Double(dt)*16*(Self.bpm/60)
        // Noise is thinner when there is more top end to spread it over.
        thick=(0.0000208333/dt).squareRoot()
        puffRate=V8(24,27,60,11,1.9,1.8,34,30)*dt
        gustRate=V8(3000,4000,6000,6000,900,900,260,3000)*dt
        gustRate.clamp(lowerBound:V8.zero,upperBound:V8(repeating:0.9))
        rattleStep=V8(2053,2437,3119,3677,4327,5119,6211,7393)*dt
        var x:V8=V8(2500,5200,4300,7200,5000,5800,6600,950)*dt
        x.clamp(lowerBound:V8.zero,upperBound:V8(repeating:0.4))
        x*=Float.pi
        let g:V8=x*(V8(repeating:1)+x*x*0.42)
        bank1=V8(repeating:1)/(V8(repeating:1)+g*(g+Self.bankLoose))
        bank2=g*bank1
        bank3=g*bank2

        let y:V4=simd_min(Self.bodyHz*dt,V4(repeating:0.4))*Float.pi
        let w:V4=y*(V4(repeating:1)+y*y*0.42)
        body1=V4(repeating:1)/(V4(repeating:1)+w*(w+Self.bodyLoose))
        body2=w*body1
        body3=w*body2

        shedSkip=max(1,Int((1/(dt*24100)).rounded(.up)))
        let rate:Float=1/(dt*Float(shedSkip))
        for i in 0..<8 {shedLong[i]=max(Self.wall(i)*rate,8)}
        // There and back across a tub: the long way, the short way, up and
        // down, and corner to corner.
        cellTap=SIMD4<Int32>(Int32(0.00723*rate),Int32(0.00583*rate),
                             Int32(0.00499*rate),Int32(0.0091*rate))
        for i in 0..<4 {cellTap[i]=max(cellTap[i],1)}
        tellyTop.set(3600,0.8,dt);tellyLow.set(320,0.9,dt)
        // Where everybody stands.
        skins.stand(0,0.12);skins.stand(1,-0.2);skins.stand(2,-0.35);skins.stand(3,0)
        tins.stand(0,-0.4);tins.stand(1,0.25);tins.stand(2,0.35);tins.stand(3,-0.5)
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

    // MARK: Turning pages

    // The first sample, by which time there is a sample rate, and somebody may
    // have said what is going on.
    private mutating func wake() {
        woken=true
        stage=min(Self.furthest(now),max(0,field.stage));stageNext=stage
        page=Self.page(now,here())
        key=Float(page.gear);flats=page.flats
        desk=page.desk;push=page.push
        shedDamp=page.damp;side=page.side
        let at=step&15
        if at != 0 {
            // Halfway through a bar. Anybody with a long note is on it already.
            catchUp(at)
            joinIn(at)
        }
    }

    private func here()->Here {
        var h=Here()
        h.stage=stage;h.bar=bar+128*pass;h.since=since
        h.flats=Self.sunk(field.air)
        h.heat=field.heat<0.25 ? 0:(field.heat<0.6 ? 1:2)
        h.fall=fall;h.night=night
        h.ring=ringing
        h.line=ringing ? (bar+lag)&7:max(since,0)&7
        h.tired=field.charge<0.3;h.moving=field.speed>0.05
        return h
    }
    // How many notes have gone flat by now.
    private static func sunk(_ air:Float)->Int {
        if air>0.85 {return 0}
        if air>0.7 {return 1}
        if air>0.55 {return 2}
        if air>0.4 {return 3}
        return air>0.2 ? 4:5
    }

    private mutating func listen(_ scene:Int) {
        let asked=Self.known(scene)
        let wanted=min(Self.furthest(asked),max(0,field.stage))
        // The next sixteenth, going by the clock and not by who has played what.
        let soon=Int((beat*4).rounded(.up))
        if asked != next {
            // A run up with nothing at the end of it comes back down.
            if running {gale.blow(4,0.4,0.3)}
            next=asked;running=false;turnAt = -1
            if next != now {
                let apart=Self.grid(next)
                if apart==1 {hurry(soon)}
                turnAt=Self.later(soon,apart)
                if next==3 || next==9 {
                    running=true
                    let wait:Double=(Double(turnAt)*0.25-beat)*60/Self.bpm
                    gale.blow(1,Float(max(wait,0.1)),0.8)
                }
            }
        }
        if next != now {
            // This belongs to wherever we are going.
            stageNext=wanted;stageAt = -1
        } else if wanted==stage {
            stageNext=stage;stageAt = -1
        } else if wanted != stageNext || stageAt<0 {
            stageNext=wanted
            let apart=Self.grid(now,wanted)
            if apart==1 {hurry(soon)}
            stageAt=Self.later(soon,apart)
        }
        if press != 0 && pressAt<0 {
            // The button wants the next sixteenth as well, and it wants a clock.
            if now==1 {hurry(soon);pressAt=soon} else {press=0}
        }
        if now==4 {
            let dark=field.light<0.08
            if dark && night<0 {
                // The bung.
                night=0;rewrite=true
                hit(.box,0.9,0.62);boom(0.6)
            } else if !dark && night>=0 {
                night = -1;rewrite=true
            }
        }
    }
    private static func later(_ step:Int,_ apart:Int)->Int {(step+apart-1)/apart*apart}
    // This one is wanted on the next sixteenth, exactly. If somebody is about to
    // swing it then they had better not, and if it has already been swung and
    // gone before its time then it gets another go. If the one before it is due
    // and hasn't been played yet there is nothing to do here, because play()
    // knows not to swing the one after.
    private mutating func hurry(_ at:Int) {
        if at<=step {step=at;due=Double(at)*0.25}
    }
    // The last stage each of them has got. The others have none, so they don't
    // go back to the top just because somebody put it back to nought.
    private static func furthest(_ scene:Int)->Int {
        switch scene {
        case 0,7,8,9:return 2
        case 6:return 3
        default:return 0
        }
    }
    // The lid and her thumb are now. Nothing else is in that much of a rush.
    private static func grid(_ scene:Int,_ stage:Int)->Int {
        if scene==6 {return stage==3 ? 1:4}
        if scene==9 {return stage==2 ? 1:4}
        return 16
    }

    // Everybody stop.
    private mutating func hush() {
        hushTune()
        harp.hush();box.hush()
        tubaGate=0;tubaLeft=0
        songGate=0;songLeft=0;songWait=0
        lungs.hush()
    }
    private mutating func hushTune() {
        bow.hush();pipe.hush();reed.hush();horn.hush()
        notes.live=0
    }

    // Here we are, then.
    private mutating func arrive(_ at:Int) {
        now=next;turnAt = -1
        stage=stageNext;stageAt = -1
        running=false;sold=0;night = -1;round=0
        since=at==0 ? 0:-1
        hush()
        switch now {
        case 0:gale.blow(3,3.5,0.5)
        case 1:hit(.tick,0.9,0.79)
        case 2:hit(.cup,0.8,1)
        case 3:hit(.clash,0.85,1);hit(.stamp,1,1);hit(.drum,1,1)
        case 4:hit(.box,0.8,0.7)
        case 5:boom(0.7)
        case 6:hit(.stamp,0.8,0.9);boom(0.4)
        case 7:hit(.cup,0.6,0.9)
        case 8:lungs.blow(7,0.6,0.8)
        default:hit(.clash,1,1);hit(.stamp,1,1);hit(.drum,1,1)
        }
    }
    // Still here, only more so.
    private mutating func shift(_ at:Int) {
        stage=stageNext;stageAt = -1;round=0
        since=at==0 ? 0:-1
        switch (now,stage) {
        case (6,1):hushTune();hit(.box,0.8,0.8)
        case (6,2):hushTune()
        case (6,3):
            // Him first. Everybody else can wait for the bar line.
            hush()
            lungs.blow(9,1.5,1.2)
        case (7,2):
            hush()
            gale.blow(6,2,0.4)
        case (8,2):
            hush()
            lungs.blow(7,0.6,1)
        case (9,2):
            sold=3;soldAt=0
            hush()
        default:hushTune()
        }
    }

    // Runs once a sixteenth.
    @inline(never) private mutating func play() {
        let at=step&15
        var fresh=rewrite
        rewrite=false
        if at==0 {
            bar=step>>4
            since=min(since+1,1_000_000)
            if night>=0 {night=min(night+1,1_000_000)}
            fresh=true
        }
        if step==turnAt {
            arrive(at)
            fresh=true
        } else if step==stageAt {
            shift(at)
            fresh=true
        }
        if sold != 0 && at==0 && soldAt>11 {
            sold=0;since=0
            fresh=true
        }
        if step==pressAt {
            // As long as there is still a clock to stop.
            if now==1 {
                sold=press;soldAt=0
                hush()
            }
            press=0;pressAt = -1
        }
        if fresh {
            page=Self.page(now,here())
            key=Float(page.gear);flats=page.flats
            if at != 0 {
                catchUp(at)
                if sold==0 {joinIn(at)}
            }
        }
        if sold != 0 {
            playSale(at)
        } else {
            playChord(at)
            if running {
                runUp()
            } else {
                playBass(at)
                playTune(at)
                playKit(at)
            }
            playBand(at)
            playTricks(at)
        }
        step+=1
        // The short half of a long and short comes early, unless something has
        // been told that it will land there, and then it comes when it should.
        let wanted=step==turnAt || step==stageAt || step==pressAt
        let early:Double=(step&3)==3 && !wanted ? page.lilt:0
        due=step<Self.steps ? Double(step)*0.25-early:Double.infinity
    }

    // Joining halfway through a bar, so find out what the chord is.
    private mutating func catchUp(_ at:Int) {
        let c=Self.held(page.chord,at)
        if c>0 {harmony=c}
    }
    // And anybody who ought to be holding a note had better start.
    private mutating func joinIn(_ at:Int) {
        let left:Float=Float(16-at)*Self.stepTime
        let b=Self.held(page.squeeze,at),d=Self.held(page.bass,at),v=Self.held(page.sing,at)
        if b>6 && Self.digit(page.squeeze,at)==0 {squeeze(b,left)}
        if page.low==3 && d>0 && Self.digit(page.bass,at)==0 {oomph(d,left,1)}
        if v>3 && v<13 && Self.digit(page.sing,at)==0 {sing(v,left)}
    }
    // The last thing anybody was told on this row.
    private static func held(_ row:Row,_ at:Int)->Int {
        for i in stride(from:at,through:0,by:-1) {
            let d=digit(row,i)
            if d>0 {return d}
        }
        return 0
    }

    // MARK: Playing them

    private mutating func playChord(_ at:Int) {
        let c=Self.digit(page.chord,at)
        if c>0 {harmony=c}
    }
    // One of the four notes of the chord, as a MIDI number.
    private func tone(_ i:Int)->Int {
        let degree=(Self.chord(harmony)>>(12-4*i))&15
        return 50+Self.semitones(degree,flats)
    }
    // A MIDI number to Hz, in whatever gear we are in, on whatever is left in
    // the battery.
    @inline(__always) private func pitch(_ note:Int)->Float {
        440*exp((Float(note-69)+key-tired)*0.057762265)
    }

    private mutating func playBass(_ at:Int) {
        let d=Self.digit(page.bass,at)
        if d==0 {return}
        oomph(d,Float(Self.gap(page.bass,at))*Self.stepTime,(at&7)==0 ? 1:0.86)
    }
    private mutating func oomph(_ d:Int,_ long:Float,_ force:Float) {
        if d==15 {tubaGate=0;tubaLeft=0;return}
        let note=26+Self.semitones(d,flats)
        tubaTo=pitch(note)
        if tubaLevel<0.05 {tubaHz=tubaTo}
        switch page.low {
        case 0:
            tubaLipsTo=1;tubaRise=75
            tubaGate=force;tubaOpen=force
            tubaLeft=min(long*0.8,0.55)
        case 1:
            tubaLipsTo=0;tubaRise=200
            tubaGate=0.8*force
            tubaLeft=min(long*0.75,0.4)
            harp.strike(.pluck,pitch(note+12),0.95*force,0.05,long*0.9,pace)
        case 2:
            tubaLipsTo=0.8;tubaRise=100
            tubaGate=force;tubaOpen=0.9*force
            tubaLeft=min(long*0.7,0.35)
            harp.strike(.pluck,pitch(note+12),0.75*force,0.05,long*0.8,pace)
        default:
            tubaLipsTo=0.25;tubaRise=6
            tubaGate=0.7*force;tubaOpen=0.2
            tubaLeft=long+0.12
        }
    }

    private mutating func playTune(_ at:Int) {
        let d=Self.digit(page.tune,at),u=Self.digit(page.duo,at)
        if d==15 {
            hushTune()
        } else if d>0 {
            let long:Float=Float(Self.gap(page.tune,at))*Self.stepTime*page.legato
            let force:Float=(at&7)==0 ? 1:((at&3)==0 ? 0.9:0.76)
            speak(d,page.cast,long,force,page.late+0.004*luck(),at)
        }
        if u>0 && u<15 {
            // She is never late.
            let long:Float=Float(Self.gap(page.duo,at))*Self.stepTime*page.legato
            speak(u,page.pair,long,(at&7)==0 ? 0.9:0.8,0,at)
        }
    }

    // One note of a tune, by everybody who has been given it.
    private mutating func speak(_ d:Int,_ who:Int,_ long:Float,_ force:Float,
                                _ after:Float,_ at:Int) {
        let note=62+Self.semitones(d,flats)
        // A flick off the note above at the front of a long one, from the two
        // who can't help themselves.
        let flick:Float=at==0 && long>0.2 && page.legato<1 ? 1.12:1
        if who&Who.fiddle != 0 {say(Who.fiddle,note,force,long,flick,after)}
        if who&Who.second != 0 {say(Who.second,note,force,long,1,after+0.007)}
        if who&Who.whistle != 0 {say(Who.whistle,note+12,force,long,flick,after)}
        if who&Who.saw != 0 {say(Who.saw,note,force,long,1,after)}
        if who&Who.squeeze != 0 {say(Who.squeeze,note+page.reach,force,long,1,after)}
        if who&Who.other != 0 {say(Who.other,note+page.reach,force,long,1,after)}
        if who&Who.cornet != 0 {say(Who.cornet,note,force,long,1,after+0.004)}
        if who&Who.flugel != 0 {say(Who.flugel,note,force,long,1,after)}
        if who&Who.euph != 0 {say(Who.euph,note-12,force,long,1,after+0.006)}
        if who&Who.piano != 0 {
            say(Who.piano,note,force,long,1,after)
            say(Who.piano,note+12,force*0.9,long,1,after)
        }
        if who&Who.pizz != 0 {say(Who.pizz,note,force,long,1,after)}
        if who&Who.banjo != 0 {say(Who.banjo,note,force,long,1,after)}
        if who&Who.glass != 0 {say(Who.glass,note+12,force,long,1,after)}
        if who&Who.bells != 0 {say(Who.bells,note+12,force,long,1,after)}
        if who&Who.vibes != 0 {say(Who.vibes,note+12,force,long,1,after)}
        if who&Who.hum != 0 {say(Who.hum,note-24,force,long,1,after)}
    }
    private mutating func say(_ who:Int,_ note:Int,_ force:Float,_ long:Float,
                              _ lead:Float,_ after:Float) {
        let hz:Float=pitch(note)
        if after>0.0005 && notes.add(Int32(who),after,force,hz,long,lead) {return}
        sound(who,hz,force,long,lead)
    }
    private mutating func sound(_ who:Int,_ hz:Float,_ force:Float,_ long:Float,_ lead:Float) {
        let tongue:Float=page.legato<1 ? 1:0
        switch who {
        case Who.fiddle:bow.play(0,hz,0.9*force,long,lead,0.009*tongue)
        case Who.second:bow.play(2,hz,0.75*force,long,lead,0.009*tongue)
        case Who.whistle:pipe.play(0,hz,0.8*force,long,lead,0.006*tongue)
        case Who.saw:pipe.play(1,hz,force,long+0.1,1,0)
        case Who.squeeze:reed.play(0,hz,0.9*force,long,1,0.007*tongue)
        case Who.other:reed.play(1,hz,0.8*force,long,1,0.007*tongue)
        case Who.cornet:horn.play(0,hz,0.9*force,long,1,0.012*tongue)
        case Who.flugel:horn.play(1,hz,0.7*force,long,1,0.012*tongue)
        case Who.euph:horn.play(3,hz,0.85*force,long,1,0.014*tongue)
        case Who.piano:harp.strike(.upright,hz,0.68*force,-0.1,long+0.03,pace)
        case Who.pizz:harp.strike(.pizz,hz,0.8*force,0.1,0.5,pace)
        case Who.banjo:harp.strike(.banjo,hz,0.8*force,-0.3,max(long,0.2),pace)
        case Who.glass:harp.strike(.glass,hz,0.6*force,0.2,2.5,pace)
        case Who.bells:harp.strike(.bell,hz,0.5*force,0.15,1.5,pace)
        case Who.vibes:harp.strike(.vibes,hz,0.75*force,0,long+0.3,pace)
        case Who.hum:hum(hz,force,long)
        default:break
        }
    }

    private mutating func playBand(_ at:Int) {
        let b=Self.digit(page.squeeze,at),h=Self.digit(page.horns,at)
        let v=Self.digit(page.sing,at),c=Self.digit(page.comp,at)
        if b>0 {squeeze(b,Float(Self.gap(page.squeeze,at))*Self.stepTime)}
        if h>0 {fanfare(h,Float(Self.gap(page.horns,at))*Self.stepTime)}
        if v>0 {sing(v,Float(Self.gap(page.sing,at))*Self.stepTime)}
        if c==15 {
            harp.hush()
        } else if c>9 && c<14 {
            pluck(c-10,0.6,0.25)
        } else if c>0 && c<10 {
            let force:Float=0.34+0.14*Float((c-1)%3)
            let room:Float=Float(Self.gap(page.comp,at))*Self.stepTime
            let long:Float=c<4 ? 0.085:(c<7 ? 0.28:room)
            for i in 0..<4 {pluck(i,force,long)}
        }
    }
    private mutating func pluck(_ i:Int,_ force:Float,_ long:Float) {
        let away:Float=0.2*Float(i)-0.35
        harp.strike(page.band,pitch(tone(i)+page.lift),force,away,long,pace)
    }
    private mutating func squeeze(_ b:Int,_ room:Float) {
        if b==15 {box.hush();return}
        if b>9 {return}
        let force:Float=0.6+0.2*Float((b-1)%3)
        let long:Float=b<4 ? min(room,0.085):(b<7 ? min(room,0.26):room+0.12)
        for i in 0..<4 {
            box.play(i,pitch(tone(i)),force,long,1,b>6 ? 0:0.004)
        }
    }
    // The brass, or as much of it as hasn't got a tune.
    private mutating func fanfare(_ h:Int,_ room:Float) {
        if h==15 {horn.hush();return}
        if h>9 {return}
        let busy=page.cast|page.pair
        let force:Float=0.55+0.18*Float((h-1)%3)
        let long:Float=h<4 ? min(room,0.12):(h<7 ? min(room,0.3):room)
        for i in 0..<4 {
            if i==0 && busy&Who.cornet != 0 {continue}
            if i==1 && busy&Who.flugel != 0 {continue}
            if i==3 && busy&Who.euph != 0 {continue}
            horn.play(i,pitch(tone(3-i)),force,long,1,h>6 ? 0:0.006)
        }
    }

    private mutating func sing(_ v:Int,_ room:Float) {
        if v==15 {songGate=0;songLeft=0;songWait=0;return}
        let word=(v-1)/3,force:Float=0.6+0.17*Float((v-1)%3)
        let short=word==0 || word==4
        songTo=V4(pitch(tone(3)),pitch(tone(2)),pitch(tone(1)),pitch(tone(0)-12))
        if songLevel<0.06 {songHz=songTo*0.97}
        songForce=force;songAge=0;songSize=0.9
        songCrewTo=Self.parts;songGlide=40
        songLeft=short ? min(room,0.2):room+0.12
        songRise=short ? 130:7;songFall=short ? 40:6
        songShutTo=word==3 ? 1:0
        songGate=force;songWait=0
        switch word {
        case 0:
            songGate=0.08;songWait=0.014
            mouth=Self.vowel(3);mouthTo=Self.vowel(0)
        case 1:mouthTo=Self.vowel(1)
        case 2:mouthTo=Self.vowel(0)
        case 3:mouthTo=Self.vowel(4)
        default:
            // From somewhere above it, like people do.
            mouth=Self.vowel(2);mouthTo=Self.vowel(5)
            songHz=songTo*1.12
        }
    }
    // Just him.
    private mutating func hum(_ hz:Float,_ force:Float,_ long:Float) {
        songTo=V4(repeating:hz)
        songForce=force;songAge=0;songSize=0.95
        songCrewTo=V8(2.2,0,0,0,0,0,0,0);songGlide=17
        songLeft=long;songRise=16;songFall=11
        songShutTo=1
        if songLevel<0.03 {
            // Nobody else is singing, so he can start as he means to go on.
            songHz=songTo*0.93
            songCrew=songCrewTo;songAlone=1;songShut=1
        }
        songGate=0.8*force;songWait=0
        mouthTo=Self.vowel(4)
    }

    private mutating func playKit(_ at:Int) {
        let k=Self.digit(page.kick,at),s=Self.digit(page.snare,at)
        switch k {
        case 1...9:hit(.drum,0.25+0.08*Float(k),1)
        case 10...12:hit(.stamp,0.3+0.23*Float(k-9),1)
        case 13:hit(.heart,0.95,1)
        case 14:hit(.heart,0.7,1.12)
        default:break
        }
        switch s {
        case 0:break
        case 1...9:tap(.snare,0.003*luck(),0.07+0.1*Float(s),1+0.01*Float(s))
        case 10...12:
            let force:Float=0.4+0.2*Float(s-9)
            hit(.snare,force*0.35,0.98)
            tap(.snare,0.022,force,1)
        default:
            let force:Float=0.15+0.12*Float(s-12)
            hit(.snare,force,1)
            tap(.snare,0.028,force*0.9,1);tap(.snare,0.056,force*0.95,1)
        }
        playWood(Self.digit(page.wood,at))
        playTick(Self.digit(page.tick,at),at)
    }
    private mutating func playWood(_ w:Int) {
        switch w {
        case 1:hit(.spoon,0.4,1+0.03*luck())
        case 2:hit(.spoon,0.8,1)
        case 3:hit(.spoon,0.7,1);tap(.spoon,0.021,0.9,1.04)
        case 4:
            // Down the washboard, and then up it.
            hit(.board,0.65,1)
            tap(.board,0.012,0.5,1);tap(.board,0.024,0.4,1)
        case 5:hit(.board,0.35,1);tap(.board,0.012,0.5,1)
        case 6:hit(.block,0.7,1)
        case 7:hit(.block,0.7,0.76)
        case 8:hit(.triangle,0.8,1)
        case 9:hit(.jingle,0.8,1)
        case 10:
            hit(.hand,0.7,1)
            tap(.hand,0.011,0.8,1);tap(.hand,0.023,0.9,1)
        case 11:hit(.cup,0.45+0.45*luck(),0.95+0.1*luck())
        case 12:
            tins.stand(2,1.2*luck()-0.6)
            hit(.rope,0.35+0.5*luck(),0.9+0.25*luck())
        case 13:
            // Always on one of the notes of the chord.
            let which=Int(luck()*3.99)&3
            tins.stand(3,1.4*luck()-0.7)
            hit(.drip,0.4+0.5*luck(),pitch(tone(which)+24)*0.001)
        default:break
        }
    }
    private mutating func playTick(_ t:Int,_ at:Int) {
        switch t {
        case 1...3:hit(.tick,0.25+0.22*Float(t),1)
        case 4...6:hit(.tick,0.25+0.2*Float(t-3),0.79)
        case 7:harp.strike(.bell,pitch(86),0.7,0.3,2.2,pace)
        case 8:hit(.box,0.75,0.82)
        case 9:hit(.box,0.55,1.24)
        case 10...12:hit(.knock,0.35+0.2*Float(t-9),0.98+0.04*luck())
        case 15:
            // Bell ringers go down the scale as well. They call it rounds.
            let note=62+Self.semitones(8-(round&7),flats)
            let long:Float=Self.gap(page.tick,at)>4 ? 4:0.9
            harp.strike(.church,pitch(note),0.62,0.5-0.14*Float(round&7),long,pace)
            round+=1
        default:break
        }
    }

    private mutating func playTricks(_ at:Int) {
        let trick=Self.digit(page.fx,at)
        if trick==0 {return}
        let room:Float=Float(Self.gap(page.fx,at))*Self.stepTime
        switch trick {
        case 1:hit(.clash,0.85,1)
        case 2:hit(.clash,1,1);boom(1)
        case 3:gale.blow(1,Float(16-at)*Self.stepTime,0.8)
        case 5:gale.blow(3,3.3+luck(),0.35+0.25*luck())
        case 8:hit(.splash,0.8,1)
        case 9:lungs.blow(5,min(room,1.4),0.7)
        case 10:lungs.blow(6,min(room,1.6),0.8)
        case 11:lungs.blow(7,room*0.96,0.9)
        case 12:lungs.blow(8,room*0.96,0.8)
        case 14:
            // Not faded. Sawn.
            hush()
            harp.sawn()
            chop=0.15
        default:break
        }
    }

    // One bar, or what is left of one, for everybody to get their coats.
    private mutating func runUp() {
        let left=max(turnAt-step,1)
        let force:Float=max(0.2,0.95-0.05*Float(left))
        hit(.snare,force*0.75,1)
        if left<=4 {tap(.snare,Self.stepTime*0.5,force*0.55,1.03)}
        if (left&3)==0 {
            // The tuba takes the stairs.
            hit(.stamp,force,1)
            oomph(8-min(left/4,4),Self.stepTime*3,force)
        }
    }

    // The hand has stopped. 1 is you, 2 is somebody else and 3 is her.
    private mutating func playSale(_ at:Int) {
        let n=soldAt
        soldAt+=1
        let pom=n==0 || n==4 || n==8
        if sold != 3 {
            // Whatever the hand was doing to everybody, it has let go of them.
            page.desk=Self.desk(1);page.legato=0.9;page.push=1.4
            page.low=sold==1 ? 2:0
            page.reed=2;page.reach=0
        }
        switch sold {
        case 1:
            // Pom, pom, pom, except that it is the one out of the middle of the
            // tune. So you have bought something, and it isn't over.
            if pom {
                harmony=1
                chorus(5,Who.cornet|Who.fiddle|Who.squeeze|Who.pizz,0.95)
                hit(.drum,0.9,1);hit(.spoon,0.9,1)
            }
            if n==0 {harp.strike(.bell,pitch(86),0.8,0.3,2.5,pace)}
            if n==12 {speak(8,Who.squeeze|Who.pizz,0.2,0.8,0,1)}
            if n==15 {speak(9,Who.squeeze|Who.pizz,0.08,0.7,0,1)}
        case 2:
            // Treve.
            if n==0 {
                harmony=6
                oomph(6,0.9,1)
                hit(.block,0.9,0.76)
                horn.play(3,pitch(59),0.8,1.1,1.02,0)
            }
            // And down five steps for whoever was going to have it.
            if n>1 && n<10 {horn.to[3]=pitch(59)*(1-0.028*Float(n))}
            if n==7 {squeeze(1,0.1)}
            if n==11 {hit(.cup,0.8,0.9)}
        default:
            if pom {
                // One. One. One.
                harmony=15
                let everybody=Who.cornet|Who.fiddle|Who.whistle|Who.squeeze|Who.piano
                chorus(8,everybody,1)
                hit(.drum,1,1);hit(.stamp,1,1);hit(.snare,0.8,1)
                harp.strike(.church,pitch(62),0.7,0.1*Float(n-4),1.2,pace)
            }
            if n==0 {
                hit(.clash,1,1)
                harp.strike(.bell,pitch(86),0.9,0.3,2.5,pace)
            }
            if n==8 {sing(8,1.6)}
            if n>11 {
                hit(.snare,min(0.8,0.2+0.045*Float(n-12)),1)
                if n==12 {gale.blow(1,Float(16-at)*Self.stepTime,0.8)}
            }
        }
    }
    // Everybody, once, on the same thing.
    private mutating func chorus(_ d:Int,_ who:Int,_ force:Float) {
        let long:Float=Self.stepTime*3
        speak(d,who,long,force,0,1)
        oomph(8,long,force)
        squeeze(3,long)
        for i in 1..<4 {horn.play(i,pitch(tone(3-i)),0.8*force,long,1,0.006)}
    }

    // MARK: Hitting things

    private mutating func tap(_ what:Hit,_ after:Float,_ force:Float,_ tone:Float) {
        if after>0.0005 && taps.add(what.rawValue,after,force,tone,0,0) {return}
        hit(what,force,tone)
    }
    private mutating func release(_ on:Float) {
        if taps.live != 0 {
            for n in 0..<16 {
                let bit:UInt32=1<<UInt32(n)
                if taps.live&bit==0 {continue}
                taps.wait[n]-=on
                if taps.wait[n]>0 {continue}
                taps.live &= ~bit
                let force=taps.hard[n],tone=taps.tone[n]
                if let what=Hit(rawValue:taps.what[n]) {hit(what,force,tone)}
            }
        }
        if notes.live != 0 {
            for n in 0..<16 {
                let bit:UInt32=1<<UInt32(n)
                if notes.live&bit==0 {continue}
                notes.wait[n]-=on
                if notes.wait[n]>0 {continue}
                notes.live &= ~bit
                let who=Int(notes.what[n]),hz=notes.tone[n],force=notes.hard[n]
                let long=notes.long[n],lead=notes.lead[n]
                sound(who,hz,force,long,lead)
            }
        }
    }

    private mutating func hit(_ what:Hit,_ force:Float,_ tone:Float) {
        switch what {
        case .drum:
            // The big one off the front of a carnival. A scene lands with one of
            // these and so does its first bar, and then the harder one counts.
            let hard:Float=kick.y==1 ? max(force,kick.x*3.0303):force
            seam+=kickTone;kickTone=0;kickPhase=0
            kickLow=48*tone;kickSpan=80*tone
            kick=V4(0.33*hard,1,0.085*hard,max(kick.w,hard))
            kickRate=V4(9,28,240,8)*pace
        case .heart:
            seam+=kickTone;kickTone=0;kickPhase=0
            kickLow=42*tone;kickSpan=30*tone
            kick=V4(0.34*force,1,0,kick.w)
            kickRate=V4(17,26,300,12)*pace
        case .stamp:
            skins.strike(1,Self.boards,force,tone,pace)
            puff[7]=max(puff[7],force*0.5)
        case .snare:
            puff[0]=max(puff[0],force);puff[1]=max(puff[1],force)
            skins.strike(0,Self.shell,force,tone,pace)
        case .hand:puff[7]=max(puff[7],force)
        case .clash:
            puff[4]=max(puff[4],force);puff[5]=max(puff[5],force*0.95)
        case .splash:puff[3]=max(puff[3],force)
        case .spoon:tins.strike(0,Self.spoons,force,tone,pace)
        case .board:puff[2]=max(puff[2],force)
        case .block:tins.strike(1,Self.woodBlock,force,tone,pace)
        case .tick:tins.strike(1,Self.clockwork,force,tone,pace)
        case .triangle:tins.strike(2,Self.triangleBar,force,tone,pace)
        case .jingle:
            puff[6]=max(puff[6],force)
            tins.strike(2,Self.jingles,force*0.8,tone,pace)
        case .cup:tins.strike(2,Self.teaCup,force,tone,pace)
        case .rope:tins.strike(2,Self.mast,force,tone,pace)
        case .drip:tins.strike(3,Self.water,force,tone,pace)
        case .box:
            skins.strike(2,Self.fishBox,force,tone,pace)
            puff[7]=max(puff[7],force*0.25)
        case .knock:
            // In scene 4 you are on the same side of it as he is.
            if now==4 {
                tins.strike(1,Self.tubSide,force,tone,pace)
            } else {
                skins.strike(3,Self.tubSide,force,tone,pace)
            }
            knock=max(knock,min(1,force))
        }
    }
    private mutating func boom(_ force:Float) {
        // From the top of the drum, unless it is still going from last time.
        if boomNow<0.01 {boomPhase=0}
        boomLevel=max(boomLevel,force)
        boomHz=92
    }

    // From nought to one, and different every time.
    @inline(__always) private mutating func luck()->Float {
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
        return Float(seed>>8)*5.9604645e-8
    }

    // MARK: When

    /// The beat that a scene asked for now would land on. It can be 512, which
    /// is the top again, so landing less the beat is always how long to wait.
    static func landing(_ beat:Double,_ scene:Int)->Double {
        let from:Double=min(loopBeats,max(0,beat))
        let at=Int((from*4).rounded(.up)),apart=grid(known(scene))
        return Double((at+apart-1)/apart*apart)*0.25
    }
    // How many sixteenths apart the places are that a scene can start.
    private static func grid(_ scene:Int)->Int {
        switch scene {
        case 1,5:return 4
        case 4,6:return 1
        default:return 16
        }
    }

    // MARK: The phone

    /// Hedley's phone. It has its own clock and nothing in here knows there is
    /// any other music. x is the speaker, y is what it does to whatever it is
    /// lying on, and neither of them is left or right.
    struct Phone {
        /// Where the tune has got to, 0 ..< 32, and -1 when it isn't ringing.
        private(set) var beat:Double = -1
        /// The screen, 0...1. It comes on before the noise does.
        private(set) var glow:Float=0

        private var ringing=false,awake=false,wait:Double=0,step=0,tick=0
        private var pace:Float=0,span:Float=0,beatStep:Double=0,thick:Float=1
        // The tune, and the bit that goes oompah. Each one is a square wave,
        // and a square wave is two saws half a turn apart.
        private var turn=V4(0,0.5,0,0.5),rise=V4(repeating:0.005)
        private var slope=V4(repeating:200)
        private var gate=V2.zero,level=V2.zero,ease=V2.zero,left=V2.zero
        // A chord, on a phone that can only manage one note at a time.
        private var root=0,rollAge:Float=0,rollLeft:Float=0
        private var coneA:Float=0,coneB:Float=0,cone=V4(1,0,0,1)
        // Four notes that the side of a tub likes, the motor, and the bag.
        private var wall=V4.zero,rush=V4.zero,bend=V4.zero,keep=V4.zero
        private var motor:Float=0,motorLeft:Float=0,spin:Float=0
        private var bag:Float=0,bagDull:Float=0

        init() {}

        /// Give it the music's beat and it comes in on the next bar line. Leave
        /// that out and it comes in now.
        mutating func set(_ ringing:Bool,_ beat:Double = -1) {
            if ringing==self.ringing {return}
            self.ringing=ringing
            if !ringing {
                self.beat = -1
                gate=V2.zero;left=V2.zero;rollLeft=0;motorLeft=0
                return
            }
            awake=true;tick=0;step=0;wait=0
            if beat>0 && beat<1_000_000 {
                let into:Double=beat.truncatingRemainder(dividingBy:4)
                if into>0 {wait=4-into}
            }
        }

        mutating func sample(_ dt:Float,_ noise:Float)->SIMD2<Float> {
            if !awake {return SIMD2<Float>(0,0)}
            let dt:Float=min(max(0.000005,dt),0.000125)
            if tick==0 {tend(dt)}
            tick=(tick+1)&15
            let hiss:Float=min(max(-1,noise),1)

            level+=(gate-level)*ease
            turn+=rise
            turn-=floor(turn)
            let saw:V4=TidePrice.saws(turn,slope)
            let lead:Float=(saw.x-saw.y)*level.x,low:Float=(saw.z-saw.w)*level.y
            let raw:Float=lead*0.5+low*0.27

            // A speaker the size of a penny, turned up too far.
            let d:Float=raw-coneB
            let middle:Float=coneA*cone.x+d*cone.y
            let under:Float=coneB+coneA*cone.y+d*cone.z
            coneA=middle*2-coneA
            coneB=under*2-coneB
            let top:Float=raw-under-middle*cone.w
            let loud:Float=middle*1.1+top*0.6
            let speaker:Float=loud/(1+abs(loud)*0.7)*0.3

            // The motor has a weight on it, bolted on crooked, and once a turn
            // it hits whatever is there.
            spin+=motor*dt
            if spin>=1 {
                spin-=1
                let part:Float=motor*(1.0/175)
                let thud:Float=part*part*(0.75+0.25*hiss)
                rush+=V4(0.05,0.034,0.022,0.012)*thud
                bag=max(bag,0.05*part)
            }
            wall+=bend*rush
            rush-=bend*wall
            wall*=keep
            rush*=keep
            bag-=bag*(dt*260)
            let crackle:Float=hiss*thick*bag
            bagDull+=(crackle-bagDull)*min(1,dt*21000)
            let felt:Float=TidePrice.total(wall)+crackle-bagDull
            return SIMD2<Float>(speaker,felt*1.6)
        }

        @inline(never) private mutating func tend(_ dt:Float) {
            if dt != pace {fit(dt)}
            let on=span
            if ringing {
                if wait>0 {
                    // Over the line, so it starts with the next sixteen samples,
                    // which is when everybody else does.
                    wait-=beatStep
                    if wait<=0 {beat=0-wait}
                } else {
                    if beat<0 {beat=0}
                    if beat>=Double(step)*0.25 {play()}
                    beat+=beatStep
                    if beat>=32 {beat-=32;step=0}
                }
            }
            for n in 0..<2 {
                if left[n]>0 {
                    left[n]-=on
                    if left[n]<=0 {gate[n]=0}
                }
                ease[n]=min(0.5,dt*(gate[n]>level[n] ? 1100:700))
                if gate[n]==0 && level[n]<0.00002 {level[n]=0}
            }
            gate-=gate*min(1,on*2.5)
            if rollLeft>0 {
                // Three notes one after another, quick enough to be a chord.
                rollLeft-=on;rollAge+=on
                hum(root+7+2*(Int(rollAge*44)%3))
            }

            if motorLeft>0 {motorLeft-=on}
            let wanted:Float=motorLeft>0 ? 175:0
            motor+=(wanted-motor)*min(1,on*(wanted>motor ? 30:26))
            if wanted==0 && motor<14 {motor=0;spin=0}
            if bag<0.00002 {bag=0}
            if abs(bagDull)<0.000001 {bagDull=0}
            if TidePrice.total(wall*wall+rush*rush)<1e-10 {wall=V4.zero;rush=V4.zero}
            if level.x==0 && level.y==0 && coneA*coneA+coneB*coneB<1e-10 {coneA=0;coneB=0}

            let shine:Float=ringing ? 1:0,quick:Float=ringing ? 30:6
            glow+=(shine-glow)*min(1,on*quick)
            if !ringing && glow<0.004 {glow=0}
            let heard:Bool=level.x>0 || level.y>0 || coneA != 0 || coneB != 0
            let felt:Bool=motor>0 || wall != V4.zero || bag>0 || bagDull != 0
            awake=ringing || heard || felt || glow>0
        }

        // Once a sixteenth, and dead on it. Nobody is playing this.
        private mutating func play() {
            let line=step>>4,at=step&15
            step+=1
            if at==0 {
                // It buzzes where the last bar ought to be as well.
                motorLeft=line<7 ? 0.22:0.17
            } else if at==8 && line<7 {
                motorLeft=0.22
            }
            if line>6 {return}
            let row=TidePrice.dotted(TidePrice.ebb(line))
            let d=TidePrice.digit(row,at)
            if d>0 {
                let hz:Float=TidePrice.tuned(74+TidePrice.semitones(d,0))*1.003
                rise.x=hz*pace;rise.y=hz*pace
                slope.x=1/rise.x;slope.y=1/rise.y
                gate.x=1
                left.x=Float(TidePrice.gap(row,at))*TidePrice.stepTime*0.82
                let firm:Float=(at&3)==0 ? 1:0.7
                rush+=V4(0.06,0.06,0.05,0.035)*firm
            }
            root=TidePrice.digit(0x1565_4150_0000_0000,line)
            if at==0 || at==8 || (at==4 && line==3) {
                rollLeft=0
                hum(root);gate.y=1;left.y=0.16
            } else if (at==4 || at==12) && line != 3 {
                rollLeft=0.13;rollAge=0
                gate.y=0.75;left.y=0.13
            }
        }
        private mutating func hum(_ degree:Int) {
            let hz:Float=TidePrice.tuned(62+TidePrice.semitones(degree,0))*1.003
            rise.z=hz*pace;rise.w=hz*pace
            slope.z=1/rise.z;slope.w=1/rise.w
        }

        private mutating func fit(_ dt:Float) {
            // Whatever was sounding has to be the same note at the new rate.
            if pace>0 {
                rise*=dt/pace
                slope=V4(repeating:1)/rise
            } else {
                rise=V4(repeating:587*dt)
                slope=V4(repeating:1)/rise
            }
            pace=dt;span=dt*16
            beatStep=Double(dt)*16*(TidePrice.bpm/60)
            thick=(0.0000208333/dt).squareRoot()
            let g:Float=tan(Float.pi*min(2300*dt,0.45)),loose:Float=0.8
            let first:Float=1/(1+g*(g+loose))
            cone=V4(first,g*first,g*g*first,loose)
            let hz=V4(212,540,1290,2870),fall=V4(38,55,85,140)
            for i in 0..<4 {
                bend[i]=2*sin(Float.pi*min(hz[i]*dt,0.42))
                keep[i]=exp(-dt*fall[i])
            }
        }
    }

    // MARK: The tune

    // Digits are notes of the scale. 1 is the D above middle C, 8 is the next
    // one up, and in this one the first note of every bar is a countdown.
    private static func ebb(_ line:Int)->Row {
        switch line&7 {
        case 0:return 0x8000_5060_8000_A090
        case 1:return 0x7000_5060_7000_9080
        case 2:return 0x6050_6080_6050_3010
        case 3:return 0x5000_5000_5000_8090
        case 4:return 0xB000_8090_B000_D0C0
        case 5:return 0xA000_8090_A000_C0B0
        case 6:return 0x9080_7060_5000_6070
        // This is the one that is missing.
        default:return 0x8000_8000_8000_0000
        }
    }
    // A hornpipe goes long, short, long, short.
    private static func dotted(_ row:Row)->Row {
        (row&0xFF0F_FF0F_FF0F_FF0F)|((row&0x00F0_00F0_00F0_00F0)>>4)
    }
    // The way everybody plays it, with nothing in the last bar, and then the
    // same with the bounce taken out.
    private static func his(_ line:Int)->Row {(line&7)==7 ? 0:dotted(ebb(line))}
    private static func straight(_ line:Int)->Row {(line&7)==7 ? 0:ebb(line)}

    // Her part, to go underneath. Plain crotchets, dead on the beat, and it
    // keeps leaving gaps for him to be clever in.
    private static func under(_ line:Int)->Row {
        switch line&7 {
        case 0:return 0x3000_3000_5000_0000
        case 1:return 0x2000_2000_5000_0000
        case 2:return 0x1000_3000_3000_1000
        case 3:return 0x2000_2000_2000_4000
        case 4:return 0x6000_6000_8000_0000
        case 5:return 0x5000_5000_8000_0000
        case 6:return 0x4000_2000_2000_4000
        default:return 0x3000_3000_3000_0000
        }
    }
    private static func hers(_ line:Int)->Row {(line&7)==7 ? 0:under(line)}

    // The back half. The front half goes down eight to one and this comes up
    // one to eight, over the same chords, moving wherever the other one is
    // standing still. So they fit on top of each other, and nobody gets to find
    // that out until scene 9.
    private static func flood(_ line:Int)->Row {
        switch line&7 {
        case 0:return 0x1030_5000_3050_8000
        case 1:return 0x2050_7000_5070_9000
        case 2:return 0x3000_6000_8000_6000
        case 3:return 0x4000_7000_9000_9070
        case 4:return 0x5060_8000_6080_B000
        case 5:return 0x6080_A000_80A0_C000
        case 6:return 0x7090_B000_90B0_E000
        default:return 0x8000_8000_8000_0000
        }
    }

    // Two more for the van, because it is a long way to Truro. This one goes
    // round in threes while everybody else is counting four.
    private static func reel(_ line:Int)->Row {
        switch line&7 {
        case 0,5:return 0xA080_50A0_8050_A080
        case 1:return 0x9070_5090_7050_9070
        case 2:return 0x8060_3080_6030_8060
        case 3:return 0x5060_7080_9070_5000
        case 4:return 0xB080_60B0_8060_B080
        case 6:return 0x9070_5040_2050_7090
        default:return 0x0000_0000_0000_8090
        }
    }
    // And these are the gulls.
    private static func gulls(_ line:Int)->Row {
        switch line&7 {
        case 0,5:return 0xC0C0_A0C0_8050_80A0
        case 1:return 0xC0C0_90C0_7050_7090
        case 2:return 0xD0D0_A0D0_8060_80A0
        case 3:return 0xC000_C000_C000_90B0
        case 4:return 0xD0D0_B0D0_8060_80B0
        case 6:return 0xB0B0_90B0_7050_6070
        default:return 0x0000_0000_0000_80A0
        }
    }

    // MARK: What goes under it

    // The same eight chords, whoever has the tune. There is no chord in the
    // last bar, so the one before it is still waiting to be answered.
    private static func ground(_ line:Int)->Row {
        switch line&7 {
        case 1,3:return 0x5000_0000_0000_0000
        case 2:return 0x6000_0000_0000_0000
        case 4:return 0x4000_0000_0000_0000
        case 6:return 0x2000_0000_7000_0000
        case 7:return 0
        default:return 0x1000_0000_0000_0000
        }
    }
    // Four notes of the scale each, counting up from the D below middle C.
    private static func chord(_ i:Int)->Int {
        switch i {
        case 1:return 0x358A        // home
        case 2:return 0x4689        // two, with its seventh
        case 3:return 0x3589        // home with a window open
        case 4:return 0x468B        // four
        case 5:return 0x2579        // five
        case 6:return 0x368A        // six
        case 7:return 0x4579        // five, with its seventh
        case 8:return 0x158F        // home, not saying which sort
        case 9:return 0x2589        // five, not yet
        case 10:return 0x4568       // four with a window open
        case 11:return 0x3568       // six, with its seventh
        case 12:return 0x4589       // five, not yet, and worse
        case 13:return 0x58AC       // home, further up
        case 14:return 0x188F       // one note
        default:return 0x158A       // home, and staying there
        }
    }

    // The bottom note of each bar.
    private static func root(_ line:Int)->Int {digit(0x8565_4858_0000_0000,line&7)}
    // Oom, and leave the pah to somebody else.
    private static func oom(_ line:Int)->Row {
        switch line&7 {
        case 0,5:return 0x8000_0000_5000_0000
        case 1:return 0x5000_0000_9000_0000
        case 2:return 0x6000_0000_A000_0000
        case 3:return 0x5000_5000_5000_0000
        case 4:return 0x4000_0000_8000_0000
        case 6:return 0x9000_0000_5000_0000
        default:return 0
        }
    }
    // The same, in more of a hurry.
    private static func trot(_ line:Int)->Row {
        switch line&7 {
        case 0:return 0x8000_5000_8000_5000
        case 1:return 0x5000_9000_5000_7000
        case 2:return 0x6000_A000_6000_A000
        case 3:return 0x5000_5000_5000_0050
        case 4:return 0x4000_8000_4000_6000
        case 5:return 0x8000_5000_8000_A000
        case 6:return 0x9000_9000_5000_7000
        default:return 0
        }
    }
    // Down the scale with the tune, and up it with the other one.
    private static func tumble(_ line:Int)->Row {
        (line&7)==7 ? 0:Row(8-(line&7))*0x1010_1010_1010_1010
    }
    private static func climb(_ line:Int)->Row {
        (line&7)==7 ? 0x8000_8000_8000_0000:Row(1+(line&7))*0x1000_1000_1000_1000
    }
    // A thumb and two fingers, on a banjo.
    private static func roll(_ line:Int,_ hot:Int)->Row {
        switch line&7 {
        case 3:return 0x2000_2000_2000_0000
        case 7:return 0
        default:return hot>0 ? 0xACDA_CDAD_ACDA_CDAD:0xA0C0_D0A0_C0D0_A0D0
        }
    }

    // MARK: Things to hit

    // Spoons, boots, a side drum and a washboard, and more of it the hotter it
    // gets. Everybody does the pom, pom, pom, and nobody does the last bar.
    private static func gallop(_ p:inout Page,_ hot:Int,_ line:Int) {
        switch hot {
        case 0:
            p.kick=0x7000_0000_7000_0000
            p.snare=0x0000_3000_0000_3000
            p.wood=0x2001_2001_2001_2001
        case 1:
            p.kick=0x8000_B000_8000_B000
            p.snare=0x1141_1141_1141_1142
            p.wood=0x2011_2011_2011_2031
        default:
            p.kick=0x9000_C000_9000_C060
            p.snare=0x2262_2262_2262_2263
            p.wood=0x4254_4254_4254_4254
        }
        if line==3 {
            p.kick=0x9000_9000_9000_0000
            p.snare=hot==0 ? 0:0x0000_0000_0000_3456
            p.wood=0x3000_3000_3000_2222
        } else if line==7 {
            p.kick=0;p.wood=0
            p.snare=hot==0 ? 0:0x0000_0000_0000_2457
        }
    }
    // One pair, two pairs, and a bit of showing off.
    private static func spoonfuls(_ line:Int)->Row {
        switch line&7 {
        case 0,4:return 0x2011_2012_2011_2022
        case 1,5:return 0x3010_2011_2202_2020
        case 2:return 0x2011_2211_2211_2211
        case 3:return 0x3000_3000_3000_2222
        case 6:return 0x3121_3121_3131_3333
        default:return 0
        }
    }
    // Where the last bar of the tune should be there is only him, on the lid.
    // To begin with he is joining in.
    private static func knocks(_ flats:Int)->Row {
        switch flats {
        case 0,1:return 0xC000_C000_C000_0000
        case 2:return 0xB000_B000_A000_0000
        case 3:return 0xB000_0A00_0000_0000
        case 4:return 0x0000_0A00_0000_0000
        default:return 0
        }
    }
    // One of these every so many sixteenths, whatever the bar lines think.
    private static func every(_ apart:Int,_ what:Row,_ since:Int,_ late:Int)->Row {
        var out:Row=0
        for i in 0..<16 where (max(since,0)*16+i)%apart==late {
            out|=what<<Row(60-4*i)
        }
        return out
    }
    // Twelve apart is one a second, eight is worried and six is worse.
    private static func heart(_ since:Int,_ apart:Int)->Row {
        every(apart,0xD,since,0)|every(apart,0xE,since,2)
    }
    // Ropes against masts. There is no wind to speak of, so not often.
    private static func rigging(_ bar:Int)->Row {
        if toss(bar,1)>0.6 {return 0}
        let at=Int(toss(bar,2)*11.9)
        var out:Row=0xC<<Row(60-4*at)
        if toss(bar,3)>0.4 {out|=0xC<<Row(52-4*at)}
        if toss(bar,4)>0.75 {out|=0xC<<Row(48-4*at)}
        return out
    }
    private static func drips(_ bar:Int)->Row {
        let one=Int(toss(bar,5)*15.9),two=Int(toss(bar,7)*15.9)
        var out:Row=0xD<<Row(60-4*one)
        if toss(bar,6)>0.55 {out|=0xD<<Row(60-4*two)}
        return out
    }

    // MARK: Stretching it

    // Half as fast: half a bar in the space of a whole one.
    private static func walk(_ row:Row,_ half:Int)->Row {
        var out:Row=0
        for i in 0..<8 {
            let one=Row(digit(row,(half&1)*8+i))
            out|=one<<Row(60-8*i)
        }
        return out
    }
    // And a quarter as fast, so that is one beat of it.
    private static func crawl(_ row:Row,_ beat:Int)->Row {
        var out:Row=0
        for i in 0..<4 {
            let one=Row(digit(row,(beat&3)*4+i))
            out|=one<<Row(60-16*i)
        }
        return out
    }
    // All of it on one note.
    private static func level(_ row:Row,_ note:Row)->Row {
        var out:Row=0
        for i in 0..<16 where digit(row,i)>0 {out|=note<<Row(60-4*i)}
        return out
    }

    // MARK: Scenes

    // What is on the page for this bar.
    private static func page(_ scene:Int,_ h:Here)->Page {
        var p:Page
        switch scene {
        case 0:p=market(h)
        case 1:p=auction(h)
        case 2:p=gently(h)
        case 3:p=drive(h)
        case 4:p=tub(h)
        case 5:p=count(h)
        case 6:p=stopped(h)
        case 7:p=away(h)
        case 8:p=sawn(h)
        default:p=home(h)
        }
        if h.ring {
            // The phone has the tune, and it only knows it in the one key and at
            // the one speed. Anybody who was playing it slower had better stop.
            let slow=scene==8 || (scene==7 && h.stage>0)
            let hushed=(scene==6 && h.stage==3) || (scene==9 && h.stage==1)
            if slow || hushed {p=tiptoe(h,p)}
            p.tune=0;p.duo=0;p.gear=0
            // And it is the phone's turn, so nobody drowns it.
            p.push=min(p.push,1.4)
        }
        return p
    }

    // It is ringing, and the joke is that the band knows this one. Very quiet,
    // because somebody is trying to work out which tub it is.
    private static func tiptoe(_ h:Here,_ from:Page)->Page {
        var p=from
        p.flats=h.flats;p.lilt=0.04;p.push=1.18
        p.chord=ground(h.line)
        p.low=1;p.bass=oom(h.line)
        p.band=Patch.pizz;p.lift=0
        p.comp=h.line==3 || h.line==7 ? 0:0x0000_2000_0000_2000
        p.squeeze=0xF000_0000_0000_0000
        p.wood=h.line==7 ? 0x0000_0000_B000_0000:0
        p.horns=0;p.sing=0;p.kick=0;p.snare=0;p.tick=0;p.fx=0
        return p
    }

    // Scene 0. A quarter to six on the quay. The tune goes by at a quarter of
    // the speed, four bars to a bar, and nobody would call it jaunty.
    private static func market(_ h:Here)->Page {
        if h.stage>1 {return cold(h)}
        if h.stage==1 {return indoors(h)}
        var p=Page()
        let k=max(h.since,0),line=(k>>2)&7,beat=k&3,turn=(k>>5)&3
        p.desk=desk(0);p.slow=true;p.damp=0.35
        p.late=0.03;p.legato=1
        if h.ring {return tiptoe(h,p)}
        p.wood=rigging(h.bar)
        if k%3==0 {p.fx=0x5000_0000_0000_0000}
        // Every other time round there are chords, and otherwise it is a drone.
        let plain=(turn&1)==0
        p.chord=plain ? 0x8000_0000_0000_0000:crawl(ground(line),beat)
        p.squeeze=0x7000_0000_0000_0000
        p.low=3
        let under=line==6 && beat<2 ? 2:root(line)
        p.bass=plain ? 0x8000_0000_0000_0000:Row(under)<<60
        let slow=crawl(straight(line),beat)
        switch turn {
        case 0:
            // Somebody is practising, a long way off.
            p.tune=slow;p.cast=Who.euph
        case 1:
            p.tune=slow;p.cast=Who.squeeze
            p.duo=crawl(hers(line),beat);p.pair=Who.flugel
            p.sing=0xB000_0000_0000_0000
        case 2:
            // Just the numbers, and a bell on a buoy.
            if beat==0 && line<7 {p.tune=Row(8-line)<<60}
            p.cast=Who.glass
            if k%5==2 {p.tick=0x0000_0000_F000_0000}
        default:
            p.tune=slow;p.cast=Who.fiddle
            p.sing=0x4000_0000_0000_0000
        }
        return p
    }
    // Through the foot bath. Half speed now, and somebody is moving boxes about
    // who has got rhythm.
    private static func indoors(_ h:Here)->Page {
        var p=Page()
        let k=max(h.since,0),line=(k>>1)&7,half=k&1,turn=(k>>4)&3
        p.desk=desk(0)
        p.desk.kit=0.75;p.desk.harp=0.95;p.desk.tuba=0.7;p.desk.reed=0.85
        p.desk.box=0.3;p.desk.park=0.5;p.desk.wet=0.8
        p.desk.kitCut=8;p.desk.time=2
        p.slow=true;p.lilt=0.07;p.late=0.022;p.legato=0.8
        if h.ring {return tiptoe(h,p)}
        p.chord=walk(ground(line),half)
        p.low=1;p.bass=walk(oom(line),half)
        p.comp=0x0000_2000_0000_2000
        p.squeeze=0x7000_0000_0000_0000
        p.tick=half==0 ? 0x8000_0090_0000_9000:0x8000_0000_8090_9000
        p.tune=walk(his(line),half)
        switch turn {
        case 0:
            p.cast=Who.squeeze;p.reed=1;p.reach = -12
        case 1:
            p.cast=Who.whistle
            p.sing=half==0 ? 0x5000_0000_0000_0000:0
        case 2:
            // Nobody has it. They are all looking at you.
            p.tune=0
            p.wood=0x0000_1000_0010_1000
            p.duo=walk(hers(line),half);p.pair=Who.pizz
        default:
            p.cast=Who.squeeze
            p.duo=walk(hers(line),half);p.pair=Who.other
        }
        return p
    }
    // One bulb and nine blue tubs. The first note of each bar, and that is all
    // there is left of it.
    private static func cold(_ h:Here)->Page {
        var p=Page()
        let k=max(h.since,0),turn=(k>>4)&3,n=(k>>1)&7
        p.desk=desk(0)
        p.desk.tuba=0.6;p.desk.box=0.35;p.desk.boxCut=0.9
        p.desk.wet=1.3;p.desk.time=4.4
        p.slow=true;p.damp=0.6;p.legato=1
        if h.ring {return tiptoe(h,p)}
        p.chord=0xE000_0000_0000_0000
        p.squeeze=0x7000_0000_0000_0000
        p.low=3;p.bass=0x1000_0000_0000_0000
        p.wood=drips(h.bar)
        if (k&1)==0 && n<7 {p.tune=Row(8-n)<<60;p.cast=Who.glass}
        if (turn&1)==1 {
            p.duo=0x5000_0000_0000_0000;p.pair=Who.fiddle
            p.desk.bow=0.3;p.desk.shiver=0.4
        }
        // One of them is trying not to sneeze.
        if k%32==29 {p.tick=0x0000_0000_A000_0000}
        return p
    }

    // Scene 1. The hand. Every eighth of the way down is one more chord. The
    // bass goes down with it and a whistle goes up, and that is both halves of
    // the tune, if you happen to know there are two.
    private static func auction(_ h:Here)->Page {
        var p=Page()
        p.desk=desk(1);p.lilt=0.06;p.legato=0.6
        let k=max(h.since,0),line=h.line,n=h.fall
        if n<0 {
            // Between lots. It is the tune all right, but Jory is reading it
            // out.
            p.chord=ground(line);p.bass=oom(line)
            p.comp=line==7 ? 0:0x0000_2000_0000_2000
            p.wood=line==7 ? 0x0000_0000_B000_0000:0x0000_6000_0000_7000
            p.desk.tuba=0.65;p.desk.kit=0.6
            switch (k>>3)&3 {
            case 0:
                p.tune=level(his(line),5);p.cast=Who.squeeze
                p.reed=1;p.reach = -12
            case 1:
                p.duo=hers(line);p.pair=Who.pizz
            case 2:
                // And this is Treve.
                p.tune=level(his(line),1);p.cast=Who.squeeze
                p.reed=3;p.reach = -12
            default:
                p.wood=line==7 ? 0:0x1001_1001_1001_1001
            }
            return p
        }
        if n>7 {
            // Nobody wanted it.
            p.chord=0x7000_0000_0000_0000
            p.wood=0x0000_0000_0000_B000
            return p
        }
        // Somebody may ring him up in the middle of this, and then it is his
        // tune that the bass goes down with.
        var down=Row(n==7 ? 5:8-n)
        p.chord=n==7 ? 0xC000_0000_0000_0000:(ground(n)>>60)<<60
        if h.ring {
            down=line==7 ? 0:Row(root(line))
            p.chord=ground(line)
        }
        p.legato=1
        // Every eighth is a bit louder than the one before it, until the last.
        p.push=1.18+0.045*Float(n)
        p.duo=Row(n+1)*0x1000_1000_1000_1000;p.pair=Who.whistle|Who.fiddle
        p.desk.shiver=0.12*Float(n);p.desk.bow=0.35+0.06*Float(n)
        p.desk.pipe=0.25+0.07*Float(n)
        p.comp=0x0000_2000_0000_2000
        switch n {
        case 0,1:
            p.bass=down*0x1000_0000_1000_0000
            p.tick=0x2000_5000_2000_5000
        case 2,3:
            p.bass=down*0x1000_1000_1000_1000
            p.tick=0x2050_2050_2050_2050
        case 4,5:
            p.low=2
            p.bass=down*0x1010_1010_1010_1010
            p.tick=0x3252_3252_3252_3252
            p.snare=0x1111_1111_1111_1111
            p.comp=0x0020_0020_0020_0020
        case 6:
            p.low=2
            p.bass=down*0x1010_1010_1010_1010
            p.tick=0x3353_3353_3353_3353
            p.snare=0x2222_2222_2222_2222
            p.comp=0x0020_0020_0020_0020
            p.squeeze=0x4000_0000_0000_0000
        default:
            // And now nobody is breathing, so what you can hear is the clock.
            p.push=1.1;p.desk.tuba=0.5;p.desk.kit=0.5
            p.low=3
            p.bass=down<<60
            p.tick=0x3030_3030_3030_3030
            p.kick=heart(h.since,8)
            p.comp=0
        }
        if h.ring && line==7 {p.comp=0}
        return p
    }

    // Scene 2. Three wheels, two tons, and it says GENTLY on the back.
    private static func gently(_ h:Here)->Page {
        var p=Page()
        let k=max(h.since,0),line=(k>>1)&7,half=k&1,turn=(k>>4)&3
        p.desk=desk(2);p.lilt=0.07;p.late=0.024;p.legato=0.62
        p.reach = -12
        if h.ring {return tiptoe(h,p)}
        p.chord=walk(ground(line),half)
        p.bass=walk(oom(line),half)
        p.comp=h.tired && half==1 ? 0:0x0000_2000_0000_2000
        p.kick=0x3000_0000_3000_0000
        // The teapot is on top, with its lid on, more or less.
        if h.moving {p.wood=half==0 ? 0x0000_00B0_0000_00B0:0x0000_00B0_0000_0BB0}
        switch turn {
        case 0:
            p.tune=walk(his(line),half);p.cast=Who.squeeze;p.reed=1
        case 1:
            // She whistles while she works, and it is the back half, and she
            // always stops in the same place.
            if line<3 {
                p.tune=walk(dotted(flood(line)),half);p.cast=Who.whistle
                p.late=0;p.legato=0.95
            } else if line==3 && half==0 {
                p.tune=0x4000_0000_0000_0000;p.cast=Who.whistle
                p.late=0
            } else if line>3 {
                p.duo=walk(hers(line),half);p.pair=Who.other;p.reed=1
            }
        case 2:
            // The tuba would like a go.
            p.bass=walk(his(line),half)
            p.duo=walk(hers(line),half);p.pair=Who.other;p.reed=1
        default:
            // Mind the cake.
            p.bass=0;p.comp=0;p.kick=0
            if line<7 {
                p.tune=Row(8-line)*(half==0 ? 0x1000_0000_1000_0000:0x1000_0000_0000_0000)
            } else {
                p.wood=half==0 ? 0:0x0000_0000_B000_0000
            }
            p.cast=Who.pizz
            if line>3 && line<7 {
                p.duo=0x5000_0000_0000_0000;p.pair=Who.fiddle
                p.legato=1;p.desk.shiver=0.7
                p.snare=0x1111_1111_1111_1111
            }
        }
        return p
    }

    // Scene 3. Eight bars at a time, and everybody gets a go.
    private static func drive(_ h:Here)->Page {
        let k=max(h.since,0)
        var part=(k>>3)&15
        // The second time round it is dealt differently, but in pairs, because
        // two of these are the two halves of one thing.
        if ((k>>7)&1)==1 {part=part ^ 6}
        // No party pieces once he has started to go.
        if h.flats>1 && part>9 && part<14 {part-=8}
        if h.ring {part=0}
        var p=caper(h,part)
        if part==13 {
            if h.line>5 {p.tick=walk(knocks(h.flats),h.line)}
        } else if part != 12 && h.line==7 {
            p.tick=knocks(h.flats)
        }
        thin(&p,h)
        return p
    }
    private static func caper(_ h:Here,_ part:Int)->Page {
        var p=Page()
        let line=h.line,hot=h.heat,rest=line==7,pom=line==3
        p.desk=desk(3);p.flats=h.flats
        p.push=hot==0 ? 1.6:(hot==1 ? 1.65:1.72)
        p.lilt=0.05;p.late=0.01;p.reed=2
        p.chord=ground(line)
        p.low=2;p.bass=hot>0 ? trot(line):oom(line)
        p.band=Patch.banjo;p.lift=12
        p.squeeze=hot>0 ? 0x0020_0020_0020_0020:0x0000_2000_0000_2000
        if pom {p.squeeze=0x2000_2000_2000_0000;p.horns=0x2000_2000_2000_0000}
        if rest {p.squeeze=0}
        gallop(&p,hot,line)
        // It bounces until there is something to be frightened of.
        p.tune=hot>1 || h.flats>1 ? straight(line):his(line)
        switch part&15 {
        case 0:
            p.cast=Who.squeeze
            if line>3 {p.cast|=Who.whistle}
        case 1:
            p.cast=Who.fiddle|Who.whistle
            p.duo=hers(line);p.pair=Who.other
        case 2:
            p.tune=reel(line);p.cast=Who.fiddle
            p.comp=roll(line,hot)
        case 3:
            p.tune=gulls(line);p.cast=Who.fiddle|Who.whistle
            p.comp=roll(line,hot)
        case 4:
            // Everybody stops and he carries on, which is typical.
            p.cast=Who.banjo|Who.squeeze;p.reed=0
            p.bass=rest ? 0:Row(root(line))<<60
            p.squeeze=0;p.snare=0
            p.kick=rest ? 0:0x9000_0000_0000_0000
            p.wood=rest ? 0:(pom ? 0xA000_A000_A000_0000:0xA000_0000_00A0_A000)
        case 5:
            // Spoons.
            p.tune=0;p.bass=tumble(line);p.squeeze=0
            p.wood=spoonfuls(line);p.snare=0
            if pom {p.sing=0xD000_D000_D000_0000}
        case 6:
            p.cast=Who.fiddle|Who.whistle|Who.squeeze
            p.duo=hers(line);p.pair=Who.flugel
            p.comp=roll(line,0)
        case 7:
            p.tune=reel(line);p.cast=Who.fiddle|Who.squeeze
            p.duo=hers(line);p.pair=Who.cornet|Who.flugel
        case 8:
            p.gear=5
            p.cast=Who.whistle|Who.banjo
            p.duo=hers(line);p.pair=Who.second
        case 9:
            p.gear=5
            p.tune=gulls(line);p.cast=Who.fiddle|Who.squeeze
            if !rest && !pom {p.horns=0x0000_2000_0000_2000}
        case 10:
            // Round the back way, in the minor, on tiptoe.
            p.flats=max(h.flats,3)
            p.cast=Who.squeeze;p.reed=1;p.reach = -12;p.legato=0.6
            p.squeeze=0;p.horns=0;p.snare=0
            p.band=Patch.pizz;p.lift=0
            p.comp=rest || pom ? 0:0x0000_2000_0000_2000
            p.kick=rest ? 0:0x5000_0000_5000_0000
            p.wood=rest ? 0:0x1001_1001_1001_1001
        case 11:
            p.flats=max(h.flats,3)
            p.tune=reel(line);p.cast=Who.fiddle|Who.second
            if !rest && !pom {p.horns=0x5000_0000_0000_0000}
        case 12,13:
            // The tune at half the speed on anything made of brass, and the
            // fiddle twice as fast as that all over the top of it.
            let slow=(part&1)*4+(line>>1),half=line&1
            gallop(&p,hot,slow==7 ? 7:0)
            p.chord=walk(ground(slow),half)
            p.bass=trot(slow)
            p.horns=0
            p.squeeze=slow==7 ? 0:0x0000_2000_0000_2000
            p.tune=slow==7 ? 0:reel(slow);p.cast=Who.fiddle
            p.duo=walk(straight(slow),half);p.pair=Who.cornet|Who.euph
            p.sing=slow==7 ? 0:0x7000_0000_0000_0000
        case 14:
            p.cast=Who.fiddle|Who.whistle|Who.squeeze|Who.cornet
            p.duo=hers(line);p.pair=Who.flugel
            p.comp=roll(line,hot)
            p.kick=pom || rest ? p.kick:0x9000_C000_9000_C000
        default:
            // Everybody down the stairs together.
            let step=Row(8-line)
            p.tune=rest ? 0:step*0x1000_0000_1000_0000
            p.cast=Who.fiddle|Who.squeeze|Who.whistle
            p.bass=tumble(line)
            p.horns=rest ? 0:0x3000_0000_0000_0000
            p.squeeze=0
            if pom {p.tune=0x5000_5000_5000_8090}
        }
        if hot>0 && h.flats<2 {
            // Cymbals, unless it is one of the ones on tiptoe.
            switch part&15 {
            case 4,5,10:break
            case 12:
                if line==0 {p.fx=0x1000_0000_0000_0000}
            case 13:
                if line==7 {p.fx=0x3000_0000_0000_0000}
            default:
                if line==0 {p.fx=0x1000_0000_0000_0000}
                if pom {p.fx=0x8000_8000_8000_0000}
            }
        }
        return p
    }
    // Every time he gets a bit worse, somebody puts their instrument down, and
    // whoever is left plays a bit quieter.
    private static func thin(_ p:inout Page,_ h:Here) {
        let flats=h.flats,line=h.line
        if flats>0 {
            p.cast &= ~Who.whistle
            p.sing=0
        }
        if flats>1 {
            p.push-=0.05
            p.gear=0;p.comp=0;p.horns=0
            p.cast &= ~(Who.banjo|Who.cornet)
            if p.cast==0 {p.cast=Who.fiddle}
            p.pair=Who.other
        }
        if flats>2 {
            // The box has run out of notes. It still goes in and out.
            p.push-=0.1
            p.squeeze=0xF000_0000_0000_0000
            p.fx=line==7 ? 0:0x9000_0000_A000_0000
            p.reed=0
            p.duo=hers(line);p.pair=Who.other
            p.desk.shiver=0.3;p.desk.scratch=0.6;p.desk.bow=0.8
            p.desk.kitCut=7;p.desk.reedCut=2.4
        }
        if flats>3 {
            // She is still exactly on the beat. Nobody else is.
            p.push-=0.16
            p.tune=(line&1)==1 ? 0:straight(line);p.cast=Who.fiddle
            p.late=0.05
            p.low=1;p.wood=0;p.snare=0
            p.fx=line==7 ? 0:0x9000_A000_0009_00A0
            p.desk.shiver=0.75;p.desk.kitCut=2.5;p.desk.time=2;p.desk.park=0.6
        }
        if flats>4 {
            p.push-=0.14
            p.tune=0;p.duo=0
            p.low=3;p.bass=line==7 ? 0:Row(root(line))<<60
            p.kick=heart(h.since,6)
            p.tick=every(12,2,h.since,0)
            p.desk.kitCut=0.9
        }
    }

    // Scene 4. The shot from inside the tub.
    private static func tub(_ h:Here)->Page {
        var p=Page()
        let k=max(h.since,0),half=k&1,line=h.ring ? h.line:(k>>1)&7
        p.desk=desk(4)
        p.lilt=0.07;p.late=0.02;p.legato=0.7;p.reach = -12
        // It is in here with you, and out there they are still joining in.
        p.chord=h.ring ? ground(line):walk(ground(line),half)
        p.bass=h.ring ? oom(line):walk(oom(line),half)
        p.wood=drips(h.bar)
        if h.night<0 {
            // On the other side of the plastic it is still a comedy.
            p.comp=h.ring && line==7 ? 0:0x0000_2000_0000_2000
            p.tune=walk(his(line),half);p.cast=Who.squeeze;p.reed=1
            p.kick=heart(h.since,12)
            if k%3==0 {p.fx=0x9000_0000_0000_0000}
            if k%3==1 {p.fx=0x0000_A000_0000_0000}
            return p
        }
        // And then it is dark, and there is only what he brought with him.
        let n=h.night
        p.flats=max(h.flats,2)
        p.push=0.95;p.desk.kit=0.6
        p.desk.tuba=0.7
        if n>7 {p.bass=0}
        p.kick=heart(n,8)
        if n<2 {return p}
        p.fx=(n&1)==0 ? 0x9000_0000_00A0_0000:0
        // So he hums it, to keep his spirits up.
        let m=n-2,far=(m>>1)%12
        if far<7 {
            p.tune=walk(straight(far),m&1);p.cast=Who.hum
            p.late=0.06;p.legato=0.95;p.fx=0
        } else if far==7 && (m&1)==0 {
            p.tick=0x0000_0000_A000_0000
        }
        return p
    }

    // Scene 5. Eight, seven, six. The same bass line as the auction and the
    // same whistle going up, and this time nobody is selling anything.
    private static func count(_ h:Here)->Page {
        var p=Page()
        let k=max(h.since,0)
        // Where his counting has got to, or else two bars to a number. If the
        // phone is going then it is the phone that he is counting.
        let told=h.fall>=0 ? min(h.fall,7):min((k>>1)%10,7)
        let n=h.ring ? h.line:told
        let down=Row(8-n)
        p.desk=desk(5);p.flats=max(h.flats,4)
        p.slow=true;p.legato=1
        p.tick=every(12,3,h.since,0)
        if n==7 {
            // One.
            p.chord=0xE000_0000_0000_0000
            p.squeeze=0xF000_0000_0000_0000
            p.kick=heart(h.since,12)
            p.desk.kitCut=0.6
            p.duo=0x8000_0000_0000_0000;p.pair=Who.fiddle
            p.desk.bow=0.3;p.desk.shiver=0.2
            return p
        }
        p.chord=(ground(n)>>60)<<60
        p.squeeze=0x7000_0000_0000_0000
        p.duo=Row(n+1)*0x1000_1000_1000_1000;p.pair=Who.fiddle
        p.kick=heart(h.since,n<4 ? 8:6)
        p.horns=(k&1)==0 ? 0x7000_0000_0000_0000:0
        if n<5 {
            // The van is still going, underneath all this.
            p.low=2;p.bass=down*0x1001_0010_1001_0010
            p.fx=0x9000_A000_0090_A000
            if h.heat>0 {
                p.snare=h.heat>1 ? 0x2212_1221_2212_1221:0x1000_0010_1000_0010
            }
        } else {
            p.low=3;p.bass=down<<60
            p.fx=(k&1)==0 ? 0x0000_9000_0A00_0000:0
        }
        return p
    }

    // Scene 6. Handbrake, doors, strap, lid.
    private static func stopped(_ h:Here)->Page {
        var p=Page()
        let k=max(h.since,0)
        p.desk=desk(6);p.slow=true;p.legato=1;p.damp=0.4
        switch h.stage {
        case 0:
            // All of it has gone, and what is left is one note and a clock.
            p.flats=5
            p.chord=0xE000_0000_0000_0000
            p.squeeze=0x7000_0000_0000_0000
            p.tick=every(12,1,h.since,0)
            if k<6 {p.kick=heart(h.since,k<3 ? 6:8)}
            // The tune would like to start.
            if k%4==3 {p.tune=0x0000_0000_8000_0000;p.cast=Who.glass}
        case 1:
            p.flats=4
            p.chord=0x9000_0000_0000_0000
            p.squeeze=0x7000_0000_0000_0000
            p.low=3;p.bass=0x5000_0000_0000_0000
            p.duo=0x5000_0000_0000_0000;p.pair=Who.fiddle
            p.desk.shiver=0.5;p.desk.scratch=0.5
            p.kick=heart(h.since,8)
        case 2:
            // Stuck on the same note the phone gets stuck on.
            p.flats=0
            p.chord=(k&1)==0 ? 0x7000_0000_0000_0000:0xC000_0000_0000_0000
            p.squeeze=0x8000_0000_0000_0000
            p.low=3;p.bass=0x5000_0000_0000_0000
            p.duo=0x7000_0000_0000_0000;p.pair=Who.fiddle|Who.other
            p.desk.shiver=0.7;p.desk.bow=0.8
            p.kick=heart(h.since,6)
            p.snare=0x1111_1111_1111_1111
        default:return breathing(h,p)
        }
        return p
    }
    // The lid is off and he has got his breath back, or some of it. The notes
    // that went flat come up again one at a time, two bars each, and then it is
    // whatever you all need to say to each other, for as long as that takes.
    private static func breathing(_ h:Here,_ from:Page)->Page {
        var p=from
        let k=max(h.since,0)
        if h.since<0 {return p}
        if k<12 {
            p.flats=5-k/2
            p.desk.tub=0.3
            p.chord=(k&1)==0 ? 0x1000_0000_0000_0000:0x3000_0000_0000_0000
            p.squeeze=0x8000_0000_0000_0000
            p.sing=k>5 ? 0xB000_0000_0000_0000:0
            p.fx=k<8 ? ((k&1)==0 ? 0xA000_0000_0000_0000:0x9000_0000_0000_0000):0
            p.low=3;p.bass=k<4 ? 0:0x8000_0000_0000_0000
            if k==11 {p.tune=0x0000_0000_5000_6000;p.cast=Who.squeeze}
            return p
        }
        let m=k-12,line=(m>>2)&7,beat=m&3,turn=(m>>5)&1
        p.desk.tub=0.2;p.late=0.035
        p.chord=crawl(ground(line),beat)
        p.squeeze=0x7000_0000_0000_0000
        p.low=3;p.bass=Row(line==6 && beat<2 ? 2:root(line))<<60
        p.tune=crawl(straight(line),beat);p.cast=Who.squeeze
        if turn==1 {
            // Both of them now.
            p.duo=crawl(hers(line),beat);p.pair=Who.other
            p.sing=0xA000_0000_0000_0000
            p.cast=Who.euph
        }
        return p
    }

    // Scene 7. Hedley beside you, all his own teeth and ninety-five thousand
    // pounds. It is the tune with a pub piano, and a hole where her part goes.
    private static func away(_ h:Here)->Page {
        var p=Page()
        let k=max(h.since,0)
        p.desk=desk(7);p.band=Patch.upright
        if h.stage==0 {
            let line=h.line,rest=line==7,pom=line==3
            // There is an engine going under this one, and under the tin road.
            p.push=1.45
            p.lilt=0.06;p.late=0.014;p.legato=0.85
            p.chord=ground(line);p.low=1;p.bass=oom(line)
            p.comp=rest || pom ? 0:0x0000_2000_0000_2000
            p.tune=his(line);p.cast=Who.piano
            // He does the last bar on your dashboard.
            if rest {p.tick=0x9000_9000_9000_0000}
            switch (k>>3)&3 {
            case 0:break
            case 1:
                p.cast|=Who.whistle
                p.wood=rest ? 0:0x0000_9000_0000_9000
            case 2:
                p.tune=reel(line);p.legato=0.6
                p.bass=trot(line)
                p.comp=rest || pom ? 0:0x0020_0020_0020_0020
                p.kick=rest ? 0:0x5000_0000_5000_0000
            default:
                p.cast|=Who.squeeze;p.reed=1
                p.wood=rest ? 0:0x1001_1001_1001_1001
                p.kick=rest ? 0:0x5000_0000_5000_0000
            }
            return p
        }
        let line=(k>>1)&7,half=k&1
        p.chord=walk(ground(line),half)
        p.slow=true
        if h.stage==1 {
            // The coach is in, and he has never been on time for anything.
            p.late=0.04;p.legato=1
            p.desk.harp=0.95;p.desk.box=0.4;p.desk.time=2.4;p.desk.park=0.55
            p.tune=walk(straight(line),half);p.cast=Who.piano
            p.comp=line==7 ? 0:0xA000_B000_C000_B000
            p.low=1;p.bass=half==0 && line<7 ? Row(root(line))<<60:0
            p.squeeze=0x7000_0000_0000_0000
            return p
        }
        // And there is her part, all on its own, still leaving gaps for him.
        p.late=0;p.legato=0.95
        p.desk.reed=1;p.desk.time=3;p.desk.park=0.8;p.desk.wet=1
        p.duo=walk(hers(line),half);p.pair=Who.other
        p.low=1;p.bass=half==0 && line<7 ? Row(root(line))<<60:0
        if ((k>>4)&1)==1 {p.squeeze=0x7000_0000_0000_0000;p.desk.box=0.3}
        if k%4==1 {p.fx=0x5000_0000_0000_0000}
        return p
    }

    // Scene 8. The lid is back on. It takes two people to work a saw that long,
    // so that is the rhythm, and all you ever get is the front half of things.
    private static func sawn(_ h:Here)->Page {
        var p=Page()
        let k=max(h.since,0),half=k&1
        p.desk=desk(8);p.lilt=0.06;p.late=0
        if h.stage==0 {
            // Holiday camp music, at a holiday camp speed.
            let line=(k>>1)&7
            p.push=1.5
            p.fx=0xB000_0000_C000_0000
            p.chord=walk(ground(line),half)
            p.band=Patch.tines;p.lift=12
            p.comp=line==7 ? 0:0x0000_5000_0050_0000
            p.low=1;p.bass=walk(oom(line),half)
            p.wood=0x0000_1000_0000_1001
            if half==0 {
                p.tune=walk(straight(line),0);p.cast=Who.saw
            } else if (line&3)==3 {
                p.tick=0x0000_0000_B000_A000
            }
            return p
        }
        if h.stage==1 {
            // Nine half boats standing on end at sunrise like a row of church
            // doors. Four bars of the tune, over and over, never the other four.
            let line=(k>>1)&3,turn=(k>>3)&3
            p.slow=true;p.legato=1;p.damp=0.7
            p.desk.box=0.75;p.desk.harp=0.7;p.desk.tuba=0.75
            p.chord=walk(ground(line),half)
            p.squeeze=0x8000_0000_0000_0000
            p.low=3;p.bass=Row(root(line))<<60
            p.band=Patch.glass;p.lift=24
            p.comp=half==0 ? 0xA000_C000_B000_D000:0xC000_B000_D000_0000
            p.tune=walk(straight(line),half);p.cast=Who.saw
            if turn>0 {p.sing=0x8000_0000_0000_0000}
            if turn>1 {p.duo=walk(hers(line),half);p.pair=Who.flugel}
            if (k&7)==0 {p.tick=0xF000_0000_0000_0000}
            return p
        }
        // Sawn. All the front halves on your left, and then all the back halves
        // on your right.
        let line=k&7,back=(k&8) != 0
        let keep:Row=back ? 0x0000_0000_FFFF_FFFF:0xFFFF_FFFF_0000_0000
        p.desk.telly=0.6;p.desk.time=1.6;p.desk.park=0.5
        p.side=back ? 0.8:-0.8
        p.chord=ground(line)
        p.band=Patch.vibes;p.lift=12
        p.comp=0x0000_2000_0000_2000&keep
        p.low=1;p.bass=oom(line)&keep
        p.tune=his(line)&keep;p.cast=Who.saw|Who.vibes
        p.wood=0x1001_1001_1001_1001&keep
        p.fx=back ? 0xE000_0000_0000_0000:0x0000_0000_E000_0000
        if line==7 {
            p.fx=back ? 0xC000_0000_0000_0000:0xB000_0000_0000_0000
            p.comp=0;p.wood=0
        }
        return p
    }

    // Scene 9. Back to Penryn before eight, a full ring with every hand in its
    // pocket, and then her thumb.
    private static func home(_ h:Here)->Page {
        if h.stage==0 {
            let k=max(h.since,0),line=h.line
            // He is sitting up in the back with a blanket on. All seven notes.
            var fine=h
            fine.flats=0
            let part=h.ring ? 1:digit(0x1E36_72CD_0000_0000,(k>>3)&7)
            var p=caper(fine,part)
            // Nobody is knocking now, so the drums do it.
            if line==7 {
                p.kick=0x0000_0000_7000_7000
                p.snare=0x0000_2222_3333_4567
            }
            // Not in the two where the tune is half the speed, there is no pom
            // there to shout on.
            if line==3 && part != 12 && part != 13 {p.sing=0xD000_D000_D000_0000}
            p.desk.brass=1;p.desk.choir=0.9
            return p
        }
        if h.stage==1 {return pockets(h)}
        return thumb(h)
    }
    // Every eighth of the way down, somebody else stops playing.
    private static func pockets(_ h:Here)->Page {
        var p=Page()
        let k=max(h.since,0)
        p.desk=desk(9);p.slow=true;p.legato=1
        p.desk.kit=0.7;p.desk.brass=0.5;p.desk.tuba=0.7;p.desk.blare=0.3
        p.desk.box=0.5;p.desk.boxCut=1.5;p.desk.time=2.6
        p.band=Patch.pizz
        if h.fall<0 {
            // It is not eight o'clock yet.
            let line=(k>>1)&7,half=k&1
            p.chord=walk(ground(line),half)
            p.sing=line==7 ? 0:0xB000_0000_0000_0000
            p.squeeze=0x7000_0000_0000_0000
            p.bass=half==0 && line<7 ? Row(root(line))<<60:0
            p.tick=every(12,2,h.since,0)
            if ((k>>4)&1)==1 {
                p.duo=walk(hers(line),half);p.pair=Who.flugel
            }
            return p
        }
        let n=min(h.fall,7)
        p.chord=n==7 ? 0xC000_0000_0000_0000:(ground(n)>>60)<<60
        p.low=3;p.bass=Row(n==7 ? 5:8-n)<<60
        p.sing=n>4 ? 0xA000_0000_0000_0000:0xC000_0000_0000_0000
        p.duo=Row(n+1)*0x1000_1000_1000_1000;p.pair=Who.fiddle
        p.desk.bow=0.4
        p.tick=n==7 ? every(12,2,h.since,0):0x2000_5000_2000_5000
        if n<5 {p.squeeze=0x7000_0000_0000_0000}
        if n<4 {p.comp=0x0000_2000_0000_2000}
        if n<3 {p.kick=0x5000_0000_5000_0000}
        if n==0 {p.wood=0x0000_A000_0000_A000}
        if n==1 {p.wood=0x0000_0000_0000_A000}
        return p
    }
    // Sold. The back half first, because it is hers, then the front, and then
    // the two of them on top of each other. Every last bar is all there now.
    private static func thumb(_ h:Here)->Page {
        var p=Page()
        let k=max(h.since,0),line=h.line,part=k>>3
        let last=line==7,pom=line==3
        p.desk=desk(9);p.lilt=0.055;p.late=0;p.legato=0.9
        p.reed=2;p.band=Patch.upright;p.lift=12;p.low=2
        p.chord=last ? 0xF000_0000_0000_0000:ground(line)
        p.squeeze=pom ? 0x2000_2000_2000_0000:0x0000_2000_0000_2000
        let up=dotted(flood(line)),down=dotted(ebb(line))
        // As loud as it gets, and then people want to talk and eat cake.
        p.push=part<4 ? 1.65:1.4
        // Up a tone from the fourth time, and why not.
        p.gear=part>2 ? 2:0
        let verse=part<4 ? part:4+(part&3)
        switch verse {
        case 0:
            gallop(&p,line<4 ? 0:1,line)
            p.tune=up;p.cast=Who.whistle|Who.fiddle
            p.bass=climb(line)
            if line>3 {
                p.sing=0x8000_0000_0000_0000
                p.horns=0x4000_0000_4000_0000
            }
        case 1:
            gallop(&p,1,line)
            p.tune=down;p.cast=Who.cornet|Who.squeeze
            p.duo=under(line);p.pair=Who.flugel|Who.other
            p.bass=trot(line)
            p.comp=0x0000_2000_0000_2000
        case 2,3:
            gallop(&p,2,line)
            p.tune=down;p.cast=Who.cornet|Who.squeeze|Who.euph
            p.duo=up;p.pair=Who.fiddle|Who.whistle
            p.bass=trot(line)
            p.comp=0x0000_2000_0000_2000
            p.sing=0x8000_0000_0000_0000
            if (line&1)==0 {p.tick=0xF000_0000_0000_0000}
            if part==3 {
                p.pair|=Who.bells
                p.squeeze=0x0020_0020_0020_0020
            }
        case 4:
            // Cake.
            gallop(&p,0,line)
            if (line&3)==0 {p.wood=0x8001_2001_2001_2001}
            p.tune=down;p.cast=Who.squeeze;p.reed=0
            p.duo=under(line);p.pair=Who.other
            p.bass=oom(line);p.low=1
        case 5:
            gallop(&p,0,line)
            p.tune=up;p.cast=Who.fiddle
            p.bass=climb(line);p.low=1
        case 6:
            gallop(&p,1,line)
            p.tune=down;p.cast=Who.piano
            p.duo=up;p.pair=Who.fiddle|Who.whistle
            p.bass=trot(line)
        default:
            gallop(&p,1,line)
            p.tune=reel(line);p.cast=Who.fiddle|Who.squeeze
            p.duo=under(line);p.pair=Who.cornet|Who.flugel
            p.bass=trot(line)
        }
        if part>3 {p.desk.kit=0.75;p.desk.brass=0.8}
        // The third time is both halves at once, so that gets the big one.
        if line==0 && part<4 {p.fx=part==2 ? 0x2000_0000_0000_0000:0x1000_0000_0000_0000}
        if last {
            // Pom, pom, pom.
            p.tune=0x8000_8000_8000_0000
            if part>3 && (part&3)==3 {p.cast|=Who.whistle}
            p.bass=0x8000_8000_8000_0000
            p.kick=0x9000_9000_9000_0000
            p.snare=0x4000_4000_4000_2345
            p.wood=0x3000_3000_3000_0000
            p.horns=0x3000_3000_3000_0000
            p.squeeze=0x2000_2000_2000_0000
            p.comp=0x2000_2000_2000_0000
            p.sing=part>0 && part<4 ? 0xD000_D000_D000_0000:0
            p.fx=part<3 ? 0x0000_0000_0000_3000:0
        }
        return p
    }

    // Where the faders sit for each scene, in the order Desk lists them.
    private static func desk(_ scene:Int)->Desk {
        switch scene {
        case 0:return Desk(V8(0.5,0.8,0.5,0.7,0.5,0.6,0.75,0.6),
                           V8(0.5,0.7,0.5,0.7,0.9,0.2,1.1,0.2),
                           V8(4,2.2,1.3,0.35,20,0,3.6,0))
        case 1:return Desk(V8(0.75,1,0.85,0.85,0.7,0.5,0.8,0.6),
                           V8(0.6,0.6,0.3,0.7,0.5,0.35,0.6,0.2),
                           V8(14,3.2,2.5,0.6,20,0,1.5,0))
        case 2:return Desk(V8(0.55,0.9,0.85,1,0.5,0.7,0.9,0.4),
                           V8(0.5,0.4,0.3,0.5,0.45,0.4,0.6,0.2),
                           V8(9,2.4,2,0.4,20,0,1.6,0))
        case 3:return Desk(V8(0.9,1,0.95,0.9,1,0.8,0.9,0.9),
                           V8(0.9,0.8,0.8,0.8,0.35,0.3,0.6,0.3),
                           V8(18,5,5,0.9,20,0,1.1,0))
        case 4:return Desk(V8(0.8,0.9,0.85,0.8,0.6,0.8,0.9,0.6),
                           V8(0.5,0.9,1,0.6,0.15,1,0.4,0.2),
                           V8(6,3,2.5,0.5,1,0,0.9,0))
        case 5:return Desk(V8(0.85,1,0.9,0.8,0.8,0.5,0.8,0.7),
                           V8(0.8,0.7,1,0.8,0.6,0.7,0.9,0.8),
                           V8(3,2,1.4,0.35,20,0,2.4,0.75))
        case 6:return Desk(V8(0.7,0.8,0.65,0.8,0.6,0.5,0.8,0.8),
                           V8(0.4,0.8,1.1,0.5,0.8,0.6,1,0.3),
                           V8(2,2,1.1,0.25,20,0,3,0))
        case 7:return Desk(V8(0.6,0.9,0.7,1.1,0.6,0.8,0.85,0.5),
                           V8(0.5,0.5,0.4,0.6,0.35,0.35,0.55,0.2),
                           V8(9,3,1.8,0.5,20,0,1.3,0))
        case 8:return Desk(V8(0.5,0.8,0.65,0.95,0.6,1,0.6,0.6),
                           V8(0.45,0.9,0.9,0.7,0.8,0.2,1,0.2),
                           V8(6,2,1.4,0.4,20,0,3.4,0))
        default:return Desk(V8(0.9,1,0.95,0.95,0.95,0.8,0.9,0.8),
                            V8(1,1,0.5,0.9,0.5,0.2,0.75,0.25),
                            V8(18,5,4.5,1,20,0,2,0))
        }
    }

    // A note of the scale in semitones up from its 1. flats is how many of its
    // notes have been let down: the seventh goes first, then the third, the
    // sixth, the second, and last of all the fifth.
    private static func semitones(_ degree:Int,_ flats:Int)->Int {
        let from=max(degree,1)-1,n=from%7
        let plain=(0xB975420>>(4*n))&15,turn=(0x0249139>>(4*n))&15
        return plain+12*(from/7)-(flats>turn ? 1:0)
    }
    private static func tuned(_ note:Int)->Float {
        440*exp(Float(note-69)*0.057762265)
    }

    // MARK: Instruments

    // One partial of one note: how many times the note it is, how loud, and how
    // fast it dies per second.
    private static func partial(_ kind:Patch,_ i:Int,_ hz:Float,_ force:Float)->V4 {
        let n=Float(i+1),life:Float=0.6+hz*0.0014
        switch kind {
        case .upright:
            // Ten partials, and then a second string that wants tuning.
            let other=i>9
            let m:Float=other ? n-10:n
            let r:Float=m*(1+0.0003*m*m)*(other ? 1.0042:1)
            let f:Float=hz*r
            let reach:Float=abs(sin(Float.pi*m*0.12))/(0.4+0.6*m)
            let felt:Float=exp(-f/(2200+4200*force))
            let loud:Float=reach*felt*(other ? 0.9:1.2)
            let fall:Float=1.4+0.0016*hz+0.5*m+0.0007*f
            return V4(r,loud,fall,0)
        case .pizz:
            let f:Float=hz*n
            let reach:Float=abs(sin(Float.pi*n*0.23))/n
            let loud:Float=2.2*reach*exp(-f/(900+1300*force))
            let fall:Float=6.5+1.1*n+0.0035*f
            return V4(n,loud,fall,0)
        case .pluck:
            let f:Float=hz*n
            let reach:Float=abs(sin(Float.pi*n*0.17))/n
            let loud:Float=1.8*reach*exp(-f/(450+700*force))
            let fall:Float=1.8+0.4*n+0.0022*f
            return V4(n,loud,fall,0)
        case .banjo:
            // A drum with strings on, so it likes one bit of the middle best.
            let r:Float=n*(1+0.00012*n*n),f:Float=hz*r
            let reach:Float=abs(sin(Float.pi*n*0.11))/(0.5+0.5*n)
            let x:Float=(f-1400)/1300
            let skin:Float=0.5+1/(1+x*x)
            let loud:Float=1.1*reach*skin*exp(-f/(3500+3000*force))
            let fall:Float=4+0.35*n+0.0016*f
            return V4(r,loud,fall,0)
        case .glass:
            switch i {
            case 0:return V4(1,0.8,1.5,0)
            case 1:return V4(1.003,0.3,1.7,0)
            case 2:return V4(2.32,0.2,2.8,0)
            case 3:return V4(4.25,0.1*force,5,0)
            case 4:return V4(6.63,0.06*force,9,0)
            default:return V4.zero
            }
        case .bell:
            switch i {
            case 0:return V4(1,0.6,1.1,0)
            case 1:return V4(1.0035,0.35,1.3,0)
            case 2:return V4(2.01,0.3,1.9,0)
            case 3:return V4(3.02,0.26,2.7,0)
            case 4:return V4(4.14,0.16*force,4,0)
            case 5:return V4(5.43,0.1*force,6.5,0)
            case 6:return V4(8.2,0.06*force,14,0)
            default:return V4.zero
            }
        case .church:
            // There is a minor third in every church bell, even the happy ones.
            switch i {
            case 0:return V4(0.5,0.34,0.42,0)
            case 1:return V4(1,0.5,0.55,0)
            case 2:return V4(1.19,0.26,0.7,0)
            case 3:return V4(1.5,0.16,0.9,0)
            case 4:return V4(2,0.4,0.8,0)
            case 5:return V4(2.01,0.25,0.9,0)
            case 6:return V4(2.52,0.14,1.5,0)
            case 7:return V4(3.01,0.1,2,0)
            case 8:return V4(4.1,0.08*force,3.2,0)
            default:return V4.zero
            }
        case .tines:
            switch i {
            case 0:return V4(1,0.9,1.4*life,0)
            case 1:return V4(1.0016,0.5,1.6*life,0)
            case 2:return V4(2,0.34*force*force,2.6*life,0)
            case 3:return V4(3,0.12*force*force,4*life,0)
            case 4:return V4(4.02,0.06*force,6*life,0)
            case 5:return V4(7.11,0.16*force,13,0)
            case 6:return V4(7.16,0.1*force,15,0)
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
        }
    }
    // How hard the damper comes down, per second.
    private static func damper(_ kind:Patch)->Float {
        switch kind {
        case .upright:return 24
        case .pizz,.banjo:return 30
        case .pluck:return 34
        case .glass:return 5
        case .bell:return 3
        case .church:return 1.5
        case .tines:return 18
        case .vibes:return 9
        }
    }

    private static var shell:Stuff {
        Stuff(V4(214,338,402,560),V4(26,34,40,55),V4(0.13,0.08,0.06,0.04),0.5)
    }
    private static var boards:Stuff {
        Stuff(V4(92,148,231,344),V4(22,30,42,60),V4(0.2,0.13,0.08,0.05),0.6)
    }
    private static var fishBox:Stuff {
        Stuff(V4(164,271,418,655),V4(19,26,36,50),V4(0.17,0.1,0.07,0.04),0.7)
    }
    // A tub is 1.24 by 1.00 by 0.86, and these are what fits in it.
    private static var tubSide:Stuff {
        Stuff(V4(138,171,200,331),V4(24,29,36,58),V4(0.2,0.14,0.1,0.06),0.6)
    }
    private static var spoons:Stuff {
        Stuff(V4(1880,2760,4310,6240),V4(70,85,110,150),V4(0.05,0.07,0.05,0.03),0.2)
    }
    private static var woodBlock:Stuff {
        Stuff(V4(980,1510,2620,3900),V4(42,60,90,130),V4(0.1,0.05,0.03,0.01),0.3)
    }
    // Two metres of cream enamel with a brass hand on it.
    private static var clockwork:Stuff {
        Stuff(V4(410,1240,2690,4800),V4(38,60,120,180),V4(0.05,0.07,0.05,0.03),0.4)
    }
    private static var triangleBar:Stuff {
        Stuff(V4(3520,5290,7410,9870),V4(2.6,3.2,4.5,6),V4(0.02,0.016,0.014,0.01),3)
    }
    private static var teaCup:Stuff {
        Stuff(V4(2110,3370,5080,7240),V4(16,22,30,42),V4(0.04,0.035,0.025,0.015),0.7)
    }
    private static var mast:Stuff {
        Stuff(V4(890,1480,2640,4110),V4(7,11,16,24),V4(0.03,0.04,0.03,0.02),1.4)
    }
    private static var water:Stuff {
        Stuff(V4(1000,2030,3080,4700),V4(13,26,40,60),V4(0.08,0.02,0.01,0.01),0.7)
    }
    private static var jingles:Stuff {
        Stuff(V4(4150,5890,7580,9300),V4(14,17,21,26),V4(0.018,0.016,0.014,0.01),0.7)
    }

    // Eight sorts of noise. Two for the side drum, a washboard, a choked
    // cymbal, a clash for each ear, a tambourine and a pair of boots. How wide
    // each is, how much of its middle and its top gets through, how much tin is
    // in it and which ear it is nearer.
    private static var bankLoose:V8 {V8(1.1,1,0.7,1,1.3,1.3,0.8,0.7)}
    private static var bankBand:V8 {V8(0.4,0.1,0.18,0.05,0.1,0.1,0.16,0.5)}
    private static var bankHigh:V8 {V8(0,0.16,0.03,0.075,0.05,0.05,0,0.02)}
    private static var bankTin:V8 {V8(0,0,0.5,1.1,0.7,0.7,0.3,0)}
    private static var bankLeft:V8 {V8(1.04,1.1,0.7,0.85,1,0.2,1.2,0.9)}
    private static var bankRight:V8 {V8(0.96,0.9,1.15,1.05,0.2,1,0.7,1.1)}

    // What the box a fiddle is made out of does to it: where it is loudest, how
    // sharp each of those is, and how much of it there is.
    private static var bodyHz:V4 {V4(290,510,1150,2900)}
    private static var bodyLoose:V4 {V4(0.25,0.25,0.5,0.8)}
    private static var bodyMix:V4 {V4(0.125,0.115,0.15,0.34)}

    // MARK: Sums

    private static var stepTime:Float {Float(15/bpm)}
    private static func known(_ scene:Int)->Int {min(9,max(0,scene))}
    // Anything that isn't a number comes out as nothing.
    private static func unit(_ x:Float)->Float {min(1,max(0,x))}

    // Anything from nought to one, and always the same for the same question.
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

    @inline(__always) private static func total(_ v:V8)->Float {
        let a:V4=v.lowHalf+v.highHalf
        return (a.x+a.y)+(a.z+a.w)
    }
    @inline(__always) private static func total(_ v:V16)->Float {
        let a:V8=v.lowHalf+v.highHalf
        return total(a)
    }
    @inline(__always) private static func saws(_ at:V8,_ slope:V8)->V8 {
        let low:V4=saws(at.lowHalf,slope.lowHalf)
        let high:V4=saws(at.highHalf,slope.highHalf)
        return V8(lowHalf:low,highHalf:high)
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
    @inline(__always) private static func total(_ v:V4)->Float {
        (v.x+v.y)+(v.z+v.w)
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
