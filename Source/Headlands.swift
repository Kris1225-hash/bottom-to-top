import Foundation
import simd

// An outcrop belongs to one stream tile. The wash around it reaches
// adjacent water tiles, even when the centre crosses a tile boundary.
struct SeaRock {
    enum Kind:String {case skerry,seaarch,seastack,bluff}
    let kind:Kind
    let centre:V2,scale:V3
    let bearing:Float,pitch:Float,roll:Float,level:Float
    let fresh:Bool
    init(_ kind:Kind,_ x:Float,_ z:Float,_ yaw:Float,_ size:V3,_ sunk:Float=0,
         _ pitch:Float=0,_ roll:Float=0,loch:Bool=false) {
        self.kind=kind;centre=V2(x,z);bearing=yaw;scale=size;fresh=loch
        level=(loch ? HillLoch.level:0)-sunk;self.pitch=pitch;self.roll=roll
    }
    var root:Basis {Basis(v3(centre,level),bearing,pitch,roll).scaled(scale)}
    var span:Float {
        let m:Float=kind == .seaarch ? 17:kind == .skerry ? 6.9:kind == .bluff ? 14.4:8.8
        return m*max(scale.x,scale.z)
    }
    var paint:ArtPaint {
        if fresh {
            return ArtPaint(paint:rgb(0x72643f),wall:rgb(0x84776b),stone:rgb(0x655d5c),
                door:rgb(0x353f41),slate:rgb(0x474647),trim:rgb(0xbab5a4),accent:rgb(0xa26e46),naturalStone:true)
        }
        let north=centre.y>30000
        return ArtPaint(paint:rgb(north ? 0x767633:0x788a47),
            wall:rgb(north ? 0x8f7058:0x797675),stone:rgb(north ? 0x71544b:0x53575a),
            door:rgb(north ? 0x372e32:0x283438),slate:rgb(north ? 0x4c3f42:0x343c43),
            trim:rgb(north ? 0xb99878:0x9e9e8e),accent:rgb(north ? 0x98694e:0x9f8157),naturalStone:true)
    }
    static let all:[SeaRock] = {
        var a=[
            // Crooked window to the south west of the pub.
            SeaRock(.seaarch,-73,-89,0.56,V3(1.27,1.18,1.04)),
            SeaRock(.skerry,-109,-122,0.32,V3(2.14,1.44,1.6)),
            SeaRock(.skerry,-52,-102,-0.24,V3(0.74,0.65,1.67)),
            SeaRock(.seastack,-175,-74,0.31,V3(1.40,0.67,1.23),0.8,-0.18,0.16),
            SeaRock(.seastack,-192,-70,-0.49,V3(0.94,0.43,1.34),0.34,0.075,-0.26),
            SeaRock(.skerry,65,-98,0.81,V3(1.51,1.09,1.3)),
            SeaRock(.skerry,50,-90,0.18,V3(0.98,0.65,0.76),0.33),
            SeaRock(.skerry,75,-106,1.74,V3(0.66,0.61,0.87),0.36),
            SeaRock(.seastack,209,-57,1.7,V3(0.88,0.59,1.02),0.52,0.07,-0.17),
            // Two broken stacks and the low shelves beyond Dunnet.
            SeaRock(.seastack,1494,36443,1.32,V3(1.32,1.34,1.13),0.21,0.046,-0.07),
            SeaRock(.seastack,1489,36457,0.56,V3(1.26,0.61,1.1),0.72,0.14,0.13),
            SeaRock(.skerry,1513,36435,1.03,V3(2.5,1.9,1.8),0.34),
            SeaRock(.skerry,1464,36466,2.15,V3(1.9,2.1,1.2),0.53),
            SeaRock(.skerry,1412,36522,0.02,V3(3.6,2.8,2.2)),
            SeaRock(.seastack,1329,36463,0.24,V3(1.47,0.91,1.36),0.84,-0.08,-0.14),
            SeaRock(.skerry,1307,36458,-0.56,V3(2.7,1.52,2.1)),
            SeaRock(.skerry,1626,36427,1.13,V3(1.85,1.64,1.33)),
            // Keep the approach to each stern berth clear.
            SeaRock(.skerry,1030,20314,1.4,V3(2.4,1.36,1.84)),
            SeaRock(.skerry,1006,20306,-1.1,V3(1.35,0.87,1.1)),
            SeaRock(.skerry,991,20146,-1.24,V3(2.33,1.34,1.33)),
            SeaRock(.skerry,2458,35532,1.38,V3(2.51,1.81,1.17)),
            SeaRock(.seastack,2283,35547,0.63,V3(0.87,0.79,1.25),0.41),
            SeaRock(.skerry,-7015,10117,0.3,V3(2.17,1.06,1.91)),
            SeaRock(.skerry,-7137,10748,-1.34,V3(2.12,1.24,1.62)),
            SeaRock(.seastack,-7099,10774,-0.93,V3(0.95,0.77,1.15),0.68,-0.13),
            SeaRock(.skerry,-15138,32066,-0.37,V3(1.74,1.28,2.43)),
            SeaRock(.seastack,-15170,31947,1.05,V3(1.46,0.81,1.52),1.32,0.13,-0.088),
            SeaRock(.skerry,-15199,31958,-0.47,V3(2.64,2.1,2.64)),
            SeaRock(.skerry,929,31386,0.4,V3(1.72,1.71,1.6)),
            SeaRock(.skerry,945,31394,2.21,V3(1.24,0.92,1.36)),
            SeaRock(.skerry,697,31404,-1.05,V3(1.6,1.21,0.85))
        ]
        // Bedrock at the foot of each cliff. Short fins are half embedded
        // in a wall and their slant follows the sweep of the coastline.
        var stones=RNG(83736)
        for north in [false,true] {
            var x:Float=north ? 1205:-248
            while x<(north ? 1690:247) {
                let z=Headland.front(x,north)
                let slope=(Headland.front(x+3,north)-Headland.front(x-3,north))/6
                let angle = -atan(slope)+stones.range(-0.46,0.46)
                let shelf=Headland.seam(V2(x,z))
                let side:Float=north ? -1:1
                let base=z+(shelf-stones.range(0.5,6.9))*side
                let h=stones.range(0.38,1.56)*(north ? 1:0.31)
                let wide=stones.range(0.84,1.93)
                let pitch=stones.range(-0.15,0.19)
                let roll=stones.range(-0.12,0.24)
                if stones.chance(0.33) {
                    a.append(SeaRock(.seastack,x,base,angle,V3(wide,h,stones.range(0.71,1.48)),0.67,pitch,roll))
                }
                if stones.chance(0.78) {
                    let dx=stones.range(3,9),off=stones.range(4,12)
                    let p=V2(x+dx,base+dx*slope-off*side)
                    a.append(SeaRock(.skerry,p.x,p.y,angle+0.38,V3(1.81,h*1.85+0.84,1.6),0.27))
                }
                x+=stones.range(10.6,18.9)
            }
        }
        // A discontinuous line of wide slabs ties the smaller fins to
        // the hillside. North faces +Z. Reverse the face at the Lizard.
        for north in [false,true] {
            var x:Float=north ? 1234:-160
            while x<(north ? 1660:260) {
                let z=Headland.front(x,north),side:Float=north ? -1:1
                let slope=(Headland.front(x+2,north)-Headland.front(x-2,north))/4
                let f=(north ? 0:pi)-atan(slope)
                let shelf=Headland.seam(V2(x,z))
                let centre=z+side*(shelf-stones.range(0.75,4.38))
                let wide=stones.range(0.88,1.82)
                let height=stones.range(0.48,1.48)*(north ? 1:0.29)
                let cant=stones.range(-0.11,0.13)
                let turn=f+stones.range(-0.19,0.21)
                let depth=stones.range(1.01,1.77)
                a.append(SeaRock(.bluff,x,centre,turn,V3(wide,height,depth),0.81,stones.range(-0.14,0.02),cant))
                x+=wide*stones.range(13.7,22.3)/sqrt(1+slope*slope)
                if stones.chance(0.19) {x+=stones.range(6.3,19.0)}
            }
        }
        // Place glacial erratics where the water will always hide the base.
        for (z,left,angle) in [(Float(-115),true,0.26),(-75,false,0.58),(-64,false,1.32),
                               (-14,true,1.15),(66,false,0.8),(141,true,1.84)] {
            let sign:Float=left ? -1:1
            var p=HillLoch.center+V2(0,z)
            while HillLoch.bank(p) < -13 {p.x+=sign}
            a.append(SeaRock(.skerry,p.x,p.y,Float(angle),V3(1.34,0.86,1.29),0.14,loch:true))
        }
        return a
    }()
    static let groups:[Tile:[SeaRock]]=Dictionary(grouping:all,by:{Tile($0.centre)})
}
extension TileBuilder {
    func outcrops() {
        guard let list=SeaRock.groups[tile],let library=ArtLibrary.shared else {return}
        for rock in list {
            let level=detail || (medium && rock.kind == .seaarch) ? 0:1
            if let model=library[rock.kind.rawValue,level] {
                mesh.drawModel(model,rock.root,rock.paint)
            }
        }
    }
}

