import Foundation
import simd

// Flying a Doo: one flight over Canting Basin, from both boards and back.
//
// The birds move along joined-up paths. There's a straight run off the board,
// a ring round the middle of the basin, a straight glide back to a board, and
// a curve for going round again. Position comes from progress along those
// paths, so nothing jumps, and every path stays on the water side of the
// boards. Tam's bird also moves aside when the two get close. The ring turns
// anticlockwise seen from above.
//
// Local metres: x east, z north, y up, quay level at 0, water at -2.4.
// V2 and V3 come from the project. DOO-NOTES.md explains how to map it all.
struct Doo: Equatable {

    // MARK: What the game reads

    enum Stage: String, CaseIterable {
        case launch     // going up, no control yet
        case circling   // the player steers their own bird
        case inStep     // both birds beat together, so it's time to call
        case landing    // somebody has called: stand still
        case settling   // both down, wings folding
        case over       // finished, and `outcome` is final
    }
    enum Outcome: String, CaseIterable {
        case won        // both birds on Senga's board
        case alone      // each bird on its own board
        case lost       // both birds on Tam's board
    }
    // What a caption could say. It changes slowly enough to read.
    enum Cue: String, CaseIterable {
        case watch, tighten, widen, climb, sink, hold, call, still
    }
    enum Plumage: String, CaseIterable {
        case redChequer, blueBar, black, mealy, white, grizzle, silver
    }

    struct Bird: Equatable {
        var p: V3
        var velocity: V3 = .zero
        var yaw: Float              // clockwise from north, like the rest of the game
        var pitch: Float = 0        // nose up is positive
        var bank: Float = 0         // left wing down is positive
        var phase: Float = 0        // wing beat, 0 to 2 pi, wings highest at 0
        var amplitude: Float = 0    // 0 gliding, about 0.6 cruising, 1.15 the sign
        var feet: Float = 1         // 0 tucked, 1 down
        var fold: Float = 1         // 0 wings open, 1 folded
        var perched = true
        let plumage: Plumage
    }

    private(set) var first: Bird    // Senga's, the player's bird
    private(set) var second: Bird   // Tam's
    private(set) var stage = Stage.launch
    // Set when somebody calls. Crowding the board can still turn a win into
    // `alone`, so it's only final once the stage is `over`.
    private(set) var outcome: Outcome?
    private(set) var cue = Cue.watch
    private(set) var clock: Float = 0
    private(set) var gap: Float = 0         // metres round the ring to Tam's bird, + ahead
    private(set) var bond: Float = 0        // 0 to 1, in step from 0.7
    private(set) var together: Float = 0    // 0 to 1, how far the wings have fallen in step
    private(set) var shoos = 0              // times the player has put the birds up again
    private(set) var focus: V3              // slow point for a steady camera to look at
    let rival: Rival

    // MARK: Numbers to tune

    static let senga = V3(0, 2.48, -28.28)
    static let tam = V3(0, 2.48, 28.28)
    static let berth: Float = 0.55          // how far along the board a guest sits
    static let inner: Float = 8.5           // the player's tightest circle
    static let outer: Float = 18            // and widest
    static let low: Float = 6.5             // the player's lowest
    static let high: Float = 17             // and highest
    static let room: Float = 1.35           // least space between two flying birds
    static let standing: Float = 2.34       // this near a board puts birds up
    static let walking: Float = 4.4         // the same, on the move
    static let timeLimit: Float = 44        // Tam calls by now whatever happens
    static let lastScare: Float = 43        // after this they land anyway
    private static let cruise: Float = 9

    // MARK: Tam's birds

    // One for each win, then round again a little quicker.
    struct Rival: Equatable {
        enum Habit: String, CaseIterable {
            case steady     // one even circle
            case climber    // tight, going up and down: let it come round to you
            case breather   // in and out
            case skimmer    // wide and low: chase it
            case feinter    // holds a line, then slides to another
            case oldHand    // a bit of everything
        }
        let habit: Habit
        let plumage: Plumage
        let wait: Float         // seconds it sits after yours has gone
        let beat: Float         // its own wingbeats a second
        let patience: Float     // seconds in step before Tam calls
        let tempo: Float

        init(wins: Int) {
            let n = max(0, wins)
            let all = Habit.allCases
            let kind = all[n % all.count]
            let again = min(n/all.count, 3)
            habit = kind
            tempo = 1 + 0.08*Float(again)
            patience = max(2, 4 - 0.25*Float(min(n, 8)))
            switch kind {
            case .steady: plumage = .blueBar; wait = 1.7; beat = 3.3
            case .climber: plumage = .black; wait = 0; beat = 3.6
            case .breather: plumage = .mealy; wait = 1; beat = 3.1
            case .skimmer: plumage = .white; wait = 0.9; beat = 2.5
            case .feinter: plumage = .grizzle; wait = 1.3; beat = 3.5
            case .oldHand: plumage = .silver; wait = 0.2; beat = 2.4
            }
        }

