import Foundation
import simd

// Twelve people at the rail of a fish auction, one at a time and at any moment.
//
// It's all in that person's own space: metres from the floor between their
// feet, with +Z towards the clock and +X on their right. Nothing's remembered
// from one frame to the next, so any moment can be drawn on its own.
enum RingPoses {
    // MARK: What there is to draw

    // The parts of the `courier` model, by name. The walkers have the same ones.
    enum Joint: String, CaseIterable {
        case body, torso, head
        case armR, armL, forearmR, forearmL
        case thighR, thighL, shinR, shinL, shoeR, shoeL
    }

    struct Pose {
        let button: Float               // how far down their button is, from 0 to `depth`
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
        // By the name in the model, or nil for anything it hasn't got.
        subscript(_ name: String) -> Basis? {Joint(rawValue: name).map {self[$0]}}
    }
    fileprivate struct Pair {
        let r, l: Basis
    }

    // MARK: Where everything is

    static let seats = 12
    static let treve = 8
    static let nine = 9
    static let rising: Float = 1                // 1 if the numbers go up to their right, -1 if it's to their left
    static let button = V3(0.19, 1.108, 0.38)   // the middle of the top of it
    static let depth: Float = 0.012             // how far down it goes
    static let railTop: Float = 1.054

    // MARK: How long things take

    static let glove: Float = 1.8               // from Treve starting on his glove until he's ready to go
    static let snatch: Float = 0.86             // from Treve's hand moving to his button being down
    static let quick: Float = 0.1               // from the player pressing to number nine's button being down
    static let ready: Float = 0.7               // from the call until number nine's got a hand over the button
    static let rest: Float = 2.4                // from the end of a lot until they've all settled

    // MARK: A lot

    // Who's on number nine.
    enum Lead: String, Codable {
        case jo
        // With her thumb on the button. It's her boat that's for sale, so
        // everybody else keeps their hands in their pockets.
        case dace
    }

    enum Stage: String, Codable {
        case quiet                              // nothing's been called
        case falling                            // the hand's on its way down
        case reaching                           // and Treve's going for it
        case won                                // number nine got it
        case lost                               // Treve did
        case passed                             // nobody did
    }

    // One lot, with the times things happened. They're all on the clock that's
    // passed to `pose`, and they're nil until they've happened.
    struct Lot: Equatable, Codable {
        var ticket: Int
        var lead = Lead.jo
        var called: Float?                      // the hand started to fall
        var glove: Float?                       // Treve started taking his glove off
        var reach: Float?                       // and went for it
        var press: Float?                       // the player pressed
        var passed: Float?                      // it got to nought

        func stage(_ clock: Float) -> Stage {
            if let end = ending(clock) {return end.stage}
            if clock >= when(reach) {return .reaching}
            return clock >= when(called) ? .falling : .quiet
        }
        // Whether it's all blown over, so the next lot can be called.
        func settled(_ clock: Float) -> Bool {
            guard let end = ending(clock) else {return false}
            return clock >= seen(end.stage, end.at) + RingPoses.rest
        }
        // When the winning button hit the bottom, or nil if it hasn't.
        func bell(_ clock: Float) -> Float? {
            guard let end = ending(clock), end.stage != .passed else {return nil}
            let down = end.stage == .won ? landing(end.at) : end.at
            return clock >= down ? down : nil
        }
        // Whether Treve's right hand is bare. By the time it's covered again it's
        // in his pocket, so nobody sees it change.
        func bare(_ clock: Float) -> Bool {
            let off = when(glove) + 1.25
            guard clock >= off && !settled(clock) else {return false}
            guard let end = ending(clock) else {return true}
            return end.at > off
        }

        // Nothing counts from before the lot was called.
        fileprivate func when(_ event: Float?) -> Float {
            guard let start = called, start.isFinite, let e = event, e.isFinite else {return .infinity}
            return max(e, start)
        }
        // What's settled it by now, and when. Only the first thing counts.
        fileprivate func ending(_ clock: Float) -> (stage: Stage, at: Float)? {
            let pressed = when(press), taken = when(reach) + RingPoses.snatch, dead = when(passed)
            let first = min(pressed, min(taken, dead))
            guard first.isFinite && first <= clock else {return nil}
            if first == taken {return (Stage.lost, first)}
            return (first == pressed ? Stage.won : Stage.passed, first)
        }
        // When number nine's button gets to the bottom. Jo needs to get a hand
        // out of a pocket first.
        fileprivate func landing(_ pressed: Float) -> Float {
            let soon = pressed + RingPoses.quick
            return lead == .dace ? soon : max(soon, when(called) + RingPoses.ready)
        }
        // When everybody starts to take it in. It's when it ended, unless they've
        // got to wait for that hand.
        fileprivate func seen(_ stage: Stage, _ at: Float) -> Float {
            stage == .won ? landing(at) - RingPoses.quick : at
        }
    }

    // MARK: What's going on

    // What anybody at the rail can see. They're all seconds, and they're less
    // than 0 until it's happened.
    private struct Scene {
        let t: Float                            // the clock, which never stops
        let ticket: Int
        let lead: Lead
        let called: Float                       // since the hand started to fall
        let glove: Float                        // since Treve started on his glove
        let going: Float                        // since his hand moved
        let reach: Float                        // how far into it he got, from 0 to `snatch`
        let ending: Stage?                      // won, lost or passed
        let since: Float                        // since they saw it happen

        init(_ lot: Lot, _ clock: Float) {
            let now: Float = clock.isFinite ? clamp(clock, 0, 86400) : 0
            let end = lot.ending(now), start = lot.when(lot.reach)
            var cut = Float.infinity, going: Float = -1, reach: Float = 0
            if let end = end, end.stage != .lost {cut = end.at}
            if now >= start && cut > start {
                going = now - start
                reach = min(going, RingPoses.snatch)
                if now > cut {
                    // Beaten to it. He slows down and stops, and however close he
                    // was he never gets there.
                    let went = cut - start
                    let stop = max(0.00001, min(0.1, 1.2*(RingPoses.snatch - went)))
                    let left = 1 - sat((now - cut)/stop)
                    reach = went + stop/3*(1 - left*left*left)
                }
            }
            t = now
            ticket = lot.ticket
            lead = lot.lead
            called = max(-1, now - lot.when(lot.called))
            self.going = going
            self.reach = reach
            ending = end?.stage
            var since: Float = -1, over = Float.infinity
            if let end = end {
                over = end.at
                since = now - lot.seen(end.stage, end.at)
            }
            self.since = since
            let off = lot.when(lot.glove)
            glove = now >= off && over > off ? now - off : -1
        }

