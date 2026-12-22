import Foundation
import simd

// Comfort, her three mugs and the three keys at one moment of a `MugGame`.
//
// It's all in desk space: metres from the floor under the middle of the desk,
// with +Z towards the customer. The player's left is +X, and so is her right
// hand. Nothing's remembered from one frame to the next, so any moment can be
// drawn on its own.
struct MugMotion {
    // MARK: What there is to draw

    // The parts of the `comfort` model, by name.
    enum Joint: String, CaseIterable {
        case body, torso, head
        case armR, armL, forearmR, forearmL
        case thighR, thighL, shinR, shinL, shoeR, shoeL
    }

    // `plipper` in three pieces, folded up small enough to go under a mug.
    struct Key {
        let loan: Int                   // 0 quick, 1 brown, 2 armchair
        let covered: Bool               // its mug's down, so there's nothing to see
        let fob, ring, brass: Basis
    }

    // Three of something, without an array.
    struct Three<T> {
        var a, b, c: T
        subscript(_ i: Int) -> T {i <= 0 ? a : i == 1 ? b : c}
    }

    struct Frame {
        // Numbered by where they started, so 1 is always the quick one. A key
        // goes with the mug of the same number.
        let mugs: Three<Basis>
        let keys: Three<Key>
        fileprivate let body, torso, head: Basis
        fileprivate let arms, forearms, thighs, shins, shoes: Pair

        subscript(_ joint: Joint) -> Basis {
            switch joint {
            case .body: return body
            case .torso: return torso
            case .head: return head
            case .armR: return arms.r
            case .armL: return arms.l
            case .forearmR: return forearms.r
            case .forearmL: return forearms.l
            case .thighR: return thighs.r
            case .thighL: return thighs.l
            case .shinR: return shins.r
            case .shinL: return shins.l
            case .shoeR: return shoes.r
            case .shoeL: return shoes.l
            }
        }
        // By the name in the model, or nil for anything she hasn't got.
        subscript(_ name: String) -> Basis? {Joint(rawValue: name).map {self[$0]}}
    }
    fileprivate struct Pair {
        let r, l: Basis
    }

    // MARK: Where it all goes

    static let top: Float = 0.7755              // half a millimetre off the desk, so nothing flickers
    static let spacing: Float = 0.24            // from one slot to the next
    static let lane: Float = -0.16              // the row's z
    static let swing: Float = 0.078             // how far one goes in front or behind to get past another
    static let propped: Float = 0.635           // tipped back until it's resting on its handle
    static let tell: Float = 0.5                // her glance at the quick one once they've stopped. 0 for a poker face

    static let feet = V3(0, 0, -0.69)           // the floor between them
    static let build = V3(1.081, 1.04, 1.07)    // `ShowroomRole.comfort.build`

    // MARK: One moment

    static func frame(_ game: MugGame) -> Frame {
        let mugs = Three(a: mug(0, game), b: mug(1, game), c: mug(2, game))
        let right = hand(1, game, mugs), left = hand(-1, game, mugs)
        let her = posture(game, right, left)
        let r = arm(right, 1, her.chest), l = arm(left, -1, her.chest)
        let rl = leg(her.hips, 1), ll = leg(her.hips, -1)
        // The model's body hangs from the floor instead of her hips.
        let body = Basis(p: her.hips.at(V3(0, -0.91, 0)), x: her.hips.x, y: her.hips.y, z: her.hips.z)
        return Frame(
            mugs: Three(a: mugs.a.basis, b: mugs.b.basis, c: mugs.c.basis),
            keys: Three(a: key(0, game, mugs.a), b: key(1, game, mugs.b), c: key(2, game, mugs.c)),
            body: built(body),
            torso: built(her.chest),
            head: built(her.head),
            arms: Pair(r: built(r.upper), l: built(l.upper)),
            forearms: Pair(r: built(r.lower), l: built(l.lower)),
            thighs: Pair(r: built(rl.thigh), l: built(ll.thigh)),
            shins: Pair(r: built(rl.shin), l: built(ll.shin)),
            shoes: Pair(r: built(rl.shoe), l: built(ll.shoe))
        )
    }

