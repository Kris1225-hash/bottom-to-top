import Foundation
import simd

enum PipStage {
    static func midge(_ c:Catalog)->Basis {Basis(v3(PipCar.bay,c.contactY(PipCar.bay)))}
    static func ground(_ p:V2,_ c:Catalog,_ yaw:Float=0)->Basis {Basis(v3(p,c.contactY(p)),yaw)}
    static func camera(_ c:Catalog)->Basis {ground(Morning.lens,c,2.827)}
    static func photo(_ c:Catalog,second:Bool)->Viewpoint {
        let cam=camera(c)
        let eye=cam.at(V3(0,1.10,0.53))
        return Viewpoint(eye:eye,target:eye+cam.rotate(V3(0.052,second ? 0.081:-0.133,1)),fov:0.469)
    }
    static func title(_ c:Catalog)->Viewpoint {
        let feet=ground(Morning.board,c)
        return Viewpoint(eye:feet.at(V3(-0.35,0.446,-3.36)),target:feet.at(V3(0,0.932,0)),fov:0.459)
    }
    static func steps(_ c:Catalog)->Basis {PipLadder.footing(height:{c.contactY($0)})}
    static func ladder(_ p:Morning,_ clock:Float)->PipLadder.Sample {
        PipLadder.sample(clock:clock,climbAt:p.blink+2,supported:p.support,pourUntil:p.blink+1.6)
    }
    static func cutaway(_ g:Game,_ p:Morning)->Viewpoint? {
        let s=g.visible
        guard !s.motoring && !s.atDeck && s.job==nil && g.mode == .street && g.lens==nil && !g.flightView,
              distance_squared(s.pos,PipCar.bay)<sq(11.4),s.lift<=0,length_squared(s.velocity)<0.002 else {return nil}
        let root=midge(g.catalog)
        if p.holding {
            let t=p.support
            if t<0.82 {return nil}
            return Viewpoint(eye:root.at(V3(-3.83,2.34,-5.93)),target:root.at(V3(-0.29,1.62,-3.27)),fov:0.922)
        }
        if let flash=p.towPassed,(0.012..<2.9).contains(p.clock-flash),p.boat.exists,let road=g.pipTowRoad {
            let van=p.boat.pose(on:road)
            let t=p.clock-flash
            let eye=root.at(V3(-2.07,1.34,1.17+t*0.81))
            let aim=v3(van.axle,g.catalog.contactY(van.axle)+1.32)
            return Viewpoint(eye:eye,target:aim,fov:mix(0.73,0.44,ease(0.40,2.9,t)))
        }
        if p.f>=PipMarch.begin && p.march.time>=PipMarch.runs && !p.boarding,let path=g.pipWalk {
            let face=p.march.frame(on:path,takingLady:!p.taken).titleFace
            let side=mix(0.50,1.31,ease(49.5,53.45,p.march.time))
            return Viewpoint(eye:face.at(V3(side,-0.46,4.35)),target:face.at(V3(-0.05,-0.13,0)),fov:0.677)
        }
        if p.boarding && p.bus.exists,let road=g.pipRoad {
            let bus=PipBusArt.frame(p.bus,on:road,catalog:g.catalog).rig.shell
            if p.bus.boardAge<5.22 {
                return Viewpoint(eye:bus.at(V3(-5.58,1.613,0.63)),target:bus.at(V3(-0.998,1.25,2.62)),fov:0.856)
            }
            if p.bus.travel<41 {
                let eye=ground(Morning.busStop,g.catalog).at(V3(-3.48,1.271,-9.35))
                return Viewpoint(eye:eye,target:bus.at(V3(0,1.62,-2.94)),fov:0.629-0.217*ease(0,19,p.bus.travel))
            }
        }
        return nil
    }

