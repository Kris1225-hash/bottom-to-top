import Foundation
import simd

extension Mesh {
    func meltShop(_ g:Game,_ eye:V2) {
        let d=distance_squared(MeltShop.center,eye)
        guard d<sq(140),let models=ArtLibrary.shared else {return}
        let level=d<sq(46) ? 0:1
        let offset=g.catalog.kelham.origin
        var machine=g.crane ?? YardCrane()
        let live=g.crane != nil
        if !live && g.state.job?.id==4 && (g.state.job?.stage ?? 0)>=1 {
            machine.dropped=(g.state.job?.bonus ?? 0)>0 ? .slot:.wide
            machine.trolley=YardCrane.position(machine.dropped!)
        }
        let pulse=0.82+0.17*sin(4*g.state.clock)
        let color=machine.carried ? mint:lemon
        let face=ArtPaint(accent:rgb(color)*pulse)
        func part(_ name:String,_ center:V3) {
            if let model=models[name,level] {drawModel(model,Basis(center+offset,pi),face)}
        }
        let truck=v3(machine.trolley,7.82)
        let mag=v3(machine.head,machine.magnet)
        part("gantry",V3(0,7.60,truck.z))
        part("hoist",truck)
        part("magnet",mag)
        part("toolchest",machine.chest)
        t=Basis(offset,0)
        for x:Float in [-0.17,0.17] {
            beam(truck+V3(x,-0.82,0),mag+V3(x*0.25,0.675,0),0.062,rgb(0x272921),.metal)
        }
        if d<sq(80) {
            for target:YardCrane.Target in [.chest,.wide,.slot] {
                let p=YardCrane.position(target)
                let r=YardCrane.tolerance(target)
                let tint=target == .wide ? mint:target == .slot ? lemon:orange
                let chosen=live && machine.candidates.contains(target)
                let a=chosen ? pulse:0.46
                let c=rgb(tint)*a
                // A flat steel scale and a painted lip under each delivery.
                let pad=V2(max(2.05,r*2.2),max(1.66,r*1.72))
                t=Basis(offset+v3(p),0)
                box(V3(0,0.035,0),V3(pad.x,0.07,pad.y),rgb(0x283d42),.metal)
                for side:Float in [-1,1] {
                    box(V3(0,0.077,side*(pad.y/2-0.073)),V3(pad.x,0.012,0.144),c,chosen ? .lit:.mark)
                    box(V3((pad.x/2-0.076)*side,0.077,0),V3(0.145,0.012,pad.y-0.29),c,chosen ? .lit:.mark)
                    for k in -3...3 {
                        let x=Float(k)*0.224+0.061
                        panel(V3(x-0.16,0.092,side*(pad.y/2-0.15)),V3(x-0.065,0.092,side*(pad.y/2-0.15)),
                              V3(x+0.057,0.092,side*pad.y/2),V3(x-0.038,0.092,side*pad.y/2),rgb(0x101d22),.mark)
                    }
                }
            }
            if live {
                let hit=machine.ready || machine.operating && machine.engagement != nil
                let cursor=hit ? mint:machine.faultTime>0.5 ? coral:parchment
                t=Basis(offset+v3(machine.head,0.116))
                let table=ringTables[24]
                for i in 0..<24 where i%3 != 2 {
                    beam(v3(table[i]*0.93),v3(table[i+1]*0.93),0.047,rgb(cursor),.lit)
                }
                for a in [V2(1,0),V2(0,1)] {
                    beam(v3(-a*0.37),v3(a*0.37),0.052,rgb(cursor),.lit)
                }
            }
        }
        t = .identity
    }
}
extension Canvas {
    func craneBoard(_ g:Game,_ view:Viewpoint,_ ui:Panels,_ crane:YardCrane,_ job:ActiveJob) {
        let grabbing = !crane.carried && crane.dropped==nil
        let complete=crane.dropped != nil
        let prompt=complete ? "Keys recovered":grabbing ? "Lift the red key chest":"Choose a landing pad"
        let accent=crane.ready || complete ? mint:crane.faultTime>0.5 ? coral:lemon
        fade(0,0,1600,204,0x06121d,0.70,0)
        fade(0,708,1600,192,0x06121d,0,0.69)
        panel(42,39,492,111,11,tar,0.93)
        box(42,56,6,76,accent)
        text("KELHAM WORKS    /    "+(grabbing ? "01   PICKUP":"02   DISPATCH"),67,60,13,accent,.black,.left,1,1.38)
        text(prompt,65,93,27,parchment,.black,.left,1,0,0.055,448)
        panel(1247,39,311,111,11,tar,0.93)
        text("SHIFT ENDS",1269,60,13,grayText,.black,.left,1,1.18)
        text("TRIES LEFT",1532,60,13,grayText,.black,.right,1,1.18)
        text(duration(job.time),1269,95,25,job.time<25 ? coral:parchment,.mono)
        for i in 0..<3 {box(1454+Float(i)*27,95,20,26,i<3-crane.misses ? lemon:0x3b535a,1,5)}
        func point(_ p:V2,_ y:Float)->V2? {
            guard let q=view.project(g.catalog.kelham.origin+v3(p,y)) else {return nil}
            return V2(800+q.x*800,450-q.y*450)
        }
        if !complete {
            for mark in crane.candidates {
                let world=YardCrane.position(mark)
                let aim=crane.nearest==mark && crane.ready
                let hint=mark == .chest ? "KEYS":mark == .slot ? "DISPATCH   +£425":"RECEIVING"
                let ink=mark == .chest ? orange:mark == .slot ? lemon:mint
                guard let base=point(world,YardCrane.deck) else {continue}
                let above=mark == .chest
                let centre=base+V2(0,above ? -114:62)
                let width=font.width(hint,13,.black,1)+32
                line(base+V2(0,above ? -57:26),centre,2,ink,0.83)
                disc(base+V2(0,above ? -57:26),3.5,ink)
                panel(centre.x-width/2,centre.y-18,width,36,6,aim ? mint:tar,0.95)
                text(hint,centre.x,centre.y-6.8,13,aim ? tar:ink,.black,.center,1,1)
            }
        }
        var detail="Line up the ring, then let the cable settle"
        var label="MOVE"
        if complete {
            label="LANDED";detail=crane.dropped == .slot ? "Precision bonus  +£425":"Take the Kestrel in the yard"
        } else if crane.faultTime>0.5 {
            label="MISSED";detail=crane.failedDrop ? "Chest still attached. Centre it over a pad.":"Aim the ring at the red chest and wait for green."
        } else if crane.operating {
            label=crane.phase == .down ? "LOWERING":"RAISING"
            detail=crane.carried ? "Magnet engaged":"Keep clear of the hoist"
        } else if crane.ready {
            label="READY";detail=grabbing ? "Engage the magnet":"Set the chest down"
        } else if crane.aligned {
            label="STEADY";detail="Let the cable settle"
        } else if !grabbing {detail="Wide pad or a tighter drop for £425 more"}
        panel(461,714,678,68,10,tar,0.94)
        text(label,486,738,16,accent,.black,.left,1,0.84,0,122)
        box(624,729,1,37,0x48626b)
        text(detail,648,740,16,parchment,.bold,.left,1,0,0,465)
        panel(225,807,1150,55,10,tar,0.94)
        let labels=[(ui.hint("WASD","LEFT STICK"),"Travel"),(ui.hint("ARROWS","D-PAD"),"Fine control"),
                    (ui.hint("SPACE","A"),grabbing ? "Lift":"Lower"),(ui.hint("ESC","B"),"Leave")]
        for (i,item) in labels.enumerated() {
            let x=Float([262,556,897,1158][i])
            text(item.0,x,827,14,mint,.black,.left,1,0.63)
            text(item.1,x+font.width(item.0,14,.black,0.63)+14,827,14,parchment,.bold)
        }
    }
}

