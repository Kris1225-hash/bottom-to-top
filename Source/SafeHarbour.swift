import Foundation

/// Cabinet-local metres. X goes right, Y goes up, Z goes towards the player.
enum HarbourCabinet {
    static let guardX: Float = 0.343
    static let aimLimit: Float = 0.292
    static let coinRadius: Float = 0.0145
    static let keyRadius: Float = 0.022
    static let coinThickness: Float = 0.0027
    static let keyThickness: Float = 0.005
    static let upperY: Float = 1.009
    static let lowerY: Float = 0.860
    static let upperBack: Float = -0.264
    static let upperLip: Float = 0.083
    static let stroke: Float = 0.040
    static let lowerLip: Float = 0.260
    static let lowerBack: Float = 0.075
    static let chuteY: Float = 1.336
    static let chuteZ: Float = -0.013
    static let cupY: Float = 0.688
}

enum HarbourDrive {
    case motor, hand

    var cycleTicks: Int { self == .motor ? 156 : 240 }
}

enum HarbourDeck: Equatable {
    case upper, lower
}

enum HarbourTokenPlace: Equatable {
    case chute, upper, transfer, lower, trench, cup
}

enum HarbourEvent: Equatable {
    case coinIn(total: Int, lit: Bool)
    case sideGuard(HarbourDeck)
    case keyAtEdge(HarbourDeck)
    case coinOff(HarbourDeck)
    case thump(number: Int)
    case heard
    case tagUp
    case mercyAvailable
    case keyInCup(assisted: Bool)
}

struct HarbourTokenPose {
    let id: Int
    let place: HarbourTokenPlace
    let centre: SIMD3<Float>
    let radius: Float
    let thickness: Float
    /// Rotation about +Y (face-down base mesh) and about +X, in radians.
    let yaw: Float
    let pitch: Float
    let isKey: Bool

    var tagRevealed: Bool { isKey && (place == .lower || place == .trench || place == .cup) }
}

private struct HarbourDisk {
    var position: SIMD2<Float>   // X,Z, in the tray frame
    var velocity = SIMD2<Float>.zero
    var yaw: Float
    var radius: Float
    var inverseMass: Float
    var id: Int

    var isKey: Bool { id == 0 }
    var thickness: Float { isKey ? HarbourCabinet.keyThickness : HarbourCabinet.coinThickness }
}

private struct HarbourFlight {
    var disk: HarbourDisk
    var place: HarbourTokenPlace
    var y: Float
    var velocityY: Float
    var pitch: Float
    var roll: Float
}

private struct HarbourTray {
    // A cell exceeds our largest contact diameter. Visit each local pair once per pass.
    private static let columns = 16
    private static let rows = 15
    private static let cellScale: Float = 20
    private static let neighbours = [0, 1, columns - 1, columns, columns + 1]
    var disks = [HarbourDisk]()
    private var heads = [Int](repeating: -1, count: columns * rows)
    private var next = [Int]()
    private var cells = [Int]()

    init() {
        disks.reserveCapacity(208)
        next.reserveCapacity(208)
        cells.reserveCapacity(208)
    }

    @inline(__always)
    private static func cell(for p: SIMD2<Float>) -> Int {
        let x = min(max(Int((p.x + 0.40) * cellScale), 1), columns - 2)
        let z = min(max(Int((p.y + 0.34) * cellScale), 1), rows - 2)
        return x + z * columns
    }

    mutating func integrate(dt: Float, impulse: SIMD2<Float>, incline: Float) {
        let drag: Float = 0.974
        for index in disks.indices {
            var disk = disks[index]
            disk.velocity += impulse + SIMD2(0, incline * dt)
            disk.position += disk.velocity * dt
            disk.yaw += min(max(disk.velocity.x * 1.8, -1.4), 1.4) * dt
            disk.velocity *= drag
            let speedSquared = disk.velocity.x * disk.velocity.x + disk.velocity.y * disk.velocity.y
            if speedSquared > 0.000025 {
                disk.velocity *= max(0, 1 - 0.95 * dt / speedSquared.squareRoot())
            } else {
                disk.velocity = .zero
            }
            disks[index] = disk
        }
    }

