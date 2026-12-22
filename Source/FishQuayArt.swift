import Foundation
import simd

/// Clip the rendered cliff and grass to the same hard edge as the wharf.
/// An exact cut allows the floor and the sea wall to meet at every LOD.
struct FishQuayCut {
    struct Mask {
        let points:[V2]
        let low,high:V2
        let orientation:Float
        init(_ points:[V2]) {
            self.points=points
            low=points.reduce(points[0],simd_min)
            high=points.reduce(points[0],simd_max)
            let o=points[0]
            let area=(1..<points.count-1).reduce(Float(0)){$0+cross2(points[$1]-o,points[$1+1]-o)}
            orientation=area>=0 ? 1:-1
        }
        func overlaps(_ lo:V2,_ hi:V2)->Bool {all(high .>= lo) && all(low .<= hi)}
        func cut(_ source:[TerrainPoint])->[[TerrainPoint]] {
            var kept=source,outer=[[TerrainPoint]]()
            for i in points.indices {
                guard var previous=kept.last else {break}
                let a=points[i],edge=points[(i+1)%points.count]-a
                func offset(_ p:TerrainPoint)->Float {cross2(edge,xz(p.p)-a)*orientation}
                var old=offset(previous),inside=[TerrainPoint](),outside=[TerrainPoint]()
                for p in kept {
                    let next=offset(p)
                    if (old<0) != (next<0) {
                        let t=old/(old-next)
                        let q=TerrainPoint(p:lerp(previous.p,p.p,t),color:lerp(previous.color,p.color,t))
                        inside.append(q);outside.append(q)
                    }
                    if next<0 {outside.append(p)} else {inside.append(p)}
                    previous=p;old=next
                }
                if outside.count>=3 {outer.append(outside)}
                kept=inside
            }
            return outer
        }
        func interval(_ a:V2,_ b:V2)->ClosedRange<Float>? {
            var l:Float=0,r:Float=1
            for i in points.indices {
                let o=points[i],edge=points[(i+1)%points.count]-o
                let x=cross2(edge,a-o)*orientation,y=cross2(edge,b-o)*orientation
                if x<0 && y<0 {return nil}
                if (x<0) != (y<0) {
                    let t=x/(x-y)
                    if x<0 {l=max(l,t)} else {r=min(r,t)}
                }
            }
            return r>l+0.00001 ? l...r:nil
        }
    }

    private static let shapes:[Mask] = {
        let a=FishQuay.stairX.lowerBound,b=FishQuay.stairX.upperBound
        let z=FishQuay.stairFoot-FishQuay.landingDepth
        return [Mask(FishQuay.deck),Mask([V2(a,z),V2(b,z),V2(b,FishQuay.quayEdge),V2(a,FishQuay.quayEdge)])] +
            FishQuay.drives.flatMap{$0.sheets.map{Mask($0.rim)}}
    }()

    let masks:[Mask]
    init(_ key:Tile) {
        let low=key.lo,high=low+Tile.side
        if low.x>477 || high.x<364 || low.y>1060 || high.y<962 {
            masks=[]
        } else {masks=Self.shapes.filter{$0.overlaps(low,high)}}
    }

    func terrain(_ a:TerrainPoint,_ b:TerrainPoint,_ c:TerrainPoint,_ d:TerrainPoint,_ mesh:Mesh)->Bool {
        if masks.isEmpty {return false}
        let shapes=masks.filter{$0.overlaps(xz(a.p),xz(c.p))}
        if shapes.isEmpty {return false}
        for triangle in [[a,b,c],[a,c,d]] {
            let parts=shapes.reduce([triangle]) {p,s in p.flatMap{s.cut($0)}}
            for poly in parts {
                let first=poly[0]
                for i in 1..<(poly.count-1) {
                    let q=poly[i],r=poly[i+1]
                    if length_squared(cross(q.p-first.p,r.p-first.p))>0.0000001 {
                        mesh.facet(first.p,q.p,r.p,first.color,q.color,r.color,.field)
                    }
                }
            }
        }
        return true
    }

    func skirt(_ a:TerrainPoint,_ b:TerrainPoint,_ mesh:Mesh)->Bool {
        if masks.isEmpty {return false}
        let spans=masks.compactMap{$0.interval(xz(a.p),xz(b.p))}.sorted{$0.lowerBound<$1.lowerBound}
        if spans.isEmpty {return false}
        var last:Float=0
        func draw(_ l:Float,_ r:Float) {
            let x=lerp(a.p,b.p,l),y=lerp(a.p,b.p,r)
            mesh.quad(x,y,y-up*9,x-up*9,(a.color+b.color)*0.46,.field,normal:up)
        }
        for span in spans {
            if span.lowerBound>last+0.00001 {draw(last,span.lowerBound)}
            last=max(last,span.upperBound)
        }
        if last<0.99999 {draw(last,1)}
        return true
    }
}

