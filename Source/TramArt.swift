import Foundation
import simd

extension TileBuilder {
    func tramDepot() {
        if tile==Tile(TramWorks.axle) {
            mesh.t=Basis(TramWorks.xyz(0,0,0))
            mesh.tramYard()
        }
        for piece in TramWorks.masonry where Tile(piece.box.p)==tile {
            mesh.t=Basis(v3(piece.box.p,TramWorks.deck),piece.angle)
            mesh.tramMasonry(piece)
        }
        mesh.t = .identity
    }
}

enum FoundryPaint {
    static let green=rgb(0x12514e),iron=rgb(0x343739),oxide=rgb(0x9a432c)
    static let dirty=rgb(0x907e67),slate=rgb(0x4b5257),rail=rgb(0x847f75)
    static let brick=rgb(0xb36346),black=rgb(0x252b30),enamel=rgb(0xdde0d3)
    static let warning=rgb(0xffba37),veil=rgb(0x346876),pine=rgb(0x26666a)
}

extension Mesh {
    func tramMasonry(_ b:TramWorks.Piece) {
        typealias C=FoundryPaint
        let w=b.box.half.x*2,d=b.box.half.y*2,h=b.height,root=t
        switch b.kind {
        case .buffer:
            yardPost(.zero)
        case .tower:
            box(V3(0,1.39,0),V3(w,3.22,d),C.brick,.redBrick,base:false)
            cylinder(V3(0,10,0),2.24,14.12,C.oxide,lod==0 ? 16:8,.redBrick,top:1.43)
            for y:Float in [3.48,7.44,11.41,15.19,16.85] {
                let r=mix(2.35,1.53,(y-3.0)/14)
                cylinder(V3(0,y,0),r,0.21,C.iron,lod==0 ? 16:8,.metal)
            }
            cylinder(V3(0,17.42,0),1.68,0.8,C.dirty,12,.gritstone,top:1.81)
            cylinder(V3(0,17.848,0),1.55,0.044,C.black,12)
        case .coping:
            box(V3(0,h*0.28,0),V3(w,h*0.64,d),C.dirty,.quayStone,base:false)
            box(V3(0,h-0.078,0),V3(w,0.156,d*0.447),C.warning,.paint)
            let count=max(1,Int(w/2.48))
            if lod<2 {
                for i in 0...count {
                    let x=mix(-w/2+0.09,w/2-0.09,Float(i)/Float(count))
                    box(V3(x,0.842,0),V3(0.123,0.65,0.135),C.black,.metal)
                }
                for end:Float in [-1,1] {
                    box(V3((w/2-0.255)*end,0.68,0),V3(0.502,0.13,d+0.043),C.warning,.paint)
                }
            }
        case .brick,.post,.rail:
            let railway=b.kind == .rail
            let c=b.kind == .post ? C.dirty:railway ? C.brick*0.763:C.brick
            box(V3(0,h/2-0.26,0),V3(w,h+0.51,d),c,b.kind == .post ? .gritstone:.redBrick,base:false)
            box(V3(0,h+0.063,0),V3(w+0.012,0.165,d+0.184),C.dirty,.gritstone)
            if w>5 {
                box(V3(0,0.22,0),V3(w,0.47,d+0.092),C.iron,.quayStone)
                let n=Int(w/5.48)
                for i in 0..<n {
                    let x=(Float(i)+0.5-Float(n)*0.5)*w/Float(n)
                    box(V3(x,h*0.5,0),V3(0.43,h+0.03,d+0.237),c*0.88,.redBrick)
                }
                if railway {
                    box(V3(0,h-0.916,0),V3(w+0.039,0.392,d+0.42),C.iron,.metal)
                    box(V3(0,h-0.88,0),V3(w+0.093,0.269,d+0.49),C.oxide,.metal)
                }
            }
        case .office,.works,.shed:
            let low=b.kind == .office,tall=b.kind == .works
            let colour=low ? C.brick*1.13:tall ? C.brick:C.oxide*0.94
            box(V3(0,h/2-0.33,0),V3(w,h+0.56,d),colour,.redBrick,base:false)
            box(V3(0,0.449,0),V3(w+0.098,1.04,d+0.108),C.iron,.quayStone,base:false)
            let bays=max(1,Int(w/6.67)),step=w/Float(bays)
            box(V3(0,h-0.17,0),V3(w+0.30,0.477,d+0.32),C.slate,.metal)
            let top:Float=low ? 1.18:2.53
            // Vary the glass pitch between the booking office and the sheds.
            for i in 0..<bays {
                let centre=(Float(i)+0.5-Float(bays)*0.5)*step
                let apex=centre+(low ? 0:step*0.284)
                for sign:Float in [-1,1] {
                    let x=centre+sign*(step*0.5+0.018)
                    let c=sign<0 || low ? C.slate:C.veil
                    let a=V3(x,h,-d*0.5-0.065),f=V3(0,0,d+0.13),b=V3(apex,h+top,a.z)
                    if sign<0 {panel(a,a+f,b+f,b,c,.roof)}
                    else {panel(b,b+f,a+f,a,c,low ? .roof:.window)}
                    if lod<2 && sign<0 {beam(b,b+f,0.171,C.iron,.metal)}
                }
                for s:Float in [-1,1] {
                    let a=V3(centre-s*step*0.5,h,s*d*0.5)
                    let b=V3(centre+s*step*0.5,h,s*d*0.5)
                    let c=V3(apex,h+top,s*d*0.5)
                    tri(t.at(a),t.at(b),t.at(c),colour,.redBrick)
                    if lod<2 {beam(a,c,0.157,C.iron,.metal);beam(b,c,0.157,C.iron,.metal)}
                }
            }
            if lod>1 {return}
            for face in 0..<4 {
                let length=face%2==0 ? w:d
                let depth=face%2==0 ? d:w
                let m=max(2,Int(length/4.45))
                let pitch=length/Float(m)
                t=root.moved(.zero,Float(face)*pi/2)
                let z=depth*0.5+0.041
                for j in 0..<m {
                    let x=(Float(j)+0.5-Float(m)*0.5)*pitch
                    box(V3(x+pitch/2-0.147,h*0.51,z),V3(0.293,h-0.135,0.16),colour*0.793,.redBrick)
                    let garage=face==0 && j==(low ? 0:m/2)
                    if garage {
                        let fw=low ? 1.28:pitch*0.80,fh:Float=low ? 2.66:4.37
                        box(V3(x,fh*0.5,z+0.048),V3(fw+0.262,fh+0.128,0.12),C.black,.metal)
                        for s:Float in [-1,1] {
                            box(V3(x+fw*0.25*s,fh*0.5,z+0.115),V3(fw*0.49,fh,0.078),C.green,.paint)
                            beam(V3(x,0.26,z+0.17),V3(x+s*fw*0.448,fh-0.14,z+0.17),0.113,C.pine,.paint)
                        }
                    }
                    let glassWidth=pitch*0.758,hh:Float=low ? 1.44:1.80
                    if !low || !garage {
                        let y=h-hh*0.5-(low ? 1.58:1.07)
                        box(V3(x,y,z),V3(glassWidth+0.16,hh+0.19,0.094),C.iron,.metal)
                        box(V3(x,y,z+0.071),V3(glassWidth,hh,0.059),C.veil,.window)
                        box(V3(x,y,z+0.118),V3(glassWidth+0.07,0.065,0.07),C.iron,.metal)
                        for side:Float in [-1,0,1] {
                            box(V3(x+side*glassWidth/4,y,z+0.116),V3(0.057,hh,0.081),C.iron,.metal)
                        }
                    }
                }
                if face==0 {
                    let name=low ? "BOOKING OFFICE":tall ? "FOUNDRY   /   14":"PAINT SHOP"
                    let y=h-0.506
                    box(V3(0,y,z+0.108),V3(min(w-0.3,6.91),0.706,0.198),C.green,.paint)
                    label(name,V3(0,y,z+0.216),V2(low ? 5.86:6.23,0.483))
                }
            }
        case .steps:
            box(V3(0,h/2,0),V3(w,h,d),C.green,.metal)
            box(V3(0,h-0.038,0),V3(w+0.048,0.096,d+0.115),C.oxide,.metal)
            if lod==0 {
                box(V3(0,1.03,d/2+0.021),V3(1.49,0.827,0.066),C.enamel,.paint)
                label("AGNES     DOD",V3(0,1.277,d/2+0.061),V2(1.287,0.149),0x392627)
                label("PRIYA     MORAG",V3(0,1.032,d/2+0.061),V2(1.287,0.149),0x392627)
                label("IMRAN     HAMISH",V3(0,0.797,d/2+0.061),V2(1.287,0.149),0x392627)
                for y:Float in [0.797,1.032,1.277] {
                    beam(V3(-0.631,y+0.033,d/2+0.075),V3(0.651,y-0.031,d/2+0.075),0.015,C.oxide,.paint)
                }
            }
        }
        t=root
    }

