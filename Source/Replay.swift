import Foundation
import simd

// End-to-end input driver. Never writes position, score, police, mission state or HP.
// The same Game.step and interaction methods are used in the packaged app and tests.
struct Trail {
    var path=[V2]()
    var title:String
    var vmax:Float=35
    var pace=[Float]()
    var passing=[Float]()
    var giveWay:(lane:V2,heading:V2)?
    init(_ name:String,_ cap:Float=35){title=name;vmax=cap}
    mutating func append(_ p:V2,_ fast:Float=0) {
        if let a=path.last {
            let n=Int(ceil(distance(a,p)))
            if n>1 {
                let prev=passing.last ?? 0
                for k in 1..<n {
                    let u=Float(k)/Float(n)
                    path.append(lerp(a,p,u));passing.append(mix(prev,fast,u))
                }
            }
        }
        path.append(p);passing.append(fast)
    }
    mutating func follow(_ w:Network,_ start:Float,_ end:Float){
        route(w,w.main,start,end)
    }
    mutating func roads(_ w:Network,_ names:[String]){
        var way=Route()
        for i in 1..<names.count {
            let a=names[i-1],b=names[i]
            let ref=w.links[a]!.first(where:{w.head($0)==b})!
            way.add(ref,w.roads[ref.id])
        }
        route(w,way,0,way.meters)
    }
    mutating func route(_ w:Network,_ route:Route,_ start:Float,_ end:Float){
        if end<=start {return}
        let n=max(1,Int(ceil(end-start)))
        func wide(_ index:Int)->Bool {
            route.lanes.indices.contains(index) && w.roads[route.lanes[index].id].style.dual
        }
        for i in 0...n {
            let s=mix(start,end,Float(i)/Float(n)),j=route.index(s)
            let r=w.roads[route.lanes[j].id],along=s-route.starts[j]
            var sample=w.sample(route,s)
            var width:Float=0
            if r.style.dual {
                let dist=min(wide(j-1) ? 100:along,wide(j+1) ? 100:r.meters-along)
                sample.p+=right(sample.f)*((1-ease(0,36,dist))*(r.style.lane-2.15))
                width=r.style.width*0.217*ease(14,44,dist)
            }
            append(sample.p,width)
        }
    }
    static func glen(_ w:Network,byLoch:Bool)->Trail {
        var t=Trail(byLoch ? "Loch Road":"A9",27)
        t.follow(w,w.place("dal",-98).s,w.place("dal").s)
        if byLoch {t.roads(w,["dal","water0","water1","water2","water3","newton"])}
        else {t.follow(w,w.place("dal").s,w.place("newton").s)}
        t.follow(w,w.place("newton").s,w.place("newton",95).s)
        t.plan()
        return t
    }
    mutating func plan(){
        guard path.count>10 else {pace=path.map{_ in 5};return}
        // Use equal distances for sight lines and lane changes.
        let original=path,width=passing
        path=[original[0]];passing=[width[0]]
        var carry:Float=0
        for j in 1..<original.count {
            let a=original[j-1],b=original[j],span=distance(a,b)
            var pos=1-carry
            while span>0 && pos<span {
                path.append(lerp(a,b,pos/span))
                passing.append(mix(width[j-1],width[j],pos/span));pos+=1
            }
            carry=clamp(span-(pos-1),0,1)
        }
        path.append(original.last!);passing.append(width.last!)
        let n=path.count
        guard n>10 else {pace=path.map{_ in 5};return}
        for _ in 0..<3 {
            let old=path
            for i in 2..<(n-2) {path[i]=(old[i-2]+old[i-1]+old[i]+old[i+1]+old[i+2])*0.2}
        }
        pace=[Float](repeating:vmax,count:n)
        pace[n-1]=0
        for j in (0..<(n-1)).reversed() {
            let a=path[max(0,j-5)],b=path[j],c=path[min(n-1,j+5)]
            let turn=abs(angle(yawOf(c-b)-yawOf(b-a)))
            let curv=turn/max(1,(distance(a,b)+distance(b,c))*0.5)
            let maxV:Float=min(vmax,max(5.6,sqrt(12.3/max(0.0001,curv))))
            pace[j]=min(maxV,sqrt(sq(pace[j+1])+max(0.1,distance(path[j],path[j+1]))*18))
        }
    }
}
enum DriveAction {
    case walk(V2,Float),car,action,tie(Int),keys([String]),hoist(Bool),drive(Trail),hold(Float),save,load
}
final class RoadTest {
    var actions=[DriveAction]()
    var index=0,point=0,frames=0
    var elapsed:Float=0
    var elapsedAction:Float=0
    var overtake:Float=0
    var passingRight=false
    var passingSingle=false
    var maxDeviation:Float=0
    var stalled:Float=0
    var lastPoint=0
    var progressLog=0
    var issue:String?
    var saveMark:Run?
    var reloaded=false
    var walkVia:V2?
    var printed=""
    var onEvent:((String)->Void)?
    var tick:Int=0
    var finished:Bool {index>=actions.count}
    let world:Network
    var diagnostic:String {
        if finished {return "complete"}
        switch actions[index] {
        case .walk(let p,_):return "walk to \(p)"
        case .drive(let trail):return "\(trail.title) \(point)/\(trail.path.count)"
        case .action:return "interact"
        case .car:return "enter/leave"
        case .save:return "save"
        case .load:return "resume"
        default:return "hold"
        }
    }
    init(_ g:Game,part:String="full"){
        let w=g.world, c=g.catalog
        self.world=w
        func main(_ key:String,_ offset:Float=0)->Float {w.place(key,offset).s}
        func trip(_ trail:Trail){var t=trail;t.plan();actions.append(.drive(t))}
        func walk(_ id:String){actions += [.walk(c.site(id).p,1.58)]}
        func go(_ title:String,_ from:Float,_ to:Float,_ cap:Float=35) {
            var t=Trail(title,cap);t.follow(w,from,to);trip(t)
        }
        func visit(_ id:String,accept:Bool){
            actions += [.car];walk(id);actions += [.action,.hold(0.48)]
            if accept {actions += [.action]}
            else {actions += [.action]}
            actions += [.walk(V2(repeating:.infinity),2.8),.car]
        }
        let truro=main("truron",80),bodmin=main("tamar",38),mk=main("h8n",55)
        let halfway=main("leeds",44), late=main("wick",28)
        if part != "resume" {
            walk("reel")
            actions += [.action,.hold(0.86),.action,.walk(c.vehicles[0].p,2.75),.car,.hold(0.5)]
            var take=Trail("Kynance tape run",22)
            take.follow(w,15,main("green")-3)
            take.roads(w,["green","surf0","surf1"])
            trip(take)
            visit("westTape",accept:false)
            if part=="intro" {return}
            var returning=Trail("Churchtown & Helston",28)
            returning.roads(w,["surf1","surf2","surf3","church"])
            returning.follow(w,main("church"),truro)
            trip(returning)
            visit("toll",accept:true)
            go("Ledger pursuit",truro,bodmin,43)
            visit("safe",accept:false)
            if part=="cornwall" {return}
            go("Over the moor to Milton Keynes",bodmin,mk,35)
            // Progress through each H road and save in the north.
            go("V6 roundabouts to Leeds",mk,halfway,35)
            actions += [.save,.load]
            if part=="save" {return}
        }
        if part=="resume" {actions += [.load]}
        go("Pennines, border, high pass and coast",halfway,late,35)
        visit("broadcast",accept:true)
        let fuse=main("groats",15),dial=main("brough",20)
        go("John o’ Groats",late,fuse,28)
        actions += [.car];walk("fuse");actions += [.action,.walk(V2(repeating:.infinity),2.8),.car]
        go("The last turn",fuse,dial,27)
        actions += [.car];walk("dial");actions += [.action,.walk(V2(repeating:.infinity),2.8),.car]
        go("B855 / Dunnet Head",dial,w.main.meters,26)
        actions += [.car];walk("air");actions += [.action,.hold(0.5),.action]
        walk("end");actions += [.action]
    }
    func advance(_ g:Game){
        index+=1;elapsedAction=0;point=0;stalled=0;lastPoint=0;overtake=0;passingRight=false;passingSingle=false;walkVia=nil
    }
    func note(_ s:String){onEvent?(String(format:"%8.2f  ",elapsed)+s)}
    func stop(_ message:String,_ g:Game){
        issue=message+"   "+diagnostic+"  pos=\(g.state.pos) yaw=\(g.state.yaw) mph=\(g.state.mph) mode=\(g.mode) hp=\(g.state.integrity)"
        note("STOP "+issue!)
        for ai in g.traffic where distance(ai.p,g.state.pos)<38 {
            let r=g.world.roads[ai.ref.id]
            note("  \(r.a) - \(r.b) rev=\(ai.ref.reverse) xz \(ai.p) speed \(ai.speed), wait \(ai.wait), heading \(ai.yaw)")
        }
        for cop in g.state.law.cops {note("  patrol \(cop.p) distance \(distance(cop.p,g.state.pos)) lost \(cop.lost) cold \(g.state.law.cold)")}
    }
    func tick(_ g:Game,_ dt:Float=1/60)->Control {
        var input=Control()
        if finished || issue != nil {return input}
        elapsed+=dt;elapsedAction+=dt;frames+=1
        let p=g.state.pos
        if Int(p.y/1000)>progressLog {
            progressLog=Int(p.y/1000)
            note("northing \(progressLog) km • \(g.world.area(p)) • \(g.state.mph) mph • hp \(Int(g.state.integrity)) • \(g.state.escapes) escapes")
        }
        switch g.mode {
        case .busted,.wrecked,.failed:stop("job or chase failed",g);return input
        default:break
        }
        switch actions[index] {
        case .walk(let dest,let tolerance):
            guard !g.state.driving else {stop("still driving",g);return input}
            let q=dest.x.isFinite ? dest:g.state.parked.first(where:{$0.id==0})!.p
            if distance(p,q)<=tolerance {advance(g);return input}
            if elapsedAction>12 {stop("could not reach on foot",g);return input}
            var f=unit(q-p)
            for car in g.state.parked where distance_squared(car.p,p)<sq(8) && distance(car.p,q)>0.5 {
                let test=p+f*1.1
                if car.box.distanceTo(test)<0.64 {
                    let axis=dir(car.yaw)
                    let along=dot(p-car.p,axis)
                    let side=dot(p-car.p,right(axis))
                    let way=axis*(along>0 ? 1:-1)
                    if abs(side)>car.model.width*0.48 {f=way}
                    else {f=right(axis)*(dot(q-car.p,right(axis))>0 ? 1:-1)}
                }
            }
            input.run=true;input.movement=f
        case .car:
            let drove=g.state.driving
            g.toggleVehicle()
            if g.state.driving==drove {stop("car action unsuccessful: "+g.notice,g)}
            advance(g)
        case .action:
            let mode=g.mode,old=g.state.job?.stage,oldBits=g.state.job?.bits
            g.action()
            if g.mode==mode && g.state.job?.stage==old && g.state.job?.bits==oldBits && g.mode == .street {stop("interaction failed: "+g.notice,g)}
            advance(g)
        case .tie(let count):
            if (g.state.job?.flowers?.straps ?? -1)>=count {advance(g);return input}
            if elapsedAction>4 {stop("could not secure flowers",g);return input}
            if g.securingFlowers && g.state.job?.flowers?.green==true && g.transfer==nil {g.action()}
        case .hoist(let precise):
            if let crane=g.crane {
                if elapsedAction>30 {stop("crane stalled",g);return input}
                let target:YardCrane.Target=crane.carried ? (precise ? .slot:.wide):.chest
                let move=crane.training(target)
                input.gas=move.axis.y;input.steer=move.axis.x
                if move.lift {g.craneInput("space")}
            } else if g.state.job?.id==4 && g.state.job?.stage==1 {advance(g)}
            else {stop("crane action unavailable",g)}
        case .keys(let keys):
            let i=Int(elapsedAction*4)
            if point<keys.count && i>=point {
                switch g.mode {
                case .relay:g.relayInput(keys[point])
                case .field:g.fieldInput(keys[point])
                case .desk:g.deskInput(keys[point])
                default:stop("key outside interactive panel",g);return input
                }
                point+=1
            }
            if point==keys.count {advance(g)}
        case .hold(let seconds):
            if elapsedAction>=seconds {advance(g)}
        case .save:
            g.store();saveMark=g.state;advance(g)
        case .load:
            do {
                let a=try g.saves.load()
                if let saved=saveMark {
                    guard a.run.pos==saved.pos && a.run.cash==saved.cash && a.run.car?.id==saved.car?.id && a.run.done==saved.done && a.run.job?.flowers==saved.job?.flowers else {stop("save mismatch",g);return input}
                }
                g.restore(a);reloaded=true;advance(g)
            } catch {stop("no saved route",g)}
        case .drive(let trail):
            guard g.state.driving else {stop("not in a car",g);return input}
            let path=trail.path,v=g.state.speed
            if point==0 && elapsedAction<dt*1.6 {note("drive • "+trail.title)}
            var least=Float.infinity
            let upper=min(path.count-1,point+14)
            for j in point...upper {
                let d=distance_squared(path[j],p)
                if d<least {least=d;point=j}
            }
            maxDeviation=max(maxDeviation,sqrt(least))
            if point>lastPoint {lastPoint=point;stalled=0} else {stalled+=dt}
            if stalled>27 || least>sq(18) {
                let goal=path[min(path.count-1,point+7)]
                stop("lost line \(sqrt(least)) m, aim \(goal)",g);return input
            }
            let remain=distance(p,path.last!)
            if point+5>=path.count && remain<4.7 && abs(v)<0.75 {
                note("stop • \(trail.title) • offset \(String(format:"%.1f",remain)) m")
                advance(g);return input
            }
            let span=clamp(Int(3.7+max(v,0)*0.425),5,24)
            let i=min(point+span,path.count-1)
            let tangent=unit(path[min(i+2,path.count-1)]-path[max(0,i-2)])
            var speed=trail.pace[point]
            let currentAxis=unit(path[min(path.count-1,point+3)]-path[max(0,point-3)])
            let currentSide=dot(p-path[point],right(currentAxis))
            let width=trail.passing[point]
            let dual=width>2.6,canPass=dual && trail.passing[min(path.count-1,point+103)]>2.65
            let band=dual ? width:(g.state.law.level>0 || passingSingle ? 2.24:3.34)
            let closingLane=dual && trail.passing[min(path.count-1,point+74)]<2.6
            var left=speed,fast=speed,clear=true,merge=true,slower=false,opposing=false
            let lanes=world.nearest(p)
            let nearRoad=lanes.id>=0 ? world.roads[lanes.id]:nil
            let fleeing=g.state.law.level>0
            if fleeing && !dual {input.horn=elapsedAction.truncatingRemainder(dividingBy:3.5)<0.05}
            let approach=max(Float(30),v*2.1)
            var urgent=false,flank=false,crossTraffic=false
            for ai in g.traffic {
                let delta=ai.p-p
                let metres=length_squared(delta)
                if metres>sq(135) || dot(delta,currentAxis) < -28 {continue}
                if metres>sq(approach+8) {
                    if dot(dir(ai.yaw),currentAxis) < -0.25 {opposing=true}
                    continue
                }
                // Follow the road round the corner, even when the
                // neighbouring lane is hidden by a bend in the map.
                let lo=max(0,point-24),hi=min(path.count-1,point+Int(approach)+22)
                var j=lo,best=Float.infinity
                for k in stride(from:lo,through:hi,by:5) {
                    let distance=distance_squared(ai.p,path[k])
                    if distance<best {j=k;best=distance}
                }
                for k in max(lo,j-4)...min(hi,j+4) {
                    let distance=distance_squared(ai.p,path[k])
                    if distance<best {j=k;best=distance}
                }
                let axis=unit(path[min(j+2,path.count-1)]-path[max(0,j-2)])
                let side=dot(right(axis),ai.p-path[j])
                let along=Float(j-point)+dot(axis,ai.p-path[j])
                let heading=dot(dir(ai.yaw),axis)
                if along < -22 || along>approach+3 {continue}
                let half=(ai.model.length+(g.state.car?.model.length ?? 4))*0.5
                // A driver yielding alongside us on the same entrance
                // is waiting for us to clear the circle. Use the car's
                // real heading here, since the spline is already turning.
                let physical=dot(delta,g.state.direction)
                if v<3.7 && physical>0 && physical<9 && ai.speed>1 && !fleeing {
                    let lateral=dot(delta,right(g.state.direction))
                    let across=dot(dir(ai.yaw),right(g.state.direction))*ai.speed
                    if abs(across)>1.9 && lateral*across < 0 && abs(lateral)<abs(across)*1.17+2 {
                        crossTraffic=true
                    }
                }
                if ai.wait>0.45 && physical<0.45 && abs(dot(delta,right(g.state.direction)))>1.62 {continue}
                if heading < -0.35 {
                    if along>0 && side<7 && side>0 {opposing=true}
                    continue
                }
                let lead=ai.speed*max(0,heading)
                let gap=along-half
                let following=max(0,min(sqrt(sq(lead)*0.88+23*max(0,gap-2)),lead+(gap-3.2-max(0,v)*0.46)*0.78))
                let size:Float=heading>0.82 ? 2.22:2.7
                let merging=closingLane || (ai.turn?.yields==true && nearRoad?.style.dual==true)
                if merging && ai.ref.id==lanes.id && along>0 && abs(side)<5.7 && heading>0.73 {
                    left=min(left,following)
                }
                if abs(side)<size {
                    let buffer=dual && !closingLane ? max(7,ai.speed*0.82+max(0,ai.speed-v)*1.1):6
                    if along > -half-buffer && gap<max(12,v*0.61) {merge=false}
                    if abs(along)<half+2.4 {flank=true}
                    if along>0 {
                        left=min(left,following)
                        if lead+1.45<speed && heading>0.55 {slower=true}
                        if heading>0.76 && speed-lead>8 && gap<max(18,(v-lead)*1.8+20) {urgent=true}
                    }
                }
                if abs(side-band)<size {
                    if along > -half-10 && gap<max(15,v*0.75+(v-lead)*1.5) {clear=false}
                    if along>0 {fast=min(fast,following)}
                }
            }
            let corridor=lanes.id>=0 && world.roads[lanes.id].style.width>=9.6 && !world.roads[lanes.id].ring
            let single = !dual && (nearRoad?.ring != true) && ((fleeing && urgent && (corridor || !opposing)) || (stalled>1.7 && !opposing))
            let start=(canPass || single) && clear && (fast>left+1 || (single && urgent)) && slower && (speed>16 || stalled>1.7) && point+55<path.count
            if passingRight {
                if merge && (!slower || (passingSingle && !fleeing) || (!canPass && !passingSingle) || fast<left || (opposing && passingSingle && !corridor)) {passingRight=false}
                if !passingSingle && (!dual || (closingLane && !flank)) {passingRight=false}
            } else if start {passingRight=true;passingSingle=single}
            let pass:Float=passingRight ? (passingSingle ? band:trail.passing[i]):0
            overtake=mix(overtake,pass,min(1,dt*(passingRight ? 3.4:2.65)))
            speed=passingRight ? fast:left
            if closingLane && !flank {speed=min(speed,left)}
            if abs(currentSide)<2.18 && !(single && passingRight && left>max(9,v-8)) {speed=min(speed,left)}
            if abs(currentSide-band)<2.18 {speed=min(speed,fast)}
            // A circulating vehicle has priority even if it currently
            // appears perpendicular to the car's heading.
            if let road=nearRoad,!road.ring {
                let forwards=dot(lanes.f,currentAxis)>0
                let remaining=forwards ? road.meters-lanes.along:lanes.along
                if remaining>5.8 && remaining<max(25,sq(v)/23+12) {
                    let node=forwards ? road.b:road.a
                    if let entry=world.nodes[node],world.links[node]?.contains(where:{world.roads[$0.id].ring})==true {
                        for ai in g.traffic where world.roads[ai.ref.id].ring {
                            let delta=entry-ai.p
                            if ai.speed>0.4 && dot(delta,dir(ai.yaw))>0 && length_squared(delta)<sq(max(10,ai.speed*2.4+3)) {
                                speed=min(speed,max(0,(remaining-8.5)*0.95))
                            }
                        }
                    }
                }
            }
            let target=path[i]+right(tangent)*overtake
            let toward=target-p
            let err=angle(yawOf(toward)-g.state.yaw)
            let rate=Float(1.74)/(1+0.00079*v*v)+0.11
            let desired=clamp(2*sin(err)*max(v,6.8)/max(length(toward),3)/rate,-1,1)
            input.steer=clamp(desired*1.05+(desired-g.state.steer)*1.28,-1,1)
            if abs(err)>0.53 {speed=min(speed,10)}
            if stalled>3.6 && point+10<path.count && merge {speed=max(speed,2.6)}
            if abs(err)>0.64 && stalled>1.7 && stalled.truncatingRemainder(dividingBy:3.4)<2.62 && point+8<path.count {
                input.gas = -1;input.steer = -sign(err)*0.82;return input
            }
            if point+10<path.count && abs(err)>0.9 {speed=max(speed,3.7)}
            if let crossing=g.catalog.zebras[lanes.id],let road=nearRoad {
                let sense:Float=dot(lanes.f,currentAxis)>0 ? 1:-1
                let distance=(crossing.s-lanes.along)*sense
                if distance>2 && distance<max(49,v*v/19+20) && g.claimed(crossing) {
                    // A waiting walker can step out from either footway. Use
                    // the same stop line as civilian drivers, including on bends.
                    let stop=max(0,distance-Zebra.stop-(g.state.car?.model.length ?? 4)*0.5-0.94)
                    speed=min(speed,stop<0.52 ? 0:min(1.45*stop,sqrt(17*stop)))
                    if distance<min(road.meters,48) {stalled=0}
                }
            }
            if let join=trail.giveWay,distance_squared(p,join.lane)<sq(33),
               let road=FirthBank.onDrive(p),road.along<32,dot(currentAxis,road.f)<0 {
                // Look right on the uphill leg. A through car can cover
                // the entire sightline while a lorry is still turning.
                let stop=road.along-7.45-(g.state.car?.model.length ?? 4)*0.5
                let arrival=2.2+max(0,stop)/max(v,7)
                if stop > -1.5 && g.traffic.contains(where:{ vehicle in
                    let d=join.lane-vehicle.p
                    let ahead=dot(d,join.heading)
                    return ahead > -6 && ahead < vehicle.speed*arrival+5 && abs(dot(right(join.heading),d))<4.5 &&
                        dot(dir(vehicle.yaw),join.heading)>0.78 && vehicle.speed>1
                }) {
                    speed=min(speed,stop<0.46 ? 0:min(1.18*stop,sqrt(18*max(0,stop))))
                    stalled=0
                }
            }
            if crossTraffic {speed=0}
            if point+8>=path.count {speed=min(speed,max(0,(remain-1.85)*1.85))}
            if point+4>=path.count && remain<4.6 {speed=0;input.steer=0}
            if v>speed+0.46 {input.gas = -1}
            else if v<speed-0.4 {input.gas=1}
            else {input.gas=speed>1 ? 0.23:0}
            if speed==0 && v<1.3 {input.gas=0;input.brake=true}
        }
        return input
    }
}

