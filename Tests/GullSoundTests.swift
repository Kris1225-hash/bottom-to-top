import Foundation
import simd

extension Assemblies {
    static func gulls()throws {
        func check(_ okay:Bool,_ name:String)throws {
            if !okay {throw GameError.message("Gulls • "+name)}
        }
        func play(_ seconds:Float,_ rate:Float=48_000,_ mic:(Float)->GullMic)->[V2] {
            var gull=GullCall(),f=GullMic(),sound=[V2]()
            for i in 0..<Int(seconds*rate) {
                if i%Int(rate/60)==0 {f=mic(Float(i)/rate)}
                sound.append(gull.sample(1/rate,f))
            }
            return sound
        }
        // One call, a quarter of a second in.
        func call(_ kind:Int,_ serial:Int,_ pan:Float=0,_ bend:Float=1,_ rate:Float=48_000)->[V2] {
            play(3,rate){(t:Float) in
                GullMic(gain:1,pan:pan,bend:bend,serial:t<0.25 ? 0:serial,kind:kind)
            }
        }
        func part(_ s:[V2],_ from:Float,_ to:Float,_ rate:Float=48_000)->ArraySlice<V2> {
            s[Int(from*rate)..<min(s.count,Int(to*rate))]
        }
        func peak(_ s:ArraySlice<V2>)->Float {s.reduce(Float(0)){max($0,abs($1).max())}}
        func energy(_ s:ArraySlice<V2>)->V2 {s.reduce(V2.zero){$0+$1*$1}}
        func jump(_ s:[V2])->Float {
            zip(s,s.dropFirst()).reduce(Float(0)){max($0,abs($1.1-$1.0).max())}
        }

        // Six birds of each kind, on both sides and in the middle.
        var tops=[Float](repeating:0,count:3)
        for rate:Float in [44_100,48_000] {
            for kind in 0..<3 {
                var top:Float=0,step:Float=0
                for serial in 1...6 {
                    for pan:Float in [-1,0,1] {
                        let s=call(kind,serial,pan,1,rate)
                        top=max(top,peak(s[...]));step=max(step,jump(s))
                        try check(peak(part(s,0,0.249,rate))==0 && peak(part(s,2.6,3,rate))==0,"silence round kind \(kind)")
                    }
                }
                print("Gulls • \(Int(rate)) Hz • kind \(kind) • peak \(top) • step \(step)")
                try check(top>0.02 && top<0.09 && step<0.08,"level of kind \(kind)")
                tops[kind]=top
            }
        }
        try check(tops[1]>tops[0] && tops[0]>tops[2],"order of loudness \(tops)")

        // Three syllables in a laugh, whoever is laughing.
        for rate:Float in [44_100,48_000] {
            for serial in 1...24 {
                let s=call(0,serial,0,1,rate)
                let power=(0..<80).map {(k:Int)->Float in
                    let from=0.25+Float(k)*0.02
                    return energy(part(s,from,from+0.02,rate)).sum()
                }
                let top=power.max() ?? 0
                var count=0,quiet=true
                for p in power {
                    if quiet && p>top*0.25 {count+=1;quiet=false}
                    if p<top*0.15 {quiet=true}
                }
                try check(count==3,"expected three distinct syllables in call \(serial) at \(rate) Hz")
            }
        }

        let left=energy(call(1,3,-1)[...]),right=energy(call(1,3,1)[...])
        try check(left.x>left.y*3 && right.y>right.x*3,"sides")

        // Doppler moves the whole bird, so count how often the wave turns over.
        func turns(_ s:[V2])->Float {
            var n=0
            for i in 1..<s.count where (s[i].x<0) != (s[i-1].x<0) {n+=1}
            return Float(n)
        }
        let bent=turns(call(2,1,0,1.12))/turns(call(2,1,0,0.88))
        try check(abs(bent-1.27)<0.15,"Doppler \(bent)")

        // The same number is the same bird, whatever called before it.
        let queue=play(6){(t:Float) in GullMic(gain:1,serial:t<0.25 ? 0:(t<3.25 ? 5:9),kind:0)}
        try check(zip(part(queue,3.25,5.9),part(call(0,9),0.25,2.9)).allSatisfy{$0==$1},"left over from the last bird")

        // One bird cutting off another, being told to stop, and no gain.
        let swap=play(3){(t:Float) in
            GullMic(gain:1,pan:t<0.5 ? -1:1,serial:t<0.5 ? 1:2,kind:t<0.5 ? 2:1)
        }
        let after=energy(part(swap,0.55,1))
        try check(jump(swap)<0.08 && after.y>after.x*3,"changing birds")
        let stop=play(2){(t:Float) in GullMic(gain:1,serial:t<0.3 ? 4:0,kind:0)}
        try check(peak(part(stop,0.4,2))==0,"stopping")
        let mute=play(2){(t:Float) in GullMic(gain:0,serial:5,kind:1)}
        try check(peak(mute[...])==0,"no gain")

        var busy=GullCall(),idle=GullCall(),sum=V2.zero
        let begin=ProcessInfo.processInfo.systemUptime
        for i in 0..<480_000 {
            sum+=busy.sample(1/48_000,GullMic(gain:1,serial:1+i/48_000,kind:0))
        }
        let half=ProcessInfo.processInfo.systemUptime
        for _ in 0..<480_000 {sum+=idle.sample(1/48_000,GullMic())}
        let end=ProcessInfo.processInfo.systemUptime
        print("PASS • Gulls • ms per audio second: calling \((half-begin)*100), silent \((end-half)*100) • \(sum)")
    }
}
