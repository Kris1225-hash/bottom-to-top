import Foundation
import simd

enum LongStayChecks {
    private typealias S=LongStay
    private static let dt:Float=1/60
    private static let folder=URL(fileURLWithPath:"Build/MarinaBasinChecks",isDirectory:true)

    private static func require(_ test:@autoclosure () ->Bool,_ reason:String)throws {
        if !test() {throw GameError.message("Marina • "+reason)}
    }

    static func run(_ catalog:Catalog)throws {
        try survey(catalog)
        try runningLane(catalog,reverse:false,model:.wren)
        try runningLane(catalog,reverse:true,model:.taxi)
        try sidewalk(catalog)
        try handoff(catalog,fromNorth:false)
        try handoff(catalog,fromNorth:true)
        try waterBarrier(catalog)
        try boarding(catalog)
        print("PASS • Marina Basin • road, bus, sidewalk, car bay, foot access and water barrier")
    }

    private static func setup(_ c:Catalog,_ tag:String)->Game {
        let g=Game(c,SaveBank(folder.appendingPathComponent(tag)))
        g.automatic=false;g.weather = .fixed
        return g
    }
    private static func car(_ g:Game,_ model:Vehicle,_ p:V2,_ facing:V2) {
        g.state.pos=p;g.state.yaw=yawOf(facing)
        let car=Parked(id:895,p:p,yaw:g.state.yaw,model:model,color:model.paint)
        g.state.car=car
    }

    private static func survey(_ c:Catalog)throws {
        let w=c.world,road=w.nearest(S.centre)
        try require(road.id>=0 && w.roads[road.id].code=="MARINA","bay missed Marina")
        try require(road.edge>7.25 && road.edge<7.75,"bay centre moved toward the lane")
        let hull=OBB(xz(S.berth),S.designHull,S.berthYaw)
        for x in [-hull.half.x,hull.half.x] {for z in [-9.0,9.0] as [Float] {
            let point=xz(S.berth)+S.across*x+S.forward*z
            try require(S.isWater(point),"narrowboat envelope overhangs the bank")
        }}
        try require(abs(c.contactY(xz(S.berth))-S.bed)<0.005,"liner bed and contact disagree")
        try require(c.paved(S.centre) && c.driveway(S.centre),"bay does not have road grip")
        try require(c.paved(S.lookout) && !c.driveway(S.lookout),"footway uses the wrong surface")
        try require(c.clearForFoot(S.stand,0.4) && c.clearForFoot(S.lookout,0.4),"handoff or lookout is obstructed")
        let roadEye=S.at(10,0),canalEye=S.at(-15.9,-2.8)
        try require(c.clearSight(roadEye,canalEye,c.contactY(roadEye)+1.33,S.water+1.42),
                    "the bay or canal furniture screens the boat from Marina")
        let close=c.tiles.values.flatMap{$0}.filter{distance_squared($0.p,S.centre)<sq(30)}
        try require(close.contains{$0.sign=="ARCADE"} && close.contains{$0.sign=="LAUNDRY"},
                    "either of the signed neighbours disappeared")
        try require(!Redway.onPath(S.centre,100),"basin moved into the Redway")
        try require(c.grid.allSatisfy{$0.trace.allSatisfy{distance_squared($0,S.centre)>sq(100)}},
                    "basin moved into a race route")
        print(String(format:"PASS • Marina survey • road edge %.2fm, berth %.2f %.2f %.2f",
                     road.edge,S.berth.x,S.berth.y,S.berth.z))
    }

    /// Follows a measured centre line using player controls only.
    private struct Guide {
        let line:[V2]
        let cap:Float
        var index=0
        var error:Float=0
        init(_ line:[V2],_ cap:Float) {self.line=line;self.cap=cap}
        var end:V2 {line.last!}
        mutating func tick(_ g:Game,stopping:Bool=true)->Control {
            let s=g.state,n=line.count-1
            for i in index...min(n,index+18) where distance_squared(s.pos,line[i])<distance_squared(s.pos,line[index]) {
                index=i
            }
            let a=line[max(0,index-2)],b=line[min(n,index+2)],tangent=unit(b-a)
            let cross=dot(s.pos-line[index],right(tangent))
            error=max(error,abs(cross))
            let limit=min(n,index+max(4,Int(max(0,s.speed)*1.3)))
            let preview=unit(line[min(n,limit+2)]-line[max(0,limit-2)])
            let wanted=yawOf(preview)+atan2(-cross,max(1.25,s.speed*0.50))
            let travel=s.yaw+atan2(s.slide,max(1.5,s.speed))
            let turn=angle(wanted-travel)*3.05
            let steerGain=s.car!.model.steeringLimit(s.speed)*min(1,s.speed/7.5)
            let steer=clamp(turn/max(0.13,steerGain),-1,1)
            let range=distance(s.pos,end)
            if stopping && (range<0.32 || (index==n && dot(end-s.pos,tangent)<0.1)) {return Control(steer:steer,brake:true)}
            let target=stopping ? min(cap,sqrt(5.2*max(0,range-0.15))):cap
            let request=0.5+3.4*(target-s.speed)
            if request<(-2.4) && s.speed>0.60 {return Control(gas:-sat(-request/18.5),steer:steer)}
            let traction=g.tyreSurface(s.pos,g.world.nearest(s.pos)).dirt ? Float(0.65):Float(1)
            return Control(gas:sat(request/(s.car!.model.power*traction)),steer:steer)
        }
    }