        // About how wide it flies over a whole flight.
        var middle: Float {
            switch habit {
            case .steady: return 12.5
            case .climber: return 10.4
            case .breather: return 12.8
            case .skimmer: return 14.6
            case .feinter: return 12.1
            case .oldHand: return 12.6
            }
        }

        // Circle radius and height, seconds after it reaches the ring. Every
        // one starts level, because that's how the run off the board ends.
        func lane(_ seconds: Float) -> V2 {
            let t = seconds*tempo
            switch habit {
            case .steady: return V2(12.5, 9.6 + 0.8*Rival.wave(t, 13))
            case .climber: return V2(10.4, 9 + 5*Rival.wave(t, 21))
            case .breather: return V2(10.6 + 4.4*Rival.wave(t, 16), 10.4)
            case .skimmer: return V2(14.6, 7 + 1.3*Rival.wave(t, 10))
            case .feinter: return Rival.feint(t)
            case .oldHand: return V2(11 + 3.2*Rival.wave(t, 17), 8.6 + 3.8*Rival.wave(t, 13))
            }
        }
        private static func wave(_ t: Float, _ period: Float) -> Float {
            0.5 - 0.5*cos(2*Float.pi*t/period)
        }
        private static func feint(_ t: Float) -> V2 {
            let lanes = [V2(12.4, 10.2), V2(10.8, 11.8), V2(13.2, 9.4)]
            let rest: Float = 4.6
            let move: Float = 3.6
            let n = Int(t/(rest + move))
            let into = t - Float(n)*(rest + move)
            let x = min(max((into - rest)/move, 0), 1)
            let k = x*x*(3 - 2*x)
            let a = lanes[n % 3]
            let b = lanes[(n + 1) % 3]
            return a*(1 - k) + b*k
        }
    }

    // MARK: State

    private enum Leg: Equatable {case perch, rise, ring, glide, around}

    // How a bird is getting about. `Bird` is only what it looks like.
    private struct Flight: Equatable {
        var leg = Leg.perch
        var seat: V3                // where it's sitting, or last sat
        var berth: V3               // where it'll land when it's called
        var nest: V2                // radius and height to come home from
        var wait: Float?            // seconds until it leaves the board
        var radius: Float = 12.5
        var height: Float = 9.5
        var bearing: Float = 0      // on the ring, anticlockwise from east
        var swing: Float = 0        // metres a second outwards
        var climb: Float = 0        // and upwards
        var speed: Float = 0
        var pace: Float = 0         // how fast it's really going round
        var time: Float = 0         // seconds on the ring
        var along: Float = 0        // metres into a straight, seconds into a curve
        var length: Float = 1       // of the whole straight or curve
        var from = V3.zero
        var to = V3.zero
        var leaving = V3.zero       // velocity at each end of a curve
        var joining = V3.zero
        var slope: Float = 0        // at the top of a glide
        var top: Float = 10.4       // fastest it glides
        var brake: Float = 3.4      // and how hard it slows for the board
        var aim: Float?             // last angle left to turn to face the board
        var air: Float = 0          // 0 on a board, 1 well clear of it
        var homing = false
        var spooked = false         // too late to turn away, so it's touch and go
    }

    private var mine: Flight
    private var theirs: Flight
    private var asked: Float = 0        // seconds in step without a call
    private var grace: Float = 0        // seconds left in which a call still wins
    private var longWay = false         // captions: quicker to let it come round
    private var close: Float = 0        // 0 to 1, how well the two are flying together
    private var calm: Float = 0
    private var rest: Float = 0         // seconds since both came down
    private var cueAge: Float = 0
    private var pressed = false
    private var aside = V3.zero         // how far Tam's bird is off its own path
    private var sway = V3.zero          // and how fast it's heading back
    private var space: Float = 0        // the least room allowed, last tick
    private var drift: V3

    init(wins: Int) {
        let other = Rival(wins: wins)
        let start = other.lane(0)
        rival = other
        first = Bird(p: Doo.senga, yaw: 0, plumage: .redChequer)
        second = Bird(p: Doo.tam, yaw: Float.pi, phase: 2, plumage: other.plumage)
        mine = Flight(seat: Doo.senga, berth: Doo.senga, nest: V2(10.6, 6.8), wait: 0.35)
        theirs = Flight(seat: Doo.tam, berth: Doo.tam, nest: V2(12.2, 7.8),
                        wait: 0.35 + other.wait, radius: start.x, height: start.y)
        focus = V3(0, 5, -8)
        drift = V3(0, 5, -8)
    }

    // MARK: One tick

