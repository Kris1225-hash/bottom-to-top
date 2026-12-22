import Foundation
import simd

extension HarbourFrame {
    var basis:Basis {Basis(origin,yaw)}
}

extension TileBuilder {
    func harbourParadeKerb(_ road:Road,_ a:RoadSample,_ b:RoadSample,_ side:Float,
                            _ lift:Float,_ foot:V3,_ kerb:V3)->Bool {
        guard let cuts=HarbourKerbs.profile(road,a,b,side) else {return false}
        let edge=road.style.width*0.5*side
        let r0=right(a.f),r1=right(b.f)
        for (i,j) in zip(cuts,cuts.dropFirst()) {
            let p=lerp(a.p,b.p,i),q=lerp(a.p,b.p,j)
            let r=lerp(r0,r1,i),s=lerp(r0,r1,j)
            let k=HarbourKerbs.scale(road,mix(a.s,b.s,i),side)
            let l=HarbourKerbs.scale(road,mix(a.s,b.s,j),side)
            let A=w.asphalt(p+r*edge,lift),B=w.asphalt(q+s*edge,lift)
            let C=w.asphalt(q+s*(edge+side*2.62),lift),D=w.asphalt(p+r*(edge+side*2.62),lift)
            mesh.quad(A+up*(0.072*k),B+up*(0.072*l),C+up*(0.072*l),D+up*(0.072*k),foot,.paving,normal:up)
            let cap=w.asphalt(q+s*(edge+side*0.21),lift+0.102*l)
            let left=w.asphalt(p+r*(edge+side*0.21),lift+0.102*k)
            mesh.quad(A+up*(0.102*k),B+up*(0.102*l),cap,left,kerb,.stone,normal:up)
            mesh.quad(A-up*0.076,B-up*0.076,B+up*(0.102*l),A+up*(0.102*k),kerb,.stone)
        }
        return true
    }

    func harbourParadeScenery() {
        guard let plot=atlas.harbourStop else {return}
        if let slabs=plot.paving[tile] {
            for p in slabs {mesh.harbourPaving(p,lod)}
        }
        if tile==Tile(xz(plot.home.origin)) {mesh.harbourTerrace(plot,lod)}
        if tile==Tile(xz(plot.shelter.origin)) {mesh.harbourShelter(plot,lod)}
    }
}

extension Mesh {
    func harbourPaving(_ plan:HarbourStop.Paving,_ lod:Int) {
        let p=plan.slab
        let material:Paint,tint:V3,skirt:Float
        switch plan.finish {
        case .footway:material = .paving;tint=rgb(0x979084);skirt=0.27
        case .stone:material = .flagstone;tint=rgb(0x9d9483);skirt=0.35
        case .apron:material = .road;tint=rgb(0x77746a);skirt=0.14
        }
        quad(p.a,p.b,p.c,p.d,tint,material)
        if lod<2 {
            for (a,b) in [(p.a,p.b),(p.c,p.d),(p.b,p.c),(p.d,p.a)] {
                quad(b,a,a-up*skirt,b-up*skirt,tint*0.87,.stone)
            }
        }
        if lod==0 && plan.finish == .footway {
            let n=max(1,Int(round(p.left/0.65)))
            for i in 1..<n {
                let u=Float(i)/Float(n)
                let a=lerp(p.a,p.b,u)+up*0.004,b=lerp(p.d,p.c,u)+up*0.004
                let step=v3(p.f*0.019)
                quad(a,b,b+step,a+step,tint*0.73,.matte)
            }
        }
    }

