import Foundation
import simd

// Extract the actual centrelines and mission starts. This tool never creates
// a Game, changes a road book or needs the GPU.
@main enum RouteGuide {
    static func main() throws {
        let w = Network(), c = Catalog(w)
        func xy(_ v: V2) -> [Float] { [v.x, v.y] }
        func district(_ p: V2) -> String { w.district(p)?.id ?? "main" }
        let spine = Set(w.main.lanes.map { $0.id })
        let roads = w.roads.map { r -> [String: Any] in
            ["land": district(r.points[0].p), "name": r.code, "ring": r.ring,
             "spine": spine.contains(r.id), "path": r.points.map { xy($0.p) }]
        }
        let towns = w.towns.map { t -> [String: Any] in
            ["land": district(t.p), "at": xy(t.p), "name": t.name]
        }
        let stops = contracts.map { job -> [String: Any] in
            let m = c.site(job.start)
            return ["id": job.id, "name": job.name, "land": district(m.p),
                    "at": xy(m.p), "label": m.title, "town": job.zone,
                    "payout": job.payment, "seconds": job.seconds]
        }
        let ports = w.ports.filter(\.installed).map { p -> [String: Any] in
            let d = w.districts.first { $0.port == p.scene }!
            return ["from": xy(p.from), "to": xy(d.dock), "name": p.port,
                    "land": d.id, "district": d.name, "pier": d.localName]
        }
        let markers = c.markers.map { m -> [String: Any] in
            ["at": xy(m.p), "land": district(m.p), "name": m.title, "type": m.type.rawValue]
        }
        let profile = stride(from: Float(0), through: w.main.meters, by: 25).map { s -> [Float] in
            let pt = w.sample(w.main, s, lane: false).p
            return [s, pt.x, pt.y, w.floorY(pt)]
        }
        let lifts = Lift.line.map { lift -> [String: String] in
            ["name": lift.name, "pick": c.site(lift.start).title, "drop": c.site(lift.finish).title]
        }
        let depots = Blackbird.depots.map { c.site($0).title }
        let phones = c.markers.filter(\.callBox).count
        let data: [String: Any] = [
            "lifts": lifts, "depots": depots, "phones": phones,
            "roads": roads, "towns": towns, "jobs": stops, "ports": ports,
            "markers": markers, "profile": profile, "distance": w.main.meters
        ]
        let output = URL(fileURLWithPath: CommandLine.arguments[1])
        try JSONSerialization.data(withJSONObject: data, options: .sortedKeys).write(to: output)
        print("Road guide • \(roads.count) edges • \(stops.count) jobs • \(ports.count) sailings")
    }
}
