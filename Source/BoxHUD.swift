import Foundation
import simd

extension Game {
    var ticketPrompt:(String,String)? {
        guard let b=state.boxOffice else {return nil}
        let empty=("","")
        switch b.stage {
        case .yard:
            if state.driving {
                if let site=goal,distance_squared(site.p,state.pos)<sq(35) {return ("F","Stop and go in on foot")}
                return empty
            }
            if closest?.id==Platers.front {return ("E","Ring the buzzer   /   Let her talk")}
            if closest?.id==Platers.arch {return ("E","Lift the bolt   /   Quiet")}
            if let i=nearbyCar {
                return ("F",state.parked[i].id==Platers.loanID ? "Borrow Senga’s Midge":"Drive   /   "+state.parked[i].model.name)
            }
            if distance_squared(state.pos,Platers.meet)<sq(19) {
                return ("WASD","Senga’s Midge is west of the hall")
            }
        case .inside:
            if let i=nearbyCar,state.parked[i].id==Platers.cabID {return ("F","Get in the ticket cab")}
            if state.driving {return ("F","Get out near the tram works")}
        case .cab:
            if b.spinning {return b.rotating ? empty:("E","Stop in the brass notch")}
            if b.turned || b.shoved || b.sliding {return empty}
            if distance_squared(state.pos,TramWorks.axle)>sq(0.448) {
                return ("GAS","Push the van along its rails")
            }
            return ("E","Turn the cab   /   Or drive at the van")
        case .run:
            if state.law.level>0 {
                if b.canRing {return ("B","Tap the horn three times   /   \(b.calls) of 3")}
                if !b.confirmed && distance_squared(state.pos,Platers.parked)<sq(82) {
                    return ("WHEEL","Lose them before you park")
                }
                return empty
            }
            if let car=state.car,inTape(car) {return ("F","Stop here and get out")}
            if distance_squared(state.pos,Platers.parked)<sq(21) {return ("WHEEL","Park fully inside the yellow tape")}
        case .passenger:if closest?.id==Platers.seat {return ("E","Lift the rear seat")}
        case .desk:if closest?.id==Platers.desk {return ("E","Mix the set")}
        case .window:if closest?.id==Platers.window {return ("E","Return the docket")}
        default:break
        }
        return empty
    }
}

/// Both mouse and HUD use logical 1600 × 900 points.
enum DeskZone {
    static let lanes:Float=476,step:Float=168,y:Float=724
    static func key(_ pos:V2,_ b:BoxRun)->String? {
        switch b.stage {
        case .pages:if (795...1490).contains(pos.x) && (201...805).contains(pos.y) {return "e"}
        case .decision:
            if (420...1180).contains(pos.x) && (622...720).contains(pos.y) {return pos.x<800 ? "left":"right"}
            if (535...1065).contains(pos.x) && (740...834).contains(pos.y) {return "e"}
        case .song:
            let id=Int(floor((pos.x-lanes)/step))
            if (0...3).contains(id) && (y-6...y+98).contains(pos.y) {return String(id+1)}
        case .answer,.check,.breaktime:if pos.y>570 {return "e"}
        default:break
        }
        return nil
    }
}

