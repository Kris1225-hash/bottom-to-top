import Foundation
import simd

/// Meridian, car park 4. The same slabs that support wheels are the
/// visible surface, the camera occluder and the ray-tracing geometry.
private enum DeckPaint {
    static let tar=rgb(0x17303d),iron=rgb(0x394349),blue=rgb(0x31687a),cream=rgb(0xefead7)
    static let green=rgb(0x54896e),orange=rgb(0xd9824e),sky=rgb(0x74b1cf),oxide=rgb(0xac4834)
    static let concrete=rgb(0xa19886),soot=rgb(0x747165),rim=rgb(0xbeb9a6),yellow=rgb(0xe9bb53)
    static let warm=rgb(0xffbe67),white=rgb(0xf1f7df),rail=rgb(0x8f9691),jet=rgb(0x182225)
    static let stripe=[green,orange,sky]
}

extension Mesh {
    private typealias D=MultiStorey
    private typealias C=DeckPaint

    func meridian(_ lod:Int) {
        let before=t
        defer {t=before}
        t = .identity
        for slab in D.slabs {
            if lod>1 && slab.support != .deck(2) && slab.support != .deck(0) {
                if case .apron=slab.support {}else{continue}
            }
            let q=slab.rect,lo=q.lo,hi=q.hi
            let dz=V2(0,q.size.y),dx=V2(q.size.x,0)
            func at(_ p:V2)->V3 {v3(p,slab.top(p))}
            let a=at(lo),b=at(lo+dz),c=at(hi),d=at(lo+dx)
            let down=up*slab.thickness
            let top:V3,kind:Paint
            switch slab.support {
            case .apron:top=rgb(0x544f4d);kind = .road
            case .stair:
                top=rgb(0xafa790);kind = .stone
            case .deck(2):top=rgb(0x716e67);kind = .road
            case .ramp:top=rgb(0x77746c);kind = .paving
            default:top=rgb(0x868079);kind = .paving
            }
            quad(a,b,c,d,top,kind)
            if lod<2 {
                quad(d-down,c-down,b-down,a-down,C.concrete*0.84,.stone)
                if case .stair=slab.support {
                    quad(a,d,d-down,a-down,C.soot,.stone)
                } else {
                    // Only the thickness is filled at either landing.
                    for (x,y) in [(a,d),(d,c),(c,b),(b,a)] {
                        quad(x,y,y-down,x-down,C.concrete,.stone)
                    }
                }
            }
            if case .ramp=slab.support {
                for s:Float in [-1,1] {
                    let m=s<0 ? a:d,n=s<0 ? b:c
                    segment(m+up*0.215,n+up*0.215,0.184,C.rim,.stone,0.48)
                    segment(m+up*0.826,n+up*0.826,0.112,C.yellow,.paint,0.103)
                    if lod==0 {segment(m+up*0.611,n+up*0.611,0.055,C.rail,.metal)}
                    let count=max(1,Int(ceil(distance(m,n)/2.38)))
                    for j in 0..<count {
                        let post=lerp(m,n,Float(j)/Float(count))
                        box(post+up*0.611,V3(0.086,0.423,0.119),C.iron,.metal)
                    }
                }
            }
        }
        for solid in D.solids {
            let s=solid.shape,p=s.p,y=solid.base,w=s.half.x*2,d=s.half.y*2
            let n=solid.level ?? 0
            t=Basis(v3(p,y))
            switch solid.kind {
            case .exterior,.parapet:
                let alongX=w>d,span=max(w,d)
                let direction:Float=alongX ? sign(p.y-D.centre.y):sign(p.x-D.centre.x)
                let angle:Float=alongX ? (direction>0 ? 0:pi):direction*pi*0.5
                t=Basis(v3(p,y),angle)
                meridianWall(n,span,lod)
            case .column:
                if lod<2 {
                    box(V3(0,1.565,0),V3(w,3.13,d),C.rim,.stone)
                    box(V3(0,0.67,0),V3(w+0.014,1.34,d+0.014),C.stripe[n],.paint)
                    box(V3(0,0.13,0),V3(w+0.045,0.26,d+0.045),C.tar,.rubber)
                    if lod==0 {
                        box(V3(0,2.91,0),V3(0.959,0.412,0.959),C.concrete,.stone)
                        for z:Float in [-0.29,0.29] {for x:Float in [-0.29,0.29] {
                            box(V3(x,0.797,z),V3(0.046,0.899,0.046),C.yellow,.paint)
                        }}
                    }
                }
            case .limitBar:
                t=Basis(v3(p,y),w>d ? 0:pi*0.5)
                box(V3(0,0.095,0),V3(8.92,0.194,0.189),C.jet,.metal)
                for i in -8...8 {
                    box(V3(Float(i)*0.529,0.092,0),V3(0.269,0.197,0.2),C.yellow,.paint)
                }
            case .booth:if lod<2 {meridianBooth(lod)}
            case .machine:if lod<2 {meridianMeter(lod)}
            case .rampRail,.stairRail:
                // Small contact blocks are drawn with their actual slope.
                guard max(w,d)>1,lod<2 || n==2 else {continue}
                let l=max(w,d)
                t=Basis(v3(p,y),w>d ? 0:pi/2)
                box(V3(0,0.199,0),V3(l,0.398,0.155),C.concrete,.stone)
                box(V3(0,0.953,0),V3(l,0.094,0.123),solid.kind == .rampRail ? C.yellow:C.green,.paint)
                if lod==0 {box(V3(0,0.682,0),V3(l,0.043,0.055),C.rail,.metal)}
                let count=max(1,Int(ceil(l/2.5)))
                for i in 0...count {
                    let x=l*(Float(i)/Float(count)-0.5)
                    box(V3(x,0.677,0),V3(0.088,0.66,0.086),C.iron,.metal)
                }
            }
        }
        t=Basis(v3(D.centre,D.datum))
        meridianFront(lod)
        if lod<2 {
            meridianServices(lod)
            meridianStair(lod)
        }
        t = .identity
        deckSigns(lod)
    }

