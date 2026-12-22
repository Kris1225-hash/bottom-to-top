import Foundation
import simd

enum NorthSurveyTests {
    // Stable fingerprints cover gameplay geometry even when dictionary
    // storage order differs between launches. Float bits are exact.
    struct Fingerprint {
        var value:UInt64=14_695_981_039_346_656_037
        mutating func add(_ x:UInt64) {value=(value ^ x) &* 1_099_511_628_211}
        mutating func add(_ x:Int) {add(UInt64(bitPattern:Int64(x)))}
        mutating func add(_ x:Float) {add(UInt64(x.bitPattern))}
        mutating func add(_ x:String) {x.utf8.forEach{add(UInt64($0))};add(255)}
        mutating func add(_ p:V2) {add(p.x);add(p.y)}
        mutating func add(_ p:V3) {add(p.x);add(p.y);add(p.z)}
        mutating func add(_ box:OBB) {add(box.p);add(box.half);add(box.r)}
    }

    static func run(_ c:Catalog) {
        var geometry=Fingerprint()
        var layouts=Fingerprint()
        var tiles=0,rows=[String:Int](),homes=[String:Int](),misses=0
        var changed=Set<Int>()
        let w=c.world
        for road in w.roads {
            layout(road,&layouts)
        }
        for key in c.tiles.keys.sorted() {
            tiles+=1
            for lot in c.tiles[key] ?? [] {
                geometry.add(lot.seed);geometry.add(lot.kind.rawValue);geometry.add(lot.p)
                geometry.add(lot.yaw);geometry.add(lot.size);geometry.add(lot.height);geometry.add(lot.sign)
#if !NORTH_BASELINE
                guard let facade=lot.northernFacade else {continue}
                if facade.turnsAway {rows[facade.town,default:0]+=1}
                if facade.home != nil {homes[facade.town,default:0]+=1}
                if !changed.insert(lot.seed).inserted || (21800...23800).contains(lot.p.y) ||
                    SteelValley.nearby(lot.p) || lot.frontage==nil || c.busy(lot.p,0.1)==false ||
                    c.clearForFoot(lot.p,0.37) || lot.size.z<=0 ||
                    facade.home != nil && (lot.size.z>=13.5 || lot.frontage != facade.home || !lot.sign.isEmpty) {misses+=1}
#endif
            }
        }
        for key in c.walls.keys.sorted() {
            for wall in c.walls[key] ?? [] {
                geometry.add(wall.shape);geometry.add(wall.base)
                geometry.add(wall.maxHeight);geometry.add(wall.type);geometry.add(wall.solid ? 1:0)
            }
        }
        for key in c.aprons.keys.sorted() {
            for slab in c.aprons[key] ?? [] {
                geometry.add(slab.a);geometry.add(slab.b);geometry.add(slab.c);geometry.add(slab.d)
            }
        }
        for car in c.vehicles {layouts.add(car.id);layouts.add(car.p);layouts.add(car.yaw);layouts.add(car.model.rawValue);layouts.add(car.color)}
        for marker in c.markers {
            layouts.add(marker.id);layouts.add(marker.type.rawValue);layouts.add(marker.title)
            layouts.add(marker.p);layouts.add(marker.yaw);layouts.add(marker.story)
        }
        for id in c.zebras.keys.sorted() {
            let z=c.zebras[id]!
            layouts.add(z.id);layouts.add(z.p);layouts.add(z.f);layouts.add(z.s);layouts.add(z.half)
        }
        let fingerprint="\(geometry.value),\(layouts.value),\(tiles),\(c.vehicles.count),\(c.markers.count)"
        print("physical fingerprint "+fingerprint)
        let reference=URL(fileURLWithPath:"Build/NorthSurveyBaseline.txt")
#if NORTH_BASELINE
        try! fingerprint.write(to:reference,atomically:true,encoding:.utf8)
#else
        for town in Set(rows.keys).union(homes.keys).sorted() {
            print("\(town): \(rows[town] ?? 0) first-row faces turned, \(homes[town] ?? 0) homes")
        }
        var failed=false
        if Set(rows.keys) != NorthernFacade.motorwayTowns || Set(homes.keys) != ["barnsley","wakefield","carlisle","port1","perth"] || misses>0 {
            failed=true
            print("FAIL northern scope or town coverage • invalid lots \(misses)")
        }
        let before=try? String(contentsOf:reference,encoding:.utf8)
        if let before,before != fingerprint {
            failed=true
            print("FAIL physical layout differs • baseline "+before)
        }
        if failed {exit(1)}
        let result=before==nil ? "physical fingerprint recorded" : "unchanged physical layout"
        print("PASS \(rows.values.reduce(0,+)) first-row turns, \(homes.values.reduce(0,+)) homes, "+result)
#endif
    }

    private static func layout(_ road:Road,_ fingerprint:inout Fingerprint) {
        fingerprint.add(road.a);fingerprint.add(road.b);fingerprint.add(road.code)
        fingerprint.add(road.style.rawValue);fingerprint.add(road.meters)
        for point in road.points {fingerprint.add(point.p);fingerprint.add(point.s)}
    }
}
