import Foundation
import simd

extension QA {
    func albumProof()throws {
        let book=CoastCard.book
        let ids=Set(g.catalog.markers.filter{$0.type == .postcard}.map{$0.id})
        guard ids==Set(book.map{$0.id}),ids.count==book.count else {
            throw GameError.message("Card list does not match the roadside plates")
        }
        func verify(_ condition:Bool,_ detail:String)throws {
            if !condition {throw GameError.message("Album • "+detail)}
        }
        var frames=0
        func step(_ held:Set<PadButton>=[]) {
            s.pollPad(PadSample(kind:"DualSense",held:held),1/60)
            s.update(1/60);frames+=1
        }
        func tap(_ button:PadButton){step([button]);step()}
        s.ui.quality=clamp(opt.int("--quality",3),0,3)
        s.start()
        step();tap(.menu);tap(.down);tap(.down);tap(.south)
        try verify(s.ui.page == .album && s.ui.album.index==0,"open on nearest")
        let t=g.state.clock
        try snap("album-chart")
        tap(.l1)
        try verify(s.ui.album.index==book.count-1,"backwards wrap")
        tap(.south)
        try verify(s.ui.page == .play && g.state.goal==g.world.districts.first(where:{$0.id=="orkney"})?.port,"route to North Coast pier")
        try verify(g.state.clock<=t+0.05,"clock advanced under menu")
        let initial=g.state.cash
        for i in book.indices {
            let card=book[i],site=g.catalog.site(card.id)
            for land in [g.catalog.start,g.catalog.site("orkney/card2").p,g.catalog.site("antrim/card0").p] {
                g.state.pos=land
                guard let dest=card.destination(g) else {throw GameError.message("Missing destination")}
                try verify(g.world.sameLand(g.state.pos,dest.p),"unreachable destination")
                if g.world.sameLand(land,site.p) {
                    try verify(dest.id==site.id,"incorrect plate")
                } else {
                    try verify(dest.type == .port && g.world.crossing(dest.id) != nil,"closed ferry route")
                }
            }
            g.state.pos=site.p
            g.target(site.id)
            g.resetScene();g.showIntro=0
            s.camera.recenter(g);s.lastPose=nil;s.time=0
            step()
            try verify(g.closest?.id==site.id,"collision or marker overlap at "+site.id)
            tap(.south)
            try verify(g.state.collected.count==i+1 && g.state.collected.last==site.id && g.state.goal==nil,"collect "+card.id)
            let cash=g.state.cash
            tap(.south)
            try verify(g.state.cash==cash && g.state.collected.count==i+1,"repeat reward")
            if i==0 {
                s.press("o")
                try snap("first-print")
                try verify(s.composer.printReady(card.photo),"no first print")
                s.composer.hud.unavailable.insert(card.photo)
                try snap("collected-map")
                try verify(s.composer.hud.printName==nil,"unavailable photograph did not fall back to a map")
                s.composer.hud.unavailable.remove(card.photo)
                tap(.west)
                try verify(s.ui.album.index==1,"next missing")
                tap(.touch)
                try verify(s.ui.page == .atlas && s.ui.atlasItems(g)[s.ui.atlasRow].id==book[1].id,"map on selected card")
                tap(.l3);tap(.l1)
                try verify(s.ui.album.index==0,"reopen from atlas")
                tap(.south)
                for k in 0...13 {
                    step()
                    _=try frame(k==1 ? "print-flipping":"")
                }
                try verify(s.ui.album.back,"turn over")
                try snap("first-message")
                tap(.east)
                try verify(s.ui.page == .atlas,"return to atlas")
                tap(.east)
                try verify(s.ui.page == .play,"return to road")
            }
        }
        try verify(g.state.cash==initial+150*book.count,"earnings")
        g.store();g.fresh();g.load()
        try verify(g.state.collected==book.map{$0.id} && g.state.cash==initial+150*book.count,"save and restore")
        s.press("o")
        try verify(s.ui.album.index==book.count-1,"last pickup after load")
        let now=g.state.clock
        for i in book.indices {
            tap(.r1)
            let card=book[i]
            try verify(s.ui.album.index==i && !s.ui.album.back,"browse to "+card.id)
            try autoreleasepool {
                _=try frame("album-"+card.photo,sync:true)
                try verify(s.composer.printReady(card.photo),"texture "+card.photo)
                tap(.south)
                for _ in 0...13 {step()}
                _=try frame("note-"+card.photo)
            }
        }
        try verify(g.state.clock==now,"time passed during album")
        s.hover(V2(1158,465),true)
        try verify(s.ui.album.index==0,"hit-test first slot")
        s.hover(V2(875,610),true)
        try verify(s.ui.album.back,"mouse flip")
        s.hover(V2(95,855),true)
        try verify(s.ui.page == .play,"exit")
        log("PASS • \(ids.count) plates, photos and messages • \(ids.count*3) route choices • £\(g.state.cash-initial) once • manual save reload • \(frames) simulated DualSense frames and mouse hit tests")
        try saveLog("album.txt")
    }
}
