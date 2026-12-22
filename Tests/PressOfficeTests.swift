import Foundation
import simd

enum PressOfficeTests {
    static func run(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let bank=SaveBank(URL(fileURLWithPath:"Build/PressProfile",isDirectory:true))
        let g=Game(c,bank)
        g.automatic=false;g.fresh()
        let fresh=Run(c)
        let first=PaperFile()
        var pages=first
        check(Wrapper.articles.count>=145 && Set(PressCopy.stories.map(\.key)).count==PressCopy.stories.count,
              "Every copy desk item has its own key")
        var good=true,serial=true
        for n in 0..<15 {
            var today=fresh
            today.clock=Float(n*480)
            for ed in Wrapper.editions {
                let issue=pages.collect(ed.id,today)
                let words=issue.stories
                let dup=pages.collect(ed.id,today)
                if !issue.valid || issue.classifieds.count != 4 || issue.hint==nil ||
                    words.count != 3 || issue != dup || words.contains(where:{!$0.key.hasPrefix("local/") || $0.key=="local/cumbria-baby"}) {
                    good=false;print("Issue",issue)
                }
                if Set(["small/sofa","small/mugs","small/picnic","small/half-ticket","small/half-found"]).intersection(issue.classifieds).count>0 {serial=false}
            }
        }
        check(good && pages.valid && pages.copies.count==12 && pages.printing==180,"180 editions, unchanged on repeat pickup, without spoilers")
        for series in ["milk","parrot","susan"] {
            let a=pages.sequences[series+"-one"] ?? 1000,b=pages.sequences[series+"-two"] ?? -1
            serial=serial && b-a>=3
        }
        check(serial && (pages.sequences["milk-three"] ?? -1)>(pages.sequences["milk-two"] ?? 500),"Small ads wait for the player and for earlier letters")
        var proof=fresh
        proof.done=[0,1,5,7,8,15]
        let back=proof.paperBackfill
        check(back.news.count==5 && !back.news.contains(where:{$0.hasPrefix("job/7/")}),"A road book without an ending or desk never invents an ending")
        proof.makeNews("hotwired");proof.makeNews("hotwired")
        let archive=proof.papers!.collect("mk",fresh)
        proof.makeNews("bus")
        check(proof.papers?.news.count==2 && proof.papers?.copies.first==archive &&
              archive.lead=="street/hotwired" && proof.papers?.issue("mk",clock:0).lead=="street/bus","Print is a snapshot, news is live")
        var invalid=back;invalid.news.append("street/invented");check(!invalid.valid,"Unknown stories cannot load")
        invalid=pages;invalid.copies.append(invalid.copies[0]);check(!invalid.valid,"Duplicate copies cannot load")
        var route=fresh
        route.car=c.vehicles[0]
        route.parked.removeAll{$0.id==route.car?.id}
        func pass(_ line:Float) {
            route.pos=V2(0,line+0.2);route.paperMile(V2(0,line-0.2))
        }
        pass(35000);check(route.papers?.stamps==nil,"A northern start is not a mainland crossing")
        for line:Float in [80,8000,18000,28000,35000] {pass(line)}
        check(route.papers?.stamps==31,"The five mainland road stamps stay in order")
        var reachable=0
        for place in c.paperPlaces {
            g.state.pos=place.stand
            g.state.yaw=angle(place.yaw+pi)
            g.refresh()
            if g.paperPlace?.id != place.id {print("press site",place.id,"unreachable",g.closest?.id ?? "-");continue}
            g.action()
            if g.reader?.source==place.id {reachable+=1} else {print("press site",place.id,"overridden",g.closest?.id ?? "-")}
            g.reader=nil
        }
        check(reachable==c.paperPlaces.count,"The public action reaches each of the 50 boxes and kiosks")
        g.fresh()
        let at=c.paperPlaces.first{$0.id==102}!
        g.state.pos=at.stand;g.state.law.level=1
        check(g.paperPlace==nil,"Pursuits cannot be paused by a dispenser")
        g.state.law.level=0;g.refresh();g.action()
        let time=g.state.clock,start=g.state.pos
        for _ in 0..<64 {g.step(1/60,Control())}
        check(g.reader?.opening==false && g.state.clock==time && g.state.pos==start,"Reading holds the live simulation")
        g.paperKey("space");g.paperKey("6");g.paperKey("return");g.paperKey("a")
        let puzzle=g.reader?.selectedPuzzle ?? -1
        check(g.state.papers?.clippings.count==1 && g.state.papers?.crossword(puzzle).filledCount==1,"Clip and pencil are distinct controls")
        g.paperKey("escape");g.paperKey("escape")
        for _ in 0..<34 {g.step(1/60,Control())}
        check(g.reader==nil,"Closing the last page puts it in your pocket")
        try bank.save(g.state,nil)
        let copy=Game(c,bank)
        copy.restore(try bank.load())
        copy.pocketPaper();copy.paperKey("6")
        check(copy.reader?.selectedPuzzle==puzzle && copy.state.papers?.clippings==g.state.papers?.clippings &&
              copy.state.papers?.puzzles==g.state.papers?.puzzles,"Manual save restores paper, cuttings and exact pencil state")
    }
}
