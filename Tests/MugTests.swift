import Foundation
import simd

// Checks for `MugGame` and `MugMotion`. `MugTests.run()` prints a line for each
// one and returns how many failed. The sizes are typed in from comfort.py and
// zone.py instead of being taken from `MugMotion`, so the two can disagree.
enum MugTests {
    static func run() -> Int {
        var report = Report()
        rules(&report)
        saves(&report)
        folded(&report)
        motion(&report)
        cost(&report)
        print("\(report.count - report.failed) of \(report.count) passed")
        return report.failed
    }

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

    // Where something was seen: which shuffle, which pick and how many seconds in.
    struct Moment {
        var seed = 0, pick = 0
        var time: Float = 0
        var text: String {"at \(String(format: "%.2f", time)) s of shuffle \(seed), pick \(pick)"}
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
        var place: String {note + " " + when.text}
        var text: String {String(format: "%.4f ", value) + place}
    }
    // And the least.
    struct Least {
        private var most = Worst()
        var value: Float {-most.value}
        mutating func see(_ v: Float, _ m: Moment, _ n: String = "") {most.see(-v, m, n)}
        var text: String {String(format: "%.4f ", value) + most.place}
    }

    // MARK: The rules

    // What ends up in each slot, followed through by hand for every seed.
    private static let rewards = [
        [1, 2, 0], [0, 2, 1], [2, 0, 1], [2, 1, 0], [1, 0, 2], [0, 1, 2],
        [0, 1, 2], [2, 1, 0], [1, 0, 2], [0, 2, 1], [2, 0, 1], [1, 2, 0]
    ]

    private static func rules(_ report: inout Report) {
        var scores = Set<String>(), right = true, length = true
        for seed in 0..<rewards.count {
            let game = MugGame(seed: seed)
            var score = ""
            for n in 0..<MugGame.count {score += "\(game.swap(n).slot)\(game.swap(n).front ? "f" : "b")"}
            scores.insert(score)
            for slot in 0..<3 where game.reward(slot) != rewards[seed][slot] {right = false}
            let seconds = game.readyAt - game.swap(0).start
            if seconds < 5 || seconds > 8 {length = false}
        }
        report.check(MugGame.variety == rewards.count && scores.count == rewards.count, "every seed's a different shuffle")
        report.check((6...12).contains(MugGame.count), "each one's 6 to 12 swaps")
        report.check(right, "the right key ends up in every slot")
        report.check(length, "every shuffle takes 5 to 8 seconds")
        let odd = [Int.min, -1, 12, Int.max].map {MugGame(seed: $0)}
        report.check(odd.allSatisfy {$0.valid} && odd[1] == MugGame(seed: 11) && odd[2] == MugGame(seed: 0), "any seed will do")

        var game = MugGame(seed: 4)
        game.choose()
        report.check(game.chosen == nil && game.loan == nil, "they can't choose before it's ready")
        for _ in 0..<50 {game.advance(7)}
        report.check(game.ready && !game.finished && game.time == game.readyAt, "it waits for them however long they take")
        game.move(-1)
        let left = game.cursor
        game.move(-1)
        let wrapped = game.cursor
        game.move(1)
        report.check(left == 0 && wrapped == 2 && game.cursor == 0, "the cursor moves and wraps both ways")
        game.advance(.nan)
        game.advance(-5)
        game.seek(.infinity)
        report.check(game.valid && game.ready, "nonsense steps do nothing")
        game.choose()
        game.move(1)
        report.check(game.chosen == 0 && game.cursor == 0 && game.loan == rewards[4][0], "choosing takes the one under the cursor, once")
        game.advance(MugGame.reveal - 0.05)
        let early = game.finished
        game.advance(0.1)
        report.check(!early && game.finished, "it's only finished once all three are open")

        // Three frame rates, all stopped at the same moment half way through.
        var spread: Float = 0
        for seed in 0..<rewards.count {
            var mugs = [V3]()
            for rate in [24, 60, 144] {
                var game = MugGame(seed: seed)
                for _ in 0..<rate*9/2 {game.advance(1/Float(rate))}
                let frame = MugMotion.frame(game)
                for i in 0..<3 {mugs.append(frame.mugs[i].p)}
            }
            for i in 3..<9 {spread = max(spread, distance(mugs[i], mugs[i % 3]))}
        }
        report.check(spread < 0.001, "it looks the same at 24, 60 and 144 frames a second")

        // Skipping gets to the same place as watching.
        var watched = MugGame(seed: 7), skipped = watched, sought = watched
        for _ in 0..<1200 where !watched.ready {watched.advance(1/60)}
        skipped.advance(2.2)
        skipped.skip()
        sought.seek(1000)
        let a = MugMotion.frame(watched).mugs, b = MugMotion.frame(skipped).mugs, c = MugMotion.frame(sought).mugs
        var apart: Float = 0
        for i in 0..<3 {apart = max(apart, max(distance(a[i].p, b[i].p), distance(a[i].p, c[i].p)))}
        let there = watched.ready && skipped.ready && sought.ready
        report.check(there && apart < 0.0001, "skipping and seeking end up where watching does")
    }

