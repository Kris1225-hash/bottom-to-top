import Foundation
import simd

struct StreetContact {
    let voice: String
    let p: V2
    let yaw: Float

    // The same points serve live play, composed views and the location probes.
    // Job offsets are relative to the road tangent. Garage +Z faces the road.
    static let sites = ["toll", "metal", "passJob", "listen", "antrim/job", "orkney/job", Vane.start, Vane.finish] + Blackbird.depots

    static func placement(_ site: Site) -> StreetContact? {
        let who: String
        let offset: V2
        switch site.id {
        case Vane.start: (who, offset) = ("bev", V2(-1.34, 0.19))
        case Vane.finish: (who, offset) = ("bev", V2(-3.1, 0.52))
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
        "finn": .init(1, 1.02, coat: 0x755346, hair: 0x462a22, skin: 0xe7b18d, trousers: 0x394247, trim: 0x923e38),
        "ash":  .init(0, 1.05, coat: 0x2d666a, hair: 0x211e1b, skin: 0x9b654c, trousers: 0x373f40, trim: 0xbb975a),
        "sol":  .init(0, 0.99, coat: 0xdf392d, hair: 0xa7592f, skin: 0xe2ac87, trousers: 0x394957, trim: 0x414c52),
        "iona": .init(3, 0.96, coat: 0x546440, hair: 0xa75a31, skin: 0xd5a37d, trousers: 0x574836, trim: 0xe9d697),
        "mae":  .init(3, 1.01, coat: 0x832e40, hair: 0x2d2429, skin: 0xd5a081, trousers: 0x373641, trim: 0xf7dea5),
        "rona": .init(0, 0.95, coat: 0xf3b831, hair: 0xc3b4a3, skin: 0xe2af8d, trousers: 0x474343, trim: 0xf0ce7d),
        "bev":  .init(2, 0.98, coat: 0x384556, hair: 0xa7542d, skin: 0xd09a79, trousers: 0x4d5253, trim: 0x4a4b40)
    ]
}

extension Mesh {
    func peopleOnCall(_ g: Game, _ eye: V2) {
        let s = g.visible
        let saved = t
        defer { t = saved }
        for id in StreetContact.sites {
            if id==Vane.finish && s.tow?.step != .deliver && s.tow?.step != .paper {continue}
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
            pose(model, root, Float(seed), 0, 0, clothes.paint, clock, glance, nil, nil, false, nil, .local(clothes.walker), seed, false, nil, 1, 0, false, person.voice)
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
            // Narrow shirt collar showing either side of the loosened tie.
            for side: Float in [-1, 1] {
                beam(V3(side*0.082,1.442,0.074), V3(side*0.028,1.354,0.139), 0.042, rgb(0xe4d9c1), .matte, 0.013)
            }
            // The night shift pass clips to the opposite lapel.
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
            // Carry the fold against the left forearm. The back cover still
            // sticks out of the satchel with the second bundle.
            let saved = t
            t = saved.moved(V3(-0.112,1.187,0.195), -0.24, 0.18, -0.10)
            box(.zero,V3(0.226,0.311,0.025),rgb(0xdfd4b6),.matte)
            box(V3(0,0.106,0.015),V3(0.191,0.029,0.004),rgb(0x392f32),.matte)
            box(V3(-0.049,0.048,0.015),V3(0.083,0.068,0.004),rgb(0x787b71),.matte)
            for i in 0..<5 {
                box(V3(0.054,0.072-Float(i)*0.014,0.015),V3(0.076,0.005,0.004),rgb(0x706557),.matte)
            }
            t = saved
            box(V3(0.127, 1.049, -0.173), V3(0.157, 0.090, 0.028), rgb(0xd3c8a7), .matte)
            box(V3(0.127, 1.070, -0.188), V3(0.121, 0.014, 0.005), rgb(0x4b4443), .matte)
        case "bev":
            let duck = rgb(0x68644b), brass = rgb(0xc5a55c)
            box(V3(0,1.073,0.123),V3(0.287,0.303,0.034),duck,.matte)
            box(V3(0,1.103,0.146),V3(0.177,0.089,0.014),duck*0.86,.matte)
            for side: Float in [-1,1] {
                beam(V3(side*0.134,1.408,0.079),V3(side*0.111,1.216,0.136),0.043,duck,.matte,0.015)
                box(V3(side*0.112,1.246,0.140),V3(0.050,0.030,0.013),brass,.metal)
            }
        case "rona":
            let storm = rgb(0x384857)
            beam(V3(-0.105,1.436,0.061),V3(-0.028,1.311,0.161),0.062,storm,.matte)
            beam(V3(0.105,1.436,0.061),V3(0.008,1.304,0.164),0.064,storm,.matte)
        default: break
        }
    }
}

// Sol has the dock worker's strong jaw and beard, with a bare head. The knit
// hat in that asset is four fixed wool colours over a complete closed skull.
private let rescueHead: ArtPart? = {
    guard let part = ArtLibrary.shared?[Portrait.dock.rawValue,0]?[joint:"head"] else { return nil }
    let wool = [0xbc6446,0xa9583e,0x984f3a,0x86432f].map(rgb)
    return ArtPart(name: part.name, pivot: part.pivot,
                   pieces: part.pieces.filter { $0.channel != 0 || !wool.contains($0.color) })
}()

extension Mesh {
    func contactHead(_ who: String, _ fallback: ArtPart, _ neck: Basis, _ palette: ArtPaint, _ seed: Int, _ time: Float) {
        let face: Portrait
        switch who {
        case "sol": face = .dock
        case "iona", "rona": face = .satchel
        case "mae", "bev": face = .isla
        default: face = .town
        }
        let near = eyeForPortraits.map { distance_squared($0, neck.p) < sq(14) } ?? false
        let mount = who == "ash" ? neck.scaled(V3(1.10, 1, 1)) : neck
        if near, let model = ArtLibrary.shared?[face.rawValue,0] {
            var paint = face.colours(palette)
            paint.hair = palette.hair
            paint.trim = paint.hair*0.8 + V3(0.14,0.09,0.06)
            drawPart((who == "sol" ? rescueHead : nil) ?? model[joint:"head"],mount,paint)
            drawPart(model[joint:face.blinking(time,seed) ? "closed" : "eyes"],mount,paint)
        } else {
            // An uncovered low-detail head under the same hat or glasses.
            // None of the workers acquire headphones or a second hat at LOD 1.
            let low = (who == "rona" || who == "iona" || who == "bev" || who == "mae") ? "walker3" : "walker1"
            drawPart(ArtLibrary.shared?[low,1]?[joint:"head"] ?? fallback, mount, palette)
        }

        let saved = t
        defer { t = saved }
        t = mount.moved(-fallback.pivot)
        switch who {
        case "ash":
            let helmet = rgb(0xffb818)
            let head = t
            t = head.scaled(V3(1.04,1,1.13))
            cylinder(V3(0,1.687,0.006),0.113,0.013,helmet*0.82,16,.paint)
            cylinder(V3(0,1.704,-0.006),0.100,0.034,helmet,16,.paint,top:0.099)
            cylinder(V3(0,1.736,-0.006),0.099,0.032,helmet,16,.paint,top:0.087)
            cylinder(V3(0,1.765,-0.006),0.087,0.028,helmet,16,.paint,top:0.045)
            if near {
                for x: Float in [-0.027,0.027] {
                    beam(V3(x,1.724,0.083),V3(x,1.779,0.034),0.012,helmet*1.07,.paint)
                    beam(V3(x,1.779,0.034),V3(x,1.777,-0.052),0.012,helmet*1.07,.paint)
                }
            }
            t = head
            for side: Float in [-1,1] {
                beam(V3(side*0.004,1.583,0.088), V3(side*0.033,1.574,0.081),0.013,palette.hair,.matte)
                beam(V3(side*0.033,1.574,0.081), V3(side*0.047,1.560,0.074),0.011,palette.hair,.matte)
            }
        case "sol":
            // The beard extends beneath the jaw. A warmer centre and clipped
            // cheeks make its shape readable against the red hood.
            crown(V3(0,1.536,0.053),V3(0.069,0.049,0.055),palette.hair,10,.matte)
            for side: Float in [-1,1] {
                crown(V3(side*0.054,1.556,0.041),V3(0.027,0.050,0.038),palette.hair*0.88,8,.matte)
            }
        case "iona", "bev":
            let cap = rgb(who == "iona" ? 0x617244 : 0x26344a)
            peakedWorkCap(cap)
            if who == "iona" {
                // The plait comes forward over the left collar, tapering
                // towards a dark tie. Keep its lowest links near the neck.
                for i in 0..<8 {
                    let u = Float(i)/7
                    let x = -0.078 - sin(u*pi)*0.026
                    let y = 1.593-u*0.222
                    let z = -0.071+u*0.161
                    let r = mix(0.031,0.017,u)
                    crown(V3(x+0.007*Float(i%2),y,z),V3(r,r*1.44,r),i%2 == 0 ? palette.hair : palette.hair*0.76,7,.matte)
                }
            }
        case "finn":
            if near {
                for i in 0..<8 {
                    let u = Float(i)/7
                    let x = mix(-0.074,0.074,u)
                    let y = 1.732+0.034*sin(pi*u)+0.008*sin(Float(i)*2.3)
                    crown(V3(x,y,0.018+0.026*cos(Float(i)*2)),V3(0.029,0.030,0.040),palette.hair*(i%3 == 0 ? 1.18 : 1),7,.matte)
                }
            }
            contactSpectacles(false)
        case "mae":
            contactSpectacles(true)
        case "rona":
            let wine = rgb(0x9c3037)
            let base = t
            t = base.scaled(V3(1,1,1.13))
            cylinder(V3(0,1.690,-0.008),0.099,0.054,wine*0.8,16,.matte,top:0.101)
            cylinder(V3(0,1.730,-0.008),0.098,0.045,wine,16,.matte,top:0.084)
            cylinder(V3(0,1.770,-0.008),0.084,0.036,wine,16,.matte,top:0.041)
            if near {
                for i in 0..<16 {
                    let f = dir(Float(i)*tau/16)
                    beam(v3(f*0.099+V2(0,-0.008),1.666),v3(f*0.102+V2(0,-0.008),1.713),0.005,wine,.matte)
                }
            }
        default: break
        }
    }

