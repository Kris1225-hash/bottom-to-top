import Foundation
import simd

struct Lead {
    let name:String
    let who:String
    let at:String?
    let evidence:Bool
    let hint:String
}

extension Game {
    var sceneRoute:String? {
        switch mode {
        case .brief(Pressing.contract):return marketRoute ? "The acetate":"The ledgers"
        case .brief(GridCourse.job):return startEast ? "East first":"West first"
        case .brief(BusShift.job):return viaWicker ? "24A   /   Wicker Arches":"24   /   West Street"
        default:return nil
        }
    }
    var contacts:[Lead] {
        let s=state
        func tip(_ id:Int,_ who:String,_ initial:String,_ after:String)->Lead {
            let c=contracts[id],done=s.done.contains(id)
            return Lead(name:c.zone.capitalized+"   /   "+c.name,who:who,at:c.start,evidence:done,hint:done ? after:initial)
        }
        let consent=s.story?.consent
        let own=consent==true
        let line=nearestBox
        let box=Lead(name:"Wick line   /   Mags",who:"mags",at:line?.id,evidence:own,
                     hint:own ? "Mags agreed to speak on air. First name only. She gets the last word.":
                        (consent==false ? "You promised Mags privacy. Ring back if you want to ask about the show.":"Call Mags on foot at a red phone box. Let her decide whether to go on the air."))
        let jobs=[
            tip(0,"nel","Find Nel’s master tape on the pavement by The Last Stop. Your red Midge is parked outside.","Mags rang the station. A van brought her home for free. Why did Vane bill a tow to your plate?"),
            box,
            tip(1,"finn","An overnight bookkeeper in Truro wants to meet you. He says your car was in Wick six times on Tuesday.",s.flipUnlocked==true ? "Vane on the acetate, explaining how to turn the free lifts into paid claims. Flip Side is on 91.8 FM.":"Finn’s ledgers match each paid claim to a pair of horn pips. Voss has more on a record in Coinage Market."),
            tip(3,"nel","Two relays down. Nel wants to talk once she can get a signal out of Milton Keynes.","Nel signed the first fake claim to keep the station going. Vane used the signature over and over."),
            tip(4,"ash","Ash has found something in the boot of an orange Kestrel in the River Street yard.","Duplicate plates in the spare wheel well. Six of them, every one with your registration."),
            tip(8,"mae","A journalist in Belfast has a lead. Take the Solway ferry and ask about the late edition.","Mae has evidence of another claim for the Midge across the water at the exact same time."),
            tip(Vane.job,"bev","A transporter near Bicester Motors is carrying your number plate. Find Bev on foot. Keep at least 18 m back when it pulls out.",
                "The car was never crushed. The forged signature is evidence for Wick. Bev’s two-step station is on 105.8 FM."),
            tip(7,"nel","Pick a broadcast at Wick. Fit the fuse at John o’ Groats, tune Brough and go live at Dunnet Head.","You cut an edition at Dunnet Head. Replay from Wick to hear another side of the story.")
        ]
        let side=Blackbird.depots.compactMap{catalog.lookup[$0]}.map{catalog.markers[$0]}.filter{world.sameLand($0.p,s.pos)}.min{distance_squared(s.pos,$0.p)<distance_squared(s.pos,$1.p)}
        let bev=Lead(name:"Blackbird Salvage   /   Bev",who:"bev",at:side?.id,evidence:(s.blackbird?.delivered ?? 0)>0,
                     hint:"Go on foot to the forecourt under the bird sign. Steal the exact plate Bev wants, lose your tail and return the car. Damage cuts your pay.")
        let i=Lift.line.indices.filter{s.liftOffered($0)}.min {
            distance_squared(catalog.site(Lift.line[$0].start).p,s.pos)<distance_squared(catalog.site(Lift.line[$1].start).p,s.pos)
        }
        let contact=i.map{Lift.line[$0]}
        let count=s.lifts?.home.count ?? 0
        let stop=contact.map{catalog.site($0.start).title} ?? ""
        let hook=contact.map{"Meet "+$0.name+" at "+stop+". Stop a car there. Tap the horn, pause a beat and tap again. Two more at the far end. A clean drive earns a repair."} ??
            (s.story?.ending==nil ? "One passenger left. Put the show out from Dunnet Head.":"Everyone’s home. Two pips to let the next driver know.")
        let lifts=Lead(name:"Two pips   /   "+String(count)+" of 6 home",who:contact?.voice ?? "jo",
                       at:contact?.marker,evidence:count==6,hint:hook)
        return jobs+[bev,lifts]
    }
}

extension Panels {
    func boxStart(_ count:Int)->Int {max(0,min(tapeRow-3,count-8))}
}

