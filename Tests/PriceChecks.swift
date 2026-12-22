import Foundation
import simd

// Checks for TidePrice.swift, at 44.1, 48 and 96k. They only use what the game
// can see, and they need nothing else: no framework, no files and no sound card.
//
//   swiftc -O -D PRICE_MAIN TidePrice.swift PriceChecks.swift -o /tmp/pricechecks
//   /tmp/pricechecks
//
// That prints whatever is wrong, then how loud everything came out, then how
// long it took. From a test it is one line:
//
//   XCTAssertEqual(PriceChecks.all(),[])
//
// Use -O either way, because it gets through well over an hour of music. The limits
// on loudness are from the first run, which is in Results1.txt, with a bit of room
// left over. The ones on time are promises. I can't run these myself, so if a new
// one fails, suspect the check as well as the music.
enum PriceChecks {
    private typealias V2=SIMD2<Float>
    private typealias Field=TidePrice.Field

    static let rates:[Float]=[44100,48000,96000]

    /// What is wrong. Empty is good.
    static func all()->[String] {
        var bad=[String]()
        let size=MemoryLayout<TidePrice>.size
        if size>131072 {bad.append("it has got up to \(size) bytes")}
        let checks:[(Float)->[String]]=[
            changes,landings,stages,edges,steady,restores,dials,buttons,knocks,
            fading,nonsense,storm,hanging,rounds,counting,together]
        for rate in rates {
            let hz="\(Int(rate)) Hz, "
            for check in checks {
                for line in check(rate) {bad.append(hz+line)}
            }
        }
        bad+=everywhere()
        bad+=shape()
        return bad
    }

    // Somewhere to stand and listen. busy is allowed bigger steps, because it
    // has a side drum in it.
    private struct Place {
        let name:String,scene:Int
        var stage=0,hand:Float = -1,charge:Float=1,heat:Float=0
        var air:Float=1,light:Float=1,busy=false
    }
    private static let spots:[Place]=[
        Place(name:"the quay",scene:0),
        Place(name:"indoors",scene:0,stage:1),
        Place(name:"the cold store",scene:0,stage:2),
        Place(name:"between lots",scene:1),
        Place(name:"clock at 250",scene:1,hand:250),
        Place(name:"clock at 130",scene:1,hand:130,busy:true),
        Place(name:"clock at 10",scene:1,hand:10,busy:true),
        Place(name:"gently",scene:2,busy:true),
        Place(name:"gently, flat",scene:2,charge:0.05,busy:true),
        Place(name:"drive",scene:3,busy:true),
        Place(name:"drive, chased",scene:3,heat:0.4,busy:true),
        Place(name:"drive, caught",scene:3,heat:1,busy:true),
        Place(name:"drive, air 0.6",scene:3,heat:0.4,air:0.6,busy:true),
        Place(name:"drive, air 0.45",scene:3,heat:0.4,air:0.45,busy:true),
        Place(name:"drive, air 0.3",scene:3,heat:0.4,air:0.3,busy:true),
        Place(name:"drive, air 0.1",scene:3,heat:0.4,air:0.1,busy:true),
        Place(name:"inside",scene:4),
        Place(name:"inside, dark",scene:4,light:0),
        Place(name:"counting",scene:5,heat:0.4,air:0.2,busy:true),
        Place(name:"counting, two",scene:5,hand:60,heat:0.4,air:0.1,busy:true),
        Place(name:"handbrake",scene:6),
        Place(name:"doors",scene:6,stage:1),
        Place(name:"strap",scene:6,stage:2),
        Place(name:"lid off",scene:6,stage:3),
        Place(name:"away",scene:7),
        Place(name:"the coach",scene:7,stage:1),
        Place(name:"no coach",scene:7,stage:2),
        Place(name:"tin road",scene:8),
        Place(name:"half boats",scene:8,stage:1),
        Place(name:"sawn",scene:8,stage:2),
        Place(name:"home",scene:9,busy:true),
        Place(name:"pockets",scene:9,stage:1,hand:150),
        Place(name:"her thumb",scene:9,stage:2,busy:true)]

