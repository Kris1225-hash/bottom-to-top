import Foundation
import simd

extension Jobs {
    static func liftTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let dt:Float=1/60
        let folder=FileManager.default.temporaryDirectory.appendingPathComponent("HardShoulderLifts-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:folder)}
        let bank=SaveBank(folder)
        let models:[Vehicle]=[.hatch,.coupe,.rally,.taxi,.classic,.van]
        let g=Game(c,bank)
        let sitesReady=Lift.line.count==models.count && Lift.line.allSatisfy {
            c.lookup[$0.marker] != nil && c.lookup[$0.start] != nil && c.lookup[$0.finish] != nil
        }
        check(sitesReady,"all six lift markers point to registered workshop pairs")
        guard sitesReady else {return}

        func quiet(_ game:Game) {
            game.automatic=false;game.routeEnabled=false;game.crowdClock=600
            game.traffic=[];game.people=[]
        }
        func park(_ game:Game,_ garage:Site,_ reverse:Bool=false) {
            let yaw=angle(garage.yaw+(reverse ? pi:0))
            game.state.pos=garage.p;game.state.yaw=yaw
            game.state.car?.p=garage.p;game.state.car?.yaw=yaw
            game.state.speed=0;game.state.slide=0;game.state.velocity = .zero;game.state.steer=0
            game.refresh()
        }
        func stage(_ index:Int,_ model:Vehicle,_ reverse:Bool=false,_ ending:Bool=true) {
            g.fresh();quiet(g);g.state.parked=[]
            if ending && Lift.line[index].voice=="mags" {
                g.state.done=[7]
                g.state.story=AirStory(ending:.collect,editions:[.collect])
            }
            let site=c.site(Lift.line[index].start)
            g.enter(Parked(id:4400+index,p:site.p,yaw:site.yaw,model:model,color:model.paint))
            park(g,site,reverse)
        }
        func tick(_ game:Game,_ count:Int,_ control:Control=Control()) {
            for _ in 0..<count {game.step(dt,control)}
        }
        func twoPips(_ game:Game) {
            tick(game,45)
            tick(game,1,Control(horn:true))
            tick(game,45)
            tick(game,1,Control(horn:true))
        }
        func advance(_ game:Game,while moving:()->Bool) {
            for _ in 0..<1450 {
                if !moving() {return}
                game.step(dt,Control(gas:1))
            }
        }
        func pickup(_ index:Int,_ model:Vehicle,_ reverse:Bool=false)->Bool {
            stage(index,model,reverse);twoPips(g)
            advance(g) {g.state.ride?.stopping==true}
            return g.state.ride?.phase == .travelling
        }
        func pathOK(_ path:[V2]?,_ game:Game,_ from:V2)->Bool {
            guard let path,let car=game.state.car,let last=path.last,
                  path.first==from,(2...4).contains(path.count) else {return false}
            let f=dir(game.state.yaw),r=right(f),step=Lift.step(car.model)
            let foot=game.state.pos+r*step.x+f*step.y
            let hull=OBB(game.state.pos,V2(car.model.width,car.model.length),game.state.yaw)
            return distance_squared(foot,last)<0.0001 && zip(path,path.dropFirst()).allSatisfy { a,b in
                (0...24).allSatisfy { i in
                    let p=lerp(a,b,Float(i)/24)
                    return hull.distanceTo(p)>=0.31 && c.clearForFoot(p,0.31) && !game.floorHazard(p)
                }
            }
        }

        check(Set(Vehicle.allCases.filter(Lift.supports))==Set(models+[.cairn]),"eligible right-hand-drive cars can carry a lift")
        let final=Lift.line.count-1
        stage(final,.hatch,false,false)
        check(g.waitingLift==nil && !g.liftSites.contains{$0.id==Lift.line[final].marker},"Mags waits until the broadcast ending")
        g.state.done=[7];twoPips(g)
        check(g.state.ride==nil,"the broadcast job receipt alone does not reveal Mags")
        g.state.story=AirStory(ending:.collect,editions:[.collect])
        check(g.waitingLift==final && g.liftSites.contains{$0.id==Lift.line[final].marker},"the recorded ending reveals Mags's lift")

        stage(0,.truck)
        twoPips(g)
        check(g.state.ride==nil,"the freight truck cannot take a volunteer passenger")
        stage(0,.hatch)
        let first=c.site(Lift.line[0].start)
        g.state.parked=[Parked(id:999,p:first.liftKerb,yaw:first.yaw,model:.van,color:0)]
        check(g.liftPath(first.liftKerb)==nil && g.signalLift() && g.state.ride==nil && g.state.law.level==0,
              "a parked van blocking the waiting passenger rejects the pickup")

        stage(0,.hatch)
        tick(g,120,Control(horn:true));tick(g,45)
        check(g.state.ride==nil,"holding the horn never counts as a second edge")
        tick(g,1,Control(horn:true));tick(g,1);tick(g,1,Control(horn:true))
        check(g.state.ride==nil,"an edge during the horn cooldown does not pick up a passenger")
        tick(g,45);tick(g,1,Control(horn:true))
        check(g.state.ride?.index==0 && g.state.story?.pips==0,"two audible pips start a lift instead of a radio check-in")

        for (index,model) in zip(Lift.line.indices,models) {
            let item=Lift.line[index],start=c.site(item.start),end=c.site(item.finish)
            let label="\(item.name) • \(model.name)"
            stage(index,model)
            let forward=g.liftPath(start.liftKerb)
            park(g,start,true)
            let reverse=g.liftPath(start.liftKerb)
            check(pathOK(reverse,g,start.liftKerb) && (reverse?.count ?? 0)>2,"\(label) reverse park routes around a bumper")
            park(g,start)
            check(pathOK(forward,g,start.liftKerb),"\(label) forward park has a clear path to the left door")

            park(g,start,index%2==1)
            let cash=g.state.cash
            var sounds=[Sound]()
            g.sound={sounds.append($0)}
            twoPips(g)
            guard let ride=g.state.ride else {check(false,"\(label) accepts the two-pip pickup");continue}
            check(ride.index==index && ride.phase == .walking && g.goal?.id==end.id && g.state.validRide &&
                  pathOK(ride.path,g,start.liftKerb),"\(label) boards for the correct garage")
            let position=g.state.pos
            advance(g) {g.state.ride?.phase == .walking}
            tick(g,18,Control(gas:1))
            check(g.state.ride?.phase == .boarding && g.state.ride?.atDoor==true &&
                  (g.state.ride?.seated ?? 0)>0 && (g.state.ride?.seated ?? 1)<1 &&
                  g.state.speed==0 && g.state.pos==position && g.brakeLights && sounds.contains(.latch),
                  "\(label) left-door boarding keeps Jo on the brake")
            g.toggleVehicle()
            check(g.state.car?.id==ride.carID && g.state.ride?.phase == .boarding,"\(label) F cannot strand the person mid-boarding")
            advance(g) {g.state.ride?.phase == .boarding}
            check(g.state.ride?.phase == .travelling && g.state.ride?.seated==1 &&
                  sounds.contains(model == .van ? .vanDoor:.door),"\(label) latches before releasing the car")
            tick(g,20,Control(gas:1))
            check(g.state.speed>0.8 && (g.state.ride?.distanceDriven ?? 0)>0,"\(label) can drive with the rider belted in")

            park(g,end,index%2==0)
            g.state.speed=1.6;g.dropLift(true)
            check(g.state.ride?.phase == .travelling,"\(label) cannot drop off while rolling")
            park(g,end,index%2==0)
            twoPips(g)
            check(g.state.ride?.phase == .alighting && g.state.ride?.ending==true &&
                  g.state.ride.map{pathOK($0.path,g,end.liftKerb)}==true,"\(label) two pips open the left door at the right garage")
            advance(g) {g.state.ride?.stopping==true}
            check(g.state.ride==nil && g.state.lifts?.home==[index] && g.state.lifts?.credits==1 &&
                  g.state.cash==cash && g.liftFarewell?.index==index,
                  "\(label) arrives on the pavement and earns one repair without charging for the lift")
            park(g,start);twoPips(g)
            check(g.state.ride==nil && g.state.lifts?.home==[index],"\(label) cannot earn another voucher by replaying a completed ride")
        }
        g.sound=nil

        stage(0,.cairn,true)
        check(pathOK(g.liftPath(first.liftKerb),g,first.liftKerb),
              "the Cairn’s passenger can reach the left door around the long tail")
        check(pickup(0,.cairn,true) && g.state.validRide,
              "the Cairn seats a passenger through the ordinary two-pip route")

        stage(0,.van);twoPips(g)
        advance(g) {g.state.ride?.phase == .walking}
        tick(g,34)
        if let boarding=g.state.ride,boarding.phase == .boarding {
            g.store()
            let loaded=Game(c,bank)
            loaded.load();quiet(loaded)
            check(loaded.state.ride?.phase == .boarding && loaded.state.ride?.seated==boarding.seated &&
                  loaded.state.ride?.path==boarding.path && loaded.state.validRide && loaded.goal?.id=="shop1",
                  "manual road book restores the same left-door boarding pose and destination")
            tick(loaded,30,Control(gas:1));tick(g,30,Control(gas:1))
            check(loaded.state.ride?.seated==g.state.ride?.seated && loaded.state.pos==g.state.pos && loaded.state.speed==0,
                  "the loaded boarding pose replays the same accelerator-locked steps")
            advance(loaded) {loaded.state.ride?.phase == .boarding}
            tick(loaded,15,Control(gas:1))
            loaded.store()
            let saved=try bank.load(),resumed=Game(c,bank)
            resumed.load();quiet(resumed)
            check(saved.run.ride?.phase == .travelling && resumed.state.ride?.seated==1 &&
                  resumed.state.ride?.distanceDriven==loaded.state.ride?.distanceDriven && resumed.state.validRide,
                  "a second manual save resumes the moving car with its rider and odometer")

            // No coast-to-coast drive is needed to exercise the distance cues.
            resumed.state.story?.stop()
            for _ in 0..<25 {resumed.liftStep(1,2)}
            check(resumed.state.ride?.beat==1 && resumed.state.story?.tape.last?.lines.count==2,"the first distance cue plays once")
            resumed.state.story?.stop()
            for _ in 0..<72 {resumed.liftStep(1,2)}
            check(resumed.state.ride?.beat==2 && resumed.state.story?.tape.last?.lines.first?.words==Lift.line[0].tell,
                  "the second cue follows the conversation at the next distance threshold")

            var invalid=saved.run
            invalid.ride?.path=[]
            check(!invalid.validRide,"the road-book invariant rejects a missing walk path")
            invalid=saved.run;invalid.car?.id = -99
            check(!invalid.validRide,"the road-book invariant rejects a rider bound to the wrong car")
            invalid=saved.run;invalid.ride?.seated=0.3
            check(!invalid.validRide,"the road-book invariant rejects a half-seated travelling passenger")
            invalid=saved.run;invalid.lifts=LiftBook(home:[1,1],clean:[1],redeemed:2)
            check(!invalid.validRide,"duplicate completions and overspent vouchers fail archive validation")
            let badBank=SaveBank(folder.appendingPathComponent("invalid",isDirectory:true))
            try badBank.save(invalid,nil)
            check((try? badBank.load())==nil,"manual loading rejects a malformed lift ledger")
            let badCheckpoint=SaveBank(folder.appendingPathComponent("checkpoint",isDirectory:true))
            try badCheckpoint.save(saved.run,invalid)
            check((try? badCheckpoint.load())==nil,"manual loading validates a checkpoint's lift ledger too")
        } else {check(false,"manual save fixture reaches boarding")}

        if pickup(0,.hatch) {
            g.dropLift(true)
            check(g.state.ride?.phase == .travelling,"the pickup garage cannot claim a home drop-off")
            g.toggleVehicle()
            check(g.state.ride?.phase == .alighting && g.state.ride?.ending==false,"ending a lift early finds a safe non-destination pavement")
            advance(g) {g.state.ride != nil && g.state.ride?.stopping==true}
            check(g.state.ride==nil && g.state.lifts==nil && g.waitingLift==0,"early cancellation gives no voucher and reoffers the passenger")
        } else {check(false,"early exit fixture accepts a lift")}

        if pickup(0,.hatch) {
            let end=c.site(Lift.line[0].finish)
            park(g,end)
            g.wanted(2,"Lift test");g.state.law.spawn=600
            g.toggleVehicle()
            twoPips(g)
            check(g.state.ride?.phase == .travelling && g.state.ride?.incident==true &&
                  g.state.ride?.returning==false && g.state.lifts==nil,
                  "neither F nor two pips lets the rider out while wanted, and the lift loses its clean rating")
            g.state.law=Law()
            twoPips(g);advance(g) {g.state.ride?.stopping==true}
            check(g.state.lifts?.home==[0] && g.state.lifts?.credits==0,"an incident still allows a safe drop-off without earning a voucher")
        } else {check(false,"wanted lift fixture accepts a passenger")}

        if pickup(0,.hatch) {
            g.impact(Lift.line[0].limit+1,"Test impact")
            tick(g,1)
            check(g.state.ride?.incident==true,"a heavy collision costs the clean rating even without a pursuit")
            g.recover()
            check(g.state.ride==nil && g.state.lifts==nil && g.liftFarewell==nil,"roadside recovery interrupts a lift without awarding a repair")
        } else {check(false,"recovery fixture accepts a passenger")}
        if pickup(0,.hatch) {
            g.impact(120,"Test wreck")
            check(g.mode == .wrecked,"wrecking a lift car reaches normal roadside failure")
            g.action()
            check(g.mode == .street && g.state.ride==nil && g.state.lifts==nil && g.state.car?.hp==85,
                  "retrying a wreck does not resurrect the passenger or earn a repair")
        } else {check(false,"wreck fixture accepts a passenger")}

        stage(0,.hatch)
        g.state.lifts=LiftBook(home:[0],clean:[0]);g.state.cash=75;g.state.car?.hp=60
        check(g.state.freeService && g.state.repairTag=="VOUCHER","a clean lift exposes the free-service price at 60 percent health")
        g.action();g.action()
        check(g.state.car?.hp==100 && g.state.cash==75 && g.state.lifts?.redeemed==1,
              "the garage consumes exactly one voucher and charges no cash")
        g.state.car?.hp=60
        g.action();g.action()
        check(g.state.car?.hp==100 && g.state.cash==15 && g.state.lifts?.redeemed==1,"the next 40-point repair costs the ordinary £60")
        g.store()
        let receipt=try bank.load()
        check(receipt.run.lifts?.home==[0] && receipt.run.lifts?.credits==0 && receipt.run.cash==15,
              "a manual road book preserves the spent voucher and repair bill")
        g.fresh()
        check(g.state.ride==nil && g.state.lifts==nil && g.liftFarewell==nil && g.state.liftOffered(0),"a fresh run can replay lifts without carrying vouchers over")
    }
}