    func yardPost(_ p:V3) {
        typealias C=FoundryPaint
        cylinder(p+up*0.524,0.105,1.08,C.black,9,.metal)
        cylinder(p+up*0.859,0.109,0.119,C.warning,9,.paint)
        cylinder(p+up*1.074,0.115,0.067,C.rail,9,.metal,top:0.068)
    }
}

extension Mesh {
    /// Dual gauge tram tracks. The diagonal yellow wedges mark the
    /// cut-outs where the sliding van and the turntable can travel.
    func tramYard() {
        typealias C=FoundryPaint
        let root=t
        box(V3(0,-0.26,0),V3(92.18,0.52,64.14),rgb(0x786f61),.millFloor,base:false)
        if lod>1 {return}
        for k in 0..<3 {
            let n=Float(k)
            box(V3(-22+n*23.63,0.003,0),V3(0.163,0.006,62.01),C.black,.metal)
            box(V3(0,0.004,22.5-n*23.31),V3(89.45,0.006,0.143),C.black,.metal)
        }
        for s:Float in [-1,1] {
            for deck in [false,true] {
                t=root.moved(.zero,deck ? pi/2:pi)
                let length:Float=deck ? 41.62:27.62
                let z=4.67+length/2
                box(V3(s*0.881,0.009,z),V3(0.212,0.019,length),C.iron,.metal)
                box(V3(s*0.842,0.019,z),V3(0.074,0.006,length-0.012),C.rail,.metal)
                let boundary:Float=deck ? 1.84:2.725
                for i in 0..<Int(length/3.1) {
                    box(V3(s*boundary,0.012,5.81+Float(i)*3.1),V3(0.12,0.018,1.322),C.warning,.mark)
                }
            }
            t=root
            box(V3(5,0.029,-8.52+s*0.817),V3(16.18,0.058,0.164),C.iron,.metal)
            box(V3(5,0.063,-8.52+s*0.817),V3(16.18,0.019,0.082),C.rail,.metal)
        }
        cylinder(V3(0,0.024,0),TramWorks.disc+0.342,0.057,C.iron,40,.metal)
        for i in 0..<40 {
            let a=Float(i)*tau/40
            t=root.moved(.zero,a)
            box(V3(0,0.059,4.789),V3(0.696,0.011,0.194),i%2==0 ? C.warning:C.black,.paint)
        }
        // Door signs, arch, maker plate, goosenecks and crossing lamps.
        t=root
        box(V3(21,5.54,31.722),V3(3.22,2.22,1.36),C.brick,.redBrick)
        for side:Float in [-1,1] {
            for i in 0..<6 {
                let a=Float(i)*pi/12+pi/24
                t=root.moved(V3(21+1.73*cos(a)*side,3.025+1.73*sin(a),31.727),0,0,(a-pi/2)*side)
                box(.zero,V3(0.444,0.58,1.775),C.dirty,.gritstone)
            }
        }
        t=root
        for (x,z,name,turn,w,y) in [(TramWorks.bellX,Float(-31.73),"ENQUIRIES",pi,Float(3.42),Float(3.26)),
             (0,-31.73,"TRAM WORKS",pi,6.69,4.32),(21,31.73,"RETURN   /   2",0,4.58,5.622),
             (45.72,0,"SLIP ROAD",pi/2,4.988,4.21)] {
            t=root.moved(V3(x,0,z),turn)
            box(V3(0,y,0),V3(w,0.772,0.643),C.iron,.metal)
            for s:Float in [-1,1] {
                let face:Float=z>0 ? 0.919:0.37
                box(V3(0,y,face*s),V3(w-0.17,0.633,0.098),C.green,.paint)
                label(name,V3(0,y,(face+0.062)*s),V2(w-0.511,0.444),0xffe09c,back:s<0)
            }
            beam(V3(0,y+0.421,0),V3(0,y+0.753,0),0.121,C.rail,.metal)
            beam(V3(0,y+0.753,0),V3(0,y+0.628,1.07),0.096,C.rail,.metal)
            let lamp=V3(0,y+0.443,1.07)
            cylinder(lamp,0.322,0.334,C.green,10,.paint,top:0.093)
            cylinder(lamp-up*0.183,0.294,0.044,rgb(0xffedae),10,.lamp)
            lamps.append(t.at(lamp-up*0.22))
        }
        t=root.moved(V3(TramWorks.bellX+1.76,0,-31.73),pi)
        box(V3(0,1.382,0.548),V3(0.376,0.589,0.264),C.black,.metal)
        box(V3(0,1.382,0.695),V3(0.32,0.536,0.037),C.rail,.metal)
        for i in 0...4 {box(V3(0,1.552-0.038*Float(i),0.72),V3(0.243,0.019,0.023),C.black,.paint)}
        box(V3(0,1.239,0.733),V3(0.085,0.063,0.063),C.warning,.lit)
        label("PRESS",V3(0,1.893,0.435),V2(0.421,0.131))
        t=root
        // The catenary is pulled taut at the brick boundary. Lamp
        // drops follow the sag in the centre of the span.
        for z:Float in [-29.1,-6.388,7.116,28.4] {
            for x:Float in [-45.74,45.74] {
                let pin=V3(x,7.91,z)
                beam(V3(x,2.877,z),pin,0.148,C.iron,.metal)
                beam(pin,V3(0,6.84,z),0.043,C.iron,.metal)
            }
            let end=V3(0,6.011,z)
            beam(V3(0,6.85,z),end,0.064,C.rail,.metal)
            cylinder(end,0.396,0.21,C.green,9,.metal,top:0.19)
            cylinder(end-up*0.119,0.31,0.058,rgb(0xffedc4),9,.lamp)
            lamps.append(t.at(end-up*0.21))
        }
        t=root
    }