extension TileBuilder {
    // Drop the original public footway at the two private mouths. This
    // follows the same station profile used by Network.contactY.
    func fishMouthWalk(_ road:Road,_ a:RoadSample,_ b:RoadSample,_ side:Float,
                       _ lift:Float,_ foot:V3,_ curb:V3)->Bool {
        guard side>0 && FishQuay.matches(road) else {return false}
        guard let mouth=FishQuay.drives.first(where:{
            a.s<$0.mouth.station+$0.mouth.width+2.45 &&
                b.s>$0.mouth.station-$0.mouth.width-2.45
        })?.mouth else {return false}
        let width=mouth.width,station=mouth.station
        let marks=[a.s,station-width-2.45,station-width,station,station+width,station+width+2.45,b.s]
            .filter{$0>=a.s && $0<=b.s}.sorted()
        let edge=road.style.width*0.5
        for (i,j) in zip(marks,marks.dropFirst()) where j-i>0.001 {
            func footpoint(_ s:Float,_ across:Float,_ height:Float)->V3 {
                let t=(s-a.s)/(b.s-a.s)
                let p=lerp(a.p,b.p,t)+lerp(right(a.f),right(b.f),t)*across
                return w.asphalt(p,lift+height*FishQuay.kerbScale(road,s,side))
            }
            mesh.quad(footpoint(i,edge,0.072),footpoint(j,edge,0.072),footpoint(j,edge+2.62,0.072),
                      footpoint(i,edge+2.62,0.072),foot,.paving,normal:up)
            if FishQuay.kerbScale(road,(i+j)*0.5,side)>0.001 {
                mesh.quad(footpoint(i,edge,0.102),footpoint(j,edge,0.102),footpoint(j,edge+0.21,0.102),
                          footpoint(i,edge+0.21,0.102),curb,.stone,normal:up)
                let p=footpoint(i,edge,0),q=footpoint(j,edge,0)
                mesh.quad(p,q,footpoint(j,edge,0.102),footpoint(i,edge,0.102),curb,.stone)
            }
        }
        return true
    }

    func fishQuay() {
        let queued=FishQuayCut(tile)
        guard !queued.masks.isEmpty else {return}
        let saved=mesh.t
        defer {mesh.t=saved}
        mesh.t = .identity
        let art=FishQuayScenery(mesh:mesh,tile:tile,lod:lod,atlas:atlas)
        art.deck()
        art.drives()
        if tile==Tile(FishQuay.market) {
            art.edges()
            art.stairs()
            art.loft()
            art.streetKit()
        }
    }
}

private struct FishQuayScenery {
    let mesh:Mesh
    let tile:Tile
    let lod:Int
    let atlas:Catalog
    let mortar=rgb(0x565249)
    let granite=rgb(0x8d8c80)
    let iron=rgb(0x2f3c39)
    let enamel=rgb(0x274655)
    let sodium=rgb(0xefd8a0)

    func slab(_ outline:[V2],_ sample:(V2)->Float,_ tint:V3,_ paint:Paint) {
        let rim=MiltonPatch.bounds(outline,tile.lo,tile.lo+Tile.side)
        guard rim.count>2 else {return}
        let a=v3(rim[0],sample(rim[0]))
        for i in 1..<(rim.count-1) {
            let b=v3(rim[i],sample(rim[i])),c=v3(rim[i+1],sample(rim[i+1]))
            if length_squared(cross(b-a,c-a))>0.0000001 {
                mesh.facet(a,b,c,tint,tint,tint,paint)
            }
        }
    }

