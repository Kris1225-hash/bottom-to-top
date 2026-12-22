import Foundation
import simd

extension Game {
    /// Jo stays on the pavement while the glass camera travels with the coach.
    /// At the cut back to the van the camera finds what Hedley left behind.
    func lastCoachShot(_ b:LotRun)->Viewpoint? {
        guard b.watchingCoach,let stop=catalog.harbourStop,let plan=boarding else {return nil}
        let t=b.boarding ?? -1
        if t>=16.92 {
            guard let car=visible.parcel else {return nil}
            let van=Chassis.frame(catalog,car.p,car.yaw,.van,true)
            let fish=HedleyBoarding.fishOnSeat(van)
            let move=ease(16.92,21.60,t)
            if t<23.1 {
                return Viewpoint(eye:van.at(V3(0.256,1.844,1.167-0.129*move)),
                                 target:fish.p+van.y*(0.092-0.064*move),fov:0.714-0.13*move)
            }
            // Use the player's actual parking spot and look back out over the bay.
            let seat=van.at(V3(-0.357,1.548,0.447))
            return Viewpoint(eye:seat,target:seat+van.z*1.46+van.x*0.35+up*0.08,fov:1.16)
        }
        guard let bus=parade(b) else {return nil}
        let actor=plan.sample(elapsed:b.boarding,idleClock:visible.clock,coach:bus)
        func shot(_ pick:HedleyBoarding.Shot)->Viewpoint {
            HedleyBoarding.shot(pick,plan:plan,stop:stop,actor:actor,coach:bus)
        }
        if t<1.39 {
            var v=shot(.exchange)
            let slide=ease(0,11,b.age)
            v.eye+=plan.jo.z*(0.08*slide)
            v.fov+=0.084*(1-slide)
            if t<0 {
                v.target=lerp(v.target,actor.frame.p+up*1.43,0.59)
            } else {
                v.target=lerp(v.target,actor.bag.p+up*0.386,0.21)
                v.fov+=0.069
            }
            return v
        }
        if t<5.63 {
            var v=ParadeCoach.streetView(stop)
            v.target=lerp(v.target,actor.frame.p+up*1.12,0.71)
            v.fov=0.87-0.135*ease(1.37,5.64,t)
            return v
        }
        if t<9.39 {
            var v=shot(.stairs)
            v.eye-=bus.basis.z*1.31
            v.target+=bus.basis.y*0.12
            return v
        }
        if t<12.66 {
            let seat=ParadeCoach.passengerSeat(bus,row:HedleyBoarding.windowRow,place:HedleyBoarding.windowPlace)!
            let aim=actor.frame.p+up*(1.42-0.22*actor.seat)
            return Viewpoint(eye:seat.at(V3(0.94,1.52,-0.83)),target:aim,fov:1.00)
        }
        if t<HedleyBoarding.glassShot {
            let b=bus.basis
            let head=plan.jo.p+up*1.36
            let glass=b.localPoint(head)
            let eye=b.at(V3(-1.089,2.334,clamp(glass.z+0.44,-3.26,1.85)))
            return Viewpoint(eye:eye,target:head,fov:0.82)
        }
        return shot(.glass)
    }
}

extension Mesh {
    func lastCoach(_ g:Game,_ b:LotRun,_ view:Viewpoint,_ panes:Mesh?) {
        guard b.coachPresent,let stop=g.catalog.harbourStop,
              distance_squared(xz(view.eye),stop.coach.p)<sq(313),let plan=g.boarding,
              let bus=g.parade(b) else {return}
        defer {t = .identity}
        let s=g.visible
        if let lod=ParadeCoach.lod(bus,view:view) {
            paradeCoach(bus,panes ?? self,lod:lod)
        }
        if b.stage == .run {return}
        if b.stage == .bell {
            blueStep(g,b,stop,view)
            return
        }
        let actor=plan.sample(elapsed:b.boarding,idleClock:s.clock,coach:bus)
        if let lod=HedleyBoarding.lod(actor,view:view) {hedleyBoarding(actor,lod:lod)}
        guard b.watchingCoach,(b.boarding ?? 0)<16.92,
              let library=ArtLibrary.shared,let jo=library[joRig.coat.asset,0] else {return}
        let wait=b.boarding==nil
        let angle=ease(1.21,4.49,b.boarding ?? 0)
        let direction=unit(xz(actor.frame.p-plan.jo.p))
        let toward=atan2(dot(direction,xz(plan.jo.x)),dot(direction,xz(plan.jo.z)))
        let turn=angle*toward
        let frame=plan.jo.moved(.zero,turn*0.73)
        let hand=actor.handToJo?.p
        pose(jo,frame,0,0,0,joRig.fabric,s.clock,turn*0.27,palms:(nil,hand))
        if wait,let bag=library["swimbag",0] {drawModel(bag,actor.bag,ArtPaint())}
    }
}