    // One of them, and somebody next to it with a meter.
    private final class Rig {
        var music:TidePrice,field=Field(),scene:Int
        let rate:Float,dt:Float
        // Since the last clear(): the loudest sample, the biggest jump from one
        // to the next, the power, the power in the jumps, and how many samples.
        var peak:Float=0,step:Float=0,power:Double=0,jumps:Double=0,heard=0
        var silent=true,broken=false
        private var last=V2(0,0),seed:UInt32=2463534242,count=0

        init(_ rate:Float,_ scene:Int,_ beat:Double=0) {
            self.rate=rate
            self.scene=scene
            dt=1/rate
            music=TidePrice(beat:beat,scene:scene)
        }
        func stand(_ place:Place) {
            field.stage=place.stage;field.hand=place.hand;field.charge=place.charge
            field.heat=place.heat;field.air=place.air;field.light=place.light
        }
        // From the top, or from somewhere else, with the meter still running.
        func restart(_ beat:Double) {
            music=TidePrice(beat:beat,scene:scene)
            last=V2(0,0);count=0
        }
        func clear() {
            peak=0;step=0;power=0;jumps=0;heard=0;silent=true
        }
        func listen(_ seconds:Float) {
            for _ in 0..<Int(seconds*rate) {next()}
        }
        // The game sends the field once a buffer, changed or not.
        @discardableResult func next()->V2 {
            if count%512==0 {music.set(field)}
            count+=1
            let ears=music.sample(dt,hiss(),scene)
            hear(ears)
            return ears
        }
        func hear(_ ears:V2) {
            heard+=1
            if !ears.x.isFinite || !ears.y.isFinite {broken=true;return}
            let size=max(abs(ears.x),abs(ears.y)),jump=ears-last
            last=ears
            if size>0 {silent=false}
            peak=max(peak,size)
            step=max(step,max(abs(jump.x),abs(jump.y)))
            power+=Double(ears.x*ears.x+ears.y*ears.y)
            jumps+=Double(jump.x*jump.x+jump.y*jump.y)
        }
        private func hiss()->Float {
            seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
            return Float(seed>>8)*1.1920929e-7-1
        }

        // Root mean square of both ears.
        var loud:Float {
            if heard==0 {return 0}
            return Float((power/Double(2*heard)).squareRoot())
        }
        // What is wrong with it, if anything is.
        var fault:String? {
            if broken {return "not a number"}
            if peak>0.861 {return "a peak of \(peak)"}
            if step>0.95 {return "a step of \(step)"}
            return nil
        }
    }

    // Play two of them side by side. This is the beat where they stop being the
    // same, or -1 if they never do.
    private static func parting(_ a:Rig,_ b:Rig,_ seconds:Float)->Double {
        for _ in 0..<Int(seconds*a.rate) {
            let one=a.next(),two=b.next()
            if one != two {return b.music.beat}
        }
        return -1
    }
    // How far one beat is past another, round the end of the loop if need be.
    private static func past(_ beat:Double,_ mark:Double)->Double {
        let gap=beat-mark
        return gap < -256 ? gap+TidePrice.loopBeats:gap
    }

    // MARK: One rate at a time

    // From everywhere to everywhere else.
    private static func changes(_ rate:Float)->[String] {
        var bad=[String]()
        for from in 0..<10 {
            for to in 0..<10 where to != from {
                let what="\(from) to \(to): "
                let rig=Rig(rate,from,Double((from*37+to*11)%512)+0.4)
                rig.field.heat=0.7;rig.field.air=0.8
                rig.listen(0.9)
                rig.scene=to
                rig.listen(2.2)
                if let fault=rig.fault {bad.append(what+fault)}
                rig.clear();rig.listen(0.6)
                if rig.silent {bad.append(what+"nothing to hear")}
            }
        }
        return bad
    }

