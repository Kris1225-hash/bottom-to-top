import Foundation
import simd

enum DemoDeal:String,Codable,CaseIterable {
    case pitch,marina,sell,keep,wrong
    var fee:Int {
        switch self {
        case .pitch:return 1800
        case .marina:return 1
        case .sell:return 9300
        case .keep:return 0
        case .wrong:return 1500
        }
    }
    var label:String {
        switch self {
        case .pitch:return "The first Sunday   /   Long Stay"
        case .marina:return "Signed out   /   Cairn Six"
        case .sell:return "Thirty-one registration numbers"
        case .keep:return "Out on approval   /   Cairn Six"
        case .wrong:return "Dilys’s car"
        }
    }
    var receipt:String {
        switch self {
        case .pitch:return "Thirty-one cars left. Long Stay is yours. Tea at six on the aft deck."
        case .marina:return "Reg has signed over the demonstrator. Collect it again at any workshop."
        case .sell:return "Imogen has the keys. Thirty-one owners are looking at empty drives."
        case .keep:return "Keep the demonstrator, the plipper and a very recognisable number plate."
        case .wrong:return "That was Kit’s nan’s car. Comfort would like a word."
        }
    }
}

/// Saved history survives replays, while the choice actually made on this
/// attempt lives on the job. Nobody can collect the same vehicle twice.
struct DemoDiary:Codable,Equatable {
    var deal:DemoDeal?
    var routes=Set<DemoDeal>()
    var reply=0
    var tea=false,freePass=false,chair=false,keptByReg=false
    var calls=Set<String>()
    var ticket=0
    var valid:Bool {
        (0...1).contains(reply) && (0...99999).contains(ticket) &&
        (deal.map{routes.contains($0)} ?? routes.isEmpty) && calls.count<=84 &&
        calls.allSatisfy{$0.utf8.count<80}
    }
}

enum DemoStage:Int,Codable {
    case mugs,approach,inspect,descent,getaway,choice,settle
}
enum DemoPage:String,Codable {
    case cups,ledger,invitation,offer
}
enum DemoMethod:String,Codable {
    case direct,roll,show
}

struct DemoRun:Codable {
    typealias Z=ComfortZone
    var prior:DemoDiary
    var mugs:MugGame
    var stage:DemoStage = .mugs
    var page:DemoPage? = .cups
    var route:DemoMethod = .direct
    var cursor=0
    var age:Float=0
    var journey:Float=0
    var readBook=false,stoleTin=false
    var feePaid:Bool?
    var feeWindow:Float=0
    var loan:Int?
    var borrowed=false
    var unlock=false
    var city:Float?
    var chime:Float=0
    var flash:Int?
    var taking:Int?
    var passenger=false
    var letOut=false
    var riding:Float=0
    var lastKerb:V2?
    var talk=0
    var away:Float=0
    var silent=false
    var seenBrake=false
    var rattles=0
    var rattleWait:Float=0
    var attention:Float=0
    var lawDelay:Float?
    // What the person at the gate actually saw. A late call should
    // not remember the player eight seconds into the future.
    var sighting:V2?
    var bearing:Float=0
    var pace:Float=0
    var offRamp=false
    var damage:Float=0
    var challenge:DemoDeal?
    var deal:DemoDeal?
    var answer=0
    var cityCount=0
    var seen=Set<String>()
    // Unhurried at the table and during a conversation. The clock is
    // otherwise real, including when Jo steps out of a stolen car.
    var live:Bool {page==nil && stage != .mugs && stage != .settle}
    var real:Bool {taking==Z.Car.rooftop.rawValue}
    var wrong:Bool {taking==Z.Car.floor.rawValue}
    var goals:[String] {
        switch stage {
        case .mugs:return [Z.start]
        case .approach:return loan != nil && !borrowed ? [Z.borrow,Z.approach]:[Z.approach]
        case .inspect:return readBook ? [Z.top,Z.mid]:[Z.stage,Z.mid,Z.top]
        case .descent:return [Z.north,Z.east]
        case .getaway,.choice:
            if wrong {return [Z.mid,Z.home]}
            return passenger ? [Z.home,Z.coast]:[Z.home,Z.coast,Z.offer]
        case .settle:return [challenge == .pitch ? Z.home:challenge == .marina ? Z.coast:Z.offer]
        }
    }
    var valid:Bool {
        guard prior.valid,mugs.valid,(0...1).contains(riding),
              lastKerb.map({distance_squared($0,Z.ticket)<sq(15)}) != false,bearing.isFinite,abs(bearing)<100,pace.isFinite,abs(pace)<230,
              sighting.map({$0.x.isFinite && $0.y.isFinite && distance_squared($0,MultiStorey.centre)<sq(256)}) != false,(0...2).contains(cursor),(0...1).contains(answer),
              loan.map(Z.loanIDs.contains) != false,
              taking.map({Z.Car(rawValue:$0) != nil}) != false,
              (0...2).contains(rattles),(0...2).contains(talk),(0...999).contains(cityCount),
              seen.count<320,seen.allSatisfy({$0.utf8.count<=76}),
              [age,journey,feeWindow,chime,away,rattleWait,attention,damage,city ?? 0,lawDelay ?? 0].allSatisfy({$0.isFinite && $0>=0 && $0<86400}) else {return false}
        if (stage == .mugs) != (page == .cups) {return false}
        if (stage.rawValue>=DemoStage.descent.rawValue) != (taking != nil) {return false}
        if passenger && (letOut || route != .show || !real) {return false}
        if silent && (route != .roll || !real || stage != .descent) {return false}
        if page == .ledger && stage != .inspect {return false}
        if page == .invitation && stage != .inspect {return false}
        if page == .offer && (challenge==nil || stage != .choice) {return false}
        if (stage == .settle) != (deal != nil) {return false}
        if stage == .settle && (deal != challenge || page != nil) {return false}
        if let result=challenge,(result == .wrong) != wrong {return false}
        if letOut && (!real || route != .show) {return false}
        if !letOut && !passenger && riding>0 {return false}
        return true
    }
}

