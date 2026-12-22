import Foundation
import simd

// Checks for Doo.swift. They need nothing from the game except V2 and V3, and
// they only use what the game can read: the pilots get no more than a player.
//
// DooTests.run() prints a line for each check and returns how many failed.

// One tick of a player's hands.
struct DooHand: Equatable {
    var steer: Float = 0
    var pitch: Float = 0
    var call = false
}

// Plays like somebody on the quay. It's handed the two birds as they were last
// drawn and reacts a fifth of a second late. It never sees the stage, the bond
// or the captions. It finds the sign in the wings.
struct DooSightPilot {
    enum Hands: String, CaseIterable {case stick, keys}
    private struct Late {
        let due: Float
        let hand: DooHand
    }

    let hands: Hands
    let calls: Bool
    private var clock: Float = 0
    private var width: Float = 12       // how wide Tam's bird has been flying
    private var waiting = false         // going wide to let it come round
    private var matched: Float = 0      // seconds the two have beaten as one
    private var called = false
    private var held = DooHand()
    private var queue: [Late] = []

    init(_ hands: Hands, calls: Bool = true) {
        self.hands = hands
        self.calls = calls
    }

    mutating func fly(_ mine: Doo.Bird, _ theirs: Doo.Bird, _ dt: Float) -> DooHand {
        clock += dt
        queue.append(Late(due: clock + 0.2, hand: decide(mine, theirs, dt)))
        var call = false
        while let next = queue.first, next.due <= clock + 0.0001 {
            held = next.hand
            call = call || next.hand.call
            queue.removeFirst()
        }
        return DooHand(steer: held.steer, pitch: held.pitch, call: call)
    }

    private mutating func decide(_ mine: Doo.Bird, _ theirs: Doo.Bird, _ dt: Float) -> DooHand {
        var hand = DooHand()
        if mine.perched || theirs.perched {return hand}
        let a = hypot(mine.p.x, mine.p.z)
        let b = hypot(theirs.p.x, theirs.p.z)
        if b < 17 {width += (b - width)*min(1, dt/2)}

        // How far round in front of mine the other one is, -pi to pi.
        let turn = atan2(theirs.p.z, theirs.p.x) - atan2(mine.p.z, mine.p.x)
        let lead = atan2(sin(turn), cos(turn))
        let gap = lead*(a + b)*0.5
        var goal: Float
        if abs(gap) < 7 {
            // Same circle as the other bird. Slightly inside it to catch up,
            // slightly outside to drop back.
            goal = b - DooSightPilot.limit(gap*0.5, 2.5)
        } else {
            // Whichever way round looks quicker, at about 9 m/s each.
            let front = lead < 0 ? lead + 2*Float.pi : lead
            let rate = 9/width
            let chase = front/max(0.03, 1 - rate)
            let wait = (2*Float.pi - front)/max(0.03, rate - 0.51)
            waiting = waiting ? wait < chase*1.4 : wait*1.4 < chase
            goal = waiting ? 17.5 : 8.8
        }
        hand.steer = DooSightPilot.limit((goal - a)/2, 1)
        if theirs.p.y > 6 {
            let up = theirs.p.y - mine.p.y
            hand.pitch = DooSightPilot.limit((up - DooSightPilot.limit(up, 1))/0.8, 1)
        }
        if hands == .keys {
            hand.steer = DooSightPilot.key(hand.steer)
            hand.pitch = DooSightPilot.key(hand.pitch)
        }

        matched = DooSightPilot.sign(mine, theirs) ? matched + dt : 0
        if calls && !called && matched > 0.3 {
            hand.call = true
            called = true
        }
        return hand
    }

    // Near each other, on the same slow, deep beat.
    static func sign(_ a: Doo.Bird, _ b: Doo.Bird) -> Bool {
        distance(a.p, b.p) < 11 && oneBeat(a, b)
    }
    static func oneBeat(_ a: Doo.Bird, _ b: Doo.Bird) -> Bool {
        let deep = a.amplitude > 1 && b.amplitude > 1
        return deep && cos(a.phase - b.phase) > 0.9
    }
    private static func limit(_ x: Float, _ most: Float) -> Float {min(max(x, -most), most)}
    private static func key(_ x: Float) -> Float {abs(x) < 0.4 ? 0 : (x > 0 ? 1 : -1)}
}

