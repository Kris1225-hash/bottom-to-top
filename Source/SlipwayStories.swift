import Foundation
import simd

enum SlipwayLink:Int,Codable,CaseIterable {
    // These numbers are part of the road book. Append new links.
    case hello=0,egg,crane,chips,jokeOne,line,ladder,run,dress,doors,jokeTwo
    case cornwall=11,midlands,yorkshire,highlands,orkney,ulster,scilly,firth,penny,fryer
    case aerial=21,plays,rain,rattle,passing,flask,ferry,late,parked,there,dawn
    case caller=32,two,fork,loudLine,loudTicket,loudWho,loudShug
    case quietLine=39,quietPressure,quietDrums,quietTicket,quietFound
    case ten=44,held,stack,gone,herring,forks,voice,under,traffic,wave,afterDress
    case first=55,window,tempo,fiddles,horn

    static let keys=[
        "hello","egg","crane","chips","joke/one","line","ladder","run","dress","doors","joke/two",
        "ad/cornwall","ad/midlands","ad/yorkshire","ad/highlands","ad/orkney","ad/ulster","ad/scilly",
        "ad/firth","ad/penny","ad/chips","aerial","plays","rain","rattle","passing","flask","ferry",
        "night/late","night/parked","night/there","night/dawn","caller","two","fork","loud/line",
        "loud/ticket","loud/who","loud/shug","quiet/line","quiet/pressure","quiet/drums","quiet/ticket",
        "quiet/found","ten","held","stack","gone","herring","forks","voice","after/under",
        "after/traffic","after/wave","after/dress","slip/first","slip/window","slip/speed","slip/fiddles","slip/horn"
    ]
    private static let captions=keys.enumerated().map { (index,key) in
        let words=index<55 ? ClydeLinks.scenes[key]:BoxLines.scenes[index==55 ? key+"/quiet":key]
        return (words ?? []).map{AirLine($0.0,$0.1)}
    }
    private static let loudFirst=(BoxLines.scenes["slip/first/loud"] ?? []).map{AirLine($0.0,$0.1)}
    static let ads=Array(allCases[11...20])
    static let repeating=Array(allCases[11...31])
    static let roadEvents:[Self]=[.passing,.rain,.rattle,.flask,.ferry]
    static let mask:UInt64=(1 << 60)-1
    var key:String {Self.keys[rawValue]}
    var bit:UInt64 {1 << rawValue}
    func captions(_ loud:Bool)->[AirLine] {self == .first && loud ? Self.loudFirst:Self.captions[rawValue]}
    func pauseBefore(_ index:Int)->Float {self == .loudLine && index==captions(false).count-1 ? 2:0}
    var opening:Float {self == .run ? 2:self == .herring ? 5:0}
    var cooldown:Int {self == .plays ? 40:rawValue<=20 ? 10:20}
    var repeatSlot:Int? {(11...31).contains(rawValue) && self != .aerial ? rawValue-11:nil}
}

struct SlipwayRoad {
    var clock:Float
    var hours:Float
    var tuned:Bool
    var drive:Bool
    var quiet:Bool
    var busy:Bool
    var parked:Bool
    var rainy:Bool
    var besideBoat:Bool
    var contacts:Int
    var escapes:Int
    var penny:Bool
    var region:SlipwayLink?
    var night:Bool {hours>=21 || hours<5.5}
}

/// Owns the record cue and its captions. A broadcast never occupies the
/// mission dialogue queue or stores a copy of its script in the road book.
struct SlipwayStory:Codable,Equatable {
    struct Signal:Codable,Equatable {
        let link:SlipwayLink
        let at:Float
        var expires:Float {at+(link == .ferry ? 60:link == .passing ? 14:45)}
    }
    static let record:Float=195
    static let quietStart:Float=130
    static let quietEnd:Float=146.5
    static let lastBus:Float=22+31.0/60
    static let limit=1_000_000

