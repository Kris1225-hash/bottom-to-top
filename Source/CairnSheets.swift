import Foundation
import simd

/// The other Cairns. This module reads mission presentation state from
/// its caller. It never owns a Run, creates a traffic car or plays sound.
enum CairnSheets {
    enum Shape:Int,CaseIterable {
        case plain, box, canoe, ladder, spoiler, lifebelt, wrappedRails
    }
    enum Response:Int {
        case flutter, peel, reverse, door
    }
    enum Sale:Int {
        case tucked, onDrive, traffic
    }
    enum Pavement:Int,CaseIterable {
        case asphalt, paving, setts, gravel
    }
    struct Site {
        let id:Int
        let p:V2
        let yaw:Float
        let shape:Shape
        let response:Response
        let sale:Sale
        let pavement:Pavement
        let stitch:Int
        let roof:Bool
        let road:Int
        let station:Float
        var f:V2 {dir(yaw)}
        var pad:OBB {OBB(p-f*0.72,V2(3.18,8.0),yaw)}
        var tag:String {id<9 ? "0"+String(id+1):String(id+1)}
        var bit:UInt32 {1<<UInt32(id)}
        var tint:Int {[0x929795,0x9a9d97,0x89918f,0xa4a49b,0x808b90,0x9da3a1,0x8d939a][stitch%7]}
    }

    enum Mode {
        case covered, alarm, comfort, reg, imogen
    }
    struct Scene {
        var mode:Mode = .covered
        var elapsed:Float=0
        var source:V2=MultiStorey.centre
        /// Withhold a body already taken over by a player or another
        /// actor. The remaining cover still occupies its original pad.
        var removed:UInt32=0
        var seconds:Float {elapsed.isFinite ? clamp(elapsed,0,180):0}
    }

    struct Pose {
        let p:V2
        let yaw:Float
        let peel,flatten,foldSide,ripple,flash,opening,reverse,flock:Float
        let present:Bool
        var affected:Bool {ripple>0.001 || peel>0.001 || flatten>0.001}
        var body:OBB? {
            guard present else {return nil}
            let onDoor=max(0,(opening-0.05))*1.45
            return OBB(p+right(dir(yaw))*onDoor*0.5,V2(2.24+onDoor,5.04),yaw)
        }
    }

    /// Distances are at the speed of sound, with small response latencies
    /// in the individual alarms. The two cars inside Meridian are owned
    /// by the caller and never share these 29 IDs.
    static func arrival(_ site:Site,from source:V2)->Float {
        let from=source.x.isFinite && source.y.isFinite ? source:MultiStorey.centre
        let radio=Float((site.id*17+3)%19)*0.0073
        return 0.075+distance(site.p,from)/343+radio
    }

    /// Call with consecutive simulation times to trigger each site once,
    /// regardless of frame rate. A caller beginning at zero includes the
    /// full delay to the first outlying car.
    static func arrivals(_ scene:Scene,after prior:Float,_ hear:(Site,Float)->Void) {
        guard scene.mode == .alarm,prior.isFinite,prior<scene.seconds else {return}
        var due=[(Site,Float)]()
        for site in sites where (scene.removed & site.bit)==0 {
            let at=arrival(site,from:scene.source)
            if at>prior && at<=scene.seconds {due.append((site,at))}
        }
        due.sort {$0.1==$1.1 ? $0.0.id<$1.0.id:$0.1<$1.1}
        for (site,at) in due {hear(site,at)}
    }

    private static func localTime(_ site:Site,_ scene:Scene)->Float {
        scene.seconds-arrival(site,from:scene.source)
    }
    private static func intent(_ site:Site,_ scene:Scene)->Float {
        guard scene.mode == .alarm,site.response == .reverse,(scene.removed & site.bit)==0 else {return 0}
        let t=localTime(site,scene)
        return 1.56*ease(2.44,4.90,t)*(1-ease(6.05,8.42,t))
    }
    private static func doorIntent(_ site:Site,_ scene:Scene)->Float {
        guard scene.mode == .alarm,site.response == .door,(scene.removed & site.bit)==0 else {return 0}
        let t=localTime(site,scene)
        return 0.34*ease(2.62,3.26,t)*(1-ease(6.30,7.30,t))
    }
    private static func pulse(_ t:Float,_ at:Float,_ last:Float)->Float {
        ease(at,at+0.028,t)*(1-ease(at+last,at+last+0.054,t))
    }

