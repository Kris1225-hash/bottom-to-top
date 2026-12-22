import Foundation
import simd

extension TileBuilder {
    func shillingPlots() {
        if let yard=atlas.shillingYard,tile==yard.owner {
            for panel in yard.paving {mesh.keastPaving(panel,atlas)}
            for join in yard.apron {
                mesh.laidPaving(join,atlas,.paving,rgb(0x817e71),lift:0.061)
            }
            mesh.bankYard(yard,atlas)
        }
        if let lane=atlas.keastLane,tile==lane.owner {
            for panel in lane.paving {mesh.keastPaving(panel,atlas)}
            mesh.keastHouse(lane,atlas)
        }
    }
}

private extension Mesh {
    static let granite = rgb(0x89847a)
    static let slate = rgb(0x454e53)
    static let gateBlue = rgb(0x456e7b)

    // Clip each paving triangle into the terrain triangles it crosses.
    // Its height is affine within a piece, as is the terrain below it.
    // Lifting the piece's corners above both planes keeps its whole face
    // proud, including across a mixed-resolution 128 m tile seam.
    func laidPaving(_ polygon: [V3], _ c: Catalog, _ paint: Paint, _ tint: V3, lift: Float) {
        let bounds=polygon.reduce((lo:V3(repeating:.infinity),hi:V3(repeating:-.infinity))) {
            (simd_min($0.lo,$1),simd_max($0.hi,$1))
        }
        func clipped(_ input:[V3], _ a:V2, _ b:V2) -> [V3] {
            guard var last=input.last else {return []}
            var out=[V3](), before=cross2(b-a,xz(last)-a)
            for p in input {
                let after=cross2(b-a,xz(p)-a)
                if (before<0) != (after<0) {
                    out.append(lerp(last,p,before/(before-after)))
                }
                if after>=0 {out.append(p)}
                last=p;before=after
            }
            return out
        }
        let low=Tile(xz(bounds.lo)), high=Tile(xz(bounds.hi))
        for z in low.z...high.z {for x in low.x...high.x {
            let tile=Tile(x,z)
            let pitch=Float(4 << c.terrainLOD(tile,lod))
            let a=floor(simd_max(xz(bounds.lo),tile.lo)/pitch)*pitch
            let b=simd_min(xz(bounds.hi),tile.lo+Tile.side-0.001)
            guard a.x<=b.x && a.y<=b.y else {continue}
            let cols=Int((b.x-a.x)/pitch)+1, rows=Int((b.y-a.y)/pitch)+1
            for j in 0..<rows {for i in 0..<cols {
                let p=a+V2(Float(i),Float(j))*pitch
                let q=p+V2(pitch,0),r=p+pitch,s=p+V2(0,pitch)
                for piece in [[p,q,r],[p,r,s]] {
                    for k in 1..<(polygon.count-1) {
                        var face=[polygon[0],polygon[k],polygon[k+1]]
                        for e in 0..<3 {face=clipped(face,piece[e],piece[(e+1)%3])}
                        guard face.count>2 else {continue}
                        let points=face.map { point -> V3 in
                            let q=xz(point)
                            var floorY=c.groundMesh(q,pitch)
                            let seam=floor(q/Tile.side+0.5)*Tile.side
                            // Both streamed heightfields reach the shared
                            // edge. Their coarse linear interpolants can
                            // differ there, even at the same XY position.
                            if abs(q.x-seam.x)<0.004 || abs(q.y-seam.y)<0.004 {
                                for x:Float in [-0.008,0.008] {for z:Float in [-0.008,0.008] {
                                    let adjacent=Tile(q+V2(x,z))
                                    if adjacent==tile {continue}
                                    let other=Float(4 << c.terrainLOD(adjacent,lod))
                                    floorY=max(floorY,c.groundMesh(q,other))
                                }}
                            }
                            return v3(q,max(point.y,floorY+lift))
                        }
                        for j in 1..<(points.count-1) {
                            let a=points[0],b=points[j],c=points[j+1]
                            let n=cross(b-a,c-a)
                            if length_squared(n)>0.0000001 {
                                tri(a,b,c,tint,paint,normal:unit(n.y<0 ? -n:n))
                            }
                        }
                    }
                }
            }}
        }}
    }

