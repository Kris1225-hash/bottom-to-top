import Foundation
import simd

extension Assemblies {
    static func railway(_ c:Catalog)throws {
        typealias R=SteelEnd
        let lib=try ArtLibrary.bundled.get()
        try staffTest(lib)
        var contacts=0,probes=0,poses=0
        var worstGap:Float=10,worstStep:Float=0,maximum:Float=0
        for level in 0...1 {
            let car=try require(lib["pennine",level],"Driving car")
            let body=car[joint:"body"]
            let points=body.pieces.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}
            for bogie:Float in [-5.84,5.84] {for axle:Float in [-1.11,1.11] {for side:Float in [-1,1] {
                let z=bogie+axle
                let floor=points.filter{abs($0.z-z)<0.004 && abs($0.y)<0.004 && sign($0.x)==side}
                let tyre=floor.map{abs($0.x)}
                guard (tyre.min() ?? 1)<0.711,(tyre.max() ?? 0)>0.786 else {
                    throw GameError.message("Missing wheel contact at "+String(z))
                }
                contacts+=1
            }}}
            for lead in [true,false] {
                for tick in 0...24 {
                    let train=BranchTrain(Float(tick)/18)
                    let root=train.frame(lead)
                    var carFaces=[Canopies.Triangle]()
                    for part in car.parts {
                        let q=train.joint(part,lead)
                        let frame=root.moved(q)
                        if part.name != "body" {
                            for group in part.pieces {for face in group.faces {
                                for point in [face.a,face.b,face.c] {
                                    worstGap=min(worstGap,frame.at(point).z-R.platform-0.033)
                                }
                            }}
                            let off=frame.p.z>R.track
                            if off && q != part.pivot {throw GameError.message("Offside train door opened")}
                            if !off && abs(frame.p.y-R.deck)>0.001 {throw GameError.message("Step is not level")}
                            if train.opening>0.38 && !off && abs(q.x)<1.446 {throw GameError.message("Door runs inside body")}
                        }
                        if tick==0 {
                            for batch in part.pieces {for t in batch.faces {
                                carFaces.append(Canopies.Triangle(frame.at(t.a),frame.at(t.b),frame.at(t.c)))
                            }}
                        }
                    }
                    poses+=1
                    guard tick==0 else {continue}
                    for sign:Float in [-1,1] {
                        let x=(lead ? R.motor:R.trailer)+R.door*sign
                        for u in -4...4 {for k in 0...6 {
                            let p=V3(x+Float(u)*0.129,R.deck+0.051+Float(k)*0.296,R.platform-0.17)
                            let q=V3(p.x,p.y,R.track-0.714)
                            guard !carFaces.contains(where:{$0.intersects(p,q)}) else {
                                throw GameError.message("Obstructed vestibule at "+String(describing:p))
                            }
                            probes+=1
                        }}
                        guard c.clearForFoot(V2(x,R.platform-0.9),0.43) else {
                            throw GameError.message("Platform furniture directly in front of door")
                        }
                    }
                }
            }
        }
        for z:Float in [13955.79,13957.51,13959.4] {
            var previous=c.contactY(V2(4789,z))
            for i in 1...115 {
                let p=V2(4789-Float(i)*0.08,z)
                let now=c.contactY(p)
                maximum=max(maximum,abs(now-previous));previous=now
                if i>98 {worstStep=max(worstStep,abs(now-R.deck))}
                guard c.clearForFoot(p,0.32) else {
                    throw GameError.message("Ramp blocked "+String(describing:p))
                }
            }
        }
        let portal=TileBuilder(c,Tile(V2(R.mouth,R.track)),0)
        portal.steelEnd()
        let courses=Set(portal.mesh.v.filter{$0.mat==Paint.redBrick.rawValue}.map{$0.normal.w})
        guard !courses.contains(32000),courses.count>12 else {
            throw GameError.message("Tunnel lost its vertical brick coordinates")
        }
        var previous=BranchTrain(nil)
        for i in 0...5000 {
            let train=BranchTrain(Float(i)/60)
            if train.opening>0 && train.offset>0 {throw GameError.message("Moving with doors open")}
            if abs(train.offset-previous.offset)>0.266 {throw GameError.message("Train jumped on a live tick")}
            previous=train
        }
        print("Rail •",contacts,"treads •",poses,"door poses •",probes,"entrance probes • platform gap",worstGap,"m • approach step",maximum,"m")
        guard worstGap>0.024,maximum<0.198,worstStep<0.016 else {throw GameError.message("Train approach and ramp heights")}
    }
}

