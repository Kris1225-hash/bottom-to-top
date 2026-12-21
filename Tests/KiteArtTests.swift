import Foundation
import simd

private enum KiteGeometry {
    struct Triangle {
        let a: V3
        let b: V3
        let c: V3

        init(_ a: V3, _ b: V3, _ c: V3) {
            self.a = a
            self.b = b
            self.c = c
        }

        init(_ face: ArtFace, relativeTo origin: V3 = .zero) {
            self.init(face.a - origin, face.b - origin, face.c - origin)
        }

        var low: V3 { simd_min(a, simd_min(b, c)) }
        var high: V3 { simd_max(a, simd_max(b, c)) }
        var corners: [V3] { [a, b, c] }

        func quarters() -> [Triangle] {
            let ab = (a + b) * 0.5, bc = (b + c) * 0.5, ca = (c + a) * 0.5
            return [Triangle(a, ab, ca), Triangle(ab, b, bc),
                    Triangle(ca, bc, c), Triangle(ab, bc, ca)]
        }
    }

    // Axial position and radius enclose a triangle at every rotation angle.
    // The projected box gives a lower radius; convexity puts the maximum at a corner.
    struct Sleeve {
        let axial: ClosedRange<Float>
        let radial: ClosedRange<Float>

        init(axial: ClosedRange<Float>, radial: ClosedRange<Float>) {
            self.axial = axial
            self.radial = radial
        }

        init(_ triangle: Triangle, axis: Int) {
            let lo = triangle.low, hi = triangle.high
            let r0 = length(simd_max(.zero, simd_max(Self.plane(lo, axis), -Self.plane(hi, axis))))
            let r1 = triangle.corners.map { length(Self.plane($0, axis)) }.max()!
            self.init(axial: lo[axis]...hi[axis], radial: min(r0, r1)...r1)
        }

        static func plane(_ p: V3, _ axis: Int) -> V2 {
            V2(p[(axis + 1) % 3], p[(axis + 2) % 3])
        }

        func gap(to other: Sleeve) -> Float {
            let height = max(0, axial.lowerBound - other.axial.upperBound,
                             other.axial.lowerBound - axial.upperBound)
            let width = max(0, radial.lowerBound - other.radial.upperBound,
                            other.radial.lowerBound - radial.upperBound)
            // The difference of two radii is at most their separation in the rotor plane.
            return length(V2(height, width))
        }

        func contains(_ other: Sleeve) -> Bool {
            axial.lowerBound <= other.axial.lowerBound && axial.upperBound >= other.axial.upperBound &&
            radial.lowerBound <= other.radial.lowerBound && radial.upperBound >= other.radial.upperBound
        }
    }

    struct Rotor {
        let name: String
        let axis: Int
        let radius: Float
        let bladeRoot: Float
        let bladeAxial: ClosedRange<Float>
        let journal: Sleeve

        static let main = Rotor(name: "main", axis: 1, radius: 5.20, bladeRoot: 0.40,
                                bladeAxial: -0.07...0.07,
                                journal: Sleeve(axial: -0.52 ... -0.345, radial: 0...0.235))
        static let tail = Rotor(name: "tail", axis: 0, radius: 0.68, bladeRoot: 0.145,
                                bladeAxial: -0.03...0.03,
                                journal: Sleeve(axial: -0.245 ... -0.105, radial: 0...0.12))

