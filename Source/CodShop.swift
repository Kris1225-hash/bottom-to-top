import Foundation
import simd

/// The east service road continues beneath the offices. The ground-floor
/// tenant stays open all night and the public way is open in both directions.
enum CodShop {
    static let site=V2(5882.217,8552.775)
    static let lo:Float=8551.6, hi:Float=8562.05
    static let opening=(hi+lo)/2
    static let booth=V2(5873.97,8547.72)
    static let counter=V2(5872.81,8547.72)
    static let floor:Float=14.972,soffit:Float=19.383
    static let south=OBB(V2(site.x,(8542.337+lo)/2),V2(16.478,lo-8542.337))
    static let pier=OBB(V2(site.x,(8563.213+hi)/2),V2(16.478,8563.213-hi))

    @inline(__always) static func near(_ p:V2)->Bool {
        abs(p.x-5889.5)<27 && abs(p.y-8553)<13.6
    }
    static func replaces(_ p:V2,_ kind:Feature)->Bool {
        (kind == .city || kind == .office) && distance_squared(site,p)<0.046
    }
    static func shelter(_ p:V3)->Bool {
        abs(p.x-site.x)<8.24 && abs(p.z-site.y)<10.44 && p.y<=soffit+0.08
    }
    static func blockedCamera(_ p:V3)->Bool {
        abs(p.x-site.x)<8.42 && abs(p.z-site.y)<10.64 && p.y>soffit-0.296 && p.y<25.36
    }
    static func height(_ x:Float)->Float {max(floor,15.183-max(0,x-5867.73)*0.015)}
    @inline(__always) static func surface(_ p:V2)->Float? {
        guard near(p),p.x>=5867.73,p.x<=5914,p.y>=8541.91,p.y<=8563.27,
              p.x<=5891 || p.y>=8551.037 else {return nil}
        return height(p.x)
    }
    static func install(_ c:Catalog) {
        c.addWall(south,10.38,floor,0,solid:true)
        c.addWall(pier,10.38,floor,0,solid:true)
        c.landmarks.append(Landmark(name:"Cod Shop",p:booth,level:2))
    }
}
