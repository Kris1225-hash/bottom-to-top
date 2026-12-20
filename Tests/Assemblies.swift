import Foundation
import simd

// Exercise Blender pivots in the same transforms used by the renderer.
enum Assemblies {
    static func check() throws {
        func expect(_ ok:Bool,_ meaning:String="rig",line:Int=#line)throws {
            if !ok {throw GameError.message("Assembly test failed • "+meaning+" at line "+String(line))}
        }
        let library=try ArtLibrary.bundled.get()
        let slope=Basis(V3(-59,13,1523),0.9,0.22,-0.08)
        let hard=Chassis(slope,V2(-0.055,0.11),0.96,0.1)
        let pivot=V3(0,0.43,0)
        try expect(distance(hard.shell.at(pivot),slope.at(pivot))<0.001)
        try expect(distance(hard.shell.y,slope.y)>0.05)
        let left=V3(-0.75,0.34,1.24),right=V3(0.75,0.34,1.24)
        let a=hard.wheel(left,front:true),b=hard.wheel(right,front:true)
        try expect(distance(a.p,slope.at(left))<0.0001)
        try expect(dot(b.x,slope.z)<dot(a.x,slope.z))
        let rear=hard.wheel(V3(-0.75,0.34,-1.24),front:false)
        try expect(distance(rear.x,slope.x)<0.0001)
        try expect(dot(-rear.y,slope.z)<0)
        let wheel=Chassis(.identity,.zero,0,0.34*pi).wheel(left,front:false)
        try expect(distance(wheel.y,-up)<0.0001)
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
                try expect(distance(shoe.p,foot.foot+V3(0,foot.rise,foot.advance))<0.001)
                try expect(abs(distance(hip.p,knee.p)-foot.upper)<0.001)
                try expect(abs(distance(knee.p,shoe.p)-foot.lower)<0.001)
                try expect(knee.p.z>min(hip.p.z,shoe.p.z))
                strides+=1
            }
        }
        print("PASS • \(strides) solved ankle targets • constant leg lengths and forward knee bend")
        let mesh=Mesh()
        var checked=0
        for car in Vehicle.allCases {
            for level in 0...2 {
                guard let model=library[car.asset,level] else {throw GameError.message("Missing car "+car.name)}
                let id=car.name+" L"+String(level)
                let limits=[Vehicle.rally,.classic,.coupe,.hatch].contains(car) ? [5500,1150,200]:[5800,1300,230]
                guard model.triangles<=limits[level] else {throw GameError.message(id+" triangle budget exceeded")}
                let names=Set(model.parts.map{$0.name})
                if level<2 {
                    try expect(names.isSuperset(of:["body","frontL","frontR","rearL","rearR"]),id+" missing joints")
                    for part in model.parts where part.name != "body" {
                        let pivot=part.pivot
                        try expect((pivot.x<0) == part.name.hasSuffix("L"),id+" mirrored axles")
                        try expect((pivot.z>0) == part.name.hasPrefix("front"),id+" front and back")
                        try expect(pivot.y>0.22 && pivot.y<0.65,id+" axle clearance")
                        let foot=part.pieces.flatMap{$0.faces}.map{min($0.a.y,$0.b.y,$0.c.y)}.min()!
                        try expect(abs(foot+pivot.y)<0.035,id+" tyre floats or sinks")
                    }
                }
                mesh.reset()
                mesh.motor(car,0xad3421,.identity,detail:level)
                try expect(mesh.v.count==3*model.triangles,id+" unexpected geometry")
                let minP=mesh.v.reduce(V3(repeating:.infinity)){simd_min($0,$1.pos)}
                let maxP=mesh.v.reduce(V3(repeating:-.infinity)){simd_max($0,$1.pos)}
                let size=maxP-minP
                try expect(abs(minP.y)<0.04,id+" above ground")
                try expect(abs(size.z-car.length)<0.30,id+" length")
                try expect(abs(size.x-car.width)<0.43,id+" width")
                try expect(abs(size.y-car.height)<0.36,id+" roof")
                if level==0 {
                    print("  \(car.name) • \(model.triangles) triangles • \(model.plates.count) plates")
                    guard model.plates.count==2 && mesh.labels.filter({$0.text==car.registration}).count==2 else {
                        throw GameError.message(id+" missing registration plates")
                    }
                    if car == .patrol {
                        let first=mesh.v.filter{$0.mat==Paint.police.rawValue}
                        mesh.reset()
                        mesh.motor(car,0xad3421,.identity,time:0.16)
                        let next=mesh.v.filter{$0.mat==Paint.police.rawValue}
                        guard !first.isEmpty && !next.isEmpty && first.first?.tint != next.first?.tint else {
                            throw GameError.message("Lightbar phases do not alternate")
                        }
                    }
                    let paint=mesh.v.map{$0.tint}
                    mesh.reset()
                    mesh.motor(car,0x259fdd,.identity,detail:level)
                    try expect(mesh.v.map{$0.tint} != paint,id+" respray")
                    try expect(!mesh.v.contains{$0.mat==Paint.window.rawValue},id+" building glass")
                    mesh.reset()
                    mesh.motor(car,0x259fdd,slope,detail:level,steer:0.8,spin:0.8,stop:true,lights:true,time:0.3,suspension:V2(-0.05,0.09))
                    try expect(mesh.v.contains{$0.mat==Paint.lamp.rawValue},id+" front lamps")
                    try expect(mesh.v.contains{$0.mat==Paint.tail.rawValue},id+" brake lights")
                }
                checked+=1
            }
        }
        print("PASS • \(checked) vehicle models checked across 3 detail levels")
    }
}
