import Foundation
import simd

enum WheelhouseChecks {
    static func run(_ atlas:Catalog)throws {
        var failures=0
        func check(_ condition:Bool,_ name:String) {
            print(condition ? "ok" : "FAIL",name)
            if !condition {failures+=1}
        }
        func faces(_ part:ArtPart)->[ArtFace] {part.pieces.flatMap(\.faces)}
        func pack(_ name:String)throws->ArtPack {
            try ArtPack(Data(contentsOf:URL(fileURLWithPath:"art/Packs/"+name+".btm")))
        }
        let site=SlipwayScenery.crane
        let calls=(atlas.tiles[Tile(site)] ?? []).filter{$0.p==site && $0.kind == .crane}
        guard let lot=calls.first else {throw GameError.message("No Canting crane in catalog")}
        let walls=(atlas.walls[Tile(site,32)] ?? []).filter{$0.shape.p==site}
        check(calls.count==1 && lot.yaw==0 && lot.size==V3(5,56,5),"the drawing uses the existing 56 m Canting lot")
        check(walls.contains{$0.shape.half==lot.body.half && $0.base==lot.height && $0.maxHeight==lot.size.y},
              "the original crane remains a full-height collision column")
        print("crane lot",lot.seed,"base",lot.height,"wall",walls.map{$0.maxHeight})

        let skyline=try pack("skyline"),canting=try pack("canting")
        let towerCounts=[266,122,42],paneCounts=[16,14,6]
        for level in 0..<3 {
            guard let model=skyline.models[ArtKey(name:"dockcrane",level:level)],let stock=SlipwayStock.crane(model,level),
                  let vessel=canting.models[ArtKey(name:"puffer",level:level)],let boat=SlipwayStock.boat(vessel,level) else {
                throw GameError.message("Missing crane or puffer detail \(level)")
            }
            let base=faces(stock.body),jib=faces(stock.detail)
            let baseHeights=base.flatMap{[$0.a.y,$0.b.y,$0.c.y]}
            let jibHeights=jib.flatMap{[$0.a.y,$0.b.y,$0.c.y]}
            check(base.count==towerCounts[level] && base.count+jib.count==model.triangles,
                  "crane LOD \(level) preserves all original triangles exactly once")
            check(baseHeights.max() ?? 0 < 39.33 && jibHeights.min() ?? 0 > 16.7,
                  "crane LOD \(level) leaves foundation, ladder and braces stationary")
            check(faces(boat.body).count+faces(boat.detail).count==vessel.triangles && faces(boat.detail).count==paneCounts[level],
                  "puffer LOD \(level) selects only its wheelhouse panes")
        }

        var run=Run(atlas);run.hours=22.55;run.story=AirStory()
        run.story?.slipway=SlipwayStory(loud:false)
        var scene=SlipwayScenery(run)
        check(scene.craneLamp && scene.dot && !scene.shug && scene.slew==0,
              "Dot has the wheelhouse and Shug is still in the lit cab before 22:31")
        run.story?.slipway?.active = .held
        scene=SlipwayScenery(run)
        check(!scene.craneLamp && scene.slew==0,"Held puts out the crane cab light without turning it")
        run.story?.slipway?.active=nil
        run.story?.slipway?.heard=SlipwayLink.held.bit|SlipwayLink.two.bit|SlipwayLink.fork.bit|SlipwayLink.stack.bit
        scene=SlipwayScenery(run)
        check(!scene.dot && !scene.shug,"the lit wheelhouse is empty during the second trip")
        run.story?.slipway?.active = .herring;run.story?.slipway?.line=2
        scene=SlipwayScenery(run)
        check(scene.dot && scene.shug && !scene.craneLamp,"both come into the wheelhouse over Donnie's ending")

        let p=Canting.centre+Canting.berth
        let bob=Basis(v3(p,Canting.water))
        let close=SlipwayStock.boat(canting.models[ArtKey(name:"puffer",level:0)]!,0)!
        let boatMesh=Mesh(),glass=Mesh()
        let dockEye=V3(1016.75,13.38,22753.85)
        boatMesh.slipwayBoat(close,bob,dockEye,scene,46,glass)
        check(glass.count==16*3 && glass.v.allSatisfy{$0.mat==Paint.window.rawValue},
              "close boat hands its sixteen actual panes to the transparent pass")
        check(boatMesh.v.filter{$0.mat==Paint.lit.rawValue}.count>=18,
              "the near wheelhouse draws an interior warm wall, ceiling and depth geometry")
        let westEye=V3(985.70,13.38,22752.25)
        let heads=[V3(-0.40,4,-2.94),V3(0.44,4.09,-3.29)]
        for (i,eye) in [dockEye,westEye].enumerated() {
            for (j,head) in heads.enumerated() {
                let eyeLocal=eye-bob.p
                let outer=firstHit(eyeLocal,head,faces(close.body))
                let pane=firstHit(eyeLocal,head,faces(close.detail))
                check(outer==nil && pane != nil,"shore eye \(i+1) sees actor \(j+1) through an actual pane")
            }
        }

        run.hours=13.8
        run.story?.slipway?.active = .wave
        let moving=SlipwayScenery(run)
        run.story?.slipway?.active=nil
        run.story?.slipway?.heard |= SlipwayLink.wave.bit
        let settled=SlipwayScenery(run)
        check(moving.waving && moving.slew==SlipwayScenery.turned && !moving.shug &&
              !settled.waving && settled.slew==moving.slew,"the daytime wave ends with the jib's new bearing saved")
        let root=Basis(v3(site,lot.height),lot.yaw).scaled(lot.size/V3(5,48,5))
        let fit=TurningPart(part:SlipwayStock.crane(skyline.models[ArtKey(name:"dockcrane",level:0)]!,0)!.detail,
                            base:root,paint:ArtPaint(),turnsPerHour:0)
        let a=Mesh(),b=Mesh(),c=Mesh()
        a.slipwayJib(fit,moving,45)
        b.slipwayJib(fit,settled,45)
        c.slipwayJib(fit,scene,45)
        check(a.count>b.count && b.count==c.count && a.v[0].pos==b.v[0].pos && b.v[0].pos != c.v[0].pos,
              "wave geometry is temporary and all the stock rotating vertices follow the bearing")
        check(b.v.allSatisfy{$0.mat != Paint.window.rawValue},"the old window material cannot relight the empty cab")
        print(failures==0 ? "PASS" : "FAIL","wheelhouse CPU checks",failures)
        if failures>0 {throw GameError.message("Wheelhouse • \(failures) failures")}
    }

    /// Ray distances through the immutable pack in local boat metres.
    private static func firstHit(_ p:V3,_ target:V3,_ faces:[ArtFace])->Float? {
        let f=target-p
        var first:Float=1
        for tri in faces {
            let a=tri.b-tri.a,b=tri.c-tri.a,w=cross(f,b)
            let k=dot(a,w)
            if abs(k)<0.000001 {continue}
            let h=p-tri.a,u=dot(h,w)/k
            if u < -0.00001 || u > 1.00001 {continue}
            let q=cross(h,a),v=dot(f,q)/k
            if v < -0.00001 || u+v > 1.00001 {continue}
            let distance=dot(b,q)/k
            if distance>0.00001 && distance<first {first=distance}
        }
        return first<1 ? first:nil
    }
}
