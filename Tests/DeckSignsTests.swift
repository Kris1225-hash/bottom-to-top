import Foundation
import simd

private struct MeridianTestTriangle {
    let points:[V3]
    let lo,hi:V3
    let normal:V3
    let material:UInt32

    init(_ a:Vertex,_ b:Vertex,_ c:Vertex) {
        points=[a.pos,b.pos,c.pos]
        lo=simd_min(a.pos,simd_min(b.pos,c.pos))
        hi=simd_max(a.pos,simd_max(b.pos,c.pos))
        normal=V3(Float(a.normal.x),Float(a.normal.y),Float(a.normal.z))/32000
        material=a.mat
    }

    var area:Float {length(cross(points[1]-points[0],points[2]-points[0]))*0.5}
    var centre:V3 {(points[0]+points[1]+points[2])/3}
    var isFloor:Bool {material==Paint.mark.rawValue}
}

private struct MeridianTestView {
    let name,text:String
    let eye:V2
    let floor:Int
    let travel:V2
    let label:V2
    let turn:V2?
    let eyeHigh:Float

    init(_ name:String,_ text:String,_ eye:V2,_ floor:Int,_ travel:V2,_ label:V2,
         _ turn:V2?=nil,eyeHigh:Float=1.48) {
        self.name=name;self.text=text;self.eye=eye;self.floor=floor
        self.travel=travel;self.label=label;self.turn=turn;self.eyeHigh=eyeHigh
    }

    static let x=V2(1,0),z=V2(0,1)
    static let views:[MeridianTestView]=[
        .init("V8 fascia","CAR PARK 4",V2(49.75,-0.61),0,-x,V2(32.7,0)),
        .init("H6 fascia","CAR PARK 4",V2(1.35,52.7),0,-z,V2(0,33.2)),
        .init("H6 inbound ticket","PAY AT BOOTH",V2(1.61,41.11),0,-z,V2(6.11,33.206)),
        .init("H6 approach to booth","£1 TICKETS",V2(1.82,35.1),0,-z,V2(4.84,26.76),-x),
        .init("V8 approach to booth","£1 TICKETS",V2(29.3,-0.85),0,-x,V2(19.58,3.42),x),
        .init("front of pay booth","PAY £1 HERE",V2(10.31,22.9),0,z,V2(11.6,26.35)),
        .init("west view of pay booth","TICKETS • £1",V2(4.42,27.11),0,x,V2(9.63,28.2)),
        .init("H6 entry on foot","FOOTWAY",V2(-3.66,44.5),0,-z,V2(-5.98,33.21),-x,eyeHigh:1.62),
        .init("V8 entry on foot","FOOTWAY",V2(45.04,3.77),0,-x,V2(32.71,5.97),-x,eyeHigh:1.62),
        .init("H6 ticket reminder on exit","HAVE TICKET READY",V2(-1.72,23.45),0,z,V2(-6.12,32.82)),
        .init("roof stair shelter","STAIRS DOWN",V2(-29.64,1.35),2,-z,V2(-30.94,-7.88),eyeHigh:1.62),
        .init("V8 underpass / bend left","LEVEL 1",V2(27.98,-0.70),0,-x,V2(16.81,-1.82),-x),
        .init("H6 approach / bend right","LEVEL 1",V2(1.62,43.0),0,-z,V2(1.82,30.44),x),
        .init("V8 south hairpin / climb","UP TO 1",V2(8.05,-18.4),0,-z,V2(8.08,-32.77),-x),
        .init("H6 west end / climb","UP TO 1",V2(-13.10,26.05),0,-x,V2(-32.27,26.20),-x),
        .init("ground south return bend","V8 EXIT",V2(23.5,-20.88),0,-z,V2(23.07,-32.77),x),
        .init("ground north return bend","H6 EXIT",V2(-23.55,22.10),0,z,V2(-23.06,32.77),x),
        .init("ground out to V8","V8 EXIT",V2(22.00,1.35),0,x,V2(31.62,1.82),z),
        .init("ground out to H6","H6 EXIT",V2(-1.47,22.5),0,z,V2(-1.82,32.13),z),
        .init("first floor north end","UP TO ROOF",V2(23.05,13.12),1,z,V2(23.05,32.77),-x),
        .init("first floor south end","UP TO ROOF",V2(-23.05,-13.12),1,-z,V2(-23.05,-32.77),-x),
        .init("first floor north cross-aisle","UP TO ROOF",V2(-6.8,29.5),1,-x,V2(-32.27,29.5),-x),
        .init("first floor south cross-aisle","UP TO ROOF",V2(6.8,-29.5),1,x,V2(32.27,-29.5),-x),
        .init("first floor east down","V8 EXIT",V2(24.41,17.04),1,-z,V2(23.06,7.46),z),
        .init("first floor west down","H6 EXIT",V2(-24.41,-17.04),1,z,V2(-23.06,-7.46),z),
        .init("roof north edge","V8 EXIT",V2(23.05,18.6),2,z,V2(23.05,32.77),-x),
        .init("roof south edge","H6 EXIT",V2(-23.05,-18.6),2,-z,V2(-23.05,-32.77),-x),
        .init("roof east down to H6","H6 EXIT",V2(24.73,10.7),2,-z,V2(29.46,-0.075),z),
        .init("roof west down to V8","V8 EXIT",V2(-24.73,-10.7),2,z,V2(-29.46,0.075),z),
        .init("west stair foot","STAIRS",V2(-26.83,-21.37),0,-x,V2(-32.26,-20.85),x,eyeHigh:1.62),
        .init("west stairs from first floor","STAIRS DOWN",V2(-26.97,-7.03),1,-x,V2(-32.26,-7.01),-x,eyeHigh:1.62),
        .init("west stair from roof","STAIRS",V2(-27.03,-7.06),2,-x,V2(-32.26,-7.01),-x,eyeHigh:1.62),
    ]
}