    // MARK: Saves

    private static func saves(_ report: inout Report) {
        var kept = true
        for seconds: Float in [0, 1.3, 4.7, 9, 9.9, 20] {
            var game = MugGame(seed: 9)
            game.advance(seconds)
            if seconds > 9 {game.choose()}
            game.advance(seconds > 9 ? seconds - 9 : 0)
            guard let data = try? JSONEncoder().encode(game),
                  let back = try? JSONDecoder().decode(MugGame.self, from: data) else {kept = false; continue}
            if back != game || !back.valid {kept = false}
        }
        report.check(kept, "a save comes back the same, wherever it's made")

        let good = ["cursor": "1", "seed": "3", "time": "4", "clock": "4", "look": "0"]
        func load(_ key: String, _ value: String) -> MugGame? {
            var fields = good
            fields[key] = value
            let json = "{" + fields.map {"\"\($0.key)\":\($0.value)"}.joined(separator: ",") + "}"
            return try? JSONDecoder().decode(MugGame.self, from: Data(json.utf8))
        }
        report.check(load("cursor", "1")?.valid == true, "a good save's valid")
        let bad = [("seed", "99"), ("seed", "-1"), ("cursor", "7"), ("cursor", "-9000"), ("chosen", "3"), ("chosen", "-1"),
                   ("time", "-3"), ("time", "1e9"), ("clock", "48"), ("clock", "-1"), ("look", "4"), ("look", "-1.5")]
        var caught = true, stood = true
        for (key, value) in bad {
            guard var game = load(key, value) else {caught = false; continue}
            if game.valid {caught = false}
            // None of this is allowed to crash, or to draw her somewhere silly.
            game.move(1)
            game.advance(0.1)
            game.choose()
            game.skip()
            game.seek(3)
            _ = (game.loan, game.reward(game.cursor), game.seen(0), game.phase, game.ready, game.finished)
            let frame = MugMotion.frame(game)
            for j in MugMotion.Joint.allCases where !(length(frame[j].p) < 4) {stood = false}
        }
        report.check(caught, "every damaged save's spotted")
        report.check(stood, "and none of them crashes it")
    }

    // MARK: Sizes

    // A joint's place in the model, from comfort.py.
    private static let hip: Float = 0.0988, knee: Float = 0.095836, ankle: Float = 0.09386
    private static let shoulder: Float = 0.24944, elbow: Float = 0.27144, wrist: Float = 0.28344

