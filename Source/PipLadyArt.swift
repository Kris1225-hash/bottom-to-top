import Foundation
import simd

private enum PipLadyWax {
    static let mac=rgb(0xc9b990),seam=rgb(0x9e8b66),facing=rgb(0xd1bd9b),fold=rgb(0xb29b74)
    static let resin=rgb(0xdebb93),plaster=rgb(0xe8d6ae),hair=rgb(0x5e4836),hairline=rgb(0x715940)
    static let lip=rgb(0xab7962),buckle=rgb(0x9e8153),bag=rgb(0x473a2f),edge=rgb(0x746252)
    static let sole=rgb(0x292622),leather=rgb(0x594638),glaucous=rgb(0x7b836d)
    static let steel=rgb(0x5e645d),oxidised=rgb(0x68665c)
}

/// Individually rigid pieces for a showroom dummy. Revolved coat and head
/// sections, lenses and seams are authored once in mannequin-local metres.
private struct PipLadyCast {
    struct Loop {
        let y,x,z,offset:Float
        init(_ y:Float,_ x:Float,_ z:Float,_ offset:Float=0) {
            self.y=y;self.x=x;self.z=z;self.offset=offset
        }
        func at(_ d:V2)->V3 {V3(d.x*x,y,d.y*z+offset)}
    }

    static let forms=[PipLadyCast(0),PipLadyCast(1),PipLadyCast(2)]
    let torso,head,hood,arms,bag,thigh,shin,shoe,disk:[Vertex]

