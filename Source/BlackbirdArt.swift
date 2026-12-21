import simd

private enum SalvageSign {
    // Lot carries the workshop name, while the job board uses the site ID.
    static let depotForWorkshop = [
        "TIN CAN": "shop0", "RED SOIL": "shop1", "PIT LANE": "shop4",
        "THE BOTHY": "shop8", "LAST FUEL": "shop10"
    ]
    static let iron = rgb(0x26343b)
    static let enamel = rgb(0x17242b)
    static let brass = rgb(0xb47a3a)
    static let amber = rgb(0xffb84c)

    // The beak, split tail and stepped flight feathers form a single stencil.
    static let outline: [V2] = [
        V2(-0.48, 0.44), V2(-0.21, 0.38), V2(0.05, 0.26), V2(0.16, 0.14),
        V2(0.21, 0.25), V2(0.30, 0.31), V2(0.40, 0.29), V2(0.46, 0.20),
        V2(0.58, 0.10), V2(0.43, 0.08), V2(0.36, 0.04), V2(0.31, -0.10),
        V2(0.17, -0.21), V2(0.00, -0.25), V2(-0.46, -0.44), V2(-0.38, -0.29),
        V2(-0.59, -0.36), V2(-0.25, -0.15), V2(-0.15, -0.07), V2(-0.40, 0.02),
        V2(-0.25, 0.03), V2(-0.54, 0.17), V2(-0.38, 0.14), V2(-0.62, 0.31), V2(-0.38, 0.21)
    ]
    static let facets = [
        (24, 0, 1), (24, 1, 2), (24, 2, 3), (3, 4, 5), (3, 5, 6), (3, 6, 7),
        (3, 7, 8), (3, 8, 9), (24, 3, 9), (24, 9, 10), (24, 10, 11), (24, 11, 12),
        (24, 12, 13), (13, 14, 15), (15, 16, 17), (13, 15, 17), (13, 17, 18),
        (24, 13, 18), (18, 19, 20), (24, 18, 20), (20, 21, 22), (24, 20, 22), (22, 23, 24)
    ]
}

extension Mesh {
    func salvageFront(_ lot: Lot, _ root: Basis) {
        guard lot.kind == .garage, let depot = SalvageSign.depotForWorkshop[lot.sign],
              Blackbird.depots.contains(depot) else { return }
        let previous = t
        defer { t = previous }
        let scale = lot.size / V3(15, 5, 8)
        let service = root.scaled(scale)
        t = service

        // The feet sink through the front roof slope. The low sign clears the
        // roof edge from the forecourt without covering the original name bar.
        for x: Float in [-4.18, 4.18] {
            box(V3(x, 5.58, 3.38), V3(0.15, 0.63, 0.23), SalvageSign.iron, .metal)
            if lod == 0 {
                beam(V3(x, 5.56, 2.74), V3(x, 6.11, 3.37), 0.077, SalvageSign.iron, .metal)
            }
        }
        box(V3(0, 6.20, 3.44), V3(10.52, 1.37, 0.20), SalvageSign.iron, .metal)
        box(V3(0, 6.20, 3.54), V3(10.34, 1.21, 0.04), SalvageSign.brass, .metal)
        box(V3(0, 6.20, 3.565), V3(10.21, 1.09, 0.025), SalvageSign.enamel, .sign)
        box(V3(3.84, 6.20, 3.59), V3(2.32, 1.065, 0.038), SalvageSign.amber, .lightbox)
        salvageBird(V3(3.84, 6.20, 3.622), V2(1.52, 0.98))

        if lod < 2 {
            label("BLACKBIRD SALVAGE", V3(-1.18, 6.32, 3.602),
                  V2(7.38 * scale.x, 0.62 * scale.y), 0xffe0a4, 0)
            box(V3(-1.19, 5.98, 3.593), V3(7.40, 0.028, 0.026), SalvageSign.amber, .lightbox)
            label("VEHICLE DISMANTLERS   /   USED PARTS", V3(-1.18, 5.83, 3.603),
                  V2(7.34 * scale.x, 0.20 * scale.y), 0xe6d9c0, 0)
        }
        guard lod == 0 else { return }

        // The side glazing stops at Z 2.0. Enamel signs on the front returns
        // are visible from the road before the driver turns into the yard.
        for side: Float in [-1, 1] {
            t = service.moved(V3(side * 7.50, 2.64, 3.08), side * pi / 2)
            box(V3(0, 0, 0.035), V3(1.40, 1.68, 0.090), SalvageSign.iron, .metal)
            box(V3(0, 0, 0.079), V3(1.32, 1.59, 0.032), SalvageSign.brass, .paint)
            box(V3(0, 0.27, 0.10), V3(1.22, 0.94, 0.015), SalvageSign.amber, .paint)
            box(V3(0, -0.47, 0.10), V3(1.22, 0.43, 0.015), SalvageSign.enamel, .sign)
            salvageBird(V3(0, 0.27, 0.119), V2(0.88, 0.91))
            label("PARTS", V3(0, -0.47, 0.123), V2(1.08 * scale.z, 0.24 * scale.y), 0xffe0a4, 0)
        }
        t = service
        salvageWorkshopFittings(scale)
    }

