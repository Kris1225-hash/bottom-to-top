import Foundation
import simd

extension Session {
    func openTapes(_ archive:Bool=false) {
        ui.previous=ui.page
        ui.tapeArchive=archive;ui.tapeRow=0
        if !archive {
            let list=game.contacts
            if game.state.done.contains(0) && game.state.story?.consent==nil {
                ui.tapeRow=1
            } else {
                ui.tapeRow=list.firstIndex(where:{$0.at==game.goal?.id && $0.at != nil}) ??
                    list.firstIndex(where:{!$0.evidence}) ?? 0
            }
        }
        show(.tapes)
    }
    func tapePress(_ key:String) {
        let g=game
        let list=g.contacts,record=g.state.story?.tape ?? []
        let n=ui.tapeArchive ? record.count:list.count
        switch key {
        case "escape","n":
            let previous=ui.previous
            show(previous)
            if previous == .pause {ui.cursor=ui.pauseItems(g).firstIndex(of:"Tape box") ?? 0}
            return
        case "left","a","right","d","tab":
            ui.tapeArchive.toggle();ui.tapeRow=0
        case "up","down","w","s":
            if n>0 {ui.tapeRow=(ui.tapeRow+(["up","w"].contains(key) ? -1:1)+n)%n}
        case "t":
            if g.state.story==nil {g.state.story=AirStory()}
            g.state.story?.muted.toggle()
            if g.state.story?.muted==true {g.state.story?.stop()}
        case "return","e","space":
            guard (0..<n).contains(ui.tapeRow) else {return}
            if ui.tapeArchive {
                let item=record[n-1-ui.tapeRow]
                g.state.story?.muted=false
                g.state.story?.queue=item.lines
                g.state.story?.remaining=item.lines.first?.seconds ?? 0
                ui.showHUD=true;show(.play);g.sound?(.accept)
            } else {
                let entry=list[ui.tapeRow]
                guard g.state.job==nil && g.state.ride==nil && g.state.blackbird?.order==nil && !g.state.aboard else {
                    toast("Finish the current trip first");return
                }
                guard let goal=entry.at,let index=g.catalog.lookup[goal],
                      g.world.sameLand(g.state.pos,g.catalog.markers[index].p) else {
                    toast("Take the ferry to the other shore");return
                }
                g.target(goal);show(.play)
            }
            return
        default:return
        }
        g.sound?(.blip)
    }
    func tapePoint(_ p:V2) {
        if p.y>=183 && p.y<=231 && p.x>=106 && p.x<614 {
            ui.tapeArchive=p.x>=365;ui.tapeRow=0;return
        }
        if p.x>=106 && p.x<=614 && p.y>=254 && p.y<693 {
            let count=ui.tapeArchive ? (game.state.story?.tape.count ?? 0):game.contacts.count
            let i=ui.boxStart(count)+Int((p.y-254)/54.8)
            if i<count {ui.tapeRow=i}
            return
        }
        if p.y>=750 && p.y<833 {
            if p.x>1130 {tapePress("return")}
            else if p.x>866 {tapePress("escape")}
            else if p.x>439 {tapePress("t")}
        }
    }
    func conversationPoint(_ p:V2) {
        guard let scene=game.conversation else {return}
        if game.routeSheet {
            if p.y>796 {press("tab")}
            return
        }
        if p.x>=582 && p.x<=1383 && p.y>=409 && p.y<584 {
            let index=Int((p.y-409)/58)
            if scene.replies.indices.contains(index) {game.airChoice=index;game.sound?(.blip)}
        } else if p.x>925 && (355...408).contains(p.y),game.sceneRoute != nil {
            press("right")
        } else if (739...799).contains(p.y) {
            if p.x>=1150 {press("return")}
            else if p.x>873 {press("escape")}
            else if p.x>588 {press("tab")}
            else if p.x>=377 {press("right")}
            else {press("down")}
        }
    }
}
