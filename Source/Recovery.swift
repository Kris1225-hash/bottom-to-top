import Foundation
import simd

extension Vane {
    static let fee=1750, reward=900
    static let dent=PanelWear(backL:54,left:24)
    static let slipText=[
        AirLine("jo","There’s a slip in the box. Carbon copy. This car was crushed two years ago. Bev, it says you crushed it."),
        AirLine("bev","Look above the back wheel, passenger side. Is there a dent shaped like Norfolk?"),
        AirLine("jo","There is, yeah. Did you hear what I said?"),
        AirLine("bev","That’s my sister’s. I did the dent. Our Pam thinks I crushed the rest."),
        AirLine("bev","Fetch us the slip and she can read it. Fetch us the car and she can hear it. Your neck, love. You choose.")
    ]
    static let contract=Contract(id:job,name:title,sender:"BEV / BLACKBIRD SALVAGE",
        brief:"Tail the Vane lorry to its yard. Stay 18 to 110 m back. Walk out with the paperwork, or winch the double off and lose the patrol. Either goes to Bev beside V6. The car pays £900 more.",
        start:start,seconds:282,payment:fee,zone:"BICESTER",tint:0xffb54c,
        receipt:"One plate, two Midges and a signature that isn’t Bev’s.")
}

struct Tail:Codable,Equatable {
    enum Step:Int,Codable {case findRoad,follow,choose,lower,collect,deliver,paper}
    var step=Step.findRoad
    var metres:Float=0
    var speed:Float=0
    var signal:Float=0
    var exposure:Float=0
    var followed:Float=0
    var stationary:Float? // old road books have no stalled-traffic clock
    var pulse:Float=0
    var payout:Float=0
    var locks=0
    var misses=0
    var offRoad:Float=0
    var cue=0
    var diversion=0
    var page:Int?
    var inspected:Bool {cue & 8 != 0}
    var late:Bool {step != .findRoad && step != .follow}
    var unloaded:Bool {step == .collect || step == .deliver}
    var ramp:Float {step == .lower ? ease(0,1.15,payout)*(1-ease(6.04,7.35,payout)):0}
    // Each catch has an independent, looping dial. The player can wait
    // for another swing. Only a bad press counts as a snapped tooth.
    var needle:Float {0.5-0.5*cos(pulse*2.78)}
    var sweet:Float {locks==0 ? 0.68:0.39}
    var inBand:Bool {abs(needle-sweet)<=0.155}
    var stop:Float {locks==0 ? 1.36:locks==1 ? 3.26:7.35}
    var latched:Bool {step == .lower && locks<2 && payout>=stop}
    var travel:Float {ease(1.36,6.03,payout)}
    var goals:[String] {
        switch step {
        case .findRoad:return [Vane.lane]
        case .follow:return [Vane.target]
        case .choose:return [Vane.slip,Vane.winch]
        case .lower:return [Vane.winch]
        case .collect:return [Vane.car]
        case .deliver where diversion<2:return [diversion==0 ? Vane.west:Vane.north,Vane.finish]
        case .paper,.deliver:return [Vane.finish]
        }
    }
    var warning:String? {
        guard step == .follow else {return nil}
        if offRoad>0 {return "Get back in a car"}
        if signal<0 {return "Too close • fall back"}
        if signal>0 {return "Losing them • catch up"}
        return nil
    }
    func task(_ hot:Bool)->String {
        switch step {
        case .findRoad:return "Take a car north past Bicester"
        case .follow:return warning ?? "Stay 18 to 110 m behind the lorry"
        case .choose:return inspected ? "On foot • take the slip or work the winch":"Check the double on foot"
        case .lower:return latched ? "Tap in the green band to release":"Stand clear of the ramps"
        case .collect:return "Get in the duplicate red Midge"
        case .deliver:return hot ? "Lose the patrol in the grid":"Leave the red double at Bev’s drop"
        case .paper:return hot ? "Lose the patrol":"Take the dispatch slip to Bev on foot"
        }
    }
    var valid:Bool {
        guard (0...1400).contains(metres),(0...27).contains(speed),(-1...1).contains(signal),
              (0...1.2).contains(exposure),(0...290).contains(followed),(0...4).contains(pulse),
              (0...7.36).contains(payout),(0...2).contains(locks),(0...2).contains(misses),
              (0...290).contains(offRoad),(0...255).contains(cue),(0...2).contains(diversion) else {return false}
        guard (0...12.1).contains(stationary ?? 0),(step == .follow || signal==0),!late || (speed==0 && followed>=10) else {return false}
        if let page {
            guard step == .choose,!inspected,Vane.slipText.indices.contains(page) else {return false}
        }
        if step == .lower {
            let minimum:Float=locks==2 ? 3.26:locks==1 ? 1.36:0
            return payout>=minimum && payout<=stop+0.0001
        }
        if unloaded {return locks==2 && payout>=7.34}
        return payout==0 && locks==0 && misses==0
    }
}
extension Run {
    var tow:Tail? {job?.tail}
    var doubleCar:Parked? {car?.id==Vane.clone ? car:parked.first(where:{$0.id==Vane.clone})}
    var goodTow:Bool {
        guard let t=tow else {return job?.id != Vane.job && doubleCar==nil}
        guard job?.id==Vane.job,t.valid,trial==nil,!cycling,!aboard,ride==nil,blackbird?.order==nil else {return false}
        if t.page != nil || t.step == .lower {guard !motoring else {return false}}
        let copies=parked.filter{$0.id==Vane.clone}.count+(car?.id==Vane.clone ? 1:0)
        return t.unloaded ? (copies==1 && doubleCar?.model == .hatch && (t.step != .collect || car?.id != Vane.clone)):copies==0
    }
}
extension Game {
    var transporter:TowVehicle? {
        guard let tail=state.tow,tail.step != .findRoad else {return nil}
        return catalog.haul.pose(world,tail.metres)
    }
    func haulingObstacle(_ p:V2,_ radius:Float)->V2 {
        guard let t=state.tow,let truck=transporter else {return .zero}
        let body=truck.body.push(p,radius:radius)
        if t.step != .lower {return body}
        return body+OBB(catalog.haul.at(0,-7.96),V2(2.28,8.82),truck.yaw).push(p+body,radius:radius)
    }
    func startTail(){
        state.job?.tail=Tail()
        nav=NavPath()
        let gate=catalog.site(Vane.start)
        guard !state.driving,!state.parked.contains(where:{distance_squared($0.p,gate.p)<sq(32)}) else {return}
        let bay=world.place("bicester",-6,-7.7)
        if let i=state.parked.firstIndex(where:{$0.id==Vane.pool}) {
            state.parked[i].p=bay.p;state.parked[i].yaw=yawOf(bay.f)
        } else {
            state.parked.append(Parked(id:Vane.pool,p:bay.p,yaw:yawOf(bay.f),model:.coupe,color:0x386674))
        }
    }
    var needsDouble:Bool {
        guard state.tow?.step == .deliver,state.car?.id != Vane.clone,let car=state.doubleCar else {return false}
        return distance_squared(car.p,catalog.site(Vane.finish).p)>=sq(10)
    }
    func tailTarget(_ key:String)->Site? {
        if key==Vane.target,let truck=transporter {
            return Site(id:key,type:.board,title:"Vane Recovery",p:truck.p,yaw:truck.yaw,story:Vane.job)
        }
        if key==Vane.car,let car=state.doubleCar {
            return Site(id:key,type:.board,title:"BT 06 TOP",p:car.p,yaw:car.yaw,story:Vane.job)
        }
        return nil
    }
    func tailApproach(_ site:Site)->Bool {
        guard site.story==Vane.job && site.id != Vane.start else {return true}
        guard let tail=state.tow else {return false}
        switch site.id {
        case Vane.slip,Vane.winch:return tail.step == .choose && distance_squared(site.p,state.pos)<sq(1.87)
        case Vane.finish:return tail.step == .deliver || tail.step == .paper
        default:return false
        }
    }
    var tailHint:(String,String)? {
        guard let t=state.tow else {return nil}
        if t.step == .lower {return t.latched ? ("E","Release in green"):nil}
        if (t.step == .collect || needsDouble),let i=nearbyCar,!state.driving,state.parked[i].id==Vane.clone {return ("F","Drive the double")}
        if t.step == .follow {return nil}
        if let site=closest,site.story==Vane.job {
            if state.driving {return ("F","Get out   /   "+site.title)}
            if t.step == .choose && !t.inspected {return ("E","Inspect the double")}
            if site.id==Vane.finish {return ("E",t.step == .deliver ? "Hand Bev the keys":"Give Bev the dispatch slip")}
            if site.id==Vane.winch {return ("E","Lower the duplicate   /   +£900")}
        }
        return nil
    }
}