    func keastPaving(_ panel: KeastSurface, _ c: Catalog) {
        let s=panel.slab
        let tint:Int
        let material:Paint
        switch panel.finish {
        case .yard:(tint,material)=(0x807d71,.paving)
        case .bay:(tint,material)=(0x968b7b,.gravel)
        case .path:(tint,material)=(0xa69b86,.paving)
        case .step:(tint,material)=(0xa5a197,.stone)
        }
        if panel.finish == .step {
            // Steps use their authored level planes for both feet and mesh.
            laidPaving([s.a,s.b,s.c,s.d],c,material,rgb(tint),lift:0.017)
            let below=up*0.36
            quad(s.d,s.d-below,s.a-below,s.a,rgb(0x807a70),.stone)
            quad(s.a,s.a-below,s.b-below,s.b,rgb(0x827c72),.stone)
            quad(s.c,s.c-below,s.d-below,s.d,rgb(0x827c72),.stone)
        } else {
            laidPaving([s.a,s.b,s.c,s.d],c,material,rgb(tint),lift:s.terrainLift)
        }
    }

    func bankYard(_ yard: ShillingYard, _ c: Catalog) {
        let before=t
        defer {t=before}
        for (i,obstacle) in yard.obstacles.enumerated() {keastObject(obstacle,seed:842+i)}
        let roofBack = yard.frame.point(V2(12.12,-7.15))
        let roofFront = yard.frame.point(V2(12.12,-5.02))
        let y=max(c.groundMesh(roofBack),c.groundMesh(roofFront))
        let eave=max(y+2.73,(yard.obstacles.filter{$0.kind == .shedPost}.map{$0.base+$0.height}).max() ?? y+2.71)
        let root=Basis(v3(roofBack,eave+0.26),yard.frame.yaw)
        t=root
        let roof=rgb(0x686d68)
        // Open-sided loading lean-to. The forward folded lip hides the drain chain.
        panel(V3(-3.0,-0.26,2.23),V3(3.0,-0.26,2.23),
              V3(3.0,0.32,-0.08),V3(-3.0,0.32,-0.08),roof,.roof)
        panel(V3(-3.0,0.264,-0.08),V3(3.0,0.264,-0.08),
              V3(3.0,-0.316,2.23),V3(-3.0,-0.316,2.23),roof*0.72,.roof)
        box(V3(0,-0.32,2.23),V3(6.13,0.21,0.13),rgb(0x5a5e54),.metal)
        box(V3(0,-0.39,2.11),V3(5.77,0.19,0.17),rgb(0x777066),.trim)
        if lod<2 {
            for x:Float in [-2.63,-1.31,0,1.31,2.63] {
                beam(V3(x,0.269,0),V3(x,-0.244,2.15),0.068,roof*0.87,.metal,0.048)
            }
            beam(V3(2.96,-0.36,2.27),V3(2.96,-2.61,2.25),0.036,rgb(0x655f51),.metal)
            box(V3(0.24,-0.66,2.19),V3(2.64,0.39,0.064),rgb(0x545f59),.paint)
            label("CASH DELIVERY",V3(0.24,-0.66,2.226),V2(2.53,0.29),0xd2ccaf,0x545f59)
            if let post=yard.obstacles.first {
                t=Basis(v3(post.shape.p,post.base+0.72),yard.frame.yaw+pi*0.5)
                box(V3(0,0,0.218),V3(0.40,0.27,0.035),rgb(0x847452),.paint)
                label("YARD",V3(0,0,0.24),V2(0.37,0.18),0xe7dec4,0x847452)
            }
        }
        if lod<2 {
            // Soft, faded open-day bunting under the old loading canopy.
            t=root
            var tail=V3(-2.49,-0.22,2.03)
            let dye=[0x9a6a51,0xa89975,0x6d8378,0x9d8562,0x71828b]
            for j in 1...10 {
                let u=Float(j)/10
                let p=V3(mix(-2.49,2.58,u),-0.222-0.24*sin(u*pi),2.045)
                beam(tail,p,0.013,rgb(0x6b6051),.trim)
                let a=lerp(tail,p,0.16), b=lerp(tail,p,0.71)
                let tip=(a+b)*0.5-V3(0,0.223,-0.028*Float(j%2))
                let color=rgb(dye[j%dye.count])
                tri(t.at(a),t.at(tip),t.at(b),color,.matte)
                tri(t.at(b),t.at(tip),t.at(a),color*0.86,.matte)
                tail=p
            }
            bankTreeRing(c)
        }
        guard lod==0 else {return}
        // Scuffed wheel tracks and repointed slabs at the dry end of the apron.
        var rng=RNG(28_116)
        for i in 0..<30 {
            let local=V2(rng.range(5.2,15.4),rng.range(-6.55,16.0))
            let p=yard.frame.point(local)
            let mark=Basis(v3(p),yard.frame.yaw+rng.range(-0.2,0.2))
            let r=V2(rng.range(0.09,0.42),rng.range(0.15,0.86))
            func drape(_ x: Float,_ z: Float) -> V3 {
                let q=xz(mark.at(V3(x,0,z)))
                return v3(q,c.contactY(q)+0.011)
            }
            quad(drape(-r.x,-r.y),drape(-r.x,r.y*0.6),
                 drape(r.x*0.8,r.y),drape(r.x,-r.y*0.61),
                 rgb(i%5==0 ? 0x8e8a79:0x757469),.paving)
        }
    }