    // steer: -1 tightens the circle, +1 widens it. pitch: +1 climbs, -1 sinks.
    // call: true on the tick it's pressed. player: x and z in basin metres.
    // It's safe to keep calling this once the flight is over. The birds just
    // sit there, and nothing the player does moves them.
    mutating func step(_ dt: Float, _ steer: Float, _ pitch: Float, _ call: Bool,
                       _ player: V2, _ moving: Bool) {
        if call {pressed = true}
        guard dt.isFinite, dt >= 0.0005 else {return}
        // A long frame is cut up. A stall longer than this just loses time.
        let span = min(dt, 0.25)
        let parts = max(1, Int((span*60 - 0.01).rounded(.up)))
        let part = span/Float(parts)
        let wide = Sky.stick(steer)
        let lift = Sky.stick(pitch)
        for _ in 0..<parts {advance(part, wide, lift, player, moving)}
    }

    private mutating func advance(_ dt: Float, _ wide: Float, _ lift: Float,
                                  _ player: V2, _ moving: Bool) {
        clock += dt
        // Calls are judged on what was on screen when the key went down. One
        // during the launch is ignored, as the same key sends the birds up.
        let call = pressed
        pressed = false
        if stage == .circling || stage == .inStep {
            if call {
                finish(grace > 0 ? .won : .alone)
            } else if clock >= Doo.timeLimit || (stage == .inStep && asked >= rival.patience) {
                finish(.lost)
            }
        } else if stage == .landing || stage == .settling {
            scare(dt, player, moving)
        }
        move(dt, wide, lift)
        court(dt)
        beat(dt)
        show(dt)
        settle(dt)
        guide(dt, player)
        look(dt)
    }

    // MARK: Calls and crowding

    private mutating func finish(_ result: Outcome) {
        outcome = result
        stage = .landing
        let along = V3(-Doo.berth, 0, 0)
        mine.berth = result == .lost ? Doo.tam + along : Doo.senga
        theirs.berth = result == .won ? Doo.senga + along : Doo.tam
        mine.speed = mine.pace
        mine.homing = true
        theirs.homing = true
    }

    // Too near a board that's in use. The first time they all go round again.
    // The second time the visitor gives up and goes home.
    private mutating func scare(_ dt: Float, _ player: V2, _ moving: Bool) {
        calm = max(0, calm - dt)
        guard shoos < 2, calm == 0, clock < Doo.lastScare else {return}
        let reach = moving ? Doo.walking : Doo.standing
        for board in [Doo.senga, Doo.tam] {
            guard distance(player, V2(board.x, board.z)) < reach else {continue}
            let a = Doo.nervous(mine, board)
            let b = Doo.nervous(theirs, board)
            guard a || b else {continue}
            shoos += 1
            calm = 3
            Doo.spook(&mine, board, 0)
            Doo.spook(&theirs, board, 0.25)
            if shoos == 2 {
                outcome = .alone
                mine.berth = Doo.senga
                theirs.berth = Doo.tam
            }
            stage = .landing
            return
        }
    }

    private static func uses(_ f: Flight, _ board: V3) -> Bool {
        switch f.leg {
        case .perch: return f.seat.z*board.z > 0
        case .glide: return f.to.z*board.z > 0
        case .rise, .ring, .around: return false
        }
    }
    private static func nervous(_ f: Flight, _ board: V3) -> Bool {
        guard uses(f, board) else {return false}
        if f.leg == .perch {return f.wait == nil}
        let left = f.length - f.along
        return left >= 2.6 && left <= 7
    }
    private static func spook(_ f: inout Flight, _ board: V3, _ delay: Float) {
        guard uses(f, board) else {return}
        if f.leg == .perch {
            guard f.wait == nil else {return}
            f.radius = f.nest.x
            f.height = f.nest.y
            f.wait = delay
        } else if f.length - f.along >= 2.6 {
            goRound(&f)
        } else {
            f.spooked = true
        }
    }

    // MARK: Getting about

    private mutating func move(_ dt: Float, _ wide: Float, _ lift: Float) {
        // `later` means the other bird is already on its way in to the same board.
        if mine.leg == .ring && !mine.homing {
            steer(dt, wide, lift)
        } else {
            let later = theirs.leg == .glide && theirs.to.z*mine.berth.z > 0
            Doo.fly(&mine, dt, later)
        }
        if theirs.leg == .ring && !theirs.homing {
            roam(dt)
        } else {
            let later = mine.leg == .glide && mine.to.z*theirs.berth.z > 0
            Doo.fly(&theirs, dt, later)
        }
        mine.air = min(mine.air + 1.6*dt, Doo.clear(mine))
        theirs.air = min(theirs.air + 1.6*dt, Doo.clear(theirs))
    }

