import Foundation
import simd

// Keep a car's ID and parked position completely independent of borrowed
// equipment. Both launch and road vehicle use Run's position and yaw.
struct Helm:Codable {
    let start:Jetty.Port
    var landGoal:String?
    var revs:Float=0
    var turn:Float=0
    var hull:Float=100
    var meters:Float=0
}
extension Run {
    var aboard:Bool {helm != nil}
    var motoring:Bool {driving || aboard || cycling}
    var knots:Float {abs(speed)*1.943844}
    var inSound:Bool {Scilly.owns(pos)}
    var launchTint:Int {inSound ? 0xe15322:0xe96a28}
    var vesselOK:Bool {
        guard let h=helm else {return true}
        return car==nil && trial==nil && (job==nil || job?.id==Sounding.job) && law.level==0 &&
            inSound==(h.start != .penryn) && SailingGround.limit(pos)>0 && inlet(pos)<3 &&
            (0...100).contains(h.hull) && (0...1).contains(h.revs) && abs(h.turn)<2 &&
            abs(speed)<40 && abs(slide)<26 && abs(steer)<1.01 && h.meters>=0 && h.meters<1e8
    }
    func vesselAt(_ port:Jetty.Port)->Bool {
        if port == .penryn {return !(aboard && !inSound)}
        if aboard && inSound {return false}
        return (port == .tresco)==(leftAtTresco==true)
    }
}

enum SailingGround {
    // A gentle coastguard turn before the edge of either playable sea.
    static func centre(_ p:V2)->V2 {
        Scilly.owns(p) ? Scilly.centre+V2(25,592):V2(70,-50)
    }
    static func radius(_ p:V2)->Float {Scilly.owns(p) ? 2560:1830}
    static func limit(_ p:V2)->Float {radius(p)-distance(p,centre(p))}
    static func zone(_ p:V2)->String {
        if Scilly.owns(p) {
            let q=p-Scilly.centre
            if q.y>1010 && q.x<200 {return "Tresco Sound"}
            if q.x < -588 {return q.y>510 ? "Bryher Roads":"St Agnes Roads"}
            if q.y>1510 {return "St Martin’s Flats"}
            if q.y < -100 {return "Peninnis"}
            if q.y>348 {return "St Mary’s Sound"}
            return "Hugh Town"
        }
        if p.y>700 {return "Penryn"}
        if p.x>420 && p.y>285 {return "Carrick Roads"}
        if p.x>390 {return "Falmouth Bay"}
        if p.x < -347 {return "Mount’s Bay"}
        return "Lizard Point"
    }
}

