import Foundation
import simd

// Checks for PilotSound.swift, at 44.1, 48 and 96k. They only use what the game
// can see, and they need nothing else: no framework, no files and no sound card.
//
//   swiftc -O -D PILOT_MAIN PilotSound.swift PilotChecks.swift -o /tmp/pilotchecks
//   /tmp/pilotchecks
//
// That prints whatever is wrong, then how loud everything came out, then how
// long it took. From a test it is one line:
//
//   XCTAssertEqual(PilotChecks.all(),[])
//
// Use -O either way. I could not run these when I wrote them, so if one fails,
// suspect the check as well as the sound.
enum PilotChecks {
    private typealias V2=SIMD2<Float>
    private typealias Both=SIMD2<Double>

    static let rates:[Float]=[44100,48000,96000]

    /// What is wrong. Empty is good.
    static func all()->[String] {
        var bad=[String]()
        let size=MemoryLayout<PilotSound>.size
        if size>36000 {bad.append("it has got up to \(size) bytes")}
        bad+=spinning()
        let checks:[(Float)->[String]]=[
            asleep,events,pips,whistle,tocks,picture,humming,title,records,places,
            drips,lady,comb,feet,prompt,exact,nonsense,mashing,storm,minute]
        for rate in rates {
            let hz="\(Int(rate)) Hz, "
            for check in checks {
                for line in check(rate) {bad.append(hz+line)}
            }
        }
        bad+=matching()
        return bad
    }

    // Somebody stood outside a pub with a meter. Everything is two metres in
    // front of them except the radio, which is miles off so you can hear the rest.
    private final class Rig {
        var pilot=PilotSound(),field=PilotSound.Field()
        let rate:Float,dt:Float
        // The tune is a plain tone, the same in both ears: what note, how loud,
        // and what beat it is on. Below nothing there isn't a beat.
        var tone:Float=1000,size:Float=0,clock:Double = -1
        private var turn:Double=0
        // Since the last clear(): the loudest sample, the biggest jump from one
        // to the next, the power in each ear and in the jumps, how many samples
        // there were, and the first and last that you might have heard.
        var peak:Float=0,step:Float=0
        var power=Both(0,0),jumps:Double=0
        var heard=0,start=0,end=0,broken=false
        // And all of it, for anything that wants a closer look.
        var tape=[V2](),taping=true
        private var last=V2(0,0)

        init(_ rate:Float) {
            self.rate=rate
            dt=1/rate
            let ahead=V2(0,2)
            field.level=1
            field.ear=V2(0,0);field.across=V2(1,0)
            field.car=ahead;field.lady=ahead;field.ladder=ahead
            field.lens=ahead;field.her=ahead;field.bus=ahead
            field.radio=V2(0,100000)
        }
        func clear() {
            peak=0;step=0;power=Both(0,0);jumps=0
            heard=0;start=0;end=0
            tape.removeAll(keepingCapacity:true)
        }
        func say(_ bits:Int) {
            field.events=bits;field.id+=1
            pilot.set(field)
        }
        // The game sends the field once a buffer, changed or not.
        func listen(_ seconds:Float) {
            let many=Int(seconds*rate)
            let far:Double=Double(PilotSound.tempo)/Double(rate)
            for i in 0..<many {
                if i%512==0 {pilot.set(field)}
                let tune=music(),beat=Float(clock)
                hear(pilot.sample(dt,0,0,tune,beat))
                if clock>=0 {
                    clock+=far
                    if clock>=32 {clock-=32}
                }
            }
        }
        private func music()->V2 {
            if size==0 {return V2(0,0)}
            turn+=Double(tone/rate)
            turn-=floor(turn)
            let now:Float=size*Float(sin(2*Double.pi*turn))
            return V2(now,now)
        }
        func hear(_ ears:V2) {
            heard+=1
            if taping {tape.append(ears)}
            if !ears.x.isFinite || !ears.y.isFinite {broken=true;return}
            let high=max(abs(ears.x),abs(ears.y)),jump=ears-last
            last=ears
            if high>0.0005 {
                if start==0 {start=heard}
                end=heard
            }
            peak=max(peak,high)
            step=max(step,max(abs(jump.x),abs(jump.y)))
            power+=Both(Double(ears.x*ears.x),Double(ears.y*ears.y))
            jumps+=Double(jump.x*jump.x+jump.y*jump.y)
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
        func fault(_ most:Float=0.43)->String? {
            if broken {return "not a number"}
            if peak>most {return "a peak of \(peak)"}
            if step>0.3 {return "a step of \(step)"}
            return nil
        }

        // From here on it is what is on the tape, and times are in seconds since
        // the last clear().
        private func place(_ t:Float)->Int {min(tape.count,max(0,Int(t*rate)))}
        func between(_ from:Float,_ to:Float)->Float {
            let a=place(from),b=max(a,place(to))
            if a==b {return 0}
            var sum:Double=0
            for n in a..<b {
                let ears=tape[n]
                sum+=Double(ears.x*ears.x+ears.y*ears.y)
            }
            return Float((sum/Double(2*(b-a))).squareRoot())
        }
        // What note the left ear was hearing, by how often it crosses over. It
        // has to go a fair way to each side for that to count.
        func pitch(_ from:Float,_ to:Float)->Float {
            let a=place(from),b=max(a,place(to))
            var top:Float=0
            for n in a..<b {top=max(top,abs(tape[n].x))}
            let edge:Float=0.2*top
            if edge<0.00005 {return 0}
            var times=[Double](),below=false,before:Float=0,cross:Double=0
            for n in a..<b {
                let x=tape[n].x
                if x < -edge {below=true}
                if before<0 && x>=0 {cross=Double(n)-Double(x/(x-before))}
                if below && x>edge {
                    times.append(cross)
                    below=false
                }
                before=x
            }
            if times.count<3 {return 0}
            let long:Double=times[times.count-1]-times[0]
            return Float(Double(times.count-1)*Double(rate)/long)
        }
        // Whenever something got louder than over, having been quieter for a bit.
        func starts(_ over:Float,_ rest:Float)->[Float] {
            var found=[Float](),last = -1000000
            let wait=Int(rest*rate)
            for (n,ears) in tape.enumerated() where max(abs(ears.x),abs(ears.y))>over {
                if n-last>wait {found.append(Float(n)/rate)}
                last=n
            }
            return found
        }
    }

