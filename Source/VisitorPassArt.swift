import Foundation
import simd

extension VisitorPass.ChairFall {
    var frame:Basis {
        let fraction=sat(time/VisitorPass.chairFlightTime)
        let inwards:V2=portal == .north ? V2(0,-1):V2(-1,0)
        // The chair moves under the beam before it swings toward the
        // side of the garage. The back stays below the first-floor slab.
        let end:Float=portal == .north ? -0.63:0.52
        let start=xz(from)
        let tuck=start+inwards*1.69
        let path=lerp(lerp(start,tuck,ease(0,0.53,fraction)),xz(target),ease(0.20,1,fraction))
        let twist=angle(end-yaw)
        let heading=yaw+twist*ease(0.04,1,fraction)
        let drop=mix(from.y,target.y,ease(0.12,0.82,fraction))
        let height=drop+0.18*sin(pi*fraction)+0.10*abs(sin(3*pi*fraction))*ease(0.64,0.82,fraction)*(1-ease(0.89,1,fraction))
        let spin=sin(pi*fraction)*(portal == .north ? -0.91:0.89)
        return Basis(v3(path,height),heading,spin*0.76,-spin*0.46)
    }
}

extension Mesh {
    func visitorMechanisms(_ service:VisitorPass,_ eye:V2,_ dark:Bool) {
        let previous=t
        defer {t=previous}
        if distance_squared(VisitorPass.ticket,eye)<sq(158) {
            let lod=distance_squared(VisitorPass.ticket,eye)<sq(36) ? 0:1
            visitorMachine(service,lod,dark)
            for arm in VisitorPass.Arm.allCases {visitorBarrier(arm,service.gate(arm),lod,dark)}
        }
        if service.chair == .flying,let fall=service.fall,
           distance_squared(xz(fall.from),eye)<sq(93) {
            visitorChair(fall.frame,eye)
        } else if let chair=service.settledChair,distance_squared(chair.p,eye)<sq(93) {
            visitorChair(Basis(v3(chair.p,MultiStorey.datum+0.015),yawOf(-right(chair.r))),eye)
        }
    }

    private func visitorMachine(_ service:VisitorPass,_ lod:Int,_ dark:Bool) {
        let machine=VisitorPass.terminal
        t=Basis(v3(machine.p,VisitorPass.ground(machine.p)),pi/2)
        let slate=rgb(0x343e45),sage=rgb(0x3f6856),green=rgb(0x62856e),cream=rgb(0xf8eed4)
        let open=service.exit.hold>0 || service.exit.lift>0.80
        box(V3(0,0.054,0),V3(0.53,0.11,0.504),rgb(0x827e70),.stone)
        box(V3(0,0.495,-0.027),V3(0.312,0.895,0.364),sage,.paint)
        box(V3(0,1.083,-0.035),V3(0.49,0.492,0.421),green,.paint)
        box(V3(0,1.099,0.178),V3(0.405,0.404,0.031),slate,.metal)
        box(V3(0,1.357,-0.055),V3(0.518,0.078,0.442),slate,.metal)
        box(V3(0,1.111,0.210),V3(0.248,0.041,0.066),cream,.metal)
        box(V3(0,1.109,0.248),V3(0.205,0.015,0.013),rgb(0x181d20),.metal)
        box(V3(0,1.251,0.201),V3(0.198,0.071,0.023),open ? rgb(0xb1f0b9):rgb(0xfaa460),dark ? .glow:.lamp)
        if lod==0 {
            label("EXIT TICKET",V3(0,1.191,0.221),V2(0.369,0.045),0xfff6e4,0)
            label("INSERT",V3(0,1.047,0.238),V2(0.209,0.038),0x172e26,0xd9dabd)
            box(V3(-0.112,0.986,0.198),V3(0.086,0.057,0.028),rgb(0xbb593a),.paint)
            box(V3(0.072,0.974,0.198),V3(0.16,0.073,0.03),rgb(0xdaceab),.paint)
            box(V3(0,0.732,0.167),V3(0.226,0.242,0.015),green,.metal)
            for x:Float in [-0.117,0.117] {
                for y:Float in [0.929,1.291] {box(V3(x,y,0.205),V3(0.019,0.018,0.019),cream,.metal)}
            }
        }
    }

