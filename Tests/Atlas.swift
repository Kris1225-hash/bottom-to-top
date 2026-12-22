import Foundation
import simd
@main struct AtlasTest {

    static func market(_ c:Catalog) {
        var points=0,sills=0
        var maxRise:Float=0,minFloor=Float.infinity,maxFloor:Float = -100
        // Swept wide couriers, both directions and slightly off-centre.
        func cross(_ a:V2,_ b:V2,_ label:String) {
            var y=c.contactY(a)
            let n=Int(ceil(20*distance(a,b)))
            for i in 0...n {
                let p=lerp(a,b,Float(i)/Float(n))
                let h=c.contactY(p),delta=abs(h-y)
                if delta>0.091 || length(c.obstruction(p,0.406))>0.001 {
                    print("Blocked hall path",label,"at",p,"height",y,h,"push",c.obstruction(p,0.406))
                    exit(1)
                }
                maxRise=max(maxRise,delta)
                y=h;points+=1
            }
        }
        for side:Float in [-0.166,0,0.166] {
            cross(Coinage.point(-9.5,side),Coinage.point(9.36,side),"cross passage")
            cross(Coinage.point(side,14.5),Coinage.point(side,-6.69),"main aisle")
        }
        for side:Float in [-1,1] {
            cross(Coinage.point(9*side,-5.45),Coinage.point(9*side,11),"alley")
            cross(Coinage.point(1.55*side,10),Coinage.point(1.55*side,-5.4),"arch")
        }
        for i in -37...37 {
            let x=Float(i)*0.18
            for j in -40...40 {
                let q=Coinage.point(x,Float(j)*0.18)
                let h=c.contactY(q)
                guard abs(h-Coinage.level)<0.003,c.paved(q),distance(q,Coinage.point(Coinage.local(q).x,Coinage.local(q).y))<0.001 else {
                    print("hall floor",q,h,Coinage.level);exit(1)
                }
                minFloor=min(minFloor,h);maxFloor=max(maxFloor,h)
                sills+=1
            }
        }
        for p in Coinage.posts {
            precondition(length(c.obstruction(Coinage.point(p.x,p.y),0.32))>0.3)
        }
        for wall in [V2(0,-7.73),V2(-5,7.71),V2(5,7.71),V2(-7.17,-2),V2(7.24,3)] {
            precondition(length(c.obstruction(Coinage.point(wall.x,wall.y),0.32))>0.28)
        }
        for stall in Trader.allCases {
            for side:Float in [-1,1] {
                for x:Float in [-1.56,-1.19,-0.47,0.47,1.19,1.56] {
                    var p=stall.point(x,side>0 ? -1.64:-3.78)
                    for _ in 0..<18 {
                        p-=dir(stall.yaw)*side*0.07
                        p+=c.obstruction(p,0.32)
                    }
                    let z=stall.counter.local(p).y
                    precondition(abs(z-(side>0 ? -1.77:-3.44))<0.003,"shelf collision at \(p) z=\(z)")
                    precondition(length(c.obstruction(p,0.32))<0.002)
                }
            }
        }
        for car in c.vehicles {precondition(Coinage.floor.penetration(car.box)<0)}
        print("PASS • \(points) walking probes around Coinage Market, max 5 cm step \(maxRise) m • \(sills) samples of the floor \(minFloor)...\(maxFloor) m")
    }
    static func northKessock(_ c:Catalog) {
        typealias B=FirthBank
        var probes=0,walk=0
        var high:Float = -100,diff:Float=0,slope:Float=0
        for i in 1..<B.bank.count {
            let a=B.bank[i-1],b=B.bank[i]
            slope=max(slope,abs(b.edge().y-a.edge().y)/(b.s-a.s))
            for j in 0...12 {for band in -8...8 {
                let d=Float(band)*0.393
                let at=lerp(a.edge(d),b.edge(d),Float(j)/12)
                let p=xz(at)
                high=max(high,c.groundMesh(p)-at.y)
                if a.s>4 {diff=max(diff,abs(c.contactY(p)-at.y))}
                // Each lane must admit the full width of the Atlas lorry.
                // Also sweep the full pedestrian width up to each kerb.
                let radius:Float=abs(band)<=5 ? 1.22:0.382
                guard length(c.obstruction(p,radius))+length(c.countryCollision(p,radius))<0.002 else {
                    print("blocked ferry lane",p,band,radius);exit(1)
                }
                probes+=1
            }}
        }
        for z:Float in [-7.1,-4.3,-2,-1.66,0,1.66,2,4,5.6] {
            for i in -856...578 {
                let p=B.point(Float(i)/10,z)
                let r:Float=abs(z)<3 ? 1.28:0.397
                precondition(c.paved(p) && c.groundMesh(p)<c.contactY(p))
                precondition(length(c.obstruction(p,r))+length(c.countryCollision(p,r))<0.002)
                walk+=1
            }
        }
        precondition(B.plots.count==11 && B.lengthOfDrive>250 && diff<0.022 && high < -0.06 && slope<0.13)
        for (i,p) in B.plots.enumerated() {
            for other in B.plots.prefix(i) {precondition(p.footprint.penetration(other.footprint)<(-0.7))}
            precondition(c.vehicles.allSatisfy{$0.box.penetration(p.footprint)<0})
            for x:Float in [-1,0,1] {for z:Float in [-1,0,1] {
                let at=B.point(p.x+x*p.footprint.half.x,p.z+z*p.footprint.half.y)
                precondition(abs(c.contactY(at)-B.level)<0.13 && abs(c.groundMesh(at)-B.level)<0.95)
            }}
        }
        print("PASS • North Kessock • \(probes) road and \(walk) quay probes • highest substrate \(high) m • maximum error \(diff) m • steepest \(slope*100)%")
    }
    static func wayfinding(_ c:Catalog) {
        let w=c.world, map=c.roadGuide, boards=map.signs
        let byID=Dictionary(uniqueKeysWithValues:boards.map{($0.key,$0)})
        precondition(map.index.values.flatMap{$0}.sorted()==Array(boards.indices))
        var count=0,mk=0,minimum:Float = .infinity,gates=0,plates=0,towns=0
        for ring in w.circles {
            for from in 0...3 {
                let reads=w.links[ring.id+RoadGuide.arms[from]]!.filter{!w.roads[$0.id].ring}
                precondition(!reads.isEmpty)
                for (j,ref) in reads.enumerated() {
                    let key=ring.id+"-"+RoadGuide.arms[from]+(j==0 ? "":"-"+String(j+1))
                    let board=byID[key]!
                    guard case .circle(let name,let exits)=board.legend else {fatalError("Expected diagram for "+key)}
                    precondition(!name.isEmpty && exits.count==3 && Set(exits).count>1)
                    // Follow the actual clockwise links from the diagram, picking the
                    // non-ring edge at each exit. Account for the short Grafton bend.
                    var feeder=board.via
                    var at=w.head(board.via)
                    var ahead=w.roads[board.via.id].meters-board.along
                    if at != ring.id+RoadGuide.arms[from] {
                        let options=w.links[at]!.filter{$0.id != board.via.id}
                        precondition(options.count==1)
                        feeder=options[0];at=w.head(feeder);ahead+=w.roads[options[0].id].meters
                    }
                    precondition(feeder==ref.flipped && at==ring.id+RoadGuide.arms[from] && ahead>=13,key)
                    minimum=min(minimum,ahead)
                    for label in exits {
                        at=w.head(w.links[at]!.first{w.roads[$0.id].ring}!)
                        let refs=w.links[at]!.filter{!w.roads[$0.id].ring}.map{w.roads[$0.id].code}
                        precondition(!refs.isEmpty && label.components(separatedBy:" / ")==refs,key+" exit "+label)
                    }
                    count+=1
                    if RoadGuide.grid(ring.center) {mk+=1}
                }
            }
        }
        for (i,b) in boards.enumerated() {
            precondition(map.index[Tile(b.pos)]!.contains(i))
            let route=w.roads[b.via.id]
            for foot in b.feet {
                let h=b.root.y-c.contactY(foot.p)
                precondition(h<1.2 && h > -0.30 && w.edgeDistance(foot.p)>0.88,b.key+" leg")
                precondition(c.vehicles.allSatisfy{$0.box.distanceTo(foot.p)>0.65},b.key+" parking")
            }
            for collider in b.obstacles {
                precondition((c.walls[Tile(collider.p,32)] ?? []).contains{$0.type==8 && $0.shape.p==collider.p})
            }
            let car=b.road(w,min(30,b.along))
            precondition(dot(car.f,b.forward)>0.80 && dot(car.p-b.pos,b.facing)>7,b.key+" faces away")
            switch b.legend {
            case .route(let name,let ref):
                precondition(!name.isEmpty && ref==route.code,b.key)
                towns+=1
            case .circle:break
            case .portal(let name,let ref,let next):
                precondition(!name.isEmpty && !next.isEmpty && name != next && route.style == .motorway && ref==route.code,b.key)
                precondition(c.clearForFoot(b.pos,1.5),b.key+" span")
                gates+=1
            case .county(let j):
                precondition(RoadGuide.counties.indices.contains(j))
                plates+=1
            }
        }
        for i in 1..<w.regions.count {
            for direction in ["-n","-s"] {
                let b=byID["boundary-"+String(i)+direction]!
                guard case .county(let j)=b.legend else {fatalError("Expected county plate")}
                precondition(j==(direction=="-n" ? i:i-1))
            }
        }
        precondition(byID["dunnet-head"] != nil && byID["lizard-n"] != nil)
        precondition(count==w.circles.count*4+1 && mk==60 && plates==28 && gates>=26 && towns>=80)
        print("Wayfinding •",boards.count,"panels •",count,"diagrams,",mk,"in Milton Keynes •",minimum,"m minimum advance •",plates,"region plates •",gates,"portals •",towns,"destinations")
    }
    static func main() {
        let w=Network()
        print("main \(Int(w.main.meters)) m, all \(Int(w.roads.reduce(0.0){$0+$1.meters})) m, \(w.roads.count) edges, \(w.nodes.count) nodes, \(w.circles.count) circles, \(w.branches.count) detours")
        var p=w.nodes["lizard"]!, maxGap:Float=0
        for ref in w.main.lanes {
            let r=w.roads[ref.id]; maxGap=max(maxGap,distance(p,r.points.first!.p))
            p=r.points.last!.p
            precondition(w.head(ref)==r.b)
        }
        precondition(distance(p,w.nodes["head"]!)<0.01 && maxGap<0.01)
        for d in w.districts {
            for k in d.nodes.keys {precondition(w.route(d.key(d.berth),d.key(k)) != nil && w.route(d.key(k),d.key(d.berth)) != nil,"orphan district node "+k)}
            let length=w.roads.filter{$0.a.hasPrefix(d.id+"/")}.reduce(Float(0)){$0+$1.meters}
            print(d.name,d.nodes.count,"nodes /",Int(length),"m of roads")
        }
        for k in w.nodes.keys where !k.contains("/") {precondition(w.route("lizard",k) != nil && w.route(k,"head") != nil,"orphan \(k)")}
        print("all nodes connected; primary route max seam", maxGap)
        for circle in w.circles {
            for id in ["s","w","n","e"] {
                let a=w.links[circle.id+id]!.filter({w.roads[$0.id].ring})
                precondition(a.count==1 && !a[0].reverse)
            }
        }
        let catalog=Catalog(w)
        if CommandLine.arguments.contains("--mk-returns") {
            do {try MKReturnsTests.run(catalog)}catch{print(error);exit(1)}
            return
        }
        if CommandLine.arguments.contains("--parking-deck") {
            do {try DeckCheck.run(catalog)}catch{print(error);exit(1)}
            return
        }
        if CommandLine.arguments.contains("--clyde-signs") {ClydeSignTests.run(catalog);return}
        if CommandLine.arguments.contains("--stair-clearance") {StairClearanceTests.run(catalog);return}
        if CommandLine.arguments.contains("--north-survey") {NorthSurveyTests.run(catalog);return}
        wayfinding(catalog)
        market(catalog)
        northKessock(catalog)
        industrialSites(catalog)
        highlands(catalog)
        let sites=catalog.zebras.values.sorted{$0.id<$1.id}
        let byTown=Dictionary(grouping:sites,by:{$0.town})
        precondition(sites.count>=100 && byTown.count>=50)
        if CommandLine.arguments.contains("--road-furniture") {
            for road in w.roads.prefix(5) {
                for i in stride(from:0,to:road.points.count-1,by:5) {
                    let a=road.points[i],q=w.surface(road,i)
                    if q.intersection || q.urban {continue}
                    let p=a.p-right(a.f)*(road.style.width*0.5+0.76)
                    print("Reflector",p,yawOf(a.f)+pi)
                }
            }
        }
        print("Zebra crossings",sites.count,"in",byTown.count,"towns",byTown.keys.sorted())
        for z in sites {
            let road=w.roads[z.id]
            for sign:Float in [-1,1] {
                let lamp=z.beacon(sign)
                precondition(length(catalog.obstruction(lamp,0.23))>0.1 && w.edgeDistance(lamp)>0.31)
                let waiting=z.point(sign*(z.half+0.85))
                precondition(z.contains(z.point(sign*z.half)) && !z.contains(lamp))
                precondition(length(catalog.obstruction(waiting,0.4))==0)
                let reverse=sign<0
                precondition(distance(road.sample(z.at(road,reverse),reverse:reverse).p,z.p)<0.005)
            }
            precondition(catalog.vehicles.allSatisfy{!z.blocks($0)})
            if z.town=="Truro" || z.town=="Helston" || z.town=="Milton Keynes" {print("Zebra",road.code,z.id,z.town,z.p,yawOf(z.f),z.s)}
        }
        print("lots",catalog.tiles.values.reduce(0){$0+$1.count},"parked",catalog.vehicles.count,"sites",catalog.markers.count)
        // Use the actual collision footprints, including oriented lots on
        // neighbouring tiles. A roof beam spanning two stones is intentional.
        func groundBox(_ lot:Lot)->OBB {
            if [.tree,.oak,.pine].contains(lot.kind) {return OBB(lot.p,V2(repeating:0.56))}
            return lot.body
        }
        var neighbours=0
        for (key,lots) in catalog.tiles {
            for dx in -1...1 {for dz in -1...1 {
                guard let other=catalog.tiles[key.offset(dx,dz)] else {continue}
                for a in lots where a.kind != .arch && a.kind != .pier {
                    let aBox=groundBox(a)
                    for b in other where b.seed<a.seed && b.kind != .arch && b.kind != .pier {
                        let bBox=groundBox(b)
                        if length_squared(a.p-b.p)>sq(length(aBox.half)+length(bBox.half)) {continue}
                        let overlap=aBox.penetration(bBox)
                        guard overlap<0.01 else {
                            print("Intersecting lots",a.seed,a.kind,b.seed,b.kind,"by",overlap,"m",a.p)
                            exit(1)
                        }
                        neighbours+=1
                    }
                }
            }}
        }
        print("Footprints •",neighbours,"nearby pairs tested across tile boundaries")
        let plots=catalog.tiles.values.flatMap{$0}.filter{$0.kind.hasFoundation}
        for requested in 0...2 {
            var low:Float=0,high:Float=0,probes=0
            for lot in plots {
                let body=lot.body,across=body.r*body.half.x,along = -right(body.r)*body.half.y
                for i in -6...6 {for j in -6...6 where abs(i)==6 || abs(j)==6 || (i==0 && j==0) {
                    let p=lot.p+across*(Float(i)/6)+along*(Float(j)/6)
                    let pitch=Float(4 << catalog.terrainLOD(Tile(p),requested))
                    let height=catalog.groundMesh(p,pitch)-lot.height
                    low=min(low,height)
                    high=max(high,height)
                    if height < -1.18 || height>1 {
                        print("Ground mismatch near",lot.seed,lot.kind,lot.p,"sample",p,"offset",height,"resolution",pitch)
                        exit(1)
                    }
                    probes+=1
                }}
            }
            print("Foundation LOD \(requested) • \(plots.count) plots, \(probes) probes, offsets \(low) to \(high) m")
        }
        var verges=0,omitted=0
        for road in w.roads where !road.ring {
            for i in 0..<(road.points.count-1) {
                let s=w.surface(road,i)
                if s.urban || s.bridge || s.intersection {continue}
                let a=road.points[i],b=road.points[i+1]
                let dx=(road.style.width/2+2.95)*(road.id%2==0 ? 1:-1)
                let p=a.p+right(a.f)*dx,q=b.p+right(b.f)*dx
                if !catalog.vergeClear(p,q) {omitted+=1;continue}
                let n=max(4,Int(ceil(distance(p,q)*3)))
                for k in 0...n {
                    precondition(w.edgeDistance(lerp(p,q,Float(k)/Float(n)))>0.79,"fence in traffic")
                }
                verges+=1
            }
        }
        print("Roadside walls • \(verges) candidate spans clear, \(omitted) conflicting spans omitted • no roundabout fencing")
        let bay=catalog.vehicles[0].p
        precondition(LizardYard.contains(bay) && w.nearest(bay).edge>catalog.vehicles[0].model.width*0.5)
        precondition(abs(w.contactY(bay)-grade(bay.y)-0.084)<0.001)
        precondition(abs(w.contactY(catalog.start)-grade(catalog.start.y)-0.138)<0.001)
        var footways=0,hard=0
        for road in w.roads {
            for i in 0..<(road.points.count-1) {
                let a=road.points[i],b=road.points[i+1]
                let mid=(a.p+b.p)*0.5
                if w.span(mid) != nil || LizardYard.contains(mid,6) {continue}
                let profile=w.surface(road,i)
                let hit=w.nearest(mid)
                if hit.id==road.id && hit.section==i {
                    if abs(w.contactY(mid)-grade(mid.y)-0.095-profile.lift)<0.001 {hard+=1}
                }
                if !profile.walk {continue}
                for side:Float in [-1,1] {
                    let point=mid+right(unit(a.f+b.f))*side*(road.style.width/2+1.45)
                    let probe=w.nearest(point)
                    if probe.id != road.id || probe.section != i || w.span(point) != nil || LizardYard.contains(point) {continue}
                    // Three signed links in the MK grid have dropped
                    // footways. Check every sampled point, including the
                    // flat landing and both sloping ends, against the plan.
                    var rise:Float=0.072
                    if let gate=MiltonKerbs.gates.first(where:{$0.serves(road)}) {
                        let d=abs(dot(point-gate.point,gate.along))
                        if d<=gate.clear {rise=0.01296}
                        else if d<gate.clear+gate.taper {
                            rise=0.01296+0.05904*(d-gate.clear)/gate.taper
                        }
                    }
                    // Survey each Cornwall access from its civil drawing,
                    // independently of the renderer and collision helpers.
                    // Penryn takes the whole kerb down to road level.
                    if road.a=="quay0" && road.b=="quay1" && probe.side>0 {
                        let d=min(abs(probe.along-95),abs(probe.along-161))
                        let u=clamp((d-4.22)/2.45,0,1)
                        rise=0.072*u*u*(3-2*u)
                    }
                    // The three coach-stop tapers retain a 13.68 mm lip.
                    if (road.a=="truroe" && road.b=="clay0" && probe.side<0) ||
                       (road.b=="truroe" && road.a=="clay0" && probe.side>0) {
                        let s=road.a=="truroe" ? probe.along:road.meters-probe.along
                        let d=min(abs(s-20.1),abs(s-38.3),abs(s-55.7))
                        rise=0.01368+0.05832*clamp((d-3.85)/1.24,0,1)
                    }
                    let expected=grade(point.y)+profile.lift+0.095+rise
                    if abs(w.contactY(point)-expected)<0.002 {footways+=1}
                    else {print("Contact height mismatch at",point);exit(1)}
                }
            }
        }
        guard footways>80 && hard>1000 else {print("Contact probes missed roads");exit(1)}
        print("Contact probes •",hard,"road and",footways,"raised paving sections • car clear of A3083")
        var paving=0
        for block in catalog.aprons.values {
            for floor in block {
                for p in [(floor.a+floor.b+floor.c)/3,(floor.a+floor.c+floor.d)/3] {
                    let h=floor.height(at:xz(p)) ?? -100
                    precondition(abs(h-p.y)<0.005 && catalog.contactY(xz(p))>=p.y-0.005,"apron seam")
                    precondition(w.edgeDistance(xz(p))>(floor.service ? 0.03:0.9),"shop paving in road")
                    paving+=1
                }
            }
        }
        // The B855 runs directly onto gravel. Check both wheel paths at
        // 5 cm spacing and an extra lane either side for the turning area.
        let post=catalog.keeper!,end=w.main.meters
        var rise:Float=0,joins=0
        for across:Float in [-2.2,-1.36,-0.6,0.7,1.35,2.2] {
            var previous:Float?
            for k in 0...300 {
                let at=w.sample(w.main,end-15+Float(k)*0.05,lane:false)
                let p=at.p+right(at.f)*across,h=catalog.contactY(p)
                if let last=previous {rise=max(rise,abs(h-last))}
                if k>=185 {
                    guard let gravel=post.parking.compactMap({$0.height(at:p)}).max() else {
                        fatalError("gap on the B855 at \(p)")
                    }
                    precondition(abs(h-gravel)<0.018 && length(catalog.obstruction(p,1.03))==0,"B855 turning area")
                    joins+=1
                }
                previous=h
            }
        }
        precondition(rise<0.025,"step into the car park")
        print("B855 •",joins,"gravel contacts • maximum rise in 5 cm",rise)
        precondition(paving>500)
        precondition(catalog.walks.count==2)
        var paths=0
        for walk in catalog.walks {
            var topRise:Float=0,gap:Float=10
            for offset:Float in [-0.65,0,0.65] {
                let f=walk.towardsRoad
                var last:Float?
                let samples=Int(walk.fromRoad*8)
                for step in 0...samples {
                    let p=lerp(walk.record,walk.kerb,Float(step)/Float(samples))+right(f)*offset
                    let y=catalog.contactY(p)
                    if !catalog.paved(p) || length_squared(catalog.countryCollision(p,0.39))>0 ||
                        length_squared(catalog.obstruction(p,0.39))>0 || catalog.vehicles.contains(where:{$0.box.distanceTo(p)<0.4}) {
                        print("Access obstructed",p,walk.key,step);exit(1)
                    }
                    gap=min(gap,y-catalog.groundMesh(p))
                    if let last {topRise=max(topRise,abs(y-last))}
                    last=y;paths+=1
                }
            }
            print("Walk to \(walk.key) • \(walk.fromRoad) m • max rise \(topRise) • minimum clearance \(gap)")
            if gap<0.004 || topRise>0.245 {print("Paving geometry needs adjustment");exit(1)}
        }
        print(paths,"footpath probes from pavement to recording point")
        let tide=catalog.studios.first{$0.id=="tideStudio"}!
        var stoneChecks=0,margin=Float.greatestFiniteMagnitude,worst=V2.zero
        for x in -76...51 {for z in 46...158 {
            let q=V2(Float(x),Float(z))*0.1
            let point=tide.point(q.x,q.y)
            guard let floors=catalog.aprons[Tile(tide.origin)],
                  let y=floors.compactMap({$0.height(at:point)}).max() else {continue}
            let gap=y-catalog.groundMesh(point)
            if gap<margin {margin=gap;worst=q}
            stoneChecks+=1
        }}
        print("Tide FM • \(stoneChecks) footway probes • minimum clearance \(margin) at \(worst)")
        if stoneChecks<5000 || margin<0.005 {print("Tide FM forecourt intersects the landscape");exit(1)}
        print("Shop entrances • \(paving) paving triangles • sites clear of the carriageway")
        let streets=catalog.tiles.values.flatMap{$0}.filter{$0.kind == .office || $0.kind == .city}
        let truro=streets.filter{distance($0.p,V2(382,1320))<248}
        let northBank=streets.filter{$0.p.y>31400 && $0.p.x>0}
        let mk=streets.filter{distance($0.p,V2(5430,8620))<750}
        let grid=w.circles.filter{$0.center.y>7850 && $0.center.y<9430}
        precondition(!truro.isEmpty && truro.allSatisfy{$0.size.y<=9})
        precondition(northBank.allSatisfy{$0.size.y<=5})
        precondition(grid.count==15 && !mk.isEmpty && mk.allSatisfy{$0.size.y<=32})
        print("Truro",truro.count,"commercial plots up to",truro.map{$0.size.y}.max()!,"m • MK",grid.count,"roundabouts • northern firth bank",northBank.count,"low buildings")
        var hits=0
        var fixtures=0
        for site in catalog.markers {
            let stand=site.interaction
            if site.fixture != nil {
                fixtures+=1
                // A courier can approach the working face. They cannot
                // stand inside a cabinet, collection board or freight crate.
                if length(catalog.obstruction(site.p,0.41))<0.3 || w.edgeDistance(site.p)<1.6 {
                    print("fixture contact or road clearance",site.id,site.p);hits+=1
                }
            }
            if length(catalog.obstruction(stand,0.41))>0.01 || w.floorY(stand)<0 || distance(stand,site.p)>=site.radius {
                print("site conflict",site.id,stand);hits+=1
            }
        }
        print(fixtures,"solid fixtures • unobstructed interaction target within reach")
        precondition(fixtures>=26)
        var laneSamples=0,worstStep:Float=0
        for lane in catalog.driveways {
            let n=Int(ceil((lane.length+3.8)*4))
            for across:Float in [-2.1,0,2.1] {
                var last:Float?
                for j in 0...n {
                    let pos=lane.at+right(lane.forward)*across+lane.forward*mix(-3.98,lane.length-0.02,Float(j)/Float(n))
                    let y=catalog.contactY(pos)
                    let rise=abs(y-(last ?? y))
                    if !catalog.driveway(pos) || length(catalog.obstruction(pos,1.18))>0.01 || rise>0.20 ||
                        catalog.vehicles.contains(where:{$0.box.distanceTo(pos)<1.15}) {
                        print("shop driveway",lane.id,pos,"step",rise);hits+=1;break
                    }
                    worstStep=max(worstStep,rise)
                    last=y;laneSamples+=1
                }
            }
        }
        print(catalog.driveways.count,"repair drives •",laneSamples,"clearance samples • largest step",worstStep)
        precondition(catalog.driveways.count>=13)
        let stands=catalog.stands.values.flatMap{$0}
        let groups=Dictionary(grouping:stands,by:{$0.kind})
        var passages=0,pads=0
        for item in stands {
            for p in item.pads {
                precondition((LizardYard.contains(p) || catalog.paved(p)) && w.edgeDistance(p)>2.63)
                precondition(abs(catalog.contactY(p)-item.height)<0.085)
                pads+=1
            }
            guard item.kind == .shelter else {continue}
            for i in 0...16 {
                let p=item.point(0.84,1.6-Float(i)*0.11)
                precondition(length(catalog.obstruction(p,0.37))<0.01,"blocked shelter at \(item.p)")
                precondition(!catalog.vehicles.contains{$0.box.distanceTo(p)<0.39})
                passages+=1
            }
            precondition(length(catalog.obstruction(item.point(0.84,-0.48),0.37))>0.02)
            precondition(length(catalog.obstruction(item.point(-0.84,-0.15),0.37))>0.02)
        }
        precondition(StreetItem.allCases.allSatisfy{(groups[$0]?.count ?? 0)>24})
        print("Street furniture",stands.count,"across",Set(stands.map{$0.town}).count,"towns •",pads,"paving probes •",passages,"shelter entry probes")
        for car in catalog.vehicles {
            if length(catalog.obstruction(car.p,1.03))>0.1 || w.floorY(car.p)<0 {print("car conflict",car.id,car.p);hits+=1}
        }
        // An empty carriageway clearance test misses queued traffic when
        // a parked van's tail sits in the lane. Audit the complete footprint
        // of each designated island bay, including the approaches to bends.
        var painted=0
        var smallest:Float=100
        for car in catalog.vehicles where Scilly.owns(car.p) {
            let f=dir(car.yaw),r=right(f)
            for along in -5...5 {
                let point=car.p+f*(car.model.length*Float(along)/10)
                for side:Float in [-1,1] {
                    let q=point+r*(side*car.model.width*0.5)
                    let gap=w.edgeDistance(q)
                    smallest=min(smallest,gap)
                    if gap<0.7 || w.floorY(q)<0.78 || length(catalog.obstruction(q,0.18))>0.03 {
                        print("island bay conflict",car.id,q,"kerb margin",gap)
                        hits+=1
                    }
                    painted+=1
                }
            }
        }
        precondition(painted>=16*22)
        print("Island parking • \(painted) footprint checks • \(smallest) m to the nearest carriageway")
        var failed = [Int:Float]()
        for step in 0..<Int(w.main.meters) {
            let p=w.sample(w.main,Float(step)).p
            let n=length(catalog.obstruction(p,1.08))
            if n>0.04 || w.floorY(p)<0 { failed[w.main.index(Float(step))]=Float(step) }
        }
        var checks=0
        for r in w.roads {
            let offsets:[Float]=r.ring ? [0]:r.style.dual ? [-r.style.lane,-r.style.width*0.127,r.style.width*0.127,r.style.lane]:[-r.style.lane,r.style.lane]
            for offset in offsets {
            for i in 0..<Int(r.meters) {
                let p=r.sample(Float(i),offset:offset).p
                checks+=1
                if length(catalog.obstruction(p,1.18))>0.03 || w.floorY(p)<0.78 {
                    print("road obstruction",r.a,r.b,p,offset,length(catalog.obstruction(p,1.18)),w.floorY(p))
                    hits+=1;break
                }
            }
        }
        }
        var pierTests=0
        for span in w.linkspans {
            var previous=Linkspan.deck
            for d in stride(from:Float(19),to:span.end,by:1) {
                for side:Float in [-1.6,0,1.6] {
                    let p=xz(span.point(d,side))
                    let floor=w.floorY(p)
                    if abs(floor-span.height(d))>0.08 || floor<2 || length(catalog.obstruction(p,1.1))>0.04 || abs(floor-previous)>0.48 {
                        print("Linkspan obstruction",span.site,d,side,"y",floor,"expected",span.height(d),"hit",length(catalog.obstruction(p,1.1)))
                        hits+=1;break
                    }
                    pierTests+=1
                }
                previous=span.height(d)
            }
        }
        precondition(w.linkspans.count==2*w.districts.count)
        print(w.linkspans.count,"ferry approaches",pierTests,"surface and clearance samples")
        print("checked lane metres",checks)
        print("main blocked",failed.count,failed.values.sorted(),"conflicts",hits)
        for key in ["green","helstons","truros","stones","h8s","h6s","don","scotchs","pass","groats","head"] {
            let a=w.place(key)
            print(key,a.p,a.s)
        }
        hits+=PastureTests.check(catalog)
        hits+=ForestTests.check(catalog)
        if hits>0 || !failed.isEmpty {exit(1)}
        print("PASS")
    }
}

