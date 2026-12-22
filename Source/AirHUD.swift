import Foundation
import simd

// Movable-type dialogue, cut into the same 1600 × 900 surface as the
// route book. Wrap whole words before scaling a single unusually long row.
extension Canvas {
    func airText(_ words:String,_ x:Float,_ y:Float,_ width:Float,_ height:Float,_ size:Float,
                 _ color:Int=parchment,_ face:Face = .bold,_ pitch:Float=1.59) -> Float {
        let units=words.split(separator:" ")
        var rows=[String](),cap=size
        while true {
            var line="",used:Float=0
            rows.removeAll(keepingCapacity:true)
            let gap=font.width(" ",cap,face)
            for word in units {
                let value=String(word)
                let w=font.width(value,cap,face)
                if used>0 && used+gap+w>width {
                    rows.append(line);used=0;line=""
                }
                if used>0 {line+=" ";used+=gap}
                line+=value;used+=w
            }
            if used>0 {rows.append(line)}
            if cap*(1+Float(max(0,rows.count-1))*pitch)<=height || cap<=12 {break}
            cap-=0.5
        }
        for (i,row) in rows.enumerated() {
            text(row,x,y+cap*Float(i)*pitch,cap,color,face,.left,1,0,0,width)
        }
        return cap*(1+Float(max(0,rows.count-1))*pitch)
    }
    func dialBars(_ x:Float,_ y:Float,_ w:Float,_ h:Float,_ key:Int,_ color:Int,_ beat:Float) {
        let count=max(5,Int(w/6.8)),dx=w/Float(count)
        for i in 0..<count {
            let u=Float(i+key*3)
            let gain=abs(sin(u*0.973+beat*4)*cos(u*0.27-beat*1.7))
            let a=max(3,h*(0.09+gain*0.91))
            box(x+Float(i)*dx,y-a*0.5,dx*0.63,a,color)
        }
    }
    func airBrief(_ g:Game,_ ui:Panels,_ contract:Contract?) {
        guard let scene=g.conversation else {return}
        let id=contract?.id ?? -1
        let choice=g.airChoice,tint=contract?.tint ?? lemon
        let ink=0x0d1b26
        let extra=id==Pressing.contract && g.marketRoute
        let amount=(contract?.payment ?? 0)+(extra ? Pressing.extra:id==BusShift.job && g.viaWicker ? 470:0)
        let left:Float=203,top:Float=127,side:Float=334
        let x:Float=582,w:Float=801
        let phase=ui.seconds
        let city=contract?.zone ?? g.world.area(g.state.pos).uppercased()
        box(185,111,1263,716,0x02080b,0.62,13)
        panel(169,93,1263,716,13,ink,0.993)
        // The left half is a printed contact card. The same colour and
        // silhouette reappear in the smaller radio captions on the road.
        box(193,117,354,584,0xf6e6bd)
        // His printed portrait would give the tub away before the first lift.
        let voice=id==SaleRoom.job && g.state.lotBook==nil ? "tape":scene.first.voice
        airPortrait(voice,left,top,side,phase)
        for corner in [V2(left+19,top+side-21),V2(left+side-21,top+20)] {
            ring(corner,8,2,parchment,0.78,16)
            line(corner-V2(11,0),corner+V2(11,0),1.5,parchment)
            line(corner-V2(0,11),corner+V2(0,11),1.5,parchment)
        }
        text(scene.first.name,212,482,47,ink,.black,.left,1,-1.39,0.107,305)
        let sender=contract?.sender.components(separatedBy:" / ").last ?? "WICK    /    REVERSE CHARGE"
        text(sender,215,552,13.2,ink,.black,.left,1,1.55,0,305)
        box(215,588,308,1.5,ink,0.47)
        dialBars(215,625,304,41,id+1,ink,phase)
        text(id<0 ? "PERSONAL CALL":"HARD SHOULDER FM",215,667,11.7,ink,.black,.left,1,1.53,0,208)
        text(id<0 ? "01":String(format:"HS %02d",id+1),522,666,13,ink,.mono,.right)
        box(x,130,7,19,tint)
        text(city,x+21,133,13.7,tint,.black,.left,1,1.81,0,388)
        let terms=contract == nil ? "FREE CALL":money(amount)+"    /    "+duration(extra ? Pressing.duration:contract!.seconds)
        text(terms,x+w,131,17,lemon,.black,.right,1,0.64)
        text((contract?.name ?? "Two pips").uppercased(),x-2,175,49,parchment,.black,.left,1,-1.36,0.10,w-6)
        _=airText(scene.first.words,x+1,259,w-8,98,22.1,parchment,.bold)
        let label=id==7 ? "JO   /   CHOOSE THE BROADCAST":"JO   /   YOUR REPLY"
        text(label,x+1,379,12.4,tint,.black,.left,1,1.38)
        if let desk=g.sceneRoute {
            text("←   "+desk.uppercased()+"   →",x+w,378,13.2,lemon,.black,.right,1,0.83,0,428)
        }
        for (i,reply) in scene.replies.enumerated() {
            let y:Float=409+Float(i)*58
            let on=i==choice
            let col=on ? ink:parchment
            box(x,y,w,51,on ? lemon:0x23353e,1,4)
            if on {text("▸",x+21,y+15,18.5,ink,.black)}
            else {disc(V2(x+27,y+26),3.6,grayText)}
            text(reply.jo,x+49,y+15.5,17.1,col,.bold,.left,1,0,0,w-66)
        }
        if id==7 && !g.state.liveLine {
            text("3   /   "+g.state.liveHint,x+4,543,15,grayText,.bold,.left,1,0,0,w-8)
        }
        box(x,598,w,1,0x4b5f65)
        let task:String
        if id==Pressing.contract {
            task=extra ? "Pick up the sleeve from the clockmaker at Coinage Market. Play its three cues at Flip Side. Lose two patrols and deliver the books beyond Bodmin.":"Take the ledgers to the lock-up beyond Bodmin. Lose one patrol before handing them over. The lanes west of the A30 give cover."
        } else if id==4 && g.state.done.contains(4) {
            task="Your Kestrel returns to the yard for the job. Recover the keys with the crane and lose the patrol on the way to the Leeds breakers."
        } else if let contract {task=contract.brief}
        else {
            task=g.state.story?.ending==nil ? "Ask Mags to join the show or promise her privacy. You can ring her again from any red phone box before you take One last signal in Wick.":"The show has gone out. Catch up with Mags, or take another run from Wick to cut a different edition."
        }
        _=airText(task,x+2,617,w-2,84,16.2,0xc0d1d3,.plain,1.66)
        box(205,729,1180,1,0x506168)
        text("↑ ↓   Reply",208,759,15.4,parchment,.black)
        if g.sceneRoute != nil {
            text("← →   Route       "+ui.hint("TAB","Y")+"   Details",421,759,15.4,tint,.black)
        }
        text(ui.hint("ESC","B")+"    Leave",956,759,15.2,grayText,.bold)
        text(ui.hint("E","A")+(id<0 ? "    Answer":"    Take job"),1384,757,18.5,lemon,.black,.right)
    }

