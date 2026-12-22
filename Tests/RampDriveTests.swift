import Foundation
import simd

enum RampDriveChecks {
    private struct Result {
        var labels=[MultiStorey.Support]()
        var rows=[String]()
        var ticks=0,nearLock=0,roadYield=0
        var speed:Float=0,cross:Float=0,offset:Float=0,speedMin:Float=100
        var clearance:Float=0.80,step:Float=0,elevationStep:Float=0,slide:Float=0
        var peakSteer:Float=0
        var reloaded=Set<MultiStorey.Flight>()
    }

    static func run(_ c:Catalog,writeTrace:Bool=false,quick:Bool=false,pace:Float=0.88,wet:Float=0,
                    only:Vehicle?=nil)throws {
        let paths=MultiStorey.paths
        let out=URL(fileURLWithPath:"Build/MeridianRegression/Routes",isDirectory:true)
        let telemetry=URL(fileURLWithPath:"Build/MeridianRegression/Telemetry",isDirectory:true)
        let fm=FileManager.default
        try verifySeams()
        try fm.createDirectory(at:out,withIntermediateDirectories:true)
        if writeTrace {try fm.createDirectory(at:telemetry,withIntermediateDirectories:true)}
        var fleet:[Vehicle]=[.hatch,.coupe,.taxi,.patrol,.classic,.cairn]
        if let only {fleet=[only]}
        else if quick {fleet=[.hatch]}
        let suffix=wet != 0 || pace != 0.88 ? String(format:"-wet%.0f-pace%.0f",wet*100,pace*100):""
        var failures=[String]()
        for model in fleet {
            for (route,path) in paths.enumerated() {
                let name="\(model)-\(route)"+suffix
                do {
                    let r=try drive(model,path,index:route,c,out.appendingPathComponent(name),
                                    trace:writeTrace,pace:pace,wet:wet)
                    if writeTrace {
                        try r.rows.joined(separator:"\n").write(to:telemetry.appendingPathComponent(name+".csv"),
                                                                 atomically:true,encoding:.utf8)
                    }
                    let routeText=r.labels.map(\.label).joined(separator:" > ")
                    print(String(format:"PASS • %@ • %@ • %.2fs • top %.1f km/h • max cross %.2f m • min clearance %.2f m • peak steer %.0f%% • near lock %.2fs • min ramp speed %.1f km/h • max lift step %.03f m • gave way %.2fs • reloads %d",
                                 model.name,path.name,Float(r.ticks)/60,r.speed*3.6,r.cross,r.clearance,
                                 r.peakSteer*100,Float(r.nearLock)/60,r.speedMin*3.6,r.elevationStep,
                                 Float(r.roadYield)/60,r.reloaded.count))
                    print("  "+routeText)
                } catch {
                    failures.append("\(model.name) / \(path.name): \(error)")
                    print("FAIL • "+failures.last!)
                }
            }
        }
        if !failures.isEmpty {throw GameError.message("Ramp drive • \(failures.count) of \(fleet.count*paths.count) routes failed")}
        print("PASS • Ramp drive • \(fleet.count*paths.count) courses including live input, packed bays and ramp save/load")
    }

    private static func verifySeams() throws {
        // World-space Float quantization reaches 1.953 mm here. The old
        // 2 mm threshold skipped this point even on dead-centre descents.
        let slip:Float=1/512
        for side:MultiStorey.RampSide in [.east,.west] {
            let direction:Float=side == .east ? 1:-1
            let x=23.05*direction
            for floor in 0..<2 {
                let flight=MultiStorey.Flight(side:side,lower:floor)
                for ascending in [true,false] {
                    let lip:Float=ascending ? -24*direction:0
                    let sign:Float=ascending ? direction:-direction
                    let from=MultiStorey.Pose(p:MultiStorey.at(x,lip-0.0654296875*sign),
                                               support:.deck(floor+(ascending ? 0:1)))
                    let dest=MultiStorey.at(x,lip+slip*sign)
                    let body=MultiStorey.Body.vehicle(width:1.90,length:4.4,height:1.50,yaw:sign>0 ? 0:pi)
                    let moved=MultiStorey.step(from,toward:dest,body:body)
                    guard moved.reached,moved.pose.support == .ramp(flight) else {
                        throw GameError.message("substep landing mismatch at \(side) floor \(floor) ascending \(ascending): \(String(describing:moved.block))")
                    }
                }
            }
        }
        print("PASS • eight ramp mouths accept a 1.953 mm seam crossing")
    }

