import Foundation
import simd

extension Assemblies {
    static func encore() throws {
        var failures: [String] = []
        func check(_ condition: Bool, _ label: String) {
            if !condition { failures.append(label) }
        }

        // Audio.swift's excitation, shared by the band and the crowd.
        struct Feed {
            var seed: UInt32 = 9439
            var mid: Float = 0

            mutating func next() -> V2 {
                seed = seed &* 1664525 &+ 1013904223
                let noise = Float(seed >> 9) * (1 / 4194304) - 1
                mid += (noise - mid) * 0.137
                return V2(noise, mid)
            }
        }

        struct Level {
            var power = SIMD2<Double>.zero
            var sum = SIMD2<Double>.zero
            var peak: Float = 0
            var jump: Float = 0
            var width: Double = 0
            var count = 0
            var nonfinite = 0
            var previous = V2.zero

            var rms: Double { (power.sum() / Double(max(1, 2 * count))).squareRoot() }
            var dc: Double { abs(sum).max() / Double(max(1, count)) }
            var sideShare: Double { width / max(0.000000001, power.sum() / 2) }

            mutating func add(_ signal: V2) {
                count += 1
                guard signal.x.isFinite, signal.y.isFinite else { nonfinite += 1; return }
                peak = max(peak, abs(signal).max())
                jump = max(jump, abs(signal - previous).max())
                previous = signal
                let ears = SIMD2<Double>(signal)
                power += ears * ears
                sum += ears
                let side = (ears.y - ears.x) * 0.5
                width += side * side
            }
        }

        struct Player {
            let rate: Int
            var hall = Encore()
            var feed = Feed()

            init(_ rate: Int) { self.rate = rate }

            mutating func read(_ seconds: Double, _ field: (Float) -> Encore.Field) -> Level {
                let dt = 1 / Float(rate)
                var level = Level()
                for i in 0..<Int((seconds * Double(rate)).rounded()) {
                    if i % (rate / 60) == 0 { hall.set(field(Float(i) * dt)) }
                    let n = feed.next()
                    level.add(hall.sample(dt, n.x, n.y))
                }
                return level
            }
        }

        func clean(_ level: Level, _ label: String, maximum: Float = 0.157) {
            check(level.nonfinite == 0, "\(label) nonfinite: \(level.nonfinite)")
            check(level.peak <= maximum, "\(label) peak \(level.peak) exceeds its ceiling")
            check(level.dc <= max(0.00035, level.rms * 0.085), "\(label) DC \(level.dc)")
        }
        let names = ["count", "strong count", "fader", "entrance", "cheer", "finish", "encore", "mic", "ticket"]
        let rates = [44_100, 48_000, 96_000]
        var roomLevels = [Double]()

        for rate in rates {
            var soundcheck = Player(rate)
            let silent = soundcheck.read(0.3) { _ in Encore.Field() }
            let far = soundcheck.read(4.3) { _ in Encore.Field(audience: 0.24, stage: V2(0.75, 0.1)) }
            let near = soundcheck.read(6) { _ in Encore.Field(audience: 1, stage: V2(0.75, 0.1)) }
            let release = soundcheck.read(1.7) { _ in Encore.Field(events: 128, id: 2) }
            let away = soundcheck.read(0.35) { _ in Encore.Field(events: 128, id: 2) }
            clean(far, "\(rate) distant hall")
            clean(near, "\(rate) near hall")
            clean(release, "\(rate) release")
            roomLevels.append(near.rms)
            check(silent.peak == 0 && silent.nonfinite == 0 && away.peak == 0 && away.nonfinite == 0,
                  "\(rate) rested hall or muted event leaked")
            check(near.rms > far.rms * 1.7 && near.rms >= 0.0005 && near.rms < 0.02,
                  "\(rate) near/far level \(near.rms) / \(far.rms)")
            check((0.006...0.65).contains(near.sideShare), "\(rate) flat or anti-phase audience \(near.sideShare)")

            var eventPeak: Float=0
            var eventJump: Float=0
            for (i, name) in names.enumerated() {
                // Compare to the same hall and excitation without the event.
                var event = Encore(), control = Encore(), feed = Feed()
                let dt = 1 / Float(rate)
                event.set(Encore.Field(audience: 1, stage: V2(1, 0.25), energy: 0.95, events: 1 << i, id: 1))
                control.set(Encore.Field(audience: 1, stage: V2(1, 0.25), energy: 0.95, id: 1))
                var main = Level(), difference = Level()
                for _ in 0..<(rate * 4) {
                    let n = feed.next()
                    let a = event.sample(dt, n.x, n.y), b = control.sample(dt, n.x, n.y)
                    main.add(a);difference.add(a - b)
                }
                clean(main, "\(rate) \(name)")
                check(difference.peak > 0.0004 && difference.rms > 0.00003,
                      "\(rate) \(name) has no measurable contribution")
                eventPeak = max(eventPeak, main.peak)
                eventJump = max(eventJump, main.jump)
            }

            var left = Player(rate), right = Player(rate)
            // The direct onset carries the direction. The hall's reflections
            // intentionally spread the later energy across both ears.
            let l = left.read(0.016) { _ in Encore.Field(audience: 1, stage: V2(1, -0.94), events: 2, id: 1) }
            let r = right.read(0.016) { _ in Encore.Field(audience: 1, stage: V2(1, 0.94), events: 2, id: 1) }
            check(l.power.x > 4 * l.power.y && r.power.y > 4 * r.power.x,
                  "\(rate) count-in stage pan \(l.power), \(r.power)")

            var old = Player(rate), quiet = Player(rate)
            _ = old.read(0.7) { _ in Encore.Field(events: 256, id: 1) }
            _ = quiet.read(0.7) { _ in Encore.Field(events: 0, id: 1) }
            let reopened = old.read(1.8) { _ in Encore.Field(audience: 0.8, stage: V2(0.55, -0.2), events: 256, id: 1) }
            let reference = quiet.read(1.8) { _ in Encore.Field(audience: 0.8, stage: V2(0.55, -0.2), id: 1) }
            check(reopened.power == reference.power, "\(rate) off-mic ticket event replayed when audience returned")
            let repeatTicket = old.read(0.8) { _ in
                Encore.Field(audience: 0.8, stage: V2(0.55, -0.2), events: 256, id: 2)
            }
            let noTicket = quiet.read(0.8) { _ in Encore.Field(audience: 0.8, stage: V2(0.55, -0.2), id: 2) }
            check(repeatTicket.power != noTicket.power, "\(rate) fresh id cannot retrigger the ticket")

            // Keep transport on the actual song clock. Test both 60 Hz and
            // 120 Hz control delivery without rounding 44.1 kHz to fixed blocks.
            var band = Clyde(bar: rate == 48_000 ? 0 : 23)
            var room = Encore(), feed = Feed()
            var music = Level(), crowd = Level(), mixed = Level()
            let dt = 1 / Float(rate)
            let duration = rate == 48_000 ? Double(Clyde.bars * 4) * 60 / Clyde.tempo : 14
            let frames = Int(duration * Double(rate))
            var picture = -1, cue = 0, bits = 0
            var previousBeat = band.beat
            let hz = rate == 96_000 ? 120 : 60
            for n in 0..<frames {
                let current = n * hz / rate
                if current != picture {
                    picture = current
                    if current % (hz * 8) == 0 {
                        cue += 1;bits = current == 0 ? 8 : 16
                    } else { bits = 0 }
                    room.set(Encore.Field(audience: 1, stage: V2(0.95, 0.72 * sin(Float(n) * dt * 0.55)),
                                          energy: 0.95, beat: Float(band.beat), playing: true,
                                          events: bits, id: cue))
                }
                let n = feed.next()
                let ms = band.sample(dt, n.x, n.y, 7)
                let song = V2(ms.x - ms.y, ms.x + ms.y)
                let audience = room.sample(dt, n.x, n.y)
                music.add(song);crowd.add(audience);mixed.add(song + audience)
                previousBeat = band.beat
            }
            clean(crowd, "\(rate) crowd with Clyde")
            clean(mixed, "\(rate) stereo sum", maximum: 0.638)
            check(crowd.rms > 0.001 && crowd.rms < 0.023 && crowd.rms < music.rms * 0.46,
                  "\(rate) crowd RMS \(crowd.rms) against band \(music.rms)")
            check(previousBeat >= 0 && previousBeat < Double(Clyde.bars * 4), "\(rate) invalid band clock")
            print(String(format: "Encore • %d Hz • room %.4f • events peak %.4f / step %.4f • crowd %.4f vs Clyde %.4f • mix peak %.4f",
                         rate, near.rms, eventPeak, eventJump, crowd.rms, music.rms, mixed.peak))
        }
        if let loud = roomLevels.max(), let quiet = roomLevels.min() {
            check(loud / max(quiet, 0.0001) < 1.6, "room level changes with sample rate")
        }
        guard failures.isEmpty else {
            for failure in failures { print("FAIL • Encore • " + failure) }
            throw GameError.message("Encore • \(failures.count) checks failed")
        }
        print("PASS • Encore • all cue bits, stage pan, muted ids, and timed stereo Clyde mix at three rates")
    }
}
