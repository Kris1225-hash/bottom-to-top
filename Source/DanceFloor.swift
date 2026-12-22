import Foundation
import simd

// Forty-four people at Platers' Hall, and what they do about "Just the Wan".
//
// They're all in twos, because Mrs Rafferty put them there: each pair has the
// two halves of one raffle ticket. The only person in the hall on their own is
// the man in the coat, and he isn't in here.
//
// Everything comes from the place in the song. Each dancer has a spot on the
// floor for every moment of it and steps onto that in time, so a foot that's
// down stays down, and jumping about in the music can't upset anything. Nothing
// here allocates once `cast` has been read.
//
// There are three spaces:
//   hall     Platers' local axes, which is what `pose` hands back.
//   patch    From the middle of a patch, x to the right and z to the stage.
//   figure   people.py's rest pose: x to the dancer's right, y up from the
//            floor and z in front, for somebody standing up straight.
// Angles go the same way as Basis: yaw to the right, pitch backwards and roll
// to the left.
struct DanceFloor {

    // MARK: What the game reads

    enum Part: String, CaseIterable {
        case waiting    // before the count-in, standing about talking
        case song       // wherever the tune has got to
        case more       // stamping for one more
        case after      // cheering, then talking again
    }
    // The part names in people.py.
    enum Joint: String, CaseIterable {
        case body, torso, head
        case thighL, shinL, shoeL, thighR, shinR, shoeR
        case armL, forearmL, armR, forearmR
    }
    enum Prop: String, CaseIterable {case none, ticket, torch, ring}

    struct Pose {
        let body, torso, head: Basis
        let thighL, shinL, shoeL, thighR, shinR, shoeR: Basis
        let armL, forearmL, armR, forearmR: Basis
        let prop: Prop
        let hand: Basis         // the palm holding it, fingers along -y
        subscript(_ joint: Joint) -> Basis {
            switch joint {
            case .body: return body
            case .torso: return torso
            case .head: return head
            case .thighL: return thighL
            case .shinL: return shinL
            case .shoeL: return shoeL
            case .thighR: return thighR
            case .shinR: return shinR
            case .shoeR: return shoeR
            case .armL: return armL
            case .forearmL: return forearmL
            case .armR: return armR
            case .forearmR: return forearmR
            }
        }
    }

    struct Dancer {
        let skin: Int           // the number Mesh.human takes
        let height: Float       // already in the transforms
        let patch: Int
        let partner: Int        // index in `cast`
        let ticket: Int         // the number the two of them share
        let home: V2            // hall axes
        let facing: Float
        fileprivate let role: Role
        fileprivate let shape: Shape
        fileprivate let post, mate, mid: V2     // patch space: here, the other one, between
        fileprivate let axis: Float             // which way out from the middle of the pair
        fileprivate let ring: Float             // which way out from the middle of the patch
        fileprivate let turn: Float             // how far in they turn from the stage
        fileprivate let inward: Float           // and to talk
        fileprivate let side: Float             // -1 on the left of the pair, 1 on the right
        fileprivate let slot: Float             // along the row when they've arms round each other
        fileprivate let arm: Float              // the one that goes up
        fileprivate let style: Int              // what they do with their hands
        fileprivate let verve, shy: Float
        fileprivate let lag, seed, pair: Float
        fileprivate let mateHeight: Float
        fileprivate let hip, shoulder: Float    // out from the middle, as the model's built
    }

    struct Patch {
        let name: String
        let centre: V2          // hall axes
        let radius: Float       // clearance for the whole cast mesh
        let dancers: Range<Int>
        fileprivate let reach: Float    // as far as a hand goes
        fileprivate let facing: Float
        fileprivate let frame: Basis
        fileprivate func local(_ hall: V2) -> V2 {
            let v = hall - centre, f = dir(facing)
            return V2(v.x*f.y - v.y*f.x, dot(v, f))
        }
    }

    static let joints: [Joint] = Joint.allCases

    // MARK: Following the music

    private(set) var part = Part.waiting
    private(set) var beat: Double = 0
    private(set) var energy: Float = 0.5
    var focus = V2(0, -4.6)         // somewhere for everybody to look
    var attention: Float = 0        // and how much they do
    private let again: Bool
    private var was: (part: Part, beat: Double) = (.waiting, 0)
    private var since: Double = 1000    // beats since the part changed or the music jumped
    private var started = false

    // On a later night all their stories have already happened.
    init(again: Bool = false) {self.again = again}

    // Once a frame. `beat` is the place in the song, or beats since any other
    // part began. When either jumps, everybody takes a couple of steps to get
    // to where they should be.
    mutating func follow(_ part: Part, beat: Double, energy: Float, dt: Float) {
        let now = beat.isFinite ? beat : self.beat
        let goal = energy.isFinite ? sat(energy) : self.energy
        if !started {
            started = true
            self.part = part
            self.beat = now
            self.energy = goal
            return
        }
        let moved = now - self.beat
        // An audio clock can tick back a hair without it being a jump.
        if part != self.part || moved < -0.1 || moved > 0.75 {
            was = (self.part, self.beat)
            since = 0
        } else {
            since = max(0, since + moved)
        }
        self.part = part
        self.beat = now
        let span: Float = dt.isFinite ? clamp(dt, 0, 0.25) : 0
        let slow: Float = goal > self.energy ? 0.5 : 1.1
        self.energy += (goal - self.energy)*(1 - exp(-span/slow))
    }

    // One dancer now. It only reads, so call it as often as you like.
    func pose(_ dancer: Int) -> Pose {
        let d = DanceFloor.cast[dancer]
        let patch = DanceFloor.patches[d.patch]
        let spot = place(d, 0)
        let e = sat((energy - d.shy*0.6)/(1 - d.shy*0.6))
        var b = DanceFloor.body(d, part, beat, again, e, spot)
        if since < 1.4 {
            let old = DanceFloor.body(d, was.part, was.beat + since, again, e, spot)
            b = old.blended(b, ease(0, 1.4, Float(since)))
        }
        if part == .song {
            // When the sound's bad they start looking round at the desk.
            let nosy: Float = 0.5 + 0.5*sin(Float(beat)*0.3 + d.seed*20)
            DanceFloor.glance(&b, spot, patch.local(V2(0, 3.5)), nosy*ease(0.42, 0.1, energy))
        }
        DanceFloor.glance(&b, spot, patch.local(focus), sat(attention))
        return DanceFloor.build(d, patch, spot, b, foot(d, true), foot(d, false))
    }

    // One place in the song with nothing leading up to it, for contact sheets.
    static func still(_ dancer: Int, beat: Double, energy: Float = 1, again: Bool = false) -> Pose {
        var hall = DanceFloor(again: again)
        hall.follow(.song, beat: beat, energy: energy, dt: 0)
        return hall.pose(dancer)
    }
}

// MARK: - Who's in

extension DanceFloor {
    fileprivate enum Shape {
        case pair, four, six, line
        // Partners are next to each other: 0 and 1, 2 and 3, 4 and 5.
        var posts: [V2] {
            switch self {
            case .pair: return [V2(-0.45, 0), V2(0.45, 0)]
            case .line: return [V2(-1.17, 0), V2(-0.39, 0), V2(0.39, 0), V2(1.17, 0)]
            case .four: return [-135, -45, 45, 135].map {dir(Float($0)*pi/180)*0.72}
            case .six: return [-150, -90, -30, 30, 90, 150].map {dir(Float($0)*pi/180)*0.95}
            }
        }
    }

    // Each has a row in the score. Two or three share one and tell it
    // differently, further down.
    fileprivate enum Role: Int, CaseIterable {
        case pair
        case settled            // the first two, on a later night
        case asks, asked        // the first two
        case crew, wrong, pal   // four platers, and the one who goes the other way
        case shift              // the night shift, in a ring
        case half, other        // two halves of one ticket who haven't noticed
        case nudges, nudged     // and the two who have
        case folds, waits       // one doesn't dance
        case neighbour
        case crane, hides       // one dances like a shipyard, the other's mortified
        case ears               // two pairs of headphones, one tune, not this one
        case offbeat, mends     // one claps on one and three
        case ballroom
        case four
        case wall
        case cuddle
    }

    fileprivate struct Person {
        let skin: Int, height: Float, role: Role, verve: Float, shy: Float
        init(_ skin: Int, _ height: Float, _ role: Role, _ verve: Float, _ shy: Float) {
            self.skin = skin
            self.height = height
            self.role = role
            self.verve = verve
            self.shy = shy
        }
    }
    fileprivate struct Group {
        let name: String, centre: V2, radius: Float, shape: Shape, tickets: [Int], people: [Person]
    }

    // In order of importance, so a slow machine can stop after any patch. 118
    // isn't here, and 957 is the next one in the book.
    fileprivate static let groups: [Group] = {
        var all: [Group] = []
        func add(_ name: String, _ x: Float, _ z: Float, _ radius: Float, _ shape: Shape,
                 _ tickets: [Int], _ people: [Person]) {
            all.append(Group(name: name, centre: V2(x, z), radius: radius, shape: shape,
                             tickets: tickets, people: people))
        }
        add("the first two", 0, -0.8, 1.2, .pair, [1],
            [Person(33, 1.03, .asks, 0.95, 0.1), Person(27, 0.97, .asked, 1.05, 0)])
        add("the platers", 3.85, -0.15, 1.95, .line, [874, 902],
            [Person(8, 1.02, .pal, 1.1, 0.05), Person(4, 0.97, .wrong, 1.2, 0),
             Person(12, 1.05, .crew, 1, 0.1), Person(16, 1, .crew, 1.05, 0.1)])
        add("the night shift", -3.7, -0.28, 1.6, .six, [611, 340, 863],
            [Person(2, 0.98, .shift, 1.15, 0), Person(20, 1.04, .shift, 1, 0.1),
             Person(10, 1, .shift, 1.2, 0), Person(23, 0.95, .shift, 1.1, 0.05),
             Person(26, 1.02, .shift, 1.05, 0), Person(36, 0.99, .shift, 0.95, 0.15)])
        add("the two halves", -2.85, 3.34, 1.2, .pair, [956],
            [Person(17, 1.01, .half, 0.8, 0.25), Person(43, 0.98, .other, 0.85, 0.25)])
        add("the matchmakers", -6.1, 2.6, 1.15, .pair, [12],
            [Person(11, 0.94, .nudges, 1, 0.1), Person(44, 1, .nudged, 0.9, 0.15)])
        add("arms folded", 2.85, 3.6, 1.2, .pair, [233],
            [Person(28, 1.05, .folds, 0.9, 0), Person(31, 0.97, .waits, 1.1, 0)])
        add("the neighbours", 6.15, 2.95, 1.15, .pair, [871],
            [Person(5, 1.02, .neighbour, 1, 0.15), Person(6, 0.99, .neighbour, 1.05, 0.1)])
        add("the crane", -7.5, -0.8, 1.3, .pair, [707],
            [Person(24, 1.06, .crane, 1.25, 0), Person(19, 0.95, .hides, 0.85, 0.2)])
        add("headphones", 7.65, -0.95, 1.15, .pair, [920],
            [Person(22, 0.99, .ears, 1, 0), Person(30, 0.96, .ears, 1, 0)])
        add("the wrong beat", 10.75, -0.9, 1.2, .pair, [418],
            [Person(13, 1, .offbeat, 1.1, 0), Person(39, 0.96, .mends, 1, 0.1)])
        add("the ballroom", -9.2, 2.6, 1.25, .pair, [40],
            [Person(45, 1.03, .ballroom, 0.8, 0), Person(15, 0.95, .ballroom, 0.8, 0)])
        add("the yard four", -11.1, -0.48, 1.4, .four, [555, 689],
            [Person(32, 1.01, .four, 1.1, 0.1), Person(1, 0.98, .four, 1, 0.15),
             Person(34, 0.97, .four, 1.15, 0.05), Person(29, 1.04, .four, 0.95, 0.2)])
        add("the quay four", 9.65, 2.9, 1.4, .four, [777, 931],
            [Person(48, 1.03, .four, 1, 0.1), Person(47, 0.96, .four, 1.1, 0.1),
             Person(37, 1, .four, 0.95, 0.2), Person(42, 0.98, .four, 1.15, 0.05)])
        add("by the wall", -12.25, 2.75, 1.1, .pair, [266],
            [Person(21, 1.05, .wall, 0.75, 0.4), Person(35, 0.95, .wall, 0.8, 0.35)])
        add("the back, left", -4.7, 5.65, 1.1, .pair, [850],
            [Person(0, 1.02, .wall, 0.85, 0.3), Person(46, 0.97, .wall, 0.9, 0.25)])
        add("the back, middle", -7.6, 5.6, 1.1, .pair, [503],
            [Person(41, 1, .cuddle, 0.8, 0.3), Person(49, 0.98, .cuddle, 0.8, 0.3)])
        add("the back, corner", -10.9, 5.6, 1.1, .pair, [364],
            [Person(25, 1.04, .wall, 0.9, 0.35), Person(40, 0.99, .wall, 0.85, 0.3)])
        return all
    }()

