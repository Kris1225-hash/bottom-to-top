import Foundation
import simd

// A stand is tied to the kerb of one directed lane. A bus coming the
// other way cannot collect a crowd by opening into oncoming traffic.
struct BusStand {
    let key,title:String
    let lane:LaneRef
    let distance:Float
    let centre,forward:V2
    let edge:Float
    var across:V2 {right(forward)}
    var yaw:Float {yawOf(forward)}
    var streetYaw:Float {yawOf(across)}
    var shelter:V2 {point(-3.42,0.28)}
    var flag:V2 {point(-0.67,4.16)}
    var dock:V2 {point(1.58,0)}
    var kerb:V2 {centre-across*edge}
    func point(_ x:Float,_ z:Float)->V2 {kerb+across*x+forward*z}
    func local(_ p:V2)->V2 {let d=p-kerb;return V2(dot(d,across),dot(d,forward))}
    init(_ w:Network,_ key:String,_ title:String,_ from:String,_ to:String,_ at:Float) {
        let ref=w.links[from]!.first{w.head($0)==to}!
        let road=w.roads[ref.id]
        let sample=road.sample(at,reverse:ref.reverse)
        self.key=key;self.title=title;lane=ref;distance=at
        centre=sample.p;forward=sample.f;edge=road.style.width*0.5
    }
}
struct SteelValley {
    static let job=15,start="riverClock",bus="wrenDuty"
    // Save decoding runs without the road network. The atlas checks this
    // anchor against the physical clock mat after every map edit.
    static let clockAnchor=V2(4626.8,13555.9)
    let depot:BusStand
    let stops:[BusStand]
    var terminal:BusStand {stops[7]}
    init(_ w:Network) {
        depot=BusStand(w,"wren","River Street depot","mill2","work0",121)
        stops=[
            BusStand(w,"cast","Melt Shop","work0","don",78),
            BusStand(w,"press","Picture Palace","don","sheffieldn",118),
            BusStand(w,"forgeWest","West Street","sheffieldw","mill0",54),
            BusStand(w,"cutlers","Cutlers’ Row","mill1","mill2",128),
            BusStand(w,"banner","Crown Works","sheffielde","foundry0",92),
            BusStand(w,"wicker","Wicker Arches","foundry1","foundry2",45),
            BusStand(w,"grind","Forge Road","foundry2","furnace",172),
            BusStand(w,"steelEnd","Steel End","furnace","steel",181)
        ]
    }
    static func nearby(_ p:V2,_ padding:Float=0)->Bool {
        abs(p.y-13525)<495+padding && abs(p.x-4810)<410+padding
    }
    // Positive X points into the road. Leave the pavement and both doors
    // clear even when another vehicle draws up to the front of the bus.
    func landscape(_ p:V2,_ original:Float)->Float {
        // The four metre landscape grid can otherwise cut through the
        // office floor. Blend into the hill behind the compound.
        if SteelEnd.near(p) {return SteelEnd.ground(p,original)}
        if distance_squared(p,bay)<sq(28) {
            let q=abs(depot.local(p)-V2(-6.27,0))
            let d=max(q.x-4.55,q.y-10.6)
            let level=grade(p.y)+0.04
            return min(original,mix(level,original,ease(4.3,12.5,d)))
        }
        return original
    }
    var bay:V2 {depot.point(-4.575,0)}
    var office:V2 {depot.point(-8.66,-5.6)}
    var punch:V2 {depot.point(-6.66,-4.68)}
    func blocksFootway(_ p:V2)->Bool {
        guard Self.nearby(p,20) else {return false}
        if distance_squared(p,bay)<sq(11.45) {return true}
        for stop in stops where distance_squared(stop.kerb,p)<110 {
            let d=stop.local(p)
            if d.x < -0.1 && d.x > -5.2 && abs(d.y)<6.68 {return true}
        }
        return false
    }
    func install(_ c:Catalog) {
        _=c.park(.wren,bay,depot.yaw)
        let d=depot
        let a=d.point(-10.61,-10.54),b=d.point(-10.61,10.54)
        let e=d.point(-1.921,-10.54),f=d.point(-1.921,10.54)
        let w=c.world
        c.install(Forecourt(a:w.asphalt(a,0.094),b:w.asphalt(b,0.094),
                            c:w.asphalt(f,0.094),d:w.asphalt(e,0.094),f:d.forward,
                            width:8.689,left:21.08,rightDepth:21.08,stone:0x706f6b,
                            capLeft:true,capRight:false,capEnd:true,service:true),Tile(bay))
        c.reserve(OBB(d.point(-6.27,0),V2(9.2,21.4),d.yaw))
        for x:Float in [-14,0] {for z:Float in [-16,0,16] {c.setDetail(d.point(x,z))}}
        c.addWall(OBB(d.point(-10.39,0),V2(0.32,20.6),d.yaw),1.22,c.contactY(bay),9)
        c.addWall(OBB(office,V2(3.17,1.9),d.streetYaw),3.62,c.contactY(office),9)
        for s in stops {s.install(c)}
        SteelEnd.install(c)
        // Objective pins must not reseed the surrounding foundry lots.
        func pin(_ id:String,_ kind:SiteType,_ title:String,_ point:V2,_ yaw:Float) {
            c.lookup[id]=c.markers.count
            c.markers.append(Site(id:id,type:kind,title:title,p:point,yaw:yaw,story:Self.job))
        }
        pin(Self.start,.job,"Clocking off",punch,d.streetYaw)
        pin(Self.bus,.cache,"Wren 24",bay,d.yaw)
        for (i,s) in stops.enumerated() {pin(Self.stand(i),.board,s.title,s.dock,s.yaw)}
        // The staff box already has its own body and an east-facing interaction point.
        pin(SteelEnd.dispatchID,.board,"Platform staff box",SteelEnd.release,pi/2)
    }
}

