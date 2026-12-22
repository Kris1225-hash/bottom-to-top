import Foundation
import simd

// Checks for Folio.swift, at 44.1, 48 and 96k. They only use what the game can
// see, and they need nothing else: no framework, no files and no sound card.
//
//   swiftc -O -D FOLIO_MAIN Folio.swift FolioChecks.swift -o /tmp/foliochecks
//   /tmp/foliochecks
//
// That prints whatever is wrong, then how loud everything came out, then how
// long it took. From a test it is one line:
//
//   XCTAssertEqual(FolioChecks.all(),[])
//
// Use -O either way. I could not run these when I wrote them, so if one fails,
// suspect the check as well as the paper.
enum FolioChecks {
    private typealias V2=SIMD2<Float>
    private typealias Both=SIMD2<Double>

    static let rates:[Float]=[44100,48000,96000]

    /// What is wrong. Empty is good.
    static func all()->[String] {
        var bad=[String]()
        let size=MemoryLayout<Folio>.size
        if size>20000 {bad.append("it has got up to \(size) bytes")}
        let checks:[(Float)->[String]]=[
            silence,events,leaving,pages,exact,nonsense,mashing,storm,prompt,letters,wet]
        for rate in rates {
            let hz="\(Int(rate)) Hz, "
            for check in checks {
                for line in check(rate) {bad.append(hz+line)}
            }
        }
        bad+=matching()
        return bad
    }

    // One paper, and somebody next to it with a meter.
    private final class Rig {
        var paper=Folio(),field=Folio.Field()
        let rate:Float,dt:Float
        // Since the last clear(): the loudest sample, the biggest jump from one
        // to the next, the power in each ear and in the jumps, how many samples
        // there were, and the first and last that you might have heard.
        var peak:Float=0,step:Float=0
        var power=Both(0,0),jumps:Double=0
        var heard=0,start=0,end=0
        var silent=true,broken=false
        private var last=V2(0,0),seed:UInt32=2463534242

        init(_ rate:Float) {
            self.rate=rate
            dt=1/rate
            field.level=1
        }
        func clear() {
            peak=0;step=0;power=Both(0,0);jumps=0
            heard=0;start=0;end=0;silent=true
        }
        func say(_ bits:Int) {
            field.events=bits;field.id+=1
            paper.set(field)
        }
        func turn(_ by:Int) {
            field.page+=by
            paper.set(field)
        }
        // The game sends the field once a buffer, changed or not.
        func listen(_ seconds:Float) {
            let many=Int(seconds*rate)
            for i in 0..<many {
                if i%512==0 {paper.set(field)}
                let a=hiss(),b=hiss()
                hear(paper.sample(dt,a,b))
            }
        }
        func hear(_ ears:V2) {
            heard+=1
            if !ears.x.isFinite || !ears.y.isFinite {broken=true;return}
            let size=max(abs(ears.x),abs(ears.y)),jump=ears-last
            last=ears
            if size>0 {silent=false}
            if size>0.0005 {
                if start==0 {start=heard}
                end=heard
            }
            peak=max(peak,size)
            step=max(step,max(abs(jump.x),abs(jump.y)))
            power+=Both(Double(ears.x*ears.x),Double(ears.y*ears.y))
            jumps+=Double(jump.x*jump.x+jump.y*jump.y)
        }
        private func hiss()->Float {
            seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
            return Float(seed>>8)*1.1920929e-7-1
        }

        // Root mean square of both ears.
        var loud:Float {
            if heard==0 {return 0}
            let mean:Double=(power.x+power.y)/Double(2*heard)
            return Float(mean.squareRoot())
        }
        // The brighter it is, the more of the power is in the jumps.
        var edge:Double {jumps/max(1e-20,power.x+power.y)}
        // What is wrong with it, if anything is.
        var fault:String? {
            if broken {return "not a number"}
            if peak>0.2 {return "a peak of \(peak)"}
            if step>0.18 {return "a step of \(step)"}
            return nil
        }
    }

    // MARK: One rate at a time

    // Nothing until it is asked, and nothing while you are only reading.
    private static func silence(_ rate:Float)->[String] {
        var bad=[String](),paper=Folio(),quiet=true
        for _ in 0..<4000 {
            let ears=paper.sample(1/rate,0.3,-0.3)
            if ears != V2(0,0) {quiet=false}
        }
        if !quiet {bad.append("it makes a noise before anybody has asked it to")}
        let rig=Rig(rate)
        rig.field.page=3
        rig.listen(0.5)
        if !rig.silent {bad.append("it rustles when nobody is touching it")}
        return bad
    }

