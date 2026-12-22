import Foundation

enum DownClockTests {
    static func run()throws {
        let enc=JSONEncoder(),dec=JSONDecoder()
        var checks=0,quotes=Set<Int>()
        func check(_ condition:Bool,_ message:String)throws {
            if !condition {throw NSError(domain:"DownClock",code:1,userInfo:[NSLocalizedDescriptionKey:message])}
            checks+=1
        }
        for seed in 0..<49 {
            let id=UInt32(seed)
            for rate:Float in [24,30,60,120] {
                var board=DownClock(47,seed:id)
                try check(!board.buy(),"No pressing before the call")
                let dt:Float=1/rate
                var bells=0
                while !board.settled {
                    if board.advance(dt) {bells+=1}
                    if board.lot.bare(board.now) || board.hit != nil {
                        try check(board.valid,"Live glove, reach or press")
                    }
                }
                try check(bells==1 && board.result == .bait && board.quote==22+seed && !board.buy(),"Bait at the right price")
                quotes.insert(board.quote)
                var steal=DownClock(47,seed:id)
                while steal.stage != .reaching {steal.advance(dt)}
                let offer=steal.quote
                try check(steal.buy() && !steal.buy() && steal.valid && steal.hit==nil,"Last second order")
                let bytes=try enc.encode(steal)
                var saved=try dec.decode(DownClock.self,from:bytes)
                try check(saved.advance(0.12) && !saved.advance(dt) && saved.valid,"Resume during the strike")
                saved.advance(4)
                try check(saved.settled && saved.valid && saved.result == .paid(offer),"No late steals after the bell")
            }
        }
        try check(quotes==Set(22...70),"Every competing bid has a price")
        for i in 44...48 {
            var d=DownClock(i)
            d.advance(DownClock.call)
            try check(d.buy() && d.quote==300 && d.valid,"Top price")
            d.advance(30)
            try check(d.result == .paid(300) && d.settled && d.valid,"Fast forward from the top")
        }
        var hand=DownClock(48)
        hand.advance(16.25)
        try check(hand.quote==64 && hand.buy() && hand.valid,"Sixty-four in thousands")
        var quiet=DownClock(48)
        quiet.advance(24)
        try check(quiet.hit==nil && quiet.settled && quiet.result == .passed && quiet.valid && !quiet.buy(),"An empty room")
        var p=DownClock(48,pounds:true)
        p.advance(6)
        try check(!p.buy() && p.valid,"This one belongs to Dace")
        try check(p.advance(25) && p.result == .paid(64) && p.settled && p.valid,"A pound a share")
        p.lot.glove=12
        try check(!p.valid,"A corrupt snapshot cannot put Treve in the last auction")
        print("PASS • DownClock • \(checks) checks, \(quotes.count) opponents, two units, one strike each")
    }
}
