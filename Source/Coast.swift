import Foundation
import simd

// The pilot stations are measured along the driven A9. A stay follows the
// actual road alignment at its lower end, including the northern curve.
struct FirthTower {
    struct Stay {
        let top,foot:V3
    }
    static let stations:[Float]=[148,244]
    let station:Float
    let root:Basis
    let s:Float
    init(_ w:Network,_ position:Float) {
        station=position
        let deck=w.place("inverness",position)
        s=deck.s
        root=Basis(w.asphalt(deck.p),yawOf(deck.f))
    }
    func stay(_ world:Network,_ side:Float,_ end:Float,_ level:Int,_ lod:Int=0)->Stay {
        let high=28.2-Float(level)*1.08
        // The shoulder tapers along the road. Mid-distance collars share a
        // vertical rib. The far version lands on the leg itself.
        let shell:Float=1.60-0.60*((lod==1 ? 25:high)+9)/38.5
        let face=shell+(lod==2 ? 0:0.30)
        let attachment=root.at(V3(side*6.36,high,end*(face-0.025)))
        let dz=end*(45.4-Float(level)*6.1)
        let point=world.sample(world.main,s+dz,lane:false,offset:side*5.35)
        return Stay(top:attachment,foot:world.asphalt(point.p,0.32))
    }
}
extension TileBuilder {
    func firth() {
        if abs(tile.mid.x-800)>128 || abs(tile.mid.y-31396)>176 {return}
        guard let model=ArtLibrary.shared?["firth",lod] else {return}
        let steel=rgb(0xa5b7bf),pale=rgb(0xe4dec7),concrete=rgb(0x939a96)
        let paint=ArtPaint(wall:pale,stone:concrete,door:rgb(0x355562),trim:rgb(0xdcdacc),accent:rgb(0xbc513c))
        for z in FirthTower.stations {
            let tower=FirthTower(w,z)
            if Tile(xz(tower.root.p)) != tile {continue}
            let root=tower.root
            mesh.t=root
            mesh.drawModel(model,root,paint)
            for side:Float in [-1,1] {
                // Precast pier sleeves and tidal footings sink below the
                // waterline even at the high point of the vertical curve.
                mesh.box(V3(side*6.36,-9.55,0),V3(2.34,7.2,3.43),concrete,.stone)
                mesh.box(V3(side*6.36,-6.03,0),V3(2.58,0.41,3.6),pale,.stone)
                if medium {
                    mesh.box(V3(side*6.36,-10.47,0),V3(2.48,1.63,3.59),rgb(0x435859),.stone)
                }
                for end:Float in [-1,1] {
                    for i in 0..<7 where medium || i.isMultiple(of:2) {
                        let cable=tower.stay(w,side,end,i,lod)
                        let foot=cable.foot
                        let v=unit(cable.top-foot)
                        mesh.segment(foot,cable.top,detail ? 0.115:0.155,pale,.metal)
                        if detail {
                            mesh.segment(foot-v*0.49,foot+v*1.61,0.238,steel,.metal)
                            mesh.segment(foot+v*1.38,foot+v*1.53,0.25,rgb(0xd4793d),.paint)
                            mesh.block(foot-up*0.48,root.x*0.285,up*0.59,root.z*0.64,concrete,.stone)
                        }
                    }
                }
            }
            mesh.box(V3(0,-1.39,0),V3(14.6,1.22,3.03),concrete,.stone)
            if detail {
                for s:Float in [-1,1] {
                    mesh.box(V3(0,-1.3,s*1.57),V3(11.24,0.34,0.14),steel,.metal)
                }
            }
        }
        mesh.t = .identity
    }
}
extension Mesh {
    func coastalBuilding(_ lot:Lot,_ root:Basis)->Bool {
        switch lot.kind {
        case .lighthouse:
            let plan=LighthousePlan(lot),north=plan.north
            guard let model=ArtLibrary.shared?[plan.name,lod] else {return false}
            let stone=lot.p.x < -3500 ? (north ? 0xb84635:0x4d5555):(north ? 0xc39c6e:0xaca696)
            let suit=ArtPaint(wall:rgb(north ? 0xf3f0e5:0xf6f1dd),stone:rgb(stone),door:rgb(0xb97327),
                              slate:rgb(0x394854),trim:rgb(0xf8f3de),accent:rgb(0xd08236))
            t=root
            drawModel(model,root.scaled(plan.scale),suit)
            return true
        case .station:
            guard let model=ArtLibrary.shared?["tide",lod] else {return false}
            let tide=lot.sign=="TIDE FM"
            let suit=ArtPaint(wall:rgb(tide ? 0xe9e0c5:0xb1cac6),stone:rgb(tide ? 0x9b9483:0x8a958e),
                              door:rgb(tide ? 0x24454d:0x2f4e63),slate:rgb(0x43505c),trim:rgb(0xfff1d4),
                              accent:rgb(tide ? 0xd65d32:0x16818a))
            let scale=lot.size/V3(15,5,9)
            t=root
            drawModel(model,root.scaled(scale),suit)
            if lod<2 {
                label(lot.sign,V3(-1,4.53,4.64)*scale,V2(12.1*scale.x,0.53),0xffdf98)
                if lod==0 {
                    label(lot.sign,V3(-1.30,2.65,-4.178)*scale,V2(3.38*scale.x,0.46),0xffe6ad)
                }
            }
            return true
        default:return false
        }
    }
}
