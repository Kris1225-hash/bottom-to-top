import Foundation
import simd

/// Physical evidence stays with its car. A stationary inspection brings it
/// close to the lens. Walking a step or taking the wheel restores free look.
struct CarEvidence {
    let tired:Bool
    let item:Int
    let elapsed:Float
    let reply:Float
    init?(_ s:Run,_ id:Int) {
        guard let kind=ComfortZone.Car(rawValue:id),let d=s.demo else {return nil}
        tired=kind == .rooftop
        let inspecting=d.flash==id && d.chime>0 && d.stage == .inspect &&
            d.page==nil && !s.motoring && length_squared(s.velocity)<0.35
        item=inspecting ? Int(clamp(d.attention,0,4)):0
        elapsed=max(0,1.92-d.chime)
        if d.flash==nil && d.chime>0 {
            let full:Float=d.city != nil && (d.city ?? 10)<2.61 ? 2.60:2.08
            let t=full-d.chime-(tired ? 1.13:0.39)
            func pulse(_ a:Float)->Float {ease(-0.017,0.016,a)*(1-ease(0.077,0.181,a))}
            reply=max(pulse(t),pulse(t-0.28))
        } else {reply=0}
    }
    var angle:Float {
        switch item {
        case 1:return 1.09*ease(-0.23,0.21,elapsed)*(1-ease(1.58,1.91,elapsed))
        case 2:return 0.43*(1-ease(0.017,0.31,elapsed))
        default:return 0
        }
    }
    func view(_ frame:Basis)->Viewpoint? {
        let a=ease(0,1.86,elapsed)
        func shot(_ eye:V3,_ target:V3,_ lens:Float)->Viewpoint {
            Viewpoint(eye:frame.at(eye),target:frame.at(target),fov:lens-a*0.035)
        }
        switch item {
        case 1:return shot(V3(1.503,1.063,0.022+0.145*a),V3(0.293,0.625,-0.104),0.732)
        case 2:return shot(V3(2.55,0.926,-0.755+0.357*a),V3(0.861,0.63,0.152),0.684)
        case 3:return shot(V3(0.392+0.014*a,1.062,0.168),V3(0.388,0.972,0.455),0.832)
        case 4:
            if tired {return shot(V3(0.972-0.18*a,0.824,-3.68),V3(0.074,0.568,-2.402),0.61)}
            return shot(V3(-0.051+0.117*a,1.254,-1.914),V3(0.012,1.118,-1.229),0.557)
        default:return nil
        }
    }
}

extension Game {
    /// Keep the face above the reply cards, with the car over the far
    /// shoulder. The lens is at chest height and on the speaker's side of Jo.
    func salesConversation()->Viewpoint? {
        let s=state
        guard let d=s.demo,transfer==nil,!s.motoring else {return nil}
        let signed=d.stage == .settle && length_squared(s.velocity)<0.002
        if d.page == .invitation || d.page == .offer || signed {
            let role:ShowroomRole
            switch d.page == .invitation ? nil:d.challenge {
            case .pitch,.wrong:role = .comfort
            case .marina:role = .reg
            case .keep:return nil
            default:role = .imogen
            }
            guard let speaker=showroomActors.first(where:{$0.role==role}),
                  distance_squared(xz(speaker.at),s.pos)<sq(9.1) else {return nil}
            if signed && d.passenger && (d.deal == .pitch || d.deal == .marina),
               let guest=showroomActors.first(where:{$0.role == .imogen}) {
                // Leave the returning car in the foreground of the reunion.
                let a=ease(0,8,d.age),towards=dir(speaker.yaw)
                let centre=lerp(speaker.at,guest.at,0.5)
                let subject=centre+up*(1.44+0.04*a)
                let shoulder=right(towards)*(0.28-0.47*a)
                let eye=centre+v3(towards*(2.225-0.205*a)+shoulder,1.786)
                return Viewpoint(eye:eye,target:subject,fov:0.725)
            }
            let along=unit(s.pos-xz(speaker.at))
            let forward=dir(speaker.yaw)
            let f=length_squared(along)>0.01 ? unit(lerp(forward,along,role == .imogen ? 1:0.385)):forward
            let rightward=right(f)
            let h:Float=role == .imogen ? 1.532:role == .comfort ? 1.756:1.716
            var best:Viewpoint?
            var score:Float = -.infinity
            let car=demoCar ?? ComfortZone.readyCars[1]
            let subject=speaker.at+up*h
            for side:Float in [-1,1] {
                let eye=subject+v3(f*1.22+rightward*side*(role == .imogen ? 0.82:0.60),0.013)
                let target=subject+v3(rightward*side*0.195,role == .imogen ? -0.117:-0.085)
                let candidate=Viewpoint(eye:eye,target:target,fov:role == .imogen ? 0.645:0.778)
                let fit=dot(unit(car.p-xz(eye)),xz(candidate.forward))
                let quality=fit+min(0,car.box.distanceTo(xz(eye))-0.21)*2
                if quality>score {score=quality;best=candidate}
            }
            return best
        }
        guard d.page==nil,let id=d.flash,d.chime>0,
              let evidence=CarEvidence(s,id),evidence.item>0,
              let car=s.parked.first(where:{$0.id==id && $0.storey==s.storey}),
              distance_squared(s.pos,car.p)<sq(4.5) else {return nil}
        let chassis=Chassis.frame(catalog,car.p,car.yaw,car.model,true,car.storey)
        return evidence.view(Chassis(chassis,.zero,0,0).shell)
    }
}

