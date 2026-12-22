import Foundation
import simd

/// A day ticket starts a separate road book beside the job. Contract ids
/// are stable across releases. A new stop can go at the head of the board
/// without changing which receipt belongs to a returning player.
struct DayTicketBook {
    static let list=Array(contracts.reversed())
    static let rows=8
    static let y:Float=190,rowHeight:Float=70,titleY:Float=426,titleStep:Float=57
    var playing:Int?
    var row=0,top=0
    var archive:Archive?
    var resume=false,confirm=false
    var scroll:Float=0
    var ticket:Contract {Self.list[row]}
    var billing:String {
        switch ticket.id {
        case 0:return "One master tape. Two transmitters. Take the case up the cliff for extra pay."
        case 1:return "Run the ledgers out past Bodmin. Lose the patrol. For an extra risk, steal the record too."
        case 2:return "Race across the chalk hills. The forest is worth more if you come out the other side."
        case 3:return "Two dead cabinets and three good fuses. Get a whole town back on the air."
        case 4:return "Break into Kelham Works. Steal the keys with a crane and get the Kestrel to Leeds."
        case 5:return "Run a generator over the Pennines. Choose the A66 or take your chances on the ridge."
        case 6:return "Stalk deer with a camera on the way to the summit. Keep it under 52 after Blair."
        case 7:return "One fuse at John o’ Groats. One last broadcast at Dunnet Head. You decide what goes out."
        case 8:return "The press has packed in. Deliver the last edition by the A8 or the coast road."
        case 9:return "Drive the barriers to Kirkwall with a valve older than the van. Mind the bumps."
        case 10:return "Record a mine wheel and the bells of Truro. Mix both into a new station ident."
        case 11:return "One lap. Fifteen roundabouts. Pick your first turn and take on the pace car."
        case 12:return "Cut flowers and a freight plane that won’t wait. Pack the van and make the flight."
        case 13:return "Take a launch into the sound, work the sonar and go ashore on Tresco to tune the watch."
        case 14:return "A bicycle, a reel of film and a crowd in the courtyard. Pick the print and run the projector."
        case BusShift.job:return "Drive the last bus out of the steelworks. Get the night shift onto the train."
        case Vane.job:return "Someone just towed a second car with your plates. Follow the lorry and steal it back."
        case PennyBank.job:return "Win wants a bank robbed. Get past the penny falls and see what’s in the strongroom."
        case ComfortZone.job:return "Watch the mugs, pick a loaner, then get a blue Cairn past a woman with the paperwork."
        case SaleRoom.job:return "A tub of whiting, a borrowed van and a boat that’s for sale twice before breakfast."
        case Platers.job:return "Recover a stolen taxi, shake the tail and mix a live gig. Get it right and they’ll play an encore."
        default:return ticket.brief
        }
    }
    mutating func highlight(_ n:Int) {
        let count=Self.list.count
        row=((n%count)+count)%count
        top=clamp(top,max(0,row+1-Self.rows),min(row,max(0,count-Self.rows)))
        confirm=false
    }
    static func number(_ id:Int)->String {String(format:"%02d",id+1)}
}

