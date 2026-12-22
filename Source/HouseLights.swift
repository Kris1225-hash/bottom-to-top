import Foundation
import simd

extension Platers {
    static func frame(_ eye:V3,_ aim:V3,_ fov:Float)->Viewpoint {
        Viewpoint(eye:basis.at(eye),target:basis.at(aim),fov:fov)
    }
    /// A locked camera on the turntable keeps the notch in the same place.
    /// At the mix, alternate longer shots to the tune, always keeping the
    /// active musician above the channel strip.
    static func shot(_ s:Run,_ b:BoxRun,_ catalog:Catalog)->Viewpoint? {
        switch b.stage {
        case .cab:
            if b.spinning {
                return Viewpoint(eye:TramWorks.xyz(-2.12,10.75,-2.72),target:TramWorks.xyz(0.36,0,0),fov:1.096)
            }
            if b.sliding {
                return Viewpoint(eye:TramWorks.xyz(-6.35,2.73,-11.26),target:TramWorks.xyz(0.11,0.917,-6.94),fov:0.979)
            }
            return nil
        case .pages:
            guard let cab=s.redCab,let pose=BoxSeat.pose(b) else {return nil}
            return BoxSeat.view(Chassis.frame(catalog,cab.p,cab.yaw,.taxi,true,cab.storey),pose)
        case .check:
            let drift=sin(b.age*0.44)
            return frame(V3(-0.373,1.811+0.061*drift,4.837),V3(0.03,1.341,2.864),1.027)
        case .decision:
            return frame(V3(0.13,1.645,4.946),V3(-0.463,1.538,3.48),0.851)
        case .answer:
            return frame(V3(-1.42+0.435*sin(b.age*0.25),2.933,-0.21),V3(1.5,1.41,3.86),0.913)
        case .breaktime:
            if !b.panel.encore && b.firstHits==0 {
                return frame(V3(0.573,1.726,4.92),V3(-0.093,1.272,3.39),0.876)
            }
            let move=sin(0.228*b.age)
            return frame(V3(-6.62,2.4+move*0.52,-2.98),V3(1.9,1.9,1.2+move),1.023)
        case .song:
            let beat=Float(b.panel.beat)-(b.panel.encore ? 288:0)
            let pan=sin(beat*pi/32)
            let shot=Int(max(0,beat)/16)
            switch shot {
            case 1,4:
                let side:Float=shot==1 ? 1:-1
                return frame(V3(4.69*side+0.82*pan,2.35+0.31*pan,-1.947),
                             V3(1.23*side,1.862,-5.64),0.956)
            case 3:
                return frame(V3(1.141*pan,2.68,-2.705),V3(-0.58*pan,1.91,-6.31),0.842)
            case 6:
                return frame(V3(7.12,3.4,1.86+1.79*pan),V3(0.882,1.744,-4.5),0.868)
            default:
                return frame(V3(1.318*pan,2.672+pan*0.253,3.162),V3(0,1.882,-5.44),0.912)
            }
        default:return nil
        }
    }
}

extension Mesh {
    /// Physical mixer. All three gates use the channels heard by the player.
    func houseShow(_ s:Run,_ cam:Viewpoint) {
        let b=s.boxOffice
        let board=b?.panel ?? HallDesk()
        if let b,b.onStage {operatorAtDesk(b,cam,s.clock)}
        let playing=b?.stage == .song && !board.countDown
        let time=s.clock
        let beat=playing ? Float(board.beat):time*0.62
        let beatPulse:Float=playing ? 1-ease(0,0.58,beat-floor(beat)):0
        if let m=ArtLibrary.shared?["mirrorball",distance_squared(cam.eye,Platers.xyz(0,6.31,0))<sq(17) ? 0:1] {
            drawModel(m,Platers.basis.moved(V3(0,6.8,0),time*0.592),ArtPaint())
        }
        guard distance_squared(cam.eye,Platers.xyz(0,1.08,3.5))<sq(14) else {return}
        t=Platers.console
        let dark=rgb(0x09131a),alum=rgb(0x84908d),ivory=rgb(0xfbe2af)
        for i in 0..<4 {
            let x:Float=0.303-Float(i)*0.202
            let on=i==3 || board.channels & (1<<i) != 0
            let tone=rgb([0xeb7649,0x4cc3bd,0xeabb43,0xeecda0][i])
            let level:Float=on && playing ? 0.46+0.233*beatPulse+0.128*sin(beat*2.24+Float(i)*1.4):0.071
            box(V3(x,1.074,-0.317),V3(0.151,0.013,0.111),dark)
            for j in 0..<6 {
                let tint=j==5 ? rgb(0xfc4a36):j>3 ? rgb(0xffbc33):rgb(0x45ead1)
                let live=Float(j)/6<level
                box(V3(x,1.085,-0.349+Float(j)*0.014),V3(0.082,0.013,0.0094),
                    live ? tint:tint*0.097,live ? .lit:.matte)
            }
            box(V3(x,1.074,0.142),V3(0.021,0.011,0.434),dark)
            for j in 0..<9 {
                box(V3(x-0.042,1.08,0.339-Float(j)*0.05),V3(j%4==0 ? 0.041:0.017,0.006,0.0036),alum)
            }
            for j in 0...2 {
                let z:Float = -0.205+Float(j)*0.049
                cylinder(V3(x,1.103,z),0.021,0.045,dark,12)
                cylinder(V3(x,1.126,z),0.019,0.006,j==0 ? tone:alum,12,.paint)
                let a=Float(i*11+j*4)
                beam(V3(x,1.132,z),V3(x+0.019*cos(a),1.132,z+0.019*sin(a)),0.004,ivory)
            }
            let bar=board.fader(i)
            box(V3(x,1.103,bar),V3(0.104,0.051,0.061),tone,.paint)
            box(V3(x,1.13,bar),V3(0.105,0.006,0.012),ivory,.metal)
            box(V3(x,1.084,0.382),V3(0.121,0.011,0.02),tone,board.cursor==i ? .lit:.paint)
        }
        for i:Float in [0.665,0.865] {
            let y:Float=1.268
            for k in 0..<3 {
                let a=Float(k)*tau/3+i+beat*1.2
                beam(V3(i,y,-0.285),V3(i+cos(a)*0.078,y,-0.285+sin(a)*0.078),0.009,ivory)
            }
            let a:Float=playing ? -0.183+beatPulse+sin(beat*2+i*15)*0.28:-0.86
            beam(V3(i,1.122,-0.039),V3(i+sin(a)*0.066,1.122+cos(a)*0.066,-0.038),0.004,dark)
        }
        t = .identity
    }
}