// The two feet of the arch wash independently. A shared ellipse across
// the entire model would fill the opening with white foam.
struct TideFoot {
    let centre:V2,axis:V2,extent:V2,scale:Float,reach:Float
    init(_ formation:SeaRock,_ offset:Float,_ radii:V2) {
        let f=dir(formation.bearing)
        centre=formation.centre+right(f)*(offset*formation.scale.x)
        axis=f
        let size=radii*V2(formation.scale.x,formation.scale.z)
        extent=1/size;scale=min(size.x,size.y);reach=max(size.x,size.y)+15
    }
    func margin(_ p:V2)->Float {
        let q=p-centre
        guard abs(q.x)<reach && abs(q.y)<reach else {return 12}
        return (length(V2(dot(q,right(axis)),dot(q,axis))*extent)-1)*scale
    }
    static let byTile:[Tile:[TideFoot]] = {
        var result=[Tile:[TideFoot]]()
        func insert(_ foot:TideFoot) {
            let a=Tile(foot.centre-foot.reach),b=Tile(foot.centre+foot.reach)
            for z in a.z...b.z {for x in a.x...b.x {result[Tile(x,z),default:[]].append(foot)}}
        }
        for rock in SeaRock.all {
            switch rock.kind {
            case .bluff:insert(TideFoot(rock,0,V2(10.8,5.35)))
            case .skerry:insert(TideFoot(rock,0,V2(4.75,2.47)))
            case .seastack:insert(TideFoot(rock,0,V2(5.67,4.05)))
            case .seaarch:
                insert(TideFoot(rock,-9.5,V2(5.14,5.48)))
                insert(TideFoot(rock,8.3,V2(4.16,4.38)))
            }
        }
        return result
    }()
}

