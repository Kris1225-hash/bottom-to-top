import Foundation
import simd

extension Passage {
    var view:Viewpoint {
        let f=direction,side=right(f)
        let atSea=ease(2.2,Self.terminal+1.74,berthPhase)
        let u=docking ? 2-progress*2:progress*2
        let turn=docking ? mix(2.21,2.69,u):mix(-0.53,-1.18,u)
        let orbit=mix(docking ? 2.78:-2.78,turn,atSea)
        let range=mix(33.4,42.2,atSea)
        let arm=(f*cos(orbit)+side*sin(orbit))*range
        let height=mix(7.96,docking ? mix(16,10,u):mix(8.8,16,u),atSea)
        let target=boat-f*mix(14.1,0,atSea)
        return Viewpoint(eye:v3(boat+arm,height),target:v3(target,mix(3.3,3.9,atSea)),fov:mix(0.75,0.81,atSea),bank:0)
    }
}

struct FerryRig {
    let root:Basis
    let open:Float
    let clock:Float

    func frame(_ part:ArtPart)->Basis {
        switch part.name {
        case "ramp":return root.moved(part.pivot,0,-(1-open)*pi*0.49)
        case "radar":return root.moved(part.pivot,clock*4)
        default:return root.moved(part.pivot)
        }
    }
}

extension Mesh {
    func ferries(_ g:Game,_ eye:V2) {
        if let v=g.passage {
            ferry(v.boat,yawOf(v.direction),g.state.clock,g.state.car,true,trip:v)
            return
        }
        func docked(_ p:V2,_ f:V2) {
            let sqr=distance_squared(eye,p)
            if sqr<sq(438) {
                let level=sqr<sq(86) ? 0:sqr<sq(198) ? 1:2
                ferry(p,yawOf(f),g.state.clock,nil,false,detail:level)
            }
        }
        for d in g.world.districts {
            docked(d.mainBoat,d.mainOut)
            docked(d.origin+d.boat,d.outward)
        }
    }
    func ferry(_ p:V2,_ yaw:Float,_ time:Float,_ car:Parked?,_ sailing:Bool,trip:Passage?=nil,detail:Int=0) {
        guard let ship=ArtLibrary.shared?["northline",detail] else {return}
        let sway=trip?.underway ?? 0
        let root=Basis(v3(p,0.08*sin(time*1.5)*sway),yaw,0.009*sin(time*1.67)*sway,0.013*sin(time*1.8)*sway)
        let rig=FerryRig(root:root,open:trip?.rampOpen ?? 1,clock:time)
        let paint=ArtPaint()
        for part in ship.parts {drawPart(part,rig.frame(part),paint)}
        if detail<2 {
            for side:Float in [-1,1] {
                t=root.moved(V3(side*5.424,2.12,-5.41),side*pi/2,-0.328)
                label("NORTHLINE",.zero,V2(5.42,0.64),0xf4efe2,0)
            }
        }
        if sailing {
            let aboard=trip?.boarded ?? 1
            if let car {
                let z=mix(-25.83,-5.45,aboard)
                motor(car.model,car.color,root.moved(V3(0,2.69,z)),spin:(z+5.45)/0.35,stop:aboard>=0.97,hp:car.hp,number:car.id,rim:car.rimID,wear:car.wear)
            } else {
                let z=mix(-19.36,-7,aboard)
                let x=1.15+ease(0.51,1,aboard)*2.45
                let returning=trip?.docking==true
                let deck=root.moved(V3(x,2.675,z),returning ? pi:0)
                let phase=Gait(4).advance(returning ? -z:z,1)
                human(deck.p,yaw+(returning ? pi:0),phase,aboard<0.98 ? 4:0,0,1,hero:true,time:time,deck:deck)
            }
            motor(.van,0x80aa98,root.moved(V3(-3.35,2.69,-8.15)),detail:1,number:61)
        }
        t = .identity
    }
}
extension Canvas {
    func crossingCard(_ trip:Passage,_ ui:Panels) {
        let u=trip.elapsed/trip.total
        let cut=1-ease(0.002,0.036,abs(trip.progress-0.5))
        if cut>0 {box(0,0,1600,900,tar,cut)}
        panel(53,694,518,151,12,tar,0.93)
        text("NORTHLINE   /   "+trip.stage.uppercased(),80,719,12,mint,.black,.left,1,1.8)
        text(trip.destination,79,744,31,parchment,.black,.left,1,-0.42,0,447)
        box(80,798,457,4,0x34525b)
        box(80,798,457*u,4,lemon)
        text(ui.hint("E","A")+"   Skip crossing",80,812,13,grayText,.bold)
        text(String(format:"%02d s",Int(ceil(trip.total-trip.elapsed))),537,812,13,parchment,.mono,.right)
    }
}
