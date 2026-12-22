import Foundation
import simd

enum DayOutChecks {
    static func run(_ c:Catalog)throws {
        let root=URL(fileURLWithPath:"Build/DayOutQA-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:root)}
        let args=CommandLine.arguments.dropFirst().compactMap(Int.init)
        let onlyFerry=CommandLine.arguments.contains("--ferries")
        var count=0,failed=0
        func check(_ ok:Bool,_ message:String) {
            count+=1
            print(ok ? "ok  ":"FAIL",message)
            if !ok {failed+=1}
        }

        func replay(_ g:Game,_ actions:[DriveAction],_ limit:Int=1600)->Bool {
            let trace=RoadTest(g,part:"intro")
            trace.actions=actions
            while !trace.finished && trace.issue==nil && trace.frames<limit {
                let control=trace.tick(g)
                if trace.issue==nil && !trace.finished {g.step(1/60,control)}
            }
            if !trace.finished || trace.issue != nil {
                print("  replay",trace.issue ?? trace.diagnostic,"pose",g.state.pos,"notice",g.notice)
            }
            return trace.finished && trace.issue==nil
        }

        func drive(_ g:Game,to target:V2,within radius:Float,maxSpeed:Float=4.6,rolling:Bool=false)->Bool {
            guard g.state.driving else {return false}
            for _ in 0..<1500 {
                let d=distance(g.state.pos,target)
                let aligned=angle(yawOf(target-g.state.pos)-g.state.yaw)
                if rolling && g.world.edgeDistance(g.state.pos) < -0.85 && g.state.speed>=5 {return true}
                if d<=radius {
                    for _ in 0..<180 {
                        if abs(g.state.speed)<0.62 {break}
                        g.step(1/60,Control(brake:true))
                    }
                    return distance(g.state.pos,target)<radius+1.7 && g.state.driving
                }
                let desired=min(maxSpeed,max(1.2,d*(rolling ? 1.18:0.8)))
                let pedal=clamp((desired-g.state.speed)*0.57,-1,rolling ? 0.95:0.85)
                if g.mode != .street || abs(aligned)>pi*0.69 {break}
                g.step(1/60,Control(gas:pedal,steer:clamp(aligned*1.28,-1,1)))
            }
            print("  drive failed",g.state.pos,"wanted",target,"speed",g.state.speed,
                  "yaw",g.state.yaw,"distance",distance(g.state.pos,target),"notice",g.notice)
            return false
        }

        func boardCar(_ g:Game,_ id:Int,_ label:String)->Bool {
            guard let car=g.state.parked.first(where:{$0.id==id}) else {return false}
            if let i=g.nearbyCar,g.state.parked[i].id==id {
                g.toggleVehicle()
                if g.state.car?.id==id {return true}
            }
            let f=dir(car.yaw),r=right(f)
            let candidates=[car.p+r*(car.model.width*0.5+0.58),car.p-r*(car.model.width*0.5+0.58),
                            car.p-f*(car.model.length*0.5+0.72),car.p+f*(car.model.length*0.5+0.72)]
            for p in candidates.sorted(by:{distance_squared(g.state.pos,$0)<distance_squared(g.state.pos,$1)}) {
                if g.floorHazard(p) || !c.clearForFoot(p,0.42) ||
                    g.state.parked.contains(where:{$0.box.distanceTo(p)<0.46}) {continue}
                if replay(g,[.walk(p,0.60)]),let i=g.nearbyCar,g.state.parked[i].id==id {
                    g.toggleVehicle()
                    if g.state.car?.id==id {return true}
                }
            }
            print("  board failed",label,"car",car.p,"foot",g.state.pos,g.notice)
            return false
        }

        func driveToRoad(_ g:Game,rolling:Bool=false)->Bool {
            guard let car=g.state.car else {return false}
            let h=g.world.nearest(car.p,extended:true)
            guard h.id>=0 else {return false}
            let road=g.world.roads[h.id]
            let forward=dot(h.f,dir(car.yaw))>=0
            let lead:Float=rolling ? 30:14
            let q=road.sample(clamp(h.along+(forward ? lead:-lead),0,road.meters))
            let target=q.p+right(q.f)*(forward ? -road.style.lane:road.style.lane)
            return drive(g,to:target,within:2.0,maxSpeed:rolling ? 13:4.6,rolling:rolling) &&
                g.world.edgeDistance(g.state.pos)<0.55
        }

        let seeded=Dictionary(uniqueKeysWithValues:c.initialFleet.map{($0.id,$0)})
        let startCars:[Int:Int]=[0:0,1:4,2:46,3:0,4:0,5:0,6:0,7:0,8:0,9:0,10:0,11:68,12:0,16:0]
        for contract in contracts where !onlyFerry && (args.isEmpty || args.contains(contract.id)) {
            let id=contract.id
            let name="\(id) \(contract.name)"
            check(DayTicket.available(id,c),name+" is available from the installed map")
            guard DayTicket.available(id,c) else {continue}
            let bank=SaveBank(root.appendingPathComponent(String(id)))
            let g=Game(c,bank);g.automatic=true
            g.routeEnabled=false;g.weather = .fixed;g.overrideHour=3
            g.state.cash=1600;g.state.done=[0,7,18];g.state.maxZ=31000;g.state.firstCar=true
            g.state.job=ActiveJob(id:0,time:3);g.checkpoint=g.state
            g.dayOut(id)
            let origin=g.state
            check(g.mode == .street && g.state.job==nil && g.checkpoint==nil &&
                  !g.state.motoring && !g.state.firstCar && g.state.cash==350 && g.state.done.isEmpty &&
                  g.state.story==nil && g.state.ferries.isEmpty && g.state.maxZ==0 &&
                  g.routeEnabled && g.weather == .fronts && g.overrideHour==nil &&
                  g.goal?.id==contract.start,name+" opens on foot with a fresh guided road book")
            let safe=c.clearForFoot(origin.pos,0.44) && !g.floorHazard(origin.pos) &&
                length_squared(c.countryCollision(origin.pos,0.44))<0.0004 &&
                !g.state.parked.contains{$0.box.distanceTo(origin.pos)<0.54}
            check(safe,name+" stand clears terrain, walls and parking")
            let preserved=origin.parked.count==seeded.count && origin.parked.allSatisfy { car in
                if car.id==c.carID {return true}
                guard let before=seeded[car.id] else {return false}
                return car.p==before.p && car.yaw==before.yaw && car.model==before.model &&
                       car.color==before.color && car.hp==before.hp && car.rim==before.rim && car.wear==before.wear
            }
            check(preserved,name+" preserves all ordinary parking and vehicle IDs")
            g.store()
            g.store(true)
            let manual=try bank.load(),auto=try bank.load(auto:true)
            check(manual.run.pos==origin.pos && auto.run.pos==origin.pos &&
                  manual.run.goal==contract.start && auto.run.goal==contract.start &&
                  manual.run.rain==origin.rain && auto.run.hours==origin.hours &&
                  manual.checkpoint==nil && auto.run.job==nil,
                  name+" fresh manual and auto archives load with the correct contact and weather")
            g.restore(manual)
            if id==2 || id==11 {
                g.action()
                check(g.mode == .street && g.state.job==nil,
                      name+" keeps the sprint on-foot restriction")
                let boarded=boardCar(g,startCars[id]!,name)
                let m=c.site(contract.start)
                let target=m.p-dir(m.yaw)*(id==11 ? 1.4:0.7)
                let madeLine=boarded && drive(g,to:target,within:1.5)
                check(madeLine && g.state.contacts==0,name+" drives to the start line from the stock parked car")
            } else {
                // Approach Joss and other contacts using enough real walking
                // input to verify the feet are neither pinned nor on a ledge.
                let contact=c.site(contract.start)
                let delta=contact.p-g.state.pos
                let mark=g.state.pos+unit(delta)*min(0.45,length(delta)*0.42)
                let approached=replay(g,[.walk(mark,0.15)],180)
                check(approached && distance(origin.pos,g.state.pos)>0.18 && g.closest?.id==contract.start,
                      name+" can walk up to the contact without losing its interaction")
            }
            let meeting=g.state
            g.action()
            check(g.mode == .brief(id),name+" opens the ordinary brief")
            g.action()
            check(g.state.job?.id==id && g.mode == .street && g.checkpoint?.pos==meeting.pos,
                  name+" accepts through the normal mission action")
            guard g.state.job?.id==id else {
                print("  acceptance",g.mode,g.state.pos,g.notice)
                continue
            }
            // Some chance interactions auto-store on accepting. Verify both
            // named files independently, then compare retry and abandon.
            g.store()
            let active=try bank.load(),activeAuto=try bank.load(auto:true)
            check(active.run.job?.id==id && activeAuto.run.job?.id==id &&
                  active.checkpoint?.pos==meeting.pos && activeAuto.checkpoint?.pos==meeting.pos,
                  name+" accepted manual and auto archives pass SaveBank validation")
            let continueGame=Game(c,bank)
            continueGame.restore(active)
            continueGame.fail("Day ticket interruption")
            continueGame.action()
            check(continueGame.mode == .street && continueGame.state.job?.id==id &&
                  continueGame.checkpoint?.pos==meeting.pos &&
                  continueGame.state.job?.time==contracts[id].seconds,
                  name+" retries the job from its real check-in")
            continueGame.abandon()
            let lastAuto=try bank.load(auto:true)
            check(continueGame.state.pos==meeting.pos && continueGame.state.goal==meeting.goal &&
                  continueGame.state.job==nil && continueGame.state.law.level==0 &&
                  continueGame.state.cash==meeting.cash && continueGame.checkpoint==nil &&
                  lastAuto.run.job==nil && lastAuto.run.pos==meeting.pos,
                  name+" abandons to the check-in and autosaves the clean state")

            if id != 2,id != 11,let idCar=startCars[id] {
                // Take a moment to read the escape instruction while the
                // patrol enters the scene. Then merge behind its first pass.
                if id==1 {for _ in 0..<90 {g.step(1/60,Control())}}
                let board=boardCar(g,idCar,name)
                check(board,name+" can reach and board its starter after acceptance")
                if board {
                    var contacts=[String]()
                    g.event={contacts.append($0)}
                    let road=driveToRoad(g,rolling:id==1)
                    let activePursuit=id != 1 || (g.state.law.level==1 && !g.state.law.cops.isEmpty)
                    check(road && g.state.contacts==0 && activePursuit,name+" leaves parking and reaches the carriageway")
                    if id==1 && road && g.state.contacts==0 && activePursuit {
                        print("  A39 north at",g.state.pos,"speed",g.state.speed,"patrol cars",g.state.law.cops.count)
                    }
                    if !road || g.state.contacts != 0 || !activePursuit {
                        print("  road approach",g.state.pos,"edge",g.world.edgeDistance(g.state.pos),
                              "contacts",g.state.contacts,"integrity",g.state.integrity,"law",g.state.law.level,g.notice)
                        print(contacts.suffix(6).joined(separator:"\n"))
                    }
                }
            }
            if id==14,let rack=g.state.bike?.stand {
                let approaches=[rack+V2(-0.8,0.4),rack+V2(0.8,0.4),rack+V2(0,-0.8)]
                let mount=approaches.first{
                    c.clearForFoot($0,0.43) && !g.floorHazard($0)
                }
                let reached=mount.map{replay(g,[.walk($0,0.48)],900)} ?? false
                g.toggleVehicle()
                check(reached && g.state.cycling,"Freehub ticket reaches and mounts the real Plover from its rack")
            }
            if id==15,let bus=g.state.job?.carID {
                let aboard=boardCar(g,bus,"Wren at River Street")
                check(aboard && g.state.shift != nil && g.state.job?.stage==1,
                      "Clocking off ticket reaches and boards the held service bus")
            }
            if id==18 {
                let aboard=boardCar(g,Platers.loanID,"Senga's loan Midge")
                if aboard {
                    let point=g.state.pos
                    for _ in 0..<270 {g.step(1/60,Control(gas:-0.62))}
                    let travelled=distance(g.state.pos,point)
                    let open=g.state.boxOffice?.stage == .yard && g.state.driving && travelled>3 && g.state.contacts==0
                    check(open,"Box office ticket reaches and reverses the loan Midge through its open bay")
                    if !open {print("  loan reversed",travelled,"speed",g.state.speed,"contacts",g.state.contacts,g.notice)}
                } else {check(false,"Box office ticket reaches its loan car")}
            }
            if id==13,let j=c.world.jetty(.hugh) {
                let walk=replay(g,[.walk(j.world(-3.3),0.32),.walk(j.world(-0.55),0.36)],900)
                g.toggleVehicle()
                let sailed=walk && g.state.helm?.start == .hugh
                let before=g.state.pos
                if sailed {for _ in 0..<150 {g.step(1/60,Control(gas:0.36))}}
                let out=try? {()throws->Archive in g.store();return try bank.load()}()
                check(sailed && g.state.aboard && distance(g.state.pos,before)>1 &&
                      out?.run.helm?.start == .hugh && out?.run.job?.id==Sounding.job,
                      name+" walks down the pontoon, casts off, moves under power and saves afloat")
            }
        }
        if args.isEmpty && !onlyFerry {
            let primary=SaveBank(root.appendingPathComponent("main sentinel"))
            let ticket=SaveBank(root.appendingPathComponent("ticket sentinel"))
            var initial=Run(c)
            initial.cash=6789
            try primary.save(initial,nil)
            try primary.save(initial,nil,auto:true)
            let core=Game(c,ticket)
            core.automatic=false
            core.dayOut(9)
            check(!core.automatic && !FileManager.default.fileExists(atPath:ticket.manual.path) &&
                  !FileManager.default.fileExists(atPath:ticket.autosave.path),
                  "starting a ticket respects disabled autosave and does not create a save")
            let position=core.state.pos
            core.dayOut(-1);core.dayOut(100)
            check(core.state.pos==position && core.state.goal==contracts[9].start,
                  "invalid ticket indices are safe no-ops")
            core.store()
            let original=try primary.load(),originalAuto=try primary.load(auto:true),separate=try ticket.load()
            check(original.run.cash==6789 && originalAuto.run.cash==6789 && original.run.pos==initial.pos &&
                  separate.run.cash==350 && separate.run.pos==position,
                  "ticket manual save never alters the independent main manual or auto archives")
        }
        if onlyFerry || args.isEmpty {try DayOutFerryChecks.run(c,root,check)}
        print("\(count) checks, \(failed) failed")
        if failed>0 {exit(1)}
    }
}
