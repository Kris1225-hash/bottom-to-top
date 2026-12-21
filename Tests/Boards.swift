import Foundation
import simd

extension Canopies {
    static func roadSigns(_ path:URL)throws {
        let pack=try ArtPack(Data(contentsOf:path))
        let limits=["turnboard":[285,98],"refuge":[174,58],"yieldpost":[108,36],"belisha":[136,56],"waypost":[52,22]]
        guard pack.models.count==limits.count*2 else {throw GameError.message("Wrong number of junction models")}
        for (key,model) in pack.models {
            let id=key.name
            guard let limit=limits[id],key.level<=1,model.triangles<=limit[key.level],
                  model.parts.count==1,let root=model.parts.first,root.pivot==V3.zero else {
                throw GameError.message(id+" exceeds its budget or has a bad pivot")
            }
            let mesh=Mesh()
            mesh.drawModel(model,.identity,ArtPaint(beacon:id=="belisha"))
            let minHeight=mesh.v.map{$0.pos.y}.min() ?? 0
            guard abs(minHeight+0.28)<0.003 else {throw GameError.message(id+" is floating")}
            func paint(_ m:Paint)->[V3] {mesh.v.filter{$0.mat==m.rawValue}.map{$0.pos}}
            let valid:Bool
            switch id {
            case "refuge","turnboard":
                let cutoff:Float=id=="turnboard" ? 0.061:0.17
                let tip=id=="turnboard" ? V3(0.33,2.48,0.064):V3(0.08,0.44,0.174)
                let arrow=paint(.mark).filter{$0.z>cutoff}
                valid=arrow.contains{distance($0,tip)<0.003} && arrow.contains{$0.x<0}
            case "belisha":
                let amber=paint(.belisha)
                valid = !amber.isEmpty && amber.allSatisfy{abs($0.y-2.94)<0.22} && paint(.lamp).isEmpty
            case "waypost":
                let faces=mesh.v.filter{$0.mat==Paint.mark.rawValue}
                valid=faces.contains{$0.pos.z>0.08 && $0.tint.y<63} && faces.contains{$0.pos.z < -0.08 && $0.tint.y>180}
            case "yieldpost":
                let triangle=paint(.mark)
                valid=triangle.count==3 && triangle.allSatisfy{abs($0.z-0.05)<0.001} && triangle.contains{$0.y<2}
            default:valid=false
            }
            if !valid {throw GameError.message("Incorrect geometry or paint for \(id) L\(key.level)")}
        }
        print("PASS • 10 junction meshes • left arrows, amber beacons, reflector faces, give way and 28 cm post seating")
    }
}
