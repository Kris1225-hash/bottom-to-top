import Foundation
import simd

private struct ScreenBounds {
    var low=V2(repeating:.infinity)
    var high=V2(repeating:-.infinity)
    mutating func take(_ q:V3?,_ seen:inout Bool) {
        guard let q else {seen=false;return}
        let s=V2(0.5+0.5*q.x,0.5-0.5*q.y)
        low=simd_min(low,s)
        high=simd_max(high,s)
    }
    func inside(_ left:Float,_ top:Float,_ right:Float,_ bottom:Float)->Bool {
        low.x>=left && low.y>=top && high.x<=right && high.y<=bottom
    }
    var width:Float {high.x-low.x}
    var format:String {String(format:"%.3f %.3f %.3f %.3f",low.x,low.y,high.x,high.y)}
}

private func corners(_ low:V3,_ high:V3,_ frame:Basis)->[V3] {
    [low.x,high.x].flatMap{x in [low.y,high.y].flatMap{y in [low.z,high.z].map{z in frame.at(V3(x,y,z))}}}
}

private func rectangle(_ centre:V3,_ size:V2,_ frame:Basis)->[V3] {
    corners(centre-v3(V2(size.x,0),size.y)*0.5,centre+v3(V2(size.x,0),size.y)*0.5,frame)
}

private func screen(_ points:[V3],_ view:Viewpoint,_ aspect:Float)->ScreenBounds {
    var b=ScreenBounds(),seen=true
    for p in points {b.take(view.project(p,aspect),&seen)}
    if !seen {return ScreenBounds(low:V2(repeating:-1),high:V2(repeating:2))}
    return b
}

private func clearRay(_ from:V3,_ to:V3,_ mesh:Mesh)->Bool {
    let d=to-from
    for i in stride(from:0,to:mesh.v.count-2,by:3) {
        let a=mesh.v[i].pos,e=mesh.v[i+1].pos-a,f=mesh.v[i+2].pos-a
        let x=cross(d,f),det=dot(e,x)
        if abs(det)<0.0000004 {continue}
        let o=from-a
        let u=dot(o,x)/det
        if u<0 || u>1 {continue}
        let q=cross(o,e),v=dot(d,q)/det
        if v<0 || u+v>1 {continue}
        let t=dot(f,q)/det
        if t>0.001 && t<0.999 {return false}
    }
    return true
}

