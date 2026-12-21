import Foundation
import simd
@main enum SailingTest {
    static func main() {
        let w=Network(),c=Catalog(w)
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/SailSaves",isDirectory:true)))
        var fails=0
        precondition(Set(w.districts.map{$0.id})==Set(["antrim","orkney","scilly"]))
        for plan in w.districts {
            if CommandLine.arguments.contains("--scilly") && plan.id != "scilly" {continue}
            for home in [true,false] {
                var boat=Passage(plan:plan,returning:home)
                for i in 0...360 {
                    boat.elapsed=Float(i)/360*boat.total
                    if boat.rampOpen>0 {precondition(boat.boat==boat.mooring)}
                    if boat.rampOpen<1 {precondition(boat.boarded==1)}
                    if boat.underway>0 {precondition(boat.rampOpen==0)}
                    if boat.berthPhase<0.05 {
                        let id=boat.local ? plan.localPier:plan.port
                        let span=w.linkspans.first{$0.site==id}!
                        precondition(distance(boat.boat-boat.direction*Linkspan.toe,span.center(Linkspan.toe))<0.002)
                    }
                }
            }
            print("PASS",plan.id,"boarding before closure, ramp secured at sea, stern-first docking")
            for back in [false,true] {
                let pilot=RoadTest.fromDock(g,plan,back)
                pilot.onEvent={print($0)}
                g.event={ [weak pilot] in pilot?.note($0)}
                while !pilot.finished && pilot.issue==nil && pilot.frames<55000 {
                    let input=pilot.tick(g)
                    if !pilot.finished && pilot.issue==nil {g.step(1/60,input)}
                }
                if !pilot.crossingPassed(g,plan) {
                    print("FAIL",plan.id,back,pilot.issue ?? "crossing incomplete",g.state.pos,pilot.diagnostic,g.notice)
                    fails+=1
                } else {print("PASS",plan.id,back, g.state.done, g.state.ferries,g.state.cash)}
            }
            g.fresh();g.state.pos=c.site(plan.port).p;g.action()
            precondition(g.mode == .sailing)
            g.action();precondition(w.district(g.state.pos)?.id==plan.id && !g.state.driving)
            g.store();g.fresh();g.load()
            precondition(w.district(g.state.pos)?.id==plan.id && g.state.car==nil)
            g.action();g.action()
            precondition(g.mode == .street && w.district(g.state.pos)==nil && !g.state.driving)
            print("PASS",plan.id,"foot passenger, skip, island save and return")
        }
        g.fresh()
        let unused=Site(id:"other",type:.port,title:"Closed test port",p:c.start,yaw:0,story:-1)
        g.board(unused)
        precondition(g.mode == .street && g.passage==nil && g.notice.contains("closed"))
        print("PASS no service at a port without an installed district")
        if fails>0 {exit(1)}
    }
}
