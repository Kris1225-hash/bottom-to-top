import Foundation
import simd

extension Assemblies {
    static func quay() throws {
        var failures: [String] = []
        func check(_ condition: Bool, _ label: String) {
            if !condition { failures.append(label) }
        }

        struct Meter {
            var power = SIMD2<Double>.zero
            var mean = SIMD2<Double>.zero
            var peak: Float = 0
            var step: Float = 0
            var frames = 0
            var nonfinite = 0
            var firstNonfinite: Int?

            var rms: Double { (power.sum() / Double(max(1, 2 * frames))).squareRoot() }
            var dc: Double { abs(mean).max() / Double(max(1, frames)) }

            mutating func add(_ sample: V2, after last: V2) {
                if sample.x.isFinite && sample.y.isFinite {
                    let ears = SIMD2<Double>(sample)
                    power += ears * ears
                    mean += ears
                    peak = max(peak, abs(sample).max())
                    if last.x.isFinite && last.y.isFinite {
                        step = max(step, abs(sample - last).max())
                    }
                } else {
                    nonfinite += 1
                    if firstNonfinite == nil { firstNonfinite = frames }
                }
                frames += 1
            }
        }

        struct Receiver {
            let rate: Int
            var maker = Quayside()
            var noiseSeed: UInt32 = 9439
            var mid: Float = 0
            var last = V2.zero

            init(_ rate: Int) { self.rate = rate }

            mutating func read(_ seconds: Double, _ field: (Float) -> Quayside.Field) -> Meter {
                let dt = 1 / Float(rate)
                var reading = Meter()
                for i in 0..<Int((seconds * Double(rate)).rounded()) {
                    if i % (rate / 60) == 0 { maker.set(field(Float(i) * dt)) }
                    noiseSeed = noiseSeed &* 1664525 &+ 1013904223
                    let noise = Float(noiseSeed >> 9) * (1 / 4194304) - 1
                    mid += (noise - mid) * 0.137
                    let sample = maker.sample(dt, noise, mid)
                    reading.add(sample, after: last)
                    last = sample
                }
                return reading
            }
        }

        let eventNames = ["whistle", "tin", "rival tin", "departure", "flock startle", "close landing",
                          "far landing", "board", "proud call"]
        func clean(_ read: Meter, _ label: String) {
            check(read.nonfinite == 0, "\(label) nonfinite samples \(read.nonfinite)")
            // The synth's advertised per-ear ceiling is 0.18.
            check(read.peak <= 0.180001, "\(label) exceeds its ceiling: \(read.peak)")
            check(read.dc < max(0.0003, read.rms * 0.08), "\(label) DC \(read.dc) at RMS \(read.rms)")
        }
        func scene(_ t: Float) -> Quayside.Field {
            Quayside.Field(basin: 0.76, boat: V2(0.61, 0.38), loft: V2(0.58, -0.18),
                           birdA: V2(0.72, 0.72 * sin(1.8 * t)), birdB: V2(0.59, -0.75 * sin(1.8 * t)),
                           sweep: V2(0.54 + 0.46 * sin(t * 23), 0.46 + 0.44 * sin(t * 22 + 1)))
        }
        func fly(_ t: Float, _ pan: Float, russet: Bool) -> Quayside.Field {
            let pulse: Float = 0.55 + 0.45 * sin(t * 22)
            return russet ? Quayside.Field(birdB: V2(0.82, pan), sweep: V2(0, pulse))
                          : Quayside.Field(birdA: V2(0.82, pan), sweep: V2(pulse, 0))
        }

        var dockLevels = [Double]()
        for rate in [44_100, 48_000, 96_000] {
            var dock = Receiver(rate)
            let before = dock.read(0.35) { _ in Quayside.Field() }
            let invalid = dock.read(0.10) { _ in
                Quayside.Field(basin: .nan, boat: V2(.infinity, .nan), loft: V2(-1, .nan))
            }
            let active = dock.read(9, scene)
            dockLevels.append(active.rms)
            let fade = dock.read(3) { _ in Quayside.Field() }
            let after = dock.read(0.6) { _ in Quayside.Field() }
            clean(active, "\(rate) Hz basin and birds")
            clean(fade, "\(rate) Hz basin exit")
            check(before.peak == 0 && invalid.peak == 0 && after.peak == 0 && after.nonfinite == 0,
                  "\(rate) Hz idle, invalid-control and settled silence")
            check(active.rms > 0.001 && active.rms < 0.14, "\(rate) Hz basin level \(active.rms)")

            for russet in [false, true] {
                var left = Receiver(rate), right = Receiver(rate), glide = Receiver(rate)
                let l = left.read(2.4) { fly($0, -0.9, russet: russet) }
                let r = right.read(2.4) { fly($0, 0.9, russet: russet) }
                let sweepA = glide.read(1.8) { fly($0, -0.85, russet: russet) }
                let sweepB = glide.read(2.2) { t in fly(t, min(0.85, -0.85 + t * 1.7), russet: russet) }
                let sweepC = glide.read(1.5) { fly($0, 0.85, russet: russet) }
                let label = "\(rate) Hz \(russet ? "russet" : "grey")"
                clean(l, label + " (left)")
                clean(r, label + " (right)")
                clean(sweepB, label + " (moving)")
                check(l.power.x > 2 * l.power.y && r.power.y > 2 * r.power.x,
                      label + " reciprocal azimuth")
                check(sweepA.power.x > 2 * sweepA.power.y && sweepC.power.y > 2 * sweepC.power.x,
                      label + " moving azimuth settles to the new ear")
                check(l.rms > 0.001 && r.rms > 0.001, label + " wing sound level")
            }

            var eventPeak: Float = 0, eventStep: Float = 0
            for (lane, name) in eventNames.enumerated() {
                var event = Receiver(rate)
                let request = Quayside.Field(events: 1 << lane, id: 1)
                let part = event.read(5.5) { _ in request }
                let decay = event.read(4.6) { _ in request }
                let still = event.read(0.5) { _ in request }
                clean(part, "\(rate) Hz " + name)
                clean(decay, "\(rate) Hz " + name + " decay")
                check(part.peak > 0.001 && part.rms > 0.00008, "\(rate) Hz \(name) fires without a scene bed")
                check(still.peak == 0 && still.nonfinite == 0, "\(rate) Hz held id repeated \(name) or left a tail")
                eventPeak = max(eventPeak, part.peak)
                eventStep = max(eventStep, part.step)
            }

            var replay = Receiver(rate)
            _ = replay.read(0.9) { _ in Quayside.Field(events: 3, id: 1) }
            _ = replay.read(8) { _ in Quayside.Field(events: 3, id: 1) }
            let repeated = replay.read(1.4) { _ in Quayside.Field(events: 3, id: 2) }
            check(repeated.peak > 0.006 && repeated.nonfinite == 0, "\(rate) Hz new event id does not relaunch")
            var stacked = Receiver(rate)
            let overlap = stacked.read(8) { t in
                var here = scene(t)
                here.events = 511
                here.id = 1 + Int(t / 2.7)
                return here
            }
            clean(overlap, "\(rate) Hz close events overlapping")
            for pan: Float in [-1, 1] {
                var startle = Receiver(rate)
                let panTest = startle.read(2) { _ in
                    Quayside.Field(loft: V2(1, pan), events: 16, id: 1)
                }
                let instant = panTest.firstNonfinite.map { String(format: "%.3f s", Double($0) / Double(rate)) } ?? "none"
                check(panTest.nonfinite == 0,
                      "\(rate) Hz startle at pan \(pan) produced \(panTest.nonfinite) invalid samples, first \(instant)")
            }

            var crowded = Receiver(rate)
            let hardPan = crowded.read(5) { t in
                let swing: Float = cos(t * 5)
                return Quayside.Field(basin: 1, boat: V2(1, swing), loft: V2(1, -swing),
                                      birdA: V2(1, swing), birdB: V2(1, -swing),
                                      sweep: V2(0.5 + 0.5 * sin(t * 24), 0.5 + 0.5 * sin(t * 24)),
                                      events: 511, id: 1)
            }
            clean(hardPan, "\(rate) Hz full-gain scene with moving left/right extremes")
            print(String(format: "Quay • %d Hz • active RMS %.5f / peak %.4f • events peak %.4f / step %.4f • overlap peak %.4f / step %.4f",
                         rate, active.rms, active.peak, eventPeak, eventStep, overlap.peak, overlap.step))
        }
        if let first = dockLevels.min(), let last = dockLevels.max() {
            check(last / max(first, 1e-8) < 2, "rate-dependent basin RMS \(first) to \(last)")
        }
        // A listener can leave the basin while remaining close enough to hear the loft.
        // The bubble oscillators must still be finite when water returns to the mix.
        var returnToWater = Receiver(48_000)
        _ = returnToWater.read(8) { _ in Quayside.Field(basin: 0.85, loft: V2(0.4, 0)) }
        let away = returnToWater.read(82) { _ in Quayside.Field(loft: V2(0.4, 0)) }
        let back = returnToWater.read(7) { _ in Quayside.Field(basin: 0.85, loft: V2(0.4, 0)) }
        let instant = back.firstNonfinite.map { String(format: "%.3f s after return", Double($0) / 48_000) } ?? "none"
        check(away.nonfinite == 0 && back.nonfinite == 0,
              "returning to water with loft held active produced \(back.nonfinite) invalid samples, first \(instant)")
        check(back.rms > 0.001, "the basin is silent after returning")

        guard failures.isEmpty else {
            for failure in failures { print("FAIL • Quay • "+failure) }
            throw GameError.message("Quay • \(failures.count) checks failed")
        }
        print("PASS • Quay • 9 events, decay/replay, stereo azimuth, overlap, silence, ceilings and returning to water")
    }
}