    // Each thing on its own and then all of it at once, as hard as it goes, in
    // one ear and then the other. The second ear is under a roof as well.
    private static func events(_ rate:Float)->[String] {
        var bad=[String]()
        let sides:[Float]=[-1,1]
        // 767 is everything but putting it away, because that stops the rest.
        for bits in [1,2,4,8,16,32,64,128,256,512,767,1023] {
            for side in sides {
                let what="bit \(bits) at \(side): "
                let rig=Rig(rate),there=V2(1,side)
                rig.field.hands=there;rig.field.hatch=there;rig.field.board=there
                rig.field.force=1;rig.field.letter=4
                rig.field.roof=side>0 ? 1:0
                rig.say(bits)
                rig.listen(1.2)
                if let fault=rig.fault {bad.append(what+fault)}
                if rig.peak<0.01 {bad.append(what+"nothing to hear")}
                let near=side<0 ? rig.power.x:rig.power.y
                let far=side<0 ? rig.power.y:rig.power.x
                if near<1.5*far {bad.append(what+"it is in the wrong ear")}
                rig.listen(1.6)
                rig.clear();rig.listen(0.2)
                if !rig.silent {bad.append(what+"it never finishes")}
            }
        }
        return bad
    }

    // Shutting it. That is a fade and then nothing at all, except that putting
    // it away gets to finish first.
    private static func leaving(_ rate:Float)->[String] {
        var bad=[String]()
        let rig=Rig(rate)
        rig.field.rain=1;rig.field.wind=1;rig.field.roof=0.5
        rig.listen(1)
        if rig.peak<0.005 {bad.append("there is no weather")}
        rig.turn(3);rig.listen(0.1)
        rig.say(1);rig.listen(0.1)
        rig.field.level=0
        rig.listen(1)
        rig.clear();rig.listen(0.3)
        if !rig.silent {bad.append("it is still going a second after it was shut")}

        // Whatever happens while it is shut is gone, and so is the page.
        rig.say(2)
        rig.field.rain=0;rig.field.wind=0;rig.field.page=6;rig.field.level=1
        rig.clear();rig.listen(0.5)
        if !rig.silent {bad.append("something from while it was shut came out afterwards")}

        for late in [false,true] {
            let what=late ? "put away and then shut: ":"put away and shut at once: "
            let pocket=Rig(rate)
            pocket.listen(0.1);pocket.clear()
            if late {
                pocket.say(256);pocket.listen(0.01)
                pocket.field.level=0
            } else {
                pocket.field.level=0
                pocket.say(256)
            }
            pocket.listen(0.6)
            if pocket.peak<0.01 {bad.append(what+"nothing to hear")}
            // The pat is at 0.7.
            pocket.clear();pocket.listen(0.15)
            if pocket.peak<0.01 {bad.append(what+"it never gets to the pocket")}
            pocket.listen(1.2)
            pocket.clear();pocket.listen(0.3)
            if !pocket.silent {bad.append(what+"it never goes to sleep")}
        }
        return bad
    }

    // Where a page is on its way up and where it is on its way down, as the
    // power on the left over the power on the right.
    private static func sweep(_ rate:Float,_ way:Int)->Both {
        let rig=Rig(rate)
        rig.field.page=20;rig.field.pages=40
        rig.listen(0.05)
        var up=Both(0,0),down=Both(0,0)
        for _ in 0..<8 {
            rig.clear();rig.turn(way);rig.listen(0.12)
            up+=rig.power
            rig.listen(0.15)
            rig.clear();rig.listen(0.13)
            down+=rig.power
            rig.listen(0.6)
        }
        return Both(up.x/up.y,down.x/down.y)
    }
    private static func pages(_ rate:Float)->[String] {
        var bad=[String]()
        let on=sweep(rate,1),back=sweep(rate,-1)
        if on.x>0.9 || on.y<1.1 {
            bad.append("a page forwards should go right to left: \(on.x), \(on.y)")
        }
        if back.x<1.1 || back.y>0.9 {
            bad.append("a page back should go left to right: \(back.x), \(back.y)")
        }

        // Three turns between two buffers are three turns. Forty are only
        // seven, or you would be there all day.
        var early=[Float]()
        for far in [1,3,40] {
            let rig=Rig(rate)
            rig.listen(0.01);rig.clear()
            rig.turn(far);rig.listen(0.2)
            early.append(rig.loud)
            if let fault=rig.fault {bad.append("\(far) pages: "+fault)}
            rig.listen(1.2)
            rig.clear();rig.listen(0.2)
            if !rig.silent {bad.append("\(far) pages: it never finishes")}
        }
        if early[1]<1.25*early[0] {bad.append("three pages are no busier than one")}
        if early[2]<1.25*early[0] {bad.append("forty pages are no busier than one")}

        // Changing your mind before it has landed.
        let rig=Rig(rate)
        rig.listen(0.01)
        for way in [1,-1,1,-1] {rig.turn(way);rig.listen(0.13)}
        if let fault=rig.fault {bad.append("there and back: "+fault)}
        rig.listen(1.2)
        rig.clear();rig.listen(0.2)
        if !rig.silent {bad.append("there and back: it never comes down")}
        return bad
    }