    private func visitorBarrier(_ arm:VisitorPass.Arm,_ gate:VisitorPass.Gate,_ lod:Int,_ dark:Bool) {
        let station=VisitorPass.station(arm)
        let exit=arm == .exit
        let red=rgb(0xd04e39),reflector=rgb(0xffeedd),grey=rgb(0x40484a),base=rgb(0xad9b73)
        let post=Basis(v3(station.hinge,station.ground))
        t=post
        box(V3(0,0.064,0),V3(0.42,0.138,0.69),base,.stone)
        box(V3(0,0.445,0),V3(0.318,0.783,0.503),rgb(0x9b7959),.paint)
        box(V3(0,0.846,0),V3(0.346,0.093,0.53),grey,.metal)
        box(V3(0,0.658,0.26),V3(0.24,0.224,0.028),grey,.metal)
        let lit=gate.hold>0 || gate.lift>0.92
        let lamp=gate.broken ? rgb(0xffb77b):lit ? rgb(0x87ecae):rgb(0xfb6749)
        for side:Float in [-1,1] {
            box(V3(0,0.726,side*0.267),V3(0.127,0.081,0.05),lamp,dark ? .glow:.lamp)
        }
        if lod==0 {
            label(exit ? "EXIT":"ENTRY",V3(0,0.545,-0.283),V2(0.19,0.067),0xffefcc,0x362d27,back:true)
            box(V3(station.direction*0.192,0.442,0),V3(0.026,0.28,0.176),grey,.metal)
        }
        let yaw:Float=exit ? pi*0.5:-pi*0.5
        let axle=V3(0,VisitorPass.spindle,0)
        t=post.moved(axle,yaw,gate.angle)
        box(.zero,V3(0.156,0.192,0.338),grey,.metal)
        if let age=gate.breakAge {
            let swing=ease(0,0.25,age)
            t=post.moved(axle,yaw,-0.64*swing)
            visitorBeam(0.14,0.56,red,reflector)
            let slide=ease(0,VisitorPass.brokenEnd,age)
            let thrown=V3(station.direction*(2.25-2.16*slide),0.09+0.85*(1-slide)+0.43*sin(pi*slide),0.94*slide)
            // The detached aluminium leaf comes to rest along its
            // housing, outside the released wheel lane.
            t=post.moved(thrown,yaw+(exit ? 1:-1)*pi*0.5*slide,-0.37*sin(pi*slide),0.38*sin(pi*slide))
            visitorBeam(-1.58,1.58,red,reflector)
        } else {
            visitorBeam(0.04,VisitorPass.armLength,red,reflector)
        }
        if exit {
            t=Basis(v3(VisitorPass.centreIsland.p,VisitorPass.ground(VisitorPass.centreIsland.p)))
            box(V3(0,0.064,0),V3(0.27,0.128,2.46),base,.stone)
            for z:Float in [-0.91,0.94] {
                cylinder(V3(0,0.44,z),0.061,0.71,grey,8,.metal)
                cylinder(V3(0,0.687,z),0.064,0.116,rgb(0xf1c558),8,.mark)
            }
        }
    }

    private func visitorBeam(_ from:Float,_ to:Float,_ red:V3,_ reflector:V3) {
        let length=to-from
        box(V3(0,0,(from+to)*0.5),V3(0.12,VisitorPass.armThickness,length),reflector,.metal)
        let n=max(1,Int(length/0.46))
        for i in 0..<n {
            let interval=length/Float(n)
            box(V3(0,0,from+(Float(i)+0.41)*interval),V3(0.124,0.125,interval*0.52),red,.mark)
        }
    }

    func visitorRack(_ root:Basis,_ service:VisitorPass,_ eye:V2) {
        let previous=t
        defer {t=previous}
        t=root.moved(V3(0,VisitorPass.chairBase,VisitorPass.chairOffset))
        let rack=rgb(0x4c5558),foot=rgb(0x252c2e),strap=rgb(0xd7b987)
        for z:Float in [-0.37,0.35] {
            box(V3(0,-0.023,z),V3(1.16,0.049,0.071),rack,.metal)
            for x:Float in [-0.515,0.515] {
                box(V3(x,-0.072,z),V3(0.084,0.105,0.118),foot,.rubber)
            }
        }
        guard service.chair == .strapped else {return}
        visitorChair(t,eye)
        // Read as paired webbing, following the seams and the tallest
        // panel of the orange leather chair. Buckles face the kerb.
        for x:Float in [-0.226,0.226] {
            let sling=[V3(x,0.008,0.438),V3(x,0.462,0.412),V3(x,0.528,0.362),V3(x,0.547,-0.163),
                       V3(x,1.086,-0.301),V3(x,1.089,-0.414),V3(x,0.588,-0.437),V3(x,0.011,-0.396)]
            for (a,b) in zip(sling,sling.dropFirst()) {beam(a,b,0.038,strap,.matte,0.014)}
            box(V3(x,0.268,0.435),V3(0.063,0.094,0.025),rack,.metal)
        }
    }

    private func visitorChair(_ frame:Basis,_ eye:V2) {
        let distance=distance_squared(eye,xz(frame.p))
        let lod=distance<sq(29) ? 0:distance<sq(62) ? 1:2
        guard let chair=ArtLibrary.shared?["clubchair",lod] else {return}
        drawModel(chair,frame,ArtPaint())
    }
}