func pipTitleTests(_ check:(Bool,String)->Void)throws {
    let c=Catalog(Network())
    let board=PipStage.ground(Morning.board,c)
    let midge=PipStage.midge(c),tripod=PipStage.camera(c),steps=PipStage.steps(c)
    let assets=try ArtLibrary.bundled.get()
    guard let car=assets["hatch",0],let rear=car.plates.first(where:\.back),
          let front=car.plates.first(where:{!$0.back}),let lamp=LampRig.fleet[Vehicle.hatch.rawValue] else {
        throw GameError.message("Pip title fixture needs the two native Midge plates and lamps")
    }
    let face=rectangle(V3(0,1,-0.023),V2(1.9,0.8),board)
    let text=rectangle(V3(0,1.114,-0.023),V2(1.538,0.196),board)
        + rectangle(V3(0,0.856,-0.023),V2(0.502,0.178),board)
    let wick=rectangle(V3(0,1,0.026),V2(1.297,0.438),board)
    let plateBack=rectangle(rear.center,rear.size,midge)
    let plateFront=rectangle(front.center,front.size,midge)
    let tail=midge.at(lamp.back)
    let follow=PipTitle.hold(board:board,clock:7.8)
    check(distance(follow.eye,board.at(V3(-0.35,0.446,-3.36)))<0.00001 &&
          distance(follow.target,board.at(V3(0,0.932,0)))<0.00001,
          "title • the first rear frame matches the opening board")
    let later=PipTitle.hold(board:board,clock:26),late=PipTitle.hold(board:board,clock:98)
    check(distance(later.eye,follow.eye)>0.93 && later.eye==late.eye && later.target==late.target &&
          distance(later.eye,PipTitle.hold(board:board,clock:25.8).eye)<0.00001,
          "title • moves across the rear of the real board and settles before the flash")

    var maxSpeed:Float=0,minFloor=Float.infinity,minWidth=Float.infinity
    var clearFace=true,clearInstructions=true
    var previous=follow
    for i in 0...1092 {
        let t=7.8+Float(i)/60
        let view=PipTitle.hold(board:board,clock:t)
        let broad=screen(face,view,16/9)
        let title=screen(text,view,16/9)
        let narrow=screen(text,PipTitle.hold(board:board,clock:t,aspect:4/3),4/3)
        minWidth=min(minWidth,title.width)
        minFloor=min(minFloor,view.eye.y-c.contactY(xz(view.eye)))
        clearFace = clearFace && broad.inside(0.09,0.08,0.91,0.84)
              && title.inside(0.15,0.16,0.85,0.81) && narrow.inside(0.11,0.11,0.89,0.84)
        clearInstructions=clearInstructions && broad.high.y<0.87
        maxSpeed=max(maxSpeed,distance(view.eye,previous.eye)*60)
        previous=view
    }
    check(clearFace && clearInstructions && minWidth>0.45,
          "title • both title lines and the physical face clear the lower instructions • minimum letter width \(minWidth)")
    check(minFloor>0.26 && maxSpeed<0.42,
          "title • steady physical camera above the measured paving • height \(minFloor), speed \(maxSpeed)")

    var oldOcclusion=0,bestOcclusion=0,lit=0
    let mesh=Mesh()
    let times:[Float]=[7.8,9.4,11.1,12.8,14.6,15.1,18.6,21.7,25.75]
    for time in times {
        mesh.reset()
        mesh.pipSign(board)
        let ladder=PipLadder.sample(clock:time,climbAt:28,supported:0,pourUntil:27.6)
        mesh.pipLadder(ladder,shell:steps,character:false,showCan:false)
        let view=PipTitle.hold(board:board,clock:time)
        let mark=screen(plateBack,view,16/9),light=screen([tail],view,16/9)
        let peek=plateBack+[midge.at(rear.center)]
        let score=peek.filter{clearRay(view.eye,$0,mesh)}.count
        if time==times.first {oldOcclusion=score}
        if time>10 && mark.inside(0.1,0.04,0.91,0.88) {bestOcclusion=max(bestOcclusion,score)}
        if light.inside(0.1,0.07,0.95,0.86) && clearRay(view.eye,tail,mesh) {lit+=1}
        print("SHOT\t\(time)\t\(mark.format)\tplate rays \(score)/\(peek.count)\tlamp \(light.format)")
    }
    check(bestOcclusion>=7 && bestOcclusion>oldOcclusion && lit>=4,
          "title • the near tail light and rear registration come clear of the real ladder and sign • rear rays \(oldOcclusion) → \(bestOcclusion), lamp beats \(lit)")

    let expected=tripod.at(V3(0,1.10,0.144))
    let legacy=Viewpoint(eye:expected,target:expected+tripod.rotate(V3(-0.038,-0.143,1)),fov:0.570)
    let first=PipTitle.exposure(tripod:tripod,second:false)
    let second=PipTitle.exposure(tripod:tripod,second:true)
    let firstwide=PipTitle.exposure(tripod:tripod,second:false,aspect:16/9)
    check(first.eye==expected && second.eye==expected && firstwide.eye==expected &&
          PipTitle.front(tripod:tripod,clock:0).eye==expected,
          "photos • both formats and the front pickup keep the physical tripod lens")
    let angles:[Float]=[4/3,16/9]
    var bothVisible=true,clearSquare=true,introVisible=true
    var minOldFirst:Float=1
    for aspect in angles {
        for next in [false,true] {
            let view=PipTitle.exposure(tripod:tripod,second:next,aspect:aspect)
            var head=ScreenBounds(),can=ScreenBounds(),water=ScreenBounds(),seen=true
            for i in 0..<67 {
                // The time at which the player wakes varies. Cover the
                // full physical pose cycle behind both exposures.
                let t=Float(i)*PipLadder.period/66
                let shot=PipLadder.sample(clock:t)
                let actor=steps.applied(to:shot.actor.head).scaled(V3(repeating:PipLadder.figureScale))
                let hair=corners(V3(-0.116,-0.035,-0.130),V3(0.116,0.269,0.117),actor)
                let vessel=steps.applied(to:shot.can)
                for point in hair {
                    head.take(view.project(point,aspect),&seen)
                    if !next && aspect==angles[0],let old=legacy.project(point,aspect) {
                        minOldFirst=min(minOldFirst,0.5-0.5*old.y)
                    }
                }
                for point in corners(V3(-0.103,0,-0.259),V3(0.103,0.365,0.401),vessel) {
                    can.take(view.project(point,aspect),&seen)
                }
                if let pour=shot.pour(shell:steps) {
                    water.take(view.project(pour.centre,aspect),&seen)
                    for age:Float in [0.16,0.31,0.48] {
                        let drop=pour.centre+pour.normal*(pour.speed*age)-up*(PipRain.gravity*0.5*age*age)
                        water.take(view.project(drop,aspect),&seen)
                    }
                }
                if !next {
                    let preview=PipTitle.front(tripod:tripod,clock:t,aspect:aspect)
                    introVisible=introVisible && screen(hair,preview,aspect).inside(0.05,0.073,0.95,0.89) &&
                        screen(plateFront+wick+[midge.at(lamp.front)],preview,aspect).inside(0.035,0.05,0.965,0.90)
                }
            }
            let wickScreen=screen(wick,view,aspect),plate=screen(plateFront,view,aspect)
            print("PLATE\t\(aspect)\t\(next ? 2:1)\thair \(head.format)\tcan \(can.format)\tflow \(water.format)\tWICK \(wickScreen.format)\tBT06 TOP \(plate.format)")
            bothVisible=bothVisible && seen && head.inside(0.06,0.08,0.94,0.79) &&
                can.inside(0.06,0.095,0.94,0.82) && water.inside(0.06,0.1,0.94,0.88)
            if aspect==angles[0] {
                clearSquare=clearSquare && wickScreen.inside(0.132,0.07,0.868,0.91) &&
                    plate.inside(0.132,0.08,0.868,0.91) && head.inside(0.132,0.08,0.868,0.91) &&
                    can.inside(0.132,0.08,0.868,0.91)
            }
        }
    }
    check(minOldFirst<0 && bothVisible && introVisible,
          "photos • both Loveday and the falling water fit the 16:9 and 4:3 optical frames • old head clipped at \(minOldFirst)")
    check(clearSquare,"photos • the actual Midge registration, head, can and WICK lettering survive the square hand-print crop")
}
