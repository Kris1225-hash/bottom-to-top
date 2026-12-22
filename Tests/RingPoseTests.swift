import Foundation
import simd

// Checks for `RingPoses`. `RingPoseTests.run()` prints a line for each one and
// returns how many failed. The sizes are typed in from people.py and the brief
// instead of being taken from `RingPoses`, so the two can disagree.
enum RingPoseTests {
    static func run() -> Int {
        var report = Report()
        rules(&report)
        timeless(&report)
        cost(&report)
        print("\(report.count - report.failed) of \(report.count) passed")
        return report.failed
    }

    typealias Lot = RingPoses.Lot
    typealias Pose = RingPoses.Pose
    typealias Joint = RingPoses.Joint
    typealias Stage = RingPoses.Stage

    struct Report {
        private(set) var count = 0, failed = 0
        mutating func check(_ ok: Bool, _ what: String) {
            count += 1
            if !ok {failed += 1}
            print((ok ? "  ok    " : "  FAIL  ") + what)
        }
        // They fail if there was never anything to look at.
        mutating func check(_ worst: Worst, under limit: Float, _ what: String) {
            let v = worst.value
            check(v.isFinite && v <= limit, "\(what): \(worst.text), limit \(limit)")
        }
        mutating func check(_ least: Least, over limit: Float, _ what: String) {
            let v = least.value
            check(v.isFinite && v >= limit, "\(what): \(least.text), limit \(limit)")
        }
    }

    // Where something was seen: who, which play, and how many seconds in.
    struct Moment {
        var seat = 0, play = ""
        var time: Float = 0
        var text: String {"number \(seat), \(String(format: "%.3f", time)) s into \(play)"}
    }
    // The most of something there's been.
    struct Worst {
        private(set) var value = -Float.infinity
        private var when = Moment(), note = ""
        mutating func see(_ v: Float, _ m: Moment, _ n: String = "") {
            guard v > value || v.isNaN else {return}
            value = v.isNaN ? .infinity : v
            when = m
            note = n
        }
        var place: String {note + (note.isEmpty ? "" : ", ") + when.text}
        var text: String {String(format: "%.4f ", value) + place}
    }
    // And the least.
    struct Least {
        private var most = Worst()
        var value: Float {-most.value}
        mutating func see(_ v: Float, _ m: Moment, _ n: String = "") {most.see(-v, m, n)}
        var text: String {String(format: "%.4f ", value) + most.place}
    }

    // MARK: Lots

    private static func lot(_ ticket: Int, _ called: Float, glove: Float? = nil, reach: Float? = nil,
                            press: Float? = nil, passed: Float? = nil, lead: RingPoses.Lead = .jo) -> Lot {
        var lot = Lot(ticket: ticket, lead: lead)
        lot.called = called
        lot.glove = glove
        lot.reach = reach
        lot.press = press
        lot.passed = passed
        return lot
    }

    // How far apart two poses are, in metres. A turn counts as what it'd move
    // something 30 cm away.
    private static func apart(_ a: Pose, _ b: Pose) -> Float {
        var most = abs(a.button - b.button)
        for j in Joint.allCases {
            let p = a[j], q = b[j]
            most = max(most, distance(p.p, q.p))
            most = max(most, 0.3*max(distance(p.y, q.y), distance(p.z, q.z)))
        }
        return most
    }

    // MARK: The rules

