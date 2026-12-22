import Foundation
import simd

enum MeridianParkingChecks {
    static func roster(filled:Bool)->[Parked] {
        let bays=MultiStorey.sockets.filter {$0.kind == .parked}
        var stock=MultiStorey.stock
        for (i,name) in MultiStorey.showroomBays.enumerated() {
            guard let bay=bays.first(where:{$0.name==name}) else {continue}
            let model:Vehicle=i==0 ? .cairn:.classic
            stock.append(Parked(id:9890+i,p:bay.pose.p,yaw:bay.yaw,model:model,color:model.paint,
                                storey:bay.pose.support))
        }
        if filled {
            for (i,name) in ["L0 W1","L1 W3"].enumerated() {
                guard let bay=bays.first(where:{$0.name==name}) else {continue}
                stock.append(Parked(id:9892+i,p:bay.pose.p,yaw:bay.yaw,model:.hatch,
                                    color:Vehicle.hatch.paint,storey:bay.pose.support))
            }
        }
        return stock
    }

    static func run(_ c:Catalog)throws {
        let folder=URL(fileURLWithPath:"Build/MeridianRegression/Bays",isDirectory:true)
        let available=roster(filled:false)
        guard available.count==12 else {throw GameError.message("Meridian parking • expected ten stock + two dealer cars")}
        var failures=[String]()
        func runCase(_ exercise:() throws->Void) {
            do {try exercise()}
            catch {failures.append(String(describing:error));print("FAIL • \(error)")}
        }
        for (name,model) in [("L0 W1",Vehicle.classic),("L1 W3",.cairn)] {
            guard let bay=MultiStorey.sockets.first(where:{$0.name==name}) else {
                throw GameError.message("Meridian parking • missing open bay "+name)
            }
            runCase {try park(c,bay,model,available,folder.appendingPathComponent(name))}
        }
        runCase {try differentDecks(c,folder.appendingPathComponent("stacked cars"))}
        for floor in 0...2 {runCase {try walkToDoor(c,floor:floor,folder.appendingPathComponent("door-\(floor)"))}}
        runCase {try blockedDoor(c,folder.appendingPathComponent("congestion"))}
        runCase {try occupiedBay(c,available,folder.appendingPathComponent("occupied bay"))}
        runCase {try roadBook(c,folder.appendingPathComponent("archive-"+UUID().uuidString))}
        guard failures.isEmpty else {throw GameError.message("Meridian parking • \(failures.count) cases failed")}
        print("PASS • Meridian parking • doors, bays, congestion and road books")
    }

    private static func walkToDoor(_ c:Catalog,floor:Int,_ folder:URL)throws {
        let g=Game(c,SaveBank(folder))
        g.automatic=false
        g.weather = .fixed
        let p=MultiStorey.at(0,-7),support:MultiStorey.Support = .deck(floor)
        let carID=840+floor
        g.state.parked=(0...2).map { n in
            Parked(id:840+n,p:p,yaw:0,model:.hatch,color:Vehicle.hatch.paint,storey:.deck(n))
        }
        g.state.car=nil;g.state.storey=support;g.state.pos=p+V2(3.55,0);g.state.yaw = -pi/2
        let start=g.state.pos
        for _ in 0..<160 {
            let before=g.state.pos
            g.step(1/60,Control(movement:V2(-1,0)))
            guard g.state.storey==support,length(g.state.pos-before)<0.09 else {
                throw GameError.message("Meridian parking • pedestrian changed decks approaching door \(floor)")
            }
            if g.state.pos.x-p.x<1.70 {break}
        }
        guard length(start-g.state.pos)>1.55,
              g.state.pos.x-p.x<1.80,g.state.pos.x-p.x>1.25 else {
            throw GameError.message("Meridian parking • could not walk along deck \(floor) to the driver's side")
        }
        g.toggleVehicle()
        guard g.state.car?.id==carID,g.state.storey==support,g.state.parked.count==2 else {
            throw GameError.message("Meridian parking • pedestrian opened wrong deck's door from floor \(floor)")
        }
        g.toggleVehicle()
        guard g.state.car==nil,g.state.storey==support,g.state.parked.count==3 else {
            throw GameError.message("Meridian parking • pedestrian failed to leave via door from floor \(floor)")
        }
        print("PASS • Meridian pedestrian on deck \(floor) • approached, entered and exited matching door with two cars at the same x/z on other decks")
    }

