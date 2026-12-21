import Foundation
import simd

extension Jobs {
    static func bandChecks(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let root=FileManager.default.temporaryDirectory.appendingPathComponent("Control-"+UUID().uuidString)
        let bank=SaveBank(root)
        defer {try? FileManager.default.removeItem(at:root)}
        let dt:Float=1/60
        func receiver()->Game {
            let g=Game(c,bank)
            g.fresh();g.automatic=false;g.state.station=8;g.showIntro=0
            let spot=c.world.place("aviemore",53,-2.04)
            g.enter(Parked(id:97979,p:spot.p,yaw:yawOf(spot.f),model:.hatch,color:Vehicle.hatch.paint))
            g.state.story=AirStory();g.state.story?.heard.insert("midge")
            g.state.lifts=LiftBook();g.state.lifts?.home=[0,1,2,3,4]
            g.traffic=[];g.people=[]
            return g
        }
        func tick(_ g:Game,_ count:Int) {for _ in 0..<count {g.band.advance(dt,g)}}
        func escape(_ g:Game) {
            g.wanted(1,"Vehicle theft")
            g.state.law.spawn=90;g.state.law.cold=g.state.law.searchTime-0.005;g.state.law.seen=false
            g.updateLaw(dt)
        }
        do {
            let g=receiver()
            g.state.car?.model = .classic
            g.state.job=ActiveJob(id:4,time:120,carID:0)
            g.wanted(2,"Stolen Kestrel")
            g.state.law.seen=false
            let previous=g.deskReport(g.state.law)
            g.state.car?.model = .van
            let now=g.deskReport(g.state.law)
            check(now.reported==previous.reported,"Control • unseen ordinary-job car switch leaves the scanner report alone")
        }
        do {
            let g=receiver()
            g.wanted(3,"Dangerous driving")
            let p=g.state.pos,ground=g.catalog.contactY(p)
            var kite=Kite(base:v3(p,ground+45),velocity:.zero,yaw:0,focus:v3(p,ground),age:3)
            kite.reserve=0;kite.onBeam=true
            g.state.law.getaway?.kite=kite
            g.state.law.seen=false
            g.state.law.elapsed=5
            var after=g.state.law
            g.band.tune(g)
            g.band.observe(g,after,dt)
            kite.onBeam=false
            after.getaway?.kite=kite
            let stillLit=kite.sees(g.catalog,v3(p,ground+1.1))
            check(stillLit,"Control • the zero-reserve fixture is still visibly in the cone")
            g.band.observe(g,after,dt)
            check(g.band.event != .kiteLoses,"Control • exhausting the hold is not leaving the beam")
            g.state.law=after
            g.state.pos+=V2(18,0)
            g.band.observe(g,after,dt)
            check(g.band.event == .kiteLoses,"Control • after using all three seconds Jo can still drive out of the light")
        }
        do {
            let g=receiver()
            g.state.policeLog=BandBook()
            g.state.policeLog?.heard=["saga/1","saga/2","saga/3","saga/4","saga/5"]
            _=g.band.send(.quiet,g,g.state.law)
            var horn=Control();horn.horn=true
            g.hornClock=0.55;g.tickAir(dt,horn)
            g.tickAir(dt,Control())
            g.hornClock=0.55;g.tickAir(dt,horn)
            check(g.band.event == .pips,"Control • two pips while patrol chatter is on air reach Control")
        }
        do {
            let g=receiver()
            g.wanted(2,"Vehicle theft")
            var call=g.state.law
            call.elapsed=4;call.grace=0
            call.cops=[Police(p:g.state.pos-g.state.direction*16,yaw:g.state.yaw,speed:34)]
            g.state.speed=45
            for _ in 0..<60 {_=g.paceBackup(&call,dt)}
            check((call.getaway?.pursuitPace ?? 0)>0.9 && call.level==2,"Control • witnessed high speed gives a warning before third unit")
            call.seen=false
            for _ in 0..<160 {_=g.paceBackup(&call,dt)}
            check(call.getaway?.pursuitPace==nil && call.level==2,"Control • no escalation after sight is lost")
            call.seen=true
            for _ in 0..<75 {_=g.paceBackup(&call,dt)}
            g.state.speed=23
            let slower=g.paceBackup(&call,dt)
            check(!slower && call.getaway?.pursuitPace==nil,"Control • braking cancels a call for backup")
            g.state.job=ActiveJob(id:4,time:120,carID:0);g.state.speed=45
            for _ in 0..<160 {_=g.paceBackup(&call,dt)}
            check(call.getaway?.pursuitPace==nil,"Control • story job keeps its own wanted level")
        }
        do {
            let g=Game(c,bank)
            let route=RoadTest.openChannel(g,"newport",7,44,2.1)
            g.state.station=8
            var voices=Set<String>(),who=0,light=0,block=false,third=false
            for _ in 0..<2780 {
                g.step(dt,route.tick(g))
                if let line=g.dispatchLine {voices.insert(line.voice)}
                who=max(who,g.displacedDrivers.count)
                third=third || g.state.law.level==3
                block=block || g.state.law.getaway?.roadblock != nil
                if g.observer != nil {light+=1}
            }
            check(who==1 && third && block && light>=600,"Control • occupied Vesper, motorway backup, real roadblock and Kite")
            check(g.state.escapes==1 && g.state.contacts==0 && g.mode == .street &&
                  route.issue==nil && g.state.law.level==0,"Control • no contact driving straight through Newport’s three-star search")
            check(voices.count==5 && g.state.story?.tape.last?.lines.count==4 &&
                  g.state.policeLog?.heard.contains("saga/1")==true,"Control • all five speakers and the first late conversation in one drive")
        }
        blockFixtures(c,check)
        let all=BandBook.exchanges
        check(all.allSatisfy{cut in
            TapeCut(title:cut.title ?? "Control",lines:cut.captions).valid && !cut.id.isEmpty &&
            cut.lines.allSatisfy{$0.text.count<=75 && !$0.text.contains("\n")}
        },"Control • \(BandBook.allowed.count) original exchanges across \(WeedEvent.allCases.count) events fit the tape box")
        var seen=[String:WeedExchange]()
        check(all.allSatisfy{cut in
            defer {seen[cut.id]=cut}
            return seen[cut.id]==nil || seen[cut.id]==cut
        },"Control • reused ids always refer to the same text and gates")
        var rows=0,valid=true
        for kind in WeedEvent.allCases {
            for j in 0..<200 {
                var situation=WeedSituation()
                let vehicle=Vehicle.allCases[j%Vehicle.allCases.count]
                situation.level=j%3+1;situation.elapsed=Float(j%26)
                if j%4<2 {situation.out.insert(.dandelion)}
                if j%3==0 {situation.out.insert(.thistle)}
                if j%5<3 {situation.out.insert(.kite)}
                if j%7<4 {situation.reported = .car(vehicle.name)}
                else {situation.reported=j%2==0 ? .bicycle:.foot}
                situation.road="A961"
                let a=WeedBank.pick(kind,in:situation,seed:UInt64(j))
                if let a {
                    rows+=1
                    let again=WeedBank.pick(kind,in:situation,seed:UInt64(j))
                    let sky=a.lines.contains(where:{$0.unit == .kite})
                    let atWork=kind != .quiet && kind != .afterHours && kind != .pips
                    valid = valid && a==again && !a.lines.contains{$0.text.contains("[") || $0.text.contains("]")} &&
                      (!sky || (situation.level==3 && situation.elapsed>=1.25 && situation.out.contains(.kite))) &&
                      (!atWork || !a.lines.contains{$0.unit == .dandelion} || situation.out.contains(.dandelion))
                }
            }
        }
        check(rows>2400 && valid,"Control • \(rows) reproducible exchanges respect active units and fill both inserts")
        do {
            let g=receiver()
            g.state.station=0;g.wanted(2,"Vehicle theft")
            tick(g,300)
            check(g.band.serial==0 && g.dispatchLine==nil && g.state.policeLog==nil,"Control • no receiver work or new save data on other stations")
            g.state.station=8;g.band.tune(g)
            g.state.story?.muted=true
            check(!g.band.send(.near,g,g.state.law) && g.dispatchLine==nil,"Control • caption preference suppresses incoming calls")
            g.state.story?.muted=false;g.showBand=false
            check(!g.band.send(.near,g,g.state.law),"Control • hidden HUD cannot mark unheard calls as heard")
            g.showBand=true;g.logCut("Phone",[AirLine("nel","Hi.")])
            check(!g.band.send(.near,g,g.state.law) && g.state.story?.nextLine?.voice=="nel","Control • story keeps the floor during a pursuit")
            g.state.story?.stop()
            let up=g.band.send(.near,g,g.state.law)
            let other=g.band.send(.seen,g,g.state.law)
            check(up && !other && g.dispatchLine != nil && g.band.event == .near,"Control • unimportant chatter cannot interrupt an arrest warning")
            g.state.station=2;g.band.tune(g);tick(g,60)
            check(g.dispatchLine==nil && g.band.exchange==nil,"Control • retuning clears the speaker immediately")
        }
        do {
            let g=receiver()
            var ids=[String]()
            for i in 0..<6 {
                escape(g)
                check(g.state.escapes==i+1 && g.band.event == .gone,"Control • escape \(i+1) ends the live pursuit")
                tick(g,600)
                tick(g,900)
                let got=g.state.policeLog?.heard.subtracting(ids).filter{$0.hasPrefix("saga/")} ?? []
                if let id=got.first {ids.append(id)}
                check(got.count==1 && g.state.story?.tape.count==i+1 && g.state.policeLog?.valid==true,"Control • one after-hours scene per release \(i+1)")
            }
            let programmes=(g.state.story?.tape ?? []).flatMap{$0.lines}
            check(programmes.contains{$0.radioUnit==6 && $0.seconds>=3.7} &&
                  programmes.contains{$0.radioUnit==5 && $0.seconds>=2.7} &&
                  programmes.allSatisfy{$0.radioUnit != nil && $0.validUnit},"Control • playback carries the clicks, the cry and both pairs of notes")
            check(ids==["saga/1","saga/2","saga/3","saga/4","saga/ferry","saga/5"],"Control • a full ride book earns Joss’s ferry interlude before the song")
            check(g.band.send(.pips,g,g.state.law),"Control • the horn gets an answer after Thistle sings")
            tick(g,800)
            check(!g.band.send(.pips,g,g.state.law) && g.state.story?.tape.count==7 && g.state.validStory,"Control • the reply is archived once, regular traffic stays off the tape")
            try bank.save(g.state,nil)
            let h=receiver();h.restore(try bank.load())
            check(h.state.station==8 && h.state.policeLog?.heard==g.state.policeLog?.heard &&
                  h.state.story?.tape==g.state.story?.tape && h.dispatchLine==nil,"Control • cold reload remembers the programme without a phantom transmission")
        }
        do {
            let g=receiver()
            escape(g)
            for _ in 0..<2000 where g.band.event != .afterHours {tick(g,1)}
            check(g.band.event == .afterHours && g.state.policeLog?.heard.contains("saga/1")==false,"Control • a first line does not consume an episode")
            g.state.station=0;g.band.tune(g);tick(g,600)
            try bank.save(g.state,nil)
            let h=receiver();h.restore(try bank.load());h.state.station=8;h.band.tune(h)
            tick(h,1400)
            check(h.state.policeLog?.heard.contains("saga/1")==true && h.state.policeLog?.afterShift==false &&
                  h.state.story?.tape.count==1,"Control • an interrupted story resumes from its first line after save and retune")
            h.state.policeLog?.past=["made/up"]
            check(h.state.policeLog?.valid==false,"Control • unknown dispatch ids rejected")
            h.state.policeLog=BandBook();h.state.policeLog?.heard=["saga/5"]
            check(h.state.policeLog?.valid==false,"Control • impossible episode order rejected")
        }
        do {
            let g=receiver()
            g.wanted(1,"Vehicle theft")
            tick(g,1)
            check(g.band.event == .call && g.dispatchLine?.voice=="nettle","Control • reported theft heard from Nettle")
            g.state.law.report=TracePoint(p:g.state.pos,yaw:g.state.yaw)
            g.state.law.seen=false
            let frozen=g.deskReport(g.state.law)
            g.state.pos=V2(5131,8683)
            g.state.car?.model = .van
            let after=g.deskReport(g.state.law)
            check(after.places==frozen.places && after.reported == .car("Midge GT") && after.jo == .car("Parcel 83"),"Control • no location or vehicle leaks after a hidden switch")
            g.state.busts=1;g.band.finish(g,g.state.law,true)
            check(!g.band.arrest.isEmpty && g.dispatchLine==nil && g.state.policeLog?.afterShift==false,"Control • arrest gets a full exchange with no successful escape reward")
        }
        do {
            var sheet=BandBook()
            for _ in 0..<5 {for _ in 0..<80 {sheet.note(all[0])};sheet.begin()}
            check(sheet.valid && sheet.past.count==256 && sheet.chase.isEmpty,"Control • long road books keep bounded dispatch history")
        }
    }
    private static func blockFixtures(_ c:Catalog,_ check:(Bool,String)->Void) {
        let w=c.world
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/ScannerRoad")))
        let at=w.sample(w.main,w.place("newport",120).s)
        let f=at.f
        let cop=Police(p:at.p,yaw:yawOf(right(f)),speed:0)
        let model=Vehicle.coupe
        func hull()->OBB {OBB(g.state.pos,V2(model.width,model.length),g.state.yaw)}
        func velocity()->V2 {g.state.direction*g.state.speed+right(g.state.direction)*g.state.slide}
        func setup(_ speed:Float,_ angle:Float=0) {
            g.fresh()
            g.state.parked=[]
            let p=at.p-f*((model.length+Vehicle.patrol.width)*0.5-0.16)
            g.enter(Parked(id:0,p:p,yaw:yawOf(f)+angle,model:model,color:model.paint))
            g.state.speed=speed
        }

        setup(1.4,0.18)
        g.state.slide=0.5
        let normal=unit(hull().separate(cop.hull))
        let before=velocity()
        g.roadblockContact(cop,hull())
        let after=velocity()
        check(dot(before,normal) < -0.5 && dot(after,normal) > -0.001 &&
              abs(dot(before-after,right(normal))) < 0.001 && g.state.contacts==0,
              "crawl contact removes inward speed and keeps sliding velocity")
        check(hull().penetration(cop.hull)<0.001,"crawl contact separates the bodies")

        setup(25)
        g.roadblockContact(cop,hull())
        check(g.state.contacts==1 && abs(g.state.integrity-83.25)<0.02 &&
              g.state.speed<2 && hull().penetration(cop.hull)<0.001,
              "a genuine crash still stops, separates and damages the car")
        var worst:Float=0
        for _ in 0..<240 {
            g.damageClock-=1/60
            g.drive(1/60,Control(gas:1))
            g.roadblockContact(cop,hull())
            worst=max(worst,hull().penetration(cop.hull))
        }
        check(g.state.contacts==1 && abs(g.state.integrity-83.25)<0.02 && worst<0.001,
              "four seconds of throttle against the block do not generate new impacts")
        let pinned=g.state.pos
        for _ in 0..<120 {
            g.damageClock-=1/60
            g.drive(1/60,Control(gas:-1))
            g.roadblockContact(cop,hull())
        }
        check(dot(g.state.pos-pinned,f) < -2 && g.state.contacts==1,
              "reversing disengages cleanly")
        for _ in 0..<180 {
            g.damageClock-=1/60
            g.drive(1/60,Control(gas:1))
            g.roadblockContact(cop,hull())
        }
        check(g.state.contacts==2 && g.state.integrity<83.25,
              "separating and returning at speed still causes a new impact")
        func rearPatrol(_ laneOffset:Float) {
            setup(0)
            g.state.pos=at.p
            g.state.car?.p=at.p
            g.wanted(3,"braking fixture")
            g.state.law.spawn=300
            g.state.law.elapsed=12
            let rear=at.p-f*45+right(f)*laneOffset
            g.state.law.cops=[Police(p:rear,yaw:yawOf(f),speed:34)]
        }
        rearPatrol(0)
        g.updateLaw(1/60)
        check(g.state.law.cops[0].speed<33.9,"rear patrol starts braking beyond the old 27m range")
        var clearance=Float.infinity
        for _ in 0..<200 {
            g.updateLaw(1/60)
            clearance=min(clearance,-hull().penetration(g.state.law.cops[0].hull))
        }
        check(clearance > -0.001 && g.state.contacts==0,"patrol stops behind a stationary driver in its lane")
        rearPatrol(3.8)
        g.updateLaw(1/60)
        check(g.state.law.cops[0].speed>34,"a car in the adjacent lane does not trigger rear-bumper braking")
    }
}
