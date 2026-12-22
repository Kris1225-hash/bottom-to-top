import Foundation
import simd

extension Game {
    var salePrompt:(String,String)? {
        guard let b=state.sale else {return nil}
        let here=state.pos
        func at(_ point:V2,_ width:Float=1.8)->Bool {distance_squared(here,point)<sq(width)}
        func action(_ label:String)->(String,String) {("E",label)}
        switch b.stage {
        case .phone:if at(FishQuay.phoneStand,3.15) {return action("Take Hedley’s envelope   /   £300")}
        case .yard:
            if at(SaleRoom.threshold,1.7) || at(SaleRoom.bath,3.12) {return action("Take the ling")}
            if at(SaleRoom.nance,3.2) || at(SaleRoom.rear,2.14) || SaleRoom.byStock(here) {return action("Slip in past Nance")}
            if at(SaleRoom.cake,2.21) {return action("Look under the tea towel")}
            if at(SaleRoom.buyer) {return action("Ask for a buyer’s number")}
        case .admitted:
            if at(SaleRoom.buyer,1.64) {return action("Take button nine")}
            if b.routeIn && at(b.fork.p,2.62) {return action("Take Gently   /   Skip the auction")}
            if b.routeIn && SaleRoom.byStock(here) {return action("Ring the number")}
        case .locate:
            if at(b.fork.p,2.62) {return action("Get on Gently")}
            if b.ring<0.18 {return action("Ring the number on the envelope")}
        case .chance:if !b.bung && at(SaleRoom.tail,1.46) {return action("Pull out the bung")}
        case .keys:if at(FishQuay.bays[1],3.6) {return ("F","Drive Dace’s Parcel")}
        case .van,.count:
            if b.answer {return action("Put him on speaker")}
            if b.canStop && abs(state.speed)<2.58 {return ("F","Get out here")}
        case .speaker,.stop:if abs(state.speed)<2.58 {return ("F","Check on him")}
        case .open:
            if let car=state.parcel,at(b.tailPoint(car)) {return action("Open the back doors")}
        case .choice,.loaded:
            if let car=state.parcel {
                if let who=b.nextTo(here,car),who != b.deal {
                    if !saleClear && b.walkedAway<2.3 {break}
                    switch who {
                    case .away:return action("Take Hedley to the coach    /    £4,700")
                    case .saw:return action("Tell Halves you’re coming")
                    case .clock:return action("Take Dace back to the clock")
                    }
                }
                if b.deal != nil && car.box.distanceTo(here)<2.25 {return ("F","Pull away")}
            }
        case .run:
            if b.deal == .saw && b.reply>0 {return action("Pull over for Dace")}
            if b.deal == .clock && !b.bagBack && b.chase.actors.contains(where:{at($0.p,7.5)}) {
                return action("Pass the bag to Half Board")
            }
            if !state.driving {return ("F","Get back in the Parcel")}
            if abs(state.speed)<2.4 {return ("F","Get out")}
        case .bell,.coach:
            if let h=catalog.harbourStop {
                if !b.met && at(h.bellPress.p) {return action("Ring Martin’s bell")}
                if at(h.board.p,2.44) {return action("Put Hedley on the 07:55")}
            }
        case .camp:
            if let h=catalog.halfBoard {
                if b.loadIndex==0 && at(h.entryphoneUse.p,2.29) {return action("Press for reception")}
                if b.loadIndex>0 && at(h.keysafeUse.p) {return action("Open the key safe   /   4747")}
            }
        case .entrance:if at(SaleRoom.buyer,1.69) {return action("Give Dace your number")}
        default:break
        }
        return ("E","")
    }

