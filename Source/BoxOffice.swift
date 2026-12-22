import Foundation
import simd

/// Physical moves on the three gates of the sound desk. The tracks which
/// disappear are actually removed from the stage mix. No decoded backing
/// track, and no separate audio timeline for the minigame.
struct HallDesk:Codable,Equatable {
    struct Cue {
        let beat:Double
        let lane:Int
        let up:Bool
        let line:String
        init(_ bar:Int,_ lane:Int,_ up:Bool,_ line:String) {
            beat=Double(bar*4);self.lane=lane;self.up=up;self.line=line
        }
        var mask:Int {lane==3 ? 7:1<<lane}
        var caption:String {(lane==3 ? "All three":HallDesk.names[lane])+(up ? "   ↑":"   ↓")}
    }
    static let song=[Cue(4,0,true,"mix/bass/up"),Cue(8,2,true,"mix/lead/up"),
        Cue(12,1,true,"mix/guitar/up"),Cue(16,1,false,"mix/guitar/down"),
        Cue(20,1,true,"mix/guitar/back"),Cue(22,0,false,"mix/bass/down"),
        Cue(24,0,true,"mix/bass/back")]
    static let extra=[Cue(76,0,false,"mix/bass/down"),Cue(80,0,true,"mix/bass/back"),
        Cue(88,3,false,"encore/out"),Cue(92,2,true,"")]
    static let names=["Bass","Guitar","Lead","All three"]
    static let tempo:Double=118/60
    private(set) var beat:Double
    private(set) var channels:Int
    let encore:Bool
    var cursor=0
    /// Movement in the last 180 ms of the physical faders. The previous
    /// mask also preserves a half-finished throw across a mid-song save.
    private(set) var thrownFrom:Int?
    private(set) var thrownAt:Double?
    private(set) var thrownLane:Int?
    private mutating func slide(_ index:Int) {
        thrownFrom=channels;thrownAt=beat;thrownLane=index
    }
    private(set) var action=0,called=0,hits=0,onBeat=0,combo=0,mistakes=0
    private(set) var energy:Float=0.29
    var feedback="",flash:Float=0
    var chart:[Cue] {encore ? Self.extra:Self.song}
    var next:Cue? {chart.indices.contains(action) ? chart[action]:nil}
    var target:Double {encore ? 384:128}
    var end:Bool {beat>=target}
    var countDown:Bool {beat<(encore ? 288:0)}
    var valid:Bool {
        let count=chart.count
        return ((encore ? 284.0: -4.0)...target).contains(beat) &&
        (0...count).contains(action) && (0...count).contains(called) &&
        (0...action).contains(hits) && (0...hits).contains(onBeat) && (0...hits).contains(combo) &&
        (0...7).contains(channels) && (0...3).contains(cursor) &&
        (0...7).contains(thrownFrom ?? 0) && (0...3).contains(thrownLane ?? 0) &&
        (thrownFrom==nil)==(thrownLane==nil) && (thrownFrom==nil)==(thrownAt==nil) &&
        ((encore ? 284.0: -4.0)...beat).contains(thrownAt ?? beat) &&
        (0...1000000).contains(mistakes) && (0...1.4).contains(flash) && feedback.utf8.count<=96 &&
        (0...1).contains(energy)
    }
    init(encore:Bool=false) {
        self.encore=encore
        beat=encore ? 284:-4;channels=encore ? 7:0
        energy=encore ? 0.74:0.29
    }
    mutating func move(_ amount:Int) {cursor=(cursor+amount+4)%4}
    private mutating func line(_ text:String,_ brightness:Float=1) {feedback=text;flash=brightness}
    mutating func punch(_ index:Int)->Bool {
        guard (0...3).contains(index),!countDown,!end,let cue=next else {return false}
        cursor=index
        let early=beat < cue.beat-4.00001
        if early {line("Wait for the count");return false}
        guard index==cue.lane else {
            line("Other channel")
            mistakes=min(999999,mistakes+1);combo=0;energy=max(0.073,energy-0.061)
            if index<3 {slide(index);channels ^= 1<<index}
            return false
        }
        let inTime=abs(beat-cue.beat)<=1.001
        let perfect=abs(beat-cue.beat)<=0.265
        action+=1;hits+=1;combo+=1
        if inTime {onBeat+=1}
        energy=min(1,energy+(inTime ? 0.162:0.098))
        line(perfect ? "Right on it":inTime ? "In time":beat<cue.beat ? "A little early":"A little late",1.15)
        slide(index)
        channels=cue.up ? channels | cue.mask:channels & ~cue.mask
        return true
    }
    /// A missed entrance is covered by the band a bar late. Still charged
    /// as a miss, it cannot leave the second half completely inaudible.
    mutating func advance(to position:Double,dt:Float)->(bits:Int,call:String?) {
        guard position.isFinite else {return (0,nil)}
        let old=beat
        beat=min(target,max(beat,position));flash=max(0,flash-dt)
        var events=0,voice:String?
        if countDown && floor(beat)>floor(old) {events |= Int(floor(beat))%2==0 ? 1:2}
        while let cue=next,beat-cue.beat>4.00001 {
            slide(cue.lane)
            channels=cue.up ? channels | cue.mask:channels & ~cue.mask
            action+=1;combo=0;energy=max(0.073,energy-0.087)
            line("Covered by the band",1.18);events |= 4
        }
        if let cue=next,called<=action,beat>=cue.beat-(encore ? 10:6) {
            called=action+1
            if !cue.line.isEmpty {voice=cue.line}
        }
        return (events,voice)
    }
}

