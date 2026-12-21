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

// Only the outside barrier of the relevant carriageway opens. Keep the
// centre divider, bridge rails and the opposite verge continuous.
struct MotorwayEntry {
    let mid:Float
    let side:Float
    let radius:Float
    let title:String
    func opens(_ from:Float,_ to:Float,_ bank:Float)->Bool {
        side==bank && to>mid-radius && from<mid+radius
    }
}

// Pallets and yard machinery have real footprints. Use the same surface
// triangles for footsteps, tyre contact, loading lines and plinth heights.
struct YardItem {
    let name:String
    let base:V3
    let yaw:Float
    let size:V3
    let paint:Int
    let title:String
    var body:OBB {OBB(xz(base),V2(size.x,size.z),yaw)}
}
extension Catalog {
    func industrialYards() {
        let origin=MeltShop.center
        // At River Street the shop floor is 1.47 m above the kerb.
        // Fix the kerb independently at each end of each concrete strip.
        let upper=kelham.level
        func crossSection(_ xx:Int)->[V3] {
            let x=Float(xx)
            let threshold=origin+V2(x,-32.5-0.057*x)
            let near=world.nearest(threshold,extended:true)
            let walk=world.surface(world.roads[near.id],near.section).walk
            let distance:Float=walk ? 2.33:0.23
            var lower:Float = -38,higher:Float = -26
            for _ in 0..<12 {
                let z=(higher+lower)*0.5
                if world.edgeDistance(origin+V2(x,z))<distance {lower=z} else {higher=z}
            }
            let kerb=higher
            let profile=(0...12).map{mix(kerb,-18,Float($0)/12)}+[-15,-13]
            let extra:[Float]=abs(xx)>=15 ? [-10,-6]:[]
            return (profile+extra).map{z in
                let p=origin+V2(x,z),edge=world.edgeDistance(p)
                setDetail(p)
                let lip=grade(p.y)+(walk ? 0.157:0.11)
                let ramp=mix(lip,upper,ease(-30,-17,z))
                let top=max(groundMesh(p),ground(p,edge))+0.042
                let y=z >= -13 ? upper:max(top,ramp)
                return v3(p,y)
            }
        }
        // Include the door and both loading areas. The narrow edge strips
        // at the return of each wing also cover the vertical retaining face.
        var a=crossSection(-29)
        for x in -28...31 {
            let b=crossSection(x)
            let n=min(a.count,b.count)-1
            for i in 0..<n {
                let left=x == -28 || x == -4
                let right=x == 31 || x == 5
                let palette=[0x777269,0x746e67,0x78726b,0x746f69]
                let col=abs(x)<5 ? 0x736b60:palette[(abs(x+28)/4+i/4)%4]
                let slab=Forecourt(a:a[i],b:a[i+1],c:b[i+1],d:b[i],f:V2(0,1),width:1,
                         left:a[i+1].z-a[i].z,rightDepth:b[i+1].z-b[i].z,
                         stone:col,capLeft:left,capRight:right,service:true)
                install(slab,Tile(xz(a[i])))
            }
            a=b
        }
        reserve(OBB(origin+V2(1,-22),V2(60,22)))
        var center=origin,angle:Float=0
        func pos(_ x:Float,_ z:Float)->V2 {center+dir(angle)*z+right(dir(angle))*x}
        func prop(_ name:String,_ x:Float,_ z:Float,_ yaw:Float=0,_ paint:Int=0xe9a52b,_ label:String="",_ width:Float=0) {
            let p=pos(x,z)
            let size:V3
            switch name {
            case "forklift":size=V3(1.46,2.34,3.94)
            case "weighhouse":size=V3(6.28,4.44,4.76)
            case "stillage":size=V3(2.84,1.96,2.2)
            case "skip":size=V3(3.88,1.47,2.08)
            case "pallet":size=V3(1.7,1.44,1.30)
            case "lamp":size=V3(0.44,6.8,0.44)
            case "wall":size=V3(width,1.63,0.56)
            case "planter":size=V3(1.88,0.43,1.88)
            default:return
            }
            let rotation=yaw+angle
            let f=dir(rotation),r=right(f)
            var top=contactY(p)
            for i:Float in [-0.5,0,0.5] {for j:Float in [-0.5,0.5] {
                top=max(top,contactY(p+f*(size.z*j)+r*(size.x*i)))
            }}
            let item=YardItem(name:name,base:v3(p,top+0.006),yaw:rotation,size:size,paint:paint,title:label)
            yards[Tile(p),default:[]].append(item)
            addWall(item.body,size.y,item.base.y)
            reserve(item.body)
        }
        prop("weighhouse",-21.3,-14.95,pi,0x125552,"DESPATCH")
        prop("stillage",-11.6,-15.51,pi*0.5)
        prop("stillage",-8.53,-15.3,pi*0.5+0.13)
        prop("pallet",-14.79,-15.39,-0.16)
        prop("forklift",9.2,-15.73,-2.22,0xf0ac25)
        prop("pallet",12.02,-15.06,-0.1)
        prop("pallet",14.12,-15.35,0.12)
        prop("skip",20,-15.37,-0.02,0x1e7873)
        prop("skip",24.62,-15.5,0.09,0xc26735)
        prop("stillage",26.22,-10.91,0.31)
        prop("pallet",-25.91,-9.42,0.06)
        prop("lamp",15.7,-17.31,pi)
        prop("lamp",-16.76,-17.82,pi)
        prop("wall",-28.62,-14.42,pi/2,0x8c4736,"",16.68)
        prop("wall",30.62,-14.42,pi/2,0x8c4736,"",16.68)
        prop("wall",-21.80,-6.33,0,0x8c4736,"",13.08)
        prop("wall",22.82,-6.33,0,0x8c4736,"",15.04)
        prop("planter",6.71,-31.60)
        // The breakers are rotated onto the tangent of the road in Leeds.
        // Provide a continuous apron up to the footway in front of the shed.
        let site=self.site("buyer")
        center=site.p;angle=site.yaw
        let outward=right(dir(angle))
        func row(_ i:Int)->[V3] {
            let z=Float(i)
            var lo:Float=0,hi:Float=12
            for _ in 0..<12 {
                let x=(lo+hi)*0.5
                if world.edgeDistance(pos(x,z))<0.25 {hi=x} else {lo=x}
            }
            return (0...8).map{j in
                let x=mix(-9.55,lo,Float(j)/8)
                let p=pos(x,z)
                setDetail(p)
                let y=max(groundMesh(p),ground(p,world.edgeDistance(p)))
                let lip=grade(p.y)+0.101
                return v3(p,j==8 ? lip:max(y+0.071,lip))
            }
        }
        var prev=row(11)
        for i in stride(from:10,through:-11,by:-1) {
            let next=row(i)
            for j in 0..<8 {
                install(Forecourt(a:prev[j],b:prev[j+1],c:next[j+1],d:next[j],f:outward,width:1,
                           left:distance(xz(prev[j+1]),xz(prev[j])),rightDepth:distance(xz(next[j+1]),xz(next[j])),
                           stone:0x726d65,capLeft:i==10,capRight:i == -11,service:true),Tile(xz(prev[j])))
            }
            prev=next
        }
        reserve(OBB(pos(-3,0),V2(13,22),angle))
        prop("skip",-7.5,7.92,pi/2,0xe4a832)
        prop("pallet",-7.96,4.18,0.14)
        prop("forklift",-7.85,-6.99,0.92,0xd86a37)
        prop("pallet",-6.43,-9.57,0)
        prop("lamp",-8.4,1.9,pi/2)
    }
}
