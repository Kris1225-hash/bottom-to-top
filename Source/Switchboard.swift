import Foundation
import simd

extension Canvas {
    func circuit(_ board:Relay,_ j:ActiveJob,_ ui:Panels) {
        let seconds=ui.seconds
        box(0,0,1600,900,0x061421,0.6)
        panel(252,129,1096,642,22,tar,0.98)
        let west=board.id=="gridWest",active=board.active,solved=board.complete
        let accent=solved ? lemon:mint
        let pulse=0.8+sin(seconds*5)*0.18
        panel(296,175,116,32,4,accent)
        text(west ? "V5   /   01":"V7   /   02",354,184,14,tar,.black,.center,1,1.4)
        text("GRID FAILURE     /     TIDE FM",430,184,13,mint,.bold,.left,1,2)
        text(west ? "West relay":"East relay",293,243,44,parchment,.black,.left,1,-1,0.12)
        paragraph("Rotate the tiles. Connect IN to OUT through every wire, then test the circuit.",298,323,17,408,parchment)
        let n=3-(j.fuses ?? 0)
        text("SPARE FUSES",300,455,12,grayText,.black,.left,1,1.7)
        for i in 0..<3 {
            let x:Float=300+Float(i)*50
            let col=i<n ? lemon:0x4d3f3c
            panel(x,484,39,14,3,col)
            box(x+7,482,3,18,tar);box(x+29,482,3,18,tar)
        }
        text(duration(j.time),663,459,28,j.time<33 ? coral:lemon,.mono,.right)
        text("JOB TIME LEFT",663,499,11,grayText,.black,.right,1,1.35)
        let status=board.feedback>0 ? "Open circuit. Fuse blown.":solved ? "Signal locked. Test to finish.":"Track the live green wire."
        let color=board.feedback>0 ? coral:accent
        panel(297,552,401,60,6,color,0.12)
        disc(V2(321,582),5,color,pulse)
        text(status,343,572,16,color,.bold,.left,1,0,0,336)
        let origin=V2(886,286)
        let pitch:Float=129
        panel(799,195,435,435,14,0x08141e)
        func pos(_ k:Int)->V2 {origin+V2(Float(k%3),Float(k/3))*pitch}
        let entry=pos(board.entry),end=pos(board.output)
        line(entry-V2(122,0),entry,10,mint)
        line(end,end+V2(127,0),10,solved ? lemon:grayText)
        disc(entry-V2(122,0),9,mint,pulse)
        disc(end+V2(127,0),9,solved ? lemon:grayText,solved ? pulse:1)
        text("IN",763,entry.y-33,13,mint,.black,.center,1,1.6)
        text("OUT",1273,end.y-33,13,solved ? lemon:grayText,.black,.center,1,1.6)
        for i in board.masks.indices {
            let m=board.masks[i],p=pos(i),live=active&(1<<i) != 0,selected=board.selected==i
            if selected {panel(p.x-62,p.y-62,124,124,9,lemon)}
            panel(p.x-58,p.y-58,116,116,7,m==0 ? 0x12202a:live ? 0x134439:selected ? 0x354a54:0x21323d)
            if m==0 {
                for j in -1...1 {let off=Float(j)*15;line(p+V2(-22+off,22+off),p+V2(22+off,-22+off),4,0x314653)}
                continue
            }
            let c=live ? mint:parchment
            for k in 0..<4 where m&(1<<k) != 0 {
                let v=V2(Float(Relay.steps[k].x),Float(Relay.steps[k].y))
                line(p,p+v*59,11,c)
                disc(p+v*52,7,c)
            }
            disc(p,17,c);disc(p,10,tar)
            if live {disc(p,6,c,pulse)}
            if selected {disc(p-V2(44,44),4,lemon)}
        }
        box(293,664,1009,1,0x37505a)
        let turn=ui.padActive ? ui.legend("LB / RB"):"Q E"
        let guide=ui.hint("WASD","D-PAD")+"   Move         "+turn+"   Rotate         "+ui.hint("SPACE","A")+"   Test         "+ui.hint("ESC","B")+"   Step away"
        text(guide,799,701,17,parchment,.bold,.center,1,0.45,0,1024)
    }
}