    static let patches: [Patch] = {
        var all: [Patch] = []
        var first = 0
        for g in groups {
            // People at the sides turn in to see the band.
            let facing = yawOf(V2(-0.7*g.centre.x, -5.2 - g.centre.y))
            // Strip-the-willow elbows swing outside the hand targets.
            let sleeve: Float = g.shape == .four || g.shape == .six ? 0.25 : 0
            all.append(Patch(name: g.name, centre: g.centre, radius: g.radius + sleeve,
                             dancers: first..<(first + g.people.count),
                             reach: g.radius,
                             facing: facing, frame: Basis(v3(g.centre), facing)))
            first += g.people.count
        }
        return all
    }()

    static let cast: [Dancer] = {
        var all: [Dancer] = []
        for (n, g) in groups.enumerated() {
            for k in g.people.indices {all.append(dancer(g, n, k, all.count))}
        }
        return all
    }()

    private static func dancer(_ g: Group, _ patch: Int, _ k: Int, _ index: Int) -> Dancer {
        let who = g.people[k], posts = g.shape.posts
        let here = posts[k], there = posts[k ^ 1]
        let mid = (here + there)*0.5
        let side: Float = k & 1 == 0 ? -1 : 1
        let turn: Float, inward: Float
        switch g.shape {
        case .pair:
            turn = -0.35*side
            inward = yawOf(V2(0, 0.35) - here)
        case .line:
            turn = -0.12*here.x
            inward = yawOf(V2(mid.x, 0.35) - here)
        case .four, .six:
            // Nobody quite turns their back on the stage.
            turn = -0.42*here.x
            inward = clamp(yawOf(-here), -1.9, 1.9)
        }
        let arm: Float
        switch who.role {
        case .half, .other, .crane: arm = 1
        case .hides: arm = -1
        case .shift, .four: arm = index % 3 == 0 ? -1 : 1
        default: arm = side
        }
        let build: Float, width: Float
        switch who.skin & 3 {
        case 0: build = 1.16; width = 1.08
        case 1: build = 0.93; width = 1
        case 2: build = 1; width = 0.98
        default: build = 1.06; width = 0.96
        }
        // These are how people.py builds the four of them.
        let hip: Float = 0.095*(0.75 + 0.25*build)
        let shoulder: Float = 0.228*width + 0.02*(build - 1)
        // Couples are a hair early or late together.
        let lag: Float = Float(index/2*37 % 11)*0.005 - 0.02
        let seed: Float = Float((index*7919 + 104) % 997)/997
        let slot: Float = posts.count == 4 ? Float(k) - 1.5 : side*0.5
        let style = (index*5 + index/4) & 3
        let area = patches[patch]
        let home = xz(area.frame.at(v3(here)))
        return Dancer(
            skin: who.skin, height: who.height, patch: patch, partner: index ^ 1,
            ticket: g.tickets[k/2], home: home, facing: area.facing + turn,
            role: who.role, shape: g.shape, post: here, mate: there, mid: mid,
            axis: yawOf(here - there), ring: yawOf(here), turn: turn, inward: inward,
            side: side, slot: slot, arm: arm, style: style,
            verve: who.verve, shy: who.shy, lag: lag, seed: seed, pair: Float(index/2),
            mateHeight: g.people[k ^ 1].height, hip: hip, shoulder: shoulder)
    }
}

// MARK: - The score

extension DanceFloor {
    fileprivate enum Move: Character {
        case attend = "a"       // a boot on every beat, waiting for it
        case count = "o"        // wan, two, three, fower
        case groove = "g"
        case sidestep = "s"
        case gather = "n"       // a ring, in and out
        case rise = "r"         // everything goes up for four bars
        case wan = "W"          // the chorus
        case prowl = "p"        // round the back
        case bow = "b"
        case setting = "k"      // setting to your partner
        case birl = "B"         // two hands, twice round
        case strip = "S"        // by the right, then by the left
        case hold = "h"         // a proper hold
        case hame = "H"         // side by side, an arm round each other
        case huddle = "U"       // the same, for a ring
        case circle = "c"       // hands joined, round and back, in and out
        case clap = "d"
        case listen = "l"
        case fold = "f"         // arms folded
        case crane = "X"
        case haul = "L"
        case ears = "e"
        case tickets = "t"
        case shake = "v"        // hands
        case together = "y"     // all four hands
        case kneel = "K"
        case asked = "Q"
        case hug = "u"
        case joy = "j"
        case more = "m"
        case cheer = "z"
        case chat = "q"
        case alone = "i"

        // Doing it without the other one would look daft.
        var joined: Bool {
            switch self {
            case .birl, .strip, .hold, .hame, .huddle, .circle, .tickets, .shake,
                 .together, .kneel, .asked, .hug, .joy: return true
            default: return false
            }
        }
    }

    // A letter a bar and eight to a scene, the same scenes as Clyde's:
    // doors, first round, same again, chorus, round the back, chorus,
    // ceilidh, strip the willow, last orders, one for the road, everybody, hame.
    // At the gig the band stop after the fourth, so nobody sets off round the
    // back until they've heard a bar of it.
    private static func row(_ role: Role) -> String {
        switch role {
        case .pair:
            return "aaoogggg ssssssss ssssrrrr WWWWWWWW Wppppppp WWWWWWWW "
                + "bkkkBBBB SSSSSSSS hhhhhhoo WWWWWWWW WWWWWWWW HHHHHHHH"
        case .settled:
            return "aaoogggg ssssssss ssssrrrr WWWWWWWW Wppppppp WWWWWWWW "
                + "bkkkBBBB SSSSSSSS hhhhhhoo WWWWWWWW WWWWWWWW hhhhhhhh"
        case .asks:
            return "aaoogggg ssssssss ssssrrrr WWWWWWWW Wppppppp WWWWWWWW "
                + "bkkkBBBB SSSSSSSS hhhhhhoo WWWWWWWW WWWWWWWW KKKKuuuu"
        case .asked:
            return "aaoogggg ssssssss ssssrrrr WWWWWWWW Wppppppp WWWWWWWW "
                + "bkkkBBBB SSSSSSSS hhhhhhoo WWWWWWWW WWWWWWWW QQQQuuuu"
        case .crew, .wrong, .pal:
            return "aaoogggg LLLLLLLL LLLLrrrr WWWWWWWW Wppppppp WWWWWWWW "
                + "bkkkBBBB SSSSSSSS hhhhhhoo LLLLLLLL LLLLWWWW HHHHHHHH"
        case .shift:
            return "aaoogggg nnnnnnnn nnnnrrrr WWWWWWWW Wppppppp WWWWWWWW "
                + "cccccccc SSSSSSSS UUUUUUoo WWWWWWWW WWWWWWWW UUUUUUUU"
        case .half, .other:
            return "aaaallll llllllll llllrrrr WttWyyyv vppppppp WWWWWWWW "
                + "bkkkBBBB SSSSSSSS hhhhhhoo yyyyBBBB WWWWWWWW HHHHHHHH"
        case .nudges, .nudged:
            return "aaoogggg llllllll llllrrrr WjjWWWWW Wppppppp WWWWWWWW "
                + "bkkkBBBB SSSSSSSS hhhhhhoo WWWWWWWW WWWWWWWW HHHHHHHH"
        case .folds:
            return "ffffffff ffffffff ffffffff ffffffff ffffffff ffffffff "
                + "ffffffff ffffffff ffffffff fWWWBBBB WWWWWWWW hhhhhhhh"
        case .waits:
            return "aaoogggg ssssssss ssssrrrr WWWWffff ffffffff WWWWWWWW "
                + "dddddddd dddddddd ffffffff fWWWBBBB WWWWWWWW hhhhhhhh"
        case .neighbour:
            return "aaoogggg ssssssss ssssrrrr WWWWWWWW Wppppppp WWWWWWWW "
                + "bkkkBBBB SSSSSSSS hhhhhhoo WWWWdddd WWWWWWWW HHHHHHHH"
        case .crane:
            return "aaooXXXX XXXXXXXX XXXXrrrr WWWWWWWW WXXXXXXX WWWWWWWW "
                + "bkkkBBBB SSSSSSSS hhhhhhoo XXXXXXXX WWWWWWWW HHHHHHHH"
        case .hides:
            return "aaoollll llllllll llllrrrr WWWWWWWW Wlllllll WWWWWWWW "
                + "bkkkBBBB SSSSSSSS hhhhhhoo XXXXXXXX WWWWWWWW HHHHHHHH"
        case .ears:
            return "eeeeeeee eeeeeeee eeeeeeee eeeeeeee eeeeeeee eeeeeeee "
                + "eeeeeeee eeeeeeee eeeeeeee eeeeeeee eeeeeeee HHHHHHHH"
        case .offbeat, .mends:
            return "aaoogggg ssssssss ssssrrrr WWWWyyyW Wppppppp WWWWWWWW "
                + "bkkkBBBB SSSSSSSS hhhhhhoo WWWWWWWW WWWWWWWW HHHHHHHH"
        case .ballroom:
            return "aaaahhhh hhhhhhhh hhhhhhhh hhhhhhhh hhhhhhhh hhhhhhhh "
                + "hhhhhhhh hhhhhhhh hhhhhhhh hhhhhhhh hhhhhhhh hhhhhhhh"
        case .four:
            return "aaoogggg nnnnnnnn nnnnrrrr WWWWWWWW Wppppppp WWWWWWWW "
                + "cccccccc SSSSSSSS hhhhhhoo WWWWWWWW WWWWWWWW HHHHHHHH"
        case .wall:
            return "aaoollll llllllll llllrrrr WWWWWWWW Wlllllll WWWWWWWW "
                + "dddddddd dddddddd HHHHHHoo WWWWWWWW WWWWWWWW HHHHHHHH"
        case .cuddle:
            return "aaooHHHH HHHHHHHH HHHHrrrr WWWWWWWW WHHHHHHH WWWWWWWW "
                + "dddddddd dddddddd HHHHHHoo WWWWWWWW WWWWWWWW HHHHHHHH"
        }
    }
    private static let score: [Move] = {
        var all: [Move] = []
        for role in Role.allCases {
            var bars = row(role).compactMap {Move(rawValue: $0)}
            while bars.count < 96 {bars.append(.listen)}
            all += bars.prefix(96)
        }
        return all
    }()
    // For the tests: rows that aren't 96 bars long. There shouldn't be any.
    static let unfinished: [String] = {
        var all: [String] = []
        for role in Role.allCases {
            let count = row(role).compactMap({Move(rawValue: $0)}).count
            if count != 96 {all.append("\(role) has \(count) bars")}
        }
        return all
    }()

    fileprivate static func move(_ d: Dancer, _ part: Part, _ bar: Int, _ again: Bool) -> Move {
        switch part {
        case .song:
            let role = again ? later(d.role) : d.role
            return score[role.rawValue*96 + clamp(bar, 0, 95)]
        case .waiting:
            if d.role == .ears {return .ears}
            if again {return .chat}
            if d.role == .half || d.role == .other {return .alone}
            return d.role == .folds ? .fold : .chat
        case .more:
            if d.role == .ballroom {return .hold}   // they haven't noticed
            if d.role == .ears {return .ears}       // and these two can't hear it
            if again {return .more}
            if d.role == .half || d.role == .other {return bar < 3 ? .shake : .more}
            return d.role == .folds ? .fold : .more
        case .after:
            switch d.role {
            case .asks, .asked: return bar < 8 ? .hug : .chat   // twice round
            case .ballroom: return bar < 6 ? .hold : .chat
            case .half, .other: return bar < 4 ? .cheer : .hame
            default: return bar < 6 ? .cheer : .chat
            }
        }
    }
    private static func later(_ role: Role) -> Role {
        switch role {
        case .asks, .asked: return .settled
        case .half, .other, .folds, .waits: return .pair
        case .hides: return .crane
        default: return role
        }
    }

    fileprivate struct Time {
        let part: Part
        let bar: Int
        let at: Float           // beats into the bar, or before it
        init(_ part: Part, _ bar: Int, _ at: Float) {
            self.part = part
            self.bar = bar
            self.at = at
        }
        init(_ part: Part, _ beat: Double) {
            let bar = Int((beat/4).rounded(.down))
            self.init(part, bar, Float(beat - Double(bar)*4))
        }
        var beat: Float {Float(bar)*4 + at}
        // The same moment, seen from the next bar.
        var early: Time {Time(part, bar + 1, at - 4)}
        var two: Float {Float(bar & 1)*4 + at}
        var four: Float {Float(bar & 3)*4 + at}
        var eight: Float {Float(bar & 7)*4 + at}
        var pulse: Float {0.5 + 0.5*cos(tau*at)}        // 1 on the beat
        var step: Float {-cos(pi*(at - 0.6))}           // -1 on the left foot, 1 on the right
        var side: Float {-cos(pi*(at - 0.75)/2)}        // the same over four beats
    }