extension Canvas {
    func dayTickets(_ g:Game,_ ui:Panels) {
        let book=ui.day,items=DayTicketBook.list,c=book.ticket
        let accent=c.tint,ink=0x172733,red=0xb74227,paper=0xffedc4
        let number=DayTicketBook.number(c.id)
        let speaker=g.state.pitch(c.id).first
        // Old British ticket office, two enamel signs, a cabinet of paper
        // singles and a cream trip card lit from the top of the counter.
        box(0,0,1600,900,0x07141b,0.87)
        fade(0,0,1600,450,0x08131b,0.75,0)
        for x in stride(from:Float(0),through:1600,by:14) {box(x,0,1,900,0x05121a,0.15)}
        disc(V2(79,64),6,orange,0.76+0.23*sin(ui.seconds*2.12))
        text("HARD SHOULDER   /   TICKET OFFICE",100,57,14,mint,.black,.left,1,1.8)
        text("DAY TICKETS",68,90,53,parchment,.black,.left,1,-1.1,0.113)
        text("Start on foot near any job.",1526,83,25,parchment,.black,.right)
        text("Each ticket saves separately. Your main journey stays where you left it.",1526,120,17,mint,.bold,.right)
        let top=DayTicketBook.y,step=DayTicketBook.rowHeight
        box(70,166,1460,1.4,parchment,0.32)
        for i in book.top..<min(items.count,book.top+DayTicketBook.rows) {
            let y=top+step*Float(i-book.top),stop=items[i],live=i==book.row
            let tone=live ? tar:parchment
            box(71,y,571,step-4,live ? lemon:0x162934,live ? 1:0.96)
            box(71,y,7,step-4,live ? orange:stop.tint)
            text(DayTicketBook.number(stop.id),106,y+19,21,live ? tar:stop.tint,.black,.center,1,-0.5)
            box(137,y+14,1,37,tone,0.23)
            text(stop.name,156,y+10,21,tone,.black,.left,1,0,0,420)
            text(stop.zone.uppercased(),157,y+39,12,live ? ink:grayText,.black,.left,1,1.21,0,424)
            if live {compass(V2(608,y+33),10,pi/2,tar)}
        }
        let height=step*Float(min(DayTicketBook.rows,items.count))-4,pitch=height/Float(items.count)
        box(654,top,5,height,grayText,0.21)
        box(654,top+pitch*Float(book.top),5,pitch*Float(min(DayTicketBook.rows,items.count)),mint)
        let n=String(book.row+1)+"   /   "+String(items.count)
        text(n,72,769,14,grayText,.black,.left,1,0.9)
        if book.top+DayTicketBook.rows<items.count {
            text("MORE STOPS    ↓",642,769,13,mint,.black,.right,1,1.1)
        }

        // Print marks and punch holes line up with the detachable stub.
        let x:Float=704,w:Float=824
        panel(x+2,top+9,w,552,9,0x020708,0.68)
        panel(x,top,w,552,9,paper)
        box(x,top+9,w,60,accent)
        text("HS    /    "+c.zone.uppercased(),x+31,top+26,21,tar,.black,.left,1,0.71,0.04,575)
        text("NO.   "+number,x+w-30,top+26,22,ink,.black,.right,1,1.4)
        for j in 0..<65 {
            let col=j%5==0 ? red:ink
            let h:Float=j%5==0 ? 11:4
            box(x+32+Float(j)*11.82,top+80,1.56,h,col,0.51)
        }
        text(c.name.uppercased(),x+29,top+107,44,ink,.black,.left,1,-1.1,0.106,758)
        let portrait=V2(x+32,top+183)
        box(portrait.x-3,portrait.y-3,202,202,ink,0.94)
        airPortrait(speaker.voice,portrait.x,portrait.y,196)
        text(c.sender.uppercased(),x+256,top+186,17,red,.black,.left,1,1.23,0,528)
        paragraph(book.billing,x+256,top+223,19.5,534,ink,.bold)
        let type=g.catalog.site(c.start).type == .sprint ? "TRACK DAY":"ON FOOT"
        text(type,x+32,top+403,14,red,.black,.left,1,1.14,0,196)
        text("FEE",x+256,top+403,14,red,.black,.left,1,1.19)
        text(money(c.payment),x+310,top+397,21,ink,.black,.left,1,0,0,175)
        text("LEAVES",x+552,top+403,14,red,.black,.left,1,1.19)
        text(clockString(DayTicket.stop(c.id)?.hour ?? 0),x+w-34,top+397,21,ink,.black,.right,1,1.1)
        for j in 0..<53 {box(x+18+Float(j)*15,top+442,8.3,1.9,ink,0.41)}
        for edge in [x,x+w] {disc(V2(edge,top+443),12,tar)}
        let archive=book.archive
        let prompt=book.confirm ? "START AGAIN?" : book.resume ? "RESUME":"TAKE TICKET"
        if book.confirm {
            text("Start this ticket again?",x+33,top+469,22,red,.black)
            text("Only this ticket’s autosave will change.",x+33,top+504,16,ink,.bold)
        } else if let run=archive?.run {
            let whereAt=g.world.area(run.pos)
            text(whereAt+"    /    "+clockString(run.hours),x+33,top+469,22,ink,.black,.left,1,0,0,449)
            text("←   →      Resume  /  Start fresh",x+33,top+505,16,red,.bold)
        } else {
            text("Open return",x+33,top+469,22,ink,.black)
            text("Take the job or head out on your own.",x+33,top+504,16,ink,.bold)
        }
        panel(1216,top+467,278,62,6,book.confirm ? red:ink)
        text(ui.hint("RETURN","A")+"   "+prompt,1355,top+489,17,paper,.black,.center,1,0.49,0,246)
        box(70,810,1460,1.4,parchment,0.33)
        text("↑   ↓    Choose a stop      "+ui.hint("RETURN","A")+"    Select",73,842,16,parchment,.bold)
        text(ui.hint("ESC","B")+(book.confirm ? "    Cancel":"    Title screen"),1528,842,16,parchment,.bold,.right)
    }
}