// Plays from the captions alone, a quarter of a second behind them, as
// somebody who can't follow the birds would.
struct DooListener {
    private var next = Doo.Cue.watch
    private var heard = Doo.Cue.watch
    private var since: Float = 0

    mutating func fly(_ cue: Doo.Cue, _ dt: Float) -> DooHand {
        if cue != next {
            next = cue
            since = 0
        }
        since += dt
        var hand = DooHand()
        if since >= 0.25 && heard != next {
            heard = next
            hand.call = heard == .call
        }
        switch heard {
        case .tighten: hand.steer = -1
        case .widen: hand.steer = 1
        case .climb: hand.pitch = 1
        case .sink: hand.pitch = -1
        case .watch, .hold, .call, .still: break
        }
        return hand
    }
}

enum DooTests {
    static let tick: Float = 1.0/60
    static let home = V2(0, -31.66)         // where the player starts
    typealias Check = (Bool, String) -> Void

    @discardableResult static func run() -> Int {
        var failed = 0
        func check(_ ok: Bool, _ what: String) {
            print((ok ? "ok    " : "FAIL  ") + what)
            if !ok {failed += 1}
        }
        launching(check)
        steering(check)
        envelope(check)
        winning(check)
        listening(check)
        losing(check)
        crowding(check)
        timing(check)
        print(failed == 0 ? "PASS • flying a doo" : "\(failed) doo checks failed")
        return failed
    }

    // MARK: Fixtures

    // Steps a flight and keeps the worst of everything it sees.
    private struct Watcher {
        var doo: Doo
        var label = ""
        var lowest: Float = 99
        var highest: Float = 0
        var outmost: Float = 0          // furthest north or south
        var sideways: Float = 0         // and east or west
        var fastest: Float = 0
        var jolt: Float = 0             // most the velocity changed in a tick
        var otherJolt: Float = 0        // the same for Tam's bird
        var lean: Float = 0
        var apart: Float = 99           // closest they came clear of the boards
        var closest: Float = 99         // and anywhere at all
        var glance: Float = 0           // fastest the camera point moves, radians a second
        var sane = true
        var falseSign: Float = 0        // longest the wings matched without meaning it
        var missedSign = false          // in step, but it didn't look like it
        var strayed: Float = 0          // longest it stayed in step while apart
        var quickest: Float = 99        // shortest a caption stayed up while circling
        var control: Float?             // when the player could steer
        var sign: Float?                // when the wings first fell in step
        var called: Float?              // when somebody called
        var ended: Float?
        private var matched: Float = 0
        private var inStep: Float = 0   // seconds this time
        private var astray: Float = 0
        private var out: Float = 9      // seconds since last in step
        private var shown: Float = 9    // seconds this caption has been up

        init(_ doo: Doo, _ label: String = "") {
            self.doo = doo
            self.label = label
        }

        // How long it was in step when somebody called.
        var waited: Float {inStep}

        mutating func step(_ hand: DooHand, _ player: V2 = DooTests.home, _ moving: Bool = false) {
            let dt = DooTests.tick
            let old = doo
            doo.step(dt, hand.steer, hand.pitch, hand.call, player, moving)
            look(old.first, doo.first, dt)
            look(old.second, doo.second, dt)
            jolt = max(jolt, length(doo.first.velocity - old.first.velocity))
            otherJolt = max(otherJolt, length(doo.second.velocity - old.second.velocity))
            let between = distance(doo.first.p, doo.second.p)
            closest = min(closest, between)
            if DooTests.clear(doo.first) && DooTests.clear(doo.second) {apart = min(apart, between)}

            let eye = V3(DooTests.home.x, 1.65, DooTests.home.y)
            let a = old.focus - eye
            let b = doo.focus - eye
            glance = max(glance, atan2(length(cross(a, b)), dot(a, b))/dt)

            if doo.stage == .circling && control == nil {control = doo.clock}
            if doo.stage == .landing && called == nil {called = doo.clock}
            if doo.stage == .over && ended == nil {ended = doo.clock}
            signs(old.stage, dt)
            captions(old, dt)
        }