extension Assemblies {
    static func staffTest(_ lib:ArtLibrary)throws {
        let staff=try require(lib["brassstaff",0],"Brass staff")
        let hand=try require(lib["staffhand",0],"Gripping hand")
        let pts=Set(staff[joint:"body"].pieces.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]})
        let placed=StaffInsert(BusShift.handOff)
        let caseFrame=Basis(v3(SteelEnd.staffBox,SteelEnd.deck),pi/2)
        let brass=pts.map{caseFrame.localPoint(placed.key.at($0))}
        var clearance:Float=1,passes=0,closest:Float=1,seamError:Float=0
        let palm=StaffGrip.wrist,seam=CourierSleeve.seam(1)
        // Verify the actual aperture at both levels, not just its bounding box.
        for i in 0...1 {
            let box=try require(lib["linekey",i],"Single line instrument")
            let triangles=box[joint:"body"].pieces.flatMap{$0.faces}.map{Canopies.Triangle($0.a,$0.b,$0.c)}
            for v in brass {
                let p=V3(v.x,v.y,0.226)
                let q=V3(v.x,v.y,0.16)
                clearance=min(clearance,0.15-abs(v.x),0.015-abs(v.y-1.02),v.z-0.157)
                guard !triangles.contains(where:{$0.intersects(p,q)}),
                      triangles.contains(where:{$0.intersects(q,q-V3(0,0,0.006))}) else {
                    throw GameError.message("Instrument recess is blocked or unlined")
                }
                passes+=1
            }
        }
        let tips=hand.parts.map {($0,Set($0.pieces.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}))}
        var opened=[Float](),closed=[Float]()
        for i in 0...113 {
            let t=Float(i)*0.01
            let pose=StaffInsert(t)
            seamError=max(seamError,distance(pose.sleeve.at(seam),pose.palm.at(palm)))
            for (part,points) in tips where part.name != "body" {
                let basis=StaffInsert.joint(part,pose.palm,pose.open)
                var near:Float=1
                for p in points {
                    let world=basis.at(p)
                    closest=min(closest,caseFrame.localPoint(world).z-0.19)
                    let a=pose.key.localPoint(world)
                    if abs(a.x)<0.047 {near=min(near,length(V2(a.y,a.z)))}
                }
                if i==42 {closed.append(near)}
                if i==74 {opened.append(near)}
            }
            let carry=StaffGrip(V3(0.228,1.39,0),sin(t*15),cos(t*7),sat(t),ease(0.51,0.92,t))
            seamError=max(seamError,distance(carry.lower.at(seam),carry.hand.at(palm)))
        }
        print("Staff •",passes,"rays into both recesses • slot margin",clearance,"m • fingers clear by",closest,"m • seam error",seamError,"m • grip radii",closed,"→",opened)
        guard passes>700,clearance>0.0017,closest>0.006,seamError<0.002,closed.count==2,opened.count==2,
              closed.allSatisfy({$0>0.007 && $0<0.0135}),opened.allSatisfy({$0>0.02}) else {
            throw GameError.message("Staff, wrist and fingers do not fit")
        }
    }
}

