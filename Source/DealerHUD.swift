import Foundation
import simd

/// The printed part of a deal stays on the lower edge. No prices or
/// outcome previews until Jo has actually heard an offer.
extension DemoRun {
    var papers:(name:String,strap:String,ink:Int,voice:String,a:String,b:String) {
        if page == .invitation {
            return ("Imogen Last","UPPER DECK     /     FIELD SALES",0xe9c9a4,"imogen",
                    "I’ve come for the car.","Comfort sent me.")
        }
        if page == .ledger {
            return ("Reg’s biscuit tin",stoleTin ? "EMPTY     /     £312 MISSING":"CASH IN HAND     /     £312",0xb7deda,"reg",
                    "Close the book",stoleTin ? "Put the tin down":"Pocket the £312")
        }
        switch challenge {
        case .marina:return ("Sign it out","REG ODELL     /     £1 AND THE CAR",0xacf2da,"reg",
            stoleTin ? "Give him back the £312":"She sold it to pay you all.",
            stoleTin ? "Keep the money":"She says sorry it’s late.")
        case .pitch:return ("Sign it over","COMFORT ADDO     /     £1,800 AND A BOAT",0xffd36f,"comfort",
            "Reg told them there were two.","You sold her the directions.")
        case .sell:return ("The whole lot","IMOGEN LAST     /     £9,300",0xebb7a7,"imogen",
            "Take the money","I’ll keep looking")
        case .wrong:return ("The clean one","COMFORT ADDO     /     £1,500",0xffd36f,"comfort",
            "Sell Dilys’s car","Don’t sell")
        case .keep:return ("Out on approval","NO PAYMENT     /     KEEP THE SIX",0xd7e6ae,"jo",
            "Keep the demonstrator","Go back")
        case nil:return ("","",0x99edda,"jo","","")
        }
    }
}

enum DealerForm {
    static func button(_ point:V2,cups:Bool)->Int? {
        guard point.y>=730 && point.y<=805 else {return nil}
        let span:Float=cups ? 238:374
        let count=cups ? 3:2
        let x=point.x-800+Float(count)*span*0.5
        guard x>=0 && x<Float(count)*span,x.truncatingRemainder(dividingBy:span)<span-6 else {return nil}
        return Int(x/span)
    }
}

extension Canvas {
    func examPanel(_ g:Game,_ ui:Panels,_ view:Viewpoint,_ d:DemoRun) {
        let n=clamp(Int(d.attention)-1,0,3)
        let title=["UPHOLSTERY","DRIVER’S DOOR","ODOMETER","BOOT"][n]
        let deck=d.flash==ComfortZone.Car.rooftop.rawValue ? "ROOF":"LEVEL 1"
        fade(0,697,1600,203,0x061219,0,0.82)
        airCaption(g,ui,view)
        text("CAR PARK 4    /    "+deck,57,769,15,lemon,.black,.left,1,1.17)
        text(title,56,796,31,parchment,.black,.left,1,0.40)
        for i in 0...3 {
            box(57+Float(i)*64,849,59,4,i==n ? lemon:parchment,i==n ? 1:0.56)
        }
        let input=ui.padActive ? ui.padName("A")+"  Inspect next      "+ui.padName("Y")+"  Drive":"E  Inspect next      F  Drive"
        text(input,1540,817,20,parchment,.bold,.right,1,0.3)
    }
    func dealerPanel(_ g:Game,_ ui:Panels,_ d:DemoRun,_ page:DemoPage,_ view:Viewpoint) {
        let dark=0x08222c
        let cups=page == .cups
        fade(0,0,1600,212,0x04161e,0.42,0)
        fade(0,534,1600,366,0x04161e,0,0.76)
        airCaption(g,ui,view)
        let back=ui.hint("F","B")
        let confirm=ui.hint("E","A")
        let arrow=ui.padActive ? "D-PAD":"←    →"
        func option(_ n:Int,_ label:String,_ selected:Bool,_ c:Int,_ enabled:Bool=true) {
            let span:Float=cups ? 238:374
            let x:Float=800+span*(Float(n)-(cups ? 1.5:1))
            let fill=selected ? c:dark
            let ink=selected ? dark:parchment
            panel(x,734,span-7,69,6,0x000000,0.26)
            panel(x,731,span-7,69,6,fill,0.985)
            if selected {
                box(x+12,750,4,31,dark)
                box(x+20,750,1.7,31,dark)
            }
            text(label,x+(span-7)*0.5+(selected ? 6:0),756,cups ? 17.5:18,ink,.black,.center,enabled ? 1:0.56,cups ? 0.74:0.04,0,span-65)
        }
        let help:String
        if cups {
            let m=d.mugs
            let main=m.finished ? ["Quickest one on the lot","Brown. That’s the character.","Comes with an armchair"][m.loan ?? 0]:
                m.chosen != nil ? "Let’s have a look…":m.ready ? "Which mug?":"Follow the quick key"
            let ribbon=m.finished ? "C O M F O R T     /     A P P R O V E D":"C O M F O R T     /     C O U R T E S Y"
            panel(575,626,450,89,6,dark,0.95)
            text(ribbon,800,643,12.4,0xffcd5d,.black,.center,1,0.48)
            text(main,800,668,26,parchment,.black,.center,1,0,0,410)
            for i in 0..<3 {
                let shown=m.chosen != nil && m.seen(m.reward(i))
                let title=shown ? ["RALLY","ESTATE","HATCH"][m.reward(i)]:["LEFT","MIDDLE","RIGHT"][i]
                option(i,title,(m.ready || m.chosen != nil) && (m.chosen ?? m.cursor)==i,0xffd056,m.ready || shown)
            }
            let next=m.finished ? confirm+"  Take the keys":m.ready && m.chosen == nil ? arrow+"  Choose      "+confirm+"  Lift":"Watch the hands"
            help=next+"         "+back+"  Use your own transport"
        } else {
            let p=d.papers
            if page == .ledger {dealerRegister(d)}
            panel(426,609,741,108,6,dark,0.977)
            airPortrait(p.voice,438,619,88,ui.seconds)
            text(p.strap,548,630,14.2,p.ink,.black,.left,1,1.3)
            text(p.name,548,656,33,parchment,.black)
            for i in 0..<2 {option(i,i==0 ? p.a:p.b,i==d.cursor,p.ink)}
            help=arrow+"  Choose       "+confirm+"  Confirm       "+back+"  Back"
        }
        text(help,800,828,16.1,parchment,.bold,.center,1,0.36)
        if g.noticeClock>0 && g.notice != "" {
            text(g.notice,1550,50,15,lemon,.bold,.right,1,0,0,302)
        }
    }

