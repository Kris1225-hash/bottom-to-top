import Foundation
import simd

extension Jobs {
    static func marketTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let bank=SaveBank(URL(fileURLWithPath:"Build/FairJob",isDirectory:true))
        var total=0
        var challenges=Set<[Int]>()
        for hz in [24,30,60,90,120,144] {
            let dt=1/Float(hz)
            for seed in 0...5 {
                var deck=Pressing(seed)
                challenges.insert(deck.order)
                deck.start()
                var deadline=hz*16
                while !deck.resolved && deadline>0 {
                    deck.advance(dt)
                    if deck.selection != deck.target {deck.move(1)}
                    if deck.caught {
                        let mark=Pressing.mark(deck.target)+deck.phase*tau
                        let point=dir(mark)*Pressing.groove[deck.target]
                        let arm=PickupArm.contact(deck.arm)
                        guard abs(angle(yawOf(arm)-yawOf(point)))<=deck.halfWidth*tau+0.001,
                              abs(length(point)-length(arm))<0.005,deck.cue()==true,
                              deck.cue()==nil,deck.valid else {throw JobTestError.fail("groove and pickup")}
                        total+=1
                    }
                    deadline-=1
                }
                guard deck.hits==3 && deck.scratches==0 else {throw JobTestError.fail("unsolved record at \(hz) Hz")}
            }
        }
        check(challenges.count==6 && total==108,"all six cue sequences playable at 24, 30, 60, 90, 120 and 144 Hz")
        let g=Game(c,bank)
        g.automatic=false
        g.state.pos=c.site("toll").p;g.refresh()
        g.action()
        check(g.mode == .brief(1) && !g.marketRoute,"Finn keeps the original departure available by default")
        g.marketRoute=true;g.action()
        check(g.state.law.level==0 && g.goal?.id==Pressing.voss && g.checkpoint != nil && g.state.job?.time==Pressing.duration,"the longer route begins before the alarm")
        func approach(_ stall:Trader){
            g.state.pos=stall.approach;g.refresh();g.action()
        }
        func enter() {approach(.escapement);approach(.recordfair)}
        approach(.recordfair)
        check(!g.state.atDeck && g.state.job?.stage==0,"no taking the acetate before the sleeve")
        g.state.pos=Trader.escapement.seller;g.action()
        check(g.state.job?.stage==0,"the clock cannot be picked up through the counter")
        enter()
        check(g.state.atDeck && g.state.job?.stage==1,"the marked sleeve unlocks the turntable")
        let entry=g.state.pos
        func roll(_ frames:Int) {
            for _ in 0..<frames {g.step(1/60,Control(gas:1,run:true))}
        }
        roll(31)
        if g.state.pressing?.target==g.state.pressing?.selection {g.selectGroove(1);roll(17)}
        for i in 0..<3 {
            g.action();g.action()
            check(g.state.pressing?.scratches==i+1,"drop \(i+1) debounced while the arm recovers")
            roll(55)
        }
        check(distance(g.state.pos,entry)<0.001,"normal movement locked at the record deck")
        if case .failed=g.mode {check(true,"three scratches ruin the master")} else {check(false,"missing scratch failure")}
        g.action()
        check(g.mode == .street && g.state.job?.pressing?.hits==0 && g.state.job?.stage==0 && g.state.law.level==0,"retry preserves the chosen route")
        enter()
        for i in 0..<3 {
            guard let deck=g.state.pressing else {throw JobTestError.fail("missing pressing")}
            g.selectGroove((deck.target-deck.selection+3)%3)
            for _ in 0..<180 where g.state.pressing?.caught != true {roll(1)}
            g.action()
            check(g.state.pressing?.hits==i+1,"cue \(i+1) transfers one cut")
            if i==0 {
                roll(14)
                let saved=g.state.pressing
                try bank.save(g.state,g.checkpoint)
                roll(24)
                g.load()
                check(g.state.pressing==saved && g.state.atDeck && g.state.pressing?.cooldown ?? 0 > 0,"save preserves arm, groove, phase, scratches and recovery")
            }
            if i==1 {
                roll(18);g.toggleVehicle()
                check(!g.state.atDeck && g.state.job?.pressing?.hits==2,"step back from the counter without losing the two cuts")
                g.action()
            }
            roll(58)
        }
        check(!g.state.atDeck && g.state.job?.stage==2 && g.state.job?.bonus==950 && g.state.law.level==2 && g.goal?.id=="safe","three cues trigger a two-car pursuit and one premium")
        roll(105)
        check(!g.state.law.cops.isEmpty,"a patrol responds outside the market")
        g.state.pos=c.site("safe").p;g.action()
        check(g.state.job != nil,"lock-up refuses the hot record")
        g.state.law=Law();g.action()
        check(g.mode == .summary(1,2200) && g.state.cash==2550 && g.state.station==5 && g.state.availableStations==[0,1,2,3,5],"market payout and station unlock, leaving the studio slot alone")
        g.action();g.state.cut=RadioCut()
        try bank.save(g.state,g.checkpoint)
        let earned=try bank.load().run
        check(earned.station==5 && earned.availableStations==Array(0...5),"radio unlock survives a save alongside a custom mix")
        let paid=g.state.cash
        approach(.recordfair)
        check(g.state.practice != nil && g.state.job==nil && g.state.atDeck,"practice deck available in free roam")
        g.toggleVehicle()
        check(g.state.practice==nil && g.state.cash==paid,"leaving practice keeps earnings unchanged")
        var corrupt=earned
        corrupt.practice=Pressing(4);corrupt.practice?.selection=13
        try bank.save(corrupt,nil)
        // The earlier intact archive may be used as a backup by load().
        check((try? bank.load().run.practice)==nil,"reject a bad arm index or fall back to the earlier record")
        var older=Run(c)
        older.revision=8
        older.pos=Coinage.centre
        var stored=older.parked.removeFirst()
        stored.p=Coinage.point(1,-3);older.car=stored;older.pos=stored.p
        older.parked[1].p=Coinage.point(-4,1)
        g.restore(Archive(run:older,checkpoint:nil,saved:Date()))
        check(g.state.car?.id==stored.id && g.state.pos==g.state.car?.p &&
              Coinage.floor.penetration(g.state.car!.box)<0 && Coinage.floor.penetration(g.state.parked[1].box)<0 &&
              g.state.parked[1].box.penetration(g.state.car!.box)<0,"occupied and parked cars from the vacant lot return to separate legal bays")
        older.car=nil;older.pos=Coinage.point(3,3)
        g.restore(Archive(run:older,checkpoint:nil,saved:Date()))
        check(g.state.revision==Run.currentRevision && !Coinage.inside(g.state.pos) &&
              length(c.obstruction(g.state.pos,0.4))<0.001,"an old pedestrian in the hall footprint resumes on the apron")
    }
}