    // How far out a note is, in cents.
    private static func out(_ hz:Float,_ from:Float)->Float {1200*log2(max(1,hz)/from)}

    // What can happen, and about how long it goes on for.
    private static let things:[(Int,String,Float)]=[
        (1,"boots",1),(2,"the lady",3.6),(4,"the camera",1.2),(8,"a flash",3),
        (16,"the gulls",3),(32,"climbing down",2.2),(64,"the prints",2.7),
        (128,"the pencil",2.7),(256,"tidying up",5.8),(512,"the comb",2.7),
        (1024,"the board",1.2),(2048,"the bus",1.2)]

    // MARK: No rate at all

    // The lady goes round quicker and quicker, no further over than she can go,
    // and then she stops.
    private static func spinning()->[String] {
        var bad=[String](),fast=[Float](),far:Float=0
        for n in 1..<17 {
            let t:Float=0.1*Float(n)
            let a=PilotSound.wobble(t),b=PilotSound.wobble(t+0.005)
            far=max(far,simd_length(a))
            fast.append(atan2(a.x*b.y-a.y*b.x,a.x*b.x+a.y*b.y))
        }
        for n in 1..<fast.count where fast[n]<=fast[n-1] {
            bad.append("the lady slows down after \(0.1*Float(n)) s")
        }
        if far>1 {bad.append("the lady goes \(far) of the way over")}
        let after=PilotSound.wobble(PilotSound.settled),silly=PilotSound.wobble(.nan)
        if after != V2(0,0) || silly != V2(0,0) {
            bad.append("the lady is still going round after she has stopped")
        }
        return bad
    }

    // MARK: One rate at a time

    // Whether it hands the tune back exactly as it was.
    private static func straight(_ rig:Rig)->Bool {
        var same=true
        for i in 0..<4000 {
            let x=Float(i)
            let there=V2(sin(0.05*x),cos(0.07*x))
            let back=rig.pilot.sample(rig.dt,0.3,-0.3,there,3)
            if back != there {same=false}
        }
        return same
    }
    private static func asleep(_ rate:Float)->[String] {
        var bad=[String]()
        let rig=Rig(rate)
        if !straight(rig) {bad.append("it has a go at the tune before anybody asks it to")}
        rig.field.pour=1;rig.field.rock=1;rig.field.hum=1;rig.field.record=0
        rig.say(4095);rig.listen(1)
        if rig.peak<0.01 {bad.append("nothing to hear with everything going")}
        rig.field.level=0
        rig.listen(1.5)
        if !straight(rig) {bad.append("it is still up a second and a half after bedtime")}

        // With the wireless out of earshot there must be no dry-path
        // run-in noise, even at the very first 16-sample boundary.
        let morning=Rig(rate)
        morning.field.level=1
        morning.field.record=0
        morning.listen(0.125)
        if morning.peak>0.00005 {bad.append("needle before the title at first wake")}

        // Whatever happens while it is asleep is gone.
        rig.say(4095)
        rig.field.feet+=5
        rig.listen(0.1)
        rig.field.pour=0;rig.field.rock=0;rig.field.hum=0;rig.field.level=1
        rig.clear();rig.listen(0.5)
        if rig.peak>0.0005 {bad.append("something from while it was asleep came out afterwards")}
        return bad
    }

