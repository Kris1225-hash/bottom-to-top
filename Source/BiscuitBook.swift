import Foundation

enum BiscuitGift:String,Codable,CaseIterable {
    case busStub,spareButton,chinaButton,dogDrawing,stampedCard,fifteen,seaGlass,wrenPin,bridgeTag

    var title:String {
        switch self {
        case .busStub:return "old bus ticket"
        case .spareButton:return "spare coat button"
        case .chinaButton:return "blue china button"
        case .dogDrawing:return "drawing of a dog"
        case .stampedCard:return "stamped postcard"
        case .fifteen:return "paper-wrapped fifteen"
        case .seaGlass:return "green sea glass"
        case .wrenPin:return "enamel wren pin"
        case .bridgeTag:return "two-shores luggage tag"
        }
    }
}

enum BiscuitTurn:String,Codable {
    case took,left

    var reply:BiscuitGift {self == .took ? .seaGlass:.wrenPin}
    var replyHead:String {self == .took ? "THAT WAS QUICK":"WELL BROUGHT UP"}
}

enum BiscuitMove:Codable,Equatable {
    case takeForty
    case addTwenty
    case collectReply
    case swap(BiscuitGift)
    case postCard
    case collectPost

    var cash:Int {
        switch self {
        case .takeForty:return 40
        case .addTwenty:return -20
        default:return 0
        }
    }
}

/// Only the handful of physical transactions are saved. The available
/// items can be derived without weather, clock, randomness or scene state.
struct BiscuitProgress {
    static let offers:[BiscuitGift]=[.chinaButton,.dogDrawing,.stampedCard,.fifteen]
    private(set) var pocket:Set<BiscuitGift>=[.busStub,.spareButton]
    private(set) var turn:BiscuitTurn?
    private(set) var replies=false
    private(set) var donations=[BiscuitGift]()
    private(set) var posted=false
    private(set) var collectedPost=false

    var nextGift:BiscuitGift? {
        Self.offers.indices.contains(donations.count) ? Self.offers[donations.count]:nil
    }

    var swapItems:[BiscuitGift] {
        // This postcard already has a destination and stays available
        // for the Plain. Its delivery is a real transfer out of the pocket.
        BiscuitGift.allCases.filter{$0 != .stampedCard && pocket.contains($0)}
    }

    @discardableResult fileprivate mutating func apply(_ move:BiscuitMove)->Bool {
        switch move {
        case .takeForty,.addTwenty:
            guard turn==nil else {return false}
            turn=move == .takeForty ? .took:.left
        case .collectReply:
            guard let turn,!replies else {return false}
            replies=true
            pocket.insert(turn.reply)
        case .swap(let gift):
            guard gift != .stampedCard,let received=nextGift,pocket.contains(gift),
                  !pocket.contains(received) else {return false}
            pocket.remove(gift)
            pocket.insert(received)
            donations.append(gift)
        case .postCard:
            guard replies,!posted,pocket.remove(.stampedCard) != nil else {return false}
            posted=true
        case .collectPost:
            guard posted,!collectedPost else {return false}
            collectedPost=true
            pocket.insert(.bridgeTag)
        }
        return true
    }
}

struct BiscuitBook:Codable,Equatable {
    private(set) var moves=[BiscuitMove]()
    private(set) var westLeft=false
    private(set) var gateLeft=false
    private(set) var postLeft=false

    init() {}

    var progress:BiscuitProgress {
        // Both normal input and decoding establish these invariants.
        var result=BiscuitProgress()
        for move in moves {result.apply(move)}
        return result
    }

    var valid:Bool {
        guard moves.count<=8 else {return false}
        var result=BiscuitProgress()
        for move in moves {
            guard result.apply(move) else {return false}
        }
        return (!westLeft || (result.turn != nil && !result.replies)) &&
               (!gateLeft || (!result.donations.isEmpty && result.nextGift != nil)) &&
               (!postLeft || (result.posted && !result.collectedPost))
    }

    /// These transitions are driven by Game.step after movement. Saving
    /// beside the open tin cannot advance either return visit.
    mutating func departed(west:Bool,gate:Bool) {
        if west {
            if !westLeft && !moves.contains(.collectReply) {
                westLeft=moves.contains(.takeForty) || moves.contains(.addTwenty)
            }
            if !postLeft && !moves.contains(.collectPost) {postLeft=moves.contains(.postCard)}
        }
        if gate && !gateLeft {
            let count=moves.reduce(0) {count,move in
                if case .swap=move {return count+1}
                return count
            }
            gateLeft=(1..<BiscuitProgress.offers.count).contains(count)
        }
    }

    @discardableResult mutating func commit(_ move:BiscuitMove)->Bool {
        var p=progress
        switch move {
        case .collectReply:
            guard westLeft else {return false}
        case .swap:
            guard p.donations.isEmpty || gateLeft else {return false}
        case .collectPost:
            guard postLeft else {return false}
        default:break
        }
        guard moves.count<8,p.apply(move) else {return false}
        moves.append(move)
        switch move {
        case .collectReply:westLeft=false
        case .swap:gateLeft=false
        case .collectPost:postLeft=false
        default:break
        }
        return true
    }

    private enum CodingKeys:String,CodingKey {case moves,westLeft,gateLeft,postLeft}

    init(from decoder:Decoder)throws {
        let fields=try decoder.container(keyedBy:CodingKeys.self)
        moves=try fields.decode([BiscuitMove].self,forKey:.moves)
        westLeft=try fields.decode(Bool.self,forKey:.westLeft)
        gateLeft=try fields.decode(Bool.self,forKey:.gateLeft)
        postLeft=try fields.decode(Bool.self,forKey:.postLeft)
        guard valid else {
            throw DecodingError.dataCorruptedError(forKey:.moves,in:fields,
                debugDescription:"Impossible biscuit tin history")
        }
    }
}