    private func meridianWall(_ floor:Int,_ span:Float,_ lod:Int) {
        let roof=floor==2,count=max(1,Int(round(span/5.8))),pitch=span/Float(count)
        let sill:Float=roof ? 1.19:1.263
        box(V3(0,sill*0.5,0),V3(span,sill,0.32),C.concrete,.stone)
        box(V3(0,sill-0.053,0),V3(span,0.106,0.385),C.rim,.stone)
        box(V3(0,0.813,0),V3(span,0.185,0.332),C.stripe[floor],.paint)
        if !roof {
            box(V3(0,2.895,0),V3(span,0.91,0.361),C.soot,.stone)
            box(V3(0,2.527,0.081),V3(span,0.171,0.291),C.rim,.stone)
            box(V3(0,3.108,0.245),V3(span,0.118,0.208),C.tar,.metal)
        }
        for i in 0...count {
            let x=Float(i)*pitch-span*0.5
            if !roof {
                box(V3(x,1.848,0),V3(0.48,1.234,0.325),C.soot,.stone)
                if i>0 && i<count {
                    box(V3(x,1.691,0.257),V3(0.728,3.315,0.275),C.rim,.stone)
                    if lod==0 {
                        box(V3(x,1.68,0.399),V3(0.122,3.312,0.018),C.soot,.stone)
                        box(V3(x-0.23,1.667,0.399),V3(0.022,3.31,0.015),C.concrete,.stone)
                    }
                }
            }
            if lod<2 && i<count {
                let m=x+pitch*0.5
                box(V3(m,0.104,-0.164),V3(pitch-0.023,0.202,0.062),C.iron,.rubber)
                if lod==0 {
                    for u:Float in [-0.19,0.19] {
                        box(V3(m+pitch*u,0.374,0.163),V3(0.14,0.085,0.01),C.soot,.stone)
                    }
                    if !roof {
                        for u:Float in [-0.25,0,0.25] {
                            box(V3(m+pitch*u,1.85,0.092),V3(0.055,1.21,0.063),C.iron,.metal)
                        }
                        box(V3(m,1.615,0.081),V3(pitch,0.045,0.087),C.iron,.metal)
                    }
                }
            }
        }
    }

