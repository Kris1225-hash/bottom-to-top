import Foundation
import simd

extension Assemblies {
    static func saloon()throws {
        let lib=try ArtLibrary.bundled.get()
        let shell=Mesh(8600)
        for (id,limit) in [("wrenchair",420),("wrenbench",890),("wrenfare",640),("wrenstow",430)] {
            let model=try require(lib[id,0],id+" missing")
            guard model.triangles<=limit,model.parts.count==1,model.parts.first?.name=="body",
                  model.parts[0].pivot == .zero else {throw GameError.message(id+" budget or pivot")}
            shell.reset();shell.drawModel(model,.identity,ArtPaint())
            if id=="wrenchair" || id=="wrenbench" {
                let cushion=shell.v.filter{abs($0.pos.y-0.443)<0.004 && $0.pos.z>0.1}
                let target:[Float]=id=="wrenbench" ? [-0.789,-0.263,0.263,0.789]:[0]
                for x in target {
                    let corners=cushion.filter{abs($0.pos.x-x)<0.25}
                    guard corners.contains(where:{$0.pos.x<x-0.15}),corners.contains(where:{$0.pos.x>x+0.15}) else {
                        throw GameError.message(id+" cushion outside hips at "+String(x))
                    }
                }
            }
        }
        let bus=try require(lib["wren",0],"Wren")
        var rails=[V3]()
        for piece in bus[joint:"body"].pieces {
            for face in piece.faces {
                for q in [face.a,face.b,face.c] where abs(abs(q.x)-0.62)<0.025 && abs(q.y-2.14)<0.035 {rails.append(q)}
            }
        }
        guard rails.count>=30,rails.allSatisfy({$0.z > -1.55}) else {
            throw GameError.message("Grab rail intrudes over the raised rear seats")
        }
        var maxHead:Float=0,minSide:Float=2,ankle:Float=0,count=0,hits=0
        var frontBite:Float=0,rearBite:Float=0
        for (i,p) in WrenCab.passengers.enumerated() {
            for skin in 0..<20 {
                let scale=0.953+Float(skin%5)*0.017
                shell.reset()
                shell.human(p+up*((1-scale)*0.44),0,0,0,skin,scale,time:Float(skin),seated:true,busSeat:i)
                let low=shell.v.reduce(Float.infinity){min($0,$1.pos.y)}
                ankle=max(ankle,abs(low-p.y))
                for v in shell.v {
                    let q=v.pos
                    maxHead=max(maxHead,q.y);minSide=min(minSide,1.1-abs(q.x))
                    if q.y<0.916 {
                        let front=min(abs(q.x)-0.584,0.516-abs(q.z-1.341))
                        let rear=min(abs(q.x)-0.784,0.516-abs(q.z+2.172))
                        if front>0 || rear>0 {
                            if hits<3 {print("Wheel box contact",i,skin,q)}
                            hits+=1
                        }
                        frontBite=max(frontBite,front)
                        rearBite=max(rearBite,rear)
                    }
                }
                count+=1
            }
        }
        print("Wren seating",count,"soles",ankle,"head",maxHead,"wall",minSide,"wheel boxes",hits,frontBite,rearBite)
        guard count==200,ankle<0.025,maxHead<2.43,minSide > 0.001,hits==0 else {throw GameError.message("Wren seat or shoe clearance")}
    }
}