    private static func runningLane(_ c:Catalog,reverse:Bool,model:Vehicle)throws {
        let g=setup(c,"road-\(reverse)"),road=g.world.nearest(S.centre)
        let ref=LaneRef(id:road.id,reverse:reverse)
        let stop=(reverse ? g.world.roads[road.id].meters-road.along:road.along)
        let first=g.carSample(ref,stop-27,0)
        let points=(0...160).map{g.carSample(ref,stop-27+54*Float($0)/160,0).p}
        var guide=Guide(points,8.4)
        car(g,model,first.p,first.f)
        g.state.speed=6
        for _ in 0..<1050 {
            let old=g.state.pos
            g.step(dt,guide.tick(g,stopping:false))
            let q=S.local(g.state.pos)
            try require(g.state.contacts==0 && g.state.integrity==100 && length(g.state.pos-old)<0.22,
                        "street pass contacted something at \(q)")
            if distance(g.state.pos,guide.end)<0.56 {break}
        }
        try require(distance(g.state.pos,guide.end)<0.56 && guide.error<0.42,"street pass left the lane")
        print(String(format:"PASS • Marina through lane • %@ • %.2f m max error",model.name,guide.error))
    }

    private static func sidewalk(_ c:Catalog)throws {
        let g=setup(c,"sidewalk")
        g.state.pos=S.at(5.6,-13.8);g.state.car=nil
        var heightStep:Float=0
        for _ in 0..<720 {
            let p=g.state.pos
            g.step(dt,Control(movement:S.forward))
            heightStep=max(heightStep,abs(c.contactY(g.state.pos)-c.contactY(p)))
            try require(abs(S.local(g.state.pos).x-5.6)<0.14,"pedestrian was pushed into Marina")
            try require(c.clearForFoot(g.state.pos,0.35),"sidewalk path overlaps new furniture")
            if S.local(g.state.pos).y>13.8 {break}
        }
        try require(S.local(g.state.pos).y>13.8 && heightStep<0.035,"sidewalk had a gap or step")
        print(String(format:"PASS • Marina sidewalk • both apron crossings, largest height step %.3fm",heightStep))
    }

    private static func handoff(_ c:Catalog,fromNorth:Bool)throws {
        let g=setup(c,fromNorth ? "handoff north":"handoff south"),w=g.world,hit=w.nearest(S.centre)
        let ref=LaneRef(id:hit.id,reverse:fromNorth)
        let near=fromNorth ? w.roads[hit.id].meters-hit.along:hit.along
        let start=g.carSample(ref,near-(fromNorth ? 28:23.5),0)
        let facing=S.forward*(fromNorth ? -1:1)
        let a=start.p,b=a+start.f*9.0,d=S.centre,e=d-facing*8.1
        let line=(0...104).map { i -> V2 in
            let u=Float(i)/104,v=1-u
            return a*(v*v*v)+b*(3*v*v*u)+e*(3*v*u*u)+d*(u*u*u)
        }
        var guide=Guide(line,fromNorth ? 4.3:4.65)
        car(g,fromNorth ? .classic:.cairn,start.p,start.f)
        for _ in 0..<1260 {
            let old=g.state.pos
            g.step(dt,guide.tick(g))
            try require(g.state.contacts==0 && g.state.integrity==100 && length(g.state.pos-old)<0.20,
                        "handoff approach hit at \(S.local(g.state.pos))")
            if distance(g.state.pos,guide.end)<0.50 && g.state.speed<0.10 {break}
        }
        try require(distance(g.state.pos,S.centre)<0.50 && g.state.speed<0.10 && abs(angle(g.state.yaw-yawOf(facing)))<0.25,
                    "pilot did not park in the slot at \(S.local(g.state.pos)), yaw \(g.state.yaw), speed \(g.state.speed)")
        if fromNorth {
            print(String(format:"PASS • Marina handoff • Kestrel right turn from north • %.2fm max driving error",guide.error))
            return
        }
        let parked=g.state.pos
        g.toggleVehicle()
        try require(g.state.car==nil,"neither car door opened")
        // Walk around the front of the actual parked car and continue
        // through the wide path to the waterside.
        let exit=S.local(g.state.pos)
        for target in [S.at(exit.x,4.25),S.at(-4.45,4.25),S.at(-5.0,0.15),S.at(-11.3,0.15),S.lookout] {
            for _ in 0..<360 {
                let from=g.state.pos,d=target-from
                if length(d)<0.17 {break}
                g.step(dt,Control(movement:unit(d)*min(1,length(d)*2.9)))
                try require(length(g.state.pos-from)<0.087 && !S.isWater(g.state.pos),"walking route jumped or entered the basin")
            }
            try require(distance(g.state.pos,target)<0.17,"walker stuck near \(S.local(g.state.pos)), target \(S.local(target))")
        }
        g.store()
        g.restore(try g.saves.load())
        try require(distance(g.state.pos,S.lookout)<0.17 &&
                    g.state.parked.contains{$0.id==895 && $0.p==parked},"bay or mooring walk did not survive save/load")
        print(String(format:"PASS • Marina handoff • Cairn parked, walked to mooring, saved and loaded • %.2fm max driving error",guide.error))
    }

