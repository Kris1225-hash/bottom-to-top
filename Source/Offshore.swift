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
    func offshore(isles:Bool=false) {
        let kinds:[String:Feature] = ["pier":.pier,"crane":.crane,"works":.works,"city":.city,
            "castle":.castle,"lighthouse":.lighthouse,"tower":.tower,"warehouse":.warehouse,
            "pub":.pub,"chapel":.chapel,"keepTower":.keepTower,"windmill":.windmill,"cottage":.cottage,"mill":.mill]
        for d in world.districts where Scilly.owns(d.origin)==isles {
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
            let sign=isles ? "STRAND AUTO":d.id=="orkney" ? "FIRTH AUTO":"COAST AUTO"
            mark(d.key("shop"),.garage,sign,shop,yaw)
            lot(.garage,shop-dir(yaw)*10,yaw,V3(15,5,8),sign)
            if isles {
                mark(d.key("job"),.job,"Petal to the metal",a+d.jobStart,pi,12)
                mark(d.key("A"),.drop,"Telegraph flowers",d.position(d.jobGateA)+V2(-20,12),pi,12)
                mark(d.key("B"),.drop,"Pelistry glasshouse",d.position(d.jobGateB)+V2(8,1),-pi*0.5,12)
                mark(d.key("end"),.drop,"Air freight counter",a+d.jobEnd,pi,12)
            }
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
    if Scilly.owns(p) {return Scilly.coast(p)}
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

// All islands use the same sea plane. The narrows are scenery and water,
// so the road graph cannot silently route a car along the seabed.
enum Scilly {
    static let centre=V2(-22200,1080)
    @inline(__always) static func owns(_ p:V2)->Bool {p.x < -18600}
    static func coast(_ p:V2)->Float {
        let q=p-centre
        // Approximate a beach's signed distance in metres near the edge.
        // Smooth the unions so a dune keeps its profile between lobes.
        func bay(_ x:Float,_ z:Float,_ a:Float,_ b:Float)->Float {
            let v=(q-V2(x,z))/V2(a,b)
            return (1-length(v))*min(a,b)
        }
        func join(_ a:Float,_ b:Float,_ k:Float=39)->Float {
            let h=max(0,k-abs(a-b))
            return max(a,b)+h*h*(0.25/k)
        }
        var land:Float = -3100
        if q.x > -580 && q.x<1690 && q.y > -814 && q.y<1650 {
            // Hugh Town links Star Fort to the eastern half of St Mary's.
            let neck=bay(103,-44,294,117)
            land=join(bay(-192,-103,253,218),neck)
            land=join(land,bay(829,410,638,848))
            land=join(land,bay(804,1010,412,412))
            land=join(land,bay(1052,-264,363,334))
            land=join(land,bay(1097,-427,479,268))
            land=join(land,bay(435,-255,162,372))
            land=join(land,bay(515,-14,211,220))
            land=join(land,bay(662,1141,185,245))
            land=min(land,-bay(630,-524,87,264),-bay(317,481,62,105))
            land=min(land,-bay(1446,576,212,160),-bay(61,177,225,111))
        }
        // Off-islands with their own outlines, coves and tidal shingle.
        if q.x<360 && q.y>446 {
            var garden=join(bay(-482,1812,326,648),bay(-294,1446,339,281))
            garden=min(garden,-bay(-172,1853,168,242))
            land=max(land,garden,bay(-1177,1836,243,461),bay(-968,1378,171,206))
            land=max(land,bay(-757,854,82,167),bay(-139,767,171,110))
        }
        if q.x<526 && q.y<10 {
            let agnes=join(bay(-1370,-828,319,251),bay(-1094,-739,162,136))
            let gugh=bay(-826,-647,94,197)
            land=max(land,agnes,gugh,bay(-1688,-1121,91,79),bay(-631,-259,36,44))
        }
        if q.y>1460 {
            let north=join(bay(865,2116,643,191),bay(1320,2240,394,193))
            land=max(land,north,bay(1882,1876,125,133),bay(1910,1450,139,146))
        }
        return land+5.4*sin(q.x*0.052+q.y*0.023)+4.2*sin(q.y*0.069-q.x*0.017)+1.64*cos(q.y*0.138+q.x*0.154)
    }
}

// Coordinates in the St Mary's chart. The tarmac and the fence use the
// same level and extents as the parked, turning and departing aircraft.
enum IslandStrip {
    static let h:Float=20.31
    static let centre=V2(1095,-524)
    static let limits=OBB(Scilly.centre+centre,V2(632,104))
    static let outcrop=OBB(Scilly.centre+V2(969,-449),V2(78,59))
    static let threshold=Scilly.centre+V2(960,-488)
    static let watch=Scilly.centre+V2(936,-451)
    static let sock=Scilly.centre+V2(834,-512)
    static let spans=[(V2(779,-472),V2(1411,-472)),(V2(1411,-472),V2(1411,-576)),
                      (V2(1411,-576),V2(779,-576)),(V2(779,-576),V2(779,-472))]
    static func clear(_ box:OBB)->Bool {
        guard Scilly.owns(box.p) else {return false}
        return limits.distanceTo(box.p)<length(box.half)+2 || outcrop.distanceTo(box.p)<length(box.half)
    }
    static func ground(_ p:V2,_ original:Float,_ edge:Float)->Float {
        let gap=limits.distanceTo(p)
        if gap>48 {return original}
        // The public room west of the control tower overlooks the apron.
        let flat=1-ease(4,44,gap)
        let clear=ease(4,11,edge)
        return mix(original,h-0.086,flat*clear)
    }
    static func fence(_ fn:(V2,V2)->Void){
        for (a,b) in spans {
            let cuts=Int(ceil(distance(a,b)/8))
            for i in 0..<cuts {
                fn(Scilly.centre+lerp(a,b,Float(i)/Float(cuts)),
                   Scilly.centre+lerp(a,b,Float(i+1)/Float(cuts)))
            }
        }
    }
}

extension Site {
    var cargoOffice:Bool {id=="scilly/job" || id=="scilly/end"}
    var till:V2 {p-dir(yaw)*1.49}
    var cart:V2 {till+right(dir(yaw))*(-2.86)+dir(yaw)*0.717}
    var officeWall:OBB {OBB(till-dir(yaw)*2.117,V2(7.2,4.371),yaw)}
}
