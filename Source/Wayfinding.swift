import Foundation
import simd

// Keep the message, orientation, artwork and both footings together.
// Looking at the face, positive horizontal distances are to the driver's right.
struct GuideSign {
    enum Form:String {case routeboard,skygantry,countyplate,kerbspan}
    enum Legend {
        case route(String,String)
        case portal(String,String,String)
        case circle(String,[String])
        case county(Int)
    }
    let key:String
    let via:LaneRef
    let along:Float
    let root:V3
    let facing:V2
    let legend:Legend
    var cantilever=false
    var form:Form {
        if cantilever {return .kerbspan}
        switch legend {
        case .route,.circle:return .routeboard
        case .portal:return .skygantry
        case .county:return .countyplate
        }
    }
    var pole:Float {form == .routeboard ? 1.89:form == .countyplate ? 1.44:10.36}
    var forward:V2 {-facing}
    var pos:V2 {xz(root)}
    var yaw:Float {yawOf(facing)}
    var extent:Float {form == .skygantry ? 10.6:form == .countyplate ? 2.22:2.90}
    var height:Float {cantilever ? 8.40:form == .skygantry ? 8.67:form == .countyplate ? 3.63:5.15}
    var centre:Float {cantilever ? 6.90:form == .skygantry ? 7.03:form == .countyplate ? 2.31:3.65}
    var feet:[OBB] {
        if cantilever {
            let p=pos-facing*0.32+right(facing)*2.42
            return [OBB(p,V2(repeating:0.41),yaw)]
        }
        let gate=form == .skygantry
        let base=pos-facing*(gate ? 0.28:0.16)
        return [-pole,pole].map{ x in
            OBB(base+right(forward)*x,gate ? V2(0.44,0.66):V2(0.158,0.158),yaw)
        }
    }
    var footprint:OBB {
        if cantilever {return OBB(pos-facing*0.335,V2(extent*2,0.95),yaw)}
        let gate=form == .skygantry
        return OBB(pos-facing*(gate ? 0.49:0.10),V2(extent*2,gate ? 1.25:0.5),yaw)
    }
    var obstacles:[OBB] {
        // The shallow arch is low enough to meet a rider's head.
        form == .countyplate ? [footprint]:feet
    }
    func road(_ w:Network,_ behind:Float)->RoadSample {
        let path=w.roads[via.id]
        return path.sample(along-behind,reverse:via.reverse,offset:-path.style.lane)
    }
}

