import Foundation
import simd

extension Jobs {
    /// Uses the real cabinet and interactions. Positions are staged between objectives.
    static func changeTests(_ c: Catalog, _ fixture: (Int) -> Game, _ check: (Bool, String) -> Void) throws {
        typealias P = PennyBank
        let tick = SafeHarbour.stepSeconds
        let spare = URL(fileURLWithPath: "Build/ChangeQA-" + UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: spare) }

        func visit(_ g: Game, _ id: String) {
            g.state.pos = c.site(id).p
            g.state.velocity = .zero
            g.action()
        }
        func start(_ diary: PennyDiary? = nil, reply: Int = 0) -> Game {
            let g = fixture(P.job)
            g.state.pennyBook = diary
            g.state.pos = P.meet
            g.action()
            check(g.mode == .brief(P.job) && g.conversation?.replies.count == 2, "small change opens the two-reply brief")
            if reply != 0 { g.replyBy(reply) }
            g.action()
            return g
        }
        func machine(_ g: Game, hand: Bool) {
            visit(g, hand ? P.crank : P.main)
            visit(g, P.push)
        }
        func roundTrip(_ g: Game, _ name: String) throws -> Archive {
            let bank = SaveBank(spare.appendingPathComponent(name, isDirectory: true))
            try bank.save(g.state, g.checkpoint)
            return try bank.load()
        }
        func invalid(_ r: Run, checkpoint: Run?, _ name: String) throws {
            let bank = SaveBank(spare.appendingPathComponent(name, isDirectory: true))
            try bank.save(r, checkpoint)
            check((try? bank.load()) == nil, "road book rejects \(name)")
        }
        func frames(_ g: Game, _ count: Int) {
            for _ in 0..<count {
                g.advanceBankRoom(tick, Control())
                g.advanceSmallChange(tick)
                g.tickAir(tick, Control())
            }
        }
        func hasLine(_ game: Game, _ words: String) -> Bool {
            game.state.story?.tape.contains(where: { cut in
                cut.lines.contains { $0.words.localizedCaseInsensitiveContains(words) }
            }) == true
        }
        func key(_ g: Game) -> HarbourTokenPose? {
            var pose: HarbourTokenPose?
            g.change.bank.visitTokens { if $0.isKey { pose = $0 } }
            return pose
        }

        let g = start(reply: 1)
        let initialTime = g.state.job?.time
        check(g.state.job?.reply == 1 && g.state.penny?.stage == .doors &&
              g.change.shut(0) && g.change.shut(1) && g.change.shut(2),
              "reply selection survives acceptance and all three doors start shut")
        g.state.pos = P.point(3.15, 0.71)
        g.action()
        check(g.state.penny?.stage == .doors, "inside face cannot operate the outside side-door entry")
        visit(g, P.crank)
        check(g.change.bank.drive == .hand && !g.change.bank.crankEngaged && g.change.shut(1) &&
              g.state.penny?.bangs == 1 && g.state.penny?.stage == .cabinet,
              "side entry opens in hand mode and reply b adds the coat bang")
        frames(g, 40)
        check(!g.change.shut(1) && g.change.shut(0) && g.change.shut(2) && g.state.job?.time == initialTime,
              "side door clears while the pre-alarm clock stands still")
        visit(g, P.push)
        check(g.state.atBank && g.change.viewing && g.change.bank.crankEngaged, "cabinet action engages the hand crank")
        let aim = g.change.bank.aimX
        g.step(tick, Control(steer: 1))
        check(g.state.pos == P.play && g.change.bank.aimX < aim, "steering aims the chute without moving Jo")
        g.turnHandle()
        let parkedPhase = g.change.bank.phaseTick
        frames(g, 30)
        check(!g.change.bank.crankEngaged && g.change.bank.phaseTick == parkedPhase, "hand control parks the real stroke")
        g.action()
        let flying = g.change.bank.snapshot()
        g.action()
        check(g.change.bank.coinsIn == 1 && g.change.event == 1 && flying == g.change.bank.snapshot(),
              "drop records one coin and reload rejects an immediate second action")
        let midFlight = try roundTrip(g, "flying")
        let continued = fixture(P.job)
        continued.restore(midFlight)
        check(continued.state.atBank && continued.change.bank.snapshot() == flying && continued.state.penny?.board == flying,
              "disk archive restores hand position, pending reload and flying coin")
        frames(g, 17); frames(continued, 17)
        check(g.change.bank.snapshot() == continued.change.bank.snapshot() &&
              g.state.penny?.missed == continued.state.penny?.missed,
              "resumed board and drop timing match the unbroken run")
        g.toggleVehicle()
        let steppedBack = g.change.bank.snapshot()
        check(!g.state.atBank && !g.change.viewing && !g.change.bank.crankEngaged, "step-back disengages the hand crank")
        let stood = try roundTrip(g, "step-back")
        g.restore(stood)
        check(g.change.bank.snapshot() == steppedBack && !g.state.atBank, "manual save preserves stepped-back state")
        g.action()
        check(g.state.atBank && g.change.bank.crankEngaged && g.change.bank.coinsIn == 1,
              "re-entry preserves the pile and the counter")
        g.rapGlass()
        g.rapGlass()
        check(g.state.penny?.bangs == 2 && g.change.bank.handThumps == 1 && g.change.event == 6,
              "hand thump adds one clack and its cooldown rejects the next press")
        frames(g, 30)
        g.rapGlass()
        check(g.state.penny?.bangs == 3 && hasLine(g, "phone voice"), "third total bang records the neighbour cue")