extension RoadTest {
    // A dock fixture, followed by ordinary walking, driving, jobs, save/load
    // and passenger interactions. No position writes after the fixture.
    static func fromDock(_ g:Game,_ d:DistrictPlan,_ alt:Bool=false)->RoadTest {
        let c=g.catalog,w=g.world
        let pier=c.site(d.port)
        g.fresh();g.automatic=false;g.showIntro=0
        g.state.pos=pier.p
        let k=g.state.parked.firstIndex{$0.id==0}!
        g.state.parked[k].p=pier.p
        g.state.parked[k].yaw=yawOf(unit(d.mainOut))
        g.refresh()
        let test=RoadTest(g,part:"intro")
        var a:[DriveAction]=[.car]
        if let span=w.linkspans.first(where:{$0.site==d.port}) {
            var path=Trail("Down the boarding lane",11)
            for s in stride(from:span.end,through:Float(21.9),by:-1) {path.append(span.center(s))}
            path.plan()
            a.append(.drive(path))
        }
        a += [.action,.hold(d.duration+Passage.terminal*2+0.4)]
        func drive(_ label:String,_ nodes:[String],_ cap:Float=28,_ end:V2?=nil) {
            var t=Trail(label,cap)
            t.roads(w,nodes.map(d.key))
            if let end {t.append(end)}
            t.plan()
            a.append(.drive(t))
        }
        func contact(_ key:String) {
            a += [.car,.walk(c.site(d.key(key)).p,1.7),.action,.hold(0.51),.action,.walk(V2(repeating:.infinity),2.63),.car]
        }
        if d.id=="antrim" {
            drive("Docks to the press",["quay","bridge","market"],19)
            contact("job")
            a += [.save,.load]
            let inland=["market","north","white","abbey","hill","bypass","moor","field","portRd","green","shops","ferry"]
            let coast=["market","coast","strand","castle","harbour","bally","bend","head","chalk","beach","rail","glen","ferry"]
            drive("Belfast to Larne",alt ? inland:coast,30)
            contact("end")
            var back=Array((alt ? coast:inland).reversed())
            if alt {back.removeLast();back+=["east","quay"]}
            else {back+=["east","quay"]}
            drive("Return across Antrim",back,30)
        } else if d.id=="scilly" {
            drive("The Strand",["quay","strand"],14)
            contact("job")
            let west=["strand","bank","parade","park","porthmellon","cross","vane","toll","mound","telegraph"]
            let east=["strand","bank","parade","park","porthmellon","cross","lodge","lanes","bluestone","mill","trenoweth","hill","orchard","market","pelistry"]
            let high=["telegraph","trenoweth","hill","hens","bend","pelistry"]
            let coast=["pelistry","wall","centre","rock","normandy","cairn","eastern","hollow"]
            let strip=["airroad","windsock","airport"]
            drive(alt ? "Pelistry glasshouse":"Telegraph fields",alt ? east:west,22)
            let garden=c.site(d.key(alt ? "B":"A"))
            a += [.car,.walk(garden.p,1.66),.action,.hold(0.56),.walk(V2(repeating:.infinity),2.63),.car]
            a += [.tie(1),.save,.load,.tie(2),.hold(0.16)]
            let toField=(alt ? coast:high+Array(coast.dropFirst()))+strip
            drive("Flowers to the airfield",toField,21)
            contact("end")
            let getBack=["airport","hangar","loop","apron","fields","eastern","hollow","saddle","old","school","church","parade","bank","strand","quay"]
            drive("Old Town to the ferry",getBack,21)
        } else {
            drive("St Margaret’s Hope",["hope","pier"],16)
            contact("job")
            let south=["pier","village","point","hill","sheep","barrier4","burray"]
            let over=["sand","barrier3","glimps","barrier2","holm","chapel","barrier1","mary","bay"]
            let north=["airport","ridge","kirkwall","cathedral","ferry"]
            let west=["cove","westKirkwall","mill","hatston","ferry"]
            let way=south+(alt ? ["low","beach"]:["factory"])+over+(alt ? west:north)
            drive("Over the Churchill Barriers",way,32)
            a += [.save,.load]
            contact("end")
            let back=["hope","croft","lochan","west","sheep","barrier4","burray"]+(alt ? ["factory"]:["low","beach"])+over+(alt ? north:west)
            drive("South Ronaldsay return",Array(back.reversed()),20)
        }
        a += [.action,.hold(d.duration+Passage.terminal*2+0.35)]
        test.actions=a
        return test
    }
    func crossingPassed(_ g:Game,_ d:DistrictPlan)->Bool {
        finished && issue==nil && g.mode == .street && g.passage==nil &&
        g.state.ferries.contains(d.localPier) && g.state.ferries.contains(d.port) &&
        g.state.done.contains(d.id=="antrim" ? 8:d.id=="orkney" ? 9:FlowerBox.job) && reloaded && g.state.car?.id==0 &&
        distance(g.state.pos,g.catalog.site(d.port).p)<15
    }
}