    // Each thing on its own, a couple of metres off.
    private static func events(_ rate:Float)->[String] {
        var bad=[String]()
        for (bit,name,_) in things {
            let rig=Rig(rate)
            rig.say(bit);rig.listen(6.2)
            if let fault=rig.fault() {bad.append(name+": "+fault)}
            if rig.peak<0.01 {bad.append(name+": nothing to hear")}
            rig.listen(0.6);rig.clear();rig.listen(0.2)
            if rig.peak>0.0005 {bad.append(name+": it never finishes")}
        }
        return bad
    }

    // As far apart as they are on the horn, which is as close as it lets you.
    private static func pips(_ rate:Float)->[String] {
        var bad=[String]()
        for (bit,name) in [(4,"the camera"),(2048,"the bus")] {
            let rig=Rig(rate)
            rig.say(bit);rig.listen(1.5)
            let when=rig.starts(0.02,0.2)
            if when.count != 2 {
                bad.append("\(name) gives \(when.count) pips")
                continue
            }
            let gap:Float=when[1]-when[0]
            if abs(gap-PilotSound.gap)>0.012 {bad.append("\(name) leaves \(gap) s between pips")}
        }
        return bad
    }

    // The flash fills up, and when the whistle gets to the top, off it goes. The
    // one after that doesn't get there.
    private static func whistle(_ rate:Float)->[String] {
        var bad=[String]()
        let rig=Rig(rate)
        rig.say(8);rig.listen(1.6)
        // Any sooner and the thump is still in the way.
        let low=rig.pitch(0.35,0.45),half=rig.pitch(0.75,0.85),high=rig.pitch(1.5,1.59)
        if low<500 || half<1.2*low || high<1.05*half {
            bad.append("the whistle should climb: \(low), \(half), \(high) Hz")
        }
        if abs(high/3573-1)>0.02 {bad.append("the flash goes off at \(high) Hz")}
        rig.clear();rig.say(8);rig.listen(1.7)
        let best=rig.pitch(0.75,0.85)
        if best<1000 || best>2600 {bad.append("the second whistle gets to \(best) Hz")}
        rig.listen(0.8);rig.clear();rig.listen(0.2)
        if rig.peak>0.0005 {bad.append("the second whistle never gives up")}
        return bad
    }

    // Tock, tock, and then she pours. On the beat, or not much after it, with the
    // game's clock and then with its own.
    private static func tocks(_ rate:Float)->[String] {
        var bad=[String]()
        let wanted:[Float]=[0,1,4,5,8,9,12,13]
        let clocks:[Double]=[0,-1]
        for clock in clocks {
            let what=clock<0 ? "by its own clock, ":"by the tune, "
            let rig=Rig(rate)
            rig.clock=clock
            rig.field.rock=1
            rig.listen(8.4)
            let when=rig.starts(0.015,0.2)
            if when.count==wanted.count {
                for (n,beat) in wanted.enumerated() {
                    let late:Float=when[n]-beat/PilotSound.tempo
                    if late<0 || late>0.03 {bad.append(what+"tock \(n) is \(late) s late")}
                }
            } else {
                bad.append(what+"there are \(when.count) tocks in four bars")
            }
            // Somebody has got hold of it.
            rig.field.rock=0
            rig.listen(0.5);rig.clear();rig.listen(3)
            if rig.peak>0.0005 {bad.append(what+"it rocks with somebody holding it")}
        }
        return bad
    }

    // What the picture gets. Over on the beat, and pouring in between.
    private static func picture(_ rate:Float)->[String] {
        var bad=[String](),lean=[Float](),tip=[Float]()
        let rig=Rig(rate)
        rig.clock=0
        rig.field.rock=1;rig.field.pour=1
        rig.listen(2.2)
        for _ in 0..<220 {
            rig.listen(0.01)
            lean.append(rig.pilot.lean);tip.append(rig.pilot.tip)
        }
        for (name,line) in [("lean",lean),("tip",tip)] {
            let low:Float=line.min() ?? 0,high:Float=line.max() ?? 0
            if low<0 || low>0.05 || high<0.9 || high>1 {
                bad.append("\(name) goes from \(low) to \(high)")
            }
        }
        return bad
    }

