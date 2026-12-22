import Foundation
import simd

extension Session {
    func openAlbum(_ preferred:String?=nil) {
        ui.previous=ui.page
        ui.album.open(game,preferred)
        if ui.album.printLeaf != nil {game.state.february?.seen=true}
        show(.album)
    }
    func albumPress(_ key:String) {
        let a=ui.album,card=a.card
        let known=game.state.collected.contains(card.id)
        let count=CoastCard.book.count
        if let roll=game.state.february,roll.printable {
            if key=="p" {
                if a.printLeaf==nil {ui.album.photograph(.spread);game.state.february?.seen=true}
                else {ui.album.select(a.index)}
                ui.modalTime=0;game.sound?(.blip);return
            }
            if let page=a.printLeaf {
                switch key {
                case "return","e","space":
                    if page == .spread {ui.album.photograph(roll.ownPrint ? .mine:.theirs)}
                    else if !a.turning || ui.modalTime>=0.47 {
                        ui.album.back.toggle();ui.album.turning=true
                    } else {return}
                case "left","a","up","w":
                    if page != .theirs && roll.nel {ui.album.photograph(.theirs)}
                    else {ui.album.select(count-1)}
                case "right","d","down","s":
                    if page == .theirs && roll.ownPrint {ui.album.photograph(.mine)}
                    else {ui.album.select(0)}
                case "escape","o":
                    if page == .spread {break}
                    ui.album.photograph(.spread)
                case "j","m":ui.album.select(0)
                default:return
                }
                if page != .spread || (key != "escape" && key != "o") {
                    ui.modalTime=0;game.sound?(.blip);return
                }
            } else if (a.index==0 && (key=="left" || key=="a")) ||
                      (a.index==count-1 && (key=="right" || key=="d")) {
                ui.album.photograph(.spread);game.state.february?.seen=true
                ui.modalTime=0;game.sound?(.blip);return
            }
        }
        switch key {
        case "left","a","right","d","up","down","w","s":
            let step=["left","a"].contains(key) ? -1:["up","w"].contains(key) ? -7:["down","s"].contains(key) ? 7:1
            ui.album.select(a.index+step)
        case "j":
            for delta in 1...count {
                let pos=(a.index+delta)%count
                if !game.state.collected.contains(CoastCard.book[pos].id) {
                    ui.album.select(pos);break
                }
            }
        case "return","e","space":
            if known {
                if a.turning && ui.modalTime<0.21 {return}
                ui.modalTime=0
                ui.album.turning=true
                ui.album.back.toggle()
            } else {
                guard game.state.job==nil else {toast("Finish your job to change the route");return}
                guard let next=card.destination(game) else {return}
                game.target(next.id)
                show(.play)
                return
            }
        case "m":
            guard let next=card.destination(game) else {return}
            ui.atlasGroup=next.type == .port ? 3:2
            ui.atlasRow=ui.atlasItems(game).firstIndex(where:{$0.id==next.id}) ?? 0
            ui.pan = .zero;ui.zoom=1
            show(.atlas)
        case "escape","o":
            let previous=ui.previous
            show(previous)
            if previous == .pause {ui.cursor=ui.pauseItems(game).firstIndex(of:"Postcards") ?? 0}
            return
        default:return
        }
        game.sound?(.blip)
    }
    func albumPoint(_ p:V2) {
        if let roll=game.state.february,roll.printable {
            if let page=ui.album.printLeaf {
                if p.x>=1139 && p.x<1520 && p.y>=579 && p.y<=621 && roll.nel && roll.ownPrint {
                    ui.album.photograph(p.x<1327 ? .theirs:.mine);ui.modalTime=0;game.sound?(.blip);return
                }
                if p.y>800 {albumPress(p.x<300 ? "escape":p.x<545 ? "left":p.x<880 ? "right":"p")}
                else if page == .spread && p.x<564 && roll.nel {albumPress("left")}
                else if p.y>109 {albumPress("return")}
                return
            }
            if p.y<118 && p.x>535 && p.x<1122 {albumPress("p");return}
        }
        let grid=p-V2(1139,444)
        if grid.x>=0 && grid.x<385 && grid.y>=0 && grid.y<162 {
            let slot=Int(grid.x/55)+7*Int(grid.y/54)
            if CoastCard.book.indices.contains(slot) {ui.album.select(slot);game.sound?(.blip)}
        } else if p.x>1138 && p.x<1530 && p.y>676 && p.y<754 {
            albumPress("return")
        } else if p.x>70 && p.x<1070 && p.y>136 && p.y<778 {
            albumPress(game.state.collected.contains(ui.album.card.id) ? "return":"m")
        } else if p.y>800 {
            if p.x<290 {albumPress("escape")}
            else if p.x<590 {albumPress(p.x<449 ? "left":"right")}
            else if p.x<1130 {albumPress("j")}
            else {albumPress("m")}
        }
    }
}