// Advance diagrams for approaches entering the ring. A driver facing
// north sees W, N, E in clockwise exit order. Rotate for the other arms.
struct RoadGuide {
    private(set) var signs=[GuideSign]()
    private(set) var index=[Tile:[Int]]()
    // Keep lamp columns out of the cone between the live panel and
    // a driver's eye. Project each pole into the converging horizontal
    // field at this approach. Works on the occasional right-verge board too.
    private(set) var sight=[Tile:[Int]]()
    func hidesLegend(_ p:V2,_ w:Network)->Bool {
        guard let near=sight[Tile(p,32)] else {return false}
        for k in near {
            let b=signs[k]
            let q=b.footprint.local(p)
            if q.y < -1.3 || q.y>50 {continue}
            // The box and arm of a street lamp project inward by up to
            // 1.87 m, at roughly the height of the cantilevered diagram.
            let arm:Float=b.cantilever && q.y<16 ? 1.91:0
            let wide:Float=b.form == .skygantry ? 5.78:b.extent
            if abs(q.y)<=1.37 && abs(q.x)<b.extent+0.44+arm {return true}
            if q.y<=0 {continue}
            let ranges:[Float]=b.form == .skygantry ? [26,39,55]:[12,21,35,42]
            for d in ranges where q.y<d+0.54 {
                let m=b.road(w,d)
                let v=b.footprint.local(m.p+right(m.f)*0.31)
                let u=q.y/max(v.y,0.01)
                if u>1 {continue}
                if abs(q.x-v.x*u)<mix(wide,0.93,u)+0.18+arm {return true}
            }
        }
        return false
    }
    func lamp(_ c:Catalog,_ road:Road,_ a:RoadSample,_ shift:Float)->RoadSample? {
        var m=a
        m.p+=right(a.f)*shift
        if !hidesLegend(m.p,c.world) && !c.steel.blocksFootway(m.p) {return m}
        let safe=min(10.4,road.meters/Float(road.points.count-1)*2.56)
        for step:Float in [0.36,-0.36,0.67,-0.67,1,-1] {
            let s=a.s+step*safe
            if s<8 || s>road.meters-8 {continue}
            if let z=c.zebras[road.id],abs(z.s-s)<5.2 {continue}
            m=road.sample(s,offset:shift)
            if !hidesLegend(m.p,c.world) && !c.steel.blocksFootway(m.p) && !c.driveway(m.p)
                && c.world.edgeDistance(m.p)>0.88 && c.clearForFoot(m.p,0.18) {return m}
        }
        return nil
    }
    static let arms=["s","w","n","e"]
    static func grid(_ p:V2)->Bool {p.y>=8180 && p.y<=9060 && abs(p.x-5430)<246}
    static func legs(_ w:Network,_ id:String,_ n:Int)->[LaneRef] {
        w.links[id+arms[n]]?.filter{!w.roads[$0.id].ring} ?? []
    }
    static func exits(_ w:Network,_ id:String,_ from:Int)->[String] {
        (1...3).map{ turn in
            let n=(from+turn)%4
            return legs(w,id,n).map{w.roads[$0.id].code}.joined(separator:" / ")
        }
    }
    // Names in driving order. The faces refer to the compressed game
    // geography. Every emblem is original, with no borrowed arms.
    static let counties=[
        ("Cornwall","The Lizard"),("Devon","Dartmoor"),("Wessex","Salisbury Plain"),
        ("Oxfordshire","White Horse Vale"),("Buckinghamshire","Milton Keynes"),
        ("The Midlands","The M1"),("Yorkshire","Steel Valley"),("North Yorkshire","The Dales"),
        ("Cumbria","North Pennines"),("Scotland","Southern Uplands"),
        ("Central Scotland","Forth Valley"),("Perthshire","Highland Line"),
        ("Highlands","Cairngorms"),("Highlands","Easter Ross"),("Caithness","North Coast")
    ]
    mutating func build(_ c:Catalog) {
        let w=c.world
        // Priority to signs that identify a particular choice.
        for ring in w.circles {
            let mk=Self.grid(ring.center)
            for from in 0..<4 {
                let exits=Self.exits(w,ring.id,from)
                let forward=exits[1]
                if forward.isEmpty {continue}
                let name:String
                if mk {
                    switch from {
                    case 0:name=ring.id.hasPrefix("v5") ? "North  (A5)":forward=="M1 J14" ? "Newport Pagnell":"North  (M1)"
                    case 2:name="South  (A421)"
                    case 1:name=ring.id.hasPrefix("v5") ? "Centre":ring.id.hasPrefix("v7") ? "Canal":"V7"
                    default:name=ring.id.hasPrefix("v7") ? "Centre":ring.id.hasPrefix("v5") ? "West":"V5"
                    }
                } else {
                    name=w.towns.first(where:{$0.node==ring.id})?.name
                        ?? (ring.id=="ness" ? "Inverness":ring.id=="sheffield" ? "Sheffield":forward)
                }
                let distance:Float=mk ? 46:61
                // Truro's eastern arm splits into the harbour approach
                // and the A390. Both inbound roads need a diagram.
                for (j,ref) in Self.legs(w,ring.id,from).enumerated() {
                    let way=ref.flipped,road=w.roads[ref.id]
                    let key=ring.id+"-"+Self.arms[from]+(j==0 ? "":"-"+String(j+1))
                    let picture=GuideSign.Legend.circle(name,exits)
                    if place(c,key,way,road.meters-distance,picture,false) {continue}
                    // A short curved approach may have nothing but shopfronts.
                    // Continue upstream only where there is no intervening turn.
                    let back=w.links[w.tail(way)]?.filter{$0.id != way.id} ?? []
                    if back.count==1 && road.meters<128 {
                        let other=back[0].flipped,r=w.roads[other.id]
                        if !r.ring && r.code==road.code {
                            if place(c,key,other,r.meters-26,picture,true) {continue}
                        }
                    }
                    // A mast on the near kerb carries the same diagram
                    // out over the lane and clear of the driver's A-pillar.
                    _=place(c,key,way,road.meters-distance,picture,false,mast:true)
                }
            }
        }
        for (i,area) in w.regions.enumerated().dropFirst() {
            guard i<Self.counties.count else {continue}
            guard let j=w.main.lanes.firstIndex(where:{ref in w.nodes[w.head(ref)]!.y>area.start}) else {continue}
            let part=w.main.lanes[j],path=w.roads[part.id]
            var s:Float=path.meters*0.5
            var a:Float=0,b=path.meters
            for _ in 0..<15 {
                if path.sample(s).p.y<area.start {a=s} else {b=s}
                s=(a+b)*0.5
            }
            let at=w.main.starts[j]+s
            for sense:Float in [1,-1] {
                let key="boundary-"+String(i)+(sense>0 ? "-n":"-s")
                let title=GuideSign.Legend.county(sense>0 ? i:i-1)
                _=trunk(c,key,at,sense,title)
            }
        }
        for (idx,town) in w.towns.enumerated() {
            if town.p.x < -3500 {
                let roads=w.links[town.node] ?? []
                let first=roads.filter{!$0.reverse}, second=roads.filter{$0.reverse}
                candidate: for opposite in [false,true] {
                    for ref in first+second {
                        let r=w.roads[ref.id]
                        let s=r.meters-min(r.meters*0.51,town.radius*0.86)
                        if place(c,"isle-"+town.node,ref.flipped,s,.route(town.name,r.code),true,opposite:opposite) {
                            break candidate
                        }
                    }
                }
                continue
            }
            let hit=w.nearest(town.p,extended:true,onlyMain:true)
            if hit.dist>town.radius || hit.id<0 {continue}
            let at=(w.mainStarts[hit.id] ?? 0)+hit.along
            for sense:Float in [1,-1] {
                let key="town-"+town.node+(sense>0 ? "-n":"-s")
                let distance=at-sense*(town.radius+25)
                if distance<23 || distance>w.main.meters-20 {continue}
                let i=w.main.index(distance),road=w.roads[w.main.lanes[i].id]
                if road.style == .motorway {
                    let j=idx+(sense>0 ? 1:-1)
                    let onwards=w.towns.indices.contains(j) ? w.towns[j].name:""
                    let next=onwards=="Solway Pier" ? (sense>0 ? "Lockerbie":"Gretna"):onwards
                    _=trunk(c,key,distance,sense,.portal(town.name,road.code,next))
                } else {
                    _=trunk(c,key,distance,sense,.route(town.name,road.code))
                }
            }
        }
        // An unmistakable final B855 destination, also visible without GPS.
        _=trunk(c,"dunnet-head",w.main.meters-748,1,.route("Dunnet Head","B855"))
        if let first=w.main.lanes.first {
            _=place(c,"lizard-n",first,69,.route("Helston","A3083"),true)
        }
    }
    mutating func trunk(_ c:Catalog,_ key:String,_ station:Float,_ sense:Float,_ legend:GuideSign.Legend)->Bool {
        let w=c.world
        var offsets:[Float]
        switch legend {
        case .county:offsets=(0..<52).map{14+Float($0)*8.25}
        default:offsets=[0,-29,-54,-83,24,-116,51,-151,76,-7.5,7.5,-14,14,-21,21,35,-40,44,-69,63,-97,92,-131,-165]
        }
        // Where fields and shopfronts leave only a thin strip of clear
        // ground, search more densely before giving up a destination.
        if case .route = legend {
            for j in 1...65 {
                let s=Float(j)*2.62
                offsets.append(-s)
                if s<83 {offsets.append(s)}
            }
        }
        for offset in offsets {
            let at=station+offset*sense
            if at<1 || at>w.main.meters-1 {continue}
            let i=w.main.index(at)
            var ref=w.main.lanes[i]
            let r=w.roads[ref.id]
            if r.ring {continue}
            var s=at-w.main.starts[i]
            if sense<0 {ref=ref.flipped;s=r.meters-s}
            let face:GuideSign.Legend
            switch legend {
            case .portal(let name,_,let next):
                if r.style != .motorway {continue}
                face = .portal(name,r.code,next)
            case .route(let name,_):
                if r.style == .motorway {continue}
                face = .route(name,r.code)
            default:face=legend
            }
            if place(c,key,ref,s,face,false,stationary:true) {return true}
        }
        return false
    }