    init(_ detail:Int) {
        let mesh=Mesh(),n=detail==0 ? 18:detail==1 ? 11:7
        func part(_ draw:()->Void)->[Vertex] {
            mesh.v=[]
            draw()
            return mesh.v
        }
        let q=PipLadyWax.self
        let body:[Loop]=[
            Loop(-0.194,0.216,0.151,-0.023),Loop(-0.156,0.209,0.153,-0.008),
            Loop(-0.045,0.190,0.153),Loop(0.091,0.162,0.136,-0.002),
            Loop(0.191,0.150,0.121,0.005),Loop(0.282,0.170,0.139,0.006),
            Loop(0.393,0.200,0.137,0.009),Loop(0.447,0.174,0.101,0.002),
            Loop(0.475,0.067,0.062,-0.004)
        ]
        torso=part {
            Self.profile(mesh,body,n,q.mac)
            // Flat turn of the collar, lapels and storm flap. The narrow
            // raised welt gives the waxed face cloth a fitted silhouette.
            mesh.cylinder(V3(0,0.485,-0.005),0.053,0.096,q.resin,max(6,n/2),.matte)
            for sign:Float in [-1,1] {
                let a=V3(sign*0.066,0.473,0.045)
                let b=V3(sign*0.137,0.429,0.114)
                let c=V3(sign*0.127,0.370,0.127)
                let d=V3(sign*0.031,0.268,0.150)
                mesh.quad(a,b,c,d,q.facing)
                if detail<2 {
                    mesh.beam(b,c,0.006,q.seam,.matte,0.004)
                    mesh.beam(c,d,0.0045,q.seam,.matte,0.004)
                    mesh.tri(V3(sign*0.170,0.382,-0.134),V3(sign*0.039,0.332,-0.141),
                             V3(sign*0.070,0.421,-0.116),q.fold)
                    mesh.beam(V3(sign*0.065,0.108,-0.124),V3(sign*0.070,-0.175,-0.162),0.004,q.seam)
                    let x=sign*0.102
                    mesh.beam(V3(x,0.016,0.151),V3(x+sign*0.044,0.076,0.135),0.011,q.fold,.matte,0.007)
                    for y:Float in [0.285,0.229,0.157,0.087] {
                        mesh.t=Basis(V3(sign*0.045,y,y>=0.264 ? 0.150:0.137),0,pi/2)
                        mesh.cylinder(.zero,0.009,0.003,q.buckle,detail==0 ? 7:5,.metal)
                    }
                    mesh.t = .identity
                }
            }
            Self.profile(mesh,[Loop(0.126,0.161,0.135),Loop(0.150,0.157,0.133)],n,q.fold,cap:false)
            if detail<2 {
                mesh.box(V3(0.013,0.138,0.137),V3(0.038,0.025,0.009),q.buckle,.metal)
                mesh.box(V3(0.013,0.138,0.142),V3(0.025,0.014,0.004),q.seam)
                mesh.beam(V3(-0.015,-0.167,0.135),V3(-0.015,0.110,0.148),0.005,q.seam,.matte,0.003)
                mesh.beam(V3(-0.015,0.150,0.136),V3(-0.015,0.278,0.147),0.005,q.seam,.matte,0.003)
            }
        }
        arms=part {
            for side:Float in [-1,1] {
                let shoulder=V3(side*0.153,0.407,0.003)
                let elbow=V3(side*0.220,0.251,0.010)
                let wrist=V3(side*0.216,0.094,0.033)
                Self.limb(mesh,shoulder,elbow,0.064,0.054,q.mac,max(n/2,5))
                Self.limb(mesh,elbow,wrist,0.054,0.039,q.mac,max(n/2,5))
                Self.limb(mesh,wrist+up*0.033,wrist,0.043,0.040,q.fold,max(n/2,5))
                let fingers=wrist+V3(-side*0.010,-0.080,0.025)
                Self.limb(mesh,wrist,fingers,0.032,0.023,q.resin,max(n/2,5))
                if detail==0 {
                    Self.limb(mesh,wrist+V3(-side*0.013,-0.015,0.031),
                              wrist+V3(-side*0.008,-0.054,0.046),0.010,0.006,q.resin,5)
                    for j in 1...3 {
                        let s=Float(j)
                        mesh.beam(fingers+V3(side*0.019,0.005,0.007*s),
                                  fingers+V3(side*0.026,0.046,0.008*s),0.0017,q.seam)
                    }
                }
            }
        }
        bag=part {
            let x:Float=0.244
            mesh.t=Basis(V3(x,-0.070,0.086),0.19,-0.06,0.08)
            let satchel=[Loop(-0.141,0.101,0.052),Loop(-0.126,0.117,0.056),Loop(0.020,0.102,0.046),Loop(0.042,0.088,0.037)]
            Self.profile(mesh,satchel,detail<2 ? 10:6,q.bag)
            let a=V3(-0.098,0.023,0.036),b=V3(0.098,0.023,0.036)
            let c=V3(0.077,-0.053,0.056),d=V3(-0.077,-0.053,0.056)
            mesh.panel(a,b,c,d,q.edge)
            mesh.box(V3(0,-0.042,0.059),V3(0.035,0.023,0.008),q.buckle,.metal)
            mesh.beam(V3(-0.075,0.041,0.012),V3(-0.060,0.157,0.008),0.011,q.bag)
            mesh.beam(V3(-0.060,0.157,0.008),V3(-0.026,0.186,0.003),0.011,q.bag)
            mesh.beam(V3(-0.026,0.186,0.003),V3(0.047,0.187,0.002),0.011,q.bag)
            mesh.beam(V3(0.047,0.187,0.002),V3(0.080,0.049,0.011),0.011,q.bag)
            mesh.t = .identity
        }
        head=part {
            let cheeks:[Loop]=[
                Loop(0.492,0.047,0.041,-0.006),Loop(0.514,0.042,0.046,-0.009),
                Loop(0.527,0.042,0.053,0.010),Loop(0.553,0.063,0.063,0.001),
                Loop(0.588,0.077,0.070),Loop(0.631,0.081,0.070,-0.003),
                Loop(0.670,0.081,0.067,-0.007),Loop(0.707,0.071,0.059,-0.009),
                Loop(0.733,0.044,0.039,-0.012),Loop(0.740,0.009,0.011,-0.015)
            ]
            Self.profile(mesh,cheeks,n,q.resin,.matte)
            for side:Float in [-1,1] {
                mesh.t=Basis(V3(side*0.077,0.603,-0.011),0.11*side)
                Self.profile(mesh,[Loop(-0.032,0.008,0.012),Loop(0,0.013,0.018),Loop(0.023,0.004,0.009)],6,q.resin)
            }
            mesh.t = .identity
            // Fastened waves cast into the wig rather than loose strands.
            let wig:[Loop]=[
                Loop(0.589,0.080,0.078,-0.011),Loop(0.651,0.087,0.078,-0.009),
                Loop(0.702,0.084,0.075,-0.009),Loop(0.736,0.070,0.062,-0.013),Loop(0.758,0.027,0.036,-0.015)
            ]
            let hairStart:Float=1.19
            Self.profile(mesh,wig,n,q.hair,cap:false,span:hairStart...(tau-hairStart))
            mesh.tri(V3(-0.079,0.678,0.035),V3(0.029,0.704,0.059),V3(-0.021,0.753,0.016),q.hair)
            mesh.tri(V3(0.080,0.666,0.031),V3(-0.017,0.712,0.064),V3(-0.021,0.753,0.016),q.hair)
            mesh.tri(V3(-0.079,0.678,0.035),V3(-0.021,0.753,0.016),V3(-0.017,0.712,0.064),q.hairline)
            mesh.tri(V3(0.080,0.666,0.031),V3(-0.021,0.753,0.016),V3(0.051,0.732,0.035),q.hairline)
            Self.features(mesh,detail)
        }
        hood=part {
            let vinyl:[Loop]=[
                Loop(0.553,0.065,0.066,-0.009),Loop(0.594,0.092,0.094,-0.011),
                Loop(0.659,0.100,0.090,-0.008),Loop(0.720,0.095,0.082,-0.007),
                Loop(0.758,0.078,0.066,-0.011),Loop(0.780,0.029,0.039,-0.019),
                Loop(0.783,0.008,0.014,-0.017)
            ]
            let arc:ClosedRange<Float>=0.91...(tau-0.91)
            let tinted=rgb(0xb0b09e)
            Self.profile(mesh,vinyl,n,tinted,.clearCab,cap:false,span:arc)
            for sweep in [arc.lowerBound,arc.upperBound] {
                let direction=dir(sweep)
                let edge=vinyl.map{$0.at(direction)}
                for i in 1..<edge.count {
                    Self.limb(mesh,edge[i-1],edge[i],0.0026,0.0026,rgb(0xb6b6a5),5,.clearCab)
                }
                let tie=V3(0.018,0.506,0.067)
                Self.limb(mesh,edge[0],tie,0.0035,0.0033,rgb(0xb6b6a5),5,.clearCab)
            }
            mesh.tri(V3(0.018,0.504,0.067),V3(0.053,0.473,0.082),V3(0.057,0.488,0.073),tinted,.clearCab)
            mesh.tri(V3(0.018,0.504,0.067),V3(-0.017,0.476,0.076),V3(-0.008,0.487,0.076),tinted,.clearCab)
        }
        thigh=part {
            Self.profile(mesh,[Loop(-PipLady.thighLength-0.015,0.059,0.049),Loop(-0.215,0.067,0.073),
                               Loop(-0.089,0.080,0.086,0.006),Loop(0.016,0.083,0.080)],max(n/2,5),q.fold)
            if detail==0 {
                mesh.beam(V3(0.067,-0.048,0.052),V3(0.045,-0.288,0.049),0.004,q.seam,.matte,0.003)
            }
        }
        shin=part {
            Self.profile(mesh,[Loop(-PipLady.shinLength-0.005,0.035,0.033),Loop(-0.255,0.038,0.040),
                               Loop(-0.170,0.046,0.053,-0.009),Loop(-0.073,0.055,0.056,-0.003),
                               Loop(0.014,0.051,0.048)],max(6,n/2),q.resin)
            if detail<2 {
                // Circular tooling marks at the hip and artificial knee.
                mesh.t=Basis(V3(-0.047,-0.005,-0.006),0,0,-pi/2)
                mesh.cylinder(.zero,0.022,0.011,q.seam,detail==0 ? 10:7,.matte)
                mesh.t = .identity
            }
        }
        shoe=part {
            Self.profile(mesh,[Loop(-0.103,0.0415,0.126,0.057),Loop(-0.086,0.0415,0.129,0.055),
                               Loop(-0.077,0.041,0.126,0.051)],max(n/2,6),q.sole)
            Self.profile(mesh,[Loop(-0.082,0.041,0.124,0.056),Loop(-0.054,0.038,0.117,0.053),
                               Loop(-0.015,0.030,0.056,0.012),Loop(0.010,0.029,0.033,-0.006)],max(n/2,6),q.leather)
            if detail<2 {
                mesh.beam(V3(-0.034,-0.032,0.054),V3(0.033,-0.029,0.062),0.013,q.sole,.matte,0.003)
                mesh.box(V3(0.021,-0.027,0.062),V3(0.019,0.006,0.015),q.buckle,.metal)
            }
        }
        disk=part {
            // Low spun steel platter and a bent, bright heel stay. The
            // stay is an actual solid piece at the point the leaf meets.
            let dish=max(n+3,10)
            Self.profile(mesh,[Loop(0.004,0.235,0.235),Loop(0.009,0.255,0.255),
                               Loop(0.030,0.259,0.259),Loop(0.042,0.244,0.244),
                               Loop(0.046,0.217,0.217)],dish,q.steel,.metal)
            let mark=Basis(v3(PipCar.ladyMark),pi-0.12)
            let strike=mark.localPoint(PipCar.contactPoint)
            let first=V3(-0.089,0.047,-0.046)
            let elbow=V3(-0.116,0.189,-0.036)
            let fastener=V3(-0.116,0.283,-0.024)
            Self.limb(mesh,first,elbow,0.014,0.012,q.oxidised,6,.metal)
            Self.limb(mesh,elbow,fastener,0.012,0.011,q.oxidised,6,.metal)
            Self.limb(mesh,fastener,strike,0.011,0.012,q.steel,6,.metal)
            if detail<2 {
                for i in 0..<5 {
                    let d=dir(Float(i)*tau/5)
                    mesh.cylinder(V3(d.x*0.209,0.047,d.y*0.209),0.0045,0.003,q.buckle,6,.metal)
                }
                mesh.box(V3(0,0.007,-0.180),V3(0.066,0.008,0.019),q.sole,.rubber)
            }
        }
    }

