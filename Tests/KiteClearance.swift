import Foundation
import simd

extension Jobs {
    static func clearanceChecks(_ c: Catalog, _ check: (Bool, String) -> Void) {
        let dt: Float = 1/60
        func roofPass(_ title: String, _ mark: TracePoint, centre: V2, height: Float) {
            guard let wall = c.walls[Tile(centre, 32)]?.first(where: {
                distance($0.shape.p, centre) < 0.04 && abs($0.maxHeight - height) < 0.01
            }) else {
                check(false, "\(title) obstacle missing")
                return
            }
            var craft = Kite.inbound(c, mark)
            var margin = Float.infinity
            for step in 0..<(28 * 60) {
                let cold = max(0, Float(step) * dt - 12)
                craft.survey(c, dt, mark, 0, cold)
                if wall.shape.distanceTo(xz(craft.base)) <= 7.9 {
                    // The whole aircraft fits inside 7.9 m of its origin.
                    // The attitude gives a conservative lower height for that footprint.
                    let normalY = cos(craft.pitch) * cos(craft.roll)
                    let low = craft.base.y - 7.9 * sqrt(max(0, 1 - sq(normalY)))
                    margin = min(margin, low - wall.base - wall.maxHeight)
                }
            }
            check(margin.isFinite && margin >= 6,
                  "\(title) patrol crosses the obstacle footprint with 6 m clearance (\(margin) m)")
        }

        roofPass("Kite Kelham chimney", TracePoint(p: V2(4703, 13580), yaw: 0),
                 centre: V2(4738, 13585), height: 52)
        let steeple = V2(326.596, 1550.9402), yaw = 3 * pi / 8
        roofPass("Kite Truro spire", TracePoint(p: steeple - dir(yaw) * 25, yaw: yaw),
                 centre: steeple, height: 46)

        let w = c.world, start = w.place("pass", -250).s
        let initial = w.sample(w.main, start)
        let speed: Float = 34
        var craft = Kite.inbound(c, TracePoint(p: initial.p, yaw: yawOf(initial.f)))
        var move: Float = 0
        var terrainGap = Float.infinity
        let disc = [V2.zero] + (0..<12).map { dir(Float($0) * tau / 12) * Kite.radius }
        for step in 0..<(49 * 60) {
            let previous = craft.base.y
            if step < 34 * 60 {
                let target = w.sample(w.main, start + Float(step) * dt * speed)
                craft.survey(c, dt, TracePoint(p: target.p, yaw: yawOf(target.f)), speed, 0)
            } else {
                craft.depart(c, dt)
                move = max(move, abs(craft.base.y - previous))
                if step % 6 == 0 {
                    let f = dir(craft.yaw), pitch = craft.pitch, roll = craft.roll
                    let normalY = cos(pitch) * cos(roll)
                    let normalXZ = -f * (sin(pitch) * cos(roll)) - right(f) * sin(roll)
                    let shaft = xz(craft.base) + normalXZ * 3.02
                    let low = craft.base.y + normalY * 3.02 - Kite.radius * sqrt(max(0, 1 - sq(normalY))) - 0.07
                    for offset in disc {
                        let point = shaft + offset
                        let floor = max(w.floorY(point), c.groundMesh(point))
                        terrainGap = min(terrainGap, low - floor)
                    }
                }
            }
        }
        check(move <= 12 * dt + 0.002 && terrainGap >= 16,
              "Kite Drumochter departure holds 16 m rotor clearance without a vertical snap (\(terrainGap) m, \(move) m/tick)")
    }
}
