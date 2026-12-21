import Foundation
import simd

extension Assemblies {
    static func kite()throws {
        func check(_ okay:Bool,_ name:String)throws {
            if !okay {throw GameError.message("Kite • "+name)}
        }
        struct Reading {var peak=V2.zero,power=V2.zero,step:Float=0,treble:Float=0}
        func listen(_ rotor:inout Rotor,_ f:RotorField,_ seconds:Float,_ rate:Float=48_000)->Reading {
            var r=Reading(),last=rotor.sample(1/rate,f)
            for _ in 1..<Int(seconds*rate) {
                let s=rotor.sample(1/rate,f),jump=s-last
                r.peak=simd_max(r.peak,abs(s));r.power+=s*s
                r.step=max(r.step,abs(jump).max());r.treble+=length_squared(jump)
                last=s
            }
            return r
        }
        func steady(_ f:RotorField)->Reading {
            var rotor=Rotor()
            _=listen(&rotor,f,1)
            return listen(&rotor,f,4)
        }

        for rate:Float in [44_100,48_000] {
            for load:Float in [0,0.4,1] {
                var rotor=Rotor()
                let over=RotorField(gain:1,range:38,load:load)
                let before=listen(&rotor,RotorField(),0.5,rate)
                let start=listen(&rotor,over,0.004,rate)
                let loud=listen(&rotor,over,6,rate)
                _=listen(&rotor,RotorField(),1.6,rate)
                let after=listen(&rotor,RotorField(),0.5,rate)
                print("Kite • \(Int(rate)) Hz • load \(load) • peak \(loud.peak) • step \(loud.step) • RMS \(sqrt(loud.power.sum()/(12*rate)))")
                try check(before.peak.max()==0 && after.peak.max()==0,"silence")
                try check(start.peak.max()<0.01,"start")
                try check(loud.peak.max()>0.09 && loud.peak.max()<0.16,"peak")
                try check(loud.step<0.09,"click")
            }
        }
        let right=steady(RotorField(gain:0.6,pan:1,range:90))
        let left=steady(RotorField(gain:0.6,pan:-1,range:90))
        try check(right.power.y>right.power.x*2 && left.power.x>left.power.y*2,"sides")
        let near=steady(RotorField(gain:0.4,range:40)),far=steady(RotorField(gain:0.4,range:380))
        try check(near.treble/near.power.sum()>2*far.treble/far.power.sum(),"distance")

        // How strongly the sound, or its loudness, repeats at a given rate.
        func beat(_ f:RotorField,_ hz:Float,_ loudness:Bool)->Float {
            var rotor=Rotor(),sum=V2.zero
            _=listen(&rotor,f,1)
            for i in 0..<192_000 {
                let s=rotor.sample(1/48_000,f),t=Float(i)/48_000*hz
                let a=(t-floor(t))*tau
                sum+=V2(cos(a),sin(a))*(loudness ? length_squared(s):s.x+s.y)
            }
            return length(sum)
        }
        for bend:Float in [0.9,1.1] {
            let f=RotorField(gain:0.6,bend:bend,range:90)
            let blades=25*bend*(1-0.012*f.load),tail=144*bend*(1-0.012*f.load)
            let beside=max(beat(f,blades*0.93,true),beat(f,blades*1.07,true))
            try check(beat(f,blades,true)>4*beside,"four main blades")
            // 0.933 falls between two of the main shaft's own overtones.
            try check(beat(f,tail,false)>4*beat(f,tail*0.933,false),"four tail blades")
        }

        var busy=Rotor(),idle=Rotor(),sum=V2.zero
        let begin=ProcessInfo.processInfo.systemUptime
        for _ in 0..<480_000 {sum+=busy.sample(1/48_000,RotorField(gain:1,range:60))}
        let half=ProcessInfo.processInfo.systemUptime
        for _ in 0..<480_000 {sum+=idle.sample(1/48_000,RotorField())}
        let end=ProcessInfo.processInfo.systemUptime
        print("PASS • Kite • ms per audio second: flying \((half-begin)*100), asleep \((end-half)*100) • \(sum)")
    }

    static func scanner()throws {
        func check(_ okay:Bool,_ name:String)throws {
            if !okay {throw GameError.message("Scanner • "+name)}
        }
        func play(_ seconds:Float,_ rate:Float=48_000,_ field:(Float)->SquelchField)->[V2] {
            var set=Squelch(),f=SquelchField(),sound=[V2]()
            for i in 0..<Int(seconds*rate) {
                if i%Int(rate/60)==0 {f=field(Float(i)/rate)}
                sound.append(set.sample(1/rate,f))
            }
            return sound
        }
        func peak(_ s:[V2],_ from:Float,_ to:Float,_ rate:Float=48_000)->Float {
            s[Int(from*rate)..<Int(to*rate)].reduce(Float(0)){max($0,abs($1).max())}
        }
        func jump(_ s:[V2])->Float {
            zip(s,s.dropFirst()).reduce(Float(0)){max($0,abs($1.1-$1.0).max())}
        }
        for rate:Float in [44_100,48_000] {
            for unit in 0..<4 {
                let s=play(5,rate){(t:Float) in
                    SquelchField(tuned:true,serial:t<0.5 ? 0:1,unit:unit,active:t>=0.5 && t<3)
                }
                print("Scanner • \(Int(rate)) Hz • unit \(unit) • peak \(peak(s,0,5,rate)) • step \(jump(s))")
                try check(peak(s,0,0.499,rate)==0 && peak(s,3.7,5,rate)==0,"hiss in a gap")
                try check(peak(s,0.5,0.62,rate)>0.03 && peak(s,0,5,rate)<0.1,"level")
                try check(jump(s)<0.07,"click")
                let under=peak(s,1.4,2.9,rate)
                try check(unit==3 ? under==0:under>0.005,"under the caption")
            }
        }
        let again=play(4){(t:Float) in
            SquelchField(tuned:true,serial:t<1 ? 1:2,unit:t<1 ? 0:1,active:t<3)
        }
        try check(jump(again)<0.07,"new serial during a call")
        let away=play(4){(t:Float) in SquelchField(tuned:t<1,serial:1,unit:2,active:t<3)}
        try check(peak(away,1.25,4)==0,"tuning away")
        let missed=play(4){(t:Float) in SquelchField(tuned:t>2,serial:1,unit:0,active:t<1)}
        try check(peak(missed,0,4)==0,"an old call")
        let joined=play(4){(t:Float) in SquelchField(tuned:t>1,serial:1,unit:0,active:t<3)}
        try check(peak(joined,0,1)==0 && peak(joined,1.2,2.9)>0.005,"joining halfway")
        print("PASS • scanner • four units, gaps, new serials and tuning")
    }

}