    // Her right hand, as spheres from the elbow joint with a radius in w. The
    // left's the same with x turned round.
    private static let flesh: [V4] = {
        let w = wrist - elbow, d = V3(0, 1.1, 0.004)
        var all = [V4]()
        func run(_ line: [V3], _ r: [Float]) {
            for i in 1..<line.count {
                for k in 0..<3 {
                    let u = Float(k)/3
                    all.append(V4(lerp(line[i - 1], line[i], u) - d, mix(r[i - 1], r[i], u)))
                }
            }
            all.append(V4(line[line.count - 1] - d, r[r.count - 1]))
        }
        let fingers: [(Float, Float, Float)] = [(0.0775, 0.0092, 0.003), (0.057, 0.0097, 0), (0.036, 0.0093, 0.002), (0.0165, 0.008, 0.008)]
        for (z, r, lift) in fingers {
            let line: [V3] = [V3(w + 0.004, 0.792 + 0.4*lift, z), V3(w + 0.008, 0.758 + lift, z + 0.002),
                              V3(w + 0.001, 0.73 + lift, z + 0.004), V3(w - 0.013, 0.708 + lift, z + 0.006)]
            run(line, [1.02*r, r, 0.94*r, 0.72*r])
        }
        run([V3(w - 0.004, 0.842, 0.058), V3(w - 0.012, 0.812, 0.083), V3(w - 0.017, 0.784, 0.094), V3(w - 0.019, 0.758, 0.092)],
            [0.0135, 0.0125, 0.0105, 0.008])
        for edge: Float in [-1, 0, 1] {
            run([V3(w + 0.004, 0.78, 0.047 + edge*0.0235), V3(w + 0.004, 0.814, 0.044 + edge*0.019), V3(w, 0.872, 0.03 + edge*0.0045)],
                [0.0165, 0.0205, 0.0245])
        }
        return all
    }()
    private static let sleeve: [V4] = [
        V4(0.012, -0.22, 0.026, 0.0593), V4(0.01, -0.182, 0.022, 0.0607), V4(0.007, -0.115, 0.014, 0.0648),
        V4(0.003, -0.05, 0.006, 0.0712), V4(0, 0.012, 0, 0.0718)
    ]
    private static let fingertips = V3(-0.001, -0.392, 0.049)

    // A mug from the side: how far out from its middle and how high up. The
    // hollow's filled in, because a hand's got no business in there.
    private static let outline = [
        V2(0, 0), V2(0.049, 0), V2(0.051, 0.0025), V2(0.051, 0.057), V2(0.0505, 0.098), V2(0.046, 0.107),
        V2(0.0385, 0.115), V2(0.0345, 0.115), V2(0.033, 0.1115), V2(0, 0.1115)
    ]
    // Its handle, with a radius in w.
    private static let handle = [
        V4(0.0485, 0.0235, 0, 0.0078), V4(0.066, 0.0215, 0, 0.0068), V4(0.08, 0.032, 0, 0.0066), V4(0.0845, 0.053, 0, 0.0066),
        V4(0.079, 0.0745, 0, 0.0068), V4(0.064, 0.086, 0, 0.0072), V4(0.048, 0.085, 0, 0.0082)
    ]
    private static func xyz(_ v: V4) -> V3 {V3(v.x, v.y, v.z)}
    private static func local(_ p: V3, _ b: Basis) -> V3 {
        let d = p - b.p
        return V3(dot(d, b.x), dot(d, b.y), dot(d, b.z))
    }

    // The space between a ball and a mug, which is less than 0 if they overlap.
    private static func gap(_ p: V3, _ r: Float, _ mug: Basis) -> Float {
        let q = local(p, mug), far = distance(q, V3(0.02, 0.0575, 0))
        if far > 0.16 + r {return far - 0.09 - r}       // all of the mug's within 9 cm of there
        let at = V2(length(V2(q.x, q.z)), q.y)
        var near = Float.infinity, inside = false
        var a = outline[outline.count - 1]
        for b in outline {
            if (a.y > at.y) != (b.y > at.y) {
                let u: Float = (at.y - a.y)/(b.y - a.y)
                if at.x < mix(a.x, b.x, u) {inside.toggle()}
            }
            if a.x > 0 || b.x > 0 {near = min(near, distance(at, lerp(a, b, nearestT(at, a, b))))}
            a = b
        }
        var best = inside ? -near : near
        for i in 1..<handle.count {
            let a = handle[i - 1], b = handle[i], d = xyz(b - a)
            let u = sat(dot(q - xyz(a), d)/length_squared(d))
            best = min(best, distance(q, xyz(lerp(a, b, u))) - mix(a.w, b.w, u))
        }
        return best - r
    }