    func tramMachine(_ spin:Float,_ rail:Float,_ front:Float,_ back:Float,_ raised:Float,_ close:Bool) {
        typealias C=FoundryPaint
        let root=Basis(TramWorks.xyz(0,0,0))
        t=root.moved(.zero,spin)
        cylinder(V3(0,0.046,0),TramWorks.disc,0.064,C.slate,close ? 40:20,.metal)
        box(V3(0,0.085,0),V3(3.34,0.021,8.36),C.dirty,.millFloor)
        for s:Float in [-1,1] {
            box(V3(0.856*s,0.092,0),V3(0.14,0.028,8.87),C.rail,.metal)
            box(V3(1.51*s,0.102,0),V3(0.082,0.016,8.01),C.warning,.paint)
            if close {
                for z in -3...3 {
                    box(V3(2.11*s,0.084,Float(z)),V3(1.111,0.028,0.114),C.iron,.metal)
                }
            }
        }
        for i in -1...1 {
            let z=3.338-Float(i)*0.327
            beam(V3(-0.59,0.109,z-0.326),V3(0,0.109,z),0.11,C.warning,.mark,0.016)
            beam(V3(0.59,0.109,z-0.326),V3(0,0.109,z),0.11,C.warning,.mark,0.016)
        }
        t=root.moved(V3(rail,0,-8.52))
        box(V3(0,0.093,0),V3(5.87,0.071,2.497),C.iron,.metal)
        for s:Float in [-1,1] {
            box(V3(0,0.157,s*1.196),V3(5.85,0.179,0.114),C.warning,.paint)
            for x:Float in [-2.55,-1.24,0,1.24,2.55] {
                box(V3(x,0.157,s*1.253),V3(0.311,0.177,0.019),C.black,.paint)
            }
        }
        // A shutter winds into the lintel. The wicket bars withdraw into the masonry.
        func gate(_ centre:OBB,_ width:Float,_ yaw:Float,_ h:Float,_ lift:Float) {
            let height=max(0.037,h*(1-lift))
            t=Basis(v3(centre.p,TramWorks.deck+h-height),yaw)
            box(V3(0,height/2,0),V3(width,height,0.163),C.green,.metal)
            if height<0.493 {return}
            for s:Float in [-1,1] {
                box(V3(0,0.297,s*0.079),V3(width,0.233,0.053),C.black,.metal)
                if close {
                    for i in 0...9 {
                        box(V3(0,0.501+(height-0.58)*Float(i)/9,s*0.087),V3(width-0.015,0.037,0.041),C.pine,.metal)
                    }
                    for i in -3...3 {
                        box(V3(Float(i)*width/7,0.303,0.113*s),V3(width/14,0.232,0.023),C.warning,.paint)
                    }
                }
            }
        }
        func shutter(_ centre:OBB,_ width:Float,_ yaw:Float) {
            if raised<1 {gate(centre,width,yaw,3.79,raised);t=root}
        }
        shutter(TramWorks.side,4.33,pi/2)
        shutter(TramWorks.roll,5.863,pi)
        for a in [false,true] {
            let b=a ? TramWorks.north:TramWorks.south
            let shift=(a ? back:front)*(a ? 3.07:-3.07)
            t=Basis(v3(b.p+V2(shift,0),TramWorks.deck),a ? 0:pi)
            for s:Float in [-1,1] {
                box(V3(0,1.14*s+1.39,0),V3(3,0.154,0.117),C.iron,.metal)
            }
            for i in -7...7 {
                box(V3(Float(i)*0.201,1.383,0),V3(0.064,2.534,0.063),C.green,.metal)
            }
            box(V3(1.126,1.22,0.096),V3(0.621,0.157,0.112),C.iron,.metal)
            box(V3(1.154,1.222,0.164),V3(0.348,0.063,0.031),C.warning,.paint)
        }
        t = .identity
    }
}
