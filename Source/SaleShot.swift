import Foundation
import simd

extension SaleRoom {
    /// Loading 2 is an open doorway at foot height. A van's chase camera
    /// rises into the enamel sign above it before the collision probe can
    /// find either jamb. Keep the boom outside and carry its height forwards
    /// so the rear of the Parcel doesn't cover the road as we pull out.
    static func apronView(_ driver:V2,_ eye:V3)->V3 {
        let limit:Float=455.24
        guard driver.x>limit,eye.x<limit+0.7,eye.y>level+2.85,
              abs(driver.y-993.5)<25 else {return eye}
        let range=driver.x-eye.x
        guard range>0.001 else {return eye}
        let x=eye.x-limit
        let lift=x < -0.7 ? -x:sq(max(0,0.7-x))/2.8
        let u=sat((range-lift)/range)
        let z=mix(driver.y,eye.z,u)
        guard abs(z-993.5)<12.0 else {return eye}
        return V3(driver.x-range*u,eye.y+min(0.53,lift*0.143),z)
    }
}

extension LotRun {
    var presentation:QuayProof {
        var look=QuayProof()
        look.time=hammers ? dial.now:clock
        look.lot=dial.lot;look.remaining=dial.price
        look.fork=fork;look.driver=mount
        look.ring=hammers;look.audience=hammers || stage == .admitted || stage == .entrance
        look.actors=stage == .yard || stage == .admitted
        look.van=false
        return look
    }
    var doorFraction:Float {
        switch stage {
        case .keys,.van,.speaker,.count,.stop,.run,.coach,.bell,.camp,.entrance,.lastSale,.name,.curtain:return 0
        case .chance:return 1-ease(5.4,6.18,age)
        case .open:return 0
        case .breath:return ease(0,1.1,age)
        case .loaded:return 1-ease(0.38,1.51,age)
        default:return 1
        }
    }
    var slideOut:Float {
        switch stage {
        case .strapping:return ByTheBoot.pull(age)
        case .breath:return ease(1.24,2.75,age)
        case .truth,.quiet,.choice:return 1
        case .loaded:return 1-ease(0,0.61,age)
        default:return 0
        }
    }
    var unwrapped:Float {
        switch stage {
        case .breath:return ease(3.11,5.41,age)
        case .truth:return 1
        case .quiet:return 1-ease(8,10.1,age)
        default:return 0
        }
    }
    var paintPrint:Bool {gateOpen || stage == .quiet && age>18.35}
}

extension Run {
    var deliveryPose:Skipper.Pose? {
        guard let b=sale else {
            if let _=lotBook {return Skipper.Pose(paper:.bare,speed:speed,thumbprint:true)}
            return nil
        }
        var paper=Skipper.Paper.driving(b.distance)
        if b.shown {paper=Skipper.Paper(removed:11)}
        if b.stage == .quiet {paper.tear=ease(12.5,15.1,b.age)}
        if b.gateOpen || b.paintPrint {paper = .bare}
        var pose=Skipper.Pose(left:b.doorFraction,right:b.doorFraction,pull:b.slideOut,paper:paper,speed:speed,thumbprint:b.paintPrint)
        let outbound=b.stage == .van || b.stage == .count || b.stage == .speaker || b.stage == .stop
        let leaving=b.stage == .loaded || b.stage == .run
        if outbound || leaving {
            let rider:Skipper.Cab.Rider=b.deal == .away ? .hedley:.dace
            let listening=b.deal == .saw && leaving || outbound && b.bung
            let action:Skipper.Cab.Action=listening ? .listen:rider == .dace ? .dash:.ride
            let glass=b.nearsideWindow
            pose.cab=Skipper.Cab(rider:rider,action:action,reach:Skipper.Cab.practiceBeat(b.journey),
                                  window:glass,gullThrough:b.birds.usesWindow,recoil:b.birds.cabThreat)
        }
        if b.watchingCoach {pose.cab=Skipper.Cab()}
        if b.stage == .bell {pose.cab=Skipper.Cab(rider:.hedley,action:.listen,window:0.34)}
        return pose
    }
}