    var saleStatus:String {
        guard let b=state.sale else {return ""}
        let switchKey=b.goals.count>1 ? "    /    Switch route":""
        let heading=goal.map{metric(nav.distance)+"   "+$0.title} ?? ""
        if b.stage == .locate && b.ring>0 {return "Listen for the hornpipe"}
        if b.stage == .chance || b.stage == .keys {return "Bay two   /   Dark green Parcel 83"}
        if b.stage == .count {return "He’s on the line   •   Stop anywhere"}
        if b.stage == .camp && b.loadIndex>0 {return "Key safe   /   Try the lot number twice"}
        if b.gates {return "Walk over and hear them out"}
        if state.driving && state.law.level>0 {return "Lose the patrol   /   Keep the tub upright"}
        if b.stage == .open {return "Walk round to the back of the van"}
        if b.stage == .breath || b.stage == .truth {return "Harbour ice   /   Penryn fish market"}
        return heading+switchKey
    }
}

extension Canvas {
    func saleOverlay(_ g:Game,_ ui:Panels,_ b:LotRun,_ view:Viewpoint) {
        if b.stage == .quiet {return}
        if b.stage == .darkness {
            box(0,0,1600,900,0x030606,ease(3.70,3.87,b.age))
            if b.age>3.86 && b.age<5.15 {airCaption(g,ui,view)}
            return
        }
        guard ui.showHUD else {return}
        if b.locked {
            fade(0,601,1600,299,0x020907,0,0.78)
            if let fish=b.ling {lingCard(fish,ui)}
            if b.hammers {lotCard(g,ui,b)}
            if b.mount {liftCard(b,ui);tubLocator(g,b,view)}
            if b.stage == .curtain && b.deal == .away && b.ready && !b.turned {
                panel(420,755,760,101,8,tar,0.94)
                text("£2,350 MORE",449,774,17,lemon,.black,.left,1,1.6)
                text(ui.hint("E","A")+"    Tell Halves which coach   /   Stay silent",449,804,23,parchment,.bold)
                box(449,844,685*sat(b.reply/8.8),3,lemon)
            }
        } else {
            street(g,view,ui)
            if b.ring>0 {tubLocator(g,b,view)}
            if b.gates || b.stage == .open || b.stage == .camp {choiceMarks(g,b,view)}
            if b.stage == .count || b.stage == .speaker {
                let talk=b.stage == .count
                panel(530,743,540,72,8,tar,0.92)
                text(talk ? LotSpeech.say(b.n)+"…":"DACE CAN HEAR YOU",552,763,23,parchment,.black)
                text(talk ? ui.hint("E","A")+"   Speaker":"Pull in",1046,768,16,lemon,.bold,.right)
            }
        }
        airCaption(g,ui,view)
    }

