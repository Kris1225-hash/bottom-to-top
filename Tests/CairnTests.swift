import Foundation
import simd

extension Jobs {
    static func cairnTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        try cairnOwnership(c,check)
        cairnHandling(c,check)
        cairnGlass(check)
    }

    private static func cairnOwnership(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let root=URL(fileURLWithPath:"Build/CairnRoadBooks",isDirectory:true).appendingPathComponent(UUID().uuidString)
        defer {try? FileManager.default.removeItem(at:root)}
        let book=SaveBank(root.appendingPathComponent("main")),g=Game(c,book)
        let legacy=Run(c)
        let cases:[Vehicle]=[.hatch,.coupe,.van,.rally,.taxi,.classic,.patrol,.truck,.wren,.cairn]
        check(Vehicle.allCases==cases && Vehicle(rawValue:9) == .cairn,
              "the Cairn appends one raw ID to the nine existing vehicle classes")
        check(c.vehicles.allSatisfy{$0.model != .cairn} && legacy.ownedCairn==nil && legacy.validCairn,
              "a fresh world has its original bays and no title or random Cairns")
        let previous=try JSONEncoder().encode(Archive(run:legacy,checkpoint:nil,saved:Date()))
        let json=try JSONSerialization.jsonObject(with:previous) as? [String:Any]
        check((json?["run"] as? [String:Any])?["cairnOwned"]==nil,"an unowned road book retains its old fields")
        try FileManager.default.createDirectory(at:book.dir,withIntermediateDirectories:true)
        try previous.write(to:book.manual)
        let loaded=try book.load()
        check(loaded.run.parked.map(\.id)==legacy.parked.map(\.id) && loaded.run.ownedCairn==nil,
              "the pre-gift road book loads with every parking ID")

        // The owner starts at a clear real forecourt, beside the painted bay.
        g.fresh();g.automatic=false;g.routeEnabled=false;g.crowdClock=600
        g.people=[];g.traffic=[]
        let service=c.driveways.filter{(5600...9500).contains($0.at.y)}
        check(service.count>=2,"separated Milton Keynes workshop approaches exist")
        guard !service.isEmpty else {return}
        var target:(ServiceLane,V2,V2,Float)?
        for lane in service.sorted(by:{($0.id=="shop3" ? 0:1)<($1.id=="shop3" ? 0:1)}) {
            let f=lane.forward,r=right(f),yaw=yawOf(f)
            g.state.pos=lane.at+r*5.55
            for z:Float in [-0.45,2.05,-2.8] {
                let bay=lane.at+f*z
                if g.cairnBayClear(bay,yaw,ignoring:CairnSix.Demonstrator.floor.rawValue,in:lane) {
                    target=(lane,bay,g.state.pos,yaw);break
                }
            }
            if target != nil {break}
        }
        guard let (first,bay,foyer,yaw)=target else {check(false,"clear lot for handing over the Cairn");return}
        print("  gift workshop \(first.id) • bay \(bay) yaw \(yaw)")
        g.state.pos=bay
        check(!g.awardCairn(at:bay,yaw:yaw,colour:0x5f4139) && g.state.ownedCairn==nil,
              "hand-over waits if Jo is standing in the marked bay")
        g.state.pos=foyer
        check(!g.awardCairn(at:bay,yaw:yaw,colour:0x1000000) && g.state.ownedCairn==nil,
              "an out-of-range finish leaves the hand-over untouched")
        let rose=0x5f4139
        var loan=CairnSix.demonstrator(at:bay,yaw:yaw)
        loan.hp=72;loan.rim=3
        g.state.parked.append(loan)
        g.state.tuned.append(loan.id)
        check(g.awardCairn(at:bay,yaw:yaw,colour:rose), "the player can accept the gift in the selected finish")
        let prize=g.state.ownedCairn
        check(prize?.id==CairnSix.ownedID && prize?.model == .cairn && prize?.color==rose &&
              prize?.hp==72 && prize?.rim==3 && g.state.tuned.contains(CairnSix.ownedID) &&
              !g.state.tuned.contains(loan.id) && !g.state.parked.contains{$0.id==loan.id},
              "a parked demonstrator becomes the one owned Cairn and keeps paid work")
        check(!g.awardCairn(at:bay,yaw:yaw,colour:0x333333) && g.state.ownedCairn?.color==rose,
              "reopening the receipt cannot clone or respray the Cairn")
        guard let prize else {return}

        // Real F using the right-hand door, then the ordinary forecourt menu.
        g.state.pos=bay+right(dir(yaw))*1.83
        g.state.yaw=yaw
        g.refresh();g.toggleVehicle()
        check(g.state.car?.id==prize.id && g.transfer?.entering == true && g.state.ownedCairn?.color==rose,
              "on-foot collection uses the right-hand door and the original ID")
        for _ in 0..<190 {g.step(1/60,Control())}
        check(g.transfer==nil && g.state.car?.id==prize.id && g.state.contacts==0,
              "normal entry animation completes without collision")
        check(g.state.vehicleIDs.contains(9) && g.state.tuning==1,"the garage journal records the model and its fitted intake")
        let shop=c.site(first.id)
        g.state.cash=1400
        g.openWorkshop(shop)
        g.shopKey("down")
        check(g.workshop.row == .paint && g.workshop.paint==rose && g.workshop.chips.contains(CairnSix.factoryColour),
              "workshop shows the chosen paint and the factory Kingfisher option")
        g.shopKey("right");g.shopKey("right");g.shopKey("return")
        check(g.state.car?.color != rose && g.state.cash==1360,"normal respray buys and applies paid paint")
        g.shopKey("down");g.shopKey("right");g.shopKey("right");g.shopKey("return")
        check(g.state.car?.rimID==1 && g.state.cash==1235,"normal wheel menu fits and charges for a new set")
        g.leaveWorkshop();g.openWorkshop(shop);g.shopKey("down")
        guard let original=g.workshop.chips.firstIndex(of:CairnSix.factoryColour) else {
            check(false,"factory finish persists across workshop visits");return
        }
        g.workshop.colour=original
        check(g.workshop.chipName=="Kingfisher","permanent factory paint has its name in the swatch")
        g.shopKey("return");g.leaveWorkshop()
        let paint=g.state.car?.color
        check(paint==CairnSix.factoryColour && g.state.cash==1195,"factory paint can be restored after reopening the workshop")
        try book.save(g.state,nil)
        let driving=try book.load()
        check(driving.run.car?.id==prize.id && driving.run.ownedCairn?.rim==1 && driving.run.validCairn,
              "owned model, tuning, rim and factory paint round-trip behind the wheel")

        g.toggleVehicle()
        check(g.state.car==nil && g.transfer?.entering == false && g.state.ownedCairn?.id==prize.id,
              "the exit creates exactly one parked gift")
        for _ in 0..<190 {g.step(1/60,Control())}
        check(g.transfer==nil && g.state.ownedCairn?.p==bay,"walk-away leaves the gift at the original bay")
        try book.save(g.state,nil)
        let parked=try book.load()
        let resumed=Game(c,book);resumed.automatic=false;resumed.restore(parked)
        check(resumed.state.ownedCairn?.p==bay && resumed.state.ownedCairn?.hp==72,
              "returning to the road book preserves the one parked gift and damage")

        var clearAt=[String]()
        for lane in c.driveways where lane.id != first.id {
            resumed.state.pos=lane.at+right(lane.forward)*5.55
            resumed.state.parked.removeAll{$0.id==prize.id}
            resumed.state.parked.append(prize)
            let before=resumed.state.pos
            if resumed.recallCairn(),let car=resumed.state.ownedCairn,distance(car.p,prize.p)>1 {
                clearAt.append(lane.id)
                check(resumed.state.pos==before && resumed.cairnBayClear(car.p,car.yaw,ignoring:car.id,in:lane),
                      "recall at \(lane.id) hands over a clear off-street bay without moving Jo")
            } else {print("  occupied/short forecourt \(lane.id)")}
        }
        check(clearAt.count>=9,"a regular road-book fleet leaves at least nine usable recall forecourts")

        let pickup=c.driveways.first{clearAt.contains($0.id) && !Blackbird.depots.contains($0.id)}
        check(pickup != nil,"an ordinary workshop remains available beside the Blackbird depots")
        if let next=pickup {
            resumed.state.pos=next.at+right(next.forward)*5.55
            resumed.state.parked.removeAll{$0.id==prize.id}
            var saved=prize
            saved.color=0x123456;saved.rim=2
            resumed.state.parked.append(saved)
            // A blocking lorry shields every bay. The garage leaves Jo
            // and the owned car where they are until there is space.
            let blocker=Parked(id:8130,p:next.at,yaw:yawOf(next.forward)+pi*0.5,model:.truck,color:0x222222)
            resumed.state.parked.append(blocker)
            let before=resumed.state.pos
            resumed.action()
            check(resumed.state.pos==before && resumed.state.ownedCairn?.p==bay,
                  "occupied forecourt leaves the old car and Jo in place")
            resumed.state.parked.removeAll{$0.id==blocker.id}
            resumed.action()
            let recalled=resumed.state.ownedCairn
            check(recalled?.p != bay && recalled?.color==saved.color && recalled?.rim==2 &&
                  recalled?.hp==saved.hp && resumed.state.validCairn && resumed.state.tuned.contains(saved.id),
                  "garage action recalls the owned car and preserves its model, paint, condition and tuning")
            if recalled?.p==bay {print("  workshop interaction: \(next.id) • \(resumed.notice)")}
        }
        let sample=pickup ?? first
        resumed.state.pos=sample.at+right(sample.forward)*5.55
        resumed.state.law.level=1
        check(!resumed.recallCairn(),"active pursuit cannot call in a fresh Cairn")
        resumed.state.law=Law()
        resumed.state.job=ActiveJob(id:0,time:90)
        check(!resumed.recallCairn(),"an active contract cannot replace its current vehicle")
        resumed.state.job=nil

        // Malformed titles must fail to load without falling back to a
        // healthy earlier manual save.
        func rejected(_ state:Run)throws->Bool {
            let bogus=SaveBank(root.appendingPathComponent(UUID().uuidString))
            try bogus.save(state,nil)
            do {_=try bogus.load();return false} catch {return true}
        }
        var corrupt=resumed.state
        corrupt.parked.removeAll{$0.id==prize.id}
        check(try rejected(corrupt),"a road book cannot claim a missing owned Cairn")
        corrupt=resumed.state;corrupt.parked.append(prize)
        check(try rejected(corrupt),"a duplicate canonical car ID fails road-book validation")
        corrupt=resumed.state;corrupt.cairnOwned=nil
        check(try rejected(corrupt),"the owned car requires a title state")
        corrupt=resumed.state
        if let idx=corrupt.parked.firstIndex(where:{$0.id==prize.id}) {corrupt.parked[idx].model = .hatch}
        check(try rejected(corrupt),"the title cannot target an unrelated vehicle")

        g.fresh();g.automatic=false;g.routeEnabled=false
        let roof=CairnSix.demonstrator(.rooftop,at:bay,yaw:yaw,colour:0x4b3037)
        g.state.parked.append(loan)
        g.enter(roof)
        g.state.car?.wear=PanelWear()
        g.state.speed=12.1
        g.state.pos=bay+dir(yaw)*2.7
        g.state.tuned=[roof.id]
        let position=g.state.pos
        check(g.awardCairn(at:bay,yaw:yaw) && g.state.car?.id==prize.id && g.state.car?.p==position &&
              g.state.pos==position && g.state.speed==12.1 && g.state.tuning==1 &&
              !g.state.parked.contains{$0.id==prize.id || $0.id==roof.id} &&
              g.state.parked.contains{$0.id==loan.id},
              "the rooftop demonstrator upgrades behind the wheel while the floor model remains unowned")
        check(!g.awardCairn(at:bay,yaw:yaw,from:.floor) && g.state.validCairn,
              "a second contract cannot sign the remaining demonstrator")
        g.fresh();g.state.pos=foyer
        g.state.parked.append(roof);g.state.parked.append(loan)
        let anotherBay=bay+right(dir(yaw))*2.37
        check(g.awardCairn(at:anotherBay,yaw:yaw,from:.rooftop) &&
              g.state.ownedCairn?.p==anotherBay && !g.state.parked.contains{$0.id==roof.id} &&
              g.state.parked.contains{$0.id==loan.id},
              "a parked rooftop demonstrator can be selected explicitly without replacing the floor model")

        // Check the actual ambient generator, including its usual special
        // model yields, with a fresh road book near the motorway.
        g.fresh();g.automatic=false;g.routeEnabled=false
        let road=c.world.place("h5n",80)
        g.state.pos=road.p;g.state.yaw=yawOf(road.f);g.showIntro=0
        var seen=Set<Vehicle>()
        for _ in 0..<900 {
            g.step(1/60,Control())
            seen.formUnion(g.traffic.map(\.model))
        }
        check(seen.count>=3 && !seen.contains(.cairn),"ambient spawning retains stocked traffic without the collector car")
    }

    private static func cairnGlass(_ check:(Bool,String)->Void) {
        let w=WiperSweep.cairn,d=CairnSix.door,eye=CairnSix.eye
        var legal=true
        for step in 0...256 {
            let a=w.angle(Float(step)/256)
            for hub in [w.hubs.x,w.hubs.y] {for r in [0,w.inner,w.outer] {
                let p=w.point(hub,a,r)+eye
                let t=(p.y-d.belt)/(d.roof-0.034-d.belt)
                legal = legal && t >= -0.001 && t<1 &&
                    abs(p.x)<mix(0.831,0.662,t) &&
                    abs(p.z-mix(d.hinge,d.top,t))<0.00001
            }}
        }
        check(legal,"both blades clear the raked screen and side trim throughout the full sweep")
        let inner=atan2(tan(CairnSix.wheelLock),1-tan(CairnSix.wheelLock)*CairnSix.track/(CairnSix.frontAxle*2))
        check((0.40...0.44).contains(inner),"Ackermann inner tyre stays inside the specified 0.44 radian arch")
    }
}
