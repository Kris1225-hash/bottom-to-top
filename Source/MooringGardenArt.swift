import Foundation
import simd

private enum MooringPaint {
    static let pine=rgb(0x795c46),seat=rgb(0x9b7558),end=rgb(0x584633)
    static let stone=rgb(0xa99e86),iron=rgb(0x3d5048),felt=rgb(0x41483f)
    static let green=rgb(0x617769),glass=rgb(0x416167),chalk=rgb(0xd7c399)
    static let soil=rgb(0x655340),lime=rgb(0x8b985b)
}

extension Mesh {
    func mooringGardenProp(_ prop:MooringProp,_ lod:Int) {
        let old=t
        defer {t=old}
        t=Basis(v3(prop.p,prop.y),prop.yaw)
        switch prop.kind {
        case .shed,.store:mooringStore(prop,lod)
        case .raisedBed:mooringBed(prop,lod)
        case .bench:mooringSeat(prop,lod)
        case .butt,.bin:
            if lod<2 {mooringBin(prop,lod)}
        case .notice:
            if lod<2 {mooringNotice(prop,lod)}
        case .play:
            if lod==0 {mooringChalk(prop)}
        case .bikeHoop:
            if lod<2 {mooringRacks(prop,lod)}
        case .office:mooringOffice(prop,lod)
        }
    }

    private func mooringStore(_ prop:MooringProp,_ lod:Int) {
        typealias C=MooringPaint
        let potting=prop.kind == .store
        let w=prop.size.x,d=prop.size.y
        let x=w*0.5,z=d*0.5,h:Float=potting ? 1.90:2.06
        let siding=potting ? rgb(0x8b755c):rgb(0x507063)
        // Low brick plinth and painted cladding, with wraparound roof felt.
        box(V3(0,0.081,0),V3(w+0.10,0.19,d+0.10),rgb(0x8a6555),.redBrick,base:false)
        box(V3(0,h*0.5+0.065,0),V3(w,h-0.13,d),siding,.matte,base:false)
        let y=prop.height-0.049
        if potting {
            let lower:Float=1.98
            panel(V3(-x-0.11,lower,-z-0.12),V3(-x-0.11,y,z+0.14),
                  V3(x+0.11,y,z+0.14),V3(x+0.11,lower,-z-0.12),C.felt,.roof)
            beam(V3(-x-0.12,y-0.04,z+0.135),V3(x+0.12,y-0.04,z+0.135),0.083,C.end,.matte,0.11)
            panel(V3(-x,h,z),V3(x,h,z),V3(x,y-0.05,z),V3(-x,y-0.05,z),siding,.matte)
        } else {
            for s:Float in [-1,1] {
                panel(V3(0,y,-z-0.13),V3(0,y,z+0.16),V3(s*(x+0.13),h,z+0.16),
                      V3(s*(x+0.13),h,-z-0.13),C.felt*(s>0 ? 1.06:0.87),.roof)
                beam(V3(0,y,z+0.167),V3(s*(x+0.13),h,z+0.167),0.086,C.end,.matte,0.099)
                tri(t.at(V3(-x,h,s*z)),t.at(V3(x,h,s*z)),t.at(V3(0,y-0.049,s*z)),siding,.matte)
            }
            beam(V3(0,y,-z-0.138),V3(0,y,z+0.177),0.084,C.felt*0.84,.roof,0.119)
        }
        if lod>=2 {return}
        let boards=lod==0 ? 12:6
        for i in 0..<boards {
            let v=0.21+(h-0.29)*Float(i)/Float(boards)
            let gauge:Float=lod==0 ? 0.031:0.043
            let shadow=siding*(i%4==0 ? 0.69:0.81)
            if !potting || i<boards-1 {
                box(V3(0,v,z+0.006),V3(w-0.055,gauge,0.028),shadow)
            }
            box(V3(-x-0.012,v,0),V3(0.031,gauge,d-0.05),shadow)
            box(V3(x+0.012,v,0),V3(0.031,gauge,d-0.05),shadow*0.87)
        }
        for a:Float in [-1,1] {for b:Float in [-1,1] {
            box(V3(a*(x-0.013),h*0.5+0.058,b*(z-0.012)),V3(0.098,h-0.11,0.095),
                siding*0.68,.matte)
        }}
        let door:Float=potting ? -0.56:0.36
        let sill=V3(door,0.104,z+0.12)
        box(sill,V3(1.08,0.13,0.29),C.stone,.stone)
        box(V3(door,0.963,z+0.042),V3(1.025,1.72,0.10),C.end)
        box(V3(door,0.977,z+0.101),V3(0.866,1.589,0.056),siding*0.82)
        if lod==0 {
            for i in -2...2 {
                let u=door+Float(i)*0.138
                box(V3(u,0.970,z+0.138),V3(0.016,1.53,0.013),siding*0.59)
            }
            for y:Float in [0.38,1.52] {
                box(V3(door-0.374,y,z+0.158),V3(0.183,0.063,0.027),C.iron,.metal)
            }
            box(V3(door+0.348,1.11,z+0.155),V3(0.167,0.046,0.056),C.iron,.metal)
        }
        let u:Float=potting ? 0.56:-0.635
        let win=V3(u,potting ? 1.42:1.35,z+0.045)
        box(win,V3(0.82,0.77,0.074),C.end)
        box(win+V3(0,0,0.057),V3(0.702,0.655,0.031),C.glass*0.79,.window)
        box(win+V3(0,-0.387,0.075),V3(0.927,0.072,0.156),C.pine)
        if lod==0 {
            beam(win+V3(0,-0.322,0.075),win+V3(0,0.322,0.075),0.044,C.stone)
            beam(win+V3(-0.35,0.009,0.075),win+V3(0.35,0.009,0.075),0.047,C.stone)
        }
    }

