import Foundation
import simd

func pipMarchTests(_ catalog:Catalog,_ check:(Bool,String)->Void)throws {
    let world=catalog.world
    guard let route=PipBus.Route(world) else {check(false,"Pip march • Helston stop exists");return}
    let bus=PipBus().pose(on:route)
    let shell=Basis(v3(bus.p,catalog.contactY(bus.p)+0.008),bus.yaw,0.014,0)
    let path=PipMarch.Route(catalog,busShell:shell)
    let dt:Float=1/60
    let loaded=PipMarch.sample(39,on:path,takingLady:true)
    let solo=PipMarch.sample(39,on:path,takingLady:false)
    check(distance(xz(loaded.feet.p),PipCar.bay+V2(-2.26,-0.98))<0.0001 &&
          loaded.lady.map{distance(xz($0.p),PipCar.boardFeet)<0.0002}==true && solo.lady==nil &&
          solo.leftHand==nil,"Pip march • exact Midge and Lady wakes, including the branch Jo already took")
    check(distance(xz(loaded.board.p),PipMarch.sign)<0.0002 && !loaded.takingBoard &&
          dot(loaded.wickFace.z,loaded.titleFace.z)<(-0.9999) &&
          loaded.wickFace.p.z>loaded.titleFace.p.z,"Pip march • Wick towards the yard, title towards the first camera")

    let vehicles=catalog.vehicles.filter{distance_squared($0.p,V2(-7,25))<sq(63)}
    let walls=catalog.walls.values.flatMap{$0}.filter{
        distance_squared($0.shape.p,V2(-7,25))<sq(62) && $0.type != 3
    }
    for takingLady in [false,true] {
        var previous=PipMarch.sample(39,on:path,takingLady:takingLady)
        var edge=Float.infinity,park=edge,wall=edge,peak:Float=0
        var maxStep:Float=0,maxBoardStep:Float=0,maxHand:Float=0,maxLeft:Float=0
        var feet=0,continuous=true,heldClearance=Float.infinity
        for i in 1...1140 {
            let t=39+Float(i)*dt
            let now=PipMarch.sample(t,on:path,takingLady:takingLady)
            edge=min(edge,world.edgeDistance(xz(now.feet.p)))
            maxStep=max(maxStep,distance(previous.feet.p,now.feet.p))
            maxBoardStep=max(maxBoardStep,distance(previous.titleFace.p,now.titleFace.p))
            peak=max(peak,now.pace)
            continuous = continuous && now.footfalls>=feet && now.pace.isFinite
            feet=now.footfalls
            if let hand=now.rightHand {maxHand=max(maxHand,distance(hand,now.feet.at(V3(0.225,1.214,0.04))))}
            if let hand=now.leftHand {maxLeft=max(maxLeft,distance(hand,now.feet.at(V3(-0.225,1.214,0.04))))}
            if let lady=now.lady,(48...56).contains(t) {
                heldClearance=min(heldClearance,lady.p.y-catalog.contactY(xz(lady.p)))
            }
            for shape in now.hulls {
                park=min(park,vehicles.map{-shape.penetration($0.box)}.min() ?? .infinity)
                wall=min(wall,walls.map{-shape.penetration($0.shape)}.min() ?? .infinity)
            }
            previous=now
        }
        check(continuous && feet>30 && (3.50...4.2).contains(peak) && edge>0.33 && maxStep<0.090,
              "Pip march • \(takingLady ? "loaded":"solo") 35.9m route, footfalls and smooth floor transitions")
        check(wall>0.005 && park>0.018 && maxBoardStep<0.10,
              "Pip march • \(takingLady ? "loaded":"solo") moving flat and figures avoid the real posts, phone and parked Midge")
        check(maxHand<0.545 && (!takingLady || maxLeft<0.53 && heldClearance>0.50),
              "Pip march • \(takingLady ? "loaded":"solo") grips stay in sleeve range and the carried Lady's shoes are up")

        let end=PipMarch.sample(58,on:path,takingLady:takingLady)
        let target=PipBus.sockets(0,takingLady:takingLady)
        let screen=shell.applied(to:target.board)
        let busEntry=PipMarch.boarding(target,in:shell,on:path,takingLady:takingLady)
        let direct=distance(end.feet.p,shell.at(target.loveday.p))<0.0001 &&
            end.feet.z==busEntry.feet.z && end.board.p==busEntry.board.p &&
            end.radio.p==busEntry.radio.p && end.tripod.p==busEntry.tripod.p &&
            end.lady?.p==busEntry.lady?.p && distance(end.titleFace.p,screen.at(V3(0,0,0.0183)))<0.0002 &&
            dot(end.titleFace.z,screen.z)>0.9998
        check(direct,"Pip march • \(takingLady ? "loaded":"solo") exact cut to the Wren’s fared passenger slots and title")
    }

    let lodged=PipMarch.socketsForTest(4.60,in:shell,on:path)
    check(lodged.sit>0.98 && lodged.ladySit>0.98 && lodged.leftHand==nil && lodged.rightHand==nil &&
          dot(lodged.titleFace.z,shell.z)<(-0.999),"Pip march • title faces out of the rear pane after the handoff")

    do {
        var march=PipMarch(),events=[PipMarch.Event]()
        let half=PipMarch.sample(49.85,on:path,takingLady:true)
        let jo=PipMarch.Obstacle.foot(xz(half.feet.p),.zero,0.47)
        let scenery=vehicles.map{PipMarch.Obstacle(hull:$0.box)}
        var held=false,waited=0
        for i in 0..<780 {
            let t=39+Float(i)*dt
            events+=march.step(dt,secondsFromFlash:t,on:path,takingLady:true,obstacles:scenery+[jo])
            if march.waiting {
                held=true;waited+=1
                let frame=march.frame(on:path,takingLady:true)
                if frame.pace>0.001 {held=false}
            }
        }
        check(held && waited>75 && (48.0...49.9).contains(march.time) && !march.atDoor,
              "Pip march • the compound pose waits when Jo blocks the verge and cannot announce boarding early")

        var resumed=try JSONDecoder().decode(PipMarch.self,from:JSONEncoder().encode(march))
        var exact=resumed.valid
        for i in 0..<880 {
            let time=52+Float(i)*dt
            let a=march.step(dt,secondsFromFlash:time,on:path,takingLady:true,obstacles:scenery)
            let b=resumed.step(dt,secondsFromFlash:time,on:path,takingLady:true,obstacles:scenery)
            exact = exact && a==b && march.time==resumed.time &&
                march.frame(on:path,takingLady:true).titleFace.p==resumed.frame(on:path,takingLady:true).titleFace.p
            events+=a
            if march.atDoor {break}
        }
        check(exact && march.atDoor && events==[.takesLady,.raisesBoard,.runs,.atDoor],
              "Pip march • saved hold resumes the same frame and emits each due action once")
    }

    let running=PipMarch.sample(51.5,on:path,takingLady:true)
    let f=dir(yawOf(xz(running.feet.z))),transverse=right(f)
    let start=xz(running.feet.p)+transverse*6
    let drive=PavementContact.Motion(from:start,to:start-transverse*12,yaw:yawOf(-transverse),
                                      endYaw:yawOf(-transverse),model:.hatch)
    let retreat=PavementContact.Motion(from:start,to:start+transverse*3,yaw:drive.yaw,
                                        endYaw:drive.yaw,model:.hatch)
    check(running.stop(drive).map{(0.20...0.65).contains($0)}==true && running.stop(retreat)==nil &&
          running.footObstacles(near:xz(running.feet.p)).count==3,
          "Pip march • reciprocal swept contacts and a free retreat beside the rigid props")
}

private extension PipMarch {
    static func socketsForTest(_ age:Float,in shell:Basis,on route:Route)->Frame {
        boarding(PipBus.sockets(age,takingLady:true),in:shell,on:route,takingLady:true)
    }
}
