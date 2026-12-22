import Foundation
import simd

enum FittingTests {
    static func run(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let home=URL(fileURLWithPath:"Build/RailChecks-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:home)}
        let g=Game(c,SaveBank(home));g.automatic=false
        let lines=Outfit.allCases
        let stalls=c.ragStalls
        check(stalls.count==5 && Set(stalls.flatMap{$0.rail})==Set(lines.dropFirst()),"every coat has a home rail")
        check(lines.allSatisfy{$0.price>=0} && Set(lines.map{$0.name}).count==10,"ten different price tickets")
        for rack in stalls {
            g.fresh();g.state.pos=rack.spot;g.state.cash=0;g.refresh()
            check(Set(rack.order)==Set(lines) && rack.order.count==10,"\(rack.town) every row once")
            check(g.enterStall() && g.fitting?.sample.coat == .courier,"\(rack.town) fit the courier on foot")
            let before=g.state.clock
            g.fitKey("right")
            g.fitKey("return");g.fitKey("return")
            check(g.fitting?.confirmed==false && g.state.cash==0 && g.state.wardrobe==nil,
                  "\(rack.town) no credit and no free clothes")
            g.state.cash=3000
            for i in 0..<rack.order.count {
                let item=rack.order[i]
                let cost=i<3 ? item.price-25:item.price
                let bank=g.state.cash
                g.fitting?.choose(i)
                let old=g.state.clothes
                g.fitKey("e")
                if item != .courier {
                    check(g.state.cash==bank && g.state.clothes==old && g.fitting?.confirmed==true,
                          "preview protects the wallet • \(item.name)")
                    g.fitKey("e")
                }
                g.fitKey("e")
                check(g.state.clothes.wearing==RigOut(item) && g.state.cash==bank-cost &&
                      g.state.inOilskins==(item.cut==1),"wear \(item.name) without double charging")
            }
            g.fitKey("f");g.fitKey("t");g.fitKey("e")
            let kit=g.state.clothes
            check(kit.wearing.legs != kit.wearing.coat && kit.bought.count==9 && kit.valid &&
                  g.state.clock==before,"pair owned clothes and keep world time")
            try g.saves.save(g.state,nil)
            g.fresh();g.restore(try g.saves.load())
            check(g.fitting==nil && g.state.clothes==kit,"reload all nine outfits at \(rack.town)")
            g.state.law.level=1
            check(!g.enterStall(),"a wanted driver cannot freeze a chase")
        }
        let original=Wardrobe()
        let wrong=Wardrobe(bought:[.lamp],wearing:RigOut(.lamp,.midnight))
        check(original.valid && !wrong.valid && !Wardrobe(bought:[.courier]).valid &&
              !Wardrobe(bought:[.rain,.rain]).valid,"legacy defaults and valid ownership on both items")
    }
}