    mutating func constrain(back: Float, passes: Int) -> Bool {
        guard !disks.isEmpty else { return false }
        let count = disks.count
        if next.count < count {
            next.append(contentsOf: repeatElement(-1, count: count - next.count))
            cells.append(contentsOf: repeatElement(0, count: count - cells.count))
        }
        var sideHit = false
        for _ in 0..<passes {
            for index in heads.indices { heads[index] = -1 }
            for index in disks.indices {
                let cell = Self.cell(for: disks[index].position)
                cells[index] = cell
                next[index] = heads[cell]
                heads[cell] = index
            }
            disks.withUnsafeMutableBufferPointer { points in
                for index in 0..<count {
                    var a = points[index]
                    let cell = cells[index]
                    for offset in Self.neighbours {
                        var other = offset == 0 ? next[index] : heads[cell + offset]
                        while other != -1 {
                            var b = points[other]
                            Self.collide(&a, &b)
                            points[other] = b
                            other = next[other]
                        }
                    }
                    points[index] = a
                }
            }
            for index in disks.indices {
                var disk = disks[index]
                let side = HarbourCabinet.guardX - disk.radius
                if abs(disk.position.x) > side {
                    sideHit = sideHit || abs(disk.position.x) > side + 0.00045
                    disk.position.x = min(max(disk.position.x, -side), side)
                    if disk.position.x * disk.velocity.x > 0 { disk.velocity.x *= -0.24 }
                }
                let rearStop = back + disk.radius
                if disk.position.y < rearStop {
                    disk.position.y = rearStop
                    disk.velocity.y = max(disk.velocity.y, 0)
                }
                disks[index] = disk
            }
        }
        return sideHit
    }

    @inline(__always)
    private static func collide(_ a: inout HarbourDisk, _ b: inout HarbourDisk) {
        let separation = b.position - a.position
        let required = a.radius + b.radius - 0.00025
        let distanceSquared = separation.x * separation.x + separation.y * separation.y
        guard distanceSquared < required * required else { return }
        let distance = distanceSquared.squareRoot()
        // The fixed fallback is reached only by exactly coincident centres.
        let normal = distance > 0.000001 ? separation / distance : SIMD2<Float>(0, 1)
        let inverseMass = a.inverseMass + b.inverseMass
        let correction = normal * ((required - distance) * 0.89 / inverseMass)
        a.position -= correction * a.inverseMass
        b.position += correction * b.inverseMass
        let relative = b.velocity - a.velocity
        let closing = relative.x * normal.x + relative.y * normal.y
        if closing < 0 {
            let impulse = normal * (-1.11 * closing / inverseMass)
            a.velocity -= impulse * a.inverseMass
            b.velocity += impulse * b.inverseMass
        }
    }
}

/// Advance on the game's fixed 60 Hz clock, including while the player steps away.
/// All player actions are explicit, and this class is intended for one simulation thread.
final class SafeHarbour {
    static let stepSeconds: Float = 1 / 60

    private(set) var drive: HarbourDrive
    var crankEngaged = true
    private(set) var phaseTick = 0
    private(set) var coinsIn = 0
    private(set) var frontThumps = 0
    private(set) var handThumps = 0
    private(set) var aimX: Float = 0
    private(set) var tagHoldTicks = 0
    private(set) var won = false
    private(set) var assisted = false
    private var ticksActive = 0
    private var dropCooldown = 0
    private var guardCooldown = 0
    private var nextID = 1
    private var pendingThump = false
    private var thumpCooldown = 0
    private var upperEdgeAnnounced = false
    private var lowerEdgeAnnounced = false
    private var upper = HarbourTray()
    private var lower = HarbourTray()
    private var flights = [HarbourFlight]()
    private var returnedKey: HarbourDisk?
    private var events = [HarbourEvent]()

    convenience init(drive: HarbourDrive = .motor) {
        self.init(emptyDrive: drive)
        makeCrown()
    }

    private init(emptyDrive drive: HarbourDrive) {
        self.drive = drive
        flights.reserveCapacity(32)
        events.reserveCapacity(16)
    }

    var phase: Float { Float(phaseTick) / Float(drive.cycleTicks) }
    var lampLit: Bool { phase >= 0.30 && phase < 0.50 }
    var strokeOffset: Float { HarbourCabinet.stroke * (1 - cosf(phase * 2 * .pi)) * 0.5 }
    var upperBackZ: Float { HarbourCabinet.upperBack + strokeOffset }
    var upperLipZ: Float { HarbourCabinet.upperLip + strokeOffset }
    var paddleZ: Float { HarbourCabinet.lowerBack + strokeOffset }
    var diskCount: Int { upper.disks.count + lower.disks.count + flights.count + (returnedKey == nil ? 0 : 1) }

