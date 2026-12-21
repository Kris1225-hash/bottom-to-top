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

extension Canvas {
    func console(_ edit:RadioDesk,_ ui:Panels,_ job:ActiveJob?=nil) {
        let grid=RadioDesk.grid,step=RadioDesk.stride,head=edit.playhead
        let grain=head-floor(head),cursor=Int(head)
        let colours=[coral,lemon,mint,skyBlue]
        let names=edit.notes.field==true ? ["Kick","Iron","Bass","Bronze"]:["Kick","Snare","Bass","Keys"]
        box(0,0,1600,900,0x04111a,0.42)
        panel(171,120,1258,660,18,0x0a1722,0.977)
        panel(204,150,98,94,9,0x162b38)
        let p=V2(253,197)
        disc(p,41,0x050d17);disc(p,15,coral)
        for r:Float in [21,26,31,36] {ring(p,r,1,0x2c4656)}
        let needle=V2(cos(edit.time*3.491),sin(edit.time*3.491))
        line(p+needle*5,p+needle*13,2,tar);disc(p,2,parchment)
        line(p+V2(41,-36),p+V2(26,7),3,parchment)
        text(edit.room.uppercased()+(edit.commission ? "    /    IRON AND BRONZE    /    "+duration(job?.time ?? 0):"    /    AFTER HOURS"),326,158,13,mint,.black,.left,1,2.3)
        text(edit.commission ? "Cut the station ident":"Cut your own track",323,184,42,parchment,.black,.left,1,-1,0.1)
        text("116 BPM     /     4 · 4     /     16 STEPS",1390,157,15,grayText,.mono,.right)
        for i in 0..<16 {
            let on=edit.notes.has(0,i) || edit.notes.has(1,i)
            let x=1118+17*Float(i)
            let past=(cursor-i+16)%16
            let level:Float=(on ? 0.49:0.22)+(past==0 ? (1-grain)*0.51:0.0)
            for k in 0..<6 {
                let c=k>4 ? coral:k>3 ? lemon:mint
                box(x,227-Float(k)*7,13,5,c,Float(k)/6 < level ? 1:0.12)
            }
        }
        box(208,262,1181,1,0x364856)
        text("CHANNEL",212,279,12,grayText,.black,.left,1,1.45)
        for j in 0..<16 {
            let x=grid.x+Float(j)*step.x
            let current=j==cursor
            if current {panel(x,271,step.x,332,5,parchment,0.082)}
            text(String(format:"%02d",j+1),x+29,277,15,current ? parchment:j%4==0 ? mint:grayText,.mono,.center)
            if j%4==0 {box(x+5,299,step.x*4-10,2,mint,0.48)}
            for i in 0..<4 {
                let y=grid.y+Float(i)*step.y,sel=j==edit.x && i==edit.y
                let on=edit.notes.has(i,j),colour=colours[i]
                if sel {panel(x+0.5,y+1,58,70,9,parchment);panel(x+3.5,y+4,52,64,7,tar)}
                panel(x+6,y+7,47,58,5,on ? colour:j%4==0 ? 0x2a414e:0x203440)
                if on {
                    box(x+17,y+50,25,3,tar,0.35)
                    if current {panel(x+6,y+7,47,58,5,parchment,(1-grain)*0.85)}
                } else {disc(V2(x+29.5,y+36),2.8,current ? parchment:0x465f69)}
            }
        }
        for i in 0..<4 {
            let y=grid.y+step.y*Float(i),colour=colours[i]
            let selected=i==edit.y,count=edit.notes[i].nonzeroBitCount
            panel(209,y+7,218,58,5,colour,selected ? 0.15:0.035)
            box(209,y+7,5,58,colour)
            let hits=edit.notes.field==true ? (i==1 ? edit.notes.iron : i==3 ? edit.notes.bronze:nil):nil
            text(names[i],230,y+(hits==nil ? 22:13),22,selected ? colour:parchment,.bold)
            if let take=hits {
                text(String(take.count)+(take.count==1 ? " STRIKE":" STRIKES"),231,y+42,11,colour,.mono)
            }
            let peak=edit.notes.has(i,cursor) ? 1-grain:0
            for j in 0..<8 {
                let h:Float=8+Float(j)*2.5
                box(344+Float(j)*8,y+48-h,5,h,colour,peak>Float(j)/9 ? 1:count>0 ? 0.22:0.06)
            }
        }
        let h=ui.hint("RETURN","Y")
        let call=edit.commission ? "Broadcast ident":edit.paid ? "Update broadcast":"Go on air   +£250"
        let tip=edit.error.isEmpty ? edit.commission ? "Change a step on Iron or Bronze. Keep both sounds playing.":"Flip a step to change the loop. Keep at least two tracks playing.":edit.error
        text(tip,212,651,19,edit.error.isEmpty ? parchment:coral,.bold)
        let change=edit.notes.field==true ? "Use snare and keys":"Use iron and bronze"
        let bonus=edit.commission && !edit.paid ? "First broadcast bonus   +£250":"Find your recording in the car on 95.7 FM."
        text(edit.unlocked && !edit.commission ? ui.hint("Z","R3")+"   "+change+"     /     Your mix on 95.7 FM":bonus,212,684,15,grayText,.bold)
        panel(1116,647,277,58,8,mint)
        text(h+"    "+call,1254,666,17,tar,.black,.center,1,0,0,249)
        box(208,723,1181,1,0x364856)
        let move=ui.hint("WASD / ARROWS","D-PAD")
        let shift=ui.hint("Q / E","LB")+" / "+ui.padName("RB")
        let rotate=ui.padActive ? shift:"Q / E"
        let controls=[(move,"Move"),(ui.hint("SPACE","A"),"Flip step"),(rotate,"Shift track"),
                      (ui.hint("X","X"),"Clear track"),(ui.hint("ESC","B"),"Discard")]
        for (i,item) in controls.enumerated() {
            let x:Float=212+Float(i)*246
            text(item.0,x,742,13,mint,.black)
            text(item.1,x+font.width(item.0,13,.black)+13,741,14,parchment,.bold)
        }
    }
}