    // Points round the three pieces of a key.
    private static let fob: [V3] = {
        var all = [V3]()
        for k in 0..<14 {
            let t = tau*(Float(k) + 0.5)/14, c = cos(t), s = sin(t)
            let wide: Float = 0.022*pow(abs(c), 0.8), long: Float = 0.0365*pow(abs(s), 0.8)
            let x = c > 0 ? wide : -wide, z = s > 0 ? long : -long
            all += [V3(x, 0, z), V3(x, 0.0096, z)]
        }
        for x: Float in [-0.005, 0.005] {all += [V3(x, 0.0039, -0.0417), V3(x, 0.0105, -0.0417)]}
        return all
    }()
    private static let ring: [V3] = (0..<20).map {(k: Int) -> V3 in
        let t = tau*Float(k)/20
        return V3(0.0125*sin(t), 0.0062 + 0.0036*cos(t), -0.05 + 0.0125*cos(t))
    }
    private static let brass: [V3] = {
        var flat = [V2(-0.0044, -0.085), V2(-0.0044, -0.137), V2(-0.001, -0.142), V2(0.001, -0.142), V2(0.003, -0.128), V2(0.0044, -0.096)]
        for k in 0..<12 {flat.append(V2(0, -0.069) + 0.0118*dir(tau*Float(k)/12))}
        for k in 0..<16 {flat.append(V2(0, -0.08 - 0.004*Float(k)))}
        return flat.map {V3($0.x, 0.0006, $0.y)} + flat.map {V3($0.x, 0.0032, $0.y)}
    }()

    // Her coat where it's nearest the desk: the front of the torso part, and of
    // her right half of the skirt. Both from their own joints.
    private static let coat: [V3] = {
        let rows = [V4(0.862, 0, 0.206, 0.16), V4(0.95, 0.002, 0.202, 0.158), V4(1.048, 0.008, 0.195, 0.154),
                    V4(1.155, 0.015, 0.2, 0.163), V4(1.212, 0.014, 0.206, 0.166), V4(1.322, 0.004, 0.214, 0.15)]
        var all = [V3]()
        for r in rows {
            for k in 0...8 {
                let t = pi*Float(k)/8
                let x: Float = 1.021*r.z*cos(t), z: Float = r.y + 1.021*r.w*sin(t)
                all.append(V3(x, r.x - 0.91, z))
            }
        }
        return all
    }()
    private static let skirt: [V3] = {
        let rows = [V4(0.505, 0.004, 0.213, 0.164), V4(0.56, 0.004, 0.212, 0.163), V4(0.615, 0.003, 0.21, 0.161), V4(0.67, 0.002, 0.208, 0.159),
                    V4(0.725, 0.001, 0.206, 0.157), V4(0.78, 0, 0.203, 0.154), V4(0.835, 0, 0.197, 0.149), V4(0.89, 0, 0.19, 0.143)]
        var all = [V3]()
        for r in rows {
            for k in 0...4 {
                let t = pi*Float(k)/8
                let x: Float = 1.018*r.z*cos(t) - hip, z: Float = r.y + 1.018*r.w*sin(t) + 0.005
                all.append(V3(x, r.x - 0.91, z))
            }
        }
        return all
    }()

    // MARK: A key on its own

    private static func folded(_ report: inout Report) {
        let key = MugMotion.frame(MugGame(seed: 0)).keys[1]
        let wire = ring.map {local(key.ring.at($0), key.fob)}
        let metal = brass.map {local(key.brass.at($0), key.fob)}
        let hole = local(key.brass.at(V3(0, 0.0019, -0.0638)), key.fob)
        let lug = wire.map {distance($0, V3(0, 0.0072, -0.0382))}.min() ?? 1
        let bow = wire.map {distance($0, hole)}.min() ?? 1
        report.check(lug < 0.003 && bow < 0.0025, "the ring goes through the fob's lug and the key's bow")
        var over = true
        for p in metal where abs(p.x) < 0.022 && abs(p.z) < 0.0365 {
            let button = distance(V2(p.x, p.z), V2(0, 0.009)) < 0.0072
            if p.y < (button ? 0.0199 : 0.017) {over = false}
        }
        report.check(over, "the brass lies on the fob and not in it")
    }

    // MARK: Every frame of every shuffle

