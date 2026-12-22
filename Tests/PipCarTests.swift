import Foundation
import simd

extension Assemblies {
    static func pipCarChecks(_ art:ArtLibrary)throws {
        func require(_ condition:Bool,_ message:String)throws {
            if !condition {throw GameError.message("Two pips • "+message)}
        }
        guard let car=PipCar.Trim(art),let rig=PipCar.JoRig(RigOut(),art),
              let panel=car.panel,let cabin=car.cabin else {
            throw GameError.message("Two pips • missing Midge, portrait or seat stock")
        }
        func meshFaces(_ mesh:Mesh)->[LotGullTriangle] {
            stride(from:0,to:mesh.v.count,by:3).map {i in
                let a=mesh.v[i],b=mesh.v[i+1],c=mesh.v[i+2]
                return LotGullTriangle(a:a.pos,b:b.pos,c:c.pos,m:Paint(rawValue:a.mat) ?? .matte)
            }
        }
        func vertices(_ tris:[LotGullTriangle])->[V3] {tris.flatMap{[$0.a,$0.b,$0.c]}}
        func hasContact(_ tris:[LotGullTriangle],_ index:LotGullIndex,
                        ignore:(V3,Paint)->Bool={_,_ in false})->Bool {
            tris.contains{!index.hits($0,ignore).isEmpty}
        }
        let hull=LotGullIndex(lotGullFaces(car.skin.body,.identity)+lotGullFaces(car.windscreen,.identity))
        let dash=LotGullIndex(lotGullFaces(cabin,Basis(Vehicle.hatch.eye)))
        func leaf(_ angle:Float)->LotGullIndex {
            let frame=PipCar.leftDoor(.identity,angle)
            return LotGullIndex(lotGullFaces(car.skin.left,frame)+lotGullFaces(car.port,frame)
                + lotGullFaces(panel,PipCar.Trim.doorPanel(frame,-1)))
        }

        let staticDoor=leaf(0)
        let rawPivot=PipCar.shape.pivot(-1)
        for f:Float in [0,0.1,PipCar.contactAngle,PipCar.wideDoor] {
            try require(distance(PipCar.leftDoor(.identity,f).at(rawPivot),rawPivot)<0.00001,
                        "the real near-side hinge translates with angle")
        }
        let base=Mesh()
        let sleeping=PipCar.sample(clock:3)
        guard let jo=sleeping.jo,let disk=sleeping.platter,let lady=sleeping.lady else {
            throw GameError.message("Two pips • incomplete opening")
        }
        try require(jo.asleep && sleeping.door==0 && !sleeping.handOff,"opening does not show sleeping Jo")
        base.pipLadyBase(disk)
        let platter=meshFaces(base)
        try require(!hasContact(platter,leaf(PipCar.contactAngle-0.003)) &&
                    hasContact(platter,leaf(PipCar.contactAngle+0.003)),
                    "heel stay contact disagrees with throw cue")
        let ladyMesh=Mesh()
        ladyMesh.pipLady(lady,shell:.identity,panes:nil)
        try require(abs((ladyMesh.v.map(\.pos.y).min() ?? 0)-0.047)<0.0015,
                    "the shoes no longer stand on the platter")
        try require(!hasContact(meshFaces(ladyMesh),leaf(PipCar.contactAngle)),
                    "the door meets the lady before meeting the heel stay")

        let view=PipCar.sleepView(shell:.identity)
        let glass=lotGullFaces(car.port,.identity)
        let opaque=hull.faces+staticDoor.faces.filter{$0.m != .clearCab}
        func ray(_ q:V3,_ geometry:[LotGullTriangle])->Bool {
            geometry.contains {f in
                let t=f.ray(view.eye,q-view.eye) ?? -1
                return (0.001..<0.999).contains(t)
            }
        }
        let mouthAndEyes=rig.pose(jo).filter{$0.0.name=="closed"}
        let face=mouthAndEyes.flatMap{vertices(lotGullFaces($0.0,$0.1))}
        try require(face.count==36,"the insert is missing the stock sleeping eyelids")
        try require(face.allSatisfy{p in
            guard let q=view.project(p) else {return false}
            return abs(q.x)<0.68 && abs(q.y)<0.60 && ray(p,glass) && !ray(p,opaque)
        },"the sleeping eye line has been cropped or hidden by the sash")
        let wakeRig=rig.pose(PipCar.sample(clock:1.60,wokeAt:1.20).jo!)
        try require(wakeRig.contains{$0.0.name=="cheek" && !$0.0.pieces.isEmpty},
                    "the wake pose has no face pressure strip")

        for wake in [PipCar.Wake.stepOut,.slideAcross] {
            let end=wake == .stepOut ? PipCar.joHandoff:PipCar.slideHandoff
            for i in 0...Int(ceil(end*60)) {
                let time=Float(i)/60
                let sample=PipCar.sample(clock:time,wokeAt:0,wake:wake)
                if let jo=sample.jo {
                    let door=wake == .stepOut ? leaf(sample.door):staticDoor
                    for (part,pose,_) in rig.pose(jo) {
                        let tris=lotGullFaces(part,pose)
                        let tag="\(wake) at \(time), \(part.name)"
                        try require(!hasContact(tris,hull),tag+" crosses body or windscreen")
                        try require(!hasContact(tris,dash),tag+" crosses stock dashboard")
                        try require(!hasContact(tris,door),tag+" crosses the near-side leaf or liner")
                    }
                } else {
                    try require(time>=end && sample.handOff,"Jo's handoff happens before the feet have cleared")
                }
                if wake == .slideAcross {
                    try require(sample.door==0 && !sample.impact,"drive shortcut opens the passenger door")
                }
            }
        }

        let knitting=Mesh(),panes=Mesh()
        for i in 0...Int(ceil(PipCar.stillAt*60)) {
            let time=Float(i)/60,sample=PipCar.sample(clock:time,wokeAt:0)
            knitting.reset();panes.reset()
            guard let lady=sample.lady else {throw GameError.message("Two pips • lost the lady during fall")}
            knitting.pipLady(lady,shell:.identity,panes:panes)
            let tris=meshFaces(knitting)+meshFaces(panes)
            try require(!hasContact(tris,hull) && !hasContact(tris,dash),
                        "the lady passes through the Midge at \(time)")
            try require(!hasContact(tris,leaf(sample.door)),"the lady passes through the door at \(time)")
            try require(knitting.v.allSatisfy{$0.pos.y >= 0},"the lady passes beneath the ground at \(time)")
        }
        for i in 0...45 {
            let time=4+Float(i)/60
            let sample=PipCar.sample(clock:time,wokeAt:0,settledAt:4)
            knitting.reset();panes.reset()
            knitting.pipLady(sample.lady!,shell:.identity,panes:panes)
            let tris=meshFaces(knitting)+meshFaces(panes)
            try require(!hasContact(tris,hull) && !hasContact(tris,dash) && !hasContact(tris,leaf(sample.door)),
                        "a packed leg crosses the car as the latch closes at \(time-4)")
        }
        let stop=PipCar.sample(clock:5,wokeAt:0,settledAt:4)
        try require(stop.door==0 && stop.handOff && stop.impact && stop.catchSound,
                    "seat, latch and story cues do not settle")
        let dropped=PipCar.landedBase()
        try require(distance(stop.platter!.p,dropped.p)<0.0001 && stop.platter!.y==up,
                    "the dropped platter moves after it has settled")

        var area=Int.max
        for detail in 0...2 {
            knitting.reset();panes.reset()
            let preserve=Basis(V3(-1,2,3),0.31)
            knitting.t=preserve
            knitting.pipLadySeat(.identity,panes:panes,detail:detail)
            let count=(knitting.count+panes.count)/3
            try require(count<area && count<3400,"passenger geometry exceeds budget")
            try require(knitting.t.p==preserve.p && knitting.t.z==preserve.z,
                        "occupant draw mutates the caller's transform")
            try require(panes.v.allSatisfy{$0.mat==Paint.clearCab.rawValue},
                        "rain hat is in the opaque pass")
            area=count
        }
    }
}
