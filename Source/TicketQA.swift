import Foundation
import simd

extension QA {
    /// Exercise real menu navigation, campaign slots, delayed writes and
    /// both the keyboard and pointer paths under the test-only profile.
    func ticketAudit()throws {
        let main=s.journeyBank
        guard main.dir.standardizedFileURL==out.appendingPathComponent("TestProfile").standardizedFileURL,
              main.preview==nil else {throw GameError.message("Day tickets need an isolated profile")}
        s.ui.quality=clamp(opt.int("--quality",1),0,r.ray==nil ? 2:3)
        var checks=0
        func check(_ ok:Bool,_ reason:String)throws {
            guard ok else {throw GameError.message("Day tickets • "+reason)}
            checks+=1
        }
        func settle(_ n:Int=24) {for _ in 0..<n {s.update(1/60)}}
        func press(_ key:String) {s.press(key);settle(1)}
        func tap(_ key:PadButton) {
            for i in 0...6 {s.pollPad(PadSample(held:i<3 ? [key]:[]),1/60);s.update(1/60)}
        }
        func choose(_ item:String)throws {
            let list=s.ui.page == .title ? s.ui.titleItems:s.ui.pauseItems(g)
            guard let i=list.firstIndex(of:item) else {throw GameError.message("Missing "+item)}
            for _ in 0..<list.count {
                if i==s.ui.cursor {break}
                press("down")
            }
            try check(i==s.ui.cursor,"Could not select "+item)
            press("return")
        }
        func leave()throws {
            press("escape");try check(s.ui.page == .pause,"Unable to pause")
            try choose("Title screen")
            try check(s.ui.page == .title && g.saves === main,"Title retained the ticket bank")
        }
        func plate(_ name:String)throws {
            s.update(1/60);try snap("day-"+name)
        }

        var signatures=Set<Int>()
        let stamp=Canvas(s.composer.letterpress)
        for key in ["senga","rafferty","donnie","dot","shug","beattie",
                    "hedley","dace","halves","jory","nance","treve","martin","loveday"] {
            stamp.clear();stamp.airPortrait(key,0,0,256)
            try check(stamp.v.count>350 && stamp.v.count<46000 && stamp.v.count%3==0,"Bad print size • "+key)
            try check(stamp.v.allSatisfy{(-0.01...256.01).contains($0.pos.x) && (-0.01...256.01).contains($0.pos.y)},"Crop • "+key)
            var fingerprint=Hasher()
            for v in stamp.v {fingerprint.combine(v.pos);fingerprint.combine(v.color)}
            try check(signatures.insert(fingerprint.finalize()).inserted,"Repeated air print • "+key)
            log("Cast   "+key+"    "+String(stamp.v.count/3)+" triangles")
        }
        let tickets=DayTicketBook.list
        let inventory=tickets.map{$0.id}
        try check(Set(inventory)==Set(contracts.indices) && inventory.count==contracts.count,"Missing ticket")
        g.automatic=true
        var mainRun=Run(g.catalog)
        mainRun.cash=621
        try main.save(mainRun,nil)
        mainRun.cash=622
        try main.save(mainRun,nil,auto:true)
        let master=try [main.manual,main.autosave].map{try Data(contentsOf:$0)}
        s.ui.hasSave=true;s.ui.latest=main.latest()
        s.show(.title);settle()
        try plate("title")
        try choose("Day tickets")
        try check(s.ui.page == .tickets,"No ticket office")
        s.press("return")
        try check(s.ui.page == .tickets,"Double tap skipped the board")
        settle()
        try plate("office")
        s.hover(V2(295,DayTicketBook.y+96),true)
        try check(s.ui.day.row==1,"Cannot click ticket")
        s.scroll(1)
        try check(s.ui.day.row==0,"Cannot scroll tickets")
        s.press("up")
        try check(s.ui.day.row==tickets.count-1,"Top wrap")
        s.press("down")
        try check(s.ui.day.row==0,"Bottom wrap")
        try check(s.ui.day.top==0,"Selection off first page")
        for (i,c) in tickets.enumerated() {
            let id=c.id,code=DayTicketBook.number(id)
            if i>0 {press("down")}
            settle()
            try check(s.ui.day.row==i && s.ui.day.ticket.id==id && s.ui.day.top<=i && i<s.ui.day.top+DayTicketBook.rows,"Lost stop "+code)
            stamp.clear()
            let bottom=stamp.paragraph(s.ui.day.billing,0,223,19.5,534,tar,.bold)
            try check(bottom<395,"Billing overlaps the fee on "+code)
            if opt.has("--all-tickets") || [0,10,16].contains(id) {try plate("ticket-"+code)}
            if s.ui.day.resume {
                press("right");press("return")
                try check(s.ui.day.confirm,"Overwrote a ticket");settle()
            }
            if i==1 {s.hover(V2(1300,683),true)}
            else if i==2 {
                for _ in 0...28 {s.pollPad(PadSample(),1/60);s.update(1/60)}
                tap(.south)
            } else {press("return")}
            try check(s.ui.page == .play && s.ui.day.playing==id && g.saves.dir==s.dayBank(id).dir,"Could not use "+code)
            try check(g.state.job==nil && !g.state.motoring && g.state.goal==c.start,"Spawned with progress "+code)
            try check(distance(g.state.pos,g.catalog.site(c.start).p)<75,"Too far from "+c.name)
            settle(12)
            if opt.has("--all-tickets") || [0,11,17,18,19].contains(id) {try plate("foot-"+code)}
            g.state.cash=4100+id
            press("k")
            try check((try g.saves.load()).run.cash==4100+id,"Manual left ticket "+code)
            g.state.cash=5300+id
            if i==0 {
                press("escape");try plate("pause");press("escape")
            }
            try leave()
            try check((try s.dayBank(id).load(auto:true)).run.cash==5300+id,"Autosave lost "+code)
            try check(s.ui.latest?.run.cash==622,"Campaign continue changed")
            try choose("Day tickets");settle()
            try check(s.ui.day.resume && s.ui.day.archive?.run.cash==5300+id,"Missing local return "+code)
            if i==0 {
                try plate("resume")
                press("right");press("return");settle()
                try check(s.ui.day.confirm,"Fresh start had no confirmation")
                try plate("confirm")
                press("escape");settle()
                try check(s.ui.day.resume && !s.ui.day.confirm,"Cancel lost local return")
            }
            press("return")
            try check(g.state.cash==5300+id && s.ui.page == .play,"Did not resume "+code)
            press("l");try check(g.state.cash==4100+id,"Cross-ticket manual load "+code)
            try leave()
            try choose("Day tickets")
            log("Ticket "+code+"  "+c.name+"   /   manual + resume + reload")
        }
        settle()
        press("escape");try choose("Continue")
        try check(s.ui.day.playing==nil && g.state.cash==622,"Lost mainland journey")
        press("l")
        try check(g.state.cash==621,"Wrong manual profile after continuing")
        s.saveQueue.sync{}
        try check(try [main.manual,main.autosave].map{try Data(contentsOf:$0)}==master,"Journey save bytes changed")
        for id in inventory {
            try check((try s.dayBank(id).load()).run.cash==4100+id,"Ticket clobbered by later visit")
        }
        g.automatic=false
        log("PASS • "+String(checks)+" checks • "+String(tickets.count)+" independent tickets • main road book byte identical")
        try saveLog("tickets.txt")
    }
}
