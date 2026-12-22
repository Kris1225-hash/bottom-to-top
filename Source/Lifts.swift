import Foundation
import simd

struct LiftBook:Codable {
    var home=[Int]()
    var clean=[Int]()
    var redeemed=0
    var credits:Int {clean.count-redeemed}
    var valid:Bool {
        home.count<=Lift.line.count && clean.count<=home.count && Set(home).count==home.count &&
        Set(clean).count==clean.count && home.allSatisfy{Lift.line.indices.contains($0)} &&
        clean.allSatisfy{home.contains($0)} && (0...clean.count).contains(redeemed)
    }
}

struct LiftRide:Codable {
    enum Phase:String,Codable {case walking,boarding,travelling,alighting,leaving}
    let index:Int
    let carID:Int
    var condition:Float
    var damageBeforeService:Float?
    var phase=Phase.walking
    // Stored from pavement to door in both directions. The body follows
    // each segment by arc length. Saves retain both door and walking pose.
    var path:[V2]
    var metres:Float=0
    var seated:Float=0
    var beat=0
    var distanceDriven:Float=0
    var incident=false
    var returning=false
    var ending=false
    var lift:Lift {Lift.line[index]}
    var skin:Int {lift.skin}
    var stopping:Bool {phase != .travelling}
    var atDoor:Bool {phase == .boarding || phase == .travelling || phase == .alighting}
    var pathLength:Float {
        var total:Float=0
        for (a,b) in zip(path,path.dropFirst()) {total+=distance(a,b)}
        return total
    }
    func point(_ s:Float)->V2 {
        var left=max(0,s)
        for (a,b) in zip(path,path.dropFirst()) {
            let l=distance(a,b)
            if left<=l && l>0.0001 {return lerp(a,b,left/l)}
            left-=l
        }
        return path.last ?? .zero
    }
    var walkYaw:Float {
        let d=point(metres+0.13)-point(metres-0.13)
        return yawOf(phase == .leaving ? -d:d)
    }
    // Keep the damage incurred since pickup, even across multiple repairs.
    // Older road books only contain the initial condition.
    func damage(_ hp:Float)->Float {
        min(100,(damageBeforeService ?? 0)+max(0,condition-hp))
    }
    mutating func repaired(_ old:Float) {
        damageBeforeService=damage(old)
        condition=100
    }
    var valid:Bool {
        guard Lift.line.indices.contains(index), (0...100).contains(condition),
              (0...100).contains(damageBeforeService ?? 0),
              (2...5).contains(path.count),path.allSatisfy({abs($0.x)<50000 && abs($0.y)<50000}),
              (0...32).contains(pathLength),(0...pathLength+0.02).contains(metres),
              (0...1).contains(seated),(0...2).contains(beat),distanceDriven.isFinite,distanceDriven>=0 else {return false}
        if ending && phase != .alighting && phase != .leaving {return false}
        switch phase {
        case .walking,.leaving:return seated==0
        case .travelling:return seated==1
        case .boarding,.alighting:return true
        }
    }
}

extension Run {
    var validRide:Bool {
        guard lifts?.valid != false else {return false}
        guard let ride else {return true}
        guard ride.valid,let car,ride.carID==car.id,Lift.supports(car.model),
              job==nil,trial==nil,blackbird?.order==nil,!aboard,!cycling,
              lifts?.home.contains(ride.index) != true else {return false}
        if ride.stopping {
            guard let foot=ride.path.last, distance_squared(pos,foot)<sq(4.5),abs(speed)<0.4 else {return false}
        }
        return true
    }
    func liftOffered(_ index:Int)->Bool {
        guard Lift.line.indices.contains(index),lifts?.home.contains(index) != true,ride?.index != index else {return false}
        return Lift.line[index].voice != "mags" || story?.ending != nil
    }
    var repairPrice:Int {freeService ? 0:max(10,Int((100-integrity)*1.5))}
    var repairTag:String {freeService ? "VOUCHER":"£"+String(repairPrice)}
    var freeService:Bool {(lifts?.credits ?? 0)>0 && integrity<99.99}
}