        private mutating func signs(_ before: Doo.Stage, _ dt: Float) {
            let looks = DooSightPilot.sign(doo.first, doo.second)
            if doo.stage == .inStep {
                if sign == nil {sign = doo.clock}
                inStep = before == .inStep ? inStep + dt : 0
                out = 0
                matched = 0
                if inStep > 0.9 && !DooSightPilot.oneBeat(doo.first, doo.second) {missedSign = true}
                astray = looks ? 0 : astray + dt
                if inStep > 0.9 {strayed = max(strayed, astray)}
            } else if doo.stage == .circling {
                astray = 0
                out += dt
                matched = looks && out > 0.5 ? matched + dt : 0
                falseSign = max(falseSign, matched)
            }
        }
        private mutating func captions(_ old: Doo, _ dt: Float) {
            shown += dt
            guard doo.cue != old.cue else {return}
            if old.stage == .circling && doo.stage == .circling && old.cue != .call {
                quickest = min(quickest, shown)
            }
            shown = 0
        }
        private mutating func look(_ old: Doo.Bird, _ new: Doo.Bird, _ dt: Float) {
            let moved = new.p - old.p
            lowest = min(lowest, new.p.y)
            highest = max(highest, new.p.y)
            outmost = max(outmost, abs(new.p.z))
            sideways = max(sideways, abs(new.p.x))
            fastest = max(fastest, length(moved)/dt)
            lean = max(lean, abs(new.bank))
            // Its velocity has to be the way it really went.
            if !(length(new.velocity*dt - moved) < 0.002) {sane = false}
            let parts: [Float] = [new.p.x, new.p.y, new.p.z, new.yaw, new.pitch, new.bank]
            if !parts.allSatisfy({$0.isFinite}) || abs(new.pitch) > 1.3 {sane = false}
            if !(new.phase >= 0 && new.phase < 6.3) {sane = false}
            if !(new.amplitude > -0.01 && new.amplitude < 1.3) {sane = false}
            if !(new.feet > -0.01 && new.feet < 1.01) {sane = false}
            if !(new.fold > -0.01 && new.fold < 1.01) {sane = false}
        }
    }

    private static func clear(_ bird: Doo.Bird) -> Bool {
        distance(bird.p, Doo.senga) > 5.5 && distance(bird.p, Doo.tam) > 5.5
    }
    private static func radius(_ bird: Doo.Bird) -> Float {hypot(bird.p.x, bird.p.z)}
    // How far round the ring b is in front of a, in radians.
    private static func lead(_ a: Doo.Bird, _ b: Doo.Bird) -> Float {
        let turn = atan2(b.p.z, b.p.x) - atan2(a.p.z, a.p.x)
        return atan2(sin(turn), cos(turn))
    }
    private static func short(_ x: Float) -> String {String(format: "%.2f", x)}
    private static func list(_ names: [String]) -> String {
        names.isEmpty ? "" : ": " + names.prefix(5).joined(separator: ", ")
    }

    // A flight up to the moment the player can steer.
    private static func ready(_ wins: Int) -> Doo {
        var doo = Doo(wins: wins)
        while doo.stage == .launch && doo.clock < 10 {
            doo.step(tick, 0, 0, false, home, false)
        }
        return doo
    }
    private static func holding(_ doo: Doo, _ steer: Float, _ pitch: Float,
                                _ seconds: Float) -> Doo {
        var copy = doo
        for _ in 0..<Int((seconds*60).rounded()) {
            copy.step(tick, steer, pitch, false, home, false)
        }
        return copy
    }
    // The pilot plays it to the end while the player stands or walks about.
    private static func piloted(_ wins: Int, _ hands: DooSightPilot.Hands, calls: Bool = true,
                                _ player: (Doo) -> (V2, Bool) = {_ in (V2(0, -31.66), false)}) -> Watcher {
        var watch = Watcher(Doo(wins: wins), "\(hands.rawValue) \(wins)")
        var pilot = DooSightPilot(hands, calls: calls)
        while watch.ended == nil && watch.doo.clock < 70 {
            let doo = watch.doo
            let (at, moving) = player(doo)
            watch.step(pilot.fly(doo.first, doo.second, tick), at, moving)
        }
        return watch
    }

    // MARK: Going up

