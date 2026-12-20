import Foundation
import simd

extension Network {
    func createDistricts() {
        let roadStyles:[String:Surface]=["lane":.lane,"primary":.primary,"quay":.quay,"urban":.urban,"avenue":.avenue,"trail":.trail,"motorway":.motorway]
        for d in DistrictPlan.loadAll() {
            guard let i=ports.firstIndex(where:{$0.scene==d.port && !$0.installed}),
                  !districts.contains(where:{$0.id==d.id}),
                  d.ways.allSatisfy({roadStyles[$0.surface] != nil}) else {continue}
            ports[i].installed=true
            districts.append(d)
            for (id,p) in d.nodes {node(d.key(id),d.origin+p)}
            for way in d.ways {
                let names=way.keys.map(d.key)
                func tangent(_ i:Int)->V2 {
                    let prev=nodes[names[max(0,i-1)]]!,next=nodes[names[min(i+1,names.count-1)]]!
                    let p=nodes[names[i]]!
                    return unit(unit(p-prev)+unit(next-p))
                }
                for k in 1..<names.count {
                    curve(names[k-1],names[k],roadStyles[way.surface]!,way.code,tangent(k-1),tangent(k))
                }
            }
            for t in d.towns {towns.append(Town(name:t.title,p:d.position(t.key),radius:t.radius,kind:t.kind,node:d.key(t.key)))}
        }
    }
    @inline(__always) func district(_ p:V2)->DistrictPlan? {
        if p.x > -3500 {return nil}
        return districts.first{abs($0.origin.x-p.x)<2800 && abs($0.origin.y-p.y)<5300}
    }
    func sameLand(_ a:V2,_ b:V2)->Bool {
        if a.x > -3500 && b.x > -3500 {return true}
        return district(a)?.id == district(b)?.id
    }
    func crossing(_ site:String)->DistrictPlan? {districts.first{$0.port==site || $0.localPier==site}}
    func county(_ p:V2)->String {district(p)?.name ?? regions[regionID(p.y)].name}
}

extension Catalog {
    // Explicit lots take precedence over procedural streets. Mooring and job
    // coordinates refer to the same local datum as the roads.
    func offshore() {
        let kinds:[String:Feature] = ["pier":.pier,"crane":.crane,"works":.works,"city":.city,
            "castle":.castle,"lighthouse":.lighthouse,"tower":.tower,"warehouse":.warehouse,
            "pub":.pub,"chapel":.chapel,"keepTower":.keepTower,"windmill":.windmill,"cottage":.cottage,"mill":.mill]
        for d in world.districts {
            let a=d.origin
            mark(d.localPier,.port,d.departure,d.dock,yawOf(unit(d.localOffset)))
            for prop in d.lots {
                guard let feature=kinds[prop.kind] else {continue}
                lot(feature,a+prop.at,prop.yaw,prop.size,prop.sign ?? "",solid:feature != .pier,reservation:prop.reservation.map{a+$0})
            }
            for (i,card) in d.cards.enumerated() {
                mark(d.key("card\(i)"),.postcard,card.title,a+card.at)
                landmarks.append(Landmark(name:card.title,p:a+card.at,level:2))
            }
            let shop=a+d.shop
            let yaw=yawOf(unit(world.nearest(shop,extended:true).pos-shop))
            let sign=d.id=="orkney" ? "FIRTH AUTO":"COAST AUTO"
            mark(d.key("shop"),.garage,sign,shop,yaw)
            lot(.garage,shop-dir(yaw)*10,yaw,V3(15,5,8),sign)
            if let i=["antrim":8,"orkney":9][d.id] {
                mark(d.key("job"),.job,i==8 ? "Press run":"Between tides",a+d.jobStart,0,i)
                mark(d.key("A"),.record,i==8 ? "Whitehead coast":"Burray works",d.position(d.jobGateA),0,i)
                mark(d.key("B"),.record,i==8 ? "A8 uplands":"West beach",d.position(d.jobGateB),0,i)
                mark(d.key("end"),.drop,i==8 ? "Larne news desk":"Kirkwall harbour",a+d.jobEnd,0,i)
            }
            for v in d.cars {
                let model=Vehicle(rawValue:v.kind)!
                reserve(OBB(a+v.at,V2(model.width+2.2,model.length+2.5),v.yaw))
            }
        }
    }
    func districtMotors() {
        for d in world.districts {
            for v in d.cars {park(Vehicle(rawValue:v.kind)!,d.origin+v.at,v.yaw)}
        }
    }
}

// Independent coastlines. Positive distances point inland. The A961 rides a
// continuous deck over the gaps between South Ronaldsay, Burray and Mainland.
private let antrimCoast:[V2]=[
    V2(149,-640),V2(66,0),V2(40,187),V2(-12,412),V2(-113,603),V2(0,882),
    V2(-4,1090),V2(46,1333),V2(256,1507),V2(407,1760),V2(304,2000),
    V2(109,2200),V2(62,2406),V2(-54,2630),V2(15,2920),V2(-97,3110),V2(-78,3800)
]
private let isles:[(V2,V2)] = [
    (V2(134,303),V2(354,461)),(V2(205,1200),V2(277,337)),
    (V2(180,1809),V2(128,102)),(V2(-24,2154),V2(159,163)),
    (V2(-447,3420),V2(855,956))
]
func offshoreInlet(_ p:V2)->Float {
    if p.x < -11000 {
        let q=p-V2(-14900,32040)
        var border:Float = -2000
        for (o,r) in isles {
            let v=(q-o)/r
            let shore=(1-length(v))*min(r.x,r.y)
            border=max(border,shore)
        }
        return border+9*sin(q.y*0.058+q.x*0.017)+6*sin(q.x*0.052)
    }
    let q=p-V2(-7200,10200)
    var lo=0,hi=antrimCoast.count-1
    while lo+1<hi {let m=(lo+hi)/2;if q.y<antrimCoast[m].y {hi=m} else {lo=m}}
    let a=antrimCoast[lo],b=antrimCoast[hi]
    let edge=mix(a.x,b.x,sat((q.y-a.y)/(b.y-a.y)))+10*sin(q.y*0.03)+4*sin(q.y*0.072)
    return min(edge-q.x,1880+q.x,q.y+616,3740-q.y)
}