    // What the hall does on the record, as beats of the bar: bit 0 is the first.
    static func claps(_ bar: Int) -> Int {
        switch bar {
        case 24...31, 40...47, 72...86:
            switch bar & 3 {
            case 2: return 0
            case 3: return 0b0110
            default: return 0b1010
            }
        case 48...55: return 0b1111
        case 56...71: return 0b1110
        case 87: return 0b1100
        case 88...94: return 0b1010
        case 95: return 0b0110
        default: return 0
        }
    }
    // Bars that open on "WAN", and bars where the band stops for "aye, right".
    static func shouts(_ bar: Int) -> Bool {
        switch bar {
        case 24...31, 40...47, 72...95: return bar & 3 != 2
        default: return false
        }
    }
    static func stops(_ bar: Int) -> Bool {shouts(bar) && bar & 3 == 3 && bar != 87}
}

// MARK: - Where their weight is

extension DanceFloor {
    fileprivate struct Spot {
        var at: V2                  // patch space
        var yaw: Float
        var wide: Float             // each foot, out from the middle
        var left: Float             // and how far in front
        var right: Float
        init(_ at: V2, _ yaw: Float, _ wide: Float = 0.11, _ left: Float = 0, _ right: Float = 0) {
            self.at = at
            self.yaw = yaw
            self.wide = wide
            self.left = left
            self.right = right
        }
        // `turn` is how much further round the other one is.
        func blended(_ o: Spot, _ w: Float, turn: Float) -> Spot {
            Spot(lerp(at, o.at, w), yaw + turn*w, mix(wide, o.wide, w),
                 mix(left, o.left, w), mix(right, o.right, w))
        }
        func foot(_ isLeft: Bool) -> V2 {
            let f = dir(yaw), r = V2(f.y, -f.x)
            let out: Float = isLeft ? -wide : wide
            let ahead: Float = isLeft ? left : right
            return at + r*out + f*ahead
        }
        // A place that's the same way from `o` as `p` is from here.
        func carried(_ p: V3, _ o: Spot) -> V3 {
            let v = xz(p) - at, turn = dir(o.yaw - yaw)
            let x: Float = v.x*turn.y + v.y*turn.x
            let z: Float = v.y*turn.y - v.x*turn.x
            return v3(o.at + V2(x, z), p.y)
        }
    }

    // 0 to 1 over `span` beats, getting going and slowing down over `ramp`.
    private static func wheel(_ beats: Float, _ span: Float, _ ramp: Float) -> Float {
        let x = clamp(beats, 0, span), top = 1/(span - ramp)
        if x < ramp {return top*x*x/(2*ramp)}
        if x > span - ramp {return 1 - top*sq(span - x)/(2*ramp)}
        return top*(x - ramp/2)
    }

    // The middle of a couple dancing. In a four or a six they need more room.
    fileprivate static func middle(_ d: Dancer) -> V2 {
        switch d.shape {
        case .pair, .line: return d.mid
        case .four: return unit(d.mid)*0.7
        case .six: return unit(d.mid)*0.88
        }
    }
    // Facing their partner, `round` from where they started.
    private static func facing(_ d: Dancer, _ round: Float, _ out: Float) -> Spot {
        let a = d.axis + round
        return Spot(middle(d) + dir(a)*out, a + pi)
    }

    // Which way a plater turns for the rope. One of them goes the wrong way,
    // and then it catches on.
    fileprivate static func way(_ d: Dancer, _ bar: Int, _ again: Bool) -> Float {
        if again {return -1}
        switch d.role {
        case .wrong: return -1
        case .pal: return bar > 75 ? -1 : 1
        default: return bar > 79 ? -1 : 1
        }
    }
    // A bar of hammering, then a bar on the rope.
    fileprivate static func roped(_ t: Time) -> Float {
        ease(3.1, 4.2, t.two) - ease(7, 8, t.two)
    }

    // Where one move puts them. The bar before asks up to two beats early, so
    // turns wait for their first beat.
    fileprivate static func path(_ m: Move, _ d: Dancer, _ t: Time, _ again: Bool) -> Spot {
        switch m {
        case .sidestep:
            return Spot(d.post + V2(0.14*t.side, 0), d.turn)
        case .gather:
            let into: Float = 0.11*(1 - cos(pi*t.at/2))
            return Spot(dir(d.ring)*(length(d.post) - into), d.ring + pi)
        case .wan:
            return chorus(d, t)
        case .prowl:
            // Once round in seven bars, right shoulders in.
            let round: Float = tau*max(0, t.eight - 4)/28
            if d.shape == .four || d.shape == .six {
                let a = d.ring + round
                return Spot(dir(a)*length(d.post), a + pi/2, 0.09)
            }
            let a = d.axis + round
            let out: Float = d.shape == .line ? 0.42 : 0.47
            return Spot(d.mid + dir(a)*out, a + pi/2, 0.09)
        case .bow:
            return facing(d, 0, 0.5)
        case .setting:
            var s = facing(d, 0, 0.48)
            s.at += right(dir(s.yaw))*(0.08*t.side)
            return s
        case .birl:
            // Twice round, or three times if they've been saving themselves.
            let turns: Float = d.role == .folds || d.role == .waits ? 3 : 2
            return facing(d, turns*tau*wheel(t.four, 16, 2), 0.4)
        case .strip:
            // Once round by the right, then once by the left.
            let left = t.bar & 1 == 1
            let round = wheel(t.at, 4, 1)
            let side: Float = ease(0, 1, t.at)*ease(4, 3, t.at)*pi/2
            var s = facing(d, tau*(left ? 1 - round : round), 0.34)
            s.yaw += left ? side : -side
            return s
        case .hold:
            // The ballroom pair never stop, not even when the band do. They're
            // on their twelfth time round when the song ends. The rest go round
            // once, in six bars or eight.
            let always = d.role == .ballroom && t.part != .after
            let from: Int
            switch t.part {
            case .song: from = always ? 4 : t.bar & ~7
            case .more: from = -28
            default: from = 0
            }
            let beats: Float = Float(t.bar - from)*4 + t.at
            let once: Float = always ? 368.0/12 : t.part == .song && t.bar > 87 ? 32 : 24
            return facing(d, tau*max(0, beats)/once, 0.27)
        case .hame:
            return Spot(V2(d.slot*0.57, 0), 0)
        case .huddle:
            let a = d.ring + 0.16*sin(tau*t.eight/16)
            let ring = Spot(dir(a)*0.62, a + pi, 0.09)
            // After the willow they come in from wherever it left them, and
            // turn to the middle on the way.
            guard t.bar == 64 && t.at < 2 else {return ring}
            let out = facing(d, 0, 0.34)
            return out.blended(ring, ease(0, 2, t.at), turn: angle(ring.yaw - out.yaw))
        case .circle:
            // Half way round to the left and back, then in and out twice.
            let u = t.eight
            let a = d.ring + pi*(wheel(u, 8, 1.5) - wheel(u - 8, 8, 1.5))
            let into: Float = u > 16 ? 0.14*(1 - cos(tau*u/8)) : 0
            let there: Float = ease(0, 1.2, u)*ease(8, 6.8, u)
            let back: Float = ease(8, 9.2, u)*ease(16, 14.8, u)
            return Spot(dir(a)*(length(d.post) - into), a + pi - 0.45*(there - back), 0.09)
        case .clap:
            // The neighbours turn round to see the one who doesn't dance.
            guard d.role == .neighbour && t.bar > 70 else {return Spot(d.post, d.turn)}
            let there = patches[d.patch].local(patches[5].centre)
            return Spot(d.post, yawOf(there - d.post))
        case .crane:
            guard t.bar & 3 == 0 else {return Spot(d.post, d.turn)}
            let fade: Float = ease(0, 0.8, t.at)*ease(4, 3.2, t.at)
            return Spot(d.post, d.turn + 0.75*sin(tau*t.at/4)*fade)
        case .haul:
            let w = roped(t)
            let yaw = mix(d.turn, way(d, t.bar, again)*pi/2, w)
            return Spot(d.post, yaw, 0.11, 0.15*w, -0.15*w)
        case .ears:
            let x: Float = -0.08*cos(tau*(t.two - 0.5)*0.375)
            return Spot(d.post + V2(x, 0), d.turn*0.6)
        case .tickets:
            return facing(d, 0, 0.36)
        case .shake, .joy:
            return facing(d, 0, 0.42)
        case .together:
            var s = facing(d, 0, 0.42)
            s.at += right(dir(d.axis))*(0.07*d.side*t.side)
            return s
        case .kneel:
            var s = facing(d, 0, 0.47)
            s.wide = 0.1
            s.left = 0.3
            s.right = -0.62
            return s
        case .asked:
            return facing(d, 0, 0.43)
        case .hug:
            return facing(d, tau*max(0, t.four)/16, 0.185)
        case .chat:
            return Spot(d.post*0.94, d.inward)
        case .alone:
            return Spot(d.post, -1.2*d.turn)
        case .attend, .count, .groove, .rise, .listen, .fold, .more, .cheer:
            return Spot(d.post, d.turn)
        }
    }
    private static func chorus(_ d: Dancer, _ t: Time) -> Spot {
        let line = t.bar & 3
        if line < 2 {
            // The shy ones don't go as far.
            let fade: Float = line == 0 ? ease(0, 0.8, t.at) : ease(4, 3.2, t.at)
            let out: Float = -0.12*(1 - d.shy)*fade
            return Spot(d.post + V2(out*sin(pi*t.at/2), 0), d.turn)
        }
        guard line == 3 else {return Spot(d.post, d.turn)}
        // The band stops, and they say it to each other.
        let w: Float = 0.55*ease(0.1, 0.9, t.at)*ease(3.7, 2.7, t.at)
        return Spot(d.post, d.turn + angle(d.axis + pi - d.turn)*w)
    }

    // The whole evening's path. They leave for the next thing half way through
    // the bar before it and get there on the downbeat.
    fileprivate static func spot(_ d: Dancer, _ part: Part, _ beat: Double, _ again: Bool) -> Spot {
        let t = Time(part, beat)
        let now = move(d, part, t.bar, again)
        let here = path(now, d, t, again)
        guard t.at > 2 else {return here}
        let next = move(d, part, t.bar + 1, again)
        guard next != now else {return here}
        // Turn whichever way is shorter by the time they're there.
        let last = path(now, d, Time(part, t.bar, 4), again)
        let first = path(next, d, Time(part, t.bar + 1, 0), again)
        let spare = ((first.yaw - last.yaw)/tau).rounded()*tau
        if now == .strip {
            // The willow's still turning right up to the end. Nobody cuts it
            // short, they only make up what's left between there and the next.
            let w = ease(3, 4, t.at)
            return Spot(here.at + (first.at - last.at)*w, here.yaw + (first.yaw - last.yaw - spare)*w)
        }
        let there = path(next, d, t.early, again)
        return here.blended(there, ease(2, 4, t.at), turn: there.yaw - here.yaw - spare)
    }

    // MARK: Feet

    fileprivate struct Foot {
        var at: V2                  // patch space
        var yaw: Float
        var lift: Float = 0         // in their own size
        var tip: Float = 0          // heel up, or toe up if it's negative
        init(_ spot: Spot, _ left: Bool) {
            at = spot.foot(left)
            yaw = spot.yaw
        }
        // Part of the way through a step. `way` is where it'd be half way if it
        // had stayed under them, so it turns the same way round as they do. When
        // they're birling it goes round the outside too, because straight across
        // is through whoever they're birling with. A long one goes higher, and a
        // short one still clears the floor.
        func stepped(_ to: Foot, by way: Foot, _ s: Float, _ high: Float) -> Foot {
            let w = ease(0, 1, s), across = to.at - at
            let far = length(across)
            let top = max(high, min(far, 0.015), min(far*0.3, 0.08))
            let turn = angle(way.yaw - yaw) + angle(to.yaw - way.yaw)
            // Only the part that's out to the side, so the step keeps its time,
            // and no wider than half a circle. When they sway away and back
            // again the foot has nowhere to go, so it stays down.
            var round = way.at - (at + to.at)*0.5
            round -= across*(dot(round, across)/max(far*far, 0.0001))
            let wide = length(round), most = far*0.5
            if wide > most {round *= most/wide}
            var f = self
            f.at = lerp(at, to.at, w) + round*(4*w*(1 - w))
            f.yaw = yaw + turn*w
            f.lift = mix(lift, to.lift, w) + top*sin(pi*s*s.squareRoot())
            // Heel up as it leaves and toe up as it lands. It comes away gently
            // and it's level for a moment half way. If it snapped from one to
            // the other the hips would too.
            let soft: Float = 4*s*(1 - s)*abs(cos(pi*s))
            f.tip = mix(tip, to.tip, w) + min(far*0.9, 0.25)*sin(tau*s)*soft
            return f
        }
    }
    fileprivate struct Landing {
        var at: Float               // beats from the start of this bar
        var sample: Float           // when they'll be standing over it
        var lift: Float
    }
    fileprivate enum Gait {case stand, march, touch, quick, thirds, three, stop}

