import Foundation
import simd

// Vane's duplicate uses the same *display* plate as Jo's car. It has an
// independent identity in the save, pursuit and parking data. Traffic cars
// start at 10000, fixed fleet IDs are below 1000.
enum Vane {
    static let job=16, clone=9601, pool=9602
    static let start="double",lane="tailOut",target="transporter"
    static let slip="dispatch",winch="locker",car="doubleCar",finish="bev"
    static let west="saxon",north="westGrid"
    static let title="Double parked"
}

struct TowPath {
    let from:Float,end:Float
    let yard:V2,f:V2
    var metres:Float {end-from}
    var release:V2 {yard-f*10.32}
    func at(_ x:Float,_ z:Float)->V2 {yard+right(f)*x+f*z}
    init(_ w:Network) {
        from=w.place("bicester",49).s
        let bay=w.place("bottled",126,-14.6)
        end=bay.s;yard=bay.p;f=bay.f
    }
    func point(_ w:Network,_ d:Float)->V2 {
        let along=from+d
        let a=w.sample(w.main,along)
        if end-along>27 {return a.p}
        // Leave the road through the gap in the buildings. The final
        // tangent is parallel to the bed so the Midge can roll straight.
        let curb=yard+f*(along-end)
        return lerp(a.p,curb,ease(end-27,end-2,along))
    }
    func pose(_ w:Network,_ d:Float)->TowVehicle {
        let t=clamp(d,0,metres)
        return TowVehicle(p:point(w,t),f:unit(point(w,t+0.67)-point(w,t-0.67)))
    }
}
struct TowVehicle {
    let p,f:V2
    var yaw:Float {yawOf(f)}
    var body:OBB {OBB(p,V2(2.34,7.2),yaw)}
}

extension Catalog {
    func installVane(){
        let from=world.place("bicester",-3,-13.8),approach=world.place("bicester",11,-2.2)
        let end=world.place("h5n",110,-13.5)
        // Append after populating to preserve the full original parking
        // sequence. The truck marker and unloaded car are moving targets.
        mark(Vane.start,.job,Vane.title,from.p,yawOf(from.f),Vane.job)
        mark(Vane.lane,.board,"A4421 north",approach.p,yawOf(approach.f),Vane.job)
        mark(Vane.target,.board,"Vane Recovery",haul.yard,yawOf(haul.f),Vane.job)
        mark(Vane.slip,.board,"Take the carbon copy",haul.at(-2.07,1.54),yawOf(haul.f),Vane.job)
        mark(Vane.winch,.board,"Use the winch",haul.at(2.05,-2.35),yawOf(haul.f),Vane.job)
        mark(Vane.car,.board,"BT 06 TOP",haul.release,yawOf(haul.f),Vane.job)
        mark(Vane.west,.board,"Saxon   /   V4",world.nodes["park0"]!,0,Vane.job)
        mark(Vane.north,.board,"V4 north   /   H5",world.nodes["park3"]!,0,Vane.job)
        mark(Vane.finish,.drop,"Bev   /   V6",end.p,yawOf(end.f),Vane.job)
    }
}

// Work in the road's local frame. Keep the whole swept volume of the
// car and ramp open, plus the sight lines from the pavement and the cab.
struct RecoveryLot {
    struct Fixture {
        enum Kind:String {case dayoffice,yardstock,skip,pallet,rail,post}
        let kind:Kind,p:V2,size:V3,yaw:Float,colour:Int
        init(_ kind:Kind,_ x:Float,_ z:Float,_ size:V3,_ yaw:Float=0,_ colour:Int=0x304e62) {
            self.kind=kind;self.p=V2(x,z);self.size=size;self.yaw=yaw;self.colour=colour
        }
    }
    let depot:Bool
    let mid,f:V2
    let floor:Float
    let stock:[Fixture]
    var yaw:Float {yawOf(f)}
    var left:Float {depot ? -11.4:-8.6}
    var rightEdge:Float {depot ? 6.75:3.5}
    var back:Float {depot ? -18.45:-7.42}
    var forward:Float {depot ? 6.30:6.11}
    func point(_ x:Float,_ z:Float)->V2 {mid+right(f)*x+f*z}
    func shape(_ item:Fixture)->OBB {
        OBB(point(item.p.x,item.p.y),xz(item.size),yaw+item.yaw)
    }
    init(_ c:Catalog,_ depot:Bool) {
        self.depot=depot
        let bev=c.site(Vane.finish)
        let pos=depot ? c.haul.yard:bev.p
        let along=depot ? c.haul.f:dir(bev.yaw)
        mid=pos;f=along
        // Do not float props over the grass mesh. Grade the two concrete
        // aprons and register the top in the same table the wheels use.
        var base=c.contactY(pos)
        let across=right(along)
        for i in 0...8 {
            let x=depot ? mix(-11.4,6.75,Float(i)/8):mix(-8.6,3.5,Float(i)/8)
            for j in 0...10 {
                let z=depot ? mix(-18.45,6.3,Float(j)*0.1):mix(-7.42,6.11,Float(j)*0.1)
                let p=pos+along*z+across*x
                base=max(base,c.groundMesh(p))
            }
        }
        floor=base+0.022
        if depot {
            stock=[
                Fixture(.dayoffice,-8.84,2.32,V3(5.6,3.45,2.7),pi*0.5,0x853d32),
                Fixture(.yardstock,-9.42,-3.15,V3(3.60,2.32,1.56),pi*0.5,0xa14f30),
                Fixture(.skip,-9.24,-14.08,V3(3.90,1.47,2.09),pi*0.5,0xcd8837),
                Fixture(.pallet,-9.27,-10.44,V3(1.72,1.45,1.33),-0.18),
                Fixture(.rail,-11.13,-6.0,V3(23.92,1.82,0.19),pi*0.5),
                Fixture(.rail,-2.48,-18.10,V3(17.25,1.82,0.19)),
                Fixture(.rail,-2.63,6.01,V3(16.94,1.82,0.19),pi),
                Fixture(.post,5.86,5.82,V3(0.32,4.72,0.32),pi),
                Fixture(.post,6.03,-17.87,V3(0.32,4.72,0.32))]
        } else {
            stock=[
                Fixture(.rail,-8.29,-0.78,V3(12.6,1.21,0.21),pi*0.5),
                Fixture(.yardstock,-6.91,-3.88,V3(3.60,2.32,1.56),pi*0.5,0x257a7c),
                Fixture(.rail,-3.00,5.6,V3(10.54,1.25,0.22),pi)]
        }
    }
    func install(_ c:Catalog) {
        func corner(_ x:Float,_ z:Float)->V3 {v3(point(x,z),floor)}
        c.install(Forecourt(a:corner(left,back),b:corner(left,forward),c:corner(rightEdge,forward),d:corner(rightEdge,back),
                            f:f,width:rightEdge-left,left:forward-back,rightDepth:forward-back,
                            stone:depot ? 0x656264:0x85817b,capLeft:true,capRight:true,capEnd:true),Tile(mid))
        for item in stock {
            let box=shape(item)
            c.reserve(box)
            // The cabin is a solid building. Its opaque exterior must stop
            // the chase camera and give Jo real cover from the patrol.
            c.addWall(box,item.size.y,floor,13,solid:item.kind == .dayoffice)
        }
    }
}