    func setDrive(_ newDrive: HarbourDrive) {
        guard drive != newDrive else { return }
        phaseTick = phaseTick * newDrive.cycleTicks / drive.cycleTicks
        drive = newDrive
    }

    func aim(_ x: Float) {
        guard x.isFinite else { return }
        aimX = min(max(x, -HarbourCabinet.aimLimit), HarbourCabinet.aimLimit)
    }

    /// Releases a coin immediately from the selected chute position.
    @discardableResult
    func drop() -> Bool {
        guard !won, !assisted, tagHoldTicks == 0, dropCooldown == 0 else { return false }
        let lit = lampLit
        let timing = max(0, 1 - abs(phase - 0.40) / 0.24)
        // A scalloped deflector is exposed as the moving tray nears full extension.
        // Coins arriving through a partly closed scallop ricochet further sideways.
        let lane = Int(((aimX + HarbourCabinet.aimLimit) / 0.037).rounded(.down))
        let bank: Float = lane.isMultiple(of: 2) ? 1 : -1
        let disk = HarbourDisk(
            position: SIMD2(aimX, HarbourCabinet.chuteZ),
            velocity: SIMD2(bank * (1 - timing) * 0.30, 0.055 + 0.32 * timing),
            yaw: Float(nextID % 11) * 0.570, radius: HarbourCabinet.coinRadius, inverseMass: 1, id: nextID
        )
        flights.append(HarbourFlight(disk: disk, place: .chute, y: HarbourCabinet.chuteY,
                                     velocityY: -0.44, pitch: 1.2, roll: -8.7))
        nextID += 1
        coinsIn += 1
        dropCooldown = 15
        ticksActive = max(ticksActive, drive.cycleTicks + 25)
        events.append(.coinIn(total: coinsIn, lit: lit))
        if coinsIn == 80 { events.append(.mercyAvailable) }
        return true
    }

    @discardableResult
    func thump() -> Bool {
        guard !won, !assisted, tagHoldTicks == 0, thumpCooldown == 0,
              drive == .motor || handThumps < 3 else { return false }
        if drive == .motor { frontThumps += 1 } else { handThumps += 1 }
        pendingThump = true
        thumpCooldown = 30
        ticksActive = max(ticksActive, 28)
        events.append(.thump(number: drive == .motor ? frontThumps : handThumps))
        if drive == .hand && handThumps == 3 { events.append(.heard) }
        return true
    }

    /// Called by the story after the available mercy beat. The stronger cabinet
    /// motion applies to every piece on the trays and the key still crosses both lips.
    @discardableResult
    func mercyThump() -> Bool {
        guard coinsIn >= 80, !won, !assisted else { return false }
        assisted = true
        return true
    }

    func drainEvents(_ consume: (HarbourEvent) -> Void) {
        guard !events.isEmpty else { return }
        let batch = events
        events = []
        for event in batch { consume(event) }
    }

    func tick() {
        if tagHoldTicks > 0 {
            tagHoldTicks -= 1
            return
        }
        let before = strokeOffset
        if drive == .motor || crankEngaged { phaseTick = (phaseTick + 1) % drive.cycleTicks }
        dropCooldown = max(0, dropCooldown - 1)
        guardCooldown = max(0, guardCooldown - 1)
        thumpCooldown = max(0, thumpCooldown - 1)
        guard ticksActive > 0 || !flights.isEmpty || (assisted && !won) else { return }
        ticksActive = max(0, ticksActive - 1)
        let after = strokeOffset
        let half = Self.stepSeconds * 0.5
        let impulse: SIMD2<Float> = pendingThump
            ? SIMD2((frontThumps + handThumps).isMultiple(of: 2) ? 0.047 : -0.047, 0.037)
            : .zero
        pendingThump = false
        substep(dt: half, offset: (before + after) * 0.5, impulse: impulse)
        if tagHoldTicks == 0 { substep(dt: half, offset: after, impulse: .zero) }
    }

