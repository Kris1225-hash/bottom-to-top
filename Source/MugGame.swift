import Foundation

// One go at Comfort's three mugs: which shuffle it is, how far it's got and
// what's been picked. It knows nothing about hands or drawing. `MugMotion`
// works all of that out from one of these.
//
// Slots are 0, 1 and 2 from the player's left. Loans are 0 for the quick car,
// 1 for the brown estate and 2 for the hatch with an armchair on the roof.
struct MugGame: Codable, Equatable {
    static let quick = 0, brown = 1, armchair = 2

    var cursor: Int = 1
    var chosen: Int?                            // a slot
    private(set) var seed: Int                  // which of the twelve
    private(set) var time: Float = 0            // seconds, not counting the wait for a choice
    private(set) var clock: Float = 0           // always running, so she never freezes
    private(set) var look: Float = 0            // follows the cursor: 1 at slot 0, -1 at slot 2

    // Any number will do. The next one along is a different shuffle.
    init(seed: Int) {
        let n = MugGame.shuffles.count
        self.seed = (seed % n + n) % n
    }

    // MARK: Playing

    enum Phase: String {case show, shuffle, choose, reveal, done}
    var phase: Phase {
        if chosen != nil && time >= readyAt {return finished ? .done : .reveal}
        if ready {return .choose}
        return time < MugGame.dealt ? .show : .shuffle
    }
    var ready: Bool {chosen == nil && time >= readyAt}
    var finished: Bool {chosen != nil && time >= endAt}
    var loan: Int? {chosen.map(reward)}

    // What's under the mug that ends up in a slot. True from the start.
    func reward(_ slot: Int) -> Int {key(row(after: MugGame.count)[slot])}

    // Whether the customer can see one of the keys, for its label.
    func seen(_ loan: Int) -> Bool {
        if loan == MugGame.quick && time < MugGame.closed - 0.12 {return true}
        guard let mine = self.loan, time >= readyAt else {return false}
        return time - readyAt >= (loan == mine ? MugGame.first : MugGame.others) + 0.12
    }

    // -1 goes left and 1 goes right, and they wrap.
    mutating func move(_ direction: Int) {
        guard valid && chosen == nil && direction != 0 else {return}
        cursor = (cursor + (direction > 0 ? 1 : 2)) % 3
    }
    mutating func choose() {
        guard valid && ready else {return}
        chosen = cursor
    }

    // It stops at `ready` until somebody chooses, however long the step is.
    mutating func advance(_ dt: Float) {
        guard valid && dt > 0 else {return}     // which lets no nonsense in either
        let step = min(dt, 600)
        time = min(time + step, limit)
        clock = (clock + step).truncatingRemainder(dividingBy: MugGame.loop)
        let goal: Float = time >= readyAt ? Float(1 - cursor) : 0
        look += (goal - look)*(1 - exp(-step/0.14))
    }
    // Straight to the choice, or to the end if they've made it.
    mutating func skip() {
        guard valid else {return}
        time = limit
        look = Float(1 - cursor)
    }
    // Anywhere from 0 to `endAt`, or `readyAt` if nothing's been chosen.
    mutating func seek(_ seconds: Float) {
        guard valid && seconds.isFinite else {return}
        time = min(max(seconds, 0), limit)
    }

    // False for a save that's been damaged. Nothing here crashes on one.
    var valid: Bool {
        guard MugGame.shuffles.indices.contains(seed) && MugGame.slots.contains(cursor) else {return false}
        if let chosen {
            guard MugGame.slots.contains(chosen) else {return false}
        }
        return time >= 0 && time <= limit && clock >= 0 && clock < MugGame.loop && look >= -1 && look <= 1
    }

    // MARK: Timing

    static let slots = 0..<3
    static let closing: Float = 1.15            // the middle mug starts to go down on the key
    static let closed: Float = 1.5
    static let dealt: Float = 1.9               // the first two set off
    static let settle: Float = 0.34             // from the last mug stopping to `ready`
    // From here on it's seconds since they chose.
    static let first: Float = 0.36              // the one they picked starts to lift
    static let others: Float = 1.36             // and the other two, together
    static let lift: Float = 0.32               // how long a mug takes to go over
    static let reveal: Float = 2.6              // until they can go
    static let loop: Float = 48                 // of `clock`

