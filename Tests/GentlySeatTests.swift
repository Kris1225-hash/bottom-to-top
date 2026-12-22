import Foundation
import simd

enum GentlySeatTests {
    private static func require(_ ok:Bool,_ reason:String)throws {
        if !ok {throw GameError.message("Gently seat • "+reason)}
    }

    static func run()throws {
        let lib=try ArtLibrary.bundled.get()
        guard let close=lib["fisherlift",0],let medium=lib["fisherlift",1],
              let portrait=lib[Portrait.courier.rawValue,0] else {
            throw GameError.message("Gently seat • truck or Jo portrait missing")
        }
        let helm=close[joint:"steer"],machine=close[joint:"body"]
        try require(distance(helm.pivot,GentlySeat.pivot)<0.00001 &&
                    distance(medium[joint:"steer"].pivot,GentlySeat.pivot)<0.00001,"wrong steering-part pivot")
        let brass=helm.pieces.filter{$0.material == .metal && $0.color==rgb(0xc59b48)}
        let knob=brass.flatMap{$0.faces.flatMap{[$0.a,$0.b,$0.c]}}.map{$0+helm.pivot}
        try require(knob.count>40 && knob.contains{distance($0,GentlySeat.spinnerRest)<0.029},
                    "spinner contact detached from the brass in the pack")
        let body=machine.pieces.flatMap(\.faces)
        let metal=machine.pieces.filter{$0.material == .metal || $0.material == .matte}
            .flatMap{$0.faces.flatMap{[$0.a,$0.b,$0.c]}}
        try require(metal.contains{distance($0,GentlySeat.lever)<0.025},"lever target away from the model")
        let caps=body.filter{min($0.a.y,$0.b.y,$0.c.y)>1.935}
        let floorTriangles=body.filter{max($0.a.y,$0.b.y,$0.c.y)<0.48}
        try require(abs(height(V2(0.11,0.23),floorTriangles)-GentlySeat.floor)<0.002,
                    "grip test did not find the ribbed floor")
        try require(abs(height(V2(-0.443,0.119),floorTriangles.filter{max($0.a.y,$0.b.y,$0.c.y)<0.245})-Gently.mountTread.y)<0.004,
                    "fixture did not find the mounting tread")

        let road=Basis(V3(459.73,4.55,998.3),0.83,0.16,-0.123)
        let start=DispatchTime.now().uptimeNanoseconds
        var worst:Float=0,worstBoot:Float=0,worstSleeve:Float=0
        var highHead:Float=0,roofGap:Float = .infinity,handGap:Float = .infinity
        var firstError="",poses=0
        for outfit in Outfit.allCases {
            guard let actor=lib[outfit.asset,0] else {throw GameError.message("Gently seat • coat asset missing")}
            let head=portrait[joint:"head"].pieces.flatMap{$0.faces.flatMap{[$0.a,$0.b,$0.c]}}
            for j in 0...96 {
                let angle=mix(-4.33,4.33,Float(j)/96),t=Float(j)/19
                let wheel=GentlySeat.wheelFrame(road,handwheel:angle)
                let translated=wheel.at(GentlySeat.spinnerRest-helm.pivot)
                let actual=road.at(GentlySeat.spinner(angle))
                try require(distance(translated,actual)<0.0002 &&
                            abs(dot(road.rotate(GentlySeat.column),wheel.y)-GentlySeat.column.y)<0.0002,
                            "spin not shared by the wheel and the actor")
                for reverse in [false,true] {for control:Float in [0,0.53,-1,1] {
                    let pose=GentlySeat.Pose(handwheel:angle,speed:reverse ? -2.4:2.8,
                                             clock:t,lookingBack:reverse,lifting:control)
                    let a=GentlySeat.Arm(pose,actor,-1),b=GentlySeat.Arm(pose,actor,1)
                    let gap=distance(a.palm.p,b.palm.p)
                    handGap=min(handGap,gap)
                    for (side,arm) in [(-1 as Float,a),(1 as Float,b)] {
                        let error=distance(arm.palm.p,arm.contact.p)
                        if error>worst {
                            worst=error
                            firstError="\(outfit.asset) angle \(angle) reverse \(reverse) control \(control) side \(side)"
                        }
                        let seam=arm.forearm.at(CourierSleeve.seam(side))
                        worstSleeve=max(worstSleeve,distance(seam,arm.palm.at(PloverArm.seam)))
                        try require(abs(distance(arm.shoulder,arm.elbow)-arm.humerus)<0.0001 &&
                                    abs(distance(arm.elbow,arm.wrist)-arm.radius)<0.0001,
                                    "upper arm or forearm changes length")
                        let leg=GentlySeat.Leg(pose,actor,side)
                        worstBoot=max(worstBoot,abs(leg.shoe.at(V3(0,-0.13,0)).y-GentlySeat.floor))
                        try require(abs(distance(leg.knee,leg.ankle)-leg.lower)<0.0001,"shin stretches")
                    }
                    try require(distance(a.contact.p,GentlySeat.spinner(angle))<0.00002,
                                "left hand loses the wheel rotation")
                    if abs(control)==1 {
                        try require(pose.rightLever>0.999 && distance(b.contact.p,GentlySeat.lever)<0.00002,
                                    "full lift does not reach the real lever")
                    }
                    if pose.rightLever==0 {
                        let q=b.contact.p-GentlySeat.pivot
                        try require(abs(dot(q,GentlySeat.column))<0.00005 && abs(length(q)-0.15)<0.00004,
                                    "right hand clips or floats off ring")
                    }
                    if j%12==0 {
                        let socket=actor[joint:"head"].pivot-actor[joint:"torso"].pivot
                        try require(distance(pose.chest.at(socket),pose.head.p)<0.00007,
                                    "head joint pulled away from the fitted collar")
                        for q in head {
                            let p=pose.head.at(q)
                            highHead=max(highHead,p.y)
                            let roof=height(xz(p),caps,underside:true)
                            if roof.isFinite {roofGap=min(roofGap,roof-p.y)}
                        }
                    }
                    poses+=1
                }}
            }
        }
        print("SEATED bounds",worst,worstSleeve,worstBoot,handGap,highHead,roofGap,firstError)
        try require(worst<0.0013 && worstSleeve<0.00013,"hand or cuff slips \(worst) m at \(firstError)")
        try require(worstBoot<0.0006 && roofGap>0.095 && handGap>0.084,"boot, roof or simultaneous hand clearance")
        let backwards=GentlySeat.Pose(handwheel:0,speed:-1.9,clock:0,lookingBack:true,lifting:0)
        try require(backwards.head.z.z<0 && backwards.head.z.x<(-0.8),"reverse gaze does not clear the shoulder")
        var boardError:Float=0,boardRoof:Float = .infinity
        var boardDetail=""
        var bootHits=0
        let coats=["courier","oilcloth","chequer","prince"]
        var probes=[String:[String:[V3]]]()
        for name in coats {
            guard let actor=lib[name,0] else {throw GameError.message("Gently seat • missing boarding coat")}
            for tag in ["L","R"] {
                probes[name,default:[:]][tag]=actor[joint:"shoe"+tag].pieces.flatMap {
                    $0.faces.flatMap{[$0.a,$0.b,$0.c,($0.a+$0.b+$0.c)/3]}
                }
            }
        }
        for i in 0...160 {
            let part=Float(i)/160
            let pose=GentlySeat.Pose(handwheel:0,speed:0,clock:0,lookingBack:false,lifting:0,step:part)
            for name in coats {
                guard let actor=lib[name,0] else {throw GameError.message("Gently seat • missing boarding coat")}
                for q in actor[joint:"head"].pieces.flatMap({$0.faces.flatMap{[$0.a,$0.b,$0.c]}}) {
                    let p=pose.head.at(q)
                    let roof=height(xz(p),caps,underside:true)
                    if roof.isFinite {boardRoof=min(boardRoof,roof-p.y)}
                }
                for side:Float in [-1,1] {
                    let leg=GentlySeat.Leg(pose,actor,side),arm=GentlySeat.Arm(pose,actor,side)
                    let foot=(side<0 ? pose.leftShoe:pose.rightShoe).p
                    for vertex in probes[name]?[side<0 ? "L":"R"] ?? [] {
                        let p=leg.shoe.at(vertex)
                        let aboveStep=p.y>0.407 && p.y<0.423
                        let sill=(abs(p.x)<0.533 && p.z > -0.033 && p.z<0.273)
                        let mat=(abs(p.x)<0.300 && p.z>0.277 && p.z<0.498)
                        if aboveStep && (sill || mat) {bootHits+=1}
                    }
                    let error=max(distance(leg.shoe.p,foot),distance(arm.palm.p,arm.contact.p))
                    if error>boardError {boardError=error;boardDetail="\(name) step \(part) side \(side) foot \(distance(leg.shoe.p,foot)) hand \(distance(arm.palm.p,arm.contact.p))"}
                }
            }
        }
        print("BOARD bounds",boardError,boardRoof,boardDetail)
        try require(boardRoof>0.044 && boardError<0.008 && bootHits==0,
                    "step cannot plant feet and hands or clips the overhead guard or plate (\(bootHits))")
        let step=GentlySeat.Pose(handwheel:0,speed:0,clock:0,lookingBack:false,lifting:0,step:0.38)
        try require(abs(step.leftShoe.at(V3(0,-0.13,0)).y-Gently.mountTread.y)<0.0001 &&
                    distance(step.leftContact.p,Gently.mountHandle)<0.0001,"missing hand/foot on boarding hardware")

        let mesh=Mesh(),truck=Gently(correct:4)
        mesh.eyeForPortraits=road.at(V3(-1.2,1.2,1.1))
        mesh.joRig=RigOut(.lamp,.midnight)
        mesh.gentlyDriver(truck,root:road,lod:0,clock:2.25,lookingBack:true,lifting:1)
        let wet=mesh.v
        try require(wet.count>12_000 && wet.count<32_000 &&
                    wet.allSatisfy{$0.pos.x.isFinite && $0.pos.y.isFinite && $0.pos.z.isFinite &&
                        length_squared($0.pos-road.p)<sq(2.3)},"driver mesh empty, excessive or off the vehicle")
        mesh.reset();mesh.joRig=RigOut(.lamp,.rain)
        mesh.gentlyDriver(truck,root:road,lod:0,clock:2.25,lookingBack:true,lifting:1)
        try require(mesh.v.count>10_000 && mesh.v.contains{$0.tint.x==0x3a && $0.tint.y==0x3d && $0.tint.z==0x42},
                    "mismatched trouser dye lost")
        var g=Gently(correct:4)
        for _ in 0..<28 {_=g.step(1/60,Gently.Input(steering:1))}
        try require(abs(g.wheels.handwheel)>4.3,"actual forklift physics never reached handwheel lock")
        mesh.reset()
        mesh.gentlyDriver(g,root:road,lod:1,clock:0.2,lookingBack:false,lifting:0,step:0.77)
        try require(mesh.v.count>10_000 && mesh.v.allSatisfy{$0.pos.y.isFinite},"medium detail step missing")
        let milliseconds=Double(DispatchTime.now().uptimeNanoseconds-start)/1_000_000
        let bench=DispatchTime.now().uptimeNanoseconds
        let frames=120
        for i in 0..<frames {
            mesh.reset()
            mesh.gentlyDriver(g,root:road,lod:0,clock:Float(i)/60,lookingBack:i>40,lifting:0.67)
        }
        let micros=Double(DispatchTime.now().uptimeNanoseconds-bench)/Double(frames)/1_000
        print(String(format:"PASS • %d full-steer, lift and reverse poses • 161 boarding samples • %.0f ms checks",
                     poses,milliseconds))
        print(String(format:"PASS • %d posed triangles • %.0f µs CPU/driver",mesh.count/3,micros))
    }

    private static func height(_ p:V2,_ faces:[ArtFace],underside:Bool=false)->Float {
        var surface:Float = underside ? .infinity:-.infinity
        for f in faces {
            let ab=xz(f.b-f.a),ac=xz(f.c-f.a),hit=p-xz(f.a)
            let area=cross2(ab,ac)
            if abs(area)<0.0000002 {continue}
            let u=cross2(hit,ac)/area,v=cross2(ab,hit)/area
            if min(u,v)>=(-0.0001) && u+v<=1.0001 {
                let y=f.a.y+u*(f.b.y-f.a.y)+v*(f.c.y-f.a.y)
                surface=underside ? min(surface,y):max(surface,y)
            }
        }
        return surface
    }
}
