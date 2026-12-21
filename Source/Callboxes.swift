import Foundation
import simd

extension Site {
    var callBox:Bool {id.hasPrefix("call/")}
}

extension Catalog {
    // Install these last. A new phone must never renumber a parked car,
    // reroll a terrace or land on the escape line out of a forecourt.
    static let phoneStops=[
        ("shop0","Tin Can"),("toll","Truro"),("shop1","Red Soil"),("shop3","Milton Keynes"),
        ("shop4","Pit Lane"),("shop5","Northbound"),("shop6","Penrith"),("shop8","The Bothy"),
        ("shop9","Aviemore"),("broadcast","Wick")
    ]
    func installCallboxes() {
        let lizard=V2(-8,27)
        mark("call/lizard",.board,"Wick line  /  The Lizard",lizard+V2(0,-1.41),0)
        for (id,name) in Self.phoneStops {
            guard let i=lookup[id] else {continue}
            let host=markers[i]
            let road=world.nearest(host.p,extended:true)
            let f=host.type == .garage ? dir(host.yaw):right(road.f)*(road.side<0 ? 1:-1)
            let aim=yawOf(f),across=right(f)
            func room(_ base:V2)->Bool {
                let mat=base+f*1.44
                guard world.nearest(base,extended:true).edge>2.8,
                      world.nearest(mat,extended:true).edge>1,
                      world.edgeDistance(base)>3,world.floorY(mat)>0.21,
                      clearForFoot(base,1.36),clearForFoot(mat,1.09),
                      clearForFoot(base+f*2.13,0.54),
                      abs(contactY(base)-contactY(mat))<0.24,
                      !markers.contains(where:{distance_squared($0.p,mat)<sq($0.radius+0.9)}),
                      !vehicles.contains(where:{$0.box.distanceTo(base)<1.45 || $0.box.distanceTo(mat)<1.48}),
                      length_squared(countryCollision(base,0.91))+length_squared(countryCollision(mat,0.51))<0.00001 else {return false}
                return true
            }
            var spot:V2?
            options:for offset:Float in [7.28,8.52,9.92,11.48,14.26,17.45,20.72,25.21] {
                for gap:Float in [-1.5,-2.9,0.02,-4.3,-5.8,1.13] {
                    for sign:Float in [1,-1] {
                        let p=host.p+across*(offset*sign)+f*gap
                        if room(p) {spot=p;break options}
                    }
                }
            }
            if let p=spot {
                let size=V3(1.15,2.5,1.15)
                let h=contactY(p)
                lot(.phone,p,aim,size,solid:false,ground:h)
                addWall(OBB(p,V2(size.x,size.z),aim),size.y,h,12)
                mark("call/"+id,.board,"Wick line  /  "+name,p+f*1.44,aim+pi)
            }
        }
    }
}

extension Game {
    var nearestBox:Site? {
        let p=state.pos
        return catalog.markers.lazy.filter{$0.callBox && self.world.sameLand(p,$0.p)}.min {
            distance_squared(p,$0.p)<distance_squared(p,$1.p)
        }
    }
}
