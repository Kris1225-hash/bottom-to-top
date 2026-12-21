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
            // Near-entrance lanterns stand off the stone far enough to
            // cast across the name tablet and light the outer threshold.
            for side:Float in [-1,1] {
                t=root.moved(V3(side*4.68,3.46,7.88))
                beam(.zero,V3(0,0,0.64),0.05,iron,.metal)
                beam(V3(0,-0.34,0),V3(0,0,0.49),0.042,iron,.metal)
                cylinder(V3(0,0.071,0.55),0.10,0.11,iron,6,.metal,top:0.178)
                cylinder(V3(0,0.345,0.55),0.142,0.44,rgb(0xffdd99),6,.lit,top:0.204)
                cylinder(V3(0,0.646,0.55),0.254,0.192,iron,6,.metal,top:0.082)
                cylinder(V3(0,0.766,0.55),0.045,0.086,gold,6,.metal)
                if lod==0 {
                    lamps.append(t.at(V3(0,0.258,0.58)))
                    for i in 0..<6 {
                        let k=dir(Float(i)*tau/6)
                        let socket=V3(0,0,0.55)
                        beam(socket+v3(k*0.15,0.122),socket+v3(k*0.214,0.568),0.024,iron,.metal)
                    }
                }
            }
            t=root.moved(V3(0,2.11,-7.404))
            box(.zero,V3(5.85,0.946,0.144),iron,.paint)
            box(V3(0,0.41,0.083),V3(5.72,0.041,0.024),gold,.metal)
            box(V3(0,-0.41,0.083),V3(5.72,0.041,0.024),gold,.metal)
            label("TRURO   /   1894",V3(0,0,0.098),V2(4.78,0.452),0xffdf9a,0)
            for trader in Trader.allCases {stallArt(trader)}
            if lod==0 {marketFlags(root)}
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
        if distance_squared(eye,Coinage.centre)<sq(42) {
            for stall in Trader.allCases {
                let at=stall.seller
                let n=stall.style.person
                let scale=0.948+Float(n%6)*0.022
                let looking=distance_squared(g.visible.pos,at)<sq(15)
                let glance=looking ? clamp(angle(yawOf(g.visible.pos-at)-stall.yaw),-0.56,0.56):0.32*sin(hours*6+Float(n))
                human(v3(at,Coinage.level+0.015),stall.yaw,0.3*Float(n),0,n,scale,detail:distance_squared(eye,at)<sq(17),time:g.visible.clock+Float(n),glance:glance)
            }
            let stall=Trader.recordfair
            let deck=Basis(v3(stall.point(1.12,0),Coinage.level+1.096),stall.yaw)
            t=deck
            cylinder(.zero,0.228,0.022,rgb(0xb8b5a5),24,.metal)
            let active=g.visible.atDeck ? g.visible.pressing:nil
            let turns=active?.phase ?? g.visible.clock*(Pressing.rpm/60)
            t=t.moved(V3(0,0.019,0),turns*tau)
            cylinder(.zero,0.212,0.011,rgb(0x171927),28,.matte)
            cylinder(up*0.009,0.069,0.007,rgb(0xe78c2a),20,.paint)
            box(V3(-0.013,0.016,0.034),V3(0.060,0.004,0.017),rgb(0xa4284f),.paint)
            cylinder(up*0.020,0.007,0.023,rgb(0xddd2aa),8,.metal)
            if let d=active {
                etchedBands(d,t)
                cartridge(deck,d.arm,1-d.drop)
            } else if distance_squared(eye,stall.origin)<sq(11) {
                let r:Float=0.181-0.027*(g.visible.clock/18).truncatingRemainder(dividingBy:1)
                cartridge(deck,PickupArm.angle(r),0)
            }
        }
        t = .identity
    }
}

