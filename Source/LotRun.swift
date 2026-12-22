import Foundation
import simd

enum LotDeal:String,Codable,CaseIterable {
    case away,saw,clock
    var actor:String {
        switch self {case .away:return "hedley";case .saw:return "halves";case .clock:return "dace"}
    }
    var pay:Int {
        switch self {case .away:return 4700;case .saw:return 2350;case .clock:return 860}
    }
}

struct LotBook:Codable,Equatable {
    var deal:LotDeal
    var price:Int
    var bung:Bool
    var rang:Bool
    var slow:Bool
    var twice=false,refused=false
    var early=0
    var bagBack=false,skim=false,summed=false
    var vanBack=false,engraved=false,marks=0
    var dropped=0,passed=0
    var read=Set<String>()
    var cash:Int {deal.pay+(twice ? 2350:0)}
    var valid:Bool {
        (0...300).contains(price) && (0...64).contains(early) &&
        (0...3).contains(dropped) && (0...3).contains(passed) &&
        (0...1000).contains(marks) && (!twice || deal == .away) &&
        (!refused || deal == .saw) && (!vanBack || deal == .away) &&
        (early==0 || deal == .clock) && read.count<=96 && read.allSatisfy{$0.utf8.count<80}
    }
    var issue:String {"job/20/"+deal.rawValue}
    var suffix:String {early>0 ? "clock/early":twice ? "twice":deal.rawValue}
}

enum LotStage:Int,Codable {
    case phone, yard, holding, admitted, bidding, bait, locate, lift, strapping, darkness, chance, keys
    case van, count, speaker, stop, open, breath, truth, quiet, choice, loaded, run
    case bell, coach, camp, entrance, lastSale, name, curtain
}

struct LotRun:Codable {
    let seed:UInt32
    var stage:LotStage = .phone
    var age:Float=0,clock:Float=0
    var time:Float=0
    var seen=Set<String>()
    var talk=[String]()
    var line=""
    var lost=0,wrong=0,spent=0
    var assisted=false
    var ling:Ling?
    var dial=DownClock(44)
    var routeIn=false
    var sold=0
    var rang=false
    var ring:Float=0
    var flap:Float=0
    var charge:Float=0
    var fork:Gently
    var lifting:Float=0
    var haul:Float=100,lastHealth:Float=100
    var knock:Float=0
    var bung=false
    var birds=LotGulls()
    var chase=LotRivals()
    var distance:Float=0,journey:Float=0
    var air:Float=0
    var call=0
    var n=0
    var reply:Float=0
    var earlyStop=false
    var pulled=0
    var carrying:Int?
    var fish=0
    var offered=false
    var focus:LotDeal?
    var deal:LotDeal?
    var slow=false
    var twice=false
    var refused=false
    var early=0
    var bagBack=false
    var skim=false
    var stalls=0
    var stopAt:V2?
    var walkedAway:Float=0
    var tail:Float=0
    var invalid:String?
    var shakes:Float=0
    var fleet:Float=0
    var drips=0
    var nosed=false
    var turned=false
    var met=false
    var approach:Float?
    var boarding:Float?
    var drop:Float=0
    var loadIndex=0
    var ready=false
    var restart=0
    var earlyHand=false
    var credit:Int {300-spent-sold}
    var grade:String {sold==0 ? "stolen":sold>=290 ? "top":sold>=180 ? "dear":sold>=60 ? "good":"cheap"}
    var fromBay:Bool {stage.rawValue>=LotStage.chance.rawValue}
    var gateOpen:Bool {stage.rawValue>=LotStage.choice.rawValue}
    var locked:Bool {
        switch stage {
        case .holding,.bidding,.lift,.strapping,.darkness,.lastSale,.name,.curtain:return true
        default:return false
        }
    }
    var hammers:Bool {stage == .bidding || stage == .lastSale || stage == .name}
    var mount:Bool {stage == .lift}
    var muted:Bool {stage == .quiet || stage == .darkness}
    var bell:Bool {stage == .bell}
    var canCall:Bool {stage == .admitted || stage == .bidding || stage == .locate || stage == .lift}
    var canStop:Bool {call>0 && (stage == .van || stage == .count || stage == .speaker)}
    var returnNow:Bool {deal == .clock && stage == .run}
    var hasTrailer:Bool {stage == .strapping || stage == .darkness || fromBay}
    var noBung:Bool {bung || gateOpen || stage == .quiet && age>10}
    var card:Bool {dial.card}
    var goals:[String] {
        typealias P=SaleRoom
        switch stage {
        case .phone:return [P.start]
        case .yard:return [P.door,P.slip]
        case .admitted:return routeIn ? [P.rail,P.charge]:[P.rail]
        case .locate:return [P.charge]
        case .keys,.chance:return [P.shutter]
        case .van,.count,.speaker:return [P.bus]
        case .run:
            switch deal {
            case .away:return met ? [P.bus]:[P.bus,P.blue]
            case .clock:return [P.turn]
            case .saw:return [P.camp]
            case nil:return []
            }
        case .entrance:return [P.rail]
        case .bell:return [P.blue,P.stop]
        case .coach:return [P.stop]
        case .camp:return [P.post]
        default:return []
        }
    }
    init(seed:UInt32) {
        self.seed=seed
        fork=Gently(correct:Int((seed/49)%9))
    }
    var valid:Bool {
        guard (0...1_000_000).contains(clock),(0...clock).contains(age),
              (0...4.31).contains(approach ?? 0),(0...45).contains(boarding ?? 0),
              boarding==nil || (stage == .curtain && deal == .away),
              (0...60).contains(ring),(0...100).contains(lastHealth),
              (0...60).contains(reply),(0...10).contains(knock),(-1...1).contains(lifting),
              (0...50_000).contains(restart),(0...18).contains(drips),
              (0...1_000_000).contains(walkedAway),fish<=pulled.nonzeroBitCount,
              (0...600).contains(time),(0...600).contains(air),
              (0...100).contains(haul),(0...3600).contains(journey),
              (0...300).contains(sold),(0...900).contains(spent),(0...3).contains(wrong),
              (0...10000).contains(lost),(0...3).contains(call),(0...300).contains(n),
              (0...7).contains(pulled),(0...3).contains(fish),(0...64).contains(early),
              (0...3).contains(stalls),(0...9).contains(loadIndex),
              carrying.map({(0..<3).contains($0) && (pulled & (1 << $0)) != 0}) != false,
              (0...3_000_000).contains(distance),seen.count<=512,talk.count<=32,
              stopAt.map({abs($0.x)<50000 && abs($0.y)<50000}) != false,
              talk.allSatisfy({LotLines.scenes[$0] != nil}),
              seen.allSatisfy({$0.utf8.count<80}),line.utf8.count<96,invalid==nil || invalid!.utf8.count<48,
              (stage == .holding)==(ling != nil),ling?.valid != false,
              dial.valid,fork.valid(),birds.valid else {return false}
        if stage == .bidding && dial.boat {return false}
        if (stage == .lastSale || stage == .name) && !dial.boat {return false}
        if stage.rawValue>=LotStage.loaded.rawValue && deal==nil {return false}
        if hasTrailer && !fork.parcelLoaded {return false}
        return true
    }
    var record:LotBook? {
        guard let deal else {return nil}
        return LotBook(deal:deal,price:sold,bung:bung,rang:rang,slow:slow,twice:twice,
                       refused:refused,early:early,bagBack:bagBack,skim:skim,summed:seen.contains("stop/sum"),
                       dropped:pulled.nonzeroBitCount,passed:fish)
    }
}

