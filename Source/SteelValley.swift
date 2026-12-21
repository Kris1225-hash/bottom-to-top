import Foundation
import simd

// A stand is tied to the kerb of one directed lane. A bus coming the
// other way cannot collect a crowd by opening into oncoming traffic.
struct BusStand {
    let key,title:String
    let lane:LaneRef
    let distance:Float
    let centre,forward:V2
    let edge:Float
    var across:V2 {right(forward)}
    var yaw:Float {yawOf(forward)}
    var streetYaw:Float {yawOf(across)}
    var shelter:V2 {point(-3.42,0.28)}
    var flag:V2 {point(-0.67,4.16)}
    var dock:V2 {point(1.58,0)}
    var kerb:V2 {centre-across*edge}
    func point(_ x:Float,_ z:Float)->V2 {kerb+across*x+forward*z}
    func local(_ p:V2)->V2 {let d=p-kerb;return V2(dot(d,across),dot(d,forward))}
    init(_ w:Network,_ key:String,_ title:String,_ from:String,_ to:String,_ at:Float) {
        let ref=w.links[from]!.first{w.head($0)==to}!
        let road=w.roads[ref.id]
        let sample=road.sample(at,reverse:ref.reverse)
        self.key=key;self.title=title;lane=ref;distance=at
        centre=sample.p;forward=sample.f;edge=road.style.width*0.5
    }
}
struct SteelValley {
    static let job=15,start="riverClock",bus="wrenDuty"
    // Save decoding runs without the road network. The atlas checks this
    // anchor against the physical clock mat after every map edit.
    static let clockAnchor=V2(4626.8,13555.9)
    let depot:BusStand
    let stops:[BusStand]
    var terminal:BusStand {stops[7]}
    init(_ w:Network) {
        depot=BusStand(w,"wren","River Street depot","mill2","work0",121)
        stops=[
            BusStand(w,"cast","Melt Shop","work0","don",78),
            BusStand(w,"press","Picture Palace","don","sheffieldn",118),
            BusStand(w,"forgeWest","West Street","sheffieldw","mill0",54),
            BusStand(w,"cutlers","Cutlers’ Row","mill1","mill2",128),
            BusStand(w,"banner","Crown Works","sheffielde","foundry0",92),
            BusStand(w,"wicker","Wicker Arches","foundry1","foundry2",45),
            BusStand(w,"grind","Forge Road","foundry2","furnace",172),
            BusStand(w,"steelEnd","Steel End","furnace","steel",181)
        ]
    }
    static func nearby(_ p:V2,_ padding:Float=0)->Bool {
        abs(p.y-13525)<495+padding && abs(p.x-4810)<410+padding
    }
    // Positive X points into the road. Leave the pavement and both doors
    // clear even when another vehicle draws up to the front of the bus.
    func landscape(_ p:V2,_ original:Float)->Float {
        // The four metre landscape grid can otherwise cut through the
        // office floor. Blend into the hill behind the compound.
        if SteelEnd.near(p) {return SteelEnd.ground(p,original)}
        if distance_squared(p,bay)<sq(28) {
            let q=abs(depot.local(p)-V2(-6.27,0))
            let d=max(q.x-4.55,q.y-10.6)
            let level=grade(p.y)+0.04
            return min(original,mix(level,original,ease(4.3,12.5,d)))
        }
        return original
    }
    var bay:V2 {depot.point(-4.575,0)}
    var office:V2 {depot.point(-8.66,-5.6)}
    var punch:V2 {depot.point(-6.66,-4.68)}
    func blocksFootway(_ p:V2)->Bool {
        guard Self.nearby(p,20) else {return false}
        if distance_squared(p,bay)<sq(11.45) {return true}
        for stop in stops where distance_squared(stop.kerb,p)<110 {
            let d=stop.local(p)
            if d.x < -0.1 && d.x > -5.2 && abs(d.y)<6.68 {return true}
        }
        return false
    }
    func install(_ c:Catalog) {
        _=c.park(.wren,bay,depot.yaw)
        let d=depot
        let a=d.point(-10.61,-10.54),b=d.point(-10.61,10.54)
        let e=d.point(-1.921,-10.54),f=d.point(-1.921,10.54)
        let w=c.world
        c.install(Forecourt(a:w.asphalt(a,0.094),b:w.asphalt(b,0.094),
                            c:w.asphalt(f,0.094),d:w.asphalt(e,0.094),f:d.forward,
                            width:8.689,left:21.08,rightDepth:21.08,stone:0x706f6b,
                            capLeft:true,capRight:false,capEnd:true,service:true),Tile(bay))
        c.reserve(OBB(d.point(-6.27,0),V2(9.2,21.4),d.yaw))
        for x:Float in [-14,0] {for z:Float in [-16,0,16] {c.setDetail(d.point(x,z))}}
        c.addWall(OBB(d.point(-10.39,0),V2(0.32,20.6),d.yaw),1.22,c.contactY(bay),9)
        c.addWall(OBB(office,V2(3.17,1.9),d.streetYaw),3.62,c.contactY(office),9)
        for s in stops {s.install(c)}
        SteelEnd.install(c)
        // Objective pins must not reseed the surrounding foundry lots.
        func pin(_ id:String,_ kind:SiteType,_ title:String,_ point:V2,_ yaw:Float) {
            c.lookup[id]=c.markers.count
            c.markers.append(Site(id:id,type:kind,title:title,p:point,yaw:yaw,story:Self.job))
        }
        pin(Self.start,.job,"Clocking off",punch,d.streetYaw)
        pin(Self.bus,.cache,"Wren 24",bay,d.yaw)
        for (i,s) in stops.enumerated() {pin(Self.stand(i),.board,s.title,s.dock,s.yaw)}
        // The staff box already has its own body and an east-facing interaction point.
        pin(SteelEnd.dispatchID,.board,"Platform staff box",SteelEnd.release,pi/2)
    }
}

