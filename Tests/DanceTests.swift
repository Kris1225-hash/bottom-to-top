import Foundation
import simd

// Checks on DanceFloor from the outside. They only know what it hands back,
// how people.py builds somebody, the plan of the hall and the record.
// `DanceTests.run()` prints a line for each and returns how many failed.
enum DanceTests {
    private typealias Pose = DanceFloor.Pose

    @discardableResult
    static func run() -> Int {
        var r = Report()
        print("Dance floor")
        people(&r)
        hall(&r)
        wholeSong(&r)
        otherParts(&r)
        badNight(&r)
        jumps(&r)
        scrubbing(&r)
        claps(&r)
        holdingHands(&r)
        looking(&r)
        stories(&r)
        speed(&r)
        print(r.failed == 0 ? "Dance floor: all \(r.count) passed" : "Dance floor: \(r.failed) of \(r.count) FAILED")
        return r.failed
    }

    // MARK: Keeping score

    private struct Report {
        var failed = 0
        var count = 0
        mutating func check(_ ok: Bool, _ name: String, _ detail: String = "") {
            count += 1
            if !ok {failed += 1}
            print((ok ? "  ok    " : "  FAIL  ") + name + (detail.isEmpty ? "" : "  (" + detail + ")"))
        }
    }
    // The biggest anything got, and who did it when. It also keeps the worst of
    // each bar that went over the limit, because one bad bar hides another.
    private struct Worst {
        private let limit: Float
        private let sign: Float         // -1 for something that's meant to stay big
        private(set) var value: Float
        private var who = -1
        private var when: Double = 0
        private var over: [Int: (value: Float, who: Int)] = [:]
        init(_ limit: Float = .infinity, from: Float = 0, sign: Float = 1) {
            self.limit = limit
            self.sign = sign
            value = from
        }
        var ok: Bool {value < limit}
        mutating func see(_ x: Float, _ who: Int, _ when: Double) {
            if !(x < limit) {
                let bar = Int((when/4).rounded(.down))
                if x > (over[bar]?.value ?? -.infinity) || !x.isFinite {over[bar] = (value: x, who: who)}
            }
            guard x > value || !x.isFinite else {return}
            value = x
            self.who = who
            self.when = when
        }
        var text: String {
            guard who >= 0 else {return number(value*sign)}
            let d = DanceFloor.cast[who], name = DanceFloor.patches[d.patch].name
            let bar = Int((when/4).rounded(.down))
            var line = number(value*sign) + ", dancer \(who) in " + name + ", " + place(when)
            let others = over.filter {$0.key != bar}.sorted {$0.value.value > $1.value.value}
            for (n, o) in others.prefix(6).enumerated() {
                let lead = n == 0 ? "; also bar " : ", bar "
                line += lead + "\(o.key) " + number(o.value.value*sign) + " (\(o.value.who))"
            }
            if others.count > 6 {line += " and \(others.count - 6) more"}
            return line
        }
    }
    private static func number(_ x: Float) -> String {String(format: "%.3f", x)}
    private static func place(_ beat: Double) -> String {
        let bar = Int((beat/4).rounded(.down))
        return "bar \(bar) beat " + number(Float(beat - Double(bar)*4))
    }

    private static func dancers(_ name: String) -> Range<Int> {
        for p in DanceFloor.patches where p.name == name {return p.dancers}
        print("  there's no patch called " + name)
        return 0..<2
    }

    // MARK: The rig