    // Two are playing the same thing and one of them is asked for another scene.
    // They should part company on the beat it says on the tin. 3 and 9 have a run
    // up, so there is nothing to measure.
    private static func lands(_ rate:Float,_ from:Int,_ to:Int,_ beat:Double)->String? {
        let a=Rig(rate,from,beat),b=Rig(rate,from,beat)
        a.listen(0.2);b.listen(0.2)
        let want=TidePrice.landing(b.music.beat,to)
        b.scene=to
        // 4 and 6 are quick enough to cut off a note that was about to swing, and
        // that is a difference too. So these two go up against each other.
        if to==4 || to==6 {a.scene=10-to}
        let got=parting(a,b,1.6)
        if got<0 {return "\(from) to \(to) never lands"}
        let late=past(got,want)
        if late < -0.001 || late>0.01 {
            return "\(from) to \(to) from beat \(beat) is \(late) beats out"
        }
        return nil
    }
    private static func landings(_ rate:Float)->[String] {
        var bad=[String]()
        for from in [0,1,3,6,9] {
            for to in [0,1,2,4,5,6,7,8] where to != from {
                let beat=Double(from*41+to*7)+0.13*Double(to)
                if let line=lands(rate,from,to,beat) {bad.append(line)}
            }
        }
        // These ones swing, so go all the way round one beat of it, and then do
        // the last beat of the loop.
        for n in 0..<16 {
            let into=Double(n)*0.0625
            if let line=lands(rate,2,6,100+into) {bad.append(line)}
            if let line=lands(rate,3,4,510.4+into) {bad.append(line)}
        }
        return bad
    }
    private static func stages(_ rate:Float)->[String] {
        var bad=[String]()
        for (scene,last) in [(0,2),(6,3),(7,2),(8,2),(9,2)] {
            for stage in 0..<last {
                // The lid and her thumb are straight away.
                let rush=(scene==6 && stage==2) || (scene==9 && stage==1)
                var apart:Double=scene==6 || scene==9 ? 1:4
                if rush {apart=0.25}
                for n in 0..<3 {
                    let beat=40.3+9.35*Double(n)
                    let a=Rig(rate,scene,beat),b=Rig(rate,scene,beat)
                    for rig in [a,b] {
                        rig.field.stage=stage
                        rig.listen(0.5)
                    }
                    b.field.stage=stage+1
                    b.music.set(b.field)
                    let want=(b.music.beat/apart).rounded(.up)*apart
                    let got=parting(a,b,1.6)
                    let what="scene \(scene) stage \(stage+1) "
                    if got<0 {bad.append(what+"never lands");continue}
                    let late=past(got,want)
                    if late < -0.001 || late>0.01 {bad.append(what+"is \(late) beats out")}
                }
            }
        }
        // The others haven't got any, so it makes no odds what they are sent.
        for scene in 1...5 {
            let a=Rig(rate,scene,40.3),b=Rig(rate,scene,40.3)
            a.listen(0.5);b.listen(0.5)
            b.field.stage=2
            if parting(a,b,1.6)>=0 {bad.append("scene \(scene) takes notice of stage")}
        }
        return bad
    }

    // Both of them as far as a beat, and not a sample further.
    private static func upTo(_ mark:Double,_ a:Rig,_ b:Rig) {
        while b.music.beat<mark {
            a.next();b.next()
        }
    }
    // They have been asked for different things. Do they part when they should?
    private static func meet(_ a:Rig,_ b:Rig,_ want:Double)->String? {
        let got=parting(a,b,1.6)
        if got<0 {return "never lands"}
        let late=past(got,want)
        if late < -0.001 || late>0.01 {return "is \(late) beats out"}
        return nil
    }
    // The worst time to ask for anything is when a sixteenth has come due and
    // nobody has played it yet, because the one after it is about to be swung.
    // That is one block in a couple of hundred, so go and find it. Two beats'
    // worth of them, with a bar line in the middle.
    private static func edges(_ rate:Float)->[String] {
        var bad=[String]()
        for n in 0..<8 {
            let mark=43+0.25*Double(n),from=mark-0.6
            let when=", asked for just after beat \(mark), "
            for scene in [1,2,3,8,9] {
                for to in [0,4,5] {
                    let a=Rig(rate,scene,from),b=Rig(rate,scene,from)
                    upTo(mark,a,b)
                    let want=TidePrice.landing(b.music.beat,to)
                    b.scene=to
                    // Up against 6, for the same reason as in lands().
                    if to==4 {a.scene=6}
                    if let line=meet(a,b,want) {bad.append("\(scene) to \(to)"+when+line)}
                }
            }
            for (scene,stage) in [(6,3),(9,2)] {
                let a=Rig(rate,scene,from),b=Rig(rate,scene,from)
                a.field.stage=stage-1;b.field.stage=stage-1
                upTo(mark,a,b)
                b.field.stage=stage
                b.music.set(b.field)
                let want=(b.music.beat*4).rounded(.up)/4
                if let line=meet(a,b,want) {bad.append("scene \(scene) stage \(stage)"+when+line)}
            }
            let you=Rig(rate,1,from),them=Rig(rate,1,from)
            you.field.hand=150;them.field.hand=150
            upTo(mark,you,them)
            you.field.events=1;them.field.events=2
            for rig in [you,them] {
                rig.field.id=1
                rig.music.set(rig.field)
            }
            let want=(you.music.beat*4).rounded(.up)/4
            if let line=meet(you,them,want) {bad.append("the button"+when+line)}
        }
        return bad
    }