    // She's worked out at the model's own size. This is the last step, from
    // there to the desk, and it keeps joined-up joints joined up.
    private static func built(_ b: Basis) -> Basis {
        Basis(p: feet + build*b.p, x: build*b.x, y: build*b.y, z: build*b.z)
    }

    // MARK: Mugs

    // One mug, upside down. Its handle's on the model's +X, which points at her.
    private struct Mug {
        var x, z, yaw, tilt: Float

        // Tipping pivots on the back of the rim, under the handle.
        var basis: Basis {
            let flat = Basis(V3(x, MugMotion.top, z), yaw)
            let c = cos(tilt), s = sin(tilt), rim: Float = 0.0483
            let out = flat.x*c - up*s
            return Basis(p: flat.at(V3(rim, 0, 0)) - out*rim, x: out, y: up*c + flat.x*s, z: flat.z)
        }
    }

    // Square on to the customer from anywhere in the row, so the handles fan
    // out a little on her side.
    private static func square(_ x: Float) -> Float {pi/2 - 0.87*x}

    private static func mug(_ m: Int, _ game: MugGame) -> Mug {
        let t = game.time
        var row = game.row(after: 0), n = 0
        while n < MugGame.count && t >= game.swap(n).end {
            row.swap(game.swap(n).slot)
            n += 1
        }
        let slot = row.slot(of: m)
        let at = spacing*Float(1 - slot)
        var mug = Mug(x: at, z: lane, yaw: square(at), tilt: tilt(m, game))
        guard n < MugGame.count else {return mug}
        let swap = game.swap(n)
        guard t > swap.start && (slot == swap.slot || slot == swap.slot + 1) else {return mug}
        // Half an ellipse round the middle of the pair.
        let turn = pi*ease(swap.start, swap.end, t)
        let side: Float = slot == swap.slot ? 1 : -1
        let front: Float = swap.front ? side : -side
        let middle = spacing*(0.5 - Float(swap.slot))
        mug.x = middle + side*0.5*spacing*cos(turn)
        mug.z = lane + front*swing*sin(turn)
        // The handle drags behind and then swings through.
        mug.yaw = square(mug.x) - side*0.16*sin(2*turn)
        return mug
    }

    private static func tilt(_ m: Int, _ game: MugGame) -> Float {
        if let since = game.since {
            let picked = game.row(after: MugGame.count).slot(of: m) == game.chosen
            let start = picked ? MugGame.first : MugGame.others
            return propped*glide(start, start + MugGame.lift, since)
        }
        // The middle one starts open, to show them the key.
        return m == 1 ? propped*(1 - glide(MugGame.closing, MugGame.closed, game.time)) : 0
    }

    // MARK: Keys

    private static func key(_ m: Int, _ game: MugGame, _ mug: Mug) -> Key {
        let turn: Float = m == 0 ? 0.3 : m == 1 ? -0.2 : 0.12
        let under = Basis(V3(mug.x, top, mug.z), mug.yaw - pi/2 + turn)
        let fob = under.moved(V3(0.0031, 0, -0.0004))
        return Key(loan: game.key(m), covered: mug.tilt < 0.001, fob: fob,
                   ring: inside(fob, ringFold), brass: inside(fob, brassFold))
    }
    // Laid out straight it's 180 mm long and the inside of a mug is 90 mm
    // across. Folded, the ring stands up out of the lug and the brass lies back
    // across the fob, resting on the button, and none of it's more than 43 mm
    // from the middle of the mug.
    private static let ringFold: Basis = {
        let turned = Basis(.zero, 0, -2.3747)
        let lug = V3(0, 0.0080, -0.0382)
        return Basis(p: lug - turned.rotate(V3(0, 0.0098, -0.0375)), x: turned.x, y: turned.y, z: turned.z)
    }()
    private static let brassFold: Basis = {
        let laid = aim(.zero, V3(0, 0, -1), up, to: V3(-0.4351, 0.0593, 0.8984), up)
        let side = V3(0.0125, 0.0193, -0.0317)      // of the ring, through the hole in the bow
        return Basis(p: side - laid.rotate(V3(0, 0.0019, -0.0638)), x: laid.x, y: laid.y, z: laid.z)
    }()

