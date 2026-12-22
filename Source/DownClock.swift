import Foundation

/// The actual Dutch auction. The dial, hands in the crowd, bell, audio and
/// price on the receipt all use the same event times. No rounded frame at
/// the bottom of the hand buys you a free fish.
struct DownClock:Codable,Equatable {
    enum Result:Equatable {
        case paid(Int), bait, passed
    }
    static let start:Float=300
    static let call:Float=1.5
    var lot:RingPoses.Lot
    private(set) var now:Float=0
    private(set) var limit:Int
    private(set) var pounds=false
    private(set) var heard=false
    var number:Int {lot.ticket}
    var boat:Bool {number==48}
    var card:Bool {boat && !pounds}
    var rate:Float {
        switch number {
        case 44:return 34
        case 45:return 31
        case 46:return 24
        case 47:return 14
        default:return pounds ? 13:16
        }
    }

    init(_ ticket:Int,seed:UInt32=0,pounds:Bool=false) {
        self.pounds=pounds
        limit=[117,85,71,22+Int(seed%49),0][ticket-44]
        lot=RingPoses.Lot(ticket:ticket,lead:ticket==48 ? .dace:.jo)
    }
    private func date(_ price:Int)->Float {Self.call+(Self.start-Float(price))/rate}
    var stage:RingPoses.Stage {lot.stage(now)}
    var canBuy:Bool {!pounds && (stage == .falling || stage == .reaching)}
    var settled:Bool {lot.settled(now)}
    var hit:Float? {lot.bell(now)}
    var price:Float {
        if let press=lot.press {return clamp(Self.start-(press-Self.call)*rate,1,Self.start)}
        if stage == .lost {return Float(limit)}
        return clamp(Self.start-(now-Self.call)*rate,0,Self.start)
    }
    var quote:Int {max(stage == .passed ? 0:1,Int(ceil(price-0.0001)))}
    var result:Result? {
        switch stage {
        case .won:return .paid(quote)
        case .lost:return .bait
        case .passed:return .passed
        default:return nil
        }
    }
    var valid:Bool {
        guard (44...48).contains(number),pounds==false || boat,
              (0...90).contains(now),boat==(lot.lead == .dace) else {return false}
        if number==47 {
            guard (22...70).contains(limit) else {return false}
        } else if limit != [117,85,71,0,0][number-44] {return false}
        // Reconstruct the same paper trail, including on saves sitting
        // between the player hitting the key and the physical bell.
        var probe=DownClock(number,seed:UInt32(max(0,limit-22)),pounds:pounds)
        if let t=lot.press,!pounds {
            guard (Self.call...max(Self.call,now)).contains(t) else {return false}
            probe.update(t)
            if !probe.buy() {return false}
        }
        probe.update(now)
        return self==probe
    }
    @discardableResult mutating func buy()->Bool {
        guard canBuy else {return false}
        lot.press=now
        return true
    }
    /// True only for the simulation tick in which the bell sounds.
    @discardableResult mutating func advance(_ dt:Float)->Bool {
        let last=heard
        update(min(90,now+dt))
        return heard && !last
    }
    private mutating func update(_ t:Float) {
        now=t
        if now>=Self.call {lot.called=Self.call}
        if !boat {
            let reach=date(limit)-RingPoses.snatch
            let start=reach-RingPoses.glove
            if now>=start && (lot.press ?? .infinity)>=start {lot.glove=start}
            if now>=reach && (lot.press ?? .infinity)>=reach {lot.reach=reach}
        } else if pounds && now>=date(64) {
            lot.press=date(64)
        } else if !pounds && now>=date(0) && lot.press==nil {
            lot.passed=date(0)
        }
        heard=hit != nil
    }
}
