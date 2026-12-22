import Foundation
import simd

extension RagStall {
    // Local +x is the stall's right; the open frontage faces local +z.
    var frame:Basis {Basis(origin,yaw)}
    var mirror:Basis {frame.moved(Self.mirrorAt,Self.mirrorYaw,Self.mirrorTilt)}
    static let displayHookCount=3
    func displayHook(_ slot:Int)->Basis {
        precondition((0..<Self.displayHookCount).contains(slot))
        return frame.moved(V3(Float(slot-1)*0.87,Self.railY,Self.railZ))
    }
}

extension TileBuilder {
    func ragMarketScenery() {
        guard let stalls=atlas.ragStallTiles[tile] else {return}
        for stall in stalls {mesh.ragStall(stall,lod)}
    }
}

extension Mesh {
    private struct RagColours {
        let main,shade,canvas,steel,wood,fold:V3
        init(_ main:Int,_ shade:Int,_ canvas:Int,_ steel:Int,_ wood:Int,_ fold:Int) {
            self.main=rgb(main);self.shade=rgb(shade);self.canvas=rgb(canvas)
            self.steel=rgb(steel);self.wood=rgb(wood);self.fold=rgb(fold)
        }
        init(_ region:RagStall.Region) {
            switch region {
            case .cornwall:self.init(0x3c7372,0x364b49,0xd9ceaa,0x6e7974,0x9a8166,0xae633d)
            case .milton:self.init(0xb86543,0x6a544b,0xe2d7bc,0x666f71,0x887765,0x567687)
            case .yorkshire:self.init(0x8d4b59,0x594c48,0xd0b27a,0x5d6665,0x90725c,0xaaa174)
            case .glasgow:self.init(0x376969,0x4c4954,0xd2c3aa,0x687375,0x8b6956,0x985c63)
            case .highland:self.init(0x67764e,0x535751,0xd5c6a1,0x64706e,0x9d8464,0x8e6879)
            }
        }
    }

    func ragStall(_ stall:RagStall,_ lod:Int) {
        let saved=t
        defer {t=saved}
        let colour=RagColours(stall.region)
        let dark=colour.steel*0.68
        let near=lod==0,middle=lod<2
        ragSurfaces(stall,lod)
        t=stall.frame

        for p in RagStall.posts {
            box(v3(p,1.137),V3(0.064,2.274,0.064),colour.steel,.metal,base:false)
            box(v3(p,0.036),V3(0.19,0.072,0.19),dark,.metal,base:false)
            if near {
                box(v3(p,1.535),V3(0.088,0.141,0.084),dark,.metal)
                box(v3(p+V2(0.026,0.047),1.516),V3(0.027,0.039,0.045),colour.wood,.metal)
                for x:Float in [-0.06,0.06] {
                    box(v3(p+V2(x,0.06),0.075),V3(0.022,0.021,0.025),colour.steel,.metal)
                }
                let inward=sign(p.x)*0.46
                beam(v3(p,1.97),v3(p-V2(inward,0),2.242),0.036,dark,.metal)
            }
        }
        for z:Float in [-1.47,1.19] {
            beam(V3(-1.99,2.23,z),V3(1.99,2.23,z),0.046,colour.steel,.metal)
        }
        if middle {for x:Float in [-1.97,1.97] {
            beam(V3(x,2.241,-1.52),V3(x,2.241,1.26),0.039,dark,.metal)
            beam(V3(x,2.23,-1.43),V3(x,2.608,-0.42),0.034,colour.steel,.metal)
            beam(V3(x,2.608,-0.42),V3(x,2.23,1.37),0.034,colour.steel,.metal)
        }}
        ragAwning(colour,stall.region,lod)

        // Removable stock screen, slightly bowed between its lashing points.
        let folds: Int = near ? 12:middle ? 6:1
        for i in 0..<folds {
            let u=Float(i)/Float(folds),v=Float(i+1)/Float(folds)
            let a=mix(-1.86,1.86,u),b=mix(-1.86,1.86,v)
            let kink:Float=i%2==0 ? -0.016:0.022
            let tint=colour.shade*(i%2==0 ? 1.02:0.91)
            ragCloth(V3(a,0.155,-1.575+kink),V3(b,0.155,-1.575-kink),
                     V3(b,2.08,-1.556),V3(a,2.08,-1.556),tint)
        }

        let railZ=RagStall.railZ,railY=RagStall.railY
        beam(V3(-1.39,railY,railZ),V3(1.39,railY,railZ),0.027,colour.steel,.metal)
        for side:Float in [-1,1] where middle {
            let x=side*1.35
            box(V3(x,railY*0.5,railZ),V3(0.036,railY,0.036),dark,.metal)
            box(V3(x,0.030,railZ),V3(0.06,0.06,0.47),dark,.metal)
            if near {
                box(V3(x,railY-0.07,railZ),V3(0.057,0.058,0.06),colour.steel,.metal)
            }
        }
        ragCounter(colour,stall.region,lod)

        // Backed glass with a shadowed bevel and a painted steel outrigger.
        // The front normal is available to the try-on camera via mirror.z.
        let mirror=stall.mirror
        t=mirror
        box(.zero,V3(0.71,1.793,0.078),colour.wood,.matte)
        box(V3(0,0,0.039),V3(0.659,1.736,0.018),rgb(0x4f5c5e),.metal)
        panel(V3(-0.31,-0.85,0.051),V3(0.31,-0.85,0.051),
              V3(0.31,0.85,0.051),V3(-0.31,0.85,0.051),rgb(0xa2b2b0),.silver)
        if near {
            panel(V3(-0.308,-0.84,0.053),V3(0.307,-0.84,0.053),
                  V3(0.307,-0.713,0.053),V3(-0.308,-0.647,0.053),rgb(0x899d9d),.metal)
            for x:Float in [-0.32,0.32] {
                box(V3(x,-0.60,0.051),V3(0.017,0.069,0.016),colour.steel,.metal)
                box(V3(x,0.61,0.051),V3(0.017,0.069,0.016),colour.steel,.metal)
            }
        }
        t=stall.frame.moved(RagStall.mirrorAt-V3(0,1.071,0),RagStall.mirrorYaw)
        box(V3(0,0.035,-0.02),V3(0.77,0.07,0.44),dark,.metal)
        if middle {for x:Float in [-0.278,0.278] {
            beam(V3(x,0.062,-0.21),V3(x,0.73,-0.051),0.036,colour.steel,.metal)
            box(V3(x,0.11,0.031),V3(0.049,0.195,0.073),colour.steel,.metal)
        }}
    }