extension Canvas {
    func tapeBox(_ g:Game,_ ui:Panels) {
        let s=g.state
        let story=s.story ?? AirStory()
        let list=g.contacts
        let archive=ui.tapeArchive
        let count=archive ? story.tape.count:list.count
        let row=min(max(0,ui.tapeRow),max(0,count-1))
        let lead=list[min(row,list.count-1)]
        let tint=archive ? lemon:mint
        let left:Float=106
        let x:Float=697,w:Float=796
        box(0,0,1600,900,0x04131b,0.81)
        panel(60,48,1480,804,13,tar,0.966)
        text("TAPE BOX",101,93,48,parchment,.black,.left,1,-1.56,0.135)
        text("HS   /   97.4",617,119,14,tint,.mono,.right)
        for i in 0..<2 {
            let on=archive==(i==1)
            let p=left+Float(i)*259
            box(p,183,248,47,on ? tint:0x263841,1,5)
            text(i==0 ? "←   LEADS":"CALLS   →",p+124,199,14.1,on ? tar:parchment,.black,.center,1,1.1)
        }
        let start=ui.boxStart(count)
        for i in start..<min(count,start+8) {
            let y=254+Float(i-start)*54.8,selected=row==i
            let cut=archive ? story.tape[count-1-i]:nil
            let title=cut?.title ?? list[i].name
            let badge:String
            if archive {badge=String(format:"%02d",count-i)}
            else {badge=list[i].evidence ? "✓":String(i+1)}
            if selected {box(left,y,507,49,tint,1,4)}
            text(badge,left+31,y+16,14.6,selected ? tar:tint,.black,.center)
            text(title,left+59,y+16,15.4,selected ? tar:parchment,.bold,.left,1,0,0,434)
        }
        if count==0 {text("No calls yet",left+10,277,19,grayText,.bold)}
        if count>8 {
            box(618,255,3,432,0x26383e)
            box(618,255+432*Float(start)/Float(count),3,432*8/Float(count),lemon)
        }
        box(654,91,1,628,0x32444d)
        if archive {
            text("OFF AIR    /    CALL LOG",x,103,13.7,tint,.black,.left,1,1.65)
            if count>0 {
                let item=story.tape[count-row-1]
                text(item.title.uppercased(),x-2,151,29.2,parchment,.black,.left,1,-0.52,0.062,w-22)
                for (i,line) in item.lines.enumerated() {
                    let y=222+Float(i)*117.8
                    airPortrait(line.voice,x,y,95)
                    text(line.name,x+119,y+2,13.1,line.voice=="jo" ? lemon:mint,.black,.left,1,1.34)
                    _=airText(line.words,x+119,y+29,w-121,69,16.8,parchment,.bold,1.52)
                }
            } else {
                airPortrait("tape",x,183,239)
                _=airText("Jo’s calls and the replies you choose will be kept here. You can replay a conversation on the road.",x,468,w-25,158,21,parchment,.bold)
            }
        } else {
            airPortrait(lead.who,x,104,177)
            text("VANE RECOVERY    /    FILE  0640",x+210,114,13.2,orange,.black,.left,1,1.7)
            text("TWO PIPS",x+205,156,44,parchment,.black,.left,1,-1,0.11)
            text("BT 06 TOP    /    MIDGE GT",x+210,239,16.2,lemon,.mono)
            box(x,316,w-11,1.2,0x384b52)
            text(lead.name.uppercased(),x,353,26.6,mint,.black,.left,1,-0.39,0.072,w-20)
            _=airText(lead.hint,x,405,w-17,114,19.7)
            let place=lead.at.flatMap{g.catalog.lookup[$0]}.map{g.catalog.markers[$0]}
            let local=place.map{g.world.sameLand(s.pos,$0.p)} ?? false
            let route=local ? place!.title+"   /   "+metric(distance(s.pos,place!.p)):"Take the ferry to the other shore"
            text(route.uppercased(),x,539,13,grayText,.black,.left,1,1.47,0,w-25)
            box(x,586,w-10,104,0x1d333d,1,6)
            text("LIVE LINE    /    "+(s.liveLine ? "OPEN":"WAITING"),x+23,605,13.3,s.liveLine ? mint:lemon,.black,.left,1,1.17)
            text(s.liveHint,x+23,646,17.1,parchment,.bold,.left,1,0,0,w-61)
        }
        box(106,735,1385,1,0x32444d)
        text("↑ ↓   Select     ← →   Tab",left,783,15.1,parchment,.bold)
        text(ui.hint("T","X")+"   Captions "+(story.muted ? "off":"on"),471,783,15.1,tint,.bold)
        text(ui.hint("ESC","B")+"   Close",948,783,15.1,grayText,.bold)
        text(ui.hint("E","A")+(archive ? "    Replay on road":"    Set route"),1487,782,16.4,lemon,.black,.right)
    }
}