    // She hums what is written, a shade flat, and stops for anybody talking.
    private static func humming(_ rate:Float)->[String] {
        var bad=[String]()
        let rig=Rig(rate)
        rig.clock=0
        rig.field.hum=1;rig.field.her=V2(0,1)
        rig.listen(17.4)
        // Only the long ones. The rest are gone before you can get hold of them.
        for k in [2,10,18,22,24,28] {
            let at:Float=Float(k)/PilotSound.tempo
            let cents:Float=out(rig.pitch(at+0.4,at+0.95),PilotSound.note(k))
            if cents < -40 || cents>25 {bad.append("beat \(k) of her humming is \(cents) cents out")}
        }
        rig.field.talk=1
        rig.listen(0.5);rig.clear();rig.listen(2)
        if rig.peak>0.0005 {bad.append("she hums while somebody is talking")}
        rig.field.talk=0
        rig.clear();rig.listen(4)
        if rig.peak<0.01 {bad.append("she never starts again")}
        return bad
    }

    // With the title up, yours comes through whole, and mine gets to the good bit,
    // which is the top C, whichever half yours was in.
    private static func title(_ rate:Float)->[String] {
        var bad=[String]()
        let halves:[Double]=[0,16]
        for from in halves {
            let rig=Rig(rate)
            rig.clock=from
            rig.field.title=1
            rig.listen(3)
            let at:Float=2/PilotSound.tempo
            let cents:Float=out(rig.pitch(at+0.4,at+0.9),2*PilotSound.note(18))
            if abs(cents)>25 {bad.append("from beat \(Int(from)) the good bit is \(cents) cents out")}
        }

        let rig=Rig(rate)
        rig.field.title=1;rig.field.lead=0
        rig.tone=100;rig.size=0.3
        rig.listen(0.5);rig.clear();rig.listen(1)
        if abs(rig.loud-0.2121)>0.005 {
            bad.append("the title should have all of your tune, and it has \(rig.loud) of 0.2121")
        }
        // And without it there is only the little radio, which has no bottom.
        rig.field.title=0;rig.field.radio=V2(0,2)
        rig.listen(0.5);rig.clear();rig.listen(1)
        if rig.loud>0.06 {bad.append("too much bass for a radio that size: \(rig.loud)")}
        rig.tone=1000
        rig.listen(0.1);rig.clear();rig.listen(1)
        if rig.loud<0.05 {bad.append("you can't hear the radio: \(rig.loud)")}
        return bad
    }

    // Between records the tune goes, and there is a tick every time it gets round
    // to the end again. Shut in the bus you still get some of it.
    private static func records(_ rate:Float)->[String] {
        var bad=[String]()
        let rig=Rig(rate)
        rig.field.radio=V2(0,2)
        rig.tone=1000;rig.size=0.2
        rig.listen(0.5);rig.clear();rig.listen(1)
        let on=rig.loud
        rig.field.record=0
        rig.listen(2);rig.clear();rig.listen(5.4)
        if rig.loud>0.05*on {bad.append("the tune is still there between records: \(rig.loud)")}
        let ticks=rig.starts(0.005,0.5).count
        if ticks<2 || ticks>4 {bad.append("\(ticks) ticks in 5.4 s, and there should be three")}
        rig.field.record=1
        rig.listen(1);rig.clear();rig.listen(1)
        if rig.loud<0.9*on {bad.append("the tune never comes back: \(rig.loud) after \(on)")}
        rig.field.aboard=1
        rig.listen(0.5);rig.clear();rig.listen(1)
        if rig.loud>0.6*on || rig.loud<0.05*on {
            bad.append("shut in the bus, the radio goes from \(on) to \(rig.loud)")
        }
        return bad
    }

    // Which ear, how far off, and whether you are in the car.
    private static func places(_ rate:Float)->[String] {
        var bad=[String]()
        let one=Rig(rate),other=Rig(rate)
        other.field.across=V2(-1,0)
        for rig in [one,other] {
            rig.field.bus=V2(3,3)
            rig.say(2048);rig.listen(1)
        }
        if one.power.y<2*one.power.x {bad.append("something on your right isn't")}
        if other.power.x<2*other.power.y {bad.append("turning round makes no difference")}

        let near=Rig(rate),far=Rig(rate),inside=Rig(rate),gone=Rig(rate)
        far.field.car=V2(0,50);far.field.ladder=V2(0,50)
        inside.field.cabin=1
        gone.field.car=V2(0,40)
        for rig in [near,far,inside,gone] {
            rig.field.pour=1
            rig.listen(1);rig.clear();rig.listen(3)
        }
        if near.loud<0.004 {bad.append("it isn't raining")}
        if far.loud>0.3*near.loud {bad.append("it is raining all the way up the road")}
        if inside.loud<0.004 {bad.append("there is no rain on the roof")}
        if inside.edge>0.3*near.edge {bad.append("it is no duller in the car")}
        if gone.loud<0.002 {bad.append("she has stopped raining because the car has gone")}
        return bad
    }