    // The player's bird on the ring. Both birds fly at the same speed, so a
    // tight circle gets round sooner and a wide one later.
    private mutating func steer(_ dt: Float, _ wide: Float, _ lift: Float) {
        let sweep = Sky.follow(mine.swing, wide*3, dt, 0.2)
        var swing = Sky.creep(mine.swing, sweep, 13*dt)
        swing = min(swing, (Doo.outer - mine.radius)*2.4)
        swing = max(swing, (Doo.inner - mine.radius)*2.4)
        let wish: Float = lift > 0 ? lift*2.4 : lift*2.8
        let rise = Sky.follow(mine.climb, wish, dt, 0.2)
        var climb = Sky.creep(mine.climb, rise, 11*dt)
        climb = min(climb, (Doo.high - mine.height)*2.4)
        climb = max(climb, (Doo.low - mine.height)*2.4)
        mine.swing = swing
        mine.climb = climb
        mine.radius += swing*dt
        mine.height += climb*dt
        // Sinking picks up a little speed and climbing costs a little.
        mine.speed = Sky.follow(mine.speed, Doo.cruise - 0.3*climb, dt, 0.4)
        var rate = mine.speed/mine.radius
        // Once the two are flying together it's easier to stay than to leave.
        if theirs.leg == .ring {
            let other = theirs.speed/theirs.radius
            rate += (other - rate)*0.5*close
        }
        mine.pace = rate*mine.radius
        mine.bearing = Sky.wrap(mine.bearing + rate*dt)
        mine.time += dt
    }

    private mutating func roam(_ dt: Float) {
        theirs.time += dt
        let lane = rival.lane(theirs.time)
        theirs.swing = (lane.x - theirs.radius)/dt
        theirs.climb = (lane.y - theirs.height)/dt
        theirs.radius = lane.x
        theirs.height = lane.y
        theirs.speed = Sky.follow(theirs.speed, Doo.cruise - 0.3*theirs.climb, dt, 0.4)
        theirs.bearing = Sky.wrap(theirs.bearing + theirs.speed/theirs.radius*dt)
    }

    // Everything neither the player nor the rival's habit decides.
    private static func fly(_ f: inout Flight, _ dt: Float, _ later: Bool) {
        switch f.leg {
        case .perch:
            guard let left = f.wait else {return}
            if left <= dt {takeOff(&f)} else {f.wait = left - dt}
        case .rise:
            f.speed = min(cruise, f.speed + 6.2*dt)
            f.along += f.speed*dt
            if f.along >= f.length {joinRing(&f, (f.along - f.length)/f.speed)}
        case .around:
            f.along += dt
            if f.along >= f.length {joinRing(&f, f.along - f.length)}
        case .ring:
            swoop(&f, dt)
            let turn = toBoard(f)
            if let last = f.aim, last > 0, last < 1, turn <= 0, turn > -1, f.height < 12 {
                leaveRing(&f, later)
            } else {
                f.aim = turn
            }
        case .glide:
            let left = f.length - f.along
            var speed = f.speed + Sky.hold(f.top - f.speed, -3*dt, 4*dt)
            speed = min(speed, (2*f.brake*left).squareRoot())
            if left < 0.002 || speed*dt >= left {
                touchDown(&f)
            } else {
                f.speed = speed
                f.along += speed*dt
            }
        }
    }

    // Called home: drop, close in and pick up speed until the board is dead
    // ahead.
    private static func swoop(_ f: inout Flight, _ dt: Float) {
        let down = Sky.hold((f.nest.y - f.height)*1.5, -3.6, 2)
        let narrow = Sky.hold((f.nest.x - f.radius)*1.3, -2.6, 2.6)
        f.climb = Sky.follow(f.climb, down, dt, 0.3)
        f.swing = Sky.follow(f.swing, narrow, dt, 0.3)
        f.height += f.climb*dt
        f.radius += f.swing*dt
        f.speed = Sky.creep(f.speed, 10, 3*dt)
        f.bearing = Sky.wrap(f.bearing + f.speed/f.radius*dt)
    }

    private static func takeOff(_ f: inout Flight) {
        f.bearing = tangent(f.seat, f.radius)
        f.from = f.seat
        f.to = onRing(f.bearing, f.radius, f.height)
        f.length = hypot(f.to.x - f.from.x, f.to.z - f.from.z)
        f.along = 0
        f.speed = 0
        f.wait = nil
        f.leg = .rise
    }
    private static func joinRing(_ f: inout Flight, _ spare: Float) {
        f.leg = .ring
        f.swing = 0
        f.climb = 0
        f.speed = cruise
        f.pace = cruise
        f.bearing = Sky.wrap(f.bearing + cruise/f.radius*spare)
        f.time = spare
        f.aim = nil
    }
    private static func leaveRing(_ f: inout Flight, _ later: Bool) {
        let here = place(f)
        f.from = here
        f.to = f.berth
        f.length = hypot(f.to.x - here.x, f.to.z - here.z)
        f.speed = hypot(f.speed, f.swing)
        // Any steeper than this and the glide would dip under the board.
        let steepest = -2.6*(here.y - f.to.y)/f.length
        f.slope = max(f.climb/f.speed, steepest)
        f.along = 0
        // The second one in comes slower and brakes from further out, so
        // there's a bird's length and more between them at the board.
        f.top = later ? 7.4 : 10.4
        f.brake = later ? max(2, 0.52*f.speed*f.speed/f.length) : 3.4
        f.leg = .glide
    }
    private static func goRound(_ f: inout Flight) {
        let here = place(f)
        var next = f
        next.along += 0.02
        let velocity = (place(next) - here)*(f.speed/0.02)
        f.radius = f.nest.x
        f.height = f.nest.y
        f.bearing = tangent(f.to, f.radius)
        f.from = here
        f.to = onRing(f.bearing, f.radius, f.height)
        f.leaving = velocity
        f.joining = V3(-sin(f.bearing), 0, cos(f.bearing))*cruise
        f.along = 0
        f.length = 3.6
        f.leg = .around
    }
    private static func touchDown(_ f: inout Flight) {
        f.seat = f.to
        f.leg = .perch
        f.speed = 0
        f.along = 0
        f.wait = nil
        if f.spooked {
            f.spooked = false
            f.radius = f.nest.x
            f.height = f.nest.y
            f.wait = 0.12
        }
    }

