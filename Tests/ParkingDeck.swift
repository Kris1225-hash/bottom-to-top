import Foundation
import simd

enum DeckCheck {
    typealias G=MultiStorey
    static func run(_ catalog:Catalog)throws {
        var failures=0,checks=0
        func check(_ condition:Bool,_ name:String) {
            print(condition ? "ok  ":"FAIL",name)
            checks+=1
            if !condition {failures+=1}
        }
        let at=G.at
        let person=G.Body.person()
        let cab=G.Body.vehicle(width:2.08,length:4.68,height:2.55,yaw:0)
        let high=G.Body.vehicle(width:2.08,length:4.68,height:2.56,yaw:-pi/2)
        let wide=G.Body.vehicle(width:2.36,length:7.36,height:2.55,yaw:-pi/2)
        let ramp0=G.Support.ramp(G.Flight(side:.east,lower:0))
        let ramp1=G.Support.ramp(G.Flight(side:.east,lower:1))

        check(G.footprint.size==V2(65,66) && G.opening(.east)==V2(5835.5,8557) &&
                  G.opening(.north)==V2(5803,8590) && G.apron(.east).size.y==9 &&
                  G.apron(.north).size.x==9,"surveyed building, curb ties and 9 m mouths")
        let same=at(0,0)
        let decks=(0...2).map{G.Pose(p:same,support:.deck($0))}
        let heights=decks.compactMap(G.height(at:))
        check(heights.count==3 && zip(heights,heights.dropFirst()).allSatisfy{abs($1-$0-3.35)<0.002},
              "three concurrent sheets at identical x/z have independent 3.35 m levels")
        let saved=try JSONEncoder().encode(decks+[G.Pose(p:at(23,-12),support:ramp1)])
        let decoded=try JSONDecoder().decode([G.Pose].self,from:saved)
        check(decoded.count==4 && decoded[3].support==ramp1 && decoded[1]==decks[1],
              "archived decks and a mid-ramp support round-trip without inference")
        let slopes=[ramp0,ramp1].compactMap{G.height(at:G.Pose(p:at(23,-12),support:$0))}
        check(slopes.count==2 && abs(slopes[1]-slopes[0]-3.35)<0.002 &&
              G.locate(at(23,-12),near:slopes[1])?.support==ramp1,
              "stacked inclined surfaces resolve the saved or nearest trusted support")
        check(G.contactHeight(at:at(23,0.5),from:G.Pose(p:at(23,-0.5),support:ramp0))==G.level(1),
              "front wheel across an uphill seam samples the higher landing")
        check(G.contactHeight(at:at(23,-1),from:G.Pose(p:at(23,1),support:.deck(0)))==G.datum,
              "ground probe beneath the high ramp samples the lower road, not its crown")

        let lower=G.Occupant(pose:decks[0],body:cab),upper=G.Occupant(pose:decks[1],body:cab)
        check(!G.overlaps(lower,upper) && G.overlaps(lower,lower),"parked cars share x/z only when vertically separated")
        let occupant=G.Occupant(pose:G.Pose(p:at(0,5),support:.deck(1)),body:cab)
        check(G.step(decks[0],toward:at(0,8),body:cab,occupied:[occupant]).reached &&
              G.step(decks[1],toward:at(0,8),body:cab,occupied:[occupant]).block == .occupied,
              "motion filters parked cars by 3D overlap rather than deck or x/z alone")
        let approach=G.Pose(p:at(54,0),support:.outside)
        let oversized=G.step(approach,toward:at(30,0),body:high)
        check(oversized.block == .heightLimit && oversized.pose.support == .outside && oversized.fraction<1,
              "a 2.56 m vehicle is stopped before the entrance, even though a 2.55 m vehicle fits")
        check(G.step(approach,toward:at(14,0),body:wide).reached,
              "a wide long vehicle can pass straight through the full portal and underpass")
        let under=G.Pose(p:at(23,-3.40),support:.deck(0))
        let through=G.Body.vehicle(width:2.08,length:4.68,height:2.55,yaw:-pi/2)
        check(G.hasHeadroom(at:under,through) && !G.hasHeadroom(at:G.Pose(p:at(23,-7.5),support:.deck(0)),through),
              "usable ground underpass is clear; lower portion of sloping ceiling is solid")
        let lowDoor=G.Pose(p:at(23.05,-24.12),support:.deck(0))
        let near=G.step(lowDoor,toward:at(23.05,-24.001),body:cab)
        let climb=G.step(near.pose,toward:at(23.05,-22),body:cab)
        check(near.reached && climb.reached && climb.pose.support==ramp0,
              "creeping across the low ramp seam enters the correct flight")
        let upperHole=G.Pose(p:at(16,-10),support:.deck(1))
        let side=G.step(upperHole,toward:at(24,-10),body:G.Body.vehicle(width:2.08,length:4.68,height:2.30,yaw:pi/2))
        check(!side.reached && side.pose.support == .deck(1),
              "ramp guard refuses side-entry and prevents falling into a different storey")
        let bypass=G.step(G.Pose(p:at(28,9),support:.deck(0)),toward:at(42,9),
                          body:G.Body.vehicle(width:2.08,length:4.68,height:2.55,yaw:pi/2))
        check(bypass.block == .solid && bypass.pose.p.x<at(32.5,9).x,
              "swept motion cannot tunnel out through the blank east curtain wall")
        let wrongExit=G.step(G.Pose(p:at(28,0),support:.deck(2)),toward:at(48,0),
                             body:G.Body.vehicle(width:2.08,length:4.68,height:2.33,yaw:pi/2))
        check(wrongExit.block == .solid && wrongExit.pose.support == .deck(2),
              "roof parapet closes the ground-level portal projection")
        check(G.step(decks[0],toward:V2(.infinity,0),body:cab).block == .invalid,
              "non-finite targets are rejected")

        var walker=G.Pose(p:at(-30.4,-21.2),support:.deck(0))
        var walked=true
        for i in 0..<2 {
            if i==1 {
                for p in [at(-27.1,-7),at(-27.1,-21.2),at(-30.4,-21.2)] {
                    let m=G.step(walker,toward:p,body:person);walker=m.pose;walked=walked && m.reached
                }
            }
            let m=G.step(walker,toward:at(-30.4,-7),body:person)
            walked=walked && m.reached && m.pose.support == .deck(i+1)
            walker=m.pose
        }
        check(walked,"west stair carries a pedestrian from ground to roof over eighteen treads per flight")
        let descending=G.step(walker,toward:at(-30.4,-21.2),body:person)
        check(descending.reached && descending.pose.support == .deck(1),"west stair descent uses exactly the flight below")
        let stairsByCar=G.step(G.Pose(p:at(-30.4,-24),support:.deck(0)),toward:at(-30.4,-9),body:cab)
        check(!stairsByCar.reached && stairsByCar.pose.support == .deck(0),"cars cannot take the pedestrian stair flight")

        let stackA=v3(at(0,2),G.level(0)+1.5),stackB=v3(at(0,2),G.level(1)+1.5)
        check(G.obstructsCamera(from:stackA,to:stackB,radius:0.09),"3D camera line cannot pass through suspended deck thickness")
        check(!G.obstructsCamera(from:v3(at(-4,2),16.4),to:v3(at(4,2),16.4),radius:0.09),
              "a horizontal camera line on the same level crosses the clear central aisle")
        check(G.obstructsCamera(from:v3(at(30,9),16.4),to:v3(at(39,9),16.4),radius:0.09) &&
              !G.obstructsCamera(from:v3(at(30,0),16.4),to:v3(at(39,0),16.4),radius:0.09),
              "camera tests distinguish the solid façade from the open ground portal")

        let sockets=G.sockets.filter{$0.kind == .parked}
        for level in 0...2 {
            let row=sockets.filter{$0.pose.support == .deck(level)}
            check(row.count>=(level==2 ? 2:4) && row.allSatisfy{
                G.collision(at:$0.pose,body:G.Body.vehicle(width:2.08,length:4.9,height:2.45,yaw:$0.yaw))==nil
            },"L\(level) reserved sockets fit a large car with clear physical access")
        }
        var csv="route,distance_m,local_x,local_z,world_x,world_z,floor_y,yaw_rad,recommended_mps,support\n"
        let parked=sockets.map{G.Occupant(pose:$0.pose,body:G.Body.vehicle(width:2.08,length:4.9,height:2.45,yaw:$0.yaw))}
        var traversed=0
        for path in G.paths {
            var p=G.Pose(p:path.points[0].p,support:.outside)
            var old=path.points[0],frames=0,distanceRan:Float=0
            var seen=[p.support],clear=true,lastStamp:Float = -3
            for waypoint in path.points.dropFirst() {
                let change=angle(waypoint.yaw-old.yaw)
                let n=max(1,Int(ceil(distance(old.p,waypoint.p)/(min(old.speed,waypoint.speed)/60))))
                var heading=old.yaw
                for i in 1...n {
                    let t=Float(i)/Float(n),to=lerp(old.p,waypoint.p,t),yaw=old.yaw+t*change
                    let body=G.Body.vehicle(width:2.08,length:4.68,height:2.55,yaw:yaw)
                    let result=G.step(p,toward:to,body:body,fromYaw:heading,occupied:parked)
                    if let block=result.block {
                        print("  trajectory stop",block,"at",p.p-G.centre,p.support,"target",to-G.centre)
                        clear=false;break
                    }
                    if p.support != result.pose.support {seen.append(result.pose.support)}
                    distanceRan+=distance(p.p,result.pose.p)
                    if distanceRan-lastStamp>=1.5 || p.support != result.pose.support {
                        let local=result.pose.p-G.centre
                        let support=result.pose.support.label
                        let values=[distanceRan,local.x,local.y,result.pose.p.x,result.pose.p.y,
                                    G.height(at:result.pose) ?? G.datum,yaw,waypoint.speed]
                        csv+=path.name+","+values.map{String(format:"%.3f",$0)}.joined(separator:",")+",\""+support+"\"\n"
                        lastStamp=distanceRan
                    }
                    p=result.pose;heading=yaw;frames+=1
                }
                if !clear {break}
                old=waypoint
            }
            traversed+=frames
            let end=path.name.contains("out") ? G.Support.outside:.deck(2)
            let s=seen.filter{if case .ramp=$0 {return true};return false}
            check(clear && p.support==end && seen.contains(.deck(2)) && s.count==(end == .outside ? 4:2),
                  "\(path.name) with six parked cars per covered level and two on the roof (\(Int(distanceRan)) m, \(frames) ticks)")
        }
        let stock=G.stock,all=catalog.initialFleet
        check(stock.count==10 && Set(all.map{$0.id}).count==all.count,"unique depot and street registrations")
        for slot in stock {
            check(G.collision(at:slot.deckPose,body:slot.occupant.body)==nil &&
                  !all.contains{other in other.id != slot.id && abs(other.p-slot.p).max()<10 &&
                        G.overlaps(other.occupant,slot.occupant)},"bay for \(slot.id) is clear")
        }
        let area=[G.footprint.box,G.apron(.east).box,G.apron(.north).box]
        let conflicts=catalog.tiles.values.joined().filter {lot in
            G.near(lot.p,60) && area.contains{$0.penetration(lot.body)>0.02}
        }
        check(conflicts.isEmpty,"clear footprint and approaches \(conflicts.map{$0.seed})")
        check(G.showroomBays.allSatisfy {name in
            G.sockets.contains{$0.name==name && !stock.map{$0.deckPose}.contains($0.pose)}
        },"two reserved bays on different floors")
        if CommandLine.arguments.contains("--layout") {try export(csv)}
        print("\(checks) checks, \(failures) failed, \(traversed) trajectory ticks")
        if failures>0 {exit(1)}
    }