extension Mesh {
    func telltales(_ root:Basis,_ evidence:CarEvidence,_ trim:CarTrim,_ d:Float) {
        let save=t
        defer {t=save}
        t=root
        if evidence.reply>0.015 {
            let amber=rgb(0xff9c22)*evidence.reply
            for s:Float in [-1,1] {
                box(V3(s*0.738,0.561,2.309),V3(0.14,0.061,0.022),amber,.glow)
                box(V3(s*0.695,0.688,-2.402),V3(0.144,0.068,0.024),amber,.glow)
                box(V3(s*0.956,0.716,0.929),V3(0.024,0.051,0.096),amber,.glow)
            }
        }
        guard d<17 else {return}
        let bone=rgb(0xe7debc),brass=rgb(0xc6a778),ash=rgb(0x243031),iron=rgb(0x363833)
        if evidence.tired {
            // The adhesive ghosts a little lighter than the faded enamel.
            let door=trim.door(root,1)
            t=door.moved(V3(0.945,0.611,0.084),pi/2)
            label("DEMONSTRATOR",.zero,V2(1.123,0.110),0x71a2a3,0)
            for i in 0..<8 {
                let a=Float(i)
                box(V3(-0.44+a*0.116,-0.164+0.014*sin(a*10),0.001),V3(0.065+0.052*cos(a),0.007,0.003),brass*0.66,.metal)
            }
            t=root
            // A bent tow ball and two satin tails from the last wedding.
            beam(V3(0,0.261,-2.30),V3(0,0.235,-2.558),0.079,iron,.metal)
            cylinder(V3(0,0.281,-2.55),0.026,0.126,iron,8,.metal)
            cylinder(V3(0,0.348,-2.55),0.046,0.058,brass,8,.metal,top:0.036)
            for side:Float in [-1,1] {
                let bow=V3(0.355,0.789,-2.426),colour=side>0 ? bone:rgb(0xe59291)
                let top=bow+V3(0.111*side,0.052,-0.033)
                let low=bow+V3(0.136*side,-0.015,-0.035)
                beam(bow,top,0.023,colour);beam(top,low,0.027,colour);beam(low,bow,0.024,colour)
                let knot=bow+V3(0.083*side,-0.124,-0.064)
                beam(bow,knot,0.029,colour)
                beam(knot,knot+V3(-0.039*side,-0.188,-0.036),0.027,colour)
            }
        }
        guard d<6 else {return}
        if evidence.tired {
            for side:Float in [-1,1] {
                // Follow the 9.7 degree seat rake in art/Models/trim.py.
                // A sun-bleached bolster with a leather patch sewn over it.
                let hip=V3(side*0.388,0.485,-0.251)
                let seam=rgb(0xd4b38e),leather=rgb(0x644738)
                t=root.moved(hip+V3(side*0.189,-0.052,0.171),0,0.011,0)
                box(.zero,V3(0.066,0.012,0.246),leather)
                box(V3(0,0.007,0),V3(0.059,0.007,0.155),rgb(0x876344))
                for j in 0...6 {
                    let z=Float(j)*0.023-0.075
                    beam(V3(-0.018,0.012,z),V3(0.019,0.012,z+0.008),0.003,seam)
                }
                // The seat back has a different repair on each side.
                let foot=hip+V3(0,-0.1,-0.0954)
                let tilt=root.moved(foot,0,0.170,side*0.029)
                let laid=tilt.moved(V3(side*0.017,0.331,0.002))
                t=laid
                box(.zero,V3(0.224,0.113,0.013),leather)
                box(V3(0,0,0.008),V3(0.215,0.103,0.007),rgb(side>0 ? 0x855c42:0x8b785e))
                for y:Float in [-0.044,0.044] {
                    for i in 0...8 {
                        let x=Float(i)*0.021-0.089
                        box(V3(x,y,0.012),V3(0.012,0.003,0.003),seam)
                    }
                }
                for n in 0..<5 {
                    let x=0.171+0.008*Float(n)
                    beam(V3(x*side,-0.106,0.049),V3(x*side,-0.11+Float(n%3)*0.026,0.048),0.004,brass)
                }
            }
        } else {
            t=root.moved(V3(0.388,0.444,-0.112),-0.04)
            box(.zero,V3(0.413,0.069,0.342),rgb(0x873737))
            box(V3(0,0.036,0),V3(0.396,0.032,0.335),rgb(0xc85539))
            for i in -2...2 {box(V3(Float(i)*0.071,0.054,0),V3(0.028,0.006,0.322),bone)}
            t=root.moved(V3(0,1.008,-1.197),-0.032)
            box(V3(0,0.052,0),V3(0.6,0.144,0.218),rgb(0xab7843))
            box(V3(0,0.122,0),V3(0.61,0.008,0.226),brass)
            box(V3(0,0.129,0),V3(0.572,0.008,0.193),rgb(0x6c4926))
            for i in -2...2 {
                let x=Float(i)*0.102
                let z=Float(i%2)*0.033
                let colour=[0x429b62,0xb85832,0xdfaf43,0xe5e3cf,0xa6c46e][i+2]
                let juice=Float(i%3)*0.012
                cylinder(V3(x,0.159,z),0.047,0.096,rgb(colour),9,.paint,top:0.042)
                cylinder(V3(x,0.205+juice*0.25,z),0.042,0.034+juice*0.5,rgb(colour),9,.paint,top:0.025)
                cylinder(V3(x,0.224+juice*0.55,z),0.026,0.013,bone,9,.matte)
                cylinder(V3(x,0.172,z),0.046,0.021,rgb(i%2==0 ? 0xf3dc8b:0xf7eccc),9,.matte)
            }
            for x:Float in [-0.261,0.261] {
                for off:Float in [-0.078,0.078] {box(V3(x,0.164,off),V3(0.019,0.127,0.016),brass)}
                box(V3(x,0.226,0),V3(0.019,0.017,0.174),brass)
            }
            box(V3(0,0.056,-0.112),V3(0.499,0.098,0.009),bone)
            box(V3(0,0.056,-0.118),V3(0.493,0.09,0.007),rgb(0x21432e))
            label("GARDEN PEAS",V3(0,0.057,-0.125),V2(0.427,0.053),0xe4ebc7,0,back:true)
        }
        guard evidence.item==3 else {return}
        t=root.moved(V3(0.388,0.97,0.482),0,-0.148)
        box(.zero,V3(0.42,0.182,0.109),ash,.rubber)
        box(V3(0,0.007,-0.058),V3(0.369,0.139,0.011),rgb(0x171c21),.instrument)
        let digits=evidence.tired ? "211304":"014206"
        for (i,digit) in digits.enumerated() {
            let x=Float(i)*0.046-0.115
            box(V3(x,0.01,-0.067),V3(0.043,0.075,0.009),rgb(0x303836))
            let flags=[63,6,91,79,102,109,125,7,127,111][digit.wholeNumberValue ?? 0]
            let dark=rgb(0x47483e),lit=rgb(0xfcd698)
            for j in 0...6 {
                let row=(j==0 || j==3 || j==6)
                let offset=V3(row ? 0:j<3 ? 0.012:-0.012,
                              [0.026,0.013,-0.013,-0.026,-0.013,0.013,0][j],0)
                let centre=V3(x,0.011,-0.073)+offset
                let on=flags&(1<<j) != 0
                box(centre,row ? V3(0.022,0.004,0.003):V3(0.004,0.021,0.003),
                    on ? lit:dark,on ? .glow:.matte)
            }
        }
        label("MILES",V3(0,-0.042,-0.068),V2(0.084,0.019),0xbfaa78,0,back:true)
    }
}
