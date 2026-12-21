import Foundation
import simd

// These coordinates are east/north relative to the shop floor. The local
// +Z face of the Blender scene faces south, onto Sheffield's River Street.
struct MeltShop {
    static let center=V2(4703,13580)
    static let console=center+V2(0,-3.35)
    static let operate=center+V2(0,-4.98)
    static let door=center+V2(0,-14.9)
    static func inside(_ p:V2)->Bool {let d=abs(p-center);return d.x<15 && d.y<13}
    static func atPanel(_ p:V2)->Bool {
        let d=p-console
        return abs(d.x)<1.65 && d.y < -0.57 && d.y > -2.72
    }
    static func bay(_ p:V2)->Bool {
        let d=p-center
        return abs(d.x)<9.5 && d.y >= -2.04 && d.y<12
    }
    let level:Float
    var origin:V3 {v3(Self.center,level)}
}
extension Catalog {
    func addKelham(_ shop:Lot) {
        kelham=MeltShop(level:shop.height+0.075)
        // Cars stop at the threshold. People can walk up to the operator's
        // booth and along the full cross-gallery behind the safety rail.
        addWall(shop.body,10.4,kelham.level,3)
        func block(_ x0:Float,_ x1:Float,_ z0:Float,_ z1:Float,_ h:Float=10.6) {
            let q=V2(x0+x1,z0+z1)*0.5+shop.p
            addWall(OBB(q,V2(x1-x0,z1-z0)),h,kelham.level)
        }
        block(-15,-4.5,-13,-12.37)
        block(4.5,15,-13,-12.37)
        block(-15,-9.86,-13,13)
        block(9.86,15,-13,13)
        block(-10,10,-2.10,13,1.23)
        block(-1.1,1.1,-3.8,-2.90,1.21)
    }
}
