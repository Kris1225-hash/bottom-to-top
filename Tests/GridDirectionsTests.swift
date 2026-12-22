import Foundation
import simd

extension Assemblies {
    static func miltonParkingDirections()throws {
        let world=Network(),catalog=Catalog(world)
        let boards=MiltonParkingGuide.boards
        let roads:[(V2,V2)]=[
            (V2(5860,8830),V2(0,-1)),
            (V2(5860,8620),V2(-1,0)),
            (MultiStorey.roadLip(.east),V2(-1,0)),
            (MultiStorey.roadLip(.east),V2(-1,0)),
            (MultiStorey.roadLip(.north),V2(0,-1)),
            (MultiStorey.roadLip(.north),V2(0,-1)),
            (ComfortZone.point(0,-23.8),V2(0,1))
        ]
        func require(_ value:Bool,_ message:String)throws {
            if !value {throw GameError.message("Milton direction boards • "+message)}
        }
        try require(roads.count==boards.count,"one surveyed decision per board")
        let protection=[MiltonBoulevards.escape,MultiStorey.footprint.box,ComfortZone.apron]
            + MultiStorey.Portal.allCases.map{MultiStorey.apron($0).box}
        var capacity=[Int](repeating:0,count:3)
        var leastRoad:Float=Float.infinity,leastLap:Float=Float.infinity
        var probes=0
        for (i,b) in boards.enumerated() {
            let hit=world.nearest(b.p)
            try require(world.roads.indices.contains(hit.id),"board \(i+1) has an adjoining road")
            let road=world.roads[hit.id]
            let left = -right(b.travel)
            let turn=b.turn.screen.x
            let point=roads[i].0
            try require(road.code==b.road && dot(right(b.travel),roads[i].1)*turn>0.97
                        && dot(point-hit.pos,b.travel)>12,
                        "board \(i+1) is before its \(road.code) turn and points down the correct road")

            let area=OBB(b.p,V2(b.width,0.25),yawOf(-b.travel))
            let clear=(-4...4).map{j in
                world.edgeDistance(b.p+left*Float(j)*b.width/8)
            }.min() ?? 0
            leastRoad=min(leastRoad,clear)
            try require(clear>2.73 && protection.allSatisfy{$0.penetration(area)<(-0.65)},
                        "board \(i+1) clear of street footways, garage ramps and the jump • \(clear) m")
            let t=Tile(b.p,32)
            let walls=(-1...1).flatMap{j in (-1...1).flatMap{i in catalog.walls[t.offset(i,j)] ?? []}}
            let room=walls.map{-($0.shape.penetration(area))}.min() ?? 100
            try require(room>0.46,"board \(i+1) clear of actual walls and tree trunks • \(room) m")
            let mission=catalog.markers.filter{$0.story>=0}
            let lap=catalog.grid.flatMap(\.trace)
            let distanceToLap=lap.map{distance($0,b.p)}.min() ?? 0
            leastLap=min(leastLap,distanceToLap)
            try require(distanceToLap>14 && mission.allSatisfy{distance($0.p,b.p)>5.4} &&
                        CairnSheets.sites.allSatisfy{$0.pad.penetration(area)<(-0.40)},
                        "board \(i+1) clear of both laps, neighbourhood actors and Cairn covers")

            let m=Mesh()
            let sentinel=Basis(v3(V2(-119,194),25),-1.4)
            m.t=sentinel
            let pitch:Float=4
            m.miltonDirectionBoard(b,ground:{catalog.groundMesh($0,pitch)},lod:0)
            try require(m.t.p==sentinel.p && m.t.z==sentinel.z,
                        "board \(i+1) restores its incoming basis")
            let headline=b.dealer ? "Comfort Zone":"Meridian"
            guard let label=m.labels.first(where:{$0.text==headline}) else {
                throw GameError.message("Milton direction boards • missing \(headline)")
            }
            try require(m.labels.contains{$0.text==b.code} && dot(xz(label.f),-b.travel)>0.99,
                        "board \(i+1) facing the approach")
            let turns=[b.turn]+(b.extra.map{[$0.1]} ?? [])
            for direction in turns {
                let forwards=unit(cross(label.f,label.top))*direction.screen.x+up*direction.screen.y
                let across=unit(cross(forwards,label.f))
                let arrow=stride(from:0,to:m.v.count,by:3).contains { k in
                    let v=m.v[k...k+2]
                    guard v.first?.mat==Paint.reflectiveInk.rawValue else {return false}
                    let points=v.map(\.pos).sorted{dot($0,forwards)<dot($1,forwards)}
                    let a=points[0],b=points[1],c=points[2]
                    let d=c-(a+b)*0.5
                    return abs(dot(a-b,forwards))<0.002 && abs(dot(d,across))<0.003 &&
                        abs(dot(a-b,across))>0.19 && dot(d,forwards)>0.175 &&
                        abs(a.y-label.pos.y)>0.33
                }
                try require(arrow,"board \(i+1) physical arrow faces \(direction)")
            }
            // Driver-eye sight lines at speed. Use the real lane and a
            // best-case unobstructed traffic gap. Sample static walls at
            // three offsets across the headline and on three approach frames.
            let direct=dot(hit.f,b.travel)>0
            let station=direct ? hit.along:road.meters-hit.along
            let tangent=unit(cross(label.f,up))
            for d:Float in [18,24,32] {
                let lane=road.sample(station-d,reverse:!direct,offset:-road.style.lane)
                let eye=v3(lane.p,world.contactY(lane.p)+1.38)
                let delta=label.pos-eye
                let ahead=dot(lane.f,xz(delta))
                let viewX=abs(dot(right(lane.f),xz(delta)))
                let rise=abs(delta.y)
                let pixelHeight=min(label.size.y,label.size.x/(Float(label.text.count)*0.68))*900/ahead
                for shift:Float in [-0.60,0,0.60] {
                    let target=label.pos+tangent*shift
                    let distance=max(1,length(eye-target)),count=Int(ceil(distance/0.34))
                    var blocker:Wall?
                    let occluded=(1..<count).contains { step in
                        let q=lerp(eye,target,Float(step)/Float(count))
                        let walls=catalog.walls[Tile(xz(q),32)] ?? []
                        blocker=walls.first{
                            $0.shape.distanceTo(xz(q))<0 && q.y>$0.base && q.y<$0.base+$0.maxHeight
                        }
                        return blocker != nil
                    }
                    try require(ahead>10 && viewX/ahead<0.83 && rise/ahead<0.34 &&
                                pixelHeight>6 && !occluded,
                                "board \(i+1) at \(d) m, shift \(shift) • \(pixelHeight) px • \(String(describing:blocker))")
                    probes+=1
                }
            }
            for lod in 0...2 {
                let m=Mesh()
                m.miltonDirectionBoard(b,ground:{catalog.groundMesh($0,pitch)},lod:lod)
                let glyphs=m.labels.reduce(0){$0+2*$1.text.filter{$0 != " "}.count}
                let triangles=m.v.count/3+glyphs
                capacity[lod]+=triangles
                try require(triangles<200 && m.lamps.isEmpty,"board \(i+1) LOD \(lod) budget • \(triangles)")
            }
        }
        let strip=Mesh()
        strip.miltonCarrierAlignment()
        let line=strip.v
        try require(line.count>=60 && line.count<120 && line.allSatisfy {vert in
            let p=vert.pos
            return abs(p.z-CabJump.centre.y)<1 && p.x<(CabJump.centre.x+CabJump.toe-2) &&
                MultiStorey.slabs.contains {
                    $0.rect.contains(xz(p),0.002) && abs(p.y-$0.top(xz(p))-0.014)<0.002
                }
        },"carrier tape sits flush, centred and fully short of the skid")
        for mouth in MiltonDrivewayArt.mouths {
            let hit=world.nearest(mouth.lip)
            try require(world.roads.indices.contains(hit.id),"\(mouth.code) has a frontage")
            let road=world.roads[hit.id]
            let side=hit.side<0 ? Float(-1):1
            let m=Mesh(),far=Mesh()
            let segments=zip(road.points,road.points.dropFirst())
            for (i,(a,b)) in segments.enumerated() where world.surface(road,i).walk {
                _=MiltonDrivewayArt.walk(m,network:world,road:road,a:a,b:b,side:side,lift:road.surfaceLift,
                                         foot:V3(repeating:0.6),kerb:V3(repeating:0.7))
                _=MiltonDrivewayArt.walk(far,network:world,road:road,a:a,b:b,side:-side,lift:road.surfaceLift,
                                         foot:V3(repeating:0.6),kerb:V3(repeating:0.7))
            }
            let touch=m.v.filter{$0.mat==Paint.road.rawValue}
            let flags=m.v.filter{$0.mat==Paint.paving.rawValue}
            try require(road.code==mouth.code && far.v.isEmpty && flags.count>=12 && touch.count>=6,
                        "\(mouth.code) has a dropped kerb on its approach side")
            try require(flags.allSatisfy{abs(dot(xz($0.pos)-mouth.lip,hit.f))>=mouth.half-0.003},
                        "\(mouth.code) flags stay outside the wheel path")
            try require(touch.allSatisfy{ v in
                let p=xz(v.pos),edge=world.edgeDistance(p)
                let target=edge < -0.17 ? world.asphalt(p,road.surfaceLift+0.003).y:mouth.lipY
                return edge >= -0.342 && edge<0.002 && abs(v.pos.y-target)<0.001
            },"\(mouth.code) seam follows the existing apron lip")
            let at=mouth.lip+right(hit.f)*side*0.02
            try require(abs(catalog.contactY(at)-mouth.lipY)<0.006,
                        "\(mouth.code) painted lip meets the existing contact plane")
        }
        print("PASS • \(boards.count) public boards, \(probes) lane sight rays • road \(leastRoad) m, lap \(leastLap) m • triangles \(capacity)")
    }
}