    var heard:UInt64=0
    var loud:Bool
    var penBeforeLine:Bool?
    var plays=0
    var playhead:Float=0
    var restart:UInt32=0
    var lastPlayed=[Int](repeating:-1,count:21)
    var completedAt:Int=0
    var quietUsed=false
    var recordsToPlay=0
    var returnToSecond=false
    var drivePlays=0
    var recentDrive=false
    var tenDrives=0
    var lastHour:Float?
    var heldDue=false
    var parkedFor:Float=0
    var lastRain:Bool?
    var lastBeside:Bool?
    var lastContacts:Int?
    var lastEscapes:Int?
    var pending=[Signal]()

    /// A break has at most two links. The current link is the first one
    /// until it is fully heard. A quiet link has no agenda.
    var breakLinks=[SlipwayLink]()
    var active:SlipwayLink?
    var line=0
    var remaining:Float=0
    var pause:Float=0

    init(loud:Bool) {self.loud=loud}

    func has(_ link:SlipwayLink)->Bool {heard&link.bit != 0}
    var cue:AirLine? {
        guard let active,pause==0 else {return nil}
        let lines=active.captions(loud)
        return lines.indices.contains(line) ? lines[line]:nil
    }
    var recordGain:Float {
        if !breakLinks.isEmpty {return 0}
        if active == .caller && line>0 {return 0.18}
        return active==nil ? 1:0.42
    }

    /// Only the first return to the ticket window can change this branch.
    mutating func quietReprise() {
        if penBeforeLine==nil && !loud {penBeforeLine = !has(.quietLine)}
    }

    mutating func signal(_ link:SlipwayLink,_ at:Float) {
        guard SlipwayLink.roadEvents.contains(link) else {return}
        pending.removeAll{$0.link==link}
        pending.append(Signal(link:link,at:at))
    }

    private mutating func seek(_ position:Float) {
        playhead=position
        restart &+= 1
        quietUsed=false
    }

    mutating func interrupt() {
        if has(.stack) && !has(.herring) {returnToSecond=true}
        if !breakLinks.isEmpty {seek(0)}
        breakLinks.removeAll()
        active=nil;line=0;remaining=0;pause=0
    }

    private mutating func start(_ link:SlipwayLink) {
        active=link;line=0;pause=link.opening
        remaining=link.captions(loud).first?.seconds ?? 0
    }

    private mutating func startBreak(_ links:[SlipwayLink]) {
        guard let first=links.first else {return}
        breakLinks=links
        start(first)
    }

    private mutating func finishLink(_ link:SlipwayLink) {
        heard |= link.bit
        if let index=link.repeatSlot {lastPlayed[index]=plays}
        pending.removeAll{$0.link==link}
        if link == .two || link == .stack {recordsToPlay=2}
        if link == .ten {tenDrives=0;heldDue=false}
        if link == .herring || (51...54).contains(link.rawValue) {completedAt=plays}

        active=nil;line=0;remaining=0;pause=0
        guard !breakLinks.isEmpty else {return}
        breakLinks.removeFirst()
        if let next=breakLinks.first {start(next)}
        else {seek(0)}
    }

    private mutating func tickLink(_ dt:Float) {
        guard let active else {return}
        var left=dt
        if pause>0 {
            let used=min(pause,left)
            pause-=used;left-=used
        }
        remaining=max(0,remaining-left)
        if remaining>0 || pause>0 {return}
        let lines=active.captions(loud)
        line+=1
        if lines.indices.contains(line) {
            remaining=lines[line].seconds;pause=active.pauseBefore(line)
        } else {finishLink(active)}
    }

    func due(_ link:SlipwayLink)->Bool {
        guard let slot=link.repeatSlot else {return !has(link)}
        return lastPlayed[slot]<0 || plays-lastPlayed[slot]>=link.cooldown
    }

    private func ad(_ road:SlipwayRoad,afterAerial:Bool=false,preferFryer:Bool=false)->SlipwayLink? {
        let choices=SlipwayLink.ads.filter {
            ($0 == .fryer || has(.aerial) || afterAerial) &&
            ($0 != .penny || road.penny) && ($0 != .fryer || !has(.two)) && due($0)
        }
        if preferFryer && choices.contains(.fryer) && !has(.fryer) {return .fryer}
        if let region=road.region,choices.contains(region),!has(region) {return region}
        if let unheard=choices.first(where:{!has($0)}) {return unheard}
        return choices.min{lastPlayed[$0.rawValue-11]<lastPlayed[$1.rawValue-11]}
    }