    // The same thing twice is the same, whatever size the buffers are and
    // whatever comes in as noise and mid.
    private static func exact(_ rate:Float)->[String] {
        var bad=[String](),same=true
        let a=Rig(rate),b=Rig(rate)
        for (n,bits) in [1,0,8,64,64,24,0,128,512,0,256].enumerated() {
            for rig in [a,b] {
                rig.field.page=n;rig.field.letter=2*n
                rig.field.rain=0.5;rig.field.wind=0.5;rig.field.roof=0.5
                rig.say(bits)
            }
            for i in 0..<Int(0.13*rate) {
                if i%512==0 {a.paper.set(a.field)}
                if i%37==0 {b.paper.set(b.field)}
                let one=a.paper.sample(a.dt,0,0)
                let two=b.paper.sample(b.dt,0.7,-0.7)
                if one != two {same=false}
            }
        }
        if !same {bad.append("the same thing twice is not the same")}

        // A page number that changes along with one of these is not somebody
        // turning a page, so it should make no difference at all.
        for bits in [1,2,4,256,512] {
            let still=Rig(rate),moved=Rig(rate)
            still.listen(0.02);moved.listen(0.02)
            moved.field.page=6
            still.say(bits);moved.say(bits)
            var alike=true
            for _ in 0..<Int(0.9*rate) {
                let one=still.paper.sample(still.dt,0,0)
                let two=moved.paper.sample(moved.dt,0,0)
                if one != two {alike=false}
            }
            if !alike {bad.append("bit \(bits) turned the pages as well")}
        }
        return bad
    }

    // Rubbish in every part of the field, and for a sample rate. Steps don't
    // count here, because the rate keeps changing.
    private static func nonsense(_ rate:Float)->[String] {
        var bad=[String]()
        let rig=Rig(rate)
        let rubbish:[Float]=[.nan,.infinity,-.infinity,1e30,-1e30,0]
        let numbers:[Int]=[.max,.min,-1]
        for x in rubbish {
            for n in numbers {
                for bits in [1,2,4,56,64,128,512,256] {
                    var field=Folio.Field()
                    field.level=n<0 ? 1:x
                    field.roof=x;field.square=x;field.force=x
                    field.hands=V2(x,x);field.hatch=V2(1,x);field.board=V2(x,1)
                    field.damp=x;field.grease=x;field.rain=x;field.wind=x
                    field.page=n;field.pages=n;field.letter=n
                    rig.field.id+=1
                    field.id=rig.field.id;field.events=bits
                    rig.paper.set(field)
                    for i in 0..<300 {
                        let dt=i<100 ? x:rig.dt
                        rig.hear(rig.paper.sample(dt,x,x))
                    }
                }
            }
        }
        if rig.broken {bad.append("rubbish in, rubbish out")}
        if rig.peak>0.2 {bad.append("rubbish in, and a peak of \(rig.peak)")}

        // And then it has to get over it.
        rig.listen(3)
        rig.clear();rig.listen(0.2)
        if !rig.silent {bad.append("it never gets over the rubbish")}
        rig.say(2);rig.listen(0.5)
        if rig.broken || rig.peak<0.01 {bad.append("it does not work after the rubbish")}
        return bad
    }