    func deck() {
        let h=FishQuay.level
        slab(FishQuay.deck,{_ in h},rgb(0x89867b),.millFloor)
        let mark=h+0.009
        let ink=rgb(0xcac5a4)
        func panel(_ x0:Float,_ x1:Float,_ z0:Float,_ z1:Float,_ tint:V3,_ paint:Paint) {
            slab([V2(x0,z0),V2(x1,z0),V2(x1,z1),V2(x0,z1)],{_ in mark},tint,paint)
        }
        // The public footway arrives from the north and turns down to the
        // front doorway. The loading apron remains a clear concrete yard.
        panel(411.5,443.76,1010.7,1013.84,rgb(0xa1a093),.paving)
        panel(427.43,430.37,1004.5,1010.73,rgb(0xa1a093),.paving)
        if lod>=2 {return}
        for (i,p) in FishQuay.bays.enumerated() {
            let x:Float=455.18,z=p.y,w:Float=3.0
            for s:Float in [-1,1] {
                panel(x,464.67,z+s*w*0.5-0.049,z+s*w*0.5+0.049,ink,.mark)
            }
            panel(x,x+0.09,z-w*0.5,z+w*0.5,ink,.mark)
            if lod==0 {
                let saved=mesh.t
                mesh.t=Basis(v3(V2(464,z),mark+0.003),pi/2,-pi/2)
                mesh.label(String(i+1),.zero,V2(0.52,0.64),0xbdb796)
                mesh.t=saved
            }
        }
        for x:Float in [409.6,433.14,459.6] {
            panel(x-0.34,x+0.34,976.92,977.24,rgb(0x515b5b),.metal)
            if lod==0 {
                for z:Float in [977.00,977.087,977.16] {
                    panel(x-0.24,x+0.24,z,z+0.023,rgb(0x9b9a89),.matte)
                }
            }
        }
    }

    /// Match every fold in the original 4 m triangle grid, including its
    /// southwest/northeast diagonal. Use the same cut on both sides of a
    /// ramp. The tiny overlap is hidden in the ground at the top and base.
    func retain(_ a:V3,_ b:V3,_ outside:V2,aboveOnly:Bool=false) {
        let p=xz(a),q=xz(b)
        var steps:[Float]=[0,1]
        func splits(_ start:Float,_ end:Float) {
            guard abs(end-start)>0.0001 else {return}
            var at=(floor(min(start,end)/4)+1)*4
            while at<max(start,end) {steps.append((at-start)/(end-start));at+=4}
        }
        splits(p.x,q.x);splits(p.y,q.y);splits(p.x-p.y,q.x-q.y)
        steps.sort()
        for (l,r) in zip(steps,steps.dropFirst()) where r-l>0.00001 {
            let x=lerp(a,b,l),y=lerp(a,b,r)
            var u=atlas.groundMesh(xz(x)),v=atlas.groundMesh(xz(y))
            if aboveOnly {
                if u<=x.y && v<=y.y {continue}
                u=max(u,x.y);v=max(v,y.y)
            }
            let high=u+v>x.y+y.y
            let rise:Float=high ? 0.018:-0.018
            let n=v3(high ? -outside:outside)
            let start=v3(xz(x),u+rise),end=v3(xz(y),v+rise)
            let tint=granite*(0.85+0.085*noise(xz(x)*0.17))
            mesh.quad(x-up*rise,y-up*rise,end,start,tint,.quayStone,normal:n)
        }
    }

    func drives() {
        let deck=FishQuayCut.Mask(FishQuay.deck)
        for lane in FishQuay.drives {
            for (i,panel) in lane.sheets.enumerated() {
                if !FishQuayCut.Mask(panel.rim).overlaps(tile.lo,tile.lo+Tile.side) {continue}
                let points=[panel.a,panel.b,panel.c,panel.d].map{TerrainPoint(p:$0,color:.zero)}
                let exposed=deck.cut(points)
                let tone=granite*(0.91+0.085*noise(V2(Float(i),lane.mouth.station)*0.21))
                for p in exposed {
                    slab(p.map{xz($0.p)},{pos in panel.height(pos) ?? lane.heights[i]},tone,.paving)
                }
                for (a,b) in [(panel.a,panel.b),(panel.d,panel.c)] {
                    let p=xz((a+b)*0.5)
                    if Tile(p) != tile {continue}
                    let normal=unit(p-(lane.track[i].p+lane.track[i+1].p)*0.5)
                    if let overlap=deck.interval(xz(a),xz(b)) {
                        if overlap.lowerBound>0.0001 {retain(a,lerp(a,b,overlap.lowerBound),normal)}
                        if overlap.upperBound<0.9999 {retain(lerp(a,b,overlap.upperBound),b,normal)}
                    } else {retain(a,b,normal)}
                    if i>2 && !FishQuay.insideDeck(xz(a)) && !FishQuay.insideDeck(xz(b)) {
                        let edgeGround=atlas.groundMesh(p+unit(p-lane.centre(near:p))*0.26)
                        let low=edgeGround<(a.y+b.y)*0.5-0.87
                        let h:Float=low ? 0.72:0.19
                        mesh.segment(a+up*(h*0.5),b+up*(h*0.5),0.16,granite,.quayStone,h)
                        if lod<2 {
                            mesh.segment(a+up*h,b+up*h,0.18,granite*1.12,.quayStone,0.10)
                        }
                    }
                }
            }
        }
    }

