import Foundation
import simd

enum StairClearanceTests {
    private struct Key:Hashable {
        let seed:Int
        let p:V2
    }
    static func run(_ c:Catalog) {
        var checks=0,fails=0
        func check(_ yes:Bool,_ name:String) {
            if !yes {fails+=1;print("FAIL "+name)}
            checks+=1
        }
        let lots=c.tiles.values.flatMap{$0}
        let eligible=lots.filter{$0.seed<540_000 && $0.frontage?.tenement==true && Canting.here($0.p,91)}
        let seeds=Set(eligible.map{$0.seed})
        var seen=Set<Key>()
        let flags=c.stairFlagstones.keys.sorted().flatMap{c.stairFlagstones[$0] ?? []}.filter {
            seen.insert(Key(seed:$0.seed,p:$0.p)).inserted
        }
        check(!flags.isEmpty,"generated fronts")
        check(flags.allSatisfy{seeds.contains($0.seed)},"only pre-existing Glasgow tenements")
        let courts=flags
        let planted=courts.filter(\.planted)
        check(!planted.isEmpty,"wide house fronts include planted courts")
        print("Stairs • \(eligible.count) eligible lots • \(Set(courts.map{$0.seed}).count) improved lots • \(courts.count) courts • \(planted.count) planted")
        print("Stairs • \(c.stairFlagstones.count) visible tiles and suppression buffers")
        let rear=c.stairRearPaths()
        for flag in flags {
            check(c.stairFloorClearOfLegacy(flag,rear),"legacy wall, driveway, pavement or car overlap at \(flag.seed) \(flag.p)")
            check(c.stairCovers(flag.box.p),"plant suppression at \(flag.seed)")
            for tile in flag.tiles(3.1) {check(c.stairFlagstones[tile]?.contains(where:{$0.p==flag.p})==true,"tile seam at \(flag.seed)")}
        }
        for i in flags.indices {
            for j in flags.indices where j<i && distance_squared(flags[i].box.p,flags[j].box.p)<sq(30) {
                check(flags[i].box.penetration(flags[j].box)<0.0021,"flagstones intersect at \(flags[i].seed), \(flags[j].seed)")
            }
        }
        for garden in planted {
            let wing=StairFlagstones.plantedWidth
            check(garden.half-wing>=2.32 && garden.plantedEnd-StairFlagstones.plantedStart>=1.38,
                  "planting stays beside a broad walk at \(garden.seed)")
        }
        let cameraStair=courts.filter{$0.seed==9822}
        check(cameraStair.contains(where:{$0.planted}),"the reference camera's front steps receive a planted flagstone court")
        for flag in cameraStair {
            print("9822 court • start \(flag.p) • depth \(flag.depth) m • width \(flag.half*2) m")
        }
        for address in [9818,9864] {
            print("Existing front \(address) • \(courts.filter{$0.seed==address}.count) additional courts")
        }
        print("Stairs • \(checks) checks • \(fails) failures")
        if fails>0 {exit(1)}
    }
}