    static func pose(_ site:Site,_ scene:Scene,_ motion:Motion = .still)->Pose {
        let removed=(scene.removed & site.bit) != 0
        let side:Float=site.id.isMultiple(of:2) ? -1:1
        let offset=removed ? 0:motion.offset(for:site)
        let p=site.p-site.f*offset
        var peel:Float=0,flat:Float=0,wake:Float=0,flash:Float=0,door:Float=0,flock:Float=0
        var present = !removed
        if removed {
            flat=1;peel=1
        } else {
            switch scene.mode {
            case .covered,.reg:break
            case .imogen:
                let start=0.53+Float((site.id*11)%29)*0.43
                flat=ease(start,start+1.12,scene.seconds)
                peel=flat
                present=flat<0.5
            case .comfort:
                if site.sale == .onDrive {
                    peel=1;flat=1
                } else if site.sale == .traffic {
                    // The host removes this physical body only after its
                    // owner has departed, via Scene.removed.
                    peel=1;flat=1
                }
            case .alarm:
                let t=localTime(site,scene)
                if t>=0 && t<11.6 {
                    flash=max(pulse(t,0,0.17),pulse(t,0.40,0.21),
                              0.72*pulse(t,1.14,0.18),0.49*pulse(t,1.58,0.18))
                    let bump=ease(0,0.14,t)*(1-ease(0.48,1.65,t))
                    wake=bump+0.18*ease(1.18,1.32,t)*(1-ease(1.68,2.44,t))
                    flock=ease(0.14,0.24,t)*(1-ease(1.65,2.32,t))
                    if site.response != .flutter {
                        peel=ease(1.02,2.32,t)*(1-ease(8.52,10.14,t))
                        flat=peel
                        door=motion.leaf(for:site)
                    }
                }
            }
        }
        // In a blocked return, keep the empty canvas beside the original
        // bay until the chassis has passed the folds.
        if offset>0.075 {peel=max(peel,ease(0.075,0.36,offset));flat=max(flat,peel)}
        return Pose(p:p,yaw:site.yaw,peel:peel,flatten:flat,foldSide:side,
                    ripple:wake,flash:flash,opening:door,reverse:offset,flock:flock,present:present)
    }

    struct Motion:Codable {
        private var travel=[Float](repeating:0,count:CairnSheets.sites.count)
        private var opening=[Float](repeating:0,count:CairnSheets.sites.count)
        static let still=Motion()
        var valid:Bool {
            travel.count==CairnSheets.sites.count && opening.count==CairnSheets.sites.count &&
            travel.allSatisfy{$0.isFinite && (0...1.562).contains($0)} &&
            opening.allSatisfy{$0.isFinite && (0...0.34).contains($0)} &&
            CairnSheets.sites.allSatisfy{
                ($0.response == .reverse || travel[$0.id]==0) && ($0.response == .door || opening[$0.id]==0)
            }
        }
        var moving:Bool {CairnSheets.movers.contains{offset(for:$0)>0.001 || leaf(for:$0)>0.001}}
        func offset(for site:Site)->Float {travel.indices.contains(site.id) ? travel[site.id]:0}
        func leaf(for site:Site)->Float {opening.indices.contains(site.id) ? opening[site.id]:0}

