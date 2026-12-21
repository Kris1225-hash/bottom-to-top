// WeedBank.swift
// Every exchange in CONTROL.md, plus Kite. Ask for one at a time:
//
//     var now = WeedSituation()
//     now.level = 2
//     now.out = [.dandelion]
//     now.reported = .car("Midge GT")
//     let exchange = WeedBank.pick(.lost, in: now, seed: 7)
//
// The same event, situation and seed always give the same answer, with [MODEL] and
// [ROAD] filled in. Nil means nothing fits, so leave the channel quiet.
//
// The bank handles gates, voices, repeats, runs of jokes, and the limit of one place
// line and one rain line a chase. Timing is yours, as in section 3 of CONTROL.md.
//
// Once an exchange's last line has come up (if it was cut off, it hasn't been used):
// - Append its id to `chase`. At the next `call`, move `chase` onto the end of `past`
//   before you pick.
// - If `once` is true, add the id to the story's `heard` too. That's 23 ids at most.
// - If it has a `title`, log it to the tape box as "Police channel   /   " and the title.
//   Nothing else goes in there.
//
// Taking the snapshot:
// - Take it after identify(), but work out `known` before, because identify() drops that
//   car from earlierReports.
// - For `gone` and `arrest`, take it before the law resets.
// - `call` and `kiteJoins` can wait up to 20 seconds for a gap. Take it when the gap
//   comes. Kite usually turns up while they're still talking about the third car.
//
// Thistle never drives. His car is already parked when Jo sees it, so whatever runs into
// it is Jo, Dandelion or another car. His lines are sounds, in brackets.
//
// Kite only speaks in free roam at level three, once `elapsed` reaches 1.25. It never
// arrests anyone, so it has no lines for `near` or `arrest`.
//
// If these go through AirLine, use `unit.rawValue` as the voice and add all five to
// `AirLine.cast`.

enum WeedUnit: String, CaseIterable {
    case burdock    // the first car
    case dandelion  // the second
    case nettle     // the control room
    case thistle    // the roadblock
    case kite       // the helicopter
}

struct WeedLine: Equatable {
    let unit: WeedUnit
    let text: String
}

struct WeedExchange: Equatable {
    /// `plain` is played straight. `special`, `place` and `rain` go ahead of the rest, in
    /// that order, the first time they fit. After that they take their turn.
    enum Style { case usual, plain, special, place, rain }

    let id: String
    let title: String?    // only the after-hours scenes have one
    var lines: [WeedLine]
    let style: Style
    let gates: [WeedGate]
    let once: Bool
}

/// When to ask.
enum WeedEvent: String, CaseIterable {
    case call           // wanted() starts a chase from level 0
    case seen           // a crew first has Jo in view
    case second         // the second car arrives
    case lost           // Jo has been out of view for 0.7 s
    case search         // the same moment, every other time
    case again          // back in view, same report
    case update         // the report changes, unless a close look did it
    case checking       // a crew can see Jo but hasn't made the match
    case dismissed      // they look away without one
    case recognised     // a close look did it
    case roadblock      // the third car is Thistle's, parked across the road
    case three          // the third car is a moving one
    case joHitsBlock    // Jo runs into Thistle's car
    case crewHitsBlock  // Dandelion or another car does
    case near           // law.arrest passes 0.6
    case arrest         // busts goes up
    case gone           // escapes goes up
    case emptyCar       // a crew reaches the reported car and Jo isn't in it
    case earshot        // a crew is within 10 m of Jo's car
    case quiet          // no chase on
    case afterHours     // four seconds after a `gone` exchange
    case pips           // Jo stops and gives two pips on the horn
    case kiteJoins      // level three, free roam, after 1.25 s
    case kiteHolds      // the beam is holding the search
    case kiteLoses      // Jo gets out of the beam
    case kiteWrongCar   // the beam is on a reported car that Jo has left

    /// Which events can interrupt another radio line. The highest wins, and 0 never does.
    var cutIn: Int {
        switch self {
        case .arrest: return 5
        case .roadblock: return 4
        case .near: return 3
        case .recognised: return 2
        case .update: return 1
        default: return 0
        }
    }

    /// One exchange a chase, whichever it is.
    fileprivate var oneTurn: Bool {
        switch self {
        case .second, .roadblock, .three, .kiteJoins, .kiteHolds, .kiteLoses, .kiteWrongCar: return true
        default: return false
        }
    }

    /// Nobody's car needs to be out for these.
    fileprivate var offDuty: Bool {
        switch self {
        case .quiet, .afterHours, .pips: return true
        default: return false
        }
    }
}

/// The snapshot. Set what you know and leave the rest alone.
struct WeedSituation: Equatable {
    /// PatrolSubject maps straight across. For a car, use Vehicle.name, or nil if it isn't known.
    enum Subject: Equatable {
        case car(String?), bicycle, foot

        var isCar: Bool {
            if case .car = self { return true }
            return false
        }
    }

    /// `fast` is your movingFast test.
    enum Pace { case still, steady, fast }

    /// Blackbird orders count as free roam.
    enum Job { case freeRoam, vane, other }

    /// Worded as they're passed to wanted(), so Reason(rawValue: why) works. The Vane ones
    /// go by `job` instead.
    enum Reason: String {
        case theft = "Vehicle theft"
        case driving = "Dangerous driving"
        case ledgers = "Ledger alarm"
        case acetate = "Stolen acetate"
        case kestrel = "Stolen Kestrel"
        case blackbird = "Blackbird vehicle reported stolen"
    }