extension Game {
    func marketRoof(_ eye:V3)->Bool {
        if SaleRoom.inside(xz(eye)),eye.y<SaleRoom.level+4.42 {return true}
        guard let b=visible.sale else {return false}
        if b.stage == .darkness {return true}
        if let t=b.boarding,(9.39..<HedleyBoarding.glassShot).contains(t) || t>=16.92 {return true}
        return false
    }

    func houseShot(_ b:LotRun)->Viewpoint? {
        guard b.stage == .bell,let stop=catalog.harbourStop,
              distance_squared(visible.pos,stop.bellPress.p)<sq(1.95) else {return nil}
        let a=Basis(stop.martin.world,stop.martin.yaw)
        switch b.line {
        case "away/bell","away/ringed":
            return Viewpoint(eye:a.at(V3(0.072,1.67,1.697)),
                             target:a.at(V3(0.117,1.401,0.116)),fov:0.764)
        case "away/step","away/duck":
            return Viewpoint(eye:a.at(V3(-0.465,1.605,2.636)),
                             target:a.at(V3(0.413,1.223,0.546)),fov:0.791)
        default:return nil
        }
    }
}

extension Mesh {
    func blueStep(_ g:Game,_ b:LotRun,_ stop:HarbourStop,_ view:Viewpoint) {
        guard b.line != "away/house" && b.line != "away/after",let art=ArtLibrary.shared,
              let man=art["martin",distance_squared(view.eye,stop.martin.world)<sq(11) ? 0:1] else {return}
        let a=Basis(stop.martin.world,stop.martin.yaw).moved(V3(0.028,0,0.17))
        openBlueDoor(stop)
        let clock=g.visible.clock
        let eye=a.localPoint(v3(g.visible.pos,a.p.y+1.6))
        let presenting=b.line=="away/step" || b.line=="away/ringed"
        let taking=presenting || b.line=="away/duck"
        let focus=clamp(atan2(eye.x,max(0.1,eye.z)),-0.76,0.76)
        let turn=focus*0.71
        let person=a.moved(.zero,turn)
        let page=person.moved(V3(0.154,1.141+0.027*sin(clock*1.90),0.36),-0.117,0.32,-0.21)
        let peek=b.line=="away/duck"
        pose(man,person,0,0,0,ArtPaint(),clock,peek ? -0.62:focus-turn,nil,nil,false,nil,.martin,47,
             false,nil,1,presenting ? 0.47:0,palms:(presenting ? person.at(V3(-0.23,0.844,0.12)):nil,taking ? page.at(V3(0.057,0.015,0)):nil))
        if taking,let paper=art["airletter",0] {drawModel(paper,page,ArtPaint())}
    }
}

extension Mesh {
    /// The blue door opens out across its own granite step. The home
    /// behind the threshold stays private.
    func openBlueDoor(_ stop:HarbourStop) {
        let was=t
        defer {t=was}
        let mouth=stop.home.basis.moved(V3(HarbourStop.doorX,HarbourStop.sillY,HarbourStop.frontZ+0.278))
        t=mouth
        box(V3(0,0.975,0),V3(0.963,1.952,0.024),rgb(0x2c2420),.rubber)
        for k in 0..<9 {
            let n=Float(k)
            let brightness:Float=0.15+0.029*n
            box(V3(-0.111,0.104+n*0.133,0.014),
                V3(0.694-n*0.024,0.097,0.009),rgb(0x826254)*brightness,.matte)
        }
        box(V3(0.412,0.954,0.027),V3(0.121,1.914,0.049),rgb(0x665443),.matte)
        box(V3(0.334,1.515,0.043),V3(0.017,0.820,0.017),rgb(0xf4c16f),.beacon)
        let leaf=mouth.moved(V3(-0.47,0,0.046),-1.744).moved(V3(0.469,0.976,0))
        t=leaf
        box(.zero,V3(0.938,1.941,0.041),rgb(0x20445e),.paint)
        for side:Float in [-1,1] {
            for x:Float in [-0.211,0.211] {
                for y:Float in [-0.492,0.374] {
                    box(V3(x,y,side*0.025),V3(0.331,0.635,0.025),rgb(0x234d66),.paint)
                    box(V3(x,y,side*0.04),V3(0.277,0.566,0.017),rgb(0x2d6485),.paint)
                }
            }
            box(V3(0.327,-0.076,0.044*side),V3(0.067,0.181,0.031),rgb(0xb88648),.metal)
            box(V3(0.282,-0.04,0.073*side),V3(0.149,0.038,0.057),rgb(0xe5b779),.metal)
            box(V3(0,0.062,0.036*side),V3(0.263,0.081,0.024),rgb(0xb68750),.metal)
        }
    }
}
