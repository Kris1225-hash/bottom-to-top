import Foundation
import simd

extension Jobs {
    static func dartsTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        typealias P=OldFerry
        var beds=0
        for n in 1...20 {
            for mult in 1...3 {
                let bed=DartBed(n,mult)
                if Board.read(bed.point)==bed {beds+=1}
            }
        }
        check(beds==60 && Board.read(.zero)==DartBed(25,2) && Board.read(V2(0.012,0))==DartBed(25) &&
              Board.read(V2(.nan,0)).points==0 && Board.read(V2(0.18,0)).points==0,"all 62 scoring beds match the drawn board")
        check(Board.read(Board.at(-0.51*Board.sector,0.168))==DartBed(5,2) &&
              Board.read(Board.at(0.51*Board.sector,0.103))==DartBed(1,3) &&
              Board.read(V2(0,Board.bull))==DartBed(25,2) && Board.read(V2(0,Board.rim))==DartBed(20,2),
              "angles wrap at the 20, including exact ring edges")
        var bad=[Int]()
        for n in 2...170 {
            let out=Board.checkout(n,3)
            if out.isEmpty {if ![169,168,166,165,163,162,159].contains(n) {bad.append(n)}}
            else if out.count>3 || out.last?.closes != true || out.map({$0.points}).reduce(0,+) != n ||
                 !Board.checkout(n,out.count-1).isEmpty {bad.append(n)}
        }
        check(bad.isEmpty && Board.checkout(170,3)==[DartBed(20,3),DartBed(20,3),DartBed(25,2)] &&
              Board.checkout(171,3).isEmpty,"every possible one, two and three dart finish")
        for (n,last) in [(40,20),(40,19),(40,18)] {
            var d=DartLeg(8)
            d.start(false)
            d.opening=n;d.player=n
            d.send(DartBed(20).point);d.hit();d.next()
            d.send(DartBed(last,last==18 ? 2:1).point);d.hit()
            check(d.valid && d.bust && d.player==n && d.visit==0,"a bust at \(last) restores every point lost during this visit")
            d.next()
            check(d.away && d.valid && d.marks.isEmpty && d.previous==0,"Isla gets three darts after a bust")
        }
        var winners=0,slow=0,legal=true
        for seed in 1...128 {
            var d=DartLeg(seed);d.start(false)
            for _ in 0..<256 {
                if d.away {d.isla()} else {d.send(DartBed(0).point)}
                d.hit()
                legal=legal && d.valid
                if d.over {
                    if d.phase == .lost && d.opponent==0 && d.player==301 && Board.read(d.landing).closes {winners+=1}
                    slow=max(slow,d.visits)
                    break
                }
                d.next()
            }
        }
        check(legal && winners==128,"Isla beats a player who always misses across 128 seeds in at most \(slow) visits")
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/OldFerryTest",isDirectory:true)))
        g.automatic=false
        let cash=g.state.cash
        g.state.pos=P.door;g.refresh()
        check(g.closest?.id != P.id && g.streetSite(c.site(P.id)),"the throw line cannot be reached from the street")
        g.state.pos=P.stand;g.state.law.level=1;g.action()
        check(!g.state.atOche,"no match during a pursuit")
        g.state.law.level=0;g.action()
        check(g.closest?.id==P.id && g.state.atOche && g.state.validDarts,"step up to the throwing line")
        g.dartChoice();g.action()
        for _ in 0...2 {
            g.state.darts?.send(DartBed(20,3).point)
            for _ in 0..<94 {g.advanceDarts(1/60,Control())}
        }
        check(g.state.darts?.previous==180 && g.state.cash==cash && g.state.darts?.player==301 && g.state.validDarts,
              "practice gives three more darts and no cash")
        g.toggleVehicle();g.action();g.action()
        var move=Control();move.steer=1;move.gas=1;move.run=true
        g.action()
        for _ in 0..<29 {g.step(1/60,move)}
        let aimed=g.state.darts!.cross
        g.action()
        g.step(1/60,move)
        let partial=g.state.darts
        g.store();g.leaveOche()
        for _ in 0..<36 {g.advanceDarts(1/60,Control())}
        check(!g.state.atOche && g.state.validDarts && g.state.darts?.elapsed==partial?.elapsed &&
              partial?.landing==aimed && partial?.phase == .flight && distance(g.state.pos,P.stand)<0.01,
              "fine aim and release, step back in flight without drifting")
        g.action()
        check(g.state.darts==partial,"resume the same flight and turn")
        g.resetLeg();g.advanceDarts(1/60,Control());g.resetLeg()
        check(g.state.darts==partial,"cancelling a restart keeps the match")
        g.resetLeg();g.action()
        check(g.state.darts?.phase == .invite,"confirmed restart clears the board")
        g.load()
        check(g.state.darts==partial && g.state.validDarts,"manual save restores flight, aim and active side")
        g.resetLeg();g.action()
        let perfect=[DartBed(20,3),DartBed(20,3),DartBed(20,3),DartBed(20,3),DartBed(15,3),DartBed(8,2)]
        for repeatIndex in 0...1 {
            g.action()
            var valid=true
            for bed in perfect {
                for _ in 0..<720 where g.state.darts?.ready != true {
                    g.advanceDarts(1/60,Control())
                    valid=valid && g.state.validDarts
                }
                g.state.darts?.send(bed.point)
                for _ in 0..<14 {
                    g.advanceDarts(1/60,Control())
                    valid=valid && g.state.validDarts
                }
            }
            let amount=cash+301+75*repeatIndex
            check(valid && g.state.darts?.phase == .won && g.state.darts?.throwsMade==6 && g.state.cash==amount &&
                  g.state.bestLeg==6 && g.state.pubWins==repeatIndex+1 && g.state.playedLegs==repeatIndex+1,
                  "perfect checkout \(repeatIndex+1) plays the opponent and pays the right amount once")
            g.store()
            let loaded=try g.saves.load()
            g.restore(loaded)
            for _ in 0..<90 {g.step(1/60,Control())}
            check(g.state.validDarts && g.state.cash==amount,"settled result survives reload with no repeated reward")
            var altered=g.state
            altered.darts?.marks.append(.zero)
            check(!altered.validDarts,"reject excess darts")
            altered=g.state;altered.darts?.landing=V2(.infinity,0)
            check(!altered.validDarts,"reject invalid impact")
            altered=g.state;altered.pos=P.door
            check(!altered.validDarts,"reject an active match outside the pub")
            g.action()
        }
        g.leaveOche()
        check(g.state.darts==nil && g.state.validDarts && g.state.pubWins==2,"the ledger stays after leaving")
    }
}