    func visitTokens(_ visit: (HarbourTokenPose) -> Void) {
        let offset = strokeOffset
        for disk in upper.disks {
            visit(pose(disk, at: .upper, y: HarbourCabinet.upperY + disk.thickness * 0.5, offset: offset))
        }
        for disk in lower.disks {
            visit(pose(disk, at: .lower, y: HarbourCabinet.lowerY + disk.thickness * 0.5,
                       pitch: disk.isKey ? .pi : 0))
        }
        for flight in flights {
            visit(pose(flight.disk, at: flight.place, y: flight.y, pitch: flight.pitch))
        }
        if let key = returnedKey {
            visit(pose(key, at: .cup, y: HarbourCabinet.cupY, pitch: .pi))
        }
    }

    private func pose(_ disk: HarbourDisk, at place: HarbourTokenPlace, y: Float,
                      offset: Float = 0, pitch: Float = 0) -> HarbourTokenPose {
        HarbourTokenPose(id: disk.id, place: place, centre: SIMD3(disk.position.x, y, disk.position.y + offset),
                         radius: disk.radius, thickness: disk.thickness, yaw: disk.yaw, pitch: pitch, isKey: disk.isKey)
    }

    private func makeCrown() {
        let radius = HarbourCabinet.coinRadius
        for row in 0..<12 {
            let stagger = row.isMultiple(of: 2) ? Float(0) : 0.0145
            for column in 0..<21 {
                let x = Float(column - 10) * 0.0292 + stagger
                let z = -0.207 + Float(row) * 0.0253
                if abs(x - 0.045) < 0.041 && abs(z - 0.046) < 0.033 { continue }
                if (row * 13 + column * 7) % 31 == 0 { continue }
                let offset = Float((row * 11 + column * 5) % 9 - 4) * 0.00031
                if row >= 10 && abs(x) > 0.20 && (column + row) % 3 == 0 { continue }
                upper.disks.append(HarbourDisk(position: SIMD2(x + offset, z - offset),
                                               yaw: Float(nextID % 19) * 0.331,
                                               radius: radius, inverseMass: 1, id: nextID))
                nextID += 1
            }
        }
        upper.disks.append(HarbourDisk(position: SIMD2(0.045, 0.046), yaw: 0.25,
                                       radius: HarbourCabinet.keyRadius, inverseMass: 0.59, id: 0))
        for row in 0..<5 {
            let stagger = row.isMultiple(of: 2) ? Float(0) : 0.0145
            for column in 0..<21 {
                let x = Float(column - 10) * 0.0292 + stagger
                let z = 0.129 + Float(row) * 0.0289
                if (row * 7 + column * 9) % 19 == 0 { continue }
                let offset = Float((row * 7 + column * 3) % 7 - 3) * 0.00038
                lower.disks.append(HarbourDisk(position: SIMD2(x - offset, z + offset),
                                               yaw: Float(nextID % 17) * 0.370,
                                               radius: radius, inverseMass: 1, id: nextID))
                nextID += 1
            }
        }
        _ = upper.constrain(back: HarbourCabinet.upperBack, passes: 3)
        _ = lower.constrain(back: HarbourCabinet.lowerBack + HarbourCabinet.stroke, passes: 3)
    }

    private func substep(dt: Float, offset: Float, impulse: SIMD2<Float>) {
        let incline: Float = assisted && !won ? 9.0 : 0
        upper.integrate(dt: dt, impulse: impulse, incline: incline)
        lower.integrate(dt: dt, impulse: impulse, incline: incline)

        let sideUpper = upper.constrain(back: HarbourCabinet.upperBack, passes: 3)
        let sideLower = lower.constrain(back: HarbourCabinet.lowerBack + offset, passes: 3)
        if guardCooldown == 0 && (sideUpper || sideLower) {
            events.append(.sideGuard(sideUpper ? .upper : .lower))
            guardCooldown = 18
        }
        releaseEdges(from: .upper, offset: offset)
        releaseEdges(from: .lower, offset: 0)
        advanceFlights(dt: dt, offset: offset)
    }

