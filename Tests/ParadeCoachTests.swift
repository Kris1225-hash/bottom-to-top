import Foundation
import simd

enum ParadeCoachTests {
    static func run(_ c:Catalog = Catalog(Network())) throws {
        guard let stop=c.harbourStop else {throw GameError.message("Missing coach berth at Harbour Parade")}
        var failed=[String]()
        func check(_ ok:Bool,_ title:String) {
            print(ok ? "PASS":"FAIL",title)
            if !ok {failed.append(title)}
        }
        let coach=ParadeCoach.parked(stop)
        let shell=coach.basis
        let open=ParadeCoach.parked(stop,opening:1)
        let off=ParadeCoach.Pose(basis:shell,lights:false,brakes:false)
        let geometry=Mesh(),panes=Mesh()
        _ = try ArtLibrary.bundled.get()
        Mesh.warmParadeCoach()
        var sizes=[Int]()
        for lod in 0...2 {
            geometry.reset();panes.reset()
            let marker=Basis(V3(3,4,1),0.46)
            geometry.t=marker;panes.t=marker
            geometry.paradeCoach(open,panes,lod:lod)
            let points=geometry.v.map{shell.localPoint($0.pos)}
            let bottom=points.reduce(V3(repeating:.infinity),simd_min)
            let top=points.reduce(V3(repeating:-.infinity),simd_max)
            let count=(geometry.count+panes.count)/3
            sizes.append(count)
            let valid=points.allSatisfy{$0.x.isFinite && $0.y.isFinite && $0.z.isFinite}
            check(valid && geometry.t.p==marker.p && panes.t.p==marker.p &&
                  bottom.x > -1.47 && top.x<1.47 && bottom.y > -0.012 &&
                  top.y>3.51 && top.y<3.58 && bottom.z > -5.80 && top.z<5.781 &&
                  bottom.z < -5.64 && top.z>5.64 && count<[8100,4750,1675][lod],
                  "LOD \(lod) coach bounds \(bottom)–\(top), \(count) triangles and preserved caller state")
            check(geometry.v.allSatisfy{$0.mat != Paint.windscreen.rawValue} &&
                  panes.v.allSatisfy{$0.mat==Paint.windscreen.rawValue} &&
                  (lod==2 ? panes.count==0:panes.count>60),
                  "LOD \(lod) panes are compatible with the real automotive glass pass")
            if lod<2 {
                let labels=geometry.labels.filter{$0.text.contains(ParadeCoach.stopTime) || $0.text.contains(ParadeCoach.via)}
                check(labels.count==2 && labels.allSatisfy{dot($0.f,shell.z)>0.97 &&
                      shell.localPoint($0.pos).y>2.5},
                      "LOD \(lod) 07:55 from Truro via Carland faces outward in the front window")
            }
        }
        check(sizes[0]>sizes[1] && sizes[1]>sizes[2],"the farther coach is progressively cheaper")
        geometry.reset();panes.reset()
        geometry.paradeCoach(off,panes,lod:0)
        let cold=geometry.v.count
        check(!geometry.v.contains{$0.mat==Paint.tail.rawValue} &&
              ParadeCoach.stepEmitters(off).isEmpty,"lamps and steps are dark in the unpowered pose")
        geometry.reset();panes.reset()
        geometry.paradeCoach(open,panes,lod:0)
        let emitters=ParadeCoach.stepEmitters(open).map{shell.localPoint($0)}
        check(geometry.count>cold && geometry.v.contains{$0.mat==Paint.tail.rawValue} &&
              emitters.count==2 && emitters.allSatisfy{$0.y>0.4 && $0.y<0.85 &&
                  $0.z>ParadeCoach.doorRear && $0.z<ParadeCoach.doorFront},
              "working head/tail and step lights stay on the corresponding lenses and treads")

        let doorZ=ParadeCoach.landingZ
        func ray(_ a:V3,_ direction:V3,_ vertices:[Vertex])->Float? {
            firstTriangle(shell.at(a),shell.rotate(direction),vertices)
        }
        let lip=V3(-1.65,1.42,doorZ)
        let direction=V3(1,0,0)
        let openSkin=ray(lip,direction,geometry.v) ?? 99
        let openGlass=ray(lip,direction,panes.v) ?? 99
        for tread in ParadeCoach.treads {
            let a=V3(tread.middle,tread.height+0.063,doorZ)
            let h=ray(a,-up,geometry.v)
            check(h.map{abs($0-0.063)<0.011} == true,
                  "tread x=\(tread.middle) has a real top at y=\(tread.height), measured drop \(h ?? -1)")
        }
        geometry.reset();panes.reset()
        geometry.paradeCoach(coach,panes,lod:0)
        let shutGlass=ray(lip,direction,panes.v) ?? 99
        let offside=ray(V3(1.55,1.49,doorZ),-direction,geometry.v) ?? 99
        check(openSkin>0.95 && openGlass>0.95 && shutGlass<0.48 && offside<0.44,
              "folding opens a near-side portal without cutting the offside body")
        check(!coach.canBoard && open.canBoard && coach.footWalls.count==1 && open.footWalls.count==5,
              "host foot fixtures follow the safe door state; cars always get the full hull")
        var foldError:Float = 0
        var backwards=0
        var lastGap:Float = -.infinity
        for i in 0...120 {
            let fraction=Float(i)/120
            let a=ParadeCoach.door(stop,elapsed:ParadeCoach.doorSeconds*fraction)
            let b=ParadeCoach.door(stop,elapsed:ParadeCoach.doorSeconds*fraction,closing:true)
            let (first,second)=ParadeCoach.leaves(a)
            let latch=second.at(V3(0,0,-ParadeCoach.leafLength))
            let local=shell.localPoint(latch)
            let fixed=shell.at(V3(ParadeCoach.hingeX,0,ParadeCoach.doorFront))
            foldError=max(foldError,distance(first.p,fixed),
                          distance(first.at(V3(0,0,-ParadeCoach.leafLength)),second.p),
                          abs(a.opening+b.opening-1),abs(local.x-ParadeCoach.hingeX))
            if local.z+0.001<lastGap {backwards+=1}
            lastGap=local.z
        }
        check(foldError<0.0005 && backwards==0 && lastGap>ParadeCoach.doorFront-0.11,
              "hinge, second joint and closed track retain their constraints throughout folding")

        let walk=ParadeCoach.boarding(stop,c)
        var walkway=true
        for (a,b) in [(walk.board,walk.kerb),(walk.kerb,walk.foot)] {
            for i in 0...60 {
                let p=xz(lerp(a,b,Float(i)/60))
                walkway = walkway && c.clearForFoot(p,0.24) && coach.vehicleBox.distanceTo(p)>0.23
            }
        }
        let remaining=open.footWalls.map{$0.distanceTo(xz(walk.landing))}.min() ?? 0
        check(walkway && remaining>0.22 && walk.points.count==8 &&
              dot(dir(walk.towardsDoor),xz(shell.x))>0.99 &&
              dot(dir(walk.downAisle),xz(shell.z)) < -0.99,
              "walk is clear from board to foot, then through a \(remaining) m landing clearance")
        let outside=ParadeCoach.streetView(stop)
        let hedley=outside.project(stop.queue.world+up*0.93)
        let door=outside.project(shell.at(V3(-1.23,1.39,doorZ)))
        let sightline=c.clearSight(xz(outside.eye),stop.queue.p,outside.eye.y,stop.queue.world.y+1.28,aerial:true)
        check([hedley,door].allSatisfy{$0.map{abs($0.x)<0.98 && abs($0.y)<0.98} ?? false} &&
              c.clearForFoot(xz(outside.eye),0.18) && sightline &&
              ParadeCoach.lod(coach,view:outside)==0,"waiting actor and folding door fit in the nearside camera")
        let inside=ParadeCoach.windowView(coach)
        let seats=(0..<9).flatMap {row in (0..<4).compactMap{ParadeCoach.passengerSeat(coach,row:row,place:$0)}}
        check(seats.count==36 && seats.allSatisfy{dot($0.z,shell.z)>0.99 &&
                  abs(shell.localPoint($0.p).y-ParadeCoach.saloon)<0.001} &&
              ParadeCoach.passengerSeat(coach,row:9,place:0)==nil,
              "the 36 saloon marks are stable at the actual passenger floor and face forwards")
        let window=firstTriangle(inside.eye,inside.forward,panes.v) ?? .infinity
        let block=firstTriangle(inside.eye,inside.forward,geometry.v) ?? .infinity
        check(window>0.25 && window<1.25 && block>window+0.10 &&
              ParadeCoach.lod(coach,view:inside)==0,"inside camera sees through the actual near window, even with seats")
        let farView=Viewpoint(eye:shell.p-shell.x*67,target:shell.p)
        let backView=Viewpoint(eye:shell.p-shell.x*67,target:shell.p-shell.x*140)
        check(ParadeCoach.lod(coach,view:farView)==2 && ParadeCoach.lod(coach,view:backView)==nil,
              "distant coach uses low LOD; the opposite shot culls it")

        let board=Mesh()
        board.paradeCoachTimetable(stop,lod:0)
        check(board.labels.first?.text == "07:55   VIA CARLAND" &&
              c.clearSight(xz(walk.board),stop.queue.p,walk.board.y+1.58,stop.queue.world.y+1.31,aerial:true),
              "public departure card and clear walk between queue and boarding mark")

        drive(c,stop,coach,check)

        if !failed.isEmpty {throw GameError.message("Parade Coach regression: "+failed.joined(separator:" • "))}
    }