    private func ragCloth(_ a:V3,_ b:V3,_ c:V3,_ d:V3,_ tint:V3) {
        panel(a,b,c,d,tint)
        panel(d,c,b,a,tint*0.83)
    }

    private func ragAwning(_ tint:RagColours,_ region:RagStall.Region,_ lod:Int) {
        let ridge:[V2]=lod==2 ? [V2(-1.72,2.243),V2(-0.42,2.639),V2(1.51,2.267)] :
            [V2(-1.72,2.243),V2(-0.93,2.572),V2(-0.42,2.639),V2(0.54,2.493),V2(1.51,2.267)]
        // Distinct stock canvas and repair widths with a stable silhouette.
        let weights:[Float]
        if lod==2 {weights=[1,1,1]}
        else {
            switch region {
            case .cornwall:weights=[1,0.72,1,0.72,1,0.72,1,0.72,1]
            case .milton:weights=[1,0.36,1.32,0.36,1.4,0.36,1.32,0.36,1]
            case .yorkshire:weights=[0.9,1.26,0.91,1.21,0.91,1.26,0.9]
            case .glasgow:weights=[1.25,0.77,0.94,1.14,0.75,1.36,0.92]
            case .highland:weights=[1.12,0.36,2.13,0.38,1.12]
            }
        }
        let scale=4.44/weights.reduce(0,+)
        var left:Float = -2.22
        func cloth(_ x:Float,_ at:V2,_ sag:Float)->V3 {V3(x,at.y+sag,at.x)}
        for (i,width) in weights.enumerated() {
            let a=left,b=left+width*scale
            left=b
            let faded:Float=Float((i*7+2)%6)*0.013
            let tone=(i%2==0 ? tint.main:tint.canvas)*(1-faded)
            for j in 1..<ridge.count {
                let s=ridge[j-1],e=ridge[j]
                ragCloth(cloth(a,s,0),cloth(a,e,0),cloth(b,e,0),cloth(b,s,0),tone)
                if lod==0 {
                    let seam=tone*0.81
                    panel(cloth(a+0.022,s,0.003),cloth(a+0.022,e,0.003),
                          cloth(a+0.035,e,0.003),cloth(a+0.035,s,0.003),seam)
                }
            }
            let y:Float=2.267,z:Float=1.51
            let c=(a+b)*0.5
            if lod==0 {
                ragCloth(V3(a,y-0.108,z+0.017),V3(c,y-0.161,z+0.023),V3(c,y,z),V3(a,y,z),tone)
                ragCloth(V3(c,y-0.161,z+0.023),V3(b,y-0.108,z+0.017),V3(b,y,z),V3(c,y,z),tone)
                beam(V3(a,y-0.108,z+0.017),V3(c,y-0.161,z+0.023),0.013,tint.shade)
                beam(V3(c,y-0.161,z+0.023),V3(b,y-0.108,z+0.017),0.013,tint.shade)
            } else {
                ragCloth(V3(a,y-0.126,z+0.016),V3(b,y-0.126,z+0.016),V3(b,y,z),V3(a,y,z),tone)
            }
        }
        if lod<2 {
            for x:Float in [-2.218,2.218] {
                for i in 1..<ridge.count {
                    beam(cloth(x,ridge[i-1],0.001),cloth(x,ridge[i],0.001),0.022,tint.shade)
                }
            }
        }
    }