    private static func gait(_ m: Move, _ bar: Int) -> Gait {
        switch m {
        case .groove, .gather, .prowl, .hold, .haul, .hug, .clap: return .march
        case .sidestep, .setting, .together: return .touch
        case .birl, .joy, .cheer: return .quick
        case .strip: return .thirds     // the left foot has the three stamps
        case .ears: return .three
        case .more: return .stop
        case .count: return bar & 1 == 0 ? .stand : .march
        case .circle: return bar & 7 < 4 ? .quick : .march
        case .huddle: return bar == 64 ? .march : .stand
        case .crane: return bar & 3 == 1 ? .march : .stand
        case .wan:
            switch bar & 3 {
            case 2: return .march
            case 3: return .stop
            default: return .touch
            }
        default: return .stand
        }
    }
    // When a foot comes down, in beats of the bar.
    private static func landings(_ g: Gait, _ bar: Int, _ left: Bool, _ leaving: Bool) -> V4 {
        let no: Float = 99, third: Float = 4.0/3
        let s: V4
        switch g {
        case .stand: s = left ? V4(0, no, no, no) : V4(2, no, no, no)
        case .march: s = left ? V4(0, 2, no, no) : V4(1, 3, no, no)
        case .touch: s = left ? V4(0, 3, no, no) : V4(1, 2, no, no)
        case .quick: s = left ? V4(0, 1, 2, 3) : V4(0.5, 1.5, 2.5, 3.5)
        case .thirds: s = left ? V4(0, third, third*2, no) : V4(third/2, 2, third*2.5, no)
        case .three: s = left == (bar & 1 == 0) ? V4(0, third*2, no, no) : V4(third, no, no, no)
        case .stop: s = left ? V4(0, 2, no, no) : V4(1, no, no, no)
        }
        guard leaving else {return s}
        // The first half of the bar as it is, then across to the next place.
        let half: Float = left ? 2.1 : 1.9
        var all = V4(repeating: no), n = 0
        for k in 0..<4 where s[k] < half {
            all[n] = s[k]
            n += 1
        }
        all[n] = left ? 3 : 2.5
        if !left {all[n + 1] = 3.5}
        return all
    }
    private static func ahead(_ g: Gait, _ at: Float) -> Float {
        switch g {
        case .touch: return (at < 1.5 ? 0.75 : 2.75) - at
        case .march, .three: return 0.5
        case .thirds: return 0.33
        case .quick: return 0.25
        case .stand, .stop: return 0.3
        }
    }
    // The ones that make a noise on the record come from highest.
    private static func lift(_ m: Move, _ bar: Int, _ at: Float, _ left: Bool) -> Float {
        switch m {
        case .count, .more: return 0.15
        case .prowl: return 0.11
        case .strip: return left ? 0.1 : 0.05
        case .haul: return bar & 1 == 0 ? 0.15 : 0.03
        case .groove, .circle: return 0.07
        case .birl, .ears, .gather, .setting, .crane: return 0.06
        case .sidestep, .clap, .cheer: return 0.045
        case .joy: return 0.09
        case .hold, .hug, .together: return 0.02
        case .wan:
            switch bar & 3 {
            case 2: return 0.16
            case 3: return at < 0.5 ? 0.09 : 0.16
            default: return at < 0.5 ? 0.09 : 0.045
            }
        default: return 0
        }
    }
    // The last time this foot came down and the next time it will.
    private static func steps(_ d: Dancer, _ t: Time, _ again: Bool, _ left: Bool) -> (last: Landing, next: Landing) {
        var last = Landing(at: -1000, sample: 0, lift: 0)
        var next = Landing(at: 1000, sample: 0, lift: 0)
        for k in -1...1 {
            let bar = t.bar + k, start = Float(k)*4
            let m = move(d, t.part, bar, again), g = gait(m, bar)
            // They're still spinning at the end of the willow, so nobody skips
            // a step to set off early or that leg gets left behind.
            let leaving = g != .thirds && move(d, t.part, bar + 1, again) != m
            let all = landings(g, bar, left, leaving)
            for n in 0..<4 where all[n] < 90 {
                let at = all[n], when = at + start
                guard when > last.at && when < next.at else {continue}
                // On the way somewhere else it's only as high as it needs.
                let across = leaving && at > 2.2
                let sample = when + (across ? 0.25 : ahead(g, at))
                let foot = Landing(at: when, sample: sample, lift: across ? 0 : lift(m, bar, at, left))
                if when <= t.at {last = foot} else {next = foot}
            }
        }
        return (last, next)
    }
    private static func tread(_ d: Dancer, _ part: Part, _ beat: Double, _ again: Bool, _ left: Bool) -> Foot {
        let t = Time(part, beat)
        let (last, next) = steps(d, t, again, left)
        let start = Double(t.bar)*4
        let from = Foot(spot(d, part, start + Double(last.sample), again), left)
        let swing = min(0.62, (next.at - last.at)*0.5)
        let s = 1 - (next.at - t.at)/swing
        guard s > 0 else {return from}
        let way = Foot(spot(d, part, start + Double(next.at - swing*0.5), again), left)
        let to = Foot(spot(d, part, start + Double(next.sample), again), left)
        return from.stepped(to, by: way, s, next.lift)
    }

    // MARK: Getting there after a jump

    // Somebody and their partner, where they were going and where they are now.
    private struct Change {
        let old, new: Spot
        let from, to: V2            // the middle of the two of them
        // How far they've to turn, how far round each other, and how far round
        // the patch.
        var turns: V3 {
            V3(new.yaw - old.yaw, yawOf(new.at - to) - yawOf(old.at - from), yawOf(to) - yawOf(from))
        }
    }
    private func change(_ d: Dancer, _ x: Double) -> Change {
        let other = DanceFloor.cast[d.partner]
        let then = was.beat + x, now = beat + x - since
        let old = DanceFloor.spot(d, was.part, then, again), new = DanceFloor.spot(d, part, now, again)
        let a = DanceFloor.spot(other, was.part, then, again).at, b = DanceFloor.spot(other, part, now, again).at
        return Change(old: old, new: new, from: (old.at + a)*0.5, to: (new.at + b)*0.5)
    }
    // Where somebody is `ahead` beats from now. It takes them nearly three beats
    // to get there, because half way round a ring is a long way to run.
    private func place(_ d: Dancer, _ ahead: Float) -> Spot {
        let s = since + Double(ahead), all = 2.8
        guard s < all else {return DanceFloor.spot(d, part, beat + Double(ahead), again)}
        // They might have swapped sides, so a couple go round each other and
        // not through. Either end of it might be birling, so follow the turns
        // back from the last one, or they'd change their minds half way about
        // which way to go. If it's about half a turn they all go the same way.
        var turn = DanceFloor.nearest(change(d, all).turns, V3(repeating: 0.25)), x = all*0.8
        while x > s {
            turn = DanceFloor.nearest(change(d, x).turns, turn)
            x -= all*0.2
        }
        let c = change(d, s)
        turn = DanceFloor.nearest(c.turns, turn)
        let w = ease(0, Float(all), Float(s))
        let a = c.old.at - c.from, b = c.new.at - c.to
        var middle = lerp(c.from, c.to, w)
        if d.shape == .four || d.shape == .six {
            middle = dir(yawOf(c.from) + turn.z*w)*mix(length(c.from), length(c.to), w)
        }
        var p = c.old.blended(c.new, w, turn: turn.x)
        p.at = middle + dir(yawOf(a) + turn.y*w)*mix(length(a), length(b), w)
        return p
    }
    // The same turns, whichever way round is nearest to `to`.
    private static func nearest(_ turns: V3, _ to: V3) -> V3 {
        let v = turns - to
        return to + V3(angle(v.x), angle(v.y), angle(v.z))
    }
    // Where a foot goes if it comes down `ahead` beats from now.
    private func mark(_ d: Dancer, _ ahead: Float, _ left: Bool) -> Foot {
        Foot(place(d, ahead + 0.25), left)
    }
    // A foot now. After a jump it takes three steps, the last one into time.
    private func foot(_ d: Dancer, _ left: Bool) -> Foot {
        var f = DanceFloor.tread(d, part, beat, again, left)
        let first: Float = left ? 1 : 0.5
        if since < Double(first + 2) {
            let s = Float(since)
            let n = s < first ? 0 : min(2, Int(s - first) + 1)
            let land = first + Float(n)
            let from = n == 0 ? DanceFloor.tread(d, was.part, was.beat + since, again, left)
                              : mark(d, land - 1 - s, left)
            let to = n == 2 ? f : mark(d, land - s, left)
            // Long enough that both feet are off the floor for a moment, the
            // way they are when anybody runs.
            let swing = min(0.62, land)
            let u = 1 - (land - s)/swing
            if u > 0 {
                let way = Foot(place(d, land - swing*0.5 - s), left)
                f = from.stepped(to, by: way, u, 0.03)
            } else {
                f = from
            }
        }
        f.lift *= 0.3 + 0.7*energy
        return f
    }
}

// MARK: - Bodies

extension DanceFloor {
    // Places for a palm. They're for the right hand of somebody standing up
    // straight, and get mirrored for the left.
    fileprivate enum At {
        static let hip = V3(0.21, 0.98, 0.04)
        static let pocket = V3(0.2, 0.9, 0.08)
        static let fist = V3(0.25, 1.12, 0.25)
        static let open = V3(0.2, 1.18, 0.32)       // about to clap
        static let clap = V3(0.03, 1.2, 0.36)
        static let high = V3(0.2, 1.97, 0.08)
        static let wave = V3(0.34, 1.86, 0.1)
        static let read = V3(0.07, 1.36, 0.3)
        static let face = V3(0.03, 1.6, 0.16)
        static let ear = V3(0.13, 1.62, 0)
    }
    // And which way the elbow goes.
    fileprivate enum Elbow {
        static let low = V3(0.45, -1, -0.45)
        static let wide = V3(1, -0.25, -0.35)
        static let back = V3(0.35, -0.3, -1)
        static let high = V3(1, 0.3, 0.1)
        static let front = V3(0.5, -1, 0.4)         // for hands up at the face
    }

    fileprivate struct Hand {
        let side: Float             // -1 on the left
        var at: V3                  // moves with the chest
        var elbow: V3
        var held = V3.zero          // or somewhere in the patch, in metres
        var grip: Float = 0         // and how much it's that
        init(_ side: Float, _ at: V3, _ elbow: V3) {
            self.side = side
            self.at = at
            self.elbow = elbow
        }
        mutating func go(_ p: V3, _ e: V3, _ w: Float) {
            at = swing(p, w)
            elbow = lerp(elbow, e, w)
        }
        func blended(_ o: Hand, _ w: Float) -> Hand {
            var h = Hand(side, swing(o.at, w), lerp(elbow, o.elbow, w))
            let a = grip*(1 - w), b = o.grip*w
            h.grip = a + b
            h.held = h.grip > 0.0001 ? (held*a + o.held*b)/h.grip : o.held
            return h
        }
        private func swing(_ p: V3, _ w: Float) -> V3 {
            DanceFloor.swung(at, p, w, V3(0.228*side, 1.39, 0), V3(0.3*side, 0, 1))
        }
    }

    // A hand on its way somewhere. Straight there, unless that takes it past
    // its own shoulder, when the elbow would have to flip over. Then it goes
    // round by the front.
    fileprivate static func swung(_ a: V3, _ b: V3, _ w: Float, _ shoulder: V3, _ front: V3) -> V3 {
        guard w > 0 else {return a}
        guard w < 1 else {return b}
        let p = a - shoulder, q = b - shoulder, across = q - p
        let straight = p + across*w
        // How near the shoulder a straight line would come. Inside about 30 cm
        // the elbow's bent double and swings out faster than the hand goes.
        let nearest = sat(-dot(p, across)/max(length_squared(across), 0.0001))
        let round = ease(0.4, 0.25, length(p + across*nearest))
        guard round > 0 else {return shoulder + straight}
        let u = unit(p), v = unit(q)
        let over = front*(1.2*(1 - dot(u, v))*w*(1 - w))
        let arc = unit(lerp(u, v, w) + over)*mix(length(p), length(q), w)
        return shoulder + lerp(straight, arc, round)
    }