extension TileBuilder {
    // Store a shallow-water height, distance from outcrops and a wash
    // zone in the three available vertex channels. Subdivide only beside
    // a rock. Open water still uses a single quad per stream tile.
    func tidalSurface(_ ground:[TerrainPoint],_ steps:Int,_ level:Float) {
        let lo=tile.lo,span=Tile.side
        let fresh=level>1
        let footprints=TideFoot.byTile[tile] ?? []
        if !fresh && footprints.isEmpty && ground.allSatisfy({$0.p.y <= -7.99}) {
            let a=v3(lo)
            mesh.quad(a,a+V3(0,0,span),a+V3(span,0,span),a+V3(span,0,0),.zero,.water)
            return
        }
        let n=steps+1
        let split=detail && !footprints.isEmpty ? 2:1
        let resolution=steps*split,step=span/Float(resolution)
        var nodes=[Vertex]()
        nodes.reserveCapacity((resolution+1)*(resolution+1))
        for j in 0...resolution {for i in 0...resolution {
            let p=lo+V2(Float(i),Float(j))*step
            let index=(j/split)*n+(i/split)
            var h=ground[index].p.y
            if split==2 && (i%2==1 || j%2==1) {
                let next=index+(i%2)+(j%2)*n
                h=mix(h,ground[next].p.y,0.5)
            }
            let depth=level-h
            var gap:Float=12
            for foot in footprints {gap=min(gap,foot.margin(p))}
            let bank:Float
            if fresh {
                bank=HillLoch.bank(p)
            } else {
                let d=inlet(p)
                bank=Headland.reach(p)>0.32 ? Headland.seam(p)-d:-d+8
            }
            let mask=V3(sat(0.5-depth/16),sat(1-gap/12),sat(1-bank/24))
            nodes.append(Vertex(v3(p,level),up,mask,Paint.water.rawValue))
        }}
        let columns=resolution+1
        for j in 0..<resolution {for i in 0..<resolution {
            let k=j*columns+i
            let a=nodes[k],b=nodes[k+columns],c=nodes[k+columns+1],d=nodes[k+1]
            if min(a.tint.x,b.tint.x,c.tint.x,d.tint.x)>132 {continue}
            mesh.v.append(a);mesh.v.append(b);mesh.v.append(c)
            mesh.v.append(a);mesh.v.append(c);mesh.v.append(d)
        }}
    }
}
