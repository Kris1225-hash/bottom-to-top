import Foundation
import simd

// Exercise Blender pivots in the same transforms used by the renderer.
enum Assemblies {
    static func check() throws {
        func expect(_ ok:Bool,_ meaning:String="rig",line:Int=#line)throws {
            if !ok {throw GameError.message("Assembly test failed • "+meaning+" at line "+String(line))}
        }
        let library=try ArtLibrary.bundled.get()
        let slope=Basis(V3(-59,13,1523),0.9,0.22,-0.08)
        let hard=Chassis(slope,V2(-0.055,0.11),0.96,0.1)
        let pivot=V3(0,0.43,0)
        try expect(distance(hard.shell.at(pivot),slope.at(pivot))<0.001)
        try expect(distance(hard.shell.y,slope.y)>0.05)
        let left=V3(-0.75,0.34,1.24),right=V3(0.75,0.34,1.24)
        let a=hard.wheel(left,front:true),b=hard.wheel(right,front:true)
        try expect(distance(a.p,slope.at(left))<0.0001)
        try expect(dot(b.x,slope.z)<dot(a.x,slope.z))
        let rear=hard.wheel(V3(-0.75,0.34,-1.24),front:false)
        try expect(distance(rear.x,slope.x)<0.0001)
        try expect(dot(-rear.y,slope.z)<0)
        let wheel=Chassis(.identity,.zero,0,0.34*pi).wheel(left,front:false)
        try expect(distance(wheel.y,-up)<0.0001)
        print("PASS • pitch and roll centred on suspension • steered pair • wheel turns with distance")
        var strides=0
        for speed:Float in [0,0.87,1.2,1.6,3.95,4.4,7.4] {
            let gait=Gait(speed)
            for i in 0..<120 {
                let phase=tau*Float(i)/120
                let foot=LegTarget(V3(-0.11,0.91,0),V3(-0.11,0.51,0.025),V3(-0.11,0.13,0),gait,phase,0,-1)
                let drop=max(0.019,foot.minDrop)
                let root=Basis(V3(0,-drop,0))
                let (hip,knee,shoe)=foot.solve(root,drop)
                try expect(distance(shoe.p,foot.foot+V3(0,foot.rise,foot.advance))<0.001)
                try expect(abs(distance(hip.p,knee.p)-foot.upper)<0.001)
                try expect(abs(distance(knee.p,shoe.p)-foot.lower)<0.001)
                try expect(knee.p.z>min(hip.p.z,shoe.p.z))
                strides+=1
            }
        }
        print("PASS • \(strides) solved ankle targets • constant leg lengths and forward knee bend")
        let mesh=Mesh()
        var poses=0
        for id in ["courier","walker0","walker1","walker2","walker3"] {
            let hero=id=="courier"
            for detail in 0..<(hero ? 1:2) {
                guard let model=library[id,detail] else {throw GameError.message(id+" rig missing")}
                try expect(model.parts.count==13,id+" joint count")
                try expect(model.triangles <= (hero ? 4200:detail==0 ? 850:310),id+" over budget")
                for speed:Float in [0,1.26,4.4,7.1] {
                    for step in 0..<24 {
                        let phase=tau*Float(step)/24
                        mesh.reset()
                        let jump=speed>7 ? 0.72*max(0,sin(phase)):0
                        mesh.pose(model,.identity,phase,speed,jump,ArtPaint(),0.55,cos(phase)*0.51)
                        try expect(mesh.count==model.triangles*3,id+" dropped geometry")
                        let low=mesh.v.reduce(V3(repeating:.infinity)){simd_min($0,$1.pos)}
                        let high=mesh.v.reduce(V3(repeating:-.infinity)){simd_max($0,$1.pos)}
                        try expect(low.y > -0.025 && low.y<0.55,id+" sole height "+String(low.y))
                        try expect(high.y>1.36 && high.y<1.96,id+" head height")
                        try expect(length(high-low)<3.12 && mesh.v.allSatisfy{length_squared($0.pos)<5},id+" disconnected body")
                        if speed==0 {try expect(abs(low.y)<0.008,id+" standing height")}
                        poses+=1
                    }
                }
            }
        }
        print("PASS • \(poses) full-body poses • grounded soles and moving bounds")
        var checked=0
        for car in Vehicle.allCases {
            if car == .cairn && library[car.asset,0] == nil {continue}
            for level in 0...2 {
                guard let model=library[car.asset,level] else {throw GameError.message("Missing car "+car.name)}
                let id=car.name+" L"+String(level)
                let limits=car == .cairn ? [6944,1411,235]:car == .wren ? [6800,1550,264]:
                    [Vehicle.rally,.classic,.coupe,.hatch].contains(car) ? [5500,1150,200]:[5800,1300,230]
                guard model.triangles<=limits[level] else {throw GameError.message(id+" triangle budget exceeded")}
                let names=Set(model.parts.map{$0.name})
                if level<2 {
                    try expect(names.isSuperset(of:["body","frontL","frontR","rearL","rearR"]),id+" missing joints")
                    if car == .wren {
                        try WheelWells.check(model)
                        try expect(names.count==7 && names.contains("entryFore") && names.contains("entryAft"),id+" plug door parts")
                        for name in ["entryFore","entryAft"] {
                            let leaf=model[joint:name],fore=name=="entryFore"
                            let seal=V3(-1.154,0.329,fore ? 3.155:2.039)
                            try expect(distance(leaf.pivot,seal)<0.002,id+" sliding door origin")
                            let verts=leaf.pieces.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}
                            try expect(!verts.isEmpty && verts.allSatisfy{abs($0.x)<0.069 && abs($0.z)<0.57},id+" leaf dimensions")
                            if level==0 {try expect(leaf.pieces.contains(where:{$0.material == .window}),id+" glazed entrance")}
                            try expect(WrenDoor.offset(fore,0) == .zero,id+" closed leaves")
                            for step in 0...64 {
                                let move=WrenDoor.offset(fore,Float(step)/64)
                                try expect(move.x<=0 && (fore ? move.z>=0:move.z<=0),id+" slide direction")
                                if abs(move.z)>0.005 {try expect(move.x < -0.068,id+" floor track clearance")}
                            }
                            let opened=seal+WrenDoor.offset(fore,1)
                            let gap=verts.map{abs($0.z+opened.z-WrenDoor.entrance.z)}.min() ?? 0
                            try expect(gap>0.461,id+" passable doorway")
                        }
                    }
                    for part in model.parts where part.name != "body" && !part.name.hasPrefix("entry") {
                        let pivot=part.pivot
                        try expect((pivot.x<0) == part.name.hasSuffix("L"),id+" mirrored axles")
                        try expect((pivot.z>0) == part.name.hasPrefix("front"),id+" front and back")
                        try expect(pivot.y>0.22 && pivot.y<0.65,id+" axle clearance")
                        let foot=part.pieces.flatMap{$0.faces}.map{min($0.a.y,$0.b.y,$0.c.y)}.min()!
                        try expect(abs(foot+pivot.y)<0.035,id+" tyre floats or sinks")
                    }
                }
                mesh.reset()
                mesh.motor(car,0xad3421,.identity,detail:level)
                try expect(mesh.v.count==3*model.triangles,id+" unexpected geometry")
                let minP=mesh.v.reduce(V3(repeating:.infinity)){simd_min($0,$1.pos)}
                let maxP=mesh.v.reduce(V3(repeating:-.infinity)){simd_max($0,$1.pos)}
                let size=maxP-minP
                try expect(abs(minP.y)<0.04,id+" above ground")
                try expect(abs(size.z-car.length)<0.30,id+" length")
                try expect(abs(size.x-car.width)<0.43,id+" width")
                try expect(abs(size.y-car.height)<0.36,id+" roof")
                if level==0 {
                    print("  \(car.name) • \(model.triangles) triangles • \(model.plates.count) plates")
                    guard model.plates.count==2 && mesh.labels.filter({$0.text==car.registration}).count==2 else {
                        throw GameError.message(id+" missing registration plates")
                    }
                    guard let lens=LampRig.fleet[car.rawValue] else {throw GameError.message(id+" has no usable lenses")}
                    print(String(format:"    lenses • %.2f %.2f %.2f • %.2f %.2f %.2f",lens.front.x,lens.front.y,lens.front.z,lens.back.x,lens.back.y,lens.back.z))
                    for p in [lens.front,lens.back] {
                        try expect(p.x>0.24 && p.x<car.width*0.50 && p.y>0.31 && p.y<car.height*0.76,id+" misplaced lens")
                        try expect(abs(abs(p.z)-car.length*0.5)<0.16,id+" lens too far from bumper")
                    }
                    for road in [Basis.identity,slope,hard.shell] {
                        let (l,r,t)=lens.emitters(road,car.length)
                        try expect(abs(distance(l,r)-lens.front.x*2)<0.002,id+" headlamp spacing")
                        try expect(abs(dot(l-r,road.z))<0.001 && abs(dot(l-r,road.y))<0.001,id+" beam roll")
                        try expect(dot(l-t,road.z)>car.length,id+" beams face wrong way")
                    }
                    if car == .patrol {
                        let first=mesh.v.filter{$0.mat==Paint.police.rawValue}
                        mesh.reset()
                        mesh.motor(car,0xad3421,.identity,time:0.16)
                        let next=mesh.v.filter{$0.mat==Paint.police.rawValue}
                        guard !first.isEmpty && !next.isEmpty && first.first?.tint != next.first?.tint else {
                            throw GameError.message("Lightbar phases do not alternate")
                        }
                    }
                    let paint=mesh.v.map{$0.tint}
                    mesh.reset()
                    mesh.motor(car,0x259fdd,.identity,detail:level)
                    try expect(mesh.v.map{$0.tint} != paint,id+" respray")
                    try expect(!mesh.v.contains{$0.mat==Paint.window.rawValue},id+" building glass")
                    mesh.reset()
                    mesh.motor(car,0x259fdd,slope,detail:level,steer:0.8,spin:0.8,stop:true,lights:true,time:0.3,suspension:V2(-0.05,0.09))
                    try expect(mesh.v.contains{$0.mat==Paint.lamp.rawValue},id+" front lamps")
                    try expect(mesh.v.contains{$0.mat==Paint.tail.rawValue},id+" brake lights")
                }
                checked+=1
            }
        }
        print("PASS • \(checked) vehicle models checked across 3 detail levels")
        for level in 0...2 {
            guard let ship=library["northline",level],let gate=ship.parts.first(where:{$0.name=="ramp"}),
                  let rotor=ship.parts.first(where:{$0.name=="radar"}),
                  let hull=ship.parts.first(where:{$0.name=="body"}) else {throw GameError.message("Incomplete ferry")}
            try expect(ship.triangles <= [9000,2200,650][level],"ferry budget")
            try expect(distance(gate.pivot,V3(0,2.66,-13.7))<0.005,"ramp hinge")
            let open=FerryRig(root:.identity,open:1,clock:0)
            let raised=FerryRig(root:.identity,open:0,clock:pi/8)
            try expect(dot(open.frame(rotor).x,raised.frame(rotor).x)<0.001,"scanner turning")
            try expect(distance(open.frame(rotor).p,raised.frame(rotor).p)<0.001,"scanner hub")
            let plate=gate.pieces.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}
            let lowest=plate.map{$0.z}.min() ?? 0
            try expect(lowest < -4.28 && lowest > -4.90,"bridge plate extension")
            let corner=V3(2.48,0,lowest)
            try expect(abs(open.frame(gate).at(corner).y-2.66)<0.001,"level ramp")
            try expect(raised.frame(gate).at(corner).y>6.89,"raised ramp")
            for step in 0...30 {
                let rig=FerryRig(root:slope,open:Float(step)/30,clock:1)
                try expect(distance(rig.frame(gate).p,slope.at(gate.pivot))<0.001,"anchored hinge")
                let frame=FerryRig(root:.identity,open:Float(step)/30,clock:1).frame(gate)
                try expect(plate.allSatisfy{frame.at($0).z < -10.96},"ramp clears longest car")
            }
            let surface=hull.pieces.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}
            try expect((surface.map{$0.y}.min() ?? 0) < -1.5,"keel below water")
            try expect((surface.map{$0.z}.max() ?? 0) >= 15.19,"bow length")
            try expect(!surface.contains{$0.z < -13.32 && abs($0.x)<1.35 && $0.y>2.73 && $0.y<5.88},"stern lane blocked")
            try expect(!surface.contains{$0.z>14.85 && abs($0.x)>1.0},"flared stem")
        }
        print("PASS • three Northline models and 93 ramp positions • vehicle clearance • radar pivot • keel and bow")
    }
}