    // How somebody's standing, from the floor up. Distances are in their own
    // size and angles are yaw, pitch and roll.
    fileprivate struct Body {
        var sway = V3.zero          // the hips, to the right, up and forwards
        var hop: Float = 0
        var hips = V3.zero
        var chest = V3.zero         // on top of the hips
        var head = V3.zero          // on top of the chest
        var tipL: Float = 0         // up on the toes, or back on the heel
        var tipR: Float = 0
        var l = Hand(-1, V3(-0.285, 0.77, 0.07), V3(-0.45, -1, -0.45))
        var r = Hand(1, V3(0.285, 0.77, 0.07), V3(0.45, -1, -0.45))
        var prop = Prop.none
        var propHand: Float = 1

        mutating func reach(_ side: Float, _ p: V3, _ elbow: V3, _ w: Float = 1) {
            let m = V3(side, 1, 1)
            if side > 0 {r.go(p*m, elbow*m, w)} else {l.go(p*m, elbow*m, w)}
        }
        mutating func both(_ p: V3, _ elbow: V3, _ w: Float = 1) {
            reach(1, p, elbow, w)
            reach(-1, p, elbow, w)
        }
        // Somewhere that isn't moving with them, like somebody else's hand.
        mutating func take(_ side: Float, _ p: V3, _ w: Float = 1) {
            if side > 0 {
                r.held = p
                r.grip = w
            } else {
                l.held = p
                l.grip = w
            }
        }
        // When they aren't quite where a move has them, what they're holding
        // comes with them. If it stayed there they'd turn round and it'd be
        // behind their own shoulder.
        mutating func carry(_ from: Spot, _ to: Spot) {
            l.held = from.carried(l.held, to)
            r.held = from.carried(r.held, to)
        }
        mutating func show(_ it: Prop, _ side: Float = 1) {
            prop = it
            propHand = side
        }
        func blended(_ o: Body, _ w: Float) -> Body {
            var b = w < 0.5 ? self : o
            b.sway = lerp(sway, o.sway, w)
            b.hop = mix(hop, o.hop, w)
            b.hips = lerp(hips, o.hips, w)
            b.chest = lerp(chest, o.chest, w)
            b.head = lerp(head, o.head, w)
            b.tipL = mix(tipL, o.tipL, w)
            b.tipR = mix(tipR, o.tipR, w)
            b.l = l.blended(o.l, w)
            b.r = r.blended(o.r, w)
            return b
        }
    }

    // Turns the chest a bit and the head the rest of the way.
    private static func glance(_ b: inout Body, _ spot: Spot, _ point: V2, _ w: Float) {
        let v = point - spot.at
        guard w > 0.001 && length_squared(v) > 0.01 else {return}
        let want = angle(yawOf(v) - spot.yaw - b.hips.x)
        // Right behind them they don't bother, or they'd flip from one
        // shoulder to the other. And you can't turn far holding hands.
        let k = w*ease(3, 2, abs(want))
        let free: Float = 1 - 0.7*max(b.l.grip, b.r.grip)
        b.chest.x = mix(b.chest.x, clamp(want*0.35, -0.6, 0.6), k*free)
        b.head.x = mix(b.head.x, clamp(want - b.chest.x, -1.15, 1.15), k)
        b.head.y = mix(b.head.y, 0, k*0.4)
    }

    // MARK: Bones

    private static func build(_ d: Dancer, _ area: Patch, _ spot: Spot, _ b: Body, _ lf: Foot, _ rf: Foot) -> Pose {
        let h = d.height
        let root = area.frame.at(v3(spot.at))
        // From here on it's in their own size, up from the floor under them.
        let front = Basis(.zero, area.facing + spot.yaw)
        let hips = V3(b.sway.x, 0.91 + b.sway.y + b.hop, b.sway.z)
        var pelvis = front.moved(hips, b.hips.x, b.hips.y, b.hips.z)
        let hipL = pelvis.at(V3(-d.hip, 0, 0)), hipR = pelvis.at(V3(d.hip, 0, 0))
        let shoeL = shoe(lf, b.tipL, b.hop, -1, hipL, area, spot, root, h)
        let shoeR = shoe(rf, b.tipR, b.hop, 1, hipR, area, spot, root, h)
        // Come down until both feet reach, or would if they were on the floor.
        // One in the air doesn't count for less, or the hips would drop as it
        // landed. In a long stride one leg takes over from the other, and
        // that's rounded off for the same reason.
        let l = spare(hipL, shoeL.p - V3(0, lf.lift, 0)), r = spare(hipR, shoeR.p - V3(0, rf.lift, 0))
        let soft: Float = 0.25*(l.far*l.far + r.far*r.far)
        let high = softer(softer(l.high, r.high, soft), 0, soft)
        pelvis.p.y -= clamp(high, 0, 0.5)

        let legL = leg(pelvis, shoeL, d.hip, -1)
        let legR = leg(pelvis, shoeR, d.hip, 1)
        let torso = pelvis.moved(.zero, b.chest.x, b.chest.y, b.chest.z)
        let head = torso.moved(V3(0, 0.59, -0.005), b.head.x, b.head.y, b.head.z)
        let armL = arm(torso, b.l, -1, d, area, root)
        let armR = arm(torso, b.r, 1, d, area, root)
        let holding = b.propHand > 0 ? armR : armL

        func out(_ q: Basis, _ p: V3) -> Basis {
            Basis(p: root + p*h, x: q.x*h, y: q.y*h, z: q.z*h)
        }
        return Pose(
            body: out(pelvis, pelvis.at(V3(0, -0.91, 0))), torso: out(torso, torso.p), head: out(head, head.p),
            thighL: out(legL.upper, legL.upper.p), shinL: out(legL.lower, legL.lower.p), shoeL: out(shoeL, legL.end),
            thighR: out(legR.upper, legR.upper.p), shinR: out(legR.lower, legR.lower.p), shoeR: out(shoeR, legR.end),
            armL: out(armL.upper, armL.upper.p), forearmL: out(armL.lower, armL.lower.p),
            armR: out(armR.upper, armR.upper.p), forearmR: out(armR.lower, armR.lower.p),
            prop: b.prop, hand: out(holding.lower, holding.end))
    }

    // On the floor or on its way. It tips up on its toe or back on its heel.
    private static func shoe(_ f: Foot, _ tip: Float, _ hop: Float, _ side: Float, _ hip: V3,
                             _ area: Patch, _ spot: Spot, _ root: V3, _ h: Float) -> Basis {
        // They'd turn on the ball of the foot before they'd twist a knee.
        let twist = clamp(angle(f.yaw - spot.yaw), -0.9, 0.9) + 0.14*side
        let yaw = area.facing + spot.yaw + twist
        let on = (area.frame.at(v3(f.at)) - root)/h
        let way = dir(yaw)
        // One they've walked past rolls onto its toe, unless they're down low
        // or it's already up there.
        let leg = hip - on - V3(0, 0.13 + f.lift + hop, 0)
        let past = max(0, dot(xz(leg), way) - 0.08)
        let roll: Float = 1.5*past*past/(past + 0.1)
        let tilt = f.tip + tip + roll*ease(0.58, 0.7, length(leg))*sat(1 - 2*abs(tip))
        let s = Basis(.zero, yaw, -tilt)
        let pivot: Float = tilt > 0 ? 0.18 : -0.1
        let touching = V3(on.x + way.x*pivot, f.lift + hop, on.z + way.y*pivot)
        return Basis(p: touching + s.y*0.13 - s.z*pivot, x: s.x, y: s.y, z: s.z)
    }
    // How much too high a hip is for its foot, and how far off the foot is
    // along the floor. A leg is 0.78 long and they don't lock their knees.
    // Beyond 40 cm or so the foot drags, since nobody sits down to finish a
    // step.
    private static func spare(_ hip: V3, _ ankle: V3) -> (high: Float, far: Float) {
        let v = hip - ankle
        var far = length(xz(v))
        if far > 0.3 {far = 0.3 + 0.15*tanh((far - 0.3)/0.15)}
        return (v.y - (0.602 - far*far).squareRoot(), far)
    }
    // The bigger of two, with the corner taken off where they cross.
    private static func softer(_ a: Float, _ b: Float, _ k: Float) -> Float {
        (a + b + ((a - b)*(a - b) + k*k).squareRoot())*0.5
    }

    private struct Limb {
        let upper, lower: Basis
        let end: V3
    }
    private static func leg(_ pelvis: Basis, _ shoe: Basis, _ hip: Float, _ side: Float) -> Limb {
        // Knees go between where the hips face and where the foot does.
        let pole = pelvis.z + cross(shoe.x, up) + pelvis.x*(0.2*side)
        let thigh = V3(-0.03*hip*side, -0.41, 0.012), shin = V3(-0.02*hip*side, -0.37, -0.012)
        return limb(pelvis.at(V3(hip*side, 0, 0)), shoe.p, pole, thigh, shin, 1)
    }
    private static func arm(_ torso: Basis, _ hand: Hand, _ side: Float, _ d: Dancer, _ area: Patch, _ root: V3) -> Limb {
        let h = d.height
        let shoulder = torso.at(V3(d.shoulder*side, 0.48, 0))
        var palm = torso.at(hand.at - V3(0, 0.91, 0))
        if hand.grip > 0 {
            // They might be letting go of somebody while they turn away.
            let held = (area.frame.at(hand.held) - root)/h
            palm = swung(palm, held, hand.grip, shoulder, torso.rotate(V3(0.3*side, 0, 1)))
        }
        // The hands stay in the patch.
        let out = xz(root + palm*h) - area.centre
        let far = length(out), most = area.reach - 0.12
        if far > most {palm += v3(out*((most/far - 1)/h))}
        let upper = V3(0.022*side, -0.29, 0.004), fore = V3(0.012*side, -0.345, 0.05)
        return limb(shoulder, palm, torso.rotate(hand.elbow), upper, fore, -1)
    }

    // Two bones from `start` to `goal`, with the joint towards `pole`. `a` and
    // `b` are the bones at rest. `bend` is 1 for a knee and -1 for an elbow.
    private static func limb(_ start: V3, _ goal: V3, _ pole: V3, _ a: V3, _ b: V3, _ bend: Float) -> Limb {
        let la = length(a), lb = length(b)
        let v = goal - start
        let far = max(length(v), 0.00001)
        let span = clamp(far, abs(la - lb) + 0.02, la + lb - 0.003)
        let along = v/far
        var out = pole - along*dot(pole, along)
        if length_squared(out) < 0.0001 {out = cross(along, V3(1, 0, 0))}
        out = unit(out)
        let near = (span*span + la*la - lb*lb)/(2*span)
        let wide = max(0, la*la - near*near).squareRoot()
        let joint = start + along*near + out*wide
        let end = start + along*span
        let hinge = cross(out, along)*bend
        return Limb(upper: bone(start, joint, hinge, a), lower: bone(joint, end, hinge, b), end: end)
    }
    // Turns a bone from how it is at rest, so what hangs off the end of it is
    // where the mesh says.
    private static func bone(_ from: V3, _ to: V3, _ hinge: V3, _ rest: V3) -> Basis {
        let y1 = unit(from - to), z1 = cross(hinge, y1)
        let y0 = unit(rest)*(-1)
        let x0 = unit(V3(1, 0, 0) - y0*y0.x), z0 = cross(x0, y0)
        return Basis(p: from,
                     x: hinge*x0.x + y1*y0.x + z1*z0.x,
                     y: hinge*x0.y + y1*y0.y + z1*z0.y,
                     z: hinge*x0.z + y1*y0.z + z1*z0.z)
    }
}

// MARK: - What they do up top

extension DanceFloor {
    // What a move needs to know.
    fileprivate struct Cue {
        let d: Dancer
        let t: Time
        let e: Float        // 0 to 1, how good a night it is
        let v: Float        // and how much this one shows it
        let spot: Spot
        let again: Bool
        init(_ d: Dancer, _ t: Time, _ e: Float, _ spot: Spot, _ again: Bool) {
            self.d = d
            self.t = t
            self.e = e
            self.spot = spot
            self.again = again
            v = d.verve*(0.35 + 0.65*e)
        }
    }