extension Assemblies {
    // Probe the area reserved for each sign against the exported brick,
    // trim and doors. A clear centre alone misses both end piers.
    static func worksTest(_ c:Catalog)throws {
        let lib=try ArtLibrary.bundled.get()
        var book=[WorksHouse:Int](),tested=0,probes=0
        for lot in c.tiles.values.flatMap({$0}) {
            if let body=lot.localWorks {
                book[body,default:0]+=1
                guard lot.worksTitle != nil,SteelValley.nearby(lot.p) else {
                    throw GameError.message("Missing industrial address")
                }
            }
        }
        for house in WorksHouse.allCases {
            var previous=Int.max
            for level in 0...2 {
                let item=try require(lib[house.rawValue,level],"South Yorkshire "+house.rawValue)
                var faces=item[joint:"body"].pieces.flatMap{$0.faces}.map{Canopies.Triangle($0.a,$0.b,$0.c)}
                if house == .forge && level<2 {
                    let frame=try require(lib["forgeframes",level],"Missing forge ironwork")
                    faces+=frame[joint:"body"].pieces.flatMap{$0.faces}.map{Canopies.Triangle($0.a,$0.b,$0.c)}
                }
                let vertices=faces.flatMap{$0.vertices}
                let lo=vertices.reduce(V3(repeating:.infinity)){simd_min($0,$1)}
                let hi=vertices.reduce(V3(repeating:-Float.infinity)){simd_max($0,$1)}
                let good=hi.y>=9 && hi.y<19 && lo.y < -1.19 && hi.z<=7.351 && lo.z >= -7.281
                let limit:Float=house == .forge ? 10.161:10.121
                if !good || hi.x>limit || lo.x < -limit || item.triangles>=previous {
                    throw GameError.message("Works bounds or level order "+house.rawValue+" "+String(level)+" "+String(describing:lo)+" "+String(describing:hi))
                }
                previous=item.triangles;tested+=1
                if level==2 {continue}
                let front=faces.filter{max($0.a.z,$0.b.z,$0.c.z)>7.023}
                for x in -14...14 {for y in -2...2 {
                    let a=V3(Float(x)*0.1,2.78+Float(y)*0.11,7.39)
                    let b=V3(a.x,a.y,7.037)
                    let f=V3(a.x,a.y,7.024)
                    if front.contains(where:{$0.intersects(a,b)}) || !front.contains(where:{$0.intersects(b,f)}) {
                        throw GameError.message("Obstructed or missing plaque on "+house.rawValue+" "+String(level)+" "+String(describing:b))
                    }
                    probes+=1
                }}
            }
        }
        let plots=c.millCourts.flatMap{key,sites in sites.filter{Tile($0.lot.p)==key}}
        var verge:Float=99,coverage:Float=0,observations=0
        for (i,a) in plots.enumerated() {
            for b in plots.dropFirst(i+1) where distance_squared(a.shape.p,b.shape.p)<sq(68) {
                if a.shape.penetration(b.shape) > -0.18 {throw GameError.message("Overlapping industrial yards")}
            }
            let ext=a.shape.half
            coverage+=4*ext.x*ext.y-a.lot.size.x*a.lot.size.z
            for side:Float in [-1,1] {for k in 0...40 {
                let u=Float(k)/20-1
                let p=a.shape.p+a.shape.r*(side*ext.x)+a.f*(u*ext.y)
                let q=a.shape.p+a.shape.r*(u*ext.x)+a.f*(side*ext.y)
                for v in [p,q] {
                    let gap=c.world.edgeDistance(v)
                    guard gap>2.61 && c.paved(lerp(v,a.shape.p,0.002)) else {
                        throw GameError.message("Disconnected or intrusive yard at "+String(a.lot.seed)+" "+String(gap))
                    }
                    observations+=1;verge=min(verge,gap)
                }
            }}
        }
        for house in WorksHouse.allCases {print(house.rawValue,book[house] ?? 0)}
        print("Valley •",tested,"levels •",probes,"plaque probes •",plots.count,"yards •",Int(coverage),"square metres •",observations,"perimeter probes • margin",verge)
        guard book.count==4,plots.count>135,coverage>25000 else {throw GameError.message("Missing works courts")}
        try checkMillStock(c,lib)
    }
}