    // MARK: Her hands

    // Where a hand goes, in desk space, and which way up it is. `grip` and
    // `elbow` are for her right arm, and mirrored for her left.
    private struct Hand {
        var at: V3
        var turn: Float         // 0 with the palm down, pi/2 with the thumb up, pi with the palm up
        var grip: V3            // the point of her forearm that goes to `at`
        var elbow: V3           // the way it points

        init(tips: V3) {
            at = tips
            turn = 0
            grip = V3(-0.001, -0.392, 0.049)
            elbow = V3(0.7, -0.3, -0.65)
        }
        init(palm: V3, _ turn: Float, _ elbow: V3) {
            at = palm
            self.turn = turn
            grip = V3(0.004, -0.31, 0.043)
            self.elbow = elbow
        }
    }

    // Her hands haven't got wrists or fingers that bend, so she works from
    // above with her fingertips. They never go lower than the foot of a mug
    // while they're over one, so they can't go through it.

    // Fingertips on the foot, which is the top while it's upside down.
    private static func press(_ mug: Mug) -> Hand {Hand(tips: mug.basis.at(V3(0, 0.1222, 0)))}

    // Fingertips over the front edge of the foot, to pull it back or let it down.
    private static func hook(_ mug: Mug, _ side: Float) -> Hand {
        let reach = atan2(mug.x - 0.42*side, mug.z + 0.55)      // roughly how her forearm comes in
        let way = 0.8*reach - (mug.yaw - pi/2)
        return Hand(tips: mug.basis.at(V3(-0.0512*cos(way), 0.1152, 0.0512*sin(way))))
    }

    // From one thing to the next. It goes up early and comes down late, so it
    // clears whatever's on the way.
    private static func travel(_ a: Hand, _ b: Hand, _ u: Float, _ hop: Float) -> Hand {
        if u <= 0 {return a}
        if u >= 1 {return b}
        let rise = b.at.y - a.at.y
        var y = a.at.y + hop*hump(u)
        y += rise > 0 ? rise*glide(0, 0.45, u) : rise*glide(0.55, 1, u)
        var hand = between(a, b, glide(0, 1, u))
        hand.at.y = y
        return hand
    }
    // Part of the way from one to the other, with all of it at the same rate.
    private static func between(_ a: Hand, _ b: Hand, _ k: Float) -> Hand {
        var hand = b
        hand.at = lerp(a.at, b.at, k)
        hand.turn = mix(a.turn, b.turn, k)
        hand.grip = lerp(a.grip, b.grip, k)
        hand.elbow = lerp(a.elbow, b.elbow, k)
        return hand
    }

    // `side` is 1 for her right hand and -1 for her left.
    private static func hand(_ side: Float, _ game: MugGame, _ mugs: Three<Mug>) -> Hand {
        let t = game.time
        var hand = shuffling(side, game, mugs)
        if t < MugGame.dealt {
            // The hand that'll have the middle mug holds it open and lets it
            // down. The other one shows them the key.
            if (game.swap(0).slot == 0) == (side < 0) {
                hand = travel(hook(mugs.b, side), hand, (t - 1.52)/0.34, 0.02)
            } else {
                let here = hump((t - 0.15)/0.65)
                let palm = V3(side*(0.17 - 0.02*here), 0.955 + 0.015*here, -0.10)
                hand = travel(Hand(palm: palm, 2.58, V3(0.3, -1, -0.4)), hand, (t - 1.2)/0.58, 0.05)
            }
        }
        let go = game.swap(MugGame.count - 1).end - 0.2
        if t > go {hand = travel(hand, waiting(side, game), (t - go)/(game.readyAt - go), 0.05)}
        if let since = game.since, let chosen = game.chosen {
            hand = revealing(side, game, mugs, since, chosen)
        }
        return hand
    }

