import Foundation
import simd

enum BiscuitLocation:String,Codable,CaseIterable {
    case plain,carrick

    var title:String {self == .plain ? "The quiet gap":"The tin at Carrickfergus"}
}

struct BiscuitSite {
    let location:BiscuitLocation
    let p:V2
    let yaw:Float
    let ground:Float
    let rise:Float

    var h:Float {ground+rise}
    var stand:V2 {p+dir(yaw)*(location == .plain ? 1.19:1.10)}
    var wall:OBB {OBB(p,V2(1.16,0.60),yaw)}
}

enum BiscuitSites {
    // The existing lintel between stones 7 and 8. The flat-sided chips
    // below it leave a clear, 1.3 m opening through the footprint.
    static let gap=V2(3863.2834,4730.842)
    static let gapYaw:Float=2.7719934
    static let ringCentre=V2(3858.226,4743.8965)
    static let castle=V2(-7241,11069)
    static let castleYaw:Float = -1.3
    static let plainTin=V2(3861.3384,4732.1255)
    static let carrickTin=castle+right(dir(castleYaw))*(-4)+dir(castleYaw)*18.83
    static let frictionWallType=16

    static let chips:[OBB]=[-0.96,0.96].enumerated().map {i,x in
        let f=dir(gapYaw),r=right(f)
        let point=gap+r*Float(x)+f*(i==0 ? -0.06:0.09)
        return OBB(point,V2(i==0 ? 0.62:0.59,i==0 ? 0.77:0.82),gapYaw)
    }

    static func places(_ c:Catalog)->[BiscuitSite] {
        let front=yawOf(gap-plainTin)
        var sites=[BiscuitSite(location:.plain,p:plainTin,yaw:front,ground:c.contactY(plainTin),rise:0.035)]
        if c.world.districts.contains(where:{$0.id=="antrim"}) {
            sites.append(BiscuitSite(location:.carrick,p:carrickTin,yaw:castleYaw,
                                    ground:c.contactY(carrickTin),rise:0.745))
        }
        return sites
    }

    static func install(_ sites:[BiscuitSite],in c:Catalog) {
        for (i,block) in chips.enumerated() {
            c.addWall(block,i==0 ? 0.58:0.52,c.contactY(block.p)-0.06,frictionWallType)
        }
        if let gate=sites.first(where:{$0.location == .carrick}) {
            c.addWall(gate.wall,gate.rise,gate.ground,frictionWallType)
        }
    }

    // One door-width patch. The fade begins a little outside the sill,
    // while the centre is genuinely quiet from either direction of entry.
    static func windGain(at p:V2)->Float {
        let delta=p-gap
        guard length_squared(delta)<sq(4) else {return 1}
        let f=dir(gapYaw)
        let across=abs(dot(delta,right(f)))
        let depth=abs(dot(delta,f)+0.05)
        let shelter=(1-ease(0.39,0.97,across))*(1-ease(0.33,1.20,depth))
        return 1-0.975*shelter
    }
}
