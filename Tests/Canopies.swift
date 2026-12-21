import Foundation
import simd

// The renderer is free to reorder faces by paint. Reconstruct the pieces
// from the actual pack, then walk all the way from the root to every tip.
enum Canopies {
    struct Triangle {
        let a,b,c:V3
        init(_ a:V3,_ b:V3,_ c:V3){self.a=a;self.b=b;self.c=c}
        var vertices:[V3] {[a,b,c]}
        var segments:[(V3,V3)] {[(a,b),(b,c),(c,a)]}
        // Finite, double-sided segment intersection. Comparison includes the
        // two end points so a taper terminating at a trunk cap counts.
        func intersects(_ p:V3,_ q:V3)->Bool {
            let u=b-a,v=c-a,d=q-p,h=cross(d,v)
            let det=dot(u,h)
            if abs(det)<1e-9 {return false}
            let r=p-a,x=dot(r,h)/det,e:Float=0.00001
            guard x >= -e && x<=1+e else {return false}
            let k=cross(r,u),y=dot(d,k)/det
            guard y >= -e && x+y<=1+e else {return false}
            let t=dot(v,k)/det
            return t >= -e && t<=1+e
        }
    }
    struct Shell {
        var triangles:[Triangle]
        let low,high:V3
        init(_ faces:[Triangle],tiltedEnds:Bool=false){
            let pts=Set(faces.flatMap{$0.vertices})
            low=pts.reduce(V3(repeating:.infinity)){simd_min($0,$1)}
            high=pts.reduce(V3(repeating:-.infinity)){simd_max($0,$1)}
            triangles=faces
            // Seal a limb's planar open rings for volume tests only. Do
            // each loop separately. A fork end can be oblique, so grouping
            // vertices by height would leave a pinhole above a tilted limb.
            var uses=[Set<V3>:Int]()
            for face in faces {
                for (a,b) in face.segments where tiltedEnds || a.y==b.y {uses[[a,b],default:0]+=1}
            }
            var open=uses.filter{$0.value==1}.map{$0.key}
            while let first=open.popLast() {
                var edges=[first],ring=first
                while let i=open.firstIndex(where:{!$0.isDisjoint(with:ring)}) {
                    let segment=open.remove(at:i)
                    edges.append(segment)
                    ring.formUnion(segment)
                }
                guard ring.count>=3,edges.count==ring.count,
                      ring.allSatisfy({p in edges.filter{$0.contains(p)}.count==2}) else {continue}
                let centre=ring.reduce(V3.zero,+)/Float(ring.count)
                let e=Array(first),axis=unit(cross(e[0]-centre,e[1]-centre))
                if ring.contains(where:{abs(dot($0-centre,axis))>0.0001}) {continue}
                for edge in edges {
                    let ends=Array(edge)
                    triangles.append(Triangle(ends[0],ends[1],centre))
                }
            }
        }
        func encloses(_ p:V3)->Bool {
            let far=p+V3(34.43,21.76,-28.93)
            return triangles.filter{$0.intersects(p,far)}.count % 2==1
        }
        func touches(_ other:Shell)->Bool {
            if (simd_min(high,other.high)-simd_max(low,other.low)).min() < -0.00001 {return false}
            for a in triangles {
                for (u,v) in a.segments where other.triangles.contains(where:{$0.intersects(u,v)}) {return true}
            }
            for b in other.triangles {
                for (u,v) in b.segments where triangles.contains(where:{$0.intersects(u,v)}) {return true}
            }
            return encloses(other.triangles[0].a) || other.encloses(triangles[0].a)
        }
    }
    static func shells(_ model:ArtModel,tiltedEnds:Bool=false)->[Shell] {
        var nodes=[V3:Int](),groups=[Int:[Triangle]]()
        var id=0
        for part in model.parts {
            for piece in part.pieces {
                for face in piece.faces {
                    let t=Triangle(part.pivot+face.a,part.pivot+face.b,part.pivot+face.c)
                    let used=Set(t.vertices.compactMap{nodes[$0]})
                    let key=used.min() ?? id
                    id+=1
                    for other in used where other != key {
                        let merge=groups.removeValue(forKey:other)!
                        for point in merge.flatMap({$0.vertices}) {nodes[point]=key}
                        groups[key,default:[]]+=merge
                    }
                    for point in t.vertices {nodes[point]=key}
                    groups[key,default:[]].append(t)
                }
            }
        }
        return groups.values.map{Shell($0,tiltedEnds:tiltedEnds)}.sorted{$0.low.y<$1.low.y}
    }
    static func pinewood(_ url:URL)throws {
        let pack=try ArtPack(Data(contentsOf:url))
        let limits=[("scots",[470,104,24]),("larch",[362,76,18]),
                    ("silver",[362,86,20]),("rowan",[344,78,20])]
        var errors=[String](),count=0,faces=0
        for (id,budget) in limits {
            for level in 0...2 {
                let label="\(id) L\(level)"
                guard let tree=pack.models[ArtKey(name:id,level:level)],tree.parts.count==1,tree.parts[0].pivot == .zero,
                      tree.triangles<=budget[level] else {errors.append(label+" missing, shifted or over budget");continue}
                let groups=shells(tree,tiltedEnds:true)
                guard let root=groups.first,root.low.y < -0.90,root.high.y>1.72,
                      let top=groups.map({$0.high.y}).max(),abs(top-10)<0.02 else {
                    errors.append(label+" height or root");continue
                }
                var todo=Array(groups.dropFirst()),search=[root]
                while let active=search.popLast() {
                    todo.removeAll {child in
                        guard active.touches(child) else {return false}
                        search.append(child)
                        return true
                    }
                }
                for orphan in todo {errors.append("\(label) floating at \((orphan.low+orphan.high)*0.5)")}
                count+=groups.count;faces+=tree.triangles
            }
        }
        guard errors.isEmpty else {throw GameError.message("Pinewood\n"+errors.joined(separator:"\n"))}
        print("PASS • 4 Caledonian trees × 3 LODs • \(count) joined sections • \(faces) faces • budgets, tips and roots")
    }
    static func meadow(_ url:URL)throws {
        let pack=try ArtPack(Data(contentsOf:url))
        var faces=0,rootCount=0
        for id in ["bentgrass","buttercup","sedge"] {
            guard let model=pack.models[ArtKey(name:id,level:0)],
                  model.triangles <= (id=="buttercup" ? 29:10) else {throw GameError.message("Missing or over budget \(id)")}
            let groups=shells(model)
            let pieces=model.parts.flatMap{$0.pieces}
            let bloom=pieces.filter{$0.channel==13}.flatMap{$0.faces}
            guard !groups.isEmpty,groups.allSatisfy({$0.low.y <= -0.11 && $0.high.y <= 0.471}),
                  pieces.allSatisfy({$0.material == .grass}),
                  bloom.isEmpty == (id != "buttercup") else {
                throw GameError.message("Detached blade or petal, wrong wind material or incorrect scale on \(id)")
            }
            faces+=model.triangles;rootCount+=groups.count
        }
        print("PASS • \(faces) meadow faces • \(rootCount) rooted clumps • leaves, buds and flowers share the wind material")
    }
    static func check(_ url:URL)throws {
        let pack=try ArtPack(Data(contentsOf:url))
        var total=0,errors=[String]()
        for level in 0...1 {
            guard let rock=pack.models[ArtKey(name:"outcrop",level:level)],
                  rock.triangles <= [154,36][level] else {throw GameError.message("Missing or over budget outcrop")}
        }
        var attached=0
        for id in ["gorse","heather"] {
            for level in 0...1 {
                let model=pack.models[ArtKey(name:id,level:level)]
                let budget=(id=="gorse" ? [270,44]:[330,42])[level]
                guard let model,model.triangles<=budget else {throw GameError.message("Missing or over budget \(id)")}
                let plant=model.parts.flatMap{$0.pieces}
                func triangles(_ bloom:Bool)->[Triangle] {
                    plant.filter {
                        let colouredBell = id=="heather" && ($0.color==rgb(0x844880) || $0.color==rgb(0xd595b7))
                        return ($0.channel==13 || colouredBell)==bloom
                    }.flatMap{$0.faces}.map{Triangle($0.a,$0.b,$0.c)}
                }
                let stems=triangles(false)
                let petals=triangles(true)
                if petals.isEmpty {errors.append("No flowers on \(id)")}
                for petal in petals {
                    let rooted=petal.segments.contains{p,q in stems.contains(where:{$0.intersects(p,q)})}
                    if rooted {attached+=1}
                    else {errors.append("Unattached petal on \(id) L\(level) at \(petal.a)")}
                }
            }
        }
        print("Flower check • \(attached) petals intersect a shoot or leaf")
        for name in ["oak","elm","pine","spruce"] {
            for level in 0...2 {
                let key=ArtKey(name:name,level:level),id="\(name) L\(level)"
                guard let item=pack.models[key] else {errors.append(id+" missing");continue}
                let budgets=name=="spruce" ? [152,58,26]:[294,84,34]
                if item.triangles>budgets[level] {errors.append("\(id) over budget at \(item.triangles)")}
                let groups=shells(item)
                total+=groups.count
                guard groups.first!.low.y <= -0.7,let top=groups.map({$0.high.y}).max(),top>9.4 && top<10.6 else {
                    errors.append(id+" root or height")
                    continue
                }
                var pending=Array(groups.dropFirst()),active=[groups[0]]
                while let root=active.popLast() {
                    pending.removeAll{shell in
                        guard root.touches(shell) else {return false}
                        active.append(shell)
                        return true
                    }
                }
                for orphan in pending {errors.append("\(id) floating at \((orphan.low+orphan.high)*0.5)")}
            }
        }
        guard errors.isEmpty else {
            throw GameError.message("Canopy validation\n"+errors.joined(separator:"\n"))
        }
        print("PASS • 4 tree species × 3 LODs • \(total) connected wood and foliage sections • roots, heights and budgets")
    }
}
