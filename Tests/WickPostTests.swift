import Foundation
import simd

extension Assemblies {
    static func wickPostChecks(_ catalog:Catalog)throws {
        func require(_ okay:Bool,_ message:String)throws {
            if !okay {throw GameError.message("Real Wick sign • "+message)}
        }
        guard let post=WickPost.Layout(catalog) else {throw GameError.message("No Wick approach on the A99")}
        let world=catalog.world
        let sign=post.lettering.p
        let postDay=Mesh(),postWet=Mesh(),far=Mesh(),keep=Basis(V3(7,4,2),0.11)
        postDay.t=keep
        postDay.wickPost(post)
        postWet.wickPost(post,wet:1)
        far.wickPost(post,detail:2)
        let inscription=postDay.labels.filter{$0.text=="WICK"}
        try require(inscription.count==1 && inscription[0].size==V2(1.297,0.438) &&
                    distance(inscription[0].pos,sign)<0.0001 && dot(inscription[0].f,post.face.z)>0.999,
                    "the sign changes the Lizard board’s letter scale or orientation")
        try require(postDay.t.p==keep.p && postDay.count/3<580 && far.count/3<155 &&
                    postWet.v.contains{$0.mat==Paint.mark.rawValue},
                    "the post draws too much geometry or loses its reflectors")
        let pavement=world.nearest(xz(post.parked.p))
        try require(pavement.id==post.road.id && pavement.edge>1.54 &&
                    world.nearest(xz(post.compare.p)).edge>3.10 && world.nearest(xz(post.face.p)).edge>3.10,
                    "the sign, standing mark or parked van intrudes into the A99 carriageway")
        for d:Float in [15,22,34,47,62,81,100] {
            let p=post.road.sample(post.station-d,offset:-post.road.style.lane).p
            try require(catalog.clearSight(p,xz(sign),catalog.contactY(p)+1.13,sign.y,aerial:true),
                        "the sign is obscured on the northbound approach at \(d)m")
        }
        let van=OBB(xz(post.parked.p),V2(2.08,5.35),yawOf(xz(post.parked.z)))
        let corners=[V2(-1.04,-2.675),V2(1.04,-2.675),V2(1.04,2.675),V2(-1.04,2.675)]
        for q in corners {
            let p=xz(post.parked.at(v3(q)))
            try require(world.nearest(p).edge>0.36 && post.apron.contains{$0.height(at:p) != nil},
                        "a Parcel wheel sits outside the lay-by")
        }
        func walk(_ route:[V3])throws {
            for (a,b) in zip(route,route.dropFirst()) {
                let run=max(1,Int(ceil(distance(xz(a),xz(b))*9)))
                var y=post.ground(xz(a),catalog)
                for i in 1...run {
                    let p=lerp(xz(a),xz(b),Float(i)/Float(run))
                    let h=post.ground(p,catalog)
                    try require(van.distanceTo(p)>0.23 && world.nearest(p).edge>1.92 &&
                                catalog.clearForFoot(p,0.30) && post.postFeet.allSatisfy{$0.distanceTo(p)>0.25},
                                "the photo or post path crosses the parked car, road or posts")
                    try require(abs(h-y)<0.079,"the foot path has a \(abs(h-y)) m level jump at \(p)")
                    y=h
                }
            }
        }
        try walk(post.photoWalk)
        try walk(post.mailWalk)
        let anchor=WickPost.exposureAnchor(catalog)
        try require(anchor.x < -0.016 && anchor.x > -0.038 && abs(anchor.y)<0.018,
                    "the hand crop locates WICK outside its physical square")
        let held=WickPost.sample(post,clock:1.25,opened:1,anchor:anchor)
        guard let landmark=held.view.project(sign),
              let copy=held.view.project(held.print.at(V3(anchor.x,anchor.y,0))),
              let mail=WickPost.mailView(post).project(held.envelope.p) else {
            throw GameError.message("The print, envelope or street sign falls behind a comparison camera")
        }
        try require(abs(landmark.y-copy.y)<0.024 && landmark.x-copy.x>0.47 && abs(copy.x)<0.63 &&
                    copy.z>0.28 && copy.z<0.40 && abs(mail.x)<0.27 && abs(mail.y)<0.45,
                    "the real WICK and the one in the paper fail the first-person comparison")
        for finger in held.fingers {
            let q=held.print.localPoint(finger.tip)
            try require(abs(q.x)<0.052 && q.y < -0.032 && q.z>0 && held.view.project(finger.tip) != nil,
                        "a supporting thumb covers the square negative")
        }
        let back=WickPost.sample(post,clock:1.25,opened:1,turned:1,anchor:anchor)
        for tick in 0...60 {
            let sheet=WickPost.sample(post,clock:3.1,turned:Float(tick)/60,anchor:anchor)
            let hand=sheet.fingers
            try require(hand.count==2 && dot(hand[1].tip-hand[0].tip,sheet.view.horizontal) < -0.024,
                        "the handoff swaps Jo's wrists during the turn")
        }
        let artwork=Mesh(),flipped=Mesh(),envelope=Mesh(),closed=Mesh()
        artwork.t=keep
        artwork.wickPhoto(held,heldLadder:true)
        flipped.wickPhoto(back,fingers:false)
        envelope.wickEnvelope(held)
        closed.wickEnvelope(WickPost.sample(post,clock:0))
        try require(artwork.t.p==keep.p && artwork.wetPrints.count==1 && artwork.wetPrints[0].index==1 &&
                    artwork.count/3<850 && dot(back.view.eye-back.print.p,back.print.z)<0 &&
                    envelope.count>closed.count && closed.count/3<260,
                    "the compare shot duplicates a print or the envelope fails to open")
    }
}