    // Half widths at the hip and the shoulder, from people.py.
    private struct Rig {
        let hip, shoulder: Float
        init(_ skin: Int) {
            let builds: [Float] = [1.16, 0.93, 1, 1.06], widths: [Float] = [1.08, 1, 0.98, 0.96]
            let g = builds[skin & 3], w = widths[skin & 3]
            hip = 0.095*(0.75 + 0.25*g)
            shoulder = 0.228*w + 0.02*(g - 1)
        }
    }
    // The biggest gap between a part and what it hangs off.
    private static func gap(_ p: Pose, _ rig: Rig) -> Float {
        var worst: Float = 0
        func join(_ a: Basis, _ b: Basis, _ x: Float, _ y: Float, _ z: Float) {
            let d = length(a.p - b.at(V3(x, y, z)))
            if d > worst || !d.isFinite {worst = d}
        }
        let h = rig.hip, s = rig.shoulder
        join(p.torso, p.body, 0, 0.91, 0)
        join(p.head, p.torso, 0, 0.59, -0.005)
        join(p.thighL, p.body, -h, 0.91, 0)
        join(p.thighR, p.body, h, 0.91, 0)
        join(p.shinL, p.thighL, 0.03*h, -0.41, 0.012)
        join(p.shinR, p.thighR, -0.03*h, -0.41, 0.012)
        join(p.shoeL, p.shinL, 0.02*h, -0.37, -0.012)
        join(p.shoeR, p.shinR, -0.02*h, -0.37, -0.012)
        join(p.armL, p.torso, -s, 0.48, 0)
        join(p.armR, p.torso, s, 0.48, 0)
        join(p.forearmL, p.armL, -0.022, -0.29, 0.004)
        join(p.forearmR, p.armR, 0.022, -0.29, 0.004)
        return worst
    }
    // How far a transform is from square, the right size and the right way out.
    private static func skew(_ b: Basis, _ h: Float) -> Float {
        let x = b.x/h, y = b.y/h, z = b.z/h
        let size = max(abs(length(x) - 1), abs(length(y) - 1))
        return max(size, length(cross(x, y) - z))
    }
    private static func palmL(_ p: Pose) -> V3 {p.forearmL.at(V3(-0.012, -0.345, 0.05))}
    private static func palmR(_ p: Pose) -> V3 {p.forearmR.at(V3(0.012, -0.345, 0.05))}
    private static func heel(_ shoe: Basis) -> V3 {shoe.at(V3(0, -0.13, -0.1))}
    private static func toe(_ shoe: Basis) -> V3 {shoe.at(V3(0, -0.13, 0.18))}
    // How far a shoe's turned round, in radians. Its x stays level when it tips.
    private static func spun(_ a: Basis, _ b: Basis) -> Float {
        abs(angle(yawOf(xz(a.x)) - yawOf(xz(b.x))))
    }
    private static func hips(_ p: Pose) -> V2 {xz(p.torso.p)}
    private static func forward(_ b: Basis) -> V2 {unit(xz(b.z))}
    // Knees fold back and elbows fold forwards. This is how far one's gone the
    // other way.
    private static func bent(_ p: Pose, _ h: Float) -> Float {
        func fold(_ upper: Basis, _ lower: Basis, _ way: Float) -> Float {
            let along = unit(lower.at(V3(0, -1, 0)) - lower.p)
            return -way*dot(along, upper.z/h)
        }
        let knees = max(fold(p.thighL, p.shinL, -1), fold(p.thighR, p.shinR, -1))
        let elbows = max(fold(p.armL, p.forearmL, 1), fold(p.armR, p.forearmR, 1))
        return max(knees, elbows)
    }

    // MARK: Watching

    // Everything that should be true of every frame, at sixty a second.
    private struct Watch {
        private var gap = Worst(0.002), skew = Worst(0.002), bent = Worst(0.05), sunk = Worst(0.004)
        private var out = Worst(0.001, from: -100), close = Worst(-0.42, from: -100, sign: -1)
        private var hips, jolt, head, palm, elbow, knee, shoe, spin, slide: Worst
        private let rigs: [Rig]
        private var last: [Pose?], before: [Pose?]
        private var slid: [V2]          // left and right, for as long as it's down
        private var spots: [V2]