        // Lot 48. They've all agreed to leave it to Dace.
        var fixed: Bool {lead == .dace}

        // How much they're getting on with their own business, from 1 to 0. They
        // stop when something happens, and start again as it blows over.
        var calm: Float {
            let caught = RingPoses.glide(0, 0.8, going)*(1 - RingPoses.glide(1.5, 2.3, since))
            return (1 - caught)*(1 - RingPoses.spell(since, 0, 1.5, 0.8, 0.8))
        }

        // Seconds since it ended one way, or -1 if it didn't.
        func after(_ stage: Stage) -> Float {ending == stage ? since : -1}
        // And since number nine's button was all the way down.
        var landed: Float {ending == .won ? since - RingPoses.quick : -1}

        // How much somebody's mind is on the lot, from 0 to 1. It goes up when
        // the hand starts to fall, and it's back to 0 before they've settled.
        func live(_ late: Float) -> Float {
            RingPoses.glide(late, late + 0.8, called)*(1 - RingPoses.glide(1.3, 2.3, since))
        }
        // The same, but it's over as soon as somebody's got it.
        var tense: Float {RingPoses.glide(0.2, 1, called)*(1 - RingPoses.glide(0, 0.35, since))}
    }

    // MARK: One moment

    // `number` is 1 to 12, and `clock` is seconds on a clock that never goes back.
    static func pose(_ number: Int, _ lot: Lot, _ clock: Float) -> Pose {
        let seat = clamp(number, 1, seats), now = Scene(lot, clock)
        // Their shoulders follow their head round a moment later.
        let act = self.act(seat, now, Scene(lot, clock - 0.12))
        let shoeR = act.footR.shoe, shoeL = act.footL.shoe
        let hips = Basis(V3(act.sway, height(act, shoeR, shoeL), act.ahead), act.turn, -0.3*act.lean, -act.tip)
        let chest = Basis(hips.p, act.turn + act.twist, -act.lean, -act.tilt)
        let head = Basis(chest.at(V3(0, 0.59, -0.005)), act.look, -act.nod, -act.cock)

        let right = hand(seat, 1, act.right, now, chest, head), left = hand(seat, -1, act.left, now, chest, head)
        let r = arm(right.hand, 1, chest), l = arm(left.hand, -1, chest)
        let rl = leg(hips, shoeR, 1), ll = leg(hips, shoeL, -1)
        // The model's body hangs from the floor instead of the hips.
        let body = Basis(p: hips.at(V3(0, -0.91, 0)), x: hips.x, y: hips.y, z: hips.z)
        return Pose(
            button: right.down, body: body, torso: chest, head: head,
            arms: Pair(r: r.upper, l: l.upper), forearms: Pair(r: r.lower, l: l.lower),
            thighs: Pair(r: rl.thigh, l: ll.thigh), shins: Pair(r: rl.shin, l: ll.shin),
            shoes: Pair(r: shoeR, l: shoeL)
        )
    }

    // What somebody's doing, before it's turned into joints. Everything that can
    // go two ways is positive to their right.
    private struct Act {
        var sway: Float = 0                     // hips across,
        var ahead: Float = 0                    // towards the rail
        var sink: Float = 0.005                 // and down
        var turn: Float = 0, tip: Float = 0
        var twist: Float = 0                    // the chest, on top of the hips
        var lean: Float = 0.03                  // over the rail
        var tilt: Float = 0
        var look: Float = 0, nod: Float = 0, cock: Float = 0
        // How far each hand is from its pocket to wherever they put it.
        var right: Float = 0, left: Float = 0
        var footR: Foot, footL: Foot
    }

    private static func act(_ seat: Int, _ now: Scene, _ before: Scene) -> Act {
        let t = now.t, own = luck(seat, 1)
        let r = step(seat, 1, t), l = step(seat, -1, t)
        var act = Act(footR: r.foot, footL: l.foot)
        // Treve and the sleepy one take their time.
        let rate: Float = seat == 1 || seat == treve ? 1.2 : 1.5 + 0.4*own
        let breath = sin(rate*t + 6*own), drift = sin((0.45 + 0.2*own)*t + 9*own)
        act.sway = 0.012*drift + 0.03*(l.off - r.off)
        // The hip over the straight leg goes up, and their shoulders level it out.
        act.tip = -1.2*act.sway
        act.tilt = 0.5*act.sway
        act.lean = 0.02 + 0.03*luck(seat, 4) + 0.011*breath

        // Nobody holds their head quite straight, or quite still.
        let eyes = gaze(seat, now), chase = gaze(seat, before)
        let wander = sin(0.6*t + 5*own), loll = sin(0.37*t + 11*own)
        act.look = eyes.x + 0.03*wander
        act.nod = eyes.y + 0.05*(luck(seat, 5) - 0.4) + 0.008*breath
        act.cock = eyes.z + 0.09*(luck(seat, 6) - 0.5) + 0.02*loll
        act.turn = 0.1*chase.x
        act.twist = 0.34*chase.x
        act.lean += 0.05*chase.y

        if seat == treve {
            loom(now, &act)
        } else if seat == nine {
            play(now, &act)
        } else {
            perform(seat, now, &act)
        }
        return act
    }