extension HallDesk {
    func fader(_ i:Int)->Float {
        func offset(_ value:Int)->Float {value & (1<<i) != 0 ? 0.025:0.311}
        let closed=offset(channels)
        guard let old=thrownFrom,let at=thrownAt else {return closed}
        return mix(offset(old),closed,ease(0,0.36,Float(beat-at)))
    }
    /// The player can move the cursor while the last fader is still
    /// travelling. Let go of its cap before reaching for the next one.
    func palm(_ left:Bool)->V3 {
        let side:Float=left ? 1:-1
        let home=V3(0.235*side,1.177,0.343)
        let elapsed=Float(beat-(thrownAt ?? -100))
        func grip(_ slot:Int)->V3 {
            if (slot<2) != left {return home}
            let x=0.303-Float(slot)*0.202
            return V3(x,1.173,fader(slot)+0.038)
        }
        let previous=thrownLane.map(grip) ?? home
        let pick=next?.lane ?? cursor
        let move=next.map{1-ease(2.0,4,Float($0.beat-beat))} ?? 0
        let selected=grip(pick)
        let desired=lerp(home,selected,move)
        let k=ease(0.54,1.29,elapsed)
        return lerp(previous,desired,k)+up*(sin(pi*k)*0.061)
    }
}

extension Mesh {
    func operatorAtDesk(_ b:BoxRun,_ cam:Viewpoint,_ clock:Float) {
        guard let actor=ArtLibrary.shared?["courier",0] else {return}
        let desk=Platers.console
        let player=Mesh.fabrics(0,true)
        let song=b.stage == .song,talk=b.stage == .answer
        let step=talk ? ease(0.01,0.67,b.age):0
        let seat=Basis(V3(-0.552*step,0.007,0.836),pi)
        let sway=song ? 0.036*sin(Float(b.panel.beat)*pi):0.019*cos(2.23*clock)
        let spine=actor[joint:"torso"].pivot
        let torso=seat.moved(spine,step*0.19,-0.348+sway-0.16*step,0.61*sway)
        let focus=sin(clock*1.214)
        let neck=torso.moved(actor[joint:"head"].pivot-spine,0.173*focus,
                             (song ? 0.226:0.292)+0.027*focus+step*0.173)
        let firstPerson=distance_squared(cam.eye,desk.at(neck.p+up*0.13))<sq(0.595)
        if !firstPerson {
            drawHead(actor[joint:"head"],desk.applied(to:neck),player,.courier,0,clock)
            drawPart(actor[joint:"torso"],desk.applied(to:torso),player)
            for part in ["body","thighL","thighR","shinL","shinR","shoeL","shoeR"] {
                let shape=actor[joint:part]
                drawPart(shape,desk.applied(to:seat.moved(shape.pivot)),player)
            }
        }
        for left in [true,false] {
            let key=left ? "L":"R"
            let side:Float=left ? -1:1
            let arm=actor[joint:"arm"+key],sleeve=actor[joint:"forearm"+key]
            let shoulder=torso.at(arm.pivot-spine)
            let old=song ? b.panel.palm(left):V3(-side*0.285,1.151,0.329)
            let hand=lerp(old,left ? V3(-0.317,1.16,0.32):V3(-0.818,1.208,0.252),step)
            let pose=Reach(shoulder,hand-up*0.009,V3(-side*0.49,-1,0.55),distance(sleeve.pivot,arm.pivot),0.342,V3(0,0,-1))
            if !firstPerson {drawPart(arm,desk.applied(to:pose.upper),player)}
            drawPart(sleeve,desk.applied(to:pose.lower),player)
        }
    }
}
