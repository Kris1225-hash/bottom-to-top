import Foundation
import simd

enum SellerLifeTests {
    struct Failure:Error,CustomStringConvertible {let description:String}

    private static func check(_ result:Bool,_ because:String)throws {
        if !result {throw Failure(description:because)}
    }

    static func run(_ atlas:Catalog)throws {
        let places=atlas.paperPlaces
        let kiosks=places.filter{$0.kind == .kiosk}
        try check(kiosks.count==8 && places.count==50,"paper atlas has the complete roadside network")
        let at=SellerLife.Activity.skim(0),open=SellerLife.Activity.skim(1),end=SellerLife.Activity.skim(2.5)
        try check(at.raise==0 && at.reach==0 && open.fold==1 && open.bend>0.36 &&
                  end.fold==0 && end.reach==0,"both hands lift, unfold, close and put the paper away inside a real stop")
        let vendorAt=SellerLife.Activity.square(1.48,looking:0)
        let vendorEnd=SellerLife.Activity.square(4,looking:0)
        try check(vendorAt.reach>0.99 && vendorEnd.reach==0,"stacking makes a measured motion and restores the resting pose")

        var anyStop:Walker?,anyPaper:PaperPlace?
        for site in kiosks {
            let neutral=SellerLife.vendor(site,clock:0,customer:nil)!
            for i in 0...120 {
                let customer=i.isMultiple(of:2) ? site.stand+right(dir(site.yaw))*0.8:nil
                let v=SellerLife.vendor(site,clock:Float(i)*0.18,customer:customer)!
                let delta=xz(v.p)-site.p
                try check(((-0.15)...(-0.05)).contains(dot(delta,right(dir(site.yaw)))) &&
                          abs(dot(delta,dir(site.yaw))+0.305)<0.002 &&
                          abs(v.p.y-site.h-SellerLife.stallFloor-0.006)<0.003,
                          "operator stays on the artist's kitchen floor at kiosk \(site.id)")
            }
            try check(SellerLife.vendor(site,clock:0,customer:site.stand+right(dir(site.yaw))*0.8)!.glance>neutral.glance+0.12,
                      "operator acknowledges someone waiting at the right of the hatch")
            let corridors=nearby(atlas,site)
            try check(!corridors.isEmpty,"no eligible ordinary walking line near kiosk \(site.id)")
            print("kiosk \(site.id) • \(corridors.count) safe sidewalk poses, nearest \(corridors.map{distance($0.p,site.p)}.min() ?? 0) m")
            if let w=corridors.first {
                anyStop=w;anyPaper=site
            }
        }
        guard var w=anyStop,let p=anyPaper else {throw Failure(description:"no geometry fixture")}
        w.timer = -1.33
        let choose:([Walker])->SellerLife.Reader?={SellerLife.reader(atlas,places:[p],people:$0,eye:p.p)}
        try check(choose([w])?.walker==0,"an ordinary safe pause produces one live reader")
        try check(choose([w,w])?.walker==0,"two equal candidates make one reading pose")
        try check(SellerLife.reader(atlas,places:[p],people:[w],eye:p.p,excluding:{_ in true})==nil,
                  "other live dialogue takes precedence")
        var moving=w
        moving.timer = 0.40
        try check(choose([moving])==nil,"a walker in motion continues ordinary gait")
        moving=w;moving.kerb=Kerb(sign:1)
        try check(choose([moving])==nil,"a walker waiting at the kerb stays attentive")
        moving=w;moving.panic=0.25
        try check(choose([moving])==nil,"startled walkers take no reading role")
        moving=w;moving.p=p.p
        try check(choose([moving])==nil,"a malformed walker cannot be posed inside the kiosk")
        try check(SellerLife.localPlaces(places,eye:V2(9999,9999)).isEmpty,"no work far from the paper route")
        try replay(atlas,kiosks)
    }

    private static func nearby(_ atlas:Catalog,_ site:PaperPlace)->[Walker] {
        let maximum=SellerLife.readingReach(site)
        let tile=Tile(site.p)
        let near=Set((-1...1).flatMap{ x in (-1...1).flatMap{ z in
            (atlas.world.drawing[tile.offset(x,z)] ?? []).map(\.id)
        }})
        var safe=[Walker]()
        for id in near.sorted() {
            let road=atlas.world.roads[id]
            if road.ring || road.style == .motorway || road.style == .trail || road.meters<32 {continue}
            for sign:Float in [-1,1] {
                for verge:Float in [0.86,1.48,2.01] {
                    let side=sign*(road.style.width*0.5+verge)
                    for along in stride(from:Float(13),to:road.meters-12,by:0.85) {
                        let q=road.sample(along,offset:side)
                        if distance_squared(q.p,site.p)>=sq(maximum) {continue}
                        let w=Walker(ref:LaneRef(id:id),s:along,p:q.p,yaw:yawOf(q.f),phase:0.37,
                                     pace:1.21,timer:-1.16,clothing:31,side:side,height:1.02)
                        if SellerLife.takesCopy(w,site),SellerLife.clearRest(atlas,site,w.p,w.yaw) {
                            safe.append(w)
                        }
                    }
                }
            }
        }
        return safe
    }

    private static func replay(_ atlas:Catalog,_ kiosks:[PaperPlace])throws {
        let folder=URL(fileURLWithPath:"Build/SellerLifeQA")
        var pop=0,sites=0,visits=0
        let encoder=JSONEncoder()
        encoder.outputFormatting=[.sortedKeys]
        for place in kiosks {
            let a=Game(atlas,SaveBank(folder)),b=Game(atlas,SaveBank(folder))
            for game in [a,b] {
                game.automatic=false
                game.state.pos=place.stand
                game.state.yaw=place.yaw+pi
                game.state.clock=17
            }
            let near=SellerLife.localPlaces(atlas.paperPlaces,eye:place.p)
            var seen=false,previous=false
            for _ in 0..<60*84 {
                a.step(1/60,Control())
                b.step(1/60,Control())
                let actor=SellerLife.reader(atlas,places:near,people:a.people,eye:place.p)
                if let actor {
                    let w=a.people[actor.walker]
                    try check(w.strideSpeed==0 && w.timer<0,"the selected body is really standing still")
                    seen=true
                    if !previous {
                        visits+=1
                        print("reading near \(actor.place) • clock \(a.state.clock) • \(w.p) yaw \(w.yaw)")
                    }
                }
                previous=actor != nil
                pop=max(pop,a.people.count)
            }
            if seen {sites+=1}
            try check(try encoder.encode(a.state)==encoder.encode(b.state),
                      "reading is an observation of the normal replay at \(place.id)")
            let walkA=a.people.map{[$0.p.x,$0.p.y,$0.yaw,$0.phase,$0.timer]}
            let walkB=b.people.map{[$0.p.x,$0.p.y,$0.yaw,$0.phase,$0.timer]}
            try check(walkA==walkB &&
                      a.traffic.map{[$0.p.x,$0.p.y,$0.speed]}==b.traffic.map{[$0.p.x,$0.p.y,$0.speed]},
                      "reader does not perturb real walking or traffic")
        }
        try check(sites>=3 && visits>=4,"native scenes actually produce readers")
        print("PASS • \(visits) live reading stops across \(sites) of eight kiosks • \(pop) max ordinary walkers • no replay change")
    }
}
