/// Game-thread phase tracker for Clyde. Only the owner of the simulation
/// should mutate this value. The callback publishes a position value only.
struct BeatSync {
    static let beatsPerSecond = 118.0 / 60
    static let loopBeats = 384.0

    private static let freshness = 0.25       // seconds since the measured audio boundary
    private static let correctionRate = 5.0   // proportional correction per second
    private static let maximumSlew = 0.20    // playback-independent, ±20% of nominal step
    private static let captureRange = 1.0    // ordinary corrections
    private static let recoveryRange = 8.0   // a severe dropped-frame gap, not a seek
    private static let epsilon = 1e-9

    private struct Observation {
        let ticket: UInt64
        let wrappedBeat: Double
        let offset: Double
    }

    private struct Reference {
        let beat: Double
        var elapsed: Double
    }

    private struct Recovery {
        let observed: Double
        let projected: Double
        var elapsed: Double
        let count: Int
    }

    private var ticket: UInt64?
    private var position: Double = 0
    private var lastObservedBeat: Double?
    private var reference: Reference?
    private var recovery: Recovery?
    private var incoming: Observation?
    private var nextTicket: Observation?

    /// Queue an audio boundary for use on the next tick. The signed offset is
    /// next tick start time minus the observed boundary time, in seconds.
    /// It is often negative for a fixed-step catch-up frame.
    mutating func observe(beat: Double, ticket: UInt64, offset: Double = 0) {
        guard beat.isFinite, (0...Self.loopBeats).contains(beat),
              offset.isFinite, abs(offset) <= Self.freshness else { return }
        let wrapped = beat == Self.loopBeats ? 0 : beat
        let sample = Observation(ticket: ticket, wrappedBeat: wrapped, offset: offset)
        // A late old-ticket mailbox read must not replace an observation for
        // a pending restart, nor can an observation activate a ticket.
        if ticket == self.ticket {
            if Self.isNewer(sample, than: incoming) { incoming = sample }
        } else if Self.isNewer(sample, than: nextTicket) {
            nextTicket = sample
        }
    }

    /// Use the starting beat on a new ticket and the retained absolute phase
    /// thereafter. Call once per simulation tick; pass zero to hold.
    mutating func advance(beat start: Double, dt: Float, ticket newTicket: UInt64) -> Double {
        if ticket != newTicket {
            ticket = newTicket
            position = start.isFinite ? start : 0
            lastObservedBeat = nil
            reference = nil
            recovery = nil
            incoming = nextTicket?.ticket == newTicket ? nextTicket : nil
            nextTicket = nil
        }
        guard dt.isFinite, dt > 0 else { return position }

        let elapsed = Double(dt)
        let nominal = Self.beatsPerSecond * elapsed
        if let sample = incoming {
            incoming = nil
            let near = position - sample.offset * Self.beatsPerSecond
            let turn = ((near - sample.wrappedBeat) / Self.loopBeats).rounded()
            let observed = sample.wrappedBeat + turn * Self.loopBeats
            let here = observed + sample.offset * Self.beatsPerSecond
            if observed > (lastObservedBeat ?? -.infinity) + Self.epsilon,
               accept(observed: observed, projected: here) {
                lastObservedBeat = observed
                reference = Reference(beat: observed, elapsed: sample.offset)
            }
        }
        if let elapsedRecovery = recovery?.elapsed {
            let age = elapsedRecovery + elapsed
            if age <= Self.freshness { recovery?.elapsed = age }
            else { recovery = nil }
        }

        let predicted = position + nominal
        if var target = reference {
            target.elapsed += elapsed
            if target.elapsed <= Self.freshness {
                let phase = target.beat + target.elapsed * Self.beatsPerSecond
                let correction = (phase - predicted) * min(1, elapsed * Self.correctionRate)
                let limit = nominal * Self.maximumSlew
                position = max(position, predicted + min(max(correction, -limit), limit))
                reference = target
                return position
            }
            reference = nil
        }
        position = predicted
        return position
    }

    /// Drop the audio prediction without resetting the game clock. Use at a
    /// pause/mute/source change. A repeated pre-pause boundary is still stale.
    mutating func clearAudio() {
        incoming = nil
        nextTicket = nil
        reference = nil
        recovery = nil
    }

    /// Drop transport and audio state when clearing a Game or its scene.
    mutating func reset() {
        self = BeatSync()
    }

    private mutating func accept(observed: Double, projected: Double) -> Bool {
        let error = abs(projected - position)
        if error <= Self.captureRange {
            recovery = nil
            return true
        }
        guard error <= Self.recoveryRange else { return false }

        // Trust a large offset after three distinct positions agree on its
        // direction and rate. A repeated or aberrant mailbox value cannot
        // trigger catch-up. The same per-tick slew limit still applies.
        var count = 1
        if let prior = recovery {
            guard observed > prior.observed + Self.epsilon else { return false }
            let expected = prior.projected + prior.elapsed * Self.beatsPerSecond
            if abs(projected - expected) < 0.08 { count = prior.count + 1 }
        }
        if count >= 3 {
            recovery = nil
            return true
        }
        recovery = Recovery(observed: observed, projected: projected, elapsed: 0, count: count)
        return false
    }

    private static func isNewer(_ candidate: Observation, than known: Observation?) -> Bool {
        guard let known else { return true }
        if candidate.ticket != known.ticket {
            // Game uses a wrapping, monotonically minted UInt64 ticket.
            return Int64(bitPattern: candidate.ticket &- known.ticket) > 0
        }
        let delta = candidate.wrappedBeat - known.wrappedBeat
        return delta < -loopBeats * 0.5 || (delta > epsilon && delta < loopBeats * 0.5)
    }
}
