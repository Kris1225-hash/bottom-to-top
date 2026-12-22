import Foundation
import simd

private enum FloorAudit {
    struct Peak {
        var value: Float = 0
        var beat: Double = 0
        var dancer = 0
        var context=""
        mutating func add(_ x: Float, _ at: Double, _ who: Int, _ whereFrom:String="") {
            if x > value {value=x;beat=at;dancer=who;context=whereFrom}
        }
        var description: String {String(format:"%.0f mm (%d @ %.2f %@)",value*1000,dancer,beat,context)}
    }

    struct Bounds {
        var lo=V3(repeating:.infinity),hi=V3(repeating:-.infinity)
        mutating func add(_ p: V3) {lo=simd_min(lo,p);hi=simd_max(hi,p)}
        func inside(_ p: V3) -> Float {simd_min(p-lo,hi-p).min()}
    }

    struct Part {
        let pivot: V3
        let hull: [V3]
        let sole: [V3]
        init(_ part: ArtPart) {
            pivot=part.pivot
            let points=part.pieces.flatMap { $0.faces.flatMap { [$0.a,$0.b,$0.c] } }
            var tips=[V3]()
            // Use actual support vertices along 26 mesh-local directions.
            for x:Float in [-1,0,1] {
                for y:Float in [-1,0,1] {
                    for z:Float in [-1,0,1] {
                        let axis=V3(x,y,z)
                        if axis == .zero {continue}
                        if let top=points.max(by:{dot($0,axis)<dot($1,axis)}), !tips.contains(top) {tips.append(top)}
                    }
                }
            }
            hull=tips
            let floor=points.lazy.map(\.y).min() ?? 0
            var tread=[V3]()
            for p in points where p.y < floor+0.014 {
                if !tread.contains(p) {tread.append(p)}
            }
            sole=tread
        }
    }

    struct Person {
        let parts: [Part]
        let left,right: [V3]
        let joints: [(Int,Int,V3)]
        init(_ model: ArtModel) throws {
            let order=DanceFloor.joints
            var pieces=[Part]()
            for joint in order {
                guard let p=model.parts.first(where:{$0.name==joint.rawValue}) else {
                    throw GameError.message("Floor mesh missing \(joint.rawValue)")
                }
                let part=Part(p)
                guard !part.hull.isEmpty else {throw GameError.message("Floor mesh has an empty joint")}
                pieces.append(part)
            }
            parts=pieces
            left=pieces[order.firstIndex(of:.shoeL)!].sole
            right=pieces[order.firstIndex(of:.shoeR)!].sole
            let links: [(DanceFloor.Joint,DanceFloor.Joint)]=[
                (.body,.thighL),(.body,.thighR),(.torso,.head),(.torso,.armL),(.torso,.armR),
                (.armL,.forearmL),(.armR,.forearmR),(.thighL,.shinL),(.thighR,.shinR),
                (.shinL,.shoeL),(.shinR,.shoeR)
            ]
            joints=links.map { a,b in
                let i=order.firstIndex(of:a)!,j=order.firstIndex(of:b)!
                return (i,j,pieces[j].pivot-pieces[i].pivot)
            }
        }
    }

    struct Room {
        let desk: Bounds
        let stage: Bounds
        let speakers: [Bounds]
        init(_ library: ArtLibrary) throws {
            func bounds(_ name: String, _ at: Basis) throws -> Bounds {
                guard let model=library[name,0] else {throw GameError.message("Floor obstacle asset missing \(name)")}
                var box=Bounds()
                for p in model.parts {
                    for batch in p.pieces {
                        for face in batch.faces {
                            box.add(at.at(p.pivot+face.a));box.add(at.at(p.pivot+face.b));box.add(at.at(p.pivot+face.c))
                        }
                    }
                }
                return box
            }
            let hall=Platers.basis
            desk=try bounds("frontmix",Basis(hall.localPoint(Platers.console.p)))
            stage=try bounds("bandstand",Basis(hall.localPoint(Platers.stage.p)))
            speakers=try [-1 as Float,1].map {try bounds("stackbox",Basis(V3(7.86*$0,0,-3.38),-0.074*$0))}
        }
    }

    struct Measures {
        var finite=0, joint=Peak(), floor=Peak(), patch=Peak(), anchorPatch=Peak(), torsoPatch=Peak()
        var byPatch=Array(repeating:Peak(),count:DanceFloor.patches.count)
        var foyer=Peak(), lane=Peak(), stageWings=Peak(), desk=Peak(), stage=Peak(), speaker=Peak()
        var headOverlap=Peak(), coreOverlap=Peak(), partnerCore=Peak(), partnerHead=Peak()
        var handMatches=Set<Int>()
        var props=0
        var sampleCount=0
    }