    private func withAd(_ link:SlipwayLink,_ road:SlipwayRoad)->[SlipwayLink] {
        let advert=ad(road,preferFryer:link == .dress)
        return advert.map{[$0,link]} ?? [link]
    }

    func breakPlan(_ road:SlipwayRoad)->[SlipwayLink] {
        if !has(.hello) {return [.hello]}
        for pair:[SlipwayLink] in [[.egg,.crane],[.chips,.jokeOne],[.line,.ladder]] {
            let next=pair.filter{!has($0)}
            if !next.isEmpty {return next}
        }
        if !has(.run) {return [.run]}
        if !has(.aerial) {return [.aerial]+(ad(road,afterAerial:true).map{[$0]} ?? [])}
        let boat:[SlipwayLink]=[.dress,.doors,.jokeTwo]
        if let next=boat.first(where:{!has($0)}) {return withAd(next,road)}
        if has(.caller) && !has(.two) {return [.two]}
        if has(.two) && !has(.fork) {return withAd(.fork,road)}
        if has(.fork) && !has(.ten) {
            let branch:[SlipwayLink]
            if loud {branch=[.loudLine,.loudTicket,.loudWho,.loudShug]}
            else if penBeforeLine == true {branch=[.loudLine,.quietTicket]}
            else if penBeforeLine == false {branch=[.quietLine,.quietTicket,.quietFound]}
            else {branch=[.quietLine,.quietPressure,.quietDrums,.quietTicket]}
            if let next=branch.first(where:{!has($0)}) {
                if next == .quietDrums {return has(.tempo) ? [next]:[.tempo,next]}
                return withAd(next,road)
            }
            return withAd(.ten,road)
        }
        if has(.held) && !has(.stack) {return [.stack]}
        if has(.stack) && !has(.herring) {return has(.gone) ? [.herring]:[]}
        if has(.herring) {
            if !has(.forks) {return [.forks]}
            if !has(.voice) {return [.voice]}
            if penBeforeLine == false && !has(.quietFound) {return [.quietFound]}
            if plays-completedAt>=3 {
                let epilogue:[SlipwayLink]=[.under,.traffic,.wave,.afterDress]
                if let next=epilogue.first(where:{!has($0)}),
                   (next != .traffic || road.night) && (next != .wave || !road.night) {
                    return withAd(next,road)
                }
            }
        } else if has(.ten) && penBeforeLine == false && !has(.quietFound) {
            return [.quietFound]
        }
        if let ad=ad(road) {
            let filler:[SlipwayLink]=[.rattle,.ferry,.flask]
            let next=filler.first{eligibleEvent($0,road) && due($0)}
            return [ad]+(next.map{[$0]} ?? [])
        }
        return []
    }

    private func eligibleEvent(_ link:SlipwayLink,_ road:SlipwayRoad)->Bool {
        if link == .flask {return has(.aerial) && has(.dress)}
        if (link == .rain || link == .passing) && has(.stack) {return !road.night}
        return true
    }

    private func quietLink(_ road:SlipwayRoad)->SlipwayLink? {
        if has(.stack) && !has(.herring) && recordsToPlay==1 && !has(.gone) {return .gone}
        if recordsToPlay>0 {return nil}
        if heldDue && !has(.held) {return .held}
        if !has(.first) {return .first}
        if has(.jokeTwo) && !has(.caller) {return .caller}
        if let signal=pending.reversed().first(where:{due($0.link) && eligibleEvent($0.link,road)}) {
            return signal.link
        }
        if has(.two) {
            let band:[SlipwayLink]=[.window,.tempo,.fiddles,.horn]
            if let next=band.first(where:{!has($0)}) {return next}
        }
        if drivePlays==5 && due(.plays) {return .plays}
        let h=road.hours
        if h>=5.5 && h<7.1 && due(.dawn) {return .dawn}
        if h>=1 && h<4 && due(.there) {return .there}
        if (h>=23 || h<2) && due(.late) {return .late}
        return nil
    }

