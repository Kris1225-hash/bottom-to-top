import Foundation
import simd

enum SellerArtTests {
    static func run()throws {
        let library=try ArtLibrary.bundled.get()
        guard let paper=library["foldedcopy",0],let reduced=library["foldedcopy",1],
              library["vintagepress",0] != nil else {throw GameError.message("wrapper lacks kiosk or newspaper")}
        let a=Mesh(),b=Mesh(),c=Mesh()
        let closed=NewspaperGrip(.skim(0.23),1),opened=NewspaperGrip(.skim(1.17),1)
        closed.draw(a,.identity,paper)
        opened.draw(b,.identity,paper)
        opened.draw(c,.identity,reduced)
        guard 0<a.count,a.count<b.count,c.count<b.count,
              distance(opened.palm(-1),opened.palm(1))>0.32,
              distance(closed.palm(-1),closed.palm(1))<0.29,
              b.v.allSatisfy({abs($0.pos.x)<0.29 && $0.pos.y>1.03 && $0.pos.y<1.35 &&
                  $0.pos.z>0.18 && $0.pos.z<0.55}) else {
            throw GameError.message("newspaper crease, grip span or once-folded paper bounds")
        }
        let atlas=Catalog(Network())
        var handChecks=0,peopleChecks=0
        for kiosk in atlas.paperPlaces where kiosk.kind == .kiosk {
            let local=PaperPlace(id:kiosk.id,p:.zero,yaw:0,h:0,area:kiosk.area,kind:kiosk.kind,board:nil,boardHeight:nil)
            for i in 0...25 {
                let v=SellerLife.vendor(local,clock:Float(i)*0.48,customer:i%2==0 ? V2(1,2):nil)!
                let actor=library["walker"+String(v.clothing%4),i%2]!
                let root=Basis(v.p,v.yaw).scaled(V3(repeating:v.height))
                let mesh=Mesh()
                mesh.pose(actor,root,0,0,0,Mesh.fabrics(v.clothing),Float(i)*0.48,
                          v.glance,nil,nil,false,nil,.local(v.clothing),v.clothing,false,nil,1,0,false,nil,.newspaper(v.hands))
                guard mesh.count>500 else {throw GameError.message("kiosk operator missing")}
                for vertex in mesh.v {
                    let p=vertex.pos
                    guard p.y>0.218 && p.y<2.15 && abs(p.x)<0.74 && p.z > -0.596 && p.z<0.32 else {
                        throw GameError.message("operator outside hatch floor or roof \(kiosk.id) frame \(i) position \(p)")
                    }
                    if p.z>0.020 && p.y>1.014 && p.y<1.057 {
                        throw GameError.message("operator intersects the counter slab \(kiosk.id) frame \(i) position \(p)")
                    }
                    if p.z>0.300 && p.y<1.013 {
                        throw GameError.message("operator intersects the closed lower panel \(kiosk.id)")
                    }
                }
                if v.hands.reach>0.7 {
                    let grip=NewspaperGrip(v.hands,v.height)
                    for side:Float in [-1,1] {
                        let prefix=side<0 ? "L":"R"
                        let shoulder=actor[joint:"arm"+prefix].pivot
                        let upper=length(shoulder-actor[joint:"forearm"+prefix].pivot)
                        let need=length(grip.palm(side)-shoulder)
                        guard need<upper+0.357 else {
                            throw GameError.message("kiosk wrist falls short of paper \(kiosk.id) \(need) / \(upper+0.357)")
                        }
                        handChecks+=1
                    }
                }
                peopleChecks+=1
            }
        }
        print("PASS • \(peopleChecks) kiosk poses, \(handChecks) actual wrist reaches • folded/open/distant copies \(a.count/3)/\(b.count/3)/\(c.count/3) triangles")
    }
}