    // The ladder drips, and it knows the tune. Then it runs dry.
    private static func drips(_ rate:Float)->[String] {
        var bad=[String]()
        let rig=Rig(rate)
        rig.field.pour=1
        rig.listen(3)
        rig.field.pour=0
        rig.listen(1.5);rig.clear();rig.listen(9)
        let when=rig.starts(0.008,0.2),beats=[0,1,2,4,5,6]
        if when.count<beats.count {
            bad.append("only \(when.count) drips in nine seconds")
        } else {
            for (n,beat) in beats.enumerated() {
                // A drip starts flat and goes up as it goes.
                let hz:Float=rig.pitch(when[n]+0.003,when[n]+0.023)
                let cents:Float=out(hz,4*PilotSound.note(beat))
                if cents < -130 || cents>40 {bad.append("drip \(n) is \(cents) cents out")}
            }
            let gap:Float=when[1]-when[0]
            if abs(gap-PilotSound.gap)>0.05 {bad.append("the first two drips are \(gap) s apart")}
        }
        rig.taping=false
        rig.listen(275)
        rig.clear();rig.listen(10)
        if rig.peak>0.0005 {bad.append("it is still dripping five minutes later")}
        return bad
    }

    // Round and round, a moment to think about it, and down.
    private static func lady(_ rate:Float)->[String] {
        var bad=[String]()
        let rig=Rig(rate)
        rig.say(2);rig.listen(3.4)
        let down=PilotSound.landed
        let going=rig.between(0.3,1.7),waiting=rig.between(down-0.12,down-0.01)
        let landing=rig.between(down,down+0.1)
        if waiting>0.25*going {bad.append("the lady doesn't wait before she goes over")}
        if landing<2*going {bad.append("the lady lands like a feather")}
        return bad
    }

    // Two strokes and a pat, on the side that was flat.
    private static func comb(_ rate:Float)->[String] {
        var bad=[String]()
        let rig=Rig(rate)
        rig.say(512);rig.listen(2.6)
        if rig.power.x<1.4*rig.power.y {bad.append("she combs the wrong side")}
        let gap:Float=max(rig.between(0.97,1.08),rig.between(2.07,2.18))
        let parts:[Float]=[rig.between(0.1,0.7),rig.between(1.2,1.8),rig.between(2.2,2.3)]
        for (n,part) in parts.enumerated() where part<4*gap {
            bad.append("part \(n) of the comb is lost: \(part) with \(gap) in between")
        }
        return bad
    }

    // One footfall each, and never more than three waiting.
    private static func feet(_ rate:Float)->[String] {
        var bad=[String](),ends=[Float]()
        for many in [1,40] {
            let rig=Rig(rate)
            rig.listen(0.01);rig.clear()
            rig.field.feet+=many
            rig.listen(1)
            ends.append(Float(rig.end)/rate)
            if let fault=rig.fault() {bad.append("\(many) steps: "+fault)}
            if rig.peak<0.01 {bad.append("\(many) steps: nothing to hear")}
        }
        // The other two are a tenth of a second apart.
        let extra:Float=ends[1]-ends[0]
        if extra<0.13 || extra>0.28 {bad.append("forty steps take \(extra) s longer than one")}
        return bad
    }

    // How long you wait for the ones that start with something. The others swell
    // up out of nothing, so they have no edge to measure.
    private static func prompt(_ rate:Float)->[String] {
        var bad=[String]()
        let quick:[Int]=[1,2,4,8,32,64,128,256,2048]
        for (bit,name,_) in things where quick.contains(bit) {
            var worst=0
            for i in 0..<8 {
                let rig=Rig(rate)
                rig.listen(0.05+0.00071*Float(i))
                rig.clear()
                rig.say(bit);rig.listen(0.1)
                worst=max(worst,rig.start==0 ? 99999:rig.start)
            }
            let late:Float=Float(worst)/rate
            if late>0.003 {bad.append("\(name): \(1000*late) ms late")}
        }
        return bad
    }