        var bad = g.state
        bad.job?.change?.board = nil
        try invalid(bad, checkpoint: g.checkpoint, "missing live cabinet board")
        bad = g.state
        bad.job?.change?.board = SafeHarbour().snapshot()
        try invalid(bad, checkpoint: g.checkpoint, "wrong cabinet drive")
        bad = g.state
        bad.job?.change?.page = 1
        try invalid(bad, checkpoint: g.checkpoint, "ledger page at the cabinet")
        bad = g.state
        bad.job?.change?.bangs = 4
        try invalid(bad, checkpoint: g.checkpoint, "four neighbour alarms")
        bad = g.state
        bad.job?.time = 250
        try invalid(bad, checkpoint: g.checkpoint, "expanded getaway clock")
        try invalid(g.state, checkpoint: nil, "cabinet without its meeting checkpoint")
        bad = g.state
        bad.job?.stage = OpeStage.ending.rawValue
        try invalid(bad, checkpoint: g.checkpoint, "contradictory small change stages")

        // Win the actual played cabinet. Aim at the prize and release near the light peak.
        var usedLap = false
        var lastPhase: Float = 1
        var checkedTagHold = false
        for _ in 0..<(HarbourDrive.hand.cycleTicks * 60) where !g.change.bank.won {
            let phase = g.change.bank.phase
            if phase < lastPhase { usedLap = false }
            lastPhase = phase
            if !usedLap && phase >= 0.42 && g.change.bank.tagHoldTicks == 0,
               let pose = key(g) {
                g.change.bank.aim(pose.centre.x)
                let previous = g.change.bank.coinsIn
                g.action()
                usedLap = g.change.bank.coinsIn > previous
            }
            frames(g, 1)
            if !checkedTagHold && g.change.bank.tagHoldTicks > 0 {
                let holding = try roundTrip(g, "tag hold")
                continued.restore(holding)
                check(continued.change.bank.snapshot() == g.change.bank.snapshot() &&
                      continued.state.atBank && continued.state.penny?.tagSeen == true &&
                      key(continued)?.tagRevealed == true,
                      "road book restores the face-up tag during the read hold")
                checkedTagHold = true
            }
        }
        check(checkedTagHold, "natural play reaches a saveable tag hold")
        check(g.change.bank.won && g.state.penny?.stage == .telephone && g.state.penny?.tagSeen == true &&
              key(g)?.place == .cup && g.change.event == 5 && hasLine(g, "says ‘Mum’"),
              "the natural prize fall reveals the tag and advances to the telephone")
        guard let won = g.state.penny?.board, won.paidOut else { return }
        let coins = g.change.bank.coinsIn
        let phoneLook = try roundTrip(g, "telephone look")
        continued.restore(phoneLook)
        continued.action()
        check(!continued.state.atBank && continued.state.penny?.stage == .telephone &&
              continued.change.bank.coinsIn == coins, "advance at the won cabinet dismisses its view without another drop")
        visit(g, P.call)
        check(g.state.penny?.stage == .telephone && !g.state.atBank,
              "the first advance exits the won cabinet view before using the receiver")
        visit(g, P.call)
        check(g.state.penny?.stage == .safe && g.state.job?.time == initialTime, "receiver advances on foot without starting the clock")
        visit(g, P.vault)
        visit(g, P.vault)
        check(g.state.penny?.stage == .ledger && g.state.penny?.page == 0 && g.state.atBank,
              "first run opens the ledger from its first page")
        g.action()
        let page = try roundTrip(g, "middle ledger")
        continued.restore(page)
        check(continued.state.penny?.page == 1 && continued.state.atBank &&
              continued.change.bank.coinsIn == coins, "manual save preserves the middle ledger page")
        g.toggleVehicle()
        check(g.state.penny?.stage == .ledger && g.state.penny?.page == nil && !g.state.atBank,
              "back from the ledger preserves its stage")
        g.action(); g.action(); g.action(); g.action()
        check(g.state.penny?.stage == .keys && !g.state.atBank && g.state.job?.time == initialTime,
              "reopening the ledger and advancing all pages reaches keys with the clock untouched")
        visit(g, P.key)
        check(g.state.penny?.stage == .escape && !g.change.shut(2) &&
              g.state.parked.filter { $0.id == P.van || $0.id == P.car }.count == 2,
              "taking keys opens the rear latch and creates both yard vehicles")
        if let van = g.state.parked.first(where: { $0.id == P.van }) {
            var duplicate = g.state
            duplicate.parked.append(van)
            try invalid(duplicate, checkpoint: g.checkpoint, "duplicate yard vehicle")
        }
        g.advanceSmallChange(tick)
        check((g.state.job?.time ?? .infinity) < (initialTime ?? 0), "getaway timer starts after taking the keys")
        visit(g, P.exit)
        check(g.state.penny?.stage == .yard, "yard-door action advances once")
        guard let yard = c.shillingYard else { return }
        g.state.pos = yard.kestrel
        g.toggleVehicle()
        check(g.state.car?.id == P.car && g.state.penny?.stage == .driving,
              "first attempt may take Win's Kestrel")
        g.advanceSmallChange(0.53)
        g.advanceSmallChange(tick)
        check(g.state.penny?.called == true && g.state.law.level == 2,
              "three bangs issue the early two-unit patrol for the hand route")
        g.state.job?.time = 0.001
        g.advanceSmallChange(tick)
        check(g.mode == .failed("Number six remembered the police station"), "getaway clock expiry fails the active attempt")
        let checkpoint = g.checkpoint?.pos
        g.action()
        check(g.mode == .street && g.state.pos == checkpoint && g.state.job?.reply == 1 &&
              g.state.penny?.stage == .doors && g.state.job?.time == initialTime &&
              g.state.law.level == 0 && g.change.bank.coinsIn == 0 &&
              !g.state.parked.contains { $0.id == P.van || $0.id == P.car },
              "retry restores the meeting, route reply, timer and clean cabinet")

