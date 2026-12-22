import Foundation
import simd

enum HalfBoardTests {
    private static func require(_ ok:Bool,_ reason:String)throws {
        if !ok {throw GameError.message("Half Board • "+reason)}
    }

    static func run(_ c:Catalog,saves:SaveBank)throws {
        guard let camp=c.halfBoard else {throw GameError.message("Half Board • layout missing")}
        let w=c.world,road=w.roads[camp.approach.road.id]
        try require(road.code=="OLD TIN RD" && road.a=="downs" && road.b=="tin0","wrong lane")
        try require(camp.huts.map(\.id)==Array(1...9) && Set(camp.huts.map(\.paint)).count==9,"unstable or repeated boat")
        try require(Set(camp.huts.map(\.name)).count==9,"repeated hut plate")

        let own=[SaleRoom.camp:camp.vanBay.p,SaleRoom.post:camp.entryphoneUse.p]
        for (id,p) in own {
            try require(c.markers.filter{$0.id==id && $0.story==SaleRoom.job && $0.p==p}.count==1,
                        "missing or displaced Lot 47 stop "+id)
        }
        let neighbours=c.markers.filter{own[$0.id] == nil}
        let buildings=camp.huts.flatMap{[$0.footprint,$0.bath]}
        for (i,box) in buildings.enumerated() {
            try require(w.edgeDistance(box.p)>19,"building too close to Old Tin Road")
            try require(!c.clearForFoot(box.p,0.32),"walkable solid prop \(i)")
            try require(c.conflictsWithReservation(box,0),"missing habitat reservation \(i)")
            try require(!neighbours.contains{box.distanceTo($0.p)<12},"building conflicts with existing job")
            try require(!(c.walls[Tile(box.p,32)] ?? []).contains{wall in
                wall.type != HalfBoard.wallType && wall.shape.penetration(box)>0
            },"building conflicts with original structure")
            try require(!buildings.dropFirst(i+1).contains{box.penetration($0) > -0.38},"hull or tub too close to neighbour")
            try require(!camp.fences.contains{box.penetration($0.body)>0},"fence crosses hull or tub")
        }
        let marks=camp.huts.map(\.door)+[camp.cargoDrop,camp.entryphoneUse,camp.keysafeUse,
                                              camp.actors.jo,camp.actors.dace,camp.actors.hedley,camp.actors.tubSide,
                                              camp.actors.sawNear,camp.actors.sawFar]
        for mark in marks {
            try require(c.clearForFoot(mark.p,0.42) && length(c.countryCollision(mark.p,0.42))<0.001,
                        "live foot spot blocked at \(HalfBoard.local(mark.p))")
            try require(abs(c.contactY(mark.p)-mark.h)<0.12,
                        "actor or door floats at \(HalfBoard.local(mark.p)): \(c.contactY(mark.p)-mark.h) m")
        }
        try require(distance(camp.entryphoneUse.p,camp.entryphone.p)<1.18,"entryphone outside reaching distance")
        try require(distance(camp.keysafeUse.p,camp.keysafe.p)<1.12,"keysafe outside reaching distance")
        for x:Float in [-3.12,-1.50,0,1.50,3.12] {for z:Float in [-7.01,-5.5,0,5.5,7.01] {
            let p=camp.sawBoat.at(x,z)
            try require(abs(c.contactY(p)-camp.sawBoat.h)<0.002,"sawboat reserve not flat at \(HalfBoard.local(p))")
            try require(c.clearForFoot(p,0.48) && length(c.countryCollision(p,0.48))<0.001,"sawboat reserve obstructed")
        }}
        for s in stride(from:camp.approach.roadDistance-40,through:camp.approach.roadDistance+40,by:Float(1)) {
            for x in [-road.style.lane,0,road.style.lane] {
                let sample=road.sample(s,offset:x)
                try require(camp.surface(sample.p)==nil && abs(c.contactY(sample.p)-w.contactY(sample.p))<0.001,
                            "camp altered Old Tin Road at station \(s), lane \(x)")
                try require(c.clearForFoot(sample.p,0.46) && length(c.countryCollision(sample.p,0.44))<0.001,
                            "camp obstructs a traffic lane")
            }
        }
        try require(c.markers.contains{$0.title=="Wheal South"} && distance(c.windingHouse,HalfBoard.origin)>150,
                    "original Wheal South unreserved")
        try require(camp.lightLines.allSatisfy {min($0.a.h,$0.b.h)+4.13-c.contactY(($0.a.p+$0.b.p)*0.5)>3.90},
                    "line obstructs tall van")
        print("PASS • 9 distinct hulls, 9 spas, original traffic lanes, all interaction marks, flat sawboat reserve")

        let g=Game(c,saves)
        g.automatic=false;g.routeEnabled=false;g.crowdClock=60
        for (i,spot) in camp.serviceBays.enumerated() {
            g.state.parked.append(Parked(id:89101+i,p:spot.p,yaw:spot.yaw,model:i==0 ? .van:.hatch,color:0x827979))
        }
        let van=Parked(id:89100,p:camp.approach.points[0],
                       yaw:yawOf(road.sample(camp.approach.roadDistance-31).f),model:.van,color:0xcdc7b9)
        g.enter(van)
        let bayTrace=[camp.point(-1.72,-13.75),camp.point(-2.67,-11.18),camp.vanBay.p]
        var pilot=VanPilot(camp.approach.points+bayTrace)
        var peak:Float=0,maxError:Float=0
        var frames=0
        let dt:Float=1/60
        while !pilot.arrived && frames<2100 {
            let before=g.state.pos
            let control=pilot.control(g.state)
            g.step(dt,control)
            let after=g.state.pos
            let speed=abs(g.state.speed)
            try require(distance(before,after)<=speed*dt+0.065,"van hits an obstacle near \(HalfBoard.local(after))")
            try require(g.state.integrity==100 && g.mode == .street && g.state.driving && g.state.lift<0.055,
                        "approach damages, launches or blocks van at \(HalfBoard.local(after))")
            peak=max(peak,speed);maxError=max(maxError,pilot.error)
            frames+=1
        }
        try require(pilot.arrived && distance(g.state.pos,camp.vanBay.p)<0.63 &&
                    abs(angle(g.state.yaw-camp.vanBay.yaw))<0.20,
                    "van cannot park, final \(HalfBoard.local(g.state.pos)) heading \(g.state.yaw), guide \(pilot.progress)")
        g.toggleVehicle()
        try require(!g.state.driving && g.state.parked.contains{$0.id==van.id},"driver door cannot open")
        let landing=g.state.pos
        try require(c.clearForFoot(landing,0.39),"van exit obstructed")
        g.store()
        let loaded=Game(c,saves)
        loaded.load()
        loaded.automatic=false;loaded.routeEnabled=false;loaded.crowdClock=60
        try require(loaded.state.pos==landing && loaded.state.parked.contains{$0.id==van.id},
                    "parked van or foot landing lost at save/load")

        func walk(_ points:[V2])throws {
            for p in points {
                var ticks=0
                while distance(loaded.state.pos,p)>0.24 && ticks<480 {
                    let delta=p-loaded.state.pos
                    loaded.step(dt,Control(movement:unit(delta)*min(1,distance(loaded.state.pos,p)/0.63)))
                    ticks+=1
                }
                try require(distance(loaded.state.pos,p)<0.29 && !loaded.state.driving,
                            "foot approach stuck \(HalfBoard.local(loaded.state.pos)) towards \(HalfBoard.local(p))")
            }
        }
        func p(_ x:Float,_ z:Float)->V2 {camp.point(x,z)}
        try walk([p(-0.50,-11.65),camp.cargoDrop.p,p(-3.60,-14.70),camp.entryphoneUse.p,camp.keysafeUse.p])
        try walk([p(-7.40,-17.90),p(-8.26,-11.40),camp.huts[0].door.p,p(-8.68,-10.50)])
        try walk([p(-5.92,-18.12),p(2.45,-18.42),p(10.40,-17.34),p(19.25,-16.85),p(24.68,-12.36),
                  camp.yardGate.p,p(24.74,-3.0),camp.actors.sawNear.p])
        try require(loaded.state.foot>75,"insufficient real walk to all site uses")
        print(String(format:"PASS • driven van %.2f s, %.2f m/s peak, %.2f m track error • open door, resume and %.1f m actual foot travel",Float(frames)*dt,peak,maxError,loaded.state.foot))

        // Resume at the door, swing round the empty head of the court, then
        // rejoin the correct side of Old Tin Road without blocking the drive.
        loaded.load()
        loaded.crowdClock=60
        loaded.toggleVehicle()
        try require(loaded.state.car?.id==van.id,"driver cannot reboard their van")
        let radius:Float=5.75
        let centre=V2(1.85,7.12)
        let arc=(0...12).map {i in
            let a=Float(i)*pi/12
            return p(centre.x-radius*cos(a),centre.y+radius*sin(a))
        }
        let station=camp.approach.roadDistance
        let leaveLane=[Float(9.36),16.0,26.0].map{road.sample(station-$0,offset:road.style.lane).p}
        let exitTrace=[loaded.state.pos,p(-3.45,-3.15)]+arc+[p(7.18,3.85),p(5.65,1.24),p(2.45,-1.83),
            p(0.45,-5.50),p(-0.27,-13.85),camp.approach.entrance.p,p(-0.33,-27.05),p(0.26,-33.15),
            p(1.69,-37.35)]+leaveLane
        var exitPilot=VanPilot(exitTrace),exitFrames=0
        while !exitPilot.arrived && exitFrames<2600 {
            let before=loaded.state.pos
            loaded.step(dt,exitPilot.control(loaded.state))
            let after=loaded.state.pos
            try require(distance(before,after)<=abs(loaded.state.speed)*dt+0.065 && loaded.state.integrity==100 &&
                        loaded.mode == .street,"outbound van hits an obstacle at \(HalfBoard.local(after))")
            exitFrames+=1
        }
        try require(exitPilot.arrived && distance(loaded.state.pos,leaveLane.last!)<0.63 &&
                    dot(loaded.state.direction,road.sample(station-26).f)<(-0.95),
                    "cannot return to Old Tin Road near \(HalfBoard.local(loaded.state.pos)) from \(exitPilot.progress)m")
        print(String(format:"PASS • van boards and rejoins public lane in %.2f s",Float(exitFrames)*dt))
    }