        // `rush` is for when they've all to be somewhere else in three beats.
        init(rush: Float = 1) {
            hips = Worst(0.06*rush)
            jolt = Worst(0.014*rush)
            head = Worst(0.08*rush)
            palm = Worst(0.2*rush)
            elbow = Worst(0.16*rush)
            knee = Worst(0.14*rush)
            shoe = Worst(0.16*rush)
            spin = Worst(0.4*rush)
            slide = Worst(0.03*rush)
            rigs = DanceFloor.cast.map {Rig($0.skin)}
            let n = DanceFloor.cast.count
            last = Array(repeating: nil, count: n)
            before = last
            slid = Array(repeating: .zero, count: n)
            spots = slid
        }
        mutating func forget() {
            for k in last.indices {
                last[k] = nil
                before[k] = nil
                slid[k] = .zero
            }
        }
        mutating func see(_ hall: DanceFloor, _ beat: Double, step: Int = 1, from: Int = 0) {
            for k in stride(from: from, to: DanceFloor.cast.count, by: step) {
                see(k, hall.pose(k), beat)
            }
            if step == 1 {crowd(beat)}
        }
        private mutating func see(_ k: Int, _ p: Pose, _ beat: Double) {
            let d = DanceFloor.cast[k], h = d.height
            gap.see(DanceTests.gap(p, rigs[k]), k, beat)
            for joint in DanceFloor.joints {skew.see(DanceTests.skew(p[joint], h), k, beat)}
            bent.see(DanceTests.bent(p, h), k, beat)

            let heels = (DanceTests.heel(p.shoeL), DanceTests.heel(p.shoeR))
            let toes = (DanceTests.toe(p.shoeL), DanceTests.toe(p.shoeR))
            sunk.see(-min(min(heels.0.y, heels.1.y), min(toes.0.y, toes.1.y)), k, beat)

            // Fingers are 5 cm past the palm.
            let area = DanceFloor.patches[d.patch]
            func reach(_ q: V3, _ extra: Float) {
                out.see(length(xz(q) - area.centre) + extra - area.radius, k, beat)
            }
            reach(DanceTests.palmL(p), 0.05)
            reach(DanceTests.palmR(p), 0.05)
            reach(p.forearmL.p, 0.05)
            reach(p.forearmR.p, 0.05)
            reach(p.head.p, 0.11)
            reach(heels.0, 0)
            reach(heels.1, 0)
            reach(toes.0, 0)
            reach(toes.1, 0)

            spots[k] = DanceTests.hips(p)
            if let q = last[k] {
                hips.see(length(p.torso.p - q.torso.p), k, beat)
                head.see(length(p.head.p - q.head.p), k, beat)
                palm.see(length(DanceTests.palmL(p) - DanceTests.palmL(q)), k, beat)
                palm.see(length(DanceTests.palmR(p) - DanceTests.palmR(q)), k, beat)
                elbow.see(length(p.forearmL.p - q.forearmL.p), k, beat)
                elbow.see(length(p.forearmR.p - q.forearmR.p), k, beat)
                knee.see(length(p.shinL.p - q.shinL.p), k, beat)
                knee.see(length(p.shinR.p - q.shinR.p), k, beat)
                shoe.see(length(p.shoeL.p - q.shoeL.p), k, beat)
                shoe.see(length(p.shoeR.p - q.shoeR.p), k, beat)
                spin.see(DanceTests.spun(p.shoeL, q.shoeL), k, beat)
                spin.see(DanceTests.spun(p.shoeR, q.shoeR), k, beat)
                slid[k].x = down(p.shoeL, q.shoeL).map {$0 + slid[k].x} ?? 0
                slid[k].y = down(p.shoeR, q.shoeR).map {$0 + slid[k].y} ?? 0
                slide.see(max(slid[k].x, slid[k].y), k, beat)
                if let o = before[k] {
                    jolt.see(length(p.torso.p - q.torso.p*2 + o.torso.p), k, beat)
                }
            }
            before[k] = last[k]
            last[k] = p
        }
        // How far a shoe went if it was flat on the floor before and after.
        private func down(_ a: Basis, _ b: Basis) -> Float? {
            let y = max(max(DanceTests.heel(a).y, DanceTests.toe(a).y), max(DanceTests.heel(b).y, DanceTests.toe(b).y))
            guard y < 0.004 else {return nil}
            let under = V3(0, -0.13, 0)
            return length(xz(a.at(under) - b.at(under)))
        }
        private mutating func crowd(_ beat: Double) {
            for p in DanceFloor.patches {
                // The first two are allowed a hug.
                let room: Float = p.dancers.lowerBound == 0 ? 0.12 : 0
                for a in p.dancers {
                    for b in p.dancers where b > a {
                        close.see(-length(spots[a] - spots[b]) - room, a, beat)
                    }
                }
            }
        }

        func report(_ r: inout Report, _ name: String) {
            r.check(gap.ok, name + ": joints are joined up", gap.text)
            r.check(skew.ok, name + ": transforms are square and their own size", skew.text)
            r.check(bent.ok, name + ": knees and elbows only bend one way", bent.text)
            r.check(sunk.ok, name + ": nobody's through the floor", sunk.text)
            r.check(out.ok, name + ": nobody leaves their patch", out.text)
            r.check(close.ok, name + ": nobody's inside anybody", close.text)
            r.check(hips.ok, name + ": hips don't jump", hips.text)
            r.check(jolt.ok, name + ": or jolt", jolt.text)
            r.check(head.ok, name + ": heads don't jump", head.text)
            r.check(palm.ok, name + ": hands don't jump", palm.text)
            r.check(elbow.ok, name + ": elbows don't jump", elbow.text)
            r.check(knee.ok, name + ": knees don't jump", knee.text)
            r.check(shoe.ok, name + ": feet don't jump", shoe.text)
            r.check(spin.ok, name + ": or spin round", spin.text)
            r.check(slide.ok, name + ": a foot that's down stays down", slide.text)
        }
    }
    private static let frame: Double = 118.0/3600     // beats in a sixtieth

    // MARK: Who and where