    func harbourTerrace(_ plot:HarbourStop,_ lod:Int) {
        let saved=t
        defer {t=saved}
        let frame=plot.home.basis
        t=frame
        let W=HarbourStop.houseWidth*0.5,D=HarbourStop.frontZ,Y=HarbourStop.houseWallHeight
        let width=HarbourStop.houseWidth,walk=HarbourStop.sillY
        let slate=rgb(0x46565d),ash=rgb(0x6a6a62),granite=rgb(0x9f9583)
        let ivory=rgb(0xe0d4b7),white=rgb(0xe5dfcd),lead=rgb(0x4d5754)
        let ocean=rgb(0x2d6485),deep=rgb(0x234d66),oldWood=rgb(0x344e43)
        let arch=rgb(0xb6a78d)
        let bay=width/3
        func face(_ x:Float,_ y:Float,_ z:Float,_ width:Float,_ height:Float,_ color:V3,_ paint:Paint = .matte) {
            let l=x-width*0.5,r=x+width*0.5,b=y-height*0.5,h=y+height*0.5
            panel(V3(l,b,z),V3(r,b,z),V3(r,h,z),V3(l,h,z),color,paint)
        }
        box(V3(0,Y*0.5-0.38,0),V3(width,Y+0.76,D*2),granite,.graniteBlock,base:false)
        box(V3(0,0.09,0),V3(width+0.034,0.56,D*2+0.039),ash,.quayStone,base:false)

        // Two renditions of limewash sit either side of the original
        // stone-faced house. All three share the same party-wall roof.
        box(V3(-bay,Y*0.5+0.12,D+0.024),V3(bay-0.04,Y-0.45,0.05),rgb(0xc9bc9d),.limewash,base:false)
        box(V3(bay,Y*0.5+0.12,D+0.025),V3(bay-0.04,Y-0.45,0.052),rgb(0xd1cbbb),.harling,base:false)
        for x:Float in [-W+0.08,-bay*0.50,bay*0.50,W-0.08] {
            if lod==0 {
                for i in 0..<13 {
                    let q=Float(i)
                    face(x,0.47+q*0.387,D+0.072,i.isMultiple(of:2) ? 0.275:0.171,0.367,
                         arch*(i.isMultiple(of:3) ? 0.95:1.05),.graniteBlock)
                }
            }
        }

        let R:Float=1.91
        let edge=D+0.26
        let L=W+0.14
        func roof(_ x:Float,_ z:Float,_ lift:Float=0)->V3 {
            V3(x,Y+R*(1-abs(z)/edge)+lift,z)
        }
        for end:Float in [-1,1] {
            let a=roof(end*W,-D),b=roof(end*W,D),c=roof(end*W,0)
            if end>0 {tri(t.at(a),t.at(c),t.at(b),granite,.graniteBlock)}
            else {tri(t.at(a),t.at(b),t.at(c),granite,.graniteBlock)}
        }
        for side:Float in [-1,1] {
            let z=side*edge,a=roof(-L,z),b=roof(L,z),c=roof(L,0),d=roof(-L,0)
            if side>0 {panel(a,b,c,d,slate,.roof)}
            else {panel(b,a,d,c,slate*0.93,.roof)}
            beam(a-up*0.012,b-up*0.012,0.12,lead,.metal,0.094)
            if lod==0 {
                for k in 1..<13 {
                    let f=Float(k)/13,u=z*f
                    let tone=slate*(k%4==0 ? 1.14:0.83)
                    let n:Float=0.023
                    let a=roof(-L+0.04,u,0.006),b=roof(L-0.04,u,0.006)
                    let c=roof(L-0.04,u+n,0.006),d=roof(-L+0.04,u+n,0.006)
                    panel(a,b,c,d,tone,.roof)
                }
            }
        }
        beam(roof(-L,0),roof(L,0),0.115,rgb(0x657071),.roof)
        for x:Float in [-bay*0.50,bay*0.50] {
            let h=Y+R+0.29
            box(V3(x,h-0.34,-0.36),V3(0.86,0.88,0.80),arch,.graniteBlock,base:false)
            box(V3(x,h+0.08,-0.36),V3(0.94,0.14,0.91),ash,.quayStone,base:false)
            for d:Float in [-0.204,0.204] {
                cylinder(V3(x+d,h+0.32,-0.36),0.127,0.35,rgb(0x875946),
                         lod==0 ? 7:5,.stone,top:0.114)
            }
        }

        func sash(_ x:Float,_ y:Float,_ width:Float,_ height:Float,_ z:Float,_ warm:Bool) {
            if lod==0 {
                box(V3(x,y,z),V3(width+0.22,height+0.18,0.12),arch,.graniteBlock)
            } else {face(x,y,z+0.055,width+0.22,height+0.18,arch,.graniteBlock)}
            face(x,y,z+0.075,width,height,white)
            face(x,y,z+0.083,width-0.145,height-0.135,warm ? rgb(0x937353):rgb(0x45565b),.window)
            if lod<2 {
                box(V3(x,y-height*0.52,z+0.085),V3(width+0.34,0.095,0.26),ivory,.stone)
                face(x,y+0.011,z+0.094,width-0.066,0.067,white)
                face(x,y,z+0.098,0.048,height-0.087,white)
            }
            if warm && lod==0 {
                for s:Float in [-1,1] {
                    face(x+s*(width*0.5-0.19),y+0.183,z+0.097,
                         0.17,height*0.60,rgb(0xb49a79),.window)
                }
            }
        }

        for i in -1...1 {
            let centre=Float(i)*bay
            let door=centre+(i==1 ? 0.86:-0.81)
            let window=centre+(i==1 ? -0.74:0.70)
            let jamb=i==0 ? ivory:arch
            for x in [centre-0.86,centre+0.82] {
                sash(x,4.22,1.08,1.28,D+0.062,i==0 && x>centre)
            }
            if lod<2 {sash(window,1.68,1.24,1.49,D+0.073,i==0)}
            else {sash(window,1.63,1.15,1.42,D+0.065,false)}
            let base=i==0 ? walk:0.105
            if lod==0 {
                box(V3(door,base+1.069,D+0.075),V3(1.228,2.236,0.16),jamb,.graniteBlock)
            } else {face(door,base+1.069,D+0.144,1.228,2.236,jamb,.graniteBlock)}
            face(door,base+0.977,D+0.202,0.944,1.95,i==0 ? ocean:i<0 ? oldWood:rgb(0x72403e),.paint)
            face(door,base+2.034,D+0.204,0.863,0.185,lead,.window)
            if i != 0 {
                box(V3(door,0.06,D+0.283),V3(1.32,0.19,0.57),arch,.stone,base:false)
            }
            if lod==0 {
                let rim=i==0 ? deep:oldWood*0.70
                let enamel=i==0 ? ocean*1.14:i<0 ? oldWood*1.25:rgb(0x834d44)
                for u:Float in [-0.214,0.214] {for h:Float in [0.48,1.35] {
                    face(door+u,base+h,D+0.210,0.343,0.635,rim)
                    face(door+u,base+h,D+0.216,0.282,0.556,enamel)
                }}
                let brass=rgb(0xd4ab5f)
                box(V3(door+0.32,base+0.90,D+0.212),V3(0.077,0.182,0.025),brass*0.88,.metal)
                box(V3(door+0.30,base+0.94,D+0.232),V3(0.113,0.044,0.052),brass,.metal)
                box(V3(door,base+1.02,D+0.219),V3(0.262,0.079,0.029),brass,.metal)
                box(V3(door,base+1.033,D+0.237),V3(0.188,0.019,0.018),rgb(0x45412f),.metal)
            }
        }

        if lod<2 {
            let amber=rgb(0xf5c88a)
            let lamp=V3(-0.09,2.57,D+0.225)
            box(lamp-V3(0,0,0.088),V3(0.09,0.35,0.19),lead,.metal)
            cylinder(lamp,0.105,0.24,amber,6,.lamp,top:0.075)
            cylinder(lamp+up*0.145,0.128,0.068,lead,6,.metal,top:0.064)
            lamps.append(t.at(lamp+V3(0,-0.091,0.10)))
            box(V3(0.21,1.87,D+0.099),V3(0.194,0.134,0.031),oldWood,.sign)
            label("8",V3(0.21,1.871,D+0.119),V2(0.102,0.103),0xe8deb8,0)
        }

        let brassX=HarbourStop.brassX,brassY=HarbourStop.brassY,brassZ=HarbourStop.brassZ
        if lod==0 {
            let bell=V3(brassX,brassY,brassZ)
            let brass=rgb(0xe4bc6d)
            box(bell-V3(0,0,0.019),V3(0.126,0.177,0.027),rgb(0x8e7353),.metal)
            t=frame.moved(bell,0,-pi/2)
            cylinder(V3(0,0,0),0.041,0.022,brass,12,.metal)
            cylinder(V3(0,0.015,0),0.025,0.036,rgb(0xf4d29d),12,.metal,top:0.022)
            t=frame

            // The pale market wellies and the shorter, muddied pair are
            // kept to the sides of the stone step and the walking line.
            harbourBoots(frame,HarbourStop.doorX-0.565,walk,D+0.218,true)
            harbourBoots(frame,HarbourStop.doorX+0.57,walk,D+0.22,false)
            t=frame
            for i in -1...1 {
                let x=Float(i)*bay+0.62
                if i==0 {continue}
                box(V3(x,-0.012,D+0.49),V3(0.62,0.078,0.79),rgb(0x6e7960),.stone)
                box(V3(x,0.20,D+0.49),V3(0.57,0.37,0.71),rgb(0x9b674f),.stone)
                for z:Float in [-0.18,0.13] {
                    crown(V3(x,0.38,D+0.49+z),V3(0.23,0.25,0.19),rgb(0x586649),6)
                    crown(V3(x+0.105,0.53,D+0.49+z),V3(0.095,0.072,0.106),rgb(0xb36a7b),4)
                }
            }
        }
    }