    mutating func advance(_ dt:Float,_ road:SlipwayRoad) {
        if road.rainy && lastRain==false {signal(.rain,road.clock)}
        if road.besideBoat && lastBeside != true && road.drive {signal(.passing,road.clock)}
        if let lastContacts,road.contacts>lastContacts {signal(.rattle,road.clock)}
        if let lastEscapes,road.escapes>lastEscapes {signal(.flask,road.clock)}
        lastRain=road.rainy;lastBeside=road.besideBoat
        lastContacts=road.contacts;lastEscapes=road.escapes
        pending.removeAll{$0.expires<road.clock}
        let previous=lastHour
        lastHour=road.hours

        if road.tuned && road.drive {
            if !recentDrive {
                drivePlays=0
                if has(.ten) && !has(.held) {tenDrives=min(2,tenDrives+1)}
            }
            recentDrive=true
        } else {recentDrive=false}
        parkedFor=road.tuned && road.parked && road.night ? min(60,parkedFor+dt):0

        if !road.tuned || !road.quiet && !(road.parked && active == .parked) {
            let lostRecord=recordsToPlay>0 && (!road.tuned || road.busy || !road.drive)
            if active != nil || lostRecord {interrupt()}
        }
        if !road.tuned {return}

        if has(.ten) && !has(.held) {
            let crossed=previous.map{$0<Self.lastBus && road.hours>=Self.lastBus} ?? false
            if crossed || tenDrives>=2 && road.night {heldDue=true}
            if crossed && road.quiet && active==nil {
                seek(Self.quietStart)
            }
        }
        if returnToSecond && road.quiet {
            returnToSecond=false;recordsToPlay=1;seek(Self.quietStart)
        }

        if !breakLinks.isEmpty {
            tickLink(dt)
            return
        }
        if active==nil && road.quiet && !has(.hello) {
            startBreak([.hello]);return
        }
        if active==nil && road.parked && parkedFor>=60 && due(.parked) && has(.hello) && recordsToPlay==0 {
            start(.parked)
        }
        if active==nil && road.quiet {
            let window=playhead>=Self.quietStart && playhead<Self.quietEnd
            if window,!quietUsed,let link=quietLink(road) {
                start(link);quietUsed=true
            } else if recordsToPlay==0 && !window && pending.contains(where:{$0.link == .passing}) &&
                        due(.passing) && eligibleEvent(.passing,road) {
                start(.passing)
            }
        }
        tickLink(dt)
        playhead=min(Self.record,playhead+dt)
        if playhead<Self.record || active != nil {return}

        plays=min(Self.limit,plays+1)
        if road.drive {drivePlays=min(6,drivePlays+1)}
        if recordsToPlay>0 {
            recordsToPlay-=1
            if recordsToPlay>0 {seek(0);return}
            if has(.stack) && !has(.herring) && (!road.quiet || returnToSecond || !has(.gone)) {
                returnToSecond=true;seek(0);return
            }
        }
        if road.quiet && !returnToSecond {
            let plan=breakPlan(road)
            if !plan.isEmpty {startBreak(plan);return}
        }
        seek(0)
    }

    var valid:Bool {
        guard heard & ~SlipwayLink.mask == 0,(0...Self.limit).contains(plays),
              (0...plays).contains(completedAt),lastPlayed.count==21,lastPlayed.allSatisfy({(-1...plays).contains($0)}),
              (0...Self.record).contains(playhead),(0...6).contains(drivePlays),(0...2).contains(tenDrives),
              (0...2).contains(recordsToPlay),(0...60).contains(parkedFor),lastHour.map({(0...24).contains($0)}) != false,
              lastContacts.map({$0>=0}) != false,lastEscapes.map({$0>=0}) != false,
              pending.count<=SlipwayLink.roadEvents.count,Set(pending.map(\.link)).count==pending.count,
              pending.allSatisfy({SlipwayLink.roadEvents.contains($0.link) && $0.at.isFinite && $0.at>=0}),
              breakLinks.count<=2,Set(breakLinks).count==breakLinks.count,
              breakLinks.isEmpty || breakLinks.first==active else {return false}
        guard let active else {return line==0 && remaining==0 && pause==0}
        let lines=active.captions(loud)
        guard lines.indices.contains(line),remaining>0,remaining<=lines[line].seconds else {return false}
        return (0...max(line==0 ? active.opening:0,active.pauseBefore(line))).contains(pause)
    }
}

