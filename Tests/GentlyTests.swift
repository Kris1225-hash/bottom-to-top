import Foundation
import simd

@main enum GentlyTests {
    static let dt:Float=1/60

    struct Checks {
        var count=0,failed=0
        mutating func expect(_ good:Bool,_ label:String) {
            count+=1
            if !good {print("FAIL • "+label);failed+=1}
        }
    }

    private static func run(_ g:inout Gently,_ pilot:inout GentlyPilot,
                            in scene:Gently.Scene=Gently.Scene(),restore:Bool=false)throws->[Gently.Event] {
        var events=[Gently.Event](),last=pilot.stage
        let trace=CommandLine.arguments.contains("--trace")
        var checkpoint=false,shadow:Gently?,changes=0
        for i in 0..<7200 {
            if pilot.finished {break}
            let u=pilot.control(g,dt)
            let r=g.step(dt,u,in:scene)
            if restore && !checkpoint && g.carried != nil && g.lift>0.28 {
                let copy=try JSONEncoder().encode(g)
                let resume=try JSONDecoder().decode(Gently.self,from:copy)
                precondition(resume.valid())
                g=resume;shadow=resume;checkpoint=true
            } else if var twin=shadow,changes<128 {
                let same=twin.step(dt,u,in:scene)
                precondition(same.events==r.events && twin.p==g.p && twin.battery==g.battery && twin.yaw==g.yaw)
                changes+=1;shadow=twin
            }
            if trace && pilot.stage != last {
                print("LEG",i,pilot.stage.rawValue,g.p,g.yaw,g.lift,g.battery,events.suffix(4))
                last=pilot.stage
            }
            if trace && i%120==0 {
                print("TRACE",i,pilot.diagnostic,g.p,g.yaw,g.speed,g.lift,r.hint?.advice as Any)
            }
            events+=r.events
        }
        return events
    }

    private static func nine(_ id:Int,_ c:inout Checks)throws {
        var g=Gently(correct:id),pilot=GentlyPilot(target:id,from:g)
        let events=try run(&g,&pilot,restore:id==4)
        let hits=events.filter{if case .hit=$0 {return true};return false}
        print("TUB",id,"time",pilot.elapsed,"end",pilot.diagnostic,"p",g.p,"heading",g.yaw,
              "charge",g.battery,"hits",hits,"events",events.filter{if case .hit=$0 {return false};return true},
              pilot.issue ?? "")
        c.expect(pilot.stage == .ready && g.parcelLoaded && g.delivered==id,"tub \(id) complete with actual controls")
        c.expect(g.valid() && events.filter{$0 == .picked(id)}.count==1 &&
                 events.filter{$0 == .loaded(id)}.count==1,
                 "tub \(id) physical latch, saved state and one-shot delivery")
        c.expect(g.tubs[id].p==Gently.socket && abs(g.tubs[id].elevation-Gently.bed)<0.0001 &&
                 abs(angle(g.tubs[id].yaw-Gently.tubYaw))<0.0001,"tub \(id) sits flush on the van bed")
        c.expect(pilot.elapsed<120 && g.battery>0.08 && hits.isEmpty,"tub \(id) cleared within two minutes cleanly")
    }

