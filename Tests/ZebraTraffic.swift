import Foundation
import simd

extension TrafficTest {
    static func zebras(_ c:Catalog,_ expect:(Bool,String)->Void) {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/ZebraTests",isDirectory:true)))
        var trips=0,smallest:Float=100
        let dt:Float=1/60
        let crossings=c.zebras.values.sorted{$0.id<$1.id}
        expect(crossings.count>80,"missing crossing sites")
        for z in crossings {
            let r=c.world.roads[z.id]
            func arrival(_ reverse:Bool)->Traffic {
                let ref=LaneRef(id:z.id,reverse:reverse)
                let at=z.at(r,reverse)-30
                let t=g.carSample(ref,at)
                return Traffic(ref:ref,s:at,speed:10,wanted:1,p:t.p,yaw:yawOf(t.f),model:.van,color:0,lane:0)
            }
            func walker(_ reverse:Bool)->Walker {
                let ref=LaneRef(id:z.id,reverse:reverse)
                let along=z.at(r,reverse)
                let p=r.sample(along,reverse:reverse,offset:z.half+1.4)
                return Walker(ref:ref,s:along,p:p.p,yaw:yawOf(p.f),phase:0,pace:1.53,timer:20,clothing:1,side:z.half+1.4,height:1)
            }
            for reverse in [false,true] {
                g.fresh();g.automatic=false;g.crowdClock=300
                g.state.parked=[]
                g.state.pos=z.point(-z.half-2,-21)
                g.traffic=[arrival(false),arrival(true)]
                g.people=[walker(reverse)]
                var waited=false,stopped=false,cleared=false,safe=true,initialWait:Float=0
                for _ in 0..<920 {
                    g.updateTraffic(dt)
                    let w=g.people[0]
                    if let stage=w.kerb {
                        if !stage.crossing {waited=true;initialWait+=dt}
                        if g.traffic.allSatisfy({$0.speed<0.25}) {stopped=true}
                        if stage.crossing {
                            for car in g.traffic {
                                smallest=min(smallest,car.box.distanceTo(w.p))
                                if car.box.distanceTo(w.p)<1 {safe=false}
                            }
                        }
                    } else if waited && w.side<0 {
                        cleared=true
                        break
                    }
                }
                let name="\(z.town) \(z.id) reverse \(reverse)"
                expect(waited && initialWait>0.7 && cleared,"walk across at "+name)
                expect(stopped && safe,"both lanes clear at "+name)
                for _ in 0..<115 {g.updateTraffic(dt)}
                expect(g.traffic.allSatisfy{$0.speed>1.1},"moving again at "+name)
                trips+=1
            }
        }
        guard let example=crossings.first(where:{$0.town=="Truro"}) else {expect(false,"Truro zebras");return}
        let z=example,r=c.world.roads[z.id]
        g.fresh();g.automatic=false;g.crowdClock=300
        g.state.parked=[]
        g.state.pos=z.point(-z.half-0.53)
        let ref=LaneRef(id:z.id),u=g.carSample(ref,z.s-34)
        g.traffic=[Traffic(ref:ref,s:z.s-34,speed:12,wanted:1,p:u.p,yaw:yawOf(u.f),model:.coupe,color:0,lane:0)]
        for _ in 0..<255 {g.updateTraffic(dt)}
        expect(g.traffic[0].speed<0.1 && g.traffic[0].s<z.s-5,"player can request crossing from kerb")
        g.state.pos=z.point(z.half+2)
        for _ in 0..<192 {g.updateTraffic(dt)}
        expect(g.traffic[0].s>z.s+5,"player reached other pavement")
        g.traffic=[]
        let q=r.sample(z.s,offset:z.half+1.4)
        g.people=[Walker(ref:ref,s:z.s,p:q.p,yaw:yawOf(q.f),phase:0,pace:1.5,timer:20,clothing:2,side:z.half+1.4,height:1)]
        g.state.parked=[Parked(id:401,p:z.p,yaw:yawOf(q.f),model:.truck,color:0)]
        for _ in 0..<335 {g.updateTraffic(dt)}
        expect(g.people[0].kerb==nil && z.offset(g.people[0].p).x>z.half,"turn back at a blocked crossing")
        print(String(format:"%d real pedestrian crossings • two approaching vans each • minimum %.2f m human-to-car clearance",trips,smallest))
    }
}