    static func view(_ p:Morning,_ c:Catalog)->Viewpoint? {
        guard p.cut else {return nil}
        let shell=midge(c)
        if p.title {
            if p.clock<3 {return photo(c,second:false)}
            if p.clock<5.40 {return PipCar.sleepView(shell:shell)}
            if p.clock<7.8 {return PipLadder.gloveView(shell:steps(c),ladder(p,p.clock))}
            return title(c)
        }
        if p.slid {
            let t=ease(0,0.91,p.elapsed)
            return Viewpoint(eye:shell.at(V3(-1.83-t*0.82,1.264+t*1.14,0.88-t*4.27)),
                             target:shell.at(V3(mix(-0.31,0.18,t),1.187,0.05)),fov:mix(0.62,1.08,t))
        }
        let t=ease(0.10,1.48,p.elapsed),u=1-t
        let a=title(c)
        let e=a.eye*u*u*u+shell.at(V3(-3.35,0.027,-4.31))*3*u*u*t +
            shell.at(V3(-6.09,1.14,1.30))*3*u*t*t+shell.at(V3(-2.60,2.14,3.32))*t*t*t
        let q=lerp(a.target,shell.at(V3(-1.381,1.0,-0.32)),ease(0,0.4,t))
        return Viewpoint(eye:e,target:q,fov:mix(a.fov,1.014,ease(0,0.52,t)))
    }
}

/// This belongs to the moving mesh renderer. Scratch saves restore the
/// clock and the previous contacts, never a render cache or a GPU resource.
final class PipWater {
    private lazy var rain=PipRain.Cache()
    private var stamp:UInt?
    private var woke,departed,closed:Float?
    func sample(_ g:Game,_ p:Morning,_ shell:Basis)->(PipRain.Frame,PipRain.Yard) {
        if stamp != g.sceneNumber {
            rain.reset();stamp=g.sceneNumber;woke=nil;departed=nil;closed=nil
        }
        if p.woke != woke || p.left != departed || p.doorClosed != closed {
            rain.invalidate(from:p.clock-0.025)
            woke=p.woke;departed=p.left;closed=p.doorClosed
        }
        let c=g.catalog
        let yard=PipRain.Yard(parked:shell,dryCircle:Morning.stand,height:{c.contactY($0)}) { time in
            if let gone=p.left,time>=gone {return nil}
            let swing=p.woke.map{p.slid ? 0:PipCar.open(at:time-$0)} ?? 0
            let shut=p.doorClosed.map{1-ease($0+0.12,$0+0.74,time)} ?? 1
            return PipRain.Car(shell:shell,door:swing*shut)
        }
        let steps=PipStage.steps(c)
        let result=rain.frame(clock:min(p.clock,p.blink+12),pour:{ time in
            PipStage.ladder(p,time).pour(shell:steps)
        },yard:yard)
        return (result,yard)
    }
}

extension Mesh {
    func pipSign(_ root:Basis,_ detail:Int=0,legs:Bool=true) {
        guard let model=ArtLibrary.shared?["wickflat",min(1,detail)] else {return}
        let keep=t
        defer {t=keep}
        for part in model.parts where legs || part.name=="board" {drawPart(part,root.moved(part.pivot),ArtPaint())}
        t=root
        if detail==0,let eye=eyeForPortraits,distance_squared(eye,root.p)<sq(3.65) {
            label("OBAN",V3(0.03,1.065,0.018),V2(1.417,0.37),0xafa994,0)
            label("RHYL",V3(-0.06,0.973,0.019),V2(1.04,0.35),0xc0bca9,0)
            label("LARNE",V3(0.032,0.943,0.020),V2(1.422,0.375),0xc7c3ac,0)
        }
        label("WICK",V3(0,1,0.026),V2(1.297,0.438),0x152126,0)
        label("HARD SHOULDER",V3(0,1.114,-0.023),V2(1.538,0.196),0xfff0cb,0,back:true)
        label("F M",V3(0,0.856,-0.023),V2(0.502,0.178),0xffb441,0,back:true)
    }

