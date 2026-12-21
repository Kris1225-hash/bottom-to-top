import Foundation
import simd

extension Assemblies {
    static func headlands(_ c:Catalog)throws {
        func check(_ ok:Bool,_ why:String)throws {
            if !ok {throw GameError.message("Headlands • "+why)}
        }
        let world=c.world
        let rocks=SeaRock.all
        try check(Set(rocks.map{$0.centre}).count==rocks.count,"duplicate seam anchor")
        try check(SeaRock.groups.values.reduce(0){$0+$1.count}==rocks.count,"missing stream owner")
        var nearest:Float=Float.greatestFiniteMagnitude
        var minimum:Float=Float.greatestFiniteMagnitude
        for rock in rocks {
            let p=rock.centre
            let distance=world.nearest(p,extended:true).dist-rock.span
            nearest=min(nearest,distance)
            try check(distance>8,"lane margin \(distance) at \(p)")
            if rock.fresh {
                try check(HillLoch.bank(p) < -7,"dry loch skerry \(p)")
            } else if Headland.reach(p)<0.5 {
                try check(inlet(p) < -6,"dry skerry \(p) depth \(inlet(p))")
            }
            for plan in world.districts {
                for returning in [false,true] {
                    var trip=Passage(plan:plan,returning:returning)
                    let start=trip.boat
                    trip.elapsed=trip.total*0.5-0.0002
                    let end=trip.boat
                    let q=lerp(start,end,nearestT(p,start,end))
                    let clear=simd_distance(q,p)-rock.span-15.5
                    minimum=min(minimum,clear)
                    try check(clear>4.8,"rock in \(plan.id) ferry lane at \(p)")
                }
            }
        }
        var steps=0
        let g=Game(c,SaveBank())
        g.automatic=false
        for n in [false,true] {
            let xs:[Float]=n ? [1371,1408,1451,1504,1522]:[-71,-31,14,61,119]
            for x in xs {
                let z=Headland.front(x,n)
                let f:Float=n ? -1:1
                var stopped=false
                for k in 0..<240 {
                    let p=V2(x,z+f*(44-Float(k)*0.25))
                    if g.floorHazard(p) {
                        try check(k>18,"shore blocked too early \(p)")
                        stopped=true;break
                    }
                    let h=c.contactY(p)
                    try check(abs(h-c.groundMesh(p))<0.45 || world.edgeDistance(p)<4,"feet over cliff \(p)")
                    try check(h>2.37,"walk into water at \(p)")
                    steps+=1
                }
                try check(stopped,"no stop near \(x)")
            }
        }
        let empty=TileBuilder(c,Tile(V2(32,-459)),0)
        empty.landscape()
        let water=Paint.water.rawValue
        try check(empty.mesh.v.filter{$0.mat==water}.count==6,"open water should be two triangles")
        let arch=rocks.first{$0.kind == .seaarch}!
        for lod in 0...2 {
            let patch=TileBuilder(c,Tile(arch.centre),lod)
            patch.landscape()
            let vertices=patch.mesh.v.filter{$0.mat==water}
            try check(!vertices.isEmpty && vertices.allSatisfy{$0.pos.y==0 && $0.normal.y>31990},"displaced water")
            try check(vertices.contains{$0.tint.y>213},"wash missing in \(lod)")
        }
        print(String(format:"PASS • %d rock groups • %.1f m minimum road centre margin • %.1f m ferry envelope clearance • %d shore steps • arch 7 × 6 m, both levels",rocks.count,nearest,minimum,steps))
    }
}