    private static func body(_ d: Dancer, _ part: Part, _ beat: Double, _ again: Bool, _ e: Float, _ spot: Spot) -> Body {
        let t = Time(part, beat + Double(d.lag))
        let now = move(d, part, t.bar, again), next = move(d, part, t.bar + 1, again)
        let c = Cue(d, t, e, spot, again)
        var b = act(now, c)
        if now.joined {b.carry(path(now, d, t, again), spot)}
        // The feet go first and the rest of them follows on the last beat.
        // Nobody moves early out of the big stop, and if they're holding on to
        // somebody they let go as they turn away.
        let parting = now.joined && !next.joined
        let from: Float = now == .rise ? 3.6 : parting ? 2 : 3
        if next != now && t.at > from {
            var soon = act(next, Cue(d, t.early, e, spot, again))
            if next.joined {soon.carry(path(next, d, t.early, again), spot)}
            b = b.blended(soon, ease(from, 4, t.at))
        }
        if part == .song && !again {story(&b, c)}
        return b
    }
    // On a bad night they'd stand and listen instead.
    private static func act(_ m: Move, _ c: Cue) -> Body {
        let b = dance(m, c)
        if m.joined || c.e > 0.3 {return b}
        return listening(c).blended(b, ease(0.02, 0.3, c.e))
    }
    private static func dance(_ m: Move, _ c: Cue) -> Body {
        switch m {
        case .attend: return attending(c)
        case .count: return counting(c)
        case .groove: return grooving(c)
        case .sidestep: return swaying(c)
        case .gather: return gathering(c)
        case .rise: return rising(c)
        case .wan: return singing(c)
        case .prowl: return prowling(c)
        case .bow: return bowing(c)
        case .setting: return setting(c)
        case .birl: return birling(c)
        case .strip: return linking(c)
        case .hold: return holding(c)
        case .hame: return leaning(c)
        case .huddle: return huddling(c)
        case .circle: return circling(c)
        case .clap: return clapping(c)
        case .listen: return listening(c)
        case .fold: return folding(c)
        case .crane: return building(c)
        case .haul: return plating(c)
        case .ears: return bopping(c)
        case .tickets: return matching(c)
        case .shake: return shaking(c)
        case .together: return dithering(c)
        case .kneel: return kneeling(c)
        case .asked: return answering(c)
        case .hug: return hugging(c)
        case .joy: return jumping(c)
        case .more: return stamping(c)
        case .cheer: return cheering(c)
        case .chat: return chatting(c)
        case .alone: return waiting(c)
        }
    }

    // MARK: Timing

    // 1 as the beat lands and nothing either side.
    private static func hit(_ u: Float, _ before: Float, _ after: Float) -> Float {
        u < 0 ? ease(-before, 0, u) : ease(after, 0, u)
    }
    // Comes, stays from one beat to another, and goes.
    private static func window(_ x: Float, _ from: Float, _ to: Float, _ fade: Float) -> Float {
        ease(from - fade, from, x)*ease(to + fade, to, x)
    }
    // An arm goes up for "WAN". Bar 87 has two of them.
    private static func shouting(_ t: Time) -> Float {
        guard t.part == .song else {return 0}
        let late = t.at >= 2
        let bar = late ? t.bar + 1 : t.bar
        guard shouts(bar) else {return 0}
        let x = late ? t.at - 4 : t.at
        if x < 0 {return ease(-0.55, -0.05, x)}
        return bar == 87 ? ease(1.8, 1.3, x) : ease(1, 0.5, x)
    }
    // "Aye, right." They look at each other, and nod on both words.
    private static func agreeing(_ t: Time) -> (look: Float, nod: Float) {
        guard t.part == .song && shouts(t.bar) && t.bar != 87 else {return (0, 0)}
        if t.bar & 3 == 3 {
            return (window(t.at, 1, 2.3, 0.5), hit(t.at - 1, 0.3, 0.45) + hit(t.at - 2, 0.3, 0.45))
        }
        guard t.bar < 88 else {return (0, 0)}
        return (window(t.at, 2, 3, 0.4), hit(t.at - 2, 0.25, 0.35) + hit(t.at - 2.75, 0.25, 0.35))
    }
    // "Hey!"
    private static func hey(_ t: Time) -> Float {
        switch t.bar {
        case 47, 51, 55, 59, 63: return t.part == .song ? hit(t.at - 3, 0.5, 0.8) : 0
        default: return 0
        }
    }
    // How close their palms are, from one clap to the next.
    private static func palms(_ c: Cue) -> Float {
        guard c.t.part == .song else {return 0}
        let n = c.t.at.rounded()
        let at = c.t.bar*4 + Int(n)
        // One of them's a beat early all night, and then they both are.
        let early = c.d.role == .offbeat || (c.d.role == .mends && (c.again || at >= 320))
        let k = early ? at + 1 : at
        let bar = k >> 2
        let cheering = c.d.role == .neighbour && bar > 75 && bar < 80
        let mask = cheering ? 0b1111 : claps(bar)
        guard (mask >> (k & 3)) & 1 == 1 else {return 0}
        return hit(c.t.at - n, 0.45, 0.4)
    }
    private static func clap(_ b: inout Body, _ close: Float, _ w: Float) {
        b.both(lerp(At.open, At.clap, close), Elbow.low, w)
    }

    // MARK: Standing about

    // The weight goes from one leg to the other now and then.
    private static func standing(_ c: Cue, _ nod: Float) -> Body {
        var b = Body()
        let s = sin(tau*c.t.beat/28 + c.d.seed*tau)
        let hip = s*(1.5 - 0.5*s*s)
        b.sway = V3(0.035*hip, -0.008 - 0.01*c.t.pulse*nod, 0)
        b.hips.z = 0.04*hip
        b.chest.z = -0.05*hip
        b.head.y = -0.1*c.t.pulse*nod
        switch c.d.style {
        case 1: b.reach(c.d.arm, At.hip, Elbow.wide)
        case 2:
            b.reach(1, V3(0.05, 0.98, 0.21), Elbow.low)
            b.reach(-1, V3(0.02, 0.95, 0.24), Elbow.low)
        case 3: b.both(At.pocket, Elbow.back)
        default: break
        }
        return b
    }
    private static func attending(_ c: Cue) -> Body {
        var b = standing(c, c.v)
        // A toe comes up between beats and lands on them.
        let tap = -0.32*sq(sin(pi*c.t.at))*c.v
        if c.d.side < 0 {b.tipL = tap} else {b.tipR = tap}
        return b
    }
    private static func listening(_ c: Cue) -> Body {
        var b = standing(c, c.v)
        // Now and then they say something to each other.
        let x = c.t.beat/32 + c.d.pair*0.37
        let say = window((x - x.rounded(.down))*32, 5, 9, 1)
        b.chest.z += 0.07*c.d.side*say
        glance(&b, c.spot, c.d.mate, 0.8*say)
        return b
    }
    private static func folding(_ c: Cue) -> Body {
        var b = standing(c, 0.4)
        let elbow = V3(0.8, -1, 0.1), aye = agreeing(c.t)
        b.reach(1, V3(-0.13, 1.15, 0.19), elbow)
        b.reach(-1, V3(-0.12, 1.1, 0.17), elbow)
        glance(&b, c.spot, c.d.mate, aye.look)
        // Chin up, and down on each word. Nobody does this bit better.
        b.chest.y = 0.05
        b.head.y += 0.1*aye.look - 0.28*aye.nod
        return b
    }
    private static func chatting(_ c: Cue) -> Body {
        var b = standing(c, 0.2)
        let x = c.t.beat, d = c.d
        // One talks and then the other does.
        let turn = sin(tau*x/22 + d.pair*1.7)*d.side
        let says = ease(0.1, 0.6, turn), hears = ease(-0.1, -0.6, turn)
        let g = tau*x/3.4 + d.seed*9
        b.reach(d.arm, V3(0.24 + 0.05*sin(g), 1.16 + 0.06*sin(g*1.7), 0.3), Elbow.low, says)
        glance(&b, c.spot, d.mate*0.94, 0.8)
        b.head.y -= 0.08*hears*(0.5 + 0.5*sin(tau*x/2.6))
        b.head.z = 0.08*hears*d.side
        // And every so often it's funny.
        let y = x/44 + d.pair*0.29
        let laugh = window((y - y.rounded(.down))*44, 30, 34, 1)
        b.chest.y += 0.1*laugh
        b.head.y += 0.16*laugh
        b.sway.y -= 0.012*laugh*(1 + sin(tau*x*1.5))
        return b
    }
    // Half a ticket, and no idea who's got the rest of it.
    private static func waiting(_ c: Cue) -> Body {
        var b = standing(c, 0.15)
        let x = c.t.beat/44 + c.d.seed
        let u = (x - x.rounded(.down))*44
        read(&b, window(u, 8, 15, 1.2))
        b.head.x += 0.7*sin(tau*(u - 19)/10)*window(u, 20, 28, 1.5)
        return b
    }
    private static func read(_ b: inout Body, _ w: Float) {
        guard w > 0 else {return}
        b.reach(1, At.read, Elbow.low, w)
        b.head.y -= 0.34*w
        if w > 0.5 {b.show(.ticket)}
    }

    // MARK: On their own feet

    private static func pump(_ b: inout Body, _ s: Float, _ w: Float = 1) {
        let v = V3(0, 0.06*s, 0.06*s)
        b.reach(1, At.fist + v, Elbow.low, w)
        b.reach(-1, At.fist - v, Elbow.low, w)
    }
    private static func grooving(_ c: Cue) -> Body {
        var b = Body()
        let s = c.t.step, v = c.v, p = c.t.pulse
        b.sway = V3(0.035*s, -0.035*p*v, 0)
        b.hips = V3(0.06*s*v, 0, 0.035*s)
        b.chest = V3(-0.15*s*v, -0.03, -0.05*s)
        b.head.y = -0.1*p*v
        pump(&b, s*v)
        return b
    }
    private static func swaying(_ c: Cue) -> Body {
        var b = Body()
        let s = c.t.side, v = c.v, p = c.t.pulse, d = c.d
        b.sway.y = -0.035*p*v
        b.hips.x = -0.06*s
        b.chest = V3(0.16*s*v, -0.02, -0.07*s*v)
        b.head = V3(-0.1*s, -0.08*p*v, 0)
        switch d.style {
        case 0:
            pump(&b, s*v)
        case 1:     // clicking their fingers on two and four
            let click = 0.5 - 0.5*cos(pi*c.t.at)
            b.both(V3(0.3, 1.32 - 0.1*click*v, 0.2), Elbow.low)
        case 2:     // swinging them across
            b.reach(1, V3(0.2 + 0.09*s*v, 1.05, 0.26), Elbow.low)
            b.reach(-1, V3(0.2 - 0.09*s*v, 1.05, 0.26), Elbow.low)
        default:    // pointing at the band
            b.reach(d.arm, V3(0.27, 1.42 + 0.06*s*v, 0.28), Elbow.low)
            b.reach(-d.arm, At.hip, Elbow.wide)
        }
        return b
    }
    private static func counting(_ c: Cue) -> Body {
        var b = standing(c, 0.3)
        // "Wan... two... wan, two, three, fower."
        let n = c.t.at.rounded()
        let at = c.t.bar*4 + Int(n)
        let bar = (at >> 2) & 3
        let loud = bar == 3 || (bar == 2 && at & 1 == 0)
        let one: Float = loud ? hit(c.t.at - n, 0.4, 0.45) : 0
        b.sway.y -= 0.05*one*c.v
        b.chest.y = -0.08*one
        b.head.y -= 0.16*one
        b.reach(c.d.arm, V3(0.24, 1.44 + 0.16*one*c.v, 0.26), Elbow.low)
        return b
    }
    private static func gathering(_ c: Cue) -> Body {
        var b = Body()
        let near = 0.5 - 0.5*cos(pi*c.t.at/2), p = c.t.pulse, v = c.v
        b.sway.y = -0.03*p*v
        b.chest.y = -0.16*near
        b.head.y = 0.06 - 0.08*p*v
        // Hands up in the middle, and every other time they clap there.
        var hands = lerp(V3(0.24, 1.02, 0.26), V3(0.2, 1.52, 0.3), near)
        if c.t.bar & 1 == 1 {hands.x = mix(hands.x, 0.035, hit(c.t.at - 2, 0.45, 0.4))}
        b.both(hands, Elbow.low)
        return b
    }
    // Four bars from a crouch to their tiptoes, a notch a beat, and then not a
    // muscle until the drop.
    private static func rising(_ c: Cue) -> Body {
        var b = Body()
        let u = clamp(c.t.four, 0, 15), n = u.rounded(.down)
        let high = (n + ease(0, 0.4, u - n))/15, low = 1 - high
        let shake = 0.012*sin(tau*c.t.at*2)*high*ease(15, 14.4, u)
        b.sway = V3(shake, 0.04*high - 0.2*low, -0.1*low)
        b.chest.y = 0.06*high - 0.42*low
        b.head.y = 0.1*high + 0.3*low
        let toes = 0.5*ease(0.55, 1, high)
        b.tipL = toes
        b.tipR = toes
        let hands = lerp(V3(0.24, 0.95, 0.28), At.wave, high*min(1, 0.4 + 0.6*c.v))
        b.both(hands, lerp(Elbow.low, Elbow.wide, high))
        return b
    }

