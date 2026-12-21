import Foundation
import simd

struct StreetContact {
    let voice: String
    let p: V2
    let yaw: Float

    // The same points serve live play, composed views and the location probes.
    // Job offsets are relative to the road tangent. Garage +Z faces the road.
    static let sites = ["toll", "metal", "passJob", "listen", "antrim/job", "orkney/job"] + Blackbird.depots

    static func placement(_ site: Site) -> StreetContact? {
        let who: String
        let offset: V2
        switch site.id {
        case "toll":      (who, offset) = ("finn", V2(-1.48, -0.89))
        case "metal":     (who, offset) = ("ash", V2(-1.72, 0.85))
        case "passJob":   (who, offset) = ("sol", V2(-1.81, -0.66))
        case "listen":    (who, offset) = ("iona", V2(-1.63, 0.79))
        case "antrim/job": (who, offset) = ("mae", V2(-0.74, -1.57))
        case "orkney/job": (who, offset) = ("rona", V2(0.89, 1.61))
        default:
            guard Blackbird.depots.contains(site.id) else { return nil }
            // Beside the trade counter. The service lane spans x = ±4.34 m.
            (who, offset) = ("bev", V2(5.11, -2.43))
        }
        let forward = dir(site.yaw)
        let point = site.p + right(forward) * offset.x + forward * offset.y
        return StreetContact(voice: who, p: point, yaw: yawOf(site.p - point) - 0.12)
    }

    fileprivate struct Clothes {
        let walker: Int
        let height: Float
        let paint: ArtPaint

        init(_ walker: Int, _ height: Float, coat: Int, hair: Int, skin: Int, trousers: Int, trim: Int) {
            self.walker = walker
            self.height = height
            self.paint = ArtPaint(skin: rgb(skin), hair: rgb(hair), coat: rgb(coat), trousers: rgb(trousers), trim: rgb(trim), accent: rgb(trim))
        }
    }

    // Jacket, complexion and hair use the palette of each speaker's radio tile.
    fileprivate static let wardrobe: [String: Clothes] = [
        "finn": .init(1, 1.02, coat: 0x49666b, hair: 0x443730, skin: 0xe7b18d, trousers: 0x394247, trim: 0xf5dba6),
        "ash":  .init(0, 1.05, coat: 0x4a5051, hair: 0x25282a, skin: 0x9b654c, trousers: 0x373f40, trim: 0xbb975a),
        "sol":  .init(0, 0.99, coat: 0xcf634b, hair: 0x57473d, skin: 0xe2ac87, trousers: 0x394957, trim: 0xf4e6c1),
        "iona": .init(3, 0.96, coat: 0x365749, hair: 0x8b4f36, skin: 0xd5a37d, trousers: 0x574836, trim: 0xe9d697),
        "mae":  .init(3, 1.01, coat: 0x593d53, hair: 0x28252d, skin: 0x97684f, trousers: 0x373641, trim: 0xf7dea5),
        "rona": .init(0, 0.95, coat: 0x304c5c, hair: 0x736254, skin: 0xe2af8d, trousers: 0x474343, trim: 0xf0ce7d),
        "bev":  .init(1, 0.98, coat: 0x34434a, hair: 0x383230, skin: 0xc48c6d, trousers: 0x4d5253, trim: 0xf4c951)
    ]
}