    // The same thing twice is the same, whatever size the buffers are and whatever
    // comes in as noise and mid.
    private static func exact(_ rate:Float)->[String] {
        var same=true
        let a=Rig(rate),b=Rig(rate)
        for (n,bits) in [1,2,4,8,16,8,32,64,128,256,512,1024,2048,0].enumerated() {
            for rig in [a,b] {
                rig.field.pour=n%3==0 ? 1:0
                rig.field.rock=n%4<2 ? 1:0
                rig.field.cabin=n%5==0 ? 1:0
                rig.field.title=n>10 ? 1:0
                rig.field.hum=1;rig.field.feet=n;rig.field.radio=V2(1,2)
                rig.say(bits)
            }
            for i in 0..<Int(0.21*rate) {
                if i%512==0 {a.pilot.set(a.field)}
                if i%37==0 {b.pilot.set(b.field)}
                let x:Float=0.2*sin(0.03*Float(i))
                let there=V2(x,0.5*x)
                let one=a.pilot.sample(a.dt,0,0,there,-1)
                let two=b.pilot.sample(b.dt,0.7,-0.7,there,-1)
                if one != two {same=false}
            }
        }
        return same ? []:["the same thing twice is not the same"]
    }

    // Rubbish in every part of the field, for the tune, and for a sample rate.
    // Steps don't count here, because the rate keeps changing.
    private static func nonsense(_ rate:Float)->[String] {
        var bad=[String]()
        let rig=Rig(rate)
        rig.taping=false
        let rubbish:[Float]=[.nan,.infinity,-.infinity,1e30,-1e30,0]
        let numbers:[Int]=[.max,.min,-1]
        for x in rubbish {
            for n in numbers {
                let awake=n<0
                for bits in [1,2,12,48,192,256,512,1024,2048,n] {
                    var field=PilotSound.Field()
                    field.level=awake ? 1:x
                    field.ear=V2(x,x);field.across=V2(x,x);field.cabin=x
                    field.car=V2(x,0);field.lady=V2(0,x);field.ladder=V2(x,x)
                    field.lens=V2(x,1);field.her=V2(1,x);field.bus=V2(-1,x)
                    field.radio=V2(x,x)
                    field.pour=x;field.rock=x;field.hum=x;field.talk=x
                    field.title=x;field.lead=x;field.record=x;field.aboard=x
                    field.feet=n
                    rig.field.id+=1
                    field.id=rig.field.id;field.events=bits
                    rig.pilot.set(field)
                    // When it is asleep it hands back whatever you give it, so
                    // only give it rubbish when it is up.
                    let tune=awake ? V2(x,-x):V2(0,0)
                    for i in 0..<300 {
                        let dt:Float=i<100 ? x:rig.dt
                        rig.hear(rig.pilot.sample(dt,x,x,tune,x))
                    }
                }
            }
        }
        if rig.broken {bad.append("rubbish in, rubbish out")}
        if rig.peak>5 {bad.append("rubbish in, and a peak of \(rig.peak)")}

        // And then it has to get over it.
        rig.listen(1.5);rig.clear()
        rig.say(8);rig.listen(0.5)
        if let fault=rig.fault() {bad.append("after the rubbish, "+fault)}
        if rig.peak<0.05 {bad.append("it doesn't work after the rubbish")}
        return bad
    }

    // People who press things until something happens.
    private static func mashing(_ rate:Float)->[String] {
        var bad=[String]()
        for (bit,name,_) in things {
            let rig=Rig(rate)
            rig.taping=false
            for i in 0..<40 {rig.say(bit);rig.listen(i%3==0 ? 0.11:0.04)}
            if let fault=rig.fault() {bad.append("mashing \(name): "+fault)}
            rig.listen(7);rig.clear();rig.listen(0.2)
            if rig.peak>0.0005 {bad.append("mashing \(name): it never gets over it")}
        }
        return bad
    }

    // About half a minute of everything in no particular order.
    private static func storm(_ rate:Float)->[String] {
        var bad=[String](),seed:UInt32=20261222,wild=false
        func luck()->Float {
            seed^=seed<<13;seed^=seed>>17;seed^=seed<<5
            return Float(seed>>8)*5.9604645e-8
        }
        func spot()->V2 {
            let x=luck(),y=luck()
            return V2(16*x-8,16*y-8)
        }
        func maybe(_ often:Float)->Float {luck()<often ? 1:0}
        let rig=Rig(rate)
        rig.taping=false
        for _ in 0..<500 {
            let turn:Float=6.28*luck()
            rig.field.ear=spot();rig.field.across=V2(cos(turn),sin(turn))
            if luck()<0.5 {rig.field.car=spot();rig.field.lady=spot()}
            if luck()<0.5 {rig.field.ladder=spot();rig.field.lens=spot()}
            if luck()<0.5 {rig.field.her=spot();rig.field.radio=spot();rig.field.bus=spot()}
            rig.field.pour=maybe(0.5);rig.field.rock=maybe(0.6);rig.field.hum=maybe(0.6)
            rig.field.title=maybe(0.3);rig.field.record=maybe(0.8)
            rig.field.cabin=maybe(0.3);rig.field.aboard=maybe(0.2);rig.field.talk=luck()
            if luck()<0.2 {rig.field.level=maybe(0.7)}
            if luck()<0.5 {rig.field.feet+=1}
            let which=Int(luck()*11.99)
            rig.say(luck()<0.1 ? 4095:(1<<which))
            rig.listen(0.2*luck()*luck())
            let lean=rig.pilot.lean,tip=rig.pilot.tip
            if min(lean,tip)<0 || max(lean,tip)>1 {wild=true}
        }
        // That is mine, which stops at 0.42, and then the radio.
        if let fault=rig.fault(0.8) {bad.append("a storm: "+fault)}
        if wild {bad.append("a storm: the picture gets a number that it can't use")}
        rig.field.level=0
        rig.listen(1.5)
        if !straight(rig) {bad.append("a storm: it never blows over")}
        return bad
    }

