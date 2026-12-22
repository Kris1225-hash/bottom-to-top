import Foundation
import simd

enum HedleyBoardingTests {
    typealias Actor=HedleyBoarding

    static func run(_ c:Catalog = Catalog(Network())) throws {
        guard let stop=c.harbourStop else {throw GameError.message("No Harbour Parade boarding stop")}
        let art=try ArtLibrary.bundled.get()
        guard let hedley=Actor.Wardrobe.levels[0],let far=Actor.Wardrobe.levels[1],
              let bag=art["swimbag",0],let letter=art["airletter",0],let fish=art["fishback",0]
        else {throw GameError.message("Missing Hedley, bag, airletter or whiting art")}
        var failures=0
        func check(_ ok:Bool,_ title:String) {
            print(ok ? "PASS":"FAIL",title)
            if !ok {failures+=1}
        }
        let plan=Actor.Plan(stop,c)
        func swept(_ t:Float)->(Actor.Pose,ParadeCoach.Pose) {
            let coach=plan.coach(stop,c,elapsed:t)
            return (plan.sample(elapsed:t,coach:coach),coach)
        }

        let waiting=plan.sample(elapsed:nil,idleClock:18.4)
        let waitingLater=plan.sample(elapsed:nil,idleClock:181.7)
        check(waiting.phase == .waiting && waitingLater.phase == .waiting &&
              distance(xz(waiting.frame.p),stop.queue.p)<0.024 &&
              waiting.feet.indices.allSatisfy{
                  distance(waiting.feet[$0].frame.p,waitingLater.feet[$0].frame.p)<0.001 && waiting.feet[$0].planted
              } &&
              c.clearForFoot(xz(plan.jo.p),0.24),
              "jo can wait, speak or move the camera while both of hedley's boots stay in the queue")
        let before=swept(Actor.latch-0.002).0,after=swept(Actor.latch+0.002).0
        let grip=swept(Actor.latch).0
        let handle=grip.bag.at(Actor.handle)
        check(abs(bag.triangles-902)<25 && letter.triangles>100 && fish.triangles>100 &&
              before.bagOwner == .jo && after.bagOwner == .hedley &&
              distance(before.bag.p,after.bag.p)<0.004 &&
              grip.handToJo.map{distance($0.p,handle)<0.046} == true &&
              distance(grip.rightHand.target.p,handle)<0.01,
              "the real bag stays in one place across the shared grip and its ownership cue")
        check(swept(4.95).0.letter != nil && swept(5.68).0.letter == nil &&
              zip([hedley,far],[0,1]).allSatisfy { coat,level in
                  let old=art["hedley",level]![joint:"torso"].pieces.flatMap(\.faces).count
                  let stripped=coat.torso.pieces.flatMap(\.faces).count
                  return stripped<old && stripped>old-160
              },
              "airletter goes into the coat and both levels omit the whiting left in the van")

        if let seat=art["seat_work",0] {
            let mesh=Mesh(),van=Basis.identity
            mesh.drawModel(seat,Basis(Skipper.Cab.passenger).scaled(V3(-1,1,1)),ArtPaint())
            let prop=Actor.fishOnSeat(van)
            let cushion=ray(prop.p+up*0.041,-up,mesh.v) ?? .infinity
            check(abs(cushion-0.041)<0.009,"the separate whiting rests on parcel 83's actual passenger cushion")
        }

        var bodies=true,ground=true,doors=true
        var skid:Float=0,maxKnee:Float=0,maxGrip:Float=0,maxShift:Float=0
        var worstLeg:Float=0,worstGrip:Float=0
        var previous:(Actor.Pose,ParadeCoach.Pose)?
        for tick in 0...Int(Actor.duration*60) {
            let t=Float(tick)/60
            let (p,coach)=swept(t)
            let rig=Actor.Skeleton(p,hedley)
            let frames=[rig.pelvis,rig.chest,rig.neck,p.bag]+p.feet.map(\.frame)+rig.arms.map(\.lower)
            bodies=bodies && frames.allSatisfy{
                $0.p.x.isFinite && $0.p.y.isFinite && $0.p.z.isFinite &&
                abs(length_squared($0.x)-1)<0.004 && abs(dot($0.y,$0.z))<0.004
            }
            let k=rig.legs.map(\.miss).max() ?? 0
            if k>maxKnee {maxKnee=k;worstLeg=t}
            for i in p.hands.indices where p.hands[i].contact != .loose && p.hands[i].bind>0.96 {
                let g=rig.arms[i].miss
                if g>maxGrip {maxGrip=g;worstGrip=t}
            }
            if let (earlier,b)=previous {
                let local=coach.basis.localPoint(p.frame.p),prior=b.basis.localPoint(earlier.frame.p)
                maxShift=max(maxShift,distance(local,prior))
                for i in p.feet.indices where p.feet[i].planted && earlier.feet[i].planted {
                    let a=coach.basis.localPoint(p.feet[i].frame.p)
                    let d=b.basis.localPoint(earlier.feet[i].frame.p)
                    skid=max(skid,distance(a,d))
                }
            }
            if p.phase == .walk {
                ground=ground && c.clearForFoot(xz(p.frame.p),0.24) && coach.vehicleBox.distanceTo(xz(p.frame.p))>0.22
            }
            if (6.74...8.47).contains(t) {doors=doors && coach.canBoard}
            if t>Actor.departure+0.18 {doors=doors && coach.opening==0 && !coach.canBoard}
            previous=(p,coach)
        }
        check(bodies && maxShift<0.063,"rig is finite and full-sequence pelvis continuity stays within "+String(maxShift)+" m per frame")
        check(ground && skid<0.003,"queue to foot clears site collision, grounded contact slip "+String(skid)+" m")
        check(maxKnee<0.032 && maxGrip<0.030,"bounded IK reach, boot "+String(maxKnee)+" m @ "+String(worstLeg)
              + " s and hand "+String(maxGrip)+" m @ "+String(worstGrip)+" s")
        check(doors,"the coach opens ahead of the tread beats and shuts before the departure")
        for i in Actor.treadTimes.indices {
            let t=Actor.treadTimes[i]
            let tread=ParadeCoach.treads[i]
            let (p,coach)=swept(t+0.002)
            let foot=p.feet[i%2]
            let q=coach.basis.localPoint(foot.frame.p)
            let within=q.x>tread.left && q.x<tread.right
            let touches=abs(q.y-tread.height)<0.009
            check(foot.planted && within && touches,"stamped tread "+String(i+1)+" has a real sole marker")
        }

        let geometry=Mesh()
        var worstJamb:Float=0,worstJambTime:Float=0
        var worstJambPoint=V3.zero
        for tick in Int(6.10*60)...Int(8.79*60) {
            let t=Float(tick)/60
            let (p,coach)=swept(t)
            geometry.reset()
            geometry.hedleyBoarding(p,lod:1)
            for vertex in geometry.v {
                let q=coach.basis.localPoint(vertex.pos)
                guard abs(q.x-ParadeCoach.hingeX)<0.022 &&
                      q.y>ParadeCoach.doorSill-0.13 && q.z>3.50 && q.z<5.03 else {continue}
                let overlap=max(ParadeCoach.doorRear-q.z,q.z-ParadeCoach.doorFront,
                                ParadeCoach.doorSill-q.y,q.y-ParadeCoach.doorTop)
                if overlap>worstJamb {worstJamb=overlap;worstJambTime=t;worstJambPoint=q}
            }
        }
        let jamb=String(format:"doorway clearance %.3f m at %.2f s, coach-local (%.2f, %.2f, %.2f)",
                        -worstJamb,worstJambTime,worstJambPoint.x,worstJambPoint.y,worstJambPoint.z)
        check(worstJamb<0.034,jamb)

        let boarded=swept(15.55)
        let waved=boarded.0
        let parked=swept(Actor.departure)
        let seated=swept(Actor.seatedAt+0.06)
        let no=plan.sample(elapsed:15.55,coach:boarded.1)
        check(waved.wave>0.93 && waved.leftHand.contact == .acknowledge &&
              waved.phase == .seated && waved.letter==nil && swept(14.99).0.wave<0.01 &&
              swept(16.28).0.wave<0.01 && distance(xz(parked.0.frame.p),xz(waved.frame.p))>1 &&
              no.leftHand.target.p==waved.leftHand.target.p && no.bag.p==waved.bag.p,
              "the 15 s glass beat and later acknowledgment follow the moving coach and seek exactly")
        let chair=ParadeCoach.passengerSeat(seated.1,row:Actor.windowRow,place:Actor.windowPlace)!
        let relative=chair.localPoint(seated.0.frame.p)
        check(abs(relative.x)<0.03 && abs(relative.z)<0.035 && relative.y < -0.35 && relative.y > -0.43,
              "hedley settles into the actual window-seat cushion")

        let mesh=Mesh(),glass=Mesh()
        let shots:[(Actor.Shot,Float)]=[(.exchange,0.75),(.stairs,7.39),(.glass,15.55)]
        for (shot,t) in shots {
            let (p,coach)=swept(t)
            let view=Actor.shot(shot,plan:plan,stop:stop,actor:p,coach:coach)
            let r=Actor.Skeleton(p,hedley)
            let head=r.neck.at(V3(0,0.119,0.01))
            let marker:V3=shot == .stairs ? p.feet[1].frame.p:shot == .glass ? p.leftHand.target.p:p.bag.p
            let contents=[head,marker].compactMap{view.project($0)}
            check(contents.count==2 && contents.allSatisfy{abs($0.x)<0.94 && abs($0.y)<0.98} &&
                  Actor.lod(p,view:view)==0 && c.clearForFoot(xz(view.eye),0.06),
                  "composed hero camera "+String(describing:shot)+" contains face and its action")
            guard shot == .glass else {continue}
            mesh.reset()
            glass.reset()
            mesh.paradeCoach(coach,glass,lod:0)
            let face=unit(head-view.eye)
            let glassHit=ray(view.eye,face,glass.v)
            let bodyHit=ray(view.eye,face,mesh.v) ?? .infinity
            check(glassHit.map{$0<distance(view.eye,head) && $0>0.35} == true &&
                  bodyHit>distance(view.eye,head)-0.025,
                  "face is visible through the real coach pane before any opaque frame or furnishing")
        }
        let hero=Actor.shot(.glass,plan:plan,stop:stop,actor:waved,coach:boarded.1)
        var paneIntrusion:Float=0
        for t in stride(from:14.98 as Float,through:16.12,by:0.036) {
            let (p,coach)=swept(t)
            geometry.reset()
            geometry.hedleyBoarding(p,lod:1)
            for vertex in geometry.v {
                let q=coach.basis.localPoint(vertex.pos)
                if q.y>1.80 && q.y<3.02 {paneIntrusion=max(paneIntrusion,-q.x-1.245)}
            }
        }
        check(paneIntrusion<0.012,"the seated acknowledgment stays on the cabin side of the window, worst overlap "
              + String(paneIntrusion)+" m")
        var counts=[Int]()
        for lod in 0...2 {
            let m=Mesh()
            m.eyeForPortraits=hero.eye
            let marker=Basis(V3(2,1,3),-0.81)
            m.t=marker
            m.hedleyBoarding(waved,lod:lod)
            counts.append(m.count/3)
            check(m.count>1200 && m.count/3<[9750,2100,1200][lod] &&
                  m.t.p==marker.p && m.t.x==marker.x &&
                  m.v.allSatisfy{$0.pos.x.isFinite && $0.pos.y.isFinite && $0.pos.z.isFinite},
                  "hedley lod "+String(lod)+" submits "+String(m.count/3)+" finite triangles and preserves the caller's basis")
        }
        check(counts[0]>counts[1] && counts[1]>counts[2],"closer views add the actual portrait, suit, hand and bag detail")
        if failures>0 {throw GameError.message("Hedley boarding: "+String(failures)+" regression failures")}
    }

    private static func ray(_ eye:V3,_ direction:V3,_ data:[Vertex])->Float? {
        var best:Float = .infinity
        for i in stride(from:0,to:data.count,by:3) {
            let a=data[i].pos,e=data[i+1].pos-a,f=data[i+2].pos-a
            let d=cross(direction,f),size=dot(e,d)
            if abs(size)<0.000001 {continue}
            let q=eye-a,u=dot(q,d)/size
            if u<0 || u>1 {continue}
            let r=cross(q,e),v=dot(direction,r)/size
            if v<0 || u+v>1 {continue}
            let x=dot(f,r)/size
            if x>0.003 && x<best {best=x}
        }
        return best.isFinite ? best:nil
    }
}
