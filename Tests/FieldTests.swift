import Foundation
import simd

extension Jobs {
    // State/control boundaries and the road book. The two RoadTest trips
    // in test.sh cover the routes and the actual walks between the stops.
    static func fieldTests(_ c:Catalog,_ fixture:(Int)->Game,_ check:(Bool,String)->Void)throws {
        let tide=c.studios.first{$0.id=="tideStudio"}!
        let south=c.studios.first{$0.id != "tideStudio"}!
        let old=RadioCut(kick:0x1133,snare:0xf03,bass:0xb2,keys:0x1111)
        let g=fixture(10)
        g.state.cut=old;g.state.station=4
        g.action();g.action()
        let start=g.state.pos,cash=g.state.cash
        func visit(_ id:String) {
            g.state.pos=c.site(id).interaction
            g.action()
        }
        func desk(_ studio:BroadcastRoom) {
            g.state.pos=studio.point(-1.2,-0.98)
            g.action()
        }
        func aim(_ iron:Bool,_ adjust:Int=0) {
            for _ in 0..<(iron ? 10:12) {g.fieldInput(iron ? "left":"right")}
            for _ in 0..<(2+adjust) {g.fieldInput(iron ? "up":"down")}
        }
        func roll(_ frames:Int=185) {
            g.fieldInput("space")
            for _ in 0..<frames where g.mode == .field {g.step(1/60,Control())}
        }
        g.state.law.level=1;visit("iron")
        check(g.mode == .street && g.recorder==nil,"wanted player cannot start a take")
        g.state.law=Law();g.state.car=g.state.parked.removeLast()
        visit("iron")
        check(g.mode == .street && g.recorder==nil,"winding house requires getting out of the car")
        g.state.parked.append(g.state.car!);g.state.car=nil
        visit("iron");g.fieldInput("escape")
        check(g.mode == .street && g.state.job?.spoiled==nil,"pack up without taking a shot")
        visit("bronze");aim(false)
        for _ in 0...13 {g.fieldInput("up")}
        check(g.recorder?.gain==12,"gain has an upper stop")
        roll()
        check(g.recorder?.feedback.hasPrefix("Clipped")==true && g.state.job?.spoiled==1 && g.state.job?.bits==0,
              "overloaded input spoils the first take")
        g.fieldInput("escape");visit("iron")
        for _ in 0...33 {g.fieldInput("right");g.fieldInput("down")}
        check(g.recorder?.bearing==13 && g.recorder?.gain==0,"direction and gain stay on their rails")
        roll()
        check(g.recorder?.feedback.hasPrefix("Signal lost")==true && g.state.job?.spoiled==2,
              "signal loss follows clipping across both sites")
        roll()
        if case .failed=g.mode {check(g.recorder==nil && g.state.cash==cash,"third spoiled take ends the contract")}
        else {check(false,"three bad recordings must fail")}
        g.retry()
        check(g.mode == .street && g.state.pos==start && g.state.job?.bits==0 && g.state.job?.spoiled==nil &&
              g.state.job?.bonus==0 && g.state.cut==old,"retry restores the old mix, cash and three chances")
        visit("iron");g.state.job?.time=0.01;roll(1)
        check(g.mode == .failed("Out of time on location") && g.recorder==nil,"recording keeps the job clock running")
        g.retry()
        visit("iron");aim(true);roll(58)
        let progress=g.recorder?.elapsed
        g.fieldInput("space")
        check(progress != nil && progress==g.recorder?.elapsed,"repeat record cannot reset a rolling take")
        for _ in 0..<130 where g.mode == .field {g.step(1/60,Control())}
        let wheel=g.state.job?.iron
        check(g.state.job?.bits==1 && g.state.job?.bonus==180 && (wheel?.count ?? 0)>=3,
              "wheel stroke levels saved into job")
        visit("iron")
        check(g.mode == .street && g.state.job?.bonus==180,"no duplicate take bonus")
        g.store()
        let half=try g.saves.load()
        g.restore(half)
        check(g.goal?.id=="bronze" && g.state.job?.iron==wheel && g.state.job?.bronze==nil && g.state.cut==old,
              "manual save carries the first performance without replacing the radio")
        desk(tide)
        check(g.mode == .street && g.desk==nil,"studio requires both location recordings")
        visit("bronze");aim(false);roll(160)
        g.fieldInput("left");g.fieldInput("left");g.fieldInput("left")
        for _ in 0..<24 where g.mode == .field {g.step(1/60,Control())}
        let chimes=g.state.job?.bronze
        check(g.goal?.id=="tideStudio" && g.state.job?.bonus==245 && (chimes?.count ?? 0)>=2,
              "slightly imperfect second take earns the smaller bonus")
        desk(south)
        check(g.mode == .street && g.desk==nil,"Southwave cannot cut the Tide FM order")
        let ready=Archive(run:g.state,checkpoint:g.checkpoint,saved:Date())
        desk(tide)
        check(g.cuttingIdent && g.desk?.notes.iron==wheel && g.desk?.notes.bronze==chimes,
              "studio loads both saved performances")
        g.state.job?.time=0.01;g.step(1/60,Control())
        check(g.mode == .failed("Missed the broadcast slot") && g.desk==nil && g.state.cut==old,
              "studio clock expires without publishing a draft")
        g.restore(ready);desk(tide)
        for key in ["space","z","return"] {g.deskInput(key)}
        check(g.cuttingIdent && g.desk?.notes.field==true && g.desk?.error.contains("Change")==true,
              "editing only the kick or switching kit cannot meet the brief")
        for key in ["down","x","return"] {g.deskInput(key)}
        check(g.cuttingIdent && g.desk?.error.contains("both")==true && g.state.cash==cash,
              "muting either location source blocks broadcast")
        g.deskInput("escape")
        check(g.state.cut==old && g.state.cash==cash && g.state.job?.bits==3,"discard keeps original broadcast and the takes")
        desk(tide)
        for key in ["down","right","space","return"] {g.deskInput(key)}
        check(g.mode == .summary(10,1895) && g.state.station==4 && g.state.cash==cash+1895 &&
              g.state.cut?.iron==wheel && g.state.cut?.bronze==chimes,
              "existing artist receives the job and two take bonuses without another first broadcast reward")
        g.action();g.store()
        let finished=try g.saves.load()
        g.restore(finished);desk(south)
        g.deskInput("z");g.deskInput("return")
        check(g.mode == .street && g.state.cut?.field != true && g.state.cut?.iron==wheel && g.state.cash==cash+1895,
              "switching to studio drums retains the location kit across saves and studios")
        desk(south);g.deskInput("z");g.deskInput("return")
        check(g.state.cut==finished.run.cut && g.state.cash==cash+1895,"studio can restore the location kit for free")
    }
}