    private static func rules(_ report: inout Report) {
        let none = Lot(ticket: 44)
        report.check(none.stage(0) == .quiet && none.stage(9999) == .quiet && !none.settled(9999), "nothing happens until a lot's called")

        let his = lot(45, 10, glove: 13, reach: 15)
        let stages: [Stage] = [9.99, 10, 14.9, 15, 15.85, 15.87].map {his.stage($0)}
        report.check(stages == [.quiet, .falling, .falling, .reaching, .reaching, .lost], "Treve gets it 0.86 seconds after he moves")

        var first = true
        for k in 0..<100 {
            let late = 0.005 + 0.01*Float(k)
            let race = lot(45, 10, reach: 15, press: 15 + late), should: Stage = late < 0.86 ? .won : .lost
            if race.stage(18) != should {first = false}
        }
        report.check(first, "anybody who presses before that beats him to it")
        report.check(lot(45, 10, reach: 15, press: 15 + 0.86).stage(18) == .lost, "and if it's a dead heat it's his")
        report.check(lot(45, 10, reach: 15, press: 15.4, passed: 15.2).stage(18) == .passed, "whatever happens first is what counts")
        report.check(lot(45, 10, press: 4).stage(9) == .quiet && lot(45, 10, press: 4).stage(10) == .won, "pressing early counts once it's called")

        let hers = lot(45, 10, press: 12), eager = lot(45, 10, press: 10.05)
        func near(_ a: Float?, _ b: Float) -> Bool {a.map {abs($0 - b) < 0.0001} ?? false}
        report.check(his.bell(15.85) == nil && near(his.bell(15.87), 15.86), "the bell goes when his button's down")
        report.check(hers.bell(12.09) == nil && near(hers.bell(12.11), 12.1), "or 0.1 seconds after they press")
        report.check(eager.stage(10.06) == .won && near(eager.bell(11), 10.7), "or when Jo's hand gets there")
        report.check(lot(45, 10, passed: 15).bell(20) == nil, "and not at all if nobody wants it")
        report.check(!his.settled(18.25) && his.settled(18.27) && !eager.settled(12.95) && eager.settled(13.05), "it's settled 2.4 seconds later")

        let fast = lot(45, 10, glove: 13, press: 13.5)
        report.check(!his.bare(14.2) && his.bare(14.3) && his.bare(18) && !his.bare(18.3), "his hand's bare once the glove's off, until it's back in his pocket")
        report.check(!fast.bare(15), "and it stays on if somebody presses first")

        // None of this is allowed to crash, or to draw anybody somewhere silly.
        var stood = true
        let odd: [Float] = [.nan, .infinity, -.infinity, -5, 1e9]
        let seats: [Int] = [.min, 0, 1, 8, 9, 12, 13, .max]
        for a in odd {
            for b in odd {
                let broken = lot(.min, a, glove: b, reach: b, press: a)
                let later = lot(.max, 1, glove: a, reach: b, passed: a)
                for t in odd + [3] {
                    for seat in seats {
                        for pose in [RingPoses.pose(seat, broken, t), RingPoses.pose(seat, later, t)] {
                            for j in Joint.allCases where !(length(pose[j].p) < 3) {stood = false}
                            if !(pose.button >= 0 && pose.button <= 0.012) {stood = false}
                        }
                    }
                }
            }
        }
        report.check(stood, "nonsense times and seats don't break anything")

        let saved = lot(47, 10, glove: 13, reach: 15, press: 15.2, lead: .dace)
        let back = (try? JSONEncoder().encode(saved)).flatMap {try? JSONDecoder().decode(Lot.self, from: $0)}
        report.check(back == saved, "a lot comes back from a save the same")
        let pose = RingPoses.pose(3, saved, 12)
        report.check(pose["forearmL"]?.p == pose[.forearmL].p && pose["hat"] == nil, "parts can be looked up by name")
    }

    // MARK: Time

    private static func timeless(_ report: inout Report) {
        // It's a function of the clock and nothing else, so the order they're
        // asked for in doesn't matter.
        let once = lot(46, 5, glove: 8, reach: 10, press: 10.4)
        var forwards = [V3](), backwards = [V3]()
        for k in 0..<300 {forwards.append(RingPoses.pose(1 + k % 12, once, 0.05*Float(k))[.forearmR].p)}
        for k in (0..<300).reversed() {backwards.append(RingPoses.pose(1 + k % 12, once, 0.05*Float(k))[.forearmR].p)}
        report.check(forwards == Array(backwards.reversed()), "the same moment's always the same")

        // Setting a time early doesn't give it away.
        var tell = Worst()
        for seat in 1...12 {
            for k in 0..<280 {
                let t = 0.05*Float(k)
                var known = Lot(ticket: 46)
                if t >= 5 {known.called = 5}
                if t >= 8 {known.glove = 8}
                if t >= 10 {known.reach = 10}
                if t >= 10.4 {known.press = 10.4}
                let gap = apart(RingPoses.pose(seat, once, t), RingPoses.pose(seat, known, t))
                tell.see(gap, Moment(seat: seat, play: "a planned lot", time: t))
            }
        }
        report.check(tell, under: 0.00001, "nobody knows what's going to happen")

        // Once a lot's settled, it's as if it had never been.
        var trace = Worst()
        for k in 0..<7 {
            let at = 3 + 6.7*Float(k)
            let lots = [lot(44, at, glove: at + 2, reach: at + 4), lot(45, at, reach: at + 2.5), lot(46, at, press: at + 3),
                        lot(47, at, glove: at + 1, reach: at + 3, press: at + 3.6), lot(49, at, press: at + 0.1),
                        lot(50, at, glove: at + 1, passed: at + 1.7), lot(48, at, passed: at + 4, lead: .dace)]
            for old in lots {
                var t = at
                for _ in 0..<2400 where !old.settled(t) {t += 1/120}
                let new = Lot(ticket: 60, lead: old.lead)
                for seat in 1...12 {
                    let gap = apart(RingPoses.pose(seat, old, t), RingPoses.pose(seat, new, t))
                    trace.see(gap, Moment(seat: seat, play: "lot \(old.ticket), called at \(at)", time: t))
                }
            }
        }
        report.check(trace, under: 0.0015, "they've all settled when it says they have")
    }

    // MARK: Cost

    private static func cost(_ report: inout Report) {
        let busy = lot(47, 1, glove: 3, reach: 5)
        var sum: Float = 0
        let start = Date()
        for k in 0..<1000 {
            for seat in 1...12 {sum += RingPoses.pose(seat, busy, 0.009*Float(k))[.head].p.y}
        }
        let each = Date().timeIntervalSince(start)
        report.check(each < 0.5 && sum > 0, String(format: "all twelve take %.4f ms", each))
    }
}