    private func releaseEdges(from deck: HarbourDeck, offset: Float) {
        let lip = deck == .upper ? HarbourCabinet.upperLip : HarbourCabinet.lowerLip
        var index = (deck == .upper ? upper.disks.count : lower.disks.count) - 1
        var remaining = index + 1
        // Read the live deck each time so removing a disk never copies the shared array.
        // Swap removal keeps the loop bounded and gives deterministic pair ordering.
        while index >= 0 {
            let disk = deck == .upper ? upper.disks[index] : lower.disks[index]
            if disk.isKey && disk.position.y >= lip - disk.radius * 0.7 {
                let announced = deck == .upper ? upperEdgeAnnounced : lowerEdgeAnnounced
                if !announced { events.append(.keyAtEdge(deck)) }
                if deck == .upper { upperEdgeAnnounced = true } else { lowerEdgeAnnounced = true }
            }
            if disk.position.y >= lip + disk.radius * 0.07 {
                remaining -= 1
                if deck == .upper {
                    upper.disks.swapAt(index, remaining)
                } else {
                    lower.disks.swapAt(index, remaining)
                }
                var air = disk
                air.position.y += offset
                if deck == .upper {
                    // The rounded nose rolls a tipping piece forward into the lower bed.
                    air.velocity.y = min(max(0.035, air.velocity.y) + 0.42, 0.63)
                } else {
                    air.velocity.y = min(max(0.035, air.velocity.y), 0.30)
                }
                let y = deck == .upper ? HarbourCabinet.upperY : HarbourCabinet.lowerY
                flights.append(HarbourFlight(disk: air, place: deck == .upper ? .transfer : .trench,
                                             y: y + disk.thickness * 0.5, velocityY: 0.045, pitch: disk.isKey && deck == .lower ? .pi : 0,
                                             roll: disk.isKey ? 18.0 : 11.0))
                if !disk.isKey { events.append(.coinOff(deck)) }
            }
            index -= 1
        }
        if deck == .upper {
            upper.disks.removeLast(upper.disks.count - remaining)
        } else {
            lower.disks.removeLast(lower.disks.count - remaining)
        }
    }

    private func advanceFlights(dt: Float, offset: Float) {
        var index = flights.count - 1
        while index >= 0 {
            var air = flights[index]
            air.velocityY -= 9.81 * dt
            air.y += air.velocityY * dt
            air.disk.position += air.disk.velocity * dt
            let side = HarbourCabinet.guardX - air.disk.radius
            if abs(air.disk.position.x) > side {
                air.disk.position.x = min(max(air.disk.position.x, -side), side)
                air.disk.velocity.x *= -0.30
            }
            air.pitch += air.roll * dt
            air.disk.yaw += air.disk.velocity.x * dt * 2
            let height = air.disk.thickness * 0.5
            var landed = false
            switch air.place {
            case .chute:
                if air.y <= HarbourCabinet.upperY + height {
                    air.disk.position.y -= offset
                    air.disk.velocity *= 0.70
                    upper.disks.append(air.disk)
                    landed = true
                }
            case .transfer:
                if air.y <= HarbourCabinet.lowerY + height {
                    air.disk.velocity *= 0.58
                    air.disk.position.y = max(air.disk.position.y, HarbourCabinet.lowerBack + offset + air.disk.radius)
                    lower.disks.append(air.disk)
                    if air.disk.isKey {
                        tagHoldTicks = 60
                        events.append(.tagUp)
                    }
                    landed = true
                }
            case .trench:
                air.disk.position.y = min(air.disk.position.y, 0.330 - air.disk.radius)
                if air.y <= HarbourCabinet.cupY {
                    if air.disk.isKey {
                        returnedKey = air.disk
                        won = true
                        ticksActive = max(ticksActive, 30)
                        events.append(.keyInCup(assisted: assisted))
                    }
                    landed = true
                }
            case .upper, .lower, .cup:
                preconditionFailure("Only airborne tokens belong in the flight list")
            }
            if landed {
                flights.swapAt(index, flights.count - 1)
                flights.removeLast()
            } else {
                flights[index] = air
            }
            index -= 1
        }
    }
}

enum HarbourSaveError: Error, Equatable {
    case unsupportedVersion
    case invalidControls
    case tooManyPieces
    case invalidPiece
    case duplicateID
    case invalidKey
}

/// A versioned value suitable for encoding away from the simulation thread.
/// Ordered pieces and velocities are part of the save. Contact grids and audio events are transient.
struct HarbourSave: Codable, Equatable, Sendable {
    fileprivate static let version = 1
    private static let pieceLimit = 2048
    private static let counterLimit = 1_000_000
    private static let positionTolerance: Float = 0.0001

    fileprivate struct State: Codable, Equatable, Sendable {
        let version: Int
        let handDrive: Bool
        let crankEngaged: Bool
        let phaseTick: Int
        let coinsIn: Int
        let frontThumps: Int
        let handThumps: Int
        let aimX: Float
        let tagHoldTicks: Int
        let won: Bool
        let assisted: Bool
        let ticksActive: Int
        let dropCooldown: Int
        let guardCooldown: Int
        let nextID: Int
        let pendingThump: Bool
        let thumpCooldown: Int
        let upperEdgeAnnounced: Bool
        let lowerEdgeAnnounced: Bool
    }