    private func lotCard(_ g:Game,_ ui:Panels,_ b:LotRun) {
        let d=b.dial,rose=0xf29bb5,navy=0x142a33,paper=0xf7edcf
        let prices=[44:"POLLACK",45:"CONGER",46:"MEGRIM",47:"WHITING",48:"SEA THRIFT"]
        let amount=d.quote
        let bold=amount<65 && d.card || d.number==47
        let bar=bold ? rose:mint
        panel(49,53,350,89,6,navy,0.97)
        box(49,61,5,72,bar)
        text("PENRYN    /    SALE ROOM",74,72,14,bar,.black,.left,1,1.25)
        text("NO. 9    •    "+(d.boat ? "DACE":"JO"),74,99,24,parchment,.black)
        panel(51,651,365,184,5,paper,0.99)
        box(51,655,365,38,navy)
        text("LOT  "+String(d.number),73,666,17,parchment,.black,.left,1,0.92)
        text(prices[d.number] ?? "",394,666,15,bar,.black,.right,1,1.05)
        text("£"+String(amount)+(d.card && amount>0 ? ",000":""),72,700,58,navy,.black,.left,1,-1.34,0,317)
        for i in 0..<27 {box(71+Float(i)*12.14,778,6.6,1.3,navy,0.45)}
        let lower:String
        if d.boat {lower=d.pounds ? "ONE POUND A SHARE":"THOUSANDS"}
        else if b.spent>0 {lower="REMAINING    £"+String(300-b.spent)}
        else {lower="IN THE ENVELOPE     £300"}
        text(lower,73,794,16,navy,.bold,.left,1,1.18)
        var phrase:String
        if b.stage == .name {phrase=g.saleClear && b.talk.isEmpty ? ui.hint("E","A")+"     Say whose it is":"The buyer is number nine"}
        else {
            switch d.stage {
            case .won:phrase=d.boat ? "Number nine":"Sold to you"
            case .lost:phrase="Treve’s got it"
            case .passed:phrase="No bids"
            case .quiet:phrase="Wait for the hand"
            case .falling,.reaching:
                phrase=d.pounds ? "Her button now":ui.hint("E","A")+"     Stop the clock"
            }
        }
        text(phrase,456,711,42,parchment,.black,.left,1,-0.62)
        let hint:String
        if !d.boat {hint=d.number==47 ? "Keep the change. Watch Treve’s glove.":"You want Lot 47. Pressing now buys this one."}
        else {hint=d.pounds ? "Watch Dace.":"“Sixty-four,” she said."}
        text(hint,458,772,21,bar,.bold)
        if d.lot.glove != nil && d.result==nil {
            panel(1265,679,274,87,5,0x682e1d,0.95)
            text("TREVE    /    08",1284,695,14,lemon,.black,.left,1,1.1)
            text(d.lot.reach != nil ? "Reaching":"Glove off",1283,717,27,parchment,.black)
        }
        box(451,823,1086,5,0xbda785,0.34)
        box(451,823,1086*sat(d.price/300),5,bar)
        if d.card {box(451+1086*(64/300.0),814,3,22,parchment)}
    }

    private func lingCard(_ fish:Ling,_ ui:Panels) {
        let cue=fish.cue,pink=0xff9db1
        let x:Float=800+cue.balance*362
        let bird=cue.phase == .warning || cue.phase == .leap
        text("NANCE    /    PENRYN FISH MARKET",54,56,14,mint,.black,.left,1,1.35)
        text("Hold the ling",52,86,36,parchment,.black)
        let alert=bird && cue.side != nil
        let input=ui.padActive ? "LEFT STICK":"A    /    D"
        let label=alert ? (cue.side == .left ? "Pull right   →":"←   Pull left"):"Keep it level"
        text(label,800,679,37,alert ? lemon:parchment,.black,.center)
        box(420,746,760,12,tar,0.9)
        box(421,747,752,10,0x668a83,0.41)
        box(695,745,210,14,mint,0.86)
        box(424,745,68,14,pink,0.98);box(1108,745,68,14,pink,0.98)
        disc(V2(clamp(x,420,1180),752),19,tar)
        disc(V2(clamp(x,420,1180),752),13,parchment)
        if let side=cue.side,alert {
            let at=V2(800+side.sign*387,706)
            disc(at,9+cue.urgency*9,pink);text("GULL",at.x,655,15,parchment,.black,.center)
        }
        text(input+"     Balance     •     Lean away from the gull",800,797,19,parchment,.bold,.center)
        text(String(format:"%04.1f",max(0,fish.duration-fish.time)),1534,59,30,lemon,.mono,.right)
    }