extension AtlasTest {
    static func highlands(_ c:Catalog) {
        let w=c.world
        var high:Float=0,error:Float=0,checks=0,visible=0
        for road in w.roads where road.points.first!.p.x>0 {
            for (j,sample) in road.points.enumerated() where sample.p.y>16600 {
                let p=sample.p
                if !isBridge(p) {
                    precondition(abs(w.terrain(p)-grade(p.y))<0.001,"Raised road \(road.code) \(p)")
                }
                if j%37 != 0 || p.y>35700 {continue}
                for d:Float in [-114,38,215] {
                    let q=p+right(sample.f)*d
                    guard q.x>0 && q.x<5310 else {continue}
                    let actual=min(398,w.nearest(q,extended:true).edge)
                    let field=w.valleys.clearance(q)
                    error=max(error,abs(actual-field));checks+=1
                    precondition(abs(actual-field)<10,"Incorrect valley field \(q), \(field) vs \(actual)")
                }
            }
        }
        for ridge in Upland.ridges {
            let p=ridge.centre,h=w.terrain(p)
            precondition(h.isFinite)
            if h>230 {visible+=1}
            high=max(high,h)
        }
        precondition(visible>=6 && high>300 && checks>200)
        let sw=HillLoch.center-HillLoch.half,ne=HillLoch.center+HillLoch.half
        var rim:Float=99
        for i in 0...430 {
            let t=Float(i)/430
            let x=mix(sw.x,ne.x,t),z=mix(sw.y,ne.y,t)
            for pitch:Float in [4,8,16] {
                for p in [V2(x,sw.y),V2(x,ne.y),V2(sw.x,z),V2(ne.x,z)] {
                    rim=min(rim,c.groundMesh(p,pitch)-HillLoch.level)
                }
            }
        }
        precondition(rim>0.1,"Exposed edge of the loch, \(rim)")
        precondition(c.groundMesh(HillLoch.center)<HillLoch.level-9)
        print("Highland bounds",checks,"samples • largest clearance error",error,"• high summits",visible,"• maximum",high,"• dry margin",rim)
    }
    static func industrialSites(_ c:Catalog) {
        let w=c.world
        let items=c.yards.values.flatMap{$0}
        var hits=0
        for (i,item) in items.enumerated() {
            let p=xz(item.base)
            precondition(w.edgeDistance(p)>1.8,"yard equipment in road")
            precondition(length_squared(c.obstruction(p,0.39))>0,"no collision on "+item.name)
            for other in items.prefix(i) where other.body.penetration(item.body)>0.05 {
                print("overlap",other.name,other.base,item.name,item.base,other.body.penetration(item.body));hits+=1
            }
            for car in c.vehicles where car.box.penetration(item.body)>0 {
                print("overlap",car.id,item.name,item.base);hits+=1
            }
            if !["wall","planter"].contains(item.name) {
                let d=item.base.y-c.contactY(p)
                if d < -0.002 || d>0.24 {print("plinth",item.name,item.base,d);hits+=1}
            }
        }
        for (id,gap) in c.motorwayEntries {
            let road=w.roads[id]
            precondition(road.style == .motorway)
            let span=road.points
            var open:Float=0,closed:Float=0
            for i in 1..<span.count {
                let a=span[i-1].s,b=span[i].s
                precondition(!gap.opens(a,b,-gap.side),"far barrier missing")
                if gap.opens(a,b,gap.side) {
                    precondition(!w.surface(road,i-1).bridge)
                    open+=b-a
                } else {closed+=b-a}
            }
            precondition(open>=gap.radius*2 && open<gap.radius*2+9 && closed>12,"slip road opening")
        }
        precondition(c.motorwayEntries.count==4,"missing motorway entry")
        for pos in c.driveways.map(\.at)+[c.site("buyer").p] {
            let h=w.nearest(pos,extended:true)
            guard w.roads[h.id].style == .motorway else {continue}
            guard let gap=c.motorwayEntries[h.id],gap.opens(h.along-2.5,h.along+2.5,sign(h.side)) else {
                fatalError("guardrail in front of garage")
            }
            let r=unit(pos-h.pos)
            for i in 0...12 {
                let p=pos-r*(h.edge-0.51)*(Float(i)/12)
                if !c.driveway(p) || length_squared(c.obstruction(p,1.02))>0 {
                    print("obstructed driveway",p,gap.title);hits+=1
                }
            }
        }
        if hits>0 {print("yard conflicts",hits);exit(1)}
        print("PASS • \(items.count) industrial yard pieces • 4 motorway access gaps • opposite rails intact")
    }
}