private enum HouseInk {
    static let ink=0x10202a,ticket=0xffe2a6,vermilion=0xe45a42,green=0x14766f,edge=0x412b32
    static let tape=[0xff8964,0x5ee3cd,0xffcf54,0xffebc8]
}
extension Canvas {
    func axleMeter(_ b:BoxRun) {
        let p=V2(1393,330),ang=b.turn-pi
        disc(p,111,0x071620,0.90,72)
        ring(p,86,1.5,0xf2c487,0.76,72)
        for i in 0..<40 {
            let a=Float(i)*pi/20
            let f=V2(cos(a),sin(a))
            line(p+f*(i%5==0 ? 64:74),p+f*82,2,0xd3dfd7,0.7)
        }
        arc(p,86,16,-pi/2-0.361,-pi/2+0.361,lemon)
        let caught=abs(b.turn-pi/2)<0.361
        let f=V2(cos(ang),sin(ang))
        let across=V2(f.y,-f.x)
        tri(p+f*98,p+across*7-f*15,p-across*7-f*15,caught ? mint:coral)
        disc(p,15,0xf6d79a)
        disc(p,8,0x30292c)
        panel(1302,416,182,31,5,caught ? mint:tar,0.985)
        text(caught ? "LOCK NOW":"TURNING",1393,424,13,caught ? tar:lemon,.black,.center,1,1.44)
        text("SLIP ROAD",1393,192,13,lemon,.black,.center,1,1.43)
    }
    func boxPanel(_ g:Game,_ ui:Panels,_ b:BoxRun,_ view:Viewpoint) {
        let pick=ui.hint("E","A")
        let left=ui.hint("←","LB"),right=ui.hint("→","RB")
        let warm=HouseInk.ticket
        if b.stage == .pages {
            if b.seatTurn>0.41 {raffleBook(b,ui)}
            airCaption(g,ui,view)
            return
        }
        guard b.onStage else {return}
        let panelColor=0x0b1921
        let count=b.panel.encore ? "ENCORE":"JUST THE WAN"
        switch b.stage {
        case .decision:
            let remain=sat(1-b.age/12)
            fade(0,466,1600,434,0x07101a,0,0.96)
            text("THE OTHER HALF OF 118",800,531,15,lemon,.black,.center,1,2.62)
            text("Where do you want him to hear it?",800,560,32,parchment,.black,.center)
            for i in 0...1 {
                let p=Float(i)*389+422,lit=b.snapped==(i==0)
                let tint=lit ? warm:0x12252a,ink=lit ? panelColor:parchment
                panel(p,624,367,83,7,tint,0.985)
                text(i==0 ? "Over the microphone":"In a quiet word",p+183.5,641,21,ink,.black,.center)
                text(i==0 ? "Let everyone know":"Slip the docket to Mrs Rafferty",p+183.5,673,14,ink,.bold,.center,0.85)
            }
            text("\(left)   \(right)   Choose       \(pick)   Confirm",800,748,18,warm,.bold,.center)
            box(602,795,396,5,0x455350);box(602,795,396*remain,5,lemon)
            text("No answer keeps it private",800,821,13,parchment,.plain,.center)
        case .answer:
            box(0,0,1600,33,0x030912);box(0,842,1600,58,0x030912)
            text("PLATERS’ HALL     /     GLASGOW",47,862,12,grayText,.black,.left,1,1.8)
            text(pick+"    Next line",1541,860,16,mint,.bold,.right)
        case .check:
            fade(0,479,1600,421,0x08131a,0,0.915)
            panel(366,586,868,242,9,panelColor,0.954)
            box(366,597,5,219,lemon)
            text("PLATERS’ HALL    /    SOUND CHECK",406,614,14,mint,.black,.left,1,1.7)
            text("Give them their cue",406,644,33,warm,.black)
            text("Watch for the highlighted channel. Press as the count hits zero.",406,696,18,parchment,.bold)
            text("Catch five out of seven to earn an encore. The drummer handles herself.",406,723,17,parchment,.plain)
            let keys=ui.padActive ? "\(left)  \(right)   Select       \(pick)   Change level":"1   2   3   4     or click a channel"
            text(keys,406,773,16,mint,.black)
            text(pick+"    Count in",1193,770,20,lemon,.black,.right)
        case .breaktime:
            let redo=b.firstHits==0
            let note=redo ? "\(pick)    Try again   /   You need \(b.needed) cues":b.panel.encore ? "STAY ON THE LINE":pick+"    Start the encore"
            fade(0,581,1600,319,0x07101a,0,0.94)
            text(redo ? "ONE MORE TAKE":b.panel.encore ? "THANK YOU, GOVAN":"THEY WANT ONE MORE",800,676,28,warm,.black,.center,1,1.25)
            text("\(count)    /    \(b.panel.hits) OF \(b.panel.chart.count) CUES     •     \(b.panel.onBeat) IN TIME",800,726,14,mint,.black,.center,1,1.38)
            text(note,800,789,18.5,parchment,.bold,.center)
        case .song:deskPanel(b,ui)
        default:return
        }
        airCaption(g,ui,view)
    }