    private struct VanPilot {
        let points:[V2]
        let lengths:[Float]
        var progress:Float=0
        var error:Float=0
        var arrived=false
        init(_ points:[V2]) {
            self.points=points
            var stations:[Float]=[0]
            for (a,b) in zip(points,points.dropFirst()) {stations.append(stations.last!+distance(a,b))}
            lengths=stations
        }
        func target(_ station:Float)->V2 {
            for i in 1..<lengths.count where lengths[i]>=station {
                return lerp(points[i-1],points[i],(station-lengths[i-1])/(lengths[i]-lengths[i-1]))
            }
            return points.last!
        }

        mutating func control(_ run:Run)->Control {
            let position=run.pos
            var best=Float.infinity,at=progress
            for i in 1..<points.count where lengths[i]>=progress-2 && lengths[i-1]<progress+19 {
                let a=points[i-1],b=points[i],u=nearestT(position,a,b)
                let error=distance_squared(position,lerp(a,b,u))
                if error<best {best=error;at=mix(lengths[i-1],lengths[i],u)}
            }
            progress=max(progress,at);error=sqrt(best)
            let remaining=lengths.last!-progress
            let speed=max(0,run.speed)
            if distance(position,points.last!)<0.45 && speed<0.22 {
                arrived=true
                return Control(brake:true)
            }
            let look=clamp(3.5+speed*0.33,4.3,5.5)
            let delta=target(progress+look)-position
            let travel=angle(run.yaw+atan2(run.slide,max(0.8,speed)))
            let curvature=2*dot(delta,right(dir(travel)))/max(0.9,length_squared(delta))
            let wantedRate=curvature*max(0.9,speed)
            let control=Vehicle.van.steeringLimit(speed)*min(1,max(speed,0.9)/7.5)*0.94
            let steer=clamp(wantedRate/control,-1,1)
            let target=min(4.22-0.85*abs(steer),sqrt(3.2*max(0,remaining-0.11)))
            if target<0.18 && speed>0.09 {return Control(steer:steer,brake:true)}
            let gas=clamp(0.43+0.66*(target-speed),-0.67,1)
            return Control(gas:gas,steer:steer)
        }
    }
}
