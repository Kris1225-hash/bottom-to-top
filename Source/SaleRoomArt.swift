import Foundation
import simd

// The old granite gable, two generations of zinc sheet and the auction
// step are fixed. The bell, clock, bids and everyone on the floor move.
extension TileBuilder {
    func saleRoom() {
        guard tile==Tile(FishQuay.market) else {return}
        let old=mesh.t
        let dock=HallArt(m:mesh,level:lod)
        dock.outside()
        if lod<=1 {dock.inside()}
        mesh.t=old
    }
}

private struct HallArt {
    let m:Mesh
    let level:Int
    let sea=rgb(0x1b4b51),deep=rgb(0x172e37),ivory=rgb(0xfff1cf)
    let zinc=rgb(0x899897),slate=rgb(0x425662),blue=rgb(0x307374)
    let brass=rgb(0xd6a253),oxide=rgb(0x9d5839),white=rgb(0xe5e5d5)
    let brick=rgb(0x87847d),orange=rgb(0xe87036)
    let y=SaleRoom.level
    var fine:Bool {level==0}
    func outside() {
        let hall=Basis(V3(431,y,993.5))
        m.t=hall
        for panel in SaleRoom.panels where !panel.inside || level<2 {
            let core=Basis(v3(panel.box.p,y))
            let d=panel.box.half*2
            let stone=panel.end && panel.box.p.x<410
            let h=panel.height
            m.t=core
            m.box(V3(0,h/2,0),V3(d.x,h,d.y),stone ? brick:panel.inside ? white:zinc,
                  stone ? .graniteBlock:.metal)
            guard level<2 else {continue}
            let outside:Float=panel.end ? (core.p.x>431 ? pi/2:-pi/2):core.p.z>993 ? 0:pi
            for side:Float in [0,pi] {
                let length=panel.end ? d.y:d.x
                let depth=(panel.end ? d.x:d.y)*0.5
                let wall=core.moved(.zero,outside+side)
                m.t=wall
                if !panel.inside {
                    m.box(V3(0,0.61,depth),V3(length,1.22,0.063),brick,.graniteBlock)
                }
                m.box(V3(0,1.23,depth+0.033),V3(length,0.103,0.07),sea,.paint)
                m.box(V3(0,0.153,depth+0.041),V3(length,0.22,0.075),deep,.paint)
                if stone || panel.inside {continue}
                let bays=max(1,Int(round(length/5.1)))
                let span=length/Float(bays)
                for i in 0..<bays {
                    let u=(Float(i)+0.5)*span-length*0.5
                    let post=u+span*0.5-0.071
                    if side==0 && fine {
                        // Narrow folded ribs. A single open fold casts the shadow.
                        let n=Int(ceil(span/0.315))
                        for j in 0..<n {
                            let x=u+(Float(j)/Float(n)-0.5)*span+0.021
                            m.panel(V3(x,1.29,depth),V3(x+0.031,1.29,depth+0.031),
                                    V3(x+0.031,4.86,depth+0.031),V3(x,4.86,depth),zinc*0.86,.metal)
                        }
                    }
                    m.box(V3(post,h*0.5,depth+0.073),V3(0.137,h,0.126),side==0 ? blue:deep,.paint)
                    if span<2.7 {continue}
                    m.box(V3(u,3.63,depth+0.035),V3(span-0.55,1.22,0.089),sea,.paint)
                    let spanLight=span-0.71
                    m.box(V3(u,3.63,depth+0.083),V3(spanLight,1.04,0.018),
                          side==0 ? rgb(0x638089):rgb(0x90aaac),side==0 ? .window:.lightbox)
                    if fine {
                        for k in -2...2 {
                            m.box(V3(u+Float(k)*spanLight/6,3.63,depth+0.11),V3(0.047,1.1,0.05),ivory,.paint)
                        }
                        m.box(V3(u,3.73,depth+0.11),V3(spanLight,0.043,0.054),ivory,.paint)
                        m.box(V3(u,3.022,depth+0.116),V3(spanLight+0.15,0.072,0.187),white,.paint)
                    }
                }
            }
        }
        // Each half roof is a single skin. Opposite inner faces line the nave.
        let pitch=atan2(Float(2.93),11.0)
        for s:Float in [-1,1] {
            m.t=hall.moved(V3(0,6.372,5.56*s),0,-s*pitch)
            m.box(.zero,V3(48.23,0.16,11.97),slate,.roof)
            if level<2 {
                for x in stride(from:Float(-23.4),through:23.5,by:2.6) {
                    m.box(V3(x,0.11,0),V3(0.045,0.052,11.91),zinc*0.84,.metal)
                }
                for x:Float in [-16,-8,8,16] {
                    m.box(V3(x,0.116,0.28*s),V3(3.54,0.091,5.68),deep,.metal)
                    m.box(V3(x,0.179,0.28*s),V3(3.37,0.04,5.48),rgb(0x75939a),.window)
                    m.box(V3(x,0.23,0.28*s),V3(0.085,0.064,5.49),zinc,.metal)
                }
            }
            m.t=hall
            m.box(V3(0,4.782,11.235*s),V3(48.09,0.29,0.23),sea,.paint)
            m.box(V3(0,4.95,11.40*s),V3(48.19,0.106,0.111),ivory,.paint)
            m.t=hall.moved(V3(23.5*s,0,0),s*pi/2)
            for side:Float in [-1,1] {
                let a=V3(-11.12,4.84,side*0.128),b=V3(11.12,4.84,side*0.128),c=V3(0,7.88,side*0.128)
                m.tri(m.t.at(a),m.t.at(b),m.t.at(c),s<0 ? brick:sea,s<0 ? .graniteBlock:.paint,normal:m.t.z*side)
            }
            if level<2 {
                for f:Float in [-1,1] {
                    m.beam(V3(11.4*f,4.97,0.43),V3(0,8.012,0.43),0.18,ivory,.paint)
                }
                for k in -3...3 {
                    m.box(V3(0,6.425+Float(k)*0.13,0.19),V3(2.74,0.073,0.1),deep,.metal)
                }
            }
        }
        m.t=hall
        m.box(V3(0,7.91,0),V3(48.34,0.12,0.31),zinc,.metal)
        let main=Basis(v3(SaleRoom.entrance,y))
        let back=Basis(v3(SaleRoom.rear,y),pi)
        let bay=Basis(V3(454.5,y,998.30),pi/2)
        let spill=Basis(V3(450,y,982.5),pi)
        entrance(main,3.30,2.91,"PENRYN  FISH  MARKET",7.43)
        entrance(back,2.30,2.52,"SALE ROOM",2.45)
        entrance(bay,5.30,3.51,"LOADING    2",3.48)
        entrance(spill,6.28,3.36,"MIND THE EDGE",4.36)
        guard level<2 else {return}
        m.t=main
        m.box(V3(0,3.02,0.98),V3(6.64,0.12,2.17),sea,.metal)
        m.box(V3(0,3.01,2.07),V3(6.67,0.14,0.12),ivory,.paint)
        for f:Float in [-1,1] {
            m.beam(V3(f*2.79,2.27,0.23),V3(f*2.79,2.99,1.83),0.095,deep,.metal)
            m.box(V3(f*1.42,2.89,0.91),V3(1.78,0.081,0.13),white,.lightbox)
        }
        m.lamps.append(main.at(V3(0,2.72,1.44)))
        m.box(V3(-2.38,1.88,0.252),V3(1.37,0.81,0.117),ivory,.paint)
        m.label("IF HANDED A FISH",V3(-2.38,2.028,0.316),V2(1.176,0.156),0x263438,0)
        m.label("HOLD IT",V3(-2.38,1.764,0.316),V2(1.017,0.205),0xb23325,0)
        for f:Float in [-1,1] {
            m.t=hall.moved(V3(f*21,0,11.38))
            m.cylinder(V3(0,2.39,0),0.088,4.78,slate,8,.metal)
            m.box(V3(0,0.14,0),V3(0.32,0.28,0.32),brick,.stone)
        }
        // Shutter over the spare loading bay is always down.
        m.t=Basis(V3(454.5,y,986.6),pi/2)
        m.box(V3(0,1.82,0.211),V3(5.01,3.64,0.113),blue,.metal)
        if fine {
            for k in 1...18 {m.box(V3(0,Float(k)*0.18,0.27),V3(4.97,0.025,0.04),sea,.paint)}
        }
        m.label("1",V3(0,2.20,0.298),V2(0.76,0.77),0xfff3db,0)
    }
    func entrance(_ frame:Basis,_ w:Float,_ h:Float,_ title:String,_ width:Float) {
        m.t=frame
        m.box(V3(0,(4.94+h)/2,0),V3(w,4.94-h,0.28),sea,.paint)
        for s:Float in [-1,1] {
            m.box(V3((w*0.5-0.062)*s,h*0.5,0),V3(0.19,h,0.41),deep,.paint)
            m.box(V3((w*0.5-0.055)*s,0.46,0.216),V3(0.205,0.92,0.102),orange,.paint)
        }
        if level==2 {return}
        let bh=min(1.11,4.54-h)
        let sign=h+(w==3.30 ? Float(1.02):0.75)
        m.box(V3(0,sign,0.27),V3(width+0.49,bh,0.19),deep,.paint)
        for f:Float in [-1,1] {
            m.box(V3(0,sign+f*(bh/2-0.061),0.38),V3(width+0.42,0.045,0.021),brass,.paint)
        }
        m.label(title,V3(0,sign,0.386),V2(width,bh*0.52),0xffefd0,0)
        if w>4 {
            m.box(V3(0,h+0.053,-0.13),V3(w,0.373,0.58),zinc,.metal)
            m.t=frame.moved(V3(0,h+0.06,0.16))
            m.axle(.zero,0.18,w,brass,12,.metal)
        }
    }

