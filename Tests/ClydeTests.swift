import Foundation
import simd

extension Assemblies {
    static func clyde() throws {
        var problems: [String] = []
        func check(_ ok: Bool, _ label: String) {
            if !ok { problems.append(label) }
        }

        // Match the radio's external excitation in Audio.swift.
        struct Input {
            var seed: UInt32 = 9439
            var mid: Float = 0

            mutating func next() -> V2 {
                seed = seed &* 1664525 &+ 1013904223
                let noise = Float(seed >> 9) * (1 / 4194304) - 1
                mid += (noise - mid) * 0.137
                return V2(noise, mid)
            }
        }

        struct Result {
            var rms: Double
            var sideShare: Double
            var loudestBars: [[Int]]
        }

        let length = Double(Clyde.bars * 4)
        let seconds = length * 60 / Clyde.tempo
        guard (108...126).contains(Clyde.tempo), (160...210).contains(seconds) else {
            throw GameError.message("Clyde • tempo and running time \(Clyde.tempo) bpm, \(seconds)s")
        }

        func listen(_ rate: Int) -> Result {
            var clock = Clyde()
            var input = Input()
            var square = SIMD2<Double>.zero, dc = SIMD2<Double>.zero
            var peak: Float = 0, bodyStep: Float = 0, seamStep: Float = 0
            var sideSquare: Double = 0, windowSquare: Double = 0
            var weakestWindow = Double.infinity
            var quiet = 0, longestQuiet = 0, wraps = 0
            var finite = true
            var previous = V2.zero
            var afterWrap = false
            var worstClock = 0.0
            var bars = [SIMD4<Double>](repeating: .zero, count: Clyde.bars)
            let dt = 1 / Float(rate)
            let advance = Double(dt) * Clyde.tempo / 60
            let frames = Int(ceil(length / advance)) + 64

            for i in 0..<frames {
                let stimulus = input.next()
                let priorBeat = clock.beat
                let pair = clock.sample(dt, stimulus.x, stimulus.y, 7)
                let sample = V2(pair.x - pair.y, pair.x + pair.y)
                finite = finite && sample.x.isFinite && sample.y.isFinite
                if !finite { break }
                let wrapsNow = clock.beat < priorBeat
                if wrapsNow { wraps += 1 }
                let change = abs(sample - previous).max()
                if wrapsNow || afterWrap { seamStep = max(seamStep, change) }
                else { bodyStep = max(bodyStep, change) }
                afterWrap = wrapsNow
                previous = sample
                let amplitude = abs(sample).max()
                peak = max(peak, amplitude)
                quiet = amplitude < 0.0001 ? quiet + 1 : 0
                longestQuiet = max(longestQuiet, quiet)

                let ear = SIMD2<Double>(sample), energy = ear * ear
                square += energy
                dc += ear
                sideSquare += Double(pair.y) * Double(pair.y)
                windowSquare += energy.sum()
                if (i + 1) % rate == 0 {
                    weakestWindow = min(weakestWindow, (windowSquare / Double(2 * rate)).squareRoot())
                    windowSquare = 0
                }
                if i % 1024 == 0 || wrapsNow || i + 1 == frames {
                    let expected = Double(i + 1) * advance
                    let observed = clock.beat + length * Double(wraps)
                    worstClock = max(worstClock, abs(expected - observed))
                }

                if wraps == 0 {
                    let stem = SIMD4<Double>(clock.stems)
                    bars[min(Clyde.bars - 1, Int(priorBeat / 4))] += stem * stem
                }
            }

            let total = square.sum()
            let rms = (total / Double(2 * frames)).squareRoot()
            let sideShare = sideSquare / max(total * 0.5, 0.0000001)
            let mean = abs(dc).max() / Double(frames)
            let balance = square.x / max(square.y, 0.0000001)
            check(finite && peak <= 0.480001, "\(rate) Hz finite/LR ceiling \(peak)")
            check((0.016...0.15).contains(rms) && weakestWindow > 0.001,
                  "\(rate) Hz programme level, RMS \(rms), quietest second \(weakestWindow)")
            check(mean < max(0.0002, rms * 0.012), "\(rate) Hz DC \(mean)")
            check((0.5...2).contains(balance) && (0.001...0.38).contains(sideShare),
                  "\(rate) Hz stereo energy \(balance), side share \(sideShare)")
            check(Double(longestQuiet) / Double(rate) < 60 / Clyde.tempo * 1.25,
                  "\(rate) Hz audio dropout of \(Double(longestQuiet) / Double(rate))s")
            check(wraps == 1 && worstClock < advance * 0.07 && (0..<length).contains(clock.beat),
                  "\(rate) Hz clock error \(worstClock) beats, wraps \(wraps)")
            check(seamStep <= max(0.018, bodyStep * 1.15),
                  "\(rate) Hz discontinuity at the repeat \(seamStep), normal peak step \(bodyStep)")
            print(String(format: "Clyde • %d Hz • RMS %.4f / min second %.4f • peak %.4f • step %.4f / loop %.4f • side %.3f • longest quiet %.1f ms",
                         rate, rms, weakestWindow, peak, bodyStep, seamStep, sideShare, Double(longestQuiet) * 1000 / Double(rate)))
            let totals = bars.reduce(SIMD4<Double>.zero, +)
            for lane in 0..<4 {
                check(totals[lane] / Double(frames) > 1e-7, "\(rate) Hz empty desk stem \(lane)")
            }
            let lively = (1...3).map { lane in
                bars.indices.dropFirst().dropLast(2).sorted { bars[$0][lane] > bars[$1][lane] }
            }
            return Result(rms: rms, sideShare: sideShare, loudestBars: lively)
        }

        let rates = [44_100, 48_000, 96_000]
        let readings = rates.map(listen)
        if let quiet = readings.map(\.rms).min(), let loud = readings.map(\.rms).max() {
            check(loud / max(quiet, 0.00001) < 1.35, "RMS changed across rates: \(quiet) to \(loud)")
        }
        if let narrow = readings.map(\.sideShare).min(), let wide = readings.map(\.sideShare).max() {
            check(wide / max(narrow, 0.00001) < 2, "stereo width changed across rates: \(narrow) to \(wide)")
        }

        struct Switch {
            var firstError: Float = 0
            var fastestFaderChange: Float = 0
            var checkedAttack = false
            var offReference: Double = 0, offOutput: Double = 0
            var onReference: Double = 0, onDifference: Double = 0
            var sameClock = true, sameOtherStems = true
            var fullAudible = false
            var edge: Float = 0
        }
        func switchTest(_ rate: Int, bar: Int, lane: Int, mask: Int) -> Switch {
            let dt = 1 / Float(rate)
            let mutedFor = Int(Double(rate) * 0.65)
            let settled = Int(Double(rate) * 0.10)
            var all = Clyde(bar: bar), atDesk = Clyde(bar: bar)
            var signal = Input()
            var report = Switch()
            var start: Int?
            var previous = V2.zero, previousControl = V2.zero

            for i in 0..<(rate * 5) {
                let n = signal.next()
                if i > rate / 2 && start == nil && abs(all.stems[lane]) > 0.003 { start = i }
                let age = start.map { i - $0 }
                let switched = age.map { $0 < mutedFor } ?? false
                let control = all.sample(dt, n.x, n.y, 7)
                let value = atDesk.sample(dt, n.x, n.y, switched ? mask : 7)
                let unmuted = all.stems[lane]
                let changed = atDesk.stems[lane]
                report.sameClock = report.sameClock && all.beat == atDesk.beat
                for other in 0..<4 where other == 0 || (mask & (1 << (other - 1))) != 0 {
                    report.sameOtherStems = report.sameOtherStems && all.stems[other] == atDesk.stems[other]
                }
                if let age {
                    if age == 0 {
                        let delta = V2(value.x - control.x, value.y - control.y)
                        report.firstError = abs(V2(delta.x - delta.y, delta.x + delta.y)).max()
                    }
                    if age < 32 || (mutedFor..<(mutedFor + 32)).contains(age) {
                        // Isolate the transition from the score's own percussion.
                        let added = (value - previous) - (control - previousControl)
                        report.edge = max(report.edge, abs(V2(added.x - added.y, added.x + added.y)).max())
                        if abs(unmuted) > 0.001 {
                            // Compare like phases. This avoids mistaking sharper instruments
                            // or the pre-existing room tail for a fader discontinuity.
                            let fraction = changed / unmuted
                            let rapidChange = age < 32 ? abs(1 - fraction) : abs(fraction)
                            report.fastestFaderChange = max(report.fastestFaderChange, rapidChange)
                            report.checkedAttack = true
                        }
                    }
                    let ref = Double(unmuted)
                    let observed = Double(changed)
                    if age >= settled && age < mutedFor {
                        report.offReference += ref * ref
                        report.offOutput += observed * observed
                    } else if age >= mutedFor + settled {
                        report.onReference += ref * ref
                        report.onDifference += (ref - observed) * (ref - observed)
                    }
                }
                previous = value
                previousControl = control
            }
            report.fullAudible = report.offReference > 0.0002 && report.onReference > 0.0002
            return report
        }

        for (rate, result) in zip(rates, readings) {
            for lane in 1...3 {
                let mask = 7 ^ (1 << (lane - 1))
                var found: Switch?
                for bar in result.loudestBars[lane - 1].prefix(8) {
                    let probe = switchTest(rate, bar: bar, lane: lane, mask: mask)
                    if probe.fullAudible { found = probe; break }
                }
                guard let found else {
                    check(false, "\(rate) Hz could not audition active stem \(lane)")
                    continue
                }
                let leakage = (found.offOutput / found.offReference).squareRoot()
                let returnError = (found.onDifference / found.onReference).squareRoot()
                check(found.sameClock && found.sameOtherStems,
                      "\(rate) Hz switching stem \(lane) disturbed timing or an untouched stem")
                check(leakage < 0.01 && returnError < 0.01,
                      "\(rate) Hz stem \(lane) mute ratio \(leakage), resumed error \(returnError)")
                check(found.checkedAttack && found.firstError < 0.005 && found.fastestFaderChange < 0.18,
                      "\(rate) Hz stem \(lane) abrupt attack, first-LR delta \(found.firstError), dry fader change \(found.fastestFaderChange)")
                if found.edge > 0.018 {
                    print(String(format: "Clyde • %d Hz • stem %d mix-step delta %.4f • dry attack change %.4f",
                                 rate, lane, found.edge, found.fastestFaderChange))
                }
            }
        }

        var mute = Clyde(bar: readings[1].loudestBars[1][0]), input = Input()
        let rate = 48_000
        var bandRMS = 0.0, mutedRMS = 0.0
        for i in 0..<(rate * 5) {
            let stimulus = input.next()
            _ = mute.sample(1 / Float(rate), stimulus.x, stimulus.y, 0)
            if i > rate / 4 {
                bandRMS += Double(mute.stems.x * mute.stems.x)
                let parts = mute.stems
                mutedRMS += Double(parts.y * parts.y + parts.z * parts.z + parts.w * parts.w)
            }
        }
        check(bandRMS > 1 && mutedRMS < bandRMS * 0.000001, "zero mask keeps the kit and hall and silences the three faders")
        guard problems.isEmpty else {
            for error in problems { print("FAIL • Clyde • " + error) }
            throw GameError.message("Clyde • \(problems.count) checks failed")
        }
        print("PASS • Clyde • full loops, three rates, clock, stereo, DC, dropout and synced stem switching")
    }
}
