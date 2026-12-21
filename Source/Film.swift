import Foundation
import simd

struct FilmRun:Codable {
    var far:Bool?
    var rings:Int=0
    var interval:Float=0
    var shutter:Float=0
    var routeB=false
    var stopped:Projector?
    var open:Bool {shutter>=0.48}
    var released:Bool {far != nil && rings==(far==true ? 2:1)}
    var printTitle:String {Projector.title(far==true)}
}

struct Projector:Codable {
    let far:Bool
    let replay:Bool
    var started=false
    var frames:Float=0
    var speed:Float=18
    var drag:Float=0
    var slack:Float=1.02
    var tears=0
    var flash:Float=0
    var duration:Float {far ? 522:450}
    var progress:Float {sat(frames/duration)}
    var end:Bool {frames>=duration}
    var part:Int {min(4,Int(progress*5))}
    var target:Float {
        let tempos:[Float]=far ? [18,24,16,22,18]:[18,14,20,16,22]
        return tempos[part]
    }
    var next:Float? {
        guard part<4 else {return nil}
        var copy=self
        copy.frames=duration*Float(part+1)*0.2+0.5
        return copy.target
    }
    var tolerance:Float {far ? 2.05:2.45}
    var steady:Bool {abs(speed-target)<=tolerance}
    var valid:Bool {
        (0...duration).contains(frames) && (10...28).contains(speed) &&
        (0...1.01).contains(drag) && (0...1.25).contains(slack) &&
        (0...2).contains(tears) && (0...1).contains(flash) &&
        (started || (frames==0 && tears==0))
    }
    static func title(_ far:Bool)->String {far ? "Night post":"The last light"}
    var title:String {Self.title(far)}

    // The governor keeps its last setting when released. A change of
    // shot gives a short grace period. The third tear is the end of
    // the print, but the first two give the operator a fresh splice.
    mutating func tick(_ dt:Float,_ throttle:Float)->Sound? {
        flash=max(0,flash-dt)
        guard started else {return nil}
        let cut=part
        if replay {speed=target}
        else {speed=clamp(speed+throttle*dt*9,10,28)}
        frames=min(duration,frames+speed*dt)
        if part != cut {
            slack=1.1;drag=0
            return replay ? nil:.blip
        }
        if replay {return nil}
        slack=max(0,slack-dt)
        if steady {drag=max(0,drag-dt*1.32)}
        else if slack<=0 {
            drag=min(1,drag+dt*min(1.25,0.41+0.055*abs(speed-target)))
            if drag>=1 {
                tears+=1;speed=target;slack=0.75;flash=0.7;drag=0
                return .wrong
            }
        }
        return nil
    }
}

extension Run {
    var projecting:Bool {show != nil}
    var hasReel:Bool {(prints ?? 0)>0}
    var validCinema:Bool {
        if let library=prints {
            guard revision>=15,(1...3).contains(library),done.contains(Redway.job) else {return false}
        }
        if let lamp=show {
            guard revision>=15,lamp.valid,!motoring,!atDeck,!atScope,!atOche,trial==nil,sounds==nil,
                  distance(pos,Redway.console)<2.2 else {return false}
            if lamp.replay {
                return job==nil && ((prints ?? 0) & (lamp.far ? 2:1)) != 0
            }
        }
        guard job?.id==Redway.job || job?.film != nil || projecting else {return true}
        guard revision>=15,let j=job,j.id==Redway.job,let reel=j.film,
              !driving,!aboard,!atDeck,!atOche,!atScope,sounds==nil,trial==nil,bike != nil,
              (0...2).contains(j.stage),(0...2).contains(reel.rings),
              (0...4.1).contains(reel.interval),(0...0.51).contains(reel.shutter),
              (reel.rings>0)==(reel.far != nil),reel.rings<2 || reel.far==true,
              reel.shutter==0 || reel.released,(j.stage==2)==projecting else {return false}
        if let stopped=reel.stopped {
            guard j.stage==1,stopped.valid,stopped.started,!stopped.end,
                  !stopped.replay,stopped.far==reel.far else {return false}
        }
        if j.stage==0 {return j.bonus==0}
        if j.stage==2 && show?.far != reel.far {return false}
        return reel.open && j.bonus==(reel.far==true ? 550:0)
    }
}