    // The same thing twice is the same, whatever size the buffers are, and it
    // keeps time.
    private static func steady(_ rate:Float)->[String] {
        var bad=[String](),same=true
        let dt:Float=1/rate
        var field=Field()
        field.heat=0.7;field.air=0.6
        var one=TidePrice(beat:30,scene:3)
        var two=one
        for i in 0..<Int(4*rate) {
            if i%512==0 {one.set(field)}
            if i%37==0 {two.set(field)}
            let a=one.sample(dt,0.2,3),b=two.sample(dt,0.2,3)
            if a != b {same=false}
        }
        if !same {bad.append("the same thing twice is not the same")}
        if abs(one.beat-42)>0.01 {bad.append("beat 42 came out at \(one.beat)")}

        var round=TidePrice(beat:510.5,scene:3)
        for _ in 0..<Int(rate) {_=round.sample(dt,0.2,3)}
        if abs(round.beat-1.5)>0.01 {bad.append("beat 1.5 came out at \(round.beat)")}
        return bad
    }

    // Starting from anywhere, sensible or not.
    private static func restores(_ rate:Float)->[String] {
        var bad=[String]()
        let beats:[Double]=[-5,0,0.1,3.99,130.6,511.95,512,1e9,.nan,.infinity]
        for beat in beats {
            for scene in 0..<10 {
                let what="scene \(scene) from beat \(beat): "
                let rig=Rig(rate,scene,beat)
                let at=rig.music.beat
                if !(at>=0 && at<TidePrice.loopBeats) {bad.append(what+"it starts at \(at)")}
                rig.listen(1.5)
                if let fault=rig.fault {bad.append(what+fault)}
                if rig.loud<0.003 {bad.append(what+"nothing to hear")}
            }
        }
        return bad
    }

    // Turn one thing and it should make a difference.
    private static func dials(_ rate:Float)->[String] {
        var bad=[String]()
        let turns:[(Int,String,(inout Field)->Void)]=[
            (1,"hand",{$0.hand=100}),
            (2,"charge",{$0.charge=0}),
            (2,"speed",{$0.speed=0}),
            (3,"speed",{$0.speed=0}),
            (3,"heat",{$0.heat=1}),
            (3,"air",{$0.air=0.5}),
            (3,"talk",{$0.talk=1}),
            (3,"ring",{$0.ring=4}),
            (4,"light",{$0.light=0}),
            (5,"hand",{$0.hand=40}),
            (9,"heat",{$0.heat=1})]
        for (scene,name,turn) in turns {
            let a=Rig(rate,scene,8),b=Rig(rate,scene,8)
            a.listen(0.2);b.listen(0.2)
            turn(&b.field)
            if parting(a,b,3)<0 {
                bad.append("\(name) makes no difference in scene \(scene)")
            }
            b.listen(2)
            if let fault=b.fault {bad.append("\(name) in scene \(scene): "+fault)}
        }
        return bad
    }