    private func mooringBed(_ prop:MooringProp,_ lod:Int) {
        typealias C=MooringPaint
        let x=prop.size.x*0.5,z=prop.size.y*0.5
        let side:Float=0.099,h:Float=0.276
        box(V3(0,h*0.51,0),V3(2*x-0.18,h,2*z-0.18),C.soil,.gravel,base:false)
        for s:Float in [-1,1] {
            box(V3(s*(x-side*0.5),h*0.52,0),V3(side,h,2*z),C.pine*(s>0 ? 1:0.89))
            box(V3(0,h*0.52,s*(z-side*0.5)),V3(2*x-2*side,h,side),C.pine*0.94)
            if lod==0 {
                for a:Float in [-1,1] {
                    box(V3(s*(x-0.077),0.151,a*(z-0.075)),V3(0.087,0.304,0.086),C.end)
                    box(V3(s*(x+0.002),0.158,a*(z-0.114)),V3(0.015,0.034,0.040),C.iron,.metal)
                }
            }
        }
        if lod>=2 {return}
        let green=prop.variant == 2 ? rgb(0x587153):prop.variant == 3 ? rgb(0x7c834e):C.lime
        let count=max(2,Int(z/0.39))
        let rows=lod==0 ? 2:1
        var rng=RNG(Tile(prop.p,2).seed)
        for row in 0..<rows {
            let r=(Float(row+1)/Float(rows+1)-0.5)*2*x
            let step=lod==0 ? 1:3
            beam(V3(r,h+0.007,-z+0.17),V3(r,h+0.007,z-0.17),0.082,C.soil*0.83,.gravel,0.02)
            for j in stride(from:0,to:count,by:step) {
                let t=(Float(j)+0.44)/Float(count)
                let zz=mix(-z+0.22,z-0.22,t)+rng.range(-0.064,0.064)
                let p=V3(r+rng.range(-0.077,0.077),h+0.084,zz)
                let tone=green*rng.range(0.72,1.17)
                if prop.variant==0 || prop.variant==2 {
                    crown(p,V3(0.14,0.143,0.13),tone,4,.leaf)
                    if lod==0 && prop.variant==2 && j%3==1 {
                        crown(p+V3(-0.061,0.018,0.063),V3(repeating:0.051),rgb(0xb88949),4,.leaf)
                    }
                } else {
                    for s:Float in [-1,1] {
                        let tip=p+V3(s*0.082,0.13+Float(j%3)*0.04,s*0.032)
                        tri(self.t.at(p+V3(-0.024,-0.083,0)),self.t.at(tip),
                            self.t.at(p+V3(0.028,-0.084,0)),tone,.leaf)
                        tri(self.t.at(p+V3(0,-0.081,-0.026)),self.t.at(tip),
                            self.t.at(p+V3(0,-0.085,0.031)),tone*0.88,.leaf)
                    }
                }
            }
        }
    }

