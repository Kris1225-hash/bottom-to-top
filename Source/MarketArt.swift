import Foundation
import simd

extension Mesh {
    func coinageHall() {
        guard let hall=ArtLibrary.shared?["coinage",lod] else {return}
        let root=Basis(v3(Coinage.centre,Coinage.level),Coinage.yaw)
        drawModel(hall,root,ArtPaint(stone:rgb(0x999489),surface:.graniteBlock,eaves:5.5))
        t=root
        // A continuous surface is also visible through the far apertures.
        quad(t.at(V3(-7.19,0.009,-7.58)),t.at(V3(-7.19,0.009,7.58)),
             t.at(V3(7.19,0.009,7.58)),t.at(V3(7.19,0.009,-7.58)),rgb(0xe4c695),.encaustic)
        if lod<2 {
            label("COINAGE  MARKET",V3(0,5.07,7.975),V2(5.27,0.49),0x163b3d,0)
            let iron=rgb(0x195155),gold=rgb(0xd5b15f)
            for q in Coinage.posts {
                t=root.moved(V3(q.x,0,q.y))
                cylinder(V3(0,0.391,0),0.079,0.80,iron,8,.paint,top:0.068)
                cylinder(V3(0,0.772,0),0.090,0.060,gold,8,.metal)
                if lod==0 {
                    cylinder(V3(0,0.07,0),0.114,0.15,iron,8,.paint,top:0.09)
                    cylinder(V3(0,0.61,0),0.080,0.040,gold,8,.metal)
                    crown(V3(0,0.82,0),V3(0.086,0.083,0.086),iron,8,.paint)
                }
            }
        }
        t = .identity
    }
    func marketLife(_ g:Game,_ eye:V2) {
        let clock=Basis(v3(Coinage.centre,Coinage.level),Coinage.yaw)
        let hours=g.visible.hours
        // Looking back towards local -Z puts -X on the viewer's right.
        // Drive both hands from the sky clock, including in photo mode.
        for minute in [false,true] {
            let angle=hours*(minute ? tau:tau/12)
            t=clock.moved(V3(0,6.75,minute ? 8.030:8.010),0,0,angle)
            let dark=rgb(0x192536)
            box(V3(0,minute ? 0.192:0.145,0),V3(minute ? 0.035:0.054,minute ? 0.595:0.453,0.018),dark,.matte)
            if !minute {box(V3(0,0.295,0),V3(0.095,0.078,0.024),dark,.matte)}
        }
        t=clock.moved(V3(0,6.75,8.044),0,-pi/2)
        cylinder(.zero,0.047,0.026,rgb(0xd3ab46),9,.metal)
        t = .identity
    }
}