extension Assemblies {
    static func streets(_ catalog:Catalog)throws {
        let library=try ArtLibrary.bundled.get()
        let all=catalog.tiles.values.flatMap{$0}
        let mesh=Mesh()
        var inspected=0,labels=0,windowFaces=0
        for kind in Frontage.allCases {
            let lots=all.filter{$0.frontage==kind}
            guard !lots.isEmpty else {throw GameError.message("No sites for "+kind.rawValue)}
            var previous=2100
            if kind.tenement {
                previous=try require(ArtLibrary.rigidBudgets[kind.rawValue]?.first,"Missing close budget")+1
            }
            for lod in 0...2 {
                guard let item=library[kind.rawValue,lod],item.triangles<previous,item.triangles>16 else {
                    throw GameError.message("Invalid detail for "+kind.rawValue)
                }
                previous=item.triangles
                mesh.lod=lod
                for lot in lots {
                    let base=Basis(v3(lot.p,lot.height),lot.yaw)
                    mesh.reset()
                    let plan=StreetPlan(lot,kind)
                    let unit=lot.gridShop(plan)
                    let shell=try require(library[unit?.rawValue ?? lot.localWorks?.rawValue ?? kind.rawValue,lod],"Local frontage")
                    var expectedTriangles=plan.bays*plan.tiers*shell.triangles
                    if lod<2 && lot.localWorks == .forge {
                        let iron=try require(library["forgeframes",lod],"Smithy ironwork")
                        expectedTriangles+=plan.bays*plan.tiers*iron.triangles
                    }
                    if lod<2 && kind == .grid && Redway.near(lot.p,31) {
                        for bay in 0..<plan.bays {
                            for panel in Redway.panels(lot,plan,bay) {
                                guard let art=library[panel.work.rawValue,lod] else {throw GameError.message("Missing grid wall panel")}
                                let boxes=panel.work == .lobby ? (lod==0 ? 3:0):2
                                expectedTriangles+=art.triangles+boxes*12
                            }
                        }
                    }
                    guard mesh.frontage(lot,base),mesh.count==3*expectedTriangles ||
                            (mesh.count>3*expectedTriangles && !lot.sign.isEmpty) else {
                        throw GameError.message("Missing town mesh \(kind) \(lod)")
                    }
                    for j in stride(from:0,to:mesh.count,by:3) where mesh.v[j].normal.w<0 {
                        let a=mesh.v[j],b=mesh.v[j+1],c=mesh.v[j+2]
                        let code=(-Int(a.normal.w)-1)>>1
                        let t=[a,b,c]
                        guard t.allSatisfy({$0.normal.w<0 && (-Int($0.normal.w)-1)>>1==code}),
                              a.mat==Paint.window.rawValue || a.mat==Paint.office.rawValue,
                              t.contains(where:{$0.tint.w==0}),t.contains(where:{$0.tint.w==255}),
                              t.contains(where:{$0.normal.w & 1==1}),t.contains(where:{$0.normal.w & 1==0}) else {
                            throw GameError.message("Broken pane at \(kind) • tier \(lod)")
                        }
                        windowFaces+=1
                    }
                    var expected=lot.sign.isEmpty || lod==2 ? 0:1
                    if kind.tenement && lod<2 {
                        expected=0
                        for i in 0..<plan.bays {
                            let n=lot.seed+i*157
                            let number=String(1+n%178)
                            let signs=ClydesideShop.signs(lot,kind,i)
                            let count=1+signs.count+((kind == .closehouse && n%4==0) ? 1:0)
                            guard mesh.labels.count>=expected+count,
                                  mesh.labels[expected].text==number,
                                  Array(mesh.labels[(expected+1)..<(expected+1+signs.count)].map(\.text))==signs else {
                                throw GameError.message("Misdirected stair or shop \(lot.seed), \(kind), bay \(i)")
                            }
                            expected+=count
                        }
                    }
                    if let unit,lod<2 {
                        // Trading name on the road side and a smaller service
                        // plate on each of the actual delivery doors.
                        expected=plan.bays*2
                        guard mesh.labels.count==expected,mesh.count==3*expectedTriangles else {
                            throw GameError.message("Unfinished shop block "+unit.rawValue)
                        }
                        for i in 0..<plan.bays {
                            let face=mesh.labels[2*i],rear=mesh.labels[2*i+1]
                            let x=(Float(i)+0.5-Float(plan.bays)*0.5)*plan.spacing
                            guard face.text==unit.fascia(lot.seed,i,plan.bays),
                                  abs(dot(face.pos-base.p,base.x)-x)<0.003,
                                  face.size.x<plan.spacing*0.68,
                                  rear.text=="DELIVERIES",rear.size.x<plan.spacing*0.26,
                                  abs(dot(rear.pos-base.p,base.x)-x)<plan.spacing*0.33 else {
                                throw GameError.message("Wrong shop or service plate on "+unit.rawValue)
                            }
                        }
                    }
                    guard mesh.labels.count==expected else {throw GameError.message("Incorrect shop sign count on \(kind) \(lot.seed)")}
                    for (index,label) in mesh.labels.enumerated() {
                        let q=label.pos-base.p
                        let normal=unit != nil && index%2==1 ? -base.z:base.z
                        guard dot(label.f,normal)>0.99 && abs(dot(q,base.x))<lot.size.x*0.54 &&
                                dot(q,normal)>lot.size.z*0.5 && q.y>1.9 && q.y<4.8 &&
                                label.size.x>0 && label.size.x<=lot.size.x+0.09 else {
                            throw GameError.message("Misplaced sign \(lot.sign) on \(kind) \(lot.seed)")
                        }
                        labels+=1
                    }
                    inspected+=1
                }
            }
        }
        try highStreet(catalog,all,library)
        guard windowFaces>1000 else {throw GameError.message("Missing glazed rooms")}
        print("PASS • \(windowFaces) window triangles have coherent U, V and light addresses")
        print("PASS • \(Frontage.allCases.count) regional styles • \(inspected) buildings across three levels • \(labels) fascia checks")
    }
}