extension Game {
    func fieldPoint(_ p:V2) {
        guard mode == .field else {return}
        if p.y>675 && p.y<741 && p.x>1053 && p.x<1515 {fieldInput("return");return}
        guard p.x>=1054 && p.x<=1515 else {return}
        let t=sat((p.x-1087)/392)
        if p.y>373 && p.y<480 {recorder?.bearing=Int((26*t).rounded())-13}
        else if p.y>484 && p.y<578 {recorder?.gain=Int((12*t).rounded())}
        else {return}
        recorder?.feedback=""
    }
}

extension Canvas {
    func fieldPanel(_ tape:FieldRecorder,_ job:ActiveJob,_ ui:Panels) {
        let middle:Float=1283,left:Float=1054,right:Float=1512
        let hot=tape.centered && tape.balanced,level=tape.signal
        let amber=0xf2b845,deep=0x091720,steel=0x465965
        let label=tape.iron ? "Winding wheel":"Cathedral bells"
        let place=tape.iron ? "WHEAL SOUTH":"TRURO"
        panel(1026,81,528,754,23,deep,0.38)
        panel(1020,72,526,754,22,0x1c3541)
        panel(1024,76,518,746,18,0x112534)
        for x:Float in [1040,1526] {
            for y:Float in [92,806] {
                let p=V2(x,y)
                disc(p,5.1,steel)
                line(p+V2(-2.4,2.4),p+V2(2.4,-2.4),1.5,deep)
            }
        }
        text("TIDE FM    /    "+place,left,111,13,amber,.black,.left,1,2)
        text(duration(job.time),right,109,17,job.time<24 ? coral:parchment,.mono,.right)
        text(label,left-2,140,34,parchment,.black,.left,1,-0.67,0.06)
        panel(left-3,194,464,162,12,deep)
        panel(left+2,199,454,152,9,0xe9dfbd)
        let ink=0x23363a,good=0x138368
        let center=V2(middle,338)
        func angleAt(_ f:Float)->Float {(-0.5+(f-0.5)*0.735)*pi}
        func at(_ f:Float,_ radius:Float)->V2 {
            let alpha=angleAt(f)
            return center+V2(cos(alpha),sin(alpha))*radius
        }
        arc(center,112,3,angleAt(0),angleAt(1),ink)
        arc(center,112,9,angleAt(FieldRecorder.floor),angleAt(FieldRecorder.ceiling),good)
        arc(center,112,9,angleAt(0.899),angleAt(1),0xb14130)
        for k in 0...30 {
            let t=Float(k)/30
            line(at(t,106),at(t,k%3==0 ? 94:100),k%3==0 ? 2:1,ink)
        }
        text("INPUT",1082,222,12,ink,.black,.left,1,1.7)
        text("VU",1479,218,19,ink,.black,.right,1,-0.5,0.09)
        text("LOW",1082,289,12,ink,.bold)
        text("CLIP",1482,289,12,0xa83327,.black,.right)
        line(center,at(sat(level),123),3.1,0xad2f1c)
        disc(center,9,ink);disc(center,4,0x65766c)
        let bearingLabel=(tape.bearing>0 ? "+":"")+String(tape.bearing*5)+"º"
        func rail(_ name:String,_ instruction:String,_ value:String,_ y:Float,_ count:Int,_ selection:Int,_ valid:Bool,_ target:Float?) {
            text(name,left,y,14,parchment,.black,.left,1,1.4)
            text(instruction,middle,y,14,grayText,.bold,.center)
            text(value,right,y-2,17,valid ? mint:amber,.mono,.right)
            let lineY=y+48
            box(1087,lineY-1.5,392,3,steel)
            if let mark=target {
                let x=1087+392*mark
                panel(max(1071,x-22),lineY-10,44,20,3,mint,0.35)
            }
            for k in 0...count {
                let h:Float=k%(count==12 ? 3:13)==0 ? 8:4
                box(1086+Float(k)*392/Float(count),lineY-h,2,h*2,grayText,0.84)
            }
            let x=1087+Float(selection)*392/Float(count)
            panel(x-6,lineY-14,12,28,4,valid ? mint:amber)
            box(x-1,lineY-8,2,16,deep)
            disc(V2(1062,lineY),5,valid ? mint:amber)
            disc(V2(1505,lineY),5,valid ? mint:amber)
        }
        rail("AIM",ui.hint("A  /  D","←   D-PAD   →"),bearingLabel,387,26,tape.bearing+13,tape.centered,tape.aim/(26*FieldRecorder.increment)+0.5)
        rail("GAIN",ui.hint("W  /  S","↑   D-PAD   ↓"),String(tape.gain)+" / 12",489,12,tape.gain,tape.balanced,nil)
        box(left,575,458,1,steel)
        let feedback=tape.feedback.isEmpty ? tape.guidance:tape.feedback
        text(feedback,left,598,19,tape.feedback.isEmpty ? hot ? mint:parchment:coral,.bold,.left,1,0,0,458)
        text("SPOILED    "+String(job.spoiled ?? 0)+" / 3",left,636,12,grayText,.mono)
        text("TAKES SAVED    "+String((job.bits&3).nonzeroBitCount)+" / 2",right,636,12,grayText,.mono,.right)
        if tape.rolling {
            panel(left,677,458,62,8,deep)
            for k in tape.peaks.indices {
                let peak=tape.peaks[k]
                let h:Float=min(23,3+peak*22)
                let color=peak>0 ? (tape.faults&(1<<k)==0 ? mint:coral):steel
                box(1065+Float(k)*5.9,708-h,3.6,h*2,color)
            }
            disc(V2(1402,708),6,coral)
            text(String(format:"%.1f s",max(0,FieldRecorder.duration-tape.elapsed)),1491,699,17,parchment,.mono,.right)
        } else {
            panel(left,677,458,62,8,hot ? mint:amber)
            disc(V2(1127,708),7.5,0x992c20)
            text(ui.hint("SPACE","A")+"    Record 3 seconds",1300,697,18,tar,.black,.center,1,0.1,0,289)
        }
        text("Keep aim and level green.",left,770,15,grayText,.bold)
        text(ui.hint("ESC","B")+"   Pack up",right,770,15,parchment,.bold,.right)
    }
}
