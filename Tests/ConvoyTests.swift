import Foundation
import simd

// Mixed play. Each scene puts two or three systems in each other's way and
// goes through the calls the keys make: F toggleVehicle, E action, R recover,
// K store, L load, and the horn through step. Like the other suites it moves
// Jo and the car along the map by hand and runs the patrol clock down.
//
private struct ConvoyRig {
    let c:Catalog
    let root:URL
    let dt:Float=1/60

    func folder()->URL {root.appendingPathComponent(UUID().uuidString,isDirectory:true)}
    func quiet(_ g:Game) {
        g.automatic=false;g.routeEnabled=false;g.crowdClock=600
        g.traffic=[];g.people=[]
    }
    func game()->Game {
        let g=Game(c,SaveBank(folder()))
        g.fresh();quiet(g)
        return g
    }
    // K, quit, relaunch, L. SaveBank falls back to a .bak without a word, so
    // use an empty folder. A road book that can't be read back throws here.
    func reopened(_ g:Game)throws->Game {
        let bank=SaveBank(folder())
        try bank.save(g.state,g.checkpoint)
        let book=try bank.load()
        let next=Game(c,bank)
        next.restore(book);quiet(next)
        return next
    }
    func tick(_ g:Game,_ count:Int,_ input:Control=Control()) {
        for _ in 0..<count {g.step(dt,input)}
    }
    func walk(_ g:Game,_ p:V2) {
        g.state.pos=p;g.state.velocity = .zero;g.refresh()
    }
    func park(_ g:Game,_ site:Site) {
        g.state.pos=site.p;g.state.yaw=site.yaw
        g.state.car?.p=site.p;g.state.car?.yaw=site.yaw
        g.state.speed=0;g.state.slide=0;g.state.velocity = .zero;g.state.steer=0
        g.refresh()
    }
    func climbIn(_ g:Game,_ car:Parked) {
        g.state.yaw=car.yaw
        walk(g,car.p+right(dir(car.yaw))*(car.model.width/2+1.1))
        g.toggleVehicle()
    }
    // Nobody in sight and the search about to lapse. The next tick ends it.
    func shake(_ g:Game)->Bool {
        g.state.law.cops=[];g.state.law.spawn=3
        g.state.law.cold=g.state.law.searchTime-0.008
        g.step(dt,Control())
        return g.state.law.level==0
    }
    // On the forecourt, within Bev's reach, but well clear of the bodywork.
    func standAside(_ g:Game,_ site:Site,_ car:Parked)->Bool {
        for metres:Float in [5.5,5.1,4.7,4.3] {
            for i in 0..<32 {
                let p=site.p+dir(Float(i)*tau/32)*metres
                guard car.box.distanceTo(p)>3.3,c.clearForFoot(p,0.4),!g.floorHazard(p) else {continue}
                walk(g,p)
                if g.closest?.id==site.id {return true}
            }
        }
        return false
    }
    func twoPips(_ g:Game) {
        tick(g,45);tick(g,1,Control(horn:true))
        tick(g,45);tick(g,1,Control(horn:true))
    }
    // Sit through a walk or a door, as the player has to.
    func settle(_ g:Game) {
        for _ in 0..<1450 {
            guard g.state.ride?.stopping==true else {return}
            g.step(dt,Control())
        }
    }
    // Maz in the car at her own workshop, with nothing else parked nearby.
    func maz(_ hp:Float=100)->Game? {
        let g=game(),start=c.site(Lift.line[0].start)
        g.state.parked=[]
        g.enter(Parked(id:4501,p:start.p,yaw:start.yaw,model:.hatch,color:Vehicle.hatch.paint,hp:hp))
        park(g,start);twoPips(g);settle(g)
        return g.state.ride?.phase == .travelling ? g:nil
    }
    func arrive(_ g:Game) {
        park(g,c.site(Lift.line[0].finish));twoPips(g);settle(g)
    }
    // Mid-job: spend the free repair on Jo's own car, swap it for another and
    // leave that one at the next workshop. False means the setup went wrong.
    func wander(_ g:Game,_ own:Int,_ other:Parked)->Bool {
        guard let mine=g.state.parked.first(where:{$0.id==own}) else {return false}
        climbIn(g,mine)
        guard g.state.car?.id==own else {return false}
        park(g,c.site("shop0"));g.action()
        guard g.mode == .shop else {return false}
        g.shopKey("e")
        guard g.mode == .street,g.state.integrity==100,g.state.lifts?.credits==0 else {return false}
        g.toggleVehicle();tick(g,90)
        climbIn(g,other)
        guard g.state.car?.id==other.id else {return false}
        park(g,c.site("shop1"));g.toggleVehicle();tick(g,90)
        return !g.state.driving && g.state.job != nil
    }
    // Every car in the world, driven or parked. Each id belongs here once.
    func fleet(_ run:Run)->[Int] {
        var ids=run.parked.map {$0.id}
        if let car=run.car {ids.append(car.id)}
        return ids.sorted()
    }
}