extension Game {
    func saleCamera(back:Bool,angle:Int)->Viewpoint? {
        guard let b=visible.sale else {return nil}
        if let hold=b.ling {return hold.view}
        if b.watchingCoach {return lastCoachShot(b)}
        if let house=houseShot(b) {return house}
        let h=SaleRoom.level
        if b.hammers {
            let d=b.dial
            let frame=Basis(v3(SaleRoom.nine,h),-pi/2)
            // Start on the auction clock. Cut to the rail when the price
            // gets interesting, in time to read Treve's hand before the
            // snatch. Holding rear view lets the player watch either end.
            let rail=d.lot.glove != nil || d.lot.press != nil || d.result != nil ||
                (d.boat && d.now>2.24) || d.number==47 && d.price<159
            if rail != back {
                let u:Float=d.lot.glove.map{ease($0,$0+1.13,d.now)} ?? 0
                let eye=frame.at(V3(-0.422-0.23*u,1.88-0.07*u,1.813-0.131*u))
                let target=frame.at(V3(-0.511-0.18*u,1.212,0.11))
                return Viewpoint(eye:eye,target:target,fov:0.985)
            }
            let eye=frame.at(V3(-0.642,2.127,-1.899))
            return Viewpoint(eye:eye,target:frame.at(V3(-0.65,1.504,0.63)),fov:0.891)
        }
        if b.mount {
            let truck=b.fork
            let f=truck.direction,r=right(f),p=truck.p
            if angle==2 {
                return Viewpoint(eye:v3(p+f*0.61,h+1.62),target:v3(p+f*2.37,h+truck.lift*0.85+0.12),fov:1.04)
            }
            var from=back ? p+f*3.97:p-f*(angle==1 ? 4.03:3.32)+r*(angle==1 ? 0.61:1.20)
            let aim=p+f*(back ? -0.44:1.3)
            // Stay on the same side of the cold-store panels as the seat.
            from.x=max(431.81,from.x)
            from.y=clamp(from.y,982.88,1004.12)
            if from.x>454.16 && p.x<454.34 && !(996.02...1000.53).contains(from.y) {from.x=454.16}
            if distance_squared(from,p)<sq(1.61) {
                from=V2(clamp(p.x-r.x*1.79,431.94,454.12),clamp(p.y-r.y*1.79,983,1004))
            }
            return Viewpoint(eye:v3(from,h+(angle==1 ? 3.99:2.98)),target:v3(aim,h+0.59+truck.lift*0.28),fov:0.972)
        }
        if b.stage == .strapping || b.stage == .darkness {
            let body=Chassis.frame(catalog,Skipper.bay,Skipper.bayYaw,.van,true)
            if b.stage == .darkness {return DrainShot.eye(body,b.age)}
            return ByTheBoot.strapView(body,b.age)
        }
        if b.stage == .curtain && b.deal == .clock {
            return Viewpoint(eye:V3(417.74,h+1.79,999.49),target:V3(420.48,h+1.27,996.47),fov:0.891)
        }
        return nil
    }
}

extension Mesh {
    func marketCargo(_ g:Game,_ van:Basis,_ eye:V3,_ level:Int,
                     cab:Skipper.Cab?=nil,drawBirds:Bool=true) {
        let s=g.visible
        guard let b=s.sale,let model=ArtLibrary.shared else {return}
        let throughPort=cab?.action == .listen && distance_squared(van.p,eye)<sq(Skipper.Cab.near)
        if b.hasTrailer && (throughPort || b.doorFraction>0.016 || b.stage == .strapping || b.stage == .darkness) {
            let q=Skipper.tubFrame(van,pull:b.slideOut)
            let shot:Float?=b.stage == .darkness ? b.age:nil
            let plug=b.stage != .strapping && !b.noBung
            markedTub(model,q,throughPort && b.doorFraction<=0.016 ? 1:level,s.clock,47,
                      strap:b.unwrapped<0.1,bung:plug,open:b.unwrapped,sealing:shot)
            if let shot {drainScene(model,q,shot)}
        }
        if b.watchingCoach {lotBoardingFish(van,lod:level)}
        atTheBoot(g,b,van,model,level)
        if drawBirds && !b.shown {lotGulls(b.birds,shell:van,eye:eye)}
    }
}

extension Mesh {
    func fishTraffic(_ g:Game,_ b:LotRun,_ eye:V2,dark:Bool) {
        for white in b.chase.actors {
            let d=distance_squared(white.p,eye)
            guard d<sq(213) else {continue}
            let pose=Skipper.Pose(livery:.halfBoard,paper:.bare,speed:white.speed)
            let root=Chassis.frame(g.catalog,white.p,white.yaw,.van,d<sq(38),nil)
            motor(.van,pose.livery.color,root,detail:d<sq(25) ? 0:d<sq(54) ? 1:2,steer:white.steering,
                  spin:white.travelled/0.35,stop:white.brakeLights,lights:dark,time:b.clock,
                  number:49170+white.id,skipper:pose)
        }
    }
}