    static func finite(_ b: Basis, _ scale: Float) -> Bool {
        let axes=[b.x,b.y,b.z]
        return b.p.x.isFinite && b.p.y.isFinite && b.p.z.isFinite &&
            axes.allSatisfy{abs(length_squared($0)-scale*scale)<0.002} &&
            abs(dot(b.x,b.y))<0.001 && abs(dot(b.y,b.z))<0.001 && abs(dot(b.z,b.x))<0.001 &&
            dot(cross(b.x,b.y),b.z)>0.99*scale*scale*scale
    }

    static func palms(_ p: DanceFloor.Pose) -> (V3,V3) {
        (p.forearmL.at(V3(-0.012,-0.345,0.05)), p.forearmR.at(V3(0.012,-0.345,0.05)))
    }

    static func distance(_ a: DanceFloor.Pose, _ b: DanceFloor.Pose) -> Float {
        DanceFloor.joints.reduce(Float.zero) { error,j in
            let x=a[j],y=b[j]
            return max(error,length(x.p-y.p),length(x.x-y.x),length(x.y-y.y),length(x.z-y.z))
        }
    }

    static func sample(_ poses: [DanceFloor.Pose], _ people: [Person], _ room: Room,
                       _ beat: Double, _ scene:String, _ m: inout Measures) {
        let crowd=DanceFloor.cast, patches=DanceFloor.patches
        m.sampleCount += poses.count
        var chest=[V3](),head=[V3]()
        for (i,p) in poses.enumerated() {
            let d=crowd[i],asset=people[d.skin%4],patch=patches[d.patch]
            let transforms=DanceFloor.joints.map{p[$0]}
            var ok=transforms.allSatisfy{finite($0,d.height)}
            if p.prop != .none {
                m.props += 1
                let hands=palms(p)
                ok = ok && finite(p.hand,d.height) && min(length(p.hand.p-hands.0),length(p.hand.p-hands.1))<0.024
            }
            if !ok {m.finite += 1}
            for (a,b,off) in asset.joints {
                m.joint.add(length(transforms[a].at(off)-transforms[b].p),beat,i)
            }
            let contact=palms(p)
            for anchor in [p.shoeL.p,p.shoeR.p,contact.0,contact.1] {
                m.anchorPatch.add(length(xz(anchor)-patch.centre)-patch.radius,beat,i,scene)
            }
            let c=p.torso.at(V3(0,0.24,0)); chest.append(c)
            head.append(p.head.at(V3(0,0.12,-0.012)))
            m.torsoPatch.add(length(xz(c)-patch.centre)-patch.radius,beat,i)
            // Foyer and exit are pedestrian spaces. A passing hand by the
            // edge is different from standing or putting a foot in the lane.
            for anchor in [c,p.shoeL.p,p.shoeR.p] {
                if anchor.z>0.65 {m.lane.add(1.57-abs(anchor.x),beat,i)}
                m.lane.add(anchor.x-12,beat,i)
            }
            for (j,part) in asset.parts.enumerated() {
                let transform=transforms[j]
                for local in part.hull {
                    let v=transform.at(local)
                    m.floor.add(-v.y,beat,i)
                    let spill=length(xz(v)-patch.centre)-patch.radius
                    if spill > m.patch.value {m.patch.add(spill,beat,i,scene+"/"+DanceFloor.joints[j].rawValue)}
                    if spill > m.byPatch[d.patch].value {
                        m.byPatch[d.patch].add(spill,beat,i,scene+"/"+DanceFloor.joints[j].rawValue)
                    }
                    m.foyer.add(max(abs(v.x)-14.48,v.z-6.78),beat,i)
                    m.stageWings.add(-2.55-v.z,beat,i)
                    m.stage.add(room.stage.inside(v),beat,i)
                    m.desk.add(room.desk.inside(v),beat,i)
                    for box in room.speakers {m.speaker.add(box.inside(v),beat,i)}
                }
            }
        }
        for i in poses.indices {
            let a=crowd[i].partner
            if a>i {
                let p=palms(poses[i]),q=palms(poses[a])
                let gap=min(length(p.0-q.0),length(p.0-q.1),length(p.1-q.0),length(p.1-q.1))
                if gap<0.12 {m.handMatches.insert(i)}
            }
            for j in poses.indices where j>i {
                // Handholding, elbows, dips and hugs are allowed. Reject only
                // very deep torso/head overlap, and give partners room to hug.
                let nc=length(chest[i]-chest[j]), nh=length(head[i]-head[j])
                if j==a {
                    m.partnerCore.add(0.19-nc,beat,i,scene)
                    m.partnerHead.add(0.13-nh,beat,i,scene)
                }
                else {m.coreOverlap.add(0.27-nc,beat,i);m.headOverlap.add(0.16-nh,beat,i)}
            }
        }
    }