extension BusStand {
    func install(_ c:Catalog) {
        // Extend the footway behind the shelter and leave a clear path
        // down its open side. The sloping apron follows the street grade.
        let w=c.world,h=w.roads[lane.id].surfaceLift
        func corner(_ x:Float,_ z:Float)->V3 {w.asphalt(point(x,z),h+0.101)}
        let apron=Forecourt(a:corner(-4.94,-3.34),b:corner(-4.94,3.9),
                            c:corner(-2.11,3.9),d:corner(-2.11,-3.34),
                            f:forward,width:2.83,left:7.24,rightDepth:7.24,
                            stone:0x9d9991,capLeft:true,capRight:false,capEnd:true)
        c.install(apron,Tile(kerb))
        c.reserve(OBB(point(-2.57,0),V2(5.22,13.36),yaw))
        func wall(_ x:Float,_ z:Float,_ width:Float,_ depth:Float,_ h:Float) {
            let p=shelter-forward*x+across*z
            c.addWall(OBB(p,V2(width,depth),streetYaw),h,c.contactY(p),9)
        }
        wall(0,-0.76,3.43,0.085,2.68)
        wall(0,-0.508,1.82,0.427,0.51)
        for x:Float in [-1.68,1.68] {
            wall(x,-0.348,0.092,0.865,1.28)
            wall(x,0.7,0.133,0.133,2.65)
        }
        c.addWall(OBB(flag,V2(0.16,0.16),streetYaw),3.15,c.contactY(flag),9)
    }
}

enum WrenCab {
    static let threshold=V3(-1.154,0.329,2.597)
    // Leave the aisle free between the driver's partition and the bell pole.
    static let reader=V3(-0.071,0.329,2.76)
    static let shelf=V3(-0.874,0.92,1.341)
    static let back=V3(0,0.780,-3.318)
    static let floor:Float=0.329
    // Front row toes stop behind the front wheel boxes. The rearmost
    // seat backs finish ahead of the raised deck at Z -1.55.
    static let chairs:[V3]=[Float(0.172),-0.558,-1.288].flatMap {z in
        [V3(-0.788,floor,z),V3(0.788,floor,z)]
    }
    static let passengers:[V3]=chairs+[-0.789,-0.263,0.263,0.789].map{back+V3($0,0,0)}
}

