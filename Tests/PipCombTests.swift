import Foundation
import simd

extension Assemblies {
    static func pipCombChecks(_ art:ArtLibrary,catalog:Catalog = Catalog(Network()))throws {
        func require(_ flag:Bool,_ description:String)throws {
            if !flag {throw GameError.message("Two pips • quiet • "+description)}
        }
        guard let rig=PipComb.Rig(art,0),let distant=PipComb.Rig(art,1),
              let hair=PipComb.JoHair(art),let trim=PipCar.Trim(art),
              let cabin=trim.cabin,let panel=trim.panel else {
            throw GameError.message("Two pips • quiet • missing Loveday, Jo's portrait or Midge stock")
        }
        let high=Mesh(),far=Mesh(),glass=Mesh(),farGlass=Mesh()
        let jo=PipComb.idealHead()
        let eyes=V3(-3.4,1.65,-1.8),dt:Float=1/60
        let stockSeat=PipLady.seat(tuck:1)
        let stockHat=PipComb.sample(sinceFlash:26,lady:.standing)!
        let packed=PipComb.sample(sinceFlash:26,lady:.seated())!
        let returned=PipComb.sample(sinceFlash:39,lady:.seated())!
        try require(packed.lady?.chest.p==stockSeat.chest.p && packed.door==0,"opening changes the packed pose")
        try require(distance(returned.lady!.chest.p,stockHat.lady!.chest.p)<0.00001 && distance(returned.base!.p,stockHat.base!.p)<0.00001,
                    "the lady has missed her marked platter")
        try require(distance(xz(packed.frame.p),xz(PipComb.entry))<0.00001 && distance(xz(returned.frame.p),xz(PipComb.exit))<0.00001,
                    "enter and exit roots no longer meet their walking marks")
        try require(PipComb.sample(sinceFlash:.nan,lady:.standing)==nil &&
                    PipComb.sample(sinceFlash:25.99,lady:.standing)==nil &&
                    PipComb.sample(sinceFlash:39.01,lady:.standing)==nil,"the quiet insert leaks past its clock")
        let shell=Basis(V3(-5.38,0.37,15.50),0.23,-0.012,0.034)
        let worldHead=PipComb.Head(world:shell.applied(to:jo.frame),in:shell,scale:jo.scale)
        try require(distance(worldHead.frame.p,jo.frame.p)<0.00001 &&
                    distance(worldHead.frame.z,jo.frame.z)<0.00001,"live Jo's head is in a different space")

        var track=PipComb.Attention()
        var contacts=[PipComb.Touch]()
        var previous=PipComb.Touch.none
        var armMiss:Float=0,allWristMiss:Float=0,bootMiss:Float=0,strokeApproach:Float=0
        var hairlineMiss:Float=0
        let pressedFaces=lotGullFaces(hair.pressed,jo.frame.scaled(V3(repeating:jo.scale)))
        let neatFaces=lotGullFaces(hair.neat,jo.frame.scaled(V3(repeating:jo.scale)))
        for tick in 0...780 {
            let time=26+Float(tick)*dt
            track.follow(jo,sinceFlash:time,dt:dt)
            let pose=PipComb.sample(sinceFlash:min(39,time),lady:.seated(),jo:jo,attention:track)!
            if pose.touch != .none && pose.touch != previous {contacts.append(pose.touch)}
            previous=pose.touch
            let axes=[pose.frame,pose.chest,pose.head,pose.leftFoot,pose.rightFoot,pose.comb,pose.right.frame,pose.left.frame]
            for frame in axes {
                try require(frame.p.x.isFinite && frame.p.y.isFinite && frame.p.z.isFinite &&
                            abs(dot(cross(frame.x,frame.y),frame.z)-1)<0.002,
                            "an invalid frame appeared at \(time)")
            }
            let arm=rig.arm(pose,1)
            allWristMiss=max(allWristMiss,length(arm.error),length(rig.arm(pose,-1).error))
            bootMiss=max(bootMiss,length(rig.leg(pose,-1).error),length(rig.leg(pose,1).error))
            if pose.touch != .none {armMiss=max(armMiss,length(arm.error))}
            if pose.touch == .first || pose.touch == .second {
                let tooth=pose.comb.at(PipComb.tooth)
                let grip=pose.comb.at(PipComb.combPinch)
                strokeApproach=max(strokeApproach,distance(grip,pose.right.contact+arm.error))
                let dir=pose.comb.x
                let hits=(pressedFaces+neatFaces).compactMap{$0.ray(tooth-dir*0.043,dir)}
                    .filter{(0.001...0.082).contains($0)}
                let err=hits.map{abs($0-0.043)}.min() ?? 1
                hairlineMiss=max(hairlineMiss,err)
            }
            if time>34.55 {
                try require(pose.pressedHair<0.12,"previous brushing snaps back to the pressed hair")
            }
        }
        try require(contacts==[.wipe,.thumb,.first,.second,.pat],"the gestures are missing or repeated")
        try require(armMiss<0.012 && bootMiss<0.012 && allWristMiss<0.018,
                    "a wipe, stroke, pat or footplant exceeds the rig reach (\(armMiss)/\(bootMiss)/\(allWristMiss))")
        try require(hairlineMiss<0.015 && strokeApproach<0.012,
                    "the actual comb is outside the new hair shell or the right pinch")
        let packedCar=PipCar.sample(clock:12,wokeAt:2,settledAt:8,lady:.seated)
        let handoff=PipComb.midge(packedCar,using:returned)
        try require(handoff.door==returned.door && handoff.lady==nil && handoff.platter==nil,
                    "the Midge still draws a second lady or ignores the quiet door")

        let near=jo.frame.moved(V3(-0.033,0.009,0.035),0.15)
        let alternative=PipComb.Head(near,scale:jo.scale)
        let at:Float=32.68
        let stock=PipComb.sample(sinceFlash:at,lady:.standing,jo:jo)!
        let offset=PipComb.sample(sinceFlash:at,lady:.standing,jo:alternative)!
        try require(stock.touch == .first && offset.touch == .first &&
                    distance(stock.contact!,offset.contact!)>0.019,"the comb tracks a marker instead of live Jo")

        var changing=PipComb.Attention()
        for i in 0...63 {changing.follow(jo,sinceFlash:31.63+Float(i)*dt,dt:dt)}
        let before=PipComb.sample(sinceFlash:32.68,lady:.standing,jo:jo,attention:changing)!
        var stillMoving=jo
        stillMoving.still=0.1
        changing.follow(stillMoving,sinceFlash:32.68+dt,dt:dt)
        let after=PipComb.sample(sinceFlash:32.68+dt,lady:.standing,jo:stillMoving,attention:changing)!
        try require(before.touch == .first && after.touch == .none &&
                    distance(after.right.frame.p,before.right.frame.p)<0.19,"moving Jo retains contact or snaps the hand")
        let empty=PipComb.sample(sinceFlash:32.68,lady:.taken,jo:jo)!
        try require(empty.lady==nil && empty.base==nil && empty.door==nil && empty.touch == .none,
                    "the taken lady is duplicated or triggers the brushing")
        let alone=PipComb.sample(sinceFlash:33.41,lady:.standing)!
        try require(alone.touch == .none &&
                    distance(alone.comb.p,PipComb.pocketFrame(alone.chest).p)<0.0001,
                    "the comb floats when no one is within reach")

        func pieces(_ mesh:Mesh)->[LotGullTriangle] {
            stride(from:0,to:mesh.count,by:3).map {i in
                let a=mesh.v[i],b=mesh.v[i+1],c=mesh.v[i+2]
                return LotGullTriangle(a:a.pos,b:b.pos,c:c.pos,m:Paint(rawValue:a.mat) ?? .matte)
            }
        }
        let hull=LotGullIndex(lotGullFaces(trim.skin.body,.identity)+lotGullFaces(trim.windscreen,.identity))
        let dash=LotGullIndex(lotGullFaces(cabin,Basis(Vehicle.hatch.eye)))
        var maxNear=0,maxFar=0
        for i in stride(from:0,through:780,by:2) {
            let scene=PipComb.sample(sinceFlash:26+Float(i)*dt,lady:.seated(),jo:jo)!
            high.reset();glass.reset();far.reset();farGlass.reset()
            high.pipComb(scene,shell:.identity,panes:glass,eye:eyes,lod:0,rig:rig)
            far.pipComb(scene,shell:.identity,panes:farGlass,eye:eyes,lod:1,rig:distant)
            maxNear=max(maxNear,(high.count+glass.count)/3)
            maxFar=max(maxFar,(far.count+farGlass.count)/3)
            let frame=PipCar.leftDoor(.identity,scene.door!)
            let leaf=LotGullIndex(lotGullFaces(trim.skin.left,frame)+lotGullFaces(trim.port,frame)
                                + lotGullFaces(panel,PipCar.Trim.doorPanel(frame,-1)))
            let triangles=pieces(high)+pieces(glass)
            for obstacle in [hull,dash,leaf] {
                try require(!triangles.contains{tri in
                    tri.hi.x > -1.9 && obstacle.hits(tri,{_,_ in false}).count>0
                },"a limb, garment or prop crosses the Midge at \(scene.time)")
            }
        }
        try require(maxNear<11300 && maxFar<3900 && maxFar<maxNear/2,
                    "the quiet insert exceeds either detail budget (\(maxNear)/\(maxFar))")
        let scene=PipComb.sample(sinceFlash:36,lady:.standing,jo:jo)!
        guard let card=scene.caughtPrint else {throw GameError.message("Two pips • quiet • no print in hand")}
        try require(scene.handover && distance(card.at(PipComb.printPinch),scene.left.contact)<0.002,
                    "the print does not reach the hand")
        for owner in [PipComb.Print.jo,.wiper,.post] {
            try require(PipComb.sample(sinceFlash:36,lady:.standing,jo:jo,print:owner)?.caughtPrint==nil,
                        "Loveday keeps a second print after it has been handed over")
        }
        var square:Basis?
        far.reset();far.t=shell
        far.pipCombPrint(shell.applied(to:card),heldLadder:true){_,pose in square=pose}
        try require(square != nil && far.t.p==shell.p && far.t.x==shell.x &&
                    far.v.allSatisfy{distance($0.pos,shell.at(card.p))<0.079},
                    "the print or pencil marks are drawn in the wrong coordinate space")
        far.reset()
        try require(far.pipJoHair(jo.frame,RigOut().fabric,pressed:0.87,time:7,asset:hair) &&
                    far.count/3>200 && far.v.allSatisfy{$0.pos.y>1.39 && $0.pos.y<1.80},
                    "the capless title head is missing or displaced")
        let yard=Basis(v3(PipCar.bay,catalog.contactY(PipCar.bay)))
        let height:(V2)->Float={catalog.contactY(xz(yard.at(v3($0))))-yard.p.y}
        for time:Float in [26,39] {
            let onSite=PipComb.sample(sinceFlash:time,lady:.standing,height:height)!
            for foot in [onSite.leftFoot,onSite.rightFoot] {
                try require(abs(foot.p.y-height(xz(foot.p)))<0.0001,
                            "her boot floats above the real forecourt at \(time)")
            }
            try require(abs(onSite.base!.p.y-height(PipCar.ladyMark))<0.0001,
                        "the platter does not meet the surveyed forecourt")
        }
        for i in stride(from:0,through:241,by:3) {
            let t=26+Float(i)*dt
            let scene=PipComb.sample(sinceFlash:t,lady:.seated(door:PipCar.restDoor,tuck:0),height:height)!
            high.reset();glass.reset()
            high.pipComb(scene,shell:.identity,panes:glass,eye:eyes,lod:0,rig:rig)
            let angles=PipCar.leftDoor(.identity,scene.door!)
            let leaf=LotGullIndex(lotGullFaces(trim.skin.left,angles)+lotGullFaces(trim.port,angles)
                                  + lotGullFaces(panel,PipCar.Trim.doorPanel(angles,-1)))
            let tris=pieces(high)+pieces(glass)
            try require(!tris.contains{tri in
                tri.hi.x > -1.9 && (!leaf.hits(tri,{_,_ in false}).isEmpty ||
                                    !hull.hits(tri,{_,_ in false}).isEmpty)
            },"the already-ajar car intersects Loveday or her lady at \(t)")
        }
        let view=PipComb.view(.print,scene,shell:shell)
        try require(PipComb.lod(scene,shell:shell,view:view)==0 && view.project(shell.at(card.p)) != nil,
                    "the print insert misses the card")
        print("quiet • zero Midge crossings • two comb strokes and pat • \(maxNear)/\(maxFar) triangles • hairline \(hairlineMiss)m")
    }
}
