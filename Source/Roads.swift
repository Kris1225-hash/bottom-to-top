import Foundation
import simd

enum Surface:Int, Codable {
    case lane, primary, motorway, urban, ring, trail, quay, avenue
    var width:Float {
        switch self {
        case .lane:return 7.3
        case .primary:return 9.6
        case .motorway:return 17.8
        case .urban:return 10.4
        case .ring:return 9.2
        case .trail:return 6.2
        case .quay:return 12
        case .avenue:return 14.4
        }
    }
    var lane:Float { self == .ring ? 0 : (dual ? width*0.344 : width*0.232) }
    var dual:Bool { self == .motorway || self == .avenue }
    var limit:Float {
        switch self {
        case .lane: return 19
        case .primary: return 26
        case .motorway: return 33
        case .urban,.quay: return 14
        case .ring: return 10
        case .trail: return 13
        case .avenue: return 21
        }
    }
}
struct LaneRef:Hashable,Codable {
    let id:Int
    var reverse:Bool=false
    var flipped:LaneRef { LaneRef(id:id, reverse: !reverse) }
}
struct RoadSample {
    var p:V2
    var f:V2
    var s:Float
}
struct Road {
    var id:Int
    var a:String, b:String
    var style:Surface
    var code:String
    var points:[RoadSample]
    var trunk:Bool
    var ring:Bool {style == .ring}
    var meters:Float {points.last!.s}
    func sample(_ s:Float,reverse:Bool=false,offset:Float=0)->RoadSample {
        let t=clamp(reverse ? meters-s:s,0,meters)
        var lo=0, hi=points.count-1
        while lo+1<hi {let m=(lo+hi)/2;if points[m].s>t {hi=m} else {lo=m}}
        let v=points[lo],w=points[hi],u=(t-v.s)/max(0.0001,w.s-v.s)
        let f=unit(lerp(v.f,w.f,u))*(reverse ? -1:1)
        return RoadSample(p:lerp(v.p,w.p,u)+right(f)*offset,f:f,s:s)
    }
}
struct RoadHit {
    var id:Int = -1
    var section:Int=0
    var pos=V2.zero
    var f=V2(0,1)
    var along:Float=0
    var dist:Float = .infinity
    var side:Float=0
    var edge:Float = .infinity
}
struct Segment {
    let id:Int, index:Int
    let a:V2, delta:V2
    let inv:Float,half:Float
    init(_ road: Road,_ i:Int) {
        id=road.id;index=i
        a=road.points[i].p;delta=road.points[i+1].p-a
        inv=1/max(0.0001,length_squared(delta));half=road.style.width/2
    }
}
struct Roundabout {
    let id:String
    let center:V2
    let radius:Float
    var island:Float {radius - Surface.ring.width/2}
}
struct Region {
    let start:Float
    let name:String
    let district:String
    let grass:Int
    let accent:Int
    let relief:Float
    let forest:Float
}
struct Town {
    let name:String
    let p:V2
    let radius:Float
    let kind:Int // 0 village, 1 city, 2 MK, 3 mill town, 4 croft
    let node:String
}
struct Junction {
    let id:String
    let p:V2
    let code:String
    let surface:Surface
    let radius:Float
    init(_ id:String,_ x:Float,_ z:Float,_ code:String,_ surface:Surface = .primary,_ radius:Float=0) {
        self.id=id;p=V2(x,z);self.code=code;self.surface=surface;self.radius=radius
    }
}
struct Crossing {
    var port:String
    var destination:String
    var from:V2
    var scene:String
    var installed:Bool
}
struct Route {
    var lanes:[LaneRef]=[]
    var starts:[Float]=[]
    var meters:Float=0
    mutating func add(_ ref:LaneRef,_ road:Road) {
        lanes.append(ref);starts.append(meters);meters+=road.meters
    }
    func index(_ s: Float)->Int {
        var a=0,b=starts.count
        while a+1<b {let m=(a+b)/2; if starts[m]>s {b=m} else {a=m}}
        return a
    }
}
final class Network {
    var nodes=[String:V2]()
    var links=[String:[LaneRef]]()
    var roads=[Road]()
    private(set) var plotRoadCount=0
    var circles=[Roundabout]()
    var main=Route()
    var mainStarts=[Int:Float]()
    var regions=[Region]()
    var towns=[Town]()
    var ports=[Crossing]()
    var districts=[DistrictPlan]()
    var anchors=[Junction]()
    var branches=[[String]]()
    var grid=[Tile:[Segment]]()
    var drawing=[Tile:[Segment]]()
    var priorityRoads=[String:Set<Int>]()
    var byZ=[Float]()
    private(set) var valleys=ValleyFloor()
    static let cell:Float=32
    var linkspans=[Linkspan]()
    private(set) var landings=[Jetty]()
    init() {
        createMainland();createDistricts()
        plotRoadCount=roads.count
        shipyardRoads();indexNetwork()
        valleys=ValleyFloor(roads)
        for d in districts {
            if let pier=ports.first(where:{$0.scene==d.port}) {
                let dock=pier.from+V2(0,9)
                linkspans.append(Linkspan(d.port,d.mainBoat,d.mainOut,dock,grade(dock.y)+0.124))
            }
            linkspans.append(Linkspan(d.localPier,d.origin+d.boat,d.outward,d.dock,grade(d.dock.y)+0.124))
        }
        landings=linkspans.compactMap{Jetty($0)}
        if landings.contains(where:{$0.port == .hugh}) {landings.append(Jetty())}
    }
    @inline(__always) func span(_ p:V2,margin:Float=0)->(Linkspan,V2)? {
        for span in linkspans where abs(span.berth.x-p.x)<span.end+62 && abs(span.berth.y-p.y)<span.end+62 {
            let q=span.coordinates(p)
            if q.y>=Linkspan.toe && q.y<=span.end && abs(q.x)<4.34+margin {return (span,q)}
        }
        return nil
    }
    func node(_ name:String,_ p:V2) {
        if let old=nodes[name] {precondition(distance(old,p)<0.01,"duplicate junction \(name)")}
        nodes[name]=p
    }
    @discardableResult func addRoad(_ a:String,_ b:String,_ style:Surface,_ code:String,_ points:[V2],trunk:Bool=false)->Int {
        let id=roads.count
        precondition(points.count>1 && distance(points.first!,nodes[a]!)<0.02 && distance(points.last!,nodes[b]!)<0.02)
        var samples=[RoadSample]()
        var s:Float=0
        for i in points.indices {
            if i>0 {s+=distance(points[i-1],points[i])}
            let f=unit(points[min(i+1,points.count-1)]-points[max(i-1,0)])
            samples.append(.init(p:points[i],f:f,s:s))
        }
        let road = Road(id:id,a:a,b:b,style:style,code:code,points:samples,trunk:trunk)
        roads.append(road)
        links[a,default:[]].append(LaneRef(id:id))
        if style != .ring {links[b,default:[]].append(LaneRef(id:id,reverse:true))}
        if trunk {mainStarts[id]=main.meters;main.add(LaneRef(id:id),road)}
        return id
    }
    func curve(_ a:String,_ b:String,_ style:Surface,_ code:String,_ start:V2,_ end:V2,trunk:Bool=false) {
        let p=nodes[a]!,q=nodes[b]!, l=distance(p,q)
        let steps=max(6,Int(ceil(l/4)))
        var pts=[V2]()
        for k in 0...steps {
            let u=Float(k)/Float(steps)
            let u2=u*u
            let base=lerp(p,q,u2*(3-2*u))
            let tangent=(start*(1-u)-end*u)*(l*u*(1-u))
            pts.append(base+tangent)
        }
        addRoad(a,b,style,code,pts,trunk:trunk)
    }
    func link(_ a:String,_ b:String,_ style:Surface,_ code:String) {
        let f=unit(nodes[b]! - nodes[a]!)
        curve(a,b,style,code,f,f)
    }
    func round(_ id:String,_ center:V2,_ radius:Float) {
        circles.append(.init(id:id,center:center,radius:radius))
        for (i,suffix) in ["s","w","n","e"].enumerated() {node(id+suffix,center+dir(pi+Float(i)*pi/2)*radius)}
    }
    func rings(_ id:String,mainline:Bool=false) {
        let c=circles.first{$0.id==id}!
        let names=["s","w","n","e","s"]
        for i in 0..<4 {
            let pts=(0...16).map {k -> V2 in
                let frac=Float(i)+Float(k)/16
                return c.center+dir(pi+frac*pi/2)*c.radius
            }
            addRoad(id+names[i],id+names[i+1],.ring,"ROUNDABOUT",pts,trunk:mainline && i<2)
        }
    }
    func buildTrunk(_ list:[Junction]){
        self.anchors=list
        for a in list {
            if a.radius>0 {round(a.id,a.p,a.radius)}
            else {node(a.id,a.p)}
        }
        func tangent(_ i:Int)->V2 {
            if list[i].radius>0 || i==0 || i==list.count-1 || list[i].id=="kessock" || list[i].id=="inverness" {return V2(0,1)}
            let p=list[i].p
            return unit(unit(p-list[i-1].p)+unit(list[i+1].p-p))
        }
        for i in 0..<(list.count-1) {
            let a=list[i],b=list[i+1]
            let from=a.id+(a.radius>0 ? "n":""),to=b.id+(b.radius>0 ? "s":"")
            curve(from,to,a.surface,a.code,tangent(i),tangent(i+1),trunk:true)
            if b.radius>0 {rings(b.id,mainline:true)}
        }
    }
    func branch(_ a:String,_ b:String,_ style:Surface,_ code:String,_ pts:[V2], name:String?=nil) {
        let prefix=name ?? ("loop"+String(branches.count)+"_")
        var names=[a]
        for (i,p) in pts.enumerated(){let key=prefix+String(i);node(key,p);names.append(key)}
        names.append(b)
        func f(_ i:Int)->V2 {
            let p=nodes[names[max(i-1,0)]]!,q=nodes[names[min(i+1,names.count-1)]]!
            return unit(q-p)
        }
        for i in 0..<(names.count-1) {curve(names[i],names[i+1],style,code,f(i),f(i+1))}
        branches.append(names)
    }
    func indexNetwork() {
        // Preserve the continuous named road at a local T junction. The
        // side arm yields even when neither road belongs to the main route.
        for (key,arms) in links where arms.count>2 {
            let ids=arms.map{$0.id}
            let primary=ids.filter{roads[$0].trunk}
            if !primary.isEmpty {priorityRoads[key]=Set(primary);continue}
            if ids.contains(where:{roads[$0].ring}) {continue}
            let byName=Dictionary(grouping:ids,by:{roads[$0].code})
            let through=byName.values.filter{$0.count>=2 && $0.count<ids.count}
            if through.count==1 {priorityRoads[key]=Set(through[0])}
        }
        for road in roads {
            for i in 0..<(road.points.count-1){
                let s=Segment(road,i)
                let mid=s.a+s.delta*0.5
                drawing[Tile(mid),default:[]].append(s)
                let t=Tile(mid,Network.cell)
                for j in -1...1 {for k in -1...1 {
                    grid[t.offset(k,j),default:[]].append(s)
                }}
            }
        }
        byZ = [Float](repeating:0,count:Int(anchors.last!.p.y/8)+2)
        var i=0
        for k in byZ.indices {
            let z=Float(k)*8
            while i+2<anchors.count && anchors[i+1].p.y<z {i+=1}
            let p=anchors[i].p,q=anchors[i+1].p
            byZ[k]=mix(p.x,q.x,sat((z-p.y)/(q.y-p.y)))
        }
    }
    func nearest(_ p:V2,extended:Bool=false,onlyMain:Bool=false)->RoadHit {
        var h=RoadHit()
        var best:Float = .infinity
        func test(_ seg:Segment) {
            if onlyMain && !roads[seg.id].trunk {return}
            let diff=p-seg.a
            let t=sat(dot(diff,seg.delta)*seg.inv)
            let rem=diff-seg.delta*t
            let d=length_squared(rem)
            if d<best {
                best=d;h.id=seg.id;h.section=seg.index;h.pos=p-rem
                let road=roads[seg.id]
                let a=road.points[seg.index],b=road.points[seg.index+1]
                h.along=mix(a.s,b.s,t)
                h.f=lerp(a.f,b.f,t)
                h.side=dot(rem,right(h.f))
                h.dist=sqrt(d);h.edge=h.dist-seg.half
            }
        }
        if let segments=grid[Tile(p,Network.cell)] {for s in segments {test(s)}}
        if extended && best > 28*28 {
            for road in roads where !onlyMain || road.trunk {
                if distance_squared(road.points[0].p,p) > sq(road.meters+sqrt(best)) {continue}
                for i in 0..<(road.points.count-1) {test(Segment(road,i))}
            }
        }
        return h
    }
    @inline(__always) func plotEdge(_ p:V2)->Float {
        edgeDistance(p,before:plotRoadCount)
    }
    @inline(__always) func edgeDistance(_ p:V2,before count:Int=Int.max)->Float {
        guard let segs=grid[Tile(p,Network.cell)] else {return 30}
        var dist:Float=30
        for seg in segs where seg.id<count {
            let v=p-seg.a
            let t=sat(dot(v,seg.delta)*seg.inv)
            let d=length_squared(v-seg.delta*t)
            if d<sq(max(0,dist+seg.half)) {dist=sqrt(d)-seg.half}
        }
        return dist
    }
    func progress(_ p:V2)->Float {
        let h=nearest(p,extended:true,onlyMain:true)
        return (mainStarts[h.id] ?? 0)+h.along
    }
    func sample(_ route:Route,_ distance:Float,lane:Bool=true,offset:Float=0)->RoadSample {
        let i=route.index(distance),ref=route.lanes[i],road=roads[ref.id]
        return road.sample(distance-route.starts[i],reverse:ref.reverse,offset:offset-(lane ? road.style.lane:0))
    }
    func place(_ id:String,_ local:Float=0,_ side:Float=0)->RoadSample {
        let p=nodes[id]!
        let s=progress(p)
        var q=sample(main,s+local,lane:false,offset:side)
        q.s=s+local
        return q
    }
    func head(_ ref:LaneRef)->String {let r=roads[ref.id];return ref.reverse ? r.a:r.b}
    func tail(_ ref:LaneRef)->String {head(ref.flipped)}
    func route(_ start:String, _ end:String,avoid:Set<Int>=[])->Route? {
        if start==end {return Route()}
        var cost=[start:Float(0)], prev=[String:LaneRef]()
        var todo:Set<String>=[start]
        while let u=todo.min(by:{cost[$0]!<cost[$1]!}) {
            if u==end {break}
            todo.remove(u)
            for ref in links[u] ?? [] where !avoid.contains(ref.id) {
                let road=roads[ref.id]
                let v=head(ref), d=cost[u]!+road.meters/road.style.limit
                if d < cost[v,default:.infinity] {cost[v]=d;prev[v]=ref;todo.insert(v)}
            }
        }
        var v=end,back=[LaneRef]()
        while v != start {
            guard let r=prev[v] else {return nil}
            back.append(r);v=tail(r)
        }
        var result=Route()
        for r in back.reversed(){result.add(r,roads[r.id])}
        return result
    }
}