extension SteelValley {
    static func stand(_ index:Int)->String {"steelStop"+String(index)}
    static func order(_ east:Bool)->[Int] {east ? [0,1,4,5,6,7]:[0,1,2,3,7]}
}

// The road surface remains untouched. Extend each yard out from the
// foundation in four directions, reserving space for the next yard and
// keeping the cut paving out of the carriageway and off the railway.
struct MillCourt {
    let lot:Lot
    let edges:V4 // left / right / back / front, in lot coordinates
    let shape:OBB
    let tint:Int
    var f:V2 {-right(shape.r)}
    var start:V2 {shape.p-f*shape.half.y}
    var end:V2 {shape.p+f*shape.half.y}
    static func drawLots(_ c:Catalog)->[Self] {
        let area=c.tiles.values.flatMap{$0}.filter{SteelValley.nearby($0.p,72) && $0.kind.hasFoundation}
        let lots=area.filter{$0.localWorks != nil}.sorted{$0.seed<$1.seed}
        // All size tests use the original lot footprint. Explicit sorting
        // separates the priority of nearby neighbours from dictionary order.
        var plots=area.map{($0.seed,$0.body)}
        var result=[Self]()
        for lot in lots {
            let p=lot.p,f=dir(lot.yaw),r=right(f)
            let near=plots.filter{$0.0 != lot.seed && distance_squared($0.1.p,p)<sq(68)}.map{$0.1}
            let limits=V4(5.2,5.2,Float(6+lot.seed%4),3.89)
            var edges=V4.zero
            func box(_ e:V4)->OBB {
                let x=(e.y-e.x)*0.5,z=(e.w-e.z)*0.5
                let q=p+r*x+f*z
                return OBB(q,V2(lot.size.x+e.x+e.y,lot.size.z+e.z+e.w),lot.yaw)
            }
            for axis in [2,0,1,3] {
                let outward=[-r,r,-f,f][axis]
                let along=right(outward)
                // Estimate a clearance for a proposed edge.
                // The end points and intermediate probes bound the gap to
                // any curved lane even when it enters the parcel diagonally.
                var next=edges;next[axis]=limits[axis]
                let broad=box(next)
                let span=axis<2 ? broad.half.y:broad.half.x
                let mid=broad.p+outward*(axis<2 ? broad.half.x:broad.half.y)
                var clearance=limits[axis]
                let samples=max(4,Int(ceil(span*1.4)))
                for i in 0...samples {
                    let q=mid+along*mix(-span,span,Float(i)/Float(samples))
                    let space=c.world.edgeDistance(q)
                    if space<3.46 {clearance=min(clearance,max(0,limits[axis]+space-3.46))}
                }
                var length=clearance
                while length>0.49 {
                    next[axis]=length
                    let b=box(next)
                    let blocked=near.contains{$0.penetration(b) > -0.2}
                    // A bend can approach from the side, so shortening by
                    // the initial deficit alone cannot guarantee clearance.
                    var legal = !blocked && !SteelEnd.near(b.p,max(b.half.x,b.half.y))
                    if legal && length<limits[axis] {
                        let edge=mid-outward*(limits[axis]-length)
                        for i in 0...samples {
                            let q=edge+along*mix(-span,span,Float(i)/Float(samples))
                            if c.world.edgeDistance(q)<3.34 {legal=false;break}
                        }
                    }
                    if legal {
                        edges=next;break
                    }
                    length-=0.58
                }
            }
            guard edges.max()>0.5 else {continue}
            let body=box(edges)
            let colors=[0x787269,0x8c8373,0x6a6257,0x746f65,0x655e57]
            result.append(Self(lot:lot,edges:edges,shape:body,tint:colors[lot.seed%colors.count]))
            if let i=plots.firstIndex(where:{$0.0==lot.seed}) {plots[i].1=body}
        }
        return result
    }
}

