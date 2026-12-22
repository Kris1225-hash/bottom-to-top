import Foundation
import simd

extension Plip.Field {
    /// Spatialise in listener coordinates once per mix update. The synth sees
    /// neither gameplay references nor pointers into the render graph.
    init(_ g:Game,_ view:Viewpoint?,_ enabled:Bool) {
        self.init()
        let fx=g.pitchSounds
        id=fx.serial
        guard enabled else {return}
        let s=g.state,p=s.pos
        let deck=distance_squared(p,MultiStorey.centre)<sq(149)
        let mooring=distance_squared(p,LongStay.centre)<sq(64)
        let scene=g.sheetPresentation
        let ringing=scene.mode == .alarm && scene.seconds<45 && distance_squared(p,scene.source)<sq(1110)
        let tired=s.car?.id==ComfortZone.Car.rooftop.rawValue
        guard deck || mooring || ringing || tired else {return}
        let forward=s.direction,side=right(forward)
        let across=unit(xz(view?.horizontal ?? v3(side)))
        let ahead = -right(across)
        func hear(_ at:V2,_ reference:Float,_ limit:Float,_ dy:Float=0)->V2 {
            let delta=at-p
            let d=sqrt(length_squared(delta)+dy*dy)
            let strength=(1-ease(limit*0.63,limit,d))*min(1,reference/max(d,0.1))
            return V2(strength,clamp(dot(delta,across)/max(1,d),-1,1))
        }
        level=1
        if fx.struck>=0 && (0...0.24).contains(s.clock-fx.struck) {
            events=fx.bits;force=fx.force
        }
        if mooring {
            let (pose,_,_)=LongStay.mallard(1,s.clock)
            ducks=hear(xz(pose.p),7,49)
        }
        if deck {
            let floor=Float(max(0,g.demoLevel))
            concrete=s.storey==nil ? 0:floor==2 ? 0.21:1
            floors=V2(1-floor,2-floor)
            let lower=ComfortZone.readyCars[0],upper=ComfortZone.readyCars[1]
            carA=hear(lower.p,13,90,4*floors.x)
            carB=hear(upper.p,13,90,4*floors.y)
            if s.demo?.taking==lower.id {carA=hear(p,1,10)}
            if !tired {door=hear(upper.p,3,9,4*floors.y)}
            if let service=s.visitor {
                let inbound=service.entry,outbound=service.exit
                let inward=abs(fx.gates.x)>abs(fx.gates.y) ||
                    (abs(fx.gates.x)==abs(fx.gates.y) && p.x>MultiStorey.centre.x)
                let chosen=inward ? inbound:outbound
                if !chosen.broken {
                    gate=hear(VisitorPass.station(inward ? .entry:.exit).hinge,5,46,floor*4)
                    lift=V2(chosen.lift,inward ? fx.gates.x:fx.gates.y)
                }
                if let flight=service.fall {
                    bar=hear(xz(flight.from),7,61)
                    let u=sat(flight.time/VisitorPass.chairFlightTime)
                    chair=hear(xz(lerp(flight.from,flight.target,u)),6,56)
                }
            }
        }
        if tired {
            carB=V2(1,0)
            door=V2(0.91,-0.62)
            speed=abs(s.speed)
        }
        hope=s.demo?.readBook==true ? 0.94:0.23
        guard ringing else {return}
        let velocity=s.driving ? forward*s.speed+side*s.slide:s.velocity
        alarm=scene.seconds
        move=V2(dot(velocity,across),dot(velocity,ahead))
        for site in CairnSheets.sites {
            let n=site.id
            let from=site.p-site.f*g.sheetMotion.offset(for:site)-p
            cars.right[n]=dot(from,across)
            cars.ahead[n]=dot(from,ahead)
            cars.due[n]=CairnSheets.arrival(site,from:scene.source)
            cars.clear[n]=(scene.removed & site.bit)==0 ? (concrete>0.9 ? 0.48:1):0
            cars.does[n]=Int32(site.response.rawValue)
        }
    }
}