    private static func people(_ r: inout Report) {
        let cast = DanceFloor.cast, patches = DanceFloor.patches
        r.check(cast.count == 44 && patches.count == 17, "44 people in 17 patches", "\(cast.count) in \(patches.count)")
        r.check(DanceFloor.joints.count == 13, "13 joints")
        r.check(DanceFloor.unfinished.isEmpty, "everybody has something to do for 96 bars",
                DanceFloor.unfinished.joined(separator: ", "))

        var next = 0, whole = true
        for (n, p) in patches.enumerated() {
            whole = whole && p.dancers.lowerBound == next && p.dancers.count & 1 == 0
            for k in p.dancers {whole = whole && k < cast.count && cast[k].patch == n}
            next = p.dancers.upperBound
        }
        r.check(whole && next == cast.count, "patches and dancers agree about who's where")
        let ends = patches.map {$0.dancers.upperBound}
        r.check(ends.contains(24) && ends.contains(32) && ends.contains(36), "24, 32 and 36 are good places to stop")

        var pairs = true, sharing = true, seen: [Int: Int] = [:]
        for (k, d) in cast.enumerated() {
            guard cast.indices.contains(d.partner) else {
                pairs = false
                continue
            }
            let other = cast[d.partner]
            pairs = pairs && d.partner != k && other.partner == k && other.patch == d.patch
            sharing = sharing && other.ticket == d.ticket
            seen[d.ticket, default: 0] += 1
        }
        r.check(pairs, "nobody's on their own")
        r.check(sharing && seen.values.allSatisfy {$0 == 2}, "one ticket to a couple, and no two couples the same")
        r.check(seen[118] == nil, "nobody has the other half of 118")
        r.check(seen.keys.allSatisfy {$0 > 0 && $0 < 957}, "all sold before Jo's, 957")
        r.check(cast[0].ticket == 1 && cast[1].ticket == 1, "the first two still have number 1")
        r.check(cast.allSatisfy {$0.skin >= 0 && $0.skin < 50 && $0.height > 0.9 && $0.height < 1.1},
                "skins and heights are ones off the street")
    }

    private static func hall(_ r: inout Report) {
        // From the brief: where they can dance, and what has to stay clear.
        var inside: Float = 100, clear: Float = 100, between: Float = 100, blocked = ""
        func box(_ p: DanceFloor.Patch, _ lo: V2, _ hi: V2, _ name: String) {
            let near = simd_clamp(p.centre, lo, hi)
            let room = length(p.centre - near) - p.radius
            if room < clear {
                clear = room
                blocked = p.name + " and " + name
            }
        }
        for (n, p) in DanceFloor.patches.enumerated() {
            let c = p.centre, a = p.radius
            inside = min(inside, 13.4 - abs(c.x) - a, c.y - a + 2.15, 6.78 - c.y - a)
            box(p, V2(-1.57, 0.65), V2(1.57, 8.18), "the aisle")
            box(p, V2(-1.21, 2.8), V2(1.21, 4.16), "the desk")
            box(p, V2(-0.4, 4.36), V2(0.4, 5.16), "the player")
            box(p, V2(-14.48, -8.18), V2(14.48, -2.55), "the stage")
            box(p, V2(12, -8.18), V2(14.48, 8.18), "the man in the coat")
            box(p, V2(1.57, 5.3), V2(14.48, 6.7), "his way out")
            for x in [Float(-7.86), 7.86] {
                let room = length(c - V2(x, -3.38)) - a - 1.05
                if room < clear {
                    clear = room
                    blocked = p.name + " and a speaker"
                }
            }
            for q in DanceFloor.patches[(n + 1)...] {
                between = min(between, length(c - q.centre) - a - q.radius)
            }
        }
        r.check(inside >= 0, "every patch is on the dance floor", number(inside))
        r.check(clear >= 0, "and out of the way", number(clear) + ", " + blocked)
        r.check(between >= 0.65, "with room to walk between any two", number(between))
    }

    // MARK: Every frame of it