extension Assemblies {
    static func checkMillStock(_ c:Catalog,_ lib:ArtLibrary)throws {
        var count=[String:Int](),total=0,least=Float.infinity,rays=0
        for (tile,items) in c.millStock {for item in items {
            let body=item.body
            let walls=(c.walls[Tile(body.p,32)] ?? [])
            let other=walls.filter{$0.type != 11 || $0.shape.p != body.p}
            let gap=other.map{$0.shape.penetration(body)}.max() ?? -100
            guard Tile(body.p)==tile,gap < -0.532,walls.count==other.count+1,
                  c.world.edgeDistance(body.p)>5.7,!c.clearForFoot(body.p,0.36),
                  c.vehicles.allSatisfy({$0.box.penetration(body) < -1.79}) else {
                throw GameError.message("No access or overlapping yard load "+item.name+" "+String(describing:body.p))
            }
            guard let court=c.millCourts[tile]?.first(where:{$0.shape.distanceTo(body.p)<0}) else {
                throw GameError.message("No hardstand below "+item.name)
            }
            for x:Float in [-1,0,1] {for z:Float in [-1,0,1] {
                let q=body.p+body.r*(x*body.half.x)-right(body.r)*(z*body.half.y)
                let d=item.base.y-c.groundMesh(q)
                guard d>=0.028,d<0.248,court.shape.distanceTo(q) < -0.112,
                      c.paved(q),!c.steel.blocksFootway(q) else {throw GameError.message("Unseated load "+item.name)}
                total+=1
            }}
            least=min(least,-gap)
            count[item.name,default:0]+=1
        }}
        for type in MillLoad.allCases {
            let size=type.size
            guard let n=count[type.rawValue],n>24 else {throw GameError.message("No stock of "+type.rawValue)}
            print(type.rawValue,n)
            for level in 0...1 {
                let model=try require(lib[type.rawValue,level],"Missing yard model")
                let faces=model[joint:"body"].pieces.flatMap{$0.faces}.map{Canopies.Triangle($0.a,$0.b,$0.c)}
                let points=faces.flatMap{$0.vertices}
                let lo=points.reduce(V3(repeating:.infinity)){simd_min($0,$1)}
                let hi=points.reduce(V3(repeating:-Float.infinity)){simd_max($0,$1)}
                let width=max(abs(lo.x),abs(hi.x))*2,depth=max(abs(lo.z),abs(hi.z))*2
                guard abs(lo.y)<0.001,hi.y<=size.y+0.001,hi.y>=size.y-0.1,width<=size.x,depth<=size.z,
                      width>size.x-0.12,depth>size.z-0.12 else {throw GameError.message("Stock exceeds plinth or floats")}
                if type == .stripcoil && level==0 {
                    for side:Float in [-1,1] {for k in 0..<36 {
                        let mid=V2(side*0.74,1.04)
                        let spoke=dir((Float(k)+0.15)*tau/36)
                        func solid(_ p:V2)->Bool {faces.contains{$0.intersects(V3(p.x,p.y,-1),V3(p.x,p.y,1))}}
                        guard !solid(mid+spoke*0.205),solid(mid+spoke*0.46) else {throw GameError.message("Closed steel coil")}
                        rays+=2
                    }}
                }
                if type == .toolstore {
                    for k in 0..<72 {
                        let p=V2(-1.25,1.95)+dir((Float(k)+0.3)*tau/72)*0.184
                        guard faces.contains(where:{$0.intersects(V3(p.x,p.y,1.08),V3(p.x,p.y,1.062))}),
                              !faces.contains(where:{$0.intersects(V3(p.x,p.y,1.12),V3(p.x,p.y,1.074))}) else {
                            throw GameError.message("Clock dial or bezel blocks the hands")
                        }
                        rays+=2
                    }
                }
            }
        }
        let mesh=Mesh(120)
        var worst:Float=0
        for k in 0..<720 {
            let h=Float(k)/60
            mesh.reset()
            mesh.dial(.identity,V3(-1.25,1.95,1.076),h,1.92)
            guard mesh.count==108 else {throw GameError.message("Clock has no hub or hands")}
            for i in 0..<mesh.count {
                let v=mesh.v[i].pos
                let a=h*(i<36 ? tau/12:tau)
                let local=V2(v.x+1.25,v.y-1.95)
                let radius=length(local)
                if i<72 && radius>0.078 {
                    let angular=distance(unit(local),V2(-sin(a),cos(a)))
                    worst=max(worst,angular)
                }
                guard radius<0.193 && v.z>1.073 && v.z<1.089 else {throw GameError.message("Hand outside clock bezel")}
            }
        }
        guard worst<0.10 else {throw GameError.message("Clock running backwards")}
        print("Stock •",total,"contact points •",least,"m minimum wall gap •",rays,"coil and clock rays • 720 minutes")
    }
}
