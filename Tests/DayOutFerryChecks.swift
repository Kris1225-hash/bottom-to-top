import Foundation
import simd

/// Test-only walker guidance. Ferries themselves use the real port action,
/// departure, fixed-step passage, boarding history and disembarkation.
enum DayOutFerryChecks {
    private struct Open {
        let index:Int
        let cost:Float
    }
    private struct Heap {
        private var items=[Open]()
        mutating func push(_ item:Open) {
            var i=items.count
            items.append(item)
            while i>0 {
                let parent=(i-1)/2
                if items[parent].cost<=item.cost {break}
                items[i]=items[parent];i=parent
            }
            items[i]=item
        }
        mutating func pop()->Open? {
            guard let first=items.first else {return nil}
            let last=items.removeLast()
            if items.isEmpty {return first}
            var i=0
            while i*2+1<items.count {
                let a=i*2+1,b=a+1
                let child=b<items.count && items[b].cost<items[a].cost ? b:a
                if items[child].cost>=last.cost {break}
                items[i]=items[child];i=child
            }
            items[i]=last
            return first
        }
    }

    private static func walkway(_ g:Game,to goal:V2,within tolerance:Float)->[V2] {
        let from=g.state.pos
        if distance(from,goal)<tolerance {return []}
        let pitch:Float=0.72
        let low=simd_min(from,goal)-30
        let high=simd_max(from,goal)+30
        let cols=1+Int(ceil((high.x-low.x)/pitch)),rows=1+Int(ceil((high.y-low.y)/pitch))
        let count=cols*rows
        let startX=Int(round((from.x-low.x)/pitch)),startZ=Int(round((from.y-low.y)/pitch))
        let initial=startZ*cols+startX
        func p(_ i:Int)->V2 {
            if i==initial {return from}
            return low+V2(Float(i%cols),Float(i/cols))*pitch
        }
        let cars=g.state.parked.filter{car in
            all(car.p .>= low-5) && all(car.p .<= high+5)
        }.map(\.box)
        func clear(_ p:V2)->Bool {
            !g.floorHazard(p) && g.catalog.clearForFoot(p,0.46) &&
            length_squared(g.catalog.countryCollision(p,0.46))<0.0004 &&
            !cars.contains{$0.distanceTo(p)<0.51}
        }
        func segment(_ a:V2,_ b:V2)->Bool {
            var pastY=g.catalog.contactY(a)
            let count=max(1,Int(ceil(distance(a,b)/0.33)))
            for i in 1...count {
                let q=lerp(a,b,Float(i)/Float(count))
                if !clear(q) {return false}
                let y=g.catalog.contactY(q)
                if y-pastY>0.47 {return false}
                pastY=y
            }
            return true
        }
        var cost=[Float](repeating:.infinity,count:count),prev=[Int](repeating:-1,count:count)
        var blocked=[Bool](repeating:false,count:count),closed=[Bool](repeating:false,count:count)
        var open=Heap()
        cost[initial]=0
        open.push(Open(index:initial,cost:distance(from,goal)))
        var reached:Int?
        while let item=open.pop() {
            let i=item.index
            if closed[i] {continue}
            closed[i]=true
            let a=p(i),d=distance(a,goal)
            if d<tolerance {reached=i;break}
            let x=i%cols,z=i/cols
            for dz in -1...1 {for dx in -1...1 {
                if dx==0 && dz==0 {continue}
                let xx=x+dx,zz=z+dz
                if !(0..<cols).contains(xx) || !(0..<rows).contains(zz) {continue}
                let j=zz*cols+xx
                if closed[j] || blocked[j] {continue}
                let q=p(j)
                if !clear(q) {blocked[j]=true;continue}
                let roadway=g.world.edgeDistance(q) < -0.55 ? Float(1.12):1
                let u=cost[i]+distance(a,q)*roadway
                if u<cost[j],segment(a,q) {
                    cost[j]=u;prev[j]=i
                    open.push(Open(index:j,cost:u+distance(q,goal)*1.10))
                }
            }}
        }
        guard var cursor=reached else {return []}
        var reverse=[V2]()
        while cursor != initial {
            reverse.append(p(cursor));cursor=prev[cursor]
        }
        let points=Array(reverse.reversed())
        var route=[V2](),at=from,index=0
        while index<points.count {
            var furthest=index
            let end=min(index+38,points.count-1)
            for i in (index...end).reversed() where distance(at,points[i])<=15 {
                if segment(at,points[i]) {furthest=i;break}
            }
            route.append(points[furthest]);at=points[furthest]
            index=furthest+1
        }
        return route
    }

    private static func walk(_ g:Game,to p:V2,within distanceLimit:Float)->Bool {
        if distance(g.state.pos,p)<distanceLimit {return true}
        let points=walkway(g,to:p,within:distanceLimit*0.72)
        guard !points.isEmpty else {return false}
        let driver=RoadTest(g,part:"intro")
        driver.actions=points.map{.walk($0,0.37)}
        while !driver.finished && driver.issue==nil && driver.frames<6500 {
            let control=driver.tick(g)
            if !driver.finished && driver.issue==nil {g.step(1/60,control)}
        }
        if !driver.finished {
            print("  ferry walk",driver.issue ?? driver.diagnostic,"pos",g.state.pos,"target",p)
        }
        return driver.finished && driver.issue==nil && distance(g.state.pos,p)<distanceLimit
    }

    static func run(_ c:Catalog,_ root:URL,_ check:(Bool,String)->Void)throws {
        for id in [8,9,12] {
            let g=Game(c,SaveBank(root.appendingPathComponent("crossing-\(id)")))
            g.dayOut(id)
            guard let d=c.world.district(g.state.pos) else {check(false,"Day ticket \(id) begins on the local island");continue}
            let local=c.site(d.localPier),main=c.site(d.port)
            let wentToPier=walk(g,to:local.p,within:4.7)
            check(wentToPier,"\(d.localName) day ticket can walk to the mainland ferry")
            if !wentToPier {
                print("  no route",g.state.pos,"to",local.p)
                continue
            }
            g.action()
            let boarded=g.mode == .sailing && g.passage?.returning==true && !g.state.driving
            check(boarded,"\(d.localName) boards the service on foot through the live port action")
            if !boarded {print("  board:",g.closest?.id as Any,g.notice);continue}
            for _ in 0..<2400 where g.mode == .sailing {g.step(1/60,Control())}
            check(g.mode == .street && g.state.ferries==[d.port] && distance(g.state.pos,main.p)<18.5 &&
                  !g.state.motoring && g.state.job==nil,
                  "\(d.localName) passage disembarks in the right mainland harbour")
            let mainland=try g.saves.load(auto:true)
            g.restore(mainland)
            let returnPier=walk(g,to:main.p,within:4.7)
            g.action()
            let returning=returnPier && g.mode == .sailing && g.passage?.returning==false
            if returning {for _ in 0..<2400 where g.mode == .sailing {g.step(1/60,Control())}}
            check(returning && g.mode == .street && g.state.ferries==[d.port,d.localPier] &&
                  c.world.district(g.state.pos)?.id==d.id,
                  "\(d.localName) autosaved mainland state can take the return sailing")
            if !returning {print("  return board:",g.closest?.id as Any,g.notice);continue}
            let contract=contracts[id]
            let office=c.site(contract.start)
            let feet=DayTicket.stop(id)?.feet ?? office.p
            if walk(g,to:feet,within:0.61) {
                g.action();g.action()
                check(g.state.job?.id==id,"\(d.localName) mission is still available after the real round trip")
            } else {
                check(false,"\(d.localName) walks back to the contact after returning")
            }
        }
    }
}