    private func ragCounter(_ colour:RagColours,_ region:RagStall.Region,_ lod:Int) {
        let p=RagStall.stockAt
        box(v3(p,0.787),V3(1.28,0.079,0.70),colour.wood)
        for x:Float in [-0.55,0.55] {
            for z:Float in [-0.265,0.265] {
                box(v3(p+V2(x,z),0.376),V3(0.065,0.752,0.065),colour.steel,.metal,base:false)
            }
        }
        if lod==2 {return}
        let near=lod==0
        for x:Float in [-0.552,0.552] {
            beam(v3(p+V2(x,-0.26),0.36),v3(p+V2(x,0.26),0.67),0.030,colour.steel,.metal)
        }
        // Folded stock and plain buckled cases; the display rail stays clear
        // for the actual wardrobe models.
        let folds:[V3]=[colour.shade,colour.fold,colour.main,colour.canvas*0.94]
        for i in 0..<3 {
            let x=Float(i-1)*0.385
            let layers=near ? 2+i%2:1
            for j in 0..<layers {
                let block=v3(p+V2(x+Float(j)*0.009,-0.035+Float(j)*0.012),0.862+Float(j)*0.059)
                box(block,V3(0.326-Float(j)*0.021,0.073,0.47-Float(j)*0.034),folds[(i+j)%folds.count])
                if near {
                    box(block+V3(0,0.002,0.236-Float(j)*0.017),V3(0.285-Float(j)*0.021,0.012,0.009),
                        folds[(i+j)%folds.count]*0.78)
                }
            }
        }
        let base=v3(p+V2(0.12,-0.012),0.176)
        let caseTint=region == .cornwall ? colour.main*0.74:colour.wood*0.67
        box(base,V3(0.68,0.349,0.60),caseTint)
        if near {
            box(base+V3(0,-0.052,0.301),V3(0.66,0.023,0.017),caseTint*0.69)
            for u:Float in [-0.19,0.19] {
                box(base+V3(u,0.022,0.313),V3(0.068,0.095,0.023),colour.wood)
                box(base+V3(u,0.002,0.331),V3(0.051,0.035,0.020),colour.steel,.metal)
            }
            let trinket=v3(p+V2(0.50,0.205),0.854)
            if region == .glasgow {
                cylinder(trinket+up*0.113,0.047,0.245,rgb(0xb38660),8)
                cylinder(trinket+up*0.239,0.048,0.026,colour.steel,8,.metal)
            } else {
                box(trinket,V3(0.19,0.056,0.182),colour.canvas*0.82)
                box(trinket+up*0.033,V3(0.196,0.023,0.189),colour.shade)
            }
        }
    }

    private func ragSurfaces(_ stall:RagStall,_ lod:Int) {
        for (i,slab) in stall.paving.enumerated() {
            let tint=rgb(slab.stone)
            quad(slab.a,slab.b,slab.c,slab.d,tint,slab.service ? .gravel:.paving)
            if lod<2 {
                let foot=up*(slab.service ? 0.12:0.47)
                var edge=[(slab.a,slab.b),(slab.c,slab.d)]
                if !slab.service || i==stall.paving.count-1 {edge.append((slab.b,slab.c))}
                if !slab.service || i==0 || !stall.paving[i-1].service {edge.append((slab.d,slab.a))}
                for (p,q) in edge {quad(q,p,p-foot,q-foot,tint*0.85,.stone)}
            }
        }
        if lod != 0 {return}
        let slab=stall.paving[0],lift=up*0.003
        // Offset flagstone joints across the apron; no turntable decal
        // beneath Jo and no text painted onto the market.
        for row in 0..<10 {
            let u=Float(row)/10,v=Float(row+1)/10
            let l=lerp(slab.a,slab.b,u),r=lerp(slab.d,slab.c,u)
            if row>0 {
                quad(l+lift,r+lift,r+lift+v3(slab.f*0.013),l+lift+v3(slab.f*0.013),
                     rgb(slab.stone)*0.79,.matte)
            }
            for col in 1...7 {
                let s=(Float(col)-(row%2==0 ? 0:0.5))/8
                let a=lerp(lerp(slab.a,slab.d,s),lerp(slab.b,slab.c,s),u)+lift
                let b=lerp(lerp(slab.a,slab.d,s),lerp(slab.b,slab.c,s),v)+lift
                let gap=v3(right(slab.f)*0.013)
                quad(a,b,b+gap,a+gap,rgb(slab.stone)*0.86,.matte)
            }
        }
    }
}