    private static func drive(_ c:Catalog,_ stop:HarbourStop,_ parked:ParadeCoach.Pose,_ check:(Bool,String)->Void) {
        let road=c.world.roads[stop.road.id]
        for leg in [ParadeCoach.arrival,ParadeCoach.departure] {
            let name=leg.incoming ? "arrival":"departure"
            let ticks=Int(leg.duration*60)
            var van:Float = .infinity,fixtures:Float = .infinity,waiting:Float = .infinity
            var world:Float = .infinity
            var nearestWall:Wall?
            var opposing:Float = -.infinity,step:Float=0,steer:Float=0,tyres:Float=0
            var last:ParadeCoach.Pose?
            var monotone=true,onStreet=Set<Int>()
            var raised:Float=0
            for i in 0...ticks {
                let pose=ParadeCoach.moving(stop,c,leg,elapsed:Float(i)/60)
                let b=pose.basis
                let body=pose.vehicleBox
                van=min(van,-body.penetration(stop.van.box))
                fixtures=min(fixtures,stop.solids.map{-body.penetration($0.box)}.min()!)
                waiting=min(waiting,body.distanceTo(stop.queue.p))
                let cell=Tile(body.p,32)
                for dx in -1...1 {for dz in -1...1 {
                    for wall in c.walls[cell.offset(dx,dz)] ?? [] where wall.base<b.p.y+ParadeCoach.height &&
                        wall.base+wall.maxHeight>b.p.y+0.16 {
                        let separation = -body.penetration(wall.shape)
                        if separation<world {world=separation;nearestWall=wall}
                    }
                }}
                if let last {
                    monotone = monotone && pose.distance+0.0001>=last.distance
                    step=max(step,distance(last.basis.p,b.p))
                }
                last=pose
                steer=max(steer,abs(pose.steer))
                for side:Float in [-1,1] {
                    for end:Float in [-1,1] {
                        let corner=b.at(V3(side*ParadeCoach.width*0.5,0,end*ParadeCoach.length*0.5))
                        let hit=c.world.nearest(xz(corner),extended:true)
                        if hit.id==road.id {opposing=max(opposing,hit.side*(stop.road.reverse ? -1:1))}
                    }
                    for z in [ParadeCoach.frontAxle,ParadeCoach.rearAxle] {
                        let wheel=b.at(V3(side*0.999,0,z))
                        let p=xz(wheel)
                        let hit=c.world.nearest(p,extended:true)
                        if hit.id==road.id && hit.side<0 && abs(hit.edge)<0.10 {
                            let local=stop.road.reverse ? road.meters-hit.along:hit.along
                            onStreet.insert(Int(local.rounded()))
                            raised=max(raised,HarbourKerbs.scale(road,hit.along,stop.road.reverse ? 1:-1))
                        }
                        tyres=max(tyres,abs(wheel.y-c.contactY(p)))
                    }
                }
            }
            if world<0.04,let wall=nearestWall {
                print("nearby wall",wall.type,wall.shape.p,wall.shape.half,wall.base,wall.maxHeight,
                      "kerb-relative",stop.kerb.local(wall.shape.p))
            }
            let dock=ParadeCoach.moving(stop,c,leg,elapsed:leg.incoming ? leg.duration:0)
            let lane=ParadeCoach.moving(stop,c,leg,elapsed:leg.incoming ? 0:leg.duration)
            let laneRef=c.world.nearest(xz(lane.basis.p),extended:true)
            let laneSide=abs(laneRef.side)
            check(van>0.45 && fixtures>0.22 && waiting>0.36 && world>0.04,
                  "\(name) swept clearances for van \(van), furniture \(fixtures), queue \(waiting), world walls \(world) metres")
            if leg.incoming {
                check(laneRef.id==road.id && laneSide>road.style.width*0.5+2.95 && onStreet.isEmpty &&
                      tyres<0.14 && leg.length>3.5,
                      "arrival covers the final apron roll with all four wheels outside the public road")
            } else {
                check(opposing < -0.08 && laneRef.id==road.id && abs(laneSide-road.style.lane)<0.35,
                      "departure merges in the left lane (centreline margin \(-opposing) m)")
                check(onStreet.count>=2 && raised<0.78 && tyres<0.14,
                      "departure wheels cross the dropped mouth \(onStreet.sorted()); kerb factor \(raised), uneven tyre contact \(tyres) m")
            }
            check(monotone && step<0.21 && steer<0.80 && dock.opening==0 &&
                  distance(dock.basis.p,parked.basis.p)<0.0008 &&
                  abs(dock.distance-parked.distance)<0.0002,
                  "\(name) is continuous and joins the parked coach at its wheel phase (max steer \(steer), step \(step))")
        }
    }

    private static func firstTriangle(_ eye:V3,_ direction:V3,_ vertices:[Vertex])->Float? {
        var closest:Float = .infinity
        for i in stride(from:0,to:vertices.count,by:3) {
            let a=vertices[i].pos,b=vertices[i+1].pos,c=vertices[i+2].pos
            let ab=b-a,ac=c-a,p=cross(direction,ac),d=dot(ab,p)
            if abs(d)<0.000001 {continue}
            let s=eye-a,u=dot(s,p)/d
            if u<0 || u>1 {continue}
            let q=cross(s,ab),v=dot(direction,q)/d
            if v<0 || u+v>1 {continue}
            let t=dot(ac,q)/d
            if t>0.001 && t<closest {closest=t}
        }
        return closest.isFinite ? closest:nil
    }
}