    // The chorus. "WAN!" on the first beat, claps on two and four and "aye,
    // right" to whoever they came with. The third line's all stamping, and the
    // fourth's the band stopping for them.
    private static func singing(_ c: Cue) -> Body {
        var b = Body()
        let t = c.t, d = c.d, v = c.v, line = t.bar & 3
        let cry = shouting(t)*min(1, 0.5 + 0.55*v), aye = agreeing(t)
        let s: Float
        switch line {
        case 2: s = -sin(pi*t.at)
        case 3: s = 0
        default: s = -sin(pi*t.at/2)
        }
        b.sway = V3(line == 2 ? 0.035*s : 0, -0.04*t.pulse*v, 0)
        b.hips.z = 0.03*s
        b.chest = V3(0.1*s*v, -0.03 + 0.1*cry, -0.06*s*v)
        b.head.y = 0.16*cry - 0.08*t.pulse*v - 0.2*aye.nod
        // The keen ones leave the floor every four bars.
        if d.verve > 1.04 && line == 3 && shouts(t.bar + 1) && t.at > 3.4 {
            b.hop = 0.06*sq(sin(pi*(t.at - 3.4)/0.6))*v
        }
        clap(&b, palms(c), 1)
        if line == 2 {pump(&b, s*v, ease(0, 0.6, t.at)*ease(4, 3.4, t.at))}
        if line == 3 && t.bar != 87 {b.both(At.hip, Elbow.wide, window(t.at, 2.8, 3.1, 0.4))}
        // Some of them have a hand free for the "aye, right".
        if line < 2 && d.style & 1 == 1 && d.role != .offbeat && d.role != .mends {
            b.reach(-d.side, V3(0.4, 1.12, 0.3), Elbow.low, window(t.at, 1.95, 2.35, 0.35))
        }
        let up = max(cry, hey(t))
        b.reach(d.arm, At.high, Elbow.wide, up)
        if d.style == 3 {b.reach(-d.arm, At.high, Elbow.wide, up)}
        glance(&b, c.spot, d.mate, 0.9*aye.look)
        return b
    }
    // Round the back, like burglars.
    private static func prowling(_ c: Cue) -> Body {
        var b = Body()
        let s = c.t.step, v = c.v
        b.sway = V3(0.02*s, -0.08 - 0.02*c.t.pulse, -0.04)
        b.hips.y = -0.06
        b.chest = V3(0.1*s, -0.24, 0)
        // Over one shoulder, and then the other.
        let look = sin(tau*c.t.eight/16 + c.d.pair)
        b.head = V3(0.65*look*(1.5 - 0.5*look*look), 0.24, 0)
        b.tipL = 0.3
        b.tipR = 0.3
        b.reach(1, V3(0.16, 1.2 + 0.07*s*v, 0.34), Elbow.wide)
        b.reach(-1, V3(0.16, 1.2 - 0.07*s*v, 0.34), Elbow.wide)
        if c.d.style == 1 && c.t.bar & 3 == 3 {     // "Shh."
            b.reach(c.d.arm, V3(0.02, 1.54, 0.18), Elbow.front, window(c.t.at, 1, 2.6, 0.5))
        }
        return b
    }
    private static func clapping(_ c: Cue) -> Body {
        var b = Body()
        let s = c.t.step, v = c.v, p = c.t.pulse
        b.sway = V3(0.025*s, -0.03*p*v, 0)
        b.chest.z = -0.03*s
        b.head.y = -0.08*p*v
        clap(&b, palms(c), 1)
        b.both(At.wave, Elbow.wide, hey(c.t)*min(1, v))
        return b
    }
    // Three in the time of the band's four. They've the same song on.
    private static func bopping(_ c: Cue) -> Body {
        var b = Body()
        let p = 0.5 + 0.5*cos(tau*c.t.two*0.75), v = c.v, d = c.d
        let s = -cos(tau*(c.t.two - 0.5)*0.375)
        // Soft in the knees, or their legs run out at the top of the bounce.
        b.sway.y = -0.02 - 0.055*p*v
        b.chest = V3(0.12*s*v, -0.03, -0.07*s*v)
        b.head = V3(0, -0.14*p*v, -0.05*s)
        b.reach(d.side, At.ear, Elbow.high)
        b.reach(-d.side, V3(0.26, 1.02 + 0.1*p*v, 0.24), Elbow.low)
        return b
    }
    // Three stamps and a clap.
    private static func stamping(_ c: Cue) -> Body {
        var b = Body()
        let t = c.t, v = c.v, n = t.at.rounded()
        let last = Int(n) & 3 == 3
        let p: Float = last ? 0 : hit(t.at - n, 0.4, 0.45)
        b.sway.y = -0.05*p*v
        b.chest.y = -0.1*p
        b.head.y = 0.05 - 0.12*p
        b.both(At.fist - V3(0, 0.08*p*v, 0), Elbow.low)
        clap(&b, last ? hit(t.at - n, 0.45, 0.4) : 0, window(t.at, 2.6, 3.4, 0.45))
        return b
    }
    private static func cheering(_ c: Cue) -> Body {
        var b = Body()
        let t = c.t, v = c.v
        b.hop = 0.025*sq(sin(pi*t.at))*v
        b.chest.y = 0.05
        b.head.y = 0.1
        switch c.d.style {
        case 0:
            b.both(At.wave + V3(0.04*sin(pi*t.at), 0, 0), Elbow.wide)
        case 1:
            let p = V3(0.12 - 0.09*cos(tau*2*t.at), 1.42, 0.32)
            b.both(p, Elbow.low)
        case 2:     // a whistle, or as near as they can get
            b.both(V3(0.07, 1.55, 0.17), Elbow.wide)
        default:
            b.reach(c.d.arm, At.high - V3(0, 0.12 + 0.1*cos(tau*t.at), 0), Elbow.wide)
            b.reach(-c.d.arm, At.fist, Elbow.low)
        }
        return b
    }

    // MARK: The shipyard

    // One phrase is four bars: a crane, a riveter, a chain hoist and a launch.
    private static func building(_ c: Cue) -> Body {
        var b = Body()
        let t = c.t, v = c.v, k = c.d.arm
        b.sway.y = -0.035*t.pulse*v
        b.head.y = -0.06*t.pulse*v
        pump(&b, -sin(pi*t.at)*v)
        let w = ease(0, 0.7, t.at)*ease(4, 3.3, t.at)
        switch t.bar & 3 {
        case 0:
            // The jib goes round, and the hook goes down and up.
            let hook = V3(0.12, 1.3 - 0.26*sin(pi*t.at/4), 0.32)
            b.reach(k, V3(0.4, 1.8, 0.34), Elbow.wide, w)
            b.reach(-k, hook, Elbow.low, w)
            b.head.y += 0.18*w
        case 1:
            let rattle: Float = 0.012*sin(tau*t.at*4)
            b.reach(1, V3(0.07, 1.08 + rattle, 0.36), Elbow.wide, w)
            b.reach(-1, V3(0.05, 1.12 + rattle, 0.24), Elbow.wide, w)
            b.chest.y = -0.16*w
        case 2:
            let pull = 0.26*cos(pi*t.at)
            b.reach(1, V3(0.06, 1.5 + pull, 0.27), Elbow.low, w)
            b.reach(-1, V3(0.02, 1.5 - pull, 0.27), Elbow.low, w)
            b.head.y += 0.22*w
        default:
            // Away down the slip.
            let gone = ease(1.2, 2.4, t.at)
            b.both(lerp(V3(0.3, 1.5, -0.02), V3(0.16, 1.18, 0.48), gone), Elbow.wide, w)
            b.chest.y = mix(0.12, -0.26, gone)*w
        }
        return b
    }
    private static func plating(_ c: Cue) -> Body {
        let w = roped(c.t)
        if w < 0.001 {return hammering(c)}
        if w > 0.999 {return hauling(c)}
        return hammering(c).blended(hauling(c), w)
    }
    // A fist into the other palm on every beat, and a boot with it.
    private static func hammering(_ c: Cue) -> Body {
        var b = Body()
        let t = c.t, v = c.v
        let swing = sq(sin(pi*t.at))*min(1, v)
        b.sway = V3(-0.03*sin(pi*t.at), -0.05*t.pulse*v, 0)
        b.chest.y = -0.12
        b.head.y = -0.06*t.pulse*v
        b.reach(-1, V3(0, 1.07, 0.3), Elbow.low)
        b.reach(1, V3(0.02, 1.12 + 0.3*swing, 0.31 - 0.05*swing), Elbow.wide)
        return b
    }
    // Hand over hand on a rope at their right side, two pulls a bar.
    private static func hauling(_ c: Cue) -> Body {
        var b = Body()
        let pull = 0.5 - 0.5*cos(pi*c.t.at)
        b.sway = V3(0, -0.08, 0.04 - 0.09*pull)
        b.chest.y = mix(-0.2, 0.2, pull)
        b.head.y = mix(0.12, -0.08, pull)
        b.reach(1, lerp(V3(0.2, 1.16, 0.36), V3(0.21, 1.03, 0.12), pull), Elbow.low)
        b.reach(-1, lerp(V3(-0.11, 1.18, 0.4), V3(-0.11, 1.06, 0.24), pull), Elbow.low)
        return b
    }

    // MARK: With somebody

    // Both of them work out where the hands meet from the same place, so they
    // agree about it whatever else they're doing.
    private struct Hold {
        let at: V2          // where this one stands
        let f: V2           // towards the other one
        let r: V2
        let mid: V2         // and half way there
        init(_ m: Move, _ c: Cue, _ half: Float) {
            let p = DanceFloor.path(m, c.d, c.t, c.again)
            at = p.at
            f = dir(p.yaw)
            r = V2(f.y, -f.x)
            mid = at + f*half
        }
    }
    // Two hands each, `out` from the middle and `y` metres up.
    private static func join(_ b: inout Body, _ h: Hold, _ out: Float, _ y: Float) {
        b.both(V3(0.18, 1.06, 0.36), Elbow.low)
        b.take(1, v3(h.mid + h.r*out, y))
        b.take(-1, v3(h.mid - h.r*out, y))
    }