    /// The giant painted 4 is visible down both approaches. Its concrete
    /// support is entirely outside the two vehicle portals.
    private func meridianFront(_ lod:Int) {
        let root=t
        for side in [true,false] {
            t=side ? root.moved(V3(-11.8,0,33.29)):root.moved(V3(32.79,0,-11.8),pi/2)
            box(V3(0,4.357,0),V3(7.21,8.85,0.478),C.soot,.stone)
            box(V3(0,4.51,0.254),V3(6.89,8.48,0.083),C.tar,.paint)
            for s:Float in [-1,1] {
                box(V3(s*3.53,4.44,0.32),V3(0.201,8.84,0.28),C.concrete,.stone)
                box(V3(s*3.291,4.39,0.312),V3(0.089,8.79,0.044),C.cream,.paint)
            }
            box(V3(0,8.813,0.159),V3(7.37,0.22,0.856),C.rim,.stone)
            for i in 0...1 {
                let dx:Float=i==0 ? 0.235:0,dz:Float=i==0 ? 0.307:0.321
                let ink=i==0 ? C.orange:C.yellow
                func p(_ x:Float,_ y:Float)->V3 {V3(-x-dx,y-dx,dz)}
                panel(p(-2.51,3.43),p(-1.41,3.43),p(1.01,7.89),p(-0.15,7.89),ink,.sign)
                panel(p(-2.51,2.469),p(2.409,2.469),p(2.409,3.467),p(-2.51,3.467),ink,.sign)
                panel(p(0.514,1.185),p(1.606,1.185),p(1.606,7.89),p(0.514,7.89),ink,.sign)
            }
            if lod<=1 {
                label("M E R I D I A N",V3(0,0.65,0.341),V2(5.41,0.403),0xf2eada,0x17303d)
                for s:Float in [-1,1] {
                    let x:Float=s*1.843
                    box(V3(x,8.59,0.528),V3(0.234,0.118,0.876),C.iron,.metal)
                    box(V3(x,8.449,0.813),V3(0.889,0.243,0.398),C.tar,.metal)
                    box(V3(x,8.32,0.813),V3(0.786,0.044,0.371),C.white,.lamp)
                    lamps.append(t.at(V3(x,8.25,0.813)))
                }
            }
        }
        t=root
        for x:Float in [-32.5,32.5] {for z:Float in [-29.9,0,29.9] {
            let s=sign(x),top=V3(x,11.91,z)
            let beacon=top-V3(s*1.93,0,0)
            let warm=z<0 ? C.warm:C.white
            beam(V3(x,6.95,z),top,0.144,C.iron,.metal)
            beam(top,beacon,0.142,C.iron,.metal)
            if lod<2 {beam(top-up*1.27,top-V3(s*1.36,0,0),0.081,C.rail,.metal)}
            box(beacon,V3(1.073,0.285,0.617),C.tar,.metal)
            box(beacon-up*0.169,V3(0.943,0.129,0.538),warm,.lamp)
            lamps.append(t.at(beacon-up*0.26))
        }}
        if lod<2 {
            for x:Float in [-32.5,32.5] {for z:Float in [-32.96,32.96] {
                let pos=V3(x+sign(x)*0.218,3.48,z+sign(z)*0.198)
                box(pos,V3(0.953,8.871,0.943),C.rim,.stone)
                box(pos+V3(sign(x)*0.47,0,0),V3(0.148,8.832,0.241),C.soot,.stone)
                let pipe=pos+V3(sign(x)*0.563,0,0)
                cylinder(pipe,0.087,8.91,C.tar,9,.metal)
                for h:Float in [-3.15,-1.06,0.29,1.85,3.36] {
                    cylinder(pipe+up*h,0.128,0.123,C.iron,9,.metal)
                }
            }}
        }
    }