extension Run {
    var demo:DemoRun? {job?.demo}
    var demoPage:DemoPage? {demo?.page}
    var seatedAtDesk:Bool {demoPage == .cups}
    var quietCairn:Bool {demo?.silent==true && demo?.taking==car?.id}
    var demonstratorValid:Bool {
        guard demoBook?.valid != false, chipsUntil.map({$0.isFinite && $0>=0}) != false else {return false}
        guard let d=demo else {return job?.id != ComfortZone.job}
        guard let j=job,j.id==ComfortZone.job,j.stage==d.stage.rawValue,d.valid,
              j.time.isFinite,(0...contracts[j.id].seconds+0.2).contains(j.time),
              visitor != nil,d.prior==(demoBook ?? DemoDiary()) else {return false}
        for id in [9797,9798] {
            let parkedHere=parked.filter{$0.id==id}
            if parkedHere.count+(car?.id==id ? 1:0) != 1 {return false}
            guard (parkedHere.first ?? car)?.model == .cairn else {return false}
        }
        if let id=d.taking {return j.carID==id && cabJump?.carID==id}
        return cabJump==nil
    }
    func demoPitch()->AirScene {
        let lines=CairnLines.scenes
        let again=demoBook?.deal != nil
        let offer=again ? "again/offer":"offer"
        func reply(_ k:String)->AirReply {
            let side=lines[(again ? "again/":"offer/")+k] ?? lines["offer/"+k]!
            return AirReply(side[0].1,side[1].1)
        }
        return AirScene("comfort",lines[offer]![0].1,reply("a"),reply("b"))
    }
    func demoReceipt(_ j:ActiveJob)->[AirLine] {
        let deal=j.demo?.deal ?? .pitch
        let code=deal == .marina && demoBook?.keptByReg==true ? "marina/deny":deal.rawValue
        let lines=CairnLines.scenes["receipt/"+code] ?? []
        let spoken=lines.filter{$0.0 != "ui" && $0.0 != "print"}.map{AirLine($0.0,$0.1)}
        return spoken.isEmpty ? [AirLine("jo",lines.first?.1 ?? deal.label)]:spoken
    }
}
