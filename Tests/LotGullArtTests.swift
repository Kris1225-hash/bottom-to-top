import Foundation
import simd

private struct LotGullTriangle {
    let a,b,c:V3
    let m:Paint
    var lo:V3 {simd_min(a,simd_min(b,c))}
    var hi:V3 {simd_max(a,simd_max(b,c))}
    func ray(_ point:V3,_ way:V3)->Float? {
        let u=b-a,v=c-a,d=cross(way,v)
        let det=dot(u,d)
        if abs(det)<0.00000002 {return nil}
        let t=point-a
        let r=dot(t,d)/det
        if r<0 || r>1 {return nil}
        let e=cross(t,u)
        let s=dot(way,e)/det
        if s<0 || s+r>1 {return nil}
        return dot(v,e)/det
    }
    func edge(_ point:V3,_ to:V3)->V3? {
        let move=to-point
        guard let t=ray(point,move),t>0.0001,t<0.9999 else {return nil}
        return point+move*t
    }
    func contacts(_ t:LotGullTriangle)->[V3] {
        [edge(t.a,t.b),edge(t.b,t.c),edge(t.c,t.a),t.edge(a,b),t.edge(b,c),t.edge(c,a)].compactMap{$0}
    }
}
private struct LotGullIndex {
    private let stride:Float=0.22
    private var cells=[SIMD3<Int32>:[Int]]()
    let faces:[LotGullTriangle]
    init(_ faces:[LotGullTriangle]) {
        self.faces=faces
        for (i,face) in faces.enumerated() {
            visit(face.lo,face.hi) {cells[$0,default:[]].append(i)}
        }
    }
    private func key(_ p:V3)->SIMD3<Int32> {
        SIMD3(Int32(floor(p.x/stride)),Int32(floor(p.y/stride)),Int32(floor(p.z/stride)))
    }
    private func visit(_ lo:V3,_ hi:V3,_ f:(SIMD3<Int32>)->Void) {
        let a=key(lo),b=key(hi)
        for x in a.x...b.x {for y in a.y...b.y {for z in a.z...b.z {f(SIMD3(x,y,z))}}}
    }
    func hits(_ t:LotGullTriangle,_ omit:(V3,Paint)->Bool)->[V3] {
        var candidates=Set<Int>()
        visit(t.lo,t.hi) { if let ids=cells[$0] {candidates.formUnion(ids)} }
        var marks=[V3]()
        for i in candidates {
            let f=faces[i],lo=simd_max(t.lo,f.lo),hi=simd_min(t.hi,f.hi)
            if lo.x>hi.x || lo.y>hi.y || lo.z>hi.z {continue}
            marks+=f.contacts(t).filter{!omit($0,f.m)}
        }
        return marks
    }
}
private func lotGullFaces(_ part:ArtPart,_ root:Basis)->[LotGullTriangle] {
    part.pieces.flatMap{pieces in pieces.faces.map{LotGullTriangle(a:root.at($0.a),b:root.at($0.b),c:root.at($0.c),m:pieces.material)}}
}

