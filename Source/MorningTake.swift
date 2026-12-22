import Foundation
import simd

/// Controller drives used for the opening reel and regressions. The same
/// sequence can run without a drawable or at full presentation quality.
struct MorningTake {
    enum Choice:String,CaseIterable {
        case stood,looked,moved,gone,asleep,hold,skip,ride,late,stowed
        var wiper:Bool {self == .late || self == .stowed}
        var expected:February.Shot {
            switch self {
            case .gone,.ride:return .gone
            case .skip,.late,.stowed:return .stood
            case .hold:return .legs
            default:return .init(rawValue:rawValue)!
            }
        }
    }
    let choice:Choice
    var reload=true
    var saves=0
    var tick=0
    var toBrace=0
    var tookWheel=false
    var seenVan=false
    var boarded=false
    var sawWiper=false
    var pulledOut=false
    var finished=false
    var issue:String?
    init(_ c:Choice){choice=c}
    mutating func check(_ g:Game) {
        let s=g.state
        guard let p=s.morning,let photo=s.february else {issue="missing print or morning";return}
        var errors=[String]()
        if photo.shot != choice.expected {errors.append("got "+photo.shot.rawValue+" instead of "+choice.expected.rawValue)}
        if photo.second==nil || !photo.valid || photo.delivery == .developing {errors.append("unprocessed film")}
        if p.holding || p.waking {errors.append("control not returned")}
        if choice == .hold && !photo.held {errors.append("lost kindness")}
        if choice == .ride && s.ladyCar != p.midge {errors.append("passenger did not join")}
        if choice == .gone && s.ladyCar != nil {errors.append("uninvited passenger")}
        if choice.wiper {
            if !sawWiper || photo.wasWet != true {errors.append("missed the wet photograph")}
            if choice == .late && photo.delivery != .hand {errors.append("no photograph in Jo's hand")}
            if choice == .stowed && (photo.delivery != .album || !tookWheel) {errors.append("wiper print not stashed in album")}
        }
        if choice == .stood {
            if !p.boarding || p.boardingAt>60 {errors.append("late leaving the yard")}
            if (p.attention?.imprint ?? 1)>0.06 {errors.append("missed the comb")}
        }
        if s.contacts>0 || s.law.level>0 {errors.append("impact or charge")}
        if !p.nel || s.story?.heard.contains("intro") != true {errors.append("missed the call")}
        if !boarded || !p.bus.engine {
            errors.append("missed the bus")
            if let walk=g.pipWalk {
                let pose=p.march.frame(on:walk,takingLady:!p.taken)
                print("BLOCK",p.march.time,p.march.waiting,"feet",pose.feet.p,"Jo",s.pos,
                      g.pipMarchObstacles(near:xz(pose.feet.p)).filter{distance($0.hull.p,xz(pose.feet.p))<3.5}.map{($0.hull.p,$0.hull.half)})
            }
        }
        if !seenVan {errors.append("no trailer")}
        if reload && saves != 4 {errors.append("wrong number of resumes")}
        if !errors.isEmpty {issue=errors.joined(separator:", ")}
        finished=true
    }
    mutating func input(_ g:Game)->Control {
        let s=g.state
        guard let p=s.morning else {issue="scene missing";return Control()}
        defer {tick+=1}
        if p.boat.exists {seenVan=true}
        if p.boarding {boarded=true}
        if p.march.waiting,tick%300==0,let route=g.pipWalk {
            let xy=xz(p.march.frame(on:route,takingLady:!p.taken).feet.p)
            print("waiting",p.f,p.march.time,xy,"people",g.people.filter{distance($0.p,xy)<3}.map{$0.p},
                  "traffic",g.traffic.filter{distance($0.p,xy)<4}.map{$0.p})
        }
        if p.f>=86 {check(g);return Control()}
        if tick>7700 {issue="clock stopped";return Control()}
        if reload && ((saves==0 && p.clock>3.36) || (saves==1 && p.f>0.53) ||
                      (saves==2 && p.f>14.4) || (saves==3 && p.f>60.55)) {
            do {
                try g.saves.save(g.state,g.checkpoint,auto:false)
                let saved=try g.saves.load()
                guard saved.run.morning?.clock==p.clock,saved.run.morning?.bus.travel==p.bus.travel,
                      saved.run.morning?.boat.station==p.boat.station,saved.run.morning?.support==p.support,
                      saved.run.february?.shot==s.february?.shot else {
                    issue="lost opening state";return Control()
                }
                g.restore(saved);saves+=1
            } catch {issue="save at "+String(p.clock)+" "+String(describing:error)}
        }
        if p.title {
            if choice == .asleep {return Control()}
            if choice == .skip && tick==2 {g.wakeJo(instant:true)}
            if p.clock>=9.45 {
                if choice == .gone {g.toggleVehicle()}
                else {return Control(gas:1)}
            }
            return Control()
        }
        guard p.handedOver else {return Control()}
        func walk(_ q:V2)->Control {
            let offset=q-s.pos,d=length(offset)
            return Control(movement:d<0.103 ? .zero:unit(offset)*min(1,1.6*d))
        }
        if s.driving {
            if choice == .stowed && !pulledOut {
                // Look back before leaving the bay. Vehicles on the A road have priority.
                if g.traffic.contains(where:{abs($0.p.x+2.4)<1.9 && $0.p.y > -5 && $0.p.y<34}) {
                    return Control(brake:true)
                }
                pulledOut=true
            }
            let onward=s.pos.y<25.5
            // Pull into the left lane, leaving Loveday room on the verge.
            let heading=clamp((-2.80-s.pos.x)*0.21,-0.36,0.36)
            let wheel=clamp(2.6*angle(heading-s.yaw),-0.86,0.86)
            return Control(gas:onward ? 0.48:0,steer:wheel,brake:!onward)
        }
        if choice == .ride && p.elapsed>4.1 && !tookWheel {g.toggleVehicle();tookWheel=true;return Control()}
        if p.f<0 {
            if choice == .hold {
                let near=V2(-7.23,11.17)
                if toBrace==0 {if distance(s.pos,near)>0.18 {return walk(near)};toBrace=1}
                if toBrace==1 {
                    if distance(s.pos,Morning.brace)>0.36 {return walk(Morning.brace)}
                    g.action();toBrace=2
                }
                return Control()
            }
            if choice == .looked {
                if p.elapsed<4 {return walk(Morning.stand-V2(0,0.72))}
                return walk(Morning.stand)
            }
            if choice == .moved && p.f > -3.2 {return walk(V2(-8.52,15.56))}
            if choice == .stood || choice == .skip || choice.wiper {
                if p.elapsed<4 {return walk(Morning.stand+V2(-0.1,0.67))}
                return walk(Morning.stand)
            }
        }
        if choice.wiper && p.f>7 && p.f<47 {
            if p.f<39.1 {return walk(V2(-8.36,18.92))}
            if s.february?.delivery == .wiper && p.f>=37.83 {sawWiper=true}
            let step=V2(-6.94,16.26)
            if distance(step,s.pos)>0.20 {return walk(step)}
            if choice == .late && s.february?.delivery == .wiper {g.action()}
            if choice == .stowed && !tookWheel {g.toggleVehicle();tookWheel=true}
            return Control()
        }
        if p.f>7 && p.f<23 && !p.slid && !p.taken {return walk(PipCar.bay+V2(-1.408,-1.092))}
        if p.f>37.6 && p.f<46 && !p.slid && !p.taken {
            if p.f<39 {return walk(V2(-9.06,14.12))}
            return walk(V2(-9.10,16.06))
        }
        return Control()
    }
}