extension TileBuilder {
    func loadingBay(_ items:[YardItem]) {
        guard let art=ArtLibrary.shared else {return}
        let iron=rgb(0x293837),ochre=rgb(0xffbe38),lime=rgb(0xe7dac0)
        for item in items {
            let root=Basis(item.base,item.yaw)
            let color=rgb(item.paint),size=item.size
            mesh.t=root
            switch item.name {
            case "lamp":
                mesh.box(V3(0,0.13,0),V3(0.44,0.60,0.44),iron,.metal)
                mesh.cylinder(V3(0,3.3,0),0.112,6.56,iron,detail ? 9:5,.metal,top:0.089)
                mesh.beam(V3(0,6.17,0),V3(0,6.65,1.33),0.095,iron,.metal)
                mesh.box(V3(0,6.69,1.38),V3(1.09,0.205,0.54),iron,.metal)
                mesh.box(V3(0,6.57,1.38),V3(1.00,0.09,0.48),rgb(0xffebbd),.lamp)
                mesh.lamps.append(root.at(V3(0,6.48,1.38)))
                if detail {
                    mesh.box(V3(0,0.89,0),V3(0.25,0.14,0.25),ochre,.mark)
                    mesh.box(V3(0,1.13,0),V3(0.25,0.14,0.25),ochre,.mark)
                }
            case "planter":
                // Keep the original River Street oak in its island.
                mesh.box(V3(0,0.13,0),V3(1.85,0.57,1.85),rgb(0x934b35),.stone)
                mesh.box(V3(0,0.423,0),V3(1.88,0.088,1.88),lime,.stone)
                mesh.box(V3(0,0.47,0),V3(1.56,0.01,1.56),rgb(0x463529),.gravel)
            case "wall":
                let w=size.x
                mesh.box(V3(0,-0.15,0),V3(w,2.48,0.42),color,.stone)
                mesh.box(V3(0,1.12,0),V3(w,0.12,0.46),lime,.stone)
                let bays=max(1,Int((w/3.5).rounded()))
                for j in 0...bays {
                    let x=(Float(j)/Float(bays)-0.5)*(w-0.52)
                    mesh.box(V3(x,0,0),V3(0.52,3.02,0.56),color*0.83,.stone)
                    mesh.box(V3(x,1.56,0),V3(0.59,0.10,0.61),lime,.stone)
                }
                for y:Float in [1.24,1.44] {mesh.box(V3(0,y,0),V3(w,0.058,0.06),iron,.metal)}
                if detail {
                    for j in 1..<(bays*14) {
                        let x=(Float(j)/Float(bays*14)-0.5)*(w-0.52)
                        if j%14>1 && j%14<13 {mesh.box(V3(x,1.36,0),V3(0.044,0.50,0.044),iron,.metal)}
                    }
                }
            default:
                guard let model=art[item.name,lod] else {continue}
                // Height is the highest corner of the concrete below the load.
                // A short plinth fills the other corners on a sloped hardstand.
                if item.name != "weighhouse" {
                    mesh.box(V3(0,-0.206,0),V3(size.x+0.02,0.412,size.z+0.02),rgb(0x675f54),.stone)
                }
                mesh.drawModel(model,root,ArtPaint(accent:color))
                if !item.title.isEmpty {
                    // Aim the pendant at the ledger through the open side.
                    mesh.lamps.append(root.at(V3(0.68,2.23,1.37)))
                    mesh.t=root
                    mesh.label(item.title,V3(1.30,2.85,2.239),V2(1.85,0.245),0x071922,0xf0e6cc)
                }
            }
        }
        mesh.t = .identity
    }
    func bayLines() {
        guard detail else {return}
        let works=MeltShop.center
        func stripe(_ from:V2,_ to:V2,_ w:Float,_ tint:Int) {
            guard tile==Tile((from+to)/2) else {return}
            let f=unit(to-from),r=right(f)*(w*0.5)
            let n=max(1,Int(ceil(distance(from,to)*2)))
            func point(_ p:V2)->V3 {v3(p,atlas.contactY(p)+0.022)}
            for i in 0..<n {
                let a=lerp(from,to,Float(i)/Float(n)),b=lerp(from,to,Float(i+1)/Float(n))
                mesh.quad(point(a-r),point(b-r),point(b+r),point(a+r),rgb(tint),.mark,normal:up)
            }
        }
        if distance_squared(works,tile.mid)<sq(135) {
            for side:Float in [-1,1] {
                let x=side*5.38
                for i in 0..<5 {
                    let z=Float(i)*1.72-26.4
                    stripe(works+V2(x,z),works+V2(x+side*0.78,z+0.86),0.16,0xe5ac42)
                }
                for i in 0..<5 {
                    let a:Float=8.1+3.86*Float(i)
                    stripe(works+V2(side*a,-28.72),works+V2(side*a,-23.17),0.142,0xece0bd)
                }
                stripe(works+V2(side*8.08,-28.68),works+V2(side*23.55,-28.68),0.14,0xece0bd)
            }
            for x:Float in [14.38,21.62] {
                stripe(works+V2(x,-33.32),works+V2(x,-30.22),0.146,0xf4bd40)
            }
            stripe(works+V2(14.38,-30.22),works+V2(21.62,-30.22),0.146,0xf4bd40)
        }
        let buyer=atlas.site("buyer")
        if distance_squared(buyer.p,tile.mid)<sq(115) {
            let f=dir(buyer.yaw),r=right(f)
            for side:Float in [-1,1] {
                stripe(buyer.p+f*4.6*side-r*4,buyer.p+f*4.6*side+r*2.4,0.14,0xf2c852)
                stripe(buyer.p+f*4.6*side-r*4,buyer.p+f*2*side-r*4,0.14,0xf2c852)
            }
        }
    }
}