extension Game {
    func prepareSlipway() {
        guard state.canTuneSlipway,state.story?.slipway==nil,let loud=state.hallBook?.loud else {return}
        if state.story==nil {state.story=AirStory()}
        state.story?.slipway=SlipwayStory(loud:loud)
    }

    private func slipwayRegion(_ p:V2)->SlipwayLink? {
        switch world.district(p)?.id {
        case "antrim":return .ulster
        case "orkney":return .orkney
        case "scilly":return .scilly
        default:break
        }
        if FirthBank.near(p) {return .firth}
        let region=world.regions[world.regionID(p.y)].name
        switch region {
        case "Cornwall":return .cornwall
        case "The Midlands":return .midlands
        case "Yorkshire","North Yorkshire":return .yorkshire
        case "Highlands":return .highlands
        default:return nil
        }
    }

    func tickSlipway(_ dt:Float) {
        guard state.canTuneSlipway else {return}
        let tuned=state.station==SlipwayRadio.dial
        if tuned {prepareSlipway()}
        guard var show=state.story?.slipway else {return}
        let free=mode == .street && state.job==nil && state.ride==nil && state.law.level==0 &&
            state.blackbird?.order==nil && state.story?.queue.isEmpty != false && state.story?.muted != true &&
            !state.aboard && state.trial==nil && !atLoft && state.sounds==nil
        let road=SlipwayRoad(clock:state.clock,hours:state.hours,tuned:tuned,drive:state.driving,
                             quiet:free && state.driving && abs(state.speed)>3,
                             busy:!free,
                             parked:free && state.driving && abs(state.speed)<0.52,
                             rainy:state.rain>0.08,
                             besideBoat:distance_squared(state.pos,Canting.centre+Canting.berth)<sq(48),
                             contacts:state.contacts,escapes:state.escapes,
                             penny:state.done.contains(PennyBank.job),
                             region:slipwayRegion(state.pos))
        let before=show.heard
        show.advance(dt,road)
        state.story?.slipway=show
        let newly=show.heard & ~before
        guard newly != 0,let link=SlipwayLink(rawValue:newly.trailingZeroBitCount) else {return}
        if link.rawValue<=10 || (32...54).contains(link.rawValue) {
            state.story?.file(TapeCut(title:"Slipway 98.5   /   "+link.title,lines:link.captions(show.loud)))
        }
    }
}

extension SlipwayLink {
    var title:String {
        let titles=[
            "The bit in the middle","A soft egg","The traffic","Four minutes","The guide herring","Line two",
            "The ladder","The postbox","The 62","The last bus","Not Dunoon",
            "Dreckly","Anchors","Walls","There’s a hill","Hats","A wee bag","One careful owner","Mr Ross",
            "It goes along a bit","The Basin Fryer","One big aerial","The sixth time","Rain","A noise","Nodding",
            "The flask","Just off a boat","No rush","The house’ll keep","Are you there?","Still yesterday",
            "Turn your radio down","Six and a half minutes","How many forks","That was him","Half of 1031",
            "Somebody higher up","The other half","The airport bus","The top one","Listen to the drums",
            "A misprint","His bus came","Greenock","The ten thirty-one","A short cut","A hard egg",
            "Nearly what the herring says","Two","The button","Underneath","The kettle","Waving","The cupboard"
        ]
        return titles.indices.contains(rawValue) ? titles[rawValue]:key
    }
}