extension Assemblies {
    static func coast(_ catalog:Catalog)throws {
        let library=try ArtLibrary.bundled.get()
        func check(_ yes:Bool,_ why:String)throws {
            guard yes else {throw GameError.message("Coastal assembly • "+why)}
        }
        for id in ["lizard","dunnet","tide","firth"] {
            var limit=4201
            for lod in 0...2 {
                guard let item=library[id,lod] else {throw GameError.message("Missing "+id)}
                try check(item.triangles<limit && item.triangles>80 && item.parts.count==1,id+" LOD order")
                limit=item.triangles
            }
        }
        // Shoot a finite segment parallel to the local z axis through a
        // Blender export. This catches a face closing a door or a free stay.
        func faces(_ name:String,_ lod:Int)->[ArtFace] {
            library[name,lod]!.parts.flatMap{$0.pieces}.flatMap{$0.faces}
        }
        func intersects(_ triangles:[ArtFace],_ at:V3,_ delta:Float)->Bool {
            for t in triangles where abs(t.n.z)>0.001 {
                let e=t.b-t.a,v=t.c-t.a,q=at-t.a
                let det=e.x*v.y-v.x*e.y
                if abs(det)<1e-7 {continue}
                let i=(q.x*v.y-v.x*q.y)/det,j=(e.x*q.y-q.x*e.y)/det
                if i < -0.0005 || j < -0.0005 || i+j>1.0005 {continue}
                if abs(i*e.z+j*v.z-q.z)<delta {return true}
            }
            return false
        }
        for (name,count,lo,hi) in [("publicbar",3400,480,V3(2.68,2.56,1.225)),("snug",1450,264,V3(1.66,1.375,0.94)),
                                   ("halfmodel",1200,220,V3(1.215,0.53,0.21)),("helmwheel",920,146,V3(0.47,0.47,0.17)),
                                   ("ferrybill",350,76,V3(0.47,0.61,0.127)),("highseat",480,104,V3(0.225,0.755,0.225)),
                                   ("brassdart",390,84,V3(0.019,0.019,0.151)),
                                   ("greenlamp",440,84,V3(0.29,0.48,0.29)),("dartcase",680,122,V3(0.81,0.54,0.17))] {
            for lod in 0...1 {
                let recipe=try require(library[name,lod],"No pub fixture")
                let points=faces(name,lod).flatMap{[$0.a,$0.b,$0.c]}
                try check(recipe.parts.count==1 && recipe.triangles<=(lod==0 ? count:lo),name+" budget")
                try check(points.allSatisfy{(abs($0)-hi).max()<0.002},name+" dimensions")
                if name=="greenlamp" {try check(points.allSatisfy{$0.y<=0.001},"lamp above ceiling")}
                if name=="publicbar" {try check(points.allSatisfy{abs($0.x)>0.45 || $0.z>0.24 || $0.z < -0.66 || $0.y>2.09},"room for publican")}
            }
        }
        let cabinet=OldFerry.cabinet
        let face=OldFerry.target
        try check(abs(distance(face.p,cabinet.p)-0.119)<0.002,"board depth")
        try check(dot(face.x,cabinet.x) < -0.996,"score slates orientation")
        try check(abs(distance(OldFerry.point(OldFerry.line,OldFerry.boardZ),xz(face.p))-2.37)<0.003,"throw distance")
        print("PASS • public bar, booth, lamp and dart cabinet, all levels • 2.37 m oche")
        try portraitsAndDarts(library)
        let inn=faces("ferryinn",0)
        var ports=0
        for x:Float in [-0.77,-0.62,-0.24,0.13,0.52,0.83] {
            for h:Float in [0.053,0.18,0.74,1.3,1.8,2.19] {
                let p=V3(x,h,4.08)
                try check(!intersects(inn,p,0.78),"closed ground-floor entry \(p)")
                try check(!intersects(faces("ferryinn",1),p,0.78),"closed mid-distance entry")
                ports+=2
            }
        }
        for (l,r) in OldFerry.glass {
            for x:Float in [l+0.23,r-0.23] {for y:Float in [1.12,1.54,2.08] {
                try check(!intersects(inn,V3(x,y,4.08),0.52),"blocked front window \(x) m")
                ports+=1
            }}
        }
        for x:Float in [-6,-3.84,-1.29,0,1.21,3.71,5.28,6.23] {
            try check(intersects(inn,V3(x,2.1,-4.08),0.32),"missing back wall")
        }
        print("PASS • \(ports) clear doorway and window probes at The Old Ferry")
        let w=catalog.world
        for (id,near,far) in [("bluff",700,214),("skerry",246,60),("seaarch",1150,280),("seastack",640,165)] {
            for lod in 0...1 {
                guard let asset=library[id,lod] else {throw GameError.message("Missing "+id)}
                try check(asset.parts.count==1 && asset.triangles<=(lod==0 ? near:far),id+" budget and body")
                let geometry=faces(id,lod)
                let heights=geometry.flatMap{[$0.a.y,$0.b.y,$0.c.y]}
                try check(heights.min()! < -2.3 && heights.max()! > 1.95,id+" waterline")
                if id=="seaarch" {
                    for dx in -14...14 {
                        for y in 0...24 {
                            let p=V3(Float(dx)/4,Float(y)/4,0)
                            try check(!intersects(geometry,p,12),"blocked window \(p) level \(lod)")
                        }
                    }
                    for x:Float in [-9,9] {
                        try check(intersects(geometry,V3(x,0,0),12),"missing pier")
                    }
                    try check(intersects(geometry,V3(0,10.5,0),12),"missing crown")
                }
            }
        }
        try headlands(catalog)
        var anchors=0
        for position in FirthTower.stations {
            let tower=FirthTower(w,position),base=tower.root
            for lod in 0...2 {
                let pier=faces("firth",lod)
                for side:Float in [-1,1] {for end:Float in [-1,1] {
                    for k in 0..<7 where lod<2 || k.isMultiple(of:2) {
                        let stay=tower.stay(w,side,end,k,lod)
                        let v=stay.top-base.p,p=V3(dot(v,base.x),v.y,dot(v,base.z))
                        try check(intersects(pier,p,0.07),"loose collar \(position) \(p) level \(lod)")
                        let deck=w.nearest(xz(stay.foot),onlyMain:true)
                        try check(abs(deck.dist-5.35)<0.035 && abs(stay.foot.y-grade(stay.foot.z)-0.415)<0.003,"footing above kerb")
                        for j in 0...15 {
                            let spot=lerp(stay.foot,stay.top,Float(j)/15)
                            if spot.y<grade(spot.z)+5.35 {
                                try check(w.nearest(xz(spot),onlyMain:true).dist>4.90,"stay in carriageway")
                            }
                        }
                        anchors+=1
                    }
                }}
            }
        }
        try check(anchors==144,"tower pair")
        let studio=faces("tide",0)
        var clear=0
        for u in 0..<7 {for j in 0..<8 {
            let point=V3(-6.84+Float(u)*0.22,0.34+Float(j)*0.30,4.34)
            try check(!intersects(studio,point,0.32),"closed entrance")
            for r in catalog.studios {
                let q=r.point(point.x,point.z)
                try check(length(r.local(q)-xz(point))<0.001,"studio orientation")
                if u>0 && u<6 {try check(length(catalog.obstruction(q,0.35))<0.01,"studio walk collision")}
            }
            clear+=1
        }}
        for i in 0..<3 {for h:Float in [1.14,2.14,3.14] {
            try check(!intersects(studio,V3(-3.6+Float(i)*2,h,4.53),0.31),"blacked out window")
        }}
        let lights=catalog.tiles.values.flatMap{$0}.filter{$0.kind == .lighthouse}
        try check(catalog.lanterns.count==lights.count && lights.count>=4,"mainland and ferry district lanterns")
        for lot in lights {
            let name=lot.p.y>30000 ? "dunnet":"lizard"
            let top=library[name,0]!.parts[0].pieces.filter{$0.material == .lamp}.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}
            guard let source=catalog.lanterns.first(where:{distance(xz($0),lot.p)<0.01}) else {throw GameError.message("missing beam "+name)}
            let y=(source.y-lot.height)/(lot.size.y/(name=="lizard" ? 24:25))
            try check(top.contains{$0.y>y && $0.y<y+1.9} && top.contains{$0.y<y && $0.y>y-1.9},"lamp placement "+name)
        }
        let tide=catalog.studios.first{$0.name=="Tide FM"}!
        for x:Float in [-7.0,-6.18,-5.1,-3.2,-1.4,0,3.5] {
            var last=tide.level+0.14
            for j in 0...48 {
                let p=tide.point(x,4.45+Float(j)*0.25),y=catalog.contactY(p)
                try check(abs(y-last)<0.25,"high step at \(p)")
                last=y
            }
        }
        print("PASS • \(anchors) Firth cable fixings over three levels • \(lights.count) lanterns • \(clear) open doorway probes and studio glass")
    }

    static func radio()throws {
        var levels=[Float]()
        for track in 0..<6 {
            let source=Synth()
            var mix=Mix()
            mix.station=4
            var cut=RadioCut(kick:0,snare:0,bass:0,keys:0)
            if track<4 {cut[track]=0x1111}
            if track==4 {cut=RadioCut()}
            mix.recording=cut
            source.set(mix)
            var sum:Float=0,peak:Float=0
            for _ in 0..<108000 {
                let stereo=source.sample()
                sum+=length_squared(stereo)
                peak=max(peak,abs(stereo.x),abs(stereo.y))
            }
            let rms=sqrt(sum/(2*108000))
            guard rms.isFinite && peak<0.9 && (track==5 ? rms<1e-6:rms>0.003) else {throw GameError.message("Track \(track) RMS \(rms) peak \(peak)")}
            levels.append(rms)
        }
        print("PASS • 648000 stereo audio frames • kick, snare, bass, keys, mix, silence RMS",levels)
    }
}