    private static func wholeSong(_ r: inout Report) {
        for again in [false, true] {
            var hall = DanceFloor(again: again), watch = Watch()
            var beat = 0.0, rings = 0
            while beat < 384 {
                hall.follow(.song, beat: beat, energy: 1, dt: 1.0/60)
                watch.see(hall, beat)
                if again && hall.pose(0).prop == .ring {rings += 1}
                beat += frame
            }
            watch.report(&r, again ? "another night" : "the song")
            if again {r.check(rings == 0, "another night: they only get engaged once")}
        }
    }
    private static func otherParts(_ r: inout Report) {
        let parts: [(part: DanceFloor.Part, beats: Double)] = [(.waiting, 100), (.more, 24), (.after, 60)]
        for p in parts {
            var hall = DanceFloor(), watch = Watch(), beat = 0.0
            while beat < p.beats {
                hall.follow(p.part, beat: beat, energy: 1, dt: 1.0/60)
                watch.see(hall, beat)
                beat += frame
            }
            watch.report(&r, "\(p.part)")
        }
        // The gig from start to finish, the way the hall has it. Everybody moves
        // at once when a part changes.
        var hall = DanceFloor(), watch = Watch(rush: 1.6), loose = Worst(0.06)
        let lead = dancers("the ballroom").lowerBound
        let order: [(DanceFloor.Part, Double, Double)] = [
            (.waiting, 700, 712), (.song, 0, 128), (.more, 0, 14), (.song, 288, 384), (.after, 0, 40)]
        for (part, from, to) in order {
            var beat = from
            while beat < to {
                hall.follow(part, beat: beat, energy: 0.9, dt: 1.0/60)
                watch.see(hall, beat)
                // From bar 4 until they stop to talk.
                let holding = part == .more || (part == .song && beat >= 16) || (part == .after && beat < 20)
                if holding {
                    let gap = length(palmL(hall.pose(lead)) - palmR(hall.pose(lead + 1)))
                    loose.see(gap, lead, beat)
                }
                beat += frame
            }
        }
        watch.report(&r, "the gig")
        r.check(loose.ok, "the gig: the ballroom pair never let go", loose.text)
    }
    // The sound comes and goes, and somebody reads out a number half way.
    private static func badNight(_ r: inout Report) {
        var hall = DanceFloor(), watch = Watch(), beat = 0.0
        while beat < 384 {
            let level: Float = 0.5 + 0.5*Float(sin(beat*0.21))
            hall.focus = V2(0, 4.6)
            hall.attention = ease(150, 152, Float(beat))*ease(170, 168, Float(beat))
            hall.follow(.song, beat: beat, energy: level, dt: 1.0/60)
            watch.see(hall, beat, step: 3, from: Int(beat) % 3)
            if Int(beat + frame) % 3 != Int(beat) % 3 {watch.forget()}
            beat += frame
        }
        watch.report(&r, "a night of two halves")

        // How much they move about, good night and bad.
        func moving(_ energy: Float) -> Float {
            var total: Float = 0
            for k in DanceFloor.cast.indices {
                var last = palmR(DanceFloor.still(k, beat: 40, energy: energy))
                for n in 1...96 {
                    let p = palmR(DanceFloor.still(k, beat: 40 + Double(n)/8, energy: energy))
                    total += length(p - last)
                    last = p
                }
            }
            return total
        }
        let good = moving(1), bad = moving(0)
        r.check(bad < good*0.5, "a bad night's a lot quieter", number(bad) + " m against " + number(good))
    }

    // MARK: Jumping about

    private static func same(_ a: Pose, _ b: Pose) -> Float {
        var worst: Float = 0
        for joint in DanceFloor.joints {
            let p = a[joint], q = b[joint]
            let d = max(length(p.p - q.p), length(p.x - q.x), length(p.y - q.y))
            if d > worst || !d.isFinite {worst = d}
        }
        return worst
    }
    private static func jumps(_ r: inout Report) {
        var dice = RNG(118), watch = Watch(rush: 2.2), late = Worst(), list: [String] = []
        let parts: [DanceFloor.Part] = [.song, .song, .song, .waiting, .more, .after]
        for _ in 0..<24 {
            var hall = DanceFloor()
            let from = dice.pick(parts), to = dice.pick(parts)
            var beat = Double(dice.range(4, from == .song ? 378 : 40))
            for _ in 0..<8 {
                hall.follow(from, beat: beat, energy: 1, dt: 1.0/60)
                watch.see(hall, beat)
                beat += frame
            }
            let left = place(beat)
            beat = Double(dice.range(0, to == .song ? 378 : 40))
            list.append("\(from) " + left + " to \(to) " + place(beat))
            let end = beat + 3.2
            while beat < end {
                hall.follow(to, beat: beat, energy: 1, dt: 1.0/60)
                watch.see(hall, beat)
                beat += frame
            }
            // By now nobody can tell.
            var fresh = DanceFloor()
            fresh.follow(to, beat: hall.beat, energy: 1, dt: 0)
            for k in DanceFloor.cast.indices {late.see(same(hall.pose(k), fresh.pose(k)), k, hall.beat)}
            watch.forget()
        }
        watch.report(&r, "a jump")
        r.check(late.value < 0.0005, "a jump: all forgotten three beats later", late.text)
        // So you can tell which one it was from the bar in the lines above.
        for (n, jump) in list.enumerated() {print("        jump \(n + 1): " + jump)}

        // Changing part and coming straight back.
        var hall = DanceFloor()
        hall.follow(.song, beat: 100, energy: 1, dt: 0)
        let here = hall.pose(0)
        hall.follow(.song, beat: 300, energy: 1, dt: 1.0/60)
        r.check(same(here, hall.pose(0)) < 0.0001, "a jump: the first frame is the one they were in")
        r.check(same(hall.pose(7), hall.pose(7)) == 0, "asking twice gets the same answer")
    }
    // Dragging the song back and forth. It'll look mad but it has to be a pose.
    private static func scrubbing(_ r: inout Report) {
        var hall = DanceFloor(), dice = RNG(956), torn = Worst(), bad = Worst(), beat = 200.0
        for _ in 0..<400 {
            beat = clamp(beat + Double(dice.range(-6, 6)), -8, 400)
            hall.follow(.song, beat: beat, energy: dice.f(), dt: 1.0/60)
            for k in stride(from: 0, to: DanceFloor.cast.count, by: 3) {
                let p = hall.pose(k), d = DanceFloor.cast[k]
                torn.see(gap(p, Rig(d.skin)), k, beat)
                for joint in DanceFloor.joints {bad.see(skew(p[joint], d.height), k, beat)}
            }
        }
        r.check(torn.value < 0.002 && bad.value < 0.002, "scrubbing: they stay in one piece", torn.text)
        // Nonsense from outside.
        hall.follow(.song, beat: .nan, energy: .infinity, dt: .nan)
        hall.follow(.song, beat: .infinity, energy: .nan, dt: -1)
        let p = hall.pose(3)
        r.check(gap(p, Rig(DanceFloor.cast[3].skin)) < 0.002 && hall.beat.isFinite, "nonsense doesn't get in")
    }