    // What the crowd do with themselves, on top of where they're looking.
    private static func perform(_ seat: Int, _ s: Scene, _ act: inout Act) {
        let t = s.t, c = beat(seat, t), won = s.after(.won)
        // Their hands stay in their pockets for lot 48. `chat` is anything that
        // stops when the hand starts to fall.
        let busy: Float = s.fixed ? 0 : s.calm, chat: Float = busy*(1 - s.live(0))
        switch seat {
        case 1:                                 // asleep on the rail
            if s.fixed {return}
            // The rail's holding them up, so it's nearly all in their neck.
            let deep = drowsy(s), jump = spell(won, 0.03, 0.9, 0.16, 1.1)
            act.ahead -= 0.05
            act.sink = 0.012 + 0.004*deep
            act.lean += 0.365 + 0.015*deep - 0.02*jump
            act.turn = 0
            act.twist = 0.16 + 0.1*act.twist
            act.footR.at.z -= 0.05
            act.footL.at.z -= 0.1
            act.left = 1
        case 2:                                 // rocking on their heels
            var k = sin(2.2*t)*spell(c, 0.5, 6.4, 1, 1.2)*busy
            k -= 0.9*spell(won, 0.55, 1.2, 0.45, 0.6)
            let toes: Float = k > 0 ? -0.15*k : -0.09*k
            act.footR.pitch += toes
            act.footL.pitch += toes
            act.ahead += 0.028*k
            act.lean -= 0.04*k
        case 3:                                 // frozen
            let blow = hump(c - 2.9) + hump(c - 4.3)
            act.right = spell(c, 1.8, 8.4, 0.85, 0.9)*busy
            act.left = act.right
            act.nod += 0.1*blow*act.right
            act.lean += (0.05 + 0.03*blow)*act.right
            let shiver = spell(c, 10.6, 12.6, 0.5, 0.6)
            act.tilt += 0.005*shiver*sin(36*t)
        case 4:                                 // in close for the good bit
            let near = rising*spell(c, 13.5, 19, 0.6, 0.7)*chat
            act.right = spell(c, 1.7, 7.4, 0.7, 0.8)*chat
            act.tilt += 0.08*near
            act.sway += 0.02*near
        case 5:                                 // and laughing at it
            let near = rising*spell(c, 13.9, 19, 0.6, 0.7)*chat, laugh = hump((c - 8.2)/1.8)*chat
            act.tilt -= 0.08*near
            act.lean += 0.016*laugh*sin(21*t)
        case 6:                                 // late for something
            let eager: Float = s.fixed ? 0 : 0.7*s.tense
            let tap = spell(c, 5.9, 8.6, 0.4, 0.4)*chat + eager
            act.left = spell(c, 1.5, 3.9, 0.5, 0.55)*chat
            act.footR.pitch += 0.055*tap*(1 - cos(12*t))
        case 7:                                 // as far from Treve as they can get, and delighted when he loses
            let laugh = spell(won, 0.7, 1.7, 0.3, 0.4)
            act.left = spell(c, 4.6, 8.5, 0.8, 0.8)*busy
            act.sway -= 0.045*rising
            act.tilt -= 0.06*rising
            act.footR.at.x -= 0.045*rising
            act.footL.at.x -= 0.045*rising
            act.lean += 0.016*laugh*sin(22*t)
        case 10:                                // very nearly
            act.right = 0.85*tempted(s).hand
            act.twist -= 0.14*act.right
            act.lean += 0.04*act.right
            act.sway += 0.01*sin(1.3*t)
        case 11:                                // arms folded
            act.right = s.fixed ? 0 : 1
            act.left = act.right
            act.lean -= 0.02
        default:                                // both hands on the rail, and out over it to see along the row
            let hold: Float = s.fixed ? 0 : 1, back = spell(c, 9.4, 11.8, 0.7, 0.8)*busy
            let peer = hold*spell(won, 0.5, 1.3, 0.45, 0.7)
            act.right = hold
            act.left = hold
            // They can't turn far without letting go.
            act.look *= 1 - 0.15*hold
            act.turn *= 1 - 0.5*hold
            act.twist *= 1 - 0.65*hold
            act.lean += 0.12*hold + 0.15*back + 0.16*peer
            act.ahead -= 0.08*back + 0.05*peer
        }
    }

    // Treve hardly moves at all, so it shows when he does. He draws himself up
    // with his hand, and then all of him goes down after it.
    private static func loom(_ s: Scene, _ act: inout Act) {
        let g = grab(s), out = 1 - g.home
        act.left = spell(s.glove, 0.05, 1.5, 0.5, 0.55)*(1 - glide(0, 0.5, s.since))
        act.lean += (0.19*g.blow - 0.03*g.up)*out + 0.03*act.left - 0.015
        act.twist += (0.08*g.up - 0.28*g.blow)*out
        act.sway += 0.02*g.up*out
    }

    private static func play(_ s: Scene, _ act: inout Act) {
        let p = aimed(s), won = s.landed
        act.lean += 0.04*p.out + 0.045*p.hold
        // Dace has got a hand on the rail as well, so she can't turn far.
        act.turn *= s.fixed ? 0.5 : 1
        act.twist = (s.fixed ? 0.35 : 0.6)*act.twist - 0.2*p.out
        act.sway += 0.008*p.out
        // Losing takes the air out of them.
        act.lean += 0.06*spell(s.after(.lost), 0.9, 1.5, 0.45, 0.6)
        if s.fixed {
            // Nine years of wages.
            let sob = spell(won, 0.9, 2.3, 0.4, 0.6)
            act.left = 1
            act.lean += 0.05*glide(0.5, 1.4, won)
            act.lean += 0.008*sob*sin(18*s.t)
        } else {
            act.lean -= 0.04*hump((won - 0.5)/1.2)
        }
    }

    // MARK: Where they're looking

    // How far round to their right, how far down, and how far their head's over
    // to the right. Straight ahead's the clock.
    private static func gaze(_ seat: Int, _ s: Scene) -> V3 {
        if seat == 1 && !s.fixed {return dozing(s)}
        // Once Dace has won they go on looking at her, so nothing else comes back.
        let hers: Float = s.fixed ? glide(0, 0.5, s.after(.won)) : 0
        let own = idle(seat, s)*((1 - s.live(0.05*Float(seat % 4)))*(1 - hers))
        if seat == treve {return own + scheming(s)}
        if seat == nine {return own + playing(s)}
        return watching(seat, s, own)
    }
    private static func face(_ yaw: Float, _ nod: Float, _ k: Float) -> V3 {V3(yaw*k, nod*k, 0)}

