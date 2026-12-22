import Foundation
import simd

extension RigOut {
    var fabric:ArtPaint {
        let colours=coat.dyes
        return ArtPaint(skin:rgb(0xa86844),hair:rgb(0x211e26),coat:rgb(colours.0),
                        trousers:rgb(legs.dyes.2),accent:rgb(colours.1))
    }
}

/// Dress forms use the same arm and torso vertices as the player. The
/// invisible shoulders are joined to a bent wire hook, without head or hands.
private enum RailStock {
    static let jackets:[String:[ArtPart]] = {
        guard let art=ArtLibrary.shared else {return [:]}
        var pieces=[String:[ArtPart]]()
        for coat in ["oilcloth","prince","chequer"] {
            guard let model=art[coat,0] else {continue}
            pieces[coat]=model.parts.compactMap { part in
                let n=part.name
                guard n=="torso" || n.hasPrefix("arm") || n.hasPrefix("forearm") else {return nil}
                let sleeve=n.hasPrefix("forearm")
                let cloth=part.pieces.compactMap { batch -> ArtBatch? in
                    if batch.channel==4 {return nil}
                    if !sleeve {return batch}
                    let good=batch.faces.filter { face in
                        (face.a.y+face.b.y+face.c.y)/3+part.pivot.y>0.938
                    }
                    return good.isEmpty ? nil:ArtBatch(channel:batch.channel,material:batch.material,
                                                       color:batch.color,faces:good)
                }
                return ArtPart(name:n,pivot:part.pivot,pieces:cloth)
            }
        }
        return pieces
    }()
}

extension Mesh {
    func rackStock(_ atlas:Catalog,_ eye:V2) {
        let saved=t;defer {t=saved}
        for rack in atlas.ragStalls where abs(rack.origin.z-eye.y)<42 &&
            distance_squared(rack.spot,eye)<sq(42) {
            let near=distance_squared(rack.spot,eye)<sq(18)
            let invoice=rgb(0xeee2c0)
            let dark=rgb(0x192e34)
            t=rack.frame
            box(V3(0,2.131,1.594),V3(1.98,0.293,0.072),dark,.paint)
            box(V3(0,2,1.632),V3(1.965,0.017,0.01),rgb(0xe6bb71),.metal)
            label("BACK ON THE RAIL",V3(0,2.15,1.638),V2(1.76,0.151),0xffe9bf,0)
            for (i,item) in rack.rail.enumerated() {
                let pivot=rack.displayHook(i)
                t=pivot
                let brass=rgb(0xb48d5d)
                beam(V3(0,-0.17,0),V3(0,0.034,0),0.014,brass,.metal)
                beam(V3(0,0.033,0.006),V3(0,0.033,-0.047),0.014,brass,.metal)
                for x:Float in [-1,1] {
                    beam(V3(0,-0.135,0),V3(x*0.205,-0.194,0),0.031,brass,.metal)
                }
                let suit=RigOut(item).fabric
                if near,let parts=RailStock.jackets[item.asset] {
                    let hanger=pivot.moved(V3(0,-0.19,0),-0.14+Float(i)*0.072)
                        .scaled(V3(1,1,0.70)).moved(V3(0,-1.43,0))
                    for a in parts {drawPart(a,hanger.moved(a.pivot),suit)}
                    t=hangTag(pivot,invoice)
                    label("£"+String(item.price-25),V3(0,0,0.004),V2(0.113,0.056),0x2e2a27,0)
                } else {
                    box(V3(0,-0.414,0),V3(0.435,0.56,0.183),suit.coat,.matte)
                    box(V3(0,-0.20,0),V3(0.474,0.082,0.202),suit.accent,.matte)
                    for side:Float in [-1,1] {
                        box(V3(0.232*side,-0.442,0),V3(0.121,0.55,0.123),suit.coat,.matte)
                    }
                }
            }
        }
    }
    private func hangTag(_ hook:Basis,_ paper:V3)->Basis {
        let tab=hook.moved(V3(-0.104,-0.361,0.17),0,0.10,0.12)
        t=tab
        beam(V3(0,0.06,0),V3(0.041,0.236,-0.144),0.005,paper)
        box(.zero,V3(0.146,0.119,0.005),paper,.matte)
        return tab
    }
}
