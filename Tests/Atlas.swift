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
            precondition(w.head(ref)==r.b)
        }
        precondition(distance(p,w.nodes["head"]!)<0.01 && maxGap<0.01)
        for d in w.districts {
            for k in d.nodes.keys {precondition(w.route(d.key(d.berth),d.key(k)) != nil && w.route(d.key(k),d.key(d.berth)) != nil,"orphan district node "+k)}
            let length=w.roads.filter{$0.a.hasPrefix(d.id+"/")}.reduce(Float(0)){$0+$1.meters}
            print(d.name,d.nodes.count,"nodes /",Int(length),"m of roads")
        }
        for k in w.nodes.keys where !k.contains("/") {precondition(w.route("lizard",k) != nil && w.route(k,"head") != nil,"orphan \(k)")}
        print("all nodes connected; primary route max seam", maxGap)
        for circle in w.circles {
            for id in ["s","w","n","e"] {
                let a=w.links[circle.id+id]!.filter({w.roads[$0.id].ring})
                precondition(a.count==1 && !a[0].reverse)
            }
        }
        let catalog=Catalog(w)
        print("lots",catalog.tiles.values.reduce(0){$0+$1.count},"parked",catalog.vehicles.count,"sites",catalog.markers.count)
        let streets=catalog.tiles.values.flatMap{$0}.filter{$0.kind == .office || $0.kind == .city}
        let truro=streets.filter{distance($0.p,V2(382,1320))<248}
        let northBank=streets.filter{$0.p.y>31400 && $0.p.x>0}
        let mk=streets.filter{distance($0.p,V2(5430,8620))<750}
        let grid=w.circles.filter{$0.center.y>7850 && $0.center.y<9430}
        precondition(!truro.isEmpty && truro.allSatisfy{$0.size.y<=9})
        precondition(northBank.allSatisfy{$0.size.y<=5})
        precondition(grid.count==15 && !mk.isEmpty && mk.allSatisfy{$0.size.y<=32})
        print("Truro",truro.count,"commercial plots up to",truro.map{$0.size.y}.max()!,"m • MK",grid.count,"roundabouts • northern firth bank",northBank.count,"low buildings")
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
        var checks=0
        for r in w.roads {
            let offsets:[Float]=r.ring ? [0]:r.style.dual ? [-r.style.lane,-r.style.width*0.127,r.style.width*0.127,r.style.lane]:[-r.style.lane,r.style.lane]
            for offset in offsets {
            for i in 0..<Int(r.meters) {
                let p=r.sample(Float(i),offset:offset).p
                checks+=1
                if length(catalog.obstruction(p,1.18))>0.03 || w.floorY(p)<0.78 {
                    print("road obstruction",r.a,r.b,p,offset,length(catalog.obstruction(p,1.18)),w.floorY(p))
                    hits+=1;break
                }
            }
        }
        }
        var pierTests=0
        for span in w.linkspans {
            var previous=Linkspan.deck
            for d in stride(from:Float(19),to:span.end,by:1) {
                for side:Float in [-1.6,0,1.6] {
                    let p=xz(span.point(d,side))
                    let floor=w.floorY(p)
                    if abs(floor-span.height(d))>0.08 || floor<2 || length(catalog.obstruction(p,1.1))>0.04 || abs(floor-previous)>0.48 {
                        print("Linkspan obstruction",span.site,d,side,"y",floor,"expected",span.height(d),"hit",length(catalog.obstruction(p,1.1)))
                        hits+=1;break
                    }
                    pierTests+=1
                }
                previous=span.height(d)
            }
        }
        precondition(w.linkspans.count==2*w.districts.count)
        print(w.linkspans.count,"ferry approaches",pierTests,"surface and clearance samples")
        print("checked lane metres",checks)
        print("main blocked",failed.count,failed.values.sorted(),"conflicts",hits)
        for key in ["green","helstons","truros","stones","h8s","h6s","don","scotchs","pass","groats","head"] {
            let a=w.place(key)
            print(key,a.p,a.s)
        }
        if hits>0 || !failed.isEmpty {exit(1)}
        print("PASS")
    }
}
