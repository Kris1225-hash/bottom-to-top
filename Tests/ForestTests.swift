import Foundation
import simd

enum ForestTests {
    static func check(_ c:Catalog)->Int {
        var total=[0,0,0,0],dense=0,clearings=0,probes=0,samples=0
        var bad=0,low:Float=999,high:Float=0,lane:Float=999,checks=0
        let w=c.world
        func fail(_ s:String) {if bad<8 {print("Stand error • "+s)};bad+=1}
        for z in 188..<275 {for x in -3..<27 {
            let key=Tile(x,z)
            let chunk=c.fields(key)
            if key.seed.isMultiple(of:11) && chunk.trees != c.makeFields(key).trees {fail("different seed replay at \(key)")}
            if chunk.trees.count>112 {dense+=1}
            if chunk.trees.isEmpty {clearings+=1}
            for tree in chunk.trees {
                total[tree.kind.rawValue]+=1
                let p=tree.p
                let e=w.edgeDistance(p)
                lane=min(lane,e-tree.crown)
                if Tile(p) != key || e<=11.5 || DeerGround.reserved(p,4.4) || c.busy(p,3.6) ||
                    c.driveway(p) || inlet(p)<17 || isBridge(p) || w.town(p,margin:8) != nil {fail("reserved at \(p)")}
                let a=Tile(p-3),b=Tile(p+3)
                for j in a.z...b.z {for i in a.x...b.x {
                    let land=c.fields(Tile(i,j))
                    if land.covered(p,tree.radius+0.16) {fail("wall, gate, bale or sheep at \(p)")}
                    if land.trees.contains(where:{$0.p != p && distance_squared($0.p,p)<sq(2.87)}) {fail("crowded trunks at \(p)")}
                }}
                if tree.detail<0.066 {
                    let r:Float=0.37
                    let d=c.countryCollision(p,r)
                    if abs(length(d)-tree.radius-r)>0.004 || length(c.countryCollision(p+d,r))>0.004 {fail("trunk push \(p)")}
                    probes+=1
                }
                let band=HighlandWoods.Band(p)
                for step:Float in [4,8,16] {
                    let y=c.groundMesh(p,step)
                    if y<0.02 || (HillLoch.contains(p) && y<HillLoch.level) {fail("submerged at \(p), level \(step)")}
                    if band.cover(y,y-grade(p.y))>band.upperBound+0.0001 {fail("cover exceeds bound \(p)")}
                    low=min(y,low);high=max(y,high);samples+=1
                }
            }
        }}
        for car in c.vehicles where HighlandWoods.region(car.p) {
            let a=Tile(car.p-4),b=Tile(car.p+4)
            for j in a.z...b.z {for i in a.x...b.x {
                if c.fields(Tile(i,j)).trees.contains(where:{car.box.distanceTo($0.p)<$0.radius+0.6}) {fail("car \(car.id) in grove")}
            }}
            checks+=1
        }
        if total.min()!<250 || clearings<80 || dense<20 || lane<4 || probes<600 {fail("missing habitat or road gap")}
        print("Caledonian woods • trees \(total) • \(dense) full tiles, \(clearings) clear • minimum estimated crown gap \(lane) m")
        print("Trunks • \(samples) terrain probes • \(low)–\(high) m • \(probes) collision recoveries • \(checks) parked cars • \(bad) errors")
        return bad
    }
}