extension Game {
    func tailAction()->Bool {
        guard var j=state.job,var t=j.tail else {return false}
        if let page=t.page {
            if page+1<Vane.slipText.count {
                state.job?.tail?.page=page+1
                sound?(.blip)
            } else {finishInspection()}
            return true
        }
        if t.step == .lower {
            guard t.latched else {return true}
            if t.inBand {
                t.locks+=1;t.pulse=0;sound?(.latch)
                say(t.locks==1 ? "First catch open":"Cable loose • step clear",1.2)
            } else if t.misses<2 {
                if t.misses==0 {
                    logCut("Call from the estate",[AirLine("control","Second unit to the recovery yard, please. Neighbours say somebody’s dropped a car.")],interrupt:true)
                }
                t.misses+=1;sound?(.wrong)
                say(t.misses==1 ? "Rattle heard • an extra patrol":"Last chance • wait for green",1.3)
            } else {fail("The winch jammed");return true}
            j.tail=t;state.job=j
            return true
        }
        guard let m=closest,m.story==Vane.job,j.goals.contains(m.id) else {return false}
        guard !state.driving else {say("Step out first");return true}
        if m.id==Vane.finish {
            guard state.law.level==0 else {say("Lose the patrol before you visit Bev");return true}
            if t.step == .deliver {
                guard let car=state.doubleCar,distance(car.p,m.p)<10 else {
                    say("Park the double beside Bev");return true
                }
                j.bonus=Vane.reward
            } else if t.step != .paper {return true}
            complete(j)
            return true
        }
        guard t.step == .choose else {return false}
        guard state.law.level==0 else {say("Lose the patrol first");return true}
        if !t.inspected && (m.id==Vane.slip || m.id==Vane.winch) {
            state.job?.tail?.page=0
            state.velocity = .zero
            logCut("The carbon copy",Vane.slipText,Vane.slipText.count,interrupt:true)
            sound?(.pickup);store(true);return true
        }
        if m.id==Vane.slip {
            t.step = .paper
            logCut("The quiet way",[AirLine("bev","Leave the door how you found it and walk. Nobody in a yard ever runs."),
                                  AirLine("bev","I’m beside V6 now. You can come straight up it.")],interrupt:true)
            say("Dispatch slip   /   Bev at V6")
            sound?(.pickup)
        } else if m.id==Vane.winch {
            let corridor=OBB(catalog.haul.at(0,-7.93),V2(2.42,9.06),yawOf(catalog.haul.f))
            guard !state.parked.contains(where:{corridor.distanceTo($0.p)<$0.model.length*0.53}) else {
                say("Move the car behind the lorry first");return true
            }
            t.step = .lower
            logCut("Winch",[AirLine("bev","Let it down like it’s asleep. If that cable slips they’ll send two cars, not one.")],interrupt:true)
            state.velocity = .zero
            say("E in the green band to release each catch",3.7)
            sound?(.couple)
        } else {return false}
        j.tail=t;j.plan=0;state.job=j;jobChoice=0;nav=NavPath()
        refresh();store(true)
        return true
    }
    func finishInspection() {
        guard var j=state.job,var t=j.tail,t.page != nil else {return}
        t.page=nil;t.cue |= 8
        j.tail=t;state.job=j
        refresh();sound?(.blip);store(true)
    }
    func haulingTrafficLimit(_ car:Traffic,_ look:Float)->Float? {
        guard let t=state.tow,let rig=transporter else {return nil}
        let delta=rig.p-car.p,f=dir(car.yaw)
        let ahead=dot(f,delta),angle=abs(dot(right(f),rig.f))
        guard ahead>0,ahead<look+6,abs(dot(delta,right(f)))<1.26+car.model.width*0.5+2.7*angle else {return nil}
        return Traffic.following(ahead-3.6-car.model.length*0.5,t.speed*dot(f,rig.f),car.speed)
    }
    private func lorryLimit(_ truck:TowVehicle,_ t:Tail)->Float {
        let left=catalog.haul.metres-t.metres
        let f=truck.f
        var speed=min(16.7,sqrt(max(0,left*6.8)))
        if left<52 {speed=min(speed,6.5+10.2*ease(24,51,left))}
        for car in traffic {
            let delta=car.p-truck.p,along=dot(f,delta)
            if along>0 && along<52 && abs(dot(right(f),delta))<1.18+car.model.width*0.5 &&
               dot(dir(car.yaw),f)>0.5 {
                let gap=along-3.60-car.model.length*0.5
                speed=min(speed,Traffic.following(gap,car.speed,t.speed))
            }
        }
        for car in state.parked where abs(car.p.y-truck.p.y)<45 && abs(car.p.x-truck.p.x)<45 {
            let delta=car.p-truck.p,along=dot(f,delta)
            if along>0 && along<46 && abs(dot(right(f),delta))<car.model.width*0.5+1.17 {
                speed=min(speed,Traffic.following(along-3.6-car.model.length*0.5,0,t.speed))
            }
        }
        return speed
    }
    private func followLorry(_ t:inout Tail,_ dt:Float)->Bool {
        let path=catalog.haul
        let old=path.pose(world,t.metres)
        let desired=lorryLimit(old,t)
        t.speed+=clamp(desired-t.speed,-dt*10.5,dt*3.82)
        if t.speed<0.08 && path.metres-t.metres>0.11 {
            let blocked=(t.stationary ?? 0)+dt
            t.stationary=blocked
            if blocked>12 {
                fail("The transporter can’t get through. Restart for a clear run.")
                return false
            }
        } else {t.stationary=nil}
        t.metres=min(path.metres,t.metres+t.speed*dt)
        let truck=path.pose(world,t.metres)
        let delta=state.pos-truck.p,gap=length(delta)
        let near=gap<18 || dot(truck.f,delta)>0
        let risk:Float=gap>110 ? 1:near ? -1:0
        if near && gap<8 {
            let reach=(state.car?.model.length ?? 0.8)*0.5
            if truck.body.distanceTo(state.pos)<max(0.8,reach+0.15) {
                fail("You hit the transporter");return false
            }
        }
        t.offRoad=state.driving ? 0:t.offRoad+dt
        let far=risk>0 || t.offRoad>0
        t.signal=risk
        if risk != 0 || far {
            t.exposure+=dt/(far ? 7:3.4)
        } else {
            t.followed+=dt;t.exposure=max(0,t.exposure-dt*0.56)
        }
        if t.exposure>=1 || gap>245 {
            fail(far ? "You lost the transporter":"Vane’s driver spotted you");return false
        }
        if t.exposure>0.28 && t.cue & 2 == 0 {
            t.cue |= 2
            logCut("On the A421",[AirLine("bev",far ? "You’ve gone quiet. Can you still see him? Close it up.":"If you can read his mudflaps, he can read you. Get something beige in between.")])
        }
        if t.followed>16 && t.cue & 4 == 0 {
            t.cue |= 4
            if state.car?.model == .hatch && state.car?.id==0 {
                logCut("Rear view",[AirLine("bev","You’re tailing a red Midge in a red Midge with the same plate. Give him a bit more room, love.")])
            } else {
                logCut("Rear view",[AirLine("jo","He keeps checking his mirror, and he’s not got the hair for it. I’ll drop back.")])
            }
        }
        if t.metres>=path.metres-0.06 {
            guard t.followed>=10 else {fail("You missed the handover");return false}
            t.metres=path.metres;t.speed=0;t.step = .choose;t.signal=0
            jobChoice=state.job?.reply==1 ? 1:0
            nav=NavPath()
            say("Leave the back clear   /   Approach on foot",4)
            logCut("The lay-by",[AirLine("bev","That’ll be the yard. Leave the back clear and walk over like you’re reading the meter.")],interrupt:true)
            sound?(.scan);emit("followed Vane to the yard")
            return true
        }
        return false
    }
    func advanceTow(_ dt:Float,_ j:inout ActiveJob){
        guard var t=j.tail else {return}
        var save=false
        switch t.step {
        case .findRoad:
            if state.driving && distance_squared(state.pos,catalog.site(Vane.lane).p)<sq(29) {
                let truck=catalog.haul.pose(world,0)
                // Don't materialise the truck over live traffic. Wait for
                // a gap and let it depart with a useful head start.
                if traffic.contains(where:{truck.body.distanceTo($0.p)<$0.model.length*0.59}) {break}
                if state.parked.contains(where:{truck.body.distanceTo($0.p)<$0.model.length*0.59}) {
                    fail("The transporter’s exit is blocked");return
                }
                t.step = .follow;t.speed=5.15
                nav=NavPath();jobChoice=0
                say("Vane Recovery   /   18 to 110 m back")
                emit("following Vane’s carrier")
            }
        case .follow:
            save=followLorry(&t,dt)
            if save {j.plan=jobChoice}
        case .lower:
            if t.latched {t.pulse=(t.pulse+dt).truncatingRemainder(dividingBy:tau/2.78)}
            else {t.payout=min(t.stop,t.payout+dt)}
            if t.locks==2 && t.payout>=t.stop {
                let bay=catalog.haul
                var car=Parked(id:Vane.clone,p:bay.release,yaw:yawOf(bay.f),model:.hatch,color:Vehicle.hatch.paint)
                car.wear=Vane.dent
                state.parked.append(car)
                t.step = .collect
                jobChoice=0;nav=NavPath()
                emit("duplicate on the ground")
                sound?(.uncouple);say("F   /   Take the double",4)
                save=true
            }
        case .paper where state.driving && t.cue & 16 == 0 && state.pos.y>8150:
            t.cue |= 16
            logCut("Second class",[AirLine("bev","She still sends a card at Christmas. Just says ‘Pam.’ No love, no kiss. Second class stamp."),
                                    AirLine("jo","What do you put on hers?"),AirLine("bev","‘Bev.’ I wasn’t going to go first.")])
        case .deliver:
            if state.law.level==0 && t.cue & 32 == 0 {
                t.cue |= 32
                logCut("Just passing",[AirLine("bev","That’s them gone. Does it still smell of wet dog?"),
                                       AirLine("jo","Strongly. Where does she live, your Pam?"),
                                       AirLine("bev","Round the corner from here. I’m always just passing.")])
            } else if state.law.level>0 && t.cue & 64 == 0 && state.law.elapsed>7.4 {
                t.cue |= 64
                logCut("Control",[AirLine("control","Red Midge GT, Bravo Tango zero six, Tango Oscar Papa. Correction. There are two of them.")])
            }
            // The western approach is advice. A clean getaway on another
            // street should never require driving back to an earlier turn.
            if t.diversion<2 && (state.law.level==0 || state.pos.y>8780 || (state.pos.y>8310 && state.pos.x>5300)) {
                t.diversion=2;jobChoice=0;j.plan=0;nav=NavPath()
            } else if t.diversion==0 && state.pos.x<5065 {
                t.diversion=1;nav=NavPath()
            }
            if state.car?.id != Vane.clone {
                guard let second=state.doubleCar,distance(second.p,state.pos)<96 else {
                    fail("You left the double behind");return
                }
            }
        default:break
        }
        j.tail=t;state.job=j
        if save && mode == .street {refresh();store(true)}
    }
}