    private func liftCard(_ b:LotRun,_ ui:Panels) {
        let truck=b.fork
        let command:String
        switch truck.guidance(in:Gently.Scene(southOpen:true))?.advice {
        case .nearby:command="Line up with the slots"
        case .straighten:command="Straighten the truck"
        case .lowerForks:command="Drop the forks"
        case .inchForward:command="Inch forward"
        case .stopToLift:command="Stop before lifting"
        case .raise:command="Lift the tub"
        case .raiseToBed:command="Bring the tub up to the bed"
        case .lowerToBed:command="Lower it onto the bed"
        case .reverse:command="Back up a touch"
        case .groundDrop:command="Set it down"
        case .clearSpace:command="Leave room underneath"
        case .charge:command="Stop at the charge point"
        case .done:command="On the deck"
        case nil:command=truck.carried==nil ? "Find the ringing tub":"Take it to the van"
        }
        panel(48,46,366,108,7,tar,0.93)
        text("GENTLY    /    ELECTRIC",69,64,14,lemon,.black,.left,1,1.35)
        text(command,69,92,22,parchment,.bold,.left,1,0,0,318)
        box(68,134,316,5,0x415960)
        box(68,134,316*truck.battery,5,truck.battery>0.18 ? mint:coral)
        panel(1228,48,322,107,8,tar,0.87)
        let h=truck.lift
        text("FORK    •    "+String(Int(h*100))+" cm",1249,66,15,parchment,.bold)
        text("BED   64",1529,66,15,mint,.bold,.right)
        box(1251,114,273,7,0x57626a)
        box(1251,114,273*sat(h),7,lemon)
        box(1250+273*0.64,105,3,25,mint)
        text(ui.hint("W S","RT / LT")+"   Drive      "+ui.hint("A D","LEFT STICK")+"   Steer      "+ui.hint("↑ ↓","RIGHT STICK")+"   Forks",56,781,23,parchment,.bold)
        text(ui.hint("SPACE","X")+"   Brake      "+ui.hint("B","LB")+"   Ring the office      "+ui.hint("C","↓")+"   Camera",56,825,17,mint,.bold)
        if truck.battery<0.02 {text("Battery flat    /    Push on foot",1536,825,21,coral,.black,.right)}
        else if let id=truck.carried {text(id==truck.correct && b.rang ? "LOT 47":"TUB ON FORKS",1536,799,22,lemon,.black,.right)}
    }

    private func peg(_ p:V3,_ view:Viewpoint,_ name:String,_ tint:Int,_ radius:Float=9) {
        guard let q=view.project(p),q.x > -0.96,q.x<0.96,q.y > -0.8,q.y<0.7 else {return}
        let pos=V2((q.x+1)*800,(1-q.y)*450)
        disc(pos,radius+4,tar,0.84);disc(pos,radius,tint)
        if !name.isEmpty {
            let w=font.width(name,13,.bold)+24
            panel(pos.x-w*0.5,pos.y-52,w,27,3,tar,0.94)
            text(name,pos.x,pos.y-46,13,parchment,.bold,.center)
        }
    }
    func tubLocator(_ g:Game,_ b:LotRun,_ view:Viewpoint) {
        let n=b.fork.correct
        let patch=b.fork.tubs[n]
        if b.rang && (b.ring>0 || b.mount && patch.support == .floor) {
            peg(v3(patch.p,SaleRoom.level+patch.elevation+1.21),view,"♪",lemon,8+4*sin(b.clock*9))
        }
        if b.mount && b.fork.carried != nil {peg(v3(SaleRoom.tail,SaleRoom.level+2),view,"BAY  2",mint)}
    }
    private func choiceMarks(_ g:Game,_ b:LotRun,_ view:Viewpoint) {
        let run=g.visible
        if b.stage == .camp,let h=g.catalog.halfBoard {
            let p=b.loadIndex==0 ? h.entryphoneUse.p:h.keysafeUse.p
            peg(v3(p,g.catalog.contactY(p)+1.27),view,b.loadIndex==0 ? "RECEPTION":"KEY SAFE",lemon)
        }
        guard let van=run.parcel else {return}
        let y=g.catalog.standingY(van.p,van.storey)
        if b.stage == .open {peg(v3(b.tailPoint(van),y+1.35),view,"",lemon)}
        if b.gates {
            for option in LotDeal.allCases where b.deal != option {
                let p=option.at(van)
                let word=option == .saw ? "PHONE":option.actor.uppercased()
                peg(v3(p,y+(option == .saw ? 0.84:2.16)),view,word,b.focus==option ? lemon:mint)
            }
        }
    }
}
