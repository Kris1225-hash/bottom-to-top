import Foundation
import simd

extension TestArtPack {
    // Cut the packed hull with a line parallel to its X axis. Start at the
    // centreline and take the first skin on each side to ignore the anchor.
    static func coastalProfiles(_ directory:String="art/Packs") throws {
        func pack(_ name:String)throws->ArtPack {
            try ArtPack(Data(contentsOf:URL(fileURLWithPath:directory+"/"+name+".btm")))
        }
        let ferry=try pack("ferry"),towns=try pack("towns")
        // Check several heights at the very end of the flared stem as well.
        // The inside of the bulwark used to sit directly on its outer cap,
        // which let alternating triangles from the cream lining show through.
        var clearance=Float.infinity,sections=0
        for level in 0...2 {
            let key=ArtKey(name:"northline",level:level)
            guard let hull=ferry.models[key]?.parts.first(where:{$0.name=="body"}) else {
                throw GameError.message("Missing Northline stem")
            }
            let caps=hull.pieces.flatMap{$0.faces}.filter { t in
                max(t.a.z,t.b.z,t.c.z)>14.6 && abs(t.n.z)>0.05
            }
            for i in 0..<12 {
                let x = -0.073+0.013*Float(i)
                for j in 0..<15 {
                    let y=3.611+0.055*Float(j)
                    var front = -Float.infinity, inside = -Float.infinity
                    for f in caps {
                        let ab=f.b-f.a,ac=f.c-f.a
                        let dx=x-f.a.x,dy=y-f.a.y
                        let det=ab.x*ac.y-ab.y*ac.x
                        if abs(det)<1e-7 {continue}
                        let u=(dx*ac.y-dy*ac.x)/det,v=(ab.x*dy-ab.y*dx)/det
                        if u < -1e-5 || v < -1e-5 || u+v>1.00001 {continue}
                        let z=f.a.z+ab.z*u+ac.z*v
                        if f.n.z>0 {front=max(front,z)} else {inside=max(inside,z)}
                    }
                    guard front>15.18,inside>14.6,front-inside>0.02 else {
                        throw GameError.message("Stem closure L\(level) at \(x), \(y) • outside \(front) inside \(inside)")
                    }
                    clearance=min(clearance,front-inside)
                    sections+=1
                }
            }
        }
        print("PASS • \(sections) Northline stem probes • minimum separation \(clearance) m")
        var worst:Float=0,probes=0
        for level in 0...1 {
            let key=ArtKey(name:"northline",level:level)
            guard let ship=ferry.models[key],let hull=ship.parts.first(where:{$0.name=="body"}),
                  hull.pivot == .zero else {throw GameError.message("Missing Northline hull")}
            let panels=hull.pieces.flatMap{$0.faces}.filter{ f in
                max(f.a.z,f.b.z,f.c.z)>8 && min(f.a.y,f.b.y,f.c.y)<2.55 &&
                max(f.a.y,f.b.y,f.c.y)>0.34 && abs(f.n.x)>0.01
            }
            for n in 0..<57 {
                let z=8.057+Float(n)*0.10
                for k in 0..<22 {
                    let y=0.369+Float(k)*0.10
                    var port=Float.infinity,starboard=Float.infinity
                    for f in panels {
                        let a=f.b-f.a,b=f.c-f.a
                        let dy=y-f.a.y,dz=z-f.a.z
                        let det=a.y*b.z-a.z*b.y
                        if abs(det)<1e-7 {continue}
                        let u=(dy*b.z-dz*b.y)/det,v=(a.y*dz-a.z*dy)/det
                        if u < -1e-5 || v < -1e-5 || u+v>1.00001 {continue}
                        let x=f.a.x+a.x*u+b.x*v
                        if x<0 && f.n.x<0 {port=min(port,-x)}
                        if x>0 && f.n.x>0 {starboard=min(starboard,x)}
                    }
                    guard port.isFinite,starboard.isFinite else {
                        throw GameError.message("Missing or inverted side at \(y),\(z) L\(level)")
                    }
                    worst=max(worst,abs(port-starboard))
                    probes+=1
                }
            }
            let model=towns.models[ArtKey(name:"island",level:level)]
            guard let house=model?.parts.first(where:{$0.name=="body"}) else {
                throw GameError.message("Missing Orkney house")
            }
            var windows=Set<Int>(),flue=false,vent=false
            for piece in house.pieces {
                for face in piece.faces {
                    let centre=(face.a+face.b+face.c)/3+house.pivot
                    guard abs(centre.x)>5.51 && abs(face.n.x)>0.99 else {continue}
                    if centre.x < -5.68 && centre.y>3.9 {flue=true}
                    if centre.x>5.51 && centre.y>2.3 && centre.z < -3 && piece.material == .matte {vent=true}
                    if piece.material == .window {windows.insert(centre.x<0 ? -1:1)}
                }
            }
            guard flue,vent,windows.count==2 else {
                throw GameError.message("Orkney gable details or daylight glass missing L\(level)")
            }
        }
        guard worst<0.001 else {throw GameError.message("Northline port and starboard differ by \(worst) m")}
        print("PASS • \(probes) paired bow sections, largest width difference \(worst) m • Orkney gables in both detailed meshes")
    }
}
