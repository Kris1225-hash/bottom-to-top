import Foundation
import simd

extension Platers {
    static let basis=Basis(v3(centre,level),yaw)
    static let console=basis.moved(V3(0,0,panel))
    static let stage=basis.moved(V3(0,0,stageZ))
}
extension Mesh {
    func platersHall() {
        typealias C=FoundryPaint
        let hall=Platers.basis
        func model(_ name:String,_ at:Basis) {
            if let m=ArtLibrary.shared?[name,lod] {drawModel(m,at,ArtPaint())}
        }
        t=hall
        box(V3(0,-0.169,0),V3(31.6,0.311,19.8),C.dirty,.flagstone,base:false)
        model("platers",hall)
        t=hall
        label("P L A T E R S   H A L",V3(0.002,8.006,8.835),V2(9.39,0.871),0xffefc6)
        // The last letter now hangs by its upper fixing.
        t=hall.moved(V3(-5.521,8.29,8.912),0,0,-0.371)
        box(V3(0,-0.326,0),V3(0.133,0.653,0.098),rgb(0xffefc6),.lit)
        box(V3(-0.138,-0.605,0),V3(0.368,0.129,0.098),rgb(0xffefc6),.lit)
        t=hall
        label("JUST THE WAN    /    TONIGHT",V3(0,3.932,11.041),V2(6.09,0.59),0x2e1920)
        if lod<2 {
            for x:Float in [-4.35,4.55] {
                let a:Float=8.593
                let face=x>0 ? C.green:C.oxide
                box(V3(x,1.711,a),V3(1.081,1.298,0.031),face,.paint)
                label(x>0 ? "SENGA":"PRIZE",V3(x,2.159,a+0.022),V2(0.924,0.167),0xffebbf)
                label(x>0 ? "QUINN":"DRAW",V3(x,1.921,a+0.022),V2(0.902,0.232),0xffebbf)
                label(x>0 ? "AYE RIGHTS":"FRIDAY",V3(x,1.398,a+0.022),V2(0.923,0.137),0xffcc73)
                label(x>0 ? "SLIPWAY   98.5":"KEEP BOTH HALVES",V3(x,0.949,a+0.018),V2(1.068,0.105),0x2c241f)
                for dx:Float in [-1,0,1] {
                    box(V3(x+dx*0.321,1.644,a+0.019),V3(0.236,0.059,0.019),C.warning,.paint)
                }
            }
            for s:Float in [-1,1] {
                for z:Float in [-6.91,6.91] {lamps.append(hall.at(V3(7.25*s,3.298,z)))}
                for z:Float in [-2.72,5.45] {lamps.append(hall.at(V3(13.851*s,3.341,z)))}
            }
            for x:Float in [-2.2,2.2,6.8] {
                lamps.append(hall.at(V3(x,3.069,9.95)))
            }
            model("bandstand",Platers.stage)
            for side:Float in [-1,1] {
                model("stackbox",hall.moved(V3(7.86*side,0,-3.38),-0.074*side))
            }
            model("frontmix",Platers.console)
        }
        t=hall
        for x:Float in [-1.63,0,1.63] {
            yardPost(V3(x,0,9.035))
        }
        for s:Float in [-1,1] {
            box(V3(8.12*s,-0.084,9.982),V3(15.393,0.115,0.163),C.dirty,.gritstone)
        }
        t = .identity
    }
}

extension TileBuilder {
    func ticketsBay() {
        let pos=Platers.parked
        let paint=FoundryPaint.warning
        // Follow the terrain right out to the east end of the yard.
        func on(_ p:V2)->V3 {v3(p,atlas.groundMesh(p)+0.029)}
        for x:Float in [-1,1] {
            for z:Float in [-1,1] {
                for i in 0..<4 {
                    var p=pos+V2(6.9*x,(4.91-0.74*Float(i))*z)
                    let d=V2(0,-0.652*z)
                    mesh.segment(on(p),on(p+d),0.121,paint,.mark,0.017)
                    p=pos+V2((6.961-0.737*Float(i))*x,4.982*z)
                    mesh.segment(on(p),on(p-V2(0.635*x,0)),0.121,paint,.mark,0.017)
                }
            }
        }
        mesh.t = .identity
    }
}