    func airCaption(_ g:Game,_ ui:Panels,_ view:Viewpoint) {
        let opening=g.visible.morning?.caption
        guard let line=opening ?? g.visible.story?.nextLine ?? g.dispatchLine else {return}
        let playback=line.radioUnit != nil
        let dispatch=playback || opening==nil && g.visible.story?.nextLine==nil
        let y:Float=ui.timing ? 53:35
        // Leave the passenger's face visible when checking the nearside mirror.
        let passenger=view.seat != nil && g.visible.ride != nil
        let sale=g.visible.sale?.hammers==true
        let x:Float=sale ? 860:passenger ? 645:488,w:Float=passenger ? 641:719,h:Float=121
        let tint=dispatch ? (line.voice=="kite" ? lemon:skyBlue):(line.voice=="jo" ? lemon:line.voice=="control" ? skyBlue:mint)
        panel(x+3,y+5,w,h,8,0x051018,0.33)
        panel(x,y,w,h,8,tar,0.948)
        let side:Float=99
        let masked=line.voice=="hedley" && g.visible.lotBook==nil &&
                   (g.visible.sale?.stage.rawValue ?? .max)<LotStage.truth.rawValue
        airPortrait(masked ? "tape":line.voice,x+11,y+11,side,ui.seconds)
        let left=x+128
        text(line.name,left,y+16,13.6,tint,.black,.left,1,1.7,0,215)
        dialBars(left+font.width(line.name,13.6,.black,1.7)+14,y+23,54,16,line.words.count%23,tint,ui.seconds)
        let dial=opening != nil ? "THE LIZARD":dispatch ? (playback ? "CONTROL    /    TAPE":"CONTROL    /    08"):((g.visible.story?.queue.count ?? 0)>1 ? "ON AIR   »":"ON AIR")
        text(dial,x+w-18,y+17,11.5,dispatch ? tint:grayText,.black,.right,1,1.15)
        _=airText(line.words,left,y+45,w-149,60,16.8,parchment,.bold,1.48)
        let progress=1-sat((opening != nil ? (g.visible.morning?.remaining ?? 0):dispatch && !playback ? g.band.remaining:(g.visible.story?.captionRemaining ?? 0))/line.seconds)
        box(left,y+h-5,(w-146)*progress,1.8,tint,0.69)
    }