    // MARK: With the record

    private static func apart(_ p: Pose) -> Float {length(palmL(p) - palmR(p))}
    private static func count(_ beat: Double, _ test: (Int, Pose) -> Bool) -> Int {
        DanceFloor.cast.indices.filter {test($0, DanceFloor.still($0, beat: beat))}.count
    }
    private static func claps(_ r: inout Report) {
        // Bar 24. Up on "WAN", then claps on two and four.
        let up = count(96) {_, p in max(palmL(p).y, palmR(p).y) > p.head.at(V3(0, 0.2, 0)).y}
        r.check(up >= 36, "arms go up on WAN", "\(up) of 44")
        let two = count(97) {_, p in apart(p) < 0.1}, four = count(99) {_, p in apart(p) < 0.1}
        let off = count(98) {_, p in apart(p) < 0.1}
        r.check(two >= 34 && four >= 34, "hands meet on two and four", "\(two) and \(four)")
        r.check(off <= 3, "and not in between", "\(off)")
        let odd = dancers("the wrong beat").lowerBound
        r.check(apart(DanceFloor.still(odd, beat: 98)) < 0.1 && apart(DanceFloor.still(odd, beat: 99)) > 0.2,
                "except for one of them")
        let both = dancers("the wrong beat").allSatisfy {apart(DanceFloor.still($0, beat: 322)) < 0.1}
        r.check(both, "and by the end it's caught on")

        // Bar 26 is stamps. A foot comes up before each beat and lands on it.
        var landed = 0, lifted = 0
        for beat in 104...107 {
            for k in DanceFloor.cast.indices {
                let on = DanceFloor.still(k, beat: Double(beat) + 0.02), before = DanceFloor.still(k, beat: Double(beat) - 0.25)
                func top(_ p: Pose) -> Float {max(heel(p.shoeL).y, heel(p.shoeR).y)}
                if top(on) < 0.03 {landed += 1}
                if top(before) > 0.07 {lifted += 1}
            }
        }
        r.check(landed > 140 && lifted > 90, "boots come down on the beat", "\(landed) down and \(lifted) up of 176")

        // Beat 95, when everything stops.
        var still = 0
        for k in DanceFloor.cast.indices {
            let a = DanceFloor.still(k, beat: 95.08), b = DanceFloor.still(k, beat: 95.5)
            let move = max(length(palmL(a) - palmL(b)), length(palmR(a) - palmR(b)), length(a.head.p - b.head.p))
            if move < 0.004 {still += 1}
        }
        r.check(still >= 39, "nobody moves when the band stops", "\(still) of 44")
        // Four bars of getting there.
        let low = DanceFloor.still(6, beat: 81).torso.p.y, high = DanceFloor.still(6, beat: 95.2).torso.p.y
        r.check(high > low + 0.12, "from a crouch to their toes", number(low) + " to " + number(high))

        // The headphones have three to the band's four, even in the chorus.
        var threes = true
        for k in dancers("headphones") {
            for n in 73...80 {
                let on = DanceFloor.still(k, beat: Double(n)*4/3).torso.p.y
                let between = DanceFloor.still(k, beat: Double(n)*4/3 + 2.0/3).torso.p.y
                threes = threes && on < between - 0.02
            }
        }
        r.check(threes, "the headphones are dancing to something else")
    }