extension Game {
    var deliveringFilm:Bool {state.job?.id==Redway.job}
    func borrowPlover()->Bool {
        let yaw:Float = -0.26
        guard !state.motoring,!state.projecting,!state.atOche,!state.atDeck,!state.atScope,
              distance(state.pos,Redway.shop)<3.36,let p=catalog.freeStand(state,yaw) else {return false}
        var b=state.plover
        b.stand=p;b.parkedYaw=yaw;b.lean=0;b.effort=0;b.energy=1
        state.bike=b
        return true
    }
    func ringArchive() {
        guard state.cycling,let j=state.job,j.stage==0,var reel=j.film else {return}
        let far=distance_squared(state.pos,Redway.eastBox)<sq(6.3)
        let p=far ? Redway.eastBox:Redway.westBox
        guard distance_squared(p,state.pos)<sq(6.3) else {return}
        if abs(state.speed)>2.4 {say("Slow to a stop and ring again");return}
        if reel.released && reel.far==far {return}
        if reel.far != far {reel=FilmRun()}
        reel.far=far;reel.routeB=far;reel.rings+=1;reel.interval=4
        jobChoice=far ? 1:0;nav.choice=""
        if reel.released {
            sound?(.latch);say("Shutter open   /   Get off and take the tin",3.3)
            emit("archive released " + reel.printTitle)
        } else {say("Starlight   /   One more ring",2.8)}
        state.job?.film=reel
    }
    func tickCinema(_ dt:Float,_ input:Control) {
        if var lamp=state.show {
            if let note=lamp.tick(dt,input.gas) {sound?(note)}
            if lamp.tears>=3 {fail("Three torn splices. Keep the needle in the gold band.");return}
            if lamp.end {
                state.show=nil
                if lamp.replay {say("End of reel");sound?(.latch);refresh();return}
                if let j=state.job {
                    state.prints=(state.prints ?? 0) | (lamp.far ? 2:1)
                    emit("screened " + lamp.title + " with " + String(lamp.tears) + " splices")
                    complete(j)
                }
                return
            }
            state.show=lamp
        } else if var reel=state.job?.film,state.job?.stage==0,reel.far != nil {
            if reel.released {reel.shutter=min(0.5,reel.shutter+dt)}
            else {
                reel.interval=max(0,reel.interval-dt)
                if reel.interval<=0 {reel.far=nil;reel.rings=0;say("Starlight   /   Ring twice to try again")}
            }
            state.job?.film=reel
        }
    }
    func useCinema(_ site:Site) {
        guard !state.motoring,state.lift<0.22 else {say("Step off the bike first");return}
        if site.id==Redway.finish {
            guard state.law.level==0 else {say("Lose the patrol before screening");return}
            guard distance(state.pos,Redway.console)<1.66,state.pos.x>Redway.lantern.x+0.48 else {
                say("Stand beside the brass dial on the east side");return
            }
            if let j=state.job {
                guard j.stage==1,let far=j.film?.far,let parked=state.bike?.stand,
                      distance(parked,Redway.lantern)<12 else {
                    say("Park the bike and print beside the cinema");return
                }
                state.job?.stage=2
                state.show=j.film?.stopped ?? Projector(far:far,replay:false)
                state.job?.film?.stopped=nil
            } else if let library=state.prints {
                state.show=Projector(far:library==2,replay:true)
            } else {return}
            state.yaw=yawOf(Redway.lantern-state.pos)
            state.velocity = .zero;mounting=nil;state.lift=0;state.airborne=0
            sound?(.latch);emit("threaded projector")
            refresh();store(true);return
        }
        guard let reel=state.job?.film,state.job?.stage==0,site.id==Redway.short || site.id==Redway.long else {return}
        let far=site.id==Redway.long
        let box=far ? Redway.eastBox:Redway.westBox
        guard reel.open && reel.far==far else {say(far ? "Ring twice on the Plover":"Ring once on the Plover");return}
        let arm=state.pos-box
        guard dot(arm,dir(site.yaw))>0.58,abs(dot(arm,right(dir(site.yaw))))<1.64,length(arm)<2.68 else {
            say("Walk up to the open shutter");return
        }
        guard let parked=state.bike?.stand,distance(parked,box)<6.91 else {say("Park the bike at the archive");return}
        state.job?.stage=1;state.job?.bonus=far ? 550:0
        jobChoice=0;nav.choice=""
        say(reel.printTitle+"   /   Strapped to the rack",3.6)
        sound?(.pickup);emit("loaded " + reel.printTitle)
        refresh();store(true)
    }
    func lampAction() {
        guard state.show != nil else {return}
        if state.show?.started != true {
            state.show?.started=true
            sound?(.accept);emit("projector rolling")
        }
    }
    func lampChoice() {
        guard let lamp=state.show,lamp.replay,!lamp.started,state.prints==3 else {return}
        state.show=Projector(far:!lamp.far,replay:true)
        sound?(.blip)
    }
    func leaveLamp() {
        guard let lamp=state.show else {return}
        state.show=nil
        if deliveringFilm {
            state.job?.stage=1
            state.job?.film?.stopped=lamp.started ? lamp:nil
            if lamp.started {say("Print stopped   /   Delivery clock running",2.9)}
        }
        sound?(.latch);refresh()
    }
}