    /// Where the chase is. Several can be true at once.
    enum Place {
        case lizard           // south of Helston
        case a30              // Carland to Bodmin, heading north
        case concreteHerd     // on V5, beside the cows
        case grid             // anywhere on the Milton Keynes grid
        case sheffieldHill    // where the road climbs, so not z 13330 to 13700
        case riverStreet
        case a9               // Blair Atholl to Kingussie, heading north
        case deer             // near a herd
        case highlands
        case hedges           // open country south of the Scottish border
        case nearWales        // anywhere from Devon to the Midlands
        case overWater        // anywhere you need a ferry for
        case northernIreland
        case antrimCoast      // on the coast road
        case barriers         // the Orkney ones
        case scilly
        case telegraph        // beside the flower farm
        case dunnet           // z above 36000
    }

    /// Anything else that's true right now.
    enum Fact {
        case ahead            // the second car came out in front of Jo
        case watched          // a crew saw Jo make the change
        case known            // Jo is back in a car they'd already reported
        case spedUp           // Jo has just put a foot down
        case radioOn          // Jo got out with this channel still on
        case dandelionHitIt   // `crewHitsBlock` was Dandelion, not another car
        case blackbird        // the car is a Blackbird order
        case laterOrder       // and it isn't the first one
        case winchSlipped     // Vane only
        case twoOfThem        // Vane only, once Control has said so
        case borrowedTime     // that job is done
        case liftHome         // at least one passenger is home
        case jossHome         // Joss is
        case signed           // the coast book
    }

    // The chase
    var level = 1
    var elapsed: Float = 0             // law.elapsed, which starts again at each new level
    var job = Job.freeRoam
    var reason: Reason?                // only for `call`
    var out: Set<WeedUnit> = []        // Dandelion, Thistle and Kite, from when they arrive
    var road: String?                  // the roadblock's road code
    var escapes = 0
    var arrests = 0                    // counting this one

    // Who they're after, and what Jo is really doing
    var reported = Subject.car(nil)    // in a story job, whatever Jo is driving
    var earlier: [Subject] = []        // earlierReports, in order
    var jo = Subject.car(nil)
    var pace = Pace.steady

    // Where and when
    var hours: Float = 12
    var rain: Float = 0
    var places: Set<Place> = []
    var facts: Set<Fact> = []

    // Memory
    var heard: Set<String> = []        // the story's own tokens
    var chase: [String] = []           // ids said in this chase, in order
    var past: [String] = []            // ids from before it, in order
}

/// A condition on an exchange. All of its gates have to pass.
enum WeedGate: Equatable {
    case reason(WeedSituation.Reason), job(WeedSituation.Job)
    case out(WeedUnit), noBlock
    case car, foot, bicycle                    // what they've reported
    case model(String), newModel, sameModel    // which car, next to the last one
    case hadCar, leftCar                       // any earlier car, or a car just before this
    case joDriving, joOnFoot                   // what Jo is really doing
    case moving, fast, slow
    case dark, raining, dry
    case at(WeedSituation.Place), notAt(WeedSituation.Place)
    case fact(WeedSituation.Fact), not(WeedSituation.Fact)
    case escapes(Int), firstArrest, laterArrest
    case heard(String), unheard(String), heardAny([String]), knowsPips
    case justSaid(String)
}

fileprivate extension WeedSituation {
    var lastCar: Subject? {
        return earlier.last(where: { $0.isCar })
    }

    /// What goes in [MODEL], and what Kite follows: the reported car, or the last one if
    /// Jo has been seen getting out.
    var model: String? {
        if case let .car(name) = reported { return name }
        if case let .car(name)? = lastCar { return name }
        return nil
    }

    var twoJokesRunning: Bool {
        return chase.count > 1 && chase.suffix(2).allSatisfy { WeedBank.styles[$0] != .plain }
    }

    func hasSaid(_ id: String) -> Bool {
        return chase.contains(id) || past.contains(id)
    }

    func isOut(_ unit: WeedUnit) -> Bool {
        switch unit {
        case .burdock, .nettle:
            return true
        case .dandelion, .thistle:
            return out.contains(unit)
        case .kite:
            return out.contains(.kite) && level == 3 && job == .freeRoam && elapsed >= WeedBank.kiteDelay
        }
    }

    func allows(_ exchange: WeedExchange, for event: WeedEvent) -> Bool {
        if exchange.once && heard.contains(exchange.id) { return false }
        if !event.offDuty {
            // A voice needs its car, and only the plain lines come round twice in a chase.
            if !exchange.lines.allSatisfy({ isOut($0.unit) }) { return false }
            if exchange.style != .plain && chase.contains(exchange.id) { return false }
        }
        if exchange.style == .place || exchange.style == .rain {
            if chase.contains(where: { WeedBank.styles[$0] == exchange.style }) { return false }
        }
        return exchange.gates.allSatisfy { passes($0) }
    }

    func passes(_ gate: WeedGate) -> Bool {
        switch gate {
        case let .reason(why): return reason == why
        case let .job(kind): return job == kind
        case let .out(unit): return isOut(unit)
        case .noBlock: return !isOut(.thistle)
        case .car: return reported.isCar
        case .foot: return reported == .foot
        case .bicycle: return reported == .bicycle
        case let .model(name): return reported == .car(name)
        case .newModel: return reported.isCar && reported != lastCar
        case .sameModel: return reported == lastCar
        case .hadCar: return lastCar != nil
        case .leftCar: return earlier.last?.isCar == true
        case .joDriving: return jo.isCar
        case .joOnFoot: return jo == .foot
        case .moving: return pace == .steady
        case .fast: return pace == .fast
        case .slow: return pace != .fast
        case .dark: return hours > 19.6 || hours < 5.7
        case .raining: return rain > 0.3
        case .dry: return rain <= 0.3
        case let .at(place): return places.contains(place)
        case let .notAt(place): return !places.contains(place)
        case let .fact(fact): return facts.contains(fact)
        case let .not(fact): return !facts.contains(fact)
        case let .escapes(count): return escapes >= count
        case .firstArrest: return arrests <= 1
        case .laterArrest: return arrests > 1
        case let .heard(id): return heard.contains(id)
        case let .unheard(id): return !heard.contains(id)
        case let .heardAny(ids): return ids.contains(where: { heard.contains($0) })
        case .knowsPips: return heard.contains("midge") || facts.contains(.liftHome)
        case let .justSaid(id): return (chase.last ?? past.last) == id
        }
    }
}

