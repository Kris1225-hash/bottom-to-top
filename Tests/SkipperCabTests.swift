import Foundation
import simd

enum SkipperCabTests {
    private static func check(_ condition:Bool,_ label:String)throws {
        if !condition {throw GameError.message("Skipper cab • "+label)}
    }
    private static func triangles(_ mesh:Mesh)->[LotGullTriangle] {
        stride(from:0,to:mesh.v.count,by:3).map { i in
            LotGullTriangle(a:mesh.v[i].pos,b:mesh.v[i+1].pos,c:mesh.v[i+2].pos,m:.matte)
        }
    }
    private static func obstruction(_ from:V3,_ to:V3,_ body:[LotGullTriangle])->Bool {
        let ray=to-from
        return body.contains{t in t.ray(from,ray).map { (0.001...0.997).contains($0) } ?? false}
    }

    static func run(_ art:ArtLibrary)throws {
        typealias Cab=Skipper.Cab
        guard let stock=art["van",0],let dace=art["dace",0],let hedley=art["hedley",0],
              let fly=art["gull",0],let perch=art["quaygull",0] else {
            throw GameError.message("Skipper cab • missing mesh pack")
        }
        let asset=Skipper.Skin(stock,level:0)
        guard let ordinary=asset.front,let skin=asset.cabFront else {throw GameError.message("Skipper cab • missing Parcel skin")}
        try check(skin.cutArea>ordinary.cutArea+0.1 && skin.originalArea==ordinary.originalArea,
                  "remove the false floor behind the seats without altering the stock shell")
        let opening=Cab.rollPane(skin.upperL,1)
        let shut=Cab.rollPane(skin.upperL,0)
        let raised=Cab.rollPane(skin.upperL,0.42)
        let admitted=Cab.rollPane(skin.upperL,Cab.clearOpening)
        let sum:(ArtPart)->Float={$0.pieces.flatMap(\.faces).reduce(0){$0+BodySkin.area($1)}}
        try check(sum(shut)==sum(skin.upperL) && sum(shut)>0.2,"closed pane preserves original faces")
        try check(sum(raised)>0.1 && sum(raised)<sum(shut) && sum(opening)<0.0001,"wind-down progressively conceals pane")
        let glassTop=admitted.pieces.flatMap(\.faces).flatMap{[$0.a.y,$0.b.y,$0.c.y]}.max() ?? 0
        try check(glassTop<1.40 && sum(skin.upperR)>0.2,"only left pane rolls and bird corridor is clear")
        try check(asset.mirrorFaces.count==4 && asset.mirrorless != nil,"both physical mirror plates")
        try check(Cab.clear(skin.glass).pieces.allSatisfy{$0.material == .clearCab},"clear screen tagging")
        let sideEye=Cab.passengerView(.identity).eye
        let wall=Mesh()
        Cab.bulkhead(wall,.identity,true,0)
        let panels=triangles(wall)
        let p=Cab.port
        try check(!obstruction(p+V3(0,0,0.20),p-V3(0,0,0.20),panels),"open bore")
        try check(obstruction(p+V3(0,0.043,0.20),p+V3(0,0.043,-0.20),panels),"wood around bore")
        wall.reset()
        Cab.bulkhead(wall,.identity,false,0)
        try check(obstruction(p+V3(0,0,0.20),p-V3(0,0,0.20),triangles(wall)),"ordinary bulkhead still closes")

        var worstThumb:Float=0,worstNear=0,worstMiddle=0
        let actor=Mesh()
        let cuff=Cab.HandCut(dace[joint:"forearmR"])
        let panel=lotGullFaces(skin.body,.identity)+lotGullFaces(skin.left,.identity)+lotGullFaces(skin.right,.identity)
        for (rider,stock) in [(Cab.Rider.dace,dace),(.hedley,hedley)] {
            for action:Cab.Action in [.ride,.dash,.listen] {for n in 0..<19 {
                let time=Float(n)*0.29
                let cab=Cab(rider:rider,action:action,reach:1,window:1)
                let h=stock[joint:"head"],c=stock[joint:"torso"]
                let pose=Cab.RiderPose(cab,time,c.pivot,h.pivot)
                let arm=Cab.arm(pose,stock,side:1,time:time,cut:rider == .dace ? cuff:nil)
                if let a=arm.thumb,let b=pose.rightTouch {worstThumb=max(worstThumb,distance(a,b))}
                try check(pose.hips.p.x<0 && Vehicle.van.eye.x>0,"right-hand-drive sides")
                try check(!obstruction(sideEye,pose.head.p,panel),"head visible through the nearside opening")
                actor.reset()
                actor.skipperRider(cab,.identity,time,0,library:art)
                worstNear=max(worstNear,actor.count/3)
                try check(actor.v.allSatisfy {
                    (-0.895 ... -0.085).contains($0.pos.x) && (0.514...2.07).contains($0.pos.y) &&
                        (Cab.port.z-0.004...1.503).contains($0.pos.z)
                },"rider stays in left seating envelope")
                actor.reset()
                actor.skipperRider(cab,.identity,time,1,library:art)
                worstMiddle=max(worstMiddle,actor.count/3)
            }}
        }
        try check(worstThumb<0.004,"authored bare thumb meets both contact surfaces")
        try check(worstNear<=5300 && worstMiddle<1100 && worstMiddle>700 &&
                  Cab.level(13.99)==0 && Cab.level(14)==1 && Cab.level(43)==2,"rider and range LODs")

        var flock=LotGulls(),samples=0,clashes=0
        for n in 0..<1140 {
            var preview=Cab(rider:.dace,action:.dash,reach:1,window:1)
            preview.gullThrough=flock.usesWindow
            preview.recoil=flock.cabThreat
            flock.step(1/60,LotGulls.Input(position:.zero,yaw:0,fish:n==18 ? 7:0,windowOpen:preview.admitsGull))
            guard n%2==0,let gull=flock.samples().first(where:{$0.local && $0.spot == .dash}) else {continue}
            let bird=gull.root(.identity)
            let model=gull.standing ? perch:fly
            for rider:Cab.Rider in [.dace,.hedley] {
                preview.rider=rider
                preview.recoil=flock.cabThreat
                actor.reset()
                actor.skipperRider(preview,.identity,Float(n)/60,0,library:art)
                let passenger=LotGullIndex(triangles(actor))
                for part in model.parts {
                    for f in lotGullFaces(part,gull.part(part,bird)) {
                        if !passenger.hits(f,{_,_ in false}).isEmpty {clashes+=1}
                    }
                }
            }
            samples+=1
        }
        try check(samples>=85 && clashes==0,"gull clears both riders (\(clashes) intersections)")
        print("Skipper cab • \(samples) gull samples twice • \(worstNear)/\(worstMiddle) rider triangles • \(worstThumb) m contact error")
    }
}