    // Stopping the clock is the next sixteenth, and only if there is a clock.
    private static func buttons(_ rate:Float)->[String] {
        var bad=[String]()
        for n in 0..<8 {
            // You in one of them, and somebody else in the other.
            let beat=20+0.13*Double(n)
            let you=Rig(rate,1,beat),them=Rig(rate,1,beat)
            for rig in [you,them] {
                rig.field.hand=150
                rig.listen(0.4)
            }
            you.field.events=1;them.field.events=2
            for rig in [you,them] {
                rig.field.id=1
                rig.music.set(rig.field)
            }
            let want=(you.music.beat*4).rounded(.up)/4
            let got=parting(you,them,1)
            if got<0 {bad.append("it doesn't matter who stops the clock");continue}
            let late=past(got,want)
            if late < -0.001 || late>0.01 {bad.append("the button is \(late) beats out")}
            for rig in [you,them] {
                rig.field.hand = -1
                rig.listen(3)
                if let fault=rig.fault {bad.append("the button: "+fault)}
            }
        }
        // The same number again is not somebody pressing it again.
        let once=Rig(rate,1,20),again=Rig(rate,1,20)
        once.listen(0.3);again.listen(0.3)
        again.field.events=3
        if parting(once,again,1.5)>=0 {bad.append("the button works without a new id")}
        for scene in 0..<10 where scene != 1 {
            let a=Rig(rate,scene,20),b=Rig(rate,scene,20)
            a.listen(0.3);b.listen(0.3)
            b.field.events=1;b.field.id=1
            if parting(a,b,1.5)>=0 {bad.append("there is no clock in scene \(scene)")}
        }
        return bad
    }

    // He knocks where the last bar of the tune should be, until he can't.
    private static func knocks(_ rate:Float)->[String] {
        var bad=[String]()
        let airs:[Float]=[1,0.05]
        for air in airs {
            let rig=Rig(rate,3)
            rig.field.air=air
            var most:Float=0
            for _ in 0..<Int(11*rate) {
                rig.next()
                most=max(most,rig.music.knock)
            }
            if air>0.5 && most<0.5 {bad.append("he never knocks")}
            if air<0.5 && most>0 {bad.append("he is still knocking")}
        }
        return bad
    }

    // With no air left there should be hardly any top on it.
    private static func fading(_ rate:Float)->[String] {
        let plenty=Rig(rate,3),none=Rig(rate,3)
        plenty.field.heat=0.4;none.field.heat=0.4
        none.field.air=0.05
        plenty.listen(9);none.listen(9)
        if none.jumps>0.3*plenty.jumps {return ["it is as bright with no air left"]}
        return []
    }

    // Rubbish in every part of the field, and for a sample rate, and for a scene.
    private static func nonsense(_ rate:Float)->[String] {
        var bad=[String]()
        let rig=Rig(rate,0)
        let rubbish:[Float]=[.nan,.infinity,-.infinity,1e30,-1e30]
        let numbers:[Int]=[.max,.min,-1,3]
        for x in rubbish {
            for n in numbers {
                for scene in 0..<10 {
                    rig.field.id+=1
                    var field=Field()
                    field.hand=x;field.charge=x;field.speed=x;field.heat=x
                    field.air=x;field.light=x;field.talk=x;field.ring=Double(x)
                    field.stage=n;field.events=n;field.id=rig.field.id
                    rig.music.set(field)
                    let asked=n==3 ? scene:n
                    for i in 0..<320 {
                        let dt=i<64 ? x:rig.dt
                        rig.hear(rig.music.sample(dt,x,asked))
                    }
                }
            }
        }
        if rig.broken {bad.append("rubbish in, rubbish out")}
        if rig.peak>0.861 {bad.append("rubbish in, and a peak of \(rig.peak)")}
        rig.scene=3
        rig.listen(3)
        rig.clear();rig.listen(2)
        if let fault=rig.fault {bad.append("after the rubbish: "+fault)}
        if rig.loud<0.01 {bad.append("it never gets over the rubbish")}

        var phone=TidePrice.Phone(),fine=true
        for x in rubbish {
            phone.set(true,Double(x))
            for i in 0..<9000 {
                let out=phone.sample(i<64 ? x:rig.dt,x)
                if !out.x.isFinite || !out.y.isFinite {fine=false}
                if abs(out.x)>0.5 || abs(out.y)>0.5 {fine=false}
            }
            phone.set(false)
        }
        if !fine {bad.append("the phone does not like rubbish")}
        return bad
    }