enum WeedBank {
    static let kiteDelay: Float = 1.25

    /// One exchange for this event, or nil if nothing fits.
    static func pick(_ event: WeedEvent, in now: WeedSituation, seed: UInt64) -> WeedExchange? {
        let bank = versions(of: event)
        if event.oneTurn && bank.contains(where: { now.chase.contains($0.id) }) { return nil }
        let fits = bank.filter { now.allows($0, for: event) }
        let fresh = fits.filter { !now.hasSaid($0.id) }

        // Specials, places and rain go in the order they're listed.
        if let special = fresh.first(where: { $0.style == .special }) { return fill(special, now) }

        // After two jokes in a row, play it straight if there's a line for it.
        let plain = fits.filter { $0.style == .plain }
        if now.twoJokesRunning && !plain.isEmpty { return choose(from: plain, event, now, seed) }

        if let place = fresh.first(where: { $0.style == .place }) { return fill(place, now) }
        if let rain = fresh.first(where: { $0.style == .rain }) { return fill(rain, now) }
        return choose(from: fits, event, now, seed)
    }

    /// Every version for an event, inserts still in. `seen` and `again` share a few, and
    /// `roadblock` and `three` share the lot.
    static func versions(of event: WeedEvent) -> [WeedExchange] {
        switch event {
        case .call: return call
        case .seen: return sightings + seen + firstLooks
        case .second: return second
        case .lost: return lost
        case .search: return search
        case .again: return sightings + again
        case .update: return update
        case .checking: return checking
        case .dismissed: return dismissed
        case .recognised: return recognised
        case .roadblock, .three: return thirdCar
        case .joHitsBlock: return joHitsBlock
        case .crewHitsBlock: return crewHitsBlock
        case .near: return near
        case .arrest: return arrest
        case .gone: return gone
        case .emptyCar: return emptyCar
        case .earshot: return earshot
        case .quiet: return quiet
        case .afterHours: return saga
        case .pips: return pips
        case .kiteJoins: return kiteJoins
        case .kiteHolds: return kiteHolds
        case .kiteLoses: return kiteLoses
        case .kiteWrongCar: return kiteWrongCar
        }
    }

    // MARK: Choosing

    fileprivate static let styles: [String: WeedExchange.Style] = {
        var found = [String: WeedExchange.Style]()
        for event in WeedEvent.allCases {
            for exchange in WeedBank.versions(of: event) { found[exchange.id] = exchange.style }
        }
        return found
    }()

    /// The seed picks between lines they haven't said yet. After that it's whichever they
    /// said longest ago.
    private static func choose(from pool: [WeedExchange], _ event: WeedEvent, _ now: WeedSituation,
                               _ seed: UInt64) -> WeedExchange? {
        let fresh = pool.filter { !now.hasSaid($0.id) }
        if !fresh.isEmpty {
            let roll = event.rawValue.utf8.reduce(seed) { scramble($0 ^ UInt64($1)) }
            return fill(fresh[Int(roll % UInt64(fresh.count))], now)
        }
        let said = now.past + now.chase
        let oldest = pool.min(by: { (said.lastIndex(of: $0.id) ?? 0) < (said.lastIndex(of: $1.id) ?? 0) })
        return oldest.map { fill($0, now) }
    }