    // Each hand keeps to its own side. It sends its mug across, lets go while
    // the two of them pass and catches the other one coming back.
    private static func shuffling(_ side: Float, _ game: MugGame, _ mugs: Three<Mug>) -> Hand {
        let t = game.time
        var n = 0
        while n + 1 < MugGame.count && t >= game.swap(n + 1).start + 0.06 {n += 1}
        let swap = game.swap(n), row = game.row(after: n)
        let near = side > 0 ? swap.slot : swap.slot + 1
        let far = side > 0 ? swap.slot + 1 : swap.slot
        let mine = press(mugs[row[near]]), theirs = press(mugs[row[far]])
        let u = 2*(ease(swap.start, swap.end, t) - 0.25)
        var hand = theirs
        hand.at = lerp(mine.at, theirs.at, glide(0, 1, u)) + V3(side*0.054, 0.028, 0)*hump(u)
        guard n + 1 < MugGame.count else {return hand}
        // Over to the next pair, if it's a different one.
        let next = game.swap(n + 1)
        if next.slot == swap.slot {return hand}
        let own = game.row(after: n + 1)[side > 0 ? next.slot : next.slot + 1]
        let go = swap.end - 0.1
        return travel(hand, press(mugs[own]), (t - go)/(next.start + 0.06 - go), 0.045)
    }

    // One hand each side of the row. The one by the mug they're looking at turns
    // up to offer it, and the other leans on its fingertips. For the mug in the
    // middle they're both half way.
    private static func waiting(_ side: Float, _ game: MugGame) -> Hand {
        let rest = Hand(tips: V3(side*0.38, top + 0.0083, -0.21))
        let palm = V3(side*0.378, 0.868 + 0.005*sin(pi*game.clock), -0.21)
        let offer = Hand(palm: palm, 1.1, V3(0.4, -0.8, -0.5))
        return between(rest, offer, 0.5 + 0.5*side*following(game))
    }
    // How she follows the cursor: 1 for slot 0 and -1 for slot 2. It can jump
    // from one end to the other while she's still on her way, and `look` sets off
    // after it at full speed. So this has no steep part anywhere, or she'd snap.
    private static func following(_ game: MugGame) -> Float {
        let x = clamp(game.look, -1, 1)
        return x*(1.25 - 0.25*x*x)
    }

    // The nearest hand opens the one they picked. A moment later both hands open
    // the other two together, and then: well, what did you expect?
    private static func revealing(_ side: Float, _ game: MugGame, _ mugs: Three<Mug>, _ since: Float, _ chosen: Int) -> Hand {
        let row = game.row(after: MugGame.count)
        let outer = side > 0 ? 0 : 2                // the slot on her own side
        var hand = waiting(side, game), free: Float = 0.76
        let first = side > 0 ? chosen < 2 : chosen == 2
        if first {
            let over: Float = chosen == 1 ? 0.09 : 0.05
            hand = travel(hand, hook(mugs[row[chosen]], side), since/(MugGame.first - 0.02), over)
            free = MugGame.first + MugGame.lift + 0.06
        }
        let next = chosen == outer ? 1 : outer
        let there = MugGame.others - 0.02
        hand = travel(hand, hook(mugs[row[next]], side), (since - free)/(there - free), 0.05)
        let done = MugGame.others + MugGame.lift + 0.03
        let palm = V3(side*0.46, 1.04 + 0.006*sin(pi*game.clock), -0.24)
        return travel(hand, Hand(palm: palm, 2.53, V3(0.25, -1, -0.5)), (since - done)/0.55, 0.03)
    }

