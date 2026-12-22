import Foundation
import simd

func pipPassingTests(_ c:Catalog,_ check:(Bool,String)->Void)throws {
    guard let road=PipBus.Route(c.world) else {
        check(false,"Pip passing • no Helston coach stop");return
    }
    let bus=PipBus().pose(on:road)
    let path=PipMarch.Route(c,busShell:Basis(v3(bus.p,c.contactY(bus.p)+0.008),bus.yaw,0.014,0))
    let dt:Float=1/60
    let theWiper=V2(-6.976448,16.328106)
    let props=c.vehicles.filter {distance_squared($0.p,theWiper)<sq(14)}.map { PipMarch.Obstacle(hull:$0.box) }
    let parked=[PipMarch.Obstacle.car(PipCar.bay,0,.hatch,.zero)]+props
    let player=PipMarch.Obstacle.foot(theWiper,.zero,PavementContact.joRadius)
    let blocks=parked+[player]
    let walls=c.walls.values.flatMap{$0}.filter {
        distance_squared($0.shape.p,theWiper)<sq(16) && $0.type != 3
    }
    let encoder=JSONEncoder(),decoder=JSONDecoder()
    var old=try decoder.decode(PipMarch.self,from:Data(#"{"time":49.36791,"waiting":true}"#.utf8))
    check(old.valid && old.waiting,"Pip passing • old saves omit the optional passing plan")

    for takingLady in [true,false] {
        var march=PipMarch(),resumed:PipMarch?,events=[PipMarch.Event]()
        var pathOffset:Float=0,minimum=Float.infinity,wallsClear=Float.infinity,carsClear=Float.infinity
        var last=PipMarch.sample(PipMarch.begin,on:path,takingLady:takingLady)
        var biggestStep:Float=0,phaseExact=true,resumeExact=true,waits=0
        for i in 0...1350 {
            let clock=PipMarch.begin+Float(i)*dt
            let more=march.step(dt,secondsFromFlash:clock,on:path,takingLady:takingLady,obstacles:blocks)
            events+=more
            let now=march.frame(on:path,takingLady:takingLady)
            let base=PipMarch.sample(march.time,on:path,takingLady:takingLady)
            let d=distance(xz(now.feet.p),xz(base.feet.p))
            pathOffset=max(d,pathOffset)
            phaseExact = phaseExact && now.footfalls==base.footfalls
            biggestStep=max(biggestStep,distance(now.feet.p,last.feet.p))
            for shape in now.hulls {
                minimum=min(minimum,-player.depth(in:shape))
                wallsClear=min(wallsClear,walls.map{-shape.penetration($0.shape)}.min() ?? .infinity)
                carsClear=min(carsClear,parked.map{-$0.depth(in:shape)}.min() ?? .infinity)
            }
            if resumed != nil {
                let again=resumed!.step(dt,secondsFromFlash:clock,on:path,takingLady:takingLady,obstacles:blocks)
                let frame=resumed!.frame(on:path,takingLady:takingLady)
                resumeExact = resumeExact && resumed!.valid && again==more && resumed!.time==march.time &&
                    frame.feet.p==now.feet.p && frame.board.p==now.board.p && frame.lady?.p==now.lady?.p
            } else if d>0.12 {
                let archive=try encoder.encode(march)
                resumed=try decoder.decode(PipMarch.self,from:archive)
                let invalid=Data(#"{"time":49.5,"waiting":false,"pass":{"start":48.7,"end":50.7,"side":[25,0]}}"#.utf8)
                let damaged=try decoder.decode(PipMarch.self,from:invalid)
                check(!damaged.valid,"Pip passing • archive rejects a lane offset beyond the physical sidestep")
            }
            if march.waiting {waits+=1}
            last=now
            if march.atDoor {break}
        }
        let expected:[PipMarch.Event]=takingLady ? [.takesLady,.raisesBoard,.runs,.atDoor]:[.raisesBoard,.runs,.atDoor]
        let branch=takingLady ? "with lady":"solo"
        check(march.atDoor && waits==0 && events==expected,
              "Pip passing • \(branch) reaches actual coach socket, each cue once, no waiting")
        check(pathOffset>0.20 && pathOffset<0.92 && minimum>0.012 && wallsClear>0 && carsClear>0,
              "Pip passing • \(branch) detours \(pathOffset)m, Jo \(minimum)m, wall \(wallsClear)m, car \(carsClear)m")
        check(resumed != nil && phaseExact && resumeExact && biggestStep<0.095,
              "Pip passing • \(branch) keeps phase and reproduces a mid-sidestep save (\"\(biggestStep)m\" max step)")
    }

    // A save already wedged at the old stopping frame needs room to
    // shift its weight before the next forward stride.
    let stopped=old.time
    var plantedShift=false,heldResume:PipMarch?,recoveredExact=true
    var frozenClear=Float.infinity
    for i in 0...760 {
        let clock=65+Float(i)*dt
        let result=old.step(dt,secondsFromFlash:clock,on:path,takingLady:true,obstacles:blocks)
        let frame=old.frame(on:path,takingLady:true)
        frozenClear=min(frozenClear,frame.hulls.map{ -player.depth(in:$0) }.min() ?? .infinity)
        if heldResume != nil {
            let other=heldResume!.step(dt,secondsFromFlash:clock,on:path,takingLady:true,obstacles:blocks)
            let copy=heldResume!.frame(on:path,takingLady:true)
            recoveredExact = recoveredExact && other==result && old.time==heldResume!.time &&
                copy.feet.p==frame.feet.p && copy.board.p==frame.board.p && copy.lady?.p==frame.lady?.p
        } else if old.time==stopped &&
                  distance(xz(frame.feet.p),xz(PipMarch.sample(stopped,on:path,takingLady:true).feet.p))>0.10 {
            plantedShift=true
            heldResume=try decoder.decode(PipMarch.self,from:encoder.encode(old))
        }
        if old.atDoor {break}
    }
    check(plantedShift && old.atDoor && recoveredExact && frozenClear>0.012,
          "Pip passing • old frozen hold recovers with a serializable planted sidestep")

    // Stationary car and an intentionally closed gate still block the
    // carrier. Vehicles, walls and other walking actors cannot be pushed.
    let obstacle=PipMarch.Obstacle(hull:OBB(V2(-7.69,16.33),V2(4.10,0.60)))
    var boxed=PipMarch()
    for i in 0...817 {
        _=boxed.step(dt,secondsFromFlash:39+Float(i)*dt,on:path,takingLady:true,obstacles:[obstacle,player])
    }
    check(boxed.waiting && boxed.time<50.12 && !boxed.atDoor && boxed.valid,
          "Pip passing • keeps the old safety interlock if the side lane is closed")
}
