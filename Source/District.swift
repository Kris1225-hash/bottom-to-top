import Foundation
import simd

// District files use origin-relative metres, so an author can move a whole
// road graph without manually relocating its lots or terminal.
struct DistrictPlan:Codable {
    struct Way:Codable {let code,surface:String;let keys:[String]}
    struct Settlement:Codable {let key,title:String;let radius:Float;let kind:Int}
    struct Prop:Codable {let kind:String;let at:V2;let yaw:Float;let size:V3;let sign:String?;let reservation:V2?}
    struct Motor:Codable {let kind:Int;let at:V2;let yaw:Float}
    struct Card:Codable {let title:String;let at:V2}
    var id,name:String
    var origin:V2
    var port,localPier,localName,departure,berth:String
    var localOffset,boat,outward,mainBoat,mainOut:V2
    var duration:Float
    var nodes:[String:V2]
    var ways:[Way]
    var towns:[Settlement]
    var lots:[Prop]
    var cars:[Motor]
    var cards:[Card]
    var shop,jobStart:V2
    var jobGateA,jobGateB:String
    var jobEnd:V2
    func key(_ name:String)->String {id+"/"+name}
    func position(_ node:String)->V2 {origin+nodes[node]!}
    var dock:V2 {position(berth)+localOffset}
    func validate()throws {
        func valid(_ ok:Bool,_ field:String)throws {
            guard ok else {throw NSError(domain:"Hard Shoulder FM",code:2,userInfo:[NSLocalizedDescriptionKey:"Invalid district \(id), field \(field)"])}
        }
        try valid(!id.isEmpty && !nodes.isEmpty,"identity")
        try valid(nodes[berth] != nil && nodes[jobGateA] != nil && nodes[jobGateB] != nil,"port or gate")
        try valid(towns.allSatisfy{nodes[$0.key] != nil && $0.radius>25},"settlements")
        try valid(lots.allSatisfy{$0.size.min()>0 && distance($0.at,$0.reservation ?? $0.at)<80},"lot extent or parcel")
        try valid(cars.allSatisfy{(0...7).contains($0.kind)},"motors")
        try valid(duration>=4 && duration<=60 && length(outward)>0 && length(mainOut)>0,"sailing")
        var friends=[String:[String]]()
        for way in ways {
            try valid(way.keys.count>1 && ["lane","primary","quay","urban","avenue","trail","motorway"].contains(way.surface),"road type")
            for (a,b) in zip(way.keys,way.keys.dropFirst()) {
                try valid(nodes[a] != nil && nodes[b] != nil,"\(a)/\(b)")
                try valid(distance(nodes[a]!,nodes[b]!)>5,"zero road")
                friends[a,default:[]].append(b);friends[b,default:[]].append(a)
            }
        }
        var known=Set<String>(),stack=[berth]
        while let a=stack.popLast() {if known.insert(a).inserted {stack+=(friends[a] ?? [])}}
        try valid(known.count==nodes.count,"disconnected roads")
    }
    static func input(_ url:URL)throws->DistrictPlan {
        let bytes=try Data(contentsOf:url)
        let world=try JSONDecoder().decode(DistrictPlan.self,from:bytes)
        try world.validate()
        return world
    }
    static func loadAll()->[DistrictPlan] {
        let fm=FileManager.default
        let folder=Bundle.main.resourceURL?.appendingPathComponent("Districts",isDirectory:true)
        let packaged=folder.map{fm.fileExists(atPath:$0.path)} ?? false
        let source=URL(fileURLWithPath:fm.currentDirectoryPath).appendingPathComponent("World/Districts")
        let root=packaged ? folder!:source
        guard let files=try? fm.contentsOfDirectory(at:root,includingPropertiesForKeys:nil) else {return []}
        return files.sorted{$0.lastPathComponent<$1.lastPathComponent}.compactMap {file in
            do {
                if packaged && file.pathExtension=="bttworld" {
                    let plan=try PropertyListDecoder().decode(DistrictPlan.self,from:Data(contentsOf:file))
                    try plan.validate()
                    return plan
                }
                if !packaged && file.pathExtension=="json" {return try input(file)}
            } catch {fputs("District unavailable • \(file.lastPathComponent): \(error.localizedDescription)\n",stderr)}
            return nil
        }
    }
}

// A vehicle linkspan has one longitudinal coordinate from the ferry's waterline
// origin inland. Rendering, shoreline cuts and traffic all use this profile.
struct Linkspan {
    let site:String
    let berth:V2
    let bow:V2
    let end:Float
    let offset:Float
    let shoreHeight:Float
    static let toe:Float=17.44
    static let deck:Float=2.62
    var railEnd:Float {end-22}
    init(_ id:String,_ boat:V2,_ out:V2,_ shore:V2,_ y:Float) {
        site=id;berth=boat;bow=unit(out)
        end=max(47,dot(boat-shore,bow))
        offset=dot(shore-boat,right(bow))
        shoreHeight=y
    }
    @inline(__always) func lateral(_ d:Float)->Float {
        offset*ease(32,end-6,d)
    }
    @inline(__always) func center(_ d:Float)->V2 {berth-bow*d+right(bow)*lateral(d)}
    @inline(__always) func height(_ d:Float)->Float {
        let u=sat((d-32)/(end-38))
        let ramp=u<0.12 ? u*u/0.24:u>0.88 ? 0.88-sq(1-u)/0.24:u-0.06
        return mix(Self.deck,shoreHeight,ramp/0.88)
    }
    @inline(__always) func point(_ d:Float,_ x:Float=0,_ lift:Float=0)->V3 {
        v3(center(d)+right(bow)*x,height(d)+lift)
    }
    @inline(__always) func coordinates(_ p:V2)->V2 {
        let delta=p-berth,d = -dot(delta,bow)
        return V2(dot(delta,right(bow))-lateral(d),d)
    }
}