    // Keys held down, and people who press things until something happens.
    private static func mashing(_ rate:Float)->[String] {
        var bad=[String]()
        let rig=Rig(rate)
        for part in 0..<5 {
            let what=["pages","letters","pins","the cabinet","the pocket"][part]
            rig.clear()
            for i in 0..<60 {
                switch part {
                case 0:
                    rig.turn(i%30<15 ? 1:-1);rig.listen(0.033)
                case 1:
                    rig.field.letter=i%26
                    rig.say(64);rig.listen(0.05)
                case 2:
                    rig.say(i%2==0 ? 16:32);rig.listen(0.05)
                case 3:
                    rig.say(1);rig.listen(0.09)
                default:
                    rig.say(i%2==0 ? 512:256);rig.listen(0.08)
                }
            }
            if let fault=rig.fault {bad.append("mashing \(what): "+fault)}
            if rig.peak<0.01 {bad.append("mashing \(what): nothing to hear")}
        }
        rig.listen(2.6)
        rig.clear();rig.listen(0.2)
        if !rig.silent {bad.append("it never gets over the mashing")}
        return bad
    }

    // Twenty seconds of everything in no particular order.
    private static func storm(_ rate:Float)->[String] {
        var bad=[String](),seed:UInt32=20261222
        func luck()->Float {
            seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
            return Float(seed>>8)*5.9604645e-8
        }
        // Half of them right on top of you, and all over the place.
        func spot()->V2 {
            let gain=min(1,2*luck()),pan=2*luck()-1
            return V2(gain,pan)
        }
        let rig=Rig(rate)
        for _ in 0..<400 {
            if luck()<0.4 {rig.field.page+=Int(luck()*19)-9}
            if luck()<0.2 {rig.field.level=luck()<0.3 ? 0:1}
            rig.field.hands=spot();rig.field.hatch=spot();rig.field.board=spot()
            rig.field.rain=luck();rig.field.wind=luck();rig.field.roof=luck()
            rig.field.damp=luck();rig.field.grease=luck();rig.field.force=luck()
            rig.field.letter=Int(luck()*26);rig.field.square=2*luck()-1
            let which=Int(luck()*9.99)
            var bits=1<<which
            if luck()<0.2 {bits=Int(luck()*1023)}
            rig.say(bits)
            rig.listen(0.2*luck()*luck())
        }
        if let fault=rig.fault {bad.append("a storm: "+fault)}
        rig.field.level=1;rig.field.rain=0;rig.field.wind=0
        rig.listen(3)
        rig.clear();rig.listen(0.2)
        if !rig.silent {bad.append("a storm: it never blows over")}
        return bad
    }

    // How long you wait. 0 is a page. The others swell up out of nothing, so
    // they have no edge to measure.
    private static func prompt(_ rate:Float)->[String] {
        var bad=[String]()
        for bits in [0,1,2,4,8,16,64] {
            var worst=0
            for i in 0..<8 {
                let rig=Rig(rate)
                rig.listen(0.05+0.00071*Float(i))
                rig.clear()
                if bits==0 {rig.turn(1)} else {rig.say(bits)}
                rig.listen(0.1)
                worst=max(worst,rig.start==0 ? 99999:rig.start)
            }
            let late:Float=Float(worst)/rate
            if late>0.002 {bad.append("bit \(bits) takes \(1000*late) ms to start")}
        }
        return bad
    }

    // All twenty-six, and every one of them different.
    private static func letters(_ rate:Float)->[String] {
        var bad=[String](),long=[Int](),marks=Set<Double>()
        for letter in 0..<26 {
            let rig=Rig(rate)
            rig.field.letter=letter
            rig.say(64);rig.listen(0.9)
            long.append(rig.end)
            marks.insert(rig.power.x)
            if let fault=rig.fault {bad.append("letter \(letter): "+fault)}
            if rig.peak<0.01 {bad.append("letter \(letter): nothing to hear")}
        }
        if marks.count != 26 {bad.append("two of the letters are the same")}
        if long[4]<2*long[8] {bad.append("an E should take longer than an I")}
        return bad
    }

    // Wet paper is not as crisp as dry paper.
    private static func wet(_ rate:Float)->[String] {
        let dry=Rig(rate),damp=Rig(rate)
        damp.field.damp=1
        for rig in [dry,damp] {
            rig.listen(0.01);rig.clear()
            for _ in 0..<6 {rig.turn(1);rig.listen(0.6)}
        }
        if damp.edge>0.8*dry.edge {return ["wet paper is as crisp as dry"]}
        return []
    }