    func inside() {
        let hall=Basis(V3(431,y,993.5))
        for i in -4...4 {
            m.t=hall.moved(V3(Float(i)*5.33,0,0))
            m.box(V3(0,4.73,0),V3(0.16,0.19,21.93),deep,.metal)
            for s:Float in [-1,1] {
                m.beam(V3(0,4.75,s*10.98),V3(0,7.72,0),0.122,sea,.metal)
                if fine {
                    m.beam(V3(0,4.72,s*5.4),V3(0,7.73,0),0.09,blue,.metal)
                    m.beam(V3(0,4.72,s*5.4),V3(0,6.18,s*5.4),0.071,blue,.metal)
                }
                for k:Float in [2.27,7.52] {
                    let pos=V3(0,4.32,k*s)
                    m.box(pos,V3(0.38,0.172,2.06),slate,.metal)
                    m.box(pos-up*0.103,V3(0.29,0.062,1.99),white,.lightbox)
                    if abs(i)==3 && k<3 {m.lamps.append(m.t.at(pos-up*0.2))}
                    if fine {
                        for end:Float in [-0.78,0.78] {
                            m.box(pos+V3(0,0.20,end),V3(0.04,0.4,0.04),brass,.metal)
                        }
                    }
                }
            }
        }
        // Clock face and rostrum. A real rim, holes for the bell clapper,
        // and short black lines keep the minutes legible between numerals.
        m.t=Basis(v3(SaleRoom.podium,y),pi/2)
        m.box(V3(0,0.382,0),V3(3.77,0.759,1.63),slate,.flagstone)
        m.box(V3(0,0.789,0),V3(3.84,0.105,1.70),brass,.paint)
        m.box(V3(0,2.383,0),V3(3.25,3.22,0.74),deep,.paint)
        m.box(V3(0,4.002,0),V3(3.61,0.15,1.03),sea,.metal)
        m.label("THE CLOCK IS RIGHT",V3(0,1.171,0.386),V2(2.71,0.254),0xf7d296,0)
        let face=SaleRoom.dial
        m.t=face.moved(.zero,0,-pi/2)
        m.cylinder(V3(0,-0.14,0),1.196,0.235,deep,40,.metal)
        m.cylinder(V3(0,-0.028,0),1.163,0.127,brass,40,.metal)
        m.cylinder(V3(0,0.041,0),1.104,0.035,ivory,40,.paint)
        for tick in 0...60 {
            if !fine && tick%5 != 0 {continue}
            let theta=SaleRoom.angle(at:Float(tick*5))
            let major=tick%5==0
            m.t=face.moved(.zero,0,0,-theta)
            m.box(V3(0,major ? 0.967:1.014,0.061),V3(major ? 0.023:0.011,major ? 0.169:0.079,0.008),
                  tick<6 ? oxide:deep,.paint)
            if major && fine {
                let pos=m.t.at(V3(0,0.758,0.078))
                m.t=Basis(pos,pi/2)
                m.label(String(tick*5),.zero,V2(tick>15 ? 0.245:0.188,0.133),tick<6 ? 0xa13227:0x162f36,0)
            }
        }
        m.t=face
        m.label("P Q",V3(0,-0.406,0.083),V2(0.354,0.149),0x1b4b51,0)
        m.box(V3(0,-0.511,0.081),V3(0.26,0.018,0.007),oxide,.paint)
        m.box(V3(0,0.845,0.08),V3(0.031,0.343,0.023),oxide,.paint)
        m.box(V3(1.431,0.505,-0.082),V3(0.419,0.107,0.49),sea,.paint)
        m.cylinder(V3(1.431,0.65,0),0.182,0.242,brass,16,.metal,top:0.072)
        m.cylinder(V3(1.431,0.545,0),0.197,0.056,brass,16,.metal)
        // Glazed auctioneer's box. The front slides open for the caller.
        m.t=Basis(v3(SaleRoom.hood,y),pi/2)
        m.box(V3(0,0.45,0),V3(3.38,0.9,2.43),sea,.paint)
        m.box(V3(0,0.92,0),V3(3.52,0.08,2.50),slate,.roof)
        m.box(V3(0,3.424,0),V3(3.68,0.119,2.61),blue,.paint)
        m.box(V3(0,3.186,1.176),V3(3.48,0.471,0.16),deep,.paint)
        m.label("AUCTIONEER",V3(0,3.183,1.27),V2(2.84,0.292),0xfbeabe,0)
        for a:Float in [-1,1] {
            for b:Float in [-1,1] {m.box(V3(a*1.62,2.17,b*1.15),V3(0.092,2.5,0.092),ivory,.paint)}
            m.box(V3(a*1.62,2.17,0),V3(0.028,2.47,2.27),rgb(0x446373),.window)
            m.box(V3(a*1.361,2.23,1.125),V3(0.504,1.38,0.051),rgb(0x496977),.window)
        }
        m.box(V3(0,1.30,1.15),V3(3.25,0.726,0.088),zinc,.metal)
        m.box(V3(0,1.632,1.01),V3(3.48,0.112,0.782),brass,.paint)
        // The rail's top has to meet the actual wrists, including player nine.
        m.t=Basis(V3(SaleRoom.railX,y,993.5))
        m.box(V3(0,1.018,0),V3(0.275,0.072,15.73),brass,.metal)
        m.box(V3(0,0.892,0),V3(0.18,0.202,15.72),sea,.paint)
        m.box(V3(0,0.248,0),V3(0.067,0.052,15.73),brass,.metal)
        for i in 0...12 {
            let s=Float(i-6)*SaleRoom.seatSpacing
            m.box(V3(0,0.49,s),V3(0.079,0.98,0.079),blue,.paint)
            m.box(V3(0,0.094,s),V3(0.173,0.19,0.174),deep,.metal)
            if i==0 {continue}
            m.t=Basis(v3(SaleRoom.seat(i),y),-pi/2)
            m.box(V3(0.19,1.071,0.38),V3(0.172,0.034,0.173),deep,.metal)
            m.box(V3(-0.128,1.06,0.38),V3(0.28,0.015,0.2),ivory,.paint)
            m.t=m.t.moved(V3(-0.128,1.071,0.38),pi,pi/2)
            m.label(String(i),.zero,V2(0.182,0.148),0x2a3433,0)
            m.t=Basis(V3(SaleRoom.railX,y,993.5))
        }
        m.t=hall
        for i in 0..<3 {
            let step=Float(i),w=3.75-step*0.94,d=16.09-step*0.94
            let p=V3(-7.175,0.0725+step*0.145,-0.025)
            m.box(p,V3(w,0.145,d),rgb(0x9f9e93),.flagstone)
            for s:Float in [-1,1] {
                m.box(p+V3((w/2-0.051)*s,0.073,0),V3(0.088,0.005,d),ivory,.mark)
            }
        }
        foyer()
    }

