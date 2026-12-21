import Foundation
import simd

extension Canvas {
    func gridPlan(_ course:GridCourse) {
        // The grid is drawn directly from the lane samples used by the
        // timing line. One dot per gate, two shades for the loops.
        panel(284,146,422,607,12,0x15353a)
        func place(_ p:V2)->V2 {V2(495,452)+(p-V2(5430,8620))*V2(0.50,-0.48)}
        for i in -1...1 {
            let x=495+Float(i)*120
            line(V2(x,220),V2(x,686),5,0x436464)
            text("V"+String(6+i),x,196,12,mint,.black,.center,1,1)
        }
        for i in -2...2 {
            let y=452+Float(i)*100.8
            line(V2(342,y),V2(648,y),5,0x436464)
            text("H"+String(i+6),315,y-6,12,mint,.black,.center,1,1)
        }
        for i in stride(from:0,to:course.trace.count-1,by:3) {
            let a=place(course.trace[i]),b=place(course.trace[min(i+3,course.trace.count-1)])
            let v=unit(b-a)
            let tint=Float(i)*3<course.distances[7]+76 ? lemon:mint
            line(a-v,b+v,4.4,tint)
        }
        // Give each straight a small arrow. The overlap in the centre
        // leaves and arrives from different arms on the two courses.
        for i in 0..<course.calls.count {
            let prior:Float=i==0 ? 0:course.calls[i-1].depart
            let mid=Int((course.calls[i].enter+prior)/6)
            let d=course.trace[mid+2]-course.trace[mid-2]
            let p=place(course.trace[mid])
            compass(p,10.3,yawOf(d),tar)
            compass(p,7.3,yawOf(d),i<=7 ? lemon:mint)
        }
        for i in 0..<GridCourse.count {
            let p=place(course.centres[i])
            disc(p,18.4,0x15353a)
            disc(p,14.7,i<8 ? lemon:mint)
            text(String(i+1),p.x,p.y-6.5,12.6,tar,.black,.center)
        }
        let start=place(course.start.p)
        box(start.x-15,start.y-6,30,13,parchment)
        for j in 0..<5 {box(start.x-15+Float(j)*6,start.y-6+Float(j%2)*6.5,6,6.5,tar)}
        text("V6    /    NORTHBOUND",495,710,12,parchment,.black,.center,1,1.8)
    }
    func gridBook(_ g:Game,_ ui:Panels,_ result:GridResult?=nil,_ pay:Int=0) {
        let east=result?.lap.east ?? g.startEast
        let course=g.catalog.course(east)
        let rival=g.state.rival(east)
        let best=g.state.gridBest(east)
        let target=best != nil ? "YOUR BEST":"KIT’S TIME"
        let j=contracts[GridCourse.job]
        let name=result?.lap.model.name ?? g.state.car?.model.name ?? ""
        panel(253,115,1094,669,22,tar,0.98)
        gridPlan(course)
        text("MILTON KEYNES    /    SPLIT CLUB",745,163,13,mint,.black,.left,1,1.73)
        for k in 0...3 {box(1235+Float(k)*18,152,12,32,[mint,parchment,orange,lemon][k],1,8)}
        text("GRID FIFTEEN",739,207,55,parchment,.black,.left,1,-1.05,0.12,555)
        let distance=String(format:"%.2f KM",course.length/1000)
        text(distance+"    /    "+name.uppercased()+"    /    "+(result==nil ? "1 LAP":course.title.uppercased()),745,286,13,grayText,.black,.left,1,1.42,0,550)
        if let result {
            let lap=result.lap
            let badge=lap.medal=="Gold" ? lemon:lap.medal=="Silver" ? 0xc6d9e6:0xee9656
            box(745,332,550,1,grayText,0.45)
            text(lap.medal.uppercased()+"    /    "+(result.best ? "PERSONAL BEST":"LAP COMPLETE"),744,359,15,badge,.black,.left,1,1.55)
            text(GridLap.clock(lap.elapsed),736,407,64,parchment,.black,.left,1,-1,0.072)
            text("+"+money(pay),1297,439,27,mint,.black,.right)
            text("GHOST",744,511,12,grayText,.black,.left,1,1.27)
            let against=result.oldTime==nil ? "KIT":"PREVIOUS BEST"
            text(against+"    /    "+(result.ghostTime.map(GridLap.clock) ?? "—"),744,542,17,parchment,.black,.left,1,0.56)
            if let delta=result.margin {
                text(GridLap.difference(delta)+" s",1297,538,20,delta<=0 ? mint:orange,.mono,.right)
            }
            box(745,588,550,1,grayText,0.45)
            text(result.best ? "Your line is the new ghost on this course.":"Your fastest ghost stays on this course.",745,617,17,mint,.bold)
            text("Stop under the arch to run either loop again.",745,652,16,grayText,.plain)
            text(ui.hint("E","A")+"    Back to V6",745,725,16,parchment,.black)
        } else {
            for i in 0...1 {
                let x=745+Float(i)*280
                let selected=east==(i==1)
                panel(x,330,270,63,7,selected ? lemon:0x24363f)
                text(i==0 ? "←   WEST FIRST":"EAST FIRST   →",x+135,351,18,selected ? tar:parchment,.black,.center,1,0.42,0.04)
            }
            text("Pass all 15 beams clockwise in this car.",745,425,19,parchment,.bold)
            text("Cross H6 twice. Only the first pass counts.",745,462,18,parchment,.plain)
            text("Finish northbound under the arch before 7:30.",745,497,18,parchment,.plain)
            box(745,549,550,1,grayText,0.4)
            for (i,spec) in [("GOLD",GridLap.clock(GridLap.gold(east)),lemon),
                            ("SILVER",GridLap.clock(GridLap.silver(east)),parchment),
                            (target,rival.map{GridLap.clock($0.elapsed)} ?? "—",mint)].enumerated() {
                let x=745+Float(i)*184
                text(spec.0,x,579,12,spec.2,.black,.left,1,1.4)
                text(spec.1,x,608,22,parchment,.mono)
            }
            text(money(j.payment)+"   +   medal and record bonuses",745,660,16,mint,.bold)
            text(ui.hint("E","A")+"   Race",745,725,15,lemon,.black)
            text(ui.hint("A  D","←  →")+"   Course",1000,725,15,parchment,.black,.center)
            text(ui.hint("ESC","B")+"   Leave",1297,725,15,grayText,.bold,.right)
        }
    }
    func gridHUD(_ g:Game,_ lap:GridLap,_ mounted:Bool) {
        let card=v.count
        let s=g.state,nav=g.nav
        let count=lap.marks.count
        let course=g.catalog.course(lap.east)
        let remaining=Double(contracts[GridCourse.job].seconds)-lap.elapsed
        let deadline=remaining<45
        let ghost=s.rival(lap.east),pb=s.gridBest(lap.east) != nil
        let lost=nav.choice.hasPrefix("missed/")
        panel(38,36,378,152,11,tar,0.92)
        text("GRID FIFTEEN    /    "+course.title.uppercased(),60,53,12,lemon,.black,.left,1,1.2)
        text(GridLap.clock(lap.elapsed),58,83,31,parchment,.mono)
        text(deadline ? "TIME LEFT":"GATES",393,79,10,grayText,.black,.right,1,1)
        text(deadline ? duration(Float(remaining)):"\(count) / 15",393,100,15,deadline ? coral:mint,.black,.right)
        for i in 0..<15 {
            box(59+Float(i)*22.5,132,19,6,i<count ? mint:i==count ? lemon:0x3d525a,1,1)
        }
        let label=pb ? "PERSONAL BEST":"KIT  /  VESPER S"
        if let ghost {
            text(label,60,156,12,mint,.black,.left,1,0.68)
            if let split=lap.marks.last {
                let delta=split-ghost.marks[count-1]
                text(GridLap.difference(delta)+" s",393,153,15,delta<=0 ? mint:orange,.mono,.right)
            } else {text(GridLap.clock(ghost.elapsed),393,154,14,parchment,.mono,.right)}
        }
        let q=V2(83,243)
        panel(38,198,378,91,10,tar,0.93)
        if lost {
            ring(q,21,3,orange)
            text("!",q.x,q.y-12,23,orange,.black,.center)
            text("Rejoin the course",129,217,19,orange,.black)
            text(course.gates[count].title+"    /    CLOCKWISE",130,255,11.5,parchment,.black)
        } else if !nav.tip.isEmpty {
            ring(q,16,3.8,0x4a636a)
            line(q+V2(0,16),q+V2(0,29),4.6,lemon)
            let angle=nav.turn*pi/2
            let v=V2(sin(angle),-cos(angle))
            arc(q,16,4.6,pi/2,pi*1.5+angle,lemon,steps:30)
            line(q+v*16,q+v*26,4.6,lemon)
            compass(q+v*26,7.5,angle,lemon)
            text(nav.tip,128,216,19,parchment,.black)
            if nav.next>3 {text(metric(nav.next),395,220,14,lemon,.mono,.right)}
            text(nav.code,129,253,13,mint,.black,.left,1,0.84)
        } else {
            compass(q,19,0,lemon)
            text("Finish straight",128,216,19,parchment,.black)
            text("V6    /    CROSS THE LINE",129,253,13,mint,.black,.left,1,0.76)
        }
        if mounted {seatCard(card,289)}
        if lap.elapsed<1.15 {
            let go=lap.elapsed>=0
            let tint=go ? mint:lemon
            let alpha=1-ease(0.85,1.15,Float(lap.elapsed))
            let p=V2(800,228)
            disc(p,63,tar,0.83*alpha,64)
            let part=go ? 1:1-Float((-lap.elapsed).truncatingRemainder(dividingBy:1))
            arc(p,60,5,-pi/2,-pi/2+tau*part,tint,alpha,steps:64)
            text(go ? "GO":String(Int(ceil(-lap.elapsed))),798,206,44,tint,.black,.center,alpha,-0.9,0.06)
        } else if let split=lap.marks.last,lap.elapsed-split<2.1 {
            let alpha=1-ease(1.5,2.1,Float(lap.elapsed-split))
            let delta=ghost.map{split-$0.marks[count-1]}
            let color=(delta ?? 0)<=0 ? mint:lemon
            panel(642,85,316,65,7,tar,0.88*alpha)
            text(course.gates[count-1].title,660,99,12,grayText,.black,.left,alpha,0.66)
            text(GridLap.clock(split),660,121,15,parchment,.mono,.left,alpha)
            text(delta.map{GridLap.difference($0)} ?? "✓",939,106,23,color,.black,.right,alpha,0,0.08)
        }
    }
}
