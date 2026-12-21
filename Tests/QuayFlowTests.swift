import Foundation
import simd

enum QuayFlowTests {
    static func run(_ catalog:Catalog,_ check:(Bool,String)->Void) {
        let g=Game(catalog,SaveBank(URL(fileURLWithPath:"Build/QuayFlowTests",isDirectory:true)))
        let keeper=catalog.keeper!
        let incoming=g.world.main.lanes.last!
        let road=g.world.roads[incoming.id]
        let book=keeper.point(0.42,-2.78)
        let crossing=keeper.point(-4.4,-9.7)
        let walls=catalog.walls.values.flatMap { group in
            group.filter {distance_squared($0.shape.p,keeper.post)<sq(36)}
        }
        let approach:[(Vehicle,Float)]=[(.van,28),(.classic,46),(.hatch,65)]
        var departed=Set<Int>()
        var gap:Float = .infinity
        func setup(_ walker:V2,_ parked:Parked?) {
            g.fresh()
            g.automatic=false
            g.crowdClock=300
            g.state.pos=walker
            g.state.parked=parked.map {[$0]} ?? []
            g.traffic=approach.enumerated().map {i,entry in
                let (model,behind)=entry
                let pose=g.carSample(incoming,road.meters-behind)
                return Traffic(ref:incoming,s:pose.s,speed:12,wanted:1,p:pose.p,
                               yaw:yawOf(pose.f),model:model,color:i,lane:0)
            }
            departed.removeAll()
            gap = .infinity
        }
        func park(_ p:V2,_ yaw:Float,_ model:Vehicle = .hatch)->Parked {
            Parked(id:0,p:p,yaw:yaw,model:model,color:model.paint)
        }
        func step(_ seconds:Int) {
            for _ in 0..<(60*seconds) {
                g.step(1/60,Control())
                let walker=OBB(g.state.pos,V2(repeating:0.9))
                for i in g.traffic.indices {
                    let car=g.traffic[i]
                    if car.ref==incoming.flipped && car.s>28 {departed.insert(car.color)}
                    if distance_squared(car.p,keeper.post)<sq(40) {
                        gap=min(gap,-car.box.penetration(walker))
                        for parked in g.state.parked {gap=min(gap,-car.box.penetration(parked.box))}
                        for wall in walls {gap=min(gap,-car.box.penetration(wall.shape))}
                    }
                    for k in 0..<i {gap=min(gap,-car.box.penetration(g.traffic[k].box))}
                }
            }
        }
        func clear(_ label:String) {
            check(departed.count==approach.count,
                  "Dunnet Head • \(departed.count) of \(approach.count) drivers depart • "+label)
            check(gap>0.20 && g.state.contacts==0,"Dunnet Head • body clearance \(gap) m • "+label)
        }
        func stops(_ label:String) {
            check(departed.isEmpty && g.traffic.first.map{$0.wait>3 && ($0.turn?.progress ?? 0)>0}==true,
                  "Dunnet Head • lead driver stops in the turn • "+label)
            check(gap>0.20 && g.state.contacts==0,"Dunnet Head • waiting clearance \(gap) m • "+label)
        }

        setup(book,nil)
        step(24)
        clear("walker at the coast book")
        // Match the six painted bays, nose toward the outside wall.
        for model in [Vehicle.hatch,.classic,.van] {
            for side:Float in [-1,1] {
                for z:Float in [-13.16,-10.41,-7.66] {
                    setup(book,park(keeper.point(8.41*side,z),side*pi/2,model))
                    step(34)
                    clear("bay at \(side), \(z) • \(model.name)")
                }
            }
        }
        let freeBay=park(keeper.point(8.41,-10.41),pi/2)
        setup(book,park(crossing,0))
        step(16)
        stops("parked car on the turn")
        g.state.parked=[freeBay]
        step(28)
        clear("parked car has moved to a bay")

        // A long lorry is longer than a marked bay and can leave
        // its tail across the turn. It has to move before traffic resumes.
        for side:Float in [-1,1] {
            setup(book,park(keeper.point(8.41*side,-10.41),side*pi/2,.truck))
            step(18)
            stops("lorry overhanging a bay • \(side)")
            g.state.parked=[]
            step(28)
            clear("lorry has left the bay • \(side)")
        }

        setup(crossing,nil)
        step(16)
        stops("walker on the turn")
        g.state.pos=book
        step(28)
        clear("walker has reached the coast book")

        motorwayPriority(catalog,check)
    }