// The hand-off is immutable between retries. Keep this separate from the
// pre-job snapshot so abandoning always restores the original world.
final class LotRecovery:Codable {
    let lot:LotRun
    let van:Parked?
    let driving:Bool
    let pos:V2
    let yaw:Float
    let hour:Float
    let cash:Int
    let law:Law
    let story:AirStory?
    init(_ s:Run,_ b:LotRun) {
        lot=b;van=s.parcel;driving=s.driving
        pos=s.pos;yaw=s.yaw;hour=s.hours;cash=s.cash;law=s.law;story=s.story
    }
    var valid:Bool {
        lot.valid && lot.invalid==nil && abs(pos.x)<50000 && abs(pos.y)<50000 && yaw.isFinite &&
        (0...24).contains(hour) && (0...3).contains(law.level) && story?.valid != false &&
        (van==nil ? !driving:van?.id==SaleRoom.vanID && van?.model == .van)
    }
}

extension Run {
    var sale:LotRun? {job?.sale}
    var parcel:Parked? {car?.id==SaleRoom.vanID ? car:parked.first{$0.id==SaleRoom.vanID}}
    var saleValid:Bool {
        guard lotBook?.valid != false else {return false}
        guard let j=job,j.id==SaleRoom.job else {return sale==nil && job?.hammer==nil}
        guard let b=sale,b.valid,b.stage.rawValue==j.stage,j.hammer?.valid==true,
              (j.hammer?.lot.seed)==b.seed,car==nil || car?.id==SaleRoom.vanID,
              parked.filter({$0.id==SaleRoom.vanID}).count+(car?.id==SaleRoom.vanID ? 1:0)==1,
              parcel?.model == .van,!cycling,!aboard,!projecting,ride==nil else {return false}
        return true
    }
}
