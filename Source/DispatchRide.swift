import Foundation
import simd

// A stationary traffic car and a pedestrian set the scene. The driver
// takes the car, accelerates, steers and brakes using the usual controls.
// From the first input on, only the street simulation can call reinforcements.
extension RoadTest {
    static func openChannel(_ g:Game,_ node:String,_ offset:Float,_ cap:Float,
                            _ km:Float=1.6,_ model:Vehicle = .coupe)->RoadTest {
        g.fresh();g.automatic=false;g.routeEnabled=false;g.showIntro=0
        g.weather = .fixed
        let w=g.world
        let t=w.place(node,offset).s,i=w.main.index(t)
        let ref=w.main.lanes[i]
        let start=w.sample(w.main,t)
        let yaw=yawOf(start.f),v=start.p
        let queue=Traffic(ref:ref,s:t-w.main.starts[i],speed:0,wanted:1.02,p:v,yaw:yaw,model:model,color:model.paint,lane:0,wait:3)
        g.state.pos=v-right(start.f)*(model.width*0.5+0.88)-start.f*0.52
        g.state.yaw=yaw+pi*0.43
        g.traffic=[queue]
        g.state.hours=21.6;g.state.wet=0.92;g.state.precipitation=0.18
        g.state.clock=140
        g.state.parked.removeAll{distance_squared($0.p,v)<sq(8)}
        g.refresh()
        let driver=RoadTest(g,part:"intro")
        var road=Trail("Control • "+node,cap)
        road.follow(w,t,t+km*1000);road.plan()
        driver.actions=[.car,.drive(road),.hold(3)]
        return driver
    }
}