extension Mesh {
    func peopleOnCall(_ g: Game, _ eye: V2) {
        let s = g.visible
        let saved = t
        defer { t = saved }
        for id in StreetContact.sites {
            guard let index = g.catalog.lookup[id] else { continue }
            let site = g.catalog.markers[index]
            guard distance_squared(eye, site.p) < sq(49),
                  let person = StreetContact.placement(site),
                  let clothes = StreetContact.wardrobe[person.voice] else { continue }
            let p = person.p
            let d = distance_squared(eye, p)
            guard d < sq(42), d > sq(0.49) else { continue }
            // Old saves may leave a car anywhere. Never move the car or player
            // to make room for set dressing.
            let toward = s.pos - p
            if let car = s.car {
                if distance_squared(s.pos, p) < sq(12),
                   OBB(s.pos, V2(car.model.width, car.model.length), s.yaw).distanceTo(p) < 0.39 { continue }
            } else if length_squared(toward) < sq(0.43) { continue }
            if s.parked.contains(where: { distance_squared($0.p,p) < sq(12) && $0.box.distanceTo(p) < 0.39 }) { continue }
            if g.traffic.contains(where: { distance_squared($0.p,p) < sq(12) && $0.box.distanceTo(p) < 0.39 }) { continue }
            let seed = site.story < 0 ? 34 : site.story + 11
            let clock = s.clock + Float(seed) * 0.61
            let attention = (1 - ease(3, 8, length(toward))) * (s.driving ? 0.5 : 1)
            let turn = angle(yawOf(toward) - person.yaw)
            let glance = mix(0.21 * sin(clock * 0.77), clamp(turn, -0.65, 0.65),
                             attention * (1 - ease(1.9, 2.7, abs(turn))))
            let detail = d < sq(18)
            guard let model = ArtLibrary.shared?["walker" + String(clothes.walker), detail ? 0 : 1] else { continue }
            let feet = v3(p, g.catalog.contactY(p) + 0.006)
            let root = Basis(feet, person.yaw).scaled(V3(repeating: clothes.height))
            pose(model, root, Float(seed), 0, 0, clothes.paint, clock, glance, nil, nil, false, nil, .local(clothes.walker), seed)
            if detail {
                let spine = model[joint: "torso"].pivot
                let lean = 0.034 + 0.012 * sin(clock * 1.91 + root.p.x)
                t = root.moved(spine, 0, -lean).moved(-spine)
                contactKit(person.voice)
            }
        }
    }

    private func contactKit(_ voice: String) {
        switch voice {
        case "finn":
            // The night shift pass clips to the lapel below his scarf.
            box(V3(0.097, 1.306, 0.119), V3(0.064, 0.087, 0.012), rgb(0xd9d8c6), .matte)
            box(V3(0.097, 1.354, 0.119), V3(0.027, 0.017, 0.010), rgb(0x767c77), .metal)
            box(V3(0.097, 1.313, 0.127), V3(0.042, 0.019, 0.004), rgb(0x355360), .paint)
        case "sol":
            let white = rgb(0xf4e6c1)
            box(V3(0.104, 1.281, 0.146), V3(0.074, 0.022, 0.008), white, .matte)
            box(V3(0.104, 1.281, 0.146), V3(0.023, 0.073, 0.009), white, .matte)
        case "iona":
            let black = rgb(0x292e2e)
            for sign: Float in [-1, 1] {
                beam(V3(sign * 0.072, 1.441, 0.061), V3(sign * 0.095, 1.332, 0.114), 0.014, black)
                beam(V3(sign * 0.095, 1.332, 0.114), V3(sign * 0.071, 1.18, 0.156), 0.014, black)
            }
            box(V3(0, 1.139, 0.160), V3(0.163, 0.102, 0.062), black, .matte)
            box(V3(0, 1.159, 0.193), V3(0.161, 0.028, 0.008), rgb(0x85908c), .metal)
            let chest = t
            t = chest.moved(V3(0, 1.135, 0.204), 0, -pi/2)
            cylinder(.zero, 0.041, 0.052, black, 10, .rubber)
            cylinder(up*0.028, 0.029, 0.005, rgb(0x375e65), 10, .windscreen)
            t = chest
        case "mae":
            // Folded edition protruding from the satchel's rear flap.
            box(V3(0.127, 1.049, -0.173), V3(0.157, 0.090, 0.028), rgb(0xd3c8a7), .matte)
            box(V3(0.127, 1.070, -0.188), V3(0.121, 0.014, 0.005), rgb(0x4b4443), .matte)
        case "bev":
            let gold = rgb(0xf4c951)
            beam(V3(0.074, 1.296, 0.126), V3(0.136, 1.332, 0.103), 0.020, gold, .matte)
            beam(V3(0.087, 1.290, 0.124), V3(0.145, 1.322, 0.102), 0.010, gold, .matte)
        default: break // Ash and Rona already wear the rig's radio and knitted hat.
        }
    }
}
