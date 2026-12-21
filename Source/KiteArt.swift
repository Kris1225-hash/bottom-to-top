import Foundation
import simd

// Split once, at load, so the nearest two cockpit models share the
// depth-tested glass pass with road vehicles. Keep the distant silhouette.
private struct Airframe {
    let solid:[ArtPart]
    let panes:ArtPart?
    static let fleet:[Int:Airframe]={
        var entries=[Int:Airframe]()
        for tier in 0...2 {
            guard let model=ArtLibrary.shared?["kite",tier] else {continue}
            var glass:ArtPart?
            let solid=model.parts.map {part->ArtPart in
                guard part.name=="body",tier<2 else {return part}
                let clear=part.pieces.filter{$0.material == .window}
                if clear.isEmpty {return part}
                glass=ArtPart(name:"glass",pivot:part.pivot,pieces:clear)
                return ArtPart(name:part.name,pivot:part.pivot,pieces:part.pieces.filter{$0.material != .window})
            }
            entries[tier]=Airframe(solid:solid,panes:glass)
        }
        return entries
    }()
}

extension Mesh {
    func kite(_ craft:Kite,_ camera:V3,_ glazing:Mesh?) {
        let d=distance(craft.base,camera)
        guard d<480,let model=Airframe.fleet[d<88 ? 0:d<195 ? 1:2] else {return}
        let root=Basis(craft.base,craft.yaw,craft.pitch,craft.roll)
        let paint=ArtPaint(car:true,lights:craft.intensity>0.05)
        if let skin=model.panes {(glazing ?? self).drawPart(skin,root.moved(skin.pivot),paint)}
        for part in model.solid {
            let pose:Basis
            switch part.name {
            case "main":
                pose=root.moved(part.pivot,craft.mainTurn)
                if d<169 {glazing?.shutter(pose,tail:false)}
            case "tail":
                pose=root.moved(part.pivot,0,craft.tailTurn)
                if d<109 {glazing?.shutter(pose,tail:true)}
            case "eye":
                let z=craft.axis
                let side=cross(up,z)
                let x=length_squared(side)>0.0001 ? unit(side):unit(cross(root.z,z))
                pose=Basis(p:root.at(part.pivot),x:x,y:cross(z,x),z:z)
            default:pose=root.moved(part.pivot)
            }
            drawPart(part,pose,paint)
        }
        let before=t
        t=root
        defer {t=before}
        if d<85 {
            for s:Float in [-1,1] {
                labels.append(Label3D(text:"POLICE",pos:root.at(V3(s*1.007,1.19,-0.05)),
                                  f:root.x*s,top:root.y,size:V2(1.31,0.255),color:0x0e2347,bg:0xfdca0c))
            }
            labels.append(Label3D(text:"POLICE",pos:root.at(V3(0,0.597,0.12)),
                                  f: -root.y,top:root.x,size:V2(1.57,0.51),color:0xfffbdd,bg:0x10203f))
        }
        let bulb=V3(0.096,0.075,0.12)
        box(V3(-1.28,1.890,-5.49),bulb,rgb(0xff1c10),.police)
        box(V3(1.28,1.890,-5.49),bulb,rgb(0x0eed76),.police)
        box(V3(0,1.985,-6.66),bulb,rgb(0xe4edff),.lamp)
        let pulse=craft.age.truncatingRemainder(dividingBy:1.21)
        if pulse<0.082 || (pulse>0.154 && pulse<0.215) {
            box(V3(0,3.395,-6.85),bulb*1.19,rgb(0xff2511),.police)
            box(V3(0,0.596,-1.06),bulb*1.17,rgb(0xfd2711),.police)
        }
    }

    // Short trailing arcs bridge the shutter interval between blade poses.
    // The actual opaque blades remain the only ones in the acceleration structure.
    private func shutter(_ pose:Basis,tail:Bool) {
        let arc:Float=tail ? 1.39:0.336
        let radii:[Float]=tail ? [0.11,0.50,0.675]:[0.55,4.7,5.18]
        let normal=tail ? pose.x:pose.y
        func direction(_ a:Float)->V3 {
            tail ? pose.z*sin(a)+pose.y*cos(a):pose.x*sin(a)+pose.z*cos(a)
        }
        for blade in 0..<4 {
            let a=(Float(blade)+0.5)*pi*0.5
            for sample in 0..<6 {
                let start=direction(a-Float(sample)*arc/6)
                let end=direction(a-Float(sample+1)*arc/6)
                for zone in 0..<2 {
                    let count=v.count
                    let r=radii[zone],l=radii[zone+1]
                    let color=zone==0 ? rgb(0x151924):rgb(0xffc123)
                    quad(pose.p+start*r,pose.p+start*l,pose.p+end*l,pose.p+end*r,color,.rotorWash,normal:normal)
                    let alpha=UInt8((tail ? 33:57)-sample*(tail ? 5:9))
                    for k in count..<v.count {v[k].tint.w=alpha}
                }
            }
        }
    }
}