extension Catalog {
    func layCourts() {
        for yard in MillCourt.drawLots(self) {
            stock(yard)
            let radius=length(yard.shape.half)+1
            let lo=Tile(yard.shape.p-radius),hi=Tile(yard.shape.p+radius)
            for z in lo.z...hi.z {for x in lo.x...hi.x {
                millCourts[Tile(x,z),default:[]].append(yard)
            }}
        }
    }
}

enum MillLoad:String,CaseIterable {
    case stripcoil,barrack,toolstore
    var size:V3 {
        switch self {
        case .stripcoil:return V3(3.00,1.75,1.65)
        case .barrack:return V3(3.62,1.95,1.46)
        case .toolstore:return V3(4.12,3.55,2.26)
        }
    }
    static let enamel=[0x1f585b,0x9f402c,0x3a4c60,0xc18935,0x316952,0x266e7c]
}

extension Catalog {
    // All placement decisions precede tiling. A plot straddling a streamed
    // boundary still has a single stock list and one set of solid shapes.
    private func stock(_ yard:MillCourt) {
        let lot=yard.lot,seed=lot.seed
        let f=dir(lot.yaw),r=right(f)
        let width=lot.size.x/2,depth=lot.size.z/2
        let palette=MillLoad.enamel
        let dye=palette[(seed/3)%palette.count]
        func place(_ load:MillLoad,_ x:Float,_ z:Float,_ angle:Float)->Bool {
            let size=load.size
            let p=lot.p+r*x+f*z,yaw=lot.yaw+angle
            let b=OBB(p,V2(size.x,size.z),yaw)
            guard world.edgeDistance(p)>5.8,!steel.blocksFootway(p),
                  (walls[Tile(p,32)] ?? []).allSatisfy({$0.shape.penetration(b) < -0.54}),
                  !conflictsWithReservation(b,0.2),
                  vehicles.allSatisfy({distance_squared($0.p,p)>100 || $0.box.penetration(b) < -1.8}) else {return false}
            var hi = -Float.infinity,lo=Float.infinity
            for a:Float in [-1,0,1] {for d:Float in [-1,0,1] {
                let corner=p+b.r*(a*b.half.x)-right(b.r)*(d*b.half.y)
                guard yard.shape.distanceTo(corner) < -0.12,!steel.blocksFootway(corner),
                      !SteelEnd.near(corner,2),world.edgeDistance(corner)>3.51 else {return false}
                let h=groundMesh(corner)
                lo=min(lo,h);hi=max(hi,h)
            }}
            if hi-lo>0.213 {return false}
            let item=YardItem(name:load.rawValue,base:v3(p,hi+0.031),yaw:yaw,size:size,paint:dye,title:"")
            millStock[Tile(p),default:[]].append(item)
            addWall(item.body,size.y,item.base.y,11)
            reserve(item.body)
            return true
        }
        // Keep a clear square just inside each painted loading bay.
        // Tool stores without road frontage open into the back court.
        let type:MillLoad=lot.localWorks == .rolling || seed%5==1 ? .stripcoil:.barrack
        let first:MillLoad=seed%6==0 ? .toolstore:type
        var side=false
        for axis in seed%2==0 ? [1,0]:[0,1] {
            let gap=yard.edges[axis],sign:Float=axis==0 ? -1:1
            guard gap>first.size.z+1.18 else {continue}
            let front=gap>=first.size.x+0.83
            let angle:Float=front ? 0:sign*pi*0.5
            let span=(front ? first.size.z:first.size.x)*0.5
            let x=sign*(width+gap*0.5+0.14)
            let z=depth-span-2.55-Float(seed%4)*0.47
            if place(first,x,z,angle) {
                side=true
                if seed%5==3 && depth*2>13.6 {
                    let other:MillLoad=type == .stripcoil ? .barrack:.stripcoil
                    _=place(other,x,-depth+2.65,sign*pi*0.5)
                }
                break
            }
        }
        if yard.edges.z>3.92 && (!side || seed%4==1) {
            let rear:MillLoad=first != .toolstore && seed%3==0 ? .toolstore:type
            let x=Float(seed%5-2)*(width*0.28)
            let z = -depth-yard.edges.z*0.5
            _=place(rear,x,z,pi)
        }
    }
}