    private static func park(_ c:Catalog,_ bay:MultiStorey.Socket,_ model:Vehicle,_ roster:[Parked],
                             _ folder:URL)throws {
        let bank=SaveBank(folder)
        let g=Game(c,bank)
        g.automatic=false;g.weather = .fixed
        let f=dir(bay.yaw),start=bay.pose.p-f*6.3
        g.state.pos=start;g.state.yaw=bay.yaw;g.state.storey=bay.pose.support
        g.state.car=Parked(id:985,p:start,yaw:bay.yaw,model:model,color:model.paint,storey:bay.pose.support)
        g.state.parked=roster
        let points=(0...24).map { i in
            MultiStorey.Waypoint(p:lerp(start,bay.pose.p,Float(i)/24),yaw:bay.yaw,speed:2.4)
        }
        var pilot=RampPilot(MultiStorey.Path(name:bay.name,points:points),startingOn:bay.pose.support)
        for _ in 0..<700 where !pilot.finished {
            let before=g.state.pos
            let next=pilot.tick(g,1/60)
            g.step(1/60,next)
            guard g.state.contacts==0,g.state.integrity==100,g.state.storey==bay.pose.support,
                  length(g.state.pos-before)<0.08 else {
                throw GameError.message("Meridian parking • collision or wrong deck at "+bay.name)
            }
        }
        let p=g.state.pos
        guard pilot.finished,distance(p,bay.pose.p)<0.5 else {
            throw GameError.message("Meridian parking • incomplete stop in \(bay.name) offset \(p-bay.pose.p), speed \(g.state.speed), progress \(pilot.progress)/\(pilot.distance)")
        }
        g.toggleVehicle()
        guard g.state.car==nil,g.state.storey==bay.pose.support,
              let car=g.state.parked.first(where:{$0.id==985}),car.storey==bay.pose.support,
              car.p==p,car.yaw==g.state.yaw else {
            throw GameError.message("Meridian parking • failed to leave "+bay.name+" with the car on its own deck")
        }
        let foot=MultiStorey.Pose(p:g.state.pos,support:bay.pose.support)
        let footTest=MultiStorey.step(foot,toward:foot.p,body:.person(),occupied:g.state.parked.map(\.occupant))
        guard footTest.reached else {
            throw GameError.message("Meridian parking • exit clipped a parked body or wall in "+bay.name)
        }
        try bank.save(g.state,nil)
        g.restore(try bank.load())
        g.toggleVehicle()
        guard g.state.car?.id==985,g.state.storey==bay.pose.support,g.state.pos==p else {
            throw GameError.message("Meridian parking • could not re-enter after loading "+bay.name)
        }
        print("PASS • Meridian "+bay.name+" • drove into a bay, left it, saved, loaded, and took the same car back")
    }

    private static func differentDecks(_ c:Catalog,_ folder:URL)throws {
        let g=Game(c,SaveBank(folder))
        let p=MultiStorey.at(0,-5),deck:MultiStorey.Support = .deck(1)
        let below=Parked(id:771,p:p,yaw:0,model:.hatch,color:0,storey:.deck(0))
        let above=Parked(id:772,p:p,yaw:0,model:.taxi,color:0,storey:deck)
        g.state.parked=[below,above]
        g.state.car=nil;g.state.storey=deck;g.state.pos=p+V2(1.75,0);g.state.yaw=0
        g.toggleVehicle()
        guard g.state.car?.id==above.id,g.state.storey==deck,g.state.parked.map(\.id)==[below.id] else {
            throw GameError.message("Meridian parking • picked up a vehicle through the deck")
        }
        g.toggleVehicle()
        guard g.state.car==nil,g.state.storey==deck,
              g.state.parked.contains(where:{$0.id==above.id && $0.storey==deck}) else {
            throw GameError.message("Meridian parking • upper car or driver fell to a lower support")
        }
        print("PASS • Meridian stacked cars • took the car on the driver's deck and left the lower one")
    }

