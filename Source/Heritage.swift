import Foundation
import simd

extension TileBuilder {
    // Each upright has its own terrain contact and a common shoulder
    // height under the lintels. Keep both ends supported on a slope.
    func seatLandmark(_ lot:inout Lot) {
        switch lot.kind {
        case .stone,.monument,.sculpture:
            let pitch=Float(4 << atlas.terrainLOD(tile,lod))
            lot.height=atlas.groundMesh(lot.p,pitch)
            if lot.kind == .stone && lot.size.x<4 {
                let centre=lot.p-dir(lot.yaw)*14
                lot.size.y=w.terrain(centre)+4.89-lot.height
            }
        default:break
        }
    }
}

extension Mesh {
    func waypost(_ lot:Lot,_ root:Basis) {
        let north=lot.p.y>20000
        let land=north ? "44.5 KM":"0.0 KM"
        let cream=0xfff6d9,ink=0x103745
        t=root
        label(lot.sign,V3(0,2.2,0.166),V2(1.36,0.34),cream,0)
        label(land,V3(0,1.73,0.156),V2(0.68,0.159),ink,0)
        // The arm angles and writing spaces are in the Blender local XY plane.
        for (height,angle,text) in [(Float(2.72),Float(40),north ? "THURSO":"COVE"),
                                    (2.98,205,north ? "LIGHT":"RADIO")] {
            t=root.moved(.zero,-angle*pi/180)
            for side:Float in [-1,1] {
                label(text,V3(0.54,height,side*0.018),V2(0.72,0.12),ink,0,back:side<0)
            }
        }
        t=root
    }

    func heritage(_ lot:Lot,_ root:Basis)->Bool {
        var dice=RNG(lot.seed)
        let warm=lot.p.y<20000,antrim=lot.p.x < -3500 && lot.p.x >= -11000
        let orkney=lot.p.x < -11000 && !Scilly.owns(lot.p)
        let id:String
        var scale=V3(repeating:1),paint=ArtPaint()
        switch lot.kind {
        case .keepTower,.castle:
            let tower=lot.kind == .keepTower
            id=tower ? "belfry":"stronghold"
            scale=lot.size/(tower ? V3(11,35,11):V3(36,18,28))
            let base=rgb(orkney ? 0xaa6347:antrim ? 0x857c6f:tower ? 0xbba476:warm ? 0xa19071:0x919288)
            let dress=rgb(orkney ? 0xe0ad77:antrim ? 0xc9beb2:warm ? 0xe6d0a3:0xcccbc0)
            let banner=rgb(orkney ? 0x973928:antrim ? 0x268470:warm ? 0xc64737:0x23678c)
            paint=ArtPaint(wall:lerp(base,dress,0.42),stone:base,door:rgb(0x302d30),
                           slate:rgb(0x394858),trim:dress,accent:banner)
        case .arch,.stone:
            id=lot.kind == .arch ? "lintel":lot.size.x<4 ? "megalith":"outcrop"
            let gray=lerp(rgb(0x6c716c),rgb(0xa5a187),dice.f())
            paint=ArtPaint(wall:gray,stone:gray,door:gray*0.755,trim:gray*1.145,naturalStone:true)
            if id=="megalith" {
                scale.y=lot.size.y/4.9
                scale.x=dice.chance(0.5) ? 1:-1
                scale.z=dice.chance(0.5) ? 1:-1
            }
            if id=="outcrop" {scale=lot.size/V3(2.62,1.5,1.93)}
        case .sculpture:
            id="grazer"
            let accents=[0x34757a,0xd97941,0x3f7869,0xda9d34,0x445b7f]
            paint=ArtPaint(trim:rgb(0xf4edda),accent:rgb(accents[lot.seed%accents.count]),naturalStone:true)
        case .monument:
            id="endpost"
            paint=ArtPaint(stone:rgb(0x898b7b),trim:rgb(0xcac3aa),naturalStone:true)
        default:return false
        }
        if let model=ArtLibrary.shared?[id,lod] {
            let base=root.scaled(scale)
            if id=="belfry" {
                for part in model.parts {
                    if part.name=="body" {drawPart(part,base.moved(part.pivot),paint);continue}
                    // Looking at the +Z dial, local negative X points to
                    // three o'clock. A viewer on the far side sees +X.
                    let direction:Float=part.pivot.z>0 ? 1:-1
                    let rate=part.name.hasPrefix("minute") ? direction:direction/12
                    fittings.append(TurningPart(part:part,base:base,paint:paint,turnsPerHour:rate))
                }
            } else {drawModel(model,base,paint)}
            if id=="endpost" {waypost(lot,root)}
        }
        t = .identity
        return true
    }
}