    // MARK: Where the paths go

    private static func onRing(_ bearing: Float, _ radius: Float, _ height: Float) -> V3 {
        V3(radius*cos(bearing), height, radius*sin(bearing))
    }
    // Back the other way, from a place to where that is on the ring.
    private static func ringPoint(_ p: V3) -> (bearing: Float, radius: Float) {
        (atan2(p.z, p.x), hypot(p.x, p.z))
    }
    // The bearing where a straight line from a board runs into the ring.
    private static func tangent(_ board: V3, _ radius: Float) -> Float {
        let far = hypot(board.x, board.z)
        return atan2(board.z, board.x) + acos(Sky.hold(radius/far, 0, 1))
    }
    // How far left the bird still has to turn to face its board. Zero is the
    // moment to leave the ring.
    private static func toBoard(_ f: Flight) -> Float {
        let out = V2(cos(f.bearing), sin(f.bearing))
        let round = V2(-out.y, out.x)
        let way = round*f.speed + out*f.swing
        let to = V2(f.berth.x, f.berth.z) - out*f.radius
        let left = way.x*to.y - way.y*to.x
        return atan2(left, dot(way, to))
    }
    private static func place(_ f: Flight) -> V3 {
        let t = Sky.hold(f.along/f.length, 0, 1)
        switch f.leg {
        case .perch:
            return f.seat
        case .ring:
            return onRing(f.bearing, f.radius, f.height)
        case .rise:
            // Steep off the board, level by the time it reaches the ring.
            let flat = f.from + (f.to - f.from)*t
            return V3(flat.x, f.from.y + (f.to.y - f.from.y)*t*(2 - t), flat.z)
        case .glide:
            let flat = f.from + (f.to - f.from)*t
            return V3(flat.x, Sky.curve(f.from.y, f.slope*f.length, f.to.y, 0, t), flat.z)
        case .around:
            let a = f.leaving*f.length
            let b = f.joining*f.length
            return V3(Sky.curve(f.from.x, a.x, f.to.x, b.x, t),
                      Sky.curve(f.from.y, a.y, f.to.y, b.y, t),
                      Sky.curve(f.from.z, a.z, f.to.z, b.z, t))
        }
    }
    private static func clear(_ f: Flight) -> Float {
        switch f.leg {
        case .perch: return 0
        case .rise: return Sky.smooth(f.along, 0.3, 4)
        case .glide: return Sky.smooth(f.length - f.along, 0.4, 4.5)
        case .ring, .around: return 1
        }
    }

    // Tam's bird is the one that gives way, so the player's always goes where
    // it's steered. The closer the two get, the slower they may close, and at
    // `room` they can't at all. Its own path keeps pulling it back, so when the
    // player's bird is in between, it slides round.
    private mutating func giveWay(_ dt: Float) -> V3 {
        let path = Doo.place(theirs)
        // A perched bird has no lateral velocity. Explicitly reset it
        // here; squaring a very small drift can underflow to zero before
        // capping its length to zero has removed the last component.
        if theirs.leg == .perch {
            space = 0
            sway = .zero
            aside = .zero
            return path
        }
        let air = min(mine.air, theirs.air)
        let room = Doo.room*Sky.smooth(air, 0, 1)
        // From the birds as last drawn. Those are never in the same place, so
        // the way to give can't flip over from one tick to the next.
        let between = second.p - first.p
        let far = max(length(between), 0.01)
        let away = between/far

        // Up close it rides a little above and outside its path, so two birds
        // on one line have a way past.
        let out = max(hypot(path.x, path.z), 1)
        let lean = V3(path.x/out*0.35, 0.8, path.z/out*0.35)
        let ride = lean*(air*Sky.smooth(far, 3, 1.5))
        let wish = Doo.capped((ride - aside)*2, 3)
        sway += Doo.capped((wish - sway)*(1 - exp(-dt/0.2)), 12*dt)
        aside += sway*dt

        // How much of the space between them may go in one tick. A lower
        // `firm` gives way sooner and more gently.
        let firm: Float = 3
        let least = room + (far - space)*(1 - firm*dt)
        let reach = dot(path + aside - Doo.place(mine), away)
        aside += away*max(0, least - reach)
        space = room

        // None of it's left by the time it lands.
        if theirs.air < 1 {aside = Doo.capped(aside, 8*theirs.air)}
        var b = path + aside
        b.y = max(b.y, Doo.tam.y)
        b.z = Sky.hold(b.z, Doo.senga.z, Doo.tam.z)
        aside = b - path
        return b
    }
    private static func capped(_ v: V3, _ most: Float) -> V3 {
        let size = length(v)
        return size > most ? v*(most/size) : v
    }