extension RoadTest {
    // Start at the pub, deliver Dead air on the west branch and pick up
    // the ident outside Tide FM. Two orders, two roads between the towns.
    // No warps or vehicle placements, including after the first take.
    static func fieldSession(_ g:Game,bellsFirst:Bool)->RoadTest {
        let w=g.world,c=g.catalog
        let pilot=RoadTest(g,part:"intro")
        var a=Array(pilot.actions.dropLast(2))
        func resume() {a += [.walk(V2(repeating:.infinity),2.77),.car]}
        let iron=c.walks.first{!$0.close}!,bronze=c.walks.first{$0.close}!
        let studio=c.studios.first{$0.id=="tideStudio"}!
        func mark(_ walk:HeritageWalk)->Float {
            let f=w.nearest(walk.kerb,extended:true)
            return w.place(w.roads[f.id].a,f.along).s
        }
        let tin=mark(iron),bell=mark(bronze)
        func drive(_ t:Trail){var trail=t;trail.plan();a.append(.drive(trail))}
        func record(_ walk:HeritageWalk,_ first:Bool) {
            let along=walk.towardsRoad
            let from=walk.record+along*walk.fromRoad*0.54
            let horizontal=Array(repeating:walk.close ? "right":"left",count:walk.close ? 12:10)
            let vertical=Array(repeating:walk.close ? "down":"up",count:2)
            a += [.car,.walk(walk.kerb,0.65),.walk(from,0.61),.walk(walk.record,0.50),.action,
                  .keys(horizontal+vertical+["return"]),.hold(3.38)]
            if first {a += [.save,.load]}
            a += [.walk(from,0.6),.walk(walk.kerb,0.53)]
            resume()
        }
        a += [.walk(c.site("fieldwork").interaction,0.56),.action,.action]
        resume()
        var up=Trail("Kynance to Churchtown",27)
        up.roads(w,["surf1","surf2","surf3","church"])
        up.follow(w,w.place("church").s,tin+3.1)
        if !bellsFirst {drive(up);record(iron,true);up=Trail("A394 to Penryn",27)}
        if bellsFirst {
            up.follow(w,tin+3.1,w.place("helstons").s)
            up.roads(w,["helstons","helstonw","wendron","croft0","croft1","croft2","croft3","trurow","truron"])
        } else {up.follow(w,tin,w.place("truron").s)}
        up.follow(w,w.place("truron").s,bell+3)
        drive(up)
        record(bronze,bellsFirst)

        var back=Trail("Truro return",22)
        let turn=w.sample(w.main,bell+13,lane:false)
        let f=turn.f,r=right(f)
        back.follow(w,bell,bell+4)
        for i in 0...18 {
            let alpha=pi*Float(i)/18
            back.append(turn.p+f*(4.1*sin(alpha))-r*(4.1*cos(alpha)))
        }
        let ref=w.nearest(bronze.kerb,extended:true)
        let road=w.roads[ref.id]
        for k in stride(from:ref.along+5,to:0,by:-1) {back.append(road.sample(k,offset:road.style.lane).p)}
        if bellsFirst {
            back.roads(w,["truron","truroe","truros","penryn","helstonn","helstone","helstons"])
        } else {
            back.roads(w,["truron","truroe","truros","trurow","croft3","croft2","croft1","croft0","wendron","helstonw","helstonn","helstone","helstons"])
        }
        let downs=w.nearest(iron.kerb,extended:true)
        let south=w.roads[downs.id]
        for k in stride(from:south.meters,through:downs.along-3,by:-1) {back.append(south.sample(k,offset:south.style.lane).p)}
        if bellsFirst {drive(back);record(iron,false);back=Trail("Home to the studio",23)}
        for k in stride(from:downs.along,to:0,by:-1) {back.append(south.sample(k,offset:south.style.lane).p)}
        back.roads(w,["downs","church","surf3","surf2","surf1"])
        drive(back)
        a += [.car,.walk(studio.outside,0.28),.walk(studio.point(-6.18,-1.06),0.24),
              .walk(studio.point(-1.3,-1.06),0.23),.action,.keys(["down","right","space","return"]),.hold(0.5)]
        pilot.actions=a
        return pilot
    }
}