    func edges() {
        let p=FishQuay.deck
        for i in p.indices {
            let a=p[i],b=p[(i+1)%p.count]
            if i==0 {
                seaWall(a,V2(FishQuay.stairX.lowerBound,a.y))
                seaWall(V2(FishQuay.stairX.upperBound,a.y),b)
            } else if i<3 {seaWall(a,b)}
        }
        for (a,b) in FishQuay.banks {
            retain(v3(a,FishQuay.level),v3(b,FishQuay.level),right(unit(b-a)))
        }
        for (a,b) in FishQuay.wheelStops {
            mesh.segment(v3(a,FishQuay.level+0.135),v3(b,FishQuay.level+0.135),0.24,granite,.quayStone,0.27)
        }
        if lod>=2 {return}
        for x in FishQuay.rings {
            let origin=V3(x,FishQuay.level-0.66,FishQuay.quayEdge-0.071)
            mesh.t=Basis(origin,0)
            mesh.box(V3(0,0,-0.022),V3(0.32,0.30,0.052),iron,.metal)
            let n=lod==0 ? 10:6
            for i in 0..<n {
                let a=Float(i)*tau/Float(n),b=Float(i+1)*tau/Float(n)
                mesh.beam(V3(0.112*cos(a),0.132*sin(a)-0.022,-0.13),
                          V3(0.112*cos(b),0.132*sin(b)-0.022,-0.13),0.025,iron,.metal)
            }
        }
        mesh.t = .identity
    }

    func seaWall(_ p:V2,_ q:V2) {
        let f=unit(q-p),under=right(f),n=max(1,Int(ceil(distance(p,q)/(lod==0 ? 4.0:10))))
        let h=FishQuay.level
        for i in 0..<n {
            let a=lerp(p,q,Float(i)/Float(n)),b=lerp(p,q,Float(i+1)/Float(n))
            // The western end turns into the headland. Close the cliff
            // above the coping where it rises higher than the wharf.
            retain(v3(a,h),v3(b,h),under,aboveOnly:true)
            let mixed=max(0,noise(a*0.064))
            func low(_ p:V2)->V3 {
                let h0=atlas.groundMesh(p+under*0.1)
                return v3(p,min(FishQuay.stoneBottom,h0))
            }
            do {
                mesh.quad(low(a),low(b),v3(b,1.04),v3(a,1.04),mortar*(0.82+0.31*mixed),.quayStone,normal:v3(under))
                mesh.quad(v3(a,1.04),v3(b,1.04),v3(b,h-0.17),v3(a,h-0.17),
                          granite*(0.74+0.14*mixed),.quayStone,normal:v3(under))

                let offset=under*0.078
                mesh.quad(v3(a+offset,h-0.18),v3(b+offset,h-0.18),v3(b+offset,h),v3(a+offset,h),
                          granite,.quayStone,normal:v3(under))
                mesh.quad(v3(a+offset,h+0.006),v3(b+offset,h+0.006),v3(b-offset*3,h+0.006),
                          v3(a-offset*3,h+0.006),granite*1.16,.paving,normal:up)
            }
        }
    }

    func stairs() {
        let x=FishQuay.stairX.lowerBound,w=FishQuay.stairX.upperBound-x
        let h=FishQuay.level,r=FishQuay.stairFall,d=FishQuay.stairTread
        mesh.t=Basis(V3(x,h,FishQuay.quayEdge))
        for i in 0...FishQuay.stairCount {
            let z = -Float(i)*d
            let y = -Float(min(i+1,FishQuay.stairCount))*r
            let run=i==FishQuay.stairCount ? FishQuay.landingDepth:d
            mesh.panel(V3(0,y,z-run),V3(0,y,z),V3(w,y,z),V3(w,y,z-run),granite,.paving)
            if i<FishQuay.stairCount {
                mesh.panel(V3(w,y,z),V3(0,y,z),V3(0,y+r,z),V3(w,y+r,z),granite*0.84,.quayStone)
            }
        }
        for x:Float in [-0.06,w+0.06] {
            let floor=FishQuay.stairLevel-h
            let z=FishQuay.stairFoot-FishQuay.quayEdge
            mesh.panel(V3(x,-h-1,z),V3(x,-h-1,0),V3(x,0,0),V3(x,floor,z),granite*0.79,.quayStone)
            mesh.beam(V3(x,0.88,0),V3(x,floor+0.88,z),0.062,iron,.metal)
            for i in 0...3 {
                let t=Float(i)/3
                mesh.beam(V3(x,floor*t,z*t),V3(x,floor*t+0.88,z*t),0.058,iron,.metal)
            }
        }
        mesh.t = .identity
    }