    private static func wrong(_ c:inout Checks)throws {
        var g=Gently(correct:7),pilot=GentlyPilot(target:2,from:g)
        let first=try run(&g,&pilot)
        print("WRONG",pilot.diagnostic,g.p,g.yaw,first)
        c.expect(first.contains(.wrong(2)) && g.carried==2 && !g.solved && pilot.stage == .rejected,
                 "wrong tub stops at rear sill and remains recoverable")
        guard pilot.stage == .rejected else {return}
        var returner=GentlyPilot(returnWrong:2,from:g)
        let back=try run(&g,&returner)
        print("RETURN",returner.diagnostic,g.p,g.yaw,back)
        c.expect(back.contains(.putDown(2)) && g.carried==nil && g.tubs[2].support == .floor &&
                 g.tubs[2].p != Gently.tubPoint(2) && returner.stage == .ready,
                 "drive in reverse, put the wrong tub down and back out cleanly")
        guard returner.stage == .ready else {return}
        var retry=GentlyPilot(target:7,from:g)
        let final=try run(&g,&retry)
        print("RETRY",retry.diagnostic,g.p,g.battery,final)
        c.expect(g.parcelLoaded && final.contains(.loaded(7)) &&
                 g.tubs[2].p != Gently.tubPoint(2),"same attempt can collect the correct tub without reset")
        let parked=g.p
        for _ in 0..<60 {_=g.step(dt,.init(lift:-1))}
        for _ in 0..<90 {_=g.step(dt,.init(throttle:-0.40))}
        c.expect(g.p.x<parked.x-0.69 && g.parcelLoaded && g.tubs[7].p==Gently.socket,
                 "lowered forks reverse clear of the van after transfer")

    }

    private static func wheelsAndPower(_ c:inout Checks) {
        var g=Gently(correct:2),baseline=g.p
        for _ in 0..<32 {_=g.step(dt,.init(throttle:0.27))}
        let d=g.p.x-baseline.x
        c.expect(d>0.22 && abs(g.p.y-baseline.y)<0.0001 &&
            abs(angle(g.wheels.left-d/Gently.frontRadius))<0.003 &&
            abs(angle(g.wheels.right-d/Gently.frontRadius))<0.003 &&
            abs(angle(g.wheels.tail-d/Gently.rearRadius))<0.003,"wheel rolls match actual straight translation")
        let before=g.yaw,roll=g.wheels
        for _ in 0..<67 {_=g.step(dt,.init(throttle:0.30,steering:0.69))}
        c.expect(angle(g.yaw-before)>0.16 && g.wheels.steer<(-0.1) &&
                 abs(angle(g.wheels.left-roll.left))>0.12 && abs(angle(g.wheels.left-g.wheels.right))>0.10,
                 "rear steer swings the proper way, outside front wheel rolls farther")

        var empty=Gently(correct:5,charge:0)
        baseline=empty.p
        var notices=[Gently.Event]()
        for _ in 0..<60 {notices+=empty.step(dt,.init(throttle:1,lift:1)).events}
        c.expect(empty.p==baseline && empty.lift==0 && notices==[.batteryEmpty],
                 "dead truck cannot power drive or raise, with one empty cue")
        for _ in 0..<55 {_=empty.step(dt,.init(push:-0.8))}
        c.expect(empty.p.x<baseline.x-0.29 && empty.wheels.tail<0 &&
                 empty.battery==0,"manual reverse push still turns tyres with a dead battery")
        for _ in 0..<15 {_=empty.step(dt,.init(brake:true))}
        for _ in 0..<60 {_=empty.charge(dt)}
        c.expect(empty.battery>0.061 && empty.canCharge,"working replug at the charger, then power is available")
        baseline=empty.p
        for _ in 0..<25 {_=empty.step(dt,.init(throttle:0.4,lift:0.5))}
        c.expect(empty.p.x>baseline.x+0.12 && empty.lift>0.10,"drive and lift resume after charging")
        let p=empty.p
        for _ in 0..<33 {_=empty.step(dt,.init(throttle:1),in:.init(hold:true))}
        c.expect(empty.p==p && empty.speed==0,"camera hold disables drive cleanly")
    }

