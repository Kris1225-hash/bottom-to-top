import simd

// Poses used by the game camera's figure tests. Pure data. Never included
// in the player's save and never consulted by collision or job progress.
struct QuayProof {
    var fork=Gently(correct:4)
    var lot=RingPoses.Lot(ticket:47)
    var remaining:Float=264
    var time:Float=0
    var stands=true
    var driver=false
    var rival=false
    var leaves:Float=0
    var pull:Float=0
    var papers=0
    var turn:Float=0
    var loaded=false
    var lid:Float=0
    var ring=false
    var faces=false
    var audience=false
    var actors=true
    var van=true
    var birds:LotGulls?
    var quality:Int?
    var boat:ThriftDay?
    var inside:Float?
    var course:PartyCourse?
}

enum ThriftDay:String,CaseIterable {
    case birthday, padlocks, working, sawn
    var chalk:Bool {self != .working}
}

enum PartyCourse:String,CaseIterable {
    case covered, whole, half, last
    static func live(_ s:Run)->PartyCourse {
        if let b=s.sale {
            if b.deal == .clock && b.stage == .curtain {return .whole}
            return .covered
        }
        switch s.lotBook?.deal {
        case .saw:return .half
        case .clock:return .last
        default:return .covered
        }
    }
}