    private static func launching(_ check: Check) {
        let doo = Doo(wins: 0)
        let placed = doo.first.p == V3(0, 2.48, -28.28) && doo.second.p == V3(0, 2.48, 28.28)
        check(placed, "both birds start on their own boards")
        let sitting = doo.first.perched && doo.first.feet == 1 && doo.first.fold == 1
        check(sitting && doo.stage == .launch && doo.outcome == nil,
              "they start with feet down, wings folded and nothing decided")

        var habits = Set<Doo.Rival.Habit>()
        var coats = Set<Doo.Plumage>([doo.first.plumage])
        for wins in 0..<6 {
            let other = Doo(wins: wins)
            habits.insert(other.rival.habit)
            coats.insert(other.second.plumage)
        }
        check(habits.count == 6 && coats.count == 7,
              "Tam's first six birds all look and fly differently, and none looks like Senga's")
        let patience = [0, 4, 8, 50].map {Doo(wins: $0).rival.patience}
        check(patience == [4, 3, 2, 2], "Tam waits 4 s at first, 2 s in the end")
        let odd = [Int.min, -3, Int.max].map {Doo(wins: $0).rival.patience}
        check(odd == [4, 4, 2], "a silly number of wins still gives a flight")

        var watch = Watcher(doo)
        while watch.doo.stage == .launch && watch.doo.clock < 10 {
            watch.step(DooHand(steer: 1, pitch: 1, call: true))
        }
        let up = watch.doo.clock
        check(watch.doo.stage == .circling && watch.doo.outcome == nil,
              "the key that sends them up can't call them straight back")
        check(up > 2.5 && up < 5, "the player can steer after \(short(up)) s")
        for _ in 0..<180 {watch.step(DooHand())}
        let bird = watch.doo.first
        check(bird.feet < 0.05 && bird.fold < 0.05 && !bird.perched,
              "on the ring its feet are tucked and its wings are open")
        check(bird.bank > 0.4 && bird.bank < 0.75, "it leans into the turn")
    }

    // MARK: Control

    private static func steering(_ check: Check) {
        let doo = ready(0)
        let level = holding(doo, 0, 0, 2).first
        let still = abs(radius(level) - radius(doo.first)) < 0.05
        check(still && abs(level.p.y - doo.first.p.y) < 0.05,
              "hands off, it keeps its circle and its height")

        let tight = holding(doo, -1, 0, 2).first
        check(radius(tight) < radius(level) - 3 && lead(level, tight) > 0.2,
              "steering in makes a tighter circle and gains ground")
        let wide = holding(doo, 1, 0, 2).first
        check(radius(wide) > radius(level) + 3 && lead(level, wide) < -0.12,
              "steering out makes a wider circle and drops back")
        // Moving out or in takes extra lean, so each circle settles first. At
        // 9 m/s there's only one right angle for each.
        let settled = [-1, 0, 1].map {holding(doo, Float($0), 0, 4).first}
        let right = settled.allSatisfy {abs($0.bank - atan(81/(9.81*radius($0)))) < 0.02}
        check(right && settled[0].bank > settled[1].bank && settled[1].bank > settled[2].bank,
              "the tighter the circle, the more it leans, and by the right amount")
        check(holding(doo, 0, 1, 2).first.p.y > level.p.y + 2.5, "pitch up climbs")
        check(holding(doo, 0, -1, 2).first.p.y < level.p.y - 2, "pitch down sinks")

        let far = holding(doo, 1, 1, 8).first
        let near = holding(doo, -1, -1, 8).first
        check(abs(radius(far) - Doo.outer) < 0.1 && abs(far.p.y - Doo.high) < 0.1,
              "it stops at the widest and highest")
        check(abs(radius(near) - Doo.inner) < 0.1 && abs(near.p.y - Doo.low) < 0.1,
              "it stops at the tightest and lowest")

        let full = radius(doo.first) - radius(holding(doo, -1, 0, 1).first)
        let half = radius(doo.first) - radius(holding(doo, -0.5, 0, 1).first)
        check(half > full*0.3 && half < full*0.75, "half a stick is about half the change")
        check(holding(doo, 9, -9, 1) == holding(doo, 1, -1, 1), "oversized input is just full input")
        check(holding(doo, .nan, .infinity, 1) == holding(doo, 0, 0, 1), "broken input is no input")
    }

    // MARK: Limits

    private enum Script: String, CaseIterable {
        case idle, tight, wide, high, low, tightHigh, wideLow
        case flutter, sweep, noise, ram, saw
        case callAtOnce, callSpam, crowdSenga, crowdTam, pacing

