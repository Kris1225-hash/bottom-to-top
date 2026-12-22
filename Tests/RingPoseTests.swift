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
        motion(&report)
        buttons(&report)
        crowd(&report)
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

    // Where something was seen: who, what was going on, and what the clock said.
    struct Moment {
        var seat = 0, play = ""
        var time: Float = 0
        var text: String {"number \(seat) at \(String(format: "%.3f", time)) s, \(play)"}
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

    // MARK: Sizes

    // One ring of a part: its middle, and how wide and deep it is.
    private struct Row {
        let mid: V3
        let half: V2
        init(_ x: Float, _ y: Float, _ z: Float, _ wide: Float, _ deep: Float) {
            mid = V3(x, y, z)
            half = V2(wide, deep)
        }
    }
    private static func corner(_ k: Int, _ sides: Int) -> V2 {
        let t: Float = tau*(Float(k) + 0.5)/Float(sides)
        return V2(cos(t), sin(t))
    }
    // Points all over a part: its corners, the middles of its flat sides, and
    // the same again in between the rings.
    private static func skin(_ rows: [Row], _ sides: Int, _ steps: Int) -> [V3] {
        var all = [V3]()
        func ring(_ mid: V3, _ half: V2) {
            for k in 0..<sides {
                let a = half*corner(k, sides), b = half*corner(k + 1, sides)
                let c = (a + b)*0.5
                all.append(mid + V3(a.x, 0, a.y))
                all.append(mid + V3(c.x, 0, c.y))
            }
        }
        for i in 1..<rows.count {
            for n in 0..<steps {
                let u = Float(n)/Float(steps)
                ring(lerp(rows[i - 1].mid, rows[i].mid, u), lerp(rows[i - 1].half, rows[i].half, u))
            }
        }
        ring(rows[rows.count - 1].mid, rows[rows.count - 1].half)
        return all
    }

    // The courier's right hand, sleeve and cuff, from the elbow joint. The left's
    // the same with x turned round.
    private static let hand: [V3] = skin([
        Row(0.006, -0.395, 0.042, 0.022, 0.025), Row(0.014, -0.355, 0.054, 0.027, 0.036),
        Row(0.015, -0.295, 0.042, 0.03, 0.038), Row(0.012, -0.232, 0.026, 0.026, 0.03)
    ], 6, 2)
    private static let sleeve: [V3] = skin([
        Row(0.012, -0.232, 0.026, 0.034, 0.038), Row(0.0115, -0.195, 0.023, 0.041, 0.045), Row(0.01, -0.17, 0.02, 0.0385, 0.043),
        Row(0.008, -0.12, 0.014, 0.047, 0.052), Row(0.005, -0.07, 0.009, 0.0465, 0.051), Row(0.0025, -0.03, 0.004, 0.0515, 0.056),
        Row(0, 0.01, 0, 0.0517, 0.0561)
    ], 8, 2)
    private static let cuff: [V3] = skin([
        Row(0.012, -0.242, 0.026, 0.036, 0.04), Row(0.012, -0.222, 0.025, 0.0426, 0.0473),
        Row(0.0115, -0.2, 0.023, 0.0447, 0.0494), Row(0.011, -0.188, 0.022, 0.036, 0.04)
    ], 12, 1)
    private static let arm: [V3] = sleeve + cuff
    // The two halves of the thumb, as balls with a radius in w.
    private static let thumb: [V4] = [
        V4(0.002, -0.265, 0.062, 0.0125), V4(-0.004, -0.29, 0.076, 0.0125), V4(-0.01, -0.315, 0.09, 0.0125),
        V4(-0.011, -0.332, 0.092, 0.011), V4(-0.012, -0.35, 0.094, 0.011)
    ]
    // All of it as balls, for telling one arm from the other.
    private static let balls: [V4] = [
        V4(0.006, -0.39, 0.042, 0.021), V4(0.014, -0.355, 0.054, 0.029), V4(0.015, -0.295, 0.042, 0.033), V4(0.012, -0.235, 0.026, 0.028),
        V4(-0.002, -0.285, 0.073, 0.012), V4(-0.012, -0.35, 0.094, 0.011), V4(0.012, -0.222, 0.025, 0.044), V4(0.0115, -0.195, 0.023, 0.044),
        V4(0.01, -0.17, 0.02, 0.041), V4(0.008, -0.12, 0.014, 0.0495), V4(0.005, -0.07, 0.009, 0.049), V4(0.0025, -0.03, 0.004, 0.0535)
    ]

    // The coat from its waist joint: how high, then the middle, width and depth.
    private static let coat: [V4] = [
        V4(-0.03, 0, 0.18, 0.13), V4(0.05, 0, 0.174, 0.125), V4(0.105, 0.003, 0.164, 0.1175), V4(0.15, 0.005, 0.172, 0.123),
        V4(0.22, 0.009, 0.183, 0.129), V4(0.31, 0.012, 0.191, 0.132), V4(0.42, 0.004, 0.205, 0.126), V4(0.475, 0, 0.2005, 0.114),
        V4(0.508, -0.004, 0.186, 0.103), V4(0.535, -0.007, 0.135, 0.088), V4(0.55, -0.008, 0.085, 0.078)
    ]

    private static func local(_ p: V3, _ b: Basis) -> V3 {
        let d = p - b.p
        return V3(dot(d, b.x), dot(d, b.y), dot(d, b.z))
    }

    // The space between a ball and something. It's less than 0 if they overlap.
    private static func rail(_ p: V3, _ r: Float) -> Float {
        length(V2(p.y - 1.03, p.z - 0.38)) - 0.024 - r
    }
    // `top` is how high the button is now. It's filled in all the way down.
    private static func button(_ p: V3, _ r: Float, _ top: Float) -> Float {
        let out: Float = length(V2(p.x - 0.19, p.z - 0.38)) - 0.055, over: Float = max(p.y - top, 1.03 - p.y)
        if out < 0 && over < 0 {return max(out, over) - r}
        return length(V2(max(out, 0), max(over, 0))) - r
    }
    // A coat from its waist joint, and a head with its nose from its own.
    private static func cloth(_ q: V3) -> Float {
        guard q.y > -0.03 && q.y < 0.55 else {return 1}
        var i = 1
        while i < coat.count - 1 && q.y > coat[i].x {i += 1}
        let a = coat[i - 1], b = coat[i]
        let row = lerp(a, b, (q.y - a.x)/(b.x - a.x))
        let out = V2(q.x, q.z - row.y), k = length(out/V2(row.z, row.w))
        return k < 0.05 ? -0.1 : length(out)*(1 - 1/k)
    }
    private static func face(_ q: V3) -> Float {
        let out = q - V3(0, 0.117, -0.004), k = length(out/V3(0.082, 0.125, 0.098))
        let skull: Float = k < 0.05 ? -0.1 : length(out)*(1 - 1/k)
        return min(skull, distance(q, V3(0, 0.098, 0.112)) - 0.012)
    }

    // MARK: Every frame

    // Plays some lots one after another at 120 frames a second, each of them as
    // soon as the one before has settled.
    private static func play(_ lots: [Lot], _ seat: Int, _ from: Float, _ to: Float, _ visit: (Lot, Pose, Float) -> Void) {
        var n = 0
        for k in 0...Int((to - from)*120) {
            let t = from + Float(k)/120
            while n < lots.count - 1 && lots[n].settled(t) {n += 1}
            visit(lots[n], RingPoses.pose(seat, lots[n], t), t)
        }
    }

    // A whole morning, with every way a lot can go. It takes 62 seconds.
    private static func morning(_ at: Float) -> [Lot] {
        var all = [Lot]()
        all.append(lot(44, at + 4, passed: at + 11))
        all.append(lot(45, at + 15, glove: at + 19, reach: at + 21.3))
        all.append(lot(46, at + 26, press: at + 31))
        all.append(lot(47, at + 35, glove: at + 38.5, reach: at + 40.5, press: at + 41))
        all.append(lot(49, at + 45, reach: at + 48.5))
        all.append(lot(50, at + 53, reach: at + 57, press: at + 57.8))
        return all
    }
    // Lot 48: nobody bids, and then she does. It takes 26 seconds.
    private static func boat(_ at: Float) -> [Lot] {
        [lot(48, at + 3, passed: at + 9, lead: .dace), lot(48, at + 12, press: at + 19, lead: .dace)]
    }

    private static func motion(_ report: inout Report) {
        var watch = Watch()
        func follow(_ name: String, _ lots: [Lot], _ seats: [Int], _ from: Float, _ to: Float) {
            for seat in seats {
                watch.begin(seat, name)
                play(lots, seat, from, to) {watch.see($0, $1, $2)}
            }
        }
        let all = Array(1...12)
        for at: Float in [0, 63.7, 151.2] {follow("the morning from \(at)", morning(at), all, at, at + 62)}
        follow("the boat", boat(10), all, 10, 36)
        follow("a long quiet", [Lot(ticket: 44)], all, 200, 232)
        let rush = [lot(46, 2, reach: 2.2), lot(47, 6, glove: 6, reach: 7.9, press: 8.6),
                    lot(49, 12, reach: 12.1, press: 12.3), lot(50, 16.5, passed: 16.6)]
        follow("a rush", rush, all, 1, 20)

        // Treve beaten to it at every point, with his glove on and off.
        for k in 0..<43 {
            let late = 0.02*Float(k)
            follow("beaten \(late) after he moved", [lot(46, 3, reach: 5.9, press: 5.9 + late)], [8], 5.6, 9.4)
            follow("beaten \(late) after he moved, glove off at 4", [lot(47, 3, glove: 4, reach: 5.9, press: 5.9 + late)], [8], 3.5, 9.4)
        }
        for k in 0..<20 {
            let late = 0.03 + 0.1*Float(k)
            follow("beaten \(late) after he started on his glove", [lot(46, 3, glove: 4, press: 4 + late)], [8], 3.8, 7 + late)
        }
        // And Jo pressing before there's a hand to do it with.
        for k in 0..<17 {
            let soon = 0.05*Float(k)
            follow("a press \(soon) after the call", [lot(45, 3, press: 3 + soon)], [9], 2.5, 6.6 + soon)
        }
        watch.judge(&report)
    }

    // The worst of everything, over every frame it's shown.
    private struct Watch {
        var m = Moment(), tick = 0
        var shape = Worst(), joined = Worst(), knees = Least(), bent = Least(), straight = Worst(), twist = Worst()
        var soles = Least(), standing = Worst(), slid = Worst(), neck = Worst(), turned = Worst()
        var hands = Worst(), body = Worst(), jolt = Worst(), wide = Worst()
        var skin = Least(), cuffs = Least(), coat = Least(), face = Least(), between = Least()
        var pushed = Worst(), resting = Worst()
        var honest = true
        var last = [V3](), before = [V3](), feet = [V3]()

        mutating func begin(_ seat: Int, _ play: String) {
            m.seat = seat
            m.play = play
            last = []
            before = []
            feet = []
        }

        mutating func see(_ lot: Lot, _ f: Pose, _ t: Float) {
            m.time = t
            tick += 1
            for j in Joint.allCases {
                let b = f[j]
                let size = max(abs(length(b.x) - 1), abs(length(b.y) - 1))
                let skew = max(abs(dot(b.x, b.y)), length(cross(b.x, b.y) - b.z))
                shape.see(max(size, skew), m, j.rawValue)
            }
            var points = [V3]()
            for s: Float in [1, -1] {limbs(f, s, &points)}
            points += [f[.armR].p, f[.armL].p, f[.torso].p, f[.head].at(V3(0, 0.1, 0.1))]
            points += [f[.shinR].p, f[.shinL].p, f[.shoeR].at(V3(0, 0, 0.1)), f[.shoeL].at(V3(0, 0, 0.1))]
            moves(points)
            before = last
            last = points
            spine(f)
            stand(f)
            touching(lot, f)
            if tick % 3 == 0 {bodies(f)}
            // Only two of them ever get as far as a button.
            if !(f.button >= 0 && f.button <= 0.012) || (f.button > 0 && m.seat != 8 && m.seat != 9) {honest = false}
        }

        // Everything's joined up, and only bends the way it should.
        private mutating func limbs(_ f: Pose, _ s: Float, _ points: inout [V3]) {
            let r = s > 0, side = r ? "right" : "left"
            let arm = f[r ? Joint.armR : Joint.armL], fore = f[r ? Joint.forearmR : Joint.forearmL]
            let thigh = f[r ? Joint.thighR : Joint.thighL], shin = f[r ? Joint.shinR : Joint.shinL], shoe = f[r ? Joint.shoeR : Joint.shoeL]
            joined.see(distance(f[.torso].at(V3(s*0.228, 0.48, 0)), arm.p), m, r ? "right shoulder" : "left shoulder")
            joined.see(distance(arm.at(V3(s*0.022, -0.29, 0.004)), fore.p), m, r ? "right elbow" : "left elbow")
            joined.see(distance(f[.body].at(V3(s*0.095, 0.91, 0)), thigh.p), m, r ? "right hip" : "left hip")
            joined.see(distance(thigh.at(V3(s*(-0.00285), -0.41, 0.012)), shin.p), m, r ? "right knee" : "left knee")
            joined.see(distance(shin.at(V3(s*(-0.0019), -0.37, -0.012)), shoe.p), m, r ? "right ankle" : "left ankle")

            let a = arm.p, e = fore.p, h = fore.at(V3(s*0.012, -0.3, 0.043))
            let fold: Float = dot(unit(a - e), unit(h - e))
            let angle: Float = acos(clamp(fold, -1, 1))*180/pi
            bent.see(angle, m, side)
            straight.see(angle, m, side)
            // How far the forearm's turned from thumb up, which is 90 at most.
            let hinge = cross(h - e, e - a), level = unit(hinge - fore.y*dot(fore.y, hinge))
            let turn: Float = atan2(dot(cross(level, fore.x), fore.y), dot(level, fore.x))
            twist.see(abs(turn)*180/pi, m, side)

            // How far a knee's in front of a line from the hip to the ankle.
            let top = thigh.p, knee = shin.p, foot = shoe.p
            let down: Float = (top.y - knee.y)/(top.y - foot.y)
            let off = knee - lerp(top, foot, down), ahead = unit(V3(shoe.z.x, 0, shoe.z.z))
            knees.see(dot(off, ahead), m, side)

            points.append(fore.at(V3(s*0.006, -0.395, 0.042)))
            points.append(fore.at(V3(s*(-0.012), -0.35, 0.094)))
            points.append(fore.p)
        }

        private mutating func spine(_ f: Pose) {
            let torso = f[.torso], head = f[.head]
            joined.see(distance(f[.body].at(V3(0, 0.91, 0)), torso.p), m, "waist")
            joined.see(distance(torso.at(V3(0, 0.59, -0.005)), head.p), m, "neck")
            let bow: Float = acos(clamp(dot(torso.y, head.y), -1, 1))
            neck.see(bow*180/pi, m)
            let yaw: Float = atan2(dot(head.z, torso.x), dot(head.z, torso.z))
            turned.see(abs(yaw)*180/pi, m)
        }

        // Nothing jumps. The first six points are on their arms, and the rest are
        // on everything else.
        private mutating func moves(_ points: [V3]) {
            for i in points.indices {wide.see(abs(points[i].x) + 0.057, m)}
            guard before.count == points.count else {return}
            for i in points.indices {
                let step = points[i] - last[i], past = last[i] - before[i]
                let speed = length(step)*120
                if i < 6 {hands.see(speed, m)} else {body.see(speed, m)}
                jolt.see(length(step - past), m, i < 6 ? "arms" : "body")
            }
        }

        // Their weight's always on something, and whatever it's on doesn't slide.
        private mutating func stand(_ f: Pose) {
            var now = [V3](), low = Float.infinity
            for j in [Joint.shoeR, Joint.shoeL] {
                for q in [V3(0, -0.13, -0.106), V3(0, -0.118, 0.186)] {
                    let p = f[j].at(q)
                    now.append(p)
                    low = min(low, p.y)
                    soles.see(p.y, m, j.rawValue)
                }
            }
            standing.see(low, m)
            if feet.count == now.count {
                for i in now.indices where max(now[i].y, feet[i].y) < 0.0005 {
                    slid.see(distance(xz(now[i]), xz(feet[i])), m, i < 2 ? "right" : "left")
                }
            }
            feet = now
        }

        // Hands and sleeves keep out of the rail and the button, and touch them
        // when they're meant to.
        private mutating func touching(_ lot: Lot, _ f: Pose) {
            let top: Float = 1.108 - f.button, dace = lot.lead == .dace
            for s: Float in [1, -1] {
                let r = s > 0, side = r ? "right" : "left"
                let fore = f[r ? Joint.forearmR : Joint.forearmL]
                let pushing = r && f.button > 0
                let dozing = !r && m.seat == 1 && !dace                 // on a sleeve, and the others on a palm
                let holding = (m.seat == 12 && !dace) || (m.seat == 9 && dace && !r)
                let near = max(fore.p.z, fore.at(V3(0, -0.39, 0.042)).z) > 0.26
                if !(near || pushing || dozing || holding) {continue}

                var disc: Float = 1, bar: Float = 1, high: Float = 1, low: Float = 1
                for q in RingPoseTests.hand {
                    let p = fore.at(V3(s*q.x, q.y, q.z))
                    disc = min(disc, RingPoseTests.button(p, 0, top))
                    bar = min(bar, RingPoseTests.rail(p, 0))
                }
                for q in RingPoseTests.thumb {
                    let p = fore.at(V3(s*q.x, q.y, q.z))
                    disc = min(disc, RingPoseTests.button(p, q.w, top))
                    bar = min(bar, RingPoseTests.rail(p, q.w))
                }
                for q in RingPoseTests.arm {
                    let p = fore.at(V3(s*q.x, q.y, q.z))
                    high = min(high, RingPoseTests.button(p, 0, top))
                    low = min(low, RingPoseTests.rail(p, 0))
                }
                skin.see(min(disc, bar), m, side)
                cuffs.see(min(high, low), m, side)
                if pushing {pushed.see(disc, m)}
                if dozing {resting.see(low, m, side)}
                if holding {resting.see(bar, m, side)}
            }
        }

        // Nor do they go through their own coat, their face or each other.
        private mutating func bodies(_ f: Pose) {
            let torso = f[.torso], head = f[.head]
            var out = 0
            for s: Float in [1, -1] {
                let r = s > 0, side = r ? "right" : "left"
                let fore = f[r ? Joint.forearmR : Joint.forearmL]
                // The pockets are in the coat, so it only counts once they're right out.
                let wrist = RingPoseTests.local(fore.at(V3(s*0.012, -0.25, 0.028)), torso)
                let tip = RingPoseTests.local(fore.at(V3(s*0.006, -0.395, 0.042)), torso)
                if distance(wrist, V3(s*0.1256, 0.09, 0.0755)) < 0.12 || RingPoseTests.cloth(tip) < 0.03 {continue}
                out += 1
                var worn: Float = 1, near: Float = 1
                for q in RingPoseTests.hand {
                    let p = fore.at(V3(s*q.x, q.y, q.z))
                    worn = min(worn, RingPoseTests.cloth(RingPoseTests.local(p, torso)))
                    near = min(near, RingPoseTests.face(RingPoseTests.local(p, head)))
                }
                for q in RingPoseTests.arm {
                    let p = fore.at(V3(s*q.x, q.y, q.z))
                    worn = min(worn, RingPoseTests.cloth(RingPoseTests.local(p, torso)))
                    near = min(near, RingPoseTests.face(RingPoseTests.local(p, head)))
                }
                for q in RingPoseTests.thumb {
                    let p = fore.at(V3(s*q.x, q.y, q.z))
                    worn = min(worn, RingPoseTests.cloth(RingPoseTests.local(p, torso)) - q.w)
                    near = min(near, RingPoseTests.face(RingPoseTests.local(p, head)) - q.w)
                }
                coat.see(worn, m, side)
                face.see(near, m, side)
            }
            guard out == 2 else {return}
            let right = f[.forearmR], left = f[.forearmL]
            var space: Float = 1
            for a in RingPoseTests.balls {
                let p = right.at(V3(a.x, a.y, a.z))
                for b in RingPoseTests.balls {
                    space = min(space, distance(p, left.at(V3(-b.x, b.y, b.z))) - a.w - b.w)
                }
            }
            between.see(space, m)
        }

        func judge(_ report: inout Report) {
            print("  \(tick) frames")
            report.check(shape, under: 0.002, "every part's turned and nothing else")
            report.check(joined, under: 0.0005, "their joints stay joined")
            report.check(soles, over: -0.002, "their shoes don't go through the floor")
            report.check(standing, under: 0.0015, "one of them's always on it")
            report.check(slid, under: 0.0006, "and it doesn't slide")
            report.check(knees, over: 0.02, "their knees bend forwards")
            report.check(bent, over: 35, "an elbow only folds as far as it can")
            report.check(straight, under: 168, "and never locks straight")
            report.check(twist, under: 90, "their forearms only turn as far as they can")
            report.check(neck, under: 42, "their heads only nod as far as they can")
            report.check(turned, under: 65, "and only turn as far as they can")
            report.check(hands, under: 3.4, "arm speed in m/s")
            report.check(body, under: 1.5, "body speed in m/s")
            report.check(jolt, under: 0.006, "nothing jolts, whatever happens and whenever")
            report.check(wide, under: 0.62, "everybody keeps to their own station")
            report.check(skin, over: -0.0025, "their hands don't go through the rail or the button")
            report.check(cuffs, over: -0.0025, "or their sleeves")
            report.check(coat, over: -0.0025, "or either of them through their coat")
            report.check(face, over: -0.0025, "or their face")
            report.check(between, over: -0.0025, "or each other")
            report.check(honest, "a button only moves for number eight and number nine")
            report.check(pushed, under: 0.0035, "and only with a hand on it")
            report.check(resting, under: 0.0035, "anybody who's leaning on the rail is touching it")
        }
    }

    // MARK: The two that matter

    // How long after `from` a button's all the way down, and how long it's held.
    private static func pressed(_ seat: Int, _ lot: Lot, _ from: Float) -> (after: Float, held: Float)? {
        var first: Float?, last: Float = 0
        for k in 0..<3500 {
            let t = 0.001*Float(k)
            if RingPoses.pose(seat, lot, from + t).button < 0.01199 {continue}
            if first == nil {first = t}
            last = t
        }
        guard let after = first else {return nil}
        return (after, last - after)
    }

    private static func buttons(_ report: inout Report) {
        // Treve goes for it, without taking his glove off and then with.
        var early = Least(), late = Worst(), high = Least(), hang = Least(), held = Least()
        for his in [lot(45, 3, reach: 6), lot(45, 3, glove: 4, reach: 6)] {
            let m = Moment(seat: 8, play: his.glove == nil ? "glove on" : "glove off", time: 6)
            let press = pressed(8, his, 6)
            early.see(press?.after ?? -1, m)
            late.see(press?.after ?? 99, m)
            held.see(press?.held ?? 0, m)
            var top: Float = 0, up: Float = 0
            for k in 0..<860 {
                let y = RingPoses.pose(8, his, 6 + 0.001*Float(k))[.forearmR].at(V3(0.006, -0.395, 0.042)).y
                top = max(top, y)
                if y > 1.2 {up += 0.001}
            }
            high.see(top, m)
            hang.see(up, m)
        }
        report.check(early, over: 0.85, "Treve's button isn't down before 0.86 seconds")
        report.check(late, under: 0.861, "and then it is")
        report.check(high, over: 1.27, "his fingertips go well up first")
        report.check(hang, over: 0.3, "for long enough to be seen")
        report.check(held, over: 0.5, "and he keeps it down for a moment")

        // However late he's beaten he never gets there, and he's home in time.
        var near = Worst(), almost = Worst(), home = Worst()
        for k in 0..<43 {
            let after = 0.02*Float(k), m = Moment(seat: 8, play: "beaten \(after) after he moved", time: 6)
            for race in [lot(46, 3, reach: 6, press: 6 + after), lot(46, 3, glove: 4, reach: 6, press: 6 + after)] {
                for n in 0..<300 {
                    let down = RingPoses.pose(8, race, 6 + 0.01*Float(n)).button
                    if after < 0.79 {near.see(down, m)}
                    almost.see(down, m)
                }
                let end = 6 + after + 2.41
                home.see(apart(RingPoses.pose(8, race, end), RingPoses.pose(8, Lot(ticket: 47), end)), m)
            }
        }
        report.check(near, under: 0.002, "if he's beaten by 0.07 seconds he hardly touches it")
        report.check(almost, under: 0.0119, "and it's never right down, however close he was")
        report.check(home, under: 0.0015, "his hand's back in his pocket by the time it's settled")

        // Jo gets there when the bell says, wherever their hand was.
        var soon = Least(), slow = Worst(), rung = Worst(), kept = Least()
        for k in 0..<40 {
            let after = k < 20 ? 0.05*Float(k) : 0.45*Float(k - 18), t = 3 + after
            let m = Moment(seat: 9, play: "a press \(after) after the call", time: t)
            let win = lot(45, 3, press: t), press = pressed(9, win, t)
            let bell = (win.bell(t + 3) ?? 99) - t, down = press?.after ?? 99
            soon.see(down, m)
            slow.see(down - max(0.1, 0.7 - after), m)
            rung.see(abs(down - bell), m)
            kept.see(press?.held ?? 0, m)
        }
        report.check(soon, over: 0.09, "number nine's button takes 0.1 seconds")
        report.check(slow, under: 0.0015, "and never longer once there's a hand over it")
        report.check(rung, under: 0.006, "it's down when the bell goes")
        report.check(kept, over: 0.5, "and it's held for a moment")

        // Dace has her thumb on it from the start, and leaves it there.
        var thumbs = Worst(), sunk = Least()
        let hers = boat(10)
        play(hers, 9, 10, 36) {_, pose, t in
            let p = pose[.forearmR].at(V3(-0.012, -0.35, 0.094)), m = Moment(seat: 9, play: "the boat", time: t)
            thumbs.see(button(p, 0.011, 1.108 - pose.button), m)
            sunk.see(button(p, 0.011, 1.108 - pose.button), m)
        }
        report.check(thumbs, under: 0.0035, "Dace's thumb never leaves the button")
        report.check(sunk, over: -0.0025, "or goes through it")
        let won = pressed(9, hers[1], 29)
        report.check(won.map {$0.after < 0.101 && $0.held > 1} ?? false, "she presses in 0.1 seconds, and she's slow to let it go")
    }

    // MARK: The row

    // How far round somebody's looking, with their right as positive.
    private static func look(_ seat: Int, _ lot: Lot, _ t: Float) -> Float {
        let z = RingPoses.pose(seat, lot, t)[.head].z
        return atan2(z.x, z.z)
    }
    // How far either of their wrists is from its pocket.
    private static func out(_ pose: Pose) -> Float {
        let r = pose[.forearmR].at(V3(0.012, -0.25, 0.028)), l = pose[.forearmL].at(V3(-0.012, -0.25, 0.028))
        let torso = pose[.torso]
        return max(distance(r, torso.at(V3(0.1256, 0.09, 0.0755))), distance(l, torso.at(V3(-0.1256, 0.09, 0.0755))))
    }

    private static func crowd(_ report: inout Report) {
        // Lot 48. Every hand in the ring's in a pocket but hers.
        var pockets = Worst(), busy = Set<Int>()
        for seat in 1...12 where seat != 9 {
            play(boat(10), seat, 10, 36) {_, pose, t in
                pockets.see(out(pose), Moment(seat: seat, play: "the boat", time: t))
            }
            for k in 0..<320 where out(RingPoses.pose(seat, Lot(ticket: 44), 0.1*Float(k))) > 0.12 {busy.insert(seat)}
        }
        report.check(pockets, under: 0.003, "every hand but Dace's is in a pocket for lot 48")
        report.check(busy.count >= 6, "and on an ordinary lot \(busy.count) of the others have one out")

        var to = Least(), shoes = Worst(), gloved = Least(), hand = Least()
        for ticket in 44...50 {
            let at = 7.3*Float(ticket - 43)
            let hers = lot(ticket, at, glove: at + 3, reach: at + 4.9, press: at + 5.6)
            let his = lot(ticket, at, glove: at + 3, reach: at + 4.9)
            let boat = lot(48, at, press: at + 5, lead: .dace)
            for seat in 1...12 where seat != 9 {
                let way: Float = seat < 9 ? 1 : -1, back: Float = seat < 8 ? 1 : -1
                func see(_ least: inout Least, _ way: Float, _ lot: Lot, _ t: Float, _ play: String) {
                    least.see(way*look(seat, lot, t), Moment(seat: seat, play: "\(play), lot \(ticket)", time: t))
                }
                see(&to, way, hers, at + 6.9, "after nine's won")
                see(&to, way, boat, at + 6.3, "after Dace has won")
                see(&to, way, boat, at + 11, "long after Dace has won")
                if seat == 8 {continue}
                let t = at + 5.76 + 1.25
                shoes.see(abs(look(seat, his, t)), Moment(seat: seat, play: "after Treve's won lot \(ticket)", time: t))
                if seat == 1 {continue}
                see(&gloved, back, his, at + 4.2, "after his glove's off")
                if seat > 3 {see(&hand, back, his, at + 5.65, "while he's going for it")}
            }
        }
        report.check(to, over: 0.9, "when number nine wins they all turn round")
        report.check(shoes, under: 0.3, "when it's Treve nobody looks at him")
        report.check(gloved, over: 0.7, "they all look when his glove comes off")
        report.check(hand, over: 0.9, "and the near ones look when he goes for it")

        // Number one sleeps through everything but Treve losing, and then looks
        // the wrong way first.
        var asleep = Worst(), wrong = Worst(), right = Least()
        for k in 0..<12 {
            let at = 2 + 1.7*Float(k), m = Moment(seat: 1, play: "called at \(at)", time: at)
            for dull in [lot(45, at, glove: at + 1, reach: at + 3), lot(44, at, passed: at + 4)] {
                for n in 0..<80 {asleep.see(abs(look(1, dull, at + 0.1*Float(n))), m)}
            }
            let win = lot(46, at, press: at + 3)
            wrong.see(look(1, win, at + 3.55), m)
            right.see(look(1, win, at + 4.4), m)
        }
        report.check(asleep, under: 0.3, "number one sleeps through all of it")
        report.check(wrong, under: -0.6, "wakes up if Treve's beaten, and looks the wrong way")
        report.check(right, over: 0.8, "and then the right way")

        // Number ten's hand gets close, at a different moment every lot.
        var times = [Float](), close = Worst(), shy = Least()
        for ticket in 44...50 {
            let ordinary = lot(ticket, 5)
            var first: Float?, best: Float = 1
            for k in 0..<500 {
                let t = 5 + 0.01*Float(k), pose = RingPoses.pose(10, ordinary, t)
                let far = distance(pose[.forearmR].at(V3(0.006, -0.395, 0.042)), V3(0.19, 1.108, 0.38))
                best = min(best, far)
                if far < 0.14 && first == nil {first = t}
            }
            close.see(best, Moment(seat: 10, play: "lot \(ticket)", time: first ?? 0))
            shy.see(best, Moment(seat: 10, play: "lot \(ticket)", time: first ?? 0))
            times.append(first ?? 0)
        }
        let spread = (times.max() ?? 0) - (times.min() ?? 0)
        report.check(close, under: 0.12, "number ten very nearly has a go")
        report.check(shy, over: 0.05, "but not quite")
        report.check(spread > 0.3, "at a different moment every lot, \(String(format: "%.2f", spread)) s apart")

        // Nobody's a copy of anybody else.
        var twins = Least()
        for a in 1..<12 {
            for b in (a + 1)...12 {
                var sum: Float = 0
                for k in 0..<64 {
                    let t = 0.5*Float(k), quiet = Lot(ticket: 44)
                    sum += apart(RingPoses.pose(a, quiet, t), RingPoses.pose(b, quiet, t))/64
                }
                twins.see(sum, Moment(seat: a, play: "next to number \(b)", time: 0))
            }
        }
        report.check(twins, over: 0.03, "no two of them stand the same")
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