    private func deskPanel(_ b:BoxRun,_ ui:Panels) {
        let d=b.panel
        let beat=Float(d.beat)-(d.encore ? 288:0)
        let tick=beat-floor(beat)
        let breath:Float=1-ease(0.09,0.68,tick)
        let head="THE AYE RIGHTS"
        let base=HouseInk.ink
        panel(38,40,309,99,7,base,0.94)
        box(38,49,4,80,coral)
        text(head,61,57,12.5,mint,.black,.left,1,1.47)
        text(d.encore ? "Encore":"Just the Wan",61,83,22,parchment,.black,.left,1,0,0,171)
        text("118 BPM",325,90,12,lemon,.mono,.right)
        panel(1267,40,292,99,7,base,0.94)
        text("\(d.hits)  /  \(d.chart.count)   CUES",1291,57,17.4,parchment,.black)
        text("×\(d.combo)",1536,58,16.4,lemon,.black,.right)
        for i in 0...19 {
            let a=Float(i)/20
            let on=d.energy>a
            box(Float(i)*12.31+1292,98,8,19+2*breath,on ? (i<13 ? mint:lemon):0x36505a)
        }
        fade(0,523,1600,377,0x030b0e,0,0.76)
        let upcoming=d.next,delta=Float((d.next?.beat ?? d.target)-d.beat)
        let inside=upcoming != nil && abs(delta)<=4.001
        let armed=upcoming != nil && delta<7
        let headline:String
        let hue=armed ? HouseInk.tape[upcoming!.lane]:HouseInk.ticket
        if d.countDown {headline="Count in     \(max(1,Int(ceil(-beat))))"}
        else if armed,let cue=upcoming {
            let suffix=abs(delta)<=0.33 ? "NOW":delta<0 ? "Catch up":String(Int(ceil(delta)))
            headline=cue.caption+"    /    "+suffix
        } else if d.flash>0.04 {headline=d.feedback}
        else if upcoming == nil {headline=d.encore ? "Last eight":"Hold it there"}
        else {headline="Stay with the beat"}
        panel(484,603,632,217,9,base,0.96)
        let pulse=Int(floor(beat)+8)%4
        for i in 0..<4 {
            let on=pulse==i
            disc(V2(550+Float(i)*23,649),on ? 6+1.9*breath:4.3,on ? hue:0x50616c)
        }
        text(headline,800,633,24.6,hue,.black,.center,1,0,0,318)
        text(String(format:"%02d / %02d",max(1,Int(floor(beat/4))+1),d.encore ? 24:32),1082,642,13.7,parchment,.mono,.right)
        let left:Float=527,width:Float=546
        box(left,691,width,3,0x344657)
        box(800-width/4,687,width/2,11,hue,0.26)
        box(800-18,686,36,13,hue,0.72)
        for i in -4...4 {box(799+Float(i)*(width/8),684,2,i==0 ? 17:12,hue,0.88)}
        if armed {disc(V2(800+clamp(-delta/4,-1,1)*width/2,692),7.4,0xfff5d5)}
        for i in 0...3 {
            let col=HouseInk.tape[i],x=DeskZone.lanes+Float(i)*DeskZone.step
            let asked=armed && upcoming?.lane==i
            let here=d.cursor==i
            let c=asked && inside ? col:here ? 0x405767:0x263d48
            let ink=asked && inside ? base:parchment
            panel(x,DeskZone.y,144,81,6,c)
            if here {box(x+5,DeskZone.y-6,134,3.3,0xfff9da)}
            if !ui.padActive {text(String(i+1),x+13,741,13,ink,.mono)}
            let centre:Float=ui.padActive ? 72:81
            text(i==3 ? "All":HallDesk.names[i],x+centre,740,17,ink,.black,.center,1,0,0,104)
            let on=(d.channels & (1<<i)) != 0
            let status=i<3 ? on ? "UP":"DOWN":"GROUP"
            text(asked ? (upcoming!.up ? "BRING UP":"TAKE OUT"):status,x+71,775,11.6,ink,.black,.center,1,1.25)
            if !asked {box(x+7,DeskZone.y+76,130,2.8,col,on || i==3 ? 1:0.46)}
        }
        let help=ui.padActive ? ui.padName("LB")+"    "+ui.padName("RB")+"    Select channel        "+ui.padName("A")+"    Change level":"1   2   3   4     Change level       •       ←   →     Select       E     Punch"
        text(help,800,846,15.3,parchment,.bold,.center)
    }

