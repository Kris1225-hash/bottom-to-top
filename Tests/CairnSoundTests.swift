import Foundation
import simd

extension Assemblies {
    static func cairnSound() throws {
        struct Meter {
            let rate: Int
            var power=SIMD2<Double>.zero
            var sum=SIMD2<Double>.zero
            var previous=V2.zero
            var peak:Float=0,step:Float=0
            var bass:Float=0,hiss:Float=0
            var bassPower:Double=0,hissPower:Double=0,sides:Double=0
            var samples=0,bad=0

            var rms:Double {(power.sum()/Double(max(1,samples*2))).squareRoot()}
            var dc:Double {abs(sum).max()/Double(max(1,samples))}
            var lowShare:Double {sqrt(bassPower/Double(max(1,samples)))/max(rms,1e-9)}
            var highShare:Double {sqrt(hissPower/Double(max(1,samples)))/max(rms,1e-9)}
            var sideShare:Double {sides/max(1e-9,power.sum()*0.5)}

            mutating func add(_ sample:V2) {
                guard sample.x.isFinite,sample.y.isFinite else {bad+=1;return}
                samples+=1
                let f=SIMD2<Double>(sample)
                power+=f*f;sum+=f
                peak=max(peak,abs(sample).max());step=max(step,abs(sample-previous).max())
                previous=sample
                let mid=(sample.x+sample.y)*0.5
                bass+=(mid-bass)*(tau*155/Float(rate))
                hiss+=(mid-hiss)*(tau*2500/Float(rate))
                bassPower+=Double(bass*bass)
                hissPower+=Double(sq(mid-hiss))
                sides+=Double(sq((sample.x-sample.y)*0.5))
            }
        }

        var failures=[String]()
        func check(_ okay:Bool,_ label:String) {
            if !okay {failures.append(label)}
        }
        let model=Mill.cairnModel,redline:Float=7350
        func field(_ rpm:Float,_ pedal:Float,gear:Int=3,coast:Float=0,hood:Float=0,
                   model:Int=Mill.cairnModel,pan:Float=0)->MillField {
            MillField(model:model,gear:gear,rpm:rpm,limit:redline,throttle:pedal,coast:coast,
                      speed:gear==0 ? 0:rpm/220,gain:1,hood:hood,pan:pan)
        }
        func read(_ rate:Int,_ seconds:Float,_ ranges:[Range<Float>],
                  _ controls:(Float)->MillField)->[Meter] {
            let dt=1/Float(rate),last=Int(seconds*Float(rate))
            var sound=Mill(),target=MillField(),refresh = -1
            var levels=ranges.map{_ in Meter(rate:rate)}
            var prev=V2.zero
            for i in 0..<last {
                let clock=i*60/rate,t=Float(i)*dt
                if clock != refresh {target=controls(t);refresh=clock}
                let now=sound.sample(dt,target)
                for j in levels.indices where ranges[j].contains(t) {
                    // Keep the actual adjacent sample when jumping between windows.
                    levels[j].previous=prev
                    levels[j].add(now)
                }
                prev=now
            }
            return levels
        }
        func clean(_ x:Meter,_ label:String) {
            check(x.bad==0 && x.peak<0.186 && x.samples>0,label+" escaped finite full scale")
            if x.samples>x.rate {
                check(x.dc<0.00045,label+" DC \(x.dc)")
            }
        }
        var pullByRate=[Double]()
        for rate in [44_100,48_000,96_000] {
            func steady(_ f:MillField)->Meter {read(rate,2.8,[1.2..<2.8]){_ in f}[0]}
            let dead=steady(MillField())
            let idle=steady(field(780,0,gear:0,hood:0.5))
            let rear=steady(field(5580,1)),front=steady(field(5580,1,hood:1))
            let vesper=steady(field(5580,1,model:1))
            let coast=steady(field(5580,0,coast:1))
            let reverse=steady(field(2900,0.3,gear:-1))
            let high=steady(field(redline,1,hood:0.8))
            let lhs=steady(field(4900,0.69,pan:-1)),rhs=steady(field(4900,0.69,pan:1))
            for (name,m) in [("off",dead),("idle",idle),("rear",rear),("front",front),
                             ("coast",coast),("reverse",reverse),("redline",high),("left",lhs),("right",rhs)] {
                clean(m,"\(rate) \(name)")
            }
            check(dead.peak==0,"\(rate) stationary mute is digital silence")
            check((0.010...0.018).contains(idle.rms),"\(rate) idle gain \(idle.rms)")
            check((0.024...0.042).contains(rear.rms) && rear.rms>coast.rms*1.35,
                  "\(rate) load contrast \(rear.rms) vs \(coast.rms)")
            check((0.009...0.036).contains(reverse.rms),"\(rate) reverse is lost or too loud \(reverse.rms)")
            check(front.highShare>rear.highShare*1.5 && abs(front.rms-rear.rms)<0.004,
                  "\(rate) lost front air/rear throat contrast without changing loudness")
            check(rear.lowShare>vesper.lowShare+0.13 && rear.highShare<vesper.highShare*0.80,
                  "\(rate) Cairn rear timbre collapses towards the Vesper")
            check(lhs.power.x>lhs.power.y*1.65 && rhs.power.y>rhs.power.x*1.65,
                  "\(rate) camera balance \(lhs.power) / \(rhs.power)")
            check((0.015...0.36).contains(rear.sideShare),"\(rate) rear stereo/mono compatibility")
            pullByRate.append(rear.rms)

            let shift=read(rate,5,[1.2..<1.95,2.047..<2.107,2.7..<3.2,3.2..<3.55,4.2..<4.9]) { t in
                if t<2 {return field(7180,0.97,gear:2)}
                if t<3.2 {return field(4710,0.97,gear:3)}
                if t<3.55 {return field(4700,0,gear:3,coast:0.92)}
                return field(5690,0.71,gear:2)
            }
            for s in shift {clean(s,"\(rate) gears")}
            check(shift[1].rms<shift[0].rms*0.88 && shift[2].rms>shift[0].rms*0.8,
                  "\(rate) cut and pickup \(shift.map(\.rms))")
            check(shift[4].rms>shift[3].rms*1.16,"\(rate) power returns after a downshift")

            func lift(_ drag:Float)->[Meter] {
                read(rate,4.6,[2.55..<2.9,3.04..<3.31,3.85..<4.6]){t in
                    t<3 ? field(5700,1):field(5400,0,coast:drag)
                }
            }
            let warm=lift(0.9),weak=lift(0.33)
            for v in warm {clean(v,"\(rate) afterfire")}
            check(warm[1].peak>weak[1].peak*1.08 &&
                  warm[2].peak<warm[1].peak*0.86,"\(rate) hot lift crest does not bloom and fade \(warm.map(\.peak)) vs \(weak.map(\.peak))")

            let swapped=read(rate,5,[0.8..<1.2,1.2..<2.0,2.1..<2.6,2.7..<3.52,3.55..<4.3,4.35..<4.99]) { t in
                if t<1.2 {return field(5700,0.90,model:1)}
                if t<2.7 {return field(4500,0.83,hood:0.5)}
                if t<3.55 {return MillField(model:model)}
                return field(780,0,gear:0,hood:0.5)
            }
            for m in swapped {clean(m,"\(rate) switching")}
            check(swapped.map(\.step).max() ?? 0 < 0.12,"\(rate) a switch/restart sample clicks")
            check(swapped[2].rms>0.022 && swapped[5].rms>0.008 &&
                  swapped[3].rms<0.014, "\(rate) replacement and wake")

            print(String(format:"Cairn • %d Hz • idle %.5f, rear %.5f, coast %.5f • peak %.5f • front/rear air %.3f/%.3f • rear bass Cairn/Vesper %.3f/%.3f",
                         rate,idle.rms,rear.rms,coast.rms,max(rear.peak,front.peak,high.peak),
                         front.highShare,rear.highShare,rear.lowShare,vesper.lowShare))
            print(String(format:"Cairn • %d Hz • shift before/gap/after %.5f/%.5f/%.5f • lift crest %.5f, below trigger %.5f, settled %.5f",
                         rate,shift[0].rms,shift[1].rms,shift[2].rms,warm[1].peak,weak[1].peak,warm[2].peak))
        }
        let loud=pullByRate.max() ?? 0,quiet=pullByRate.min() ?? 1
        check(loud<quiet*1.09,"sample-rate level fatigue")
        var near=field(4850,0.7),far=near
        near.placeCairn(V2(3,2),V2(1,0));far.placeCairn(V2(34,7),V2(1,0))
        check(near.gain>0.99 && far.gain<0.24 && near.pan>0.7,"camera gain or signed pan mapping")

        let dt:Float=1/48_000
        // Two different crank orders meet the long silencer's same resonance.
        // Sustained throttle should not let either one dominate the engine.
        for (rpm,hz) in [(Float(1500),Float(150)),(6150,153.75)] {
            var mill=Mill(),tone:Float=0,total:Float=0
            let f=field(rpm,1)
            let n=4_800,coeff=2*cos(tau*hz*dt)
            for slice in 0..<28 {
                var a:Float=0,b:Float=0,energy:Float=0
                for _ in 0..<n {
                    let ears=mill.sample(dt,f)
                    let mid=(ears.x+ears.y)*0.5
                    let next=coeff*a-b+mid
                    b=a;a=next
                    energy+=mid*mid
                }
                if slice>=16 {tone+=(a*a+b*b-coeff*a*b)*2/Float(n);total+=energy}
            }
            let share=tone/max(0.0001,total)
            check(share<0.68,"sustained silencer ridge at \(Int(rpm)) rpm: \(share)")
        }
        let f=field(2910,0.29,hood:0.5)
        let cruise=read(48_000,21,[2.0..<4,17..<21]){_ in f}
        check((0.64...0.87).contains(cruise[1].rms/cruise[0].rms),"steady-car fatigue level \(cruise.map(\.rms))")
        var a=Mill(),b=Mill()
        var peak:Float=0,zero=true,matched=true
        for i in 0..<96_000 {
            let t=Float(i)*dt
            var road=f
            if t>0.35 {road.rpm=5200;road.gear=2;road.throttle=0.94}
            if t>0.7 {road.gain=0;road.throttle=0;road.coast=1}
            let x=a.sample(dt,road),y=b.sample(dt,road)
            matched = matched && x==y
            if t>1.4 {zero = zero && x == .zero}
            if t<0.7 {peak=max(peak,abs(x).max())}
        }
        check(zero && matched && peak>0.03,"warm mute stops exactly and repeats deterministically")
        print(String(format:"Cairn • long steady cabin RMS %.5f → %.5f",cruise[0].rms,cruise[1].rms))
        guard failures.isEmpty else {
            for failure in failures {print("FAIL • Cairn • "+failure)}
            throw GameError.message("Cairn • \(failures.count) audio regressions")
        }
        print("PASS • Cairn • load, shifts, hot overrun, camera, switching, silence and long cruise at three rates")
    }
}