        /// The caller tests the full candidate box against the player,
        /// dynamic NPCs and vehicles. A blocked car holds its position.
        mutating func step(_ scene:Scene,dt:Float,clear:(Site,OBB)->Bool) {
            guard dt.isFinite,dt>0 else {return}
            if travel.count != CairnSheets.sites.count {travel=Motion.still.travel}
            if opening.count != CairnSheets.sites.count {opening=Motion.still.opening}
            let dt=min(dt,1/30)
            for site in CairnSheets.movers {
                if site.response == .door {
                    let old=opening[site.id],want=CairnSheets.doorIntent(site,scene)
                    let next=old+clamp(want-old,-dt*0.72,dt*0.72)
                    if abs(next-old)<0.00001 {continue}
                    let extent=max(0,(next-0.05))*1.45
                    let swept=OBB(site.p+right(site.f)*extent*0.5,V2(2.24+extent,5.04),site.yaw)
                    if next<old || clear(site,swept) {opening[site.id]=next}
                    continue
                }
                let maxMove=dt*0.87
                let old=travel[site.id]
                let want=CairnSheets.intent(site,scene)
                let next=old+clamp(want-old,-maxMove,maxMove)
                if abs(next-old)<0.00001 {continue}
                let p=site.p-site.f*(old+next)*0.5
                let swept=OBB(p,V2(2.26,5.08+abs(next-old)),site.yaw)
                if (scene.removed & site.bit) != 0 || clear(site,swept) {travel[site.id]=next}
            }
        }
    }

    struct TrafficSeed {
        let site:Int
        let lane:LaneRef
        let distance:Float
        let delay:Float
        let colour:Int
        var bit:UInt32 {1<<UInt32(site)}
        var vehicleID:Int {CairnSheets.saleBase+site}
        func laneDistance(in w:Network)->Float {
            lane.reverse ? w.roads[lane.id].meters-distance:distance
        }
    }
    static let releases:[TrafficSeed]=sites.filter{$0.sale == .traffic}.enumerated().map { i,s in
        TrafficSeed(site:s.id,lane:LaneRef(id:s.road,reverse:i.isMultiple(of:2)),
                    distance:s.station,delay:2.2+2.65*Float(i),colour:0x17576a)
    }
    // Dedicated IDs stay below the range dynamically assigned to cars
    // taken from ordinary traffic.
    private static let saleBase=9650
    static let saleMask=releases.reduce(UInt32.zero) {$0 | $1.bit}
    static func saleBit(_ vehicleID:Int)->UInt32? {
        guard vehicleID>=saleBase,vehicleID<saleBase+29 else {return nil}
        let site=vehicleID-saleBase
        let bit:UInt32=1<<UInt32(site)
        return (saleMask & bit)==0 ? nil:bit
    }

    /// Reject outside Milton Keynes before indexing the small static pad
    /// table. Doors and reverse movements stay within their swept pad.
    static func bodies(near centre:V2,_ scene:Scene,_ motion:Motion,_ body:(Site,OBB)->Void) {
        guard abs(centre.x-5420)<800 && abs(centre.y-8580)<640 else {return}
        for site in byTile[Tile(centre,32)] ?? [] {
            if let box=pose(site,scene,motion).body {body(site,box)}
        }
    }

    static func push(_ p:V2,radius:Float,_ scene:Scene,_ motion:Motion)->V2 {
        var correction=V2.zero
        bodies(near:p,scene,motion) {_,body in
            correction+=body.push(p+correction,radius:radius)
        }
        return correction
    }

    static func clearFoot(_ p:V2,radius:Float,_ scene:Scene,_ motion:Motion)->Bool {
        var clear=true
        bodies(near:p,scene,motion){_,body in
            if body.distanceTo(p)<radius {clear=false}
        }
        return clear
    }

    // Pad heights come from the actual surveyed ground; the car model
    // uses the same support. Install late to keep seeded lots intact.
    static func install(_ c:Catalog) {
        c.cairnSheetFloors=sites.map{makeSurface(c,$0)}
        for site in sites {
            c.reserve(site.pad)
            c.walkSurface(surface(c,site))
        }
    }