    private func raffleBook(_ b:BoxRun,_ ui:Panels) {
        let page=b.page
        let ink=0x193845,red=0xa13224,paper=0xf9e6b9
        let x:Float=881+32*(1-ease(0,0.25,b.age)),y:Float=202
        panel(x+12,y+17,573,545,9,0x090b13,0.46)
        panel(x,y,573,545,9,0x73222b)
        panel(x+36,y+5,525,533,4,0xa75d39)
        panel(x+42,y+5,518,527,4,0xb99b68)
        panel(x+38,y+4,524,522,4,paper)
        box(x+60,y+4,1.8,521,red,0.28)
        for i in 0..<11 {
            let z=y+31+Float(i)*46.6
            disc(V2(x+46,z),6,0x52383a)
            panel(x+7,z-3,42,6,3,0xd4ad60)
            box(x+10,z-2,35,1,0xffe5ad)
        }
        text("PLATERS’ HALL",x+90,y+35,24,red,.black,.left,1,1.34)
        text("GOVAN  /  G51",x+524,y+44,11.5,ink,.mono,.right)
        box(x+90,y+77,433,2,ink)
        let title=["Raffle register","Last Friday","Door money","March"][page]
        text(title,x+91,y+104,30,ink,.black)
        text("FOLIO   0\(page+1)",x+522,y+116,12.5,red,.mono,.right)
        let tags=["","book/one","book/two","book/last"]
        let rows=BoxLines.scenes[tags[page]]?.filter{$0.0=="print"}.map{$0.1} ?? []
        if page==0 {
            text("A HALF EACH",x+91,y+157,12.8,ink,.black,.left,1,1.1)
            panel(x+89,y+203,421,178,9,0xf5b855)
            for k in 0..<18 {box(x+300,y+209+Float(k)*9.51,2.8,5,red)}
            for j in 0...1 {
                let middle=x+Float(j)*212+193
                text("ADMIT ONE",middle,y+227,13.4,red,.black,.center,1,1.5)
                text("118",middle,y+250,68,ink,.black,.center,1,1)
                text("FRIDAY SOCIAL",middle,y+343,12,red,.black,.center,1,0.93)
            }
        } else {
            for i in 0..<7 {box(x+62,y+196+Float(i)*40,482,1.1,0x4f7675,0.37)}
            let tallies=page==2 ? rows:Array(rows.dropFirst())
            for (i,item) in tallies.enumerated() {
                let cy=y+208+Float(i)*80
                text(item,x+89,cy,20.4,ink,.mono,.left,1,0,-0.05,432)
            }
            if page==3 {
                ring(V2(x+370,y+302),35,3,red,0.93,26)
                text("One half left",x+501,y+402,24,red,.bold,.right,1,0,0.13)
            }
            if page==2 {text("£0.00",x+496,y+366,39,red,.black,.right,1,0,0.075)}
        }
        box(x+91,y+467,429,1.34,ink,0.76)
        text("MRS RAFFERTY   /   BOX OFFICE",x+91,y+482,12,red,.black,.left,1,1.04)
        let stop=b.reunion ? 1:3
        let button=page==stop ? "Put it back":"Turn the page"
        panel(x+124,y+562,355,48,6,0x101d26,0.94)
        text(ui.hint("E","A")+"    "+button+"     /     \(page+1) of \(stop+1)",x+301,y+576,16,lemon,.bold,.center)
    }
}
