import Foundation
import simd

enum BiscuitTests {
    private enum Failure:Error {case scenario(String)}

    static func run(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let root=URL(fileURLWithPath:"Build/BiscuitRoadBooks",isDirectory:true)
            .appendingPathComponent(UUID().uuidString)
        defer {try? FileManager.default.removeItem(at:root)}
        let scene=Scenes(c:c,root:root)
        let cases:[(String,()->Bool)]=[
            ("valid dry stone and gate placement", {scene.geometry()}),
            ("invalid and legacy tin road books", {(try? scene.archives())==true})
        ]
        for (name,test) in cases {check(test(),"Biscuit tins • "+name)}
        do {
            try scene.took()
            check(true,"Biscuit tins • quiet gap, cash once, earned second visit and genuine glass token")
        } catch {check(false,"Biscuit tins • Plain take branch • "+String(describing:error))}
        do {
            try scene.exchange()
            check(true,"Biscuit tins • donate, four physical swaps and a stamped postcard across the sea")
        } catch {check(false,"Biscuit tins • connected exchange • "+String(describing:error))}
    }

    private struct Scenes {
        let c:Catalog
        let root:URL
        var f:V2 {dir(BiscuitSites.gapYaw)}
        var across:V2 {right(f)}
        var gap:V2 {BiscuitSites.gap}

        func expect(_ result:@autoclosure()->Bool,_ detail:String)throws {
            if !result() {throw Failure.scenario(detail)}
        }

        func site(_ id:BiscuitLocation)throws->BiscuitSite {
            guard let spot=c.biscuitSites.first(where:{$0.location==id}) else {
                throw Failure.scenario("Missing real site \(id)")
            }
            return spot
        }

        func game(_ key:String)->Game {
            let g=Game(c,SaveBank(root.appendingPathComponent(key)))
            g.automatic=false;g.routeEnabled=false;g.crowdClock=3600;g.weather = .fixed
            return g
        }

        func stage(_ g:Game,_ at:V2) {
            g.state.pos=at;g.state.yaw=0;g.state.velocity = .zero
            g.state.car=nil;g.state.speed=0;g.transfer=nil;g.crowdClock=3600
            g.refresh()
        }

        func walk(_ g:Game,_ to:V2,_ radius:Float=0.14,
                  observe:((Game)->Void)?=nil)throws {
            let frames=Int(ceil(distance(g.state.pos,to)/3.95*60))+100
            for _ in 0..<frames where distance_squared(g.state.pos,to)>sq(radius) {
                g.step(1/60,Control(movement:unit(to-g.state.pos)))
                observe?(g)
            }
            try expect(distance_squared(g.state.pos,to)<=sq(radius+0.01),
                       "walk stalled from \(g.state.pos) en route to \(to)")
            for _ in 0..<5 {g.step(1/60,Control());observe?(g)}
        }

        func archive(_ g:Game)throws {
            let book=g.state.biscuits,cash=g.state.cash
            try g.saves.save(g.state,g.checkpoint)
            g.restore(try g.saves.load())
            g.crowdClock=3600
            try expect(g.state.biscuits==book && g.state.cash==cash &&
                       g.biscuitVisit==nil,"road book changed the contents or restored a propped lid")
        }

        func reachPlain(_ g:Game)throws {
            let tin=try site(.plain)
            try walk(g,gap-f*1.62)
            try walk(g,tin.stand)
            try expect(g.biscuitNearby?.location == .plain,"could not reach the plain tin on foot")
        }

        func open(_ g:Game,_ title:String)throws {
            g.action()
            try expect(g.biscuitPage?.head==title,
                       "expected \(title), found \(g.biscuitPage?.head ?? "no accessible tin")")
        }

        func choose(_ g:Game,_ move:BiscuitMove)throws {
            guard let page=g.biscuitPage,let i=page.options.firstIndex(where:{$0.move==move}),
                  let visit=g.biscuitVisit else {
                throw Failure.scenario("choice \(move) is missing from the tin")
            }
            if visit.cursor != i {_=g.browseBiscuit(i-visit.cursor)}
            g.action()
        }

        func leavePlain(_ g:Game)throws {
            try walk(g,gap-f*1.62)
            try walk(g,gap-f*0.48)
            try walk(g,gap+f*2.0)
            try walk(g,gap+f*32)
        }

        func returnPlain(_ g:Game)throws {
            try walk(g,gap+f*2.0)
            try reachPlain(g)
        }