    func bankTreeRing(_ c: Catalog) {
        let p=V2(373.541,1558.842)
        guard c.tiles[Tile(p)]?.contains(where: { distance($0.p,p)<0.05 &&
                                                ($0.kind == .oak || $0.kind == .tree) }) == true else {return}
        let sides=lod==0 ? 18:10
        func point(_ direction:V2,_ radius:Float,_ lift:Float) -> V3 {
            let q=p+direction*radius
            return v3(q,c.contactY(q)+lift)
        }
        for i in 0..<sides {
            let a=dir(tau*Float(i)/Float(sides)), b=dir(tau*Float(i+1)/Float(sides))
            let inner=point(a,0.64,0.021),next=point(b,0.64,0.021)
            laidPaving([point(.zero,0,0.025),inner,next],c,.gravel,rgb(0x655c4b),lift:0.096)
            laidPaving([inner,next,point(b,0.86,0.023),point(a,0.86,0.023)],c,.stone,
                       Self.granite*(0.93+Float(i%4)*0.034),lift:0.099)
        }
    }

    func keastHouse(_ lane: KeastLane, _ c: Catalog) {
        let before=t
        defer {t=before}
        for (i,obstacle) in lane.obstacles.enumerated() where obstacle.kind != .cottage {
            keastObject(obstacle,seed:194+i)
        }
        let root=Basis(v3(lane.house,lane.footing),lane.houseYaw)
        t=root
        let white=rgb(0xd0cbc0), base=Self.granite, roof=Self.slate
        box(V3(0,-0.41,0),V3(8.04,1.27,6.54),base,.stone,base:false)
        if lod<2 {stoneCourses(8.05,0.72,3.276,-0.48,277,base)}
        box(V3(0,1.31,0),V3(8,2.36,6.49),white,.limewash,base:false)
        gable(8,6.49,2.46,1.38,white,roof)
        for s:Float in [-1,1] {
            box(V3(0,2.35,s*3.48),V3(8.65,0.16,0.12),roof*0.84,.trim)
            box(V3(0,2.49,s*3.42),V3(8.64,0.07,0.077),rgb(0x59615d),.metal)
        }

        // The old granite stack was built in stages. Newer coping and
        // separate terracotta pots sit a little out of square.
        box(V3(-2.76,3.66,-0.33),V3(0.83,1.54,0.70),base*0.91,.graniteBlock)
        box(V3(-2.73,4.42,-0.30),V3(0.94,0.24,0.78),base*1.08,.graniteBlock)
        t=root.moved(V3(-2.70,4.54,-0.28),-0.073)
        box(V3(0,0.03,0),V3(0.99,0.13,0.83),rgb(0xa19b8d),.stone)
        for x:Float in [-0.22,0.17] {
            let h:Float=x<0 ? 0.42:0.35
            cylinder(V3(x,h*0.5+0.054,0),0.125,h,rgb(0x805b43),lod==0 ? 9:6,.stone,top:0.105)
            if lod<2 {
                cylinder(V3(x,h+0.026,0),0.147,0.077,rgb(0x9a7154),8,.stone)
                cylinder(V3(x,h+0.066,0),0.086,0.006,rgb(0x403b34),8,.matte)
            }
        }
        t=root

        let wood=rgb(0x638080),sill=rgb(0xaaa69b),glass=rgb(0x384b51)
        for x:Float in [-2.50,2.49] {
            box(V3(x,1.43,3.248),V3(1.37,1.17,0.095),sill,.graniteBlock)
            box(V3(x,1.43,3.304),V3(1.15,0.94,0.036),glass,.window)
            box(V3(x,0.84,3.326),V3(1.49,0.095,0.21),sill,.stone)
            if lod<2 {
                box(V3(x,1.43,3.332),V3(0.043,1.0,0.04),wood,.paint)
                box(V3(x,1.45,3.333),V3(1.15,0.045,0.04),wood,.paint)
                box(V3(x,1.995,3.320),V3(1.41,0.093,0.12),sill,.graniteBlock)
                for side:Float in [-1,1] {
                    box(V3(x+side*0.455,1.46,3.327),V3(0.245,0.88,0.013),
                        rgb(side<0 ? 0xb7ae97:0xa49b86),.matte)
                }
            }
        }
        box(V3(0.1,1.061,3.251),V3(1.09,2.05,0.12),sill,.graniteBlock)
        box(V3(0.1,1.058,3.32),V3(0.84,1.94,0.022),Self.gateBlue,.paint)
        box(V3(0.1,0.068,3.318),V3(1.12,0.122,0.23),sill,.graniteBlock)
        if lod<2 {
            box(V3(0.10,1.66,3.336),V3(0.34,0.43,0.017),glass,.window)
            box(V3(0.10,1.66,3.350),V3(0.029,0.43,0.031),wood,.paint)
            box(V3(0.392,1.04,3.359),V3(0.095,0.038,0.064),rgb(0xbca975),.metal)
            box(V3(0.10,0.91,3.345),V3(0.29,0.046,0.025),rgb(0x9c875e),.metal)
            box(V3(-0.67,1.71,3.272),V3(0.204,0.14,0.043),rgb(0xdedac8),.paint)
            label("8",V3(-0.67,1.71,3.299),V2(0.162,0.106),0x3a5052,0xdedac8)
            for p in [V3(-2.35,1.47,-3.255),V3(2.2,1.39,-3.255)] {
                box(p,V3(1.04,0.77,0.076),sill,.graniteBlock)
                box(p-V3(0,0,0.052),V3(0.87,0.59,0.031),glass,.window)
            }
            beam(V3(3.73,2.45,3.44),V3(3.73,0.22,3.319),0.054,roof,.metal)
        }
        if lod==0 {
            var rng=RNG(18_383)
            for s:Float in [-1,1] {
                for i in 0..<9 {
                    let k=Float(i+1)/10,depth=(1-k)*3.51
                    let rise:Float=1.65/3.545
                    let y=3.97-depth*rise+0.13*sqrt(1+sq(rise))+0.006
                    let shade=roof*rng.range(1.03,1.15)
                    panel(V3(-4.20,y,s*depth),V3(4.16,y,s*depth),
                          V3(4.16,y+0.014,s*(depth-0.03)),V3(-4.20,y+0.014,s*(depth-0.03)),shade,.roof)
                }
            }
        }

        // A warm, hooded porch light keeps the front step clear at dusk.
        t=root.moved(V3(0.915,2.069,3.42))
        box(V3(0,0.082,-0.066),V3(0.255,0.076,0.292),rgb(0x33484c),.metal)
        cylinder(.zero,0.089,0.139,rgb(0xffe4aa),9,.lamp,top:0.109)
        lamps.append(t.at(V3(0,-0.117,0.08)))
        if lod<2 {
            let doorsill=lane.frame.point(V2(12.31,0))
            t=Basis(v3(doorsill,c.contactY(doorsill)+0.013),lane.houseYaw)
            panel(V3(-0.31,0,-0.19),V3(-0.31,0,0.17),V3(0.31,0,0.17),V3(0.31,0,-0.19),
                  rgb(0x786851),.trim)
            let dish=lane.frame.point(V2(11.31,1.37))
            t=Basis(v3(dish,max(c.groundMesh(dish),c.contactY(dish))),lane.houseYaw-0.23)
            cylinder(V3(0,0.041,0),0.134,0.083,rgb(0x567c8a),10,.paint,top:0.176)
            cylinder(V3(0,0.088,0),0.132,0.009,rgb(0x637579),10,.metal)
            for i in 0..<10 {
                let q=dir(Float(i)*tau/10)*0.158
                let q1=dir(Float(i+1)*tau/10)*0.158
                beam(v3(q,0.095),v3(q1,0.095),0.018,rgb(0xaab7ae),.metal)
            }
            t=root
            for x:Float in [-2.50,2.49] {
                box(V3(x,0.765,3.366),V3(1.18,0.177,0.213),rgb(0x787b64),.paint)
                for i in 0..<(lod==0 ? 6:3) {
                    let u=(Float(i)+0.5)/Float(lod==0 ? 6:3)
                    let at=V3(x+mix(-0.52,0.52,u),0.86,3.41)
                    crown(at,V3(0.085,0.096,0.071),rgb(0x78875b),5)
                    if lod==0 {
                        let color=[0xad806a,0xbaa579,0xb39a94][i%3]
                        crown(at+V3(0.018,0.085,0.020),V3(0.052,0.047,0.048),rgb(color),4,.matte)
                    }
                }
            }
        }
        let poles=lane.obstacles.filter{$0.kind == .washingPost}
        if lod<2 && poles.count==2 {
            let a=v3(poles[0].shape.p,poles[0].base+1.89),b=v3(poles[1].shape.p,poles[1].base+1.89)
            let half=(a+b)*0.5-up*0.16
            segment(a,half,0.018,rgb(0x9e9683),.trim)
            segment(half,b,0.018,rgb(0x9e9683),.trim)
            let tint=[0xa8a693,0x8d9684,0x687d88,0xb8a695]
            for j in 0..<(lod==0 ? 4:2) {
                let u=0.11+Float(j)*0.21
                let p=lerp(a,b,u)-up*(0.6*u*(1-u))
                let q=lerp(a,b,u+0.15)-up*(0.6*(u+0.15)*(0.85-u))
                let drape:Float=j==1 ? 0.72:0.48
                let side=v3(right(unit(xz(b-a)))*0.07)
                let color=rgb(tint[j])
                quad(p,p-up*drape+side,q-up*(drape-0.09)+side,q,color,.matte)
                quad(q,q-up*(drape-0.09)+side,p-up*drape+side,p,color*0.88,.matte)
                if lod==0 {
                    for pin in [p,q] {segment(pin+up*0.025,pin-up*0.048,0.022,rgb(0xa79577),.trim)}
                    if j==1 {
                        let apron=(p+q)*0.5-up*0.09
                        tri(p,apron,p+up*0.008-v3(unit(xz(q-p))*0.11),color*0.92,.matte)
                        tri(q,q+up*0.008+v3(unit(xz(q-p))*0.11),apron,color*0.92,.matte)
                    }
                }
            }
        }
    }

