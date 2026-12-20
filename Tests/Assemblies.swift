import Foundation
import simd

// Exercise Blender pivots in the same transforms used by the renderer.
enum Assemblies {
    static func check() throws {
        let library=try ArtLibrary.bundled.get()
        let slope=Basis(V3(-59,13,1523),0.9,0.22,-0.08)
        let hard=Chassis(slope,V2(-0.055,0.11),0.96,0.1)
        let pivot=V3(0,0.43,0)
        precondition(distance(hard.shell.at(pivot),slope.at(pivot))<0.001)
        precondition(distance(hard.shell.y,slope.y)>0.05)
        let left=V3(-0.75,0.34,1.24),right=V3(0.75,0.34,1.24)
        let a=hard.wheel(left,front:true),b=hard.wheel(right,front:true)
        precondition(distance(a.p,slope.at(left))<0.0001)
        precondition(dot(b.x,slope.z)<dot(a.x,slope.z))
        let rear=hard.wheel(V3(-0.75,0.34,-1.24),front:false)
        precondition(distance(rear.x,slope.x)<0.0001)
        precondition(dot(-rear.y,slope.z)<0)
        let wheel=Chassis(.identity,.zero,0,0.34*pi).wheel(left,front:false)
        precondition(distance(wheel.y,-up)<0.0001)
        print("PASS • pitch and roll centred on suspension • steered pair • wheel turns with distance")
        var strides=0
        for speed:Float in [0,0.87,1.2,1.6,3.95,4.4,7.4] {
            let gait=Gait(speed)
            for i in 0..<120 {
                let phase=tau*Float(i)/120
                let foot=LegTarget(V3(-0.11,0.91,0),V3(-0.11,0.51,0.025),V3(-0.11,0.13,0),gait,phase,0,-1)
                let drop=max(0.019,foot.minDrop)
                let root=Basis(V3(0,-drop,0))
                let (hip,knee,shoe)=foot.solve(root,drop)
                precondition(distance(shoe.p,foot.foot+V3(0,foot.rise,foot.advance))<0.001)
                precondition(abs(distance(hip.p,knee.p)-foot.upper)<0.001)
                precondition(abs(distance(knee.p,shoe.p)-foot.lower)<0.001)
                precondition(knee.p.z>min(hip.p.z,shoe.p.z))
                strides+=1
            }
        }
        print("PASS • \(strides) solved ankle targets • constant leg lengths and forward knee bend")
        let mesh=Mesh()
        var checked=0
        for car in Vehicle.allCases {
            for level in 0...2 {
                guard let model=library[car.asset,level] else {continue}
                let id=car.name+" L"+String(level)
                let names=Set(model.parts.map{$0.name})
                if level<2 {
                    precondition(names.isSuperset(of:["body","frontL","frontR","rearL","rearR"]),id+" missing joints")
                    for part in model.parts where part.name != "body" {
                        let pivot=part.pivot
                        precondition((pivot.x<0) == part.name.hasSuffix("L"),id+" mirrored axles")
                        precondition((pivot.z>0) == part.name.hasPrefix("front"),id+" front and back")
                        precondition(pivot.y>0.22 && pivot.y<0.65,id+" axle clearance")
                        let foot=part.pieces.flatMap{$0.faces}.map{min($0.a.y,$0.b.y,$0.c.y)}.min()!
                        precondition(abs(foot+pivot.y)<0.035,id+" tyre floats or sinks")
                    }
                }
                mesh.reset()
                mesh.motor(car,0xad3421,.identity,detail:level)
                precondition(mesh.v.count==3*model.triangles,id+" unexpected geometry")
                let minP=mesh.v.reduce(V3(repeating:.infinity)){simd_min($0,$1.pos)}
                let maxP=mesh.v.reduce(V3(repeating:-.infinity)){simd_max($0,$1.pos)}
                let size=maxP-minP
                precondition(abs(minP.y)<0.04,id+" above ground")
                precondition(abs(size.z-car.length)<0.30,id+" length")
                precondition(abs(size.x-car.width)<0.43,id+" width")
                precondition(abs(size.y-car.height)<0.36,id+" roof")
                if level==0 {
                    print("  \(car.name) • \(model.triangles) triangles • \(model.plates.count) plates")
                    if car == .hatch {precondition(mesh.labels.count==2,id+" registration plates")}
                    let paint=mesh.v.map{$0.tint}
                    mesh.reset()
                    mesh.motor(car,0x259fdd,.identity,detail:level)
                    precondition(mesh.v.map{$0.tint} != paint,id+" respray")
                    precondition(!mesh.v.contains{$0.mat==Paint.window.rawValue},id+" building glass")
                    mesh.reset()
                    mesh.motor(car,0x259fdd,slope,detail:level,steer:0.8,spin:0.8,stop:true,lights:true,time:0.3,suspension:V2(-0.05,0.09))
                    precondition(mesh.v.contains{$0.mat==Paint.lamp.rawValue},id+" front lamps")
                    precondition(mesh.v.contains{$0.mat==Paint.tail.rawValue},id+" brake lights")
                }
                checked+=1
            }
        }
        print("PASS • \(checked) vehicle models checked across 3 detail levels")
    }
}
