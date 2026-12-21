import Foundation
import simd

// The two arcades across V6 from one another. Location is tied to the
// ground plan, never to the order in which the district streams in.
enum ArcadeShop:String,CaseIterable {
    case lastcup,freehub,secondspin

    var blade:String {
        switch self {case .lastcup:return "cupblade";case .freehub:return "gearblade";case .secondspin:return "waxblade"}
    }
    var title:String {
        switch self {case .lastcup:return "LAST CUP";case .freehub:return "FREEHUB";case .secondspin:return "SECOND SPIN"}
    }
    var line:String {
        switch self {case .lastcup:return "COFFEE";case .freehub:return "CYCLES";case .secondspin:return "RECORDS"}
    }
    var accent:Int {
        switch self {case .lastcup:return 0xffb077;case .freehub:return 0x84efdb;case .secondspin:return 0xff9890}
    }
    var paint:ArtPaint {
        switch self {
        case .lastcup:return ArtPaint(wall:rgb(0x28555a),stone:rgb(0xe5c394),door:rgb(0xb94b37),slate:rgb(0x32404d),trim:rgb(0xf9d9a2))
        case .freehub:return ArtPaint(wall:rgb(0x546e75),stone:rgb(0xc8b898),door:rgb(0x0e6b6c),slate:rgb(0x173840),trim:rgb(0xfee9c4))
        case .secondspin:return ArtPaint(wall:rgb(0x154052),stone:rgb(0xb78051),door:rgb(0xa33f42),slate:rgb(0x302532),trim:rgb(0xf4ce9f))
        }
    }
}

struct ArcadeWindow {
    let shop:ArcadeShop
    let root:Basis
    static func inLot(_ lot:Lot)->[ArcadeWindow] {
        guard lot.onArcade else {return []}
        let plan=StreetPlan(lot,.grid)
        let (offset,scale)=plan.shape(0,0)
        let base=Basis(v3(lot.p,lot.height),lot.yaw).moved(offset).scaled(scale)
        func bay(_ shop:ArcadeShop,_ side:Float)->ArcadeWindow {
            ArcadeWindow(shop:shop,root:base.moved(V3(6*side,0.045,4.872)))
        }
        if lot.p.x<5430 {return [bay(.lastcup,1),bay(.secondspin,-1)]}
        return [bay(.freehub,-1)]
    }
    var bracket:Basis {
        // Stand the plate on the concrete band, not on the glazing.
        // The blade projects in real metres, even on a stretched plot.
        // Mount towards the entrance side of each opening to leave a
        // sightline from the south road around the two street trees.
        let x:Float=shop == .lastcup ? -2.53:shop == .freehub ? 2.48:0
        let p=root.at(V3(x,3.555,2.135))
        return Basis(p:p,x:unit(root.z),y:up,z: -unit(root.x))
    }
    var bulb:V4 {V4(bracket.at(V3(1.22,0,0)),1)}
    var lamp:V4 {
        // The arcades are parallel to V6. The sign of the half-width
        // identifies the side of the street. The origin is on the sill.
        let p=root.at(V3(0,0,1.365))
        return V4(p,(root.z.x>0 ? 1:-1)*length(root.x)*2.7)
    }
    func glass(_ mesh:Mesh) {
        let z:Float=1.365
        mesh.t=root
        mesh.panel(V3(-2.70,0.44,z),V3(2.70,0.44,z),V3(2.70,2.14,z),V3(-2.70,2.14,z),rgb(0xd4f1f4))
    }
    func dress(_ mesh:Mesh) {
        guard mesh.lod<2,let display=ArtLibrary.shared?[shop.rawValue,mesh.lod] else {return}
        mesh.drawModel(display,root,shop.paint)
        if let sign=ArtLibrary.shared?[shop.blade,mesh.lod] {
            mesh.drawModel(sign,bracket,ArtPaint(blade:true))
        }
        mesh.t=root
        let size=V2(2.11*length(root.x),0.225*length(root.y))
        // Split the name across the pier so its letters are legible
        // even when the camera faces the arcade square on.
        mesh.label(shop.title,V3(1.37,2.362,1.457),size,0xfff5d9)
        mesh.label(shop.line,V3(-1.37,2.362,1.457),size,shop.accent)
    }
}
extension Mesh {
    func arcade(_ lot:Lot) {
        let saved=t
        for shop in ArcadeWindow.inLot(lot) {shop.dress(self)}
        t=saved
    }
}