    private func meridianServices(_ lod:Int) {
        let root=t
        for n in 0..<2 {
            let deck=Float(n)*D.rise
            t=root.moved(up*deck)
            // Match the lighting grid in the world shader. Don't suspend
            // any fluorescent fitting across the ramp mouths.
            for entry in D.tubes where abs(entry.centre.y-D.level(n)-3.004)<0.1 {
                let lamp=entry.centre-t.p,warm=entry.sodium
                box(lamp,V3(2.16,0.136,0.382),C.iron,.metal)
                box(lamp-up*0.075,V3(1.97,0.078,0.288),warm ? C.warm:C.white,.lightbox)
                if lod==0 {
                    for s:Float in [-1,1] {
                        box(lamp+V3(s*0.621,0.053,0),V3(0.083,0.157,0.549),C.rail,.metal)
                    }
                }
            }
            if lod==0 {
                for i in -1...1 {
                    let x=Float(i)*8.82
                    box(V3(x,3.085,0),V3(0.051,0.084,65.77),C.iron,.metal)
                    for z:Float in [-17.34,0,17.34] {
                        box(V3(x,3.073,z+0.647),V3(0.242,0.095,0.246),C.tar,.metal)
                    }
                }
                for s:Float in [-1,1] {
                    for i in 0..<2 {
                        let x=Float(i)*0.182-0.092
                        beam(V3(s*31.98+x,2.941,-32.79),V3(s*31.98+x,2.941,32.79),0.086,i==0 ? C.oxide:C.iron,.metal)
                    }
                    for z:Float in [-27.8,-18.8,-9.8,0,9.8,18.8,27.8] {
                        box(V3(s*31.98,2.945,z),V3(0.521,0.134,0.068),C.rail,.metal)
                    }
                }
            }
        }
        t=root
    }

    private func meridianStair(_ lod:Int) {
        for i in 0...1 {
            let y=Float(i)*D.rise
            for x:Float in [-31.9,-28.9] {
                let a=V3(x,y+1.005,-19),b=V3(x,y+D.rise+1.005,-8)
                beam(a,b,0.127,C.yellow,.paint)
                beam(a-up*0.59,b-up*0.59,0.091,C.iron,.metal)
                if lod==0 {
                    for j in 0...9 {
                        let post=lerp(a,b,Float(j)/9)
                        beam(post-up*1.001,post,0.071,C.rail,.metal)
                    }
                }
            }
        }
        // Shelter spans the last five steps. An open portal leaves the
        // stair fully walkable in either direction.
        let saved=t
        t=t.moved(V3(-30.4,D.rise*2,-9.4))
        for s:Float in [-1,1] {
            let x=s*1.478
            for z:Float in [-1.4,1.39] {
                box(V3(x,1.565,z),V3(0.096,2.949,0.108),C.green,.metal)
            }
            box(V3(x,2.5,0),V3(0.072,0.373,2.771),C.green,.metal)
            if lod==0 {
                for i in -2...2 {box(V3(x,1.723,Float(i)*0.422),V3(0.051,1.233,0.037),C.iron,.metal)}
            }
        }
        box(V3(0,2.833,0),V3(3.113,0.234,3.23),C.tar,.metal)
        box(V3(0,2.72,1.456),V3(3.108,0.24,0.096),C.yellow,.paint)
        box(V3(0,2.664,0.95),V3(1.327,0.133,0.416),C.warm,.lightbox)
        lamps.append(t.at(V3(0,2.48,0.87)))
        label("STAIRS DOWN",V3(-0.54,2.697,1.517),V2(1.74,0.195),0x19303d,0xe9bb53,highway:true)
        // Full-height roof marker reads from the middle of the open deck.
        box(V3(0.92,2.603,1.515),V3(0.99,0.30,0.045),C.sky,.paint)
        label("2 ROOF",V3(0.92,2.568,1.544),V2(0.84,0.124),0x19303d,0,highway:true)
        t=saved
    }

