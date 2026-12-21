import Foundation
import simd

extension Assemblies {
    static func deer(_ c:Catalog)throws {
        let library=try ArtLibrary.bundled.get()
        var maxError:Float=0,minClearance:Float=1,solved=0,lowest:Float=1,maxDrop:Float=0,imprecision:Float=0
        for plan in DeerGround.all {
            var herd=Herd(plan)
            let eye=plan.origin-plan.forward*21
            for deer in herd.animals {
                let a=library[deer.model,0]!,b=library[deer.model,1]!
                guard a.parts.count==11 && b.parts.count==11,
                      a.triangles<=(deer.track.stag ? 1840:1360),b.triangles<=(deer.track.stag ? 510:380),
                      a.parts.allSatisfy({p in distance(p.pivot,b[joint:p.name].pivot)<0.000001}) else {
                    throw GameError.message("Red deer LOD mismatch")
                }
            }
            for i in -126...590 {
                if i>=0 {_=herd.advance(1/60,eye,i==0 ? 84:11.2,i==0 ? 96:47)}
                if !i.isMultiple(of:6) {continue}
                for deer in herd.animals {
                    let model=library[deer.model,i.isMultiple(of:12) ? 0:1]!
                    let pose=DeerPose(model,deer,c,Float(i)/60)
                    maxDrop=max(maxDrop,pose.drop)
                    for leg in pose.legs {
                        let (a,b)=leg.solve(pose.body,pose.drop)
                        let foot=b.at(leg.sole-leg.shin.pivot)
                        let lengthError=abs(length(b.p-a.p)-length(leg.shin.pivot-leg.thigh.pivot)*deer.track.scale)
                        let offset=leg.shin.pivot-leg.thigh.pivot
                        imprecision=max(imprecision,lengthError)
                        guard abs(length(a.rotate(offset))-length(offset)*deer.track.scale)<0.000001,
                              distance(a.at(offset),b.p)<0.00001,lengthError<a.p.z.ulp*1.75,
                              foot.y.isFinite else {throw GameError.message("Hock separated \(lengthError) at \(a.p)")}
                        let clearance=foot.y-c.groundMesh(xz(foot))
                        minClearance=min(minClearance,clearance)
                        if leg.lift<0.001 {maxError=max(maxError,abs(clearance))}
                        solved+=1
                    }
                    if pose.grazing>0.91 {
                        let nose=pose.head.at(V3(0,-0.126,0.358)*0.84)
                        lowest=min(lowest,nose.y-c.groundMesh(xz(nose)))
                    }
                }
            }
        }
        print("Deer •",solved,"soles • max stance error",maxError,"• minimum clearance",minClearance,"• chin",lowest,"• drop",maxDrop,"• world error",imprecision)
        guard maxError<0.028,minClearance > -0.028,maxDrop<0.18 && lowest > -0.07 else {
            throw GameError.message("Deer left the ground or pushed a muzzle through the terrain")
        }
    }
}