    // How far they are through whatever they do with themselves. Everybody's is a
    // different length, so it's never the same row twice. Four and five share
    // theirs, because they're talking to each other.
    private static func beat(_ seat: Int, _ t: Float) -> Float {
        switch seat {
        case 1: return loop(t + 5, 17)
        case 2: return loop(t + 2, 11)
        case 3: return loop(t, 19)
        case 4, 5: return loop(t + 1, 23)
        case 6: return loop(t + 8, 13)
        case 7: return loop(t + 1, 21)
        case 8: return loop(t + 3, 29)
        case 9: return loop(t, 15)
        case 10: return loop(t + 9, 16)
        case 11: return loop(t + 2, 31)
        default: return loop(t + 4, 18)
        }
    }

    // Between lots.
    private static func idle(_ seat: Int, _ s: Scene) -> V3 {
        let c = beat(seat, s.t)
        switch seat {
        case 1:
            return face(rising*0.8, 0, spell(c, 4, 6, 0.6, 0.7))
        case 2:                                 // up at the lamp
            return face(0.3, -0.28, spell(c, 7.8, 9.2, 0.6, 0.7))
        case 3:                                 // at their hands, and round to see who's just come in
            return face(0, 0.2, spell(c, 2, 8, 0.7, 0.8)) + face(-rising*0.9, 0, spell(c, 12.2, 14, 0.5, 0.6))
        case 4:                                 // telling number five all about it
            let tell = spell(c, 1, 8.4, 0.5, 0.6) + spell(c, 13.2, 19.2, 0.5, 0.6)
            return face(rising*1.2, 0.05*sin(5.2*c), tell) + face(0, -0.12, hump((c - 8.1)/1.5))
        case 5:                                 // nodding
            let hear = spell(c, 1.5, 8.7, 0.5, 0.6) + spell(c, 13.7, 19, 0.5, 0.6)
            let nods = hump((c - 3)/0.6) + hump((c - 4.9)/0.6) + hump((c - 6.6)/0.7)
            return face(-rising*1.15, 0, hear) + face(0, 0.16, nods) + face(0, -0.14, hump((c - 8.3)/1.6))
        case 6:                                 // at their watch, at the clock, and along the row
            let along = spell(c, 9.2, 10.6, 0.45, 0.55)
            return face(-0.18, 0.55, spell(c, 1.7, 3.9, 0.45, 0.5)) + face(rising*0.85, 0, along)
        case 7:                                 // at Treve, and then anywhere else
            let him = spell(c, 3, 4, 0.35, 0.45) + spell(c, 14.4, 15.1, 0.3, 0.4)
            return face(rising*1.2, 0.12, him) + face(-rising*0.65, -0.05, spell(c, 4.9, 8.8, 0.6, 0.8))
        case 8:                                 // slowly, one way and then the other
            let there = spell(c, 7, 10.2, 1.3, 1.4), back = spell(c, 19, 22, 1.3, 1.4)
            return face(rising*1.1, -0.05, there) + face(-rising, -0.05, back)
        case 9:
            let sides = face(-rising*0.7, 0, spell(c, 3, 4, 0.35, 0.45)) + face(rising*0.8, 0, spell(c, 8, 9.3, 0.4, 0.5))
            return sides + face(0.2, 0.42, spell(c, 11.4, 12.6, 0.45, 0.5))
        case 10:                                // can't keep still
            let sides = face(-rising*1.1, 0.08, spell(c, 5, 6.1, 0.35, 0.4)) + face(rising, 0, spell(c, 12.4, 13.6, 0.35, 0.45))
            return sides + face(0.2, 0.5, spell(c, 1.8, 3.3, 0.4, 0.4)) + face(0, 0.4, spell(c, 9, 10.3, 0.5, 0.5))
        case 11:                                // inspecting them
            let sides = face(-rising*1.1, 0, spell(c, 5, 8.2, 1, 1.1)) + face(rising*0.9, 0, spell(c, 16, 18, 1, 1))
            return sides + face(0, 0.16, hump((c - 24)/1.2))
        default:                                // getting the crick out of their neck
            let roll = spell(c, 3.4, 4.4, 0.5, 0.5) - spell(c, 4.9, 5.9, 0.5, 0.5)
            let along = face(-rising*1.2, 0, spell(c, 13, 14.8, 0.5, 0.6)) + face(0, -0.2, spell(c, 9.6, 11.6, 0.6, 0.6))
            return along + face(0, 0.45, spell(c, 0.8, 2.2, 0.5, 0.5)) + V3(0, 0.1*abs(roll), 0.34*roll)
        }
    }

    // While there's a lot on. Treve and number nine are both the same way from
    // everybody else, except from each other. `own` is what they were looking at
    // anyway.
    private static func watching(_ seat: Int, _ s: Scene, _ own: V3) -> V3 {
        let way: Float = seat < treve ? rising : -rising
        let far = Float(abs(seat - treve)), late: Float = 0.12 + 0.07*far
        // His glove, and then his hand. The ones at the ends don't see that.
        let glove = 0.75*spell(s.glove, late + 0.3, late + 1.1, 0.28, 0.4)*(1 - glide(0, 0.35, s.since))
        let near: Float = far < 5 ? 1 : 0
        let hand = near*glide(late, late + 0.28, s.going)*(1 - glide(0.5, 1.2, s.since))
        // Then they all turn round to whoever beat him to it. If it's Dace they
        // go on looking.
        let won = s.after(.won), bored: Float = 1.35 + 0.03*far
        let back: Float = s.fixed ? 0 : glide(bored, bored + 0.7, won)
        let turned = glide(late + 0.1, late + 0.42, won)*(1 - back)
        // They look round instead of whatever else they were doing, not as well as
        // it. They could be looking at Treve already.
        let round = 1 - (1 - glove)*(1 - hand)*(1 - turned)
        var eyes = own*(1 - round) + face(way*1.27, 0, round)
        eyes += face(0, 0.16, hand*(1 - turned))

        // Nobody looks at him when he wins. They've all got shoes.
        eyes += face(0, 0.34, spell(s.after(.lost), 0.45 + 0.04*far, 1.3, 0.45, 0.7))
        eyes += face(0, 0.2, spell(s.after(.passed), 0.2 + 0.05*far, 1.2, 0.4, 0.7))
        if s.fixed {eyes += face(0, 0.14, s.tense)}

        // Ten and eleven have got something going on.
        if !s.fixed && (seat == 10 || seat == 11) {
            let want = tempted(s)
            if seat == 10 {
                eyes += face(0.15, 0.42, want.hand*(1 - want.seen)) + face(rising*1.2, 0, want.seen)
            } else {
                // Treve they approve of, and number nine they don't.
                let no = hump((won - 0.8)/1.1)
                eyes += face(-rising*1.2, 0.08, want.seen) + face(0, 0.17, hump((s.going - 0.2)/0.65))
                eyes.x += 0.12*no*sin(7.5*(won - 0.9))
            }
            return eyes
        }
        // The rest have a look along the row, to see if his hands have moved.
        // For lot 48 it's Dace they're looking at.
        let at: Float = 1.4 + 3.6*luck(31 &* s.ticket &+ seat, 6)
        let still = s.tense*(1 - glide(0, 0.3, s.glove))*(1 - glide(0, 0.2, s.going))
        return eyes + face(way*0.95, 0, spell(loop(max(0, s.called), 7.8), at, at + 0.5, 0.25, 0.32)*still)
    }

