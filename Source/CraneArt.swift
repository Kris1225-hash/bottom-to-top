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
