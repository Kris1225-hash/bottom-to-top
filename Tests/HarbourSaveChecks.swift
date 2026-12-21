import Foundation

private func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { fatalError(message) }
}

private func key(_ game: SafeHarbour) -> HarbourTokenPose {
    var found: HarbourTokenPose?
    game.visitTokens { if $0.isKey { found = $0 } }
    return found!
}

private func events(_ game: SafeHarbour) -> [HarbourEvent] {
    var found: [HarbourEvent] = []
    game.drainEvents { found.append($0) }
    return found
}

private func makeBinaryEncoder() -> PropertyListEncoder {
    let encoder = PropertyListEncoder()
    encoder.outputFormat = .binary
    return encoder
}

private func restore(_ saved: HarbourSave) throws -> SafeHarbour {
    let json = try JSONEncoder().encode(saved)
    let fromJSON = try JSONDecoder().decode(HarbourSave.self, from: json)
    let plist = try makeBinaryEncoder().encode(saved)
    let fromPlist = try PropertyListDecoder().decode(HarbourSave.self, from: plist)
    require(fromJSON == saved && fromPlist == saved && saved.valid, "save values changed in a round trip")
    let game = try SafeHarbour(restoring: fromPlist)
    require(game.snapshot() == saved, "restore changed a field")
    require(events(game).isEmpty, "restore replayed an old event")
    return game
}

private final class Replay {
    let live: SafeHarbour
    private(set) var forks: [String: SafeHarbour] = [:]
    private(set) var captured: [String: HarbourSave] = [:]
    private var recorded: [HarbourEvent] = []

    init(drive: HarbourDrive) {
        live = SafeHarbour(drive: drive)
    }

    func capture(_ label: String) throws {
        guard forks[label] == nil else { return }
        let saved = live.snapshot()
        captured[label] = saved
        forks[label] = try restore(saved)
    }

    func captureWithDrainedHistory(_ label: String) throws {
        try capture(label)
        _ = events(live)
    }

    func setCrank(_ moving: Bool) {
        live.crankEngaged = moving
        for game in forks.values { game.crankEngaged = moving }
    }

    @discardableResult
    func release(at x: Float) -> Bool {
        live.aim(x)
        let accepted = live.drop()
        for (name, game) in forks {
            game.aim(x)
            require(game.drop() == accepted, "drop gate diverged after \(name)")
        }
        return accepted
    }

    func tick(checkValidity: Bool = false) {
        live.tick()
        let next = live.snapshot()
        if checkValidity {
            require(next.valid, "invalid live board at coin \(live.coinsIn), phase \(live.phaseTick), key \(key(live).place)")
        }
        recorded = events(live)
        for (name, game) in forks {
            game.tick()
            require(game.snapshot() == next, "physics diverged after \(name)")
            require(events(game) == recorded, "new events diverged after \(name)")
        }
    }
}

private func testParkedInput() throws {
    let replay = Replay(drive: .hand)
    while !replay.live.lampLit { replay.tick() }
    let parkedPhase = replay.live.phaseTick
    replay.setCrank(false)
    require(replay.live.thump(), "hand thump should be accepted")
    require(replay.release(at: 0.033), "parked drop should be accepted")
    try replay.captureWithDrainedHistory("parked input")
    let frozen = replay.captured["parked input"]!
    for _ in 0..<14 { replay.tick(checkValidity: true) }
    require(!replay.release(at: 0.012), "reload should still be pending")
    replay.tick()
    require(replay.release(at: 0.002), "reload should have elapsed")
    require(replay.live.phaseTick == parkedPhase, "parked hand crank moved")
    replay.setCrank(true)
    for _ in 0..<400 { replay.tick(checkValidity: true) }
    require(replay.live.phaseTick != parkedPhase, "resumed hand crank failed to move")
    require(frozen != replay.live.snapshot(), "snapshot is sharing mutable live state")
    let restored = try restore(frozen)
    require(restored.phaseTick == parkedPhase, "frozen snapshot changed")
}

private func testNaturalHandWin() throws -> HarbourSave {
    let replay = Replay(drive: .hand)
    let needed: Set = ["upper lip", "just before hold", "hold start", "mid hold", "lower lip", "cup"]
    var lastPhase = replay.live.phase
    var droppedThisLap = false
    for _ in 0..<(30 * HarbourDrive.hand.cycleTicks) {
        let game = replay.live
        let piece = key(game)
        if game.phase < lastPhase { droppedThisLap = false }
        lastPhase = game.phase
        if !droppedThisLap && game.phase >= 0.42 && game.tagHoldTicks == 0 {
            droppedThisLap = replay.release(at: piece.centre.x)
        }
        replay.tick(checkValidity: true)
        let next = key(game)
        if next.place == .transfer {
            try replay.capture("upper lip")
            if next.centre.y < HarbourCabinet.lowerY + 0.025 {
                try replay.capture("just before hold")
            }
        }
        if game.tagHoldTicks == 60 { try replay.capture("hold start") }
        if game.tagHoldTicks == 23 { try replay.capture("mid hold") }
        if next.place == .trench { try replay.capture("lower lip") }
        if next.place == .cup {
            try replay.capture("cup")
            break
        }
    }
    require(Set(replay.forks.keys) == needed, "missing a natural win save checkpoint: \(replay.forks.keys)")
    require(replay.live.won && !replay.live.assisted, "restored campaign never won")
    for _ in 0..<400 { replay.tick(checkValidity: true) }
    require(!replay.release(at: 0), "won machine accepted a coin")
    return replay.captured["upper lip"]!
}