extension LotGullTests {
    static func art(_ art:ArtLibrary)throws {
        guard let parcel=art["van",0],let work=art["cabin_work",0],
              let flying=art["gull",0],let perched=art["quaygull",0] else {
            throw GameError.message("Lot 47 gulls • missing stock Parcel or gull pack")
        }
        let skin=parcel[joint:"body"]
        let van=lotGullFaces(skin,Basis(skin.pivot))
        let hud=work[joint:"body"]
        let cockpitDash=lotGullFaces(hud,Basis(Vehicle.van.eye+hud.pivot))
        // CarTrim's van dashboard pad replaces the raw asset's false deck.
        let corners=[V3(-0.875,1.1625,0.963),V3(0.875,1.1625,0.963),
                     V3(0.875,1.1625,1.283),V3(-0.875,1.1625,1.283)]
        let dashboard=[LotGullTriangle(a:corners[0],b:corners[1],c:corners[2],m:.matte),
                       LotGullTriangle(a:corners[0],b:corners[2],c:corners[3],m:.matte)]
        let dashIndex=LotGullIndex(dashboard),cockpitIndex=LotGullIndex(cockpitDash)
        let index=LotGullIndex(van)
        let dt:Float=1/60, input=LotGulls.Input(position:.zero,yaw:0,windowOpen:true)
        var flock=LotGulls(),count=[LotGulls.Spot:Int](),hits=[LotGulls.Spot:[(Float,V3)]]()
        var soles=[LotGulls.Spot:[Float]]()
        var winds=[(LotGulls.Spot?,V3,Float)](),wrist:Float=0
        var maxTris=0
        let birdmesh=Mesh()
        for i in 0..<1320 {
            var v=input;v.fish=i==5 ? 7:0
            flock.step(dt,v)
            if i%2 != 0 {continue}
            birdmesh.reset()
            if i%30 == 0 {
                birdmesh.lotGulls(flock,shell:.identity,eye:V3(1,1,1),models:art)
                maxTris=max(maxTris,birdmesh.count/3)
            }
            for b in flock.samples() {
                let root=b.root(.identity)
                let part=b.standing ? perched:flying
                if !b.standing {
                    for side in ["R","L"]{
                        let a=part[joint:"arm"+side],tip=part[joint:"tip"+side]
                        let wristAt=b.part(a,root).at(tip.pivot-a.pivot)
                        wrist=max(wrist,distance(wristAt,b.part(tip,root).p))
                    }
                }
                if let spot=b.spot,b.local {
                    count[spot,default:0]+=1
                    for joint in part.parts {
                        let frame=b.part(joint,root)
                        let triangles=lotGullFaces(joint,frame)
                        for tri in triangles {
                            let marks=index.hits(tri) {p,material in
                                // The left door's opening and interior deck cut
                                // are supplied when the exterior trim is drawn.
                                let glass=material == .window && p.x < -0.86 && p.y>1.26 && p.y<2.295 && p.z>0.523 && p.z<1.22
                                let falseDeck=spot == .dash && (1.158...1.396).contains(p.y) && abs(p.x)<0.873 &&
                                    (-0.282...1.243).contains(p.z)
                                // Sole web contact lies directly on the support by design.
                                let toe=b.standing && abs(p.y-spot.feet.y)<0.012 && distance(xz(p),xz(spot.feet))<0.09
                                return (spot == .dash && glass) || falseDeck || toe
                            }
                            let dashHits=spot == .dash ? dashIndex.hits(tri) {_,_ in false}:[]
                            if let hit=(marks+dashHits).first,hits[spot,default:[]].count<300 {hits[spot,default:[]].append((b.contact,hit))}
                        }
                        if b.standing,joint.name=="body" {
                            for t in joint.pieces.flatMap(\.faces) {
                                for q in [t.a,t.b,t.c] where abs(q.y)<0.00001 {
                                    let p=frame.at(q)
                                    let stock=spot == .dash ? dashboard:van
                                    let high=stock.compactMap{$0.ray(p+up,-up)}.filter{$0>=0 && $0<2}.min()
                                    if let y=high {
                                        soles[spot,default:[]].append(y-1)
                                    } else {soles[spot,default:[]].append(-999)}
                                }
                            }
                        }
                    }
                }
                let driver=b.root(.identity,cockpit:true)
                for joint in part.parts {
                    for t in lotGullFaces(joint,b.part(joint,driver)) {
                        if b.local,b.spot == .dash {
                            let marks=cockpitIndex.hits(t) {_,_ in false}
                            if let hit=marks.first,hits[.dash,default:[]].count<300 {
                                hits[.dash,default:[]].append((b.contact,hit))
                            }
                        }
                        for x:Float in [-0.11,0,0.11] {for y:Float in [-0.24,-0.125,-0.028] {
                            if let d=t.ray(Vehicle.van.eye,V3(x,y,1)),d>0,d<18 {
                                winds.append((b.spot,t.a,d))
                            }
                        }}
                    }
                }
            }
        }
        for spot in LotGulls.Spot.allCases {
            try check(count[spot,default:0]>75,"sampled strokes and contact at \(spot)")
            try check(hits[spot,default:[]].isEmpty,"body intersection at \(spot): \(String(describing:hits[spot]?.first))")
            guard let floats=soles[spot],let low=floats.min(),let high=floats.max() else {
                throw GameError.message("Lot 47 gulls • no contact samples for "+String(describing:spot))
            }
            try check(low > -0.003 && high<0.018,"soles at \(spot) • \(low) to \(high) metres")
        }
        try check(winds.isEmpty,"bird in a protected forward sight ray")
        try check(wrist<0.0001,"rig wrist continuity")
        try check(maxTris<=5712 && maxTris>4000,"crowded-flight detail budget")
        print("Lot 47 art • \(count.values.reduce(0,+)) local poses • stock shell, 9 clear sight rays, \(maxTris) triangles peak")
    }
}