    // One whole go at 120 frames a second. The cursor's moved about before they
    // choose, and on odd shuffles they choose while she's still turning to it.
    private static func play(_ seed: Int, _ pick: Int, _ visit: (MugGame, MugMotion.Frame) -> Void) {
        var game = MugGame(seed: seed), waited = 0, after = 0
        for _ in 0..<2400 where after < 60 {
            visit(game, MugMotion.frame(game))
            if game.ready {
                waited += 1
                if waited == 36 || waited == 72 {game.move(1)}      // the second one wraps
                if waited == 108 {
                    for _ in 0..<2 where game.cursor != pick {game.move(1)}
                }
                if waited == (seed % 2 == 0 ? 150 : 114) {game.choose()}
            }
            if game.finished {after += 1}
            game.advance(1/120)
        }
    }

    private static func motion(_ report: inout Report) {
        var watch = Watch()
        for seed in 0..<rewards.count {
            for pick in 0..<3 {
                watch.begin(seed, pick)
                play(seed, pick) {watch.see($0, $1)}
            }
        }
        watch.judge(&report)

        var goes = [V3]()
        for _ in 0..<2 {
            var sum = V3.zero
            play(5, 2) {sum += $1[.forearmR].p + $1.mugs[0].p}
            goes.append(sum)
        }
        report.check(goes[0] == goes[1], "the same shuffle plays the same again")
    }

    // The mugs her right and left hands should be on, whenever they should.
    private static func held(_ game: MugGame) -> (Int, Int)? {
        let t = game.time
        for n in 0..<MugGame.count {
            let swap = game.swap(n), row = game.row(after: n)
            let off: Float = n == MugGame.count - 1 ? 0.21 : 0.11
            if t < swap.start + 0.07 {return nil}
            if t < swap.start + 0.326*swap.length {return (row[swap.slot], row[swap.slot + 1])}
            if t > swap.start + 0.674*swap.length && t < swap.end - off {return (row[swap.slot + 1], row[swap.slot])}
        }
        return nil
    }

    // The worst of everything, over every frame it's shown.
    private struct Watch {
        typealias Joint = MugMotion.Joint
        let build = V3(1.081, 1.04, 1.07)
        let names = ["mug 0", "mug 1", "mug 2"]
        var m = Moment(), tick = 0
        var shape = Worst(), joined = Worst(), planted = Worst(), knees = Least()
        var bent = Least(), straight = Worst(), twist = Worst(), neck = Worst()
        var hands = Worst(), body = Worst(), mugs = Worst(), jolt = Worst(), dart = Worst()
        var seat = Worst(), apart = Least(), room = Least(), swung = Least()
        var skin = Least(), cuffs = Least(), tips = Least(), wrists = Least(), between = Least(), hem = Least()
        var held = Worst(), tipped = Worst()
        var rewarded = true, hidden = true, first = true, labelled = true
        var finishes = Set<Int>()
        var last = [V3](), before = [V3](), shoes = [V3](), tilt = [Float]()

        mutating func begin(_ seed: Int, _ pick: Int) {
            m.seed = seed
            m.pick = pick
            last = []
            before = []
            shoes = []
            tilt = []
        }

        mutating func see(_ game: MugGame, _ f: MugMotion.Frame) {
            m.time = game.time
            tick += 1
            for j in Joint.allCases {
                let b = f[j], x = b.x/build, y = b.y/build, z = b.z/build
                let size = max(abs(length(x) - 1), abs(length(y) - 1))
                let skew = max(abs(dot(x, y)), length(cross(x, y) - z))
                shape.see(max(size, skew), m, j.rawValue)
            }
            var points = [V3]()
            for s: Float in [1, -1] {limbs(f, s, &points)}
            points += [f[.armR].p, f[.armL].p, f[.torso].p, f[.head].at(V3(0, 0.1, 0.1))]
            for i in 0..<3 {points += [f.mugs[i].p, f.mugs[i].at(V3(0, 0.115, 0))]}
            moves(points, game)
            spine(f)
            table(f, game)
            touching(f, game)
            if tick % 6 == 0 {clothes(f)}
            before = last
            last = points
        }

