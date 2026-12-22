import Foundation
import simd
import simd

extension Assemblies {
    static func harbourStopArt() throws {
        let c=Catalog(Network())
        guard let plot=c.harbourStop else {throw GameError.message("Harbour Parade missing")}
        let sites=Set(plot.paving.keys).union([Tile(xz(plot.home.origin)),Tile(xz(plot.shelter.origin))])
        var failed=0,checks=0
        func check(_ yes:Bool,_ title:String) {
            checks+=1
            if !yes {failed+=1}
            print(yes ? "PASS":"FAIL",title)
        }

        for lod in 0...2 {
            var count=0,source=[V3](),copy=[Label3D](),invalid=0,bury:Float=0
            for tile in sites.sorted() {
                let builder=TileBuilder(c,tile,lod)
                let marker=Basis(V3(18,2,16),0.19,0.17,0.12)
                builder.mesh.t=marker
                builder.harbourParadeScenery()
                let mesh=builder.mesh
                count+=mesh.count/3
                source+=mesh.lamps
                copy+=mesh.labels
                if marker.p != mesh.t.p || marker.x != mesh.t.x {invalid+=1}
                for i in stride(from:0,to:mesh.count,by:3) {
                    let triangle=mesh.v[i...i+2],first=triangle.first!
                    if triangle.contains(where:{!all($0.pos .< V3(700,100,1500)) ||
                                                !all($0.pos .> V3(250,10,1150))}) {invalid+=1}
                    if triangle.contains(where:{$0.mat != first.mat}) {invalid+=1}
                    if first.normal.y>28000 &&
                        (first.mat==Paint.paving.rawValue || first.mat==Paint.flagstone.rawValue ||
                         first.mat==Paint.road.rawValue) {
                        let centre=triangle.reduce(V3.zero){$0+$1.pos}/3
                        bury=min(bury,centre.y-c.groundMesh(xz(centre)))
                    }
                }
            }
            check(count>0 && count<[3400,1550,950][lod] && invalid==0,
                  "LOD \(lod) \(count) total triangles with finite bounds and unchanged mesh basis")
            check(bury>(-0.004),"LOD \(lod) finished paving clears terrain • \(bury) m")
            check(source.count==(lod<2 ? 2:0),"LOD \(lod) coach and doorstep lighting at gameplay distances")
            if lod<2 {
                check(copy.contains{$0.text.contains("HARBOUR PARADE") && dot($0.f,v3(plot.shelter.front))>0.99} &&
                      copy.contains{$0.text=="TRURO"},"LOD \(lod) stop name reads from the drive and boarding side")
            }
        }

        let h=plot.home
        let mesh=Mesh()
        mesh.harbourTerrace(plot,0)
        let brass=mesh.v.filter{$0.mat==Paint.metal.rawValue && distance($0.pos,plot.bell)<0.131}
        let bellTop=brass.map{dot(xz($0.pos)-xz(plot.bell),h.front)}.max() ?? 0
        check(brass.count>140 && bellTop>0.020,"raised brass bell has a solid bezel and proud button at its input pose")
        var lit=0
        let road=c.world.roads[plot.road.id]
        for i in 0...12 {
            let u=Float(i-6)*2.8
            let eye=road.sample(plot.vanStation+u,reverse:plot.road.reverse,offset:-road.style.lane).p
            if c.clearSight(eye,plot.queue.p,c.contactY(eye)+1.40,plot.queue.world.y+2.32,aerial:true) {lit+=1}
        }
        check(lit>=8,"coach location is revealed from \(lit)/13 lane samples")
        print(checks,"checks,",failed,"failed")
        if failed>0 {throw GameError.message("Harbour Parade art checks failed")}
    }
}