    static func surface(_ c:Catalog,_ site:Site)->Forecourt {
        if c.cairnSheetFloors.indices.contains(site.id) {return c.cairnSheetFloors[site.id]}
        return makeSurface(c,site)
    }
    private static func makeSurface(_ c:Catalog,_ site:Site)->Forecourt {
        let f=site.f,r=right(f),q=site.pad
        let a=q.p-r*q.half.x-f*q.half.y,b=q.p-r*q.half.x+f*q.half.y
        let d=q.p+r*q.half.x-f*q.half.y,e=q.p+r*q.half.x+f*q.half.y
        func on(_ p:V2)->V3 {
            let natural=c.ground(p,c.world.edgeDistance(p))
            return v3(p,max(c.groundMesh(p),natural)+0.057)
        }
        return Forecourt(a:on(a),b:on(b),c:on(e),d:on(d),f:f,width:q.half.x*2,
                         left:q.half.y*2,rightDepth:q.half.y*2,stone:0x656966,
                         capLeft:false,capRight:false,service:true)
    }

    static func atlasSites(_ tile:Tile)->[Site] {atlas[tile] ?? []}
    private static let movers=sites.filter{$0.response == .reverse || $0.response == .door}
    private static let atlas=Dictionary(grouping:sites,by:{Tile($0.p)})
    private static let byTile:[Tile:[Site]]={
        var tiles=[Tile:[Site]]()
        for site in sites {
            let box=site.pad,edge=abs(box.r)*box.half.x+abs(site.f)*box.half.y+2.0
            let start=Tile(box.p-edge,32),end=Tile(box.p+edge,32)
            for z in start.z...end.z {for x in start.x...end.x {
                tiles[Tile(x,z),default:[]].append(site)
            }}
        }
        return tiles
    }()