    // Number ten can't leave it alone. A hand comes out, number eleven looks
    // round, and it goes back in. It's at a different moment every lot.
    private static func tempted(_ s: Scene) -> (hand: Float, seen: Float) {
        if s.fixed {return (0, 0)}
        let c = loop(max(0, s.called - 1.2 - 1.6*luck(s.ticket, 7)), 8.6)
        let on = s.tense*(1 - glide(0.05, 0.65, s.glove))*(1 - glide(0.05, 0.65, s.going))
        return (spell(c, 0.1, 1.7, 1.1, 0.6)*on, spell(c, 0.95, 2.6, 0.35, 0.6)*on)
    }

    // Number one sleeps through all of it, unless Treve loses. Then they wake up
    // and look the wrong way.
    private static func dozing(_ s: Scene) -> V3 {
        let c = beat(1, s.t), won = s.after(.won), still = 1 - spell(won, 0, 1.7, 0.15, 0.6)
        let shake: Float = 0.14*still*hump((c - 8.85)/1.2)*sin(11*(c - 8.9))
        let eyes = V3(shake, 0.12 + 0.6*drowsy(s), 0)
        let wrong = face(-rising*0.85, 0, spell(won, 0.15, 0.75, 0.25, 0.3))
        return eyes + wrong + face(rising*1.2, 0, spell(won, 0.9, 1.55, 0.35, 0.5))
    }
    // From 0 awake to 1 with their chin on their chest.
    private static func drowsy(_ s: Scene) -> Float {
        let c = beat(1, s.t), woken = spell(s.after(.won), 0.03, 1.7, 0.2, 0.6)
        let deep = ease(0.6, 8.6, c)*(1 - glide(8.6, 8.9, c))
        return (deep + 0.45*spell(c, 10.5, 14.6, 3, 1.6))*(1 - woken)
    }

    private static func scheming(_ s: Scene) -> V3 {
        let won = s.after(.won), over = 1 - glide(0.05, 0.35, s.since)
        var eyes = face(0, 0.46, spell(s.glove, 0.1, 1.25, 0.35, 0.35)*over)
        eyes += face(0, 0.24, glide(0, 0.35, s.reach)*over)
        // Somebody's beaten him to it, so they get a good long look.
        let back: Float = s.fixed ? 0 : glide(1.45, 2.2, won)
        eyes += face(rising*1.2, 0.05, glide(0.22, 0.72, won)*(1 - back))
        let no: Float = s.fixed ? 0 : hump((won - 0.75)/0.85)
        eyes.x += 0.07*no*sin(8*(won - 0.8))
        // When it's him that's won he makes sure they know.
        return eyes + face(rising*1.1, -0.08, spell(s.after(.lost), 0.5, 1.5, 0.5, 0.7))
    }

    private static func playing(_ s: Scene) -> V3 {
        let won = s.landed, lost = s.after(.lost)
        // Finding the button, and then half an eye on Treve.
        var eyes = V3.zero
        if !s.fixed {eyes = face(0.15, 0.3, spell(s.called, 0.15, 0.55, 0.3, 0.35))}
        let sees = 0.8*spell(s.glove, 0.45, 0.95, 0.25, 0.35) + spell(s.going, 0.14, 0.42, 0.2, 0.25)
        eyes += face(-rising*0.75, 0.12, sees*(1 - glide(0, 0.25, s.since)))
        eyes += face(0, 0.12, hump((won + 0.1)/0.45))
        if s.fixed {
            // It's her boat. She looks at her thumb, and she goes on looking.
            eyes += face(0.12, 0.42, glide(0.5, 1.4, won))
        } else {
            eyes += face(-rising*1.15, 0, spell(won, 0.6, 1.2, 0.3, 0.42)) + face(0, 0.15, hump((won - 0.95)/0.45))
        }
        eyes += face(-rising*1.15, 0.05, spell(lost, 0.22, 0.95, 0.28, 0.4)) + face(0, 0.4, spell(lost, 1.05, 1.55, 0.4, 0.45))
        return eyes + face(0, 0.25, spell(s.after(.passed), 0.3, 1.1, 0.4, 0.6))
    }

    // MARK: Feet

    private struct Foot {
        var at: V3                              // the floor under the ankle, or above it in a step
        var yaw: Float
        var pitch: Float                        // toes up

        // It turns on the back of the heel or the tip of the toe, so neither goes
        // through the floor. One takes over from the other gradually, a
        // millimetre up, because a leg's nearly straight and any jerk at the
        // ankle is four times as big at the knee.
        var shoe: Basis {
            let c = cos(pitch), s = sin(pitch)
            let heel: Float = 0.13*c + 0.106*s, toe: Float = 0.118*c - 0.186*s
            let k: Float = sat(0.5 + (toe - heel)/0.008)
            let high: Float = mix(heel, toe, k) + 0.004*k*(1 - k)
            let back: Float = 0.106*c - 0.13*s - 0.106, front: Float = 0.186 - 0.186*c - 0.118*s
            let way = V3(sin(yaw), 0, cos(yaw))
            return Basis(at + way*mix(back, front, k) + up*high, yaw, pitch)
        }
    }

