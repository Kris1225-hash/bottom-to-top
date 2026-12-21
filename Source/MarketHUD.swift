import Foundation
import simd

extension Canvas {
    private func sleeveDisc(_ p:V2,_ size:Float,_ tint:Int) {
        disc(p,size,0x171821,1,54)
        for t in 1...4 {
            let radius=size*(0.39+Float(t)*0.119)
            arc(p,radius,size*0.027,-1.26,-0.27,0x484754,0.97,steps:15)
            arc(p,radius,size*0.027,1.88,2.87,0x484754,0.97,steps:15)
        }
        disc(p,size*0.315,tint)
        disc(p,size*0.079,0x201f2b)
    }
    func marketChoice(_ g:Game,_ ui:Panels) {
        let extra=g.marketRoute
        let tint=extra ? lemon:mint
        let contract=contracts[Pressing.contract]
        panel(263,151,1074,596,22,tar,0.987)
        box(309,198,5,24,orange)
        text("FINN   /   TRURO   /   NIGHT SHIFT",330,201,15,orange,.black,.left,1,1.6)
        text("BORROWED TIME",306,254,53,parchment,.black,.left,1,-1.52,0.09)
        text("The books name the culprits. A record puts them in the room.",313,337,22,parchment,.bold)
        for i in 0...1 {
            let x=Float(i)*496+309
            let selected=i==(extra ? 1:0)
            let c=i==1 ? lemon:mint
            let pale=selected ? tar:parchment
            panel(x,401,486,229,13,selected ? c:0x22303b)
            text(i==1 ? "THE ACETATE":"THE LEDGERS",x+24,428,26,pale,.black,.left,1,-0.57,0.043)
            let time=i==1 ? Pressing.duration:contract.seconds
            let pay=contract.payment+(i==1 ? Pressing.extra:0)
            text(money(pay)+"    /    "+duration(time),x+24,477,21,selected ? tar:c,.black)
            let words=i==1 ? "Find the clockmaker. Cue three cuts at Flip Side. Lose two patrols.":
                              "Take the books to the lock-up beyond Bodmin. Shake one patrol."
            paragraph(words,x+24,520,17.6,438,pale,.bold)
        }
        sleeveDisc(V2(1217,263),71,orange)
        box(311,658,978,1,0x425561)
        let axis=ui.padActive ? "←   →":"A   D"
        text(axis+"     Choose route",314,690,18,parchment,.black)
        text(ui.hint("ESC","B")+"     Leave",809,690,17,grayText,.bold,.center)
        text(ui.hint("E","A")+"     Accept",1286,690,19,tint,.black,.right)
    }
    func sleeveBoard(_ g:Game,_ ui:Panels,_ d:Pressing,_ view:Viewpoint) {
        let ink=0x19232c,cream=0xffedcc,apricot=0xff9357
        let active=d.ready && d.aligned,hit=d.caught,down=d.cooldown>0
        let good=down ? d.strike:hit
        let tint=good ? mint:down ? coral:lemon
        let status:String
        if down {status=d.strike ? (d.hits==3 ? "ALL THREE CUTS":"GOT IT"):"SCRATCH"}
        else if !d.armSet {status="CUEING"}
        else if !d.aligned {status="CHANGE BAND"}
        else if hit {status="DROP NOW"}
        else {status="WAIT FOR GOLD"}
        // Draw a card beside the physical deck. The cue marks themselves
        // are geometry in the world and follow the spinning record.
        panel(49,63,391,648,14,0x060913,0.63)
        panel(42,54,391,648,14,cream)
        box(42,120,391,127,0xb9353c)
        text("FLIP SIDE   /   04",69,80,15,ink,.black,.left,1,1.48)
        text("33 1/3",404,77,17,ink,.black,.right)
        text(g.state.practice==nil ? "THE ACETATE":"TEST PRESSING",69,144,31,cream,.black,.left,1,-0.92,0.038,335)
        text(g.state.practice==nil ? "VOSS   /   ONE COPY":"PRACTICE   /   NO FEE",70,199,13,0xffd5a9,.black,.left,1,1.44)
        text("CUE SHEET",70,273,14,ink,.black,.left,1,1.25)
        text("\(d.hits) / 3",402,270,17,ink,.black,.right)
        for (i,slot) in d.order.enumerated() {
            let y=Float(i)*57+306
            let chosen=i==d.hits,complete=i<d.hits
            if chosen {panel(62,y,351,50,6,ink)}
            let col=chosen ? cream:complete ? 0x22675e:0x6b5343
            text("0\(i+1)",74,y+14,16,col,.black)
            text(Pressing.names[slot],128,y+10,22,col,.black,.left,1,0,0.035)
            if complete {
                let p=V2(375,y+26)
                line(p+V2(-8,-1),p+V2(-1,6),3.5,col)
                line(p+V2(-1,6),p+V2(13,-8),3.5,col)
            } else if chosen {
                text("NEXT",393,y+16,13,apricot,.black,.right,1,1.26)
            }
        }
        box(68,496,337,1.4,0xc7a988)
        text("SCRATCHES",70,518,14,ink,.black,.left,1,0.63)
        for i in 0..<3 {disc(V2(337+Float(i)*27,526),8.5,i<d.scratches ? 0xb9353c:0xd8bc9c)}
        let danger=g.state.practice==nil ? "Three scratches ruin the original.":"Three scratches end this take."
        paragraph("Choose the next band. Drop the needle as gold passes under it. "+danger,70,562,16,330,ink,.bold)
        panel(1217,54,337,82,10,tar,0.94)
        text(g.state.job.map{duration($0.time)} ?? "LIVE",1243,77,27,cream,.black)
        text(g.state.job==nil ? "TRURO":"NIGHT SHIFT",1529,83,14,grayText,.black,.right,1,1)
        panel(592,658,644,98,13,tar,0.95)
        let step=Float(644)/3
        for (i,name) in Pressing.names.enumerated() {
            let x=Float(i)*step+592
            let on=d.selection==i
            text(name,x+step/2,676,17,on ? parchment:grayText,.black,.center,1,1)
            if on {box(x+27,704,step-54,3.5,active ? tint:apricot)}
        }
        text(status,914,721,19,tint,.black,.center,1,1.25)
        let arrow=ui.padActive ? "←   →":"A   D"
        panel(42,787,1512,70,12,tar,0.96)
        text(arrow+"     Band",73,812,18,parchment,.black)
        text(ui.hint("E","A")+"     Drop needle",800,810,21,hit ? mint:lemon,.black,.center)
        text(ui.hint("F","Y")+"    Step back",1528,812,18,parchment,.bold,.right)
        let tip=PickupArm.contact(d.arm)
        let p=v3(Trader.recordfair.point(1.12+tip.x,tip.y),Coinage.level+1.129+(1-d.drop)*0.049)
        if let anchor=view.project(p) {
            let at=V2(800*(1+anchor.x),450*(1-anchor.y))
            arc(at,22,3.2,-0.42,pi*1.52,tint,0.98,steps:32)
            line(at+V2(-36,0),at+V2(-15,0),3.4,tint)
            line(at+V2(15,0),at+V2(36,0),3.4,tint)
        }
    }
}