    // SURVEYED SITES
    static let sites:[Site]=[
        Site(id:0,p:V2(5733.200,8587.800),yaw:3.1416,shape:.ladder,response:.peel,sale:.onDrive,pavement:.setts,stitch:0,roof:true,road:305,station:43.2),
        Site(id:1,p:V2(5704.200,8550.900),yaw:2.0108,shape:.plain,response:.reverse,sale:.traffic,pavement:.asphalt,stitch:1,roof:true,road:302,station:120.9),
        Site(id:2,p:V2(5689.200,8513.900),yaw:1.5708,shape:.box,response:.flutter,sale:.tucked,pavement:.asphalt,stitch:2,roof:true,road:302,station:83.9),
        Site(id:3,p:V2(5646.800,8491.700),yaw:-0.0000,shape:.canoe,response:.door,sale:.tucked,pavement:.paving,stitch:3,roof:true,road:302,station:61.7),
        Site(id:4,p:V2(5608.200,8639.200),yaw:0.0000,shape:.spoiler,response:.peel,sale:.onDrive,pavement:.setts,stitch:4,roof:true,road:300,station:154.2),
        Site(id:5,p:V2(5483.400,8795.800),yaw:3.1416,shape:.wrappedRails,response:.flutter,sale:.tucked,pavement:.gravel,stitch:5,roof:true,road:316,station:28.4),
        Site(id:6,p:V2(5842.800,8655.800),yaw:-1.5708,shape:.lifebelt,response:.flutter,sale:.tucked,pavement:.paving,stitch:6,roof:false,road:322,station:35.8),
        Site(id:7,p:V2(5881.200,8707.600),yaw:2.0108,shape:.plain,response:.reverse,sale:.traffic,pavement:.setts,stitch:7,roof:false,road:322,station:87.6),
        Site(id:8,p:V2(5877.200,8774.200),yaw:3.1416,shape:.wrappedRails,response:.peel,sale:.onDrive,pavement:.asphalt,stitch:8,roof:false,road:322,station:154.2),
        Site(id:9,p:V2(5751.700,8804.300),yaw:3.1416,shape:.box,response:.flutter,sale:.tucked,pavement:.asphalt,stitch:9,roof:false,road:321,station:61.7),
        Site(id:10,p:V2(5833.100,8804.300),yaw:-1.5708,shape:.ladder,response:.reverse,sale:.traffic,pavement:.paving,stitch:10,roof:false,road:321,station:143.1),
        Site(id:11,p:V2(5650.800,8690.600),yaw:-1.5708,shape:.spoiler,response:.flutter,sale:.tucked,pavement:.setts,stitch:11,roof:false,road:318,station:50.6),
        Site(id:12,p:V2(5689.200,8749.800),yaw:2.0108,shape:.canoe,response:.peel,sale:.onDrive,pavement:.gravel,stitch:12,roof:false,road:318,station:109.8),
        Site(id:13,p:V2(5814.600,8637.200),yaw:1.5708,shape:.plain,response:.door,sale:.traffic,pavement:.paving,stitch:13,roof:false,road:305,station:124.6),
        Site(id:14,p:V2(5877.200,8475.400),yaw:1.5708,shape:.box,response:.flutter,sale:.tucked,pavement:.setts,stitch:14,roof:false,road:306,station:65.4),
        Site(id:15,p:V2(5892.200,8534.600),yaw:3.1416,shape:.ladder,response:.flutter,sale:.tucked,pavement:.asphalt,stitch:15,roof:false,road:306,station:124.6),
        Site(id:16,p:V2(6102.236,8686.418),yaw:1.4338,shape:.wrappedRails,response:.flutter,sale:.tucked,pavement:.asphalt,stitch:16,roof:false,road:357,station:54.3),
        Site(id:17,p:V2(5917.887,8820.562),yaw:-2.9005,shape:.plain,response:.peel,sale:.onDrive,pavement:.paving,stitch:17,roof:false,road:358,station:109.8),
        Site(id:18,p:V2(4986.000,8512.400),yaw:-0.0000,shape:.spoiler,response:.flutter,sale:.tucked,pavement:.setts,stitch:18,roof:false,road:304,station:102.4),
        Site(id:19,p:V2(5100.900,8602.800),yaw:-3.1416,shape:.canoe,response:.reverse,sale:.traffic,pavement:.gravel,stitch:19,roof:false,road:303,station:69.1),
        Site(id:20,p:V2(5170.800,8735.000),yaw:-0.0000,shape:.box,response:.flutter,sale:.tucked,pavement:.paving,stitch:20,roof:false,road:317,station:95.0),
        Site(id:21,p:V2(5689.200,8318.700),yaw:1.5708,shape:.wrappedRails,response:.door,sale:.onDrive,pavement:.setts,stitch:21,roof:false,road:286,station:98.7),
        Site(id:22,p:V2(5327.200,8375.800),yaw:-2.7016,shape:.plain,response:.flutter,sale:.tucked,pavement:.asphalt,stitch:22,roof:false,road:283,station:117.2),
        Site(id:23,p:V2(5071.300,9054.000),yaw:1.5708,shape:.ladder,response:.flutter,sale:.tucked,pavement:.asphalt,stitch:23,roof:false,road:335,station:98.7),
        Site(id:24,p:V2(5781.300,9057.200),yaw:0.0000,shape:.canoe,response:.flutter,sale:.traffic,pavement:.paving,stitch:24,roof:false,road:337,station:91.3),
        Site(id:25,p:V2(4899.479,8432.979),yaw:1.6657,shape:.spoiler,response:.peel,sale:.tucked,pavement:.setts,stitch:25,roof:false,road:351,station:102.4),
        Site(id:26,p:V2(4755.183,8530.612),yaw:-1.8577,shape:.plain,response:.peel,sale:.onDrive,pavement:.gravel,stitch:26,roof:false,road:352,station:113.5),
        Site(id:27,p:V2(4811.119,8762.988),yaw:2.5918,shape:.wrappedRails,response:.flutter,sale:.tucked,pavement:.paving,stitch:27,roof:false,road:353,station:169.0),
        Site(id:28,p:V2(4891.566,8811.925),yaw:-1.6513,shape:.plain,response:.flutter,sale:.tucked,pavement:.setts,stitch:28,roof:false,road:354,station:76.5)
    ]
}
