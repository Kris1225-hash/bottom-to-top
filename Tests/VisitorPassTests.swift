import Foundation
import simd

enum VisitorPassTests {
    static func run(_ map:Catalog)throws {
        typealias V=VisitorPass
        let dt:Float=1/60
        var failures=0,total=0
        func check(_ okay:Bool,_ description:String) {
            total+=1
            if !okay {failures+=1}
            print((okay ? "ok    ":"FAIL  ")+description)
        }
        let folder=URL(fileURLWithPath:"Build/VisitorFixture",isDirectory:true)
        let bank=SaveBank(folder)
        let g=Game(map,bank)
        var events=[String]()
        func reset(_ p:V2,_ yaw:Float,_ car:Vehicle = .cairn,chair:Bool=false,active:Bool=true,_ support:MultiStorey.Support?=nil) {
            g.fresh();g.automatic=false;g.routeEnabled=false;g.crowdClock=900
            g.traffic=[];g.people=[]
            let id=car == .hatch ? V.loanID:9797
            g.enter(Parked(id:id,p:p,yaw:yaw,model:car,color:0x32a895,storey:support ?? MultiStorey.approach(p)))
            g.state.visitor=active ? V():nil
            if chair {g.state.visitor?.chair = .strapped}
            events.removeAll();g.event={events.append($0)}
        }
        func steps(_ time:Float,_ input:Control,_ done:()->Bool={false}) {
            for _ in 0..<Int(time*60) where !done() && g.mode == .street {g.step(dt,input)}
        }

        check(abs(V.ticket.x-5799.01)<0.01 && abs(V.ticket.y-8594.12)<0.01,
              "the slot faces the northbound left lane at the surveyed position")
        check(map.clearForFoot(V.dismount,0.37) && MultiStorey.apron(.north).contains(V.dismount) &&
              V.terminal.distanceTo(V.dismount)>0.39,"Imogen can stand behind the machine and clear its plinth")
        check(V.bases.allSatisfy { b in MultiStorey.apron(.north).contains(b.p) &&
               MultiStorey.solids.allSatisfy{$0.shape.penetration(b)<0 || $0.base>MultiStorey.datum+1.4} },
              "the posts and pay station stay off H6, outside the parked bays and the original concrete")
        for arm in V.Arm.allCases {
            let station=V.station(arm),at=station.hinge+V2(station.direction*1.78,0)
            let hull=OBB(at,V2(CairnSix.width,CairnSix.length))
            let lowered=V.horizontal(arm,0,top:station.ground+CairnSix.height)
            let lifted=V.horizontal(arm,V.raisedAngle,top:station.ground+Vehicle.van.height)
            check((lowered?.penetration(hull) ?? -1)>0.1 && (lifted?.penetration(hull) ?? 1)<0,
                  "\(arm.rawValue) arm reaches the wheel lane when shut and clears a taller van when raised")
        }

        reset(V.idealStop,0)
        check(g.visitorReach == .window && g.state.visitor?.exit.hold==0,"a normal stop reaches the slot through the left window")
        reset(MultiStorey.at(-1.62,37.35),0)
        check(g.visitorReach == .stepOut,"a wide stop needs Imogen to get out")
        reset(MultiStorey.at(-1.62,34.05),0)
        check(g.visitorReach == .tooFar,"a stop too far away still returns the repositioning case")
        reset(V.idealStop,pi)
        check(g.visitorReach == nil,"an inbound stop cannot use the outbound slot")
        reset(V.idealStop,0)
        g.state.speed=0.47
        check(g.visitorReach == nil,"the request waits for the driver to stop")
        let threshold=V.ticket+V2(0.98,-0.23 * -1)
        for (metres,expected) in [(Float(0.798),V.Reach.window),(0.802,.stepOut),(2.995,.stepOut),(3.005,.tooFar)] {
            let p=threshold+V2(metres,0)
            let near=V.reach(p:p,yaw:0,model:.cairn,speed:0,slide:0,support:.apron(.north))
            check(near==expected,"passenger reach discriminates \(metres) metres at the documented thresholds")
        }

        reset(V.idealStop,0)
        steps(4,Control(gas:0.26))
        let blocked=g.state.pos.y
        check(blocked<V.outbound.hinge.y-2.33 && blocked>V.outbound.hinge.y-2.65 &&
              abs(g.state.speed)<0.01 && g.state.contacts==0 && g.state.visitor?.exit.broken==false,
              "a slow bonnet reaches the lowered arm and waits without damage")
        steps(2,Control(gas:-0.32))
        check(g.state.pos.y<blocked-1.25 && g.state.contacts==0,"ordinary reverse releases a bonnet resting on the arm")
        g.state.visitor?.openExit(3)
        steps(5,Control(gas:0.46)){g.state.pos.y>V.outbound.hinge.y+5}
        check(g.state.pos.y>V.outbound.hinge.y+5 && g.state.contacts==0 && g.state.visitor?.exit.broken==false,
              "a token opens the exit mechanically and a real car can leave without touching it")
        steps(8,Control(brake:true))
        check((g.state.visitor?.exit.lift ?? 1)<0.01,"the passed exit closes after the car clears it")

        reset(MultiStorey.at(2.24,51.65),pi,.hatch,chair:true)
        steps(10,Control(gas:0.56)){g.state.pos.y<MultiStorey.centre.y+29.7}
        print("  h6 midge \(g.state.pos) • \(g.state.contacts) contacts")
        check(g.state.storey == .deck(0) && g.state.pos.y<MultiStorey.centre.y+30 &&
              g.state.visitor?.chairKnocked==true && events.filter{$0.contains("chair caught at H6")}.count==1 &&
              g.state.visitor?.entry.broken==false && g.state.contacts==0,"Midge drives through the automatic inbound boom and knocks the H6 bar without vehicle damage")
        steps(2.3,Control(brake:true))
        check(g.state.visitor?.chair == .byBooth && g.state.visitor?.settledChair?.p==V.chairByBooth &&
              map.clearForFoot(V.chairByBooth,0.47),"the chair comes to rest upright beside Reg's booth")

        reset(MultiStorey.at(47.05,-1.7),-pi/2,.hatch,chair:true)
        steps(8,Control(gas:0.48)){g.state.visitor?.chair == .flying}
        print("  v8 midge \(g.state.pos) • \(g.state.contacts) contacts")
        check(g.state.visitor?.fall?.portal == .east && g.state.contacts==0 &&
              events.filter{$0.contains("chair caught at V8")}.count==1,"the V8 approach catches the same strapped chair at the stock east height bar")
        let airborne=g.state
        try bank.save(airborne,nil)
        let readback=try bank.load()
        check(readback.run.visitor==airborne.visitor,"an actual road book restores the chair in flight without resetting either boom")
        g.restore(readback);g.crowdClock=900
        steps(2,Control(brake:true))
        check(g.state.visitor?.chair == .resting && g.state.visitor?.settledChair?.p==xz(V.dropSpot(.east)) &&
              map.clearForFoot(xz(V.dropSpot(.east)),0.47),"the V8 chair comes down away from the east portal's wheel paths")
        if var v=g.state.visitor {
            for _ in 0..<660 {v.advanceChair(dt,observer:xz(V.dropSpot(.east)))}
            check(v.chair == .resting,"Reg does not move the V8 chair while Jo is beside it")
            v.advanceChair(dt,observer:MultiStorey.at(150,30))
            check(v.chair == .byBooth,"Reg clears the V8 chair to the booth while Jo is away")
        }

        reset(MultiStorey.at(-2.44,23),0)
        steps(10,Control(gas:0.64)){g.state.pos.y>V.outbound.hinge.y+6}
        print("  intentional departure \(g.state.pos) • \(g.state.integrity)% integrity")
        check(g.state.visitor?.exit.broken==true && g.state.pos.y>V.outbound.hinge.y+6 &&
              events.filter{$0.contains("exit barrier broke")}.count==1 && g.state.contacts==1 &&
              (82...96.1).contains(g.state.integrity),"driving fast into the locked boom tears it off once, dents the car and leaves the lane clear")
        let broken=g.state
        try bank.save(broken,nil)
        check((try bank.load()).run.visitor==broken.visitor,"a smashed barrier survives a road book round-trip")
        var parcel=broken.visitor!
        parcel.exit.lift=Float.infinity
        check(!parcel.valid,"invalid gate travel is rejected before rendering")

        var guardrail=V()
        guardrail.openExit(2)
        let station=V.outbound
        let participant=station.hinge+V2(1.7,0)
        let occupying=OBB(participant,V2(CairnSix.width,CairnSix.length))
        for _ in 0..<250 {guardrail.updateGates(dt,at:participant,heading:V2(0,1),car:occupying,foot:false)}
        check(guardrail.exit.lift==1 && guardrail.exit.hold==0,"an expired token holds the arm up over a stopped car")
        for _ in 0..<250 {guardrail.updateGates(dt,at:participant,heading:V2(0,1),car:nil,foot:true)}
        check(guardrail.exit.lift==1,"the same beam protection keeps a person in the throat safe")
        for _ in 0..<120 {guardrail.updateGates(dt,at:participant+V2(0,5),heading:V2(0,1),car:nil,foot:true)}
        check(guardrail.exit.lift==0,"the safety beam releases after the crossing")

        reset(MultiStorey.at(-2.49,37.12),0,.hatch,active:false)
        steps(6,Control(gas:0.50)){g.state.pos.y>V.outbound.hinge.y+6}
        check(g.state.pos.y>V.outbound.hinge.y+6 && g.state.contacts==0 && g.state.visitor==nil,
              "free roam uses the ordinary H6 apron when the mission mechanism is absent")
        try bank.save(g.state,nil)
        check((try bank.load()).run.visitor==nil,"a road book with no mission keeps the optional mechanism absent")
        print("\(total) visitor pass checks • \(failures) failed")
        if failures>0 {throw GameError.message("Visitor pass • \(failures) failures")}
    }
}