private enum MeridianRenderChecks {
    static func require(_ pass:Bool,_ message:@autoclosure ()->String)throws {
        if !pass {throw GameError.message("Meridian signs • "+message())}
    }

    static func triangle(_ m:Mesh)->[MeridianTestTriangle] {
        stride(from:0,to:m.v.count,by:3).map{MeridianTestTriangle(m.v[$0],m.v[$0+1],m.v[$0+2])}
    }

    static func blockedBySigns(_ eye:V3,_ target:V3,_ triangles:[MeridianTestTriangle])->Bool {
        let ray=target-eye,range=length(ray),d=unit(ray)
        let lo=simd_min(eye,target),hi=simd_max(eye,target)
        return triangles.contains { tri in
            guard all(tri.lo .<= hi),all(tri.hi .>= lo) else {return false}
            let a=tri.points[0],e1=tri.points[1]-a,e2=tri.points[2]-a
            let p=cross(d,e2),det=dot(e1,p)
            guard abs(det)>0.000001 else {return false}
            let s=eye-a,u=dot(s,p)/det
            guard u>=0 && u<=1 else {return false}
            let q=cross(s,e1),v=dot(d,q)/det
            guard v>=0 && u+v<=1 else {return false}
            let t=dot(e2,q)/det
            return t>0.010 && t<range-0.009
        }
    }

    static func visible(_ shot:MeridianTestView,_ mesh:Mesh,_ triangles:[MeridianTestTriangle])throws {
        let p=MultiStorey.centre+shot.label
        let choices=mesh.labels.filter {
            $0.text==shot.text && distance(xz($0.pos),p)<0.85 &&
            abs($0.pos.y-MultiStorey.level(shot.floor))<4.1
        }
        guard let tag=choices.min(by:{
            abs($0.pos.y-MultiStorey.level(shot.floor)-2)
                < abs($1.pos.y-MultiStorey.level(shot.floor)-2)
        }) else {throw GameError.message("Meridian signs • "+shot.name+" label absent")}

        let eye=v3(MultiStorey.centre+shot.eye,MultiStorey.level(shot.floor)+shot.eyeHigh)
        let d=tag.pos-eye
        let forward=v3(shot.travel)
        let horiz=cross(up,forward)
        let depth=dot(forward,d)
        let cone=depth*tan(Float(1.06)*0.5)
        let sx=dot(d,horiz)/(cone*16/9),sy=d.y/cone
        let dimensions=min(tag.size.y,tag.size.x/(Float(tag.text.count)*0.65))
        let pixels=dimensions*900/depth
        let baseline=unit(cross(tag.f,tag.top))
        let mark=tag.pos+tag.f*0.007
        let scalar=min(tag.size.x,dimensions*Float(tag.text.count)*0.57)*0.29
        let headings=[mark,mark-baseline*scalar,mark+baseline*scalar]
        let shellClear=headings.allSatisfy{
            !MultiStorey.obstructsCamera(from:eye,to:$0,radius:0.003)
        }
        let signageClear=headings.allSatisfy {!blockedBySigns(eye,$0,triangles)}
        let rayClear=shellClear && signageClear
        let front=dot(-d,tag.f)>0.04
        let notCropped=abs(sx)<0.90 && abs(sy)<0.88
        try require(depth>0.41 && front && notCropped && rayClear && pixels>=8.5,
               String(format:"%@ — %.1f m, %.1f px, ndc (%.2f, %.2f), ray %@",
                      shot.name,depth,pixels,sx,sy,rayClear ? "clear":shellClear ? "sign occlusion":"solver solid"))
        if let turn=shot.turn {
            let screen=unit(cross(tag.f,tag.top))
            let along=unit(screen*turn.x+tag.top*turn.y)
            let across=unit(cross(along,tag.f))
            let matched=triangles.contains { tri in
                guard tri.material==Paint.reflectiveInk.rawValue,dot(tri.normal,tag.f)>0.99 else {return false}
                let q=tri.centre-tag.pos
                guard abs(dot(q,tag.f))<0.018,abs(q.y)<0.38,length(xz(q))<2.58 else {return false}
                let ranked=tri.points.sorted{dot($0,along)<dot($1,along)}
                // The head is a symmetric triangle whose two base points
                // are opposite the tip on the called-out axis, with no skew.
                let left=ranked[0],right=ranked[1],tip=ranked[2]
                let width=abs(dot(left-right,across))
                let rise=dot(tip-(left+right)*0.5,along)
                return abs(dot(left-right,along))<0.003 && width>0.092 && rise>0.052 &&
                    abs(dot(tip-(left+right)*0.5,across))<0.006
            }
            try require(matched,shot.name+" physical arrowhead faces the intended direction")
        }
    }