    private static func blockedDoor(_ c:Catalog,_ folder:URL)throws {
        let g=Game(c,SaveBank(folder))
        let p=MultiStorey.at(0,-5),deck:MultiStorey.Support = .deck(1)
        let own=Parked(id:881,p:p,yaw:0,model:.hatch,color:0,storey:deck)
        let offsets=[V2(2.16,0),V2(-2.16,0),V2(0,4.18),V2(0,-4.18)]
        let walls=offsets.enumerated().map { (i,u) in
            Parked(id:882+i,p:p+u,yaw:0,model:.hatch,color:0,storey:deck)
        }
        g.state.pos=p;g.state.yaw=0;g.state.storey=deck;g.state.car=own
        g.state.parked=walls
        g.toggleVehicle()
        guard g.state.car?.id==own.id,g.state.pos==p,g.state.storey==deck,
              g.state.parked.map(\.id)==walls.map(\.id) else {
            throw GameError.message("Meridian parking • blocked exit moved the driver or duplicated the car")
        }
        g.state.parked=walls.map{car in var lower=car;lower.storey = .deck(0);return lower}
        g.toggleVehicle()
        guard g.state.car==nil,g.state.storey==deck,
              g.state.parked.contains(where:{$0.id==own.id && $0.storey==deck}) else {
            throw GameError.message("Meridian parking • cars on the lower deck blocked a clear door")
        }
        print("PASS • Meridian congestion • same-deck blockage holds; identical downstairs blockers are ignored")
    }

    private static func occupiedBay(_ c:Catalog,_ roster:[Parked],_ folder:URL)throws {
        guard let bay=MultiStorey.sockets.first(where:{$0.name=="L0 W1"}) else {
            throw GameError.message("Meridian parking • missing congestion test bay")
        }
        let bank=SaveBank(folder),g=Game(c,bank),model=Vehicle.hatch
        let f=dir(bay.yaw),start=bay.pose.p-f*7.6
        let blocker=Parked(id:916,p:bay.pose.p,yaw:bay.yaw,model:.coupe,color:Vehicle.coupe.paint,
                           storey:bay.pose.support)
        g.automatic=false;g.weather = .fixed
        g.state.pos=start;g.state.yaw=bay.yaw;g.state.storey=bay.pose.support
        g.state.car=Parked(id:915,p:start,yaw:bay.yaw,model:model,color:model.paint,storey:bay.pose.support)
        g.state.parked=roster+[blocker]
        func clear() -> Bool {
            let car=MultiStorey.Occupant(pose:g.state.atMeridian,
                                        body:.vehicle(width:model.width,length:model.length,
                                                      height:model.height,yaw:g.state.yaw))
            return g.state.storey==bay.pose.support && g.state.contacts==0 && g.state.integrity==100 &&
                !g.state.parked.contains { MultiStorey.overlaps(car,$0.occupant) }
        }
        let dt:Float=1/60
        var held=0
        for _ in 0..<420 {
            let old=g.state.pos
            let gas=sat((0.50+3.8*(1.55-g.state.speed))/model.power)
            g.step(dt,Control(gas:gas))
            guard clear(),length(g.state.pos-old)<0.08 else {
                throw GameError.message("Meridian parking • slow approach to occupied bay penetrated or was thrown")
            }
            if g.state.pos==old && abs(g.state.speed)<0.03 {held+=1}else{held=0}
            if held>=30 {break}
        }
        let nose=g.state.pos
        let bumperGap=dot(bay.pose.p-nose,f)-(blocker.model.length+model.length)*0.5
        guard held>=30,(-0.004...0.10).contains(bumperGap) else {
            throw GameError.message("Meridian parking • expected a firm stop at the occupied bay, held \(held) ticks, gap \(bumperGap)")
        }
        try bank.save(g.state,nil)
        g.restore(try bank.load())
        guard g.state.pos==nose,clear(),g.state.parked.contains(where:{$0.id==blocker.id && $0.p==blocker.p}) else {
            throw GameError.message("Meridian parking • reload lost the blockage or moved the player")
        }
        for _ in 0..<240 {
            let gas=sat((0.50+3.8*(1.18+g.state.speed))/(model.power*0.62))
            g.step(dt,Control(gas:-gas))
            guard clear() else {throw GameError.message("Meridian parking • reverse from blockage hit a body")}
            if dot(nose-g.state.pos,f)>1.65 {break}
        }
        for _ in 0..<20 {g.step(dt,Control(brake:true))}
        guard dot(nose-g.state.pos,f)>1.65,abs(g.state.speed)<0.01,clear() else {
            throw GameError.message("Meridian parking • blocked car could not reverse back into the aisle")
        }
        print("PASS • Meridian occupied bay • gentle bumper stop, reload, and reverse away under play controls")
    }