    // MARK: The rest of her

    private struct Posture {
        let hips, chest, head: Basis
    }

    private static func posture(_ game: MugGame, _ right: Hand, _ left: Hand) -> Posture {
        let t = game.time, c = game.clock, since = game.since ?? 0
        let stop = game.swap(MugGame.count - 1).end
        let busy = glide(0.9, MugGame.dealt, t)
        let after = glide(stop - 0.2, game.readyAt, t)
        let upright = glide(1.75, 2.35, since)

        // Which side she's favouring, from -1 for her left to 1 for her right.
        let work = working(game)
        let picked = following(game)
        let others: Float = game.chosen == 0 ? -0.6 : game.chosen == 2 ? 0.6 : 0
        var across = mix(work, 0.5*picked, after)
        across = mix(across, others, glide(0.72, 1.3, since))
        across *= 1 - upright

        // How far she's bent over the desk.
        var lean = mix(0.49, 0.595, busy)
        lean = mix(lean, 0.51, after)
        lean = mix(lean, 0.55, glide(0, 0.4, since))
        lean = mix(lean, 0.24, upright)
        lean += 0.008*sin(tau*c/4)
        let laugh = glide(1.8, 2.1, since)*(1 - 0.7*glide(2.2, 2.6, since))
        lean += 0.016*laugh*sin(7*pi*c)

        let sway = 0.022*across + 0.01*sin(tau*c/8)
        let hips = V3(sway, 0.894, -0.045)
        // The shoulder goes forward with whichever hand's further out.
        let twist = 0.05*across + 0.3*(left.at.z - right.at.z)
        let chest = Basis(hips, twist, -lean, -0.05*across)

        // Down at the mugs or up at the customer.
        var down = 0.8*(1 - glide(0.3, 0.75, t))
        down += 0.75*(glide(1, 1.25, t) - glide(1.5, 1.85, t))
        for n in 1..<MugGame.count where game.swap(n).slot != game.swap(n - 1).slot {
            down += 0.3*hump((t - game.swap(n - 1).end + 0.2)/0.7)
        }
        down += 0.25*after*(1 - upright)
        down += 0.6*(glide(0, 0.3, since) - glide(0.74, 1.05, since))
        down += 0.4*(glide(1.2, 1.4, since) - glide(1.7, 1.95, since))
        var toward = mix(0.5*busy*work, picked, after)
        toward *= 1 - glide(0.8, 1.3, since)
        var turn = toward*(0.1 + 0.28*down)
        let glance = tell*hump((t - stop + 0.12)/(game.readyAt - stop + 0.12))
        turn += 0.3*glance*Float(1 - game.row(after: MugGame.count).slot(of: 1))
        down += 0.5*glance
        var nod = mix(0, -0.62, down)
        nod += 0.05*laugh + 0.012*sin(tau*c/4 + 0.9)
        let tip = 0.03*sin(tau*c/12) + 0.05*upright
        let head = Basis(chest.at(V3(0, 0.59, -0.005)), turn, nod, tip)
        return Posture(hips: Basis(hips, 0.02*across, -0.35*lean, -0.015*across), chest: chest, head: head)
    }

    // Which pair she's working on: 1 for slots 0 and 1, and -1 for 1 and 2.
    private static func working(_ game: MugGame) -> Float {
        func side(_ n: Int) -> Float {game.swap(n).slot == 0 ? 1 : -1}
        var at = side(0)
        for n in 1..<MugGame.count {
            let from = game.swap(n - 1).end - 0.25, to = game.swap(n).start + 0.3
            at += (side(n) - side(n - 1))*glide(from, to, game.time)
        }
        return at
    }