    private static func boarding(_ c:Catalog)throws {
        for speed in [false,true] {
            let g=setup(c,"board")
            g.state.car=nil;g.state.pos=S.gangway;g.state.velocity = .zero
            let prior=g.state.cash
            for _ in 0..<80 {
                let old=g.state.pos
                g.step(dt,Control(run:speed,movement:-S.across))
                try require(distance(old,g.state.pos)<0.166 && c.contactY(g.state.pos)>14.85,"boarding gate failed")
            }
            try require(g.atLongStay,"could not board via aft step from "+String(describing:S.local(g.state.pos)))
            g.state.hours=13.5;g.action()
            try require(g.state.hours==18 && g.state.cash==prior,"tea at six")
            try g.saves.save(g.state,nil)
            g.restore(try g.saves.load())
            try require(g.atLongStay,"boat save returned to land")
            g.action()
            try require(g.state.hours==6 && g.state.cash==prior,"morning watch")
            for _ in 0..<34 {g.step(dt,Control(run:true,movement:S.across))}
            try require(S.local(g.state.pos).x > -13.7 && !S.isWater(g.state.pos),"could not step ashore")
        }
        print("PASS • Aft deck • boarded at a walk and a run, rested, saved, loaded and returned ashore")
    }

    private static func waterBarrier(_ c:Catalog)throws {
        let g=setup(c,"barrier")
        g.state.car=nil;g.state.pos=S.at(-12.8,0)
        for _ in 0..<170 {
            g.step(dt,Control(run:true,movement:-S.across))
            try require(!S.isWater(g.state.pos),"running pedestrian entered the cut")
        }
        let limit=S.local(g.state.pos).x
        try require((-14.06 ... -13.68).contains(limit),"running pedestrian stopped at an unexpected bank position \(limit)")
        try require(!c.clearForFoot(S.at(-17.0,0),0.36),"basin accepts an impossible spawn")
        // An old road book can have a person standing in the former scrub
        // and a car parked farther along what is now the basin.
        g.state.pos=S.at(-17.0,0);g.state.velocity = .zero
        let flooded=Parked(id:899,p:S.at(-18,4),yaw:S.yaw,model:.hatch,color:Vehicle.hatch.paint)
        let overhang=Parked(id:898,p:S.at(-13.95,-4),yaw:S.yaw,model:.taxi,color:Vehicle.taxi.paint)
        g.state.parked += [flooded,overhang]
        var older=g.state
        older.revision=25
        try g.saves.save(older,nil)
        g.restore(try g.saves.load())
        let moved=g.state.parked.first{$0.id==flooded.id}
        let movedBank=g.state.parked.first{$0.id==overhang.id}
        try require(!S.isWater(g.state.pos) && c.clearForFoot(g.state.pos,0.37) &&
                    moved.map{$0.box.penetration(S.bankBlock)<0 && $0.model==flooded.model}==true &&
                    movedBank.map{$0.box.penetration(S.bankBlock)<0 && $0.model==overhang.model}==true,
                    "legacy road book cannot recover the pedestrian and parked car")
        car(g,.hatch,S.at(-10.0,0),-S.across)
        g.state.speed=1.4
        var settled=V2.zero
        for i in 0..<460 {
            let gas=sat((0.5+3.8*(1.5-g.state.speed))/Vehicle.hatch.power)
            g.step(dt,Control(gas:gas))
            let hull=OBB(g.state.pos,V2(Vehicle.hatch.width,Vehicle.hatch.length),g.state.yaw)
            try require(hull.penetration(S.basin.shape)<0.10,"car breached the basin curb")
            if i==410 {settled=g.state.pos}
        }
        try require(distance(g.state.pos,settled)<0.042 && abs(g.state.speed)<0.22 && g.state.contacts==0,
                    "parking-speed car did not settle at the quay, speed \(g.state.speed), displacement \(g.state.pos-settled)")
        for _ in 0..<20 {g.step(dt,Control(brake:true))}
        try require(abs(g.state.speed)<0.03,"brake did not hold the stalled car")
        print("PASS • Marina quay • pedestrian, legacy position and slow car kept above water")
    }
}
