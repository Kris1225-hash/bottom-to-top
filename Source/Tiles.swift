import Foundation
import simd

struct TerrainPoint {
    var p:V3
    var color:V3
}
final class TileBuilder {
    let atlas:Catalog
    let w:Network
    let tile:Tile
    let lod:Int
    let mesh:Mesh
    var separatesMiltonPoles=false
    var rng:RNG
    var detail:Bool {lod==0}
    var medium:Bool {lod<2}
    init(_ c:Catalog,_ key:Tile,_ level:Int){
        atlas=c;w=c.world;tile=key;lod=level
        mesh=Mesh(level==0 ? 36000:level==1 ? 15000:3400)
        mesh.lod=level
        rng=RNG(key.seed)
    }
    func build()->Mesh {
        landscape()
        if medium {pavement();stripes();links();lizardYards();shopPaving(atlas.aprons[tile]);bayLines()}
        shopPaving(atlas.cornishFootways[tile],seated:true)
        shillingPlots()
        fishQuay()
        saleRoom()
        harbourParadeScenery()
        miltonStreetScenery()
        mkSetBacks()
        newsStands()
        if let sign=atlas.wickPost,sign.tile==tile {mesh.wickPost(sign,detail:lod)}
        halfBoardScenery()
        biscuitStonework()
        mooringGardenScenery()
        ragMarketScenery()
        miltonParkingDirections()
        if Canting.near(tile.mid,Tile.side/2+18) {cantingQuay()}
        if tile==Tile(MultiStorey.centre) {mesh.meridian(lod)}
        if tile==LongStay.tile {mesh.marinaBasin(lod)}
        mesh.cairnSheetPads(atlas,tile,lod)
        if tile==Tile(ComfortZone.centre) {mesh.comfortZone(lod)}
        if tile==Tile(CodShop.site) {mesh.codShop(lod)}
        if tile==Tile(PennyBank.centre) {mesh.pennyBank(lod)}
        if tile==Tile(Platers.centre) {mesh.platersHall()}
        if medium && tile==Tile(Platers.parked) {ticketsBay()}
        if TramWorks.near(tile.mid,Tile.side/2+67) {tramDepot()}
        if tile==Tile(atlas.keeper.post) {northEnd(atlas.keeper)}
        if medium,let bays=atlas.recoveryLots[tile] {for bay in bays {compound(bay)}}
        if let lots=atlas.tiles[tile] {
            for lot in lots {
                let streetTree=lot.kind == .oak || lot.kind == .tree
                if streetTree {
                    let pitch=Float(4 << atlas.terrainLOD(tile,lod))
                    if let planting=StreetTree(lot,atlas,atlas.groundMesh(lot.p,pitch)) {
                        planting.draw(mesh)
                        continue
                    }
                }
                if !medium && !lot.keepsSkyline && lot.size.y<11 && lot.sign != "FORGE 06" && !lot.nursery && lot.kind != .chapel && lot.kind != .garage && lot.kind != .station {continue}
                var placed=lot
                seatLandmark(&placed)
                if lot.kind == .phone {placed.height=atlas.contactY(lot.p)}
                if streetTree || lot.kind == .pine {
                    placed.height=atlas.groundMesh(lot.p,Float(4 << atlas.terrainLOD(tile,lod)))
                }
                mesh.decorate(placed)
                if medium && placed.onArcade {mesh.arcade(placed)}
            }
        }
        if SteelEnd.near(tile.mid,Tile.side) {steelEnd()}
        if medium && SteelValley.nearby(tile.mid,Tile.side) {busStands()}
        if let props=atlas.redwayProps[tile] {redwayGarden(props)}
        if tile==Coinage.tile {mesh.coinageHall()}
        if medium,let stands=atlas.stands[tile] {
            for item in stands {mesh.streetAsset(item)}
        }
        if medium,let pots=atlas.planters[tile] {
            for pot in pots {mesh.plantTub(pot)}
        }
        if medium,let homes=atlas.household[tile] {
            let pitch=Float(4 << atlas.terrainLOD(tile,lod))
            for item in homes {
                mesh.householdItem(item,pitch==4 ? item.height:atlas.groundMesh(item.p,pitch))
            }
        }
        if medium,let yard=atlas.yards[tile] {loadingBay(yard)}
        if medium,let stock=atlas.millStock[tile] {loadingBay(stock)}
        furniture()
        firth()
        ferryRoad()
        outcrops()
        if tile.mid.y<2510 {berths()}
        if Scilly.owns(tile.mid) {airfield();islandSales()}
        if medium {countryside();vegetation()}
        return mesh
    }
    func landscape(){
        let steps=32 >> atlas.terrainLOD(tile,lod)
        let pitch=Tile.side/Float(steps)
        let lo=tile.lo
        var nodes=[TerrainPoint]()
        nodes.reserveCapacity((steps+1)*(steps+1))
        var wet=false
        for j in 0...steps {for i in 0...steps {
            let pos=lo+V2(Float(i),Float(j))*pitch
            let e=w.edgeDistance(pos),h=atlas.ground(pos,e)
            let color=w.terrainTint(pos,h,e)
            nodes.append(TerrainPoint(p:v3(pos,h),color:color))
            if h<1.2 {wet=true}
        }}
        if detail && HighlandWoods.region(tile.mid) {
            duff(&nodes,steps)
        }
        let n=steps+1,works=Canting.here(tile.mid,Tile.side)
        let cut=LongStayTerrain.crosses(tile)
        let fishCut=FishQuayCut(tile)
        for j in 0..<steps {for i in 0..<steps {
            let k=j*n+i
            let a=nodes[k],b=nodes[k+n],c=nodes[k+n+1],d=nodes[k+1]
            if cut && LongStayTerrain.replace(a,b,c,d,in:mesh) {continue}
            if fishCut.terrain(a,b,c,d,mesh) {continue}
            // The stone portal spans these three steep quads. The roof,
            // sides and tunnel lining replace the hillside all the way
            // to the next row of four metre terrain vertices.
            if pitch==4 && a.p.x==SteelEnd.mouth-4 && a.p.z>=13960 && a.p.z<13972 {continue}
            if works && Canting.yardFloor(xz((a.p+c.p)*0.5)) {
                let weathering:Float=0.86+noise(xz(a.p)*0.074)*0.21
                let tint=rgb(0x887f72)*weathering
                mesh.facet(a.p,b.p,c.p,tint,tint,tint,.millFloor)
                mesh.facet(a.p,c.p,d.p,tint,tint,tint,.millFloor)
                continue
            }
            mesh.facet(a.p,b.p,c.p,a.color,b.color,c.color,.field)
            mesh.facet(a.p,c.p,d.p,a.color,c.color,d.color,.field)
        }}
        func skirt(_ a:Int,_ b:Int) {
            let p=nodes[a],q=nodes[b]
            if cut && LongStayTerrain.replaceSkirt(p,q,in:mesh) {return}
            if fishCut.skirt(p,q,mesh) {return}
            mesh.quad(p.p,q.p,q.p-up*9,p.p-up*9,(p.color+q.color)*0.46,.field,normal:up)
        }
        for j in 0..<steps {
            skirt(j,j+1);skirt(n*steps+j,n*steps+j+1)
            skirt(j*n,j*n+n);skirt(j*n+steps,(j+1)*n+steps)
        }
        if medium {kitchenPaths(nodes,steps);redway(nodes,steps);millSurfaces(nodes,steps);stairPaving(nodes,steps)}
        if HighlandWoods.region(tile.mid) {pinewood(nodes,steps)}
        if wet {tidalSurface(nodes,steps,0)}
        if HillLoch.contains(tile.mid,Tile.side/2) {tidalSurface(nodes,steps,HillLoch.level)}
    }
    func shopPaving(_ slabs:[Forecourt]?,seated:Bool=false) {
        guard let slabs else {return}
        let step=up*0.68
        let pitch=Float(4 << atlas.terrainLOD(tile,lod))
        func seat(_ p:V3)->V3 {
            guard seated && pitch>4 else {return p}
            return v3(xz(p),max(p.y,atlas.groundMesh(xz(p),pitch)+0.049))
        }
        for s in slabs {
            let stone=rgb(s.stone)
            let a=seat(s.a),b=seat(s.b),c=seat(s.c),d=seat(s.d)
            mesh.quad(a,b,c,d,stone,s.service ? .gravel:.paving)
            if s.service && detail {
                let lift=up*0.014
                let offset=v3(right(s.f))
                let col=rgb(0xf5bb48)
                for edge in [true,false] where edge ? s.capLeft:s.capRight {
                    let a=(edge ? s.a:s.d)+lift,b=(edge ? s.b:s.c)+lift
                    let v=offset*(edge ? 1:-1)
                    mesh.quad(a+v*0.24,b+v*0.24,b+v*0.39,a+v*0.39,col,.mark,normal:up)
                }
                if s.capEnd {mesh.quad(s.b+lift,s.c+lift,s.c+lift-v3(s.f*0.20),s.b+lift-v3(s.f*0.20),col,.mark,normal:up)}
            }
            if s.capLeft {mesh.quad(a,a-step,b-step,b,stone*0.82,.stone)}
            if s.capRight {mesh.quad(c,c-step,d-step,d,stone*0.82,.stone)}
            if s.capEnd {
                mesh.quad(b,b-step,c-step,c,stone*0.72,.stone)
            }
        }
    }
    func pavement() {
        guard let list=w.drawing[tile] else {return}
        let white=rgb(0xeee8ce),line=rgb(0xffcf54)
        let curb=rgb(0xaaa895),foot=rgb(0x97928b)
        let roadCol=rgb(0x45484c)
        for seg in list {
            let road=w.roads[seg.id],i=seg.index
            let a=road.points[i],b=road.points[i+1],style=road.style
            let mid=(a.p+b.p)*0.5
            let r0=right(a.f),r1=right(b.f)
            let half=style.width*0.5
            let section=w.surface(road,i)
            let bridge=section.bridge,urban=section.urban,h=section.lift
            let segment=b.s-a.s
            let intersection=section.intersection
            let crossing=atlas.zebras[road.id].map{abs($0.s-(a.s+b.s)*0.5)<Zebra.zone+1} ?? false
            func strip(_ left:Float,_ right:Float,_ lift:Float,_ tint:V3,_ mat:Paint,_ lower:Float=0,_ upper:Float=1) {
                let start=lerp(a.p,b.p,lower),end=lerp(a.p,b.p,upper)
                let s=lerp(r0,r1,lower),e=lerp(r0,r1,upper)
                let y=lift+h
                let p=w.asphalt(start+s*left,y),q=w.asphalt(end+e*left,y)
                let u=w.asphalt(end+e*right,y),v=w.asphalt(start+s*right,y)
                mesh.quad(p,q,u,v,tint,mat,normal:unit(V3(0,1,-gradeSlope(mid.y))))
            }
            if !bridge && !road.ring && !urban {
                strip(-half-0.54,half+0.54,-0.042,style == .trail ? rgb(0xa58c62):rgb(0x726e60),.gravel)
            }
            strip(-half,half,0,style == .trail ? rgb(0x9d885e):roadCol,style == .trail ? .gravel:.road)
            if style == .trail {
                for s:Float in [-1,1] {strip(s*0.85-0.24,s*0.85+0.24,0.02,rgb(0xb29870),.gravel)}
                continue
            }
            for side:Float in [-1,1] {
                let edge=half*side
                let access=atlas.motorwayEntries[seg.id]
                let village=side<0 && distance_squared(mid,FirthBank.mouth)<sq(7.3)
                let opening = village || (!bridge && (access?.opens(a.s,b.s,side) ?? false))
                if !intersection && !crossing {
                    if opening {
                        strip(edge-side*0.33,edge-side*0.16,0.018,white,.mark,0,0.28)
                        strip(edge-side*0.33,edge-side*0.16,0.018,white,.mark,0.5,0.78)
                    } else if !road.ring || side<0 {
                        strip(edge-side*0.36,edge-side*0.22,0.018,urban ? line:white,.mark)
                        if urban && detail {strip(edge-side*0.59,edge-side*0.49,0.02,line,.mark)}
                    }
                    if style.dual {
                        if i%3==0 {strip(edge*0.49-0.07,edge*0.49+0.07,0.018,white,.mark,0.14,0.87)}
                        strip(side*0.56,side*0.69,0.018,white,.mark)
                    }
                }
                if section.walk && !village {
                    let outer=edge+side*2.62
                    if !fishMouthWalk(road,a,b,side,h,foot,curb) &&
                        !MiltonDrivewayArt.walk(mesh,network:w,road:road,a:a,b:b,side:side,
                                                lift:h,foot:foot,kerb:curb) &&
                        !miltonKerbWalk(road,a,b,side,h,foot,curb) &&
                        !harbourParadeKerb(road,a,b,side,h,foot,curb) {
                        strip(edge,outer,0.072,foot,.paving)
                        strip(edge,edge+side*0.21,0.102,curb,.stone)
                        let p=w.asphalt(a.p+r0*edge,h-0.076),q=w.asphalt(b.p+r1*edge,h-0.076)
                        mesh.quad(p,q,q+up*0.18,p+up*0.18,curb,.stone)
                        if i%4==0 && detail {
                            strip(edge+side*0.27,outer,0.084,rgb(0x6e7171),.matte,0.01,0.028)
                        }
                    }
                }
                if bridge || (detail && style == .motorway && !intersection && !urban && !opening) {
                    let offset=edge+side*0.3
                    let p=w.asphalt(a.p+r0*offset,0.83),q=w.asphalt(b.p+r1*offset,0.83)
                    mesh.segment(p,q,0.16,rgb(0x8b9593),.metal,0.26)
                    mesh.segment(p,p-up*1.14,0.14,rgb(0x656f73),.metal)
                    if let access,side==access.side && !bridge {
                        let first=access.mid-access.radius
                        let last=access.mid+access.radius
                        let terminal=(b.s<=first && first-b.s<segment) || (a.s>=last && a.s-last<segment)
                        if terminal {
                            let before=a.s<access.mid
                            let at=before ? q:p
                            let away=v3(before ? -a.f:b.f)
                            mesh.segment(at+away*1.9,at-up*0.67,0.18,rgb(0x8b9593),.metal,0.22)
                            mesh.t=Basis(at,yawOf(a.f))
                            mesh.box(V3(0,0,0),V3(0.22,0.34,0.18),rgb(0xf9c743),.mark)
                        }
                        if a.s<=first-7 && b.s>first-7 {
                            mesh.t=Basis(w.asphalt(a.p+r0*(edge+side*2.30)),yawOf(a.f)+pi)
                            mesh.box(V3(0,1.16,0),V3(0.10,2.44,0.11),rgb(0x717975),.metal)
                            mesh.box(V3(0,2.48,0),V3(3.82,0.87,0.14),rgb(0xe8e2ce),.mark)
                            mesh.box(V3(0,2.48,0.077),V3(3.71,0.74,0.035),rgb(0x165079),.sign)
                            mesh.label("←  "+access.title,V3(0,2.49,0.108),V2(3.28,0.43))
                        }
                    }
                    if bridge {
                        mesh.segment(p+up*0.56,q+up*0.56,0.087,white,.metal)
                        mesh.segment(p,p+up*0.56,0.08,white,.metal)
                    }
                }
                if !detail || intersection || road.ring {continue}
                if i%5==0 && !urban {
                    let p=w.asphalt(a.p+r0*(edge+side*0.76))
                    if !LizardYard.contains(xz(p),2.8),!atlas.driveway(xz(p)),
                       !atlas.paved(xz(p)),let marker=ArtLibrary.shared?["waypost",0] {
                        let root=Basis(v3(xz(p),atlas.contactY(xz(p))),yawOf(a.f)+(side<0 ? pi:0))
                        mesh.drawModel(marker,root,ArtPaint())
                    }
                }
                if urban && i%6==3 && !bridge {
                    if let zebra=atlas.zebras[road.id],abs(zebra.s-a.s)<5.2 {continue}
                    guard let stand=atlas.roadGuide.lamp(atlas,road,a,edge+side*1.49) else {continue}
                    let p=w.asphalt(stand.p)
                    mesh.t=Basis(p,yawOf(stand.f))
                    let pole=rgb(0x334047)
                    let y:Float=style.dual ? 8.9:6.4
                    mesh.cylinder(V3(0,y/2,0),0.092,y,pole,6,.metal,top:0.053)
                    mesh.beam(V3(0,y-0.61,0),V3(-side*1.34,y,0),0.08,pole,.metal)
                    mesh.box(V3(-side*1.45,y-0.028,0),V3(0.84,0.14,0.31),pole,.metal)
                    mesh.lamps.append(mesh.t.at(V3(-side*1.45,y-0.19,0)))
                    mesh.box(V3(-side*1.45,y-0.11,0),V3(0.73,0.05,0.26),rgb(0xffda91),.lamp)
                }
            }
            if !intersection && !road.ring && !crossing {
                if style.dual {
                    strip(-0.43,0.43,0.018,rgb(0xa9a498),.stone)
                    if style == .motorway {
                        let p=w.asphalt(a.p,0.51),q=w.asphalt(b.p,0.51)
                        mesh.segment(p,q,0.24,rgb(0x888f91),.metal,0.56)
                        if detail {mesh.segment(p,p-up*0.58,0.13,rgb(0x626f78),.metal)}
                    }
                } else if style != .lane || a.p.y<35000 {
                    let solid=abs(angle(yawOf(b.f)-yawOf(a.f)))>0.078
                    if solid || i%2==0 {strip(-0.087,0.087,0.021,white,.mark,solid ? 0:0.04,solid ? 1:0.81)}
                }
            }
            if detail && !intersection && !road.ring && !crossing && i%2==0 {
                let p=w.asphalt(a.p,0.03)
                mesh.t=Basis(p,yawOf(a.f))
                mesh.box(.zero,V3(0.13,0.035,0.12),white,.lit)
            }
            if bridge {
                let p=w.asphalt(a.p,-0.6),q=w.asphalt(b.p,-0.6)
                mesh.segment(p,q,style.width+1.2,rgb(0x686f77),.matte,1)
                if i%8==0 && (mid.y<31301 || mid.y>31491) {
                    mesh.t=Basis(p,yawOf(a.f))
                    for x:Float in [-3.4,3.4] {mesh.box(V3(x,-7,0),V3(1.8,15,2.6),rgb(0xa6a29a),.stone)}
                }
            }
            if i==0 && !road.ring {
                let p=w.asphalt(a.p,h-0.045)
                mesh.t=Basis(p,yawOf(a.f),atan(gradeSlope(p.z)))
                mesh.cylinder(.zero,half+0.18,0.08,roadCol,16,.road)
            }
            if (i==3 || i==road.points.count-5) && road.meters>55 && !road.ring {
                let junction=i==3 ? road.a:road.b
                let arms=w.links[junction] ?? []
                let ring=arms.contains{w.roads[$0.id].ring}
                let priority=w.priorityRoads[junction]
                let sideRoad = priority?.contains(road.id)==false
                if ring || sideRoad {giveWay(road,i==3,ring)}
            }
            if detail && !road.ring && !intersection && !urban && !bridge && segment>1 && !LizardYard.contains(mid,6) {
                let seed=Float((i/12+road.id*17)%7)
                let side:Float=road.id%2==0 ? 1:-1
                let sidePos=half+2.95
                let pa=w.asphalt(a.p+r0*side*sidePos,0.22)
                let pb=w.asphalt(b.p+r1*side*sidePos,0.22)
                guard atlas.vergeClear(xz(pa),xz(pb)) else {continue}
                if seed<3 && style != .motorway {
                    let stone=a.p.y>13000 || a.p.y<2930
                    boundary(xz(pa),xz(pb),stone,road.id*163+seg.index)
                } else if seed<5 {
                    mesh.segment(pa-up*0.5,pa+up*0.92,0.13,rgb(0x77583b))
                    for h:Float in [0.31,0.74] {mesh.segment(pa+up*h,pb+up*h,0.074,rgb(0x997854),.matte,0.11)}
                }
            }
        }
        mesh.t = .identity
    }
    func lizardYards() {
        guard tile.z==0 && (tile.x==0 || tile.x == -1) else {return}
        let chalk=rgb(0xe7dfc7),asphalt=rgb(0x646264)
        func area(_ x0:Float,_ x1:Float,_ z0:Float,_ z1:Float,_ lift:Float,_ color:V3,_ mat:Paint) {
            func v(_ x:Float,_ z:Float)->V3 {V3(x,grade(z)+lift,z)}
            var z=z0
            repeat {
                let next=min(z+3,z1)
                mesh.quad(v(x0,z),v(x0,next),v(x1,next),v(x1,z),color,mat)
                z=next
            } while z<z1
        }
        func marker(_ x0:Float,_ x1:Float,_ z:Float,_ length:Float=0.09) {
            area(x0,x1,z,z+length,0.102, chalk,.mark)
        }
        for pad in LizardYard.forecourts where Tile(V2(pad.x,pad.z))==tile {
            let start=pad==LizardYard.pub ? -7.25:pad.x
            area(start,pad.y,pad.z,pad.w,0.084,asphalt,.road)
            if pad==LizardYard.pub {
                area(pad.x,start,pad.z,pad.w,0.138,rgb(0xb8ad99),.paving)
                // A flush dropped kerb from the phone box to the tape case.
                area(start-0.20,start,pad.z,pad.w,0.149,rgb(0xc5bea9),.stone)
                for z in [Float(6),12.25,18.5,24.75] {
                    marker(start+0.19,-4.10,z)
                    marker(-4.21,-4.10,z+0.09,0.62)
                    marker(-4.21,-4.10,z-0.62,0.62)
                }
                if detail {
                    for z in [Float(6.5),20.5,27.9] {
                        area(start+0.07,start+0.45,z,z+0.74,0.093,rgb(0x293035),.trim)
                        for i in 0..<7 {
                            let row=z+Float(i)*0.103
                            area(start+0.085,start+0.44,row,row+0.048,0.105,rgb(0x626461),.metal)
                        }
                    }
                }
            } else if pad==LizardYard.service {
                for z in [Float(20.8),28.4,36.0] {marker(5.4,10,z)}
                marker(9.94,10.04,20.8,15.2)
                for x:Float in [5.41,8.21,11.01,13.81,16.61] {marker(x,x+0.09,49.7,5.75)}
                marker(5.4,16.69,55.45)
            } else {
                for z:Float in [45.4,52.55] {marker(-14,-9.46,z)}
            }
        }
    }
    func furniture(){
        for circle in w.circles where Tile(circle.center)==tile {
            let p=w.asphalt(circle.center)
            let r=circle.island
            mesh.t=Basis(p,0,atan(gradeSlope(p.z)))
            mesh.cylinder(V3(0,0.08,0),r,0.43,rgb(0xd1c9af),32,.stone)
            mesh.cylinder(V3(0,0.32,0),r-0.36,0.26,rgb(0x799442),32,.field)
            let mk=p.z>8000 && p.z<9200
            let root=mesh.t
            if mk {
                for i in 0..<3 {
                    let yaw=Float(i)*tau/3
                    let hue=rgb([0xe9753e,0xf3b342,0x347e87][i])
                    mesh.t=root.moved(v3(dir(yaw)*3),yaw,0.5)
                    mesh.box(V3(0,3.3,0),V3(1.02,7,1.7),hue,.metal)
                }
            } else {
                mesh.t=root
                mesh.cylinder(V3(0,1.25,0),0.42,2.5,rgb(0x715540),8)
                mesh.crown(V3(0,4,0),V3(3.8,3.3,3.8),rgb(0x4c7738),9)
            }
            if !medium {continue}
            for i in 0..<8 {
                let a=Float(i)*tau/8
                mesh.t=root.moved(v3(dir(a)*(r-2.2)),a)
                mesh.crown(V3(0,0.92,0),V3(1.23,0.9,1.19),rgb(0x719343),6)
                if i%2==0,let board=ArtLibrary.shared?["turnboard",lod] {
                    let face=mesh.t.moved(V3(0,0.42,1.32))
                    mesh.drawModel(board,face,ArtPaint())
                }
            }
        }
        if !medium {return}
        for i in atlas.roadGuide.index[tile] ?? [] {
            mesh.directionBoard(atlas.roadGuide.signs[i])
        }
        if Canting.here(tile.mid,184) {
            let pitch=Float(4 << atlas.terrainLOD(tile,lod))
            for board in atlas.clydeSigns where Tile(board.p)==tile {
                mesh.clydeFingerpost(board,atlas.groundMesh(board.p,pitch))
            }
        }
        for m in atlas.markers where Tile(m.p)==tile {
            if m.story==SaleRoom.job || m.story==Platers.job || m.story==ComfortZone.job {continue}
            if m.fixture != nil,mesh.fixture(m,atlas.contactY(m.p)) {continue}
            mesh.t=Basis(w.groundPoint(m.p),m.yaw)
            switch m.type {
            case .switchbox:
                mesh.box(V3(0,0.78,0),V3(1.02,1.53,0.53),rgb(0x25464d),.metal)
                mesh.box(V3(0,1.01,-0.28),V3(0.84,0.52,0.066),rgb(0x81edc1),.screen)
                mesh.box(V3(0,1.57,0),V3(1.18,0.12,0.69),rgb(0xffaf32))
            case .garage:
                // Approach slab and paint follow the same levels as the tyres.
                break
            case .postcard:
                mesh.box(V3(0,0.5,0),V3(0.09,0.99,0.095),rgb(0x6e523d))
                mesh.box(V3(0,1.1,0),V3(0.74,0.44,0.08),rgb(0xffce5b),.glow)
                mesh.box(V3(0,1.11,-0.046),V3(0.62,0.31,0.02),rgb(0x387684))
            case .port:
                let open=w.crossing(m.id) != nil
                let ink=open ? 0x195766:0x743f39
                let frame=w.nearest(m.p,extended:true)
                let yaw=yawOf(frame.f)
                mesh.t=Basis(w.groundPoint(m.p),yaw)
                for side:Float in [-1,1] {
                    mesh.box(V3(side*7.9,3.23,0),V3(0.23,7,0.25),rgb(0x727f81),.metal)
                    mesh.box(V3(side*4.06,0.13,0),V3(0.18,0.08,7),rgb(0xffc850),.mark)
                }
                mesh.box(V3(0,6.2,0),V3(16.1,0.34,0.37),rgb(0x586871),.metal)
                mesh.box(V3(0,6.22,0),V3(8.9,2.26,0.59),rgb(ink),.sign)
                let label=open ? "FERRY   /   "+m.title.uppercased():"FERRY   /   CLOSED"
                for back in [false,true] {mesh.label(label,V3(0,6.21,back ? -0.32:0.32),V2(8.45,1.38),0xfff7e5,ink,back:back)}
            case .job,.vault,.drop:
                if m.id=="reel" {
                    mesh.box(V3(0,0.48,0),V3(1.1,0.91,0.88),rgb(0x8e5332),.matte)
                    mesh.box(V3(0,1.02,0),V3(0.84,0.23,0.49),rgb(0x193445),.metal)
                    mesh.box(V3(0,1.12,0),V3(0.71,0.06,0.37),rgb(0xffad45),.lit)
                }
            default:break
            }
        }
        mesh.t = .identity
    }
    func vegetation(){
        let mid=tile.mid
        if inlet(mid)<(-115) {return}
        let region=w.regions[w.regionID(mid.y)]
        let city=w.town(mid) != nil
        let north=mid.y>17750 && mid.x > -3500
        let count=Int((city ? 8:42)*region.forest*(mid.x < -11000 ? 0.16:1))
        heathland(city)
        let pitch=Float(4 << atlas.terrainLOD(tile,lod))
        let patch=atlas.fields(tile)
        let dense=noise(mid*0.007)
        var t=RNG(tile.seed+555)
        mesh.t = .identity
        let scatter=HighlandWoods.region(mid) ? 0 : (dense>0.56 ? count*2:count)
        for _ in 0..<scatter {
            let pos=tile.lo+V2(t.f(),t.f())*Tile.side
            let height=t.range(5,14),style=t.f(),color=t.f()
            if w.edgeDistance(pos)<15 || Redway.onPath(pos,3) || atlas.driveway(pos) || atlas.busy(pos,4.2) || inlet(pos)<21 || LizardYard.contains(pos,3) {continue}
            if patch.covered(pos,1.95) || DeerGround.reserved(pos,4) {continue}
            let plot=Holding(Holding.survey(pos))
            // Keep tree belts and copses. Save the centre of a cut
            // meadow for the flock, instead of a uniform scatter.
            if !city && !Holding.high(pos) && (plot.grain(pos) || (dense<0.61 && (plot.crop%3 != 0 || style<0.55))) {continue}
            if FishQuay.surface(pos) != nil {continue}
            let y=atlas.groundMesh(pos,pitch)
            if y>142 || y<1.35 || (pos.y>28160 && pos.y<28700 && abs(pos.x-1160)<120) {continue}
            let needle=style<0.36 ? "spruce":"pine"
            let tree=north && style<0.85 ? needle:style>0.53 ? "oak":"elm"
            let root=Basis(v3(pos,y),style*tau)
            mesh.woodland(tree,root,height,0.87+style*0.24,color,detail ? 1:2)
        }
        if !detail {return}
        var meadow=RNG(tile.seed ^ 0x1b004d)
        for _ in 0..<(city ? 64:380) {
            let p=tile.lo+V2(rng.f(),rng.f())*Tile.side
            let e=w.edgeDistance(p)
            if e<1 || (city && e<3) || LizardYard.contains(p,0.7) || atlas.busy(p,0.35) || patch.covered(p,0.62) {continue}
            let h=atlas.ground(p,e)
            if h<0 || atlas.paved(p) || Redway.onPath(p,1.35) || (Headland.reach(p)>0.05 && inlet(p)-Headland.seam(p)<9.5) {continue}
            let size=rng.range(0.23,0.62)
            if rng.chance(north ? 0.12:0.034) {
                let tint=rng.f()
                if !atlas.busy(p,2.66+size) && e>2.6 && !DeerGround.reserved(p,1.2) {
                    let root=v3(p,atlas.groundMesh(p,pitch))
                    if !atlas.stairCovers(p,size*2.70) && !atlas.mkReturns.covers(p,size) && FishQuay.surface(p)==nil {mesh.heath("outcrop",root,tint*tau,size*1.94,tint,1)}
                }
            } else {
                // Keep the old terrain scattering sequence for the tors.
                // A second stream controls the clustered, rooted undergrowth.
                let light=rng.range(0.58,1.09)
                let bloom=rng.chance(0.17)
                let mass=noise(p*0.073)
                if mass<0.345 && !bloom {continue}
                let mid=rgb(region.grass)*V3(0.81,0.86,0.74)*light
                let blossom=lerp(rgb(north ? 0xb9668c:0xf5a925),rgb(north ? 0xffbab9:0xffeb80),meadow.f())
                let count=mass>0.76 ? 3:mass>0.61 ? 2:1
                for i in 0..<count {
                    let turn=meadow.f()*tau
                    let whereAt=i==0 ? p:p+dir(turn)*meadow.range(0.19,0.42)
                    let scale=size*(i==0 ? 1.74:meadow.range(0.94,1.54))
                    let name=(i==0 && bloom) ? "buttercup":(meadow.chance(north ? 0.67:0.35) ? "sedge":"bentgrass")
                    let root=v3(whereAt,atlas.groundMesh(whereAt,pitch))
                    if !atlas.stairCovers(whereAt,scale*0.58) && !atlas.mkReturns.covers(whereAt,scale*0.56) && FishQuay.surface(whereAt)==nil {mesh.meadow(name,root,turn,scale,mid,blossom)}
                }
            }
        }
    }
}