        // Everything's joined up and only bends the way it should.
        private mutating func limbs(_ f: MugMotion.Frame, _ s: Float, _ points: inout [V3]) {
            let hip = MugTests.hip, knee = MugTests.knee, ankle = MugTests.ankle
            let shoulder = MugTests.shoulder, elbow = MugTests.elbow, end = MugTests.fingertips
            let r = s > 0, side = r ? "right" : "left"
            let arm = f[r ? Joint.armR : Joint.armL], fore = f[r ? Joint.forearmR : Joint.forearmL]
            let thigh = f[r ? Joint.thighR : Joint.thighL], shin = f[r ? Joint.shinR : Joint.shinL], shoe = f[r ? Joint.shoeR : Joint.shoeL]
            joined.see(distance(f[.torso].at(V3(s*shoulder, 0.48, 0)), arm.p), m, side + " shoulder")
            joined.see(distance(arm.at(V3(s*(elbow - shoulder), -0.29, 0.004)), fore.p), m, side + " elbow")
            joined.see(distance(f[.body].at(V3(s*hip, 0.91, 0)), thigh.p), m, side + " hip")
            joined.see(distance(thigh.at(V3(s*(knee - hip), -0.41, 0.012)), shin.p), m, side + " knee")
            joined.see(distance(shin.at(V3(s*(ankle - knee), -0.37, -0.012)), shoe.p), m, side + " ankle")

            // The rest's at her own size, before she's scaled up.
            let a = arm.p/build, e = fore.p/build, h = fore.at(V3(s*0.012, -0.3, 0.043))/build
            let fold: Float = dot(unit(a - e), unit(h - e))
            let angle: Float = acos(clamp(fold, -1, 1))*180/pi
            bent.see(angle, m, side)
            straight.see(angle, m, side)
            // How far the forearm's turned from thumb up, which is 90 at most.
            let along = unit(fore.y/build), x = unit(fore.x/build)
            let hinge = cross(h - e, e - a), level = unit(hinge - along*dot(along, hinge))
            let turn = atan2(dot(cross(level, x), along), dot(level, x))
            twist.see(abs(turn)*180/pi, m, side)

            let top = thigh.p/build, joint = shin.p/build, foot = shoe.p/build
            let line = mix(top.z, foot.z, (top.y - joint.y)/(top.y - foot.y))
            knees.see(joint.z - line, m, side)
            if shoes.count < 2 {shoes.append(shoe.p)}
            let slid = distance(shoe.p, shoes[r ? 0 : 1]), raised = abs(shoe.p.y - 0.1352)
            planted.see(slid + raised + length(V2(shoe.y.x, shoe.y.z)), m, side)
            points.append(fore.at(V3(s*end.x, end.y, end.z)))
            points.append(fore.at(V3(-0.007*s, -0.342, 0.088)))     // the tip of her thumb
            points.append(fore.p)
        }

        private mutating func spine(_ f: MugMotion.Frame) {
            joined.see(distance(f[.body].at(V3(0, 0.91, 0)), f[.torso].p), m, "waist")
            joined.see(distance(f[.torso].at(V3(0, 0.59, -0.005)), f[.head].p), m, "neck")
            let a = unit(f[.torso].y/build), b = unit(f[.head].y/build)
            let nod: Float = acos(clamp(dot(a, b), -1, 1))
            neck.see(nod*180/pi, m)
        }

        // Nothing jumps. The first six points are her hands and elbows, then
        // four on her body, then the mugs.
        private mutating func moves(_ points: [V3], _ game: MugGame) {
            guard before.count == points.count else {return}
            // She's allowed to be quicker when she's following the cursor.
            let turning = game.ready || abs(game.look - Float(1 - game.cursor)) > 0.02
            for i in points.indices {
                let step = points[i] - last[i], past = last[i] - before[i]
                let speed = length(step)*120, change = length(step - past)
                if i < 6 {hands.see(speed, m)} else if i < 10 {body.see(speed, m)} else {mugs.see(speed, m)}
                if turning && i < 10 {dart.see(change, m)} else {jolt.see(change, m, i < 6 ? "arms" : i < 10 ? "body" : "mugs")}
            }
        }