extension Game {
    // Follow the nearest edge of the selected loop. Unlike motor routing,
    // the path may begin on the pavement and end with a short walk.
    func guideRedway(_ dt:Float) {
        guard let job=state.job,let reel=job.film else {return}
        let back=job.stage>0
        let far=back ? reel.far==true:jobChoice%2==1
        let p=state.pos
        let id=back ? Redway.finish:far ? Redway.long:Redway.short
        let marker=catalog.site(id)
        let bike=state.bike?.stand
        let findBike=bike.map{distance($0,p)>2 && (back ? distance($0,Redway.lantern)>11.9:!reel.open || distance($0,marker.p)>6.6)} ?? false
        let door:Bool=back ? bike != nil && !findBike:reel.open && !findBike && !state.cycling
        let key="@"+id+(findBike ? "/plover":door ? "/foot":"/ride")
        let target=findBike ? bike!:door ? marker.interaction:back ? Redway.stand:far ? Redway.east:Redway.west
        nav.cooldown-=dt
        if nav.choice==key && nav.cooldown>0 && distance_squared(p,nav.lastStart)<1.1 {return}
        nav=NavPath()
        nav.target=target;nav.choice=key;nav.cooldown=0.22;nav.lastStart=p;nav.code="REDWAY"
        nav.points=[p];nav.tip=findBike ? "Plover":back ? "Cinema":far ? "Starlight":"Whistle"
        if !findBike && !door && distance_squared(p,target)>sq(5.8) {
            let q=Redway.route(far,back)
            var best:Float = .infinity,leg=0,closest=q[0]
            for k in 1..<q.count {
                let a=q[k-1],b=q[k],hit=lerp(a,b,nearestT(p,a,b))
                let d=distance_squared(p,hit)
                if d<best {best=d;leg=k;closest=hit}
            }
            if best>sq(3.54) {nav.points.append(closest)}
            nav.points+=q[leg...]
        } else if door && back && p.x<Redway.lantern.x+0.67 && p.y<8475.3 && p.y>8472.75 {
            // Walk around the flight case rather than through the wood.
            let z:Float=p.y>8474 ? 8475.28:8472.7
            nav.points += [V2(min(p.x,5472.86),z),V2(Redway.console.x,z)]
        }
        if nav.points.last != target {nav.points.append(target)}
        if nav.points.count<2 {nav.points.append(target)}
        for (a,b) in zip(nav.points,nav.points.dropFirst()) {nav.distance+=distance(a,b)}
        nav.next=nav.distance
        var travelled:Float=0,first:V2?
        for (a,b) in zip(nav.points,nav.points.dropFirst()) {
            let d=distance(a,b)
            if d<0.1 {continue}
            let f=unit(b-a)
            if let lead=first,dot(lead,f)<0.78 && travelled>3 {
                nav.turn=angle(yawOf(f)-yawOf(lead))
                nav.next=travelled;break
            }
            if first==nil && d>0.38 {first=f}
            travelled+=d
        }
    }
}

extension Catalog {
    func restoreStreetFurniture(_ run:inout Run,type:Int) {
        func blocked(_ box:OBB)->Bool {
            guard type != 7 || Redway.near(box.p,6) else {return false}
            return (walls[Tile(box.p,32)] ?? []).contains{$0.type==type && $0.shape.penetration(box) > -0.023}
        }
        relocateRoadside(&run){blocked($0.box)}
        let cars=run.parked+(run.car.map{[$0]} ?? [])
        func safe(_ p:V2,_ heading:Float,_ rider:Bool,_ also:OBB?)->V2 {
            func hull(_ p:V2)->OBB {OBB(p,rider ? V2(0.69,1.78):V2(0.83,0.83),heading)}
            guard blocked(hull(p)) else {return p}
            for k in 1...66 {
                for i in 0..<18 {
                    let q=p+dir(Float(i)*tau/18)*(Float(k)*0.198)
                    let b=hull(q)
                    guard world.edgeDistance(q)>0.9,clearForFoot(q,0.45),
                          (also?.penetration(b) ?? -3) < -0.12,
                          (walls[Tile(q,32)] ?? []).allSatisfy({$0.shape.penetration(b) < -0.085}),
                          !cars.contains(where:{distance_squared($0.p,q)<49 && $0.box.penetration(b) > -0.16}) else {continue}
                    return q
                }
            }
            return p
        }
        if let b=run.bike,let stand=b.stand {
            run.bike?.stand=safe(stand,b.parkedYaw,true,OBB(run.pos,V2(1,1)))
        }
        guard !run.driving && !run.aboard else {return}
        let place=safe(run.pos,run.yaw,run.cycling,run.plover.box)
        if run.pos != place {
            run.pos=place;run.velocity = .zero;run.speed=0;run.lift=0;run.airborne=0
            run.bike?.lean=0;run.bike?.effort=0;run.steer=0
        }
    }
}