    // MARK: The other bird

    private mutating func court(_ dt: Float) {
        if stage == .launch && mine.leg == .ring {stage = .circling}
        let free = !mine.homing && !theirs.homing
        guard free, mine.leg == .ring, theirs.leg == .ring else {
            close = 0
            return
        }
        // Judged on where the birds were drawn, not where their habits put them.
        let a = Doo.ringPoint(first.p)
        let b = Doo.ringPoint(second.p)
        gap = Sky.wrap(b.bearing - a.bearing)*(a.radius + b.radius)*0.5
        let near = Sky.smooth(abs(gap), 8.5, 4)
        let level = Sky.smooth(abs(second.p.y - first.p.y), 3.2, 1.5)
        let line = Sky.smooth(abs(b.radius - a.radius), 4.8, 2.2)
        close = near*level*line
        // It warms to a bird in front of it slightly faster.
        let lead = Sky.smooth(-gap, -1.5, 2.5)
        let gain = 0.12 + 0.03*lead
        // A wobble costs little. Once in step, really parting ends it in
        // about a second.
        var loss: Float = 0.05
        if stage == .inStep {loss += 0.25*(1 - Sky.smooth(close, 0, 0.3))}
        bond = Sky.hold(bond + ((gain + loss)*close - loss)*dt, 0, 1)
        if stage == .circling && bond >= 0.7 {
            stage = .inStep
            asked = 0
        } else if stage == .inStep {
            asked += dt
            if bond < 0.6 {
                stage = .circling
                asked = 0
            }
        }
        // The wings take a moment to fall out of step again, and a call made
        // while they still look right counts.
        grace = stage == .inStep ? 0.4 : max(0, grace - dt)
    }

    // Apart, each bird keeps its own time. Close up they beat by turns, one up
    // while the other's down, so there's no false alarm. The sign is both
    // slowing to one deep beat.
    private mutating func beat(_ dt: Float) {
        let sign = stage == .inStep
        together = Sky.creep(together, sign ? 1 : 0, dt/0.5)
        let pair = max(together, Sky.smooth(close, 0.15, 0.6))
        let shared: Float = 2.9 - 0.75*together
        let a = 2.9 + (shared - 2.9)*pair
        let b = rival.beat + (shared - rival.beat)*pair
        let goal: Float = sign ? 0 : Float.pi
        let error = Sky.wrap(second.phase - first.phase - goal)
        let pull = Sky.hold(-6*error, -7, 7)*pair
        first.phase = Sky.round(first.phase + (a*Sky.turn - pull*0.5)*dt)
        second.phase = Sky.round(second.phase + (b*Sky.turn + pull*0.5)*dt)
    }

    // MARK: Looks

    private mutating func show(_ dt: Float) {
        let a = Doo.place(mine)
        let b = giveWay(dt)
        // On a shared board they turn to each other and the home bird bows.
        // Alone, a bird looks out over the water.
        let pair = mine.leg == .perch && theirs.leg == .perch && mine.seat.z*theirs.seat.z > 0
        let across: Float = mine.seat.x < theirs.seat.x ? 1 : -1
        let quarter = Float.pi/2
        let faceA: Float = pair ? across*quarter : (mine.seat.z < 0 ? 0 : Float.pi)
        let faceB: Float = pair ? -across*quarter : (theirs.seat.z < 0 ? 0 : Float.pi)
        let nod: Float = pair && rest > 0.9 ? -0.32*max(0, sin((rest - 0.9)*3)) : 0
        let mineHosts = outcome == .won
        Doo.pose(&first, mine, a, faceA, mineHosts ? nod : 0, together, dt)
        Doo.pose(&second, theirs, b, faceB, mineHosts ? 0 : nod, together, dt)
    }