    // Nobody stands still for long. Every few seconds a foot moves a couple of
    // centimetres, right and then left. `off` is how much weight's off it.
    private static func step(_ seat: Int, _ side: Float, _ t: Float) -> (foot: Foot, off: Float) {
        let every: Float = 9 + 5*luck(seat, 2), phase: Float = side > 0 ? 0.25 : 0.75
        let turns = t/every + luck(seat, 3), n = floor(turns)
        let since = (turns - n - phase)*every
        let a = spot(seat, side, Int(n)), b = spot(seat, side, Int(n) + 1)
        let at = lerp(a, b, glide(0, 0.45, since)), high = hump(since/0.45)
        let foot = Foot(at: V3(at.x, 0.02*high, at.z), yaw: at.y, pitch: -0.12*high)
        return (foot, hump((since + 0.3)/1.05))
    }
    // Where it goes: across, which way it points, and forward.
    private static func spot(_ seat: Int, _ side: Float, _ n: Int) -> V3 {
        let which = side > 0 ? 10 : 20
        let x = 0.1 + 0.018*(2*luck(seat, 8*n + which) - 1)
        let yaw = 0.13 + 0.07*(2*luck(seat, 8*n + which + 1) - 1)
        return V3(side*x, side*yaw, 0.03*(2*luck(seat, 8*n + which + 2) - 1))
    }

    // MARK: Hands

    // Where a hand goes and which way up it is. `grip` and `elbow` are for a
    // right arm, and mirrored for a left.
    private struct Hand {
        var at: V3
        var turn: Float                         // 0 with the palm down, pi/2 with the thumb up, pi with the palm up
        var grip: V3                            // the point of the forearm that goes to `at`
        var elbow: V3                           // the way it points, from the chest
    }

    // Down to the wrist in a coat pocket. `side` is 1 for the right hand.
    private static func pocket(_ side: Float, _ chest: Basis) -> Hand {
        Hand(at: chest.at(V3(side*0.1256, 0.09, 0.0755)), turn: 1.5, grip: V3(0.012, -0.25, 0.028), elbow: V3(1, 0, 0.05))
    }
    // On the way out of it, just clear.
    private static func leaving(_ side: Float, _ chest: Basis) -> V3 {chest.at(V3(side*0.235, 0.17, 0.08))}