    private static func bowing(_ c: Cue) -> Body {
        var b = Body()
        let w = ease(0.1, 1.1, c.t.at)*ease(3.4, 2.3, c.t.at)
        b.sway.z = -0.06*w
        b.hips.y = -0.16*w
        b.chest.y = -0.4*w
        b.head.y = 0.12*w
        b.reach(1, V3(0, 1.08, 0.2), Elbow.low, w)
        b.reach(-1, V3(0.12, 1.02, -0.17), Elbow.back, w)
        return b
    }
    // Pas de bas, or what they can remember of it.
    private static func setting(_ c: Cue) -> Body {
        var b = Body()
        b.sway.y = -0.02*c.t.pulse
        b.hop = 0.04*sq(sin(pi*c.t.at))*c.v
        b.chest = V3(0, 0.04, -0.05*c.t.side)
        b.reach(c.d.arm, V3(0.14, 1.88 + 0.08*hey(c.t), 0.02), Elbow.wide)
        b.reach(-c.d.arm, At.hip, Elbow.wide)
        return b
    }
    private static func birling(_ c: Cue) -> Body {
        var b = Body()
        join(&b, Hold(.birl, c, 0.4), 0.2, 1.06*c.d.tall)
        // They lean out against each other.
        let quick = 0.5 + 0.5*cos(tau*2*c.t.at)
        b.sway.y = -0.03 - 0.02*quick*c.v
        b.chest.y = 0.09*c.v
        b.chest.z = -0.04
        b.head.y = -0.03
        return b
    }
    // Right hands and round, then left hands and back.
    private static func linking(_ c: Cue) -> Body {
        var b = Body()
        let t = c.t, k: Float = t.bar & 1 == 0 ? 1 : -1
        let w = ease(0.5, 1, t.at)*ease(3.5, 3, t.at)
        b.reach(k, V3(0.12, 1.14, 0.2), Elbow.low, w)
        b.take(k, v3(middle(c.d), 1.13*c.d.tall), w)
        // The elbow goes in front, since there's somebody else on that side.
        let other = ease(0.2, 1.1, t.at)*ease(3.8, 2.9, t.at)
        b.reach(-k, V3(0.17, 1.84, 0.1), V3(0.4, -0.2, 1), other*min(1, c.v))
        // Down on bent knees. The strides are too long for standing up.
        b.sway.y = -0.05 - 0.02*(0.5 + 0.5*cos(tau*0.75*t.at))*c.v
        b.chest.z = 0.09*k*w
        b.head.x = 0.7*k*w
        return b
    }
    // A proper hold. The one on the left leads.
    private static func holding(_ c: Cue) -> Body {
        var b = Body()
        let d = c.d, h = Hold(.hold, c, 0.27), s = c.t.step
        b.sway = V3(0.015*s, -0.01*c.t.pulse, 0)
        b.chest.z = -0.03*s
        b.reach(-d.side, V3(0.1, 1.2, 0.42), V3(1, -0.4, 0))
        b.reach(d.side, V3(0.42, 1.32, 0.26), Elbow.wide)
        if d.side < 0 {
            b.take(-1, v3(h.mid - h.r*0.5, 1.32))
            b.take(1, v3(h.at + h.f*0.48 + h.r*0.17, 1.17*d.mateHeight))
            b.head.x = -0.25
        } else {
            b.take(1, v3(h.mid + h.r*0.5, 1.32))
            b.take(-1, v3(h.mid + h.f*0.25 - h.r*0.2, 1.43*d.mateHeight))
            b.head.x = -0.35
        }
        // Closer, by the end.
        if d.role != .ballroom && c.t.bar > 87 {b.head.z = -0.12}
        return b
    }
    // An arm round whoever's next to them, swaying. The hall goes over from
    // one side to the other in a wave.
    private static func leaning(_ c: Cue) -> Body {
        var b = Body()
        let d = c.d, t = c.t
        let s = sin(tau*t.at/4 + patches[d.patch].centre.x*0.06)
        b.sway = V3(0.045*s, -0.01*t.pulse, 0)
        b.hips.z = -0.02*s
        b.chest.z = -0.06*s
        b.head = V3(0, 0.04 - 0.2*agreeing(t).nod, -0.06*s)
        let at = path(.hame, d, t, c.again).at
        let end: Float = d.shape == .pair ? 0.5 : 1.5
        var free: Float = 0
        // Over the shoulders of the one on the right, and round the waist of
        // the one on the left. Their backs are swaying too.
        if d.slot < end - 0.1 {
            b.reach(1, V3(0.5, 1.36, -0.12), Elbow.back)
            b.take(1, V3(at.x + 0.6 + 0.08*s, 1.36*d.tall, at.y - 0.15))
        } else {
            free = 1
        }
        if d.slot > 0.1 - end {
            b.reach(-1, V3(0.45, 1.06, -0.12), Elbow.back)
            b.take(-1, V3(at.x - 0.6 + 0.057*s, 1.06*d.tall, at.y - 0.14))
        } else {
            free = -1
        }
        guard free != 0 else {return b}
        b.reach(free, At.fist, Elbow.low)
        // Whoever's got a hand free has their phone up for the last bit. The
        // same arm's already up for "WAN" when it starts, so it's one reach.
        let cry = shouting(t)*min(1, c.v + 0.2)
        let torch: Float = t.part == .song && d.style & 1 == 0 ? window(t.beat, 354, 380, 2) : 0
        b.reach(free, lerp(At.high, V3(0.25, 1.86, 0.12), torch), Elbow.wide, max(cry, torch))
        if torch > 0.5 {b.show(.torch, free)}
        return b
    }
    // The same for six in a ring.
    private static func huddling(_ c: Cue) -> Body {
        var b = Body()
        let d = c.d, a = d.ring + 0.16*sin(tau*c.t.eight/16)
        let next = tau/Float(d.shape.count)
        b.sway.y = -0.025*c.t.pulse*c.v
        b.chest = V3(0, -0.1, -0.05*cos(tau*c.t.eight/16))
        b.head.y = -0.06*c.t.pulse
        // After the willow they come in with their arms out.
        let w: Float = c.t.bar == 64 ? ease(0.5, 2, c.t.at) : 1
        b.reach(1, V3(0.6, 1.36, 0.24), Elbow.back)
        b.take(1, v3(dir(a - next)*0.74, 1.38), w)
        b.reach(-1, V3(0.6, 1.1, 0.24), Elbow.back)
        b.take(-1, v3(dir(a + next)*0.74, 1.1), w)
        return b
    }
    private static func circling(_ c: Cue) -> Body {
        var b = Body()
        let at = path(.circle, c.d, c.t, c.again).at
        let a = yawOf(at), half = pi/Float(c.d.shape.count)
        let out = length(at)*cos(half)
        // Hands down going round, and up when they all go in.
        let u = c.t.eight
        let near: Float = u > 16 ? 0.5 - 0.5*cos(tau*u/8) : 0
        let y = 1.02 + 0.42*near
        b.reach(1, V3(0.4, 1.05, 0.15), Elbow.low)
        b.take(1, v3(dir(a - half)*out, y))
        b.reach(-1, V3(0.4, 1.05, 0.15), Elbow.low)
        b.take(-1, v3(dir(a + half)*out, y))
        b.sway.y = -0.03*c.t.pulse*c.v
        b.chest.y = -0.08*near
        b.head.y = 0.08*near
        return b
    }
    // Two halves of 956. Down at the numbers, then up at each other.
    private static func matching(_ c: Cue) -> Body {
        var b = standing(c, 0.2)
        let h = Hold(.tickets, c, 0.33)
        let know = ease(102.5, 104, c.t.beat)
        b.reach(1, V3(0.02, 1.28, 0.34), Elbow.low)
        b.take(1, v3(h.mid, 1.28*c.d.tall))
        b.show(.ticket)
        b.head.y = 0.02 - 0.32*(1 - know)
        b.reach(-1, V3(0.02, 1.25, 0.19), Elbow.low, know)
        return b
    }
    private static func shaking(_ c: Cue) -> Body {
        var b = standing(c, 0.2)
        let h = Hold(.shake, c, 0.42)
        b.reach(1, V3(0.1, 1.08, 0.36), Elbow.low)
        b.take(1, v3(h.mid, 1.07*c.d.tall + 0.04*sin(tau*c.t.at)))
        b.chest.x = -0.18
        b.head.x = 0.16
        return b
    }
    // Side to side holding hands, not looking up at the same time.
    private static func dithering(_ c: Cue) -> Body {
        var b = Body()
        let d = c.d
        // The one with no timing gets it conducted into them.
        let taught = d.role == .offbeat || d.role == .mends
        let down = taught ? 0.07*(0.5 - 0.5*cos(pi*c.t.at)) : 0.03*c.t.pulse
        join(&b, Hold(.together, c, 0.42), 0.17, 1.08*d.tall - down)
        b.sway.y = -0.025*c.t.pulse
        b.chest.z = 0.05*d.side*c.t.side
        b.head.y = -0.12 + 0.14*sin(tau*c.t.four/16 + d.side)
        return b
    }
    private static func jumping(_ c: Cue) -> Body {
        var b = Body()
        let bounce = sq(sin(pi*c.t.at))
        join(&b, Hold(.joy, c, 0.42), 0.2, 1.46*c.d.tall + 0.06*bounce)
        b.hop = 0.05*bounce*min(1, c.v)
        b.sway.y = -0.03*c.t.pulse
        b.head.y = 0.1
        return b
    }

    // MARK: Bar 88

    private static func kneeling(_ c: Cue) -> Body {
        var b = Body()
        b.sway.y = -0.41
        b.tipR = 1.35
        b.chest.y = 0.04 + 0.01*sin(tau*c.t.four/8)
        b.head.y = 0.24
        b.reach(1, V3(0.08, 1.3, 0.42), Elbow.low)
        b.reach(-1, V3(0.1, 0.97, 0.36), Elbow.low)
        b.show(.ring)
        return b
    }
    // "Aye." "Right."
    private static func answering(_ c: Cue) -> Body {
        var b = standing(c, 0)
        let down = ease(363.2, 364, c.t.beat)
        b.both(V3(0.045, 1.53, 0.15), Elbow.front)
        b.sway.y -= 0.01*(1 - cos(tau*2*c.t.at))*(1 - down)
        b.chest.y = 0.05
        b.head.y = -0.24 - 0.26*agreeing(c.t).nod
        b.reach(1, V3(0.1, 1.08, 0.34), Elbow.low, down)
        b.reach(-1, V3(0.02, 1.26, 0.19), Elbow.low, down)
        return b
    }
    private static func hugging(_ c: Cue) -> Body {
        var b = Body()
        let d = c.d, h = Hold(.hug, c, 0.185), s = sin(tau*c.t.at/4)
        // One round the waist and one round the neck.
        let y: Float = d.side < 0 ? 1.15 : 1.35, back = h.at + h.f*0.5
        b.both(V3(0.12, y, 0.44), Elbow.wide)
        b.take(1, v3(back + h.r*0.07, (y + 0.04)*d.mateHeight))
        b.take(-1, v3(back - h.r*0.07, (y - 0.04)*d.mateHeight))
        b.sway = V3(0.015*s*d.side, -0.01, 0)
        b.chest.y = -0.03
        // Both to their own right, so nobody bangs heads.
        b.chest.z = -0.05
        b.head = V3(-0.2, 0, -0.22)
        return b
    }

    // MARK: - Things that happen once

    // On top of whatever they're dancing. `x` is the beat of the song.
    private static func story(_ b: inout Body, _ c: Cue) {
        let d = c.d, x = c.t.beat, area = patches[d.patch]
        switch d.role {
        case .asks:
            // It's still in the pocket. It was in the pocket the last time.
            let pat = window(x, 58.5, 60.5, 0.8) + window(x, 130.5, 132.5, 0.8) + window(x, 340.5, 342, 0.8)
            b.reach(1, At.pocket, Elbow.back, pat)
            b.head.y -= 0.2*pat
            glance(&b, c.spot, d.mate, window(x, 62, 63.5, 0.6) + window(x, 343, 344, 0.6))
        case .half:
            read(&b, window(x, 26, 31, 1) + window(x, 55.5, 59, 0.8) + window(x, 65, 68, 0.8))
            missing(&b, c, window(x, 48, 50.5, 0.6))
        case .other:
            read(&b, window(x, 35, 39, 1) + window(x, 47.5, 51, 0.8) + window(x, 63, 66, 0.8))
            missing(&b, c, window(x, 56, 58.5, 0.6))
        case .nudges, .nudged:
            matchmaking(&b, c, area.local(patches[3].centre))
        case .waits, .folds:
            // "Come on." "I don't."
            let ask = window(x, 40, 43, 0.8) + window(x, 56, 59, 0.8)
            glance(&b, c.spot, d.mate, 0.9*ask)
            if d.role == .waits {
                b.reach(-d.side, V3(0.42, 1.06, 0.24), Elbow.low, ask)
            } else {
                b.head.x += 0.3*sin(tau*x)*(window(x, 42, 44, 0.5) + window(x, 58, 60, 0.5))
            }
        case .hides:
            // Not with them. Never met them.
            let line = c.t.bar & 3, on = (4...19).contains(c.t.bar) || (32...39).contains(c.t.bar)
            if on && (line == 0 || line == 3) {
                let w = window(c.t.at, 1.1, 3.1, 0.7)
                b.both(V3(0.05, 1.58, 0.15), Elbow.front, w)
                b.head.x = mix(b.head.x, 0.35*d.side, w)
                b.head.y -= 0.25*w
            }
        case .mends:
            glance(&b, c.spot, d.mate, 0.9*window(x, 98, 110, 1.5))
        default:
            break
        }
        // Everybody near enough sees it happen.
        if x > 348 && d.patch != 0 && length(d.home - patches[0].centre) < 6.5 {
            glance(&b, c.spot, area.local(patches[0].centre), 0.9*window(x, 351.5, 366, 1.5))
        }
    }
    // They keep looking at each other at the wrong time. At 73 it's the same
    // time, which is worse.
    private static func missing(_ b: inout Body, _ c: Cue, _ look: Float) {
        let d = c.d, x = c.t.beat
        glance(&b, c.spot, d.mate, look + window(x, 72.5, 73.8, 0.4))
        let away = window(x, 74.6, 77, 0.4)
        b.head.x = mix(b.head.x, 0.8*d.side, away)
        b.head.y += 0.14*away
        // Tickets up for the build, and there it is.
        if x > 81 && x < 111 {b.show(.ticket)}
        glance(&b, c.spot, d.mate, 0.95*window(x, 97, 99.3, 0.6))
    }
    private static func matchmaking(_ b: inout Body, _ c: Cue, _ them: V2) {
        let d = c.d, x = c.t.beat
        let watch = window(x, 36, 59, 2) + window(x, 66, 75, 1.5) + window(x, 97, 99, 0.6)
        glance(&b, c.spot, them, 0.85*watch)
        // An elbow in the ribs.
        if d.role == .nudges {
            let elbow = window(x, 47.5, 48, 0.5) + window(x, 55.5, 56, 0.5) + window(x, 72, 72.5, 0.5)
            b.reach(-d.side, V3(0.32, 1.16, 0.1), Elbow.high, elbow)
            b.chest.z += 0.08*d.side*elbow
        }
        let sag = window(x, 60, 63, 0.8)
        b.chest.y -= 0.2*sag
        b.head.y -= 0.28*sag
        // Both hands on the head, or one over the face.
        let no = window(x, 75.2, 78, 0.6)
        if d.role == .nudges {
            b.reach(1, At.face, Elbow.front, no)
            b.head.y -= 0.3*no
        } else {
            b.both(V3(0.1, 1.74, 0.02), Elbow.high, no)
        }
        // High five.
        let five = window(x, 126.7, 127, 0.5)
        if five > 0 {
            b.reach(-d.side, V3(0.35, 1.7, 0.15), Elbow.low, five)
            b.take(-d.side, v3(d.mid + V2(0, 0.1), 1.66*d.tall), five)
        }
    }
}

extension DanceFloor.Shape {
    fileprivate var count: Int {
        switch self {
        case .pair: return 2
        case .four, .line: return 4
        case .six: return 6
        }
    }
}
extension DanceFloor.Dancer {
    fileprivate var tall: Float {(height + mateHeight)*0.5}
}
