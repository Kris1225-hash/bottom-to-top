import Foundation
import simd

enum JobTestError:Error {case fail(String)}
@main struct Jobs {
    static func main()throws{
        let w=Network(), c=Catalog(w)
        let bank=SaveBank(URL(fileURLWithPath:"Build/QAProfile",isDirectory:true))
        var failed=0,passes=0
        func check(_ condition:Bool,_ name:String) {
            if !condition {print("FAIL",name);failed+=1}
            else {print("ok    "+name);passes+=1}
        }
        func fixture(_ id:Int)->Game {
            let g=Game(c,bank)
            g.automatic=false
            let p=c.site(contracts[id].start).p
            let s=w.progress(p)
            let frame=w.sample(w.main,s)
            let model:Vehicle = [2,5,6].contains(id) ? .rally:.hatch
            g.state.parked.removeAll{distance_squared($0.p,frame.p)<16}
            g.state.parked.removeAll{$0.id==0}
            let car=Parked(id:0,p:frame.p,yaw:yawOf(frame.f),model:model,color:model.paint)
            g.state.parked.append(car)
            g.state.pos=p
            if id==2 {g.state.pos=frame.p;g.toggleVehicle()}
            g.refresh()
            return g
        }
        for id in contracts.indices {
            let g=fixture(id)
            g.action()
            check(g.mode == .brief(id),"\(id) interaction reaches brief")
            g.action()
            check(g.state.job?.id==id,"\(id) accept")
            let p=g.state.pos, cash=g.state.cash
            g.state.job?.time=0.01;g.step(1/60,Control())
            if case .failed=g.mode {check(true,"\(id) timeout")} else {check(false,"\(id) missing fail")}
            g.retry()
            check(g.mode == .street && g.state.pos==p && g.state.job?.time==contracts[id].seconds && cash==g.state.cash,"\(id) retry restores vehicle, cash, timer and position")
            g.abandon()
            check(g.state.job==nil && g.state.pos==p && g.state.law.level==0,"\(id) abandon returns clean state")
        }
        func run(_ id:Int,_ suffix:String,_ plan:(Game,inout [DriveAction])->Void) {
            let g=fixture(id)
            var log=[String]()
            g.event={log.append($0)}
            let pilot=RoadTest(g,part:"intro")
            var moves=[DriveAction.action,.action]
            if id != 2 {moves += [.walk(V2(repeating:.infinity),2.6),.car]}
            plan(g,&moves)
            pilot.actions=moves
            pilot.onEvent={log.append($0)}
            while !pilot.finished && pilot.issue==nil && pilot.frames<25000 && !g.state.done.contains(id) {
                let input=pilot.tick(g)
                if pilot.issue==nil && !pilot.finished {g.step(1/60,input)}
            }
            let pass=(pilot.issue==nil && g.state.done.contains(id) && g.state.cash>=350+contracts[id].payment)
            check(pass,"\(id) \(suffix) \(Int(pilot.elapsed))s • £\(g.state.cash-350)")
            if !pass {print(log.suffix(48).joined(separator:"\n"),"mode",g.mode,"pos",g.state.pos,"state",g.state.job as Any)}
        }
        func drive(_ t:Trail)->DriveAction {var planned=t;planned.plan();return .drive(planned)}
        func main(_ key:String,_ offset:Float=0)->Float {w.place(key,offset).s}
        func walk(_ id:String)->DriveAction {.walk(c.site(id).p,1.65)}
        for alt in [false,true] {
            run(2,alt ? "forest split":"river split"){g,a in
                var t=Trail("timed run",40)
                let first=w.progress(c.site("dash").p)
                if alt {
                    t.follow(w,first,main("bourne"))
                    let forest=w.branches.first{$0.first=="bourne" && $0.last=="swindon"}!
                    t.roads(w,forest);t.follow(w,main("swindon"),main("vale",77))
                } else {t.follow(w,first,main("vale",77))}
                a+=[drive(t)]
            }
            run(5,alt ? "ridge split":"summit split"){g,a in
                var t=Trail("Eden rescue",32)
                if alt {
                    t.follow(w,w.progress(c.site("passJob").p),main("bowes"))
                    t.roads(w,["bowes","ridge0","ridge1","ridge2","ridge3","ridge4","ridge5","eden"])
                    t.follow(w,main("eden"),main("eden",60))
                } else {t.follow(w,w.progress(c.site("passJob").p),main("eden",60))}
                a+=[drive(t),.car,walk("passDrop"),.action]
            }
        }
        run(6,"quiet mile"){g,a in
            var t=Trail("forest",21.7)
            t.follow(w,w.progress(c.site("listen").p),w.progress(c.site("ridgeLine").p))
            a+=[drive(t),.car,walk("ridgeLine"),.action]
        }
        run(3,"grid west first"){g,a in
            var t=Trail("west",24)
            t.follow(w,main("h8n",55),main("h7s"))
            t.roads(w,["h7s","h7w","v5h7e","v5h7s","v5h7w","v5h7n"])
            t.append(V2(5185,8554))
            a += [drive(t),.car,walk("gridWest"),.action,.walk(V2(repeating:.infinity),2.64),.car]
            t=Trail("east",23)
            t.append(V2(5185,8554));t.append(V2(5185,8600))
            t.roads(w,["v5h6s","v5h6w","v5h6n","v5h6e","h6w","h6n","h6e","v7h6w","v7h6n"])
            t.append(V2(5665,8771))
            a += [drive(t),.car,walk("gridEast"),.action,.walk(V2(repeating:.infinity),2.64),.car]
            t=Trail("finish",23);t.append(V2(5665,8771));t.append(V2(5665,8810))
            t.roads(w,["v7h5s","v7h5w","h5e","h5s","h5w","h5n"])
            t.follow(w,main("h5n"),main("h4n",55));a += [drive(t),.car,walk("gridFinish"),.action]
        }
        run(4,"foundry theft"){g,a in
            var t=Trail("forge",19)
            t.follow(w,main("sheffieldn",66),main("don"))
            t.roads(w,["don","work0"])
            a += [drive(t),.car,walk("yardKey"),.action,.walk(c.vehicles[c.theftID].p,2.7),.car]
            t=Trail("breakers",49)
            t.append(c.vehicles[c.theftID].p)
            t.append(V2(4745,13538));t.append(V2(4840,13531))
            t.follow(w,main("don"),main("leeds",81))
            t.append(c.site("buyer").p)
            a += [drive(t),.action]
        }
        let temp=fixture(1)
        temp.action();temp.action()
        temp.state.speed=6
        temp.state.cash=801
        temp.store()
        let next=Game(c,bank)
        next.load()
        check(next.state.job?.id==1 && next.state.law.level==1 && next.state.cash==801 && next.checkpoint != nil,"load with wanted level and checkpoint")
        next.retry()
        check(next.state.cash==350 && next.state.job?.time==contracts[1].seconds,"retry after load")
        next.abandon();next.store()
        try Data("{".utf8).write(to:bank.manual)
        next.load()
        check(next.state.cash==801,"recover readable backup on invalid primary")
        print("\(passes) passed • \(failed) failed")
        if failed != 0 {exit(1)}
    }
}