extension Game {
    var liftSites:[Site] {
        Lift.line.indices.compactMap {i in
            guard state.liftOffered(i) else {return nil}
            return catalog.site(Lift.line[i].marker)
        }
    }
    var liftGoal:Site? {
        guard let ride=state.ride else {return nil}
        let end=catalog.site(ride.lift.finish)
        return Site(id:end.id,type:.garage,title:ride.lift.name+"  /  "+end.title,p:end.p,yaw:end.yaw,story:-1)
    }
    var waitingLift:Int? {
        guard state.ride==nil,state.job==nil,state.blackbird?.order==nil,state.trial==nil,
              state.law.level==0,!state.aboard,!state.cycling,!state.projecting else {return nil}
        for i in Lift.line.indices where state.liftOffered(i) {
            let m=catalog.site(Lift.line[i].start)
            if distance_squared(m.p,state.pos)<sq(m.radius) {return i}
        }
        return nil
    }
    var atLiftEnd:Bool {
        guard let end=liftGoal else {return false}
        return distance_squared(end.p,state.pos)<sq(end.radius)
    }
    var liftPrompt:(String,String)? {
        if let ride=state.ride {
            if ride.stopping {return nil}
            if state.law.level>0 {return nil}
            if atLiftEnd {return ("B",pipGap>0 ? "One more pip to say goodbye":"Stop and give two pips   /   Home safe")}
            if ride.returning {return ("B","Pull over safely   /   Two pips to let "+ride.lift.name+" out")}
        } else if let i=waitingLift,state.driving,let car=state.car,Lift.supports(car.model) {
            let lift=Lift.line[i]
            return ("B",pipGap>0 ? "One more pip to pick up "+lift.name:
                         "Two pips for "+lift.name+"   /   "+catalog.site(lift.finish).title+"     •     Workshop still open")
        }
        return nil
    }
    func liftSpotFree(_ p:V2,_ radius:Float)->Bool {
        guard !floorHazard(p),catalog.clearForFoot(p,radius),
              length_squared(catalog.countryCollision(p,radius))<0.0001,
              (state.cycleObstacle(p)?.distanceTo(p) ?? 2)>radius else {return false}
        if state.parked.contains(where:{distance_squared(p,$0.p)<49 && $0.box.distanceTo(p)<radius}) {return false}
        if traffic.contains(where:{distance_squared(p,$0.p)<49 && $0.box.distanceTo(p)<radius+0.13}) {return false}
        return true
    }
    // Work in chassis coordinates. If the passenger is on the far side
    // of the car, try both bumpers instead of walking through the body.
    func liftPath(_ start:V2)->[V2]? {
        guard let car=state.car else {return nil}
        let f=dir(state.yaw),r=right(f),p=state.pos
        let hull=OBB(p,V2(car.model.width,car.model.length),state.yaw)
        let wait=Lift.step(car.model)
        func point(_ x:Float,_ z:Float)->V2 {p+r*x+f*z}
        let kerb=point(wait.x,wait.y)
        let door=DoorShape(car.model)
        guard abs(catalog.contactY(kerb)-catalog.contactY(p))<0.30,liftSpotFree(start,0.34),
              hull.distanceTo(start)>0.32 else {return nil}
        for a in 0...6 {
            let theta=Float(a)*1.128/6
            let latch=point(-door.x-sin(theta)*door.swing,door.hinge-cos(theta)*door.swing)
            if !liftSpotFree(latch,0.16) {return nil}
        }
        let x=car.model.width*0.5+0.61,z=car.model.length*0.5+0.72
        var paths=[[start,kerb]]
        for d:Float in [-1,1] {
            let left=point(-x,d*z),right=point(x,d*z)
            paths.append([start,left,kerb])
            paths.append([start,right,left,kerb])
        }
        func cost(_ path:[V2])->Float {
            var total:Float=0,level=catalog.contactY(start)
            for (a,b) in zip(path,path.dropFirst()) {
                let leg=distance(a,b)
                let n=max(1,Int(ceil(leg/0.23)))
                for j in 0...n {
                    let q=lerp(a,b,Float(j)/Float(n))
                    if hull.distanceTo(q)<0.315 || !liftSpotFree(q,0.32) {return .infinity}
                    let floor=catalog.contactY(q)
                    if abs(floor-level)>0.26 {return .infinity}
                    level=floor
                }
                total+=leg
            }
            return total
        }
        var best:[V2]?,minimum:Float=24
        for path in paths {
            let length=cost(path)
            if length<minimum {best=path;minimum=length}
            if path.count==2 && best != nil {break}
        }
        return best
    }

