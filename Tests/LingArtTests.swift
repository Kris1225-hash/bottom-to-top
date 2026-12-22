import Foundation
import simd

extension LingTests {
    private static func obscured(_ eye:V3,_ point:V3,_ mesh:Mesh)->Bool {
        let ray=point-eye
        for i in stride(from:0,to:mesh.v.count,by:3) {
            let a=mesh.v[i].pos,u=mesh.v[i+1].pos-a,v=mesh.v[i+2].pos-a
            let e=cross(ray,v),det=dot(u,e)
            if abs(det)<0.00000001 {continue}
            let delta=eye-a
            let w=dot(delta,e)/det
            if w<0 || w>1 {continue}
            let axis=cross(delta,u),q=dot(ray,axis)/det
            if q<0 || q+w>1 {continue}
            let t=dot(v,axis)/det
            if t>0.002 && t<0.97 {return true}
        }
        return false
    }

    static func art(_ models:ArtLibrary)throws {
        let base=Ling.frame,y=SaleRoom.level
        try check("Jo's soles stay on the footbath mat",distance(xz(base.p),SaleRoom.bath)<0.0001 &&
                  abs(base.p.y-y-0.052)<0.001)
        let prop=Mesh(),actor=Mesh(),gull=Mesh()
        let clothes:[Outfit]=[.courier,.breakwater,.marshal,.charcoal]
        let vanishingMargin:Float=0.005
        var obstructions=SaleRoom.panels.map{($0.box,$0.height)}+SaleRoom.furniture
        for side:Float in [-1,1] {
            let lip=OBB(xz(base.at(V3(side*0.877,0,0))),V2(0.068,1.55))
            obstructions.append((lip,0.0955))
        }
        // A conservative box for each timber/stone panel and counter. The
        // sweep tests vertices of the actual assets at up to 30 Hz.
        let regions=obstructions.map { (box,height) in
            (box.p-box.half,box.p+box.half,height)
        }
        var worst=0,frames=0,actions=0,clips=0,seenEscapes=0
        var wingFloor:Float=1,fishFloor:Float=1
        for seed:UInt32 in [46,47] {
            for outcome in 0...2 {
                var game=Ling(seed:seed),tick=0
                while game.result==nil && game.time<17 {
                    if tick.isMultiple(of:2) {
                        let outfit=clothes[(tick/2)%clothes.count]
                        guard let rig=models[outfit.asset,0] else {throw GameError.message("Hold the ling • missing "+outfit.asset)}
                        actor.reset();prop.reset();gull.reset()
                        actor.joRig=RigOut(outfit,.tobacco)
                        actor.lingJo(game,rig,base)
                        if !game.bird.hide {
                            prop.lingFish(game.fish,base)
                            gull.lingBird(game.bird,base,models)
                        }
                        worst=max(worst,(actor.count+prop.count+gull.count)/3)
                        frames+=1
                        let camera=game.view
                        let fish=base.at(game.fish.p)
                        let bird=base.at(game.bird.p+up*(game.bird.air ? 0:0.25))
                        try check("camera clears foyer walls and furniture",regions.allSatisfy { lo,hi,height in
                            let p=camera.eye
                            return p.y>y+height || p.x<lo.x || p.x>hi.x || p.z<lo.y || p.z>hi.y
                        })
                        let sole=actor.v.map(\.pos.y).min() ?? 0
                        try check("planted feet across outfit swaps",abs(sole-base.p.y)<0.006)
                        wingFloor=min(wingFloor,(gull.v.map(\.pos.y).min() ?? y)-y)
                        fishFloor=min(fishFloor,(prop.v.map(\.pos.y).min() ?? y)-y)
                        for mesh in [actor,prop,gull] {
                            for v in mesh.v {
                                let p=v.pos
                                if p.y>y+5 || p.y<y-vanishingMargin {throw GameError.message("Hold the ling • stray vertex at \(p)")}
                                for (lo,hi,h) in regions where p.y<y+h-0.002 {
                                    if p.x>lo.x+0.003 && p.x<hi.x-0.003 && p.z>lo.y+0.003 && p.z<hi.y-0.003 {
                                        throw GameError.message("Hold the ling • fixture overlap at \(p)")
                                    }
                                }
                            }
                        }
                        if game.cue.phase == .warning || game.cue.phase == .leap {
                            actions+=1
                            for point in [fish,bird] {
                                let screen=camera.project(point,4/3)
                                try check("both the fish and the attack read at 4:3",screen.map{abs($0.x)<0.94 && abs($0.y)<0.94} ?? false)
                            }
                            try check("held fish remains readable",!obscured(camera.eye,fish,actor))
                            if obscured(camera.eye,bird,actor) {clips+=1}
                        }
                        if game.cue.phase == .departure,!game.bird.hide,
                           let screen=camera.project(fish),abs(screen.x)<0.98 && abs(screen.y)<0.98 {
                            seenEscapes+=1
                        }
                    }
                    let input=outcome==0 ? steer(game.cue):outcome==1 ? 0:1
                    game.step(1/60,steer:input)
                    tick+=1
                }
                try check("blocked or empty scene finishes",game.result == (outcome==0 ? .held:.lost))
            }
        }
        try check("complete scene stays under budget",worst<8200 && worst>6000)
        try check("windups readable from both sides",actions>=370 && clips*100<actions*5)
        try check("each loss leaves a visible departure",seenEscapes>95)
        try check("bird and fish remain above the sampled floor",wingFloor > -vanishingMargin && fishFloor >= 0)
        print("ling art • \(frames) mesh frames • \(actions) threat poses • \(clips) brief partial bird occlusions • \(worst) triangles peak")
    }
}