        // The same number always gives the same answer.
        private static func dice(_ n: Int) -> Float {
            var seed = UInt64(truncatingIfNeeded: n) &* 0x9E37_79B9_7F4A_7C15
            seed ^= seed >> 29
            seed = seed &* 0xBF58_476D_1CE4_E5B9
            return Float((seed >> 40) & 0xFF_FFFF)/8_388_608 - 1
        }
        func hand(_ n: Int, _ doo: Doo) -> DooHand {
            let noisy = DooHand(steer: Script.dice(n/15), pitch: Script.dice(n/15 + 5000))
            switch self {
            case .idle, .crowdSenga, .crowdTam, .pacing, .callAtOnce:
                return DooHand(call: self != .idle && doo.stage == .circling)
            case .tight: return DooHand(steer: -1)
            case .wide: return DooHand(steer: 1)
            case .high: return DooHand(pitch: 1)
            case .low: return DooHand(pitch: -1)
            case .tightHigh: return DooHand(steer: -1, pitch: 1)
            case .wideLow: return DooHand(steer: 1, pitch: -1)
            case .flutter: return DooHand(steer: n%2 == 0 ? 1 : -1, pitch: n%3 == 0 ? 1 : -1)
            case .sweep: return DooHand(steer: (n/40)%2 == 0 ? 1 : -1, pitch: (n/55)%2 == 0 ? 1 : -1)
            case .noise: return noisy
            case .callSpam: return DooHand(steer: noisy.steer, pitch: noisy.pitch, call: true)
            case .ram, .saw:
                // Always straight at the other bird. Sawing climbs and dives
                // right through it too, a second each way.
                let a = doo.first
                let b = doo.second
                let gap = DooTests.lead(a, b)*12
                let out = DooTests.radius(b) - gap - DooTests.radius(a)
                var height = b.p.y
                if self == .saw {height += (n/60)%2 == 0 ? 2.5 : -2.5}
                return DooHand(steer: min(max(out, -1), 1), pitch: height > a.p.y ? 1 : -1)
            }
        }
        func player(_ n: Int) -> (V2, Bool) {
            switch self {
            case .crowdSenga: return (V2(0.4, -29.4), true)
            case .crowdTam: return (V2(-0.4, 29.4), true)
            case .pacing: return (DooTests.home, (n/30)%2 == 0)
            default: return (DooTests.home, false)
            }
        }
    }

    private static func envelope(_ check: Check) {
        var flights: [Watcher] = []
        for wins in Array(0..<12) + [1000] {
            for script in Script.allCases {
                var watch = Watcher(Doo(wins: wins), "\(script.rawValue) \(wins)")
                var n = 0
                while watch.ended == nil && n < 70*60 {
                    let (at, moving) = script.player(n)
                    watch.step(script.hand(n, watch.doo), at, moving)
                    n += 1
                }
                flights.append(watch)
            }
            // Both birds on one board, with somebody in the way the whole time.
            var crowded = piloted(wins, .stick) {_ in (V2(0.4, -29.4), true)}
            crowded.label = "crowded \(wins)"
            var silent = piloted(wins, .keys, calls: false)
            silent.label = "silent \(wins)"
            // The same after a loss, with somebody waiting at Tam's.
            var chased = piloted(wins, .stick, calls: false) {_ in (V2(-0.4, 29.4), true)}
            chased.label = "chased \(wins)"
            flights += [crowded, silent, chased]
        }
        let rules: [(String, (Watcher) -> Bool)] = [
            ("every flight is over within 65 s", {($0.ended ?? 99) <= 65}),
            ("no bird goes below a board, so never near the water", {$0.lowest >= 2.479}),
            ("no bird goes behind a board, where the lofts are", {$0.outmost <= 28.281}),
            ("they stay within 22 m of the middle and under 21 m", {$0.sideways <= 22 && $0.highest <= 21}),
            ("nothing teleports: never over 18 m/s", {$0.fastest <= 18}),
            ("the player's bird never jolts", {$0.jolt <= 0.9}),
            ("Tam's bird never jolts either, even when it's rammed", {$0.otherJolt <= 2}),
            ("no bird leans past 55 degrees", {$0.lean <= 0.96}),
            ("there's room between them in the air", {$0.apart >= 1.34}),
            ("they never touch, even sharing a board", {$0.closest >= 0.45}),
            ("a camera on `focus` never swings faster than 30 degrees a second", {$0.glance <= 0.53}),
            ("poses stay sensible and velocity is true", {$0.sane}),
            ("the wings never give a false sign", {$0.falseSign <= 0.2}),
            ("in step always looks in step", {!$0.missedSign}),
            ("they don't stay in step once they've parted", {$0.strayed <= 2}),
            ("captions stay up long enough to read", {$0.quickest >= 0.38})
        ]
        for (name, holds) in rules {
            let bad = flights.filter {!holds($0)}.map {$0.label}
            check(bad.isEmpty, name + list(bad))
        }
        // For tuning. These are the worst of all the flights above.
        let apart = flights.map {$0.apart}.min() ?? 0
        let closest = flights.map {$0.closest}.min() ?? 0
        let jolt = flights.map {$0.jolt}.max() ?? 0
        let rough = flights.max {$0.otherJolt < $1.otherJolt}
        let other = short(rough?.otherJolt ?? 0) + " m/s (" + (rough?.label ?? "") + ")"
        let longest = flights.compactMap {$0.ended}.max() ?? 0
        print("      \(flights.count) flights. Closest \(short(apart)) m in the air, \(short(closest)) m at a board. "
              + "Jolts \(short(jolt)) and \(other). Longest \(short(longest)) s.")

        let early = flights.filter {$0.label.hasPrefix("call")}
        let alone = early.allSatisfy {
            $0.doo.outcome == .alone && $0.doo.first.p == Doo.senga && $0.doo.second.p == Doo.tam
        }
        check(alone, "called too early or by mashing the key, each bird goes home to its own board")
    }

