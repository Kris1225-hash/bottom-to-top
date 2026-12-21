import Foundation

private func key(in game: SafeHarbour) -> HarbourTokenPose {
    var result: HarbourTokenPose?
    game.visitTokens { if $0.isKey { result = $0 } }
    return result!
}

private struct TestRandom {
    var state: UInt64
    mutating func next() -> Float {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Float((state >> 40) & 0xFFFFFF) / 16_777_216
    }
}

private enum Player: String, CaseIterable {
    case centred, aiming, novice, expert, practiced, early, late, edge
}

@main enum PennyChecks {
    static func main() {
        let arguments = CommandLine.arguments
        if arguments.contains("--verify") {
            verify()
            return
        }
        let testPlayer = arguments.dropFirst().first.flatMap(Player.init)
        let trialCount = arguments.count > 2 ? Int(arguments[2]) ?? 1 : 1
        let drive: HarbourDrive = arguments.contains("hand") ? .hand : .motor
        let targetPhase = arguments.compactMap { argument in
            argument.hasPrefix("phase=") ? Float(argument.dropFirst(6)) : nil
        }.first ?? 0.40
        let aimBias = arguments.compactMap { argument in
            argument.hasPrefix("bias=") ? Float(argument.dropFirst(5)) : nil
        }.first ?? 0
        let players = testPlayer.map { [$0] } ?? Player.allCases
        for player in players {
            for trial in 0..<trialCount {
                _ = run(player, drive: drive, seed: 111 + UInt64(trial) * 65537, trace: arguments.contains("trace"),
                    targetPhase: targetPhase, aimBias: aimBias)
            }
        }
    }

    private static func run(_ player: Player, drive: HarbourDrive, seed: UInt64, trace: Bool,
                            targetPhase: Float, aimBias: Float) -> (score: Int, won: Bool) {
        let game = SafeHarbour(drive: drive)
        var rng = TestRandom(state: seed)
        var allTimes = [UInt64]()
        var releasePhase: Float
        switch player {
        case .early: releasePhase = 0.05
        case .late: releasePhase = 0.76
        default: releasePhase = targetPhase
        }
        var didReleaseThisLap = false
        var previousPhase: Float = 0
        var upperLeftAt = -1
        var reads = 0
        var hits = 0
        var cups = 0
        var sideHits = 0
        var firstCoinOut = -1
        var latest = key(in: game)
        let t0 = DispatchTime.now().uptimeNanoseconds
        for tick in 0..<(drive.cycleTicks * 85) {
            if game.phase < previousPhase { didReleaseThisLap = false }
            previousPhase = game.phase
            if !didReleaseThisLap && game.phase >= releasePhase && game.tagHoldTicks == 0 && game.coinsIn < 80 {
                switch player {
                case .expert, .aiming, .early, .late: game.aim(latest.centre.x + aimBias)
                case .practiced: game.aim(latest.centre.x + aimBias + (rng.next() - 0.5) * 0.019)
                case .centred: game.aim(0)
                case .novice: game.aim(latest.centre.x + (rng.next() - 0.5) * 0.14)
                case .edge: game.aim(game.coinsIn.isMultiple(of: 2) ? -0.289 : 0.289)
                }
                if game.drop() { didReleaseThisLap = true }
            }
            let tickStart = DispatchTime.now().uptimeNanoseconds
            game.tick()
            allTimes.append(DispatchTime.now().uptimeNanoseconds - tickStart)
            game.drainEvents { event in
                switch event {
                case .coinIn(_, let lit):
                    if lit { hits += 1 }
                    if trace {
                        print(String(format: "%2d t=%5d phase=%5.2f x=%+.3f key=%@ %+.3f %+.3f disks=%d",
                                     game.coinsIn, tick, previousPhase, game.aimX,
                                     String(describing: latest.place), latest.centre.x, latest.centre.z, game.diskCount))
                    }
                    switch player {
                    case .centred, .expert: releasePhase = targetPhase
                    case .practiced: releasePhase = targetPhase + (rng.next() - 0.5) * 0.08
                    case .aiming: releasePhase = 0.08 + rng.next() * 0.82
                    case .novice: releasePhase = 0.20 + rng.next() * 0.42
                    case .early: releasePhase = 0.05
                    case .late: releasePhase = 0.76
                    case .edge: releasePhase = 0.41
                    }
                case .tagUp: upperLeftAt = game.coinsIn; reads += 1
                case .keyInCup: cups += 1
                case .sideGuard: sideHits += 1
                case .coinOff(.lower): if firstCoinOut < 0 { firstCoinOut = game.coinsIn }
                default: break
                }
            }
            if game.won { break }
            if tick % 3 == 0 || !didReleaseThisLap { latest = key(in: game) }
        }
        let wall = DispatchTime.now().uptimeNanoseconds - t0
        let times = allTimes.sorted()
        let mean = Float(times.reduce(0, +)) / Float(times.count) / 1000
        let p99 = Float(times[(times.count - 1) * 99 / 100]) / 1000
        latest = key(in: game)
        print(String(format: "%@ %@ seed=%llu in=%d lit=%d first=%d tag=%d won=%d side=%d key=%@ x=%+.3f z=%+.3f avg=%.1fus p99=%.1fus max=%.1fus runtime=%.2fs",
                     player.rawValue, String(describing: drive), seed, game.coinsIn, hits, firstCoinOut, upperLeftAt, cups,
                     sideHits, String(describing: latest.place), latest.centre.x, latest.centre.z, mean, p99,
                     Float(times.last!) / 1000, Float(wall) / 1_000_000_000))
        precondition(reads <= 1 && cups <= 1)
        if game.won { precondition(reads == 1 && cups == 1 && key(in: game).place == .cup) }
        return (game.coinsIn, game.won)
    }