    private static func holdingHands(_ r: inout Report) {
        func meet(_ name: String, _ beat: Double, _ a: (Pose) -> V3, _ b: (Pose) -> V3) -> Float {
            let who = dancers(name)
            let p = DanceFloor.still(who.lowerBound, beat: beat), q = DanceFloor.still(who.lowerBound + 1, beat: beat)
            return length(a(p) - b(q))
        }
        let couple = "the first two"
        let birl = max(meet(couple, 214, palmR, palmL), meet(couple, 214, palmL, palmR))
        r.check(birl < 0.06, "birling with both hands", number(birl))
        let right = meet(couple, 226, palmR, palmR), left = meet(couple, 230, palmL, palmL)
        r.check(max(right, left) < 0.06, "round by the right and back by the left", number(right) + ", " + number(left))
        let hold = max(meet(couple, 262, palmL, palmR), meet("the ballroom", 50, palmL, palmR))
        r.check(hold < 0.06, "a proper hold", number(hold))
        let shake = meet("the two halves", 126, palmR, palmR)
        r.check(shake < 0.06, "the two halves shake on it", number(shake))
        let five = meet("the matchmakers", 126.85, palmR, palmL)
        r.check(five < 0.08, "and the matchmakers high five", number(five))

        // Everybody in a ring has somebody's left hand in their right.
        var loose: Float = 0
        for name in ["the night shift", "the yard four", "the quay four"] {
            for beat in [195.0, 203, 212, 214] {
                let ring = dancers(name).map {DanceFloor.still($0, beat: beat)}
                for (k, p) in ring.enumerated() {
                    var near: Float = 100
                    for (n, q) in ring.enumerated() where n != k {near = min(near, length(palmR(p) - palmL(q)))}
                    loose = max(loose, near)
                }
            }
        }
        r.check(loose < 0.07, "nobody lets go in the ring", number(loose))

        // The last scene. An arm goes round the back of whoever's beside them.
        var far: Float = 0
        for name in ["the neighbours", "the platers", "the yard four", "by the wall"] {
            let who = dancers(name)
            for k in who.dropLast() where k & 1 == 0 {
                let p = DanceFloor.still(k, beat: 370), q = DanceFloor.still(k + 1, beat: 370)
                far = max(far, length(xz(palmR(p)) - hips(q)), length(xz(palmL(q)) - hips(p)))
            }
        }
        r.check(far < 0.33, "arms round each other for the last bit", number(far))
    }

    // MARK: Heads

    private static func looking(_ r: inout Report) {
        // How far off everybody's faces are from a place in the hall.
        func away(_ energy: Float, _ focus: V2, _ attention: Float) -> Float {
            var total: Float = 0, n: Float = 0
            for beat in stride(from: 33.0, to: 77, by: 4) {
                var hall = DanceFloor()
                hall.focus = focus
                hall.attention = attention
                hall.follow(.song, beat: beat, energy: energy, dt: 0)
                for k in DanceFloor.cast.indices {
                    let p = hall.pose(k)
                    total += acos(clamp(dot(forward(p.head), unit(focus - xz(p.head.p))), -1, 1))
                    n += 1
                }
            }
            return total/n
        }
        let desk = V2(0, 3.5), stage = V2(0, -4.6)
        let fine = away(1, desk, 0), awful = away(0.05, desk, 0)
        r.check(awful < fine - 0.15, "when it's bad they look round at the desk", number(fine) + " to " + number(awful))
        let before = away(1, stage, 0), after = away(1, stage, 1)
        r.check(after < 0.35 && after < before, "everybody listens to a number", number(before) + " to " + number(after))
    }

    // MARK: Who does what

