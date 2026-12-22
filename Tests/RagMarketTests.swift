import Foundation
import simd

extension Assemblies {
    static func ragMarket() throws {
        let c=Catalog(Network())
        let world=c.world
        var checks=0,failed=0
        func check(_ yes:Bool,_ description:String) {
            checks+=1
            if !yes {failed+=1}
            print(yes ? "PASS":"FAIL",description)
        }

        let root=URL(fileURLWithPath:"Build/RagMarketQA",isDirectory:true)
        let models:[Vehicle]=[.hatch,.van]
        check(c.ragStalls.count==5 && Set(c.ragStalls.map(\.id)).count==5,"five distinct sites")
        for market in c.ragStalls {
            let park=market.park,region=market.id,o=xz(market.origin)
            let road=world.roads[park.road]
            let hit=world.nearest(park.p)
            let reverse=dot(hit.f,park.direction)<0
            let s=reverse ? road.meters-hit.along:hit.along
            let start=road.sample(s-20,reverse:reverse,offset:-road.style.lane)
            func route(_ incoming:Bool)->[V2] {
                (0...80).map { k in
                    let d=Float(k)*0.25*(incoming ? -1:1)
                    let street=road.sample(s+d,reverse:reverse,offset:-road.style.lane)
                    let bay=park.p+park.direction*d
                    return lerp(bay,street.p,ease(0,18,abs(d)))
                }
            }
            let incoming=Array(route(true).reversed()),outgoing=route(false)
            var minimum=Float.infinity,cornerEdge=Float.infinity,firstWall:String?
            var country:Float=0
            func gap(_ car:OBB)->Float {
                let nearby=c.walls[Tile(car.p,32)] ?? []
                let w=nearby.min(by:{
                    -$0.shape.penetration(car) < -$1.shape.penetration(car)
                })
                let distance=w.map{-$0.shape.penetration(car)} ?? 100
                if distance<0 && firstWall==nil {
                    firstWall="\(String(describing:w?.type)) \(String(describing:w?.shape.p)) via \(car.p)"
                }
                return min(distance,c.initialFleet.reduce(Float(100)){ gap,other in
                    abs(other.p-car.p).max()>12 ? gap:min(gap,-other.box.penetration(car))
                })
            }
            for path in [incoming,outgoing] {
                for i in path.indices {
                    let f=unit(path[min(i+1,path.count-1)]-path[max(i-1,0)])
                    let box=OBB(path[i],V2(Vehicle.van.width,Vehicle.van.length),yawOf(f))
                    minimum=min(minimum,gap(box))
                    for along:Float in [-1.75,0,1.75] {
                        let point=box.p+f*along
                        country=max(country,length(c.countryCollision(point,1.01)))
                    }
                }
            }
            for x:Float in [-1.04,1.04] {for z:Float in [-2.675,2.675] {
                cornerEdge=min(cornerEdge,world.edgeDistance(park.p+right(park.direction)*x+park.direction*z))
            }}
            check(hit.id==park.road && minimum>0.10 && country<0.006 && cornerEdge>2.62,
                  "\(region) \(road.code) both van trajectories have room • margin \(minimum) m • parked edge \(cornerEdge) m • brush push \(country) m • \(firstWall ?? "-")")
            let closest=c.markers.map{distance($0.p,o)-$0.radius}.min() ?? 0
            let paper=c.paperPlaces.map{distance($0.p,o)}.min() ?? 0
            check(closest>7 && paper>10 && !isBridge(o),
                  "\(region) separated from markers by \(closest) m and papers by \(paper) m")

            let platform=market.paving[0]
            var turf=Float.infinity,changingHeight:Float=0
            for i in 0...14 {for j in 0...20 {
                let u=Float(i)/14,v=Float(j)/20
                let p=xz(lerp(lerp(platform.a,platform.d,u),lerp(platform.b,platform.c,u),v))
                turf=min(turf,market.spotY-c.groundMesh(p))
                changingHeight=max(changingHeight,abs(c.contactY(p)-market.spotY))
            }}
            check(turf>=0.020 && changingHeight<0.005,"\(region) level floor, min turf gap \(turf) m")
            let spot=market.spot
            var clear=true
            for height:Float in [0.88,1.49,1.93] {
                for i in 0..<72 {
                    let eye=spot+dir(Float(i)*tau/72)*1.85
                    clear = clear && c.clearSight(eye,spot,market.spotY+height,market.spotY+1.24,aerial:true)
                }
            }
            check(clear,"\(region) full fitting orbit, three elevations")
            let reveal=(0...20).map {i in
                let eye=road.sample(s+Float(i-10)*1.8,reverse:reverse,offset:-road.style.lane).p
                return c.clearSight(eye,o,world.contactY(eye)+1.34,market.spotY+2.33,aerial:true)
            }.filter{$0}.count
            check(reveal>=14,"\(region) visible from \(reveal)/21 near-side lane samples")

            for model in models {
                let g=Game(c,SaveBank(root.appendingPathComponent(region+"-\(model)")))
                g.automatic=false
                g.event={ text in
                    if text.contains("conflict") || text.contains("contact") {print("event",region,model,text)}
                }
                let car=Parked(id:91241,p:start.p,yaw:yawOf(start.f),model:model,color:model.paint)
                g.enter(car);g.refresh()
                let afterIngress=drive(g,incoming,road.id,bay:true)
                let settle=distance(g.state.pos,park.p)
                check(afterIngress && g.state.contacts==0 && settle<0.62,
                      "\(region) \(model) parks • error \(settle) m • yaw \(angle(g.state.yaw-park.yaw)) • \(g.state.contacts) hits")
                guard afterIngress else {continue}
                g.toggleVehicle()
                check(!g.state.driving && world.edgeDistance(g.state.pos)>2.09,
                      "\(region) \(model) right-side exit onto verge/footway • \(g.state.pos)")
                guard !g.state.driving else {continue}
                let stop=g.state.pos
                let trace=RoadTest(g,part:"intro")
                trace.actions=[.walk(market.approach,0.20),.walk(spot,0.18),
                               .walk(market.approach,0.18),.walk(stop,0.24)]
                var nearSpot=Float.infinity
                while !trace.finished && trace.issue==nil && trace.frames<1800 {
                    let input=trace.tick(g)
                    if !trace.finished && trace.issue==nil {g.step(1/60,input)}
                    nearSpot=min(nearSpot,distance(spot,g.state.pos))
                }
                check(trace.finished && nearSpot<0.27,"\(region) \(model) footway, fitting spot and back • \(trace.frames) frames • \(trace.issue ?? "-") • \(nearSpot) m")
                g.toggleVehicle()
                let afterExit=g.state.driving && drive(g,outgoing,road.id,bay:false)
                check(afterExit && g.state.contacts==0 && world.edgeDistance(g.state.pos)<(-0.9),
                      "\(region) \(model) legal departure • \(g.state.pos) • \(g.state.contacts) hits")
            }

            let positions=(0..<RagStall.displayHookCount).map{market.displayHook($0)}
            let unpacked=positions.allSatisfy{ abs($0.p.y-market.spotY-RagStall.railY)<0.002 &&
                abs(market.local(xz($0.p)).y-RagStall.railZ)<0.002 && dot($0.z,v3(market.front))>0.999 }
            let mirror=market.mirror
            check(unpacked && abs(mirror.p.y-market.spotY-RagStall.mirrorAt.y)<0.003 &&
                  dot(mirror.z,v3(market.front))>0.95,"\(region) display and floor mirror anchors")

            for lod in 0...2 {
                let builder=TileBuilder(c,Tile(o),lod)
                builder.mesh.t=Basis(V3(3,8,11),2.2,0.051,0.79)
                builder.ragMarketScenery()
                let mesh=builder.mesh
                let budget=[2500,950,420][lod]
                let finite=mesh.v.allSatisfy{all($0.pos .< V3(repeating:50000)) && all($0.pos .> V3(repeating:-50000))}
                let reset=mesh.t.p==V3(3,8,11)
                let count=mesh.v.count/3
                if lod==0 {
                    let triangles=stride(from:0,to:mesh.v.count,by:3).map { i in
                        (mesh.v[i].pos,mesh.v[i+1].pos,mesh.v[i+2].pos)
                    }
                    var blocked=0
                    for height:Float in [0.88,1.49,1.93] {for i in 0..<72 {
                        let eye=v3(spot+dir(Float(i)*tau/72)*1.85,market.spotY+height)
                        let head=v3(spot,market.spotY+1.62),shoes=v3(spot,market.spotY+0.10)
                        if triangles.contains(where:{
                            ragRay(eye,head,$0) || ragRay(eye,shoes,$0)
                        }) {blocked+=1}
                    }}
                    check(blocked==0,"\(region) actual canopy, screen and props clear of head and shoes from orbit")
                }
                var surface:Float=100
                for slab in market.paving {
                    for i in 0...6 {for j in 0...8 {
                        let u=Float(i)/6,v=Float(j)/8
                        let q=xz(lerp(lerp(slab.a,slab.d,u),lerp(slab.b,slab.c,u),v))
                        if let h=slab.height(at:q) {
                            surface=min(surface,h-c.groundMesh(q),h-c.contactY(q))
                        }
                    }}
                }
                check(surface>=(-0.006),"\(region) LOD \(lod) paving above turf and fallback contact • \(surface) m")
                check(count>0 && count<budget && finite && reset && mesh.labels.isEmpty && mesh.lamps.isEmpty,
                      "\(region) LOD \(lod) \(count) tris, no lights or text")
            }
        }
        print(checks,"checks,",failed,"failed")
        if failed>0 {throw GameError.message("rag markets • \(failed) of \(checks) checks failed")}
    }