    func pipYard(_ g:Game,_ p:Morning,_ view:Viewpoint,_ panes:Mesh,_ water:PipWater,_ pools:inout [TrafficPool],_ power:Float) {
        let keep=t
        defer {t=keep}
        let run=g.visible,c=g.catalog
        if p.bus.exists,let road=g.pipRoad,let frame=pipBus(p.bus,on:road,catalog:c,run:run,eye:view.eye,glass:panes) {
            if let pool=PipBusArt.lamps(p.bus,frame,eye:view.eye,power:power) {pools.append(pool)}
        }
        if p.f>=PipMarch.begin,let walk=g.pipWalk,let road=g.pipRoad {
            let bus=PipBusArt.frame(p.bus,on:road,catalog:c)
            let a=p.bus.boarding.map {PipMarch.boarding($0,in:bus.rig.shell,on:walk,takingLady:!p.taken)}
            if p.bus.exists || !p.boarding {
                let show=a ?? p.march.frame(on:walk,takingLady:!p.taken)
                let lettering=pipMarch(show,eye:view.eye,panes:panes,seconds:p.f)
                t=lettering.title
                label("HARD SHOULDER",V3(0,0.112,0.005),V2(1.503,0.195),0xfff0cb,0)
                label("F M",V3(0,-0.135,0.005),V2(0.502,0.172),0xffb441,0)
                t=lettering.wick
                label("WICK",V3(0,0,0.006),V2(1.297,0.438),0x152126,0)
            }
        }
        if p.boat.exists,let road=g.pipTowRoad {
            _=pipTow(p.boat,on:road,catalog:c,run:run,eye:view.eye,glass:panes,lampPower:power)
        }
        let distance2=distance_squared(xz(view.eye),PipCar.bay)
        guard distance2<sq(128),let art=ArtLibrary.shared else {return}
        let level=distance2<sq(23) ? 0:1
        let shell=PipStage.midge(c),board=PipStage.ground(Morning.board,c)
        let lamp=PipStage.camera(c),steps=PipStage.steps(c)
        func object(_ name:String,_ root:Basis,_ mid:Int?=nil) {
            if let model=art[name,mid ?? level] {drawModel(model,root,ArtPaint())}
        }
        if p.f<PipMarch.begin {pipSign(board,level)}
        if p.f<40 {
            object("portraitkit",lamp)
            if p.f<=1.63 && cos(p.clock*(p.f < -3 ? 5.2:15.2))>0 {
                t=lamp;crown(V3(0,1.0475,0.067),V3(0.011,0.011,0.011),rgb(0xff3721),7,.glow)
            }
        }
        let ladder=PipStage.ladder(p,p.clock)
        let insert=p.title && p.clock>=5.4 && p.clock<7.8
        pipLadder(ladder,shell:steps,detail:level,insertGlove:insert,character:!ladder.handoff,
                  showCan:!ladder.handoff,models:art)
        if insert {
            let can=steps.applied(to:ladder.can)
            t=PipLadder.canInk(can)
            label("GRAVES ONLY",V3(0,0,0.001),V2(0.143,0.023),0x262b27,0)
            t=PipLadder.gloveInk(can)
            for (i,word) in ["WICK","RAIN","LADY","£640","MILK"].enumerated() {
                let y=0.022-Float(i)*0.0115
                label(word,V3(0,y,0.0018),V2(0.036,0.008),0x1f3863,0)
                if i<3 {beam(V3(-0.021,y-0.001,0.002),V3(0.021,y+0.001,0.002),0.0012,rgb(0x1a3149))}
            }
        }
        if p.f<39 {object("schoolradio",steps.moved(V3(0.12,0.794,0.225),0.41))}
        if let parked=run.parked.first(where:{$0.id==p.midge}),p.left==nil,!p.taken && distance_squared(parked.p,PipCar.bay)<0.04 {
            let wake:PipCar.Wake=p.slid ? .slideAcross:.stepOut
            let sample=PipCar.sample(clock:p.clock,wokeAt:p.woke,wake:wake,settledAt:p.doorClosed,
                                     lady:p.f>=26 ? .empty:.cue)
            pipMidge(sample,shell:shell,panes:panes,number:parked.id,colour:parked.color,lamps:p.title || p.slid,
                     outfit:g.dressed,detail:level)
        } else if p.slid && p.f<39 && !p.taken {
            let base=Basis(v3(PipCar.ladyMark,0),pi-0.12)
            pipLadyBase(shell.applied(to:base))
            pipLady(PipLady.upright(base.moved(V3(0,0.047,0))),shell:shell,panes:panes,detail:level)
        }
        if distance2<sq(38) {
            let (rain,yard)=water.sample(g,p,shell)
            panes.pipWetGround(rain,yard:yard,detail:level)
            if p.left==nil {panes.pipRainOnCar(rain,eye:view.eye,detail:level)}
            if p.f<6 {panes.pipRainAir(rain,eye:view.eye,forward:view.forward,detail:level)}
        }
    }
}