        // The mugs sit on the desk, keep clear of each other and cover their keys.
        private mutating func table(_ f: MugMotion.Frame, _ game: MugGame) {
            let handle = MugTests.handle, rewards = MugTests.rewards[m.seed]
            for i in 0..<3 {
                let mug = f.mugs[i], flat = mug.y.y > 0.99999
                let grip = handle.map {mug.at(MugTests.xyz($0))}
                var low: Float = mug.p.y - 0.0483*length(V2(mug.x.y, mug.z.y))
                for k in handle.indices {low = min(low, grip[k].y - handle[k].w)}
                seat.see(abs(low - 0.7755), m, names[i])
                for j in 0..<3 where j != i && flat && f.mugs[j].y.y > 0.99999 {
                    let other = xz(f.mugs[j].p)
                    var space: Float = distance(xz(mug.p), other) - 0.102
                    for k in handle.indices {space = min(space, distance(xz(grip[k]), other) - 0.051 - handle[k].w)}
                    apart.see(space, m, names[i])
                }
                // The shut ones only need looking under now and then.
                if flat && tick % 30 != 0 {continue}
                let key = f.keys[i]
                for p in MugTests.fob {inside(key.fob.at(p), 0, mug, flat, i)}
                for p in MugTests.ring {inside(key.ring.at(p), 0.0011, mug, flat, i)}
                for p in MugTests.brass {inside(key.brass.at(p), 0, mug, flat, i)}
            }

            let since = game.since ?? 0
            let shown = (0..<3).filter {!f.keys[$0].covered}
            for i in 0..<3 where f.keys[i].covered && game.seen(f.keys[i].loan) {labelled = false}
            if game.time > MugGame.closed + 0.05 && since < MugGame.first && !shown.isEmpty {hidden = false}
            if since > MugGame.first + 0.1 && since < MugGame.others {
                if shown.count != 1 || f.keys[shown[0]].loan != game.loan {first = false}
            }
            guard game.finished else {return}
            finishes.insert(3*m.seed + m.pick)
            if shown.count != 3 || f.keys[1].loan != MugGame.quick || game.loan != rewards[m.pick] {rewarded = false}
            for i in 0..<3 {
                let x = f.mugs[i].p.x
                let slot = (0..<3).first {abs(x - 0.24*Float(1 - $0)) < 0.02}
                if slot.map({rewards[$0]}) != f.keys[i].loan {rewarded = false}
            }
        }
        // How much room part of a key's got inside its mug. The hollow has 18
        // sides, so it's narrowest at the middle of one.
        private mutating func inside(_ p: V3, _ r: Float, _ mug: Basis, _ flat: Bool, _ i: Int) {
            let q = MugTests.local(p, mug)
            guard q.y > 0 && q.y < 0.09 else {return}
            let wall: Float = mix(0.0465, 0.0455, q.y/0.09)*cos(pi/18)
            let space: Float = wall - r - length(V2(q.x, q.z))
            if flat {room.see(space, m, names[i])} else {swung.see(space, m, names[i])}
        }

        // Her hands touch what they're moving and don't go through anything.
        private mutating func touching(_ f: MugMotion.Frame, _ game: MugGame) {
            let flesh = MugTests.flesh
            var near = [Float](repeating: 1, count: 6), all = [V3]()
            for hand in 0..<2 {
                let s: Float = hand == 0 ? 1 : -1, side = hand == 0 ? "right" : "left"
                let fore = f[hand == 0 ? Joint.forearmR : Joint.forearmL]
                var under: Float = 1, cuff: Float = 1, wrist: Float = 1
                for q in flesh {
                    let p = fore.at(V3(s*q.x, q.y, q.z)), r = 1.06*q.w
                    all.append(p)
                    for i in 0..<3 {near[3*hand + i] = min(near[3*hand + i], MugTests.gap(p, r, f.mugs[i]))}
                    under = min(under, above(p, r))
                }
                for q in MugTests.sleeve {
                    let p = fore.at(V3(s*q.x, q.y, q.z)), r = 1.08*q.w
                    for i in 0..<3 {cuff = min(cuff, MugTests.gap(p, r, f.mugs[i]))}
                    wrist = min(wrist, above(p, r))
                }
                tips.see(under, m, side)
                cuffs.see(cuff, m, side)
                wrists.see(wrist, m, side)
            }
            for i in 0..<6 {skin.see(near[i], m, i < 3 ? "right" : "left")}
            if let (right, left) = MugTests.held(game) {
                held.see(near[right], m, "right")
                held.see(near[3 + left], m, "left")
            }
            let now = (0..<3).map {f.mugs[$0].y.y}
            if tilt.count == 3 {
                for i in 0..<3 where abs(now[i] - tilt[i]) > 0.00001 {tipped.see(min(near[i], near[3 + i]), m, names[i])}
            }
            tilt = now
            if tick % 6 != 0 {return}
            var space: Float = 1
            for i in flesh.indices {
                for j in flesh.indices {
                    let reach = 1.06*(flesh[i].w + flesh[j].w)
                    space = min(space, distance(all[i], all[flesh.count + j]) - reach)
                }
            }
            between.see(space, m)
        }
        // How far a ball is above the desk, if it's over it at all.
        private func above(_ p: V3, _ r: Float) -> Float {
            guard abs(p.x) < 1.35 && abs(p.z) < 0.475 + r else {return 1}
            return p.y - r - 0.775
        }