    fileprivate struct Piece: Codable, Equatable, Sendable {
        let id: Int
        let x: Float
        let z: Float
        let vx: Float
        let vz: Float
        let yaw: Float

        init(_ disk: HarbourDisk) {
            id = disk.id
            x = disk.position.x
            z = disk.position.y
            vx = disk.velocity.x
            vz = disk.velocity.y
            yaw = disk.yaw
        }

        init(from decoder: Decoder) throws {
            var row = try decoder.unkeyedContainer()
            id = try row.decode(Int.self)
            x = try row.decode(Float.self)
            z = try row.decode(Float.self)
            vx = try row.decode(Float.self)
            vz = try row.decode(Float.self)
            yaw = try row.decode(Float.self)
            guard row.isAtEnd else { throw HarbourSaveError.invalidPiece }
        }

        func encode(to encoder: Encoder) throws {
            var row = encoder.unkeyedContainer()
            try row.encode(id)
            try row.encode(x)
            try row.encode(z)
            try row.encode(vx)
            try row.encode(vz)
            try row.encode(yaw)
        }

        var radius: Float { id == 0 ? HarbourCabinet.keyRadius : HarbourCabinet.coinRadius }
        var halfHeight: Float { (id == 0 ? HarbourCabinet.keyThickness : HarbourCabinet.coinThickness) * 0.5 }
        var disk: HarbourDisk {
            HarbourDisk(position: SIMD2(x, z), velocity: SIMD2(vx, vz), yaw: yaw,
                        radius: radius, inverseMass: id == 0 ? 0.59 : 1, id: id)
        }
    }

    fileprivate struct Airborne: Codable, Equatable, Sendable {
        enum Path: UInt8, Codable, Sendable {
            case chute = 0, transfer = 1, trench = 2

            var place: HarbourTokenPlace {
                switch self {
                case .chute: return .chute
                case .transfer: return .transfer
                case .trench: return .trench
                }
            }
        }

        let piece: Piece
        let path: Path
        let y: Float
        let vy: Float
        let pitch: Float
        let roll: Float

        init(_ flight: HarbourFlight) {
            piece = Piece(flight.disk)
            switch flight.place {
            case .chute: path = .chute
            case .transfer: path = .transfer
            case .trench: path = .trench
            case .upper, .lower, .cup: preconditionFailure("Unexpected airborne place")
            }
            y = flight.y
            vy = flight.velocityY
            pitch = flight.pitch
            roll = flight.roll
        }

        init(from decoder: Decoder) throws {
            var row = try decoder.unkeyedContainer()
            piece = try row.decode(Piece.self)
            path = try row.decode(Path.self)
            y = try row.decode(Float.self)
            vy = try row.decode(Float.self)
            pitch = try row.decode(Float.self)
            roll = try row.decode(Float.self)
            guard row.isAtEnd else { throw HarbourSaveError.invalidPiece }
        }

        func encode(to encoder: Encoder) throws {
            var row = encoder.unkeyedContainer()
            try row.encode(piece)
            try row.encode(path)
            try row.encode(y)
            try row.encode(vy)
            try row.encode(pitch)
            try row.encode(roll)
        }

        var flight: HarbourFlight {
            HarbourFlight(disk: piece.disk, place: path.place, y: y, velocityY: vy, pitch: pitch, roll: roll)
        }

        var positionValid: Bool {
            let topY: Float
            let bottomY: Float
            let backZ: Float
            let frontZ: Float
            switch path {
            case .chute:
                guard piece.id != 0 else { return false }
                topY = HarbourCabinet.chuteY
                bottomY = HarbourCabinet.upperY + piece.halfHeight
                backZ = HarbourCabinet.chuteZ
                frontZ = HarbourCabinet.upperLip + HarbourCabinet.stroke
            case .transfer:
                topY = HarbourCabinet.upperY + piece.halfHeight
                bottomY = HarbourCabinet.lowerY + piece.halfHeight
                backZ = HarbourCabinet.upperLip
                frontZ = 0.330
            case .trench:
                topY = HarbourCabinet.lowerY + piece.halfHeight
                bottomY = HarbourCabinet.cupY
                backZ = HarbourCabinet.lowerLip
                frontZ = 0.330 - piece.radius
            }
            let tolerance = HarbourSave.positionTolerance
            return y.isFinite && vy.isFinite && pitch.isFinite && roll.isFinite
                && y > bottomY && y <= topY + tolerance
                && (backZ - tolerance...frontZ + tolerance).contains(piece.z)
                && (-8...0.05).contains(vy)
                && (-8...8).contains(pitch)
                && (-20...20).contains(roll)
        }
    }