        func check(_ part: ArtPart, body: [ArtFace], level: Int) throws -> Float {
            let swept = part.pieces.flatMap(\.faces).map { Sleeve(Triangle($0), axis: axis) }
            let blades = swept.compactMap { band -> Sleeve? in
                guard band.radial.upperBound >= bladeRoot else { return nil }
                return Sleeve(axial: band.axial, radial: max(bladeRoot, band.radial.lowerBound)...band.radial.upperBound)
            }
            try expect(blades.allSatisfy { bladeAxial.contains($0.axial.lowerBound) &&
                                          bladeAxial.contains($0.axial.upperBound) },
                       level, "\(name) blades leave their specified plane")
            if name == "main" || level < 2 {
                try expect(swept.contains { journal.axial.contains($0.axial.lowerBound) &&
                                           journal.radial.contains($0.radial.upperBound) },
                           level, "\(name) spindle stops short of its bearing")
            }
            var tips = [Float](repeating: 0, count: 4)
            var yellow = Set<Int>()
            for batch in part.pieces {
                for face in batch.faces {
                    var sectors = Set<Int>()
                    for p in Triangle(face).corners {
                        let q = Sleeve.plane(p, axis)
                        let r = length(q)
                        guard r >= radius * 0.8 else { continue }
                        // Four parked blades centred on the diagonals. A ring or a single
                        // face bridging two tips must not pass for four blades.
                        try expect(min(abs(q.x), abs(q.y)) >= r * 0.50, level, "\(name) blade lies outside its sector")
                        let quadrant = (q.x < 0 ? 1 : 0) + (q.y < 0 ? 2 : 0)
                        sectors.insert(quadrant)
                        tips[quadrant] = max(tips[quadrant], r)
                        if r > radius - 0.025 && batch.color == rgb(0xffd21e) {
                            yellow.insert(quadrant)
                        }
                    }
                    try expect(sectors.count <= 1, level, "\(name) face bridges two blade sectors")
                }
            }
            try expect(tips.allSatisfy { abs($0 - radius) < 0.018 } &&
                       swept.allSatisfy { $0.radial.upperBound < radius + 0.018 },
                       level, "\(name) four tip radii \(tips) m")
            if name == "main" || level < 2 {
                try expect(yellow.count == 4, level, "\(name) missing yellow tips")
            }

            var minimum = Float.infinity
            for face in body {
                let relative = Triangle(face, relativeTo: part.pivot)
                guard let bladeClear = prove(relative, clearance: 0.10, bound: { triangle in
                    let cover = Sleeve(triangle, axis: axis)
                    return blades.reduce(.infinity) { min($0, cover.gap(to: $1)) }
                }) else {
                    throw failure(level, "\(name) blade sweep is within 0.10 m of the body, or the bound is inconclusive, near \(face.a) m")
                }
                minimum = min(minimum, bladeClear)
                // The rotor can meet the airframe only inside its small bearing seat.
                // The outer sweep above is checked even against triangles in that seat.
                guard prove(relative, clearance: 0.02, bound: { triangle in
                    let cover = Sleeve(triangle, axis: axis)
                    if journal.contains(cover) { return .infinity }
                    return swept.reduce(.infinity) { min($0, cover.gap(to: $1)) }
                }) != nil else {
                    throw failure(level, "\(name) sweep has less than 0.02 m clearance outside its bearing, or the bound is inconclusive, near \(face.a) m")
                }
            }
            return minimum
        }
    }

    static func failure(_ level: Int, _ why: String) -> GameError {
        .message("Kite LOD \(level) • " + why)
    }

    static func expect(_ ok: Bool, _ level: Int, _ why: @autoclosure () -> String) throws {
        if !ok { throw failure(level, why()) }
    }

    // Subdivide only when a box is too loose to certify the requested distance.
    // An inconclusive leaf fails the test even if the actual meshes might clear.
    static func prove(_ triangle: Triangle, clearance: Float, depth: Int = 0,
                      bound: (Triangle) -> Float) -> Float? {
        let gap = bound(triangle)
        if gap >= clearance + 0.0001 { return gap - 0.0001 }
        guard depth < 8 else { return nil }
        var lowest = Float.infinity
        for piece in triangle.quarters() {
            guard let refined = prove(piece, clearance: clearance, depth: depth + 1, bound: bound)
            else { return nil }
            lowest = min(lowest, refined)
        }
        return lowest
    }

    static func checkEye(_ eye: ArtPart, body: [ArtFace], level: Int) throws -> Float {
        let lamps = eye.pieces.filter { $0.material == .lamp }
        try expect(lamps.count == 1 && lamps[0].color == rgb(0xfff6dc), level, "one ivory lens required")
        let lens = lamps[0].faces
        let points = lens.flatMap { Triangle($0).corners }
        let lensRadius = points.map { length(V2($0.x, $0.y)) }.max()!
        let area = lens.reduce(Float.zero) { $0 + abs(cross($1.b - $1.a, $1.c - $1.a).z) * 0.5 }
        let lensPoint = V3(0, 0, 0.182)
        try expect(points.contains { distance($0, lensPoint) < 0.002 } &&
                   points.allSatisfy { (0.15...0.184).contains($0.z) } &&
                   lens.allSatisfy { $0.n.z > 0.90 } &&
                   (0.125...0.150).contains(lensRadius) && (0.044...0.060).contains(area),
                   level, "lens is off centre, facing away or outside its size range")

        let radius = eye.pieces.flatMap(\.faces).flatMap { Triangle($0).corners }.map { length($0) }.max()!
        try expect(radius <= 0.240 && eye.pivot.y - radius >= 0.31, level, "searchlight swivel radius or floor clearance")
        let socketHeight: Float = 0.147
        // For downward pitch from 0 to 90 degrees, the positive-Z lens never rises
        // above the top of its rest pose. Yaw about +Y leaves that height unchanged.
        try expect(points.allSatisfy { $0.y < socketHeight }, level, "lens travels into the upper socket")
        for face in body {
            let relative = Triangle(face, relativeTo: eye.pivot)
            guard prove(relative, clearance: 0.01, bound: { triangle in
                let lo = triangle.low
                // The upper cap is inside the sight's mount. Test the rest against the
                // entire swivel sphere, which encloses any allowed rotation.
                if lo.y >= socketHeight { return .infinity }
                return length(simd_max(.zero, simd_max(lo, -triangle.high))) - radius
            }) != nil else {
                throw failure(level, "eye sweep needs 0.01 m clearance below the socket near \(face.a) m")
            }
        }
        return radius
    }
}

