import Foundation
import simd

/// Two hulls meeting along a chalk line. All anchors are on the real
/// hull surfaces in art/Models/thrift.py. The painted numbers are read
/// in the same direction on both sides, including the port shear.
enum SeaThrift {
    typealias State=ThriftDay
    static func seen(_ s:Run)->State {
        if s.sale != nil {return .birthday}
        switch s.lotBook?.deal {
        case .clock:return .working
        case .away:return .padlocks
        case .saw:return .sawn
        case nil:return .birthday
        }
    }
    static func bob(_ seconds:Float)->Basis {
        let h=0.08+sin(seconds*0.796)*0.064+sin(seconds*1.71)*0.012
        return Basis(v3(FishQuay.boat,h),FishQuay.boatYaw+0.008*sin(seconds*0.45),
                     sin(seconds*0.96)*0.009,0.013*sin(seconds*1.41))
    }
    struct Sign {
        let title:String
        let pos:V3,up:V3,normal:V3
        let size:V2
        var forward:Bool {pos.z>0}
    }
    static let markings=[
        Sign(title:"SEA THRIFT",pos:V3(1.2838,1.4635,3.1966),up:V3(0.3126,0.9401,-0.136),
             normal:V3(0.9089,-0.2545,0.3303),size:V2(1.031,0.216)),
        Sign(title:"PQ 64",pos:V3(1.5135,0.5125,1.85),up:V3(0.1424,0.9891,0.0373),
             normal:V3(0.9569,-0.1472,0.2503),size:V2(1.086,0.436)),
        Sign(title:"FRONT",pos:V3(1.8087,1.0048,0.7344),up:V3(0.0888,0.9913,-0.097),
             normal:V3(0.9951,-0.084,0.052),size:V2(0.457,0.162)),
        Sign(title:"BACK",pos:V3(1.8228,0.9155,-0.7326),up:V3(0.0388,0.9989,-0.0254),
             normal:V3(0.9992,-0.0389,-0.0037),size:V2(0.427,0.158))
    ]
}

extension Mesh {
    func thrift(_ model:ArtLibrary,_ root:Basis,_ state:SeaThrift.State,_ clock:Float,_ d:Float,
                gap:Float=0,afloat:Bool=true,panes:Mesh?=nil) {
        guard d<280 else {return}
        let lod=d<36 ? 0:d<108 ? 1:2
        guard let boat=model["seathrift",lod] else {return}
        let old=t
        defer {t=old}
        let separation=state == .sawn ? gap*0.5:0
        let bow=root.moved(V3(0,0,separation)),aft=root.moved(V3(0,0,-separation))
        let paint=ArtPaint()
        for part in boat.parts {
            let held:Basis
            switch part.name {
            case "locking1","locking2":
                if state != .padlocks {continue}
                held=part.name=="locking1" ? bow:aft
            case "bowmarks","aftmarks":
                if !state.chalk {continue}
                held=part.name=="bowmarks" ? bow:aft
            case "bunting":
                if state != .birthday {continue}
                held=bow
            case "flag":
                drawPart(part,aft.moved(part.pivot,0.068*sin(clock*2.54),0,0.06*sin(clock*2.17)),paint)
                continue
            default:held=part.name=="bow" ? bow:aft
            }
            let mount=held.moved(part.pivot)
            if let panes,lod==0,part.name=="stern" {
                // Solid windows would hide the square gap in Dace's cupboard.
                let glass=part.pieces.filter{$0.material == .window}
                let wood=part.pieces.filter{$0.material != .window}
                drawPart(ArtPart(name:part.name,pivot:part.pivot,pieces:wood),mount,paint)
                panes.drawPart(ArtPart(name:part.name,pivot:part.pivot,pieces:glass),mount,paint)
            } else {drawPart(part,mount,paint)}
        }
        if lod<=1 {
            for (i,sign) in SeaThrift.markings.enumerated() where i<2 || state.chalk {
                for side:Float in [-1,1] {
                    let symmetry=V3(side,1,1)
                    let panel=sign.forward ? bow:aft
                    let n=sign.normal*symmetry,u=sign.up*symmetry
                    let m=Basis(p:sign.pos*symmetry+n*0.008,x:unit(cross(u,n)),y:u,z:n)
                    t=panel.attached(m)
                    label(sign.title,.zero,sign.size,i==0 ? 0x202c34:0xfff0d7,0)
                }
            }
            t=bow
            box(V3(0,2.886,0.135),V3(0.085,0.035,0.093),rgb(0xffe3ac),.glow)
            t = .identity
            if afloat {
                for s:Float in [-1,1] {
                    let attach=s>0 ? bow.at(V3(-0.834,2.060,4.373)):aft.at(V3(-1.404,1.345,-4.640))
                    let end=V3(FishQuay.boat.x+s*8.32,SaleRoom.level+0.13,969.66)
                    var last=attach
                    for j in 1...6 {
                        let u=Float(j)/6
                        let here=lerp(attach,end,u)-up*(0.74*u*(1-u))
                        beam(last,here,0.042,rgb(0x836950),.matte)
                        last=here
                    }
                    cylinder(end,0.176,0.28,rgb(0x384447),10,.metal)
                    cylinder(end+up*0.15,0.229,0.085,rgb(0xc99336),10,.metal)
                }
            }
        }
    }
    func penrynBoat(_ g:Game,_ eye:V3,_ panes:Mesh?) {
        let d=distance_squared(xz(eye),FishQuay.boat)
        guard d<sq(280),let book=ArtLibrary.shared else {return}
        let run=g.visible
        let condition=g.quayProof?.boat ?? SeaThrift.seen(run)
        let now=run.clock
        if condition == .sawn {
            // After the B3297 job both cut ends have been hauled onto the
            // stones. Twin cradles keep the draught clear of the quay.
            let support=Basis(V3(418.82,SaleRoom.level+1.58,976.44),FishQuay.boatYaw)
            let saved=t
            t=support
            for s:Float in [-5.55,-2.71,2.62,5.21] {
                box(V3(0,-1.51,s),V3(4.45,0.14,0.41),rgb(0x563c2c),.matte)
                box(V3(0,-1.33,s),V3(1.10,0.24,0.36),rgb(0x95644b),.matte)
                for side:Float in [-1,1] {
                    beam(V3(side*1.91,-1.52,s),V3(side*1.18,-0.47,s),0.21,rgb(0xc68332),.metal)
                }
            }
            t=saved
            thrift(book,support,.sawn,now,distance(xz(eye),xz(support.p)),gap:2.85,afloat:false,panes:panes)
        } else {
            thrift(book,SeaThrift.bob(now),condition,now,sqrt(d),panes:panes)
        }
    }
}