    // The whole opening in order.
    private static func minute(_ rate:Float)->[String] {
        var bad=[String]()
        let after=opening(rate) {name,rig in
            if let fault=rig.fault(0.75) {bad.append(name+": "+fault)}
            if rig.peak<0.003 {bad.append(name+": nothing to hear")}
        }
        if !straight(after) {bad.append("it is still going after the bus has gone")}
        return bad
    }

    // MARK: The opening

    // The story's places and the story's times, with nobody hanging about. The
    // tune is a 440 at 0.06, which is about as loud as one of yours.
    private static func opening(_ rate:Float,_ cut:@escaping (String,Rig)->Void)->Rig {
        let rig=Rig(rate)
        rig.taping=false
        rig.field=PilotSound.Field()
        rig.field.level=1
        rig.clock=0
        rig.tone=440;rig.size=0.085
        func roll(_ name:String,_ seconds:Float) {
            rig.listen(seconds)
            cut(name,rig)
            rig.clear()
        }
        let lens=V2(-8.3,22.6),south=V2(-0.956,-0.292),bus=V2(-2,43)
        rig.field.pour=1;rig.field.rock=1
        roll("a back",3)
        rig.field.ear=V2(-5.4,15.6);rig.field.cabin=1
        roll("a face",2.4)
        rig.field.ear=V2(-5.6,12.9);rig.field.cabin=0;rig.field.hum=1
        roll("a hand",2.4)
        rig.field.ear=V2(-7.9,5.4);rig.field.across=V2(1,0);rig.field.title=1
        roll("the title",1.2)

        // Jo gets up, and the camera goes under the board and round behind them.
        rig.say(1)
        roll("boots",0.45)
        rig.say(2)
        for n in 0..<12 {
            let part:Float=Float(n+1)/12
            rig.field.title=1-part
            rig.field.ear=V2(-7.9+0.4*part,5.4+12.4*part)
            if n>5 {rig.field.across=south}
            rig.listen(0.1)
        }
        roll("the lady",3)
        rig.field.talk=1;rig.field.hum=0
        roll("talking",8)
        rig.field.talk=0;rig.field.rock=0
        roll("holding the ladder",10.55)
        rig.say(4);roll("two pips",1.8)
        rig.say(24);roll("the first flash",1.6)
        rig.say(8);rig.field.pour=0
        roll("the second",0.4)
        rig.field.rock=1
        rig.say(32);roll("down she comes",3)
        rig.field.rock=0
        rig.field.her=lens
        roll("off to the camera",7)
        rig.say(64);roll("two prints",3)
        rig.say(128);roll("a sum",8)

        // The quiet.
        rig.field.record=0
        rig.field.her=V2(-7.4,16.2);rig.field.lady=V2(-7.2,15.9)
        rig.say(256);roll("the quiet",6.4)
        rig.say(512);roll("the comb",3)

        // Radio off the ladder, lady under one arm, and up the road.
        rig.field.record=1
        rig.field.her=V2(-7.1,9);rig.field.radio=V2(-7.1,9)
        roll("radio off the ladder",2)
        rig.say(1024);roll("the board",2)
        for n in 0..<36 {
            let part:Float=Float(n)/35
            let now=V2(-7.1+5.1*part,9+34*part)
            rig.field.her=now;rig.field.radio=now
            rig.field.feet+=1
            rig.listen(0.34)
        }
        roll("up the road",0.5)
        rig.field.aboard=1
        roll("two fares",3)
        rig.say(2048)
        rig.field.ear=V2(-4,30)
        roll("the bus",1.2)
        for n in 0..<30 {
            let there=bus+V2(0,0.12*Float(n*n))
            rig.field.bus=there;rig.field.her=there;rig.field.radio=there
            rig.listen(0.1)
        }
        // The tune has gone up the road. Stop it before you send level 0.
        rig.size=0
        rig.field.ear=V2(-5,14)
        roll("a ladder, dripping",12)
        rig.field.level=0
        rig.listen(1.5)
        return rig
    }

