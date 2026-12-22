import Foundation
import simd

struct Contract {
    let id:Int
    let name:String
    let sender:String
    let brief:String
    let start:String
    let seconds:Float
    let payment:Int
    let zone:String
    let tint:Int
    let receipt:String
    func outcome(_ pay:Int)->String {
        if id==ComfortZone.job {
            return DemoDeal.allCases.first(where:{$0.fee==pay})?.receipt ?? receipt
        }
        if id==1 && pay>1250 {return "Flip Side is on 91.8 FM. The ledgers and the record are safe."}
        if id==Redway.job && pay>1150 {return "Starlight is back on the circuit. Replay Night post at the projector. That includes £550 for the long ride."}
        if id==6 && pay>2100 {return "Iona has your photograph. The fee includes £250 for the survey."}
        return receipt
    }
}
let contracts:[Contract]=[
    .init(id:0,name:"Dead air",sender:"NEL / TIDE FM",brief:"Our last master is on tape. Get it to either transmitter, then hand it over on foot. The cliff studio pays extra. Keep the case intact.",start:"reel",seconds:122,payment:480,zone:"THE LIZARD",tint:0x5ce2bd,receipt:"Two studios. One surviving tape. You’re on the air."),
    .init(id:1,name:"Borrowed time",sender:"FINN / NIGHT SHIFT",brief:"Escape with the ledgers or collect the acetate too. Lose the patrol before the lock-up beyond Bodmin. The lanes west of the A30 give cover.",start:"toll",seconds:150,payment:1250,zone:"TRURO",tint:0xff9b4b,receipt:"The books are safe. The auditor is less thrilled."),
    .init(id:2,name:"Chalk run",sender:"KIT / SPLIT CLUB",brief:"Choose the Marlborough or forest timing gate and beat the clock to the Vale. The forest pays more. Stay in one car.",start:"dash",seconds:104,payment:900,zone:"AMESBURY",tint:0xffc94c,receipt:"Fastest thing on the plain since the last bus."),
    .init(id:3,name:"Grid failure",sender:"NEL / TIDE FM",brief:"Our Milton Keynes link is down. Rewire both street cabinets on foot in either order. You have three fuses. Bring the meter north of H4.",start:"wire",seconds:265,payment:1550,zone:"MILTON KEYNES",tint:0x68d3fa,receipt:"Both relays are live. You can hear us from the M1."),
    .init(id:4,name:"Hot metal",sender:"ASH / FOUNDRY",brief:"Walk into Kelham Works on River Street. Use the crane to recover the keys. Drive the orange Kestrel to the Leeds breakers, lose the patrol and keep the car in one piece.",start:"metal",seconds:225,payment:2200,zone:"SHEFFIELD",tint:0xff754d,receipt:"The Kestrel is home. The foundry has other questions."),
    .init(id:5,name:"High water",sender:"SOL / MOUNTAIN RESCUE",brief:"Get a generator to Eden. Cross the A66 summit or the rough ridge for a bigger fee. A heavy hit ruins the coils.",start:"passJob",seconds:163,payment:1475,zone:"SCOTCH CORNER",tint:0xf3cd69,receipt:"The flood pumps have power again."),
    .init(id:6,name:"The quiet mile",sender:"IONA / FORESTRY",brief:"Keep below 52 mph after Blair. Take the A9 or the old road. I’ll add £250 for a clear deer photo on foot. Wire in the receiver at the summit.",start:"listen",seconds:205,payment:1800,zone:"PITLOCHRY",tint:0x9ae28a,receipt:"The receiver is live. The herd can graze in peace."),
    .init(id:7,name:"One last signal",sender:"NEL / TIDE FM",brief:"Fit a fuse at John o’ Groats, tune the dial at Brough, then broadcast from Dunnet Head on foot. One final signal across the firth.",start:"broadcast",seconds:205,payment:2800,zone:"WICK",tint:0xff9073,receipt:"The northern tower is live. Sign the coast book beside the lighthouse."),
    .init(id:8,name:"Press run",sender:"MAE / LARNE LATE",brief:"Our press has jammed. Take the last edition north by Whitehead or the inland A8. The coast shop pays extra if you pass their sign. Leave the bundle on foot in Larne.",start:"antrim/job",seconds:282,payment:1340,zone:"BELFAST",tint:0x82ebbe,receipt:"The presses are rolling again. You made page three."),
    .init(id:9,name:"Between tides",sender:"RONA / HARBOUR RADIO",brief:"This valve is older than the van. Bring it over the barriers to Kirkwall. Pass the works or swing west to the beach for an extra fee. Protect the glass.",start:"orkney/job",seconds:366,payment:1825,zone:"SOUTH RONALDSAY",tint:0xffbd70,receipt:"The harbour can hear all the way to Hoy."),
    .init(id:10,name:"Iron and bronze",sender:"NEL / TIDE FM",brief:"Record the wheel at Wheal South and the bells in Truro. Pick either order. Bring both to my desk at Tide FM before we go live. Three bad takes lose the slot.",start:"fieldwork",seconds:375,payment:1650,zone:"KYNANCE",tint:0xffbd70,receipt:"Cornwall is on 95.7 FM. You can now use Iron and Bronze at either studio."),
    .init(id:11,name:"Grid fifteen",sender:"KIT / SPLIT CLUB",brief:"One lap, all fifteen roundabouts. Choose your first turn, then cross each beam clockwise in the same car. Beat the pace car or your own best time. H6 appears twice. Only the first pass counts.",start:"fifteen",seconds:450,payment:1350,zone:"MILTON KEYNES",tint:0xfcc956,receipt:"All fifteen beams passed."),
    .init(id:12,name:"Petal to the metal",sender:"MAZ / FLOWER FLIGHT",brief:"Last freight flight of the day. Fetch the Telegraph flowers or take the long way to Pelistry for a bigger fee. Strap the crate down while parked. Hard turns bruise the blooms. Carry them to the airfield counter.",start:"scilly/job",seconds:289,payment:1670,zone:"HUGH TOWN",tint:0xf9cc5a,receipt:"Maz has the flowers. They’ll be in the mainland markets by morning."),
    .init(id:13,name:"Soundings",sender:"JOSS / SOUND WATCH",brief:"Borrow the launch. Take three readings at a yellow buoy in the Inner Channel or go west for an extra £625. Land on Tresco, tune both bands at the watch house and get the log back to this pier. Three misses lose the signal.",start:"scilly/sound",seconds:325,payment:1840,zone:"HUGH TOWN PIER",tint:0x6fe4be,receipt:"Clear as a bell. That low rumble under the tide is the whole island singing."),
    .init(id:14,name:"The long cut",sender:"RAY / COURTYARD CINEMA",brief:"Ride the Plover to Whistle. Ring once for the coast film, or twice at Starlight for Night post and £550 extra. Get off, take the tin and pedal back. You’re running the projector tonight.",start:Redway.start,seconds:149,payment:1150,zone:"MILTON KEYNES",tint:0xffb754,receipt:"The last light is back on the circuit. Replay it any time at the courtyard projector."),
    .init(id:BusShift.job,name:"Clocking off",sender:"SAL / STEEL VALLEY",brief:"The furnace crew need the last train. Give them a smooth ride to Steel End, then take the brass staff up to the platform. The Wicker run pays extra.",start:BusShift.start,seconds:255,payment:1560,zone:"SHEFFIELD",tint:0xf7b640,receipt:"Two bells and a green light. Everyone made the last train."),
    Vane.contract,
    .init(id:PennyBank.job,name:PennyBank.title,sender:"WIN / PENNY BANK",brief:"Win’s got a bank wants robbing. Take the switch or the side door, work the penny falls and look in the strongroom. The clock starts when you lift the keys.",start:PennyBank.start,seconds:202,payment:1420,zone:"TRURO",tint:0xffb06b,receipt:"Book balanced. The money and the apology are separate trips."),
    .init(id:Platers.job,name:Platers.title,sender:"SENGA / PLATERS’ HALL",brief:"Somebody’s nicked a box office on four wheels. Fetch it from the tram works, shake the tail and bring it home before the gig. They’ll need you on the sound desk.",start:Platers.start,seconds:175,payment:1280,zone:"GLASGOW",tint:0xf49370,receipt:"Slipway 98.5   /   The gig is on your radio."),
    .init(id:ComfortZone.job,name:ComfortZone.title,sender:"COMFORT ADDO / H5",brief:"Somebody’s collecting the last two Cairn Sixes from Car Park 4. One gets a new owner, one gets crushed. Borrow a car, find the demonstrator and bring it out before Reg points.",start:ComfortZone.start,seconds:360,payment:1800,zone:"MILTON KEYNES",tint:0xf2be45,receipt:"Mileage unwarranted. Keys handed over."),
    .init(id:SaleRoom.job,name:SaleRoom.jobName,sender:"HEDLEY / PENRYN QUAY",brief:"Buy a tub of whiting for a man who can’t bid on his own fish. Stop the clock in the ring or slip in round the back. Load it yourself and leave the bung out.",start:SaleRoom.start,seconds:270,payment:860,zone:"PENRYN",tint:0xf29bb5,receipt:"One tub, blue. Contents as described, more or less.")
]
struct ActiveJob:Codable {
    var id:Int
    var time:Float
    var stage:Int=0
    var bits:Int=0
    var fuses:Int?
    var spoiled:Int?
    var flowers:FlowerBox?
    var survey:Sounding?
    var shift:BusShift?
    var film:FilmRun?
    var pressing:Pressing?
    var change:ChangeRun?
    var demo:DemoRun?
    var boxOffice:BoxRun?
    var sale:LotRun?
    var hammer:LotRecovery?
    var tail:Tail?
    var reply,plan:Int?
    var iron,bronze:FieldTake?
    var quality:Float=100
    var bonus:Int=0
    var over:Float=0
    var carID:Int = -1
    var contract:Contract {contracts[id]}
    var goals:[String] {
        if id==SaleRoom.job {return sale?.goals ?? [SaleRoom.door,SaleRoom.slip]}
        if id==ComfortZone.job {return demo?.goals ?? [ComfortZone.approach]}
        if id==Platers.job {return boxOffice?.goals ?? [Platers.front,Platers.arch]}
        if id==PennyBank.job {return change?.goals ?? [PennyBank.main,PennyBank.crank]}
        if let tail {return tail.goals}
        switch id {
        case Vane.job:return [Vane.lane]
        case BusShift.job:return stage==0 ? [BusShift.bus]:stage==1 ? [shift?.stopID ?? SteelValley.stand(0)]:[SteelEnd.dispatchID]
        case Redway.job:return stage==0 ? [Redway.short,Redway.long]:[Redway.finish]
        case 0:return ["westTape","eastTape"]
        case 1:
            if pressing != nil && stage<2 {return [stage==0 ? Pressing.voss:Pressing.flip]}
            return ["safe"]
        case 2:return stage==0 ? ["gateA","gateB"]:["timing"]
        case 3:
            if bits==3 {return ["gridFinish"]}
            return [bits&1==0 ? "gridWest":nil,bits&2==0 ? "gridEast":nil].compactMap{$0}
        case 4:return [stage==0 ? "yardKey":stage==1 ? "getaway":"buyer"]
        case 5:return stage==0 ? ["passRoad","passTrail"]:["passDrop"]
        case 6:return stage==0 ? ["deer"]:["ridgeLine"]
        case Sounding.job:return stage==0 ? [Sounding.eastID,Sounding.westID]:[stage==1 ? Sounding.watch:Sounding.back]
        case 12:return stage==0 ? ["scilly/A","scilly/B"]:["scilly/end"]
        case 8:return stage==0 ? ["antrim/A","antrim/B"]:["antrim/end"]
        case 9:return stage==0 ? ["orkney/A","orkney/B"]:["orkney/end"]
        case 10:
            if bits&3==3 {return ["tideStudio"]}
            return [bits&1==0 ? "iron":nil,bits&2==0 ? "bronze":nil].compactMap{$0}
        case GridCourse.job:return [GridCourse.gateID(stage,bits&1 != 0)]
        default:return [stage==0 ? "fuse":stage==1 ? "dial":"air"]
        }
    }
    func goalText(_ hot:Bool)->String {
        if let sale {return sale.task}
        if let demo {return demo.task(hot)}
        if let boxOffice {return boxOffice.task(hot)}
        if let change {return change.task(hot)}
        if let tail {return tail.task(hot)}
        switch id {
        case BusShift.job:return shift?.instruction(stage) ?? "Clock in at River Street"
        case Redway.job:
            if stage==1 {return "Ride to the cinema, then walk to the projector"}
            if stage==2 {return "Hold the film at its marked speed"}
            if film?.open==true {return "Step off and collect the print at the shutter"}
            if film?.rings==1 {return "Starlight   /   Ring the bell once more"}
            return "Ring once at Whistle or twice at Starlight"
        case 0:return "Hand off on foot at either studio"
        case 1:
            if pressing != nil {
                if stage<2 {return stage==0 ? "Find Voss & Son in Coinage Market":"Cue the record at Flip Side"}
                return hot ? "Lose both patrols before the handoff":"Take the recording to the lock-up"
            }
            return hot ? "Lose the patrol before the handoff":"Take the ledgers to the lock-up"
        case 2:return stage==0 ? "Race through either timing gate":"Beat the clock to the Vale"
        case 3:return bits==3 ? "Return the meter north of H4":"Reset the two relays on foot  •  \(bits.nonzeroBitCount)/2"
        case 4:return stage==0 ? "Use the crane inside Kelham Works":stage==1 ? "Get into the Kestrel in the yard":hot ? "Lose the patrol in the Kestrel":"Park the Kestrel at the breakers"
        case 5:return stage==0 ? "Cross the A66 crest or take the ridge":"Unload the generator on foot"
        case 6:return stage==0 ? "Pass through the forest gate":bits==1 ? "Photo banked   •   52 mph to the summit":"Keep under 52 mph to the summit"
        case Sounding.job:return stage==0 ? "Take three readings aboard the launch":stage==1 ? "Tune the receiver on Tresco":"Return the log to Hugh Town pier"
        case 12:return stage==0 ? "Collect flowers on foot at either farm":"Bring the flowers to Air Freight on foot"
        case 8:return stage==0 ? "Cross Whitehead or the A8 uplands":"Take the bundle to Larne on foot"
        case 9:return stage==0 ? "Take the works or the west beach":"Hand over the valve in Kirkwall"
        case 10:
            if hot {return "Lose the patrol to get a clean recording"}
            return bits&3==3 ? "Mix both sounds inside Tide FM":"Record the wheel and bells  •  \((bits&3).nonzeroBitCount)/2"
        case GridCourse.job:return stage==GridCourse.count ? "Finish northbound on V6":"Clockwise  /  Gate \(stage+1) of 15"
        default:return stage==0 ? "Fit the fuse at John o’ Groats":stage==1 ? "Tune the Brough transmitter":"Broadcast from the lighthouse"
        }
    }
}
struct TracePoint:Codable {
    var p:V2
    var yaw:Float
    var storey:MultiStorey.Support?
}
struct Police:Codable {
    var p:V2
    var yaw:Float
    var speed:Float
    var lastHit:Float=0
    var stuck:Float=0
    var lost:Float=0
    // Optional to keep older road books compatible, even during a chase.
    var travelled:Float?
    var wheelTurn:Float?
    var sentry:MultiStorey.Portal?
    var reserveSentry:Bool?
}
struct Law:Codable {
    var getaway:Getaway?
    var level:Int=0
    var cops=[Police]()
    var path=[TracePoint]()
    var cold:Float=0
    var arrest:Float=0
    var grace:Float=0
    var elapsed:Float=0
    var spawn:Float=0
    var seen:Bool=false
    var rewardable:Bool=false
    // One radio channel for the whole patrol. Older books already
    // carry the last few tyre marks and can resume from the final one.
    var report:TracePoint?
    var reportedSpeed:Float?
    var descriptionAtReport:PatrolSubject?
    var searchTime:Float {Float(6+level*2)}
    mutating func sighting(_ p:V2,_ yaw:Float,_ speed:Float,storey:MultiStorey.Support?=nil) {
        let point=TracePoint(p:p,yaw:yaw,storey:storey)
        report=point
        reportedSpeed=speed
        if path.last.map({distance_squared($0.p,p)>sq(2.8) || $0.storey != storey}) ?? true {
            path.append(point)
            if path.count>160 {path.removeFirst(20)}
        }
    }
}
struct Run:Codable {
    static let currentRevision=26
    var pennyBook:PennyDiary?
    var hallBook:HallDiary?
    var lotBook:LotBook?
    var morning:Morning?
    var february:February?
    var ladyCar:Int?
    var loftBook:DooBook?
    var revision=Run.currentRevision
    var pos:V2
    var yaw:Float=0
    var car:Parked?
    var storey:MultiStorey.Support?
    var chipsUntil:Float?
    var cabJump:CabJump?
    var demoBook:DemoDiary?
    var papers:PaperFile?
    var biscuits:BiscuitBook?
    var wardrobe:Wardrobe?
    var lampFalls:[Int:LampFall]?
    var visitor:VisitorPass?
    var bike:Bicycle?
    var helm:Helm?
    var leftAtTresco:Bool?
    var seaMiles:Double?
    var parked:[Parked]
    var speed:Float=0
    var slide:Float=0
    var wheel:Float=0
    var steer:Float=0
    var gearbox:Automatic?
    var stepPhase:Float=0
    var velocity=V2.zero
    var airborne:Float=0
    var lift:Float=0
    var clock:Float=0
    var hours:Float=16.5
    var wet:Float=0
    var precipitation:Float?
    var rain:Float {precipitation ?? wet}
    var cash:Int=350
    var miles:Double=0
    var foot:Float=0
    var maxZ:Float=0
    var record:Float=0
    var law=Law()
    var blackbird:BlackbirdBook?
    var lifts:LiftBook?
    var ride:LiftRide?
    var story:AirStory?
    var policeLog:BandBook?
    var job:ActiveJob?
    var done=[Int]()
    var collected=[String]()
    var sightings:Int?
    var pins=[String]()
    var goal:String?
    var pin:V2?
    var firstCar:Bool=false
    var arrival:Bool=false
    var reached:Bool=false
    var escapes:Int=0
    var busts:Int=0
    var contacts:Int=0
    var deliveries:Int=0
    var ferries:[String]=[]
    var dispatched:Float?
    var railAge:Float?
    var railViaWicker:Bool?
    var vehicleIDs=[Int]()
    var cairnOwned:Bool?
    var cairnSaleClaims:UInt32?
    var station:Int=0
    var cut:RadioCut?
    var practice:Pressing?
    var flipUnlocked:Bool?
    var slipwayOpen:Bool?
    var canTuneSlipway:Bool {slipwayOpen==true && done.contains(Platers.job)}
    var darts:DartLeg?
    var show:Projector?
    var prints:Int?
    var pubWins,bestLeg,playedLegs:Int?
    var trial:GridLap?
    var westTime,eastTime:GridLap?
    var tuned=[Int]()
    var tuning:Int {car.map{tuned.contains($0.id) ? 1:0} ?? 0}
    var driving:Bool {car != nil}
    var mph:Int {Int(abs(speed)*2.236936+0.5)}
    var direction:V2 {dir(yaw)}
    var integrity:Float {helm?.hull ?? car?.hp ?? 100}
    init(_ c:Catalog){pos=c.start;parked=c.initialFleet}
}
struct Archive:Codable {
    var run:Run
    var checkpoint:Run?
    var saved:Date
}
final class SaveBank {
    let dir:URL
    let preview:URL?
    var manual:URL {dir.appendingPathComponent("coast-run.json")}
    var autosave:URL {dir.appendingPathComponent("last-stop.json")}
    init(_ override:URL?=nil,previous:URL?=nil){
        // The first preview may still be open. Read it for migration but never
        // let older executables consume a new district or unfamiliar mission.
        let base=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("Bottom to Top",isDirectory:true)
        dir=override ?? base.appendingPathComponent("Journeys",isDirectory:true)
        preview=override==nil ? base:previous
    }
    func save(_ state:Run,_ checkpoint:Run?,auto:Bool=false) throws {
        let fm=FileManager.default
        try fm.createDirectory(at:dir,withIntermediateDirectories:true)
        let file=auto ? autosave:manual
        let bytes=try JSONEncoder().encode(Archive(run:state,checkpoint:checkpoint,saved:Date()))
        let backup=file.appendingPathExtension("bak")
        if let old=try? Data(contentsOf:file), (try? decode(old)) != nil {try old.write(to:backup,options:.atomic)}
        try bytes.write(to:file,options:.atomic)
    }
    private func decode(_ data:Data)throws->Archive {
        let a=try JSONDecoder().decode(Archive.self,from:data)
        if a.run.job?.id==SaleRoom.job {
            guard let start=a.checkpoint,start.job==nil,!start.motoring,start.law.level==0,
                  distance_squared(start.pos,FishQuay.phoneStand)<sq(3.31) else {
                throw GameError.message("Missing Penryn call")
            }
        }
        if a.run.job?.id==ComfortZone.job {
            guard let start=a.checkpoint,start.job==nil,!start.motoring,ComfortZone.atDesk(start.pos),
                  a.run.demo?.prior==(start.demoBook ?? DemoDiary()) else {
                throw GameError.message("Missing Comfort Zone checkpoint")
            }
        }
        if a.run.job?.id==Platers.job {
            guard let start=a.checkpoint,start.job==nil,!start.motoring,start.law.level==0,
                  distance_squared(start.pos,Platers.meet)<sq(3.26),a.run.boxOffice?.prior==(start.hallBook ?? HallDiary()) else {
                throw GameError.message("Missing meeting with Senga")
            }
        }
        if a.run.job?.id==PennyBank.job {
            guard let start=a.checkpoint,start.job==nil,!start.motoring,start.law.level==0,
                  distance_squared(start.pos,PennyBank.meet)<sq(3.36) else {
                throw GameError.message("Missing meeting at the Penny Bank")
            }
        }
        if a.run.job?.id==Vane.job {
            guard let original=a.checkpoint,original.job==nil,!original.motoring,original.doubleCar==nil else {
                throw GameError.message("Missing meeting with Bev")
            }
        }
        if a.run.job?.id==BusShift.job {
            guard let start=a.checkpoint,start.job==nil,!start.motoring,!start.projecting,
                  distance_squared(start.pos,SteelValley.clockAnchor)<sq(2.53) else {
                throw GameError.message("Missing River Street clock-in")
            }
        }
        if a.run.job?.id==Redway.job {
            guard let initial=a.checkpoint,initial.job==nil,!initial.motoring,initial.show==nil,
                  distance(initial.pos,Redway.shop)<3.36 else {
                throw GameError.message("Missing start at Freehub")
            }
        }
        if a.run.sounds != nil {
            guard let start=a.checkpoint,start.job==nil,start.inSound,!start.motoring,start.leftAtTresco != true else {
                throw GameError.message("Missing start of the survey")
            }
        }
        if a.run.trial != nil {
            guard let initial=a.checkpoint,initial.job==nil,initial.trial==nil,
                  initial.car?.id==a.run.car?.id,initial.car?.model==a.run.car?.model else {
                throw GameError.message("Missing start of timed lap")
            }
        }
        for r in [a.run,a.checkpoint].compactMap({$0}) {
            if let j=r.job,j.flowers != nil || j.id==FlowerBox.job {
                let box=j.flowers
                guard j.id==FlowerBox.job, (0...1).contains(j.stage), (j.stage==1)==(box != nil),
                      box==nil || (box?.travelling==r.driving && (0...2).contains(box?.straps ?? -1)) else {
                    throw GameError.message("Incompatible flower order")
                }
            }
            guard (3...Run.currentRevision).contains(r.revision),abs(r.pos.x)<50000,abs(r.pos.y)<50000,r.law.level>=0,r.law.level<=3,
                  r.gearbox?.valid != false,
                  r.law.getaway?.pursuitPace.map({$0>=0 && $0<=Getaway.paceWindow && r.law.level==2}) ?? true,
                  r.law.getaway?.kite.map({$0.valid && r.law.level==3 && r.job==nil}) ?? true,
                  r.job.map({contracts.indices.contains($0.id)}) ?? true, r.availableStations.contains(r.station),r.policeLog?.valid != false,r.validPressing,r.validDarts,
                  r.pin.map({abs($0.x)<50000 && abs($0.y)<50000}) ?? true,
                  r.railAge.map({(0...BranchTrain.finish).contains($0)}) ?? true,
                  r.loftBook?.valid != false,r.validStory,r.saleValid,r.validCairn,r.validCairnSaleClaims,r.validDeck,r.validCabJump,r.demonstratorValid,r.visitor?.valid != false,r.papers?.valid != false,r.biscuits?.valid != false,r.wardrobe?.valid != false,r.validLampFalls,r.goodTow,r.validBox,r.validChange,r.validRide,r.validBlackbird,r.validGridArchive,r.vesselOK,r.validSounding,r.validBike,r.validCinema,r.validShift,r.validMorning,
                  r.parked.count<4000,r.parked.allSatisfy({abs($0.p.x)<50000 && abs($0.p.y)<50000}) else {
                throw GameError.message("Incompatible road book")
            }
        }
        return a
    }
    func load(auto:Bool=false)throws->Archive {
        let file=auto ? autosave:manual
        var candidates=[file,file.appendingPathExtension("bak")]
        if let preview {
            let old=preview.appendingPathComponent(file.lastPathComponent)
            candidates += [old,old.appendingPathExtension("bak")]
        }
        for url in candidates {
            if let data=try? Data(contentsOf:url),let archive=try? decode(data) {return archive}
        }
        throw GameError.message("No readable road book")
    }
    func latest()->Archive? {
        let a=try? load(), b=try? load(auto:true)
        if let a,let b {return a.saved>b.saved ? a:b}
        return a ?? b
    }
}

extension Site {
    func powered(_ run:Run)->Bool {
        if run.done.contains(story) {return true}
        guard let j=run.job,j.id==story else {return false}
        switch id {
        case "gridWest":return j.bits&1 != 0
        case "gridEast":return j.bits&2 != 0
        case "fuse":return j.stage>=1
        case "dial":return j.stage>=2
        default:return false
        }
    }
}