    private static func pose(_ bird: inout Bird, _ f: Flight, _ at: V3, _ face: Float,
                             _ nod: Float, _ deep: Float, _ dt: Float) {
        let old = bird.velocity
        let v = (at - bird.p)/dt
        bird.p = at
        bird.velocity = v
        let perched = f.leg == .perch
        let fast = hypot(v.x, v.z)

        // Bank comes from how hard it's really turning.
        var turn: Float = 0
        if fast > 1.5 && hypot(old.x, old.z) > 1.5 {
            let left = old.x*v.z - old.z*v.x
            let ahead = old.x*v.x + old.z*v.z
            turn = atan2(left, ahead)/dt
        }
        let lean = Sky.hold(atan(fast*turn/9.81), -0.95, 0.95)
        let level = Sky.follow(bird.bank, lean, dt, 0.16)
        bird.bank = Sky.creep(bird.bank, level, 3.5*dt)

        let resting = perched ? face : bird.yaw
        let goal = fast > 0.7 ? atan2(v.x, v.z) : resting
        let quick: Float = (perched ? 2.4 : 7)*dt
        let swing = Sky.hold(Sky.wrap(goal - bird.yaw), -quick, quick)
        bird.yaw = Sky.wrap(bird.yaw + swing)

        let left: Float = f.leg == .glide ? f.length - f.along : 100
        // Level out before the tail reaches the shelf.
        let flare = Sky.smooth(left, 3.2, 0.6)*(1 - 0.65*Sky.smooth(left, 1.15, 0.14))
        let nose = atan2(v.y, max(fast, 3))*0.8 + 0.6*flare
        bird.pitch = Sky.follow(bird.pitch, perched ? nod : nose, dt, 0.14)

        var feet: Float = 0
        var fold: Float = 0
        var effort: Float = 1.1
        switch f.leg {
        case .perch:
            feet = 1
            fold = (f.wait ?? 1) < 0.25 ? 0 : 1
            effort = 0
        case .rise:
            feet = f.along < 0.6 ? 1 : 0
            // Open over the feet, then start the full stroke off the shelf.
            effort = 0.24 + 0.86*Sky.smooth(f.along, 0.04, 0.86)
        case .around:
            break
        case .glide:
            feet = Sky.smooth(left, 5, 2)
            // Finish the braking strokes before the board is underfoot.
            let braking = Sky.smooth(left, 4.5, 1.5)*Sky.smooth(left, 0.50, 1.75)
            effort = max(0.06, 1.1*braking)
            fold = 0.46*Sky.smooth(left, 1.25, 0.30)
        case .ring:
            let diving = f.homing && f.climb < -1
            fold = diving ? 0.3 : 0
            effort = 0.62 + 0.12*Sky.hold(f.climb, -3, 2.4)
            if f.homing {effort = diving ? 0.08 : 0.45}
            else {effort += (1.15 - effort)*deep}
        }
        bird.feet = Sky.follow(bird.feet, feet, dt, 0.16)
        bird.fold = Sky.follow(bird.fold, fold, dt, perched ? 0.2 : 0.12)
        bird.amplitude = Sky.follow(bird.amplitude, effort, dt, 0.12)
        bird.perched = perched
    }

    private mutating func settle(_ dt: Float) {
        let down = mine.leg == .perch && theirs.leg == .perch
        let staying = down && mine.wait == nil && theirs.wait == nil
        guard outcome != nil, staying else {
            rest = 0
            if stage == .settling {stage = .landing}
            return
        }
        rest += dt
        if stage == .landing {stage = .settling}
        if stage == .settling && rest >= 1.2 {stage = .over}
    }

    // MARK: Captions and camera

    private mutating func guide(_ dt: Float, _ player: V2) {
        var next = Cue.watch
        switch stage {
        case .launch, .over:
            next = .watch
        case .circling:
            next = advice()
        case .inStep:
            next = .call
        case .landing, .settling:
            // Only worth saying to somebody near enough to frighten them.
            let board = V2(mine.berth.x, mine.berth.z)
            next = distance(player, board) < 8 ? .still : .watch
        }
        if next == cue {
            cueAge = 0
            return
        }
        cueAge += dt
        if next == .call || cue == .call || stage != .circling || cueAge >= 0.4 {
            cue = next
            cueAge = 0
        }
    }

    // The quicker way round to the other bird, then how to fit in beside it.
    // Letting go keeps the same circle and height, so one thing at a time is
    // enough to play by.
    private mutating func advice() -> Cue {
        guard theirs.leg == .ring else {return .watch}
        let a = Doo.ringPoint(first.p)
        let b = Doo.ringPoint(second.p)
        let up = second.p.y - first.p.y
        if abs(gap) > 6 {
            let rate = Doo.cruise/rival.middle
            let gain = max(0.02, Doo.cruise/(Doo.inner + 0.5) - rate)
            let lose = max(0.02, rate - Doo.cruise/(Doo.outer - 0.5))
            let lead = Sky.round(b.bearing - a.bearing)
            let chase = lead/gain
            let wait = (Sky.turn - lead)/lose
            // Stick with the last answer unless the other's clearly better.
            longWay = longWay ? wait < chase*1.35 : wait*1.35 < chase
            if longWay && a.radius < Doo.outer - 1 {return .widen}
            if !longWay && a.radius > Doo.inner + 1 {return .tighten}
            if abs(up) > 1.4 {return up > 0 ? .climb : .sink}
            return .hold
        }
        // A bit inside it when it's ahead, a bit outside when it's behind.
        let goal = b.radius - Sky.hold(gap*0.4, -2, 2)
        let out = goal - a.radius
        if abs(up) > 1.4 && abs(up) >= abs(out)*0.7 {return up > 0 ? .climb : .sink}
        if abs(out) > 1.6 {return out > 0 ? .widen : .tighten}
        return .hold
    }