    // A minute of everything in no particular order.
    private static func storm(_ rate:Float)->[String] {
        var seed:UInt32=20261222
        func luck()->Float {
            seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
            return Float(seed>>8)*5.9604645e-8
        }
        let rig=Rig(rate,0,77)
        for _ in 0..<400 {
            if luck()<0.4 {rig.scene=Int(luck()*9.99)}
            if luck()<0.4 {rig.field.stage=Int(luck()*3.99)}
            if luck()<0.3 {rig.field.events=1+Int(luck()*1.99);rig.field.id+=1}
            rig.field.hand=luck()<0.3 ? -1:300*luck()
            rig.field.charge=luck();rig.field.speed=luck();rig.field.heat=luck()
            rig.field.air=luck();rig.field.light=luck()<0.3 ? 0:luck()
            rig.field.talk=luck()<0.5 ? 0:luck()
            rig.field.ring=luck()<0.7 ? -1:Double(31.9*luck())
            rig.listen(0.02+0.4*luck()*luck())
        }
        if let fault=rig.fault {return ["a storm: "+fault]}
        return []
    }

    // MARK: The phone

    // Nothing at all until it rings, and nothing at all once it has stopped.
    private static func hanging(_ rate:Float)->[String] {
        var bad=[String](),phone=TidePrice.Phone()
        let dt:Float=1/rate
        func still(_ samples:Int)->Bool {
            for _ in 0..<samples {
                let out=phone.sample(dt,0.4)
                if out.x != 0 || out.y != 0 {return false}
            }
            return phone.beat == -1 && phone.glow==0
        }
        if !still(4000) {bad.append("the phone makes a noise before it rings")}
        for seconds in [Float(0.05),0.4,2.3,9.6] {
            phone.set(true)
            var most:Float=0
            for _ in 0..<Int(seconds*rate) {most=max(most,abs(phone.sample(dt,0.4).x))}
            if most<0.05 {bad.append("the phone did not ring")}
            phone.set(false)
            if phone.beat != -1 {bad.append("the phone has not noticed it has stopped")}
            for _ in 0..<Int(1.6*rate) {_=phone.sample(dt,0.4)}
            if !still(2000) {bad.append("the phone never quite stops")}
        }
        return bad
    }

    // Seven bars of noise and one of nothing, or nearly.
    private static func rounds(_ rate:Float)->[String] {
        var bad=[String](),phone=TidePrice.Phone(),sign:Float=0.5
        var tune=[Double](repeating:0,count:32),rest=tune
        phone.set(true)
        // Twice round, less a bit.
        for _ in 0..<Int(21.2*rate) {
            sign = -sign
            let out=phone.sample(1/rate,sign)
            let at=min(31,max(0,Int(phone.beat)))
            tune[at]+=Double(out.x*out.x)
            rest[at]+=Double(out.y*out.y)
        }
        for at in 0..<28 where tune[at]<1 {bad.append("nothing on beat \(at) of the phone")}
        for at in 29..<32 where tune[at]>0 {bad.append("something on beat \(at) of the phone")}
        if rest[0]<0.01 {bad.append("the phone does not buzz")}
        if rest[30]+rest[31]>0 {bad.append("the phone buzzes all the way to the end")}
        return bad
    }

    // Eight, seven, six, five, four, three, two. The last three are the ones an
    // octave up, so that is eleven, ten and nine.
    private static func counting(_ rate:Float)->[String] {
        var bad=[String](),phone=TidePrice.Phone()
        let dt:Float=1/rate,wanted=[8,7,6,5,11,10,9]
        phone.set(true)
        for (bar,note) in wanted.enumerated() {
            let from=Double(4*bar)+0.02
            while phone.beat<from {_=phone.sample(dt,0)}
            var sound=[Float]()
            for _ in 0..<Int(0.11*rate) {sound.append(phone.sample(dt,0).x)}
            var best=0,most:Double=0
            for n in 1...14 {
                let much=strength(sound,scale(n),rate)
                if much>most {most=much;best=n}
            }
            if best != note {
                bad.append("bar \(bar+1) of the phone starts on \(best) and not \(note)")
            }
        }
        return bad
    }
    // A note of D major in Hz, where 1 is the second D above middle C.
    private static func scale(_ n:Int)->Double {
        let steps=[0,2,4,5,7,9,11],k=n-1
        let up=Double(5+steps[k%7]+12*(k/7))
        return 440*pow(2,up/12)*1.003
    }
    // How much of one note there is in something.
    private static func strength(_ sound:[Float],_ hz:Double,_ rate:Float)->Double {
        let turn:Double=2*Double.pi*hz/Double(rate)
        var a:Double=0,b:Double=0
        for (i,x) in sound.enumerated() {
            let at:Double=turn*Double(i),y=Double(x)
            a+=y*cos(at);b+=y*sin(at)
        }
        return a*a+b*b
    }

