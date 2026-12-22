import Foundation
import simd

extension Assemblies {
    static func turntable() throws {
        struct Level {
            var power = SIMD2<Double>.zero
            var sum = SIMD2<Double>.zero
            var peak: Float = 0
            var step: Float = 0
            var previous = V2.zero
            var count = 0
            var bad = 0

            var rms: Double { sqrt((power.x + power.y) / Double(2 * max(count, 1))) }
            var dc: Double { max(abs(sum.x), abs(sum.y)) / Double(max(count, 1)) }

            mutating func add(_ frame: V2) {
                count += 1
                guard frame.x.isFinite, frame.y.isFinite else {
                    bad += 1
                    return
                }
                peak = max(peak, abs(frame).max())
                step = max(step, abs(frame - previous).max())
                previous = frame
                let sample = SIMD2<Double>(frame)
                power += sample * sample
                sum += sample
            }
        }

        var failures = [String]()
        func check(_ result: Bool, _ name: String) {
            if !result { failures.append(name) }
        }
        func clean(_ l: Level, _ name: String) {
            check(l.bad == 0 && l.peak < 0.1801, "\(name) finite and peak capped, bad \(l.bad), peak \(l.peak)")
        }
        func spot(_ pan: Float, _ events: Int, _ id: Int) -> Turntable.Field {
            Turntable.Field(yard: 1, table: V2(1, pan), van: V2(1, pan),
                            gate: V2(1, pan), hand: V2(1, pan), events: events, id: id)
        }
        let cues = ["motor", "catch", "miss", "shoulder", "slam", "buzzer", "answer",
                    "bolt", "seat", "meter", "pages"]
        var rateLevels = [Double]()
        for rate in [44_100, 48_000, 96_000] {
            let dt = 1 / Float(rate)
            let frames = rate / 60
            var cuePeaks = [Float]()
            for (index, name) in cues.enumerated() {
                for pan: Float in [-1, 1] {
                    let field = spot(pan, 1 << index, 1)
                    var sound = Turntable(), level = Level(), late = Level()
                    for i in 0..<(rate * 4) {
                        if i % frames == 0 { sound.set(field) }
                        let frame = sound.sample(dt, 0, 0)
                        level.add(frame)
                        if i >= rate * 7 / 2 { late.add(frame) }
                    }
                    clean(level, "\(rate) \(name) pan \(pan)")
                    check(level.peak > 0.001 && level.rms > 0.00007,
                          "\(rate) \(name) sounded at pan \(pan), \(level.peak)")
                    let near = pan < 0 ? level.power.x : level.power.y
                    let far = pan < 0 ? level.power.y : level.power.x
                    check(near > far * 1.7, "\(rate) \(name) aim at pan \(pan)")
                    check(late.rms < max(0.00007, 0.24 * level.rms),
                          "\(rate) \(name) decays with fixed id, late \(late.rms)")
                    if pan > 0 { cuePeaks.append(level.peak) }
                }
            }

            var sound = Turntable(), copy = Turntable()
            var stress = Level(), fade = Level(), silent = Level(), recovery = Level()
            let length = 19 * rate
            var mismatch = 0
            for i in 0..<length {
                let t = Float(i) * dt
                if i % frames == 0 {
                    var f = spot(t < 3 ? -1 : 1, 2047, 9)
                    if t < 11 || t >= 14 {
                        let s = t < 5 ? t : 10 - t
                        f.turn = V2(s * (tau / 6.4), (t < 5 ? 1 : -1) * (tau / 6.4))
                        f.push = V2(2 * s, t < 5 ? 2 : -2)
                        f.lift = V2(clamp(s / 3, 0, 1), s > 0 && s < 3 ? (t < 5 ? 1 : -1) / 3 : 0)
                        f.works = V2(0.8, -0.4)
                    } else {
                        // Even a fresh cue in the yard's fade must not survive sleep.
                        f.yard = 0
                        f.id = 10
                    }
                    if t >= 14 { f.id = 10 }
                    sound.set(f)
                    copy.set(f)
                }
                let output = sound.sample(dt, 0, 0)
                let replay = copy.sample(dt, .nan, .infinity)
                if output != replay { mismatch += 1 }
                switch t {
                case ..<11: stress.add(output)
                case ..<13: fade.add(output)
                case ..<14: silent.add(output)
                default: recovery.add(output)
                }
            }
            clean(stress, "\(rate) all moving plus all events")
            clean(fade, "\(rate) fade")
            clean(recovery, "\(rate) recovery")
            check(mismatch == 0, "\(rate) deterministic replay/external excitation independence")
            check(silent.peak == 0 && silent.bad == 0, "\(rate) asleep is exact digital silence")
            check(recovery.rms > 0.004 && stress.rms > 0.004, "\(rate) live motion and wake remain audible")
            check(stress.dc < 0.00045, "\(rate) DC bias \(stress.dc)")
            check(stress.step < 0.20, "\(rate) all-source sample jump \(stress.step)")
            rateLevels.append(stress.rms)

            var still = Turntable(), invalid = Turntable()
            invalid.set(Turntable.Field(yard: .nan, works: V2(.nan, .infinity),
                                       table: V2(.infinity, .nan), van: V2(-.infinity, .nan),
                                       gate: V2(.nan, -.infinity), hand: V2(.infinity, -.infinity),
                                       turn: V2(.infinity, .nan), push: V2(.nan, -.infinity),
                                       lift: V2(-.infinity, .nan), events: 2047, id: Int.max))
            invalid.set(spot(0, 2047, Int.max))
            still.set(spot(0, 0, Int.max))
            var invalidMatch = true, invalidLevel = Level()
            for _ in 0..<(rate / 4) {
                let attack = invalid.sample(dt, 0, 0)
                invalidMatch = invalidMatch && attack == still.sample(dt, 0, 0)
            }
            check(invalidMatch, "\(rate) offscreen cue doesn't replay on wake")
            invalid.set(Turntable.Field(yard: 1, works: V2(.nan, .infinity),
                                       table: V2(1, .nan), van: V2(-.infinity, .nan),
                                       gate: V2(.nan, -.infinity), hand: V2(.infinity, -.infinity),
                                       turn: V2(.infinity, .nan), push: V2(.nan, -.infinity),
                                       lift: V2(-.infinity, .nan), events: Int.max, id: 17))
            var reference = invalid
            var clockMatch = true
            for i in 0..<(rate / 8) {
                let unusual: Float
                switch (i / 67) % 5 {
                case 0: unusual = .nan
                case 1: unusual = -.infinity
                case 2: unusual = .infinity
                case 3: unusual = 0
                default: unusual = dt
                }
                let output = invalid.sample(unusual, .nan, .infinity)
                invalidLevel.add(output)
                if output != reference.sample(dt, 0, 0) { clockMatch = false }
            }
            clean(invalidLevel, "\(rate) corrupted input samples")
            check(clockMatch, "\(rate) invalid sample deltas preserve current rate")

            var pending = Turntable(), immediate = Turntable()
            pending.set(spot(0, 32 | 64, 1))
            immediate.set(spot(0, 32, 1))
            var answeredOnce = true
            for i in 0..<(rate * 4) {
                if i == rate * 2 / 5 {
                    let answer = spot(0, 64, 2)
                    pending.set(answer)
                    immediate.set(answer)
                }
                let a = pending.sample(dt, 0, 0), b = immediate.sample(dt, 0, 0)
                if a != b { answeredOnce = false }
            }
            check(answeredOnce, "\(rate) explicit answer cancels a pending intercom answer")

            func motion(_ updates: Int) -> Level {
                var depot = Turntable(), level = Level()
                var lastUpdate = -1
                for i in 0..<(rate * 12) {
                    let t = Float(i) * dt
                    let newUpdate = i * updates / rate
                    if newUpdate != lastUpdate {
                        lastUpdate = newUpdate
                        // Two control rates, same moving sources. Cross zero in reverse.
                        let v: Float = t < 5 ? -1 : 1
                        let path = t < 5 ? 0.3 - t : t - 9.7
                        var f = spot(0, 0, 0)
                        f.turn = V2(path * tau / 6.4, v * tau / 6.4)
                        f.push = V2(path * 1.3, v * 1.3)
                        f.lift = V2(clamp(abs(path) / 3, 0, 1), abs(path) < 3 ? (path < 0 ? -v : v) / 3 : 0)
                        depot.set(f)
                    }
                    level.add(depot.sample(dt, 0, 0))
                }
                return level
            }
            let sixty = motion(60), hundredTwenty = motion(120)
            clean(sixty, "\(rate) 60 Hz control")
            clean(hundredTwenty, "\(rate) 120 Hz control")
            check(abs(sixty.rms - hundredTwenty.rms) < max(0.001, sixty.rms * 0.2),
                  "\(rate) motion at 60/120 Hz is consistent, \(sixty.rms) / \(hundredTwenty.rms)")
            for (index, name) in ["foundry", "table", "van", "shutter"].enumerated() {
                var depot = Turntable(), level = Level()
                for i in 0..<(rate * 3) {
                    if i % frames == 0 {
                        let t = Float(i) * dt
                        var f = Turntable.Field(yard: 1)
                        switch index {
                        case 0: f.works = V2(1, -0.6)
                        case 1:
                            f.table = V2(1, 0.6)
                            f.turn = V2(t * (tau / 6.4), tau / 6.4)
                        case 2:
                            f.van = V2(1, -0.6)
                            f.push = V2(t * 1.5, 1.5)
                        default:
                            f.gate = V2(1, 0.6)
                            f.lift = V2(t / 3, 1 / 3)
                        }
                        depot.set(f)
                    }
                    level.add(depot.sample(dt, 0, 0))
                }
                clean(level, "\(rate) isolated \(name)")
                check(level.peak > 0.005 && level.rms > 0.001,
                      "\(rate) \(name) sounds without an event, \(level.rms)")
                print(String(format: "Turntable • %d Hz • %@ only RMS %.5f peak %.5f",
                             rate, name, level.rms, level.peak))
            }
            let peaks = cuePeaks.map { String(format: "%.4f", $0) }.joined(separator: "/")
            print(String(format: "Turntable • %d Hz • busy RMS %.5f peak %.5f step %.5f DC %.6f • fade peak %.5f, recovered RMS %.5f • motion 60/120 %.5f/%.5f",
                         rate, stress.rms, stress.peak, stress.step, stress.dc, fade.peak,
                         recovery.rms, sixty.rms, hundredTwenty.rms))
            print("Turntable • \(rate) Hz • cue peaks in bit order \(peaks)")
        }

        if let loud = rateLevels.max(), let quiet = rateLevels.min() {
            check(loud / max(quiet, 0.0001) < 1.5, "busy yard level changes with sample rate")
        }
        guard failures.isEmpty else {
            for failure in failures { print("FAIL • Turntable • " + failure) }
            throw GameError.message("Turntable • \(failures.count) checks failed")
        }
        print("PASS • Turntable • all eleven bits, motion, pan, deterministic sleep/wake and malformed input at three rates")
    }
}