    private static func motorwayPriority(_ c:Catalog,_ check:(Bool,String)->Void) {
        let w=c.world
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/QuayFlowTests",isDirectory:true)))
        let junction=w.nodes["barnsley"]!
        func lane(_ from:String,_ to:String)->LaneRef {
            w.links[from]!.first{w.head($0)==to}!
        }
        func traffic(_ ref:LaneRef,_ station:Float,_ speed:Float,_ model:Vehicle,_ lane:Int)->Traffic {
            let sample=g.carSample(ref,station,lane)
            return Traffic(ref:ref,s:sample.s,speed:speed,wanted:1,p:sample.p,
                           yaw:yawOf(sample.f),model:model,color:0,lane:lane)
        }
        func reset() {
            g.fresh()
            g.automatic=false
            g.crowdClock=300
            g.state.parked=[]
            g.state.pos=junction+V2(-180,-90)
        }
        let arm=lane("loop29_2","barnsley"),north=lane("barnsley","wakefield"),south=lane("barnsley","steel")
        let station=w.roads[arm.id].meters
        func encounter(_ label:String,_ target:LaneRef,_ inbound:LaneRef,_ exit:LaneRef,_ band:Int,_ yields:Bool) {
            reset()
            var joining=traffic(arm,station-18,0,.van,0)
            let turn=g.junction(joining,target)
            joining=traffic(arm,station-turn.hold-0.2,0,.van,0)
            joining.turn=turn
            var through=traffic(inbound,w.roads[inbound.id].meters-60,28,.truck,band)
            through.turn=g.junction(through,exit)
            g.traffic=[joining,through]
            g.updateTraffic(1/60)
            check(g.traffic[0].yielding==yields,"Barnsley • "+label)
            var gap=Float.infinity
            for _ in 0..<780 {
                g.updateTraffic(1/60)
                gap=min(gap,-g.traffic[0].box.penetration(g.traffic[1].box))
            }
            let car=g.traffic[0],main=g.traffic[1]
            check(car.ref==target && car.s>15 && main.ref==exit && main.s>15 && gap>0.20,
                  "Barnsley • both drivers clear with \(gap) m clearance • "+label)
        }
        encounter("left merge clears the southbound outer lane",north,north.flipped,south,0,false)
        encounter("left merge clears the southbound inner lane",north,north.flipped,south,1,false)
        // The wide truck's swept footprint is too close on this bend.
        encounter("left merge gives way to an inner-lane truck on the bend",north,south.flipped,north,1,true)
        encounter("left merge gives way to the receiving lane",north,south.flipped,north,0,true)
        encounter("right turn across the motorway gives way",south,south.flipped,north,0,true)
        encounter("left merge gives way to a crossing motorway exit",north,north.flipped,arm.flipped,0,true)

        reset()
        var joining=traffic(arm,station-18,6,.van,0)
        joining.turn=g.junction(joining,north)
        var stopped=traffic(north,18,0,.van,0)
        stopped.stun=9
        g.traffic=[joining,stopped]
        var gap=Float.infinity
        for _ in 0..<480 {
            g.updateTraffic(1/60)
            gap=min(gap,-g.traffic[0].box.penetration(g.traffic[1].box))
        }
        let follower=g.traffic[0]
        check(follower.ref==north && follower.speed<0.20 && gap>0.20,
              "Barnsley • downstream queue stays clear by \(gap) m")
    }
}
