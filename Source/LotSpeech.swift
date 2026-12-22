import Foundation

enum LotSpeech {
    static func ink(_ key:String)->String {
        LotLines.scenes[key]?.map{$0.1}.joined(separator:"   /   ") ?? ""
    }
    static func offer(_ again:Bool)->AirScene {
        func answer(_ name:String)->AirReply {
            let lines=LotLines.scenes[(again ? "again/":"offer/")+name]!
            return AirReply(lines[0].1,lines[1].1)
        }
        return AirScene("hedley",ink(again ? "again/offer":"offer"),answer("a"),answer("b"))
    }
    static func receipt(_ b:LotRun?)->[AirLine] {
        guard let b,let deal=b.deal else {return lines("receipt/clock",nil)}
        return lines("receipt/"+(b.early>0 ? "clock/early":deal.rawValue),b)
    }
    static func say(_ count:Int)->String {
        let x=clamp(count,0,100)
        let teens=["zero","one","two","three","four","five","six","seven","eight","nine",
                   "ten","eleven","twelve","thirteen","fourteen","fifteen","sixteen","seventeen","eighteen","nineteen"]
        let tens=["","","twenty","thirty","forty","fifty","sixty","seventy","eighty","ninety","one hundred"]
        let word=x<20 ? teens[x]:tens[x/10]+(x%10==0 ? "":"-"+teens[x%10])
        return word.prefix(1).uppercased()+String(word.dropFirst())
    }
    static func lines(_ key:String,_ b:LotRun?)->[AirLine] {
        guard let copy=LotLines.scenes[key] else {return []}
        return copy.compactMap { (id,body) in
            guard AirLine.cast.contains(id) else {return nil}
            if !body.contains("{") {return AirLine(id,body)}
            let number=clamp(b?.n ?? 49,1,99)
            let text=body.replacingOccurrences(of:"{price}",with:"£"+String(b?.sold ?? 0))
                .replacingOccurrences(of:"{boat}",with:say(b?.early ?? 64))
                .replacingOccurrences(of:"{three}",with:(0...2).map{say(number+2-$0)+"."}.joined(separator:" "))
                .replacingOccurrences(of:"{n}",with:say(number))
                .replacingOccurrences(of:"{up}",with:say(number+1))
                .replacingOccurrences(of:"{down}",with:say(number-1))
            return AirLine(id,text)
        }
    }
}

extension LotRun {
    var task:String {
        let goal:String
        switch stage {
        case .phone:return "Take the envelope behind the payphone"
        case .yard:goal="in"
        case .holding:goal="hold"
        case .admitted:return routeIn ? "Bid at nine or take the truck from the cold store":"Stand behind the red button at nine"
        case .bidding:goal="stop"
        case .bait:return "Treve’s ringing the mincer"
        case .locate:goal=rang ? "load":"find"
        case .lift:return fork.carried==nil ? "Slip both forks under the right tub":"Bay two   /   Slide the tub into the green van"
        case .strapping:return "Dace has the strap"
        case .darkness,.quiet:return ""
        case .chance,.keys:return "Get in Dace’s Parcel"
        case .van:goal="truro"
        case .count:goal="listen"
        case .speaker,.stop:goal="pull"
        case .open:goal="open"
        case .breath,.truth:return "Stay with Dace"
        case .choice:goal="gate"
        case .loaded:return "Get in the van"
        case .run:
            if deal == .saw && reply>0 {return "Pull over for Dace or keep going"}
            goal=deal == .away ? "coach":deal == .clock ? "home":"half"
        case .bell:return line=="away/house" ? "Wait at the blue door":"Listen to Martin"
        case .coach:return met ? "Walk Hedley to the 07:55":"Walk Hedley to the coach or ring the blue door"
        case .camp:return "Press for reception"
        case .entrance:goal="rail"
        case .lastSale:return dial.card ? "Dace said sixty-four":"The card’s off"
        case .name:return "Tell Jory whose boat it is"
        case .curtain:return "Listen"
        }
        return LotSpeech.ink("ui/goal/"+goal)
    }
    mutating func queue(_ list:String...) {
        for key in list where talk.count<32 && !key.isEmpty && LotLines.scenes[key] != nil {
            talk.append(key)
        }
    }
    mutating func once(_ key:String) {
        if !seen.contains(key) && !talk.contains(key) {queue(key)}
    }
}

extension Game {
    var saleClear:Bool {state.story?.queue.isEmpty != false}

    /// Voices stay in sequence even if the player drives a shorter route.
    /// One block (at most six lines) fits on a journal page. Nearby prompts
    /// can preempt a block, but its complete transcript stays in the book.
    func sayLot(_ key:String,_ b:inout LotRun,cut:Bool=false) {
        if cut {b.talk.removeAll(keepingCapacity:true);state.story?.stop()}
        let copy=LotSpeech.lines(key,b)
        guard !copy.isEmpty else {return}
        b.seen.insert(key);b.line=key
        logCut("Lot 47   /   "+copy[0].name,copy,interrupt:cut)
    }
    func quietLot(_ b:inout LotRun) {
        b.line="";b.talk.removeAll(keepingCapacity:true)
        state.story?.stop()
    }
    func nextLotLine(_ b:inout LotRun) {
        guard !b.talk.isEmpty,saleClear,!b.muted else {return}
        let next=b.talk.removeFirst()
        sayLot(next,&b)
    }
    func lotAside(_ key:String,_ b:inout LotRun) {
        guard saleClear,b.talk.isEmpty,!b.seen.contains(key),!b.muted else {return}
        sayLot(key,&b)
    }
}