    // The two of them, wired up the way the notes say. It waits for the bar line
    // and then the bars stay on top of each other.
    private static func together(_ rate:Float)->[String] {
        var bad=[String]()
        let starts:[Double]=[0,1.3,3.99,130.5,509.2]
        for start in starts {
            let what="ringing from beat \(start): "
            let rig=Rig(rate,2,start)
            var phone=TidePrice.Phone(),worst:Double=0,waited=0
            for i in 0..<Int(5*rate) {
                if i%512==0 {
                    phone.set(true,rig.music.beat)
                    rig.field.ring=phone.beat
                }
                rig.next()
                _=phone.sample(rig.dt,0.1)
                if phone.beat<0 {waited+=1;continue}
                let apart:Double=(rig.music.beat-phone.beat)*0.25
                worst=max(worst,abs(apart-apart.rounded()))
            }
            let wait=Float(waited)/rate
            if wait>1.34 {bad.append(what+"it takes \(wait) s")}
            if worst>0.001 {bad.append(what+"they are \(4*worst) beats apart")}
            if let fault=rig.fault {bad.append(what+fault)}
        }
        return bad
    }

    // MARK: All of them together

    private struct Reading {
        let spot:Place,rate:Float,peak:Float,loud:Float,step:Float,fault:String?
    }
    // Eight bars of everywhere, from three different places in the loop. It only
    // does this once, however many people ask.
    private static let survey:[Reading]=measure()
    private static func measure()->[Reading] {
        var out=[Reading]()
        let starts:[Double]=[0,96,352]
        for spot in spots {
            for rate in rates {
                let rig=Rig(rate,spot.scene)
                rig.stand(spot)
                for start in starts {
                    rig.restart(start)
                    rig.listen(10.7)
                }
                out.append(Reading(spot:spot,rate:rate,peak:rig.peak,loud:rig.loud,
                                   step:rig.step,fault:rig.fault))
            }
        }
        return out
    }
    // Everywhere has something to hear, nowhere has too much, and it is as loud
    // at one rate as it is at the others.
    private static func everywhere()->[String] {
        var bad=[String]()
        for spot in spots {
            var most:Float=0,least:Float=9
            for reading in survey where reading.spot.name==spot.name {
                let what="\(spot.name) at \(Int(reading.rate)): "
                let limit:Float=spot.busy ? 0.75:0.2
                if let fault=reading.fault {bad.append(what+fault)}
                if reading.step>limit {bad.append(what+"a step of \(reading.step)")}
                if reading.loud<0.02 {bad.append(what+"it is only \(reading.loud)")}
                if reading.loud>0.17 {bad.append(what+"it is as much as \(reading.loud)")}
                most=max(most,reading.loud);least=min(least,reading.loud)
            }
            if most>1.1*least {
                bad.append("\(spot.name) is \(least) at one rate and \(most) at another")
            }
        }
        return bad
    }

    // Who has to be louder than whom, quietest first, because that is how you can
    // tell what is going on with your eyes shut. The van goes down with his air
    // and up with the chase. The clock climbs, and holds its breath at the end.
    private static let ladders:[[String]]=[
        ["drive","drive, chased","drive, caught"],
        ["drive, air 0.1","drive, air 0.3","drive, air 0.45","drive, air 0.6",
         "drive, chased"],
        ["clock at 250","clock at 130"],
        ["clock at 10","clock at 130"],
        ["inside, dark","inside","drive"],
        ["handbrake","doors","strap"],
        ["handbrake","counting","counting, two"],
        ["tin road","away","home"]]
    private static func shape()->[String] {
        var bad=[String]()
        for rate in rates {
            for ladder in ladders {
                for n in 1..<ladder.count {
                    let under=ladder[n-1],over=ladder[n]
                    let low=loudness(under,rate),high=loudness(over,rate)
                    if low>=high {
                        bad.append("\(Int(rate)) Hz, \(under) is \(low) and \(over) is only \(high)")
                    }
                }
            }
        }
        return bad
    }
    private static func loudness(_ name:String,_ rate:Float)->Float {
        for reading in survey where reading.spot.name==name && reading.rate==rate {
            return reading.loud
        }
        return 0
    }