    // MARK: Winning

    private static func winning(_ check: Check) {
        let guest = Doo.senga - V3(Doo.berth, 0, 0)
        for hands in DooSightPilot.Hands.allCases {
            var lost: [String] = []
            var slow: [String] = []
            var times: [String] = []
            for wins in 0..<12 {
                let watch = piloted(wins, hands)
                let doo = watch.doo
                let landed = doo.first.p == Doo.senga && doo.second.p == guest
                if doo.outcome != .won || !landed || doo.shoos != 0 {lost.append("\(wins)")}
                let took = (watch.sign ?? 99) - (watch.control ?? 0)
                if took < 5 || took > 30 {slow.append("\(wins) took \(short(took)) s")}
                times.append(String(format: "%.0f", took))
            }
            check(lost.isEmpty, "a watching player wins all twelve with \(hands.rawValue)" + list(lost))
            check(slow.isEmpty, "with \(hands.rawValue), catching up takes 5 to 30 s" + list(slow))
            print("      seconds to fall in step: " + times.joined(separator: " "))
        }
    }

    private static func listening(_ check: Check) {
        var lost: [String] = []
        var firsts = Set<Doo.Cue>()
        for wins in 0..<6 {
            var watch = Watcher(Doo(wins: wins))
            var listener = DooListener()
            var first: Doo.Cue?
            while watch.ended == nil && watch.doo.clock < 70 {
                let cue = watch.doo.cue
                if first == nil && (cue == .tighten || cue == .widen) {first = cue}
                watch.step(listener.fly(cue, tick))
            }
            if watch.doo.outcome != .won {lost.append("\(watch.doo.rival.habit.rawValue)")}
            if let first {firsts.insert(first)}
        }
        check(lost.isEmpty, "all six can be won from the captions alone" + list(lost))
        check(firsts.count == 2, "some birds want chasing and some want waiting for")
    }

    // MARK: Losing

    private static func losing(_ check: Check) {
        let guest = Doo.tam - V3(Doo.berth, 0, 0)
        var idle: [String] = []
        for wins in 0..<12 {
            var watch = Watcher(Doo(wins: wins))
            while watch.ended == nil && watch.doo.clock < 70 {watch.step(DooHand())}
            let there = watch.doo.first.p == guest && watch.doo.second.p == Doo.tam
            if watch.doo.outcome != .lost || !there {idle.append("\(wins)")}
        }
        check(idle.isEmpty, "do nothing and your bird ends up on Tam's board" + list(idle))

        var wrong: [String] = []
        for wins in [0, 4, 8] {
            let watch = piloted(wins, .stick, calls: false)
            let patience = watch.doo.rival.patience
            let right = abs(watch.waited - patience) < 0.06 && watch.sign != nil
            if watch.doo.outcome != .lost || !right {
                wrong.append("\(wins) waited \(short(watch.waited)) s, not \(short(patience))")
            }
        }
        check(wrong.isEmpty, "in step but never called, Tam calls first, sooner after each win" + list(wrong))
    }