    private static func roadBook(_ c:Catalog,_ folder:URL)throws {
        let bank=SaveBank(folder.appendingPathComponent("migration")),g=Game(c,bank)
        var aged=g.state
        aged.revision=24
        let start=MultiStorey.at(-1,7)
        let p=MultiStorey.at(14.4,19.9)
        let hero=Parked(id:916,p:start,yaw:0,model:.classic,color:0x5f22aa)
        let guest=Parked(id:917,p:p,yaw:0,model:.van,color:0x6688aa)
        aged.pos=start;aged.yaw=hero.yaw;aged.car=hero;aged.parked=[guest]
        try bank.save(aged,nil)
        g.restore(try bank.load())
        let migrated=g.state
        guard migrated.revision>=25,migrated.validDeck,migrated.storey == .deck(0),
              migrated.pos==start,migrated.car?.p==start,migrated.car?.id==hero.id,
              migrated.car?.color==hero.color,migrated.car?.storey==migrated.storey,
              migrated.parked.count==MultiStorey.stock.count+ComfortZone.fleet.count+1,
              let kept=migrated.parked.first(where:{$0.id==guest.id}),
              kept.color==guest.color,kept.model==guest.model,distance(kept.p,p)<80 else {
            throw GameError.message("Meridian road book • revision 24 migration lost a car, paint or support")
        }
        try bank.save(migrated,nil)
        g.restore(try bank.load())
        guard g.state.pos==migrated.pos,g.state.storey==migrated.storey,
              g.state.parked.map(\.id)==migrated.parked.map(\.id),
              g.state.parked.map(\.storey)==migrated.parked.map(\.storey) else {
            throw GameError.message("Meridian road book • second load changed migrated occupancy")
        }

        func rejects(_ name:String,_ run:Run)throws {
            let invalid=SaveBank(folder.appendingPathComponent(name))
            try invalid.save(run,nil)
            if (try? invalid.load()) != nil {
                throw GameError.message("Meridian road book • loaded "+name)
            }
        }
        var missing=migrated
        missing.storey=nil;missing.car?.storey=nil
        try rejects("no support inside garage",missing)
        var mismatched=migrated
        mismatched.car?.storey = .deck(1)
        try rejects("car support disagrees with driver",mismatched)
        var unsupported=migrated
        unsupported.parked[0].p=MultiStorey.at(110,80)
        unsupported.parked[0].storey = .deck(2)
        try rejects("parked roof car off the roof",unsupported)
        print("PASS • Meridian road book • revision 24 migration preserved vehicles and paint; three impossible supports rejected")
    }
}