        func replay(_ prior: PennyDiary) throws -> Game {
            let replay = start(prior)
            machine(replay, hand: true)
            replay.change.bank = try SafeHarbour(restoring: won)
            replay.state.job?.change?.board = won
            replay.stepBackFromBank()
            replay.bankStage(.telephone)
            visit(replay, P.call)
            return replay
        }
        var prior = PennyDiary()
        prior.paid = 1
        prior.last = coins + 1
        prior.best = coins + 1
        let again = try replay(prior)
        check(hasLine(again, "that’s better"), "replay phone compares the previous counter")
        visit(again, P.vault)
        check(again.state.penny?.stage == .keys && again.state.penny?.page == nil &&
              again.state.penny?.mainsOff == true, "replay strongroom skips the first-run ledger")
        visit(again, P.key)
        visit(again, P.exit)
        check(again.state.penny?.goals == [P.second], "money-first replay offers only Win")
        again.state.pos = yard.van
        again.toggleVehicle()
        check(again.state.car == nil && again.state.penny?.stage == .yard, "replay blocks entering the previously completed van")
        again.state.pos = yard.kestrel
        again.toggleVehicle()
        check(again.state.car?.id == P.car && again.state.penny?.money == false, "replay accepts the complementary Kestrel")
        again.advanceSmallChange(8.0)
        again.advanceSmallChange(tick)
        check(again.state.penny?.called == false && again.state.law.level == 0, "quiet hand departure keeps its longer delay")
        again.advanceSmallChange(4.26)
        again.advanceSmallChange(tick)
        check(again.state.penny?.called == true && again.state.law.level == 1, "quiet hand departure issues one unit")