    private static func collision(_ c:inout Checks) {
        var g=Gently(correct:0)
        var hits=[Gently.Event]()
        for _ in 0..<440 {
            hits+=g.step(dt,.init(throttle:-1)).events
        }
        c.expect(g.body.p.x-g.body.half.y>=432.993 && g.speed==0 &&
                 hits.contains{if case .hit(.floor,_)=$0 {return true};return false},
                 "reverse body stops at the pedestrian strip, no aisle intrusion")
        let stopped=g.p
        for _ in 0..<80 {_=g.step(dt,.init(throttle:0.4))}
        c.expect(g.p.x>stopped.x+1,"drive away from the obstruction with no hardlock")
        let fixture=Gently.Obstacle(box:OBB(V2(442.95,Gently.spawn.y),V2(0.35,1.4)),low:0,high:0.65)
        let room=Gently.Scene(eastOpen:false,obstacles:[fixture])
        hits=[]
        for _ in 0..<365 {hits+=g.step(dt,.init(throttle:1),in:room).events}
        c.expect(g.forks.penetration(fixture.box)<=0.007 &&
                 hits.contains{if case .hit(.fixture,_)=$0 {return true};return false},
                 "swept fork tips stop at a low fixture")
    }

    private static func shutter(_ c:inout Checks)throws {
        var g=Gently(correct:3),pilot=GentlyPilot(target:3,from:g)
        for _ in 0..<3650 {
            if pilot.stage == .rollIn || pilot.finished {break}
            _=g.step(dt,pilot.control(g,dt))
        }
        let closed=Gently.Scene(eastOpen:false)
        var hits=[Gently.Event]()
        for _ in 0..<125 {hits+=g.step(dt,pilot.control(g,dt),in:closed).events}
        let f=g.direction
        let forkTip=g.p+f*2.054
        c.expect(pilot.stage == .rollIn && g.carried==3 && forkTip.x<454.51 &&
                 hits.contains{if case .hit(.curtain,_)=$0 {return true};return false},
                 "closed roller stops a carried tub and forks at the actual east wall")
        let resume=try run(&g,&pilot)
        c.expect(g.parcelLoaded && resume.contains(.loaded(3)),
                 "opening the shutter lets the same van delivery continue")
    }

    private static func pier(_ c:inout Checks,loaded:Bool=false)throws {
        var g=Gently(correct:8)
        var pilot=loaded ? GentlyPilot(target:8,from:g,toPier:true):GentlyPilot(pierFrom:g)
        let scene=Gently.Scene(southOpen:true,autoRecover:false)
        let events=try run(&g,&pilot,in:scene)
        let p=g.p
        print("PIER",loaded,pilot.diagnostic,p,g.phase,events)
        c.expect(events.filter{$0 == .dockFall}.count==1 && g.phase == .falling,
                 "control-only drive through the south door tips off the authored lip")
        for _ in 0..<110 {_=g.step(dt,.init(throttle:-1,lift:1),in:scene)}
        c.expect(g.phase == .waiting && g.truckY<(-3) && g.pitch<(-0.9),
                 "tipping pose is inspectable, drive controls cannot steer it out of the water")
        if loaded {
            c.expect(g.carried==8 && g.tubs[8].elevation<g.truckY-1.0 &&
                     g.tubs[8].pitch>0.9 && g.tubs[8].scuff>0.21,
                     "carried tub tips on the forks and slides outward in the dock fall")
        }
        let saved=try JSONEncoder().encode(g)
        g=try JSONDecoder().decode(Gently.self,from:saved)
        c.expect(g.valid() && g.recover() == .recovered && g.p==Gently.spawn &&
                 g.correct==8 && g.valid(),"recovery after saving during fall preserves clue and resets the physical layout")
    }

    static func main()throws {
        var c=Checks()
        let args=CommandLine.arguments
        if let flag=args.firstIndex(of:"--tub"),args.indices.contains(flag+1),let id=Int(args[flag+1]),(0..<9).contains(id) {
            try nine(id,&c)
        } else if args.contains("--wrong") {
            try wrong(&c)
        } else if args.contains("--pier") {
            try pier(&c,loaded:args.contains("--loaded"))
        } else {
            for id in 0..<9 {try nine(id,&c)}
            try wrong(&c)
            wheelsAndPower(&c)
            collision(&c)
            try shutter(&c)
            try pier(&c)
            try pier(&c,loaded:true)
        }
        print("Gently \(c.count-c.failed)/\(c.count)")
        exit(c.failed==0 ? 0:1)
    }
}