    /// The first four rows are sequential. The final entry is a folded
    /// page marking the owner's car on level one.
    func dealerRegister(_ d:DemoRun) {
        let ink=0x183645,lead=0x964534,stock=0xefe5c6
        panel(419,205,769,392,6,0x030911,0.33)
        panel(407,192,782,397,6,0x29524f)
        panel(420,198,760,382,4,stock)
        box(434,199,8,381,0x978363,0.3)
        for i in 0...5 {
            let y=229+Float(i)*62
            disc(V2(452,y),6,ink)
            line(V2(416,y-2),V2(451,y),5,0xb6b9a5)
            line(V2(416,y-3),V2(451,y-1),1,0xfffdd7)
        }
        text("MERIDIAN   /   No. 4",480,223,15,lead,.black,.left,1,1.7)
        text("Vehicle register",479,246,33,ink,.black)
        text("R. ODELL",1144,254,15,ink,.mono,.right)
        line(V2(478,294),V2(1144,294),3,ink)
        let columns:[Float]=[483,558,735,919]
        for (i,h) in ["NO","NAME","OUT","NOTES"].enumerated() {
            text(h,columns[i],307,13.6,lead,.black,.left,1,1.76)
            if i>0 {box(columns[i]-14,299,1.15,238,lead,0.47)}
        }
        let lines=[["01","C. Addo","41,870 miles","4.10   Back by six"],
                   ["02","Barbara","Coffee Hall","Told her two"],
                   ["03","Mr Iqbal","Bradwell","Told him two"],
                   ["04","The twins","Beanhill","Told them two"],
                   ["17","Dilys","Stantonbury","Told her two"]]
        for (i,row) in lines.enumerated() {
            let y:Float=337+Float(i)*42
            box(478,y-7,666,1,0x567e87,0.56)
            if i==0 {box(722,y-3,171,31,0xffcd34,0.5)}
            for (j,a) in row.enumerated() {text(a,columns[j],y+3,17.1,ink,.mono)}
        }
        text("Drives it anyway. Thursdays, for the big shop.",558,545,14.4,lead,.bold,.left,1,0.6)
    }
}

extension Canvas {
    func gridLocation(_ s:Run)->String? {
        if let here=s.storey,here != .outside {
            if here == .deck(0) {return "Meridian   /   Ground"}
            if here == .deck(2) {return "Meridian   /   Roof"}
            return "Meridian   /   "+here.label.capitalized
        }
        if ComfortZone.pitch.distanceTo(s.pos)<0.07 {return "Comfort Zone"}
        return nil
    }
    func gridCue(_ d:DemoRun,_ g:Game,_ ui:Panels)->String? {
        let state=g.state
        if let left=d.lawDelay {return String(format:"Reg’s call   /   %.1f s   /   make distance",left)}
        switch d.stage {
        case .inspect:
            if d.route == .show {return "Keys ready    /    Imogen rides shotgun"}
            if d.route == .roll {return d.unlock ? "Unlocked    /    Handbrake only":"Click the key beside the car"}
            if let here=state.storey,here.inside {
                if d.chime>0 && d.flash==nil {
                    return d.chime>1.33 ? "One reply     /     Level one":"Two replies    /    One on the roof"
                }
                return d.readBook ? "41,870 miles out   /   "+ui.hint("B","LB")+" plipper":(d.feePaid==true ? "£1 ticket":"No ticket")+"   /   Check ground or upstairs"
            }
        case .descent:
            if d.wrong {return "Return to level 1 or exit via H6"}
            if d.silent {
                return (d.rattles==0 ? "Quiet":"Rattle   /   1 of 2")+"    /    "+ui.hint("SPACE","X")+" to slow    /    no brake lights"
            }
            if state.storey?.aboveGround == true {return "Follow the down arrows to ground"}
            return (d.feePaid==true ? "Paid":"No ticket")+"    /    H6   barrier       V8   truck"
        case .choice:
            if !d.wrong && g.showOffer==nil {
                return ui.hint("G","D-PAD RIGHT")+"   change buyer   /   "+metric(g.nav.distance)+"   "+(g.goal?.title ?? "")
            }
        case .settle:return ui.hint("E","A")+"  finish    /    "+(d.deal?.label ?? "")
        default:break
        }
        return nil
    }
}