    private static func drive(_ model:Vehicle,_ path:MultiStorey.Path,index:Int,_ c:Catalog,
                              _ folder:URL,trace:Bool,pace:Float,wet:Float)throws->Result {
        let bank=SaveBank(folder),g=Game(c,bank)
        g.automatic=false
        g.weather = .fixed
        g.state.wet=sat(wet)
        let start=path.points[0]
        g.state.pos=start.p;g.state.yaw=start.yaw
        g.state.car=Parked(id:0,p:start.p,yaw:start.yaw,model:model,color:model.paint)
        g.state.storey=nil;g.state.speed=0;g.state.slide=0;g.state.steer=0
        g.state.parked=MeridianParkingChecks.roster(filled:true)
        guard g.state.parked.count==14 else {throw GameError.message("Meridian should have 14 occupied test bays")}
        let occupied=g.state.parked.map { car in
            MultiStorey.Occupant(pose:.init(p:car.p,support:car.storey ?? .outside),
                                 body:.vehicle(width:car.model.width,length:car.model.length,
                                               height:car.model.height,yaw:car.yaw))
        }
        let dt:Float=1/60
        var r=Result(),pilot=RampPilot(path,pace:pace)
        r.labels=[.outside]
        if trace {
            r.rows=["tick,x,z,height,support,yaw,speed,steer,gas,brake,gear,progress,cross,clearance,saved,yield"]
        }
        let startContacts=g.state.contacts
        while !pilot.finished && r.ticks<7200 {
            let prior=g.state
            let input=pilot.tick(g,dt)
            if pilot.finished {break}
            if pilot.yieldingAtRoad {r.roadYield+=1}
            g.step(dt,input)
            r.ticks+=1
            let s=g.state,storey=s.storey ?? .outside
            let pose=MultiStorey.Pose(p:s.pos,support:storey)
            let old=MultiStorey.Pose(p:prior.pos,support:prior.storey ?? .outside)
            let y=MultiStorey.height(at:pose) ?? MultiStorey.datum
            let wasY=MultiStorey.height(at:old) ?? MultiStorey.datum
            let offset=s.pos-MultiStorey.centre
            r.elevationStep=max(r.elevationStep,abs(y-wasY))
            r.step=max(r.step,length(s.pos-prior.pos))
            r.speed=max(r.speed,s.speed);r.cross=max(r.cross,abs(pilot.crossTrack))
            r.slide=max(r.slide,abs(s.slide))
            r.peakSteer=max(r.peakSteer,abs(input.steer))
            if abs(input.steer)>0.91 {r.nearLock+=1}
            if r.labels.last != storey {r.labels.append(storey)}
            let body=MultiStorey.Body.vehicle(width:model.width,length:model.length,height:model.height,yaw:s.yaw)
            let proof=MultiStorey.step(old,toward:s.pos,body:body,fromYaw:prior.yaw,occupied:occupied)
            if s.contacts != startContacts || !proof.reached || proof.pose.support != storey ||
               s.integrity < 100 || s.speed < -0.03 || r.step>0.34 || abs(y-wasY)>0.055 {
                let traffic=g.traffic.filter{length_squared($0.p-s.pos)<sq(7)}
                    .map{"\($0.p-MultiStorey.centre) at \($0.speed) m/s"}
                throw GameError.message("impact, wrong support or motion at tick \(r.ticks) \(offset) \(storey.label) yaw \(s.yaw) v \(s.speed) steer \(input.steer) progress \(pilot.progress) cross \(pilot.crossTrack), step \(r.step), contacts \(s.contacts-startContacts); nearby traffic \(traffic); proof \(String(describing:proof.block))")
            }
            var saved=false
            if case .ramp(let f)=storey {
                r.speedMin=min(r.speedMin,s.speed)
                let high=y-MultiStorey.level(f.lower)
                if !r.reloaded.contains(f) && (1.2...2.0).contains(high) {
                    try bank.save(s,g.checkpoint)
                    let loaded=try bank.load()
                    guard loaded.run.pos==s.pos,loaded.run.yaw==s.yaw,loaded.run.speed==s.speed,
                          loaded.run.storey==s.storey,loaded.run.parked.map(\.storey)==s.parked.map(\.storey) else {
                        throw GameError.message("road book changed ramp or parked support")
                    }
                    g.restore(loaded)
                    guard g.state.pos==s.pos,g.state.storey==storey,g.state.yaw==s.yaw,
                          g.state.speed==s.speed else {
                        throw GameError.message("live restore moved or reset car on the ramp")
                    }
                    var restarted=RampPilot(path,pace:pace)
                    guard restarted.resume(g.state),abs(restarted.progress-pilot.progress)<0.68 else {
                        throw GameError.message("pilot restored to the wrong projected ramp branch")
                    }
                    pilot=restarted;r.reloaded.insert(f);saved=true
                }
            }
            if r.ticks%9==0 || saved {
                let clear=horizontalClearance(pose,body,occupied)
                r.clearance=min(r.clearance,clear)
                if trace {
                    r.rows.append(String(format:"%d,%.3f,%.3f,%.3f,%@,%.4f,%.3f,%.3f,%.3f,%d,%d,%.3f,%.3f,%.3f,%d,%d",
                                         r.ticks,offset.x,offset.y,y,storey.label,s.yaw,s.speed,input.steer,input.gas,
                                         input.brake ? 1:0,s.gearbox?.gear ?? 0,pilot.progress,pilot.crossTrack,clear,
                                         saved ? 1:0,pilot.yieldingAtRoad ? 1:0))
                }
            }
        }
        guard pilot.finished,r.reloaded.count == (index<2 ? 2:4) else {
            throw GameError.message("did not finish at \(g.state.pos-MultiStorey.centre); \(r.ticks) ticks, \(pilot.progress)/\(pilot.distance) m, cross \(pilot.crossTrack), gear \(g.state.gearbox?.gear ?? 0)")
        }
        guard r.labels==expected(index) else {
            throw GameError.message("unexpected support sequence "+r.labels.map(\.label).joined(separator:" > "))
        }
        return r
    }