    private static func scramble(_ value: UInt64) -> UInt64 {
        var z = value &+ 0x9E3779B97F4A7C15
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    private static func fill(_ exchange: WeedExchange, _ now: WeedSituation) -> WeedExchange {
        var filled = exchange
        filled.lines = exchange.lines.map { WeedLine(unit: $0.unit, text: insert($0.text, now)) }
        return filled
    }

    private static func insert(_ text: String, _ now: WeedSituation) -> String {
        var result = "", token = "", inside = false
        for letter in text {
            if letter == "[" {
                inside = true
                token = ""
            } else if letter == "]" {
                inside = false
                if token == "ROAD" {
                    result += now.road ?? "the road"
                } else {
                    result += now.model ?? "car"
                }
            } else if inside {
                token.append(letter)
            } else {
                result.append(letter)
            }
        }
        return result
    }

    // MARK: Shorthand for the tables

    private static func burdock(_ text: String) -> WeedLine { return WeedLine(unit: .burdock, text: text) }
    private static func dandelion(_ text: String) -> WeedLine { return WeedLine(unit: .dandelion, text: text) }
    private static func nettle(_ text: String) -> WeedLine { return WeedLine(unit: .nettle, text: text) }
    private static func thistle(_ text: String) -> WeedLine { return WeedLine(unit: .thistle, text: text) }
    private static func kite(_ text: String) -> WeedLine { return WeedLine(unit: .kite, text: text) }

    private static func talk(_ id: String, _ lines: WeedLine..., style: WeedExchange.Style = .usual,
                             when gates: [WeedGate] = [], once: Bool = false) -> WeedExchange {
        return WeedExchange(id: id, title: nil, lines: lines, style: style, gates: gates, once: once)
    }

    /// The first time each car is spotted. The names have to match Vehicle.name.
    private static func look(_ id: String, _ model: String, _ lines: WeedLine...) -> WeedExchange {
        return WeedExchange(id: "look/" + id, title: nil, lines: lines, style: .special,
                            gates: [.model(model)], once: true)
    }

    /// After hours.
    private static func scene(_ id: String, _ title: String, _ lines: WeedLine...,
                              when gates: [WeedGate]) -> WeedExchange {
        return WeedExchange(id: id, title: title, lines: lines, style: .special, gates: gates, once: true)
    }

    // Ids that other gates look for.
    private static let jinx = "quiet/jinx", nan = "checking/nan"
    private static let sing = "saga/1", coat = "saga/2", foxes = "saga/3", clicks = "saga/4", lullaby = "saga/5"
    private static let empty = "overheard/empty", close = "overheard/close", caught = "overheard/arrest"

    // MARK: Starting a chase

    private static let call: [WeedExchange] = [
        talk("call/recovered", nettle("Vane Recovery’s lost a car. Somebody’s recovered it."),
             style: .special, when: [.job(.vane)]),
        talk("call/jinxed", nettle("We’ve got one. Thank you, Burdock."),
             style: .special, when: [.justSaid(jinx)]),
        talk("call/in-it", nettle("Somebody’s had their car taken. They were in it."), when: [.reason(.theft)]),
        talk("call/on-foot", nettle("Caller’s on foot. They weren’t a minute ago."), when: [.reason(.theft)]),
        talk("call/breeze", nettle("Caller didn’t get the plate. He got the breeze."), when: [.reason(.driving)]),
        talk("call/hedge", nettle("Dangerous driving. Somebody’s rung from a hedge."), when: [.reason(.driving)]),
        talk("call/groove", nettle("A record’s gone missing at Coinage Market."), burdock("Have they tried the other side?"),
             when: [.reason(.acetate)]),
        talk("call/accounts", nettle("Alarm in Truro. Somebody’s stolen some accounts."), burdock("On purpose?"),
             when: [.reason(.ledgers)]),
        talk("call/kestrel", nettle("There’s a Kestrel gone from River Street."), burdock("Not the orange one."),
             when: [.reason(.kestrel)]),
        talk("call/owner", nettle("Owner says it was definitely there."), burdock("They always were."),
             when: [.reason(.blackbird)]),
    ]

    // For `seen` and `again`.
    private static let sightings: [WeedExchange] = [
        talk("vane/height", dandelion("How do you drop a car?"), burdock("From a height."),
             style: .special, when: [.job(.vane), .fact(.winchSlipped)]),
        talk("vane/mirror", nettle("It says here that car doesn’t exist."), burdock("It’s just clipped my mirror."),
             style: .special, when: [.job(.vane)]),
        talk("sighting/barriers", dandelion("They’re on the barriers. It’s them, me and a wave."),
             style: .place, when: [.at(.barriers)]),
    ]

    private static let seen: [WeedExchange] = [
        talk("seen/ferry", burdock("How are we even over here?"), nettle("Same ferry as them. You held the door."),
             style: .special, when: [.at(.overWater)], once: true),
        talk("blackbird/collecting", dandelion("That’s another one gone. Somebody’s collecting."),
             style: .special, when: [.fact(.blackbird), .fact(.laterOrder)]),

        talk("seen/iron", burdock("Got that [MODEL]. Somebody’s left the iron on."), when: [.car]),
        talk("seen/draught", burdock("That [MODEL] went through me like a draught."), when: [.car]),
        talk("seen/waved", dandelion("I see the [MODEL]. The driver just waved."), burdock("Don’t wave back."),
             when: [.car]),
        talk("seen/busy", nettle("Describe the driver."), burdock("Busy."), when: [.car]),
        talk("seen/head-start", burdock("I’ve got the [MODEL]. It’s got a head start."), when: [.car]),
        talk("seen/eyes-on", burdock("Eyes on the [MODEL]. Staying with it."), style: .plain, when: [.car]),
        talk("seen/friendly", burdock("It’s them again. Nice to see a friendly face."), when: [.car, .escapes(5)]),

        talk("seen/feet", burdock("They’re on foot."), nettle("You’ve got feet."), when: [.foot]),
        talk("seen/wrong-thing", burdock("On foot. I’ve brought entirely the wrong thing."), when: [.foot]),
        talk("seen/chat", burdock("On foot. Not keen to chat, which is fair."), when: [.foot]),
        talk("seen/runner", dandelion("Runner. Proper one. Arms and everything."), when: [.foot, .fast]),
        talk("seen/walking", dandelion("They’re just walking. It’s very unsettling."), when: [.foot, .moving]),

        talk("seen/fast-bicycle", nettle("Is it a fast bicycle?"), burdock("It is now."), when: [.bicycle]),
        talk("seen/bell", burdock("Bicycle. It’s got a bell. Be careful."), when: [.bicycle]),
        talk("seen/bully", dandelion("It’s a pushbike. I feel like a bully."), when: [.bicycle]),
    ]

    private static let firstLooks: [WeedExchange] = [
        look("midge", "Midge GT", burdock("It’s a Midge GT. I failed my test in one.")),
        look("vesper", "Vesper S", burdock("It’s a Vesper S. Somebody got that in the divorce.")),
        look("parcel", "Parcel 83", burdock("It’s a Parcel 83. I’ve been in all day for that.")),
        look("marten", "Marten RX", burdock("It’s a Marten RX. They’ve numbered it for us.")),
        look("cab", "Harbour Cab", burdock("It’s a Harbour Cab. The meter’s running. So are they.")),
        look("kestrel", "Kestrel ’71", burdock("It’s a Kestrel ’71. Nobody scratch it.")),
        look("atlas", "Atlas Freight", burdock("It’s an Atlas Freight. Even I can’t lose that.")),
        look("wren", "Wren 24", nettle("They’ve taken a bus."), burdock("Is it on time?")),
        look("division", "Division 6", burdock("They’re in one of ours."), nettle("Which one?"),
             burdock("Thistle’s. He hasn’t said a word.")),
    ]

    private static let second: [WeedExchange] = [
        talk("second/wrong-turn", burdock("Where did you come from?"), dandelion("I took a wrong turn.")),
        talk("second/the-drink", nettle("Dandelion and Burdock."), burdock("Don’t."),
             nettle("I’m only writing it down.")),
        talk("second/in-front", dandelion("I’ve come out in front of them. Is that good?"), burdock("It’s new."),
             when: [.fact(.ahead)]),
        talk("second/late", dandelion("Dandelion, joining in. Sorry I’m late."), style: .plain),
    ]

    // MARK: Out of sight
    // Where two places overlap, the rarer line comes first.

    private static let lost: [WeedExchange] = [
        talk("vane/two-of-them", burdock("There’s two of them, and I’ve lost one."),
             style: .special, when: [.job(.vane), .fact(.twoOfThem)]),

        talk("lost/caravan", burdock("It’s the A30. They’ll meet a caravan by Bodmin."),
             style: .place, when: [.at(.a30), .car]),
        talk("lost/hill", burdock("They’ve gone up a hill."), nettle("It’s Sheffield. Narrow it down."),
             style: .place, when: [.at(.sheffieldHill)]),
        talk("lost/stag", dandelion("There’s a stag in the road. He outranks me."),
             style: .place, when: [.at(.deer)]),

        talk("lost/wales", burdock("Can’t see a thing. Might be them. Might be Wales."),
             style: .rain, when: [.raining, .at(.nearWales)]),
        talk("lost/wipers", dandelion("My wipers are doing their best."), burdock("That makes one of us."),
             style: .rain, when: [.raining]),

        talk("lost/which", burdock("Had them. Haven’t got them."), nettle("Which should I write down?")),
        talk("lost/behind", nettle("Are you behind them?"), burdock("I’m behind something.")),
        talk("lost/left", burdock("They’ve gone left. My left."), nettle("It’s everyone’s left, Burdock.")),
        talk("lost/recently", burdock("They were here. Very recently.")),
        talk("lost/further-on", burdock("No sight. I’ll try further on."), style: .plain),
        talk("lost/blinked", dandelion("I blinked. I’m so sorry.")),
        talk("lost/thats-me", dandelion("I can still hear them. No. That’s me.")),
        talk("lost/hedge", dandelion("They were there. Now it’s just hedge."), when: [.at(.hedges)]),
        talk("lost/phone-box", burdock("I’ve got brake lights. No. It’s a phone box."), when: [.dark, .car]),
        talk("lost/lorry", nettle("How do you lose a lorry?"), burdock("I’m as surprised as you are."),
             when: [.model("Atlas Freight")]),
    ]

    private static let search: [WeedExchange] = [
        talk("vane/six-times", nettle("That plate was in Wick on Tuesday. Six times."),
             style: .special, when: [.job(.vane), .fact(.borrowedTime)]),
        talk("blackbird/rung", nettle("Blackbird’s rung. They’ve not seen anything."), burdock("We hadn’t asked."),
             style: .special, when: [.fact(.blackbird)]),
        talk("blackbird/parts", burdock("If it’s parts they want, try Blackbird."),
             dandelion("She did my clutch. She’d never."),
             style: .special, when: [.fact(.blackbird)]),
        talk("search/sisters", nettle("Two sisters want a dent settled. Norfolk or Suffolk?"),
             burdock("Tell them Lincolnshire."),
             style: .special, when: [.heard("twoSisters"), .job(.freeRoam)], once: true),

        talk("search/lizard", burdock("One road off the Lizard. I’ll wait here."), dandelion("There’s three."),
             style: .place, when: [.at(.lizard)]),
        talk("search/cows", dandelion("I’ve passed those cows twice. They haven’t moved."),
             style: .place, when: [.at(.concreteHerd)]),
        talk("search/roundabouts", nettle("Which roundabout are you at?"), burdock("All of them, so far."),
             style: .place, when: [.at(.grid)]),
        talk("search/pennies", dandelion("I’m on River Street. It smells of hot pennies."),
             burdock("That’s either the works or your brakes."),
             style: .place, when: [.at(.riverStreet)]),
        talk("search/midge", nettle("We’re looking for a Midge."),
             burdock("It’s the Highlands. You’ll need to be specific."),
             style: .place, when: [.at(.highlands), .dry, .model("Midge GT")]),
        talk("search/kingussie", burdock("Nothing till Kingussie. I’ve brought sandwiches."),
             style: .place, when: [.at(.a9)]),
        talk("search/antrim", burdock("Sea one side, hill the other. I’ve checked both."),
             style: .place, when: [.at(.antrimCoast)]),
        talk("search/larne-late", nettle("The Larne Late’s rung. Front page if you’re quick."),
             burdock("Tell them we’re being thorough."),
             style: .place, when: [.at(.northernIreland)]),
        talk("search/daffs", burdock("I’m not driving over daffs. I’ve got a mother."),
             style: .place, when: [.at(.telegraph)]),
        talk("search/scilly", nettle("How big is the island?"), burdock("I can see all of it. I can’t see them."),
             style: .place, when: [.at(.scilly)]),

        talk("search/facing", nettle("Which way was the [MODEL] facing?"), burdock("Away."), when: [.car]),
        talk("search/slower", nettle("Still after that [MODEL]?"), burdock("Unless you’ve got something slower."),
             when: [.car]),
        talk("search/skip", burdock("Not that one. Not that one. That’s a skip."), when: [.car]),
        talk("search/everywhere", dandelion("I’m seeing that [MODEL] everywhere now."), when: [.car]),
        talk("search/nothing-newer", nettle("It’s still the [MODEL] we want. Nothing newer."),
             style: .plain, when: [.car]),
        talk("search/neither", burdock("I’ll go on. You go back. Shout if it’s neither."),
             when: [.car, .out(.dandelion)]),
        talk("search/in-the-dark", burdock("I’d know that [MODEL] in the dark."), nettle("It is dark."),
             when: [.car, .dark]),

        talk("search/dog", dandelion("Just a man and a dog. The dog saw something."), when: [.foot]),
        talk("search/behind-me", burdock("They could be right behind me. I’m not looking."), when: [.foot]),
        talk("search/description", nettle("Description?"), burdock("Person. Moving."), when: [.foot]),
        talk("search/sat-down", burdock("On foot, they could be anywhere. Or sat down."), when: [.foot]),

        talk("search/colour", nettle("What colour’s the bicycle?"), burdock("Gone."), when: [.bicycle]),
        talk("search/bell", dandelion("I’m listening for a bell."), when: [.bicycle]),
    ]

    private static let again: [WeedExchange] = [
        talk("again/rain", burdock("There. No. That’s rain. There."), style: .rain, when: [.raining]),
        talk("again/listening", burdock("Got them back. Nobody tell Nettle."), nettle("Nettle’s listening.")),
        talk("again/already", burdock("There you are. I’d already looked there.")),
        talk("again/corner", dandelion("Found them. They’d only gone round the corner.")),
        talk("again/at-last", burdock("That was me that found them. Write that down."),
             nettle("I’ve written ‘at last’.")),
        talk("again/hello", burdock("Hello again."), nettle("Them or me?")),
        talk("again/same", burdock("Back with them. Same as before."), style: .plain),
    ]

    // MARK: Who they're looking for

    private static let update: [WeedExchange] = [
        talk("update/cross-out", nettle("Cross that out. It’s the [MODEL] now."), style: .plain, when: [.newModel]),
        talk("update/laminated", dandelion("They’ve swapped. It’s the [MODEL]."),
             nettle("I’ve already laminated the last one."),
             when: [.newModel, .hadCar, .not(.known)]),
        talk("update/showing-off", burdock("They’ve got the [MODEL] now. That’s showing off."),
             when: [.newModel, .not(.known)]),
        talk("update/cheek", nettle("New car. Same cheek."), when: [.newModel, .not(.known)]),
        talk("update/another", burdock("They’ve swapped it for another [MODEL]."),
             nettle("Saves me crossing it out."), when: [.sameModel, .not(.known)]),
        talk("update/gone-back", burdock("They’ve gone back for the [MODEL]. I missed it."),
             when: [.car, .fact(.known)]),
        talk("update/uncross", dandelion("They’re back in the [MODEL]."), nettle("I’ll uncross it, then."),
             when: [.car, .fact(.known)]),
        talk("update/get-in", dandelion("I watched you get in that!"), when: [.car, .fact(.watched)]),
        talk("update/swap", burdock("Saw you swap. Very nice. Still you."),
             when: [.car, .hadCar, .fact(.watched), .not(.known)]),
        talk("kite/moved-on", kite("Off the old one. On the [MODEL]."), when: [.newModel, .hadCar]),

        talk("update/scrap", dandelion("Scrap the car. They’re on foot now."), style: .plain, when: [.foot, .leftCar]),
        talk("update/feet", nettle("They’ve got out. It’s feet from here."), when: [.foot, .leftCar]),

        talk("update/bicycle", nettle("Cross that out. It’s a bicycle now."), style: .plain, when: [.bicycle]),
        talk("update/pushbike", dandelion("They’ve got a pushbike now. I’m almost proud."), when: [.bicycle]),
    ]

    private static let checking: [WeedExchange] = [
        talk(nan, dandelion("Is that them?"), burdock("That’s somebody’s nan."), when: [.joDriving]),
        talk("checking/a-car", nettle("Is it the right car?"), burdock("It’s a car."), when: [.joDriving, .car]),
        talk("checking/everyone", dandelion("I know that driver."), burdock("You say that about everyone."),
             when: [.joDriving]),
        talk("checking/elbows", dandelion("Different car. Familiar elbows."), when: [.joDriving, .car]),
        talk("checking/limit", burdock("That one’s doing the limit. It won’t be them."),
             style: .plain, when: [.joDriving, .moving]),
        talk("checking/through", burdock("Let that one through. We’re looking for somebody."),
             when: [.joDriving, .moving]),

        talk("checking/all-right", dandelion("All right? No, not you, Burdock."), when: [.joOnFoot]),
        talk("checking/legs", burdock("That’s just somebody with legs."), when: [.joOnFoot]),
    ]

    private static let dismissed: [WeedExchange] = [
        talk("checking/wrong-car", burdock("Not them. Wrong car."), dandelion("Right sort of face, though."),
             when: [.joDriving, .car]),
    ]

    private static let recognised: [WeedExchange] = [
        talk("recognised/quick", dandelion("She’s quick, for somebody’s nan."),
             style: .special, when: [.justSaid(nan)]),
        talk("recognised/all-of-it", nettle("What gave them away?"), burdock("All of it.")),
        talk("recognised/cornering", burdock("That’s them. I’d know that cornering anywhere."),
             when: [.joDriving, .fast]),
        talk("recognised/shops", dandelion("Nobody drives to the shops like that."), when: [.joDriving, .fast]),
        talk("recognised/that-fast", burdock("Going that fast, it’s got to be them."),
             style: .plain, when: [.joDriving, .fast]),
        talk("recognised/sped-up", dandelion("They saw me and sped up. People don’t, usually."),
             when: [.joDriving, .fact(.spedUp)]),
        talk("recognised/close-up", burdock("Close up, that’s definitely them."), style: .plain, when: [.slow]),
        talk("recognised/normal", dandelion("It is them. They’ve tried so hard to look normal."), when: [.slow]),
        talk("recognised/bus", burdock("Nobody runs for that bus. It’s not due."), when: [.joOnFoot, .fast]),
        talk("recognised/headband", dandelion("That’s not jogging. There’s no headband."), when: [.joOnFoot, .fast]),
    ]

    // MARK: Level three

    // For `roadblock` and `three`. Some of these stop as Dandelion finds out about Thistle.
    private static let thirdCar: [WeedExchange] = [
        talk("block/buttons", dandelion("That’s his coat on [ROAD]. I did the buttons."),
             style: .special, when: [.out(.thistle), .heard(clicks)]),
        talk("three/both-asleep", burdock("Is Thistle up?"), nettle("They’re both asleep. I’ll go."),
             style: .special, when: [.heard(lullaby)]),

        talk("block/a-yes", nettle("Thistle, are you on [ROAD]?"), thistle("(two clicks)"), nettle("That’s a yes.")),
        talk("block/concentrating", dandelion("That’s Thistle on [ROAD]. He hasn’t waved."),
             burdock("He’s concentrating."), when: [.out(.thistle), .unheard(coat)]),
        talk("block/across", nettle("Thistle’s across [ROAD]. One lane’s open."),
             style: .plain, when: [.out(.thistle)]),
        talk("block/cones", nettle("I’ve half shut [ROAD]. We’ve only got half the cones."), when: [.out(.thistle)]),
        talk("block/manners", dandelion("Thistle’s left a lane open again."), burdock("That’s just manners."),
             when: [.out(.thistle), .unheard(coat)]),
        talk("three/everyone", nettle("I’m sending everyone."), burdock("I’ve met everyone. It’s Thistle."),
             when: [.out(.thistle)]),
        talk("three/landing", nettle("Where’s Thistle?"), burdock("On the landing."), dandelion("I can hear a ferry."),
             when: [.out(.thistle), .unheard(clicks)]),
        talk("three/always-up", burdock("Is Thistle up?"), nettle("Thistle’s always up, bless him."),
             when: [.out(.thistle), .unheard(lullaby)]),
        talk("three/mind", nettle("That’s three of you. Mind each other."), style: .plain, when: [.out(.thistle)]),
        talk("three/the-desk", burdock("Nettle, is that you? Who’s on the desk?"), nettle("Nobody. Don’t ring."),
             when: [.noBlock]),
        talk("three/in-hand", dandelion("This has got out of hand."), burdock("It was never in hand.")),
    ]

    private static let joHitsBlock: [WeedExchange] = [
        talk("block/hit", dandelion("They’ve hit Thistle!"), burdock("He’s taken it very well.")),
    ]

    private static let crewHitsBlock: [WeedExchange] = [
        talk("block/all-right", dandelion("I’ve hit Thistle."), burdock("Thistle, are you all right?"),
             thistle("(two clicks)"), when: [.fact(.dandelionHitIt)]),
        talk("block/the-idea", burdock("Somebody’s parked Thistle in the road."), nettle("That was the idea."),
             when: [.not(.dandelionHitIt)]),
    ]

    // MARK: Kite
    // Kite follows the last car they reported, whether or not Jo's still in it, and is
    // always exact about whatever's in the light.

    private static let kiteJoins: [WeedExchange] = [
        talk("kite/no-heat", kite("Kite, overhead. No heat from Thistle’s car."), burdock("He’s got a good coat on."),
             style: .special, when: [.out(.thistle), .unheard(clicks)]),
        talk("kite/nobody", kite("Kite, overhead. Nobody in Thistle’s car."), dandelion("Foxes."),
             style: .special, when: [.out(.thistle), .heard(clicks)]),
        talk("kite/fuel", kite("Kite, overhead. I’ve got eleven minutes of fuel."), burdock("What happens at twelve?"),
             kite("A field.")),
        talk("kite/natural", kite("Kite, overhead. I can see all of you."), burdock("Act natural.")),
        talk("kite/once", kite("Kite, overhead."), burdock("Can you stop them?"), kite("Once.")),
        talk("kite/looking", kite("Kite, overhead. Looking for one [MODEL]."), style: .plain),
    ]

    // Up to 27 characters, so AirLine.seconds comes in under the three-second hold.
    private static let kiteHolds: [WeedExchange] = [
        talk("kite/three-seconds", kite("Light’s on. Three seconds."), style: .plain),
        talk("kite/lit", kite("One [MODEL], lit."), style: .plain),
        talk("kite/roof", kite("That’s the roof. Holding."), style: .plain),
    ]

    private static let kiteLoses: [WeedExchange] = [
        talk("kite/out", kite("They’ve left the light."), burdock("Which way?"), kite("Out.")),
        talk("kite/nobody-in-it", kite("Nothing in the light now."), style: .plain),
    ]

    private static let kiteWrongCar: [WeedExchange] = [
        talk("kite/driver", kite("I’ve still got the [MODEL]."), nettle("Has it still got a driver?")),
        talk("kite/lid", burdock("Is anyone in that [MODEL]?"), kite("I can only see the lid.")),
        talk("kite/nor-have-i", kite("The [MODEL] hasn’t moved. Nor have I."), style: .plain),
    ]

    // MARK: How it ends

    private static let near: [WeedExchange] = [
        talk("near/you-move", burdock("Nobody move. Not you, Dandelion. You move."), when: [.out(.dandelion)]),
        talk("near/mean-it", burdock("Nobody move. I mean it this time.")),
        talk("near/please", burdock("Got you. Stay there. Please."), style: .plain),
        talk("near/out-loud", nettle("Have you got them?"), burdock("Don’t say it out loud.")),
        talk("near/nineteen", burdock("Nineteen years. You’d think I’d be better at this.")),
        talk("near/wing", dandelion("Mind my wing. It’s my only straight one."), when: [.joDriving]),
    ]

    // The overheard one waits for a later arrest, or nobody would ever hear the first-arrest lines.
    private static let arrest: [WeedExchange] = [
        talk(caught, burdock("They’ve been listening to us the whole time."), nettle("Were we any good?"),
             style: .special, when: [.laterArrest], once: true),
        talk("arrest/form", burdock("Got them. What do I do now?"), nettle("I’ll find the form. It’s been a while."),
             when: [.firstArrest]),
        talk("arrest/form-out", burdock("Got them again."), nettle("I’ve kept the form out."), when: [.laterArrest]),
        talk("arrest/dance", burdock("There you are. You’ve led us a lovely dance."), style: .plain),
        talk("arrest/fine", nettle("£180. Cash, card or a very good story."), when: [.job(.freeRoam)]),
        talk("arrest/march", dandelion("That’s his first since March. Be nice to him."), when: [.firstArrest]),
        talk("arrest/unbearable", dandelion("Another one. He’ll be unbearable."), when: [.laterArrest]),
    ]

    private static let gone: [WeedExchange] = [
        talk("gone/dunnet", burdock("It’s the end of the road. They’ve got to come back."),
             nettle("Give them a minute. They’ll be signing the book."),
             style: .special, when: [.at(.dunnet), .not(.signed)], once: true),
        talk("overheard/gone", nettle("Whoever’s listening, that was very good. Go home."),
             style: .special, when: [.heardAny([empty, close, caught])], once: true),
        talk("kite/foxes", kite("No sign of them. Two foxes, though."), burdock("See? Foxes."),
             style: .special, when: [.heard(foxes), .notAt(.overWater)]),
        talk("kite/sheds", kite("No sign of them. Forty-one sheds, though."), nettle("I’ve put sheds."),
             style: .special, when: [.notAt(.highlands)]),

        talk("gone/pleased", dandelion("Gone. Part of me’s pleased."), nettle("This is recorded.")),
        talk("gone/elsewhere", nettle("What shall I put?"), burdock("Put ‘proceeding elsewhere’.")),
        talk("gone/island", burdock("They can’t get far. It’s an island."), when: [.at(.overWater)]),
        talk("gone/cats", nettle("Stand down. Engines off. Check for cats.")),
        talk("gone/mind", burdock("Lost them. They were good, mind."), style: .plain),
    ]

    // MARK: They find out Jo's listening

    private static let emptyCar: [WeedExchange] = [
        talk(empty, burdock("It’s empty. They’ve left the radio on."), nettle("What’s on?"), burdock("Us."),
             style: .special, when: [.fact(.radioOn)], once: true),
        talk("empty/driver", burdock("I’ve got the [MODEL]. Just not the driver.")),
    ]

    private static let earshot: [WeedExchange] = [
        talk(close, dandelion("Hang on. I can hear us coming out of their car."), burdock("Say something nice."),
             style: .special, when: [.joDriving], once: true),
    ]

    // MARK: Nobody to chase

    private static let quiet: [WeedExchange] = [
        talk("quiet/chip-shop", nettle("Burdock, where are you?"), burdock("Having a look round."),
             nettle("Is it a chip shop?")),
        talk("quiet/crisps", burdock("Nettle, I’m at the garage. Want anything?"),
             nettle("Crisps. Not the ones you like.")),
        talk("quiet/hedgehog", burdock("I’ve let a hedgehog across. Took nine minutes."),
             nettle("I’ll put you down as busy.")),
        talk("quiet/shed", dandelion("What’s the oddest thing you’ve ever stopped?"),
             burdock("A shed. Lovely driver.")),
        talk(jinx, burdock("Quiet, isn’t it?"), nettle("You’ve said it now.")),
    ]

    // MARK: After hours

    // One per escape, in this order.
    private static let saga: [WeedExchange] = [
        scene(sing, "He used to sing", nettle("All done, Thistle?"), thistle("(two clicks)"),
              dandelion("Does he ever actually talk?"), burdock("He used to sing."),
              when: [.job(.freeRoam)]),
        scene(coat, "A good coat", dandelion("I’ve looked in Thistle’s car. He’s a coat."),
              burdock("It’s a good coat."),
              when: [.job(.freeRoam), .heard(sing)]),
        scene(foxes, "Foxes", thistle("(two clicks, something crying)"), dandelion("What’s that crying?"),
              burdock("Foxes."), nettle("I’ve put foxes."),
              when: [.job(.freeRoam), .heard(coat)]),
        scene(clicks, "Two clicks", dandelion("Two clicks isn’t yes. It’s two pips. He’s home."),
              burdock("Keep your voice down. You’ll wake her."),
              when: [.job(.freeRoam), .heard(foxes), .knowsPips]),
        scene("saga/ferry", "A ferry going backwards", dandelion("What does he play her?"),
              burdock("A ferry going backwards. She loves it."),
              when: [.job(.freeRoam), .heard(clicks), .unheard(lullaby), .fact(.jossHome)]),
        scene(lullaby, "Nobody move", thistle("(humming, two notes, over and over)"),
              dandelion("Is that Thistle singing?"), burdock("Nobody move."),
              when: [.job(.freeRoam), .heard(clicks)]),
    ]

    // Burdock is covering for Jo now.
    private static let pips: [WeedExchange] = [
        scene("saga/pips", "Was that a horn?", thistle("(two clicks)"), dandelion("Was that a horn?"),
              burdock("Foxes."),
              when: [.heard(lullaby)]),
    ]
}
