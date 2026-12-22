import Foundation
import simd

// Keep the walk tangent to the body when an interaction starts at a
// bumper. Short approaches go straight to the articulated step instead.
struct KerbWalk {
    let start,bend,end:V2
    let leg,total,seconds:Float
    init(_ vehicle:Vehicle,_ contact:V2,_ side:Float) {
        let d=DoorShape(vehicle)
        let entry=vehicle == .wren && side<0
        let wait=V2(side*(d.x+0.556),entry ? 2.597:d.back-0.175)
        let turn=side*contact.x<vehicle.width*0.5+0.282 && abs(contact.y)>vehicle.length*0.5
        let corner=turn ? V2(wait.x,contact.y):contact
        let first=distance(contact,corner),dist=first+distance(corner,wait)
        start=contact;bend=corner
        leg=first
        if dist>0.942 || turn {
            end=wait;total=dist;seconds=min(1.47,dist/3.78)
        } else {
            end=contact;total=0;seconds=0
        }
    }
    func point(_ metres:Float)->V2 {
        if metres<leg {return lerp(start,bend,sat(metres/max(0.001,leg)))}
        return lerp(bend,end,sat((metres-leg)/max(0.001,total-leg)))
    }
}

// Visual state only. The authoritative run and saves see one seat change.
// Holding the accelerator or leaving at a run shortens the transition.
struct VehicleTransfer {
    let car:Parked
    let person:V2
    let yaw,side:Float
    let entering:Bool
    let walk:KerbWalk
    var age:Float=0
    var sliding:Bool {car.model == .wren && side<0}
    var swingTime:Float {
        switch car.model {
        case .wren:return sliding ? 2.25:1.19
        case .truck:return 1.29
        case .van:return 1.07
        default:return 0.935
        }
    }
    var duration:Float {swingTime+walk.seconds}
    var time:Float {sat(age/duration)}
    var seated:Float {sat(((entering ? age:duration-age)-walk.seconds)/swingTime)}
    var walking:Bool {walk.seconds>0 && (entering ? age:duration-age)<walk.seconds}
    var metres:Float {walk.total*sat((entering ? age:duration-age)/max(0.001,walk.seconds))}
    var angle:Float {
        let t=seated
        if sliding {return (ease(0.036,0.26,t)-ease(0.687,0.929,t))*1.128}
        return (ease(0.086,0.326,t)-ease(0.68,0.98,t))*1.128
    }
    var opening:Float {entering ? walk.seconds+swingTime*(sliding ? 0.036:0.086):swingTime*(sliding ? 0.071:0.02)}
    var shutting:Float {entering ? duration-swingTime*(sliding ? 0.086:0.043):swingTime*(sliding ? 0.946:0.895)}
    init(_ vehicle:Parked,_ feet:V2,_ facing:Float,_ boarding:Bool) {
        car=vehicle;person=feet;yaw=facing;entering=boarding
        let f=dir(vehicle.yaw),r=right(f)
        let contact=V2(dot(feet-vehicle.p,r),dot(feet-vehicle.p,f))
        side=contact.x < -0.06 ? -1:1
        walk=KerbWalk(vehicle.model,contact,side)
    }
}

/// One game-thread request to start, seek, or mix the separate live set.
struct SlipwaySet {
    let ticket:UInt64
    let startBeat:Double
    var channels:Int
    var paused:Bool
}