    private static func horizontalClearance(_ p:MultiStorey.Pose,_ b:MultiStorey.Body,
                                            _ occupied:[MultiStorey.Occupant])->Float {
        var lo:Float=0,hi:Float=0.80
        for _ in 0..<5 {
            let m=(lo+hi)*0.5
            let padded=MultiStorey.Body.vehicle(width:b.width+2*m,length:b.length+2*m,height:b.height,yaw:b.yaw)
            if MultiStorey.step(p,toward:p.p,body:padded,occupied:occupied).reached {lo=m}
            else {hi=m}
        }
        return lo
    }

    private static func expected(_ path:Int)->[MultiStorey.Support] {
        let east=path%2==0
        let entry:MultiStorey.Portal=east ? .east:.north
        let leave:MultiStorey.Portal=east ? .north:.east
        let lower:MultiStorey.RampSide=east ? .east:.west
        let upper:MultiStorey.RampSide=east ? .west:.east
        var result:[MultiStorey.Support]=[.outside,.apron(entry),.deck(0),.ramp(.init(side:lower,lower:0)),
                                        .deck(1),.ramp(.init(side:upper,lower:1)),.deck(2)]
        if path>=2 {
            result += [.ramp(.init(side:lower,lower:1)),.deck(1),.ramp(.init(side:upper,lower:0)),
                       .deck(0),.apron(leave),.outside]
        }
        return result
    }
}
