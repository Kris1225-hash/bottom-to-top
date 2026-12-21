import Foundation
import simd

// The chart marks the centre of the navigable fairway. It never steers
// the boat. The ends are a berth, a listening position clear of a buoy
// or open water on the other side of the Lizard arch.
enum Fairway {
    static let archID="water/arch"
    static func pier(_ port:Jetty.Port)->String {"jetty/"+port.rawValue}
    static func port(_ id:String)->Jetty.Port? {
        guard id.hasPrefix("jetty/") else {return nil}
        return Jetty.Port(rawValue:String(id.dropFirst(6)))
    }
    static var window:Site? {
        guard let a=SeaRock.all.first(where:{$0.kind == .seaarch}) else {return nil}
        return Site(id:archID,type:.board,title:"The Lizard arch",p:a.centre+dir(a.bearing)*18,yaw:a.bearing,story:-1)
    }
    static func cornwall(_ jetty:Jetty)->[V2] {
        guard let end=window else {return []}
        let a=end.p-dir(end.yaw)*49
        return [jetty.boat,jetty.boat+jetty.ahead*38,V2(562,865),V2(574,803),V2(627,722),V2(681,619),
                V2(698,492),V2(639,255),V2(427,36),V2(207,-114),V2(28,-157),a,end.p]
    }
    static func sound(_ home:Jetty,_ north:Jetty,west:Bool)->([V2],[V2]) {
        let o=Scilly.centre
        var out=[home.boat,o+V2(25,221)]
        let across:[V2]
        if west {
            let listen=SoundWatch.west+V2(10,-9)
            out += [o+V2(-46,276),o+V2(-244,259),o+V2(-459,328),o+V2(-527,511),listen]
            across=[listen,o+V2(-514,845),o+V2(-452,1057),north.boat-V2(45,0),north.boat]
        } else {
            let listen=SoundWatch.east+V2(-10,-9)
            out += [o+V2(67,366),o+V2(82,484),listen]
            across=[listen,o+V2(109,787),o+V2(39,994),o+V2(-96,1117),north.boat+V2(47,0),north.boat]
        }
        return (out,across)
    }
    static func passage(_ w:Network,_ s:Run,_ id:String)->[V2] {
        guard let start=s.helm?.start else {return []}
        if !s.inSound,let j=w.jetty(.penryn) {
            let line=cornwall(j)
            return id==archID ? line:Array(line.reversed())
        }
        guard let h=w.jetty(.hugh),let t=w.jetty(.tresco) else {return []}
        let logging=id==Sounding.westID || id==Sounding.eastID
        let west=logOuter(s,id)
        let (first,last)=sound(h,t,west:west)
        if logging {return start == .tresco ? Array(last.reversed()):first}
        let both=first+last.dropFirst()
        return id==pier(.hugh) ? Array(both.reversed()):both
    }
    static func logOuter(_ s:Run,_ id:String)->Bool {
        if id==Sounding.westID {return true}
        if id==Sounding.eastID {return false}
        if s.job?.stage==1 {return s.sounds?.west==true}
        // The inner channel is the short cut home unless the player
        // has rounded the western side of the island already.
        let p=s.pos-Scilly.centre
        return p.x < -347 && p.y>286
    }
}

extension NavPath {
    mutating func sail(_ w:Network,_ s:Run,_ m:Site) {
        let key=m.id+(Fairway.logOuter(s,m.id) ? "/w":"/e")
        if choice != key {
            self=NavPath()
            choice=key;target=m.p
            water=Fairway.passage(w,s,m.id)
        }
        guard water.count>1 else {return}
        var best=Float.infinity,nearest=s.pos,start=1
        for i in 1..<water.count {
            let a=water[i-1],b=water[i],u=b-a
            let q=a+u*sat(dot(s.pos-a,u)/max(0.01,length_squared(u)))
            let cost=distance_squared(s.pos,q)
            if cost<=best {nearest=q;best=cost;start=i}
        }
        // A track drawn from an arbitrary position across an island
        // looks like a real shortcut. Only draw the surveyed channel.
        points=[nearest]+water[start...]
        distance=sqrt(best)
        for i in 1..<points.count {distance+=simd_distance(points[i-1],points[i])}
        let away=best>sq(28)
        if !away && start<water.count-1 && distance_squared(s.pos,water[start])<sq(11) {start+=1}
        let aim=away ? nearest:water[start]
        turn=angle(yawOf(aim-s.pos)-s.yaw)
        next=simd_distance(s.pos,aim)
        tip=away ? "Rejoin channel":start==water.count-1 ? "Approach":"Channel"
    }
}

extension Game {
    var berthSites:[Site] {
        world.landings.compactMap { j in
            if j.inScilly != state.inSound || (!state.aboard && !state.vesselAt(j.port)) {return nil}
            return launchGoal(j.port)
        }
    }
    var chartSites:[Site] {
        if let j=state.job,state.sounds != nil {
            if j.stage==0 {
                if let r=state.sounds,r.samples>0 {return [objective(r.west ? Sounding.westID:Sounding.eastID)]}
                return j.goals.map{objective($0)}
            }
            return seaGoal().map{[$0]} ?? []
        }
        if !state.inSound,let window=Fairway.window {return [window]+berthSites}
        let lead:Jetty.Port=state.helm?.start == .hugh ? .tresco:.hugh
        let key=Fairway.pier(lead)
        return berthSites.sorted{ $0.id==key && $1.id != key }
    }
    func chooseChart(_ id:String?) {
        guard state.aboard else {return}
        if state.sounds != nil {
            if state.job?.stage==0 {pickChannel(id)}
            else if let site=seaGoal() {say("Follow the channel  /  "+site.title)}
            return
        }
        let entries=chartSites
        let chosen:Site?
        if let id {chosen=entries.first{$0.id==id}}
        else {
            let i=(entries.firstIndex{$0.id==state.goal} ?? -1)+1
            chosen=entries.indices.contains(i) ? entries[i]:nil
        }
        state.goal=chosen?.id
        refresh()
        say(chosen.map{"Chart  /  "+$0.title} ?? "Free sailing")
        sound?(.beep)
    }
}
