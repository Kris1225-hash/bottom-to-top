import Foundation
import simd

// Each beast has a surveyed line from the grazing ground to a refuge.
// Different headings at rest hide the parallel tracks. Once they move,
// the tracks keep the animals clear of traffic, walls and one another.
struct DeerTrack {
    let base,forward:V2
    let stag:Bool
    let seed:Float
    let home,yaw,end,pace,scale:Float
    init(_ p:V2,_ angle:Float,_ lead:Bool,_ dice:inout RNG) {
        base=p;forward=dir(angle);stag=lead
        seed=dice.range(0,tau)
        home=dice.range(1.2,7.2)
        yaw=angle+(lead ? -1.04:dice.range(-2.33,2.33))
        end=dice.range(33.4,40.0)
        pace=dice.range(6.2,7.15)
        scale=lead ? 1:dice.range(0.914,1.073)
    }
    func point(_ t:Float)->V2 {base+forward*t}
}
struct DeerGround {
    let origin:V2
    let forward:V2
    let tracks:[DeerTrack]
    init(_ x:Float,_ z:Float,_ yaw:Float,_ seed:Int,_ lanes:[Int]) {
        origin=V2(x,z);forward=dir(yaw)
        var list=[DeerTrack]()
        var dice=RNG(seed)
        for i in lanes {
            let p=origin+right(forward)*(3.07*Float(i))
            list.append(DeerTrack(p,yaw,i==0,&dice))
        }
        tracks=list
    }
    static let all=[
        DeerGround(1460.5234,26673.96,0.288755,1281,[0,-2,1,3]),       // Blair
        DeerGround(1028.8595,26991.871,2.881049,472,[-2,-1,1]),        // Old A9
        DeerGround(1050.5044,27183.08,-0.857659,241,[0,-3,-1,2,3]),
        DeerGround(1429.2346,27246.682,-1.048863,2347,[0,-3,-2,1,3]), // Drumochter
        DeerGround(929.4475,28360.846,-2.239369,317,[-3,-1,2]),       // west shore
        DeerGround(1398.6525,28536.736,0.264172,736,[0,1,-2,3]),      // Loch Road
        DeerGround(1246.3557,29347.375,-1.360458,916,[-3,-1,2,3]),    // Spey
        DeerGround(1139.8501,30015.244,-0.211894,793,[0,-3,-1,2]),    // Slochd
        DeerGround(2088.1694,34294.12,-0.725940,42,[0,-2,3])          // Braes
    ]
    // Leave flowers and short grass. Keep the tall, decorative vegetation
    // out of the escape routes. The solid vegetation was surveyed first.
    static func reserved(_ p:V2,_ pad:Float)->Bool {
        if p.y<26600 || p.y>34400 || p.x<790 || p.x>2220 {return false}
        for field in all where abs(field.origin.y-p.y)<60 && abs(field.origin.x-p.x)<60 {
            let d=p-field.origin,t=dot(d,field.forward)
            if t > -2-pad && t < 43+pad && abs(dot(d,right(field.forward)))<11+pad {return true}
        }
        return false
    }
}
struct RedDeer {
    let track:DeerTrack
    var travel,yaw,phase:Float
    var speed:Float=0
    var alert:Float=0
    var look:Float=0
    var delay:Float=0
    init(_ track:DeerTrack) {
        self.track=track
        travel=track.home;yaw=track.yaw;phase=track.seed
    }
    var position:V2 {track.point(travel)}
    var model:String {track.stag ? "stag":"hind"}
    var stride:Float {(track.stag ? 1:0.84)*track.scale*mix(1.43,2.96,ease(1,6,speed))}
    mutating func update(_ dt:Float,_ target:V2,_ attention:Float,_ flight:Bool) {
        let away=yawOf(track.forward)
        let remaining=flight ? track.end-travel:travel-track.home
        let active=remaining>0.012 && delay<=0
        let heading=active ? (flight ? away:away+pi):(flight ? away+0.82:track.yaw)
        let turn=angle(heading-yaw)
        let aim=angle(yawOf(target-position)-yaw)
        let move=flight ? track.pace:1.31
        let limit=flight ? Float(7.8):2.6
        let want=active && abs(turn)<0.26 ? min(move,sqrt(2*limit*remaining)):0
        speed+=clamp(want-speed,-limit*dt,limit*dt)
        yaw=angle(yaw+clamp(turn,-dt*4.35,dt*4.35))
        delay=max(0,delay-dt)
        if active {
            let step=min(remaining,speed*dt)
            travel+=flight ? step:-step
            phase=(phase+step*tau/stride).truncatingRemainder(dividingBy:tau)
        }
        let focus=flight ? Float(1):max(attention,ease(0,1,speed))
        alert=mix(alert,focus,1-exp(-dt*(focus>alert ? 8.4:2.3)))
        let targetAngle=clamp(aim,-0.92,0.92)*attention*(1-ease(0.6,2.1,speed))
        look=mix(look,targetAngle,1-exp(-dt*4.3))
    }
}
struct Herd {
    let origin:V2
    var animals:[RedDeer]
    var alarm:Float=0
    init(_ plan:DeerGround) {
        origin=plan.origin
        animals=plan.tracks.map(RedDeer.init)
    }
    mutating func advance(_ dt:Float,_ p:V2,_ startle:Float,_ notice:Float)->Bool {
        var nearest:Float=999
        for deer in animals {nearest=min(nearest,distance(deer.position,p))}
        let onset=nearest<startle && alarm<=0
        if onset {
            for i in animals.indices {animals[i].delay=0.019+animals[i].track.seed*0.061}
        }
        if nearest<startle {alarm=10.6}
        else if nearest>notice {alarm=max(0,alarm-dt)}
        let attention=1-ease(startle,notice,nearest)
        for i in animals.indices {animals[i].update(dt,p,attention,alarm>0)}
        return onset
    }
    mutating func settle(){
        guard alarm>0 || animals.contains(where:{$0.alert>0 || $0.travel != $0.track.home}) else {return}
        alarm=0
        for i in animals.indices {animals[i]=RedDeer(animals[i].track)}
    }
}