    private func salvageBird(_ centre: V3, _ size: V2) {
        // Positive x on the model faces left to a viewer outside the workshop.
        func point(_ p: V2, _ offset: Float = 0) -> V3 {
            return t.at(centre + V3(-p.x * size.x, p.y * size.y, offset))
        }
        let points = SalvageSign.outline.map { point($0) }
        for (a, b, c) in SalvageSign.facets {
            tri(points[a], points[b], points[c], SalvageSign.enamel, .paint)
        }
        guard lod == 0 else { return }
        let wing = rgb(0x3a4a55)
        tri(point(V2(-0.39, 0.33), 0.01), point(V2(-0.04, 0.21), 0.01),
            point(V2(0.12, 0.06), 0.01), wing, .paint)
        tri(point(V2(-0.37, 0.18), 0.01), point(V2(-0.13, 0.10), 0.01),
            point(V2(0.01, -0.01), 0.01), wing, .paint)
        tri(point(V2(0.31, 0.22), 0.01), point(V2(0.39, 0.20), 0.01),
            point(V2(0.35, 0.16), 0.01), SalvageSign.amber, .paint)
    }

    private func salvageWorkshopFittings(_ scale: V3) {
        // The wall-mounted air line sits on the solid jamb left of bay one.
        let x: Float = -6.96
        let zinc = rgb(0x78848a)
        box(V3(x, 1.71, 4.08), V3(0.69, 0.83, 0.20), SalvageSign.iron, .metal)
        box(V3(x, 1.77, 4.18), V3(0.58, 0.64, 0.060), rgb(0x285b60), .paint)
        box(V3(x, 1.95, 4.224), V3(0.36, 0.16, 0.040), rgb(0xd9d4bd), .sign)
        label("AIR", V3(x, 1.95, 4.255), V2(0.29 * scale.x, 0.10 * scale.y), 0x1c2d33, 0)
        let dial = t.at(V3(x, 1.68, 4.204))
        let bezel = t.at(V3(x, 1.68, 4.252))
        let face = t.at(V3(x, 1.68, 4.267))
        tube(dial, bezel, t.x, -t.y, 0.096, 0.096, zinc, 10, .metal, true)
        tube(bezel - t.z * 0.01, face, t.x, -t.y, 0.075, 0.075, rgb(0xe1d9ba), 10, .paint, true)
        beam(V3(x, 1.68, 4.278), V3(x - 0.044, 1.73, 4.278), 0.014, rgb(0x9d3127), .paint)

        let hose = [V3(x + 0.13, 1.43, 4.18), V3(x + 0.24, 1.27, 4.20), V3(x + 0.26, 0.94, 4.20),
                    V3(x + 0.15, 0.73, 4.20), V3(x - 0.05, 0.69, 4.20), V3(x - 0.22, 0.80, 4.20),
                    V3(x - 0.25, 1.00, 4.20), V3(x - 0.18, 1.18, 4.20)]
        for (a, b) in zip(hose, hose.dropFirst()) {
            beam(a, b, 0.04, rgb(0x292a29), .rubber)
        }
        box(V3(x - 0.18, 1.22, 4.20), V3(0.068, 0.12, 0.060), SalvageSign.brass, .metal)

        // Trade counter plaque and its hooded light, above the office window.
        box(V3(6.22, 2.94, 4.040), V3(1.82, 0.49, 0.11), SalvageSign.iron, .metal)
        box(V3(6.22, 2.94, 4.102), V3(1.70, 0.39, 0.030), SalvageSign.enamel, .sign)
        label("TRADE COUNTER", V3(6.22, 2.94, 4.135), V2(1.60 * scale.x, 0.18 * scale.y), 0xffe0a4, 0)
        box(V3(6.22, 3.27, 4.109), V3(1.87, 0.14, 0.27), SalvageSign.iron, .metal)
        box(V3(6.22, 3.190, 4.164), V3(1.65, 0.025, 0.125), rgb(0xffd28c), .lamp)
    }
}