    static func profile(_ mesh:Mesh,_ loops:[Loop],_ sides:Int,_ color:V3,_ paint:Paint = .matte,
                        cap:Bool=true,span:ClosedRange<Float>=0...tau) {
        let samples=(0...sides).map{dir(mix(span.lowerBound,span.upperBound,Float($0)/Float(sides)))}
        for j in 0..<sides {
            let a=samples[j],b=samples[j+1]
            for i in 1..<loops.count {
                let low=loops[i-1],high=loops[i]
                mesh.panel(low.at(a),low.at(b),high.at(b),high.at(a),color,paint)
            }
            guard cap,let bottom=loops.first,let top=loops.last else {continue}
            mesh.tri(mesh.t.at(V3(0,bottom.y,bottom.offset)),mesh.t.at(bottom.at(b)),mesh.t.at(bottom.at(a)),color,paint)
            mesh.tri(mesh.t.at(V3(0,top.y,top.offset)),mesh.t.at(top.at(a)),mesh.t.at(top.at(b)),color,paint)
        }
    }
    static func limb(_ mesh:Mesh,_ a:V3,_ b:V3,_ ra:Float,_ rb:Float,_ tint:V3,_ n:Int,_ paint:Paint = .matte) {
        let axis=unit(b-a)
        let x=unit(cross(axis,abs(axis.z)>0.96 ? up:V3(0,0,1)))
        mesh.tube(a,b,x,cross(x,axis),ra,rb,tint,n,paint,true)
    }
    private static func features(_ mesh:Mesh,_ detail:Int) {
        let q=PipLadyWax.self
        let bridge=V3(0.001,0.642,0.068),tip=V3(0.002,0.597,0.092)
        let a=V3(-0.020,0.580,0.066),b=V3(0.018,0.581,0.066)
        mesh.tri(a,tip,bridge,q.resin)
        mesh.tri(tip,b,bridge,q.resin)
        mesh.tri(a,b,tip,q.seam)
        if detail==0 {
            mesh.tri(tip+V3(-0.012,-0.002,-0.008),tip+V3(0.009,-0.004,-0.004),
                     tip+V3(-0.004,0.011,-0.005),q.plaster)
        }
        mesh.quad(V3(-0.025,0.555,0.063),V3(0.025,0.555,0.063),
                  V3(0.018,0.563,0.067),V3(-0.018,0.564,0.067),q.lip)
        for s:Float in [-1,1] {
            let eye=V3(0.036*s,0.626,0.065)
            let inside=eye+V3(-0.021*s,-0.003,0.005)
            let outside=eye+V3(0.020*s,0.000,-0.014)
            mesh.quad(inside,eye+V3(0,-0.006,0.000),outside,eye+V3(0,0.007,0.001),q.plaster)
            mesh.t=Basis(eye+V3(0.003,0.001,0.002),s*0.43)
            mesh.tube(mesh.t.p,mesh.t.p+mesh.t.z*0.0017,mesh.t.x,mesh.t.y,0.0065,0.0065,q.glaucous,8,.matte,true)
            mesh.tube(mesh.t.p+mesh.t.z*0.0018,mesh.t.p+mesh.t.z*0.0024,mesh.t.x,mesh.t.y,0.0027,0.0027,q.bag,6,.matte,true)
            mesh.t = .identity
            if detail<2 {
                mesh.beam(inside+up*0.006,outside+up*0.007,0.0027,q.hair,.matte,0.002)
                mesh.beam(inside+up*0.021,outside+up*0.019,0.004,q.hairline,.matte,0.002)
            }
        }
    }
}