    /// How loud everything came out, and how big one of them is.
    static func levels()->[String] {
        var lines=["\(MemoryLayout<TidePrice>.size) bytes, and the phone is \(MemoryLayout<TidePrice.Phone>.size)"]
        lines.append("")
        lines.append("where              rate     peak      rms     step")
        for reading in survey {
            let what=reading.spot.name.padding(toLength:16,withPad:" ",startingAt:0)
            let numbers=String(format:"%7ld %8.4f %8.4f %8.4f",Int(reading.rate),
                               Double(reading.peak),Double(reading.loud),Double(reading.step))
            lines.append(what+numbers)
        }
        for rate in rates {
            var phone=TidePrice.Phone(),peak=V2(0,0),power=SIMD2<Double>(0,0),sign:Float=0.5
            phone.set(true)
            let many=Int(32.0/3*Double(rate))
            for _ in 0..<many {
                sign = -sign
                let out=phone.sample(1/rate,sign)
                peak=V2(max(peak.x,abs(out.x)),max(peak.y,abs(out.y)))
                power.x+=Double(out.x*out.x);power.y+=Double(out.y*out.y)
            }
            for ear in 0..<2 {
                let name=ear==0 ? "phone, x":"phone, y"
                let loud:Double=(power[ear]/Double(many)).squareRoot()
                let what=name.padding(toLength:16,withPad:" ",startingAt:0)
                lines.append(what+String(format:"%7ld %8.4f %8.4f",Int(rate),Double(peak[ear]),loud))
            }
        }
        return lines
    }

    // MARK: The clock

    /// Nanoseconds a sample at 48k over ten seconds, in the worst buffer of 512,
    /// and how much of one core that is. It depends what else the machine is
    /// doing, so nothing here can fail.
    static func speed()->[String] {
        var lines=["where             mean ns  worst ns    core"]
        let rate:Float=48000,buffers=937
        let clock=ProcessInfo.processInfo
        for spot in spots {
            let rig=Rig(rate,spot.scene)
            rig.stand(spot)
            let field=rig.field,scene=spot.scene,dt:Float=1/rate
            var music=rig.music,total=V2(0,0),worst:Double=0
            let start=clock.systemUptime
            for _ in 0..<buffers {
                let before=clock.systemUptime
                music.set(field)
                for _ in 0..<512 {total+=music.sample(dt,0.1,scene)}
                worst=max(worst,clock.systemUptime-before)
            }
            let spent:Double=clock.systemUptime-start
            let mean:Double=spent*1e9/Double(buffers*512)
            let what=spot.name.padding(toLength:16,withPad:" ",startingAt:0)
            let numbers=String(format:"%9.1f %9.1f %6.2f%%",mean,worst*1e9/512,mean*48000*1e-7)
            // The total is only there so that none of it gets skipped.
            lines.append(what+numbers+(total.x.isFinite ? "":" and it is broken"))
        }

        var phone=TidePrice.Phone(),total=V2(0,0)
        phone.set(true)
        let start=clock.systemUptime
        for _ in 0..<480000 {total+=phone.sample(1/rate,0.1)}
        let mean:Double=(clock.systemUptime-start)*1e9/480000
        let numbers=String(format:"%9.1f           %6.2f%%",mean,mean*48000*1e-7)
        lines.append("the phone       "+numbers+(total.x.isFinite ? "":" and it is broken"))
        return lines
    }
}

#if PRICE_MAIN
@main struct PriceMain {
    static func main() {
        let bad=PriceChecks.all()
        for line in bad {print("WRONG: "+line)}
        print(bad.isEmpty ? "nothing wrong":"\(bad.count) wrong")
        print("")
        for line in PriceChecks.levels() {print(line)}
        print("")
        for line in PriceChecks.speed() {print(line)}
        exit(bad.isEmpty ? 0:1)
    }
}
#endif