    private func peakedWorkCap(_ ink: V3) {
        let head = t
        defer { t = head }
        t = head.scaled(V3(1,1,1.15))
        cylinder(V3(0,1.687,-0.007),0.098,0.036,ink*0.80,14,.matte)
        cylinder(V3(0,1.721,-0.007),0.098,0.034,ink,14,.matte,top:0.090)
        cylinder(V3(0,1.755,-0.007),0.090,0.034,ink,14,.matte,top:0.060)
        cylinder(V3(0,1.777,-0.007),0.060,0.010,ink,14,.matte,top:0.023)
        // Low, rounded visor. Its front edge dips a little towards the nose.
        t = head.moved(V3(0,1.680,0.101),0,-0.13).scaled(V3(1.24,1,1))
        cylinder(.zero,0.071,0.010,ink*0.76,16,.matte)
    }

    private func contactSpectacles(_ catEye: Bool) {
        let ink = rgb(catEye ? 0x392223 : 0x242022)
        for side: Float in [-1,1] {
            // Keep the eyes visible inside an open frame. The upper corners
            // are upswept on Mae's glasses and square on Finn's.
            let a = V3(side*0.008,1.640,0.098)
            let b = V3(side*0.043,1.644,0.090)
            let c = V3(side*0.072,catEye ? 1.649 : 1.640,0.074)
            let d = V3(side*0.065,1.611,0.075)
            let e = V3(side*0.040,1.600,0.089)
            let f = V3(side*0.013,1.605,0.096)
            let rim = [a,b,c,d,e,f,a]
            for i in 1..<rim.count {
                beam(rim[i-1],rim[i],i<=2 ? 0.008 : 0.0055,ink,.paint)
            }
            beam(c,V3(side*0.091,1.636,-0.023),0.0055,ink,.paint)
        }
        beam(V3(-0.011,1.633,0.098),V3(0.011,1.633,0.098),0.006,ink,.paint)
    }