    private static func ragRay(_ from:V3,_ to:V3,_ tri:(V3,V3,V3))->Bool {
        let (a,b,c)=tri
        let d=to-from,e=b-a,f=c-a
        let n=cross(d,f),det=dot(e,n)
        guard abs(det)>0.0000001 else {return false}
        let t=from-a,u=dot(t,n)/det
        guard u>=0 && u<=1 else {return false}
        let q=cross(t,e),v=dot(d,q)/det
        guard v>=0 && u+v<=1 else {return false}
        let z=dot(f,q)/det
        return z>0.0001 && z<0.9999
    }

    // Feedback-only low-speed parking, using the game step and the real
    // steering, contact, acceleration and brake limits.
    private static func drive(_ g:Game,_ path:[V2],_ road:Int,bay:Bool)->Bool {
        var segment=0
        let axis=unit(path.last!-path[path.count-5])
        var merged=bay
        let mergePoint=path[path.count*2/3]
        let model=g.state.car!.model
        for frame in 0..<2400 {
            let p=g.state.pos,v=g.state.speed
            while segment+1<path.count && distance_squared(p,path[segment+1])<distance_squared(p,path[segment]) {
                segment+=1
            }
            // Look for a gap before leaving the bay. The merging driver
            // signals with their position only once the lane is available.
            if !merged {
                let busy=g.traffic.contains{car in
                    guard car.ref.id==road && dot(dir(car.yaw),axis)>0.6 else {return false}
                    let along=dot(car.p-mergePoint,axis)
                    return (-sq(car.speed)/15-car.speed*5.1-7 ... 10).contains(along)
                }
                if busy || g.transfer != nil {
                    g.step(1/60,Control(brake:true))
                    continue
                }
                merged=true
            }
            let person=g.people.contains{walker in
                guard distance_squared(walker.p,p)<sq(8) else {return false}
                return (segment...min(path.count-1,segment+13)).contains{j in
                    let f=unit(path[min(j+1,path.count-1)]-path[max(0,j-1)])
                    let box=OBB(path[j],V2(model.width,model.length),yawOf(f))
                    return box.distanceTo(walker.p)<0.53
                }
            }
            if person {
                g.step(1/60,Control(brake:true))
                continue
            }
            let toEnd=path.last!-p,along=dot(toEnd,axis)
            let remain=distance(p,path.last!)
            let yaw=abs(angle(g.state.yaw-yawOf(axis)))
            if remain<0.57 && abs(v)<0.32 && (!bay || yaw<0.22) {return true}
            let k=min(path.count-1,segment+Int(clamp(1.8+v*0.22,1.8,3)*4))
            let target=path[k]+(k==path.count-1 ? axis*0.88:.zero)
            let heading=angle(yawOf(target-p)-g.state.yaw)
            let steer=clamp(heading*2.05,-1,1)
            let speed=min(4.3,max(0,sqrt(max(0,along-0.12)*2.2)))
            let brake=remain<1.08 && v>max(0.29,speed+0.17)
            let gas=clamp((speed-v)*0.71+0.22,-0.86,0.72)
            g.step(1/60,Control(gas:gas,steer:steer,brake:brake))
            if frame==2399 || (along < -0.85 && segment+5>=path.count) {break}
        }
        print("nearby people",g.people.filter{distance($0.p,g.state.pos)<8}.map(\.p))
        print("nearby traffic",g.traffic.filter{distance($0.p,g.state.pos)<30}.map{($0.p,$0.speed,$0.yaw)})
        print("pilot lost",g.state.pos,"expected",path.last!,"heading",g.state.yaw,"segment",segment,"speed",g.state.speed)
        return false
    }
}