        // Her coat stays her side of the desk.
        private mutating func clothes(_ f: MugMotion.Frame) {
            for q in MugTests.coat {edge(f[.torso].at(q), "coat")}
            for q in MugTests.skirt {
                edge(f[.thighR].at(q), "right skirt")
                edge(f[.thighL].at(V3(-q.x, q.y, q.z)), "left skirt")
            }
        }
        private mutating func edge(_ p: V3, _ part: String) {
            if p.y > 0.715 && p.y < 0.785 {hem.see(-0.475 - p.z, m, part)}
        }

        func judge(_ report: inout Report) {
            let goes = 3*MugTests.rewards.count
            print("  \(tick) frames, from \(goes) goes")
            report.check(finishes.count == goes, "every one of them gets to the end")
            report.check(rewarded, "every key ends up where it should, with the quick one under the mug that started in the middle")
            report.check(hidden && first, "nothing shows until they pick, and theirs opens before the others")
            report.check(labelled, "a key's only labelled while it can be seen")
            report.check(shape, under: 0.002, "her parts are turned and sized and nothing else")
            report.check(joined, under: 0.0005, "her joints stay joined")
            report.check(planted, under: 0.0005, "her feet stay put")
            report.check(knees, over: 0.02, "her knees bend forwards")
            report.check(bent, over: 60, "an elbow's never folded up")
            report.check(straight, under: 168, "or locked straight")
            report.check(twist, under: 90, "her forearms only turn as far as they can")
            report.check(neck, under: 42, "and so does her neck")
            report.check(hands, under: 3.4, "hand speed in m/s")
            report.check(body, under: 1.5, "body speed in m/s")
            report.check(mugs, under: 1.2, "mug speed in m/s")
            report.check(jolt, under: 0.006, "nothing jolts")
            report.check(dart, under: 0.012, "not even when she's following the cursor")
            report.check(seat, under: 0.0008, "the mugs sit on the desk")
            report.check(apart, over: 0.01, "and keep clear of each other")
            report.check(room, over: 0.002, "every key fits under its mug")
            report.check(swung, over: 0, "and the mug clears it on the way up")
            report.check(skin, over: -0.0015, "her hands don't go through a mug")
            report.check(cuffs, over: 0.01, "or her sleeves")
            report.check(tips, over: -0.001, "her hands don't go through the desk")
            report.check(wrists, over: 0.01, "or her sleeves")
            report.check(between, over: 0.01, "or each other")
            report.check(hem, over: 0.005, "her coat stays her side of the desk")
            report.check(held, under: 0.004, "her fingertips are on the mugs she's sliding")
            report.check(tipped, under: 0.004, "and on the ones she's tipping")
        }
    }

    // MARK: Cost

    private static func cost(_ report: inout Report) {
        var game = MugGame(seed: 2), sum: Float = 0
        let start = Date()
        for _ in 0..<4000 {
            game.advance(0.002)
            sum += MugMotion.frame(game)[.head].p.y
        }
        let each = Date().timeIntervalSince(start)/4
        report.check(each < 0.5 && sum > 0, String(format: "a frame takes %.4f ms", each))
    }
}
