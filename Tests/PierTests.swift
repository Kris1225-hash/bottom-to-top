import Foundation
import simd

extension Assemblies {
    static func pier() throws {
        var failures: [String] = []
        func check(_ ok: Bool, _ label: String) {
            if !ok { failures.append(label) }
        }

        struct Reading {
            var square = SIMD2<Double>.zero
            var sum = SIMD2<Double>.zero
            var peak: Float = 0
            var jump: Float = 0
            var count = 0
            var nearLimit = 0
            var finite = true

            var rms: Double { (square.sum() / Double(max(1, 2 * count))).squareRoot() }
            var dc: Double { max(abs(sum.x), abs(sum.y)) / Double(max(1, count)) }

            mutating func add(_ sample: V2, following last: V2) {
                finite = finite && sample.x.isFinite && sample.y.isFinite
                square += SIMD2<Double>(sample * sample)
                sum += SIMD2<Double>(sample)
                let top = abs(sample).max()
                peak = max(peak, top)
                if top > 0.167 { nearLimit += 1 }
                jump = max(jump, abs(sample - last).max())
                count += 1
            }
        }

        struct Listen {
            let rate: Int
            var synth = PierSound()
            var last = V2.zero

            init(_ rate: Int) { self.rate = rate }

            mutating func read(_ duration: Double, _ field: (Float) -> PierField) -> Reading {
                var stats = Reading()
                var current = field(0)
                let dt = 1 / Float(rate)
                for i in 0..<Int((duration * Double(rate)).rounded()) {
                    if i % (rate / 60) == 0 { current = field(Float(i) * dt) }
                    let sample = synth.sample(dt, current)
                    stats.add(sample, following: last)
                    last = sample
                }
                return stats
            }
        }

        let gain: Float = 1
        let rates = [44_100, 48_000, 96_000]
        func clean(_ reading: Reading, _ label: String) {
            // The synth promises an output bound of 0.17. Report transient slope
            // separately, since the switch arc and metal impacts are intentionally sharp.
            check(reading.finite && reading.peak < 0.170, "\(label) peak \(reading.peak)")
            check(reading.dc < max(0.0002, reading.rms * 0.07),
                      "\(label) DC \(reading.dc) at RMS \(reading.rms)")
        }
        func shelf(_ seconds: Float, hand: Bool = false, pan: Float = 0) -> PierField {
            let progress = seconds / (hand ? 4 : 2.6)
            return PierField(gain: gain, pan: pan, power: hand ? 0 : 1,
                             wheel: progress - floor(progress), moving: true, hand: hand)
        }
        func hit(_ number: Int, pan: Float = 0, spread: Float = 0, count: Int = 1, serial: Int = 1) -> PierField {
            PierField(gain: gain, pan: pan, serial: serial, event: number, spread: spread, count: count)
        }

        var events = [[Reading]]()
        for rate in rates {
            var eventReadings: [Reading] = []
            for event in 1...9 {
                var audition = Listen(rate)
                let quiet = audition.read(0.06) { _ in PierField(gain: gain) }
                let field = hit(event, spread: 0.35, count: event == 2 || event == 3 ? 12 : 1)
                let note = audition.read(2.4) { _ in field }
                check(quiet.peak == 0, "\(rate) Hz leaked before event \(event)")
                clean(note, "\(rate) Hz event \(event)")
                check(note.peak > 0.006 && note.rms > 0.0006,
                          "\(rate) Hz event \(event) is inaudible at \(note.peak), RMS \(note.rms)")
                eventReadings.append(note)
            }
            events.append(eventReadings)

            var dormant = Listen(rate), parked = Listen(rate), motor = Listen(rate), hand = Listen(rate)
            var cloth = Listen(rate), van = Listen(rate)
            let silence = dormant.read(0.4) { _ in PierField() }
            let motionlessHand = hand.read(0.65) { _ in PierField(gain: gain, hand: true) }
            let poweredStill = parked.read(1.8) { _ in PierField(gain: gain, power: 1) }
            let movingMotor = motor.read(7) { shelf($0) }
            let crank = hand.read(5) { shelf($0, hand: true) }
            let coat = cloth.read(3) { _ in PierField(gain: gain, coat: 1) }
            let pennies = van.read(4) { t in
                PierField(gain: gain, load: t < 0.35 ? 0 : (t < 2.65 ? 1 : 0))
            }
            check(silence.peak == 0 && motionlessHand.peak == 0, "\(rate) Hz inactive cabinet is silent")
            for (label, reading) in [("still motor", poweredStill), ("moving motor", movingMotor),
                                      ("crank", crank), ("coat", coat), ("van", pennies)] {
                clean(reading, "\(rate) Hz " + label)
                check(reading.rms > 0.00035 && reading.rms < 0.1,
                          "\(rate) Hz \(label) implausible RMS \(reading.rms)")
            }

            var phone = Listen(rate)
            let ringer = PierField(gain: gain, phone: 1)
            let ringA = phone.read(0.40) { _ in ringer }
            let between = phone.read(0.19) { _ in ringer }
            let ringB = phone.read(0.40) { _ in ringer }
            let pickup = phone.read(0.65) { _ in
                PierField(gain: gain, phone: 1, serial: 1, event: 9)
            }
            let answered = phone.read(4) { _ in
                PierField(gain: gain, phone: 1, serial: 1, event: 9)
            }
            _ = phone.read(0.14) { _ in PierField(gain: gain, serial: 1) }
            let calledAgain = phone.read(0.40) { _ in PierField(gain: gain, phone: 1, serial: 1) }
            for (label, reading) in [("ring A", ringA), ("ring B", ringB), ("pickup", pickup),
                                      ("answered", answered), ("ring again", calledAgain)] {
                clean(reading, "\(rate) Hz " + label)
            }
            check(min(ringA.rms, ringB.rms, calledAgain.rms) > 0.002 && answered.rms < ringB.rms * 0.10 &&
                      min(ringA.rms, ringB.rms) > between.rms * 1.12,
                      "\(rate) Hz double ring and answer \(ringA.rms), \(between.rms), \(ringB.rms), \(answered.rms)")

            var mute = Listen(rate)
            let on = mute.read(0.8) { _ in PierField(gain: gain, power: 1, phone: 0.6, serial: 1, event: 8) }
            let fade = mute.read(1.1) { _ in PierField(phone: 1, serial: 2, event: 6) }
            let off = mute.read(0.18) { _ in PierField(phone: 1, serial: 2, event: 6) }
            let reopened = mute.read(0.45) { _ in hit(6, count: 32, serial: 2) }
            let next = mute.read(0.65) { _ in hit(1, serial: 3) }
            clean(fade, "\(rate) Hz muting")
            check(on.peak > 0.012 && off.peak == 0 && reopened.peak == 0 && next.peak > 0.006,
                      "\(rate) Hz mute/fresh event \(on.peak), \(off.peak), \(reopened.peak), \(next.peak)")

            let switchArc = eventReadings[6]
            print(String(format: "Pier • %d Hz • peak %.4f • switch step %.4f / near-limit %d • RMS motor %.4f / still %.4f / hand %.4f / coat %.4f / van %.4f / ring %.4f",
                         rate, eventReadings.map(\.peak).max() ?? 0, switchArc.jump, switchArc.nearLimit,
                         movingMotor.rms, poweredStill.rms, crank.rms, coat.rms, pennies.rms, ringA.rms))
        }

        for index in 0..<9 {
            let values = events.map { $0[index].rms }
            let ratio = (values.max() ?? 0) / max(0.0000001, values.min() ?? 0)
            check(ratio < 2.3, "event \(index + 1) rate-level spread \(ratio)")
        }

        func heard(_ field: PierField) -> Reading {
            var bench = Listen(48_000)
            return bench.read(0.8) { _ in field }
        }
        let left = heard(hit(1, pan: -0.82)), right = heard(hit(1, pan: 0.82))
        let center = heard(hit(1))
        check(left.square.x > left.square.y * 2.5 && right.square.y > right.square.x * 2.5 &&
                  abs(center.square.x - center.square.y) < 0.22 * center.square.sum(),
                  "field pan and center \(left.square), \(center.square), \(right.square)")
        let fromLeft = heard(hit(2, spread: -0.85, count: 14))
        let fromRight = heard(hit(2, spread: 0.85, count: 14))
        check(fromLeft.square.x > 1.4 * fromLeft.square.y && fromRight.square.y > 1.4 * fromRight.square.x,
                  "coin spread \(fromLeft.square), \(fromRight.square)")
        let single = heard(hit(3, count: 1)), tray = heard(hit(3, count: 30))
        check(tray.rms > 1.35 * single.rms, "coin pile count, \(single.rms) vs \(tray.rms)")

        var parkedCrank = Listen(48_000)
        let winding = parkedCrank.read(3) { shelf($0, hand: true) }
        let stopped = PierField(gain: gain, wheel: 0.75, hand: true)
        _ = parkedCrank.read(1.5) { _ in stopped }
        let atRest = parkedCrank.read(0.7) { _ in stopped }
        check(atRest.rms < winding.rms * 0.11, "parked crank keeps playing at RMS \(atRest.rms)")

        var coin = Listen(48_000)
        let knock = coin.read(0.7) { _ in hit(1) }
        _ = coin.read(1.5) { _ in hit(1) }
        let heldSerial = coin.read(0.6) { _ in hit(1) }
        let repeated = coin.read(0.7) { _ in hit(1, serial: 2) }
        check(heldSerial.rms < knock.rms * 0.015 && repeated.rms > knock.rms * 0.6,
              "a held serial rings out and a fresh serial sounds again")

        var overlap = Listen(48_000)
        let blend = overlap.read(6) { time in
            let event = Int(time * 9)
            var f = shelf(time)
            f.serial = event + 1
            f.event = event % 9 + 1
            f.count = 32
            f.spread = sin(time * 7)
            f.pan = 0.7 * cos(time * 4)
            return f
        }
        clean(blend, "moving cabinet under event overlap")
        print(String(format: "Pier • full-gain overlap • peak %.4f • step %.4f • near-limit %d/%d",
                     blend.peak, blend.jump, blend.nearLimit, blend.count))
        if !failures.isEmpty {
            for failure in failures { print("FAIL • Pier • " + failure) }
            throw GameError.message("Pier • \(failures.count) checks failed")
        }
        print("PASS • Pier • 9 events at 3 sample rates, beds, phone, mute, stereo, count, overlap")
    }
}