struct Control {
    var gas:Float=0
    var steer:Float=0
    var brake=false
    var run=false
    var camera:Float=0
    var jump=false
    var horn=false
    var boost=false
    var forks:Float=0
    var movement:V2? // world-space analogue input used by the replay driver
}
struct Fleck {
    var p:V3
    var v:V3
    var life:Float
    var color:V3
    var size:Float
    var luminous=false
}
enum GameMode:Equatable {
    case street, call, relay, desk, field, crane, sailing, brief(Int), failed(String), shop, arrived, busted, wrecked, summary(Int,Int)
}
enum Sound:Int {
    case accept,wrong,success,door,crash,scan,beep,pickup,shift,brake,blip,couple,uncouple,latch,vanDoor,dart,boardHit,cycleBell,airDoor,guardBell,fare,lampDrop
}
final class Game {
    let world:Network
    let catalog:Catalog
    lazy var pipRoad=PipBus.Route(world)
    lazy var pipTowRoad=PipTow.Route(world)
    lazy var pipWalk:PipMarch.Route?=pipRoad.map { road in
        let stop=PipBus().pose(on:road)
        return PipMarch.Route(catalog,busShell:Basis(v3(stop.p,catalog.contactY(stop.p)+0.008),stop.yaw,0.014,0))
    }
    lazy var boarding = catalog.harbourStop.map { HedleyBoarding.Plan($0,catalog) }
    var saves:SaveBank
    var state:Run
    var displayed:Run?
    var visible:Run {displayed ?? state}
    var checkpoint:Run?
    var mode:GameMode = .street
    var workshop=Workshop()
    var crane:YardCrane?
    var relay:Relay?
    var recorder:FieldRecorder?
    var desk:RadioDesk?
    var passage:Passage?
    var traffic=[Traffic]()
    var displacedDrivers=[DisplacedDriver]()
    var liftFarewell:(index:Int,p:V2,yaw:Float)?
    var people=[Walker]()
    var corners=CornerLife()
    var sheetScene=CairnSheets.Scene()
    var sheetMotion=CairnSheets.Motion()
    var pitchSounds=PitchSounds()
    var reader:PaperReader?
    var paperNoise=PaperNoise()
    var biscuitVisit:BiscuitVisit?
    var fitting:Fitting?
    var quayProof:QuayProof?
    var cairnSaleTraffic=CairnSaleTraffic()
    var dust=[Fleck]()
    var random=RNG(93587)
    var walkers=RNG(73061)
    var effects=RNG(458701)
    var notice=""
    var noticeClock:Float=0
    var lawNotice=""
    var outbound:Kite?
    var band=PoliceBand()
    var showBand=true
    var flash:Float=0
    var damageClock:Float=0
    var saveClock:Float=0
    var crowdClock:Float=0
    var lastArea=""
    var regionClock:Float=0
    var closest:Site?
    var nearbyCar:Int?
    var transfer:VehicleTransfer?
    var mounting:Mounting?
    var nav=NavPath()
    var goal:Site?
    var lean:Float=0
    var pitch:Float=0
    var brakeLights=false
    var throttle:Float=0
    var drift:Float=0
    var jam:Float=0
    var camShake:Float=0
    var streetContactDue:Float=0
    var hornClock:Float=0
    var heldBell=false
    var herds=DeerGround.all.map(Herd.init)
    var change=BankRoom()
    var loft=Doocot()
    var slipwaySet:SlipwaySet?
    var beatSync=BeatSync()
    var hallBits=0,hallSerial=0
    var tramBits=0,tramSerial=0
    func tramSound(_ events:Int) {tramSerial &+= 1;tramBits=events}
    private var slipwayTicket:UInt64=0
    let gulls:Seabirds
    var lens:SurveyLens?
    var flightView=false
    var tireSpin:Float=0
    var routeEnabled=true
    var automatic=true
    var weather=Weather.fronts
    var overrideHour:Float?
    var photoMode=false
    var sound:((Sound)->Void)?
    var event:((String)->Void)?
    var saveRequested:((Run,Run?)->Void)?
    var jobChoice=0
    var airChoice=0
    var routeSheet=false
    var littleLight:SmallLight?
    var coastPip:Float=0
    var pipGap:Float=0
    var pipHeld=false
    var showIntro:Float=14
    var lastBlock:Float=0
    var stuckAt:Float=0
    var raceCount=0
    var startEast=false
    var marketRoute=false
    var viaWicker=false
    var gridResult:GridResult?
    init(_ c:Catalog,_ s:SaveBank) {
        catalog=c;world=c.world;saves=s;gulls=Seabirds(c)
        state=Run(c)
        refresh()
    }
    func say(_ s:String,_ seconds:Float=3) {notice=s;noticeClock=seconds}
    func emit(_ s:String) {event?(s)}
    func startSlipwaySet(at beat:Double=0,channels:Int=7) {
        slipwayTicket &+= 1
        slipwaySet=SlipwaySet(ticket:slipwayTicket,startBeat:beat.isFinite ? beat:0,channels:channels&7,paused:false)
    }
    func seekSlipwaySet(to beat:Double) {
        guard let current=slipwaySet,beat.isFinite else {return}
        startSlipwaySet(at:beat,channels:current.channels)
        slipwaySet?.paused=current.paused
    }
    func stopSlipwaySet() {slipwaySet=nil}
    func fresh(){
        sheetScene=CairnSheets.Scene();sheetMotion=CairnSheets.Motion()
        state=Run(catalog);checkpoint=nil;showIntro=14;random=RNG(93587)
        walkers=RNG(73061);effects=RNG(458701)
        resetScene()
    }
    // Camera-side transient effects must never survive a load or retry.
    private(set) var sceneNumber:UInt=0
    func resetScene(){
        reader=nil
        paperNoise=PaperNoise()
        biscuitVisit=nil;fitting=nil
        cairnSaleTraffic=CairnSaleTraffic()
        resetDemoWorld()
        outbound=nil;band=PoliceBand();resetBank();stopSlipwaySet();resetHall();tramSound(0);loft=Doocot()
        liftFarewell=nil;workshop=Workshop()
        displacedDrivers.removeAll(keepingCapacity:true)
        sceneNumber &+= 1
        hornClock=0;heldBell=false;streetContactDue=0;corners=CornerLife()
        airChoice=0;routeSheet=false;pipGap=0;pipHeld=false;coastPip=0;littleLight=nil
        transfer=nil;mounting=nil
        herds=DeerGround.all.map(Herd.init);lens=nil;flightView=false;gulls.reset()
        gridResult=nil;displayed=nil;passage=nil;crane=nil;relay=nil;desk=nil;recorder=nil;mode = .street;traffic=[];people=[];dust=[]
        goal=nil;nav=NavPath();crowdClock=0;damageClock=0;flash=0;lean=0;pitch=0;brakeLights=false;throttle=0;camShake=0
        closest=nil;nearbyCar=nil;noticeClock=0;lastArea="";jobChoice=state.job?.film.map{$0.routeB ? 1:0} ?? state.job?.plan ?? 0;tireSpin=0
        refresh()
    }
    func store(_ auto:Bool=false) {
        guard mode == .street || mode == .arrived || (auto && mode == .shop) || {if case .summary=mode{return true};return false}() else {return}
        if auto && !automatic {return}
        if auto,let f=saveRequested {f(state,checkpoint);saveClock=0;return}
        do {
            try saves.save(state,checkpoint,auto:auto)
            saveClock=0
            if !auto {say("Road book saved");sound?(.blip);emit("manual save")}
        } catch {say("Could not save • \(error.localizedDescription)",6)}
    }
    func restore(_ a:Archive){
        func upgraded(_ original:Run)->Run {
            var run=original
            if run.revision==3 {
                let known=Set(run.parked.map{$0.id})
                let extra=catalog.vehicles.filter{$0.p.x < -3500 && $0.id != original.car?.id && !known.contains($0.id)}
                run.parked+=extra
                run.revision=4
            }
            if run.revision==4 {
                // Only untouched parking positions moved with the west
                // approach. Respect a car the player took across the map.
                let originalBays=[V2(-129.96925,953.04474),V2(-103.37816,1010.30945),V2(-125.646126,1046.8217)]
                for (k,p) in originalBays.enumerated() {
                    let id=k+163
                    guard let i=run.parked.firstIndex(where:{$0.id==id}),distance_squared(run.parked[i].p,p)<0.0001,
                          let bay=catalog.vehicles.first(where:{$0.id==id}),bay.model==run.parked[i].model,
                          distance_squared(run.pos,bay.p)>25,
                          !run.parked.contains(where:{$0.id != id && $0.box.penetration(bay.box)>0}) else {continue}
                    run.parked[i].p=bay.p;run.parked[i].yaw=bay.yaw
                }
                run.revision=5
            }
            if run.revision==5 {
                GridCourse.clearArch(&run.parked,run.pos)
                run.revision=6
            }
            if run.revision==6 {
                // All pre-Scilly bays keep their original IDs and positions.
                let known=Set(run.parked.map{$0.id})
                run.parked+=catalog.vehicles.filter{Scilly.owns($0.p) && !known.contains($0.id) && run.car?.id != $0.id}
                run.revision=7
            }
            if run.revision==7 {run.revision=8}
            if run.revision==8 {
                catalog.restoreHighStreet(&run)
                run.revision=9
            }
            if run.revision<11 {
                catalog.restoreFerryRoad(&run)
                run.revision=11
            }
            if run.revision==11 {
                catalog.restoreWoods(&run)
                run.revision=12
            }
            if run.revision==12 {
                catalog.restoreArcade(&run)
                run.revision=13
            }
            if run.revision==13 {
                catalog.restoreYards(&run)
                run.revision=14
            }
            if run.revision==14 {
                catalog.restoreStreetFurniture(&run,type:7)
                run.revision=15
            }
            if run.revision==15 {
                catalog.restoreStreetFurniture(&run,type:8)
                run.revision=16
            }
            if run.revision==16 {
                catalog.addWren(&run)
                run.revision=17
            }
            if run.revision==17 {
                catalog.restoreStreetFurniture(&run,type:9)
                run.revision=18
            }
            if run.revision==18 {
                catalog.restoreStreetFurniture(&run,type:10)
                run.revision=19
            }
            if run.revision==19 {
                catalog.restoreStreetFurniture(&run,type:11)
                run.revision=20
            }
            if run.revision==20 {
                catalog.restoreStreetFurniture(&run,type:12)
                run.revision=21
            }
            if run.revision==21 {
                catalog.restoreStreetFurniture(&run,type:13)
                run.revision=22
            }
            if run.revision==22 {
                catalog.restoreStreetFurniture(&run,type:14)
                run.revision=23
            }
            if run.revision==23 {run.revision=24}
            if run.revision==24 {run.openMeridian(catalog);run.revision=25}
            if run.revision==25 {
                run.openPitch(catalog)
                LongStay.dryRoadBook(&run,catalog)
                run.revision=26
            }
            // The road graph can gain junctions between releases. A
            // vanished merge must never index the new graph on restore.
            if let b=run.sale,!b.chase.valid(in:world) {run.job?.sale?.chase=LotRivals()}
            catalog.fitPlover(&run)
            // Older road books decode with no pole damage. If a surveyed
            // fixture moves in a later map, do not carry its old fall over.
            if let poles=run.lampFalls {
                let known=poles.filter{catalog.breakawayPoles[$0.key] != nil}
                run.lampFalls=known.isEmpty ? nil:known
            }
            if run.papers==nil && !run.done.isEmpty {run.papers=run.paperBackfill}
            if let p=run.morning,
               pipRoad.map({p.bus.valid(on:$0)}) != true || pipTowRoad.map({p.boat.valid(on:$0)}) != true {
                // A replacement road atlas can shorten the exit lane. Keep
                // every contract, photograph and player vehicle in that case.
                run.morning=nil
                if run.february?.delivery == .developing || run.february?.delivery == .wiper {run.february?.delivery = .post}
            }
            return run
        }
        state=upgraded(a.run);checkpoint=a.checkpoint.map(upgraded);resetScene();showIntro=0
        say(state.projecting ? "Back at the projector":state.aboard ? "Back at the helm":state.atOche ? "Back at the board":"Back on the road");emit("resumed")
        if a.run.revision<23 && state.tow != nil {clearTowLane()}
    }
    func load(){
        do {restore(try saves.load())} catch {say("No readable manual save")}
    }
    func streetSite(_ m:Site)->Bool {
        if m.liftStop {return false}
        if let lot=state.sale {return m.story==SaleRoom.job && lot.goals.contains(m.id)}
        if m.story==SaleRoom.job {return m.id==SaleRoom.start && state.job==nil && state.ride==nil}
        if let job=state.demo {return job.goals.contains(m.id)}
        if m.story==ComfortZone.job {return m.id==ComfortZone.start && state.job==nil && state.ride==nil}
        if let b=state.boxOffice {return b.goals.contains(m.id)}
        if m.story==Platers.job && m.id != Platers.start {return false}
        if let b=state.penny {return b.goals.contains(m.id)}
        if m.story==PennyBank.job && m.id != PennyBank.start {return false}
        if state.tow != nil {return state.job?.goals.contains(m.id)==true}
        if m.story==Vane.job && m.id != Vane.start {return false}
        if state.ride != nil {return m.type == .garage}
        if m.callBox {return state.job==nil && state.blackbird?.order==nil}
        if state.shift != nil {return state.job?.goals.contains(m.id)==true}
        if m.story==BusShift.job && m.id != BusShift.start {return false}
        if deliveringFilm {return state.job?.goals.contains(m.id)==true}
        if m.id==Redway.finish && state.hasReel {return state.job==nil}
        if Doocot.isLoft(m.id) {return loftVisible && (m.id==Doocot.south || state.loftBook?.errand != nil)}
        if m.id==OldFerry.id {return state.job==nil && state.trial==nil}
        if m.id==Pressing.flip && state.job==nil {return true}
        switch m.type {
        case .job,.sprint:return state.job == nil
        case .finish:return true
        case .garage,.port,.studio:return true
        case .postcard:return !state.collected.contains(m.id)
        default:return state.job?.goals.contains(m.id) ?? false
        }
    }
    func refresh() {
        let p=state.pos
        var best:Float=100, carBest:Float=25
        closest=nil;nearbyCar=nil
        if state.aboard || state.sounds != nil || atRemoteStation {
            goal=seaGoal()
            if let m=goal {
                if !state.aboard && state.sounds != nil && ((m.id==Sounding.watch && workstationInReach) || (m.id==Sounding.back && distance_squared(m.p,p)<sq(3.17))) {closest=m}
                if state.aboard {nav.sail(world,state,m)}
                else {nav.points=[p,m.p];nav.distance=distance(p,m.p);nav.choice="@water";nav.target=m.p}
            } else if !nav.points.isEmpty {nav=NavPath()}
            return
        }
        if let lap=state.trial {
            goal=catalog.course(lap.east).gates[min(GridCourse.count,lap.marks.count)]
            return
        }
        for marker in catalog.markers where abs(p.y-marker.p.y)<32 && streetSite(marker) {
            if !tailApproach(marker) {continue}
            if marker.id==ComfortZone.start && !ComfortZone.atDesk(p) {continue}
            let moving = marker.story==ComfortZone.job || marker.id==Platers.seat || marker.id=="getaway" || marker.id==PennyBank.first || marker.id==PennyBank.second
            let site = moving ? objective(marker.id):marker
            if !bankNear(site,p) || !boxNear(site,p) {continue}
            if site.cargoOffice && dot(p-site.till,dir(site.yaw))<0.24 {continue}
            if site.id==Pressing.voss && !Trader.escapement.atCounter(p) {continue}
            if Doocot.isLoft(site.id) && !Doocot.approach(p,site.id==Doocot.north) {continue}
            if site.id==OldFerry.id && !OldFerry.inReach(p) {continue}
            if site.id==Pressing.flip && !Trader.recordfair.atCounter(p) {continue}
            if site.id==BusShift.start && !catalog.steel.atClock(p) {continue}
            if site.id=="yardKey" && !MeltShop.atPanel(p) {continue}
            if site.type == .studio && catalog.studio(p)?.atDesk(p) != true {continue}
            let d=distance_squared(p,site.p)
            if d<sq(site.radius) && d<best {best=d;closest=site}
        }
        if let (link,q)=world.span(p),q.y<29 {
            closest=catalog.site(link.site)
        }
        if !state.motoring && !ComfortZone.inside(p) && !Platers.inside(p) && !OldFerry.inside(p) && !PennyBank.inside(p) && catalog.studio(p)?.inside(p) != true {
            for i in state.parked.indices where abs(state.parked[i].p.y-p.y)<6 {
                let d=distance_squared(state.parked[i].p,p)
                if d<carBest && state.parked[i].box.distanceTo(p)<2.4 && state.canReach(state.parked[i].p,on:state.parked[i].storey) {carBest=d;nearbyCar=i}
            }
        }
        if let j=state.job {
            let goals=j.goals
            if let d=state.demo,let id=d.taking,state.car?.id != id,state.parked.contains(where:{$0.id==id}),d.stage != .settle {
                goal=objective(ComfortZone.lost)
            } else if goals.isEmpty {goal=nil}
            else {goal=objective(needsDouble ? Vane.car:goals[max(0,jobChoice)%goals.count])}
        } else if let lift=liftGoal {
            goal=lift
        } else if let pickup=blackbirdGoal() {
            goal=pickup
        } else if state.goal=="@pin",let at=state.pin,world.sameLand(p,at) {
            let text=world.area(at)
            goal=Site(id:"@pin",type:.board,title:"Pin  /  "+text,p:at,yaw:0,story:-1)
        } else if let id=state.goal,let pier=Fairway.port(id),state.vesselAt(pier) {
            goal=launchGoal(pier)
        } else if let id=state.goal,let idx=catalog.lookup[id] {
            goal=catalog.markers[idx]
        } else if let d=world.district(p) {
            let job=d.key("job")
            if let k=catalog.lookup[job],!state.done.contains(catalog.markers[k].story) {goal=catalog.markers[k]}
            else if state.inSound && !state.done.contains(Sounding.job) {goal=catalog.site(Sounding.start)}
            else {goal=catalog.site(d.localPier)}
        } else if !state.firstCar && !state.done.contains(0) && state.maxZ<300 {
            goal=catalog.site("reel")
        } else {
            let ahead=contracts.filter {c in
                // Nel's field session loops back to Kynance. It is listed
                // in the atlas but never redirects the northbound guide.
                guard c.id != 10,c.id != SaleRoom.job,c.id != ComfortZone.job,c.id != Platers.job,c.id != PennyBank.job,c.id != Vane.job,c.id != GridCourse.job,c.id != BusShift.job,!c.start.contains("/"),catalog.lookup[c.start] != nil else {return false}
                let m=catalog.site(c.start)
                return !state.done.contains(c.id) && m.p.y>p.y-60 && m.p.y>=state.maxZ-300
            }
            goal=catalog.site(ahead.first?.start ?? "end")
        }
    }
    func target(_ id:String?) {
        if let site=liftGoal {say(site.title);return}
        if let job=blackbirdGoal() {say("Blackbird   /   "+job.title);return}
        if state.projecting {lampChoice();return}
        if state.aboard {chooseChart(id);return}
        if state.sounds != nil {pickChannel(id);return}
        if state.shift != nil {if id==nil {changeDuty()};return}
        if let j=state.job {
            if let id,let n=j.goals.firstIndex(of:id) {jobChoice=n} else {jobChoice+=1}
            state.job?.plan=jobChoice%max(1,j.goals.count)
            if deliveringFilm && state.job?.stage==0 {state.job?.film?.routeB=jobChoice%2==1}
            refresh();say("Route • \(goal?.title ?? "North")")
        } else {
            if id != "@pin" {state.pin=nil}
            state.goal=id;refresh()
            say(id==nil ? (world.district(state.pos) == nil ? "Following the northbound jobs":"Following local jobs"):"Route • \(goal?.title ?? "Dunnet Head")")
        }
        nav.choice="";sound?(.beep)
    }
    func toggleVehicle(){
        if wakeJo(drive:true) {return}
        if state.morning?.holding==true {state.morning?.holding=false;return}
        if state.demo != nil && demoLock() {return}
        if atLoft {leaveLoft();return}
        guard mode == .street,!displacementBlocksEntry,state.tow?.step != .lower else {return}
        if state.sale != nil && saleWheel() {return}
        if state.boxOffice != nil && boxVehicle() {return}
        if state.penny != nil && bankWheel() {return}
        if state.tow?.page != nil {finishInspection();return}
        if let ride=state.ride {
            if ride.stopping {say("Wait for "+ride.lift.name);return}
            if atLiftEnd && state.law.level==0 {dropLift(true)}
            else if abs(state.speed)<1.5 {endLiftEarly()}
            else {say("Stop at the kerb before ending a lift")}
            return
        }
        flightView=false
        if state.projecting {leaveLamp();return}
        if state.aboard {moor();return}
        if state.atOche {leaveOche();return}
        if state.atDeck {leaveDeck();return}
        if state.atScope {state.job?.survey?.console=false;refresh();return}
        if state.cycling {parkPlover();return}
        if let job=state.job,job.shift != nil {
            if transfer != nil {return}
            if state.driving {
                guard job.stage==2 else {say(state.busLocked ? "Passengers at the door":"Finish the run at Steel End first");return}
            } else {
                refresh()
                guard job.stage==0,let i=nearbyCar,state.parked[i].id==job.carID else {
                    say(job.stage==0 ? "Use the Wren by the time office":"Take the staff to the guard on foot");return
                }
            }
        }
        if bikeInReach && state.shift==nil {mountPlover();return}
        if deliveringFilm {say("Take the Plover from Freehub");return}
        if state.sounds != nil && landing == nil {say("Use the pilot boat on the pontoon");return}
        if let j=landing {boardLaunch(j);return}
        if var car=state.car {
            if state.carrierSeatLocked {say("Roll off the ramps first");return}
            if abs(state.speed)>3 {say("Slow below 7 mph to get out");return}
            if state.trial != nil {fail("You left the timing car");return}
            car.p=state.pos;car.yaw=state.yaw
            let f=dir(state.yaw),r=right(f)
            var dest:V2?
            let exits=state.shift==nil ? [r,-r,-f,f]:[-r,r,-f,f]
            func clear(_ pos:V2)->Bool {
                (state.tow==nil || length_squared(haulingObstacle(pos,0.43))<0.00001) &&
                !ComfortZone.inside(pos) && !Platers.inside(pos) && length_squared(TramWorks.pushes(state.boxOffice,pos,0.44))<0.00001 &&
                !OldFerry.inside(pos) && !PennyBank.inside(pos) && catalog.studio(pos)?.inside(pos) != true &&
                catalog.clearForFoot(pos,0.39,absent:state.roadLampFalls) && length_squared(fallingLampPush(pos,0.4,1.71))<0.001 &&
                length(catalog.countryCollision(pos,0.4))<0.05 &&
                world.floorY(pos)>0 && !floorHazard(pos) && (state.cycleObstacle(pos)?.distanceTo(pos) ?? 2)>0.48 &&
                cairnSheetFootClear(pos,0.40) &&
                (state.storey != nil || !state.parked.contains(where:{$0.onStreet && $0.box.distanceTo(pos)<0.48})) &&
                deckExit(pos) != nil
            }
            if car.model == .wren {
                // Both doors of the bus are well ahead of the midpoint.
                // Step straight onto the kerb when the landing is clear.
                let entry=DoorShape(car.model)
                for q in exits.prefix(2) {
                    let along=dot(q,r)<0 ? WrenCab.threshold.z:entry.back-0.175
                    let foot=car.p+f*along
                    let pos=foot+q*(car.model.width*0.5+0.85)
                    if clear(pos) && clear(foot+q*(entry.x+0.435)) {dest=pos;break}
                }
            }
            if dest==nil {
                for q in exits {
                    let pos=car.p+q*(abs(dot(q,f))>0.5 ? car.model.length*0.5+0.88:car.model.width*0.5+0.85)
                    if clear(pos) {dest=pos;break}
                }
            }
            guard let dest,let exit=deckExit(dest) else {say("Both doors blocked");return}
            state.job?.flowers?.release()
            transfer=VehicleTransfer(car,dest,state.yaw,false)
            band.left(car.id,listeningIn)
            state.gearbox=nil;throttle=0
            state.parked.append(car);state.car=nil
            state.pos=dest;state.storey=exit.support.saved;state.velocity = .zero;state.speed=0;state.slide=0;state.steer=0;state.lift=0;state.airborne=0
            if state.sale != nil {saleParked(car)}
            if state.boxOffice != nil {boxParked(car)}
            emit("exited \(car.model.name)")
        } else {
            refresh()
            if let idx=nearbyCar {
                let parked=state.parked[idx]
                if state.boxOffice != nil && boxCarLocked(parked) {return}
                if parked.id==catalog.theftID && state.job?.id != 4 && !state.done.contains(4) {
                    say("Locked • take Hot metal in Sheffield");sound?(.wrong);return
                }
                if parked.id==catalog.theftID && state.job?.id==4 && state.job?.stage==0 {say("Pick up the keys first");return}
                let entry=VehicleTransfer(parked,state.pos,state.yaw,true)
                enter(state.parked.remove(at:idx))
                transfer=entry
            } else if let i=traffic.firstIndex(where:{distance_squared($0.p,state.pos)<17 && $0.speed<6 &&
                ($0.cairnSaleID==nil || sheetScene.mode == .comfort)}) {
                let driver=traffic[i]
                let stolen=Parked(id:driver.cairnSaleID ?? 10000+Int(state.clock*60),
                                  p:driver.p,yaw:driver.yaw,model:driver.model,color:driver.color)
                guard let displaced=displacedDriver(for:driver,car:stolen) else {
                    say("Driver’s door blocked");sound?(.wrong);return
                }
                traffic.remove(at:i)
                if let id=driver.cairnSaleID {claimCairnSale(id)}
                let entry=VehicleTransfer(stolen,state.pos,state.yaw,true)
                enter(stolen)
                transfer=entry
                displacedDrivers.append(displaced)
                state.makeNews(driver.cairnSaleID != nil ? "valet":driver.model == .wren ? "bus":"hotwired")
                wanted(2,"Vehicle theft")
            } else {say("Move beside a parked car");sound?(.wrong)}
        }
        refresh()
    }
    func enter(_ car:Parked) {
        if state.morning != nil {enterTitleCar(car)}
        state.gearbox=nil;throttle=0
        transfer=nil;mounting=nil
        state.car=car;state.pos=car.p;state.storey=car.storey;state.yaw=car.yaw;state.speed=0;state.slide=0;state.steer=0;state.velocity = .zero
        state.airborne=0;state.lift=0;state.firstCar=true
        if !state.vehicleIDs.contains(car.model.rawValue) {state.vehicleIDs.append(car.model.rawValue)}
        say(car.model.name+"   /   "+car.model.detail,3.6)
        if state.demo != nil {demoWheel(car)}
        if state.penny != nil {bankDepart(car)}
        if state.sale != nil {saleBoarded(car)}
        if state.boxOffice != nil {boxBoarded(car)}
        if let j=state.job,let route=j.shift,j.stage==0,car.id==j.carID {
            state.job?.stage=1;nav=NavPath()
            say(route.code+" to Steel End  /  First stop, Melt Shop",3.2)
            emit("signed on "+route.code+" via "+route.via)
        }
        if state.job?.id==4 && car.id==catalog.theftID && state.job?.stage==1 {
            state.job?.stage=2;wanted(2,"Stolen Kestrel");jobChoice=0
        }
        if state.job?.flowers != nil {
            state.job?.flowers?.mount()
            say("Stop • catch the green band twice to secure the flowers",3.3)
        }
        if car.id==Vane.clone && state.tow?.step == .collect {
            state.job?.tail?.step = .deliver
            state.job?.plan=0
            jobChoice=0;nav=NavPath()
            let noisy=state.tow?.misses != 0
            wanted(noisy ? 2:1,noisy ? "Loud winch • two units":"Duplicate vehicle")
            logCut("Two of a kind",[AirLine("bev","I’d go left onto Saxon, north up V4, then east at H5. I never go straight to a thing.")],interrupt:true)
        }
        blackbirdEntered(car)
        emit("entered \(car.model.name) #\(car.id)")
    }
    func action(){
        if mode == .street,state.february != nil,wickAction() {return}
        if mode == .street,state.morning != nil,morningAction() {return}
        if reader != nil {paperKey("return");return}
        littleLight=nil;coastPip=0
        switch mode {
        case .call:takeCall();return
        case .sailing:disembark();return
        case .relay:relayInput("e");return
        case .desk:deskInput("space");return
        case .field:fieldInput("return");return
        case .crane:craneInput("space");return
        case .brief(let n):startJob(n,extra:n==Pressing.contract && marketRoute);return
        case .failed,.busted,.wrecked:retry();return
        case .summary,.arrived:mode = .street;store(true);return
        case .shop:buyWork();return
        case .street:break
        }
        refresh()
        if state.sale != nil {saleAction();return}
        if enterStall() {return}
        if useBiscuit() {return}
        if state.demo != nil {demoAction();return}
        if atLongStay {waitAtStern();return}
        if chipOrder {buyChips();return}
        if let place=paperPlace {takePaper(place);return}
        if state.ride != nil {
            if state.ride?.stopping==true {return}
            if atLiftEnd && state.law.level==0 {dropLift(true);return}
            if closest?.type != .garage {say("Drop your passenger off first");return}
        }
        if atLoft {dooButton();return}
        if useBank() {return}
        if state.boxOffice != nil && useBox() {return}
        if state.tow != nil && tailAction() {return}
        if state.shift != nil {dutyAction();return}
        if state.projecting {lampAction();return}
        if state.atOche {dartButton();return}
        if state.atDeck {dropNeedle();return}
        if state.cycling {say("Step off the bike first");return}
        if state.sounds != nil {soundAction();return}
        if state.aboard {moor();return}
        if state.trial != nil {return}
        if flightView {flightView=false;return}
        if closest==nil && departureInView {flightView=true;sound?(.blip);return}
        if securingFlowers {fastenStrap();return}
        if blackbirdAction() {return}
        if closest==nil && !state.driving,let i=nearbyHerd {openLens(i);return}
        guard let site=closest else {say("Get closer to a contact");return}
        if abs(state.speed)>2.8 {say("Stop first");return}
        if site.type != .port && site.type != .garage && site.type != .sprint && site.type != .record && site.id != "buyer" && state.driving {
            say("Get out on foot  /  F");return
        }
        if site.callBox {
            guard state.law.level==0 else {say("Lose the patrol before calling Wick");return}
            airChoice=state.story?.consent==false ? 1:0
            mode = .call;sound?(.beep);return
        }
        if site.story==Redway.job && site.id != Redway.start {useCinema(site);return}
        if Doocot.isLoft(site.id) {dooButton();return}
        if site.id==OldFerry.id {useOche();return}
        if site.id==Pressing.flip {useDeck();return}
        switch site.type {
        case .job,.sprint:
            if site.type == .sprint && !state.driving {say("Bring a car to the line");return}
            if state.law.level>0 {say("Lose the patrol first");return}
            if site.story==Pressing.contract {marketRoute=false}
            if site.story==BusShift.job {viaWicker=false}
            if site.story==GridCourse.job {startEast=state.westTime != nil && state.eastTime==nil}
            airChoice=0;routeSheet=false
            mode = .brief(site.story);sound?(.beep)
        case .studio:openDesk(site)
        case .sound:openRecorder(site)
        case .garage:
            if !state.driving {
                if !recallCairn() {say("Pull a car into the workshop")}
                return
            }
            if state.law.level>0 {say("Workshop shut while the law is watching");return}
            openWorkshop(site)
        case .postcard:
            state.collected.append(site.id); state.cash+=150;sound?(.pickup)
            say("Postcard  \(state.collected.count) / \(catalog.markers.filter{$0.type == .postcard}.count)   +£150  •  "+site.title,4)
            if state.goal==site.id {state.goal=nil}
            store(true)
        case .finish:
            if state.law.level>0 {say("Lose the patrol before checking in");return}
            state.reached=true; state.goal=nil; mode = .arrived;signedBook()
            if state.papers?.stamps==31 {state.makeNews("run")}
            emit("signed the Dunnet Head coast book");sound?(.success)
            store(true)
        case .port:board(site)
        case .cache:say("Use F to drive the Kestrel")
        default:interactJob(site)
        }
        refresh()
    }
    func startJob(_ id:Int,extra:Bool=false){
        guard state.job==nil,state.blackbird?.order==nil,state.ride==nil,!state.cycling,!state.projecting,contracts.indices.contains(id) else {return}
        let c=contracts[id]
        if id==SaleRoom.job && !canAnswerLot() {return}
        if id==ComfortZone.job && !demoReady() {return}
        if id==Platers.job && !hallReady() {return}
        if id==PennyBank.job && (state.motoring || state.law.level>0 || !bankNear(catalog.site(PennyBank.start),state.pos)) {
            mode = .street;say("Meet Win on foot outside the Penny Bank");return
        }
        if id==PennyBank.job && bankParking()==nil {
            mode = .street;say("Clear the loading yard before meeting Win",5);return
        }
        if id==Vane.job && state.motoring {mode = .street;say("Meet Bev on foot");return}
        if id==GridCourse.job {
            guard state.driving,abs(state.speed)<2.81,distance(state.pos,catalog.grid[0].start.p)<6.05 else {
                mode = .street;say("Stop a car on the V6 line");return
            }
        }
        checkpoint=state
        if id==BusShift.job {beginDuty(c);return}
        if id==Redway.job && !borrowPlover() {
            checkpoint=nil;mode = .street;say("Leave space for the Plover outside Freehub");return
        }
        if id==4 && !placeKestrel() {
            checkpoint=nil;mode = .street;say("Clear a space in the River Street yard")
            return
        }
        state.job=ActiveJob(id:id,time:c.seconds,carID:state.car?.id ?? -1)
        state.goal=nil;jobChoice=0;mode = .street;showIntro=0
        say(c.name+"  /  "+c.sender,3)
        if id==Vane.job {
            startTail()
            guard clearTowLane() else {
                if let prior=checkpoint {state=prior}
                checkpoint=nil;refresh()
                say("Vane’s route is full. Move parked vehicles out of the lane.",5)
                return
            }
        }
        if id==PennyBank.job {
            change=BankRoom()
            let diary=state.pennyBook ?? PennyDiary()
            state.job?.change=ChangeRun(prior:diary)
        }
        if id==ComfortZone.job {startDemo()}
        if id==SaleRoom.job {marketCall()}
        if id==Platers.job {stageBox()}
        if id==Sounding.job {state.job?.survey=Sounding()}
        if id==Redway.job {
            state.job?.film=FilmRun()
            nav=NavPath();heldBell=false
            say("Plover ready   /   Ride the red path north",4)
        }
        if id==Pressing.contract {
            if extra {
                let cut=Pressing(Int(state.clock.truncatingRemainder(dividingBy:100)*3))
                state.job?.pressing=cut;state.job?.time=Pressing.duration
                say("Coinage Market   /   Ask the clockmaker for the sleeve",4)
            } else {wanted(1,"Ledger alarm")}
        }
        if id==2 {raceCount=1}
        if id==GridCourse.job {stageGrid()}
        startScene(id)
        if id==ComfortZone.job {demoLine("terms",false)}
        if id==SaleRoom.job {rememberLot()}
        if id==Platers.job {afterBoxOffer()}
        if id==PennyBank.job {bankSpeech("door/two")}
        emit("started "+c.name);sound?(.accept)
        refresh()
        store(true)
    }
    func interactJob(_ site:Site){
        guard var j=state.job,j.goals.contains(site.id) else {return}
        jobChoice=0
        switch site.id {
        case "westTape","eastTape": if site.id=="eastTape" {j.bonus+=240}
        case Pressing.voss:
            guard j.id==Pressing.contract,j.stage==0,j.pressing != nil,
                  Trader.escapement.atCounter(state.pos),!state.motoring else {return}
            j.stage=1;state.job=j
            say("Got the sleeve   /   Play its three cues at Flip Side",4)
            sound?(.pickup);emit("Voss handed over the marked sleeve")
            refresh();store(true);return
        case "safe":
            if state.law.level>0 {say("Lock-up watched • lose your tail");return}
        case "gridWest","gridEast":
            openRelay(site.id);return
        case "yardKey":openCrane();return
        case "fuse","dial":
            j.stage+=1;state.job=j;say("Signal locked • next station ready")
            emit("activated "+site.id);sound?(.pickup);return
        case "buyer":
            guard state.car?.id==catalog.theftID else {say("Bring the Kestrel from River Street");return}
            if state.law.level>0 {say("Lose the patrol before cashing out");return}
            if state.integrity<35 {fail("Kestrel too badly damaged");return}
            j.bonus+=Int(state.integrity*5)
        case "passDrop":j.bonus+=Int(j.quality*2)
        case "ridgeLine":j.bonus=Int(300*sat(1-j.over/6))+(j.bits==1 ? 250:0)
        case "scilly/A","scilly/B":
            j.flowers=FlowerBox(east:site.id=="scilly/B")
            j.stage=1
            if site.id=="scilly/B" {j.bonus+=485}
            state.job=j
            sound?(.pickup);emit("packed "+site.id)
            say("Carry the crate to a car • secure both straps before moving",5)
            store(true);return
        case "scilly/end":
            guard j.stage==1,let flowers=j.flowers,flowers.travelling==false else {return}
            j.bonus+=Int(j.quality*6)
        case "orkney/end":j.bonus+=Int(j.quality*3)
        case "gridFinish","air","antrim/end":break
        default:return
        }
        complete(j)
    }
    func complete(_ j:ActiveJob){
        if j.id==FlowerBox.job {
            state.dispatched=state.clock
            emit("Flower freight dispatched at St Mary’s")
        }
        if j.id==Pressing.contract && j.stage==2 && j.pressing?.hits==3 {
            state.flipUnlocked=true;state.station=5
        }
        closeScene(j)
        state.makeFrontPage(j.id)
        if j.id==Vane.job {state.parked.removeAll{$0.id==Vane.clone}}
        let pay=j.contract.payment+j.bonus
        if !state.done.contains(j.id){state.done.append(j.id)}
        state.deliveries+=1;state.job=nil;state.goal=nil;checkpoint=nil;state.cash+=pay
        jobChoice=0
        mode = .summary(j.id,pay);sound?(.success);emit("delivered \(j.contract.name) +£\(pay)")
        refresh();store(true)
    }
    func fail(_ reason:String) {
        guard state.job != nil,mode == .street else {return}
        mode = .failed(reason);sound?(.wrong);emit("failed: "+reason)
    }
    func retry(){
        if state.sale != nil && repeatLot() {return}
        if mode != .street && state.boxOffice != nil && retryCab() {return}
        if let start=checkpoint,let id=state.job?.id {
            if let lap=state.trial {startEast=lap.east}
            if let run=state.shift {viaWicker=run.east}
            let market=id==Pressing.contract && state.job?.pressing != nil
            let reply=state.job?.reply ?? 0
            state=start;checkpoint=nil;resetScene();airChoice=reply;startJob(id,extra:market)
            if id != PennyBank.job || state.job != nil {say("Fresh attempt • "+contracts[id].name)}
        } else {
            let busted=(mode == .busted)
            if busted || mode == .wrecked {blackbirdInterrupted();interruptLift()}
            state.law=Law();state.job=nil;checkpoint=nil
            if busted {state.makeNews("cuffs")}
            state.cash=max(0,state.cash-(busted ? 180:100))
            if state.car != nil {state.car?.hp=85;state.car?.wear=nil}
            resetScene();recover(penalty:false);say(busted ? "Released • £180 fine":"Roadside rescue • £100")
        }
    }
    func abandon(){
        if let a=checkpoint,state.job != nil {
            state=a;checkpoint=nil;resetScene();say("Job cancelled • back at the start")
            store(true)
        } else {mode = .street}
    }
    func recover(penalty:Bool=true){
        state.story?.slipway?.interrupt()
        if state.demo != nil {fail("You left the car behind");return}
        if state.sale != nil { _=repeatLot();return}
        if state.boxOffice != nil {fail("The taxi needs a driver");return}
        if state.penny != nil {fail("Left the keys behind");return}
        if state.tow?.page != nil {finishInspection();return}
        if state.tow?.step == .lower || state.tow?.step == .follow {fail("You lost the transporter");return}
        if let ride=state.ride,ride.stopping,ride.ending {
            say("Let "+ride.lift.name+" get clear first");return
        }
        interruptLift()
        flightView=false;mounting=nil
        if state.projecting {leaveLamp();return}
        if state.atOche {leaveOche();return}
        if state.atDeck {leaveDeck();return}
        if needsTow || state.sounds != nil {lifeboat(penalty);return}
        let h=world.nearest(state.pos,extended:true)
        guard h.id>=0 else {return}
        if penalty && state.shift != nil {fail("Sal sent a relief driver");return}
        if penalty && state.trial != nil {fail("Roadside rescue ends the timed lap");return}
        let road=world.roads[h.id], rev=dot(h.f,state.direction)<0 && !road.ring
        for s:Float in [0,-7,7,-15,15,-25,25] {
            let m=road.sample((rev ? road.meters-h.along:h.along)+s,reverse:rev,offset:-road.style.lane)
            if length(catalog.obstruction(m.p,1.1))<0.01 && (state.cycleObstacle(m.p)?.distanceTo(m.p) ?? 3)>1.4 && !state.parked.contains(where:{$0.box.distanceTo(m.p)<1.4}) {
                state.pos=m.p;state.yaw=yawOf(m.f);state.storey=nil
                state.car?.p=m.p;state.car?.yaw=yawOf(m.f);state.car?.storey=nil
                if state.cycling {state.bike?.storey=nil}
                break
            }
        }
        state.speed=0;state.velocity = .zero;state.slide=0;state.steer=0;state.lift=0
        if state.cycling {state.bike?.lean=0;state.bike?.effort=0}
        traffic.removeAll{distance_squared($0.p,state.pos)<100}
        if penalty && state.job != nil {state.job?.time-=8}
        // Calling a truck is always available to a stuck player. The call
        // reports the drop-off and current vehicle, even across a field.
        if penalty && state.law.level>0 {
            let at=state.pos,subject=PatrolSubject(state),yaw=state.yaw
            state.law.sighting(at,yaw,0)
            state.law.cold=0
            state.law.getaway?.identify(subject)
            state.law.getaway?.sweep=[]
            state.law.cops.removeAll{distance_squared($0.p,at)>sq(186)}
            if let block=state.law.getaway?.roadblock,distance_squared(block,at)>sq(186) {
                state.law.getaway?.roadblock=nil;state.law.getaway?.blockWarning=0
            }
            if let k=state.law.getaway?.kite,distance_squared(k.base,v3(at,catalog.contactY(at)))>sq(320) {
                var inbound=Kite.inbound(catalog,TracePoint(p:at,yaw:yaw))
                inbound.reserve=k.reserve
                state.law.getaway?.kite=inbound
            }
            state.law.spawn=0
            say("Recovery called • patrol has your location")
            emit("recovery reported to patrol")
        } else if penalty {say(state.job == nil ? "Back on the road":"Roadside rescue  /  −8 seconds")}
        refresh();emit("roadside recovery")
    }
}

extension Catalog {
    // Register the extra vehicle once in a pre-depot road book. Avoid
    // moving a saved pedestrian or a custom car left in the new space.
    func addWren(_ run:inout Run) {
        guard var bus=vehicles.first(where:{$0.model == .wren}),run.car?.id != bus.id,
              !run.parked.contains(where:{$0.id==bus.id}) else {return}
        let others=run.parked+(run.car.map{[$0]} ?? [])
        let bike=run.plover.box
        for side:Float in [-4.575,-7.816] {
            for shift:Float in [0,-5.25,5.25] {
                bus.p=steel.depot.point(side,shift)
                let box=bus.box
                guard run.motoring || box.distanceTo(run.pos)>0.93,
                      (bike?.penetration(box) ?? -1) < -0.42,
                      !others.contains(where:{abs($0.p.y-bus.p.y)<10 && $0.box.penetration(box) > -0.53}),
                      (walls[Tile(bus.p,32)] ?? []).allSatisfy({$0.shape.penetration(box) < -0.34}) else {continue}
                run.parked.append(bus)
                return
            }
        }
    }
}