extension Assemblies {
    static func kiteChecks(_ library: ArtLibrary) throws {
        let pivots: [String: V3] = ["body": .zero, "main": V3(0, 3.02, 0),
                                    "tail": V3(0.32, 2.80, -6.38), "eye": V3(0, 0.56, 2.25)]
        var previousCount = Int.max
        for (level, budget) in [6800, 1650, 320].enumerated() {
            guard let model = library["kite", level] else { throw KiteGeometry.failure(level, "missing model") }
            try KiteGeometry.expect(model.triangles <= budget && model.triangles < previousCount,
                                    level, "\(model.triangles) triangles, limit \(budget), previous LOD \(previousCount)")
            previousCount = model.triangles
            let parts = Dictionary(uniqueKeysWithValues: model.parts.map { ($0.name, $0) })
            try KiteGeometry.expect(Set(parts.keys) == Set(pivots.keys), level, "expected body, main, tail and eye")
            for (name, point) in pivots {
                let part = parts[name]!
                let matches = name == "body" ? part.pivot == .zero : distance(part.pivot, point) <= 0.0002
                try KiteGeometry.expect(matches, level, "\(name) pivot \(part.pivot) m")
                if name != "eye" {
                    try KiteGeometry.expect(part.pieces.allSatisfy { $0.material != .lamp },
                                            level, "emissive material on \(name)")
                }
            }
            let body = parts["body"]!.pieces.flatMap(\.faces)
            let main = parts["main"]!, tail = parts["tail"]!, eye = parts["eye"]!
            let bodyVertices = body.flatMap { KiteGeometry.Triangle($0).corners }
            try KiteGeometry.expect(bodyVertices.allSatisfy { $0.y >= -0.002 }, level, "body falls below the skid plane")
            for side: Float in [-1, 1] {
                try KiteGeometry.expect(bodyVertices.contains { $0.x * side > 0.95 && $0.y <= 0.005 },
                                        level, "missing skid contact on side \(side)")
            }
            let mainBlade = try KiteGeometry.Rotor.main.check(main, body: body, level: level)
            let tailBlade = try KiteGeometry.Rotor.tail.check(tail, body: body, level: level)
            let eyeRadius = try KiteGeometry.checkEye(eye, body: body, level: level)
            let mainRadius = KiteGeometry.Rotor.main.radius + 0.018
            let tailRadius = KiteGeometry.Rotor.tail.radius + 0.018
            // The planes separating the swept parts are independent of both rotor angles.
            let rotorGap = main.pivot.z - mainRadius - (tail.pivot.z + tailRadius)
            let mainBelow = main.pieces.flatMap(\.faces).map { KiteGeometry.Triangle($0).low.y }.min()! + main.pivot.y
            try KiteGeometry.expect(rotorGap >= 0.45, level, "main and tail sweeps approach within \(rotorGap) m")
            try KiteGeometry.expect(mainBelow - (eye.pivot.y + eyeRadius) >= 1.0 &&
                                    eye.pivot.z - eyeRadius - (tail.pivot.z + tailRadius) >= 1.0,
                                    level, "a rotor sweep approaches the eye")
            print(String(format: "PASS • Kite LOD %d • %d tris • minimum bounded blade-to-body gaps %.3f m main / %.3f m tail • rotor gap ≥ %.3f m",
                         level, model.triangles, mainBlade, tailBlade, rotorGap))
        }
    }
}