    // MARK: Crowding

    private static func crowding(_ check: Check) {
        // Both birds have just landed on Senga's board.
        var down = Doo(wins: 0)
        var pilot = DooSightPilot(.stick)
        while down.stage != .settling && down.clock < 60 {
            let hand = pilot.fly(down.first, down.second, tick)
            down.step(tick, hand.steer, hand.pitch, hand.call, home, false)
        }
        check(down.stage == .settling && down.outcome == .won && down.clock < Doo.lastScare,
              "the pilot has both birds down by \(short(down.clock)) s")

        func scared(_ metres: Float, _ moving: Bool) -> Bool {
            var copy = down
            copy.step(tick, 0, 0, false, V2(0, Doo.senga.z - metres), moving)
            return copy.shoos == 1
        }
        check(scared(2.3, false) && !scared(2.4, false), "standing still, 2.34 m is too close")
        check(scared(4.35, true) && !scared(4.45, true), "walking, 4.4 m is too close")
        check(!scared(3.38, false) && scared(3.38, true),
              "where the player starts is fine to stand but not to walk about")

        // A shuffle of the feet, then still again.
        var stirred = Watcher(down)
        var rose = false
        for n in 0..<(40*60) where stirred.ended == nil {
            stirred.step(DooHand(), home, n < 20)
            if !stirred.doo.first.perched && !stirred.doo.second.perched {rose = true}
        }
        check(rose && stirred.doo.shoos == 1 && stirred.doo.outcome == .won,
              "frighten them once and they go round again, then still land together")

        let pushy = piloted(0, .stick) {_ in (V2(0, -31.66), true)}
        let gone = pushy.doo.first.p == Doo.senga && pushy.doo.second.p == Doo.tam
        check(pushy.doo.shoos == 2 && pushy.doo.outcome == .alone && gone,
              "frighten them twice and the visitor goes home")
        let split = (0..<12).filter {
            let doo = piloted($0, .stick, {_ in (V2(0, -31.66), true)}).doo
            return (doo.shoos == 2) != (doo.outcome == .alone)
        }
        check(split.isEmpty, "it's never lost any other way" + list(split.map {"\($0)"}))

        // Finished. The player walks right up to fetch the bird.
        var after = stirred.doo
        for _ in 0..<180 {after.step(tick, 1, 1, true, V2(0, -28.9), true)}
        let same = after.first.p == stirred.doo.first.p && after.second.p == stirred.doo.second.p
        check(same && after.stage == .over && after.outcome == .won,
              "once it's over they stay put, whatever the player does")
    }

    // MARK: Time

    private static func timing(_ check: Check) {
        func noisy(_ wins: Int) -> Doo {
            var doo = Doo(wins: wins)
            for n in 0..<(30*60) {
                let hand = Script.noise.hand(n, doo)
                doo.step(tick, hand.steer, hand.pitch, n == 1500, home, false)
            }
            return doo
        }
        check((0..<6).allSatisfy {noisy($0) == noisy($0)}, "the same hands always give the same flight")

        let doo = ready(2)
        var paused = doo
        for dt: Float in [0, -1, .nan, .infinity] {paused.step(dt, 1, 1, false, home, true)}
        check(paused == doo, "no time passes for a dt of zero, or a broken one")
        var stalled = doo
        stalled.step(10, 0, 0, false, home, false)
        check(stalled.clock - doo.clock < 0.26 && distance(stalled.first.p, doo.first.p) < 4,
              "a ten second stall costs a quarter of a second")

        // A press on a frame that's too short to count isn't lost.
        var brief = doo
        brief.step(0, 0, 0, true, home, false)
        brief.step(tick, 0, 0, false, home, false)
        check(brief.outcome == .alone, "a call is never dropped")

        var lost: [String] = []
        for rate: Float in [20, 30, 120, 144] {
            for wins in [0, 1, 4] {
                var game = Doo(wins: wins)
                var pilot = DooSightPilot(.stick)
                while game.stage != .over && game.clock < 70 {
                    let hand = pilot.fly(game.first, game.second, 1/rate)
                    game.step(1/rate, hand.steer, hand.pitch, hand.call, home, false)
                }
                if game.outcome != .won {lost.append("\(wins) at \(Int(rate)) Hz")}
            }
        }
        check(lost.isEmpty, "it plays the same from 20 to 144 Hz" + list(lost))
    }
}