    func stoneCourses(_ width:Float,_ height:Float,_ face:Float,_ low:Float,_ seed:Int,_ tint:V3) {
        var rng=RNG(seed)
        let rows=lod==0 ? 3:2
        let stride=height/Float(rows)
        for row in 0..<rows {
            let bricks=Int(width/0.72)+(row%2)
            let spacing=width/Float(bricks)
            let bottom=low+Float(row)*stride
            for i in 0..<bricks {
                let x=Float(i)*spacing-width*0.5
                let a=x+rng.range(0.014,0.028),b=x+spacing-rng.range(0.018,0.036)
                let apex=bottom+stride-rng.range(0.022,0.059)
                panel(V3(a,bottom+0.017,face),V3(b,bottom+0.023,face),
                      V3(b-0.018,apex,face),V3(a+0.024,apex+0.018,face),
                      tint*rng.range(0.93,1.18),.stone)
            }
        }
    }

    func keastObject(_ obstacle: KeastObstacle, seed: Int) {
        let root=Basis(v3(obstacle.shape.p,obstacle.base),yawOf(-right(obstacle.shape.r)))
        t=root
        let size=obstacle.shape.half*2,h=obstacle.height
        let stone=Self.granite
        switch obstacle.kind {
        case .column:
            let zinc=rgb(0x53646a),head=V3(0,h-0.21,2.10)
            cylinder(V3(0,0.56,0),0.109,1.16,zinc,lod==0 ? 10:6,.metal,top:0.091)
            cylinder(V3(0,0.5*h,0),0.075,h,zinc,7,.metal,top:0.049)
            beam(V3(0,h-0.48,0),head,0.044,zinc)
            box(head,V3(0.41,0.157,0.816),zinc,.metal)
            box(head-up*0.106,V3(0.36,0.077,0.709),rgb(0xffebb9),.lamp)
            lamps.append(root.at(head-up*0.186))
            if lod==0 {
                box(V3(0,0.81,0.099),V3(0.096,0.29,0.031),zinc*0.69,.metal)
                cylinder(V3(0,2.35,0),0.077,0.131,rgb(0xe2c725),8,.paint)
            }
        case .yardPier,.gatePier:
            box(V3(0,h*0.46,0),V3(size.x*0.88,h*0.94,size.y*0.88),stone,.stone,base:false)
            let cap:Float=obstacle.kind == .yardPier ? 0.13:0.16
            box(V3(0,h-cap*0.5,0),V3(size.x,cap,size.y),stone*1.18,.stone)
            if lod==0 {
                var rng=RNG(seed)
                for i in 0..<3 {
                    let y=0.19+Float(i)*0.23
                    let x=rng.range(-0.058,0.058)
                    box(V3(x,y,size.y*0.441),V3(size.x*0.52,0.095,0.012),stone*rng.range(0.85,1.10),.stone)
                }
            }
        case .yardGate:
            let iron=rgb(0x626961), rail=rgb(0x798078)
            box(V3(0,h*0.39,0),V3(size.x*0.63,h*0.52,size.y),iron,.metal)
            for y:Float in [0.12,0.64,0.93] {
                box(V3(0,y,0),V3(size.x,0.045,size.y),rail,.metal)
            }
            if lod<2 {
                for j in 0..<8 {
                    let z=mix(-size.y*0.458,size.y*0.458,Float(j)/7)
                    box(V3(0,0.514,z),V3(size.x,0.825,0.029),rail,.metal)
                }
                beam(V3(0.046,0.17,-size.y*0.44),V3(0.046,0.62,size.y*0.44),0.035,rail,.metal)
                box(V3(0.062,0.68,-size.y*0.28),V3(0.055,0.053,0.114),rgb(0x947f5c),.metal)
            }
        case .gardenHedge:
            box(V3(0,h*0.42,0),V3(size.x*0.84,h*0.84,size.y),rgb(0x4e6145),.leaf,base:false)
            var rng=RNG(seed)
            let count=lod==0 ? 12:lod==1 ? 6:4
            for i in 0..<count {
                let z=(Float(i)+0.5)*size.y/Float(count)-size.y*0.5
                let shade=rgb(0x667b50)*rng.range(0.84,1.14)
                crown(V3(rng.range(-0.13,0.13),h*rng.range(0.69,0.83),z),
                      V3(size.x*0.62,h*0.43,size.y/Float(count)*0.72),shade,lod==0 ? 7:5)
            }
        case .yardWall,.gardenWall:
            box(V3(0,h*0.44-0.66,0),V3(size.x,h*0.88+1.32,size.y),stone,.stone,base:false)
            if lod<2 {
                let alongX=size.x>size.y
                let face=min(size.x,size.y)*0.51
                let width=max(size.x,size.y)
                let pose=root.moved(.zero,alongX ? 0:pi*0.5)
                for side:Float in [-1,1] {
                    t=pose.moved(.zero,side<0 ? pi:0)
                    stoneCourses(width,min(1.4,h*0.86),face,0.012,seed,stone)
                }
                t=root
            }
            box(V3(0,h*0.93,0),V3(size.x,0.14,size.y),stone*1.10,.stone)
            if lod==0 {
                let alongX=size.x>size.y
                let span=max(size.x,size.y),width=min(size.x,size.y)
                let count=Int(span/0.51)
                var rng=RNG(seed)
                for i in 0..<count {
                    let x=(Float(i)+0.5)*span/Float(count)-span*0.5
                    let q:Float=rng.range(0.05,0.102)
                    let depth=span/Float(count)*0.91
                    let reach=width*rng.range(0.88,0.99)
                    box(alongX ? V3(x,h-0.03,0):V3(0,h-0.03,x),
                        alongX ? V3(depth,q,reach):V3(reach,q,depth),stone*rng.range(0.89,1.18),.stone)
                }
            }
        case .shedPost,.washingPost:
            box(V3(0,h*0.5,0),V3(size.x,h,size.y),rgb(0x6e6757),.trim)
            if lod<2 && obstacle.kind == .shedPost {
                box(V3(0,0.14,0),V3(size.x,0.28,size.y),stone,.stone)
            }
        case .cashCabinet:
            if let model=ArtLibrary.shared?["toolchest",lod],lod<2 {
                drawModel(model,root.scaled(V3(size.x/1.26,h/0.80,size.y/0.97)),
                          ArtPaint(wall:rgb(0x7c8372),trim:rgb(0x9b957f)))
            } else {
                box(V3(0,h*0.5,0),V3(size.x,h,size.y),rgb(0x7c8372),.metal)
            }
        case .palletStack:
            if lod<2, let stack=ArtLibrary.shared?["pennyskip",lod] {
                drawModel(stack,root.moved(V3(0,0.047,0)),ArtPaint())
                if h>0.8, let stray=ArtLibrary.shared?["coinbag",lod] {
                    drawModel(stray,root.moved(V3(0.04,0.746,0.084),-0.377),ArtPaint())
                }
            } else if let model=ArtLibrary.shared?["stillage",lod],lod<2 {
                drawModel(model,root.scaled(V3(size.x/2.84,h/1.96,size.y/2.20)),
                          ArtPaint(wall:rgb(0x786d59),trim:rgb(0x75786c)))
            } else {
                box(V3(0,h*0.5,0),V3(size.x,h,size.y),rgb(0x786d59),.trim)
            }
        case .blueGate:
            let color=Self.gateBlue
            for y:Float in [0.26,0.66] {
                box(V3(0,y,0),V3(size.x,0.084,size.y),color*0.90,.paint)
            }
            let count=lod==2 ? 5:9
            let pitch=size.y/Float(count)
            for i in 0..<count {
                let z=(Float(i)+0.5)*pitch-size.y*0.5
                let high=h-abs(z)*0.1
                box(V3(0,high*0.5+0.045,z),V3(size.x*0.66,high,pitch*0.61),
                    color*(0.96+0.014*Float(i%5)),.paint)
            }
            if lod<2 {
                beam(V3(0.024,0.18,-size.y*0.46),V3(0.024,0.73,size.y*0.46),0.044,color*0.82,.paint)
                box(V3(size.x*0.31,0.71,size.y*0.40),V3(0.032,0.083,0.13),rgb(0x575a53),.metal)
            }
        case .planter:
            cylinder(V3(0,0.22,0),size.x*0.37,0.44,rgb(0x9f735c),lod<2 ? 9:6,.stone,top:size.x*0.46)
            cylinder(V3(0,0.41,0),size.x*0.5,0.065,rgb(0xae8369),lod<2 ? 9:6,.stone)
            cylinder(V3(0,0.454,0),size.x*0.43,0.033,rgb(0x526046),lod<2 ? 9:6,.leaf)
            if lod==0 {
                for j in 0..<5 {
                    let q=dir(Float(j)*tau/5)*0.15
                    beam(v3(q,0.45),v3(q*1.44,h-0.011),0.042,rgb(0x667854),.leaf)
                    cylinder(v3(q*1.46,h-0.015),0.056,0.031,rgb(j%2==0 ? 0xb99a6a:0xa77c82),5,.matte)
                }
            }
        case .deckchair:
            let stripe=seed%4==3 ? rgb(0xa93421):rgb(0x70a1a0)
            if lod<2,let model=ArtLibrary.shared?["sunchair",lod] {
                drawModel(model,root,ArtPaint(accent:stripe))
            } else {
                beam(V3(0,0.862,-0.48),V3(0,0.27,0.35),0.07,stripe,.matte,0.55)
            }
        case .tea:
            if lod<2,let model=ArtLibrary.shared?["elevenses",lod],
                let radio=ArtLibrary.shared?["weatherbox",lod] {
                drawModel(model,root,ArtPaint())
                let spot=root.moved(V3(-0.17,0.508,-0.13),0.168)
                drawModel(radio,spot,ArtPaint())
                t=spot
                if lod==0 {
                    box(V3(-0.072,0.107,0.065),V3(0.074,0.032,0.002),rgb(0xfcd08a),.trim)
                    label("97.4",V3(-0.072,0.107,0.067),V2(0.063,0.023),0x172732,0xfcd08a)
                }
            } else {box(V3(0,0.461,0),V3(0.72,0.1,0.55),rgb(0xc6975e),.trim)}
        case .boat:
            if lod<2,let model=ArtLibrary.shared?["windowboat",lod] {
                drawModel(model,root,ArtPaint())
                if lod==0 {
                    t=root.moved(V3(-1.484,0.430,0),-pi/2)
                    label("INTEREST",.zero,V2(0.356,0.064),0x263a45,0xf5dbc2)
                }
                return
            }
            t=root.moved(.zero,pi/2).scaled(V3(1.6,1.47,1.71))
            let blue=rgb(0x4f7885),inside=rgb(0x938e7f)
            let rim:[V2] = [V2(-0.30,-0.82),V2(0.31,-0.82),V2(0.39,-0.32),
                            V2(0.27,0.46),V2(0,0.87),V2(-0.28,0.46),V2(-0.40,-0.32)]
            box(V3(0,0.094,-0.16),V3(0.45,0.14,1.05),rgb(0x80765e),.trim)
            for j in rim.indices {
                let a=rim[j],b=rim[(j+1)%rim.count]
                panel(v3(a*0.72,0.15),v3(b*0.72,0.15),v3(b,0.49),v3(a,0.49),blue,.paint)
                panel(v3(a,0.49),v3(b,0.49),v3(b*0.67,0.18),v3(a*0.67,0.18),inside,.trim)
                if lod<2 {beam(v3(a,0.49),v3(b,0.49),0.037,rgb(0xbeafa0),.trim)}
            }
            panel(V3(-0.24,0.19,-0.52),V3(0.24,0.19,-0.52),
                  V3(0.19,0.19,0.47),V3(-0.19,0.19,0.47),inside,.trim)
            if lod<2 {
                for z:Float in [-0.43,0.08] {
                    box(V3(0,0.392,z),V3(0.51,0.040,0.13),rgb(0xac9472),.trim)
                }
            }
        case .cottage:
            break
        }
    }
}