    private static func stories(_ r: inout Report) {
        let two = dancers("the first two").lowerBound
        let ask = DanceFloor.still(two, beat: 356), told = DanceFloor.still(two + 1, beat: 356)
        r.check(ask.prop == .ring && ask.torso.p.y < 0.6 && told.torso.p.y > 0.8, "one of the first two goes down on one knee",
                number(ask.torso.p.y))
        let knee = ask.shinR.p.y
        r.check(knee > 0.03 && knee < 0.18, "and it's on the floor", number(knee))
        let toRing = unit(xz(ask.hand.p) - hips(ask)), toOther = unit(hips(told) - hips(ask))
        r.check(dot(toRing, toOther) > 0.9 && dot(forward(told.head), -toOther) > 0.8, "facing the right person")
        let hug = length(hips(DanceFloor.still(two, beat: 376)) - hips(DanceFloor.still(two + 1, beat: 376)))
        r.check(hug < 0.42, "the answer's aye, right", number(hug))

        // The platers hammer for a bar and haul for a bar, so the rope's in the
        // odd ones: 11, 73, 77 and 81 here. Three against one, then two and two,
        // and then they're all wrong together.
        let crew = Array(dancers("the platers"))
        func ways(_ beat: Double) -> [Bool] {
            let to = forward(DanceFloor.still(crew[1], beat: beat).body)
            return crew.map {dot(forward(DanceFloor.still($0, beat: beat).body), to) > 0.6}
        }
        r.check(ways(42) == [true, true, true, true], "the platers all face the front to hammer")
        r.check(ways(46) == [false, true, false, false], "one plater pulls the other way")
        r.check(ways(294) == [false, true, false, false], "still does in the encore")
        r.check(ways(310) == [true, true, false, false], "and has a friend by bar 77")
        r.check(ways(326) == [true, true, true, true], "and then it's the dance")

        // The two halves look at each other at the wrong times.
        let halves = dancers("the two halves").lowerBound
        func looks(_ k: Int, _ beat: Double) -> Float {
            let p = DanceFloor.still(k, beat: beat), other = DanceFloor.still(k ^ 1, beat: beat)
            return dot(forward(p.head), unit(xz(other.head.p - p.head.p)))
        }
        r.check(looks(halves, 49.5) > 0.9 && looks(halves + 1, 49.5) < 0.75, "one half looks and the other doesn't",
                number(looks(halves, 49.5)) + ", " + number(looks(halves + 1, 49.5)))
        r.check(looks(halves + 1, 57.5) > 0.9 && looks(halves, 57.5) < 0.75, "and the other way about",
                number(looks(halves + 1, 57.5)) + ", " + number(looks(halves, 57.5)))
        let found = DanceFloor.still(halves, beat: 105)
        r.check(found.prop == .ticket && DanceFloor.still(halves + 1, beat: 105).prop == .ticket, "they've both a ticket in their hand")
        let match = length(palmR(found) - palmR(DanceFloor.still(halves + 1, beat: 105)))
        r.check(match < 0.12, "and it's the same one", number(match))

        // One doesn't dance, until they do. Their chest turns when they nod
        // along with "aye, right", and folded arms go with it, so this is where
        // the hands are on the chest and not where they are in the hall.
        let folds = dancers("arms folded").lowerBound
        func folded(_ beat: Double) -> (left: V3, right: V3) {
            let p = DanceFloor.still(folds, beat: beat), t = p.torso
            let h = DanceFloor.cast[folds].height
            func on(_ palm: V3) -> V3 {
                let v = palm - t.p
                return V3(dot(v, t.x), dot(v, t.y), dot(v, t.z))/(h*h)
            }
            return (on(palmL(p)), on(palmR(p)))
        }
        let arms = folded(100)
        var fidget: Float = 0
        for n in 1...64 {
            let now = folded(100 + Double(n)/4)
            fidget = max(fidget, length(now.left - arms.left), length(now.right - arms.right))
        }
        r.check(arms.left.x > 0.05 && arms.right.x < -0.05, "one of them has their arms folded",
                number(arms.left.x) + ", " + number(arms.right.x))
        r.check(fidget < 0.01, "and keeps them folded", number(fidget))
        var turned: Float = 0, last = forward(DanceFloor.still(folds, beat: 304).body)
        for n in 1...160 {
            let now = forward(DanceFloor.still(folds, beat: 304 + Double(n)/10).body)
            turned += angle(yawOf(now) - yawOf(last))
            last = now
        }
        r.check(abs(turned) > 5.5*pi, "and birls three times round in the encore", number(turned/tau))
    }

    // MARK: How long it takes

    private static func speed(_ r: inout Report) {
        var hall = DanceFloor(), beat = 0.0, sum: Float = 0
        let start = ProcessInfo.processInfo.systemUptime
        for _ in 0..<600 {
            hall.follow(.song, beat: beat, energy: 1, dt: 1.0/60)
            for k in DanceFloor.cast.indices {sum += hall.pose(k).head.p.y}
            beat += 0.61
        }
        let each = (ProcessInfo.processInfo.systemUptime - start)/600*1000
        // An unoptimised build is a lot slower, so this doesn't fail anything.
        print("  44 poses take \(String(format: "%.3f", each)) ms" + (sum > 0 ? "" : "?"))
    }
}
