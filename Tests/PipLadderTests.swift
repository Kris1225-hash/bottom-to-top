import Foundation
import simd

extension Assemblies {
    static func pipLadderChecks(_ art:ArtLibrary)throws {
        func require(_ okay:Bool,_ text:String)throws {
            if !okay {throw GameError.message("Two pips ladder • "+text)}
        }
        guard let stock=PipLadder.Stock(art),let low=PipLadder.Stock(art,1),
              let stairs=stock.ladder,let vessel=stock.can,let insert=stock.mitten else {
            throw GameError.message("Two pips ladder • the pips/pipskit pack is missing")
        }
        let rig=LotGullIndex(stairs.parts.flatMap{lotGullFaces($0,Basis($0.pivot))})
        let can=LotGullIndex(vessel.parts.flatMap{lotGullFaces($0,Basis($0.pivot))})
        func local(_ tri:LotGullTriangle,_ frame:Basis)->LotGullTriangle {
            LotGullTriangle(a:frame.localPoint(tri.a),b:frame.localPoint(tri.b),
                            c:frame.localPoint(tri.c),m:tri.m)
        }
        let a=PipLadder.heelA,b=PipLadder.heelB,c=PipLadder.heelC,d=PipLadder.heelD
        let start=PipLadder.sample(clock:0),heel=PipLadder.sample(clock:PipLadder.period*0.5)
        var prior=Float.infinity
        for i in 0...20 {
            let p=PipLadder.rock(PipLadder.fullRock*Float(i)/20)
            try require(distance(p.at(a),a)<0.000002 && distance(p.at(b),b)<0.000002,
                        "the diagonal support feet slide as the ladder rocks")
            let toe=p.at(c).y
            try require(toe >= -0.000001 && toe<=prior,"the short foot penetrates the paving")
            prior=toe
        }
        try require(abs(heel.ladder.at(c).y)<0.000004 && (0.015...0.018).contains(heel.ladder.at(d).y),
                    "the 17 mm short foot does not land on the opposite pair of heels")
        let brace=PipLadder.sample(clock:PipLadder.period*0.5,supported:1)
        try require(brace.ladder.p == .zero && brace.shake==0 && brace.tapIndex==heel.tapIndex,
                    "the rear rail hold does not suppress the rock")
        let mark=PipLadder.braceMarks(.identity)
        try require(mark.feet.z < -0.60 && mark.yaw==0 && mark.leftHand.z<0 && mark.rightHand.z<0,
                    "Jo's hold mark obstructs the climbing side")
        let repeated=PipLadder.sample(clock:PipLadder.period)
        try require(distance(start.can.p,repeated.can.p)<0.00001 &&
                    distance(start.actor.takeR.wrist,repeated.actor.takeR.wrist)<0.00001,
                    "the pouring action jumps at its seam")

        guard let pour=start.pour(shell:.identity) else {throw GameError.message("Two pips ladder • empty rose")}
        try require(distance(pour.centre,V3(0.02,2.60,1.15))<0.004 &&
                    distance(pour.normal,unit(V3(-0.06,-0.12,0.99)))<0.001 && pour.radius==0.037,
                    "the calibrated opening pour does not come from the brass hole circle")
        let ink=PipLadder.gloveInk(start.can)
        let gloveView=PipLadder.gloveView(shell:.identity,start)
        try require(gloveView.project(ink.p) != nil && dot(gloveView.eye-ink.p,ink.z)>0.2,
                    "the close insert cannot see the writing face")

        var seen=Set<Int>()
        let climbAt:Float=37
        var previous=V3.zero
        for scene in 0..<3 {
            let descentStart:Float=scene==2 ? 28:climbAt
            let cap=scene==0 ? PipLadder.period:PipLadder.descentHandoff
            for i in 0...Int(ceil(cap*60)) {
                let t=Float(i)/60
                let shot=PipLadder.sample(clock:scene==0 ? t:descentStart+t,
                                          climbAt:scene==0 ? nil:descentStart)
                let pose=PipLadder.pose(shot,stock,useInsert:false,comb:true,radio:false)
                let rigPose=shot.actor
                try require(rigPose.left.planted || rigPose.right.planted,"neither boot supports Loveday")
                if scene>0,i>0 {
                    try require(distance(previous,rigPose.hips.p)<0.068,"a descent frame teleports the pelvis")
                }
                previous=rigPose.hips.p
                for part in pose {
                    let tag="\(part.part.name) at \(t)"
                    let world=lotGullFaces(part.part,part.frame)
                    let shoe=part.part.name=="shoeL" ? rigPose.left:part.part.name=="shoeR" ? rigPose.right:nil
                    if let shoe {
                        try require(distance(part.frame.p,shoe.ankle.p)<0.0025,tag+" leaves the planted sole")
                        if shoe.planted && shoe.tread>=1 {
                            seen.insert(shoe.tread)
                            let probes:[Float]=[-0.043,0.025,0.080,0.116,0.138]
                            let valid=probes.contains {z in
                                let world=shoe.sole.at(V3(0,0.05,z))
                                let localPoint=shot.ladder.localPoint(world)
                                let down=V3(0,-1,0)
                                return rig.faces.contains {tri in
                                    guard let distance=tri.ray(localPoint,down) else {return false}
                                    return abs(distance-0.05)<0.006
                                }
                            }
                            try require(valid,tag+" has no real tread under the shoe")
                        }
                    }
                    for tri in world {
                        let panel=local(tri,shot.ladder)
                        let fitted=shoe.map{shot.ladder.localPoint($0.sole.p).y}
                        let rail=part.part.name=="handL" && rigPose.takeL.hold == .rail
                        let inter=rig.hits(panel){p,_ in
                            if let sole=fitted,abs(p.y-sole)<0.004 && p.y>=0 {return true}
                            return rail && p.x>0.15 && p.x<0.24
                        }
                        try require(inter.isEmpty,tag+" crosses a ladder part")
                        let tank=local(tri,shot.can)
                        let clash=can.hits(tank){p,_ in
                            guard part.part.name=="handR" else {return false}
                            // Intentional glove contact with the two handle
                            // bars, not a waiver for the tank or its lid.
                            let rear=abs(p.x)<0.013 && (-0.261 ... -0.153).contains(p.z) && (0.127...0.255).contains(p.y)
                            let top=abs(p.x)<0.014 && (-0.078...0.063).contains(p.z) && p.y>0.329
                            return rear || top
                        }
                        try require(clash.isEmpty,tag+" crosses the can away from its handles")
                    }
                }
            }
        }
        try require(seen.isSuperset(of:[1,2,3,4,5,6]),"the descent skips a real rung")
        let done=PipLadder.sample(clock:climbAt+PipLadder.descentHandoff+0.002,climbAt:climbAt)
        try require(done.handoff && done.footfalls==11 && !done.pouring &&
                    done.actor.left.tread==0 && done.actor.right.tread==0,
                    "the performance does not leave a grounded walking handoff")
        let feet=done.actor.hips.p-up*(0.91*PipLadder.figureScale)
        let offset=feet-PipLadder.walkMark
        try require(length(xz(offset))<0.003 && abs(offset.y)<0.009,
                    "the handoff would snap to its ground mark by \(offset)")
        let late=PipLadder.sample(clock:1000,climbAt:climbAt)
        try require(distance(done.can.p,late.can.p)<0.006 && late.footfalls==done.footfalls,
                    "the open ladder and can keep moving after the finish")

        let parked=Basis(V3(0.32,0,3.20))
        let yard=PipRain.Yard(parked:parked,dryCircle:.zero,height:{_ in 0})
        let rain=PipRain.Cache(models:art)
        var reachedBonnet=false, wetGlass=false
        for i in 0...150 {
            let frame=rain.frame(clock:Float(i)/60,pour:{PipLadder.sample(clock:$0).pour(shell:.identity)},yard:yard)
            for impact in frame.impacts {
                let p=parked.localPoint(impact.point)
                reachedBonnet = reachedBonnet || (impact.surface == .body && (0.75...1.08).contains(p.y) && p.z>0.8)
                wetGlass = wetGlass || impact.surface == .glass
            }
        }
        try require(reachedBonnet && wetGlass,"the swinging rose never throws water up to the bonnet and glass")

        let artMesh=Mesh(),held=Basis(V3(2,3,-1),0.4)
        artMesh.t=held
        artMesh.pipLadder(start,shell:.identity,insertGlove:true,models:art)
        let close=artMesh.count/3
        try require((8_000...12_400).contains(close) && artMesh.t.p==held.p,
                    "the close rig has a duplicate arm or excessive geometry")
        let poses=PipLadder.pose(start,stock,useInsert:true,comb:false,radio:false)
        let glove=poses.first{$0.part.name==insert.parts.first?.name && $0.part.pieces.count==insert.parts[0].pieces.count &&
                             distance($0.frame.p,start.can.p)<0.000002}
        try require(glove != nil,"the insert glove does not share the real can mount")
        let little=PipLadder.pose(start,low,useInsert:false,comb:true,radio:false)
            .reduce(0){count,p in count+p.part.pieces.reduce(0){$0+$1.faces.count}}
        try require(little<1350,"the mid-distance pose retains the close-up portrait")
    }
}
