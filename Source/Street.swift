import Foundation
import simd

struct Traffic {
    var ref:LaneRef
    var s:Float
    var speed:Float
    var wanted:Float
    var p:V2
    var yaw:Float
    var model:Vehicle
    var color:Int
    var lane:Int
    var wait:Float=0
    var time:Float=0
    var stun:Float=0
    var braking=false
    var lastJunction:Float=0
    var travelled:Float=0
    var wheelTurn:Float=0
    var box:OBB {OBB(p,V2(model.width,model.length),yaw)}
}
// Run a gait cycle by the distance covered, so a walker who stops at
// a kerb, or walks uphill, doesn't carry on sliding across the ground.
struct Gait {
    let stride,run,moving:Float
    init(_ speed:Float) {
        run=ease(1.9,6.1,speed)
        moving=ease(0,0.83,speed)
        stride=clamp(1.04+speed*0.41,1.10,3.58)
    }
    func advance(_ metres:Float,_ height:Float)->Float {tau*metres/(stride*height)}
}
struct Walker {
    var ref:LaneRef
    var s:Float
    var p:V2
    var yaw:Float
    var phase:Float
    var pace:Float
    var timer:Float
    var clothing:Int
    var panic:Float=0
    var side:Float
    var height:Float
}
extension Game {
    func carSample(_ ref:LaneRef,_ along:Float,_ lane:Int=0)->RoadSample {
        let r=world.roads[ref.id]
        let dist=r.style.dual && lane==1 ? r.style.width*0.127:r.style.lane
        let fade:Float=r.ring ? 1:min(1,max(0.84,min(along,r.meters-along)/9))
        return r.sample(along,reverse:ref.reverse,offset:-dist*fade)
    }
    func spawnCrowd(){
        let p=state.pos
        let town=world.town(p,margin:80)
        let mainRoad=world.nearest(p,extended:true)
        var candidates=[Int]()
        let cell=Tile(p)
        for k in -2...2 {for j in -2...2 {
            if let group=world.drawing[cell.offset(j,k)] {
                var old = -1
                for q in group where q.id != old {candidates.append(q.id);old=q.id}
            }
        }}
        if candidates.isEmpty {return}
        let maxCars=town == nil ? 8:16
        let maxPeople=town == nil ? 3:27
        let original=state.clock<0.3
        for _ in 0..<48 where traffic.count<maxCars {
            let id=random.pick(candidates),road=world.roads[id]
            if road.style == .trail || road.ring {continue}
            let ref=LaneRef(id:id,reverse:random.chance(0.5))
            if traffic.filter({$0.ref==ref}).count>=max(1,Int(road.meters/92)) {continue}
            var s=random.range(4,max(5,road.meters-5))
            if id==mainRoad.id && road.meters>260 {
                s=(ref.reverse ? road.meters-mainRoad.along:mainRoad.along)+random.range(80,238)*(random.chance(0.5) ? 1:-1)
                if s<0 || s>road.meters {continue}
            }
            let band=road.style.dual && random.chance(0.26) ? 1:0
            let sample=carSample(ref,s,band)
            let d=distance_squared(sample.p,p)
            if d<sq(original ? 34:102) || d>sq(275) || sample.p.y<72 {continue}
            if traffic.contains(where:{distance_squared($0.p,sample.p)<sq(15)}) {continue}
            if state.parked.contains(where:{abs($0.p.y-sample.p.y)<6 && distance_squared($0.p,sample.p)<sq(5)}) {continue}
            let model:Vehicle=random.pick(road.style.dual ? [.truck,.van,.coupe,.hatch,.hatch,.taxi,.classic,.rally]:[.hatch,.coupe,.van,.rally,.taxi,.classic,.hatch])
            let wanted=random.range(0.81,1.06)*(band==1 ? 1.17:1)
            let v=min(road.style.limit*wanted,model.maxSpeed*0.91)
            let car=Traffic(ref:ref,s:s,speed:v,wanted:wanted,p:sample.p,yaw:yawOf(sample.f),model:model,color:random.pick(paints),lane:band)
            traffic.append(car)
        }
        for _ in 0..<70 where people.count<maxPeople {
            let road=world.roads[random.pick(candidates)]
            if road.ring || road.style == .motorway || road.style == .trail || road.meters<32 {continue}
            let ref=LaneRef(id:road.id,reverse:random.chance(0.5))
            let s=random.range(12,road.meters-12)
            let side:Float=(random.chance(0.5) ? -1:1)*(road.style.width*0.5+random.range(0.68,2.15))
            let sample=road.sample(s,reverse:ref.reverse,offset:side)
            let d=distance_squared(sample.p,p)
            if d<sq(original ? 8:48) || d>sq(162) {continue}
            if !original && world.town(sample.p,margin:10)==nil && random.chance(0.82) {continue}
            if length(catalog.obstruction(sample.p,0.47))>0 || sample.p.y<4 || inlet(sample.p)<14 {continue}
            if people.contains(where:{distance_squared($0.p,sample.p)<4}) {continue}
            people.append(Walker(ref:ref,s:s,p:sample.p,yaw:yawOf(sample.f),phase:random.f()*tau,pace:random.range(0.78,1.68),timer:random.range(3,15),clothing:random.int(50),side:side,height:random.range(0.91,1.09)))
        }
    }
    func chooseNext(_ car:Traffic)->LaneRef? {
        let start=world.head(car.ref)
        var choices=(world.links[start] ?? []).filter{$0.id != car.ref.id && world.roads[$0.id].style != .trail}
        if choices.isEmpty {return nil}
        if choices.count==1 {return choices[0]}
        let f=dir(car.yaw)
        let current=world.roads[car.ref.id]
        if current.ring {
            if let exit=choices.first(where:{!world.roads[$0.id].ring}), random.chance(0.47) {return exit}
            if let ring=choices.first(where:{world.roads[$0.id].ring}) {return ring}
        }
        if random.chance(0.2) {return random.pick(choices)}
        choices.sort{dot(carSample($0,3).f,f)>dot(carSample($1,3).f,f)}
        return choices[0]
    }
    func updateTraffic(_ dt:Float) {
        crowdClock-=dt
        if crowdClock<=0 {
            crowdClock=0.47
            traffic.removeAll{distance_squared($0.p,state.pos)>sq(315) || $0.wait>25}
            people.removeAll{distance_squared($0.p,state.pos)>sq(183)}
            spawnCrowd()
        }
        let playerP=state.pos
        let localRoad=world.nearest(playerP)
        var offences=false
        for idx in traffic.indices {
            var car=traffic[idx]
            let r=world.roads[car.ref.id]
            let dist=distance_squared(playerP,car.p)
            var wish=min(car.model.maxSpeed*0.88,r.style.limit*car.wanted)
            let gap=r.meters-car.s
            car.stun=max(0,car.stun-dt)
            if gap<42 && (world.links[world.head(car.ref)] ?? []).contains(where:{world.roads[$0.id].ring}) {wish=min(wish,7+gap*0.29)}
            let f=dir(car.yaw)
            // Give way to vehicles on the circle and to the main carriageway.
            if !r.ring && gap<38, let exit=world.nodes[world.head(car.ref)] {
                let incoming=playerP-exit
                let approaching=dot(incoming,state.direction)<1.4 && length(incoming)<max(8,abs(state.speed)*1.8+6)
                let roadHasPriority=localRoad.id>=0 && (world.roads[localRoad.id].ring || world.roads[localRoad.id].trunk || !r.trunk)
                if state.driving && approaching && roadHasPriority && localRoad.id != r.id {
                    wish=min(wish,max(0,(gap-7)*0.77))
                }
                if traffic.contains(where:{world.roads[$0.ref.id].ring && distance_squared($0.p,exit)<sq(13)}) {
                    wish=min(wish,max(0,(gap-6)*0.81))
                }
            }
            let look=max(7,car.speed*1.2+6)
            for other in traffic.indices where idx != other {
                let b=traffic[other]
                if r.ring && !world.roads[b.ref.id].ring && dot(f,dir(b.yaw))<0.8 {continue}
                if !r.ring && b.ref.id != r.id && dot(f,dir(b.yaw))<0.43 {continue}
                let delta=b.p-car.p, along=dot(f,delta)
                if along<=0 || along>look || abs(dot(right(f),delta))>2.2 || dot(f,dir(b.yaw)) < -0.4 {continue}
                let clear=along-(car.model.length+b.model.length)*0.5
                if clear<2.1 {wish=0}
                else {wish=min(wish,max(0,b.speed+clear*0.48-2))}
            }
            let delta=playerP-car.p
            if dist<sq(look+6) && dot(delta,f)>0 && abs(dot(delta,right(f)))<(state.driving ? 2.35:1.65) {
                let wantsStop=state.driving ? Float(6):Float(4.3)
                wish=min(wish,max(0,(dot(delta,f)-wantsStop)*0.98))
            }
            // Keep the car you just left solid to passing AI.
            for parked in state.parked where abs(parked.p.y-car.p.y)<look+5 && abs(parked.p.x-car.p.x)<look+5 {
                let v=parked.p-car.p,along=dot(f,v)
                if along>0 && along<look+4 && abs(dot(right(f),v))<0.53*(parked.model.width+car.model.width) {
                    let clearance=along-(parked.model.length+car.model.length)*0.5
                    wish=min(wish,max(0,(clearance-1.7)*1.64))
                }
            }
            if car.wait>3.1 && dist>64 && r.ring {wish=max(wish,2.1)}
            if car.stun>0 {wish=0}
            car.braking=car.speed>wish+1
            car.speed+=clamp(wish-car.speed,-dt*14,dt*4.1)
            car.wait=car.speed<0.25 ? car.wait+dt:0
            car.time+=dt;car.s+=car.speed*dt
            if car.s>=r.meters {
                if let next=chooseNext(car) {
                    car.ref=next;car.s-=r.meters;car.lastJunction=0
                } else {car.wait=30;traffic[idx]=car;continue}
            }
            car.lastJunction+=dt
            let target=carSample(car.ref,car.s,car.lane)
            let rotation=clamp(angle(yawOf(target.f)-car.yaw),-dt*3.65,dt*3.65)
            car.yaw+=rotation
            let desiredSteer=atan(rotation*car.model.length*0.65/max(0.025,dt*car.speed))
            car.wheelTurn=mix(car.wheelTurn,clamp(desiredSteer*2.3,-1,1),min(1,dt*9))
            car.travelled+=car.speed*dt
            car.p+=unit(target.p-car.p)*min(distance(target.p,car.p),dt*(car.speed+4))
            if dist<64 && state.driving && car.stun<=0 && car.wait<25 {
                let reach=max(0,(state.car!.model.length*0.5)-0.97)
                let tip=playerP+state.direction*(dot(car.p-playerP,state.direction)>0 ? reach:-reach)
                let push=car.box.push(tip,radius:0.98)
                if length_squared(push)>0.0001 {
                    let strength=length(state.direction*state.speed-f*car.speed)
                    state.pos+=push*0.67
                    state.speed*=max(0.38,1-abs(dot(unit(push),state.direction))*0.59)
                    state.slide+=dot(right(state.direction),unit(push))*min(5,strength*0.3)
                    car.p-=push*0.34;car.stun=1.7;car.speed*=0.59
                    if strength>4 {emit("car conflict at \(playerP), ours \(f) speed \(state.speed), theirs \(car.p) dir \(dir(car.yaw)) v \(car.speed) S \(car.s) on \(r.a) - \(r.b)");impact(min(17,strength*0.34),"Traffic contact")}
                    let atFault = dot(car.p-playerP,state.direction)*sign(state.speed)>0.4
                    if strength>23 && atFault && abs(state.speed)>6 && (localRoad.side*dot(localRoad.f,state.direction)>0 || state.mph>52) {offences=true}
                }
            }
            traffic[idx]=car
        }
        for idx in people.indices {
            var w=people[idx]
            w.timer-=dt;w.panic=max(0,w.panic-dt)
            let d=distance_squared(playerP,w.p)
            let running=state.driving && (abs(state.speed)>5 || hornClock>0)
            if running && d<sq(8) {w.panic=2.2}
            if running && d<sq(1.32) && w.panic>2 && abs(state.speed)>8 {
                if state.law.grace<=0 {emit("hazard near pedestrian, player \(playerP) ped \(w.p) road \(world.roads[w.ref.id].code) at \(w.s) side \(w.side) actual edge \(world.edgeDistance(w.p))")}
                offences=true
                let escape=unit(w.p-playerP)
                w.p+=escape*1.4
            }
            let speed:Float=w.panic>0 ? 4.4:w.timer<0 ? 0:w.pace
            if w.timer < -2.5 {w.timer=random.range(4,13)}
            let road=world.roads[w.ref.id]
            w.s+=speed*dt
            if w.s>road.meters-11 {w.ref=w.ref.flipped;w.s=11.1;w.side*=(-1)}
            let shift=w.panic>0 ? sign(w.side)*2.4:0
            let step=road.sample(w.s,reverse:w.ref.reverse,offset:w.side+shift)
            let dest=w.p+unit(step.p-w.p)*min(speed*dt,distance(step.p,w.p))
            var correction=catalog.obstruction(dest,0.29)
            for a in state.parked where abs(a.p.y-dest.y)<5 && abs(a.p.x-dest.x)<4 {correction+=a.box.push(dest,radius:0.34)}
            if length_squared(correction)>0.0001 || world.floorY(dest)<0.5 {
                w.ref=w.ref.flipped;w.s=road.meters-w.s;w.side*=(-1);w.timer=0
            } else {
                w.phase+=Gait(speed).advance(distance(w.p,dest),w.height)
                w.p=dest
            }
            w.yaw+=clamp(angle(yawOf(step.f)-w.yaw),-dt*5,dt*5)
            people[idx]=w
        }
        if offences && state.law.grace<=0 {wanted(min(3,state.law.level+1),"Dangerous driving")}
    }
    func wanted(_ level:Int,_ why:String) {
        let escalation=state.law.level==0 || level>state.law.level
        state.law.level=max(level,state.law.level)
        state.law.cold=0;state.law.grace=6;state.law.seen=true
        state.law.rewardable=true
        if escalation {
            state.law.spawn=0;state.law.elapsed=0;state.law.arrest=0
            say("Wanted  /  "+why,3.3);sound?(.wrong);emit("wanted \(state.law.level): "+why)
        }
    }
    func updateLaw(_ dt:Float) {
        state.law.grace=max(0,state.law.grace-dt)
        guard state.law.level>0 else {return}
        var law=state.law
        law.elapsed+=dt;law.spawn-=dt
        let p=state.pos
        let f=state.direction
        if law.path.last.map({distance_squared($0.p,p)>sq(2.8)}) ?? true {
            law.path.append(TracePoint(p:p,yaw:state.yaw))
            if law.path.count>160 {law.path.removeFirst(20)}
        }
        if law.spawn<=0 && law.cops.count<law.level && law.cold<3 {
            let a=world.nearest(p,extended:true)
            let r=world.roads[a.id],rev=dot(a.f,f)<0 && !r.ring
            let from=rev ? r.meters-a.along:a.along
            let behind:Float=law.cops.count==1 ? -58:36+Float(law.cops.count)*11
            var s=from-behind
            if s<1 || s>r.meters-1 {s=clamp(from+behind,0,r.meters)}
            let loc=r.sample(s,reverse:rev,offset:-r.style.lane)
            if distance(loc.p,p)>11 {
                law.cops.append(Police(p:loc.p,yaw:yawOf(unit(p-loc.p)),speed:min(20,max(9,abs(state.speed)*0.68))))
                law.spawn=2.7
            } else {law.spawn=0.2}
        }
        var visible=false,near=false
        for k in law.cops.indices {
            var unitCar=law.cops[k]
            let v=unitCar.p
            let range=distance(v,p)
            let sees=range<22 || (range<62+Float(law.level)*13 && catalog.clear(v,p))
            if sees {visible=true;unitCar.lost=0} else {unitCar.lost+=dt}
            var goal=p+f*clamp(state.speed*0.34,0,9)
            if range>16 && law.path.count>4 {
                var nearest=law.path.count-1,least=Float.infinity
                for j in law.path.indices.reversed(){
                    let cost=distance_squared(v,law.path[j].p)
                    if cost<least {nearest=j;least=cost}
                }
                goal=law.path[min(law.path.count-1,nearest+max(3,Int(unitCar.speed*0.23)))].p
            }
            let turn=angle(yawOf(goal-v)-unitCar.yaw)
            let top=Float(16+law.level*6)+min(4,law.elapsed*0.21)
            let desired=min(top,range*1.35+abs(state.speed)*0.81+2)*(1-sat(abs(turn)*0.59)*0.79)
            unitCar.speed+=clamp(desired-unitCar.speed,-dt*15,dt*8.8)
            unitCar.yaw+=clamp(turn,-dt*2.17,dt*2.17)
            unitCar.lastHit-=dt
            let probe=v+dir(unitCar.yaw)*unitCar.speed*dt
            let collision=catalog.obstruction(probe,1.06)
            unitCar.p=probe+collision
            if length_squared(collision)>0.00001 || floorHazard(probe) {
                unitCar.speed*=0.78;unitCar.stuck+=dt
                if floorHazard(probe) {unitCar.p=v}
                if unitCar.stuck>0.55 {unitCar.yaw+=dt*3.5}
            } else {unitCar.stuck=max(0,unitCar.stuck-dt*0.1)}
            if range<(state.driving ? 4.4:3.6) && abs(state.speed)<4.2 {near=true}
            if range<3.55 && unitCar.lastHit<=0 && state.driving {
                let relative=unitCar.speed*dir(unitCar.yaw)-f*state.speed
                let closing=max(0,dot(relative,unit(p-v)))
                let bump=clamp(closing*0.39,0,8.5)
                state.slide+=dot(right(f),unit(p-v))*bump
                state.speed*=max(0.81,1-closing*0.012)
                if closing>3.9 {impact(bump,"Patrol contact")}
                unitCar.speed=min(unitCar.speed*0.23,abs(state.speed)*0.36);unitCar.lastHit=2.25
            }
            if range<2.8 {unitCar.p=p+unit(unitCar.p-p)*2.8;unitCar.speed=min(unitCar.speed,3)}
            unitCar.travelled=(unitCar.travelled ?? 0)+distance(unitCar.p,v)
            unitCar.wheelTurn=clamp(turn*2.1,-1,1)
            law.cops[k]=unitCar
        }
        law.cops.removeAll{$0.lost>14 || $0.stuck>6}
        law.seen=visible
        law.cold=visible ? max(0,law.cold-dt*2):law.cold+dt
        law.arrest=near ? law.arrest+dt:max(0,law.arrest-dt*1.4)
        if law.arrest>3.9 {
            state.busts+=1
            if state.job != nil {fail("Caught by the patrol")} else {mode = .busted;sound?(.wrong);emit("busted")}
            return
        }
        if law.cold>=Float(6+law.level*2) {
            state.law=Law();state.law.grace=7;state.escapes+=1
            sound?(.pickup);say("Patrol lost  /  coast clear")
            emit("evaded after \(Int(law.elapsed))s")
        } else {state.law=law}
    }
}