    static func walk(_ name:String,_ floor:MultiStorey.Support,_ points:[V2],_ final:MultiStorey.Support)throws {
        let bodies=MultiStorey.sockets.filter{$0.kind == .parked}.map {
            MultiStorey.Occupant(pose:$0.pose,body:.vehicle(width:2.08,length:4.68,height:1.7,yaw:$0.yaw))
        }
        var pose=MultiStorey.Pose(p:MultiStorey.centre+points[0],support:floor)
        for q in points.dropFirst() {
            let from=pose.p
            let target=MultiStorey.centre+q
            let steps=max(1,Int(ceil(distance(from,target)/0.27)))
            for j in 1...steps {
                let next=lerp(from,target,Float(j)/Float(steps))
                let move=MultiStorey.step(pose,toward:next,body:.person(),occupied:bodies)
                try require(move.reached,"\(name) blocked at \(pose.p-MultiStorey.centre) on \(pose.support.label)")
                pose=move.pose
            }
        }
        try require(pose.support==final,name+" ended on "+pose.support.label)
    }

    static func overlap(_ triangle:MeridianTestTriangle,_ p:V2,_ y:Float,_ yaw:Float)->Bool {
        // First reject world bounds, then clip the actual triangle against
        // the 3D cab envelope in that vehicle's yawed frame.
        let end=y+2.55
        if triangle.hi.y<=y+0.042 || triangle.lo.y>=end {return false}
        if triangle.lo.x>p.x+2.58 || triangle.hi.x<p.x-2.58 ||
           triangle.lo.z>p.y+2.58 || triangle.hi.z<p.y-2.58 {return false}
        let f=dir(yaw),r=right(f)
        var poly=triangle.points.map {point -> V3 in
            let q=xz(point)-p
            return V3(dot(q,r),point.y-y,dot(q,f))
        }
        for (axis,lo,hi) in [(0,Float(-1.04),Float(1.04)),(1,0.042,2.55),(2,-2.34,2.34)] {
            for side:Float in [-1,1] {
                guard var a=poly.last else {return false}
                let level:Float=side>0 ? lo:hi
                var da=(a[axis]-level)*side
                var next=[V3]()
                for b in poly {
                    let db=(b[axis]-level)*side
                    if (da<0) != (db<0) {next.append(lerp(a,b,da/(da-db)))}
                    if db>=0 {next.append(b)}
                    a=b;da=db
                }
                poly=next
            }
        }
        return !poly.isEmpty
    }

    /// Floor tops, their seam faces, and studs under 32 mm above the slab
    /// are treated as the road contact surface. Everything else in the art
    /// is checked against the yawed driver envelope.
    private static func surfaceFixture(_ tri:MeridianTestTriangle)->Bool {
        ([tri.centre]+tri.points).allSatisfy { point in
            MultiStorey.slabs.contains { slab in
                let q=xz(point),offset=point.y-slab.top(q)
                return slab.rect.contains(q,0.002) &&
                    offset>=(-slab.thickness-0.003) && offset<0.032
            }
        }
    }