    func contactArm(_ who: String, _ side: Float, _ upper: ArtPart, _ sleeve: ArtPart,
                    _ chest: Basis, _ pivot: V3, _ paint: ArtPaint, _ time: Float) -> Bool {
        let palm: V3
        let breathe = 0.008*sin(time*1.19)
        switch who {
        case "ash": palm = V3(-side*0.115,1.146+0.036*side,0.213+0.021*side)
        case "mae" where side < 0: palm = V3(-0.102,1.103+breathe,0.223)
        case "sol" where side < 0: palm = V3(-0.121,1.228+breathe,0.170)
        case "iona" where side > 0: palm = V3(0.100,1.101+breathe,0.188)
        case "bev" where side > 0: palm = V3(0.122,1.232+breathe,0.158)
        case "finn" where side < 0: palm = V3(-0.154,0.986,0.128)
        case "rona" where side > 0: palm = V3(0.150,0.993,0.128)
        default: return false
        }
        let torso = chest.moved(-pivot)
        let reach = Reach(upper.pivot,palm,V3(side*0.65,-1,-0.23),length(upper.pivot-sleeve.pivot),0.357,V3(0,0,1))
        drawPart(upper,torso.applied(to:reach.upper),paint)
        drawPart(sleeve,torso.applied(to:reach.lower),paint)
        return true
    }
}