extension PipLady {
    static func carryFrame(heldAt hand:Basis)->Basis {
        // With the torso faced forwards, the carrying hand braces under
        // the far waist. The loose platter remains behind in the yard.
        hand.moved(.zero,0.52,0.04,-pi*0.46).moved(-carryGrip-up*hipHeight)
    }
}

extension Mesh {
    func pipLady(_ pose:PipLady.Pose,shell:Basis,panes:Mesh?,detail:Int=0) {
        let cast=PipLadyCast.forms[clamp(detail,0,2)]
        let chest=shell.applied(to:pose.chest)
        appendPip(cast.torso,chest)
        appendPip(cast.head,chest)
        appendPip(cast.arms,chest)
        appendPip(cast.bag,chest)
        if detail<2 {panes?.appendPip(cast.hood,chest)}
        for side:Float in [-1,1] {
            let foot=side<0 ? pose.left:pose.right
            let hip=pose.hips.at(V3(side*PipLady.legWidth,0,0))
            let upper:Basis,lower:Basis,shoe:Basis
            if pose.shaped {
                let solved=Reach(hip,foot.p,pose.kneeBias+pose.hips.x*side*0.22,
                                 PipLady.thighLength,PipLady.shinLength,foot.frame.z)
                upper=solved.upper;lower=solved.lower
                let sole=foot.frame
                shoe=Basis(p:solved.end,x:sole.x,y:sole.y,z:sole.z)
            } else {
                upper=pose.hips.moved(V3(side*PipLady.legWidth,0,0))
                lower=upper.moved(V3(0,-PipLady.thighLength,0))
                shoe=lower.moved(V3(0,-PipLady.shinLength,0))
            }
            appendPip(cast.thigh,shell.applied(to:upper))
            appendPip(cast.shin,shell.applied(to:lower))
            appendPip(cast.shoe,shell.applied(to:shoe))
        }
    }

    func pipLadyBase(_ frame:Basis,detail:Int=0) {
        appendPip(PipLadyCast.forms[clamp(detail,0,2)].disk,frame)
    }

    func pipLadySeat(_ shell:Basis,panes:Mesh?,tuck:Float=1,detail:Int=0) {
        pipLady(PipLady.seat(tuck:tuck),shell:shell,panes:panes,detail:detail)
    }

    private func appendPip(_ vertices:[Vertex],_ frame:Basis) {
        for var vertex in vertices {
            vertex.pos=frame.at(vertex.pos)
            let n=frame.rotate(V3(Float(vertex.normal.x),Float(vertex.normal.y),Float(vertex.normal.z)))
            vertex.normal=SIMD4(Int16(clamping:Int(n.x)),Int16(clamping:Int(n.y)),Int16(clamping:Int(n.z)),vertex.normal.w)
            v.append(vertex)
        }
    }
}