    mutating func place(_ c:Catalog,_ key:String,_ via:LaneRef,_ target:Float,_ legend:GuideSign.Legend,
                        _ spread:Bool,stationary:Bool=false,opposite:Bool=false,mast:Bool=false)->Bool {
        let w=c.world,r=w.roads[via.id]
        let gantry:Bool,county:Bool
        if case .portal=legend {gantry=true} else {gantry=false}
        if case .county=legend {county=true} else {county=false}
        let wide=mast ? Float(-2.42):county ? 2.22:2.9
        var search:[Float]=stationary ? [0]:(spread ? [0,8,-8,17,-17,28,-28,39,-39]:[0,-7.5,7.5,-15,14,-23,20,-32,-42,-51,-62])
        if !stationary && !spread {
            for n in 1...73 {
                let d=Float(n)*2.0
                if target-d>26 {search.append(-d)}
                if target+d<r.meters-22 {search.append(d)}
            }
        }
        if !stationary && spread {
            for n in 1...40 {let d=Float(n)*2.1;search+=[-d,d]}
        }
        for ds in search {
            let s=target+ds
            if s<min(25,r.meters*0.4) || s>r.meters-13 {continue}
            let m=r.sample(s,reverse:via.reverse)
            if isBridge(m.p) || inlet(m.p)<8 {continue}
            let raw=via.reverse ? r.meters-s:s
            if let z=c.zebras[r.id],abs(z.s-raw)<6.4 {continue}
            if let drive=c.motorwayEntries[r.id],abs(drive.mid-raw)<drive.radius+3.4 {continue}
            let offsets:[Float]=gantry ? [0]:mast ? [1.68,1.26,2.09,0.97,2.45]:[0.77,1.19,0.38,1.72,2.35,0.137]
            for gap in offsets {
                let p=m.p-right(m.f)*((gantry ? 0:r.style.width*0.5+wide+gap)*(opposite ? -1:1))
                var root=v3(p,w.asphalt(m.p).y)
                if mast {
                    // Locate the foot on the actual kerb. Sloping grades on a
                    // tight bend can put opposite pavements at different heights.
                    let foot=p+m.f*0.32-right(m.f)*2.42
                    root.y=max(root.y-0.21,c.contactY(foot)-0.012)
                }
                let sign=GuideSign(key:key,via:via,along:s,root:root,facing:-m.f,legend:legend,cantilever:mast)
                if fits(sign,c) {
                    index[Tile(p),default:[]].append(signs.count)
                    let cell=Tile(p,32)
                    for a in -2...2 {for b in -2...2 {
                        sight[cell.offset(a,b),default:[]].append(signs.count)
                    }}
                    signs.append(sign)
                    return true
                }
            }
        }
        return false
    }