extension TileBuilder {
    func links() {
        let steel=rgb(0x466173),mark=rgb(0xffbd34),white=rgb(0xe4e1d6),denim=rgb(0x214353)
        mesh.t = .identity
        for link in w.linkspans {
            let stations=link.joints(link.end,3.5,true)
            for i in 0..<(stations.count-1) {
                let a=stations[i],b=stations[i+1],mid=(a+b)*0.5
                if Tile(link.center(mid)) != tile {continue}
                func strip(_ x:Float,_ z:Float,_ y:Float,_ c:V3,_ m:Paint) {
                    mesh.quad(link.point(a,x,y),link.point(a,z,y),link.point(b,z,y),link.point(b,x,y),c,m)
                }
                strip(-4.34,4.34,0,rgb(i%2==0 ? 0x516465:0x536867),.gravel)
                for s:Float in [-1,1] {
                    strip(2.07*s,2.17*s,0.018,mark,.mark)
                    strip(3.74*s,3.88*s,0.018,white,.mark)
                    let p=link.point(a,4.15*s),q=link.point(b,4.15*s)
                    mesh.segment(p-up*0.39,q-up*0.39,0.4,denim,.metal,0.82)
                    if link.railGap(s,mid) {
                        mesh.segment(p+up*0.033,q+up*0.033,0.18,mark,.mark,0.054)
                        continue
                    }
                    if b<=link.railEnd {
                        mesh.segment(p,p+up*1.09,0.124,steel,.metal)
                        mesh.segment(p+up,q+up,0.117,white,.metal)
                        if detail {mesh.segment(p+up*0.53,q+up*0.53,0.073,steel,.metal)}
                    }
                    if i%4==0 && a<link.end-23 {
                        let pole=link.point(a,s*3.86,-0.17)
                        mesh.segment(pole,V3(pole.x,-1,pole.z),0.58,steel,.metal)
                        if i%8==0 {
                            mesh.segment(p,p+up*1.34,0.22,mark,.metal)
                            mesh.segment(p+up*1.34,p+up*1.53,0.185,rgb(0xf9cb65),.glow)
                        }
                    }
                    if detail && i<4 {
                        mesh.segment(p+up*0.13,q+up*0.13,0.26,i%2==0 ? mark:denim,.metal)
                    }
                }
                if detail && i%3==0 {
                    mesh.segment(link.point(a,-4.23,-0.6),link.point(a,4.23,-0.6),0.44,steel,.metal)
                }
                if i==1 {
                    strip(-3.83,3.83,0.016,rgb(0x2b4046),.paint)
                    mesh.segment(link.point(a,-3.85,0.028),link.point(a,3.85,0.028),0.26,mark,.mark,0.03)
                    mesh.t=Basis(link.point(a,3.98,2.21),yawOf(-link.bow))
                    mesh.box(V3(0,-1.11,0),V3(0.115,2.21,0.115),steel,.metal)
                    mesh.box(.zero,V3(2.25,0.77,0.13),denim,.sign)
                    mesh.label("BOARDING",V3(0,0,0.082),V2(1.97,0.427))
                    mesh.t = .identity
                }
            }
        }
    }
}