struct HallDiary:Codable,Equatable {
    var intro=false,met=false
    var gigs=0,loud:Bool?
    var best=0,hits=0
    var valid:Bool {
        (0...10_000_000).contains(gigs) && (gigs==0)==(loud==nil) && (0...11).contains(best) && (0...best).contains(hits)
    }
    var reprise:String {loud==false ? "again/quiet":"again"}
}
enum BoxStage:Int,Codable {
    case yard,inside,cab,run,passenger,pages,hall,desk,check,song,breaktime,decision,answer,window
}
struct BoxRun:Codable {
    let prior:HallDiary
    var stage:BoxStage = .yard
    var front:Bool?
    var entry:Float=0,shutters:Float=0
    var spinning=false,turn:Float=0,seatTurn:Float=0
    var rotating=false,turned=false,sliding=false,shoved=false,travel:Float=0
    var wheelClock=false
    var calls=0,interval:Float=0
    var confirmed:Bool {calls==3}
    var canRing:Bool {stage == .run && age>=57 && !confirmed}
    var seen=Set<String>()
    var delay:Float=0,age:Float=0
    var startHP:Float=100
    var page=0
    var snapped:Bool?
    var retries=0
    var panel=HallDesk()
    var attempts=0,firstHits=0,firstBeat=0
    var loud:Bool?
    var score:Int {min(11,firstHits+(panel.encore ? panel.hits:0))}
    var needed:Int {attempts>=3 ? 3:5}
    var gates:Bool {stage.rawValue>=BoxStage.cab.rawValue}
    var onStage:Bool {stage.rawValue>=BoxStage.check.rawValue && stage.rawValue<=BoxStage.answer.rawValue}
    var locked:Bool {onStage || stage == .pages}
    var returning:Bool {stage.rawValue>=BoxStage.passenger.rawValue}
    var timed:Bool {wheelClock && !returning}
    var reunion:Bool {prior.loud != nil}
    var angle:Float {pi-turn}
    var carriage:Float {TramWorks.open*ease(0,1,travel)}
    var goals:[String] {
        typealias P=Platers
        switch stage {
        case .yard:return [P.front,P.arch]
        case .inside:return [P.cab]
        case .cab:return shoved ? [P.out]:turned || spinning ? [P.turn]:[P.out,P.turn]
        case .run:return [P.bay]
        case .passenger,.pages:return [P.seat]
        case .hall:return [P.door]
        case .window:return [P.window]
        default:return [P.desk]
        }
    }
    func task(_ wanted:Bool)->String {
        switch stage {
        case .yard:return "Get in  /  Buzzer or rail arch"
        case .inside:return "On foot  /  Find the red cab"
        case .cab:
            if spinning {return "Stop the cab facing the slip road"}
            if sliding {return "Shunt the blue van"}
            if turned {return "Through the narrow slip road"}
            if shoved {return "Straight out by the front gate"}
            return "Shove the van or turn the cab"
        case .run:
            if wanted && confirmed {return "Report withdrawn  /  Pull clear"}
            if wanted && canRing {return "Three toots for Mrs Rafferty   ·   \(calls) / 3"}
            return wanted ? "Lose the tail before the hall":"Park the cab inside the yellow tape"
        case .passenger:return "Open the left rear door"
        case .pages:return "Lift the seat  /  Turn the pages"
        case .hall:return "Go in through the front door"
        case .desk:return "Take the sound desk"
        case .check:return "Soundcheck"
        case .song:return panel.encore ? "Encore":"Just the Wan"
        case .breaktime:return attempts==0 ? "Get ready for the encore":"Listen for the count"
        case .decision:return "Make the call"
        case .answer:return "Listen to the hall"
        case .window:return "Return to Mrs Rafferty’s window"
        }
    }
}