    // MARK: All of them together

    private static let things:[(Int,String)]=[
        (0,"one page"),(1,"cabinet"),(2,"ticket window"),(4,"chip shop"),
        (8,"tear"),(16,"pin"),(32,"unpin"),(64,"pencil"),(128,"rubber"),
        (256,"put away"),(512,"shaken open")]

    // Twelve goes at something, a second each.
    private static func twelve(_ rate:Float,_ bits:Int)->Rig {
        let rig=Rig(rate)
        rig.field.pages=14
        rig.listen(0.02);rig.clear()
        for n in 0..<12 {
            rig.field.letter=2*n
            if bits==0 {rig.turn(1)} else {rig.say(bits)}
            rig.listen(1)
        }
        return rig
    }

    // It should be as loud at one rate as it is at the others. They are never
    // the same twice, so it gets 4 dB to play with.
    private static func matching()->[String] {
        var bad=[String]()
        for (bits,name) in things {
            var most:Float=0,least:Float=9
            for rate in rates {
                let loud=twelve(rate,bits).loud
                most=max(most,loud);least=min(least,loud)
            }
            if most>1.6*least {
                bad.append("\(name) is \(least) at one rate and \(most) at another")
            }
        }
        return bad
    }

    /// How loud everything came out. The root mean square is over a second,
    /// gaps and all.
    static func levels()->[String] {
        var lines=["what              rate     peak      rms     step"]
        for (bits,name) in things {
            let what=name.padding(toLength:16,withPad:" ",startingAt:0)
            for rate in rates {
                let rig=twelve(rate,bits)
                let numbers=String(format:"%6ld %8.4f %8.4f %8.4f",
                                   Int(rate),Double(rig.peak),Double(rig.loud),Double(rig.step))
                lines.append(what+numbers)
            }
        }
        return lines
    }

    // MARK: The clock

    private static let loads=[
        "shut","open, left alone","rain and wind","a page every 0.1 s","writing","the lot, under a roof"]
    private static func load(_ which:Int,_ n:Int,_ field:inout Folio.Field) {
        field.level=which==0 ? 0:1
        switch which {
        case 2:
            field.rain=1;field.wind=1
        case 3:
            if n%9==0 {field.page+=1}
        case 4:
            if n%6==0 {field.letter=n%26;field.events=64;field.id+=1}
        case 5:
            field.rain=1;field.wind=1;field.roof=1
            if n%4==0 {field.page+=1}
            if n%9==0 {field.events=767;field.id+=1}
        default:
            break
        }
    }

    /// Nanoseconds a sample over ten seconds, and in the worst buffer of 512.
    /// It depends what else the machine is doing, so nothing here can fail.
    static func speed()->[String] {
        var lines=["what                     rate   mean ns  worst ns"]
        for (which,name) in loads.enumerated() {
            let what=name.padding(toLength:23,withPad:" ",startingAt:0)
            for rate in rates {
                var paper=Folio(),field=Folio.Field(),total=V2(0,0),worst:Double=0
                let dt:Float=1/rate,buffers=Int(rate*10)/512
                let clock=ProcessInfo.processInfo
                let start=clock.systemUptime
                for n in 0..<buffers {
                    let before=clock.systemUptime
                    load(which,n,&field)
                    paper.set(field)
                    for _ in 0..<512 {total+=paper.sample(dt,0.1,0.1)}
                    worst=max(worst,clock.systemUptime-before)
                }
                let spent:Double=clock.systemUptime-start
                let mean:Double=spent*1e9/Double(buffers*512)
                let numbers=String(format:"%6ld %9.1f %9.1f",Int(rate),mean,worst*1e9/512)
                // The total is only there so that none of it gets skipped.
                lines.append(what+numbers+(total.x.isFinite ? "":" and it is broken"))
            }
        }
        return lines
    }
}

#if FOLIO_MAIN
@main struct FolioMain {
    static func main() {
        let bad=FolioChecks.all()
        for line in bad {print("WRONG: "+line)}
        print(bad.isEmpty ? "nothing wrong":"\(bad.count) wrong")
        print("")
        for line in FolioChecks.levels() {print(line)}
        print("")
        for line in FolioChecks.speed() {print(line)}
        exit(bad.isEmpty ? 0:1)
    }
}
#endif