extension Trader {
    var backdrop:String {
        switch self {
        case .recordfair:return "rackwax"
        case .escapement:return "racktime"
        case .pasties:return "rackbread"
        case .posies:return "rackrose"
        }
    }
    var style:(person:Int,tint:Int) {
        switch self {
        case .recordfair:return (9,0x225265)
        case .escapement:return (48,0x8e382a)
        case .pasties:return (26,0x9c4e2a)
        case .posies:return (43,0x16685f)
        }
    }
}
extension Mesh {
    func etchedBands(_ d:Pressing,_ record:Basis) {
        // The coloured arcs are part of the record. Use the exact same
        // centre and half-angle as the pickup, including during a strike.
        let active=d.cooldown>0 && d.strike ? max(0,d.hits-1):min(2,d.hits)
        let priority=d.order[active]
        func groove(_ r:Float,_ width:Float,_ a:Float,_ b:Float,_ y:Float,_ ink:Int,_ mat:Paint,_ count:Int) {
            func p(_ f:V2,_ delta:Float)->V3 {record.at(v3(f*(r+delta),y))}
            var start=dir(a)
            for step in 1...count {
                let end=dir(mix(a,b,Float(step)/Float(count)))
                quad(p(start,-width),p(start,width),p(end,width),p(end,-width),rgb(ink),mat,normal:up)
                start=end
            }
        }
        for i in 0...2 {
            let r=Pressing.groove[i]
            let live=i==d.selection
            let col=live ? 0x44445c:0x25293a
            groove(r,0.015,0,tau,0.0065,col,.matte,80)
            for line in -2...2 {
                groove(r+Float(line)*0.0056,0.0008,0,tau,0.0072,live ? 0x121321:0x1a1f31,.matte,80)
            }
            let done=d.order.prefix(d.hits).contains(i)
            let mid=Pressing.mark(i)
            let span=tau*(priority==i ? d.halfWidth:0.068)
            let ink=done ? 0x31a88c:priority==i ? 0xe89928:0x655965
            groove(r,0.0126,mid-span,mid+span,0.0082,ink,priority==i ? .lit:.matte,24)
            groove(r,0.013,mid-0.013,mid+0.013,0.0091,priority==i ? 0xfff3d7:0xd8c397,.matte,2)
        }
    }
    func cartridge(_ deck:Basis,_ angle:Float,_ lift:Float) {
        t=deck.moved(v3(PickupArm.pivot,0.054),angle,lift*0.146)
        let steel=rgb(0xc6c8bf)
        let head=V3(0,0,PickupArm.reach)
        let back=V3(0,0,-0.061)
        beam(back,head,0.014,steel,.metal)
        beam(back,back-V3(0,0,0.033),0.036,rgb(0x3b4749),.metal)
        cylinder(V3(0,-0.005,0),0.019,0.018,steel,9,.metal)
        box(head,V3(0.028,0.022,0.060),rgb(0x322e34),.matte)
        box(head+V3(0,-0.015,0.005),V3(0.022,0.010,0.024),rgb(0xff7334),.paint)
        beam(head-up*0.02,head-up*0.029,0.003,steel,.metal)
    }
    func stallArt(_ stall:Trader) {
        guard let model=ArtLibrary.shared?[stall.rawValue,lod] else {return}
        if let shelves=ArtLibrary.shared?[stall.backdrop,lod] {
            t=Basis(v3(stall.shelves,Coinage.level+0.012),stall.yaw)
            drawModel(shelves,t,ArtPaint(accent:rgb(stall.style.tint)))
            if stall == .escapement {
                box(V3(-1.09,1.70,0.21),V3(1.10,0.67,0.03),rgb(0x183a38),.matte)
                label("REPAIRS",V3(-1.09,1.80,0.236),V2(0.92,0.154),0xffdd98,0)
                label("WHILE YOU WAIT",V3(-1.09,1.59,0.236),V2(0.94,0.094),0xeadaba,0)
            }
        }
        t=Basis(v3(stall.origin,Coinage.level+0.011),stall.yaw)
        drawModel(model,t,ArtPaint(accent:rgb(stall.style.tint)))
        label(stall.name,V3(0,2.36,0.383),V2(2.31,0.225),0xffedd6,0)
        if lod==0 {
            for x:Float in [-0.98,0.98] {
                box(V3(x,2.158,0.28),V3(0.22,0.035,0.15),rgb(0x2a2f31),.metal)
                box(V3(x,2.131,0.285),V3(0.19,0.032,0.11),rgb(0xffd178),.lit)
            }
        }
    }
    // Hand-cut triangular bunting hung from alternate iron trusses.
    func marketFlags(_ centre:Basis) {
        let colours=[0xbd4633,0xffdda4,0x267379,0xc78134,0x318896,0xf7e1b5]
        t=centre
        for j in 0..<2 {
            let z:Float=j==0 ? -4.6:4.6
            func tie(_ i:Int)->V3 {
                let f=Float(i)/32
                return V3(-7+14*f,5.05-1.03*f*(4-4*f),z)
            }
            for i in 0..<32 {
                let a=tie(i),b=tie(i+1)
                beam(a,b,0.014,rgb(0x5b392b))
                let apex=(a+b)*0.5+V3(0.015,-0.48,0.117*cos(Float(i)*2.18))
                let l=t.at(lerp(a,b,0.12)),r=t.at(lerp(a,b,0.88)),h=t.at(apex)
                let mid=(r+l)*0.5+V3(0.028,0,0.041)
                let ink=rgb(colours[(i+3*j)%colours.count])
                tri(l,mid,h,ink);tri(mid,r,h,ink*0.85)
            }
        }
    }
}