    var readyAt: Float {shuffle.ready}
    var endAt: Float {shuffle.ready + MugGame.reveal}
    // Seconds since they chose, or nil.
    var since: Float? {chosen == nil || time < readyAt ? nil : time - readyAt}
    private var limit: Float {chosen == nil ? readyAt : endAt}

    // MARK: The shuffle

    // Two neighbours going round each other.
    struct Swap {
        let slot: Int           // this one and the next to its right, as the player sees them
        let front: Bool         // whether the left one goes round the customer's side
        let start, length: Float
        var end: Float {start + length}
    }
    // Which mug's in each slot. They're numbered by where they started, so the
    // quick key's always under mug 1.
    struct Row: Equatable {
        private var mugs = SIMD3<Int>(0, 1, 2)
        subscript(_ slot: Int) -> Int {mugs[min(max(slot, 0), 2)]}
        func slot(of mug: Int) -> Int {mugs.x == mug ? 0 : mugs.y == mug ? 1 : 2}
        mutating func swap(_ slot: Int) {
            let a = self[slot], b = self[slot + 1]
            mugs[min(max(slot, 0), 2)] = b
            mugs[min(max(slot + 1, 0), 2)] = a
        }
    }
    static let count = 7                        // swaps in a shuffle

    func swap(_ n: Int) -> Swap {shuffle.swaps[min(max(n, 0), MugGame.count - 1)]}
    func row(after swaps: Int) -> Row {
        var row = Row()
        for s in shuffle.swaps.prefix(max(swaps, 0)) {row.swap(s.slot)}
        return row
    }
    // The loan under a mug, which goes wherever the mug does.
    func key(_ mug: Int) -> Int {
        if mug == 1 {return MugGame.quick}
        return (mug == 0) == shuffle.brownLeft ? MugGame.brown : MugGame.armchair
    }

    private struct Shuffle {
        let swaps: [Swap]
        let brownLeft: Bool     // which side the brown one starts
        let ready: Float
        // `a` is slots 0 and 1, `b` is 1 and 2. In a capital it's the right one
        // that goes round the front.
        init(_ score: String, brownLeft: Bool) {
            // Slow enough to learn, quick in the middle, and slower to finish.
            let lengths: [Float] = [0.84, 0.76, 0.68, 0.62, 0.6, 0.62, 0.74]
            var all: [Swap] = [], start = MugGame.dealt
            for (length, letter) in zip(lengths, score) {
                let slot = letter == "a" || letter == "A" ? 0 : 1
                // The same two again and her hands are there already.
                if let last = all.last {start = last.end + (last.slot == slot ? 0.03 : 0.18)}
                all.append(Swap(slot: slot, front: letter.isLowercase, start: start, length: length))
            }
            swaps = all
            self.brownLeft = brownLeft
            ready = (all.last?.end ?? start) + MugGame.settle
        }
    }
    private var shuffle: Shuffle {
        MugGame.shuffles.indices.contains(seed) ? MugGame.shuffles[seed] : MugGame.shuffles[0]
    }
    // The quick one finishes in each slot four times, and each way of laying out
    // the three keys comes up twice.
    private static let shuffles: [Shuffle] = [
        Shuffle("abAbaBB", brownLeft: true),
        Shuffle("babABaa", brownLeft: false),
        Shuffle("bABBaab", brownLeft: true),
        Shuffle("AAbaBBa", brownLeft: false),
        Shuffle("aaBBaba", brownLeft: false),
        Shuffle("bbAbaaB", brownLeft: true),
        Shuffle("AbaBBab", brownLeft: true),
        Shuffle("baBAAba", brownLeft: false),
        Shuffle("aBaabbA", brownLeft: false),
        Shuffle("bAbaaaB", brownLeft: false),
        Shuffle("BBaabAb", brownLeft: true),
        Shuffle("aBAbbba", brownLeft: true)
    ]
    static var variety: Int {shuffles.count}
}