    // From one place to another. It sets off towards `out` and comes in from
    // `over`. Coming out of a pocket the thumb tips away from their coat, and
    // the hand doesn't turn over until it's well clear.
    private static func arc(_ a: Hand, _ out: V3, _ over: V3, _ b: Hand, _ u: Float) -> Hand {
        if u <= 0 {return a}
        if u >= 1 {return b}
        let v = 1 - u
        let first = a.at*(v*v*v) + out*(3*v*v*u)
        let last = over*(3*v*u*u) + b.at*(u*u*u)
        let k = u*u*(3 - 2*u)
        var hand = between(a, b, k)
        hand.at = first + last
        // It doesn't tip if it's hardly leaving, and it doesn't wait if it's
        // turning that way anyway.
        let tip: Float = 0.3*sat(distance(a.at, out)/0.135)*hump(u/0.7)
        let turned: Float = b.turn > a.turn ? k : ease(0.4, 1, u)
        hand.turn = mix(a.turn*(1 + tip), b.turn, turned)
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

    // The heel of a hand on the rail, with the fingers over the far side. Any
    // further forward and the thumb would be in the rail.
    private static func holding(_ x: Float) -> Hand {
        Hand(at: V3(x, railTop, 0.382), turn: 0.08, grip: V3(-0.0108, -0.265, 0.034), elbow: V3(0.5, -0.75, -0.35))
    }

    // Where each of them has a hand when it's out, and which way it comes in from.
    private static func place(_ seat: Int, _ side: Float, _ s: Scene, _ chest: Basis, _ head: Basis) -> (to: Hand, over: V3) {
        let t = s.t, c = beat(seat, t)
        let tips = V3(0.006, -0.39, 0.045)
        switch seat {
        case 1:                                 // the whole forearm flat on the rail, wherever their shoulder is
            // Their thumb and their elbow are both over the rail too. Rolling it
            // any further lifts one and sinks the other.
            var to = Hand(at: V3(side*0.185, railTop + 0.046, 0.38), turn: 0.05, grip: V3(0.008, -0.12, 0.0145), elbow: V3(1, 0, 0))
            to.elbow = level(to, side, to.at.y + 0.0013, chest)
            return (to, to.at + V3(side*0.04, 0.1, -0.1))
        case 3:                                 // both at their mouth to be blown on, and then a rub
            let mouth = Hand(at: head.at(V3(side*0.027, 0.045, 0.16)), turn: 0, grip: tips, elbow: V3(0.25, -1, 0.35))
            var rub = mouth
            rub.at = chest.at(V3(side*0.022, 0.38, 0.25)) + V3(0, 0.021, 0.008)*(side*sin(13*t))
            rub.turn = 0.95
            let to = between(mouth, rub, glide(5.3, 6.1, c))
            // In from well out in front, or their elbow would have to fold flat.
            return (to, to.at + chest.rotate(V3(side*0.03, -0.13, 0.16)))
        case 4:                                 // it was this big
            let across: Float = 0.04*sin(1.9*t), high: Float = 0.03*sin(2.7*t + 1), out: Float = 0.02*sin(1.3*t)
            let to = Hand(at: chest.at(V3(side*0.235 + across, 0.27 + high, 0.25 + out)), turn: 2.3 + 0.35*sin(1.9*t + 0.6),
                          grip: V3(0.004, -0.3, 0.046), elbow: V3(0.35, -1, -0.4))
            return (to, to.at + chest.rotate(V3(side*0.05, -0.04, -0.05)))
        case 6:                                 // a watch
            let to = Hand(at: chest.at(V3(side*0.06, 0.31, 0.25)), turn: 0.35, grip: V3(0.012, -0.21, 0.025),
                          elbow: V3(0.9, -0.5, 0.1))
            return (to, to.at + chest.rotate(V3(side*0.08, -0.05, 0.04)))
        case 7:                                 // their nose
            let to = Hand(at: head.at(V3(side*0.018, 0.075, 0.148)), turn: 0.9, grip: tips, elbow: V3(0.5, -1, 0.3))
            return (to, to.at + chest.rotate(V3(-side*0.02, -0.17, 0.2)))
        case 8:                                 // Treve's left, pulling his right glove off by the fingers
            let g = s.glove
            let tugs = hump((g - 0.5)/0.22) + hump((g - 0.72)/0.22) + hump((g - 0.94)/0.24)
            let away = 0.018*tugs + 0.15*glide(1.12, 1.4, g)
            let to = Hand(at: chest.at(V3(side*(0.072 + away), 0.205 + 0.1*away, 0.29)), turn: 0.4, grip: tips,
                          elbow: V3(0.6, -0.7, -0.2))
            return (to, to.at + chest.rotate(V3(side*0.1, -0.02, 0.02)))
        case 9:                                 // Dace's left
            let to = holding(side*0.24)
            return (to, to.at + V3(side*0.02, 0.1, -0.1))
        case 10:                                // very nearly
            let to = Hand(at: button + V3(-0.0105, 0.07, 0.017), turn: 0, grip: V3(-0.013, -0.395, 0.042),
                          elbow: V3(0.5, -0.75, -0.5))
            return (to, to.at + V3(0.03, 0.06, -0.1))
        case 11:                                // folded, with the right one on top
            let r = side > 0
            let at = r ? V3(-0.1, 0.31, 0.258) : V3(0.1, 0.152, 0.252)
            let to = Hand(at: chest.at(at), turn: r ? 1.5 : 2.2, grip: tips, elbow: r ? V3(0.54, -0.83, 0.13) : V3(0.7, -0.71, 0.04))
            return (to, to.at + chest.rotate(V3(side*0.1, -0.02, 0.1)))
        default:                                // a good wide hold of the rail
            let to = holding(side*0.34)
            return (to, to.at + V3(side*0.02, 0.1, -0.1))
        }
    }

    // One hand, and how far down the button it's pushed theirs.
    private static func hand(_ seat: Int, _ side: Float, _ out: Float, _ s: Scene, _ chest: Basis, _ head: Basis) -> (hand: Hand, down: Float) {
        let rest = pocket(side, chest)
        if seat == treve && side > 0 {return taking(s, rest, chest)}
        if seat == nine && side > 0 {return pressing(s, rest, chest)}
        if out <= 0 {return (rest, 0)}
        let p = place(seat, side, s, chest, head)
        return (arc(rest, leaving(side, chest), p.over, p.to, out), 0)
    }

    // How far Treve's got: his hand up in the air, then down on the button, then
    // off it again, then home.
    private static func grab(_ s: Scene) -> (up: Float, blow: Float, off: Float, home: Float) {
        let u = sat((s.reach - 0.56)/0.3), took = s.after(.lost), beaten: Float = took < 0 ? s.since : -1
        let off = glide(0.75, 1, took) + glide(0.12, 0.42, beaten)*ease(0.25, 0.55, s.reach)
        let home = glide(0.85, 1.95, took) + glide(0.5, 1.6, beaten)
        return (glide(0.02, 0.6, s.reach), u*u*u*(4 - 3*u), off, home)
    }

    // His hand goes up where everybody can see it, hangs there for a moment and
    // comes down flat.
    private static func taking(_ s: Scene, _ rest: Hand, _ chest: Basis) -> (hand: Hand, down: Float) {
        let g = grab(s), out = leaving(1, chest), bared = glide(0, 0.5, s.glove)
        var from = rest, lift = out
        if bared > 0 {
            // It's been out already to have its glove pulled off, and now it's
            // waiting by the button.
            let peel = Hand(at: chest.at(V3(-0.03, 0.2, 0.285)), turn: 0.5, grip: V3(0.006, -0.39, 0.045), elbow: V3(0.6, -0.7, -0.2))
            let bare = Hand(at: V3(0.165, 1.14, 0.27), turn: 0.15, grip: V3(-0.0117, -0.38, 0.046), elbow: V3(0.7, -0.6, -0.45))
            from = arc(rest, out, peel.at + chest.rotate(V3(0.1, -0.02, 0.02)), peel, bared)
            from = between(from, bare, glide(1.3, glove, s.glove))
            lift = lerp(out, from.at + V3(0.01, 0.1, -0.04), bared)
        }
        // The flat of his hand, with his fingertips past the edge. It's turned
        // up a bit on one side to keep his thumb out of the button.
        var flat = Hand(at: button + V3(-0.014, -depth, 0.051), turn: 0.2, grip: V3(-0.0117, -0.38, 0.032), elbow: V3(0.5, -0.85, -0.55))
        var high = flat
        high.at += V3(0.03, 0.212, -0.07)
        high.turn = 0.25
        // Whoever's won, it comes straight up before it goes anywhere else. His
        // forearm stays as flat as it was, even when he turns round to gloat.
        let clear = 0.05*g.off
        flat.at.y += clear
        flat.elbow = level(flat, 1, flat.at.y + 0.03, chest)
        flat.at.y -= clear
        var hand = between(arc(from, lift, high.at + V3(0.03, -0.04, -0.1), high, g.up), flat, g.blow)
        hand.at.y += clear
        let down: Float = g.blow > 0 && g.home == 0 ? clamp(button.y - hand.at.y, 0, depth) : 0
        // The further it's been, the further round it goes to get home.
        let far = max(g.up, bared)
        let round = lerp(rest.at, out, far), back = hand.at + V3(0, 0.1, -0.06)*far
        return (arc(rest, round, back, hand, 1 - g.home), down)
    }

    // How far number nine's hand is from a pocket to over the button, and how far
    // down they're holding it.
    private static func aimed(_ s: Scene) -> (out: Float, hold: Float) {
        let t = s.landed, press = glide(-quick, 0, t)
        if s.fixed {return (1, press*(1 - glide(1.5, 1.85, t)))}
        let home = glide(0.75, 1.6, t) + glide(0.55, 1.5, s.after(.lost)) + glide(0.35, 1.3, s.after(.passed))
        return (glide(0.05, 0.62, s.called)*(1 - home), press*(1 - glide(0.55, 0.8, t)))
    }

    // Jo's hand waits over the button, and gets closer as the price comes down.
    // Dace's thumb has been on it since before anybody else came in.
    private static func pressing(_ s: Scene, _ rest: Hand, _ chest: Basis) -> (hand: Hand, down: Float) {
        let p = aimed(s)
        if s.fixed {
            let lift = 0.02*spell(s.after(.lost), 0.25, 1.3, 0.3, 0.7)
            let at = button + V3(0, 0.0125 + lift - depth*p.hold, 0.005)
            return (Hand(at: at, turn: -0.4, grip: V3(-0.012, -0.35, 0.094), elbow: V3(0.8, -0.5, -0.5)), depth*p.hold)
        }
        let near = mix(0.075, 0.045, ease(0, 7, s.called)) + 0.003*sin(2.1*s.t)
        let flinch = 0.05*hump((s.after(.lost) - 0.02)/0.4)
        // Their fingertips, turned up a bit on one side to keep their thumb clear.
        let high = mix(near, -depth, p.hold) + flinch
        let to = Hand(at: button + V3(0, high, 0.023), turn: 0.2, grip: V3(-0.013, -0.395, 0.03), elbow: V3(0.5, -0.75, -0.5))
        // Up and back, so their little finger clears the button on the way home.
        return (arc(rest, leaving(1, chest), to.at + V3(0.04, 0.09, -0.06), to, p.out), clamp(-high, 0, depth))
    }

    // MARK: Joints

    // As high as they can stand with their feet where they are.
    private static func height(_ act: Act, _ shoeR: Basis, _ shoeL: Basis) -> Float {
        let hips = Basis(V3(act.sway, 0, act.ahead), act.turn, -0.3*act.lean, -act.tip)
        let r = hips.at(V3(0.095, 0, 0)) - shoeR.p, l = hips.at(V3(-0.095, 0, 0)) - shoeL.p
        let most = min(stretch(r), stretch(l))
        // Up on their toes takes the rest of them up too.
        let toes = 0.5*(shoeR.p.y - act.footR.at.y + shoeL.p.y - act.footL.at.y) - 0.13
        return min(0.91 - act.sink + toes, most)
    }
    private static func stretch(_ d: V3) -> Float {
        max(0.1, 0.603 - d.x*d.x - d.z*d.z).squareRoot() - d.y
    }

    private static func arm(_ hand: Hand, _ side: Float, _ chest: Basis) -> (upper: Basis, lower: Basis) {
        let shoulder = chest.at(V3(0.228*side, 0.48, 0))
        let grip = V3(side*hand.grip.x, hand.grip.y, hand.grip.z)
        let rest = V3(0.022*side, -0.29, 0.004)
        let pole = chest.rotate(V3(side*hand.elbow.x, hand.elbow.y, hand.elbow.z))
        let elbow = bend(shoulder, hand.at, length(rest), length(grip), pole)
        // Palm down is square to the arm. `inward` is level, to the other hand.
        let line = unit(elbow.end - elbow.at)
        let under = unit(line*line.y - up)
        let inward = unit(V3(line.z, 0, -line.x))*(-side)
        let palm = under*cos(hand.turn) + inward*sin(hand.turn)
        let upper = aim(shoulder, rest, V3(1, 0, 0), to: elbow.at - shoulder, -elbow.hinge)
        return (upper, aim(elbow.at, grip, V3(-side, 0, 0), to: line, palm))
    }

    // Which way an elbow has to point to be at some height, out to its own side.
    private static func level(_ hand: Hand, _ side: Float, _ height: Float, _ chest: Basis) -> V3 {
        let shoulder = chest.at(V3(0.228*side, 0.48, 0)), rest = V3(0.022, -0.29, 0.004)
        let line = unit(hand.at - shoulder), above = unit(up - line*line.y), across = cross(above, line)*side
        let flat = bend(shoulder, hand.at, length(rest), length(hand.grip), across)
        let wide = max(0.001, dot(flat.at - shoulder, across))
        let k = clamp((height - flat.at.y)/(wide*above.y), -1, 1)
        let out = above*k + across*(1 - k*k).squareRoot()
        return V3(side*dot(out, chest.x), dot(out, chest.y), dot(out, chest.z))
    }

    private static func leg(_ hips: Basis, _ shoe: Basis, _ side: Float) -> (thigh: Basis, shin: Basis) {
        let thigh = V3(-0.00285*side, -0.41, 0.012), shin = V3(-0.0019*side, -0.37, -0.012)
        let hip = hips.at(V3(0.095*side, 0, 0))
        let ahead = hips.z + shoe.z + hips.x*(0.2*side)
        let knee = bend(hip, shoe.p, length(thigh), length(shin), ahead)
        let upper = aim(hip, thigh, V3(1, 0, 0), to: knee.at - hip, knee.hinge)
        return (upper, aim(knee.at, shin, V3(1, 0, 0), to: knee.end - knee.at, knee.hinge))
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
    // Up over `rise` seconds from `a`, and down again over `fall` from `b`.
    private static func spell(_ t: Float, _ a: Float, _ b: Float, _ rise: Float, _ fall: Float) -> Float {
        glide(a, a + rise, t)*(1 - glide(b, b + fall, t))
    }
    // Round and round every `length` seconds.
    private static func loop(_ t: Float, _ length: Float) -> Float {t.truncatingRemainder(dividingBy: length)}
    // From 0 to 1, and always the same for the same two numbers.
    private static func luck(_ a: Int, _ b: Int) -> Float {
        var dice = RNG((a &* 7919) ^ (b &* 104_729))
        _ = dice.next()
        return dice.f()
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