    private static func export(_ csv:String)throws {
        try csv.write(toFile:"Build/GARAGE-PATHS.csv",atomically:true,encoding:.utf8)
        func offset(_ p:V2)->[Float] {let q=p-G.centre;return [q.x,q.y]}
        let layout:[String:Any]=[
            "slabs":G.slabs.map{["lo":offset($0.rect.lo),"hi":offset($0.rect.hi),"floor":$0.support.label,
                                  "y":$0.y,"dy":[$0.gradient.x,$0.gradient.y],"thickness":$0.thickness] as [String:Any]},
            "solids":G.solids.map{["p":offset($0.shape.p),"size":[$0.shape.half.x*2,$0.shape.half.y*2],
                                    "base":$0.base,"height":$0.height,"level":$0.level ?? -1,"kind":$0.kind.rawValue] as [String:Any]},
            "sockets":G.sockets.map{["p":offset($0.pose.p),"floor":$0.pose.support.label,
                                      "yaw":$0.yaw,"kind":$0.kind.rawValue,"name":$0.name] as [String:Any]},
            "marks":G.markings.map{["a":offset($0.a),"b":offset($0.b),"floor":$0.support.label,
                                     "width":$0.width,"kind":$0.kind.rawValue] as [String:Any]}
        ]
        try JSONSerialization.data(withJSONObject:layout,options:[.sortedKeys]).write(to:URL(fileURLWithPath:"Build/GARAGE-GEOMETRY.json"))
    }
}
