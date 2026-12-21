import Foundation
import simd

extension Canvas {
    func towStatus(_ g:Game,_ t:Tail,_ ordinary:String,_ ui:Panels)->String {
        switch t.step {
        case .follow:
            guard let truck=g.transporter else {return ordinary}
            let gap=distance(truck.p,g.state.pos)
            let reading=Int(gap.rounded())
            if t.warning != nil {return "\(reading) M    /    \(Int(100*sat(t.exposure)))%    /    \(t.signal>0 ? "LOSING SIGNAL":"EXPOSURE")"}
            return "\(reading) M    /    VANE RECOVERY    /    BT 06 TOP"
        case .choose:return ui.hint("G","→")+"  Switch   /   Paper left, winch right   /   +£900"
        case .lower:return "Catches   \(t.locks)/2     /     Strikes   \(t.misses)/3"
        case .deliver where g.needsDouble:return "Return to the double   /   BT 06 TOP"
        case .deliver where g.state.law.level>0:return t.diversion<2 ? ordinary+"    /    "+ui.hint("G","→")+" Switch":"Lose them before you deliver"
        case .deliver where g.state.car?.id != Vane.clone:
            return "Walk over to Bev with the keys"
        default:return ordinary
        }
    }
    func towGauge(_ g:Game,_ t:Tail,_ ui:Panels){
        if t.step == .follow,let truck=g.transporter {
            let gap=distance(truck.p,g.state.pos)
            let stress=sat(t.exposure)
            let colour=t.warning==nil ? mint:stress<0.6 ? lemon:coral
            let x:Float=640,y:Float=660
            panel(x,y,320,54,9,tar,0.89)
            text(t.warning==nil ? "FOLLOW":"WATCH THE GAP",x+17,y+10,12,colour,.black,.left,1,0.76)
            text(String(Int(gap.rounded()))+" m",x+303,y+10,14,parchment,.mono,.right)
            let band:Float=285/152
            box(x+17,y+34,285,6,0x733739)
            box(x+17+band*18,y+34,band*92,6,0x208777)
            for d:Float in [18,110] {box(x+16+band*d,y+31,2,12,mint)}
            disc(V2(x+17+min(152,gap)*band,y+37),6.8,tar)
            disc(V2(x+17+min(152,gap)*band,y+37),4.8,colour)
            if stress>0 {box(x+17,y+47,285*stress,2,coral)}
        } else if t.step == .lower {
            let x:Float=565,y:Float=659
            panel(x,y,470,107,11,tar,0.94)
            let waiting=t.latched
            let tint=waiting ? (t.inBand ? mint:lemon):mint
            let title=waiting ? ui.hint("E","A")+"    RELEASE IN GREEN":t.payout<1.3 ? "EXTENDING RAMPS":t.locks==2 ? "LOWERING THE MIDGE":"PAYING OUT"
            text(title,x+21,y+15,17,tint,.black,.left,1,0.6)
            text("\(t.locks) / 2",x+449,y+14,17,parchment,.mono,.right)
            box(x+22,y+49,426,14,0x36414a)
            if waiting {
                box(x+22+426*(t.sweet-0.155),y+49,426*0.31,14,0x249b75)
                for i in 1..<21 {box(x+22+Float(i)*21.3,y+49,1,i%5==0 ? 9:4,parchment,0.42)}
                box(x+19+426*t.needle,y+42,6,28,tint)
            } else {box(x+22,y+49,426*sat(t.payout/7.35),14,mint)}
            text("VANE   /   RECOVERY",x+22,y+79,12,grayText,.black,.left,1,1.2)
            text("RATCHET",x+327,y+79,12,grayText,.bold)
            for i in 0..<3 {box(x+390+Float(i)*21,y+80,15,11,i<t.misses ? coral:mint)}
        }
    }
}