    private func mooringSeat(_ prop:MooringProp,_ lod:Int) {
        typealias C=MooringPaint
        let w=prop.size.x
        let slots=lod==0 ? 4:2
        for i in 0..<slots {
            let depth:Float=0.43/Float(slots)
            let z=0.116+(Float(i)+0.5-Float(slots)*0.5)*depth
            box(V3(0,0.466,z),V3(w,0.068,depth-0.012),C.seat*(0.94+Float(i%3)*0.06))
        }
        let n=lod==0 ? 3:2
        for i in 0..<n {
            let y=0.588+Float(i+1)*0.258/Float(n+1)
            box(V3(0,y,-0.217-Float(i)*0.013),V3(w,0.202/Float(n),0.067),
                C.seat*(0.97+Float(i%2)*0.069))
        }
        for s:Float in [-1,1] {
            let x=s*w*0.369
            box(V3(x,0.204,0.075),V3(0.106,0.427,0.345),C.iron,.metal)
            beam(V3(x,0.396,-0.129),V3(x,0.864,-0.266),0.057,C.iron,.metal)
            box(V3(x,0.039,0.079),V3(0.24,0.081,0.43),C.stone,.stone)
            if lod==0 {
                beam(V3(x,0.48,0.18),V3(x,0.592,0.169),0.043,C.iron,.metal)
                beam(V3(x,0.592,0.169),V3(x,0.616,-0.160),0.049,C.iron,.metal)
            }
        }
    }

    private func mooringBin(_ prop:MooringProp,_ lod:Int) {
        typealias C=MooringPaint
        let water=prop.kind == .butt
        let h=prop.height,r=min(prop.size.x,prop.size.y)*0.48
        let colour=water ? rgb(prop.variant==0 ? 0x5a7462:0x727558):rgb(0x596b51)
        let n=lod==0 ? 12:7
        cylinder(V3(0,h*0.47,0),r*0.86,h*0.92,colour,n,.metal,top:r)
        cylinder(V3(0,h*0.933,0),r*1.02,h*0.111,colour*0.86,n,.metal,top:r*0.91)
        if lod==0 {
            for u:Float in [0.18,0.67,0.86] {
                cylinder(V3(0,h*u,0),r*(0.884+0.143*u),0.038,C.iron,n,.metal,cap:false)
            }
            if water {
                beam(V3(r*0.84,h*0.23,0),V3(r*0.994,h*0.23,0),0.038,rgb(0xa28351),.metal)
                beam(V3(r*0.989,h*0.23,0),V3(r*0.989,h*0.16,0),0.032,rgb(0xa28351),.metal)
            } else {
                box(V3(0,h*0.805,r*0.906),V3(r*1.3,0.088,0.034),rgb(0x293732))
            }
        }
    }

    private func mooringNotice(_ prop:MooringProp,_ lod:Int) {
        typealias C=MooringPaint
        for s:Float in [-1,1] {
            box(V3(s*0.51,0.84,0),V3(0.086,1.68,0.091),C.iron,.metal)
            box(V3(s*0.51,0.076,0),V3(0.196,0.154,0.204),C.stone,.stone)
        }
        box(V3(0,1.329,0.028),V3(1.325,0.655,0.129),C.iron,.metal)
        box(V3(0,1.322,0.098),V3(1.221,0.548,0.021),rgb(0xd3c8a7),.sign)
        box(V3(0,1.488,0.113),V3(1.231,0.193,0.012),rgb(0x314c45),.sign)
        label("BASIN GARDENS",V3(0,1.486,0.125),V2(1.145,0.132),0xece0bf,highway:true)
        if lod==0 {
            // Two walking links flank the allotments. Only the local path
            // through the central opening is depicted on the plaque.
            let dark=rgb(0x617463),water=rgb(0x688b8b)
            box(V3(0.318,1.24,0.114),V3(0.21,0.215,0.007),water)
            box(V3(-0.114,1.269,0.115),V3(0.516,0.035,0.006),dark)
            box(V3(-0.194,1.184,0.115),V3(0.359,0.037,0.006),dark)
            box(V3(-0.357,1.225,0.115),V3(0.035,0.118,0.007),dark)
            box(V3(0.174,1.225,0.115),V3(0.028,0.117,0.007),dark)
        }
    }

