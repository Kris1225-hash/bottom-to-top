import Foundation
import simd

extension Assemblies {
    static func backChannel()throws {
        func check(_ okay:Bool,_ name:String)throws {
            if !okay {throw GameError.message("Back channel • "+name)}
        }
        func play(_ seconds:Float,_ rate:Float=48_000,_ field:(Float)->SquelchField)->[V2] {
            var set=BackChannel(),f=SquelchField(),sound=[V2]()
            for i in 0..<Int(seconds*rate) {
                if i%Int(rate/60)==0 {f=field(Float(i)/rate)}
                sound.append(set.sample(1/rate,f))
            }
            return sound
        }
        // One call, half a second in.
        func call(_ unit:Int,_ length:Float,_ rate:Float=48_000)->[V2] {
            play(length+2,rate){(t:Float) in
                SquelchField(tuned:true,serial:t<0.5 ? 0:1,unit:unit,active:t>=0.5 && t<0.5+length)
            }
        }
        func part(_ s:[V2],_ from:Float,_ to:Float,_ rate:Float=48_000)->ArraySlice<V2> {
            s[Int(from*rate)..<min(s.count,Int(to*rate))]
        }
        func peak(_ s:ArraySlice<V2>)->Float {s.reduce(Float(0)){max($0,abs($1).max())}}
        func level(_ s:ArraySlice<V2>)->Float {
            sqrt(s.reduce(Float(0)){$0+length_squared($1)}/Float(2*s.count))
        }
        func jump(_ s:[V2])->Float {
            zip(s,s.dropFirst()).reduce(Float(0)){max($0,abs($1.1-$1.0).max())}
        }

        for rate:Float in [44_100,48_000] {
            // Thistle's clicks are Squelch's own, to the sample.
            var squelch=Squelch(),back=BackChannel(),worst:Float=0
            for _ in 0..<Int(0.69*rate) {
                let a=squelch.sample(1/rate,SquelchField(tuned:true,serial:1,unit:3,active:true))
                let b=back.sample(1/rate,SquelchField(tuned:true,serial:1,unit:5,active:true))
                worst=max(worst,abs(a-b).max())
            }
            try check(worst<0.000001,"clicks differ from unit 3 by \(worst)")

            for unit in 0..<4 {
                try check(peak(call(unit,2.5,rate)[...])==0,"unit \(unit) belongs to Squelch")
            }
            // Unit, caption, and when it must be silent again.
            for (unit,length,end) in [(4,2.5,3.1),(5,2.5,2.7),(6,3.7,3.7)] as [(Int,Float,Float)] {
                let s=call(unit,length,rate),body=part(s,0.5,0.5+end,rate)
                print("Back channel • \(Int(rate)) Hz • unit \(unit) • peak \(peak(body)) • step \(jump(s)) • RMS \(level(body))")
                try check(peak(part(s,0,0.499,rate))==0 && peak(part(s,0.5+end,9,rate))==0,"silence round unit \(unit)")
                try check(peak(body)>0.02 && peak(body)<0.1,"level of unit \(unit)")
                try check(jump(s)<(unit==6 ? 0.01:0.07),"click in unit \(unit)")
            }
        }

        // Kite, for a caption of any length.
        let brief=call(4,0.1),long=call(4,20)
        try check(zip(part(brief,0.5,0.99),part(long,0.5,0.99)).allSatisfy{$0==$1},"Kite's sign cut short")
        try check(peak(part(brief,1.6,9))==0 && peak(part(long,21.1,99))==0,"Kite's ending")
        for k in 0..<38 {
            let from=1.3+Float(k)*0.5,sky=level(part(long,from,from+0.5))
            try check(sky>0.0008 && sky<0.009,"Kite's sky at \(from) is \(sky)")
        }

        // Thistle: two clicks, nothing, then something faint.
        let story=call(5,2.5),clicks=peak(part(story,0.5,1.0)),cry=part(story,1.55,2.05)
        try check(peak(part(story,1.1,1.19))<0.0005,"the pause")
        try check(level(cry)>0.002 && peak(cry)<0.04 && peak(cry)<clicks,"the cry")

        // The hum: E, C sharp, E, C sharp, and softer the second time.
        let hum=call(6,3.7)
        func note(_ from:Float,_ to:Float,_ hz:Float)->Float {
            var sum=V2.zero
            for i in Int(from*48_000)..<Int(to*48_000) {
                let t=Float(i)/48_000*hz,a=(t-floor(t))*tau
                sum+=V2(cos(a),sin(a))*(hum[i].x+hum[i].y)
            }
            return length(sum)
        }
        for (from,to,high) in [(0.82,1.17,true),(1.44,1.88,false),(2.67,3.06,true),(3.37,3.8,false)] as [(Float,Float,Bool)] {
            let e=note(from,to,167.5),c=note(from,to,139.95)
            try check(high ? e>4*c:c>4*e,"note at \(from): E \(e), C sharp \(c)")
        }
        let one=level(part(hum,0.7,2.0)),two=level(part(hum,2.5,3.9))
        try check(one>0.006 && one<0.035 && two<one && two>one*0.5,"two goes: \(one), \(two)")
        try check(peak(part(hum,0.5,0.505))<0.002,"the hum starts with a click")

        // Somebody else calls, tuning away, and tuning in halfway.
        for unit in 4...6 {
            let cut=play(3){(t:Float) in
                SquelchField(tuned:true,serial:t<1 ? 1:2,unit:t<1 ? unit:0,active:true)
            }
            let away=play(3){(t:Float) in SquelchField(tuned:t<1,serial:1,unit:unit,active:true)}
            try check(peak(part(cut,1.02,3))==0 && peak(part(away,1.25,3))==0,"stopping unit \(unit)")
            try check(jump(cut)<0.07 && jump(away)<0.07,"click on stopping unit \(unit)")
            let joined=play(4){(t:Float) in SquelchField(tuned:t>1,serial:1,unit:unit,active:true)}
            let after=peak(part(joined,1.2,4))
            try check(peak(part(joined,0,1))==0 && (unit==4 ? after>0.003:after==0),"joining unit \(unit) halfway")
        }
        let next=play(6){(t:Float) in
            SquelchField(tuned:true,serial:t<1 ? 1:2,unit:t<1 ? 4:6,active:true)
        }
        try check(jump(next)<0.07 && peak(part(next,4.8,6))==0,"straight from Kite to the hum")

        for unit in [0,4,5,6] {     // 0 is the cost of doing nothing
            var set=BackChannel(),sum=V2.zero
            let f=SquelchField(tuned:true,serial:1,unit:unit,active:true)
            let begin=ProcessInfo.processInfo.systemUptime
            for _ in 0..<120_000 {sum+=set.sample(1/48_000,f)}
            let end=ProcessInfo.processInfo.systemUptime
            print("Back channel • unit \(unit) • ms per audio second \((end-begin)*400) • \(sum)")
        }
        print("PASS • back channel")
    }
}