    // MARK: All of them together

    // After the events, for the table.
    private static let others:[String]=[
        "rain, outside","rain, in the car","rain, in the can","tock, tock","drips",
        "humming","the lead","footsteps"]

    // Several goes at one thing.
    private static func goes(_ which:Int,_ rate:Float)->Rig {
        let rig=Rig(rate)
        rig.taping=false
        if which<things.count {
            let (bit,_,long)=things[which]
            for _ in 0..<6 {rig.say(bit);rig.listen(long)}
            return rig
        }
        rig.clock=0
        switch which-things.count {
        case 0:
            rig.field.pour=1
        case 1:
            rig.field.pour=1;rig.field.cabin=1
        case 2:
            rig.field.pour=1;rig.field.ladder=V2(0,0.6)
        case 3:
            rig.field.rock=1
        case 4:
            rig.field.pour=1;rig.listen(3)
            rig.field.pour=0;rig.listen(1.5)
        case 5:
            rig.field.hum=1
        case 6:
            rig.field.title=1
        default:
            for _ in 0..<30 {rig.field.feet+=1;rig.listen(0.35)}
            return rig
        }
        rig.clear();rig.listen(17.3)
        return rig
    }
    private static func label(_ which:Int)->String {
        which<things.count ? things[which].1:others[which-things.count]
    }

    // It should be as loud at one rate as it is at the others. Nothing is ever the
    // same twice, so it gets 4 dB to play with.
    private static func matching()->[String] {
        var bad=[String]()
        for which in 0..<things.count+others.count {
            var most:Float=0,least:Float=9
            for rate in rates {
                let loud=goes(which,rate).loud
                most=max(most,loud);least=min(least,loud)
            }
            if most>1.6*least {
                bad.append(label(which)+" is \(least) at one rate and \(most) at another")
            }
        }
        return bad
    }

    /// How loud everything came out. The first lot is two metres off with the
    /// gaps left in. The second lot is the opening, where the story puts it.
    static func levels()->[String] {
        var lines=["two metres off          rate     peak      rms     step"]
        for which in 0..<things.count+others.count {
            for rate in rates {lines.append(row(label(which),goes(which,rate)))}
        }
        lines.append("")
        lines.append("the opening             rate     peak      rms     step")
        let _ = opening(48000) {name,rig in lines.append(row(name,rig))}
        return lines
    }
    private static func row(_ name:String,_ rig:Rig)->String {
        let what=name.padding(toLength:22,withPad:" ",startingAt:0)
        return what+String(format:"%6ld %8.4f %8.4f %8.4f",
                           Int(rig.rate),Double(rig.peak),Double(rig.loud),Double(rig.step))
    }

    // MARK: The clock

    private static let loads:[String]=[
        "asleep","left alone","rain and the ladder","the same, in the car",
        "the title, humming","the lot"]
    private static func load(_ which:Int,_ n:Int,_ field:inout PilotSound.Field) {
        field.level=which==0 ? 0:1
        switch which {
        case 2:
            field.pour=1;field.rock=1
        case 3:
            field.pour=1;field.rock=1;field.cabin=1;field.ear=field.car
        case 4:
            field.title=1;field.hum=1
        case 5:
            field.pour=1;field.rock=1;field.hum=1;field.cabin=0.5
            if n%50==0 {field.events=4095;field.id+=1}
            if n%20==0 {field.feet+=1}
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
                var pilot=PilotSound(),field=PilotSound.Field()
                var total=V2(0,0),worst:Double=0
                let dt:Float=1/rate,buffers=Int(rate*10)/512
                let clock=ProcessInfo.processInfo
                let start=clock.systemUptime
                for n in 0..<buffers {
                    let before=clock.systemUptime
                    load(which,n,&field)
                    pilot.set(field)
                    for i in 0..<512 {
                        let x:Float=0.001*Float(i&63)
                        total+=pilot.sample(dt,0.1,0.1,V2(x,-x),-1)
                    }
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

#if PILOT_MAIN
@main struct PilotMain {
    static func main() {
        let bad=PilotChecks.all()
        for line in bad {print("WRONG: "+line)}
        print(bad.isEmpty ? "nothing wrong":"\(bad.count) wrong")
        print("")
        for line in PilotChecks.levels() {print(line)}
        print("")
        for line in PilotChecks.speed() {print(line)}
        exit(bad.isEmpty ? 0:1)
    }
}
#endif
