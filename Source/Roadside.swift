import Foundation
import simd

// Blender uses +Z on the working face. The marker headings in the route
// follow passing traffic, hence the half turn at the original fixtures.
extension Mesh {
    func roadsideBuilding(_ lot:Lot,_ root:Basis)->Bool {
        switch lot.kind {
        case .garage:
            guard let model=ArtLibrary.shared?["service",lod] else {return false}
            let restricted=lot.sign=="NO QUESTIONS"
            let steel=restricted ? 0x62524a:lot.p.y>20000 ? 0x4c6e77:0x286a70
            let paint=ArtPaint(wall:rgb(restricted ? 0xa39378:lot.p.x < -3500 ? 0xd9d1b7:0xc6c4b7),
                               door:rgb(steel),slate:rgb(restricted ? 0x3b4244:0x344858),accent:rgb(restricted ? 0xe58242:0xf4b245))
            let scale=lot.size/V3(15,5,8)
            t=root
            drawModel(model,root.scaled(scale),paint)
            if lod<2 {
                label(lot.sign,V3(0,4.375,4.116)*scale,V2(12.7*scale.x,0.484),0x162734)
            }
            salvageFront(lot,root)
            return true
        case .chapel:
            guard let model=ArtLibrary.shared?["chapel",lod] else {return false}
            let stone=lot.p.x < -3500 ? 0xa5937f:lot.p.y<3400 ? 0x948675:0xc9b08a
            let paint=ArtPaint(wall:rgb(0xe4d6b1),stone:rgb(stone),door:rgb(0x295b57),slate:rgb(0x3b505e),
                               trim:rgb(0xead7ae),accent:rgb(0xb27e42))
            var scale=lot.size/V3(13,10,24)
            scale.y=min(scale.y,1.36)
            drawModel(model,root.scaled(scale),paint)
            return true
        case .phone:
            guard let model=ArtLibrary.shared?["callbox",lod] else {return false}
            drawModel(model,root,ArtPaint())
            if lod==0 {
                for face in 0..<4 {
                    t=root.moved(.zero,Float(face)*pi*0.5)
                    label("TELEPHONE",V3(0,2.30,0.596),V2(0.784,0.112),0x1a202c)
                }
                t=root
            }
            return true
        default:return false
        }
    }
    func fixture(_ site:Site,_ floor:Float)->Bool {
        guard let id=site.fixture else {return false}
        guard lod<2,let model=ArtLibrary.shared?[id,lod] else {return lod==2}
        let root=Basis(v3(site.p,floor),site.yaw+pi)
        t=root
        if id=="fieldkit" {
            let paint=ArtPaint()
            for part in model.parts {
                if part.name=="capsule" {
                    fittings.append(TurningPart(part:part,base:root,paint:paint,turnsPerHour:0))
                } else {drawPart(part,root.moved(part.pivot),paint)}
            }
            if lod==0 {label("TIDE FM",V3(0,0.64,0.256),V2(0.358,0.057),0xfff0cd)}
            t = .identity
            return true
        }
        drawModel(model,root,ArtPaint())
        switch id {
        case "tape":
            if lod==0 {label("TIDE FM",V3(0,0.405,0.464),V2(0.438,0.075),0xffe5a3)}
        case "postcard":
            label(site.title.uppercased(),V3(0,0.765,0.074),V2(0.872,0.101),0xffedc6)
        case "relay":
            box(V3(0,-0.09,0),V3(1.15,0.19,0.67),rgb(0x8c867d),.stone)
            if lod==0 {
                let word=site.id=="gridWest" ? "V5":site.id=="gridEast" ? "V7":site.id=="fuse" ? "A99":"A836"
                label(word,V3(0.298,0.398,0.286),V2(0.21,0.069),0xf4db9a)
            }
        default:break
        }
        return true
    }
    // Only the moving spokes and the live indicator ride in the per-frame
    // acceleration structure. The dials, wiring and crate stay in tile BLAS.
    func equipment(_ game:Game,_ eye:V2) {
        let s=game.visible
        for m in game.catalog.equipment where distance_squared(eye,m.p)<sq(48) {
            let root=Basis(v3(m.p,game.catalog.contactY(m.p)),m.yaw+pi)
            if m.type == .sound {continue}
            if m.type == .switchbox {
                let live=m.powered(s)
                let blink=live || sin(s.clock*5.2)>0.30
                let tint=live ? 0x45f6ac:blink ? 0xff5522:0x802310
                t=root
                box(V3(0.22,1.24,0.309),V3(0.126,0.062,0.014),rgb(tint),blink ? .glow:.paint)
            } else if distance_squared(eye,m.p)<sq(18) {
                for side:Float in [-1,1] {
                    let speed:Float=side<0 ? 2.15:2.83
                    t=root.moved(V3(side*0.20,1.06,-0.06),speed*s.clock)
                    for k in 0..<3 {
                        let f=dir(Float(k)*tau/3)
                        beam(v3(f*0.048),v3(f*0.105),0.011,rgb(0xcec4a6),.matte,0.006)
                    }
                }
            }
        }
        t = .identity
    }
}

extension Mesh {
    func streetAsset(_ item:StreetStand) {
        guard let asset=ArtLibrary.shared?[item.kind.rawValue,lod] else {return}
        let home=item.p
        let ink:Int
        switch item.kind {
        case .shelter:
            ink=home.x < -11000 ? 0x9f4339:home.x < -3500 ? 0x288471:home.y<4300 ? 0x1d5e67:
                home.y<9800 ? 0x286296:home.y<20000 ? 0xaf382b:0x355372
        case .barrow:
            let cloth=[0xc84331,0x276783,0x21826b,0xc66121,0x9e3452]
            ink=cloth[item.seed%cloth.count]
        default:ink=0xcd362b
        }
        let paint=ArtPaint(wall:rgb(0xbaac98),door:rgb(0x172f34),trim:rgb(0xf9edce),accent:rgb(ink))
        let pose=Basis(v3(home,item.height),item.yaw)
        drawModel(asset,pose,paint)
        if item.kind == .shelter && lod==0 {
            t=pose
            let route=String(10+(item.seed*13)%87)
            label(route+"    "+item.town.uppercased(),V3(0,2.392,0.718),V2(3.22,0.166),0xffda72,0)
        }
        t = .identity
    }
}
