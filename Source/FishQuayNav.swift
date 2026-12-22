import Foundation
import simd

extension FishQuay {
    /// A private navigation strip, not a Network road. It does not spawn
    /// traffic or offer a shortcut to another public street.
    static let routeLine:[RoadSample] = {
        let north=[
            V2(402.9,1000.1),V2(403.75,1006.61),V2(407.9,1012.03),
            V2(416.11,1014.31),V2(447.42,1014.31),V2(461.44,1013.86)
        ]
        let points=[west.mouth.centre]+west.track.map(\.p)+north+east.track.reversed().map(\.p)+[east.mouth.centre]
        var line=[RoadSample](),station:Float=0
        for i in points.indices {
            if i>0 {station+=distance(points[i],points[i-1])}
            let f=unit(points[min(i+1,points.count-1)]-points[max(0,i-1)])
            line.append(RoadSample(p:points[i],f:f,s:station))
        }
        return line
    }()

    struct Station {
        let p:V2
        let s:Float
    }

    static func station(_ p:V2)->Station? {
        guard surface(p) != nil && stairs(p)==nil else {return nil}
        var best:Station?,gap=Float.infinity
        for (a,b) in zip(routeLine,routeLine.dropFirst()) {
            let d=b.p-a.p,t=sat(dot(p-a.p,d)/length_squared(d))
            let at=a.p+d*t
            let length=distance_squared(at,p)
            if length<gap {
                gap=length
                best=Station(p:at,s:mix(a.s,b.s,t))
            }
        }
        return best
    }

    static func routeBetween(_ a:Station,_ b:Station)->[V2] {
        var slice=routeLine.filter{min(a.s,b.s)<$0.s && $0.s<max(a.s,b.s)}.map(\.p)
        if a.s>b.s {slice.reverse()}
        return [a.p]+slice+[b.p]
    }

    static func loadingRoute(_ p:V2)->(Station,[V2])? {
        guard loading.distanceTo(p)<2.0,let anchor=station(east.destination) else {return nil}
        return (anchor,[V2(469.6,1001.75),V2(469.25,p.y),p])
    }
}

extension NavPath {
    mutating func fishQuay(_ world:Network,_ from:V2,_ at:V2,_ name:String)->Bool {
        let start=FishQuay.loadingRoute(from),finishLoading=FishQuay.loadingRoute(at)
        let a=start?.0 ?? FishQuay.station(from)
        let b=finishLoading?.0 ?? FishQuay.station(at)
        guard a != nil || b != nil else {return false}
        let line=FishQuay.routeLine
        let west=FishQuay.Station(p:line.first!.p,s:0)
        let east=FishQuay.Station(p:line.last!.p,s:line.last!.s)
        func roads(_ mouth:V2,_ destination:V2)->NavPath {
            var nav=NavPath()
            nav.update(world,mouth,destination,name,0)
            return nav
        }
        let startPoints=start.map{Array($0.1.reversed())} ?? [from]
        let finish=finishLoading?.1 ?? [at]
        func lengthOf(_ points:[V2])->Float {
            zip(points,points.dropFirst()).reduce(Float(0)){$0+simd_distance($1.0,$1.1)}
        }
        let privateName="FISH QUAY"
        if let a,let b {
            if start != nil && finishLoading != nil {
                points=[from,V2(469.25,from.y),V2(469.25,at.y),at]
            } else {points=startPoints+FishQuay.routeBetween(a,b)+finish}
            distance=lengthOf(points);next=distance
            tip="Destination";code=privateName
        } else if let b {
            let options=[west,east].map { e in (e,roads(from,e.p)) }
            let (entry,road)=options.min{
                $0.1.distance+abs($0.0.s-b.s)<$1.1.distance+abs($1.0.s-b.s)
            }!
            let tail=FishQuay.routeBetween(entry,b)+finish
            points=road.points+(road.distance<10000 ? tail:[])
            distance=road.distance+lengthOf(tail)
            if road.tip=="Destination" || road.distance<35 {
                let previous=road.points.last(where:{distance_squared($0,entry.p)>sq(7)}) ?? from
                let forward=tail.first(where:{distance_squared($0,entry.p)>sq(7)}) ?? b.p
                turn=angle(yawOf(forward-entry.p)-yawOf(entry.p-previous))
                next=max(1,road.distance);tip=turn>0 ? "Turn right":"Turn left";code=privateName
            } else {tip=road.tip;next=road.next;turn=road.turn;code=road.code}
        } else if let a {
            let choices=[west,east].map { e in (e,roads(e.p,at)) }
            let (exit,road)=choices.min{
                $0.1.distance+abs($0.0.s-a.s)<$1.1.distance+abs($1.0.s-a.s)
            }!
            let path=startPoints+FishQuay.routeBetween(a,exit)
            points=path+road.points
            next=lengthOf(path);distance=next+road.distance
            let approach=path.reversed().first(where:{distance_squared($0,exit.p)>sq(7)}) ?? from
            let roadAhead=road.points.first(where:{distance_squared($0,exit.p)>sq(7)}) ?? at
            turn=angle(yawOf(roadAhead-exit.p)-yawOf(exit.p-approach))
            tip=turn>0 ? "Turn right":"Turn left";code="HARBOUR"
        }
        return true
    }
}