extension RoadTest {
    // Fixture sets up a car stopped on V6. All timed movement goes through
    // the normal driving inputs, including the lights and finish beam.
    static func gridLap(_ g:Game,_ east:Bool,_ vehicle:Vehicle = .hatch,_ cap:Float=42)->RoadTest {
        g.fresh();g.automatic=false;g.state.hours=15
        let course=g.catalog.course(east),line=course.start
        g.state.parked.removeAll{$0.id==0}
        g.enter(Parked(id:0,p:line.p,yaw:line.yaw,model:vehicle,color:vehicle.paint))
        g.refresh()
        g.action()
        g.startEast=east
        g.action()
        return gridPilot(g,east,cap)
    }
    static func gridPilot(_ g:Game,_ east:Bool,_ cap:Float)->RoadTest {
        let course=g.catalog.course(east)
        var path=Trail(course.title,cap)
        path.route(g.world,course.route,GridCourse.startAt,GridCourse.startAt+course.length+25)
        path.plan()
        let test=RoadTest(g,part:"intro")
        test.actions=[.drive(path)]
        return test
    }
}

extension YardCrane {
    // Drive the trolley with the same analogue axes as a player. Alignment
    // occurs on the live swing, with no changes to the simulated cable.
    func training(_ target:Target)->(axis:V2,lift:Bool) {
        if phase != .travel {return (.zero,false)}
        let offset=Self.position(target)-trolley
        let travel=length(offset)
        let aim=unit(offset)*min(1,max(0,(travel-0.04)*0.79))
        return (travel>0.11 ? aim:.zero,ready && nearest==target && travel<0.24)
    }
}
extension RoadTest {
    static func kelhamRun(_ g:Game,_ precise:Bool,_ west:Bool)->[DriveAction] {
        let w=g.world,c=g.catalog
        func main(_ key:String,_ offset:Float=0)->Float {w.place(key,offset).s}
        var t=Trail("River Street",19)
        t.follow(w,main("sheffieldn",66),main("don"))
        t.roads(w,["don","work0"])
        // Pull off River Street. Leaving the Midge in the westbound lane
        // creates a queue between the yard and the short way up West St.
        t.append(V2(4693,13541));t.append(V2(4689,13547));t.append(V2(4689,13555));t.plan()
        var steps:[DriveAction]=[.drive(t),.car,.walk(MeltShop.door,1.24),.walk(MeltShop.operate,0.62),.action,.hoist(precise),
                                  .save,.load,.walk(MeltShop.door,1.26),.walk(c.vehicles[c.theftID].p,2.7),.car]
        t=Trail(west ? "West Street / A629":"A61 / M1",49)
        t.append(c.vehicles[c.theftID].p)
        if west {
            t.append(V2(4728,13548));t.append(V2(4734,13546));t.append(V2(4735,13541))
            t.append(V2(4730,13537))
            let ridge=w.branches.first{$0.first=="mill3" && $0.last=="barnsley"}!
            t.roads(w,["work0","mill2"]+ridge)
            t.follow(w,main("barnsley"),main("leeds",81))
        } else {
            t.append(V2(4745,13538));t.append(V2(4840,13531))
            t.follow(w,main("don"),main("leeds",81))
        }
        t.append(c.site("buyer").p);t.plan()
        if west {
            // A629 narrows to a winding two-lane road past the mills.
            // Keep under 56 mph until we rejoin the main road at Barnsley.
            for k in t.pace.indices where t.path[k].x<4970 && t.path[k].y>13710 && t.path[k].y<14418 {
                t.pace[k]=min(t.pace[k],25)
            }
        }
        steps += [.drive(t),.action]
        return steps
    }
}