    private func harbourBoots(_ frame:Basis,_ x:Float,_ floor:Float,_ z:Float,_ market:Bool) {
        let grey=market ? rgb(0xcac6ad):rgb(0x5b4034)
        let sole=rgb(0x414648)
        for s:Float in [-1,1] {
            t=frame.moved(V3(x+s*0.074,floor,z),s*0.15)
            let height:Float=market ? 0.298:0.185
            box(V3(0,0.026,0.049),V3(0.117,0.052,0.254),sole,.rubber)
            box(V3(0,0.073,0.108),V3(0.111,0.077,0.134),grey,.rubber)
            cylinder(V3(0,height*0.5,0.004),0.060,height,grey,8,.rubber,top:0.057)
            cylinder(V3(0,height+0.002,0.004),0.051,0.006,grey*0.45,8,.rubber)
        }
        t=frame
    }

    func harbourShelter(_ plot:HarbourStop,_ lod:Int) {
        let saved=t
        defer {t=saved}
        t=plot.shelter.basis
        let iron=rgb(0x526e64),bone=rgb(0xd9d0b4),moss=rgb(0x575e52),ink=0x214347
        let back=rgb(0xa0a28d),wood=rgb(0x8e7558)
        for x:Float in [-1.95,1.95] {for z:Float in [-0.82,0.68] {
            box(V3(x,1.122,z),V3(0.096,2.244,0.096),iron,.metal,base:false)
            box(V3(x,0.056,z),V3(0.135,0.112,0.135),moss,.metal,base:false)
        }}
        box(V3(0,0.53,-0.812),V3(3.84,1.04,0.115),back,.paint)
        box(V3(0,1.63,-0.833),V3(3.78,1.05,0.065),rgb(0x838f83),.window)
        for x:Float in [-1.31,0,1.31] {
            box(V3(x,1.55,-0.775),V3(0.059,1.3,0.064),iron,.metal)
        }
        box(V3(1.88,0.51,0.075),V3(0.11,1.02,1.11),back,.paint)
        box(V3(1.88,1.62,0.075),V3(0.067,1.13,1.11),rgb(0x99a9a1),.window)
        box(V3(1.815,1.013,0.074),V3(0.071,0.063,1.10),iron,.metal)

        // A shallow curved tin roof and an enamel destination panel.
        let profile:[V2]=[V2(-1.00,2.234),V2(-0.54,2.361),V2(0.0,2.414),V2(0.49,2.374),V2(0.92,2.266)]
        for i in 1..<profile.count {
            let a=profile[i-1],b=profile[i]
            panel(V3(-2.15,a.y,a.x),V3(-2.15,b.y,b.x),V3(2.15,b.y,b.x),V3(2.15,a.y,a.x),iron,.metal)
            panel(V3(-2.15,a.y-0.038,a.x),V3(2.15,a.y-0.038,a.x),
                  V3(2.15,b.y-0.038,b.x),V3(-2.15,b.y-0.038,b.x),iron*0.74,.metal)
            if lod==0 {
                for j in -12...12 {
                    let x=Float(j)*0.16
                    panel(V3(x-0.010,a.y+0.007,a.x),V3(x-0.010,b.y+0.007,b.x),
                          V3(x+0.010,b.y+0.007,b.x),V3(x+0.010,a.y+0.007,a.x),iron*1.17,.metal)
                }
            }
        }
        box(V3(0,2.194,0.899),V3(4.27,0.22,0.083),iron,.metal)
        box(V3(0,2.194,0.946),V3(3.81,0.166,0.023),bone,.sign)
        if lod<2 {
            label("HARBOUR PARADE  •  COACH STOP",V3(0,2.196,0.963),V2(3.56,0.115),ink,0)
            let stop=V3(-2.41,0,-0.39)
            box(stop+up*1.42,V3(0.081,2.84,0.081),iron,.metal,base:false)
            box(stop+V3(0,2.64,0.041),V3(0.61,0.508,0.075),bone,.sign)
            box(stop+V3(0,2.52,0.085),V3(0.577,0.176,0.017),rgb(ink),.sign)
            label("TRURO",stop+V3(0,2.78,0.086),V2(0.49,0.133),ink,0)
            label("COACH",stop+V3(0,2.523,0.099),V2(0.47,0.122),0xf3e6c7,0)

            let bulb=V3(0.84,2.208,0.31)
            box(bulb,V3(0.73,0.058,0.094),moss,.metal)
            box(bulb-up*0.037,V3(0.65,0.027,0.062),rgb(0xf3d4a0),.lamp)
            lamps.append(t.at(bulb-up*0.196))

            box(V3(1.08,1.38,-0.746),V3(0.713,1.04,0.10),iron,.metal)
            box(V3(1.08,1.38,-0.686),V3(0.65,0.975,0.028),bone,.sign)
            label("DEPARTURES",V3(1.08,1.72,-0.665),V2(0.56,0.108),ink,0)
            if lod==0 {
                for i in 0..<8 {
                    let y=1.60-Float(i)*0.078
                    box(V3(1.10,y,-0.667),V3(i%3==0 ? 0.57:0.45,0.013,0.014),rgb(ink)*1.57,.sign)
                }
            }
        }

        if lod==0 {
            for x:Float in [-1.16,1.16] {for z:Float in [-0.54,-0.30] {
                box(V3(x,0.209,z),V3(0.051,0.418,0.052),iron,.metal)
            }}
            for z:Float in [-0.56,-0.45,-0.34,-0.23] {
                box(V3(0,0.447,z),V3(2.69,0.065,0.093),wood)
            }
            for y:Float in [0.67,0.798] {
                box(V3(0,y,-0.618),V3(2.69,0.091,0.048),wood)
            }
            cylinder(V3(-2.27,0.372,0.22),0.155,0.744,moss,9,.metal)
            cylinder(V3(-2.27,0.759,0.22),0.155,0.087,iron,9,.metal,top:0.119)
            box(V3(-2.27,0.755,0.349),V3(0.177,0.065,0.027),rgb(0x292f2d),.matte)
        } else if lod==1 {
            box(V3(0,0.25,-0.42),V3(2.69,0.49,0.39),wood,.matte,base:false)
        }
    }
}