    private func meridianMeter(_ lod:Int) {
        t=t.moved(.zero,pi*0.5)
        box(V3(0,0.635,0),V3(0.426,1.27,0.618),C.tar,.paint)
        box(V3(0,1.178,0.003),V3(0.445,0.274,0.632),C.yellow,.paint)
        box(V3(0,1.211,0.329),V3(0.354,0.137,0.031),C.jet,.metal)
        box(V3(0,1.212,0.349),V3(0.279,0.061,0.017),C.green,.lit)
        box(V3(0,0.855,0.325),V3(0.324,0.039,0.064),C.jet,.metal)
        if lod==0 {
            box(V3(-0.106,0.97,0.325),V3(0.126,0.065,0.064),C.warm,.glow)
            box(V3(0.107,0.943,0.325),V3(0.031,0.109,0.053),C.rail,.metal)
            label("H6 EXIT",V3(0,0.636,0.318),V2(0.337,0.073))
        }
    }

    private func meridianBooth(_ lod:Int) {
        let root=t
        box(V3(0,0.441,0),V3(3.68,0.882,3.581),C.green,.paint)
        box(V3(0,0.121,0),V3(3.73,0.223,3.62),C.iron,.rubber)
        box(V3(0,0.893,0),V3(3.81,0.071,3.688),C.cream,.paint)
        box(V3(0,2.503,0),V3(3.92,0.244,3.82),C.tar,.metal)
        box(V3(0,2.39,0),V3(3.977,0.067,3.873),C.yellow,.paint)
        box(V3(0,1.642,1.729),V3(3.69,1.597,0.11),C.rim,.paint)
        for side:Float in [-1,1] {
            box(V3(1.772,1.625,side*0.871),V3(0.083,1.533,1.78),C.cream,.paint)
            box(V3(side*1.721,1.622,-1.699),V3(0.136,1.522,0.159),C.cream,.metal)
            box(V3(side*1.721,1.622,1.699),V3(0.136,1.522,0.159),C.cream,.metal)
            for z:Float in [-1.778,1.778] {
                box(V3(side*1.08,1.606,z),V3(0.068,1.462,0.087),C.tar,.metal)
            }
        }
        box(V3(-1.709,1.617,0.69),V3(0.099,1.5,0.102),C.cream,.paint)
        box(V3(0,2.315,0),V3(1.223,0.089,0.34),C.white,.lightbox)
        box(V3(-0.86,0.939,-0.733),V3(2.153,0.056,2.129),C.iron,.metal)
        // The counter faces the driver approaching from the ramp.
        box(V3(-0.133,1.227,-1.728),V3(1.964,0.101,0.122),C.rail,.metal)
        box(V3(0,2.077,-1.802),V3(2.365,0.389,0.072),C.tar,.paint)
        label("PAY £1 HERE",V3(0,2.104,-1.85),V2(2.062,0.232),0xe4efdc,0,back:true,highway:true)
        label("DISPLAY TICKET",V3(0,1.951,-1.85),V2(1.85,0.095),0xe9bb53,0,back:true,highway:true)
        t=root.moved(.zero,-pi/2)
        label("TICKETS • £1",V3(0,2.479,1.974),V2(2.94,0.183),0xffedcf,0,highway:true)
        t=root
        if lod==0 {
            for i in -7...7 {
                box(V3(Float(i)*0.237,0.516,-1.801),V3(0.026,0.639,0.024),C.green*0.83,.paint)
                box(V3(-1.842,0.516,Float(i)*0.224),V3(0.026,0.639,0.024),C.green*0.83,.paint)
            }
            // The open book and hinged biscuit tin are separate assets.
            if let book=ArtLibrary.shared?["gatebook",0] {
                drawModel(book,root.moved(V3(-1.528,0.9675,-0.317),-pi/2+0.12),ArtPaint())
            }
            beam(V3(-1.631,0.976,-1.302),V3(-1.601,0.976,-1.45),0.01,C.yellow)
            cylinder(V3(-1.444,1.04,-0.783),0.064,0.147,C.cream,12)
            cylinder(V3(-1.444,1.115,-0.783),0.056,0.006,C.soot,12)
        }
        t=root
    }
}
