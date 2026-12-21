import Foundation
import simd

extension Jobs {
    static func craneTests(_ c:Catalog,_ fixture:(Int)->Game,_ check:(Bool,String)->Void)throws {
        let g=fixture(4)
        let bay=c.vehicles[c.theftID],start=g.state.pos
        g.action();g.action()
        g.state.pos=bay.p+V2(0,1.63);g.toggleVehicle()
        check(!g.state.driving && g.state.job?.stage==0,"Kestrel stays locked without the keys")
        g.state.pos=MeltShop.door;g.action()
        check(g.mode == .street && g.crane==nil,"crane cannot be used from outside")
        let route=(0...115).map{MeltShop.center+V2(0,-16+Float($0)*0.1)}
        check(route.allSatisfy{c.obstruction($0,0.39) == .zero} && c.obstruction(MeltShop.console,0.4) != .zero &&
            c.obstruction(MeltShop.operate,1) != .zero,"gallery walk and vehicle barrier")
        check(c.obstruction(MeltShop.center,0.39) != .zero && c.obstruction(MeltShop.center+V2(-8,-4),0.39) == .zero,"rail keeps visitors out from below the load")
        var above:Float=0,steep:Float=0
        for i in -18...18 {
            var prev:Float?
            for j in -119 ... -52 {
                let p=MeltShop.center+V2(Float(i)*0.25,Float(j)*0.25)
                let y=c.contactY(p)
                above=max(above,c.groundMesh(p)-y)
                if let prev {steep=max(steep,abs(prev-y))}
                prev=y
            }
        }
        check(above<0.001 && steep<0.12,"accessible ramp, max grass penetration \(above), rise per quarter metre \(steep)")
        g.state.pos=MeltShop.operate
        g.state.law.level=1;g.action()
        check(g.crane==nil && g.state.job?.stage==0,"patrol blocks crane controls")
        g.state.law=Law();g.action()
        check(g.crane != nil && g.mode == .crane,"gallery starts the live hoist")
        func tick(_ time:Int) {for _ in 0..<time {g.step(1/60,Control())}}
        g.action();g.action();tick(144)
        check(g.state.job?.spoiled==1 && g.crane?.misses==1 && g.crane?.carried==false,"empty hook counts once even on double tap")
        g.craneInput("escape");g.store()
        let saved=try g.saves.load()
        g.restore(saved);g.action()
        check(g.crane?.misses==1 && g.state.job?.stage==0 && g.checkpoint?.pos==start,"park, save and reload retain the miss and retry point")
        g.action();tick(145);g.action()
        check(g.crane?.phase == .travel && g.crane?.misses==2,"lift interlock rejects input during the missed-lift warning")
        tick(20);g.action();tick(100)
        check(g.mode == .failed("Three missed lifts • hoist locked out") && g.crane==nil,"third missed lift fails")
        g.action()
        check(g.state.job?.stage==0 && g.state.job?.spoiled==nil && g.state.pos==start && g.state.job?.time==contracts[4].seconds,"new shift restores all three attempts")
        g.state.pos=MeltShop.operate;g.action();g.state.job?.time=0.01;tick(1)
        check(g.mode == .failed("Shift ended at the crane") && g.crane==nil,"deadlines run at the crane")
        g.action()
        g.state.pos=MeltShop.operate;g.action()
        func move(_ target:YardCrane.Target) {
            for _ in 0..<720 {
                guard let crane=g.crane else {return}
                if target == .chest && crane.carried && crane.phase == .travel {return}
                let motion=crane.training(target)
                if motion.lift {g.action()}
                g.step(1/60,Control(gas:motion.axis.y,steer:motion.axis.x))
            }
        }
        move(.chest)
        check(g.crane?.carried==true && g.state.job?.stage==0,"picking up the chest alone never grants keys")
        g.action();tick(145)
        check(g.crane?.carried==true && g.crane?.misses==1,"bad release keeps the chest on the magnet")
        move(.slot)
        check(g.state.job?.stage==1 && g.state.job?.bonus==425 && g.crane==nil && g.mode == .street,"slot grants the precise drop bonus and returns to street")
        g.state.pos=bay.p+V2(0,1.7);g.toggleVehicle()
        check(g.state.car?.id==c.theftID && g.state.job?.stage==2 && g.state.law.level==2,"unlock starts the two-car pursuit")
        g.state.pos=c.site("buyer").p;g.action()
        check(g.state.job?.stage==2 && !g.state.done.contains(4),"buyer refuses a watched delivery")
        g.state.law=Law();g.state.car?.hp=34;g.action()
        check(g.mode == .failed("Kestrel too badly damaged"),"buyer inspects damage")
        g.abandon()
        let old=V2(5911,9602)
        let i=g.state.parked.firstIndex{$0.id==c.theftID}!
        g.state.parked[i].p=old;g.state.parked[i].color=0x2ac4e9;g.state.parked[i].hp=27
        g.state.done.append(4)
        g.state.parked.append(Parked(id:100001,p:bay.p,yaw:bay.yaw,model:.truck,color:0x817fa8))
        g.action();g.action()
        let again=g.state.parked.filter{$0.id==c.theftID}
        let fixed=g.objective("getaway")
        check(again.count==1 && again.first?.p==fixed.p && fixed.p != bay.p && distance(fixed.p,bay.p)<18 &&
              again.first?.color==0x2ac4e9 && again.first?.hp==100,"replay finds a free bay and keeps the paint")
        g.abandon()
        check(g.state.parked[i].p==old && g.state.parked[i].hp==27 && g.state.done.contains(4),"cancel returns custom Kestrel to its original spot")
        var total=0,worst:Float=0
        for heading in 0..<19 {for approach in 0..<23 {for depth in 0...6 {
            let a=OBB(bay.p,V2(1.97,4.75),Float(heading)*pi/19)
            let direction=dir(tau*Float(approach)/23)
            let b=OBB(bay.p+direction*Float(depth)*0.66,V2(2.02,4.92),Float(approach)*pi/17)
            var moved=a
            moved.p+=a.separate(b)
            var straight=a
            straight.p+=direction*a.escapeDistance(b,direction,0)
            worst=max(worst,moved.penetration(b),straight.penetration(b))
            total+=1
        }}}
        check(worst<0.003,"\(total) pairs of rotated car hulls • worst remaining overlap \(worst) m")
    }
}
