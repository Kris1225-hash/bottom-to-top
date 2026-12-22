import Foundation
import simd

extension Assemblies {
    // Cylinders, idle and limit, as MotorReading has them.
    private static let motors:[(Float,Float,Float)]=[
        (4,865,6450),(6,865,7580),(4,865,4240),(4,865,7210),(4,865,5310),
        (8,740,5630),(6,865,6620),(6,685,3330),(6,655,2980),(6,780,7350)]

    static func mills()throws {
        func check(_ okay:Bool,_ name:String)throws {
            if !okay {throw GameError.message("Mill • "+name)}
        }
        func play(_ seconds:Float,_ rate:Float=48_000,_ drive:(Float)->MillField)->[V2] {
            var mill=Mill(),f=MillField(),sound=[V2]()
            for i in 0..<Int(seconds*rate) {
                if i%Int(rate/60)==0 {f=drive(Float(i)/rate)}
                sound.append(mill.sample(1/rate,f))
            }
            return sound
        }
        // One engine held somewhere between idle at 0 and its limit at 1.
        func hold(_ model:Int,_ revs:Float,_ throttle:Float,_ coast:Float=0)->MillField {
            let motor=motors[model]
            return MillField(model:model,gear:revs==0 ? 0:3,rpm:mix(motor.1,motor.2,revs),limit:motor.2,
                             throttle:throttle,coast:coast,speed:revs*20,gain:1,hood:0)
        }
        func part(_ s:[V2],_ from:Float,_ to:Float,_ rate:Float=48_000)->ArraySlice<V2> {
            s[Int(from*rate)..<min(s.count,Int(to*rate))]
        }
        func peak(_ s:ArraySlice<V2>)->Float {s.reduce(Float(0)){max($0,abs($1).max())}}
        func energy(_ s:ArraySlice<V2>)->Float {s.reduce(Float(0)){$0+dot($1,$1)}}
        func loud(_ s:ArraySlice<V2>)->Float {(energy(s)/Float(2*s.count)).squareRoot()}
        func jump(_ s:[V2])->Float {
            zip(s,s.dropFirst()).reduce(Float(0)){max($0,abs($1.1-$1.0).max())}
        }

        // Every engine at both rates, idling and pulling.
        for rate:Float in [44_100,48_000] {
            for model in motors.indices {
                let idle=play(3,rate){_ in hold(model,0,0)}
                let pull=play(3,rate){_ in hold(model,0.8,1)}
                let quiet=loud(part(idle,1,3,rate)),full=loud(part(pull,1,3,rate))
                let top=max(peak(idle[...]),peak(pull[...])),step=max(jump(idle),jump(pull))
                print("Mill • \(Int(rate)) Hz • model \(model) • idle \(quiet) • pull \(full) • peak \(top) • step \(step)")
                try check(quiet>0.009 && quiet<0.018,"idle of \(model)")
                try check(full>0.022 && full<0.04,"pull of \(model)")
                try check(top<0.186 && step<0.1,"peak of \(model)")
                let middle=part(pull,1,3,rate).reduce(Float(0)){$0+sq($1.sum())*0.5}
                try check(middle>energy(part(pull,1,3,rate))*0.55,"mono of \(model)")
            }
        }

        // How much of the sound its loudest partial has, out of every half
        // order up to the twelfth. These bands catch a strong whistle at 5310 rpm.
        func lead(_ s:ArraySlice<V2>,_ cycle:Float)->Float {
            let mono=s.map {(v:V2)->Float in v.sum()}
            let total=mono.reduce(Float(0)){$0+$1*$1},size=4800
            var best:Float=0
            for k in 1...24 {
                var power:Float=0
                for start in stride(from:0,to:mono.count-size+1,by:size) {
                    var sum=V2.zero
                    for i in 0..<size {
                        let turn=cycle*Float(k)*Float(i)/48_000
                        let a=(turn-floor(turn))*tau
                        sum+=V2(cos(a),sin(a))*mono[start+i]
                    }
                    power+=dot(sum,sum)*2/Float(size)
                }
                best=max(best,power)
            }
            return best/total
        }
        for model in motors.indices {
            for revs:Float in [0.2,0.3,0.4,0.5,0.6,0.7,0.8,0.9,1] {
                let f=hold(model,revs,1)
                let share=lead(part(play(2){_ in f},1,2),f.rpm/120)
                print("Mill • model \(model) at \(Int(f.rpm)) rpm • loudest partial \(share)")
                try check(share<0.75,"siren in \(model)")
            }
        }

        // Lifting off is duller than pulling.
        func edge(_ s:ArraySlice<V2>)->Float {
            let steps=zip(s,s.dropFirst()).reduce(Float(0)){$0+distance_squared($1.0,$1.1)}
            return steps/energy(s)
        }
        let on=edge(part(play(3){_ in hold(1,0.8,1)},1,3))
        let lifted=edge(part(play(3){_ in hold(1,0.8,0,1)},1,3))
        try check(on>lifted*1.3,"overrun \(on) \(lifted)")

        // An upshift drops out and comes straight back.
        let shift=play(3){(t:Float) in
            var f=hold(1,t<1.5 ? 0.97:0.6,1)
            f.gear=t<1.5 ? 2:3
            return f
        }
        let before=loud(part(shift,1,1.5)),gap=loud(part(shift,1.54,1.6)),after=loud(part(shift,2,3))
        try check(gap<before*0.85 && after>before*0.8,"upshift \(before) \(gap) \(after)")

        // No second of idling is like the one before it.
        let lazy=play(4){_ in hold(5,0,0)}
        let one=part(lazy,2,3),two=part(lazy,3,4)
        let match=zip(one,two).reduce(Float(0)){$0+dot($1.0,$1.1)}
        try check(abs(match)<0.9*(energy(one)*energy(two)).squareRoot(),"repeating itself")

        // Never switched on, switched off, another car, and nonsense.
        try check(peak(play(1){_ in MillField()}[...])==0,"silence")
        let off=play(3){(t:Float) in
            var f=hold(5,0.5,1)
            f.gain=t<1 ? 1:0
            return f
        }
        try check(peak(part(off,0.5,1))>0.03 && peak(part(off,1.7,3))==0,"switching off")
        let swap=play(3){(t:Float) in t<1.5 ? hold(1,0.9,1):hold(8,0,0)}
        try check(jump(swap)<0.1 && loud(part(swap,2,3))<0.02,"changing cars")
        let odd=play(4){(t:Float) in
            MillField(model:t<2 ? 99:-4,gear:12,rpm:t<1 ? 0:90_000,limit:0,throttle:7,
                      coast:-3,speed:-400,gain:4,hood:9)
        }
        try check(odd.allSatisfy {$0.x.isFinite && $0.y.isFinite && abs($0).max()<0.186},"nonsense")

        var busy=Mill(),idle=Mill(),sum=V2.zero
        let field=hold(5,0.8,1)
        let begin=ProcessInfo.processInfo.systemUptime
        for _ in 0..<480_000 {sum+=busy.sample(1/48_000,field)}
        let half=ProcessInfo.processInfo.systemUptime
        for _ in 0..<480_000 {sum+=idle.sample(1/48_000,MillField())}
        let end=ProcessInfo.processInfo.systemUptime
        print("PASS • Mill • ms per audio second: pulling \((half-begin)*100), silent \((end-half)*100) • \(sum)")
    }
}