    func airReceipt(_ g:Game,_ ui:Panels,_ id:Int,_ pay:Int) {
        let c=contracts[id],record=g.state.story?.tape.last
        let thread=id==7
        let title=thread ? g.state.story?.ending?.title ?? c.name:c.name
        let line=record?.lines.first ?? AirLine("tape",c.receipt)
        let tint=thread ? lemon:mint
        panel(238,221,1148,488,13,0x03090d,0.49)
        panel(226,207,1148,488,13,tar,0.99)
        box(257,240,290,290,parchment)
        airPortrait(line.voice,266,249,272,ui.seconds)
        text(line.name,260,551,23,tint,.black,.left,1,1.18,0.074,278)
        dialBars(261,607,273,34,id,tint,ui.seconds)
        let x:Float=585
        text(thread ? "ON AIR    /    DUNNET HEAD":"JOB COMPLETE    /    "+c.zone,x,248,13.3,tint,.black,.left,1,1.37,0,480)
        text("+"+money(pay),1330,244,18.4,mint,.black,.right,1,0.4)
        text(title.uppercased(),x-3,295,46,parchment,.black,.left,1,-1.02,0.09,745)
        _=airText(line.words,x,383,731,95,21.5,parchment,.bold)
        let reward:String
        if thread {reward="After Hours unlocked on 89.1 FM. Sign the book by the lighthouse."}
        else if id==0 {reward="Find Finn in Truro. Ring Mags on foot at a red box or check the Tape box in Pause."}
        else if id==ComfortZone.job,let sale=g.state.demoBook?.deal {
            reward=g.state.demoBook?.keptByReg==true ? "Reg’s kept the car. The bus goes from over the road.":sale.receipt
        }
        else if id==PennyBank.job,let diary=g.state.pennyBook {
            let choice=diary.paid==1 ? "Take Win in the Kestrel next time.":diary.paid==2 ? "Try the parcel van next time.":"Both entries settled. The practice board is open."
            let mark=diary.best.map{"Best    "+String($0)+" plays"} ?? "Key freed by hand"
            reward="Safe Harbour    /    "+String(diary.last)+" plays    /    "+mark+".  "+choice
        }
        else if id==Vane.job {
            let lead=g.state.story?.ending != nil ? "Tune in on the road.":g.state.liveLine ? "Mags can go live in Wick.":"Got the proof. Call Mags from a red box."
            reward="Breakers 105.8 FM unlocked. "+lead
        }
        else if [1,4,8].contains(id) {
            reward=g.state.liveLine ? "Proof in hand. Mags can go live in Wick." : (id==1 && pay>1250 ? "Flip Side unlocked on 91.8 FM. ":"")+"You’ve got proof. Call Mags at a red box."
        } else {reward=c.outcome(pay)}
        _=airText(reward,x,501,733,73,16.6,grayText,.bold)
        box(x,593,748,1,0x43545a)
        text(ui.hint("E","A")+"    Back to the road",x,630,17.3,lemon,.black)
        text(ui.hint("N","X")+"    Tape box",1332,632,14.5,grayText,.bold,.right)
    }

    func airCoast(_ g:Game,_ ui:Panels) {
        let s=g.state,line=s.coastEntry
        let ink=0x071923
        let cut=s.story?.ending?.title.uppercased() ?? "NORTH COAST"
        // Let the light and the real weather mark the end of this run.
        // The roadside book stays visible underneath the last line.
        box(0,0,231,900,ink,0.969)
        fade(231,0,392,900,ink,0.969,0.864,false)
        fade(623,0,412,900,ink,0.864,0,false)
        fade(0,708,1600,192,ink,0,0.58)
        let x:Float=82
        box(x,119,41,5,lemon)
        text("COAST BOOK SIGNED    /    "+cut,x+60,112,15,lemon,.black,.left,1,1.38,0,496)
        text("DUNNET HEAD",x-5,162,71,parchment,.black,.left,1,-2.8,0.071,579)
        text("THE LIZARD     ↑     CAITHNESS",x+1,264,14.5,mint,.black,.left,1,2.21)
        airPortrait(line.voice,x,341,128,ui.seconds)
        text(line.name,x+154,339,16,mint,.black,.left,1,1.18,0,387)
        _=airText(line.words,x+154,376,411,149,21.2,parchment,.bold,1.47)
        var facts=[("MILES",String(format:"%.1f",s.miles))]
        for (label,n) in [("JOBS",s.deliveries),("LIFTS HOME",s.lifts?.home.count ?? 0),("ESCAPES",s.escapes),("CARS SOLD",s.blackbird?.delivered ?? 0)] where n>0 && facts.count<4 {
            facts.append((label,String(n)))
        }
        box(x,565,547,1,0x60858c)
        for (i,p) in facts.enumerated() {
            let start=x+Float(i)*146
            text(p.0,start,600,12.7,mint,.black,.left,1,1.38)
            text(p.1,start-1,631,33,parchment,.mono)
        }
        let k=key(ui.hint("E","A"),x,767,lemon,35)
        text("Keep exploring",x+k+15,774,18.4,parchment,.bold)
        if g.atBookOnFoot {
            let second=x+k+52+font.width("Keep exploring",18.4,.bold)
            let pip=key(ui.hint("B","LB"),second,767,mint,35)
            text("Two pips at the lamp",second+pip+15,774,17.2,parchment,.bold)
        }
    }
}