        func geometry()->Bool {
            guard let west=try? site(.plain),let gate=try? site(.carrick),
                  let postcard=c.lookup["antrim/card1"] else {return false}
            let pads=[west,gate]
            let quiet=BiscuitSites.windGain(at:gap)
            let plainAccess=c.clearForFoot(gap,0.38) && (0...12).allSatisfy {
                c.clearForFoot(gap+f*(Float($0)*0.25-1.5),0.38)
            }
            let edgeQuiet=BiscuitSites.windGain(at:gap+across*0.55)
            let farOffsets=[across*2.0,across*(-2.0),f*3.2,f*(-3.2)]
            return quiet<0.04 && (0.12...0.62).contains(edgeQuiet) &&
                   farOffsets.allSatisfy{BiscuitSites.windGain(at:gap+$0)==1} &&
                   pads.allSatisfy{
                       c.clearForFoot($0.stand,0.38) && c.world.pedestrianEdge($0.p)>12 &&
                       distance_squared($0.stand,$0.p)<sq(1.45) &&
                       abs(c.contactY($0.p)-$0.ground)<0.001 &&
                       length_squared(c.countryCollision($0.stand,0.40))<0.001
                   } && plainAccess &&
                   distance_squared(c.markers[postcard].p,gate.p)>sq(6) &&
                   !c.clearForFoot(gate.p,0.2) &&
                   c.markers.allSatisfy{distance_squared($0.p,west.p)>sq(6) &&
                                        distance_squared($0.p,gate.p)>sq(6)}
        }

        func took()throws {
            let g=game("plain-take")
            let west=try site(.plain)
            let cash=g.state.cash
            stage(g,gap+f*2.8)
            try expect(g.biscuitWindGain==1 && g.biscuitNearby==nil,"the tin announced itself before the lintel")
            var stayedQuiet:Float=1
            try walk(g,gap) {stayedQuiet=min(stayedQuiet,$0.biscuitWindGain)}
            try expect(stayedQuiet<0.05,"walking through the real gap did not lower the wind")
            try reachPlain(g)
            g.state.car=Parked(id:8600,p:west.stand,yaw:west.yaw,model:.hatch,color:0xc5b49d)
            try expect(g.biscuitWindGain==1 && g.biscuitNearby==nil && !g.useBiscuit(),
                       "the quiet and reach apply while driving")
            g.state.car=nil
            try open(g,"YOUR TURN")
            try choose(g,.takeForty)
            try expect(g.state.cash==cash+40 && g.state.biscuits?.progress.turn == .took &&
                       g.biscuitPage?.sterling==0,"taking the money did not move the actual notes")
            try archive(g)
            try open(g,"YOUR TURN")
            g.action()
            try expect(g.state.cash==cash+40 && g.biscuitPage==nil && g.state.biscuits?.westLeft==false,
                       "closing, saving and reopening paid again or delivered a premature reply")
            try leavePlain(g)
            try expect(g.state.biscuits?.westLeft==true,"walking beyond the Plain did not mark a return visit")
            try archive(g)
            try returnPlain(g)
            try open(g,"THAT WAS QUICK")
            try choose(g,.collectReply)
            try expect(g.state.biscuits?.progress.pocket.contains(.seaGlass)==true &&
                       g.state.cash==cash+40 && g.state.biscuits?.westLeft==false,
                       "the quick taker’s glass was not transferred once")
            try archive(g)
            try open(g,"THAT WAS QUICK")
            try expect(g.biscuitPage?.gifts.isEmpty==true,"a claimed piece of glass is still hiding in the tin")
        }

