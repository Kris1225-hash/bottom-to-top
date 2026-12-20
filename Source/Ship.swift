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

extension Mesh {
    func ferries(_ g:Game,_ eye:V2) {
        if let v=g.passage {
            ferry(v.boat,yawOf(v.direction),g.state.clock,g.state.car,true,trip:v)
            return
        }
        for d in g.world.districts {
            if distance_squared(eye,d.mainBoat)<sq(438) {ferry(d.mainBoat,yawOf(d.mainOut),g.state.clock,nil,false)}
            let shore=d.origin+d.boat
            if distance_squared(eye,shore)<sq(438) {ferry(shore,yawOf(d.outward),g.state.clock,nil,false)}
        }
    }
    func ferry(_ p:V2,_ yaw:Float,_ time:Float,_ car:Parked?,_ sailing:Bool,trip:Passage?=nil) {
        let hull=rgb(0x17374b),white=rgb(0xf7efd9),red=rgb(0xe04929),gold=rgb(0xffae37)
        let sway=trip?.underway ?? 0
        let root=Basis(v3(p,0.08*sin(time*1.5)*sway),yaw,0.009*sin(time*1.67)*sway,0.013*sin(time*1.8)*sway)
        t=root
        let stern:Float = -13.65
        let sections:[(Float,Float)]=[(stern,4.8),(-10.6,5.54),(7.4,5.54),(11,4.2),(14.8,0.38)]
        for (a,b) in zip(sections,sections.dropFirst()) {
            for sign:Float in [-1,1] {
                let x=a.1*sign,z=a.0,u=b.1*sign,w=b.0
                func stripe(_ h:Float,_ j:Float,_ r:Float,_ l:Float,_ c:V3) {
                    let aa=V3(x*r,h,z),bb=V3(u*r,h,w),cc=V3(u*l,j,w),dd=V3(x*l,j,z)
                    if sign>0 {panel(dd,cc,bb,aa,c,.metal)} else {panel(aa,bb,cc,dd,c,.metal)}
                }
                stripe(-1.5,0.46,0.83,0.96,red)
                stripe(0.46,2.6,0.96,1,hull)
                stripe(2.6,2.87,1,1,white)
                stripe(2.87,3.64,1,1,hull)
                beam(V3(x,3.65,z),V3(u,3.65,w),0.14,white,.metal)
            }
            panel(V3(-a.1,2.66,a.0),V3(-b.1,2.66,b.0),V3(b.1,2.66,b.0),V3(a.1,2.66,a.0),rgb(0x507274),.metal)
        }
        box(V3(0,1.15,stern),V3(9.6,2.99,0.3),hull,.metal)
        let open=trip?.rampOpen ?? 1
        t=root.moved(V3(0,2.66,stern),0,-(1-open)*pi*0.49)
        box(V3(0,-0.107,-2.36),V3(5.5,0.19,4.72),gold,.metal)
        t=root
        box(V3(0,1.1,14.77),V3(0.8,4.8,0.14),hull,.metal)
        for side:Float in [-1,1] {
            for i in -4...4 {
                box(V3(side*5.46,4.17,Float(i)*2.2),V3(0.06,1.08,0.06),white,.metal)
            }
            box(V3(side*5.46,4.68,0),V3(0.08,0.08,17.64),white,.metal)
            for i in 0..<4 {
                let z:Float=Float(i)*4.96-7.8
                axle(V3(side*5.58,1.7,z),0.69,0.39,rgb(0x20292e),14,.rubber)
                axle(V3(side*5.81,1.7,z),0.32,0.071,hull,14)
            }
            box(V3(side*1.71,2.68,-4.18),V3(0.135,0.016,17.24),gold,.mark)
            box(V3(side*4.22,4.42,0.35),V3(1.67,3.49,6),white,.metal)
            box(V3(side*4.22,4.62,0.35),V3(1.73,1,6.026),hull,.window)
            box(V3(side*4.04,8.2,-1.22),V3(1.41,4.1,1.82),red,.metal)
            box(V3(side*4.04,10.2,-1.22),V3(1.51,0.59,1.93),hull,.metal)
            box(V3(side*4.09,9.27,-1.22),V3(1.45,0.43,1.85),white,.metal)
            for k in -1...1 {
                let angle=Float(k)*0.32
                beam(V3(side*4,4.91,6.3),V3(side*4+sin(angle)*0.77,5.62,7.41),0.122,white)
            }
        }
        box(V3(0,4.61,7.39),V3(8.49,3.97,5.9),white,.metal)
        box(V3(0,6.38,6.39),V3(10.09,0.45,7.9),red,.metal)
        box(V3(0,7.81,6.36),V3(9.12,2.58,5.84),white,.metal)
        box(V3(0,8.01,6.36),V3(9.16,1.46,5.89),rgb(0x24444e),.window)
        for k in -3...3 {box(V3(Float(k)*1.32,8.01,6.36),V3(0.12,1.55,5.99),white,.metal)}
        box(V3(0,9.22,6.35),V3(9.87,0.35,6.66),white,.metal)
        box(V3(0,11.66,6.36),V3(0.17,4.52,0.17),white,.metal)
        box(V3(0,12.48,6.36),V3(4.69,0.13,0.17),white,.metal)
        cylinder(V3(0,14.04,6.36),0.17,0.29,gold,8,.glow)
        t=root.moved(V3(0,11.43,6.36),time*4)
        box(.zero,V3(3.2,0.31,0.29),white,.metal)
        t=root
        if sailing {
            let aboard=trip?.boarded ?? 1
            if let car {
                let z=mix(-25.83,-5.45,aboard)
                motor(car.model,car.color,root.moved(V3(0,2.69,z)),spin:(z+5.45)/0.35,stop:aboard>=0.97,hp:car.hp,number:car.id)
            } else {
                let z=mix(-19.36,-7,aboard)
                let x=1.15+ease(0.51,1,aboard)*2.45
                let returning=trip?.docking==true
                let deck=root.moved(V3(x,2.675,z),returning ? pi:0)
                let phase=Gait(4).advance(returning ? -z:z,1)
                human(deck.p,yaw+(returning ? pi:0),phase,aboard<0.98 ? 4:0,0,1,hero:true,time:time,deck:deck)
            }
            motor(.van,0x80aa98,root.moved(V3(-3.35,2.69,-8.15)),detail:1,number:61)
            if sway<0.05 {t = .identity;return}
            t=Basis(v3(p,0.1),yaw)
            for side:Float in [-1,1] {
                for j in 0..<31 {
                    let u=Float(j)/31
                    let start=V3(side*(3.45+u*9+sin(14*u+time*2)*0.46),0,11-49*u)
                    let width=0.36+u*1.54+0.27*sin(time*5+u*18)
                    beam(start,start+V3(side*0.42,0.012,-1.7),width,rgb(0xb7e0df),.mark,0.09)
                }
            }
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