    // A common sole vertex near the boards in two adjacent samples can anchor
    // a foot even when the ankle moves, as with a genuine toe or heel turn.
    static func slip(_ a: Basis, _ b: Basis, _ sole: [V3]) -> Float? {
        guard abs(a.p.y-b.p.y)<0.007 else {return nil}
        var drift=Float.infinity
        for local in sole {
            let x=a.at(local),y=b.at(local)
            if max(abs(x.y),abs(y.y))<0.018 && abs(x.y-y.y)<0.004 {
                drift=min(drift,length(xz(x-y)))
            }
        }
        return drift.isFinite ? drift : nil
    }
}

extension Assemblies {
    static func floorTests() throws {
        typealias A=FloorAudit
        let cast=DanceFloor.cast,patches=DanceFloor.patches
        let library=try ArtLibrary.bundled.get()
        guard cast.count==44,patches.count==17,DanceFloor.joints.count==13 else {
            throw GameError.message("Floor cast, patch or pivot count changed")
        }
        let declared=patches.flatMap(\.dancers)
        guard declared==Array(cast.indices) else {throw GameError.message("Floor patches cease to partition the cast")}
        for (i,d) in cast.enumerated() {
            guard patches.indices.contains(d.patch), patches[d.patch].dancers.contains(i),
                  cast.indices.contains(d.partner),d.partner != i,cast[d.partner].partner==i,
                  d.ticket==cast[d.partner].ticket,d.patch==cast[d.partner].patch,
                  d.ticket>0,d.skin>=0,d.height>0.8,d.height<1.2,
                  d.home.x.isFinite,d.home.y.isFinite,d.facing.isFinite,
                  length(d.home-patches[d.patch].centre)<patches[d.patch].radius else {
                throw GameError.message("Invalid floor cast, partner or home at \(i)")
            }
        }
        let room=try A.Room(library)
        for patch in patches {
            let c=patch.centre
            let aisle=V2(max(0,abs(c.x)-1.57),max(0,0.65-c.y))
            guard patch.radius.isFinite,patch.radius>0,
                  length(aisle)>patch.radius,
                  c.x+patch.radius<12, c.y+patch.radius<6.78,
                  c.y-patch.radius > -2.55 else {
                throw GameError.message("Floor patch reservations enter a hall route: "+patch.name)
            }
        }
        let banks=try (0...1).map { lod in
            try (0...3).map { skin in
                guard let model=library["walker\(skin)",lod] else {
                    throw GameError.message("Floor stock missing walker\(skin)/\(lod)")
                }
                return try A.Person(model)
            }
        }
        var errors=[String]()
        func check(_ pass: Bool, _ message: String) {if !pass {errors.append(message)}}
        let clock=Double(118)/60
        let scenes: [(String,DanceFloor.Part,Double,Double)]=[
            ("waiting",.waiting,0,44), ("opening",.song,0,128), ("more",.more,0,20),
            ("encore",.song,288,384), ("after",.after,0,36), ("turns",.song,192,256)
        ]
        let modes: [(String,Float,Bool,Int)]=[
            ("quiet",0,false,0),("mid",0.45,false,1),("full",1,false,0),("again",0.8,true,1)
        ]
        for (label,target,again,lod) in modes {
            var dancer=DanceFloor(again:again)
            var m=A.Measures()
            for (scene,part,start,end) in scenes {
                let count=Int((end-start)*4)
                for n in 0..<count {
                    let beat=start+Double(n)*0.25
                    // First and last parts are reached through the live transition logic.
                    dancer.follow(part,beat:beat,energy:target,dt:Float(0.25/clock))
                    A.sample(cast.indices.map{dancer.pose($0)},banks[lod],room,beat,scene,&m)
                }
            }
            print("Floor • \(label) • \(m.sampleCount) poses • broken basis/prop \(m.finite) • linked pivot \(m.joint.description) • below floor \(m.floor.description) • patch hull \(m.patch.description) • palm or ankle beyond patch \(m.anchorPatch.description) • chest beyond patch \(m.torsoPatch.description)")
            let spills = zip(patches,m.byPatch).filter{$0.1.value>0.025}
            if !spills.isEmpty {
                print("Floor • \(label) • hull past patch "+spills.map{"\($0.0.name) \($0.1.description)"}.joined(separator:"; "))
            }
            print("Floor • \(label) • foyer \(m.foyer.description) lane \(m.lane.description) wings \(m.stageWings.description) stage \(m.stage.description) desk \(m.desk.description) PA \(m.speaker.description)")
            print("Floor • \(label) • torso overlap \(m.coreOverlap.description) head \(m.headOverlap.description) partner torso \(m.partnerCore.description) partner head \(m.partnerHead.description) • hand contact candidates \(m.handMatches.count) • props \(m.props)")
            check(m.finite==0,"\(label) has \(m.finite) nonfinite, unscaled or detached-prop poses")
            check(m.joint.value<0.035,"\(label) tears a model joint \(m.joint.description)")
            check(m.floor.value<0.042,"\(label) floor penetration \(m.floor.description)")
            check(m.patch.value<0.075 && m.anchorPatch.value<0.030 && m.torsoPatch.value<0.015,
                  "\(label) escapes its reserved patch \(m.patch.description) / \(m.anchorPatch.description)")
            check(m.foyer.value<0.04 && m.lane.value<0.035,"\(label) blocks the foyer or aisle \(m.foyer.description) / \(m.lane.description)")
            check(m.stageWings.value<0.045 && m.stage.value<0.03,"\(label) enters the stage or wings \(m.stageWings.description)")
            check(m.desk.value<0.03 && m.speaker.value<0.03,"\(label) intersects the desk or a PA box")
            check(m.coreOverlap.value<0.055 && m.headOverlap.value<0.035 &&
                  m.partnerCore.value<0.045 && m.partnerHead.value<0.028,
                  "\(label) deep cast overlap \(m.coreOverlap.description) / \(m.headOverlap.description) / \(m.partnerCore.description) / \(m.partnerHead.description)")
            if label=="full" {
                check(m.handMatches.count>=4 && m.props>0,"first-night rehearsal misses pair cues or props")
            }
        }

        var peak=A.Peak(), runPeak=A.Peak(), planted=0
        let dt: Float=1/60
        for (_,part,start,_) in scenes {
            var live=DanceFloor()
            live.follow(part,beat:start,energy:1,dt:0)
            var old=cast.indices.map{live.pose($0)}
            var slipped=[Float](repeating:0,count:cast.count*2)
            for tick in 1...240 {
                let beat=start+Double(tick)/60*clock
                live.follow(part,beat:beat,energy:1,dt:dt)
                let now=cast.indices.map{live.pose($0)}
                for i in cast.indices {
                    let asset=banks[0][cast[i].skin%4]
                    let a=old[i],b=now[i]
                    let steps=[A.slip(a.shoeL,b.shoeL,asset.left),A.slip(a.shoeR,b.shoeR,asset.right)]
                    for side in 0...1 {
                        let index=i*2+side
                        if let delta=steps[side] {
                            planted += 1
                            peak.add(delta,beat,i)
                            if delta>0.003 {slipped[index] += delta} else {slipped[index]=0}
                            runPeak.add(slipped[index],beat,i)
                        } else {slipped[index]=0}
                    }
                }
                old=now
            }
        }
        print("Floor • 60 Hz common planted sole samples \(planted) • max one-frame slide \(peak.description) • consecutive slide \(runPeak.description)")
        check(planted>400,"floor lost sustained planted-foot coverage")
        check(peak.value<0.052 && runPeak.value<0.14,
              "floor visible skate carried through stance \(peak.description) / \(runPeak.description)")

        // Normal replay calls are observational and a stable seek settles to
        // the same pose as a history-free contact sheet.
        var live=DanceFloor(again:true)
        live.follow(.waiting,beat:10,energy:0.5,dt:0)
        live.follow(.song,beat:288,energy:0.5,dt:dt)
        let transition=live.pose(0)
        live.follow(.song,beat:288,energy:.nan,dt:.infinity)
        check(A.distance(transition,live.pose(0))<0.00001,"nonfinite cadence or energy disturbs a held pose")
        for n in 1...120 {
            live.follow(.song,beat:288+Double(n)*clock/60,energy:0.5,dt:dt)
        }
        let t=288+120*clock/60
        let settled=cast.indices.map{live.pose($0)}
        for i in cast.indices {
            check(A.distance(settled[i],DanceFloor.still(i,beat:t,energy:0.5,again:true))<0.00002,
                  "dancer \(i) cannot seek to stable contact sheet")
        }
        live.focus=V2(-3,1);live.attention=0.92
        let turned=cast.indices.map{live.pose($0)}
        check(zip(settled,turned).contains{length($0.head.z-$1.head.z)>0.04},"audience focus never moves a head")
        check(zip(settled,turned).allSatisfy {
            length($0.shoeL.p-$1.shoeL.p)<0.00002 && length($0.shoeR.p-$1.shoeR.p)<0.00002
        },"audience focus drags feet")

        guard errors.isEmpty else {
            for error in errors {print("FAIL • Floor • "+error)}
            throw GameError.message("Floor • \(errors.count) checks failed")
        }
        print("PASS • Floor • 44 dancers, real LOD meshes, staged transitions, plant contacts and hall clearance")
    }
}
