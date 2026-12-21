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
    var bay:V2 {depot.point(-4.575,0)}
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
    }
}

enum WrenCab {
    static let threshold=V3(-1.154,0.329,2.597)
    static let reader=V3(-0.129,0.329,2.009)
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