extension Jobs {
    static func convoyTests(_ catalog:Catalog,_ check:(Bool,String)->Void)throws {
        let root=FileManager.default.temporaryDirectory.appendingPathComponent("HardShoulderConvoy-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:root)}
        let rig=ConvoyRig(c:catalog,root:root)
        try convoyForecourt(rig,check)
        try convoyPassenger(rig,check)
        try convoyWriteOff(rig,check)
        try convoyRetry(rig,check)
    }

    // Leave Bev's car round the corner, as Bev suggests, and write off another.
    // Whether the order survives that is a design call. A dangling one is not.
    private static func convoyWriteOff(_ rig:ConvoyRig,_ check:(Bool,String)->Void)throws {
        let g=rig.game(),cash=g.state.cash,before=rig.fleet(g.state)
        rig.walk(g,rig.c.site(Blackbird.depots[0]).p);g.action()
        guard let order=g.state.blackbird?.order,let target=g.state.blackbirdCar(order),
              let midge=g.state.parked.first(where:{$0.id==rig.c.carID}) else {
            check(false,"convoy fixture: an order and the Midge");return
        }
        rig.climbIn(g,target)
        g.state.law.spawn=600
        rig.tick(g,30)
        rig.park(g,rig.c.site(Blackbird.depots[1]));g.toggleVehicle()
        guard !g.state.driving,rig.shake(g) else {
            check(false,"convoy fixture: the patrol gives up after the swap");return
        }
        rig.tick(g,90)
        rig.climbIn(g,midge)
        guard g.state.car?.id==midge.id else {
            check(false,"convoy fixture: Jo gets back into the Midge");return
        }
        g.state.car?.hp=0;g.mode = .wrecked
        g.action()
        var tracked=true
        if let open=g.state.blackbird?.order {tracked=g.state.blackbirdCar(open) != nil}
        let after=rig.fleet(g.state)
        check(g.mode == .street && g.state.cash==cash-100 && g.state.car?.id==midge.id && tracked,
              "writing off the Midge mid-order costs £100 and leaves no order without a car")
        check(Set(after).count==after.count && Set(after).isSubset(of:before),"a write-off never copies a car")
        check((try? rig.reopened(g)) != nil,"the road book opens after a write-off mid-order")
    }

    // A job with a free repair and a borrowed car in it, saved half way and
    // then ended three ways. Each has to put the whole world back.
    private static func convoyRetry(_ rig:ConvoyRig,_ check:(Bool,String)->Void)throws {
        let own=rig.c.carID,scout=rig.game()
        rig.walk(scout,rig.c.site(Blackbird.depots[0]).p);scout.action()
        guard let pick=scout.state.blackbird?.order,let other=scout.state.blackbirdCar(pick) else {
            check(false,"convoy fixture: a car to borrow");return
        }
        let g=rig.game()
        if let i=g.state.parked.firstIndex(where:{$0.id==own}) {g.state.parked[i].hp=60}
        g.state.lifts=LiftBook(home:[0],clean:[0])
        let cash=g.state.cash,before=rig.fleet(g.state)
        rig.walk(g,rig.c.site(contracts[0].start).p)
        g.action()
        guard g.mode == .brief(0) else {
            check(false,"convoy fixture: Nel’s job is on offer");return
        }
        g.action()
        guard g.state.job?.id==0,rig.wander(g,own,other) else {
            check(false,"convoy fixture: a free repair and a car swap during Nel’s job");return
        }
        for way in ["the clock runs out","Restart job","Abandon job"] {
            let run=try rig.reopened(g)
            switch way {
            case "Restart job":run.retry()
            case "Abandon job":run.abandon()
            default:
                run.state.job?.time=0.004
                rig.tick(run,1);run.action()
            }
            let mine=run.state.parked.first {$0.id==own}
            let lent=run.state.parked.first {$0.id==other.id}
            let gap=lent.map {distance($0.p,other.p)} ?? 999
            check(rig.fleet(run.state)==before && mine?.hp==60 && gap<0.01,
                  "K, L, then "+way+" puts every car back once, dents and all")
            check(run.state.lifts?.credits==1 && run.state.cash==cash,
                  "K, L, then "+way+" gives the free repair and the money back")
            let clock=run.state.job?.time ?? 0
            let fresh=way=="Abandon job" ? run.state.job==nil:abs(clock-contracts[0].seconds)<0.1
            check(run.mode == .street && fresh && (try? rig.reopened(run)) != nil,
                  "K, L, then "+way+" leaves the job in the right state and a readable road book")
        }
    }

    // A lift against the End lift item, the R key and a stop at the workshop.
    private static func convoyPassenger(_ rig:ConvoyRig,_ check:(Bool,String)->Void)throws {
        let finish=rig.c.site(Lift.line[0].finish)
        let noMaz="convoy fixture: Maz gets in at "+rig.c.site(Lift.line[0].start).title

        // A plain run first. If this fails, ignore the rest of the scene.
        guard let first=rig.maz() else {check(false,noMaz);return}
        let plain=try rig.reopened(first)
        rig.arrive(plain)
        check(plain.state.lifts?.home==[0] && plain.state.lifts?.credits==1,"a clean lift counts after K and L on the way")
        guard plain.state.lifts?.home==[0] else {return}

        // Pause, End lift, still rolling. Maz stays in and Jo drives on to her stop.
        first.state.speed=6
        first.endLiftEarly()
        check(first.state.ride?.phase == .travelling,"End lift won’t put Maz out of a moving car")
        rig.park(first,finish)
        for key in ["F","E","two pips"] {
            let g=try rig.reopened(first)
            switch key {
            case "F":g.toggleVehicle()
            case "E":g.action()
            default:rig.twoPips(g)
            }
            rig.settle(g)
            check(g.state.lifts?.home==[0],
                  "after a refused End lift, "+key+" at Maz’s stop still gets her home")
        }

        // Maz is out and walking away. The car won’t move yet, so Jo presses R.
        guard let bye=rig.maz() else {check(false,noMaz);return}
        rig.park(bye,finish);rig.twoPips(bye)
        for _ in 0..<600 {
            if bye.state.ride?.phase == .leaving {break}
            bye.step(rig.dt,Control())
        }
        guard bye.state.ride?.phase == .leaving,bye.state.ride?.ending==true else {
            check(false,"convoy fixture: Maz walks off at "+finish.title);return
        }
        let waited=try rig.reopened(bye)
        rig.settle(waited)
        check(waited.state.lifts?.home==[0] && waited.state.lifts?.clean==[0] && !waited.state.liftOffered(0),
              "K and L during the goodbye counts the lift once")
        bye.recover()
        rig.settle(bye)
        check(bye.state.lifts?.home==[0] && bye.state.lifts?.credits==1,
              "R while Maz walks away doesn’t undo a finished lift")

        // Half a car at the pickup, repaired with Maz aboard, then a real crash.
        guard let fixed=rig.maz(50) else {check(false,noMaz);return}
        let cash=fixed.state.cash,price=fixed.state.repairPrice
        fixed.action()
        guard fixed.mode == .shop else {
            check(false,"convoy fixture: the workshop opens with Maz aboard");return
        }
        fixed.shopKey("e")
        check(fixed.mode == .street && fixed.state.integrity==100 && fixed.state.cash==cash-price && fixed.state.ride != nil,
              "a repair with Maz aboard is charged once and keeps the lift")
        rig.tick(fixed,30)
        let part=try rig.reopened(fixed)
        rig.tick(part,30)
        let split=Lift.line[0].limit*0.61
        part.impact(split,"Light tap")
        rig.tick(part,30);part.action()
        if part.mode == .shop {part.shopKey("e")}
        let again=try rig.reopened(part)
        rig.tick(again,30);again.impact(split,"Second tap")
        rig.tick(again,4)
        check(part.state.integrity==100 && again.state.ride?.incident==true,
              "a second repair and reload keep the first tap on Maz’s bill")
        let careful=try rig.reopened(fixed)
        rig.arrive(careful)
        check(careful.state.lifts?.credits==1,"a repair on its own doesn’t spoil a clean lift")
        fixed.impact(30,"Workshop road test")
        rig.tick(fixed,2);rig.arrive(fixed)
        check(fixed.state.lifts?.home==[0] && fixed.state.lifts?.credits==0,
              "a 30 point crash after a mid-lift repair costs the voucher")
        guard let bumped=rig.maz() else {check(false,noMaz);return}
        bumped.impact(30,"Control road test")
        rig.tick(bumped,2);rig.arrive(bumped)
        check(bumped.state.lifts?.home==[0] && bumped.state.lifts?.credits==0,
              "the same crash without a repair costs the voucher")
    }

    // Bev's order, a chase, and a car left on her forecourt.
    private static func convoyForecourt(_ rig:ConvoyRig,_ check:(Bool,String)->Void)throws {
        let depot=rig.c.site(Blackbird.depots[0])
        let g=rig.game(),cash=g.state.cash,before=rig.fleet(g.state)
        check(Set(before).count==before.count,"every car in a new game has its own id")
        rig.walk(g,depot.p);g.action()
        guard let order=g.state.blackbird?.order,let target=g.state.blackbirdCar(order) else {
            check(false,"convoy fixture: Bev has work at "+depot.title);return
        }
        rig.climbIn(g,target)
        g.state.law.spawn=600
        rig.tick(g,120)
        rig.park(g,depot);g.toggleVehicle()
        rig.tick(g,120)
        guard !g.state.driving,g.state.law.level==2,let left=g.state.blackbirdCar(order) else {
            check(false,"convoy fixture: the hot car is left on Bev’s forecourt");return
        }

        // Patrol still out.
        let hot=try rig.reopened(g)
        check(hot.state.blackbird==g.state.blackbird && hot.state.law.level==2 && rig.fleet(hot.state)==before,
              "a hot car left at Bev’s survives K and L with the chase still on")
        hot.action()
        check(hot.state.blackbird?.order?.vehicle==order.vehicle && hot.state.cash==cash,
              "Bev won’t take a hot car from Jo on foot and keeps the order open")
        guard rig.standAside(hot,depot,left) else {
            check(false,"convoy fixture: room to stand away from the car at Bev’s");return
        }
        hot.action()
        check(hot.state.blackbird?.order?.vehicle==order.vehicle,
              "E across the forecourt from a hot delivery doesn’t cancel the order")

        // Patrol lost. The job is as good as done.
        guard rig.shake(g),g.state.blackbird?.order?.phase == .returning else {
            check(false,"convoy fixture: the patrol gives up while Jo is on foot at Bev’s");return
        }
        let cold=try rig.reopened(g)
        guard rig.standAside(cold,depot,left) else {
            check(false,"convoy fixture: room to stand away from the clean car");return
        }
        cold.action();rig.tick(cold,30)
        let kept=cold.state.blackbird?.order?.vehicle==order.vehicle
        let sold=cold.state.blackbird?.delivered==1 && cold.state.cash>cash
        check(kept || sold,"E across the forecourt from a finished delivery never throws it away")

        // The same press beside the car, twice, and a K and L before Bev pays.
        let fee=Blackbird.payout(left),rest=before.filter {$0 != order.vehicle}
        let seller=try rig.reopened(g)
        seller.action();seller.action()
        let resumed=try rig.reopened(seller)

        // From the driver's seat: hand over, jump straight back in, then hand
        // over again and save while the door is still swinging.
        let dither=try rig.reopened(g)
        rig.climbIn(dither,left);rig.tick(dither,90)
        dither.action();dither.toggleVehicle()
        rig.tick(dither,240)
        check(dither.state.car?.id==order.vehicle && dither.state.cash==cash && dither.state.blackbird?.order != nil,
              "getting back in before Bev takes the keys keeps both the car and the order")
        dither.action()
        let midDoor=try rig.reopened(dither)

        let sales=[(seller,"after E twice"),(resumed,"after K and L before the money lands"),
                   (dither,"after getting back in once"),(midDoor,"after K and L with the door still moving")]
        for (game,how) in sales {
            rig.tick(game,240)
            check(game.state.cash==cash+fee && game.state.blackbird?.delivered==1 && game.state.blackbird?.order==nil,
                  "Bev pays exactly once "+how)
            let later=try rig.reopened(game)
            check(rig.fleet(later.state)==rest,"the sold car stays sold "+how)
        }
    }
}
