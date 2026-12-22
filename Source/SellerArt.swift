import Foundation
import simd

extension Mesh {
    /// The worker stands on the operator floor behind the front panel. The
    /// kiosk silhouette, tray copy and any player handoff belong to PaperPrint.
    func paperSellers(_ g:Game,_ cam:Viewpoint,_ nearby:[PaperPlace]) {
        let eye=xz(cam.eye),s=g.visible
        for site in nearby where site.kind == .kiosk {
            let d=distance_squared(site.p,eye)
            guard d<sq(SellerLife.vendorLookRadius),abs(cam.eye.y-site.h)<11,
                  dot(site.p-eye,xz(cam.forward)) > -3 else {continue}
            let customer=s.car==nil && s.law.level==0 ? s.pos:nil
            guard let person=SellerLife.vendor(site,clock:s.clock,customer:customer) else {continue}
            human(person.p,person.yaw,0,0,person.clothing,person.height,detail:d<sq(22),
                  time:s.clock,glance:person.glance,prop:.newspaper(person.hands))
        }
    }
}

struct NewspaperGrip {
    let copy,leaf:Basis
    let hands:SellerLife.Activity

    init(_ hands:SellerLife.Activity,_ bodyScale:Float) {
        self.hands=hands
        if hands.vendor {
            // Serving ledge behind the free part of the counter. The paper
            // comes down flat with breathing room below the tea and till.
            let x=mix(-0.065,0.018,hands.fold)
            let rise=mix(0.096,0.112,sin(hands.fold*pi))
            let depth=mix(0.219,mix(0.341,0.422,hands.fold),hands.extend)
            let carry=V3(x,(SellerLife.counter-SellerLife.stallFloor+rise)/bodyScale,depth/bodyScale)
            copy=Basis(carry,0,0.019)
            leaf=copy
        } else {
            // The printed fold (+Z on the asset) faces the reader. Open one
            // inside leaf at a real crease, ending with the printed face out.
            let h=hands.raise
            let carry=lerp(V3(0.183,0.943,0.159),V3(0.006,1.168,0.373),h)
            copy=Basis(carry,pi-0.38*(1-h),-0.96+0.52*h,0.41*(1-h))
            leaf=copy.moved(V3(0.139,0.013,0),0,0,2.68*(1-hands.fold))
        }
    }

    func palm(_ side:Float)->V3 {
        if hands.vendor {return copy.at(V3(side*0.11,-0.021,-0.071))}
        if side>0 {return copy.at(V3(-0.127,-0.015,0.097))}
        let held=copy.at(V3(0.109,-0.013,0.1))
        let turning=leaf.at(V3(0.124,-0.012,0.109))
        return lerp(held,turning,ease(0.08,0.55,hands.fold))
    }

    func draw(_ mesh:Mesh,_ parent:Basis,_ model:ArtModel?,_ adjustment:V3 = .zero) {
        guard hands.reach>0.16 else {return}
        let grip=parent.moved(adjustment)
        if let model {
            let scale=hands.vendor ? V3(0.735,0.82,0.71):V3(0.74,0.83,0.91)
            mesh.drawModel(model,grip.applied(to:copy.scaled(scale)),ArtPaint())
        }
        guard !hands.vendor && hands.fold>0.085 else {return}
        let saved=mesh.t
        defer {mesh.t=saved}
        mesh.t=grip.applied(to:leaf)
        let paper=rgb(0xe5d8bf),ink=rgb(0x8c8373)
        mesh.box(V3(0.071,0,0),V3(0.142,0.0028,0.251),paper,.matte)
        func rule(_ x:Float,_ z:Float,_ width:Float,_ height:Float,_ tint:V3) {
            let a=V3(x-width*0.5,0.002,z-height*0.5),b=V3(x+width*0.5,0.002,z+height*0.5)
            mesh.panel(a,V3(a.x,a.y,b.z),b,V3(b.x,b.y,a.z),tint)
        }
        rule(0.072,-0.098,0.118,0.020,rgb(0x5d5145))
        for x:Float in [0.038,0.101] {
            for n in 0..<6 {
                let length:Float=n==1 || n==5 ? 0.041:0.054
                rule(x,-0.069+Float(n)*0.027,length,0.0038,ink)
            }
        }
    }
}

extension SellerLife.Activity {
    func arm(_ mesh:Mesh,_ side:Float,_ upper:ArtPart,_ sleeve:ArtPart,_ chest:Basis,
             _ pivot:V3,_ root:Basis,_ paint:ArtPaint)->Bool {
        guard reach>0.002 else {return false}
        let origin=chest.moved(-pivot)
        let grip=NewspaperGrip(self,length(root.y))
        let shoulder=upper.pivot
        let rest=shoulder+V3(side*0.061,-0.562,0.075)
        let palm=lerp(rest,grip.palm(side),reach)
        let toward=V3(side*(vendor ? 0.52:0.48),-1,-0.28)
        let ik=Reach(shoulder,palm,toward,length(upper.pivot-sleeve.pivot),0.352,V3(0,0,1))
        mesh.drawPart(upper,origin.applied(to:ik.upper),paint)
        mesh.drawPart(sleeve,origin.applied(to:ik.lower),paint)
        let supportsPaper=vendor ? side<0:side>0
        if supportsPaper {
            let close=mesh.eyeForPortraits.map{distance_squared($0,root.p)<sq(16)} ?? true
            let paper=ArtLibrary.shared?["foldedcopy",close ? 0:1]
            grip.draw(mesh,origin,paper,ik.end-grip.palm(side))
        }
        return true
    }
}