extension Assemblies {
    static func highStreet(_ c:Catalog,_ all:[Lot],_ book:ArtLibrary)throws {
        let limits=["fruitwindow":[2600,530],"sunblind":[1150,250],"pearsign":[1050,245]]
        for (key,tiers) in limits {
            for (i,limit) in tiers.enumerated() {
                guard let m=book[key,i],m.triangles<=limit,m.parts.count==1 else {
                    throw GameError.message("missing/over budget \(key) \(i)")
                }
                for batch in m.parts[0].pieces {
                    for face in batch.faces {
                        for v in [face.a,face.b,face.c] {
                            guard v.z >= -0.05 && v.z<1.62 &&
                                  (key=="fruitwindow" ? abs(v.x)<2.20 && v.z<0.536 && v.y<2.642 :
                                    key=="sunblind" ? v.y>2.15 && abs(v.x)<2.32 && v.y<2.8:
                                    abs(v.x)<0.195 && v.y>2.43 && v.y<4) else {
                                throw GameError.message("unsafe overhang \(key) \(v)")
                            }
                        }
                    }
                }
            }
        }
        var seen=0,goods=0
        var narrow=Float.infinity
        for l in all {
            guard let shop=ShopWindow.kind(l) else {continue}
            guard l.frontage == .harbour else {throw GameError.message("No aperture \(l.sign) \(l.seed)")}
            let plan=StreetPlan(l,.harbour)
            let (offset,scale)=plan.shape(plan.bays/2,0)
            let f=dir(l.yaw),x=right(f)
            let front=l.p+x*(offset.x-5.30*scale.x)+f*l.size.z*0.5
            let cover=ShopWindow.obstacle(l)
            guard distance(front+f*0.254,cover.p)<0.004 else {throw GameError.message("offset bay \(l.seed)")}
            guard scale.y<1.34 else {throw GameError.message("oversize shopfront \(l.seed)")}
            for t in (-24...24).map({Float($0)*2.295/24}) {
                let p=front+x*scale.x*t+f*1.56
                let clear=l.height+scale.y*2.185-c.contactY(p)
                narrow=min(clear,narrow)
                guard clear>=2.15 else {throw GameError.message("low blind \(l.seed) headroom \(clear)")}
            }
            seen+=1
            if shop == .fruit {
                guard length(c.obstruction(front+f*0.61,0.37))>0.18 else {throw GameError.message("display collision \(l.seed)")}
                goods+=1
            }
        }
        guard seen>10,goods>=5 else {throw GameError.message("missing shopfronts")}
        print("PASS • \(goods) stocked shop windows and \(seen) canvas awnings with \(narrow) m minimum headroom")
        try townBeds(c,all,book)
        try marketArt(c,book)
        let regional:[Frontage:Paint]=[.brick:.redBrick,.harbour:.limewash,.grit:.gritstone,
            .harl:.harling,.croft:.harling,.island:.flagstone,.linen:.redBrick,.granite:.graniteBlock]
        for (kind,finish) in regional {
            guard let l=all.first(where:{$0.frontage==kind}) else {throw GameError.message("no \(kind)")}
            let mesh=Mesh()
            mesh.lod=0
            guard mesh.frontage(l,Basis(v3(l.p,l.height),l.yaw)) else {throw GameError.message("build \(kind)")}
            let vertices=mesh.v.filter{$0.mat==finish.rawValue}
            guard !vertices.isEmpty,vertices.allSatisfy({q in
                let h=Float(q.normal.w)/512-2
                return abs(h-(q.pos.y-l.height))<0.007 && q.tint.w>35
            }) else {throw GameError.message("course height \(kind) \(finish) \(vertices.count) vertices")}
        }
        print("PASS • 8 regional masonry assignments, height coordinates and eaves")
    }