    func loft() {
        let root=FishQuay.office.p,y=FishQuay.level
        let own=Basis(v3(root,y))
        mesh.t=own
        let wall=rgb(0x9e9887),roof=rgb(0x455052),wood=rgb(0x335b67)
        mesh.box(V3(0,1.42,0),V3(9.05,2.84,7.85),wall,.quayStone)
        mesh.box(V3(0,0.12,0),V3(9.20,0.24,8.0),granite*0.88,.stone)
        for side:Float in [-1,1] {
            let x=side*4.58
            let a=V3(x,2.79,-4.08),b=V3(x,2.79,4.08)
            let c=V3(0,4.04,4.08),d=V3(0,4.04,-4.08)
            if side<0 {mesh.panel(a,b,c,d,roof,.roof)}
            else {mesh.panel(b,a,d,c,roof,.roof)}
            mesh.beam(a,b,0.12,roof,.metal)
        }
        for z:Float in [-4.08,4.08] {
            let a=own.at(V3(-4.58,2.79,z)),b=own.at(V3(4.58,2.79,z)),c=own.at(V3(0,4.04,z))
            if z<0 {mesh.facet(b,a,c,wall,wall,wall,.quayStone)}
            else {mesh.facet(a,b,c,wall,wall,wall,.quayStone)}
        }
        if lod<2 {
            mesh.box(V3(4.56,1.032,1.15),V3(0.061,2.06,1.22),wood,.paint)
            mesh.box(V3(4.60,0.94,1.58),V3(0.05,0.075,0.075),iron,.metal)
            for s:Float in [-1,1] {
                mesh.box(V3(s*2.40,1.66,-3.95),V3(1.10,0.91,0.066),wood,.paint)
                mesh.box(V3(s*2.40,1.66,-4.006),V3(0.91,0.73,0.022),rgb(0x788783),.window)
                mesh.box(V3(s*2.40,1.66,-4.023),V3(0.052,0.73,0.021),wood,.paint)
            }
            mesh.t=own.moved(V3(4.59,2.38,0.05),pi/2)
            mesh.box(.zero,V3(2.79,0.37,0.04),enamel,.sign)
            mesh.label("NET LOFT",V3(0,0,0.024),V2(2.58,0.29),0xe6d9b5)
        }
        mesh.t = .identity
    }

    func streetKit() {
        let y=FishQuay.level
        for p in FishQuay.bollards {
            mesh.t=Basis(v3(p,y))
            mesh.cylinder(V3(0,0.065,0),0.30,0.13,iron,8,.metal)
            mesh.cylinder(V3(0,0.435,0),0.182,0.66,iron,8,.metal,top:0.13)
            mesh.cylinder(V3(0,0.757,0),0.24,0.12,iron*1.12,9,.metal)
        }
        for p in FishQuay.lamps {
            mesh.t=Basis(v3(p,y))
            mesh.cylinder(V3(0,2.45,0),0.085,4.90,iron,7,.metal,top:0.053)
            mesh.beam(V3(0,4.38,0),V3(0,4.97,0.63),0.063,iron,.metal)
            mesh.box(V3(0,4.99,0.65),V3(0.46,0.18,0.52),iron,.metal)
            mesh.box(V3(0,4.88,0.65),V3(0.39,0.049,0.41),sodium,.lamp)
            mesh.lamps.append(mesh.t.at(V3(0,4.79,0.65)))
        }
        if lod<2 {
            for (a,b) in FishQuay.cornerRails {
                mesh.beam(v3(a,y+0.96),v3(b,y+0.96),0.086,iron,.metal)
                mesh.beam(v3(a,y+0.44),v3(b,y+0.44),0.072,iron,.metal)
                let n=max(1,Int(ceil(distance(a,b)/2.67)))
                for i in 0...n {
                    let p=v3(lerp(a,b,Float(i)/Float(n)),y)
                    mesh.beam(p,p+up*1.02,0.112,iron,.metal)
                }
            }
            mesh.t=Basis(v3(FishQuay.quaySign,y),0)
            for s:Float in [-1,1] {mesh.box(V3(1.34*s,0.93,0),V3(0.106,1.86,0.091),iron,.metal)}
            mesh.box(V3(0,1.64,0),V3(2.98,0.51,0.063),enamel,.sign)
            mesh.label("FISH QUAY",V3(0,1.64,0.034),V2(2.69,0.394),0xefe3ba)
        }
        mesh.t = .identity
    }
}