    private static func sweep(_ triangles:[MeridianTestTriangle])throws->Int {
        // Index each triangle in the cells whose cab centres could reach it.
        // A geometry change in a lamp, column or sign is picked up here.
        let size:Float=6.0
        var bins=[Tile:[MeridianTestTriangle]]()
        for tri in triangles where !tri.isFloor && !surfaceFixture(tri) {
            let lo=Tile(xz(tri.lo)-2.58,size),hi=Tile(xz(tri.hi)+2.58,size)
            for z in lo.z...hi.z {for x in lo.x...hi.x {
                bins[Tile(x,z),default:[]].append(tri)
            }}
        }
        var tested=0
        for route in MultiStorey.paths {
            guard let initial=route.points.first else {continue}
            var pose=MultiStorey.Pose(p:initial.p,support:.outside),yaw=initial.yaw
            for waypoint in route.points.dropFirst() {
                let start=pose.p,oldYaw=yaw
                let steps=max(1,Int(ceil(distance(start,waypoint.p)/0.24)))
                for k in 1...steps {
                    let s=Float(k)/Float(steps)
                    let p=lerp(start,waypoint.p,s)
                    let nextYaw=angle(oldYaw+angle(waypoint.yaw-oldYaw)*s)
                    let body=MultiStorey.Body.vehicle(width:2.08,length:4.68,height:2.55,yaw:nextYaw)
                    let step=MultiStorey.step(pose,toward:p,body:body,fromYaw:yaw)
                    try require(step.reached,route.name+" solver blocked at "+String(describing:p-MultiStorey.centre))
                    pose=step.pose;yaw=nextYaw
                    let y=MultiStorey.height(at:pose) ?? MultiStorey.datum
                    let tri=bins[Tile(p,size),default:[]].first{overlap($0,p,y,yaw)}
                    try require(tri==nil,route.name+" cab clips geometry at "+String(describing:p-MultiStorey.centre))
                    tested+=1
                }
            }
        }
        return tested
    }

    static func run()throws {
        let sentinel=Basis(V3(900,-53,246),0.87,-0.34)
        var budgets=[Int]()
        for lod in 0...2 {
            let m=Mesh();m.t=sentinel;m.deckSigns(lod)
            let t=triangle(m)
            let glyphs=m.labels.reduce(0){n,l in n+2*l.text.filter{$0 != " "}.count}
            let count=t.count+glyphs
            try require(count<=[14000,2000,300][lod],"LOD \(lod) has \(count) triangles including labels")
            try require(m.t.p==sentinel.p && m.t.x==sentinel.x && m.t.y==sentinel.y && m.t.z==sentinel.z,
                        "LOD \(lod) basis")
            try require(t.allSatisfy {tri in
                tri.area>0.00000045 && tri.lo.x>5769 && tri.hi.x<5855.02
                    && tri.lo.z>8523.8 && tri.hi.z<8614.86
                    && tri.lo.y>MultiStorey.datum && tri.hi.y<23.02
                    && tri.points.allSatisfy{all($0 .== $0)}
            },"LOD \(lod) world extents or degenerate triangles")
            for tri in t where tri.isFloor {
                try require(([tri.centre]+tri.points).allSatisfy { point in
                    MultiStorey.slabs.contains { slab in
                        slab.rect.contains(xz(point),0.002) &&
                            abs(point.y-slab.top(xz(point))-0.010)<0.003
                    }
                },"LOD \(lod) paint spills off its slab at \(tri.centre)")
            }
            budgets.append(count)
        }
        let built=Mesh()
        built.meridian(0)
        try require(built.labels.filter{$0.text=="CAR PARK 4"}.count==2,"exactly two portal fascias in the complete mesh")
        let structural=triangle(built)
        for shot in MeridianTestView.views {try visible(shot,built,structural)}
        let poses=try sweep(structural)
        try walk("V8 foot strip and west stair to L1",.apron(.east),
             [V2(49.5,3.56),V2(19.09,3.55),V2(16.62,2.38),V2(-2.35,2.38),
              V2(-2.35,-21.61),V2(-30.43,-21.61),V2(-30.43,-7.08)],.deck(1))
        try walk("H6 foot strip and west stair to L1",.apron(.north),
             [V2(-3.56,55.5),V2(-3.56,28.47),V2(-2.35,23.86),V2(-2.35,-21.61),
              V2(-30.43,-21.61),V2(-30.43,-7.08)],.deck(1))
        try walk("around stairwell to climb from L1 onto roof",.deck(1),
             [V2(-30.43,-7.08),V2(-27.31,-7.08),V2(-27.31,-21.61),V2(-30.43,-21.61),
              V2(-30.43,-7.08)],.deck(2))
        try walk("roof centre to stair shortcut",.deck(2),
             [V2(-13.7,-7.08),V2(-27.31,-7.08),V2(-30.43,-7.08),V2(-30.43,-21.61)],.deck(1))
        try walk("roof back down through both flights to H6",.deck(2),
             [V2(-27.31,-7.08),V2(-30.43,-7.08),V2(-30.43,-21.61),
              V2(-27.31,-21.61),V2(-27.31,-7.08),V2(-30.43,-7.08),V2(-30.43,-21.61),
              V2(-2.35,-21.61),V2(-2.35,23.86),V2(-3.56,28.47),V2(-3.56,55.5)],.apron(.north))
        print("PASS • Meridian portal, route and stair signs • \(MeridianTestView.views.count) sightlines • \(poses) cab samples • triangles \(budgets)")
    }
}

extension Assemblies {
    static func meridianSigns()throws {try MeridianRenderChecks.run()}
}
