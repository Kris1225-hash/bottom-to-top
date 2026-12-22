import Foundation
import simd

enum PlipTests {
    struct Fault:Error,CustomStringConvertible {
        let description:String
        init(_ why:String) {description="Plip • "+why}
    }
    struct Meter {
        var dsp=Plip()
        var total=SIMD4<Double>.zero,power=SIMD4<Double>.zero
        var peak=SIMD4<Float>.zero,last=SIMD4<Float>.zero
        var jump:Float=0,mid:Float=0
        var seed:UInt32=28390,frames=0
        var dt:Float
        init(_ rate:Int) {dt=1/Float(rate)}
        mutating func play(_ seconds:Float) throws {
            for _ in 0..<Int((seconds/dt).rounded()) {
                seed=seed &* 1664525 &+ 1013904223
                let noise=Float(seed>>9)*(1/4194304)-1
                mid+=(noise-mid)*0.137
                let next=dsp.split(dt,noise,mid)
                guard next.x.isFinite,next.y.isFinite,next.z.isFinite,next.w.isFinite else {
                    throw Fault("non-finite output at sample "+String(frames))
                }
                frames+=1
                let q=SIMD4<Double>(next)
                total+=q;power+=q*q
                jump=max(jump,abs(next-last).max())
                last=next;peak=simd_max(peak,abs(next))
            }
        }
    }
    static func test()throws {
        for rate in [44100,48000,96000] {
            var worst:Float=0,step:Float=0,dc:Double=0,least=Double.infinity
            var asleep=Meter(rate)
            try asleep.play(0.03)
            guard asleep.peak == .zero else {throw Fault("enabled on boot")}
            for bit in [1,2,4,8,16,32,64,128,255] {
                for pan:Float in [-1,1] {
                    var m=Meter(rate),field=Plip.Field()
                    let both=SIMD2<Float>(1,pan)
                    field.level=1;field.force=1;field.concrete=pan>0 ? 1:0
                    field.key=both;field.carA=both;field.carB=both
                    field.door=both;field.bar=both;field.chair=both
                    if bit&128 != 0 {field.ducks=both}
                    field.id=bit;field.events=bit
                    m.dsp.set(field)
                    for _ in 0..<17 {
                        try m.play(1/30);m.dsp.set(field)
                    }
                    let power=m.power.sum()
                    worst=max(worst,m.peak.max())
                    step=max(step,m.jump);least=min(least,power)
                    dc=max(dc,abs(m.total/Double(m.frames)).max())
                    guard power>0.00002 else {throw Fault("silent event "+String(bit))}
                    guard m.peak.lowHalf.max()<=0.24001,m.peak.highHalf.max()<=0.12001 else {
                        throw Fault("channel limit for \(bit) at \(rate), \(m.peak)")
                    }
                    field.level=0;m.dsp.set(field)
                    try m.play(1.01)
                    guard m.last == .zero else {throw Fault("tail in sleep for "+String(bit))}
                }
            }
            print("Pitch • \(rate) Hz • 18 pans and events • minimum energy \(least) • peak \(worst) • greatest step \(step) • largest mean \(dc)")
            guard dc<0.004,step<0.18 else {throw Fault("transient or DC offset")}
        }
        // The old event may appear in 20 consecutive display updates.
        // Replaying the same mix must give a bit-identical attack and tail.
        var held=Meter(48000),once=Meter(48000)
        var field=Plip.Field()
        field.events=7;field.id=1;field.level=1
        field.carA=SIMD2(1,-0.98);field.carB=SIMD2(1,0.98)
        held.dsp.set(field);once.dsp.set(field)
        for _ in 0..<90 {try held.play(1/60);held.dsp.set(field)}
        try once.play(1.5)
        guard held.power==once.power,held.total==once.total else {throw Fault("event repeated")}
        var bad=Meter(48000)
        field.id=2;field.events=255;field.alarm=0
        field.hope = .nan;field.speed = .infinity;field.concrete = .nan
        field.cars.clear=SIMD32(repeating:1)
        field.cars.right=SIMD32(repeating:.infinity)
        field.cars.ahead=SIMD32(repeating:.nan)
        field.move=SIMD2(.infinity,.nan)
        field.lift=SIMD2(-.infinity,.nan)
        field.key=field.lift;field.carA=field.move;field.carB=field.key
        bad.dsp.set(field);try bad.play(0.44)
        print("PASS • inactive, loud, repeated, nonfinite and sleeping sound fields")
    }
}