        guard let lane = c.keastLane, var car = again.state.car else { return }
        car.p = lane.bay
        car.yaw = lane.bayYaw
        again.state.pos = lane.bay
        again.state.yaw = lane.bayYaw
        again.state.speed = 0
        again.state.car = car
        again.toggleVehicle()
        check(again.state.car?.id == P.car, "hot lay-by prevents getting out")
        again.state.law = Law()
        again.toggleVehicle()
        again.advanceSmallChange(tick)
        check(again.state.car == nil && again.state.penny?.stage == .delivery,
              "clear lay-by exit reaches the pedestrian delivery")
        visit(again, P.gate)
        check(again.state.penny?.stage == .ending && again.state.atBank, "blue gate starts the ending")
        again.action()
        check(again.mode == .street && again.state.penny?.stage == .ending, "immediate advance cannot skip the ending protection")
        again.advanceSmallChange(2.6)
        again.action()
        check(again.mode == .street && again.state.penny?.stage == .ending,
              "an advance during the crossing cannot skip to the receipt")
        frames(again,Int((KeastCrossing.finishAt(false)+1)/tick))
        if again.mode == .street {again.action()}
        check(again.mode == .summary(P.job, contracts[P.job].payment) &&
              again.state.pennyBook?.paid == 3 && again.state.pennyBook?.choice == "drill" &&
              again.state.pennyBook?.last == coins && again.state.pennyBook?.best == coins &&
              !again.state.parked.contains { $0.id == P.van || $0.id == P.car },
              "complementary ending closes both accounts and saves the best counter")
        again.action()
        let completed = try roundTrip(again, "closed account")
        check(completed.run.pennyBook?.choice == "drill" && completed.run.job == nil, "closed account survives a road book round trip")

        let motor = start()
        visit(motor, P.main)
        check(motor.change.current && motor.change.bank.drive == .motor && motor.change.shut(0),
              "front switch powers the motor while its shutter opens")
        frames(motor, 80)
        check(!motor.change.shut(0) && motor.change.shut(1), "motor entry clears only the front shutter")
        visit(motor, P.push)
        frames(motor, 900)
        check(motor.state.penny?.seen.contains("push/idle") == true &&
              motor.state.job?.time == initialTime && motor.change.bank.coinsIn == 0,
              "cabinet idle aside does not spend time or coins")
        motor.change.bank.aim(-0.289)
        motor.action()
        motor.toggleVehicle()
        let motorPhase = motor.change.bank.phaseTick
        frames(motor, 24)
        check(!motor.state.atBank && motor.change.bank.phaseTick != motorPhase &&
              motor.change.bank.coinsIn == 1, "motor stroke continues while Jo is stepped back")
        motor.action()
        for _ in 0..<(HarbourDrive.motor.cycleTicks * 83) where motor.change.bank.coinsIn < 80 && !motor.change.bank.won {
            if motor.change.bank.lampLit {
                motor.change.bank.aim(motor.change.bank.coinsIn.isMultiple(of: 2) ? -0.289 : 0.289)
                motor.action()
            }
            frames(motor, 1)
        }
        frames(motor, 200)
        check(motor.change.bank.coinsIn == 80 && !motor.change.bank.won &&
              motor.state.penny?.stage == .cabinet, "wide shots reach the mercy threshold and the machine waits for another action")
        motor.action()
        check(motor.change.bank.assisted && motor.change.bank.coinsIn == 80, "extra action invokes mercy without spending coin 81")
        frames(motor, 360)
        check(motor.change.bank.won && motor.state.penny?.wonByHand == true &&
              motor.state.penny?.stage == .telephone && hasLine(motor, "nobody saw that") &&
              !hasLine(motor, "the first prize anybody’s had"),
              "physical mercy finish uses the assisted result and skips the natural-win line")
        let assisted = try roundTrip(motor, "mercy")
        check(assisted.run.penny?.wonByHand == true && assisted.run.penny?.board?.paidOut == true,
              "the road book keeps the assisted result and paid-out cabinet")

        prior.paid = 2
        prior.last = coins - 1
        let other = try replay(prior)
        check(hasLine(other, "that’s worse"), "win-first replay selects the slower-counter line")
        visit(other, P.vault)
        visit(other, P.key)
        visit(other, P.exit)
        check(other.state.penny?.goals == [P.first], "win-first replay offers only the money")
        prior.paid = 3
        prior.last = coins
        let drill = try replay(prior)
        visit(drill, P.vault)
        visit(drill, P.key)
        visit(drill, P.exit)
        check(drill.state.penny?.goals == [P.first, P.second] &&
              !hasLine(drill, "the same. i’ll put it down"),
              "completed account drill offers both vehicles without replay counter comparisons")
    }
}
