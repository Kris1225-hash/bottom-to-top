import Foundation
import simd

enum DemoWheelTests {
    static func run(_ catalog:Catalog)throws {
        let dt:Float=1/60
        var passed=0,total=0
        let wet:Float=CommandLine.arguments.contains("--wet") ? 0.84:0
        let trace=CommandLine.arguments.contains("--trace")
        let reload=CommandLine.arguments.contains("--resume")
        for start in CairnSix.Demonstrator.allCases.reversed() {
            for route in DemoWheel.Route.allCases {
                total+=1
                let name="\(start)-\(route.rawValue)"
                let folder=URL(fileURLWithPath:"Build/DemoWheelQA/\(name)",isDirectory:true)
                let g=Game(catalog,SaveBank(folder))
                g.fresh();g.weather = .fixed;g.state.wet=wet
                g.automatic=false;g.routeEnabled=false;g.crowdClock=900;g.traffic=[];g.people=[]
                let bay=DemoWheel.bay(start)
                let other:CairnSix.Demonstrator=start == .rooftop ? .floor:.rooftop
                let occupiedBay=DemoWheel.bay(other)
                g.state.parked=MultiStorey.stock+[Parked(id:other.rawValue,p:occupiedBay.pose.p,yaw:occupiedBay.yaw,
                                                        model:.cairn,color:0x179b7c,storey:occupiedBay.pose.support)]
                let occupied=g.state.parked.map(\.occupant)
                g.enter(Parked(id:start.rawValue,p:bay.pose.p,yaw:bay.yaw,model:.cairn,color:CairnSix.factoryColour,
                               storey:bay.pose.support))
                g.state.visitor=VisitorPass()
                if route == .v8Jump {g.state.cabJump=CabJump(carID:start.rawValue)}
                var pilot=DemoWheel(start:start,route:route)
                var ticks=0,minimum:Float=1,maxCross:Float=0,top:Float=0,lane:Float=10
                var floorPlan=[bay.pose.support]
                var lastProgress:Float=0,stagnant=0,why=""
                var reloaded=Set<MultiStorey.Support>(),airReload=false
                var rows=["tick,x,z,yaw,speed,slide,progress,cross,steer,gas,support"]
                while !pilot.finished && ticks<7300 && g.mode == .street {
                    let was=g.state,input=pilot.control(was,dt)
                    if pilot.finished {break}
                    g.step(dt,input);ticks+=1
                    let s=g.state,whereNow=s.storey ?? .outside
                    if whereNow != floorPlan.last {floorPlan.append(whereNow)}
                    if case .ramp(let flight)=whereNow {
                        let relative=s.pos-MultiStorey.centre,side:Float=flight.side == .east ? 1:-1
                        if (-18 ... -6).contains(relative.y*side) {lane=min(lane,relative.x*side-23.05)}
                    }
                    top=max(top,s.speed);maxCross=max(maxCross,abs(pilot.crossTrack))
                    if trace && ticks%6==0 {
                        let p=s.pos-MultiStorey.centre
                        rows.append("\(ticks),\(p.x),\(p.y),\(s.yaw),\(s.speed),\(s.slide),\(pilot.progress),\(pilot.crossTrack),\(input.steer),\(input.gas),\(whereNow.label)")
                    }
                    let pace=max(length(V2(s.speed,s.slide)),length(V2(was.speed,was.slide)))
                    if s.contacts != 0 || s.integrity<100 || s.speed < -0.02 || distance(s.pos,was.pos)>dt*(pace+0.80) {
                        why="contact, damage, reversal or discontinuity"
                        break
                    }
                    if whereNow != .outside,s.carrierPose==nil {
                        let pose=MultiStorey.Pose(p:s.pos,support:whereNow)
                        let old=MultiStorey.Pose(p:was.pos,support:was.storey ?? .outside)
                        let body=MultiStorey.Body.vehicle(width:CairnSix.width,length:CairnSix.length,height:CairnSix.height,yaw:s.yaw)
                        let proof=MultiStorey.step(old,toward:s.pos,body:body,fromYaw:was.yaw,occupied:occupied)
                        if !proof.reached || proof.pose.support != whereNow {why="movement left its physical sheet or overlapped stock";break}
                        if ticks%8==0 {
                            var lo:Float=0,hi:Float=1
                            for _ in 0..<5 {
                                let extra=(lo+hi)*0.5
                                let larger=MultiStorey.Body.vehicle(width:CairnSix.width+2*extra,length:CairnSix.length+2*extra,
                                                                    height:CairnSix.height,yaw:s.yaw)
                                if MultiStorey.step(pose,toward:pose.p,body:larger,occupied:occupied).reached {lo=extra}
                                else {hi=extra}
                            }
                            minimum=min(minimum,lo)
                        }
                    }
                    if reload {
                        var pause=false
                        if case .ramp(let flight)=whereNow,
                           let height=MultiStorey.height(at:.init(p:s.pos,support:whereNow)),
                           abs(height-MultiStorey.level(flight.lower)-MultiStorey.rise*0.5)<0.11 {
                            pause=reloaded.insert(whereNow).inserted
                        }
                        let inAir=s.cabJump?.phase == .airborne && (s.cabJump?.flight?.elapsed ?? 0)>0.46
                        if inAir && !airReload {pause=true;airReload=true}
                        if pause {
                            try g.saves.save(s,nil)
                            let saved=try g.saves.load()
                            guard saved.run.pos==s.pos,saved.run.speed==s.speed,saved.run.storey==s.storey else {
                                throw GameError.message("DemoWheel road book altered a physical pose")
                            }
                            g.restore(saved);g.crowdClock=900
                            var resumed=DemoWheel(start:start,route:route)
                            if !resumed.resume(g.state) {why="could not recover the driving line";break}
                            pilot=resumed
                        }
                    }
                    if pilot.progress-lastProgress>0.02 || s.speed>0.35 {stagnant=0;lastProgress=pilot.progress}
                    else {
                        stagnant+=1
                        if stagnant>300 {why="stopped progressing";break}
                    }
                }
                let expectedTicket:VisitorPass.Reach = route == .closeTicket ? .window:.stepOut
                let finish=route == .v8Jump ? g.state.cabJump?.result == .clean &&
                    (31...33).contains(g.state.cabJump?.launchMPH ?? 0) && g.state.pos.x>5896:
                    g.visitorReach == expectedTicket && abs(g.state.speed)<0.29 &&
                    abs(angle(g.state.yaw))<0.16 && distance(g.state.pos,pilot.finish)<0.48
                let low:MultiStorey.Support = .ramp(.init(side:route == .v8Jump ? .east:.west,lower:0))
                let high:MultiStorey.Support = .ramp(.init(side:route == .v8Jump ? .west:.east,lower:1))
                let ending:MultiStorey.Support = .apron(route == .v8Jump ? .east:.north)
                let below:[MultiStorey.Support]=[.deck(1),low,.deck(0),ending]
                let expected=(start == .rooftop ? [.deck(2),high]:[])+below+(route == .v8Jump ? [.outside]:[])
                let archived = !reload || (reloaded.count == (start == .rooftop ? 2:1) && airReload == (route == .v8Jump))
                let okay=pilot.finished && finish && archived && g.state.contacts==0 && why.isEmpty && minimum>0.20 &&
                    floorPlan==expected && (1.5...2.6).contains(lane)
                if okay {passed+=1}
                let relative=g.state.pos-MultiStorey.centre
                let metrics=String(format:"%.2fs, peak %.2f m/s, max cross %.2f m, clearance %.2f m, left lane %.2f m",Float(ticks)*dt,top,maxCross,minimum,lane)
                print("\(okay ? "PASS":"FAIL") • \(name) • \(metrics) • \(relative) yaw \(g.state.yaw) speed \(g.state.speed) contacts \(g.state.contacts) reach \(String(describing:g.visitorReach)) launch \(g.state.cabJump?.launchMPH ?? 0)")
                print("    \(pilot.progress)/\(pilot.distance) m • \(floorPlan.map(\.label).joined(separator:" > ")) • \(why)")
                if trace {
                    try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
                    try rows.joined(separator:"\n").write(to:folder.appendingPathComponent("trace.csv"),atomically:true,encoding:.utf8)
                }
            }
        }
        print("\(passed)/\(total) live Demonstrator wheel routes passed")
        if passed != total {throw GameError.message("Demonstrator driving • \(total-passed) failed")}
    }
}
