import Foundation
import simd

extension Assemblies {
    static func railway(_ c:Catalog)throws {
        typealias R=SteelEnd
        let lib=try ArtLibrary.bundled.get()
        var contacts=0,probes=0,poses=0
        var worstGap:Float=10,worstStep:Float=0,maximum:Float=0
        for level in 0...1 {
            let car=try require(lib["pennine",level],"Driving car")
            let body=car[joint:"body"]
            let points=body.pieces.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}
            for bogie:Float in [-5.84,5.84] {for axle:Float in [-1.11,1.11] {for side:Float in [-1,1] {
                let z=bogie+axle
                let floor=points.filter{abs($0.z-z)<0.004 && abs($0.y)<0.004 && sign($0.x)==side}
                let tyre=floor.map{abs($0.x)}
                guard (tyre.min() ?? 1)<0.711,(tyre.max() ?? 0)>0.786 else {
                    throw GameError.message("Missing wheel contact at "+String(z))
                }
                contacts+=1
            }}}
            for lead in [true,false] {
                for tick in 0...24 {
                    let train=BranchTrain(Float(tick)/18)
                    let root=train.frame(lead)
                    var carFaces=[Canopies.Triangle]()
                    for part in car.parts {
                        let q=train.joint(part,lead)
                        let frame=root.moved(q)
                        if part.name != "body" {
                            for group in part.pieces {for face in group.faces {
                                for point in [face.a,face.b,face.c] {
                                    worstGap=min(worstGap,frame.at(point).z-R.platform-0.033)
                                }
                            }}
                            let off=frame.p.z>R.track
                            if off && q != part.pivot {throw GameError.message("Offside train door opened")}
                            if !off && abs(frame.p.y-R.deck)>0.001 {throw GameError.message("Step is not level")}
                            if train.opening>0.38 && !off && abs(q.x)<1.446 {throw GameError.message("Door runs inside body")}
                        }
                        if tick==0 {
                            for batch in part.pieces {for t in batch.faces {
                                carFaces.append(Canopies.Triangle(frame.at(t.a),frame.at(t.b),frame.at(t.c)))
                            }}
                        }
                    }
                    poses+=1
                    guard tick==0 else {continue}
                    for sign:Float in [-1,1] {
                        let x=(lead ? R.motor:R.trailer)+R.door*sign
                        for u in -4...4 {for k in 0...6 {
                            let p=V3(x+Float(u)*0.129,R.deck+0.051+Float(k)*0.296,R.platform-0.17)
                            let q=V3(p.x,p.y,R.track-0.714)
                            guard !carFaces.contains(where:{$0.intersects(p,q)}) else {
                                throw GameError.message("Obstructed vestibule at "+String(describing:p))
                            }
                            probes+=1
                        }}
                        guard c.clearForFoot(V2(x,R.platform-0.9),0.43) else {
                            throw GameError.message("Platform furniture directly in front of door")
                        }
                    }
                }
            }
        }
        for z:Float in [13955.79,13957.51,13959.4] {
            var previous=c.contactY(V2(4789,z))
            for i in 1...115 {
                let p=V2(4789-Float(i)*0.08,z)
                let now=c.contactY(p)
                maximum=max(maximum,abs(now-previous));previous=now
                if i>98 {worstStep=max(worstStep,abs(now-R.deck))}
                guard c.clearForFoot(p,0.32) else {
                    throw GameError.message("Ramp blocked "+String(describing:p))
                }
            }
        }
        let portal=TileBuilder(c,Tile(V2(R.mouth,R.track)),0)
        portal.steelEnd()
        let courses=Set(portal.mesh.v.filter{$0.mat==Paint.redBrick.rawValue}.map{$0.normal.w})
        guard !courses.contains(32000),courses.count>12 else {
            throw GameError.message("Tunnel lost its vertical brick coordinates")
        }
        var previous=BranchTrain(nil)
        for i in 0...5000 {
            let train=BranchTrain(Float(i)/60)
            if train.opening>0 && train.offset>0 {throw GameError.message("Moving with doors open")}
            if abs(train.offset-previous.offset)>0.266 {throw GameError.message("Train jumped on a live tick")}
            previous=train
        }
        print("Rail •",contacts,"treads •",poses,"door poses •",probes,"entrance probes • platform gap",worstGap,"m • approach step",maximum,"m")
        guard worstGap>0.024,maximum<0.198,worstStep<0.016 else {throw GameError.message("Train approach and ramp heights")}
    }
}