extension Network {
    // World-space distance to the first hard limit at the waterline.
    // Sample the two arch piers separately so there is a real passage.
    func seaRoom(_ p:V2)->Float {
        let coast=inlet(p)
        var d=min(40,1.1-coast,FishQuay.seaClearance(p))
        if coast > -16 {
            let floor=terrain(p)
            d=min(d,-floor-1.18)
        }
        if Scilly.owns(p) {d=min(d,distance(p,SoundWatch.east)-0.87,distance(p,SoundWatch.west)-0.87)}
        let key=Tile(p)
        if let rock=TideFoot.byTile[key] {
            for foot in rock {d=min(d,foot.margin(p)-0.56)}
        }
        if let marks=SeaMark.byTile[key] {
            for m in marks where abs(m.p.x-p.x)<28 && abs(m.p.y-p.y)<28 {
                if m.kind == .coble {
                    let f=dir(m.yaw)
                    d=min(d,distance(p,m.p+f*clamp(dot(p-m.p,f),-1.9,1.9))-1.24)
                } else {d=min(d,distance(p,m.p)-m.radius)}
            }
        }
        for j in landings where abs(j.point.x-p.x)<j.reach+36 && abs(j.point.y-p.y)<j.reach+36 {
            let q=j.local(p)
            let b=simd_max(abs(q-V2(0.12,0))-V2(1.87,6.923),.zero)
            d=min(d,length(b))
            if q.x<=0 && q.x >= -j.reach-3 {d=min(d,abs(q.y)-Jetty.half-0.08)}
        }
        for span in linkspans where abs(span.berth.x-p.x)<205 && abs(span.berth.y-p.y)<205 {
            let q=span.coordinates(p)
            if q.y >= 16.2 {d=min(d,abs(q.x)-4.4)}
            let along = -q.y
            let hull=abs(q.x)-5.69+ease(10,19,along)*3.055
            d=min(d,max(hull,abs(along)-18.51))
        }
        return d
    }
    func hullRoom(_ p:V2,_ f:V2)->Float {
        let middle=seaRoom(p)-1.29
        let fore=seaRoom(p+f*2.19)-1.238
        let aft=seaRoom(p-f*2.2)-1.308
        let prop=seaRoom(p-f*3.25)-0.51
        return min(middle,fore,aft,prop)
    }
}
extension Game {
    var landing:Jetty? {
        guard !state.motoring else {return nil}
        return world.landings.first{state.vesselAt($0.port) && $0.onDeck(state.pos)}
    }
    var mooring:Jetty? {
        guard state.aboard else {return nil}
        return world.landings.first{$0.cable(state.pos)}
    }
    func boardLaunch(_ deck:Jetty) {
        guard !state.motoring,deck.onDeck(state.pos),state.vesselAt(deck.port) else {return}
        guard state.blackbird?.order==nil else {say("Finish or cancel Bev’s order first");return}
        guard state.job==nil || state.job?.id==Sounding.job else {say("Finish the road job first");return}
        guard state.law.level==0 else {say("Lose the patrol first");return}
        guard world.hullRoom(deck.boat,deck.ahead)>0 else {say("The launch is blocked");return}
        transfer=nil;displayed=nil;flightView=false
        state.pos=deck.boat;state.yaw=yawOf(deck.ahead)
        let old=state.goal
        state.helm=Helm(start:deck.port,landGoal:old.flatMap{Fairway.port($0)==nil ? $0:nil})
        state.goal=nil
        state.velocity = .zero;state.lift=0;state.airborne=0
        state.steer=0;state.speed=0;state.slide=0
        if deck.inScilly {state.leftAtTresco=false}
        nav=NavPath();showIntro=0
        sound?(.uncouple);say("Lines clear  /  "+deck.title)
        emit("cast off • "+deck.title);refresh()
    }
    func moor() {
        guard let j=mooring else {say("Come alongside a floating pontoon");return}
        guard abs(dot(j.axis,state.direction))>0.79 else {say("Turn parallel to the deck");return}
        guard length(V2(state.slide,state.speed))<2.12 else {say("Slow to 4 knots");return}
        state.job?.survey?.reading=false
        tieUp(j);sound?(.couple);say("Made fast at "+j.title)
        emit("moored • "+j.title);store(true)
    }
    func tieUp(_ j:Jetty) {
        displayed=nil
        if let h=state.helm {state.goal=h.landGoal}
        state.helm=nil;state.pos=j.step;state.yaw=yawOf(-j.outward)
        if j.inScilly {state.leftAtTresco=j.port == .tresco}
        state.speed=0;state.steer=0;state.slide=0;state.velocity = .zero;state.lift=0;state.airborne=0
        lean=0;pitch=0;brakeLights=false;nav=NavPath();refresh()
    }
    func lifeboat(_ penalty:Bool) {
        if state.job != nil && penalty {fail("Coastguard recovery ends the survey");return}
        let home:Jetty.Port=state.inSound ? .hugh:.penryn
        guard let j=world.jetty(home) else {return}
        let fee=penalty ? min(45,state.cash):0
        tieUp(j);state.cash-=fee;resetScene()
        say("Coastguard tow • "+j.title+(fee>0 ? "  /  −£\(fee)":""))
        emit("coastguard • "+j.title)
    }
    func hitReef(_ speed:Float) {
        guard speed>2.63,damageClock<=0,var h=state.helm else {return}
        let loss=clamp((speed-2.4)*2.73,1,65)
        damageClock=0.49;camShake=sat(loss/30);flash=sat(loss/66)
        state.contacts+=1;h.hull=max(0,h.hull-loss);state.helm=h
        sound?(.crash);emit("waterline contact • \(Int(h.hull))% hull")
        if h.hull<=0 {
            if state.job != nil {fail("The launch lost its hull seal")}
            else {lifeboat(true)}
        } else {say("Hull  /  \(Int(h.hull))%",2.2)}
    }
}

