import Foundation
import Metal
import simd

extension QA {
    // A fixed, reproducible encounter. After positioning the actors only
    // normal game inputs and Game.step can change anyone's position.
    func crossingProof()throws {
        s.start()
        s.ui.quality=clamp(opt.int("--quality",3),0,r.ray==nil ? 2:3)
        s.photoRequested=true
        s.ui.showHUD=false
        let street=g.world.roads.first{$0.a=="truron" && $0.b=="carland"}
        let z=try require(street.flatMap{g.catalog.zebras[$0.id]},"Missing zebra on A39 out of Truro")
        let road=g.world.roads[z.id]
        func driver(_ reverse:Bool,_ model:Vehicle)->Traffic {
            let ref=LaneRef(id:z.id,reverse:reverse)
            let at=z.at(road,reverse)-(reverse ? 34:31)
            let t=g.carSample(ref,at)
            return Traffic(ref:ref,s:at,speed:11.3,wanted:1,p:t.p,yaw:yawOf(t.f),model:model,color:model.paint,lane:0)
        }
        func camera(_ x:Float,_ y:Float,_ ahead:Float,_ target:V2,_ h:Float,_ fov:Float) {
            let p=z.point(x,ahead)
            s.view=Viewpoint(eye:v3(p,g.catalog.contactY(p)+y),target:v3(target,g.catalog.contactY(target)+h),fov:fov)
        }
        let writer=opt.has("--movie") ? try ReelWriter(self,"On the high street"):nil
        let dt:Float=1/60
        for player in [false,true] {
            let name=player ? "day":"night"
            g.fresh();g.automatic=false;g.crowdClock=300;g.routeEnabled=false
            g.state.parked=[]
            g.state.hours=player ? 16.72:20.08
            g.state.wet=player ? 0:0.88
            g.state.pos=z.point(-z.half-(player ? 0.53:1.57),player ? 0:8.1)
            g.state.yaw=yawOf(right(z.f))
            g.traffic=[driver(false,.classic),driver(true,.taxi)]
            if !player {
                let start=road.sample(z.s-1.3,offset:z.half+1.24)
                g.people=[Walker(ref:LaneRef(id:z.id),s:z.s-1.3,p:start.p,yaw:yawOf(start.f),phase:0,pace:1.69,timer:20,clothing:5,side:z.half+1.24,height:1)]
            }
            var waiting=0,standing=0,finished=false,roll=false
            var nearest:Float=100
            for n in 0..<(player ? 660:810) {
                var input=Control()
                if player && standing>52 && !finished {input.movement=right(z.f)*0.82}
                g.step(dt,input)
                if !player {g.state.wet=0.74}
                let p=player ? g.state.pos:g.people[0].p
                let side=z.offset(p).x*(player ? 1:-1)
                if side>z.half+1.23 {finished=true}
                if !player,g.people[0].kerb?.crossing==false {waiting+=1}
                if g.traffic.allSatisfy({$0.speed<0.32}) {standing+=1}
                if finished && g.traffic.allSatisfy({$0.speed>2.1}) {roll=true}
                for car in g.traffic {nearest=min(nearest,car.box.distanceTo(p))}
                let beat=Float(n)*dt
                if !player {
                    if n<225 {camera(-4.1,2.18,-15.5+beat*0.78,z.p,1.09,0.67)}
                    else if n<520 {camera(-0.66+beat*0.052,1.03,5.96,z.p+(p-z.p)*0.56,0.94,0.74)}
                    else {camera(8.13,3.31,9.84+(beat-8.6)*0.76,z.p,1.14,0.791)}
                } else if n<213 {
                    camera(7.67,6.98,-12.1+beat*0.65,z.p,0.42,0.867)
                } else if n<497 {
                    camera(-9.61+beat*0.55,1.83,-5.32,p,0.98,0.797)
                } else {
                    camera(6.75,1.88,7.42,z.point(1.83),1.06,0.911)
                }
                if [64,210,360,452,537,630].contains(n) {try snap("zebra-\(name)-\(n)")}
                if let writer {try autoreleasepool {try writer.push(self,n==0 || (player ? n==213 || n==497:n==225 || n==520))}}
            }
            log(String(format:"%@ • stepped %d frames • pedestrian wait %d ticks • both cars stopped %d ticks • clearance %.2f m • crossed %@ • traffic resumed %@",name,player ? 660:810,waiting,standing,nearest,String(finished),String(roll)))
            guard standing>40,nearest>1.5,finished,roll,player || waiting>30 else {throw GameError.message("Failed high street encounter at "+name)}
        }
        try writer?.close()
        log("PASS • daytime courier controls and automatic night pedestrian • both lanes stop and restart")
        try saveLog("crossings.txt")
    }
}