    func foyer() {
        for (mark,w,d,h) in [(SaleRoom.table,Float(0.73),Float(2.17),Float(0.93)),
                            (V2(430.87,1001.95),0.45,1.87,0.48),(SaleRoom.cake,2.82,0.86,0.852)] {
            m.t=Basis(v3(mark,y))
            m.box(V3(0,h-0.055,0),V3(w,0.11,d),white,.paint)
            for a:Float in [-1,1] {for b:Float in [-1,1] {
                m.box(V3(a*(w/2-0.09),h/2,b*(d/2-0.09)),V3(0.083,h,0.083),deep,.metal)
            }}
        }
        m.t=Basis(v3(SaleRoom.table,y),pi/2)
        m.box(V3(-0.47,0.953,0),V3(0.59,0.042,0.37),oxide,.matte)
        m.box(V3(-0.47,0.981,0),V3(0.55,0.015,0.35),ivory)
        m.box(V3(-0.47,0.989,0),V3(0.008,0.003,0.35),zinc)
        m.box(V3(0.49,1.02,0),V3(0.41,0.18,0.31),blue,.paint)
        if fine {
            m.beam(V3(-0.321,0.994,0.11),V3(-0.238,0.994,-0.052),0.011,orange)
            m.cylinder(V3(0.11,0.996,0),0.051,0.127,ivory,9,.paint)
        }
        m.t=Basis(v3(SaleRoom.bath,y))
        m.box(V3(0,0.021,0),V3(1.78,0.037,1.54),deep,.rubber)
        m.box(V3(0,0.043,0),V3(1.63,0.017,1.41),blue,.canal)
        for s:Float in [-1,1] {
            m.box(V3(s*0.877,0.046,0),V3(0.068,0.099,1.55),brass,.metal)
        }
        m.t=Basis(v3(SaleRoom.board,y),pi)
        m.box(V3(0,1.833,0),V3(2.81,1.28,0.1),deep,.paint)
        m.box(V3(0,1.833,0.049),V3(2.62,1.11,0.052),ivory)
        for (i,s) in ["LOT 48     8 O'CLOCK","THE SEA THRIFT     PQ 64","THEN CAKE"].enumerated() {
            m.label(s,V3(0,2.10-Float(i)*0.29,0.081),V2(i==2 ? 1.31:2.37,0.198),i==2 ? 0xb63220:0x163638,0)
        }
        m.t=Basis(v3(SaleRoom.charger,y),pi)
        m.box(V3(0,0.23,0),V3(2.08,0.46,0.943),slate,.metal)
        m.box(V3(0.37,0.929,0),V3(0.909,0.937,0.75),orange,.paint)
        m.box(V3(0.37,1.183,0.393),V3(0.802,0.302,0.074),deep,.paint)
        for i in 0...5 {
            m.box(V3(0.127+Float(i)*0.10,0.72,0.389),V3(0.034,0.32,0.028),deep,.rubber)
        }
        m.cylinder(V3(-0.59,0.879,0.022),0.273,0.793,zinc,12,.metal)
        m.cylinder(V3(-0.59,1.304,0.022),0.299,0.073,deep,12,.paint)
        m.box(V3(-0.59,0.777,0.357),V3(0.051,0.068,0.221),brass,.metal)
        m.box(V3(0,1.807,-0.475),V3(2.18,0.357,0.036),ivory,.paint)
        m.label("DO NOT UNPLUG FOR URN",V3(0,1.81,-0.452),V2(1.96,0.147),0x993723,0)
        for side:Float in [-1,1] {
            m.t=Basis(v3(SaleRoom.side,y),side*pi/2)
            m.box(V3(0,3.922,0),V3(3.05,1.49,0.39),blue,.metal)
            m.label("SHUT IT",V3(0,3.556,0.207),V2(1.84,0.319),0xffe9b7,0)
        }
        // Flexible strips at the jambs, the centre looped up clear of Jo.
        for k in -6...6 {
            let d=Float(abs(k)),h:Float=d>4 ? 3.09:0.46+0.17*d
            m.box(V3(Float(k)*0.207,3.19-h*0.5,0),V3(0.213,h,0.064),
                  k%2==0 ? rgb(0x487984):rgb(0x74a5a5),.window)
        }
    }
}

extension SaleRoom {
    static let dial=Basis(V3(409.20+0.61,level+2.678,993.5),pi/2)
    static func angle(at price:Float)->Float {mix(pi/12,tau-pi/12,clamp(price,0,300)/300)}
}