    private func mooringRacks(_ prop:MooringProp,_ lod:Int) {
        typealias C=MooringPaint
        for x:Float in [-0.39,0.39] {
            let trace=[
                V3(x,0,-0.19),V3(x,0.581,-0.19),V3(x,0.724,-0.113),
                V3(x,0.724,0.113),V3(x,0.581,0.19),V3(x,0,0.19)
            ]
            for i in 1..<trace.count {beam(trace[i-1],trace[i],0.042,C.iron,.metal)}
            if lod==0 {
                for z:Float in [-0.19,0.19] {box(V3(x,0.021,z),V3(0.111,0.049,0.109),C.stone,.stone)}
            }
        }
    }

    private func mooringChalk(_ prop:MooringProp) {
        let old=t
        var index=0
        for (i,centres) in [[Float(0)],[0],[-0.28,0.28],[0],[-0.28,0.28],[0]].enumerated() {
            let z=(Float(i)-2.5)*0.464
            for x in centres {
                index+=1
                let colour=rgb(index%4==0 ? 0xb9a39b:0xd1c3a0)
                for s:Float in [-1,1] {
                    panel(V3(x-0.246,0.006,z+s*0.204),V3(x-0.246,0.006,z+s*0.204+0.016),
                          V3(x+0.241,0.006,z+s*0.204+0.016),V3(x+0.241,0.006,z+s*0.204),colour,.mark)
                    panel(V3(x+s*0.235,0.006,z-0.201),V3(x+s*0.235,0.006,z+0.201),
                          V3(x+s*0.235+0.016,0.006,z+0.201),V3(x+s*0.235+0.016,0.006,z-0.201),colour,.mark)
                }
            }
        }
        t=old
    }

    private func mooringOffice(_ prop:MooringProp,_ lod:Int) {
        typealias C=MooringPaint
        let w=prop.size.x
        let palette=prop.variant%2==0 ? rgb(0x948a77):rgb(0x8b8e80)
        // A low course of warm ashlar and a second, narrow capping course.
        // Panels above it are vents or high windows, rather than trompe
        // l'oeil entrances into the still-solid original block.
        box(V3(0,0.390,-0.033),V3(w,0.90,0.119),palette,.graniteBlock,base:false)
        box(V3(0,0.826,0.027),V3(w+0.031,0.084,0.052),C.stone,.stone)
        if lod>=2 {return}
        let n=max(2,Int(w/3.95)),spacing=w/Float(n)
        for i in 0..<n {
            let x=(Float(i)+0.5)*spacing-w*0.5
            let window=(i+prop.variant)%3 != 2
            let wide=spacing*(window ? 0.67:0.44)
            let y:Float=window ? 1.585:1.295
            let h:Float=window ? 0.653:0.383
            box(V3(x,y,0.017),V3(wide+0.075,h+0.066,0.064),C.iron,.metal)
            panel(V3(x-wide*0.5,y-h*0.5,0.067),V3(x+wide*0.5,y-h*0.5,0.067),
                  V3(x+wide*0.5,y+h*0.5,0.067),V3(x-wide*0.5,y+h*0.5,0.067),
                  window ? C.glass*0.91:C.iron*0.73,window ? .office:.metal)
            box(V3(x,y-h*0.5-0.018,0.067),V3(wide+0.14,0.048,0.084),C.stone,.stone)
            if lod==0 && window {
                box(V3(x,y,0.076),V3(0.033,h,0.021),C.iron,.metal)
                box(V3(x,y+0.123,0.076),V3(wide,0.037,0.021),C.iron,.metal)
            } else if lod==0 {
                for j in -2...2 {
                    box(V3(x,y+Float(j)*0.056,0.072),V3(wide*0.892,0.016,0.024),C.iron,.metal)
                }
            }
        }
    }
}