    fileprivate let state: State
    fileprivate let upper: [Piece]
    fileprivate let lower: [Piece]
    fileprivate let airborne: [Airborne]
    fileprivate let cup: Piece?

    private enum CodingKeys: String, CodingKey {
        case state, upper, lower, airborne, cup
    }

    fileprivate init(state: State, upper: [Piece], lower: [Piece], airborne: [Airborne], cup: Piece?) {
        self.state = state
        self.upper = upper
        self.lower = lower
        self.airborne = airborne
        self.cup = cup
    }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        state = try fields.decode(State.self, forKey: .state)
        guard state.version == Self.version else { throw HarbourSaveError.unsupportedVersion }
        cup = try fields.decodeIfPresent(Piece.self, forKey: .cup)
        var space = Self.pieceLimit - (cup == nil ? 0 : 1)
        upper = try Self.decodeBounded(Piece.self, from: fields, key: .upper, space: &space)
        lower = try Self.decodeBounded(Piece.self, from: fields, key: .lower, space: &space)
        airborne = try Self.decodeBounded(Airborne.self, from: fields, key: .airborne, space: &space)
        _ = try validatedDrive()
    }

    private static func decodeBounded<T: Decodable>(_ type: T.Type,
                                                    from fields: KeyedDecodingContainer<CodingKeys>,
                                                    key: CodingKeys, space: inout Int) throws -> [T] {
        var values = try fields.nestedUnkeyedContainer(forKey: key)
        let count = values.count ?? 0
        guard count <= space else { throw HarbourSaveError.tooManyPieces }
        var decoded: [T] = []
        decoded.reserveCapacity(count)
        while !values.isAtEnd {
            guard space > 0 else { throw HarbourSaveError.tooManyPieces }
            decoded.append(try values.decode(T.self))
            space -= 1
        }
        return decoded
    }

    var valid: Bool { (try? validatedDrive()) != nil }
    var byHand: Bool { state.handDrive }
    var paidOut: Bool { state.won }
    var inserted: Int { state.coinsIn }

    fileprivate func validatedDrive() throws -> HarbourDrive {
        guard state.version == Self.version else { throw HarbourSaveError.unsupportedVersion }
        let drive: HarbourDrive = state.handDrive ? .hand : .motor
        guard (0..<drive.cycleTicks).contains(state.phaseTick),
              (0...Self.counterLimit).contains(state.coinsIn),
              (0...Self.counterLimit).contains(state.frontThumps),
              (0...3).contains(state.handThumps),
              state.nextID > state.coinsIn, state.nextID <= Self.counterLimit + Self.pieceLimit,
              state.nextID - state.coinsIn <= Self.pieceLimit,
              state.aimX.isFinite, (-HarbourCabinet.aimLimit...HarbourCabinet.aimLimit).contains(state.aimX),
              (0...60).contains(state.tagHoldTicks), (0...265).contains(state.ticksActive),
              (0...15).contains(state.dropCooldown), (0...18).contains(state.guardCooldown),
              (0...30).contains(state.thumpCooldown), state.pendingThump == (state.thumpCooldown == 30),
              !state.pendingThump || (state.ticksActive >= 28 && state.tagHoldTicks == 0),
              !state.assisted || state.coinsIn >= 80
        else { throw HarbourSaveError.invalidControls }

        let count = upper.count + lower.count + airborne.count + (cup == nil ? 0 : 1)
        guard count <= Self.pieceLimit else { throw HarbourSaveError.tooManyPieces }
        var ids = Set<Int>(minimumCapacity: count)
        var keyPlace: HarbourTokenPlace?

        func check(_ piece: Piece, at place: HarbourTokenPlace, within bounds: ClosedRange<Float>) throws {
            let tolerance = Self.positionTolerance
            let side = HarbourCabinet.guardX - piece.radius + tolerance
            guard (0..<state.nextID).contains(piece.id),
                  piece.x.isFinite, piece.z.isFinite, piece.vx.isFinite, piece.vz.isFinite, piece.yaw.isFinite,
                  (-side...side).contains(piece.x), bounds.contains(piece.z), (-8...8).contains(piece.vx), (-8...8).contains(piece.vz),
                  (-100_000...100_000).contains(piece.yaw)
            else { throw HarbourSaveError.invalidPiece }
            guard ids.insert(piece.id).inserted else { throw HarbourSaveError.duplicateID }
            if piece.id == 0 { keyPlace = place }
        }

        for piece in upper {
            let back = HarbourCabinet.upperBack + piece.radius - Self.positionTolerance
            let lip = HarbourCabinet.upperLip + piece.radius * 0.07 + Self.positionTolerance
            try check(piece, at: .upper, within: back...lip)
        }
        for piece in lower {
            // A newly landed transfer may be ahead of the lip until the next substep.
            try check(piece, at: .lower, within: (HarbourCabinet.lowerBack + piece.radius - Self.positionTolerance)...0.330)
        }
        for air in airborne {
            guard air.positionValid else { throw HarbourSaveError.invalidPiece }
            try check(air.piece, at: air.path.place, within: -0.02...0.330)
        }
        if let cup {
            guard cup.id == 0 else { throw HarbourSaveError.invalidKey }
            try check(cup, at: .cup, within: HarbourCabinet.lowerLip...(0.330 - cup.radius + Self.positionTolerance))
        }
        let keyPastUpper = keyPlace == .transfer || keyPlace == .lower || keyPlace == .trench || keyPlace == .cup
        let keyPastLower = keyPlace == .trench || keyPlace == .cup
        guard keyPlace != nil, state.won == (keyPlace == .cup),
              !keyPastUpper || state.upperEdgeAnnounced, !keyPastLower || state.lowerEdgeAnnounced,
              !state.lowerEdgeAnnounced || keyPlace == .lower || keyPastLower,
              state.tagHoldTicks == 0 || (keyPlace == .lower && !state.lowerEdgeAnnounced)
        else { throw HarbourSaveError.invalidKey }
        return drive
    }
}