extension Canvas {
    private func disposalSheet(_ x:Float,_ y:Float) {
        // Carbon paper with the blue edge of the next sheet still visible,
        // feed holes, a depot date wheel and the duplicate signature line.
        let w:Float=490,h:Float=458
        let ink=0x183352,stamp=0x983836,stock=0xf6eed5
        box(x+10,y+12,w,h,0x081522,0.60)
        box(x+5,y+7,w,h,0x70aeb9)
        box(x,y,w,h,stock)
        for i in 0..<16 {
            let cy=y+13+Float(i)*28.65
            for a:Float in [x+12,x+w-12] {disc(V2(a,cy),4.5,0x788d8e,0.85)}
            box(x+24,cy-6,1,13,ink,0.22)
            box(x+w-24,cy-6,1,13,ink,0.22)
        }
        let l=x+41,r=x+w-41
        box(l,y+30,49,46,ink)
        for n in 0..<3 {
            let a=l+6+Float(n)*2,b=y+39+Float(n)*9
            line(V2(a,b),V2(l+24,b+9),4,stock)
            line(V2(l+24,b+9),V2(l+42-Float(n)*2,b),4,stock)
        }
        text("VANE",l+63,y+26,32,ink,.black,.left,1,-0.9)
        text("RECOVERY   LTD",l+64,y+62,11,ink,.black,.left,1,1.1)
        text("COPY  02",r,y+32,16,ink,.mono,.right)
        text("NO  04026",r,y+58,14,stamp,.mono,.right)
        box(l,y+95,r-l,3,ink)
        text("DECLARATION OF DESTRUCTION",l,y+110,19.5,ink,.black,.left,1,0.18,0,r-l)
        let labels=["REGISTRATION","VEHICLE","DESTINATION","DECLARED BY"]
        let marks=["BT 06 TOP","MIDGE GT  /  RED","BLACKBIRD SALVAGE","B. MORROW"]
        for i in 0..<4 {
            let v=y+151+Float(i)*42
            box(l,v,r-l,1,ink,0.56)
            text(labels[i],l,v+14,11.6,ink,.black,.left,0.86,0.33,0,119)
            text(marks[i],l+141,v+11,17.4,ink,.mono,.left,1,0,0,263)
        }
        box(l,y+319,r-l,1,ink,0.54)
        box(l+129,y+151,1,168,ink,0.42)
        text("SIGNATURE",l,y+335,11.6,ink,.black,.left,0.84,1.1)
        // The same looping B is pressed through both sheets.
        let strokes:[V2]=[V2(3,32),V2(30,0),V2(27,31),V2(14,36),V2(6,28),V2(31,9),V2(50,2),V2(55,8),V2(39,18),V2(29,19),V2(56,15),V2(63,19),V2(47,32),V2(28,32),V2(63,27),V2(75,17),V2(73,25),V2(89,14),V2(86,26),V2(104,20),V2(127,5),V2(111,27),V2(147,7),V2(136,26),V2(185,16)]
        for i in 1..<strokes.count {
            let o=V2(l+6,y+355)
            line(strokes[i-1]+o,strokes[i]+o,2.3,0x224378,0.77)
        }
        box(l,y+397,223,1,ink)
        let mid=r-73
        box(mid-72,y+350,144,40,stamp,0.09)
        box(mid-71,y+350,142,3,stamp)
        box(mid-71,y+387,142,3,stamp)
        for a:Float in [-72,70] {box(mid+a,y+350,2.6,40,stamp)}
        text("CRUSHED",mid,y+357,20.6,stamp,.black,.center,0.91,0.62,0,124)
        text("YARD   /   14     •     ACCOUNTS COPY",l,y+421,11.4,ink,.mono)
    }

    func carbonCopy(_ ui:Panels,_ page:Int) {
        let line=Vane.slipText[page]
        box(0,0,1600,54,0x081018)
        box(0,840,1600,60,0x081018)
        text("DOUBLE PARKED",55,17,15.6,lemon,.black,.left,1,1.1,0,206)
        text("THE CARBON COPY    /    MILTON KEYNES",295,18,14.6,parchment,.bold,.left,0.89,0.9)
        text("CLOCK PAUSED",1544,18,14,mint,.black,.right,1,1.22)
        if page==0 || page==4 {disposalSheet(95,118)}
        let x:Float=235,y:Float=641
        panel(x,y,1130,157,14,tar,0.95)
        airPortrait(line.voice,x+16,y+15,127)
        let color=line.voice=="bev" ? lemon:mint
        text(line.name+"    /    "+(line.voice=="bev" ? "BLACKBIRD SALVAGE":"AT THE LORRY"),x+169,y+20,15.8,color,.black,.left,1,1.28)
        _=airText(line.words,x+169,y+55,912,91,23.6,parchment,.bold,1.4)
        for i in 0..<Vane.slipText.count {
            box(x+969+Float(i)*27,y+27,21,4,i<=page ? color:0x42535c)
        }
        let last=page+1==Vane.slipText.count
        if !last {text(ui.hint("F","Y")+"     Skip scene",55,859,16.8,grayText,.bold)}
        text(ui.hint("E","A")+(last ? "     Back to the yard":"     Next"),1544,857,18.2,lemon,.black,.right)
    }
}