    static func townBeds(_ c:Catalog,_ all:[Lot],_ book:ArtLibrary)throws {
        let budgets=["wallbasket":[780,180],"sillblooms":[430,105],"townpot":[1100,245]]
        var low=Float.infinity,clear=Float.infinity
        for (name,levels) in budgets {
            for (level,budget) in levels.enumerated() {
                guard let m=book[name,level],m.triangles<=budget,m.parts.count==1 else {throw GameError.message("Missing or over budget \(name) \(level)")}
                for piece in m.parts[0].pieces {
                    for triangle in piece.faces {
                        for v in [triangle.a,triangle.b,triangle.c] {
                            let valid:Bool
                            switch name {
                            case "wallbasket":
                                low=min(low,v.y)
                                valid = v.y>=2.16 && v.y<=3.61 && abs(v.x)<=0.46 && v.z >= -0.001 && v.z<1.10
                            case "townpot":
                                valid = length(xz(v))<0.731 && v.y >= -0.081 && v.y<1.36
                            default:
                                valid = abs(v.x)<0.71 && v.y >= -0.281 && v.y<0.37 && v.z >= -0.14 && v.z<0.32
                            }
                            if !valid {throw GameError.message("Out of bounds \(name) \(level) \(v)")}
                        }
                    }
                }
            }
        }
        var baskets=0
        for lot in all {
            guard let lift=lot.basketLift else {continue}
            let plan=StreetPlan(lot,.harbour)
            let (offset,scale)=plan.shape(plan.bays/2,0)
            let f=dir(lot.yaw),r=right(f)
            let post=lot.p+r*(offset.x+7.29*scale.x)+f*(lot.size.z/2)
            guard lot.frontage == .harbour else {throw GameError.message("unsuitable flower basket wall")}
            for i in -5...5 {for j in 0...9 {
                let q=post+r*(Float(i)*0.091)+f*(0.13+Float(j)*0.108)
                let headroom=lot.height+lift+low-c.contactY(q)
                clear=min(clear,headroom)
                guard headroom>=2.16 else {throw GameError.message("low flower basket \(lot.seed) \(headroom)")}
            }}
            baskets+=1
        }
        let pots=c.planters.values.flatMap{$0}
        for p in pots {
            let at=p.p,f=dir(p.yaw)
            guard p.rim.allSatisfy({c.paved($0) && abs(c.contactY($0)-p.height)<0.06 && c.world.edgeDistance($0)>2.66}),
                  length(c.obstruction(at,0.37))>0.38,
                  length(c.obstruction(at+f*1.24,0.57))<0.001,
                  !c.markers.contains(where:{distance_squared($0.p,at)<sq(4.35)})
            else {throw GameError.message("planter blocks footpath \(p.seed) \(at)")}
        }
        guard pots.count>=48 && baskets>52 else {throw GameError.message("missing town flowers")}
        print("PASS • \(pots.count) flower tubs with clear passing space • \(baskets) wall baskets with \(clear) m minimum clearance")
    }
    static func marketArt(_ c:Catalog,_ book:ArtLibrary)throws {
        let levels=["coinage":[7400,1780,380],"recordfair":[3000,550],"escapement":[3000,550],
                    "posies":[2200,450],"pasties":[2200,450],"rackwax":[1900,350],"rackrose":[1900,350],
                    "racktime":[1900,350],"rackbread":[1900,350]]
        // Probe inside each portal too. A single triangle covering the
        // opening could have all its vertices safely on either jamb.
        for i in 100...209 {
            let r=Float(i)/1000
            let tip=PickupArm.contact(PickupArm.angle(r))
            guard abs(length(tip)-r)<0.00001,tip.x>0,tip.y>0 else {throw GameError.message("bad tracking geometry")}
        }
        var openings=0,checkCount=0
        for (name,tiers) in levels {
            for (lod,budget) in tiers.enumerated() {
                guard let model=book[name,lod],model.triangles<=budget,model.parts.count==1 else {
                    throw GameError.message("Missing or over budget \(name) \(lod)")
                }
                for part in model.parts[0].pieces {
                    for face in part.faces {
                        var vv=[face.a,face.b,face.c]
                        if name=="coinage" {
                            vv += [(face.a+face.b)/2,(face.a+face.c)/2,(face.b+face.c)/2,(face.a+face.b+face.c)/3]
                        }
                        for v in vv {
                            if name=="coinage" {
                                if v.y>2.729 || v.y<=0.001 {continue}
                                guard min(abs(abs(v.x)-7.3),abs(abs(v.z)-7.70))<0.365,
                                      !(abs(v.x)<3.111 && v.z>7.30),abs(v.z)>=1.61 else {
                                    throw GameError.message("blocked Coinage Market arch at \(v) in level \(lod)")
                                }
                                openings+=1
                            } else {
                                guard abs(v.x)<=1.921,abs(v.z)<=(name.hasPrefix("rack") ? 0.231:0.561),v.y>=(-0.025),v.y<2.67 else {
                                    throw GameError.message("\(name) outside counter at \(v)")
                                }
                                if name=="recordfair" && length(xz(v)-V2(1.12,0))<0.235 && v.y>1.086 && v.y<1.89 {
                                    throw GameError.message("Turntable obstructed by \(v)")
                                }
                                checkCount+=1
                            }
                        }
                    }
                }
            }
        }
        let mesh=Mesh()
        for lod in 0...2 {
            mesh.lod=lod;mesh.reset();mesh.coinageHall()
            guard mesh.labels.count==(lod==2 ? 0:8),mesh.v.allSatisfy({distance_squared(xz($0.pos),Coinage.centre)<sq(14)}) else {
                throw GameError.message("displaced market mesh \(lod)")
            }
        }
        for stall in Trader.allCases {
            guard stall.atCounter(stall.approach),!stall.atCounter(stall.seller),
                  length(c.obstruction(stall.approach,0.4))<0.001,length(c.obstruction(stall.origin,0.4))>0.80 else {
                throw GameError.message("bad counter \(stall)")
            }
        }
        print("PASS • \(openings) points on Coinage Market portals, \(checkCount) vertices at four stalls, clear access and platter")
    }
}

extension Assemblies {
    static func fishing(_ c:Catalog)throws {
        let library=try ArtLibrary.bundled.get()
        var checked=0
        for (i,item) in FirthBank.fittings.enumerated() {
            let size=item.kind.size
            for lod in 0...1 {
                let model=try require(library[item.kind.rawValue,lod],"Missing quayside gear")
                let frame=Basis(v3(item.box.p,FirthBank.level),item.yaw)
                let points=model.parts.flatMap{$0.pieces}.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}
                let lo=points.map(\.y).min()!
                guard (-0.13...0.03).contains(lo) else {throw GameError.message("Floating on the quay")}
                for p in points {
                    let at=frame.at(p)
                    guard p.y<=size.y+0.004,item.box.distanceTo(xz(at))<0.008 else {
                        throw GameError.message("Quay gear outside bounds • \(item.kind) \(p)")
                    }
                    checked+=1
                }
            }
            for other in FirthBank.fittings.prefix(i) {
                if other.box.penetration(item.box) > -0.066 {throw GameError.message("Equipment overlap • \(item.kind) / \(other.kind)")}
            }
        }
        print("PASS • \(checked) quayside gear vertices • \(FirthBank.fittings.count) solids clear")
        let near=try require(library["creeler",0],"No inshore boat")
        for lod in 0...2 {
            let lodModel=try require(library["creeler",lod],"Missing boat LOD")
            guard lodModel.parts.count==1 && lodModel.triangles <= [3650,790,140][lod] &&
                  lodModel.triangles >= [1110,350,86][lod] else {throw GameError.message("Creeler budget")}
        }
        let xyz=near.parts.flatMap{$0.pieces}.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}
        let points=Set(xyz.filter{$0.y<0.4 || abs($0.x)>2.35})
        var bottom:Float=1e6,wall:Float=1e6
        var count=0
        for b in CreelBerth.fleet {
            for side in CreelBerth.ends {
                let at=b.fairlead(side)
                guard xyz.filter({distance($0,at)<0.208}).count>=4,CreelBerth.posts.contains(b.bitt(side)) else {
                    throw GameError.message("Mooring no longer tied to the mesh")
                }
            }
            for step in 0..<59 {
                let f=b.frame(Float(step)*0.611,1)
                for end in CreelBerth.ends {
                    guard distance(b.cord(f,end,0),f.at(b.fairlead(end)))<0.002,
                          distance(b.cord(f,end,1),b.dock(end))<0.002,
                          b.cord(f,end,0.5).y<(b.cord(f,end,0).y+b.cord(f,end,1).y)*0.5-0.15 else {
                        throw GameError.message("Mooring went slack at an endpoint")
                    }
                }
                for v in points {
                    let q=f.at(v),p=xz(q)
                    wall=min(wall,FirthBank.seawall-0.56-FirthBank.local(p).y)
                    if q.y<0.14 {
                        let stride=Float(4 << c.terrainLOD(Tile(p),2))
                        bottom=min(bottom,q.y-c.groundMesh(p,stride))
                    }
                    count+=1
                }
            }
        }
        guard bottom>1.02 && wall>0.24 else {throw GameError.message("Creeler grounding • \(bottom) m under keel, \(wall) m under fenders")}
        print("PASS • \(count) working hull samples • \(bottom) m to bed • \(wall) m to pier • six moving lines")
    }
}