    private static func arm(_ hand: Hand, _ side: Float, _ chest: Basis) -> (upper: Basis, lower: Basis) {
        let shoulder = chest.at(V3(0.24944*side, 0.48, 0))
        let goal = (hand.at - feet)/build
        let grip = V3(side*hand.grip.x, hand.grip.y, hand.grip.z)
        let rest = V3(0.022*side, -0.29, 0.004)
        // Reaching across herself brings the elbow up and out.
        let over = ease(0, 0.32, side*(shoulder.x - goal.x))
        let pole = hand.elbow + V3(0.3, 0.65, 0.2)*over
        let elbow = bend(shoulder, goal, length(rest), length(grip), V3(side*pole.x, pole.y, pole.z))
        // Palm down is square to the arm. `inward` is level, to her other hand.
        let line = unit(elbow.end - elbow.at)
        let under = unit(line*line.y - up)
        let inward = unit(V3(line.z, 0, -line.x))*(-side)
        let palm = under*cos(hand.turn) + inward*sin(hand.turn)
        let upper = aim(shoulder, rest, V3(1, 0, 0), to: elbow.at - shoulder, -elbow.hinge)
        return (upper, aim(elbow.at, grip, V3(-side, 0, 0), to: line, palm))
    }

    private static func leg(_ hips: Basis, _ side: Float) -> (thigh: Basis, shin: Basis, shoe: Basis) {
        let shoe = Basis(V3(0.13*side, 0.13, 0), 0.14*side)
        let thigh = V3(-0.00296*side, -0.41, 0.012), shin = V3(-0.00198*side, -0.37, -0.012)
        let hip = hips.at(V3(0.0988*side, 0, 0))
        let ahead = hips.z + shoe.z + hips.x*(0.2*side)
        let knee = bend(hip, shoe.p, length(thigh), length(shin), ahead)
        let upper = aim(hip, thigh, V3(1, 0, 0), to: knee.at - hip, knee.hinge)
        return (upper, aim(knee.at, shin, V3(1, 0, 0), to: knee.end - knee.at, knee.hinge), shoe)
    }

    // MARK: Sums

    // Starts and stops without a jerk.
    private static func glide(_ a: Float, _ b: Float, _ t: Float) -> Float {
        let u = sat((t - a)/(b - a))
        return u*u*u*(10 + u*(6*u - 15))
    }
    // 0 at both ends and 1 half way.
    private static func hump(_ u: Float) -> Float {
        let v = sat(u)
        return 16*v*v*(1 - v)*(1 - v)
    }

    // Finds a knee or an elbow between two points. `pole` is the way it points.
    private static func bend(_ from: V3, _ to: V3, _ a: Float, _ b: Float, _ pole: V3) -> (at: V3, end: V3, hinge: V3) {
        let v = to - from
        let far = max(length(v), 0.00001), along = v/far
        let span = clamp(far, abs(a - b) + 0.02, a + b - 0.003)
        let out = unit(pole - along*dot(along, pole))
        let near = (span*span + a*a - b*b)/(2*span)
        let wide = max(0, a*a - near*near).squareRoot()
        return (from + along*near + out*wide, from + along*span, cross(out, along))
    }

    // One basis given in terms of another.
    private static func inside(_ a: Basis, _ b: Basis) -> Basis {
        Basis(p: a.at(b.p), x: a.rotate(b.x), y: a.rotate(b.y), z: a.rotate(b.z))
    }

    // Turns something so that two of its directions point where they're wanted.
    // The first one's exact, and the second's as near as it can be.
    private static func aim(_ p: V3, _ a: V3, _ b: V3, to c: V3, _ d: V3) -> Basis {
        let a0 = unit(a), b0 = unit(b - a0*dot(a0, b)), c0 = cross(a0, b0)
        let a1 = unit(c), b1 = unit(d - a1*dot(a1, d)), c1 = cross(a1, b1)
        let x = a1*a0.x + b1*b0.x + c1*c0.x
        let y = a1*a0.y + b1*b0.y + c1*c0.y
        let z = a1*a0.z + b1*b0.z + c1*c0.z
        return Basis(p: p, x: x, y: y, z: z)
    }
}
