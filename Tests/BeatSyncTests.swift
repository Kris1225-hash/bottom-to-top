import Foundation

extension Assemblies {
    static func beatSync() throws {
        func check(_ condition: Bool, _ name: String) throws {
            if !condition { throw GameError.message("BeatSync • " + name) }
        }

        let tempo = BeatSync.beatsPerSecond
        let dt: Float = 1 / 60
        let step = Double(dt) * tempo
        func wrapped(_ beat: Double) -> Double {
            let r = beat.truncatingRemainder(dividingBy: BeatSync.loopBeats)
            return r < 0 ? r + BeatSync.loopBeats : r
        }

        var dry = BeatSync()
        var position = -4.0
        var expected = position
        let stageTargets: [Double] = [0, 16, 32, 48, 64, 80, 88, 96, 128]
        var crossed: [Double] = []
        for tick in 0..<7_200 {
            let span: Float = tick % 5 == 0 ? 1 / 120 : dt
            expected += Double(span) * tempo
            let previous = position
            position = dry.advance(beat: position, dt: span, ticket: 1)
            crossed += stageTargets.filter { previous < $0 && $0 <= position }
            try check(abs(position - expected) < 1e-11, "CPU-only nominal clock")
        }
        try check(crossed == stageTargets, "no ordinary cue skipped or fired twice")
        let frozen = dry.advance(beat: position, dt: 0, ticket: 1)
        for _ in 0..<500 {
            try check(dry.advance(beat: position, dt: 0, ticket: 1) == frozen, "paused game clock moved")
        }
        dry.clearAudio()
        let unpaused = dry.advance(beat: position, dt: dt, ticket: 1)
        try check(abs(unpaused - frozen - step) < 1e-11, "resume is a normal simulation tick")

        var transitions = BeatSync()
        _ = transitions.advance(beat: 127.95, dt: 0, ticket: 10)
        transitions.observe(beat: 288, ticket: 11)
        transitions.observe(beat: 127.96, ticket: 10)
        let sought = transitions.advance(beat: 288, dt: dt, ticket: 11)
        try check(abs(sought - 288 - step) < 1e-11, "the 128 to 288 jump uses the matching new ticket")
        transitions.observe(beat: 120, ticket: 10)
        let following = transitions.advance(beat: sought, dt: dt, ticket: 11)
        try check(abs(following - sought - step) < 1e-11, "reject pre-seek audio")
        transitions.observe(beat: 288.45, ticket: 11)
        transitions.observe(beat: 288.20, ticket: 11)
        let guided = transitions.advance(beat: following, dt: dt, ticket: 11)
        try check(guided > following + step * 1.12 && guided <= following + step * 1.201,
                  "a fresher packet wins and correction slews")
        transitions.observe(beat: 0, ticket: 12)
        let retry = transitions.advance(beat: 0, dt: dt, ticket: 12)
        try check(abs(retry - step) < 1e-11, "replay can go back only with a new ticket")
        transitions.reset()
        try check(transitions.advance(beat: 312, dt: 0, ticket: 12) == 312, "reset honors a loaded stage mark")
        transitions.observe(beat: .nan, ticket: 12)
        transitions.observe(beat: .infinity, ticket: 12)
        transitions.observe(beat: 313, ticket: 12, offset: .nan)
        transitions.observe(beat: 104, ticket: 12)
        let clean = transitions.advance(beat: .nan, dt: dt, ticket: 12)
        try check(abs(clean - 312 - step) < 1e-11, "malformed input and same-ticket jumps cannot corrupt the clock")
        try check(transitions.advance(beat: 0, dt: .infinity, ticket: 12) == clean, "invalid tick does not advance")

        var sterile = BeatSync()
        let initial = sterile.advance(beat: 40, dt: 0, ticket: 2)
        sterile.observe(beat: 40.13, ticket: 2)
        let first = sterile.advance(beat: initial, dt: dt, ticket: 2)
        try check(first > initial + step, "observation actually corrects the CPU clock")
        var hold = first
        for tick in 1...180 {
            sterile.observe(beat: 40.13, ticket: 2) // same completed buffer during stalled audio
            let next = sterile.advance(beat: hold, dt: dt, ticket: 2)
            if tick > 18 {
                try check(abs(next - hold - step) < 1e-11, "stale mailbox falls back to nominal")
            }
            hold = next
        }
        sterile.clearAudio()
        for _ in 0..<300 {
            sterile.observe(beat: 40.13, ticket: 2)
            let next = sterile.advance(beat: hold, dt: dt, ticket: 2)
            try check(abs(next - hold - step) < 1e-11, "old paused sample is inert after source clear")
            hold = next
        }
        sterile.observe(beat: wrapped(hold + 0.07), ticket: 2)
        let back = sterile.advance(beat: hold, dt: dt, ticket: 2)
        try check(back > hold + step && back <= hold + step * 1.201, "audio relocks gently after return")

        // A lost wall-clock second under the render accumulator clamp.
        var hitch = BeatSync()
        var catchUp = hitch.advance(beat: 100, dt: 0, ticket: 22)
        let offsetBeat = 2.0
        for _ in 0..<12 {
            hitch.observe(beat: 100 + offsetBeat, ticket: 22)
            let next = hitch.advance(beat: catchUp, dt: dt, ticket: 22)
            try check(abs(next - catchUp - step) < 1e-11, "a repeated distant mailbox value cannot start a correction")
            catchUp = next
        }
        hitch.clearAudio()
        hitch.clearAudio()
        let physicalStart = catchUp + offsetBeat
        for tick in 0..<420 {
            hitch.observe(beat: physicalStart + Double(tick) * step, ticket: 22)
            let next = hitch.advance(beat: catchUp, dt: dt, ticket: 22)
            let distance = next - catchUp
            if tick < 2 { try check(abs(distance - step) < 1e-11, "unconfirmed hitch pulled the clock") }
            try check(distance > 0 && distance < step * 1.201, "hitch skipped a simulation interval")
            catchUp = next
        }
        try check(abs(catchUp - physicalStart - 420 * step) < 0.006, "credible audio recovers from a large hitch")

        // This matches ReelWriter: 800 offline samples rendered after each 60 Hz game tick.
        var reel = BeatSync(), band = Clyde(beat: 382.75, channels: 7)
        let sampleDT: Float = 1 / 48_000
        var written = 382.75
        var worstOffline = 0.0
        for i in 0..<300 {
            let before = written
            reel.observe(beat: band.beat, ticket: 3)
            written = reel.advance(beat: written, dt: dt, ticket: 3)
            try check(written >= before, "reel moved backwards")
            for _ in 0..<800 { _ = band.sample(sampleDT, 0, 0, 7) }
            let absolute = 382.75 + Double((i + 1) * 800) * Double(sampleDT) * tempo
            worstOffline = max(worstOffline, abs(written - absolute))
        }
        try check(written > 384 && worstOffline < 0.00005, "reel transport or loop seam error \(worstOffline)")

        func testLive(rate: Int, drift: Double, start: Double) throws -> (Double,Double,Double) {
            let frameDT: [Double] = [1/120, 1/30, 1/74, 1/95, 1/50, 1/144, 1/28, 1/60, 0.075]
            let blockSizes = [128, 256, 64, 512, 192]
            let gameDT = 1.0 / 60
            let sampleDT = 1 / Float(rate)
            let deviceRate = Double(rate) * (1 + drift)
            let audioRate = deviceRate * Double(sampleDT) * tempo
            var clock = BeatSync()
            var score = start
            var band = Clyde(beat: wrapped(start), channels: 7)
            var wall = 0.0, gameTime = 0.0, accumulator = 0.0
            var sampleFrames = 0, frameNumber = 0, block = 0
            var observedBeat: Double?, observedWall = 0.0
            var phaseMax = 0.0, minimumAdvance = Double.infinity, maximumAdvance = 0.0
            while wall < 13 {
                let renderStep = frameDT[frameNumber % frameDT.count]
                frameNumber += 1
                wall += renderStep
                accumulator += renderStep
                while true {
                    let blockSize = blockSizes[block % blockSizes.count]
                    let boundary = Double(sampleFrames + blockSize) / deviceRate
                    let deliveryLag = 0.0015 * Double(block % 4)
                    guard boundary + deliveryLag <= wall else { break }
                    for _ in 0..<blockSize { _ = band.sample(sampleDT, 0, 0, 7) }
                    sampleFrames += blockSize
                    block += 1
                    observedBeat = band.beat
                    observedWall = boundary
                }
                // Two mailbox gaps, one longer than the freshness interval.
                if let observedBeat, !(4.1...4.21).contains(wall), !(8.0...8.9).contains(wall) {
                    clock.observe(beat: observedBeat, ticket: 100, offset: wall - accumulator - observedWall)
                }
                while accumulator >= gameDT - 1e-12 {
                    let old = score
                    score = clock.advance(beat: score, dt: dt, ticket: 100)
                    accumulator -= gameDT
                    gameTime += gameDT
                    let phaseError = abs(score - start - gameTime * audioRate)
                    if gameTime > 1.5 { phaseMax = max(phaseMax, phaseError) }
                    minimumAdvance = min(minimumAdvance, score - old)
                    maximumAdvance = max(maximumAdvance, score - old)
                }
            }
            try check(score > 384, "\(rate) Hz did not cross the musical repeat")
            try check(phaseMax < 0.025 && minimumAdvance > step * 0.79 && maximumAdvance < step * 1.21,
                      "\(rate) Hz jitter error \(phaseMax), tick range \(minimumAdvance)–\(maximumAdvance)")
            return (phaseMax, minimumAdvance, maximumAdvance)
        }
        for (rate, drift) in [(44_100, 0.0017), (48_000, -0.0013), (96_000, 0.0021)] {
            let result = try testLive(rate: rate, drift: drift, start: 377.9)
            print(String(format: "BeatSync • %d Hz • max phase error %.5f beat • tick range %.6f–%.6f",
                         rate, result.0, result.1, result.2))
        }

        // Start with a real latency mismatch. A single correction should not
        // warp past a scoring cue; a continued valid signal must pull it in.
        var lock = BeatSync()
        var t = 126.9
        var recoveryWorstTick = 0.0
        for i in 0..<240 {
            let physical = 127.26 + Double(i) * step
            lock.observe(beat: wrapped(physical), ticket: 4)
            let n = lock.advance(beat: t, dt: dt, ticket: 4)
            recoveryWorstTick = max(recoveryWorstTick, n - t)
            t = n
        }
        try check(abs(t - (127.26 + 240 * step)) < 0.005 && recoveryWorstTick < step * 1.201,
                  "relink never jumps across the first ending")
        print(String(format: "PASS • BeatSync • CPU, pause/mute, load/replay, seek, live jitter, repeat, and reel (%.8f beat)",
                     worstOffline))
    }
}