extension Game {
    func pilot(_ dt:Float,_ input:Control) {
        guard var h=state.helm else {return}
        let p=state.pos,old=state.direction
        var v=state.speed
        let room=SailingGround.limit(p)
        let toPort=unit(SailingGround.centre(p)-p)
        let safety=1-ease(34,117,room)
        var wheel=clamp(input.steer,-1,1),gas=clamp(input.gas,-1,1)
        if safety>0 {
            let err=angle(yawOf(toPort)-state.yaw)
            wheel=mix(wheel,clamp(err*2,-1,1),safety)
            gas=mix(gas,0.32,safety)
            if noticeClock<=0 {say("Exposed sea  /  returning inshore")}
        }
        if input.brake {gas=0}
        let rollOff=1-exp(-dt*5.65)
        state.steer=mix(state.steer,wheel,rollOff)
        h.revs=mix(h.revs,abs(gas),1-exp(-dt*(gas==0 ? 3.9:6.8)))
        let moving=abs(v),ratio=sat(moving/22)
        let condition=0.60+0.40*sat(h.hull/45)
        let thrust:Float=gas*v<0 ? 10.8:gas<0 ? 4.2:6.81*condition
        let drag:Float=v<0 ? 0.102:0.01042
        v+=(gas*thrust-v*(0.096+drag*moving))*dt
        if abs(gas)<0.02 {
            v=sign(v)*max(0,abs(v)-dt*(input.brake ? 11.5:0.55))
        }
        let bound=mix(22.12,7.7,safety)
        v=clamp(v,-5.81,bound)
        let grip=(0.39+0.68*ease(0,5,abs(v)))*(1-0.38*ratio)
        let steer=state.steer*grip*(v < -0.45 ? -1:1)
        h.turn=mix(h.turn,steer,1-exp(-dt*4.82))
        var yaw=angle(state.yaw+h.turn*dt)
        var f=dir(yaw)
        // The lower hull bites first. Let the previous momentum keep the
        // stern sliding out momentarily on a hard turn at planing speed.
        let projected=dot(old*v+right(old)*state.slide,right(f))
        var lateral=projected*exp(-dt*(input.brake ? 6.8:mix(4.34,2.82,ratio)))
        var velocity=f*v+right(f)*lateral
        var next=p+velocity*dt,crash:Float=0
        if world.hullRoom(next,f)<0 {
            // Roll back rotation alone if the stern would swing through
            // a pile. Resolve the remaining normal velocity, preserving
            // motion along the fender so a slow parallel approach works.
            if world.hullRoom(p,f)<0 {
                yaw=state.yaw;f=old;h.turn *= 0.11
            }
            let e:Float=0.086
            func slope(_ x:Float,_ z:Float)->Float {world.hullRoom(next+V2(x,z),f)}
            var normal=unit(V2(slope(e,0)-slope(-e,0),slope(0,e)-slope(0,-e)))
            if length_squared(normal)<0.25 {normal = -unit(velocity)}
            crash=max(0,-dot(velocity,normal))
            velocity+=normal*(crash*1.39+0.074)
            velocity*=crash>3 ? 0.61:0.991
            next=p+velocity*dt
            if world.hullRoom(next,f)<0 {next=p;velocity=normal*max(0.31,crash*0.24)}
            v=dot(velocity,f);lateral=dot(velocity,right(f))
        }
        if SailingGround.limit(next)<1 {
            next=p;v=0;lateral=0;yaw=yawOf(toPort);h.turn=0
        }
        let travelled=distance(p,next)
        h.meters+=travelled
        state.seaMiles=(state.seaMiles ?? 0)+Double(travelled)/1852
        state.pos=next;state.yaw=yaw;state.speed=v;state.slide=lateral
        state.helm=h;state.velocity = .zero
        brakeLights=false;pitch=0;lean=h.turn*ratio*0.18
        if crash>0 {hitReef(crash)}
    }
}