extension Assemblies {
    static func portraitsAndDarts(_ library:ArtLibrary)throws {
        func check(_ yes:Bool,_ why:String)throws {
            if !yes {throw GameError.message("Portrait and throw test • \(why)")}
        }
        for id in Portrait.allCases {
            let head=try require(library[id.rawValue,0],id.rawValue)
            let body:String
            switch id {
            case .treve:body="treve"
            case .nance:body="nance"
            case .jory:body="jory"
            case .martin:body="martin"
            case .loveday:body="loveday"
            case .effie:body="effie"
            case .alec:body="alec"
            case .denise:body="denise"
            case .audrey:body="audrey"
            case .hector:body="hector"
            case .dace:body="dace"
            case .hedley:body="hedley"
            case .halves:body="walker2"
            case .comfort:body="comfort"
            case .reg:body="reg"
            case .imogen:body="imogen"
            case .senga:body="senga"
            case .rafferty:body="rafferty"
            case .win:body="wincardy"
            case .keast:body="keast"
            case .courier:body="courier"
            case .dock:body="walker0"
            case .town:body="walker1"
            case .mix:body="walker2"
            case .satchel:body="walker3"
            case .isla:body="walker0"
            }
            let base=try require(library[body,0],"base "+body)
            let neck=base[joint:"head"]
            let points=head.parts.flatMap{$0.pieces.flatMap{$0.faces.flatMap{[$0.a,$0.b,$0.c]}}}
            try check(head.parts.allSatisfy{distance($0.pivot,neck.pivot)<0.001},"shared neck pivot")
            // Win has a 46 cm beehive measured from the neck pivot. Compare
            // its crown to her actual street head and the 2.29 m side door.
            // BankPassengersCheck tests both seated levels against the roof.
            let top:Float=id == .win ? 0.465:id == .senga || id == .rafferty || id == .martin || id == .audrey || id == .denise ? 0.38:0.333
            // Dace's hair falls onto the left shoulder, down to y=1.426.
            let collar:Float=id == .dace ? -0.075:-0.065
            if id == .dace {
                try check(points.filter{$0.y < -0.065}.allSatisfy{$0.x < -0.08},"only the plait clears the collar")
            }
            try check(points.allSatisfy{abs($0.x)<0.165 && $0.y>collar && $0.y<top && abs($0.z)<0.195},
                      id.rawValue+" hat and collar clearance")
            if id == .win || id == .keast {
                let crown=points.map(\.y).max() ?? 0
                let street=neck.pieces.flatMap{$0.faces}.map{max($0.a.y,$0.b.y,$0.c.y)}.max() ?? 0
                let height=(neck.pivot.y+crown)*(id == .win ? 0.924:0.987)
                try check(abs(crown-street)<0.012 && height<2.29-0.25,id.rawValue+" standing height or LOD mismatch")
            }
            let first=Mesh()
            first.eyeForPortraits=V3(0,1.62,2)
            first.drawHead(neck,.identity,ArtPaint(),id,0,0)
            let open=first.count
            first.drawHead(neck,.identity,ArtPaint(),id,0,0.935)
            let closed=first.count-open
            try check(closed<open && closed>0,"open and shut eyelids")
            let last=Mesh()
            last.eyeForPortraits=V3(0,1.62,29)
            last.drawHead(neck,.identity,ArtPaint(),id,0,0.935)
            try check(last.count<open && last.count==neck.pieces.reduce(0){$0+3*$1.faces.count},"street head at distance")
        }
        var d=DartLeg(3);d.start(false)
        let face=OldFerry.target
        for bed in (1...20).flatMap({n in (1...3).map{DartBed(n,$0)}})+[DartBed(25),DartBed(25,2)] {
            for i in 0..<3 {
                let a=d.dartBasis(bed.point,i,0),b=d.dartBasis(bed.point,i,0.5),c=d.dartBasis(bed.point,i,1)
                let cork=face.localPoint(c.p)
                try check(abs(cork.z-0.013)<0.0021,"tip penetration")
                try check(Board.read(V2(cork.x,cork.y))==bed,"matching rendered and scored point")
                let delta=b.p-(a.p+c.p)*0.5
                try check(abs(delta.y-4.905*DartLeg.airTime*DartLeg.airTime/4)<0.0001,"ballistic apex")
                try check(dot(a.z,face.z)>0.94 && dot(c.z,face.z)>0.89,"point first")
            }
        }
        let mesh=Mesh(),pos=v3(OldFerry.stand,OldFerry.level)
        d.away=true
        for phase in [DartLeg.Phase.aim,.flight,.landed] {
            d.go(phase)
            for frame in 0...78 {
                d.elapsed=Float(frame)/60
                mesh.reset();mesh.eyeForPortraits=pos+V3(0,1.61,0.944)
                mesh.human(pos,OldFerry.yaw+pi/2,0,0,5,time:d.elapsed,throwing:d,isla:true)
                try check(!mesh.v.isEmpty && mesh.v.allSatisfy({distance_squared($0.pos,pos)<sq(2.11)}),"bounded throwing rig")
            }
        }
        print("PASS • six close portrait rigs, blinks and LOD • 186 projected landings • 237 throw poses")
    }
}

extension Assemblies {
    static func woodGround(_ c:Catalog)throws {
        let world=c.world
        var sites=0,counts=[0,0,0,0]
        var worst:Float=0
        for z:Float in [24500,25180,26360,26880,27340,28310,28940,29330,29990,30670,31230,31930,32440,33420] {
            let key=Tile(V2(world.centerX(z),z))
            for dx in -3...3 {
                let tile=key.offset(dx,0)
                let grove=c.fields(tile).trees
                if grove.isEmpty {continue}
                for level in 0...2 {
                    let n=32 >> c.terrainLOD(tile,level)
                    let pitch=Tile.side/Float(n)
                    var nodes=[TerrainPoint]()
                    for iz in 0...n {for ix in 0...n {
                        let p=tile.lo+V2(Float(ix),Float(iz))*pitch
                        let h=c.ground(p,world.edgeDistance(p))
                        nodes.append(TerrainPoint(p:v3(p,h),color:V3.zero))
                    }}
                    let plane=ForestFloor(nodes,tile,n)
                    for t in grove {
                        let h=plane.height(t.p)
                        let error=abs(h-c.groundMesh(t.p,pitch))
                        worst=max(worst,error);sites+=1
                        if t.detail>0.08 {continue}
                        let mesh=Mesh()
                        mesh.highlandTree(t.kind,Basis(v3(t.p,h),t.yaw),t.height,t.breadth,t.value,level)
                        let low=mesh.v.map{$0.pos.y}.min() ?? h
                        let top=mesh.v.map{$0.pos.y}.max() ?? h
                        guard low<h-0.082*t.height,abs(top-h-t.height)<0.01,
                              mesh.v.contains(where:{$0.mat==Paint.crown.rawValue}),
                              mesh.v.contains(where:{$0.mat==Paint.bark.rawValue}) else {throw GameError.message("Forest root or palette \(t.kind) at \(t.p) L\(level)")}
                        counts[t.kind.rawValue]+=1
                    }
                }
            }
        }
        guard sites>3000,counts.min()!>25,worst<0.001 else {throw GameError.message("Root height probes \(sites) \(counts) • \(worst) m")}
        print("PASS • \(sites) matches between terrain triangles and trunk locations • \(counts) rooted meshes • max \(worst) m")
    }
}

extension Assemblies {
    static func kitchens(_ c:Catalog)throws {
        let library=try ArtLibrary.bundled.get()
        let limits:[Frontage:(Int,Int,[Int])]=[
            .granite:(2,8,[682,126,52]),.harbour:(2,8,[739,145,56]),.inn:(1,7,[1170,154,40]),
            .brick:(3,9,[748,102,38]),.grit:(2,8,[684,204,48]),.harl:(3,6,[623,114,36]),
            .croft:(1,5,[309,93,51]),.linen:(2,8,[784,116,46]),.island:(1,3,[350,100,26])]
        var panels=0,doors=0
        var samples=Set<Tile>()
        let keys=c.tiles.keys.sorted()
        for kind in Frontage.allCases {
            var near=[YardDoor]()
            for lod in 0...2 {
                guard let model=library[kind.rawValue,lod] else {throw GameError.message("Rear wall missing \(kind)")}
                guard let (doorCount,windows,was)=limits[kind] else {
                    guard model.yards.isEmpty else {throw GameError.message("Office or works tagged as a cottage")}
                    continue
                }
                guard model.triangles <= was[lod]+[196,46,0][lod],
                      model.yards.count==(lod<2 ? doorCount:0) else {
                    throw GameError.message("Rear doors or budget \(kind) L\(lod) \(model.triangles) triangles \(model.yards)")
                }
                if lod==2 {continue}
                guard kind.backDoors.count==doorCount else {throw GameError.message("Missing door plan \(kind)")}
                for (plan,leaf) in zip(kind.backDoors,model.yards) {
                    guard abs(plan.x-leaf.x)<0.001,abs(plan.width-leaf.width)<0.001 else {
                        throw GameError.message("Yard plan no longer fits \(kind) L\(lod) \(leaf) \(plan)")
                    }
                }
                if lod==0 {near=model.yards}
                for (a,b) in zip(near,model.yards) {
                    guard abs(a.x-b.x)<0.005,abs(a.width-b.width)<0.02,
                          abs(a.z+0.5*kind.metres.z)<0.24 else {throw GameError.message("Moving yard door \(kind) \(a) \(b)")}
                }
                var paneCount=0
                for part in model.parts {for b in part.pieces where b.material == .window {
                    for f in b.faces where f.n.z < -0.999 {
                        if max(f.a.z,f.b.z,f.c.z)+part.pivot.z < -4.48 {paneCount+=1}
                    }
                }}
                guard paneCount==windows*2 else {throw GameError.message("Back sash \(kind) L\(lod) \(paneCount) triangles")}
                panels+=windows;doors+=doorCount
            }
            guard limits[kind] != nil else {continue}
            let sites=keys.filter{c.tiles[$0]?.contains(where:{$0.frontage==kind})==true}
            for j in 0..<min(13,sites.count) {samples.insert(sites[j*sites.count/min(13,sites.count)])}
        }
        var vertices=0,paths=0
        var worst:Float=0
        for tile in samples.sorted() {
            for lod in 0...1 {
                let n=32 >> c.terrainLOD(tile,lod)
                let pitch=Tile.side/Float(n)
                var nodes=[TerrainPoint]()
                for iz in 0...n {for ix in 0...n {
                    let p=tile.lo+V2(Float(ix),Float(iz))*pitch
                    nodes.append(TerrainPoint(p:v3(p,c.ground(p,c.world.edgeDistance(p))),color:V3.zero))
                }}
                let builder=TileBuilder(c,tile,lod)
                builder.kitchenPaths(nodes,n)
                if builder.mesh.count>0 {paths+=1}
                for v in builder.mesh.v {
                    let point=xz(v.pos)
                    guard abs(point-tile.mid).max() <= Tile.side*0.5+0.005,v.mat==Paint.paving.rawValue else {
                        throw GameError.message("Wrong yard tile or material \(point)")
                    }
                    worst=max(worst,abs(v.pos.y-c.groundMesh(point,pitch)-0.023))
                    vertices+=1
                }
            }
        }
        guard panels==124,paths>50,vertices>6000,worst<0.006 else {
            throw GameError.message("Paths on \(paths) samples • \(vertices) vertices • \(worst) m • \(panels) windows")
        }
        print("PASS • \(doors) service doors and \(panels) rear windows • \(vertices) flagstone vertices on \(paths) terrain samples • max error \(worst) m")
    }
}

