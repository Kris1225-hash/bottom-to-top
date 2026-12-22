import Foundation
import simd

enum PipStage {
    // Match the two profiles of motors.py's hatch windscreen. The wiper
    // blade sits 24 mm proud of the pane, the paper lies inside its gap.
    static let wiper:Basis = {
        let span:Float=0.632
        func pane(_ x:Float,_ v:Float)->V3 {
            let b=V3(x,0.925+0.030*x/span,0.88+0.02*x/span)
            let top=V3(x,1.495+0.013*x/0.46,0.16)
            return b+(top-b)*v
        }
        let x:Float = -0.368
        let v:Float=0.04+(-0.10-x)/0.42*0.07
        let right=unit(pane(-0.10,0.04)-pane(-0.52,0.11))
        let normal=unit(cross(right,pane(x,1)-pane(x,0)))
        let above=unit(cross(normal,right))
        // The blade crosses the plain lower margin, 47 mm from centre.
        return Basis(p:pane(x,v)+normal*0.007+above*0.047,x:right,y:above,z:normal)
    }()
    static func midge(_ c:Catalog)->Basis {Basis(v3(PipCar.bay,c.contactY(PipCar.bay)))}
    static func ground(_ p:V2,_ c:Catalog,_ yaw:Float=0)->Basis {Basis(v3(p,c.contactY(p)),yaw)}
    static func camera(_ c:Catalog)->Basis {ground(Morning.lens,c,PipTripod.lensYaw)}
    static func title(_ c:Catalog,clock:Float=7.8)->Viewpoint {
        PipTitle.hold(board:ground(Morning.board,c),clock:clock)
    }
    static func steps(_ c:Catalog)->Basis {PipLadder.footing(height:{c.contactY($0)})}
    static func ladder(_ p:Morning,_ clock:Float)->PipLadder.Sample {
        PipLadder.sample(clock:clock,climbAt:p.blink+2,supported:p.support,pourUntil:p.blink+1.6)
    }
    static func tripod(_ g:Game,_ p:Morning,_ layout:PipTripod.Layout)->PipTripod.Sample {
        var look:PipTripod.Look?
        if let flash=p.towPassed,p.boat.exists,let road=g.pipTowRoad {
            let q=p.boat.pose(on:road).axle
            let start=flash-p.blink
            look=PipTripod.Look(target:v3(q,g.catalog.contactY(q)+1.34),begins:start,ends:start+3)
        }
        return PipTripod.sample(p.f,layout:layout,look:look)
    }
    static func table(_ c:Catalog)->PipTripod.Layout {
        PipTripod.Layout(ladder:steps(c),midge:midge(c),camera:camera(c),height:c.contactY)
    }
    static func grooming(_ r:Run,_ p:Morning,_ c:Catalog)->PipComb.Pose? {
        guard (26..<39).contains(p.f) else {return nil}
        let floor=c.contactY(PipCar.bay)
        let lady:PipComb.Lady=p.taken ? .taken:p.slid ? .standing:
            .seated(door:p.doorClosed==nil ? PipCar.restDoor:0,tuck:p.doorClosed==nil ? 0:1)
        let owner:PipComb.Print
        switch r.february?.delivery {
        case .hand,.album:owner=p.f>37.83 ? .jo:.loveday
        case .wiper:owner=p.f>37.83 ? .wiper:.loveday
        case .post:owner = .post
        default:owner = .loveday
        }
        return PipComb.sample(sinceFlash:p.f,lady:lady,ground:p.forecourt(c),
                              jo:p.subject(r,c)?.head,attention:p.attention,print:owner,
                              height:{c.contactY(PipCar.bay+$0)-floor})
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
        if p.f>=PipTripod.from && p.f<26 {
            let take=tripod(g,p,table(g.catalog))
            if (15.85...19.75).contains(p.f),let shot=PipTripod.inspect(take,back:p.f>=18.25) {return shot}
            let chin=take.actor.head.p
            if p.f<10.9 {
                return Viewpoint(eye:root.at(V3(-4.98,1.29,0.867)),target:chin-up*0.25,fov:0.892)
            }
            if p.f<21.4 {
                let camera=self.camera(g.catalog)
                return Viewpoint(eye:camera.at(V3(-0.87,1.494,2.81)),target:lerp(chin,camera.at(V3(0,1.1,0)),0.5),fov:0.747)
            }
            return Viewpoint(eye:root.at(V3(-4.43,1.349,-1.794)),target:chin-up*0.19,fov:0.80)
        }
        if let quiet=grooming(s,p,g.catalog) {
            let shot:PipComb.Shot
            if p.f>=35.65 && p.f<=37.42 && quiet.caughtPrint != nil {shot = .print}
            else if (29.79...31.40).contains(p.f) || ((32.17...34.58).contains(p.f) && quiet.stillTurn>0.72) {shot = .hands}
            else {shot = .profile}
            return PipComb.view(shot,quiet,shell:root)
        }
        if p.f>=PipMarch.begin && p.march.time>=PipMarch.runs && !p.boarding,let path=g.pipWalk {
            let face=p.march.frame(on:path,takingLady:!p.taken).titleFace
            let side=mix(0.50,1.31,ease(49.5,53.45,p.march.time))
            return Viewpoint(eye:face.at(V3(side,-0.46,4.35)),target:face.at(V3(-0.05,-0.13,0)),fov:0.677)
        }
        if p.boarding && p.bus.exists,let road=g.pipRoad {
            let bus=PipBusArt.frame(p.bus,on:road,catalog:g.catalog).rig.shell
            if p.f-p.boardingAt<5.22 {
                return Viewpoint(eye:bus.at(V3(-5.58,1.613,0.63)),target:bus.at(V3(-0.998,1.25,2.62)),fov:0.856)
            }
            if p.bus.boardAge>=PipBus.boardingDuration && p.bus.travel<14 {
                return PipBusArt.rearView(bus,following:ease(0,14,p.bus.travel))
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
            if p.clock<3 {return PipTitle.front(tripod:camera(c),clock:p.clock)}
            if p.clock<5.40 {return PipCar.sleepView(shell:shell)}
            if p.clock<7.8 {return PipLadder.gloveView(shell:steps(c),ladder(p,p.clock))}
            return title(c,clock:p.clock)
        }
        if p.slid {
            let t=ease(0,0.91,p.elapsed)
            return Viewpoint(eye:shell.at(V3(-1.83-t*0.82,1.264+t*1.14,0.88-t*4.27)),
                             target:shell.at(V3(mix(-0.31,0.18,t),1.187,0.05)),fov:mix(0.62,1.08,t))
        }
        let t=ease(0.10,1.48,p.elapsed),u=1-t
        let a=title(c,clock:p.woke ?? p.clock)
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
    private var layout:PipTripod.Layout?
    func tripod(_ g:Game,_ p:Morning)->PipTripod.Sample {
        if layout==nil {layout=PipStage.table(g.catalog)}
        return PipStage.tripod(g,p,layout!)
    }
    private var slid=false
    private var blink:Float?
    private var woke,departed,closed:Float?
    func sample(_ g:Game,_ p:Morning,_ shell:Basis)->(PipRain.Frame,PipRain.Yard) {
        if stamp != g.sceneNumber {
            // Loading the same take reuses its impact checkpoints. A new
            // branch invalidates even future drops cast against the old door.
            if p.woke != woke || p.left != departed || p.doorClosed != closed || p.slid != slid || p.blink != blink {
                rain.reset()
            }
            stamp=g.sceneNumber
        }
        if p.woke != woke || p.left != departed || p.doorClosed != closed || p.slid != slid || p.blink != blink {
            if blink != nil {rain.invalidate(from:p.clock-0.025)}
            woke=p.woke;departed=p.left;closed=p.doorClosed;slid=p.slid;blink=p.blink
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
            let a=PipMarchArt.boarding(p.bus,in:bus.rig.shell,on:walk,takingLady:!p.taken)
            if p.bus.exists || !p.boarding {
                let show=a?.frame ?? p.march.frame(on:walk,takingLady:!p.taken)
                let lettering=pipMarch(show,eye:view.eye,panes:panes,seconds:p.f,rear:a?.rear ?? 0)
                pipMarchWords(lettering)
            }
        }
        if p.boat.exists,let road=g.pipTowRoad {
            _=pipTow(p.boat,on:road,catalog:c,run:run,eye:view.eye,glass:panes,lampPower:power)
        }
        let distance2=distance_squared(xz(view.eye),PipCar.bay)
        guard distance2<sq(128),let art=ArtLibrary.shared else {return}
        let level=distance2<sq(23) ? 0:1
        let shell=PipStage.midge(c),board=PipStage.ground(Morning.board,c)
        let steps=PipStage.steps(c)
        if p.f<PipMarch.begin {pipSign(board,level)}
        let tripod=water.tripod(g,p)
        pipTripod(tripod,detail:level,character:p.f>=PipTripod.from && p.f<26,
                  camera:p.f<PipMarch.begin,showCan:p.f>=PipTripod.from,heldLadder:p.kindly) { mesh,card in
            mesh.wetPrints.append((card.face.moved(V3(0,0.008,0.00112)),card.number,card.exposed))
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
        if p.f<39,let radio=art["schoolradio",level] {
            drawModel(radio,steps.moved(V3(0.12,0.794,0.225),0.41),ArtPaint())
        }
        let grooming=PipStage.grooming(run,p,c)
        if let scene=grooming,let lod=PipComb.lod(scene,shell:shell,view:view) {
            pipComb(scene,shell:shell,panes:panes,eye:view.eye,lod:lod,heldLadder:p.kindly) { mesh,face in
                mesh.wetPrints.append((face,1,1))
            }
        }
        if let parked=run.parked.first(where:{$0.id==p.midge}),p.left==nil,!p.taken && distance_squared(parked.p,PipCar.bay)<0.04 {
            let wake:PipCar.Wake=p.slid ? .slideAcross:.stepOut
            let sample=PipCar.sample(clock:p.clock,wokeAt:p.woke,wake:wake,settledAt:p.doorClosed,
                                     lady:p.f>=26 ? .empty:.cue)
            let parkedShot=grooming.map {PipComb.midge(sample,using:$0)} ?? sample
            pipMidge(parkedShot,shell:shell,panes:panes,number:parked.id,colour:parked.color,lamps:p.title || p.slid,
                     outfit:g.dressed,detail:level)
            if run.february?.delivery == .wiper && p.f>=37.83 {
                pipCombPrint(shell.applied(to:PipStage.wiper),heldLadder:p.kindly,drawPencil:false) {mesh,face in
                    mesh.wetPrints.append((face,1,1))
                }
            }
        } else if p.slid && p.f<26 && !p.taken {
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