        func exchange()throws {
            let g=game("generous")
            let gate=try site(.carrick)
            stage(g,gap+f*2.4)
            try reachPlain(g)
            g.state.cash=19
            try open(g,"YOUR TURN")
            try choose(g,.addTwenty)
            try expect(g.state.cash==19 && g.state.biscuits==nil,"disabled donation spent money")
            g.state.cash=20
            try choose(g,.addTwenty)
            try expect(g.state.cash==0 && g.biscuitPage?.sterling==60,"twenty pounds did not join the forty")
            try leavePlain(g)
            try returnPlain(g)
            try open(g,"WELL BROUGHT UP")
            try choose(g,.collectReply)
            try expect(g.state.biscuits?.progress.pocket.contains(.wrenPin)==true,
                       "the generous return did not put the pin in Jo’s pocket")
            try archive(g)

            // Begin the Antrim leg beside the existing newspaper stop.
            // Walk to the real gate using the coast-book plate as a waypoint.
            let postcardPath=c.site("antrim/card1").p+V2(-1.06,0.52)
            let paper=c.paperPlaces.first{$0.id==1003}!
            stage(g,paper.stand)
            try walk(g,postcardPath,0.26)
            try walk(g,gate.stand)
            let offers=BiscuitProgress.offers
            let gifts:[BiscuitGift]=[.busStub,.wrenPin,.chinaButton,.dogDrawing]
            for (i,gift) in gifts.enumerated() {
                try open(g,offers[i] == .fifteen ? "FOR YOUR TEA":"TAKE ONE. LEAVE ONE.")
                try expect(g.biscuitPage?.gifts==[offers[i]],"a real gate visit repeated an earlier object")
                try choose(g,.swap(gift))
                let pocket=g.state.biscuits!.progress.pocket
                try expect(!pocket.contains(gift) && pocket.contains(offers[i]) && g.state.cash==0 &&
                           g.state.biscuits?.progress.donations.count==i+1,
                           "gate swap did not move both actual objects")
                try archive(g)
                if i+1<offers.count {
                    try open(g,"LEFT FOR THE NEXT ONE")
                    try expect(g.biscuitPage?.gifts==[gift],"a load moved the donated item before Jo left")
                    g.action()
                    try walk(g,postcardPath,0.26)
                    try walk(g,paper.stand,0.26)
                    try expect(g.state.biscuits?.gateLeft==true,"return stock did not become available after the walk away")
                    try archive(g)
                    try walk(g,postcardPath,0.26)
                    try walk(g,gate.stand)
                }
            }
            try open(g,"SAVE THE LAST ONE")
            try expect(g.biscuitPage?.options.count==1 && g.state.biscuits?.progress.pocket.contains(.fifteen)==true,
                       "the infinite tin duplicated a plate of fifteens")

            _=g.closeBiscuit()
            stage(g,gap+f*2.4) // The next mainland leg begins after the ferry.
            try reachPlain(g)
            try open(g,"WELL BROUGHT UP")
            try choose(g,.postCard)
            try expect(g.state.biscuits?.progress.posted==true &&
                       g.state.biscuits?.progress.pocket.contains(.stampedCard)==false,
                       "the postcard stayed in Jo’s pocket after posting")
            try archive(g)
            try open(g,"STAMP’S ON")
            g.action()
            try leavePlain(g)
            try archive(g)
            try returnPlain(g)
            try open(g,"IT GOT ROUND")
            try choose(g,.collectPost)
            try expect(g.state.biscuits?.progress.pocket.contains(.bridgeTag)==true && g.state.cash==0,
                       "the two-shores return was missing or minted money")
            let replay=g.state.biscuits
            try archive(g)
            try open(g,"IT GOT ROUND")
            g.action()
            try expect(g.state.biscuits==replay && g.biscuitPage==nil,
                       "the finished scene generated new stock on replay")
        }

        func archives()throws->Bool {
            let g=game("valid")
            g.state.biscuits=nil
            try g.saves.save(g.state,nil)
            let older=try g.saves.load()
            try expect(older.run.biscuits==nil,"a previous road book could not load without tins")
            let encoder=JSONEncoder(),decoder=JSONDecoder()
            var book=BiscuitBook()
            try expect(book.commit(.takeForty) && !book.commit(.addTwenty) && !book.commit(.collectReply) &&
                       !book.commit(.swap(.bridgeTag)) && !book.commit(.postCard),
                       "the transaction guard permits invalid input")
            book.departed(west:true,gate:false)
            try expect(book.commit(.collectReply) && !book.commit(.collectReply),"the return rewarded more than once")
            let snapshot=try encoder.encode(book)
            guard var raw=try JSONSerialization.jsonObject(with:snapshot) as? [String:Any],
                  let moves=raw["moves"] as? [[String:Any]],moves.count==2 else {return false}
            let original=raw
            for bad in [[moves[1],moves[0]],moves+moves,Array(repeating:moves[0],count:80)] {
                raw["moves"]=bad
                let data=try JSONSerialization.data(withJSONObject:raw)
                try expect((try? decoder.decode(BiscuitBook.self,from:data))==nil,
                           "archive accepted an invalid or huge transaction list")
            }
            raw=original;raw["postLeft"]=true
            let bogus=try JSONSerialization.data(withJSONObject:raw)
            try expect((try? decoder.decode(BiscuitBook.self,from:bogus))==nil,
                       "archive accepted travel left over from an unposted card")
            let loaded=try decoder.decode(BiscuitBook.self,from:snapshot)
            return loaded==book && loaded.valid && snapshot.count<282
        }
    }
}