extension Assemblies {
    static func retail(_ c:Catalog)throws {
        let library=try ArtLibrary.bundled.get()
        let arcades=c.tiles.values.flatMap{$0}.filter{$0.onArcade}
        let windows=arcades.flatMap{ArcadeWindow.inLot($0)}
        guard arcades.count==2,Set(windows.map(\.shop))==Set(ArcadeShop.allCases),windows.count==3 else {
            throw GameError.message("V6 needs two arcades and three distinct shop displays")
        }
        var flags=0,triangles=0,blades=0
        for lot in arcades {
            let f=dir(lot.yaw)
            for ix in -20...20 {
                let p=lot.p+right(f)*(lot.size.x*Float(ix)/40)+f*(lot.size.z*0.5)
                var previous=c.contactY(p-f)
                for iz in -4...11 {
                    let q=p+f*(Float(iz)*0.25)
                    let y=c.contactY(q)
                    guard c.paved(q),abs(y-previous)<0.043 else {throw GameError.message("Arcade footway discontinuity \(q) \(y-previous)")}
                    previous=y;flags+=1
                }
            }
        }
        for window in windows {
            let id=window.shop.rawValue,root=window.root
            let face=Mesh()
            window.glass(face)
            let lamp=window.lamp
            let sill=V3(lamp.x,lamp.y,lamp.z)
            let z=unit(root.z)
            guard face.count==6,abs(lamp.w)>2.7,lamp.w*z.x>0,
                  face.v.allSatisfy({abs(dot($0.pos-sill,z))<0.001 && $0.pos.y>sill.y+0.46}),
                  root.at(V3(0,2.55,1.44)).y<sill.y+3.2 else {
                throw GameError.message("Aperture, light or canopy \(id)")
            }
            for lod in 0...1 {
                let budget=window.shop == .freehub ? [1200,148]:[860,136]
                let model=try require(library[id,lod],"Missing \(id) L\(lod)")
                let sign=try require(library[window.shop.blade,lod],"Missing \(id) hanging sign")
                let mesh=Mesh()
                mesh.lod=lod;window.dress(mesh)
                guard model.parts.count==1,model.triangles<=budget[lod],sign.parts.count==1,
                      sign.triangles<=[750,112][lod],mesh.count==(model.triangles+sign.triangles)*3,mesh.labels.count==2,
                      mesh.labels[0].text==window.shop.title,mesh.labels[1].text==window.shop.line,
                      mesh.labels.allSatisfy({dot($0.f,z)>0.999 && dot($0.pos-sill,z)>0.05}) else {
                    throw GameError.message("Display or name above \(id) L\(lod)")
                }
                let plate=window.bracket
                var directions=Set<Int>()
                var offset:Float=100
                for v in mesh.v.dropFirst(model.triangles*3) {
                    let p=v.pos-plate.p
                    let extent=dot(p,plate.x)
                    offset=min(offset,extent)
                    guard extent >= -0.001 && extent<2.051,abs(dot(p,plate.z))<0.191,
                          abs(p.y)<0.921 && v.pos.y-c.contactY(xz(v.pos))>3.38 else {
                        throw GameError.message("Hanging sign bounds or height \(id) \(p)")
                    }
                    if v.mat==Paint.neon.rawValue || v.mat==Paint.lightbox.rawValue {
                        if v.normal.z>31200 {directions.insert(1)}
                        if v.normal.z < -31200 {directions.insert(-1)}
                    }
                }
                guard directions.count==2,abs(offset)<0.001,dot(cross(plate.x,plate.y),plate.z)>0.999 else {
                    throw GameError.message("Bracket or double-sided emblem \(id) L\(lod) \(directions)")
                }
                blades+=sign.triangles
                for vertex in mesh.v.prefix(model.triangles*3) {
                    let p=vertex.pos-root.p
                    let x=dot(p,root.x)/length_squared(root.x),y=p.y/root.y.y
                    let depth=dot(p,root.z)/length_squared(root.z)
                    // A clear rectangular pane, allowing for the small
                    // rounded corners at the inside edge of the frame.
                    let inside=abs(x)<2.58 && y>0.451 && y<2.129
                    if depth < -0.001 || depth>1.441 || abs(x)>2.851 || y > 2.551 || y < -0.001 || (inside && depth>1.30) {
                        throw GameError.message("Display stock in glass or outside frame \(id) \(x),\(y),\(depth)")
                    }
                }
                triangles+=model.triangles
            }
            let distant=Mesh()
            distant.lod=2;window.dress(distant)
            guard distant.count==0 && distant.labels.isEmpty else {throw GameError.message("Distant shelf \(id)")}
        }
        print("PASS • V6 arcades • \(triangles) display and \(blades) bracket and sign triangles • 3 panes, 6 labels • \(flags) pavement samples")
    }
}

extension Assemblies {
    static func avenues(_ c:Catalog)throws {
        let library=try ArtLibrary.bundled.get()
        for name in ["hornbeam","limetree"] {
            let radius:Float=name=="limetree" ? 1.66:1.15
            for lod in 0...2 {
                let model=try require(library[name,lod],"Avenue tree \(name) L\(lod)")
                var bottom:Float=10,top:Float=0,reach:Float=0,lowerLeaf:Float=10,trunk:Float=0
                for part in model.parts {for b in part.pieces {for face in b.faces {
                    for corner in [face.a,face.b,face.c] {
                        let p=part.pivot+corner
                        bottom=min(bottom,p.y);top=max(top,p.y)
                        reach=max(reach,length(xz(p)))
                        if b.material == .leaf {lowerLeaf=min(lowerLeaf,p.y)}
                        if p.y<1.26 {trunk=max(trunk,length(xz(p)))}
                    }
                }}}
                guard abs(top-7)<0.002,abs(bottom+0.32)<0.01,reach<radius+0.002,
                      lowerLeaf>2.83,trunk<0.116,model.triangles<=[760,182,45][lod] else {
                    throw GameError.message("\(name) L\(lod) base \(bottom), top \(top), radius \(reach), low leaf \(lowerLeaf), bole \(trunk)")
                }
            }
        }
        for lod in 0...1 {
            let guardrail=try require(library["treeguard",lod],"Tree surround L\(lod)")
            let mesh=Mesh()
            mesh.drawModel(guardrail,.identity,ArtPaint())
            guard guardrail.triangles<=[480,110][lod],
                  mesh.v.allSatisfy({$0.pos.y<=1.251 && abs(xz($0.pos)).max()<=0.506}),
                  mesh.v.filter({$0.pos.y>0.16}).allSatisfy({length(xz($0.pos))<0.27 && length(xz($0.pos))>0.14})
                  else {throw GameError.message("Tree guard footprint L\(lod)")}
        }
        var city=0,guards=0,grated=0,open=0
        var areas=Set<String>()
        for key in c.tiles.keys.sorted() {
            for l in c.tiles[key]! where l.kind == .tree || l.kind == .oak {
                guard let pick=StreetTree(l,c,c.groundMesh(l.p)) else {continue}
                city+=1
                if c.world.town(l.p)?.kind==2 {grated+=1}
                let shapes=c.walls[Tile(l.p,32)] ?? []
                guard shapes.contains(where:{$0.type==2 && $0.shape.p==l.p && $0.shape.half.x>=0.28}),
                      xz(pick.stem.p)==l.p else {throw GameError.message("Tree or collision moved at \(l.p)")}
                if let grate=pick.grille {
                    guards+=1;areas.insert(c.world.area(l.p))
                    for i in -3...3 {for j in -3...3 {
                        let p=xz(grate.at(V3(0.168*Float(i),0,0.168*Float(j))))
                        let height=c.contactY(p)
                        guard c.paved(p),height>grate.p.y-0.085,height<grate.p.y+0.024 else {
                            throw GameError.message("Grille seating at \(p) base \(grate.p.y) surface \(height)")
                        }
                    }}
                } else {open+=1}
            }
        }
        guard guards>170,grated>340,areas.count>10,open>180 else {throw GameError.message("Street sites \(guards) \(grated) \(open), \(areas)")}
        print("PASS • \(city) civic trees (\(grated) in MK) • \(guards) ironwork surrounds in \(areas.count) towns • \(guards*49) flagstone samples • \(open) open roots")
    }
}