    private static func verify() {
        for drive in [HarbourDrive.motor, .hand] {
            let game = SafeHarbour(drive: drive)
            let initialKey = key(in: game)
            var litTicks = 0
            for _ in 0..<drive.cycleTicks {
                if game.lampLit { litTicks += 1 }
                game.tick()
            }
            precondition(litTicks == (drive == .motor ? 31 : 48))
            for _ in 0..<(drive.cycleTicks * 40) { game.tick() }
            precondition(game.phaseTick == 0)
            precondition(key(in: game).centre == initialKey.centre && game.coinsIn == 0 && !game.won)
            precondition(!game.mercyThump())
            var eventCount = 0
            game.drainEvents { _ in eventCount += 1 }
            precondition(eventCount == 0)

            game.aim(.infinity)
            precondition(game.aimX == 0)
            game.aim(2)
            precondition(game.aimX == HarbourCabinet.aimLimit)
            let settled = SafeHarbour(drive: drive)
            precondition(settled.drop())
            for _ in 0..<(drive.cycleTicks * 2) { settled.tick() }
            let afterOneCoin = key(in: settled)
            for _ in 0..<(drive.cycleTicks * 40) { settled.tick() }
            precondition(key(in: settled).centre == afterOneCoin.centre && !settled.won)
            if drive == .hand {
                while !game.lampLit { game.tick() }
                game.crankEngaged = false
                let parked = game.phaseTick
                for _ in 0..<300 { game.tick() }
                precondition(game.phaseTick == parked && game.lampLit)
                precondition(game.drop() && !game.drop())
                for _ in 0..<2 {
                    precondition(game.thump() && !game.thump())
                    for _ in 0..<30 { game.tick() }
                }
                precondition(game.thump())
                game.setDrive(.motor)
                for _ in 0..<30 { game.tick() }
                game.setDrive(.hand)
                precondition(!game.thump())
                var heard = 0
                game.drainEvents { if $0 == .heard { heard += 1 } }
                precondition(heard == 1)
            }
        }

        let left = SafeHarbour()
        let right = SafeHarbour()
        var available = 0
        var firstRead = 0
        var success = 0
        for coin in 1...80 {
            for game in [left, right] {
                while !game.lampLit { game.tick() }
                let x = coin.isMultiple(of: 2) ? Float(-0.289) : Float(0.289)
                game.aim(x)
                precondition(game.drop())
                for _ in 0..<HarbourDrive.motor.cycleTicks { game.tick() }
            }
            inspect(left)
            precondition(key(in: left).centre == key(in: right).centre)
            precondition(left.diskCount == right.diskCount)
            left.drainEvents { if $0 == .mercyAvailable { available += 1 } }
            right.drainEvents { _ in }
        }
        precondition(available == 1 && !left.won)
        left.setDrive(.hand)
        left.crankEngaged = false
        precondition(left.mercyThump() && !left.mercyThump() && !left.drop())
        for _ in 0..<360 {
            left.tick()
            inspect(left)
            left.drainEvents { event in
                switch event {
                case .tagUp:
                    precondition(left.tagHoldTicks == 60 && key(in: left).tagRevealed)
                    precondition(key(in: left).place == .lower)
                    firstRead += 1
                case .keyInCup(let assisted):
                    precondition(assisted && firstRead == 1 && left.coinsIn == 80)
                    success += 1
                default: break
                }
            }
            if left.won { break }
        }
        precondition(left.won && success == 1 && key(in: left).place == .cup)
        for drive in [HarbourDrive.motor, .hand] {
            let expert = run(.expert, drive: drive, seed: 111, trace: false,
                             targetPhase: drive == .motor ? 0.40 : 0.42, aimBias: 0)
            let novice = run(.novice, drive: drive, seed: 111, trace: false, targetPhase: 0.40, aimBias: 0)
            precondition(expert.won && (10...20).contains(expert.score))
            precondition(novice.won && (25...45).contains(novice.score))
        }
        print("fixed-clock, passive, input, side guards, replay, tag hold, skill and assisted win verified")
    }

    private static func inspect(_ game: SafeHarbour) {
        var ids = Set<Int>()
        var keys = 0
        game.visitTokens { pose in
            precondition(ids.insert(pose.id).inserted)
            precondition(abs(pose.centre.x) + pose.radius <= HarbourCabinet.guardX + 0.0001)
            precondition(pose.centre.z.isFinite && pose.centre.y.isFinite)
            precondition(pose.centre.y <= HarbourCabinet.chuteY + 0.001)
            if pose.isKey { keys += 1 }
        }
        precondition(keys == 1 && ids.count == game.diskCount)
    }

}
