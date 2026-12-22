import Foundation
import simd

// 32 bytes; Metal uses the same layout in World.metal.
struct Vertex {
    var pos:V3
    var normal:SIMD4<Int16>
    var tint:SIMD4<UInt8>
    var mat:UInt32
    @inline(__always) init(_ p:V3,_ n:V3,_ c:V3,_ m:UInt32,_ ao:Float=1) {
        pos=p
        let normalised=length_squared(n)>1.001 ? unit(n):n
        normal=SIMD4(Int16(normalised.x*32000),Int16(normalised.y*32000),Int16(normalised.z*32000),Int16(clamp(ao,0,1)*32000))
        let k=simd_clamp(c*255,V3.zero,V3(repeating:255))
        tint=SIMD4(UInt8(k.x),UInt8(k.y),UInt8(k.z),255)
        mat=m
    }
}
enum Paint:UInt32 {
    case matte=0,road,field,water,window,auto,lamp,tail,paint,leaf,metal,rubber,roof,office,beacon,trim,contact,mark,glow,sign,gravel,stone,grass,sand,police,lit,screen,windscreen,paving,crag,belisha,mirror,instrument
    // Renderer-only surface classes. Blender batches keep the original
    // material and colour role so old packs remain byte-compatible.
    case limewash=33,harling,redBrick,graniteBlock,gritstone,flagstone,encaustic,quayStone,complexion,bark,crown,neon,lightbox,reflectiveInk,millFloor,rotorWash,penny,canal,silver
}
struct Basis {
    var p:V3
    var x:V3
    var y:V3
    var z:V3
    static let identity=Basis(.zero,0)
    init(_ p:V3,_ yaw:Float=0,_ pitch:Float=0,_ roll:Float=0) {
        self.p=p
        let right=V3(cos(yaw),0,-sin(yaw)),forwards=V3(sin(yaw),0,cos(yaw))
        let above=up*cos(pitch)-forwards*sin(pitch)
        x=right*cos(roll)+above*sin(roll)
        y=above*cos(roll)-right*sin(roll)
        z=forwards*cos(pitch)+up*sin(pitch)
    }
    init(p:V3,x:V3,y:V3,z:V3){self.p=p;self.x=x;self.y=y;self.z=z}
    @inline(__always) func at(_ q:V3)->V3 {p+x*q.x+y*q.y+z*q.z}
    @inline(__always) func rotate(_ q:V3)->V3 {x*q.x+y*q.y+z*q.z}
    func moved(_ pos:V3,_ yaw:Float=0,_ pitch:Float=0,_ roll:Float=0)->Basis {
        let r=Basis(pos,yaw,pitch,roll)
        return Basis(p:at(pos),x:rotate(r.x),y:rotate(r.y),z:rotate(r.z))
    }
}
struct Label3D {
    let text:String
    let pos:V3
    let f,top:V3
    let size:V2
    let color:Int
    let bg:Int
    var highway:Bool=false
}
let ringTables:[[V2]] = (0...40).map {n in
    (0...max(2,n)).map{dir(Float($0)*tau/Float(max(2,n)))}
}
struct PastureAnimal {
    let root:Basis
    let phase:Float
    let paint:Int
}
final class Mesh {
    // The transient actor batch owns this choice. Static batches use the
    // standard fabric and never reach into the running simulation.
    var joRig=RigOut()
    var joFitting:Float?
    var v=[Vertex]()
    var labels=[Label3D]()
    var lamps=[V3]()
    var fittings=[TurningPart]()
    var flock=[PastureAnimal]()
    var t=Basis.identity
    var lod=0
    var eyeForPortraits:V3?
    var count:Int {v.count}
    init(_ capacity:Int=0){v.reserveCapacity(capacity)}
    @inline(__always) func tri(_ a:V3,_ b:V3,_ c:V3,_ color:V3,_ m:Paint = .matte,normal:V3?=nil){
        let n=normal ?? unit(cross(b-a,c-a))
        v.append(Vertex(a,n,color,m.rawValue))
        v.append(Vertex(b,n,color,m.rawValue))
        v.append(Vertex(c,n,color,m.rawValue))
    }
    @inline(__always) func quad(_ a:V3,_ b:V3,_ c:V3,_ d:V3,_ color:V3,_ m:Paint = .matte,normal:V3?=nil){
        let n=normal ?? unit(cross(b-a,c-a))
        let va=Vertex(a,n,color,m.rawValue),vc=Vertex(c,n,color,m.rawValue)
        v.append(va);v.append(Vertex(b,n,color,m.rawValue));v.append(vc)
        v.append(va);v.append(vc);v.append(Vertex(d,n,color,m.rawValue))
    }
    func facet(_ a:V3,_ b:V3,_ c:V3,_ colA:V3,_ colB:V3,_ colC:V3,_ m:Paint){
        var n=unit(cross(b-a,c-a)); if n.y<0 {n = -n}
        v.append(Vertex(a,n,colA,m.rawValue))
        v.append(Vertex(b,n,colB,m.rawValue))
        v.append(Vertex(c,n,colC,m.rawValue))
    }
    func panel(_ a:V3,_ b:V3,_ c:V3,_ d:V3,_ color:V3,_ m:Paint = .matte) {
        quad(t.at(a),t.at(b),t.at(c),t.at(d),color,m)
    }
    func box(_ p:V3,_ size:V3,_ color:V3,_ m:Paint = .matte,base:Bool=true) {
        block(t.at(p),t.x*(size.x*0.5),t.y*(size.y*0.5),t.z*(size.z*0.5),color,m,base:base)
    }
    @inline(__always) func block(_ p:V3,_ x:V3,_ y:V3,_ z:V3,_ c:V3,_ m:Paint = .matte,base:Bool=true) {
        let a=p-x-y-z,b=p+x-y-z,d=p-x+y-z,e=p+x+y-z
        let f=p-x-y+z,g=p+x-y+z,h=p-x+y+z,i=p+x+y+z
        quad(a,d,e,b,c,m)
        quad(f,g,i,h,c,m)
        quad(a,f,h,d,c,m)
        quad(b,e,i,g,c,m)
        quad(d,h,i,e,c,m)
        if base {quad(a,b,g,f,c*0.82,m)}
    }
    func beam(_ a:V3,_ b:V3,_ width:Float,_ color:V3,_ m:Paint = .matte,_ depth:Float?=nil) {
        segment(t.at(a),t.at(b),width,color,m,depth)
    }
    func segment(_ a:V3,_ b:V3,_ width:Float,_ color:V3,_ m:Paint = .matte,_ depth:Float?=nil) {
        let h=(b-a)*0.5,f=unit(h)
        let r=unit(cross(abs(f.y)>0.97 ? V3(0,0,1):up,f)),above=cross(f,r)
        block((a+b)*0.5,r*(width*0.5),above*((depth ?? width)*0.5),h,color,m)
    }
    func cylinder(_ center:V3,_ radius:Float,_ height:Float,_ color:V3,_ sides:Int=10,_ m:Paint = .matte,top:Float?=nil,cap:Bool=true) {
        let a=t.at(center)-t.y*height*0.5,b=a+t.y*height
        tube(a,b,t.x,t.z,radius,top ?? radius,color,sides,m,cap)
    }
    func axle(_ center:V3,_ radius:Float,_ width:Float,_ color:V3,_ sides:Int=12,_ m:Paint = .matte,cap:Bool=true) {
        let a=t.at(center)-t.x*width*0.5
        tube(a,a+t.x*width,t.z,t.y,radius,radius,color,sides,m,cap)
    }
    func tube(_ a:V3,_ b:V3,_ x:V3,_ z:V3,_ r0:Float,_ r1:Float,_ color:V3,_ n:Int,_ m:Paint,_ cap:Bool) {
        let ring=ringTables[n]
        var last=z
        let axis=unit(b-a)
        for j in 1...n {
            let f=ring[j]
            let next=x*f.x+z*f.y
            let u=a+last*r0,v=a+next*r0,w=b+next*r1,q=b+last*r1
            if r1<=0.001 {tri(u,v,b,color,m)}
            else {
                quad(u,v,w,q,color,m)
                if cap {tri(b,q,w,color,m,normal:axis)}
            }
            if cap {tri(a,v,u,color,m,normal:-axis)}
            last=next
        }
    }
    func crown(_ center:V3,_ radii:V3,_ color:V3,_ sides:Int=7,_ m:Paint = .leaf) {
        let ring=ringTables[sides]
        let c=t.at(center),x=t.x*radii.x,y=t.y*radii.y,z=t.z*radii.z
        let a=c-y*0.83,b=c+y
        for j in 0..<sides {
            let l=ring[j],r=ring[j+1]
            let pl=x*l.x+z*l.y,pr=x*r.x+z*r.y
            let u=c+pl-y*0.18,v=c+pr-y*0.18
            let w=c+pr*0.73+y*0.58,q=c+pl*0.73+y*0.58
            tri(a,v,u,color*0.78,m)
            quad(u,v,w,q,color,m)
            tri(q,w,b,color*1.05,m)
        }
    }
    func label(_ s:String,_ at:V3,_ size:V2,_ color:Int=0xfff3d9,_ bg:Int=0x163238,back:Bool=false,highway:Bool=false){
        if s.isEmpty {return}
        labels.append(Label3D(text:s,pos:t.at(at),f:unit(t.z)*(back ? -1:1),top:unit(t.y),size:size,color:color,bg:bg,highway:highway))
    }
    func reset() {joFitting=nil;joRig=RigOut();eyeForPortraits=nil;v.removeAll(keepingCapacity:true);labels.removeAll(keepingCapacity:true);lamps.removeAll(keepingCapacity:true);fittings.removeAll(keepingCapacity:true);flock.removeAll(keepingCapacity:true);t = .identity}
}
