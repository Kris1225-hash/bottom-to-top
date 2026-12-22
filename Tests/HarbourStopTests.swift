import Foundation
import simd

extension Jobs {
    static func harbourStopChecks(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        guard let plot=c.harbourStop else {throw GameError.message("Harbour Parade is missing")}
        let world=c.world
        let road=world.roads[plot.road.id]
        let van=plot.van,coach=plot.coach
        let heading=dir(van.yaw),across=right(heading)
        let start=plot.vanStation
        let root=URL(fileURLWithPath:"Build/HarbourStopTests-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:root)}

        let drops=HarbourKerbs.mouths.allSatisfy { station in
            let cross=road.sample(station,reverse:plot.road.reverse)
            let depth=road.style.width*0.5+0.08
            let kerb=right(cross.f)*depth
            let low=cross.p-kerb,opposite=cross.p+kerb
            func rise(_ p:V2)->Float {world.contactY(p)-world.asphalt(p,road.surfaceLift).y}
            let facing=world.nearest(opposite)
            // Harbour Road runs close against the far side for the two
            // western mouths; there the other lane owns its own surface.
            let stock=HarbourKerbs.scale(road,station,1)==1
            let unchanged=facing.id==road.id ? abs(rise(opposite)-0.102)<0.007 :
                world.roads.indices.contains(facing.id) && HarbourKerbs.scale(world.roads[facing.id],facing.along,facing.side)==1
            return abs(rise(low)-0.102*0.19)<0.007 && stock && unchanged
        }
        check(drops,"three coach and van crossovers match the lowered pavement and preserve the opposite kerb")

        func route(_ length:Float,_ direction:Float)->[V2] {
            let n=Int(ceil(length/0.24))
            return (0...n).map { i in
                let d=length*Float(i)/Float(n)*direction
                let line=road.sample(start+d,reverse:plot.road.reverse,offset:-road.style.lane)
                return lerp(van.p+heading*d,line.p,ease(0,18,abs(d)))
            }
        }
        let arrive=Array(route(24,-1).reversed())
        let depart=route(21,1)
        let gates=[plot.streetEntry,plot.forecourt,plot.bellPress.p,plot.forecourt,plot.queue.p,plot.board.p]
        var districtGap=Float.infinity,doorGap=Float.infinity,roadGap=Float.infinity
        var wholeSlope:Float=0
        for dock in [van,coach] {
            var levels=[Float]()
            for x:Float in [-1,0,1] {for z:Float in [-1,-0.5,0,0.5,1] {
                let p=dock.p+right(dir(dock.yaw))*dock.envelope.x*x*0.5+dir(dock.yaw)*dock.envelope.y*z*0.5
                levels.append(c.contactY(p))
                roadGap=min(roadGap,world.edgeDistance(p))
            }}
            wholeSlope=max(wholeSlope,levels.max()!-levels.min()!)
        }
        check(roadGap>2.62 && wholeSlope<0.30,
              "both parked bodies clear the carriageway and footway, slope \(wholeSlope) m over longest hull, edge margin \(roadGap) m")

        func clearHull(_ car:OBB)->Float {
            let walls=(c.walls[Tile(car.p,32)] ?? []).reduce(Float(100)) {min($0,-$1.shape.penetration(car))}
            let parked=c.initialFleet.reduce(walls) {
                abs($1.p-car.p).max()>13 ? $0:min($0,-$1.box.penetration(car))
            }
            return min(parked,-coach.box.penetration(car))
        }
        var field:Float=0
        for path in [arrive,depart] {
            for i in path.indices {
                let f=unit(path[min(path.count-1,i+1)]-path[max(0,i-1)])
                let box=OBB(path[i],V2(Vehicle.van.width,Vehicle.van.length),yawOf(f))
                districtGap=min(districtGap,clearHull(box))
                for span:Float in [-1.72,0,1.72] {
                    field=max(field,length(c.countryCollision(path[i]+f*span,1.01)))
                }
            }
        }
        check(districtGap>0.08 && field<0.004,
              "both Parcel trajectories clear the full-length staged coach, other cars, scenery and field collision • \(districtGap) m")

        for a in plot.solids {
            let extras=(c.walls[Tile(a.box.p,32)] ?? []).filter { wall in
                !plot.solids.contains{ $0.box.p==wall.shape.p && $0.box.half==wall.shape.half }
            }
            for b in extras {doorGap=min(doorGap,-a.box.penetration(b.shape))}
        }
        let own=[SaleRoom.bus:plot.van.p,SaleRoom.blue:plot.bellPress.p,SaleRoom.stop:plot.board.p]
        for (id,p) in own {
            check(c.markers.filter{$0.id==id && $0.story==SaleRoom.job && $0.p==p}.count==1,
                  "Lot 47 pin matches the physical stop "+id)
        }
        let markers=c.markers.filter{own[$0.id] == nil}.map{distance($0.p,plot.forecourt)-$0.radius}.min() ?? 0
        let paper=c.paperPlaces.map{distance($0.p,plot.forecourt)}.min() ?? 0
        check(doorGap>0.25 && markers>15 && paper>35,
              "terrace and street furniture clear existing scenery, mission and newspaper positions • \(doorGap) / \(markers) / \(paper) m")

        var ground:Float = .infinity,maxStep:Float=0
        for panel in plot.paving.values.flatMap({$0}) {
            let q=panel.slab
            for i in 0...10 {for j in 0...10 {
                let u=Float(i)/10,v=Float(j)/10
                let p=xz(lerp(lerp(q.a,q.d,u),lerp(q.b,q.c,u),v))
                if let top=q.height(at:p) {
                    ground=min(ground,top-c.groundMesh(p))
                    // Shared boundaries can touch the next tread or an
                    // adjoining ramp. Compare support within each slab.
                    if i>0 && i<10 && j>0 && j<10 {ground=min(ground,top-c.contactY(p))}

                }
            }}
        }
        for (a,b) in zip(gates,gates.dropFirst()) {
            let n=max(1,Int(ceil(distance(a,b)*4)))
            var prev=c.contactY(a)
            for i in 1...n {
                let p=lerp(a,b,Float(i)/Float(n))
                let y=c.contactY(p)
                maxStep=max(maxStep,abs(prev-y))
                prev=y
            }
        }
        check(ground>(-0.010) && maxStep<0.235,
              "paving and porch remain above the ground, accessible foot levels • \(ground) / \(maxStep) m")
        check(distance(xz(plot.bell),plot.bellPress.p)<0.83 && abs(c.contactY(plot.bellPress.p)-plot.bellPress.world.y)<0.01 &&
              dot(dir(plot.bellPress.yaw),plot.home.front)<(-0.999),
              "standing press pose reaches the brass button at the blue door")

        let g=Game(c,SaveBank(root))
        g.automatic=false
        g.state.parked.append(Parked(id:91642,p:coach.p,yaw:coach.yaw,model:.wren,color:0x6f8b79))
        let f=unit(arrive[1]-arrive[0])
        g.enter(Parked(id:91641,p:arrive[0],yaw:yawOf(f),model:.van,color:0x315742))
        g.refresh()
        let parked=drive(g,arrive,heading,stay:true)
        check(parked && g.state.contacts==0 && distance(g.state.pos,van.p)<0.66,
              "real van parks alongside coach after turning off Truro roundabout • \(g.state.pos)")
        guard parked else {return}

        g.toggleVehicle()
        let exit=g.state.pos
        check(!g.state.driving && world.edgeDistance(exit)>1.95 && world.edgeDistance(exit)<3.2,
              "right-hand driver door opens onto the main footway • \(exit)")
        guard !g.state.driving else {return}
        let trial=RoadTest(g,part:"intro")
        trial.actions=(gates+[plot.queue.p,plot.forecourt,plot.streetEntry,exit]).map{.walk($0,0.24)}
        let dt:Float=1/60
        var bellNear=Float.infinity,stopNear=Float.infinity
        while !trial.finished && trial.issue==nil && trial.frames<2420 {
            let control=trial.tick(g)
            if !trial.finished && trial.issue==nil {g.step(dt,control)}
            bellNear=min(bellNear,distance(g.state.pos,plot.bellPress.p))
            stopNear=min(stopNear,distance(g.state.pos,plot.board.p))
        }
        check(trial.finished && bellNear<0.27 && stopNear<0.27 &&
              !g.state.driving && distance(g.state.pos,exit)<0.43,
              "ordinary walk reaches bell, coach boarding, and van door • \(trial.frames) ticks • \(trial.issue ?? "clear")")
        g.toggleVehicle()
        let pulledOut=g.state.driving && drive(g,depart,heading,stay:false)
        check(pulledOut && g.state.contacts==0 && world.edgeDistance(g.state.pos)<(-1.1),
              "ordinary pull-out rejoins the carriageway with coach in place • \(g.state.pos)")

        // The boarded side opens onto the promenade, away from traffic.
        let toCoach=plot.board.p-coach.p
        check(dot(toCoach,across)<(-1.57) && c.clearForFoot(plot.board.p,0.45),
              "coach passenger step opens beside promenade on the safe side")
    }

    private static func drive(_ g:Game,_ path:[V2],_ f:V2,stay:Bool)->Bool {
        let dt:Float=1/60
        var point=0,committed=stay
        let join=path[path.count*2/3]
        for _ in 0..<1860 {
            let p=g.state.pos,speed=g.state.speed
            if !committed {
                let trafficOncoming=g.traffic.contains { car in
                    guard dot(dir(car.yaw),f)>0.57 && abs(dot(car.p-join,right(f)))<4.45 else {return false}
                    return (-sq(car.speed)/14-car.speed*4.7-5 ... 8).contains(dot(car.p-join,f))
                }
                if trafficOncoming || g.transfer != nil {
                    g.step(dt,Control(brake:true))
                    continue
                }
                committed=true
            }
            while point+1<path.count && distance_squared(p,path[point+1])<distance_squared(p,path[point]) {point+=1}
            let remain=distance(path.last!,p),ahead=dot(path.last!-p,f)
            let settled=abs(speed)<0.34
            if remain<0.58 && settled && (!stay || abs(angle(g.state.yaw-yawOf(f)))<0.24) {return true}
            let i=min(path.count-1,point+Int(clamp(1.7+speed*0.22,1.7,3)*4))
            let target=path[i]+(i+1==path.count ? f*0.89:.zero)
            let desired=min(4.38,sqrt(max(0,ahead-0.12)*2.2))
            let gas=clamp((desired-speed)*0.71+0.22,-0.87,0.75)
            let brake=remain<1.07 && speed>max(0.28,desired+0.17)
            let steer=clamp(angle(yawOf(target-p)-g.state.yaw)*2.02,-1,1)
            g.step(dt,Control(gas:gas,steer:steer,brake:brake))
        }
        return false
    }
}