    func fits(_ board:GuideSign,_ c:Catalog)->Bool {
        let p=board.pos,w=c.world
        let gate=board.form == .skygantry
        let cover=board.footprint
        let f=board.forward
        if inlet(p)<3.8 || isBridge(p) {return false}
        if !gate && !board.cantilever && w.edgeDistance(p)<board.extent+0.07 {return false}
        let r=w.roads[board.via.id]
        let aim=r.sample(max(0,board.along-36),reverse:board.via.reverse,offset:-r.style.lane)
        if dot(aim.f,f)<0.86 {return false}
        // Long bridge parapets hide a low welcome plate until the last
        // moment. Leave a full approach beyond each end of the span.
        if board.form == .countyplate && isBridge(aim.p) {return false}
        if board.form == .countyplate && distance_squared(p,FirthBank.mouth)<sq(49) {return false}
        if signs.contains(where:{a in
            let d=distance_squared(a.pos,p)
            if d<sq(gate || a.form == .skygantry ? 22:8) {return true}
            return d<sq(42) && dot(f,a.forward)>0.73
        }) {return false}
        let near=c.walls[Tile(p,32)] ?? []
        for item in near where item.shape.distanceTo(p)<board.extent+1.6 {
            if item.type==3 && gate {continue}
            if board.cantilever && item.base+item.maxHeight<board.root.y+5.04 && item.type != 2 {continue}
            if cover.penetration(item.shape) > -0.22 {return false}
        }
        for foot in board.feet {
            let u=foot.p
            if w.edgeDistance(u)<0.89 || c.driveway(u) || (!board.cantilever && c.paved(u)) {return false}
            let drop=board.root.y-c.contactY(u)
            if drop>1.17 || drop < -0.286 {return false}
            if (c.walls[Tile(u,32)] ?? []).contains(where:{$0.shape.distanceTo(u)<0.72}) {return false}
            if c.vehicles.contains(where:{abs($0.p-u).max()<6 && $0.box.distanceTo(u)<0.68}) {return false}
            if c.markers.contains(where:{distance_squared($0.p,u)<sq(3.41)}) {return false}
        }
        if !gate {
            let canopy=abs(board.pos.x)<3600 && board.pos.y<4410
            let county=board.form == .countyplate
            let edge:Float=county ? 1.99:2.655
            let y0=board.root.y+(board.cantilever ? 5.58:county ? 1.55:2.36)
            for offset:Float in [33,16] {
                let m=board.road(w,offset), eye=m.p+right(m.f)*0.343
                let h=w.asphalt(m.p).y+1.22
                let steps=Int(ceil(distance(eye,p)*0.625))
                for j in 0..<steps {
                    let t=(Float(j)+0.5)/Float(steps)
                    let q=lerp(p,eye,t)
                    let half=mix(edge,0.52,t)
                    let strip=OBB(q,V2(half*2,1.81),board.yaw)
                    let y=mix(y0,h,t)
                    if (c.walls[Tile(q,32)] ?? []).contains(where:{a in
                        let isTree=a.type==2
                        if a.base+a.maxHeight<y-0.27 && !isTree {return false}
                        if a.shape.distanceTo(q)>half+2.64 {return false}
                        let slack:Float=isTree ? 1.58:a.type==0 ? (canopy ? 1.247:0.86):0.22
                        return strip.penetration(a.shape) > -slack
                    }) {return false}
                }
            }
        }
        return true
    }
}