extension Assemblies {
    static func household(_ c:Catalog)throws {
        let models=try ArtLibrary.bundled.get()
        let limits:[YardKind:[Int]]=[.wheelie:[334,74],.herbpair:[496,80],.airer:[420,94],.logshed:[520,98]]
        let homes=c.household.keys.sorted().flatMap{c.household[$0]!}
        let mesh=Mesh()
        var low=Float.infinity,worst:Float=0,walks=0
        for kind in YardKind.allCases {
            let d=kind.size
            let members=homes.filter{$0.kind==kind}
            guard members.count>100,let item=members.first else {throw GameError.message("Sparse domestic item \(kind)")}
            for lod in 0...1 {
                guard let model=models[kind.rawValue,lod],model.parts.count==1,
                      model.triangles<=limits[kind]![lod] else {throw GameError.message("Home model \(kind) L\(lod)")}
                let example=HouseholdItem(kind:kind,home:item.home,seed:item.seed,p:.zero,yaw:0,height:0)
                mesh.reset();mesh.lod=lod
                mesh.householdItem(example,0)
                let lo=mesh.v.reduce(V3(repeating:.infinity)){simd_min($0,$1.pos)}
                let hi=mesh.v.reduce(V3(repeating:-.infinity)){simd_max($0,$1.pos)}
                let extent=simd_max(abs(xz(lo)),abs(xz(hi)))
                guard mesh.count==model.triangles*3,(extent-xz(d)*0.5).max()<0.0001,
                      lo.y <= -0.039,lo.y >= -0.051,hi.y-lo.y<=d.y+0.0001,hi.y>=d.y*0.75 else {
                    throw GameError.message("Footprint or ground contact \(kind) L\(lod) \(lo) \(hi)")
                }
            }
        }
        for lot in c.tiles.values.joined() {
            guard let home=lot.frontage,!home.backDoors.isEmpty else {continue}
            let plan=StreetPlan(lot,home)
            for i in 0..<plan.bays {
                for door in plan.doors(lot,i) {
                    let zone=door.approach(lot.yaw+pi)
                    for a in c.walls[Tile(zone.p,32)] ?? [] where a.type==6 {
                        low=min(low,-a.shape.penetration(zone))
                    }
                    walks+=1
                }
            }
        }
        guard walks>6000,low>=0.099 else {throw GameError.message("Clearance at \(walks) routes \(low) m")}
        for item in homes {
            let body=item.body
            let sector=c.walls[Tile(item.p,32)] ?? []
            let hits=sector.filter{$0.shape.penetration(body)>0}
            guard hits.count==1,hits[0].type==6,hits[0].shape.p==item.p,
                  c.world.edgeDistance(item.p)>6.6,!c.paved(item.p),!isBridge(item.p) else {
                throw GameError.message("Domestic collision \(item)")
            }
            for x:Float in [-1,1] {for z:Float in [-1,1] {
                worst=max(worst,abs(c.groundMesh(item.corner(x,z))-item.height))
            }}
        }
        guard worst<0.034 else {throw GameError.message("Domestic foot gap \(worst)")}
        print("PASS • \(homes.count) domestic props • \(walks) service door approaches • clearance \(low) m • max grade difference \(worst) m")
    }
}

extension Assemblies {
    static func bicycle(_ c:Catalog)throws {
        let library=try ArtLibrary.bundled.get()
        guard let actor=library["courier",0] else {throw GameError.message("Courier is missing")}
        try SwingCheck.run(actor)
        var ankle:Float=0,wrist:Float=0,ground:Float=0
        var samples=0
        for lod in 0...1 {
            guard let model=library["plover",lod],model.parts.count==7 else {
                throw GameError.message("Plover needs seven joints")
            }
            for part in model.parts where part.name=="wheelB" || part.name=="wheelF" {
                let radius=part.pieces.flatMap{$0.faces}.reduce(Float.zero){a,t in
                    max(a,length(V2(t.a.y,t.a.z)),length(V2(t.b.y,t.b.z)),length(V2(t.c.y,t.c.z)))
                }
                guard abs(radius-Bicycle.radius)<0.0002 else {throw GameError.message("Cycle radius \(radius)")}
            }
            for speed:Float in [0,0.32,0.84,1.34,7] {
              for turn in -8...8 {for phase in 0..<64 {
                var bike=Bicycle()
                bike.stand=nil;bike.crank=tau*Float(phase)/64;bike.wheel=bike.crank*3
                bike.effort=Float(phase%3)/2;bike.lean = -0.06*Float(turn)*ease(0,4,speed)
                let pose=PloverPose(bike,Float(turn)/8,bike.crank*4,speed)
                let front=pose.transform(model[joint:"wheelF"])
                let back=pose.transform(model[joint:"wheelB"])
                ground=max(ground,abs(front.p.y-Bicycle.radius),abs(back.p.y-Bicycle.radius))
                for s:Float in [-1,1] {
                    let pad=pose.transform(model[joint:s<0 ? "pedalL":"pedalR"])
                    let arm=pose.arm(actor,s),leg=pose.leg(actor,s)
                    let palm=arm.grip.p,shoe=pose.shoe(s)
                    ankle=max(ankle,distance(leg.end,shoe.p))
                    if pose.planted==0 || s>0 {
                        let sole=shoe.at(V3(0,-0.123,0.082))
                        ankle=max(ankle,distance(sole,pad.at(V3(0,0.012,0))))
                    } else if speed==0 {
                        let bike=Basis(V3(0,0.004,0),0,0,PloverPose.prop)
                        let base=bike.applied(to:shoe)
                        var bottom=Float.infinity
                        for piece in actor[joint:"shoeL"].pieces {
                            for f in piece.faces {bottom=min(bottom,base.at(f.a).y,base.at(f.b).y,base.at(f.c).y)}
                        }
                        ground=max(ground,abs(bottom))
                    }
                    wrist=max(wrist,distance(arm.grip.at(PloverArm.seam),arm.lower.at(arm.cuff)))
                    let grip=pose.fork.at(V3(s*0.275,0.77,-0.11))
                    guard abs(distance(leg.lower.p,leg.end)-0.3702)<0.00004,
                          abs(distance(arm.upper.p,arm.lower.p)-0.291)<0.00004,
                          pad.y==up,abs(distance(pad.p,pose.crank.p)-length(V2(0.125,0.16)))<0.00003,
                          distance(grip,palm)<0.0001,front.p==pose.fork.p else {
                        throw GameError.message("Freehub chain, fork or limb length changed")
                    }
                    samples+=1
                }
              }}
            }
        }
        guard ground<0.0002,ankle<0.001,wrist<0.002 else {
            throw GameError.message("Bike targets drift • ankle \(ankle) • wrist \(wrist) • hub \(ground)")
        }
        let site=Bicycle.depot
        let block=c.walls[Tile(site,32)] ?? []
        guard block.allSatisfy({$0.shape.penetration(Bicycle().box!) < -0.25}),c.clearForFoot(site+V2(-1,0),0.41),
              c.vehicles.allSatisfy({$0.box.distanceTo(site)>2}) else {throw GameError.message("Bike rack is obstructed")}
        print("PASS • \(samples) Freehub joint samples at two LODs • sole \(ankle) m • cuff \(wrist) m • axle/toe \(ground) m")
    }
}