    // Return true when two audible horn edges belong to a particular ride.
    func signalLift()->Bool {
        if let ride=state.ride {
            if !ride.stopping {
                if atLiftEnd || ride.returning {dropLift(atLiftEnd)}
                else {say(ride.lift.name+"’s going to "+catalog.site(ride.lift.finish).title)}
            }
            return true
        }
        guard let i=waitingLift,let car=state.car else {return false}
        guard abs(state.speed)<1.5 else {say("Stop first");return true}
        guard Lift.supports(car.model) else {say("Bring a car or a Parcel 83 for a lift");return true}
        guard transfer==nil else {say("Wait for the door to close");return true}
        let entry=Lift.line[i]
        guard let path=liftPath(catalog.site(entry.start).liftKerb) else {
            say("Clear the passenger door   /   Try the middle of the forecourt");sound?(.wrong);return true
        }
        stopForLift()
        liftFarewell=nil
        state.ride=LiftRide(index:i,carID:car.id,condition:state.integrity,path:path)
        state.pin=nil;state.goal=nil;nav=NavPath()
        logCut("Two pips   /   "+entry.name,[AirLine(entry.voice,entry.ask)],interrupt:true)
        emit("lift accepted • "+entry.name)
        refresh();store(true)
        return true
    }
    private func stopForLift(){
        state.speed=0;state.slide=0;state.velocity = .zero;state.steer=0
        brakeLights=true;flightView=false
    }
    func dropLift(_ home:Bool) {
        guard var rider=state.ride,rider.phase == .travelling,let car=state.car else {return}
        guard state.law.level==0 else {say("Lose the patrol first");return}
        guard !home || atLiftEnd else {return}
        guard abs(state.speed)<1.5 else {say("Pull over before letting "+rider.lift.name+" out");return}
        var choices=[V2]()
        if home {choices.append(catalog.site(rider.lift.finish).liftKerb)}
        else {
            let f=dir(state.yaw)
            let side=right(f),width=car.model.width*0.5
            for gap:Float in [3.8,2.8,1.7,1.27] {
                for along:Float in [-1,1.3] {
                    let p=state.pos-side*(width+gap)+f*along
                    if world.pedestrianEdge(p)>0.34 {choices.append(p)}
                }
            }
        }
        var path:[V2]?
        for p in choices {
            if let route=liftPath(p) {path=route;break}
        }
        guard let path else {
            say(home ? "Give the passenger door room to open":"Stop with the left door beside the pavement")
            sound?(.wrong);return
        }
        rider.phase = .alighting;rider.ending=home;rider.path=path;rider.metres=rider.pathLength
        state.ride=rider;stopForLift()
    }
    func endLiftEarly() {
        guard let ride=state.ride else {return}
        if ride.stopping {say("Let the door close first");return}
        guard state.law.level==0 else {say("Lose the patrol first");return}
        if atLiftEnd {dropLift(true);return}
        state.ride?.returning=true
        dropLift(false)
    }
    func interruptLift() {
        guard let ride=state.ride else {return}
        state.ride=nil;nav=NavPath();liftFarewell=nil
        emit("lift interrupted • "+ride.lift.name)
    }
    func liftStep(_ dt:Float,_ moved:Float) {
        if let away=liftFarewell,distance_squared(away.p,state.pos)>sq(118) {liftFarewell=nil}
        guard var ride=state.ride else {return}
        let item=ride.lift
        let title="Two pips   /   "+item.name
        switch ride.phase {
        case .walking,.leaving:
            let toward=ride.phase == .walking
            let end=ride.pathLength
            let pace:Float=1.82*mix(0.54,1,ease(0.1,0.75,min(ride.metres,end-ride.metres)))
            ride.metres=clamp(ride.metres+dt*(toward ? pace:-pace),0,end)
            if toward && ride.metres>=end {
                ride.phase = .boarding
                sound?(.latch)
            } else if !toward && ride.metres<=0 {
                state.ride=nil;nav=NavPath()
                liftFarewell=(ride.index,ride.path[0],yawOf(state.pos-ride.path[0]))
                if ride.ending {
                    if state.lifts==nil {state.lifts=LiftBook()}
                    state.lifts?.home.append(ride.index)
                    if !ride.incident {
                        state.makeNews("clean")
                        state.lifts?.clean.append(ride.index)
                    }
                    let tail=ride.incident ? "Home safe":"Home safe   /   Free repair earned"
                    say(tail,5);sound?(.success)
                    logCut(title,[AirLine(item.voice,item.goodbye)],interrupt:true)
                    emit("lift home • "+item.name+" • "+tail)
                } else {
                    say("Lift ended   /   Try again at "+catalog.site(item.start).title)
                    emit("lift cancelled • "+item.name)
                }
                pipGap=0;refresh();store(true);return
            }
        case .boarding,.alighting:
            let board=ride.phase == .boarding
            let seconds:Float=state.car?.model == .van ? 1.73:1.48
            ride.seated=sat(ride.seated+dt*(board ? 1:-1)/seconds)
            if (board && ride.seated==1) || (!board && ride.seated==0) {
                sound?(state.car?.model == .van ? .vanDoor:.door)
                ride.phase=board ? .travelling:.leaving
                if board {say("Two pips at "+catalog.site(item.finish).title+"   /   A clean lift earns a repair")}
            }
        case .travelling:
            ride.distanceDriven+=min(5,moved)
            if !ride.incident && (state.law.level>0 || ride.damage(state.integrity)>item.limit) {
                ride.incident=true
                let line=state.law.level>0 ? "Is that for us? I’m staying put till you lose them.":"Easy, Jo. The lift’s free. I’d like to keep my teeth."
                logCut(title,[AirLine(item.voice,line)],interrupt:true)
            }
            if state.law.level==0 && !ride.returning && state.story?.queue.isEmpty != false {
                if ride.beat==0 && ride.distanceDriven>48 {
                    logCut(title,[AirLine(item.voice,item.first),AirLine("jo",item.answer)])
                    ride.beat=1
                } else if ride.beat==1 && ride.distanceDriven>185 {
                    logCut(title,[AirLine(item.voice,item.tell)])
                    ride.beat=2
                }
            }
        }
        state.ride=ride
    }
}
