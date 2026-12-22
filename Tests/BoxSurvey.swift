import Foundation
import simd

extension Jobs {
    static func boxSurvey(_ c:Catalog,_ check:(Bool,String)->Void) {
        let at=TramWorks.at
        let hall=Platers.at
        let cabSize=V2(Vehicle.taxi.width,Vehicle.taxi.length)
        let vanSize=V2(Vehicle.van.width,Vehicle.van.length)
        let cab=OBB(TramWorks.axle,cabSize,pi)
        let van=OBB(TramWorks.van,vanSize,pi/2)
        let moved=OBB(van.p+V2(TramWorks.open,0),vanSize,pi/2)
        let loan=OBB(Platers.loan,V2(Vehicle.hatch.width,Vehicle.hatch.length),pi)
        let returned=OBB(Platers.parked,cabSize,pi)
        let jo=PavementContact.joRadius
        let step:Float=0.10
        let allowance:Float=0.051

        func samples(_ a:V2,_ b:V2)->[V2] {
            let n=max(1,Int(ceil(distance(a,b)/step)))
            return (0...n).map{lerp(a,b,Float($0)/Float(n))}
        }
        func path(_ way:[V2])->[V2] {
            zip(way,way.dropFirst()).flatMap(samples)
        }
        func walls(_ p:V2,_ radius:Float)->[OBB] {
            (c.walls[Tile(p,32)] ?? []).map(\.shape).filter{$0.distanceTo(p)<radius}
        }
        func footGap(_ p:V2,_ extra:[OBB])->Float {
            (walls(p,8)+extra).map{$0.distanceTo(p)}.min() ?? 8
        }
        // SAT gives a lower bound on separation. Subtract up to half a
        // sample of motion when asserting clearance along a swept path.
        func bodyGap(_ hull:OBB,_ extra:[OBB])->Float {
            let close=walls(hull.p,length(hull.half)+8)
            return -((close+extra).map{hull.penetration($0)}.max() ?? -8)
        }
        func rise(_ route:[V2])->Float {
            let heights=route.map(c.contactY)
            return zip(heights,heights.dropFirst()).map{abs($0-$1)}.max() ?? 0
        }

        let south=[at(-18.48,-40.7),TramWorks.buzzer,at(-18.48,-32.92),
                   at(-18.48,-29.9),at(-19.35,-28.2),at(-20,-15.7),at(-18.1,-14),
                   at(-7.6,-14),at(-7.6,-4.64),at(-3.6,-4.64),at(-2.28,-3.98),at(-1.82,-0.25)]
        let north=[at(21.74,57),at(21.74,32.88),at(21.74,29.6),at(21.45,18.7),
                   at(20.45,12.6),at(20.45,3.85),at(4.6,3.7),at(3.18,3.7),
                   at(2.36,2.83),at(1.78,0.25)]
        let entries=[("buzzer",south,TramWorks.south,TramWorks.buzzer),
                     ("bolt",north,TramWorks.north,TramWorks.bolt)]
        for (name,way,leaf,mark) in entries {
            let walkingPath=path(way)
            let gap=walkingPath.map{footGap($0,[cab,van])}.min() ?? 0
            let crossesLeaf=walkingPath.contains{leaf.distanceTo($0)<0}
            let outside=dot(way[1]-leaf.p,leaf.p-TramWorks.axle)>0
            check(gap>jo+allowance+0.10 && rise(walkingPath)<0.24 &&
                  outside && distance(way[1],mark)<0.85 && crossesLeaf,
                  "Box office \(name) has a safe walk from outside to the taxi")

            // At the bollard's centre plane the widest free interval
            // exceeds Jo's diameter but cannot fit a Midge's middle probe.
            let z=leaf.p.y<TramWorks.axle.y ? Float(-31.24):Float(31.06)
            let x=(leaf.p-TramWorks.axle).x
            var run=0,widest=0
            for i in 0...320 {
                let p=at(x-1.6+Float(i)*0.01,z)
                run=footGap(p,[])>0 ? run+1:0
                widest=max(run,widest)
            }
            let opening=Float(widest)*0.01
            check(opening-0.02>jo*2+0.35 && opening+0.02<Vehicle.hatch.width*0.96,
                  "Box office \(name) wicket admits Jo beside the bollard and excludes a Midge")
        }

        let sliding=samples(van.p,moved.p).map{bodyGap(OBB($0,vanSize,pi/2),[cab])}.min() ?? 0
        check(sliding-allowance>0.30,"Box office full Parcel traverse clears masonry and waiting cab")
        let spin=(0...180).map { i in
            bodyGap(OBB(cab.p,cabSize,mix(pi,pi/2,Float(i)/180)),[van])
        }.min() ?? 0
        check(spin-0.02>1.5 && length(cab.half)<TramWorks.disc,
              "Box office taxi stays on disc and clear through the full quarter-turn")

        let exits=[("south",pi,at(0,-44),TramWorks.roll,moved),
                   ("east",pi/2,at(74,0),TramWorks.side,van)]
        for (name,yaw,to,leaf,parcel) in exits {
            let way=samples(cab.p,to)
            let hulls=way.map{OBB($0,cabSize,yaw)}
            let gap=hulls.map{bodyGap($0,[parcel])}.min() ?? 0
            let blocks=hulls.contains{leaf.penetration($0)>0.10}
            let threshold=way.filter{abs(dot($0-leaf.p,dir(yaw)))<1.1}
            let foundry=c.world.nearest(to)
            check(gap-allowance>0.85 && blocks && rise(threshold)<0.16 &&
                  foundry.id>=0 && foundry.edge<0 && c.world.roads[foundry.id].code=="FOUNDRY ST",
                  "Box office \(name) taxi route clears the open gate and reaches Foundry St")
        }
        check(van.penetration(OBB(van.p,cabSize,pi))>0.8,
              "Box office resting Parcel blocks the southbound taxi path")

        let concert=[Platers.meet,hall(1,10.15),hall(0.82,9.62),hall(0.82,7.52),hall(0,6.1),Platers.mix]
        let deskGap=path(concert).map{footGap($0,[loan,returned])}.min() ?? 0
        check(deskGap>jo+allowance+0.06,
              "Box office hall desk reached beside the central bollard")
        let door=Platers.rearDoor(returned.p,pi)
        let driverExit=returned.p+right(dir(pi))*(returned.half.x+0.85)
        let boot=returned.p.y+3.05
        let seat=[driverExit,V2(driverExit.x,boot),V2(door.x,boot),door]
        let seatGap=path(seat).map{footGap($0,[loan,returned])}.min() ?? 0
        check(seatGap>jo+allowance+0.11,
              "Box office back seat reached on foot from the return cab driver's door")

        for (name,hull,other) in [("loan Midge",loan,returned),("return taxi",returned,loan)] {
            let row=samples(hull.p,hull.p+V2(0,40))
            let nearer=row.min{c.world.edgeDistance($0)<c.world.edgeDistance($1)} ?? hull.p
            let seed=c.vehicles.filter{distance($0.p,hull.p)<42}.map(\.box)
            let access=samples(hull.p,nearer)
            let gap=access.map{bodyGap(OBB($0,hull.half*2,pi),[other]+seed)}.min() ?? 0
            let road=c.world.nearest(nearer)
            check(gap-allowance>2 && road.edge < -1.5 && road.id>=0 && c.world.roads[road.id].code=="GANTRY ST",
                  "Box office \(name) parking connects to Gantry St clear of seeded cars")
        }
    }
}