extension BusStand {
    func install(_ c:Catalog) {
        // Extend the footway behind the shelter and leave a clear path
        // down its open side. The sloping apron follows the street grade.
        let w=c.world,h=w.roads[lane.id].surfaceLift
        func corner(_ x:Float,_ z:Float)->V3 {w.asphalt(point(x,z),h+0.101)}
        let apron=Forecourt(a:corner(-4.94,-3.34),b:corner(-4.94,3.9),
                            c:corner(-2.11,3.9),d:corner(-2.11,-3.34),
                            f:forward,width:2.83,left:7.24,rightDepth:7.24,
                            stone:0x9d9991,capLeft:true,capRight:false,capEnd:true)
        c.install(apron,Tile(kerb))
        c.reserve(OBB(point(-2.57,0),V2(5.22,13.36),yaw))
        func wall(_ x:Float,_ z:Float,_ width:Float,_ depth:Float,_ h:Float) {
            let p=shelter-forward*x+across*z
            c.addWall(OBB(p,V2(width,depth),streetYaw),h,c.contactY(p),9)
        }
        wall(0,-0.76,3.43,0.085,2.68)
        wall(0,-0.508,1.82,0.427,0.51)
        for x:Float in [-1.68,1.68] {
            wall(x,-0.348,0.092,0.865,1.28)
            wall(x,0.7,0.133,0.133,2.65)
        }
        c.addWall(OBB(flag,V2(0.16,0.16),streetYaw),3.15,c.contactY(flag),9)
    }
}

enum WrenCab {
    static let threshold=V3(-1.154,0.329,2.597)
    // Leave the aisle free between the driver's partition and the bell pole.
    static let reader=V3(-0.071,0.329,2.76)
    static let shelf=V3(-0.874,0.92,1.341)
    static let back=V3(0,0.780,-3.318)
    static let floor:Float=0.329
    // Front row toes stop behind the front wheel boxes. The rearmost
    // seat backs finish ahead of the raised deck at Z -1.55.
    static let chairs:[V3]=[Float(0.172),-0.558,-1.288].flatMap {z in
        [V3(-0.788,floor,z),V3(0.788,floor,z)]
    }
    static let passengers:[V3]=chairs+[-0.789,-0.263,0.263,0.789].map{back+V3($0,0,0)}
}

extension SteelValley {
    static func stand(_ index:Int)->String {"steelStop"+String(index)}
    static func order(_ east:Bool)->[Int] {east ? [0,1,4,5,6,7]:[0,1,2,3,7]}
}
