import Foundation
import simd

extension Session {
    func dayBank(_ id:Int)->SaveBank {
        let dir=journeyBank.dir.appendingPathComponent("Day tickets",isDirectory:true)
        return SaveBank(dir.appendingPathComponent("Trip-"+DayTicketBook.number(id),isDirectory:true))
    }
    func chooseDay(_ row:Int) {
        ui.day.highlight(row)
        ui.day.archive=dayBank(ui.day.ticket.id).latest()
        ui.day.resume=ui.day.archive != nil
    }
    private func ticketBack(){
        if ui.day.confirm {
            ui.day.confirm=false;ui.day.resume=ui.day.archive != nil
            ui.modalTime=0
        } else {
            ui.day.archive=nil
            show(.title)
            ui.cursor=ui.titleItems.firstIndex(of:"Day tickets") ?? 0
        }
    }
    func ticketKey(_ key:String,_ up:Bool,_ down:Bool,_ forward:Bool,_ back:Bool) {
        if back {ticketBack();return}
        if forward {
            guard ui.modalTime>=0.34 else {return}
            let id=ui.day.ticket.id
            guard DayTicket.available(id,game.catalog) else {toast("Stop unavailable");return}
            if !ui.day.resume && ui.day.archive != nil && !ui.day.confirm {
                ui.day.confirm=true;ui.modalTime=0
                return
            }
            let archive=ui.day.resume ? ui.day.archive:nil
            ui.day.confirm=false;ui.day.archive=nil
            start(archive,day:id)
            if archive==nil {game.store(true)}
            toast("Day ticket  /  "+contracts[id].name)
            return
        }
        guard !ui.day.confirm else {return}
        if up || down {
            chooseDay(ui.day.row+(down ? 1:-1));game.sound?(.blip)
        } else if ui.day.archive != nil && (key=="left" || key=="right" || key=="a" || key=="d") {
            ui.day.resume.toggle();game.sound?(.blip)
        }
    }
    func ticketWheel(_ amount:Float) {
        guard !ui.day.confirm else {return}
        ui.day.scroll=clamp(ui.day.scroll-amount,-3,3)
        let distance=Int(ui.day.scroll)
        if distance != 0 {
            ui.day.scroll-=Float(distance)
            let row=clamp(ui.day.row+distance,0,DayTicketBook.list.count-1)
            if row != ui.day.row {chooseDay(row)}
        }
    }
    func ticketPoint(_ p:V2,_ down:Bool) {
        guard down else {return}
        if p.y>810 && p.x>1120 {ticketBack();return}
        if p.x>1210 && p.x<1501 && p.y>=650 && p.y<729 {
            ticketKey("return",false,false,true,false);return
        }
        if ui.day.confirm {return}
        if ui.day.archive != nil && p.x>710 && p.x<1203 && p.y>640 && p.y<741 {
            ui.day.resume.toggle();game.sound?(.blip)
        } else if p.x>=70 && p.x<646 {
            let index=Int(floor((p.y-DayTicketBook.y)/DayTicketBook.rowHeight))
            if (0..<DayTicketBook.rows).contains(index),index+ui.day.top<DayTicketBook.list.count {
                let n=ui.day.top+index
                if n != ui.day.row {
                    // Don't scroll the row under the pointer on a click.
                    chooseDay(n);game.sound?(.blip)
                }
            }
        }
    }
}
