import Foundation
import simd

extension Assemblies {
    private static func scoreHands()throws {
        let a=Clyde.hands(at:16),b=Clyde.hands(at:17),c=Clyde.hands(at:96),d=Clyde.hands(at:98)
        guard a.drums.right.on == .crash,a.drums.right.touch==1,a.drums.kick==1,
              a.bass.fret==5,a.bass.string==0,
              b.drums.left.on == .snare,b.drums.right.on == .hat,
              b.drums.left.touch==1,b.drums.right.touch==1,
              c.fiddle.touch==1,c.fiddle.string==2,c.fiddle.finger==0,
              c.guitar.frets==SIMD8<Float>(5,7,5,6,5,5,0,0),
              d.horn.valves==V3(1,1,0) else {
            throw GameError.message("Player misses the Slipway score")
        }
        var last=Clyde.hands(at:0)
        var seen=[Float](repeating:0,count:10),when=seen
        let names=["bass neck","bass pluck","guitar neck","guitar pick","horn valves","fiddle neck","fiddle hand","left stick","right stick","bow tip"]
        let begin=ProcessInfo.processInfo.systemUptime
        for t in 1...384000 {
            let next=Clyde.hands(at:Double(t)*0.001)
            func delta(_ i:Int,_ a:V3,_ b:V3) {
                let d=distance(a,b)
                if !d.isFinite {seen[i] = .infinity}
                if d>seen[i] {seen[i]=d;when[i]=Float(t)/1000}
            }
            delta(0,next.bass.left,last.bass.left);delta(1,next.bass.right,last.bass.right)
            delta(2,next.guitar.left,last.guitar.left);delta(3,next.guitar.right,last.guitar.right)
            delta(4,next.horn.valves*0.016,last.horn.valves*0.016)
            delta(5,next.fiddle.left,last.fiddle.left);delta(6,next.fiddle.right,last.fiddle.right)
            delta(7,next.drums.left.tip,last.drums.left.tip);delta(8,next.drums.right.tip,last.drums.right.tip)
            delta(9,next.fiddle.right+next.fiddle.stick*0.686,last.fiddle.right+last.fiddle.stick*0.686)
            last=next
        }
        for i in seen.indices {print(names[i],String(format:"%.2f mm at beat %.3f",seen[i]*1000,when[i]))}
        guard seen.allSatisfy({$0<0.007}) else {throw GameError.message("Discontinuous instrument stroke")}
        print("PASS • 384,000 hand positions and drum contacts •",ProcessInfo.processInfo.systemUptime-begin,"seconds")
    }
    static func stage() throws {
        try scoreHands()
        struct Peak {
            var value: Float = 0
            var at: Float = 0
            mutating func add(_ sample: Float, _ beat: Float) {
                if sample > value { value = sample; at = beat }
            }
        }
        struct RoleMeasures {
            var hand = [Peak(), Peak()]
            var ankle = [Peak(), Peak()]
            var soles = Peak()
            var pedal = [Peak(), Peak()]
            var shaft = [Peak(), Peak()]
            var armClip = [Peak(), Peak()]
            var stickClip = [Peak(), Peak()]
            var bowGap = Peak()
            var stickGripGap = Peak()
            var stickMin = [Float.infinity, Float.infinity]
            var stickMax = [Float.zero, Float.zero]
            var gripSurface = [Peak(), Peak()]
            var armSpan = [Peak(), Peak()]
        }
        struct Surface {
            let faces: [ArtFace]
            init(_ part: ArtPart) { faces = part.pieces.flatMap(\.faces) }
            init(_ model: ArtModel) {
                faces = model.parts.flatMap { part in
                    part.pieces.flatMap { batch in
                        batch.faces.map { f in
                            ArtFace(a:f.a + part.pivot, b:f.b + part.pivot, c:f.c + part.pivot, n:f.n)
                        }
                    }
                }
            }
            func firstHit(_ start: V3, _ end: V3) -> Float? {
                let ray = end - start
                var best: Float = 1
                for f in faces {
                    let h = cross(ray, f.c - f.a), e = f.b - f.a
                    let d = dot(e, h)
                    if abs(d) < 0.0000001 { continue }
                    let v = start - f.a, u = dot(v, h) / d
                    if u < 0 || u > 1 { continue }
                    let q = cross(v, e), w = dot(ray, q) / d
                    if w < 0 || w + u > 1 { continue }
                    let t = dot(f.c - f.a, q) / d
                    if t >= 0 && t < best { best = t }
                }
                return best < 1 ? best : nil
            }
            func height(_ p: V3, low: Float, high: Float) -> Float? {
                firstHit(V3(p.x, high, p.z), V3(p.x, low, p.z)).map { mix(high, low, $0) }
            }
            func normalGap(_ p: V3, _ axis: V3, span: Float) -> Float? {
                firstHit(p + axis * span, p - axis * span).map { abs((0.5 - $0) * 2 * span) }
            }
        }
        func nearest(_ p: V3, _ a: V3, _ b: V3) -> Float {
            let d = b - a
            return distance(p, a + d * clamp(dot(p-a,d)/max(1e-7,length_squared(d)),0,1))
        }
        let library = try ArtLibrary.bundled.get()
        func model(_ name: String, _ lod: Int) throws -> ArtModel {
            guard let m = library[name,lod], m.triangles > 0 else {
                throw GameError.message("Missing stage asset \(name) LOD \(lod)")
            }
            return m
        }
        var failures = [String]()
        func check(_ pass: Bool, _ message: String) {
            if !pass { failures.append(message) }
        }
        func describe(_ p: Peak) -> String {
            String(format:"%.1f@%.2f",p.value * 1000,p.at)
        }
        let windows: [(String, Range<Int>, Bool)] = [
            ("idle", 0..<384, false),
            ("opening", 0..<3072, true),
            ("encore", 6912..<9216, true)
        ]
        let deck = Surface(try model("bandstand", 0))
        let joints = Set(["body","torso","head","armL","armR","forearmL","forearmR",
                          "thighL","thighR","shinL","shinR","shoeL","shoeR"])
        for lod in [0, 1] {
            let bow = try model("boxbow", lod)
            check(bow.parts.count == 1 && bow.parts[0].pivot == .zero, "bow origin")
            for role in PlayerRole.allCases {
                let actor = try model(role.name, lod)
                guard Set(actor.parts.map(\.name)) == joints else {
                    throw GameError.message("Joint map changed for \(role.name)/\(lod)")
                }
                let shape = Surface(try model(role.instrument, lod))
                let shoes = ["shoeL","shoeR"].map { id in
                    actor[joint:id].pieces.flatMap { $0.faces.flatMap { [$0.a, $0.b, $0.c] } }
                }
                let shoeSurfaces = ["shoeL","shoeR"].map { Surface(actor[joint:$0]) }
                // The venue's bandstand model is positioned at Platers.stage.
                // Convert the musician frame to the bandstand frame for floor queries.
                let stand = role.stand
                let onDeck = Platers.stage.localPoint(stand.p)
                let floor = deck.height(onDeck, low: 0.4, high: 0.91)
                check(floor != nil, "\(role.name) has an actual deck under the root")
                let pedals = [V3(-0.28,0,0.626),V3(0.14,0,0.660)]
                let heights = pedals.map { shape.height($0,low:0.02,high:0.19) }
                if role == .drums {
                    check(heights.allSatisfy { $0 != nil }, "rafferty's shipped kit has both treadles")
                }
                for (name, samples, playing) in windows {
                    var m = RoleMeasures()
                    for sample in samples {
                        let beat = Float(sample) / 24
                        let energy: Float = playing ? 0.5 + 0.5*cos(beat*tau/32) : 0.124
                        let score = BandMeasure(beat,energy,playing)
                        let pose = StagePose(role,score)
                        for i in 0...1 {
                            let left = i == 0, side: Float = left ? -1 : 1
                            let arm = pose.arm(actor,left), leg = pose.leg(actor,left)
                            let aim = left ? pose.left : pose.right
                            let fist = arm.lower.at(V3(-0.003*side,-0.343,0.042))
                            let ankle = left ? pose.legL : pose.legR
                            m.hand[i].add(distance(fist,aim),beat)
                            m.ankle[i].add(distance(leg.end,ankle),beat)
                            let handSpan = distance(arm.upper.p,aim)
                            let armLength = distance(arm.upper.p,arm.lower.p) + distance(arm.lower.p,arm.end)
                            m.armSpan[i].add(max(0,handSpan - armLength),beat)
#if ORIGINAL_STAGE
                            let shoe = pose.shoe(leg,left,score)
#else
                            let shoe = pose.shoe(leg,left)
#endif
                            if role == .drums {
                                let endpoint = left ? score.nearTip : score.farTip
                                let stickGrip = arm.lower.at(V3(0,-0.343,0.042))
                                let stick = pose.drumstick(arm,endpoint)
                                let length = distance(stick.base,stick.tip)
                                m.stickMin[i] = min(m.stickMin[i],length)
                                m.stickMax[i] = max(m.stickMax[i],length)
                                m.stickGripGap.add(nearest(stickGrip,stick.base,stick.tip),beat)
                                if sample % 6 == 0 {
                                    if let hit = shape.firstHit(stick.base,stick.tip) {
                                        m.stickClip[i].add((1-hit)*length,beat)
                                    }
                                    let below = pedals[i], above = below + V3(0,0.31,0)
                                    if let pedalY = heights[i],
                                       let t = shoeSurfaces[i].firstHit(shoe.localPoint(below),shoe.localPoint(above)) {
                                        m.pedal[i].add(abs(t*above.y-pedalY),beat)
                                    } else {
                                        m.pedal[i].add(0.10,beat)
                                    }
                                    if let shinHit = shape.firstHit(leg.lower.p,leg.end) {
                                        m.shaft[i].add((1-shinHit)*distance(leg.lower.p,leg.end),beat)
                                    }
                                }
                            } else if let floor {
                                let low = shoes[i].reduce(Float.infinity) { min($0,shoe.at($1).y) }
                                m.soles.add(abs(stand.p.y-Platers.stage.p.y + low-floor),beat)
                            }
                            if sample % 6 == 0 {
                                let root = pose.axe
                                let start = root.localPoint(arm.lower.p)
                                let close = root.localPoint(lerp(arm.lower.p,fist,0.8))
                                if let hit = shape.firstHit(start,close) {
                                    m.armClip[i].add((1-hit)*distance(start,close),beat)
                                }
                                // Vertical distance to shipped triangles at each hand grip.
                                // Fingers can wrap or swipe outside the projected silhouette.
                                if role == .bass || role == .rhythm || role == .fiddle {
                                    let instrumentGrip = root.localPoint(fist)
                                    if let gap = shape.normalGap(instrumentGrip,V3(0,0,1),span:0.10) {
                                        m.gripSurface[i].add(gap,beat)
                                    }
                                }
                            }
                        }
                        if let stick = pose.stick {
                            let a = stick.at(V3(0.020,0,-0.0246)), b = stick.at(V3(0.650,0,-0.0251))
                            let position = pose.axe.localPoint(stick.p).x
                            let strings = [(Float(0.0165),Float(-0.005)),(0.0055,-0.001),
                                           (-0.0055,-0.001),(-0.0165,-0.005)]
                            let gap = strings.map {
                                nearest(pose.axe.at(V3(position,$0.0,$0.1)),a,b)
                            }.min() ?? .infinity
                            // The bow clears all four strings by 4 cm during a rest.
                            let requestedLift:Float=(1-score.hands.fiddle.touch)*0.040
                            m.bowGap.add(abs(gap-requestedLift),beat)
                        }
                    }
                    let hand=m.hand.map(describe).joined(separator:"/")
                    let ankle=m.ankle.map(describe).joined(separator:"/")
                    let reach=m.armSpan.map(describe).joined(separator:"/")
                    let clips=m.armClip.map(describe).joined(separator:"/")
                    let surface=m.gripSurface.map(describe).joined(separator:"/")
                    let tag="\(role.name) lod\(lod) \(name)"
                    print("Stage • \(tag) • hand \(hand) ankle \(ankle) extended \(reach) forearm strike \(clips) grip-surface \(surface) sole \(describe(m.soles))")
                    check(m.hand.allSatisfy{$0.value < 0.040},"\(tag) hand detaches from its playing target \(hand)")
                    check(m.ankle.allSatisfy{$0.value < 0.015},"\(tag) ankle misses planted foot target \(ankle)")
                    check(m.soles.value < 0.024,"\(tag) sole misses stage deck \(describe(m.soles))")
                    check(m.armClip.allSatisfy{$0.value < 0.025},"\(tag) forearm crosses instrument away from grip \(clips)")
                    if role == .drums {
                        let sizes = (0...1).map { i in
                            String(format:"%.0f–%.0f",m.stickMin[i]*1000,m.stickMax[i]*1000)
                        }.joined(separator:"/")
                        let clip = m.stickClip.map(describe).joined(separator:"/")
                        let pedal = m.pedal.map(describe).joined(separator:"/")
                        let shin = m.shaft.map(describe).joined(separator:"/")
                        print("Stage • \(tag) • stick length \(sizes) premature kit hit \(clip) pedal gap \(pedal) shin strike \(shin) shaft at grip \(describe(m.stickGripGap))")
                        check((0...1).allSatisfy{m.stickMax[$0]-m.stickMin[$0]<0.025},
                              "\(tag) drumsticks change length while held \(sizes)")
                        check(m.pedal.allSatisfy{$0.value < 0.025},"\(tag) soles leave or cross treadles \(pedal)")
                        check(m.shaft.allSatisfy{$0.value < 0.015},"\(tag) shin crosses kit \(shin)")
                        check(m.stickClip.allSatisfy{$0.value < 0.028},"\(tag) premature stick collision \(clip)")
                        check(m.stickGripGap.value < 0.009,"\(tag) hand misses carried stick")
                    }
                    if role == .fiddle {
                        print("Stage • \(tag) • bow height error above nearest string \(describe(m.bowGap))")
                        check(m.bowGap.value < 0.016,"\(tag) bow misses its played string or fails to lift during a rest")
                    }
                }
            }
        }
        if !failures.isEmpty {
            for failure in failures { print("FAIL • Stage • " + failure) }
            throw GameError.message("Stage • \(failures.count) checks failed")
        }
        print("PASS • Stage • rig, standing contacts, percussion and bow")
    }
}
