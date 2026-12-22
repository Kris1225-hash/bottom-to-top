import Foundation
import simd

extension Assemblies {
    static func cairnArt(_ c:Catalog,_ book:ArtLibrary)throws {
        func check(_ condition:Bool,_ why:String)throws {
            if !condition {throw GameError.message("Cairn Six • "+why)}
        }
        let car=Vehicle.cairn,model=try require(book[car.asset,0],"Cairn model is missing")
        let body=model[joint:"body"],shape=DoorShape(car)
        let near=model.parts.map(\.name)
        let middle=try require(book[car.asset,1],"Cairn middle LOD is missing")
        let far=try require(book[car.asset,2],"Cairn far LOD is missing")
        try check(Set(near)==Set(["body","frontL","frontR","rearL","rearR"]) &&
                  Set(middle.parts.map(\.name))==Set(near) && far.parts.map(\.name)==["body"],"axle and LOD contract")
        let hull=body.pieces.flatMap{$0.faces}
        let tallest=hull.map{max($0.a.y,$0.b.y,$0.c.y)}.max() ?? 0
        try check(abs(tallest-CairnSix.height)<0.045 && body.pivot == .zero,"roof datum and body pivot")
        for name in near where name != "body" {
            let fore=name.hasPrefix("front"),rightSide=name.hasSuffix("R")
            let joint=model[joint:name],reduced=middle[joint:name]
            let p=joint.pivot
            try check(abs(abs(p.x)-CairnSix.track)<0.02 && (p.x>0)==rightSide &&
                      abs(p.y-CairnSix.tyreRadius)<0.016 &&
                      abs(p.z-(fore ? CairnSix.frontAxle:CairnSix.rearAxle))<0.019 &&
                      distance(p,reduced.pivot)<0.001,"wheel pivots for "+name)
            let bounds=joint.pieces.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}
            let stockHalf=bounds.map{abs($0.x)}.max() ?? 0
            for steer:Float in fore ? [-1,-0.5,0,0.5,1]:[0] {
                let rig=Chassis(.identity,.zero,steer,0)
                let wheel=rig.wheel(p,front:fore,lock:CairnSix.wheelLock)
                let yaw=yawOf(xz(wheel.z))
                try check(abs(yaw)<=0.4401,"inner tyre turns beyond the authored arch")
                // Use the real packed tyre width and the full rolling circle.
                // The shell is low enough to need an actual wheel well.
                var gap:Float=99
                for f in hull where min(f.a.y,f.b.y,f.c.y)<p.y+CairnSix.tyreRadius+0.022 {
                    if max(f.a.z,f.b.z,f.c.z)<p.z-0.61 || min(f.a.z,f.b.z,f.c.z)>p.z+0.61 {continue}
                    gap=min(gap,WheelWells.gap(f,p,yaw,max(0.02,stockHalf-0.008)))
                }
                try check(gap>=CairnSix.tyreRadius-0.012,"\(name) crosses its wheel well at lock \(steer), radius \(gap)")
            }
        }
        let wheel=try require(book[car.cabin,0],"Cairn sport trim missing")[joint:"wheel"]
        for steer:Float in [-1,-0.5,0,0.5,1] {
            let basis=DrivingSeat.wheelBasis(steer)
            try check(distance(basis.p,wheel.pivot)<0.0001,"cabin wheel centre and packed joint disagree")
            for side:Float in [-1,1] {
                let hand=DrivingArm(side,steer),grip=CairnSix.eye+hand.grip.p
                try check(abs(length(grip-(CairnSix.eye+basis.p))-0.172)<0.0001 &&
                          grip.y<shape.belt+0.31 && abs(grip.x)<shape.x-0.14 && grip.z<shape.hinge,
                          "glove is off the wheel or beyond the door")
            }
        }
        let hood=try require(CairnBonnet.part,"Cairn cockpit bonnet missing from its original mesh")
        let hoodFaces=hood.pieces.flatMap{$0.faces}
        try check(hoodFaces.count>=8 && hood.pieces.contains{$0.channel==1} &&
                  hoodFaces.contains{($0.a.z+$0.b.z+$0.c.z)/3>1.55 && $0.n.y>0.4},
                  "car paint and view of the bonnet in driver's local coordinates")
        let game=Game(c,SaveBank(URL(fileURLWithPath:"Build/CairnArt")))
        game.automatic=false
        let site=c.site("shop3")
        game.enter(CairnSix.demonstrator(at:site.p,yaw:site.yaw))
        let camera=Camera();camera.cam=2
        let view=camera.update(game,1/60)
        let frame=Chassis.frame(c,site.p,site.yaw,car,true)
        try check(frame.localPoint(view.eye).z>shape.hinge && frame.localPoint(view.eye).y>CairnSix.height-0.015,
                  "bonnet camera clears the glass and roof")
        let lights=try require(LampRig.fleet[car.rawValue],"detected lamp pairs missing")
        try check(lights.front.z>2.13 && lights.back.z < -2.13 && model.plates.count==2 &&
                  car.plate(CairnSix.ownedID)==CairnSix.registration,
                  "the gift uses working front and tail lamps and has its own rear/front registration")
        print("PASS • Cairn Six body, LOD, bonnet, lamps, panels, hands and wheel wells")
    }
}
