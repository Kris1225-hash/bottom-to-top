import Foundation
import simd
@main struct AtlasTest {
    static func main() {
        let w=Network()
        print("main \(Int(w.main.meters)) m, all \(Int(w.roads.reduce(0.0){$0+$1.meters})) m, \(w.roads.count) edges, \(w.nodes.count) nodes, \(w.circles.count) circles, \(w.branches.count) detours")
        var p=w.nodes["lizard"]!, maxGap:Float=0
        for ref in w.main.lanes {
            let r=w.roads[ref.id]; maxGap=max(maxGap,distance(p,r.points.first!.p))
            p=r.points.last!.p
            assert(w.head(ref)==r.b)
        }
        precondition(distance(p,w.nodes["head"]!)<0.01 && maxGap<0.01)
        for k in w.nodes.keys {precondition(w.route("lizard",k) != nil && w.route(k,"head") != nil,"orphan \(k)")}
        print("all nodes connected; primary route max seam", maxGap)
        for circle in w.circles {
            for id in ["s","w","n","e"] {
                let a=w.links[circle.id+id]!.filter({w.roads[$0.id].ring})
                precondition(a.count==1 && !a[0].reverse)
            }
        }
        let catalog=Catalog(w)
        print("lots",catalog.tiles.values.reduce(0){$0+$1.count},"parked",catalog.vehicles.count,"sites",catalog.markers.count)
        var hits=0
        for site in catalog.markers {
            if length(catalog.obstruction(site.p,0.41))>0.01 || w.floorY(site.p)<0 {print("site conflict",site.id,site.p);hits+=1}
        }
        for car in catalog.vehicles {
            if length(catalog.obstruction(car.p,1.03))>0.1 || w.floorY(car.p)<0 {print("car conflict",car.id,car.p);hits+=1}
        }
        var failed = [Int:Float]()
        for step in 0..<Int(w.main.meters) {
            let p=w.sample(w.main,Float(step)).p
            let n=length(catalog.obstruction(p,1.08))
            if n>0.04 || w.floorY(p)<0 { failed[w.main.index(Float(step))]=Float(step) }
        }
        print("main blocked",failed.count,failed.values.sorted(),"conflicts",hits)
        for key in ["green","helstons","truros","stones","h8s","h6s","don","scotchs","pass","groats","head"] {
            let a=w.place(key)
            print(key,a.p,a.s)
        }
    }
}
