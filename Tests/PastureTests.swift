import Foundation
import simd

enum PastureTests {
    static func check(_ atlas:Catalog)->Int {
        let w=atlas.world
        var gates=0,stiles=0,stone=0,green=0,bales=0,flock=0
        var bad=0,detached=0,roadHits=0,hover=0,samples=0
        var warp:Float=0,clearance=Float.infinity
        var high:Float=0
        func fail(_ s:String) {if bad<6 {print("Field check • "+s)};bad+=1}
        for tile in w.drawing.keys.sorted() {
            let map=atlas.fields(tile)
            for q in map.pieces {
                let p=q.center
                warp=max(warp,distance(p,Holding.field(Holding.survey(p))))
                if Tile(p) != tile || q.span<0.19 {fail("bad tile assignment or length at \(p)")}
                for i in 0...6 {
                    let u=Float(i)/6
                    let loc=lerp(q.a,q.b,u)
                    let margin=w.edgeDistance(loc)-q.kind.depth/2
                    samples+=1
                    clearance=min(clearance,margin)
                    if margin<3.6 {roadHits+=1;fail("road at \(loc), \(q.kind) gap \(margin)")}
                }
                switch q.kind {
                case .hedge:green+=1
                case .dyke:stone+=1
                case .bale:bales+=1
                case .fivebar,.stile:
                    if q.kind == .stile {stiles+=1} else {gates+=1}
                    if length_squared(atlas.countryCollision(p,0.99))<0.1 {fail("no car collision at \(p)")}
                    let lift=length_squared(atlas.countryCollision(p,0.37,0.91))
                    if q.kind == .stile && lift>0.03 {fail("stile blocked at \(p)")}
                    if q.kind == .fivebar && lift<0.03 {fail("gate passable at \(p)")}
                    for end in [q.a,q.b] {
                        let key=Tile(end)
                        var attached=false
                        for j in -1...1 {for i in -1...1 where !attached {
                            let near=key.offset(i,j)
                            if distance_squared(near.mid,end)>sq(97) {continue}
                            attached=atlas.fields(near).pieces.contains {
                                ($0.kind == .dyke || $0.kind == .hedge) &&
                                    min(distance_squared($0.a,end),distance_squared($0.b,end))<sq(0.025)
                            }
                        }}
                        if !attached {detached+=1;fail("end of \(q.kind) at \(end) is free")}
                    }
                    let h=atlas.groundMesh(p)
                    let avg=(atlas.groundMesh(q.a)+atlas.groundMesh(q.b))*0.5
                    let off=abs(avg-h)
                    high=max(high,off)
                    if off>0.19 {hover+=1;fail("uneven ground \(off) at \(q.kind) \(p)")}
                }
            }
            for item in map.flock {
                flock+=1
                if Tile(item.p) != tile || w.edgeDistance(item.p)<6 {fail("sheep on road \(item.p)")}
            }
        }
        if gates<100 || stiles<45 || bales<300 || flock<700 || warp>0.023 {fail("incomplete field coverage")}
        print("road tiles \(w.drawing.count) • \(gates) gates • \(stiles) stiles • \(bales) bales • \(flock) sheep")
        print("\(stone) dry-stone spans • \(green) hedge spans • \(samples) road probes • minimum clearance \(clearance) m")
        print("field inverse map error \(warp) m • peak seat gap \(high) m • \(hover) uneven bases • \(detached) open ends • \(roadHits) lane overlaps")
        return bad
    }
}