extension RoadTest {
    // Start 100 m short of the bridge. Drive to the quay in the left
    // lane, walk to the inn, save and reload, turn at the net loft and
    // come back up the same road to rejoin the A9 towards the Black Isle.
    static func northKessock(_ g:Game,_ car:Vehicle,_ delay:Float=0)->RoadTest {
        typealias B=FirthBank
        let w=g.world
        let start=w.place("inverness",38).s,join=w.progress(B.mouth)
        let lane=w.sample(w.main,start)
        g.state.parked.removeAll{$0.id==0 || distance_squared($0.p,lane.p)<25}
        g.enter(Parked(id:0,p:lane.p,yaw:yawOf(lane.f),model:car,color:car.paint))
        g.refresh()
        var trip=Trail("Kessock Bridge and Ferry Road",20)
        trip.follow(w,start,join-6)
        let stop=B.lengthOfDrive-40
        for p in B.lane(6,stop) {trip.append(p)}
        trip.plan()
        var back=Trail("Net loft turn and the A9",16)
        for p in B.lane(stop-2,B.lengthOfDrive-15) {back.append(p)}
        back.append(B.point(-71,-4.65))
        for k in 0...24 {
            let phi=Float(k)*pi/24
            back.append(B.point(-79-5.85*sin(phi),-5.85*cos(phi)))
        }
        back.append(B.point(-71,4.65))
        for p in B.lane(B.lengthOfDrive-15,6) {back.append(p)}
        back.follow(w,join+6,join+165)
        let entry=w.sample(w.main,join)
        back.giveWay=(entry.p,entry.f)
        back.plan()
        for j in back.path.indices {
            let q=B.local(back.path[j])
            if q.x < -60 {back.pace[j]=min(back.pace[j],4.9+max(0,q.x+71)*0.65)}
        }
        let route=RoadTest(g,part:"intro")
        route.actions=[.drive(trip),.hold(0.6),.car,.walk(B.point(-36,4.6),0.66),
                       .walk(B.point(0,5.48),0.84),.hold(0.76),.save,.hold(0.55),.load,
                       .walk(B.point(-35,4.79),0.74),.walk(V2(repeating:.infinity),2.52),.car,
                       .hold(0.6+delay),.drive(back)]
        return route
    }
}