extension SafeHarbour {
    /// Capture on the simulation thread. The result has no mutable reference to this machine.
    func snapshot() -> HarbourSave {
        let state = HarbourSave.State(
            version: HarbourSave.version, handDrive: drive == .hand, crankEngaged: crankEngaged,
            phaseTick: phaseTick, coinsIn: coinsIn, frontThumps: frontThumps, handThumps: handThumps,
            aimX: aimX, tagHoldTicks: tagHoldTicks, won: won, assisted: assisted, ticksActive: ticksActive,
            dropCooldown: dropCooldown, guardCooldown: guardCooldown, nextID: nextID, pendingThump: pendingThump,
            thumpCooldown: thumpCooldown, upperEdgeAnnounced: upperEdgeAnnounced, lowerEdgeAnnounced: lowerEdgeAnnounced
        )
        return HarbourSave(state: state, upper: upper.disks.map(HarbourSave.Piece.init),
                           lower: lower.disks.map(HarbourSave.Piece.init),
                           airborne: flights.map(HarbourSave.Airborne.init), cup: returnedKey.map(HarbourSave.Piece.init))
    }

    /// Restore the live board directly. Old sound and story events are not queued again.
    convenience init(restoring saved: HarbourSave) throws {
        self.init(emptyDrive: try saved.validatedDrive())
        let state = saved.state
        crankEngaged = state.crankEngaged
        phaseTick = state.phaseTick
        coinsIn = state.coinsIn
        frontThumps = state.frontThumps
        handThumps = state.handThumps
        aimX = state.aimX
        tagHoldTicks = state.tagHoldTicks
        won = state.won
        assisted = state.assisted
        ticksActive = state.ticksActive
        dropCooldown = state.dropCooldown
        guardCooldown = state.guardCooldown
        nextID = state.nextID
        pendingThump = state.pendingThump
        thumpCooldown = state.thumpCooldown
        upperEdgeAnnounced = state.upperEdgeAnnounced
        lowerEdgeAnnounced = state.lowerEdgeAnnounced
        upper.disks = saved.upper.map(\.disk)
        lower.disks = saved.lower.map(\.disk)
        flights = saved.airborne.map(\.flight)
        returnedKey = saved.cup?.disk
    }
}