extension Run {
    var boxOffice:BoxRun? {job?.boxOffice}
    var atGig:Bool {boxOffice?.locked == true}
    var redCab:Parked? {
        if car?.id==Platers.cabID {return car}
        return parked.first{$0.id==Platers.cabID}
    }
    var validBox:Bool {
        if hallBook?.valid==false {return false}
        guard let j=job,j.id==Platers.job else {return boxOffice==nil}
        guard let b=boxOffice,(0...1).contains(j.plan ?? 0),(0...1).contains(j.reply ?? 0),b.prior.valid,b.stage.rawValue==j.stage,!cycling,!aboard,!projecting,
              ride==nil,blackbird?.order==nil,trial==nil,j.change==nil,j.tail==nil,j.shift==nil,
              j.film==nil,j.survey==nil,j.flowers==nil,j.pressing==nil,b.panel.valid,
              b.seen.count<=170,b.seen.allSatisfy({$0.utf8.count<=72}),
              (0...j.contract.seconds).contains(j.time),(0...4).contains(b.page),
              (0...3).contains(b.calls),(0...4.31).contains(b.interval),
              b.calls==0 || b.stage.rawValue>=BoxStage.run.rawValue,
              (0...1).contains(b.entry),(0...1).contains(b.shutters),(0...1).contains(b.travel),
              (0...10000).contains(b.attempts),(0...10000).contains(b.retries),
              (0...7).contains(b.firstHits),(0...b.firstHits).contains(b.firstBeat),
              (0...100).contains(b.startHP),b.turn.isFinite,abs(b.turn)<tau+0.01,
              [b.delay,b.age,b.seatTurn].allSatisfy({$0.isFinite && $0>=0 && $0<=86400}),
              (b.front==nil)==(b.stage == .yard),!b.returning || (!motoring && b.wheelClock),
              !b.spinning || b.stage == .cab,!b.sliding || b.stage == .cab,
              !b.turned || !b.shoved,(!b.wheelClock || b.gates) else {return false}
        if b.stage == .cab || b.stage == .run {
            guard car?.id==Platers.cabID else {return false}
        }
        if b.stage.rawValue>=BoxStage.answer.rawValue && b.loud==nil {return false}
        for (id,model) in [(Platers.cabID,Vehicle.taxi),(Platers.truckID,Vehicle.van)] {
            let vehicles=parked.filter{$0.id==id}+(car?.id==id ? [car!]:[])
            guard vehicles.count==1,vehicles[0].model==model,vehicles[0].hp.isFinite,
                  vehicles[0].yaw.isFinite,vehicles[0].p.x.isFinite,vehicles[0].p.y.isFinite else {return false}
        }
        return true
    }
    func boxPitch()->AirScene {
        let key=hallBook?.loud==nil ? "offer":hallBook!.reprise+"/offer"
        let reply=hallBook?.loud==nil ? "offer":hallBook!.reprise
        let lines=BoxLines.scenes
        func say(_ suffix:String)->AirReply {
            let pair=lines[reply+"/"+suffix]!
            return AirReply(pair[0].1,pair[1].1)
        }
        return AirScene("senga",lines[key]![0].1,say("a"),say("b"))
    }
    func boxReceipt(_ j:ActiveJob)->[AirLine] {
        let b=j.boxOffice ?? BoxRun(prior:hallBook ?? HallDiary())
        let key=b.reunion ? b.prior.reprise+"/receipt":b.loud==true ? "receipt/loud":"receipt/quiet"
        return (BoxLines.scenes[key] ?? []).map{AirLine($0.0=="print" ? "tape":$0.0,$0.1)}
    }
}