    // Two slow filters in a row, so it never starts or stops sharply.
    private mutating func look(_ dt: Float) {
        let mid = (first.p + second.p)*0.5
        var goal = V3(mid.x*0.3, 2.4 + mid.y*0.7, mid.z*0.3)
        if stage == .launch {
            goal = V3(first.p.x*0.5, 3 + first.p.y*0.6, first.p.z*0.6)
        } else if outcome != nil {
            goal = goal*0.4 + (mine.berth + V3(0, 1, 0))*0.6
        }
        let share = 1 - exp(-dt/0.55)
        drift += (goal - drift)*share
        focus += (drift - focus)*share
    }

    // MARK: Maths

    private enum Sky {
        static let turn: Float = 2*Float.pi
        static func hold(_ x: Float, _ a: Float, _ b: Float) -> Float {min(max(x, a), b)}
        static func stick(_ x: Float) -> Float {x.isFinite ? hold(x, -1, 1) : 0}
        // To between -pi and pi.
        static func wrap(_ x: Float) -> Float {
            var a = x.truncatingRemainder(dividingBy: turn)
            if a > Float.pi {a -= turn}
            if a < -Float.pi {a += turn}
            return a
        }
        // To between 0 and 2 pi.
        static func round(_ x: Float) -> Float {
            let a = x.truncatingRemainder(dividingBy: turn)
            return a < 0 ? a + turn : a
        }
        // 0 at `a`, 1 at `b`, level at both ends, and `a` may be the larger.
        static func smooth(_ x: Float, _ a: Float, _ b: Float) -> Float {
            let t = hold((x - a)/(b - a), 0, 1)
            return t*t*(3 - 2*t)
        }
        static func follow(_ x: Float, _ to: Float, _ dt: Float, _ time: Float) -> Float {
            x + (to - x)*(1 - exp(-dt/time))
        }
        static func creep(_ x: Float, _ to: Float, _ most: Float) -> Float {
            x + hold(to - x, -most, most)
        }
        // From a to b, starting and ending at the rates given.
        static func curve(_ a: Float, _ rateA: Float, _ b: Float, _ rateB: Float,
                          _ t: Float) -> Float {
            let t2: Float = t*t
            let t3: Float = t2*t
            let along: Float = 3*t2 - 2*t3
            let early: Float = t3 - 2*t2 + t
            let late: Float = t3 - t2
            return a + (b - a)*along + rateA*early + rateB*late
        }
    }
}

// MARK: Colours

// Plain sRGB, 0 to 1, for a bird that's a few centimetres of screen at most.
extension Doo.Plumage {
    struct Coat: Equatable {
        let body: V3
        let wing: V3
        let marks: V3   // wing bars or chequering
        let neck: V3
        let tail: V3
    }
    var coat: Coat {
        switch self {
        case .redChequer:
            return Coat(body: V3(0.62, 0.36, 0.30), wing: V3(0.71, 0.47, 0.38),
                        marks: V3(0.45, 0.18, 0.13), neck: V3(0.50, 0.20, 0.18),
                        tail: V3(0.78, 0.70, 0.66))
        case .blueBar:
            return Coat(body: V3(0.52, 0.57, 0.63), wing: V3(0.62, 0.67, 0.72),
                        marks: V3(0.13, 0.14, 0.17), neck: V3(0.18, 0.36, 0.34),
                        tail: V3(0.38, 0.42, 0.47))
        case .black:
            return Coat(body: V3(0.10, 0.10, 0.12), wing: V3(0.12, 0.12, 0.14),
                        marks: V3(0.07, 0.07, 0.08), neck: V3(0.10, 0.24, 0.20),
                        tail: V3(0.09, 0.09, 0.10))
        case .mealy:
            return Coat(body: V3(0.76, 0.68, 0.64), wing: V3(0.83, 0.77, 0.72),
                        marks: V3(0.58, 0.27, 0.20), neck: V3(0.55, 0.30, 0.27),
                        tail: V3(0.80, 0.74, 0.70))
        case .white:
            return Coat(body: V3(0.93, 0.92, 0.89), wing: V3(0.95, 0.94, 0.92),
                        marks: V3(0.86, 0.85, 0.82), neck: V3(0.93, 0.92, 0.89),
                        tail: V3(0.93, 0.92, 0.89))
        case .grizzle:
            return Coat(body: V3(0.60, 0.61, 0.63), wing: V3(0.74, 0.75, 0.76),
                        marks: V3(0.33, 0.34, 0.37), neck: V3(0.42, 0.46, 0.47),
                        tail: V3(0.50, 0.51, 0.54))
        case .silver:
            return Coat(body: V3(0.68, 0.66, 0.62), wing: V3(0.77, 0.75, 0.70),
                        marks: V3(0.40, 0.34, 0.28), neck: V3(0.52, 0.45, 0.42),
                        tail: V3(0.58, 0.55, 0.51))
        }
    }
}
