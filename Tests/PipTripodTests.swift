import Foundation
import simd

extension Assemblies {
    static func pipTripodChecks(_ art:ArtLibrary,height:@escaping (V2)->Float)throws {
        func require(_ okay:Bool,_ message:String)throws {
            if !okay {throw GameError.message("Two pips tripod • "+message)}
        }
        let bay=V2(-5.38,15.50),photo=PipTripod.cameraMark
        let midge=Basis(v3(bay,height(bay)))
        let table=PipTripod.Layout(ladder:PipLadder.footing(height:height),midge:midge,
                                   camera:Basis(v3(photo,height(photo)),PipTripod.lensYaw),height:height)
        func sample(_ f:Float,_ look:PipTripod.Look?=nil)->PipTripod.Sample {
            PipTripod.sample(f,layout:table,look:look)
        }
        let first=sample(PipTripod.from),seam=PipLadder.savedForWalk(table.ladder)
        try require(distance(first.actor.hips.p,seam)<0.00008 && distance(first.root.p,table.first.p)<0.00008,
                    "the actor jumps at the ladder handoff")
        let start=sample(0),tip=sample(1.75),closed=sample(PipTripod.packed)
        try require(abs(start.camera.lensPoint.y-height(photo)-1.10)<0.007 &&
                    dot(unit(xz(start.camera.head.z)),dir(PipTripod.lensYaw))>0.999 &&
                    tip.camera.head.z.y>0.05 && closed.camera.reduced>0.995,
                    "the tripod loses its exposure axis, tip or pickup stance")
        let arrive=sample(PipTripod.arrive)
        try require(distance(xz(arrive.root.p),photo)<0.93 && table.camera.localPoint(arrive.root.p).z < -0.29 && PipTripod.arrive<11,
                    "Loveday misses the tripod call")
        let ready=sample(26)
        try require(ready.ready && ready.joPrint?.number==1 && (ready.joPrint?.writing ?? 0)>0.99 &&
                    distance(xz(ready.root.p),xz(midge.at(PipTripod.giftMark)))<0.0002,
                    "the pencilled print does not reach the handover stance by F+26")
        try require(distance(xz(ready.can.p),PipTripod.canMark)<0.000002 &&
                    distance(ready.can.p,sample(PipTripod.canDown).can.p)<0.000002,
                    "the can drifts after setting down")

        let source=V3(2,14.3,25),cue=PipTripod.Look(target:source,begins:10.65,ends:11.85)
        let look=sample(11.15,cue),plain=sample(11.15)
        let toward=unit(source-look.actor.head.p)
        try require(look.joLook?.target==source && look.joLook?.weight==1 &&
                    dot(look.actor.head.z,toward)>dot(plain.actor.head.z,toward)+0.30 &&
                    sample(12,cue).joLook==nil && look.root.p==plain.root.p,
                    "a tow cue fails to track or steers Loveday off her path")
        let car=OBB(bay,V2(1.85,3.94)),lady=OBB(bay+V2(-1.72,-0.14),V2(0.49,0.54))
        let door=DoorShape(.hatch)
        let hinged=midge.moved(door.pivot(-1),0.90).moved(-door.pivot(-1))
        let leaf=OBB(xz(hinged.at(V3(-0.865,0,0.19))),V2(0.19,1.13),0.90)
        let mast=OBB(photo,V2(0.22,0.22))
        var last=first
        for i in 1...Int(ceil((26-PipTripod.from)*60)) {
            let f=PipTripod.from+Float(i)/60
            let s=sample(f,cue)
            try require(distance(s.root.p,last.root.p)<0.050 && s.footfalls>=last.footfalls,
                        "a route step skips or rewinds near \(f)")
            let pelvis=s.actor.hips.p
            for hull in [car,lady,leaf,mast] {
                try require(hull.distanceTo(xz(pelvis))>0.18,"a walking body hits an occupied hardpoint near \(f)")
            }
            let boots=[s.actor.left,s.actor.right]
            try require(boots.contains(where:{$0.planted}),"both shoes leave the paving near \(f)")
            for foot in boots where foot.planted {
                let p=foot.sole.p
                try require(abs(p.y-height(xz(p)))<0.004,"a planted shoe floats or sinks near \(f)")
            }
            last=s
        }

        let compare=sample(16.85),memo=sample(19.34)
        try require(compare.papers.count==2 && compare.papers.allSatisfy{$0.exposed>0.65} &&
                    distance(compare.papers[0].face.p,compare.papers[1].face.p)>0.15,
                    "the two positive prints cannot be compared")
        guard let view=PipTripod.inspect(compare),let back=PipTripod.inspect(memo,back:true),
              let pencil=memo.pencil,let written=memo.papers.last,
              let stock=PipTripod.Stock(art,0),let pot=stock.photographer.can else {
            throw GameError.message("Two pips tripod • missing close insert or loaded pack")
        }
        for p in compare.papers {
            let screen=view.project(p.face.p)
            try require(screen.map{abs($0.x)<0.86 && abs($0.y)<0.58} == true && dot(view.eye-p.face.p,p.face.z)>0.3,
                        "the comparison insert loses a photograph")
        }
        let coordinates=written.back.localPoint(pencil.p)
        try require(back.project(written.back.p) != nil && abs(coordinates.z)<0.008 && abs(coordinates.x)<0.035,
                    "the pencil does not write on the visible reverse")
        let vessel=pot.parts.flatMap{lotGullFaces($0,ready.can.moved($0.pivot))}
        let low=vessel.flatMap{[$0.a,$0.b,$0.c]}.map{p in p.y-height(xz(p))}.min() ?? 1
        try require((-0.008...0.018).contains(low),"the can does not rest on the actual paving")
        func actorParts(_ shot:PipTripod.Sample)->[PipLadder.PartPose] {
            let rig=PipLadder.Sample(clock:shot.f,ladder:.identity,can:shot.can,actor:shot.actor,flow:0,
                                     tapIndex:0,footfalls:shot.footfalls,shake:0,handoff:false,elapsed:nil)
            return PipLadder.pose(rig,stock.photographer,useInsert:false,comb:true,radio:false)
        }
        func cameraFaces(_ shot:PipTripod.Sample)->[LotGullTriangle] {
            let q=shot.camera.reduced
            let legs=shot.camera.stand.scaled(V3(1-0.26*q,1-0.296/0.975*q,1-0.26*q))
            return stock.camera.parts.filter{$0.name != "print"}.flatMap {part in
                lotGullFaces(part,(part.name=="stand" ? legs:shot.camera.head).moved(part.pivot))
            }
        }
        let pointSet=[V3(0,0.014,0),V3(-0.019,0.019,0),V3(0.019,0.021,0)]
        for (shot,camera,faces) in [(compare,view,compare.papers.map(\.face)),(memo,back,[written.back])] {
            let figures=actorParts(shot).flatMap{lotGullFaces($0.part,$0.frame)}+cameraFaces(shot)
            for plane in faces {
                for point in pointSet {
                    let ray=plane.at(point)-camera.eye
                    let hidden=figures.contains {face in
                        guard let at=face.ray(camera.eye,ray) else {return false}
                        return (0.001...0.997).contains(at)
                    }
                    try require(!hidden,"the live rig obscures a photograph in the close insert")
                }
            }
        }
        for i in 0...Int(ceil((PipTripod.packed-10.8)*30)) {
            let f=10.8+Float(i)/30,shot=sample(f,cue)
            let camera=LotGullIndex(cameraFaces(shot))
            let can=LotGullIndex(pot.parts.flatMap{lotGullFaces($0,shot.can.moved($0.pivot))})
            for part in actorParts(shot) {
                for tri in lotGullFaces(part.part,part.frame) {
                    let cameraHit=camera.hits(tri){_,_ in false}
                    let canHit=can.hits(tri){p,_ in
                        let q=shot.can.localPoint(p)
                        return part.part.name=="handR" && abs(q.x)<0.018 && abs(q.z)<0.082 && q.y>0.320
                    }
                    try require(cameraHit.isEmpty && canHit.isEmpty,"\(part.part.name) crosses the camera or can near \(f)")
                }
            }
        }
        let near=Mesh(),mid=Mesh(),keep=Basis(V3(2,3,4))
        near.t=keep;near.pipTripod(compare);mid.pipTripod(compare,detail:1)
        try require(near.t.p==keep.p && (8100...12200).contains(near.count/3) && mid.count/3<1850,
                    "the tripod scene duplicates parts or exceeds its draw budget")
    }
}

private extension PipLadder {
    static func savedForWalk(_ ladder:Basis)->V3 {
        let s=sample(clock:descentHandoff+0.002,climbAt:0)
        return ladder.at(s.actor.hips.p)
    }
}