private func testMercy() throws {
    let replay = Replay(drive: .motor)
    for index in 0..<80 {
        while !replay.live.lampLit { replay.tick() }
        require(replay.release(at: index.isMultiple(of: 2) ? -0.289 : 0.289), "mercy setup rejected a coin")
        for _ in 0..<HarbourDrive.motor.cycleTicks { replay.tick() }
    }
    require(replay.live.mercyThump(), "mercy setup already won")
    try replay.capture("before assist tilt")
    for _ in 0..<360 {
        replay.tick(checkValidity: true)
        if key(replay.live).place == .transfer { try replay.capture("assist transfer") }
        if replay.live.won { break }
    }
    require(replay.live.won && replay.live.assisted && replay.forks.count == 2, "assisted save did not win")
}

private func invalidPayloads() throws {
    let source = try JSONEncoder().encode(SafeHarbour().snapshot())
    let initial = try JSONSerialization.jsonObject(with: source) as! [String: Any]
    let decoder = JSONDecoder()
    decoder.nonConformingFloatDecodingStrategy = .convertFromString(
        positiveInfinity: "infinity", negativeInfinity: "-infinity", nan: "nan"
    )

    func reject(_ name: String, error: HarbourSaveError, _ mutate: (inout [String: Any]) -> Void) throws {
        var invalid = initial
        mutate(&invalid)
        let data = try JSONSerialization.data(withJSONObject: invalid)
        do {
            _ = try decoder.decode(HarbourSave.self, from: data)
            fatalError("accepted \(name)")
        } catch let actual as HarbourSaveError {
            require(error == actual, "wrong error for \(name): \(actual)")
        }
    }

    func rejectState(_ field: String, _ value: Any, error: HarbourSaveError = .invalidControls) throws {
        try reject(field, error: error) {
            var state = $0["state"] as! [String: Any]
            state[field] = value
            $0["state"] = state
        }
    }

    func rejectPiece(_ field: Int, _ value: Any) throws {
        try reject("piece field \(field)", error: .invalidPiece) {
            var upper = $0["upper"] as! [[Any]]
            upper[0][field] = value
            $0["upper"] = upper
        }
    }

    try rejectState("version", 9, error: .unsupportedVersion)
    try rejectState("coinsIn", Int.max)
    try rejectState("nextID", Int.max)
    try rejectState("frontThumps", Int.max)
    try rejectState("phaseTick", 156)
    try rejectState("aimX", "nan")
    try rejectPiece(1, 0.4)
    try rejectPiece(2, -0.7)
    try rejectPiece(3, "infinity")
    try rejectPiece(4, 80)
    try rejectPiece(5, "nan")
    try reject("duplicate id across decks", error: .duplicateID) {
        var lower = $0["lower"] as! [[Any]]
        lower[0][0] = ($0["upper"] as! [[Any]])[0][0]
        $0["lower"] = lower
    }
    try reject("overfull bed", error: .tooManyPieces) {
        $0["upper"] = Array(repeating: ($0["upper"] as! [[Any]])[0], count: 2049)
    }
    try reject("missing key", error: .invalidKey) {
        $0["upper"] = ($0["upper"] as! [[Any]]).filter { ($0[0] as! Int) != 0 }
    }
    try reject("won with key on upper deck", error: .invalidKey) {
        var state = $0["state"] as! [String: Any]
        state["won"] = true
        $0["state"] = state
    }
}

private func benchmark(_ saved: HarbourSave) throws {
    let iterations: UInt64 = 200
    let source = try SafeHarbour(restoring: saved)
    let plistEncoder = makeBinaryEncoder()
    let plistDecoder = PropertyListDecoder()
    let jsonEncoder = JSONEncoder()
    let jsonDecoder = JSONDecoder()
    let binary = try plistEncoder.encode(saved)
    let json = try jsonEncoder.encode(saved)

    func time(_ name: String, _ operation: () throws -> Int) throws {
        var checksum = 0
        let start = DispatchTime.now().uptimeNanoseconds
        for _ in 0..<iterations { checksum += try operation() }
        let elapsed = Double(DispatchTime.now().uptimeNanoseconds - start) / Double(iterations * 1000)
        print(String(format: "%@: %.1f µs mean (check %d)", name, elapsed, checksum))
    }

    print("upper lip save (\(source.diskCount) pieces): JSON \(json.count) B, binary plist \(binary.count) B")
    var snapshots: [HarbourSave] = []
    snapshots.reserveCapacity(Int(iterations))
    try time("snapshot") {
        snapshots.append(source.snapshot())
        return snapshots.count
    }
    require(snapshots.last == saved, "benchmark snapshot changed")
    try time("JSON encode") { try jsonEncoder.encode(saved).count }
    var decoded: HarbourSave?
    try time("JSON decode") {
        decoded = try jsonDecoder.decode(HarbourSave.self, from: json)
        return 1
    }
    require(decoded == saved, "benchmark JSON changed")
    try time("binary plist encode") { try plistEncoder.encode(saved).count }
    try time("binary plist decode") {
        decoded = try plistDecoder.decode(HarbourSave.self, from: binary)
        return 1
    }
    require(decoded == saved, "benchmark plist changed")
    try time("restore") { try SafeHarbour(restoring: saved).diskCount }
}

@main enum SaveChecks {
    static func main() throws {
        try testParkedInput()
        let saved = try testNaturalHandWin()
        try testMercy()
        try invalidPayloads()
        print("verified parked crank, pending input/reload, both lips, before and during tag hold, cup, mercy and malformed payloads")
        try benchmark(saved)
    }
}
