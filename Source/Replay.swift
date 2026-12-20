import Foundation
import simd

// End-to-end input driver. Never writes position, score, police, mission state or HP.
// The same Game.step and interaction methods are used in the packaged app and tests.
struct Trail {
    var path=[V2]()
    var title:String
    var vmax:Float=35
    var pace=[Float]()
    init(_ name:String,_ cap:Float=35){title=name;vmax=cap}
    mutating func append(_ p:V2) {
        if let a=path.last {
            let n=Int(ceil(distance(a,p)/1.0))
            if n>1 {for k in 1..<n {path.append(lerp(a,p,Float(k)/Float(n)))}}
        }
        path.append(p)
    }
    mutating func follow(_ w:Network,_ start:Float,_ end:Float){
        if end<=start {return}
        let n=max(1,Int(ceil(end-start)))
        for i in 0...n {
            let f=Float(i)/Float(n),s=mix(start,end,f)
            let r=w.roads[w.main.lanes[w.main.index(s)].id]
            var location=w.sample(w.main,s)
            if r.style.dual {location.p+=right(location.f)*r.style.width*0.205}
            append(location.p)
        }
    }
    mutating func roads(_ w:Network,_ names:[String]){
        for i in 1..<names.count {
            let a=names[i-1],b=names[i]
            let ref=w.links[a]!.first(where:{w.head($0)==b})!
            let r=w.roads[ref.id],n=max(1,Int(ceil(r.meters)))
            for j in 0...n {
                let s=r.meters*Float(j)/Float(n)
                // Match follow() on dual carriageways so passing left never targets a pavement.
                let lane=r.style.dual ? r.style.width*0.139:r.style.lane
                let offset=lane*mix(0.21,1,ease(1,21,min(s,r.meters-s)))
                append(r.sample(s,reverse:ref.reverse,offset:-offset).p)
            }
        }
    }
    mutating func plan(){
        guard path.count>10 else {pace=path.map{_ in 5};return}
        let n=path.count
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
    case walk(V2,Float),car,action,keys([String]),drive(Trail),hold(Float),save,load
}
final class RoadTest {
    var actions=[DriveAction]()
    var index=0,point=0,frames=0
    var elapsed:Float=0
    var elapsedAction:Float=0
    var overtake:Float=0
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
        index+=1;elapsedAction=0;point=0;stalled=0;lastPoint=0;overtake=0;walkVia=nil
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
        case .keys(let keys):
            let i=Int(elapsedAction*4)
            if point<keys.count && i>=point {g.relayInput(keys[point]);point+=1}
            if point==keys.count {advance(g)}
        case .hold(let seconds):
            if elapsedAction>=seconds {advance(g)}
        case .save:
            g.store();saveMark=g.state;advance(g)
        case .load:
            do {
                let a=try g.saves.load()
                if let saved=saveMark {
                    guard a.run.pos==saved.pos && a.run.cash==saved.cash && a.run.car?.id==saved.car?.id && a.run.done==saved.done else {stop("save mismatch",g);return input}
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
            let f=g.state.direction
            var pass:Float=0
            let chasing=g.state.law.level>0
            let road=g.world.nearest(p)
            let dual=road.id>=0 && g.world.roads[road.id].style.dual
            var oncoming=false
            for ai in g.traffic {
                let rel=ai.p-p
                let ahead=dot(rel,f)
                if ahead > -5 && ahead<115 && dot(dir(ai.yaw),f)<(-0.26) && abs(dot(right(f),rel))<16 {oncoming=true}
            }
            for ai in g.traffic {
                let delta=ai.p-p,along=dot(delta,f)
                if along < -6 || along>max(32,v*1.95) {continue}
                let idx=min(path.count-1,point+max(0,Int(along)))
                let fv=unit(path[min(idx+3,path.count-1)]-path[max(0,idx-3)])
                let lateral=dot(right(fv),ai.p-path[idx])
                let heading=dot(dir(ai.yaw),fv)
                if heading < -0.36 {continue}
                if abs(lateral)<2.23 && heading>0.38 {
                    if (dual || chasing) && !oncoming && speed>19 && point+56<path.count && lateral > -1.8 {
                        pass=dual ? -3.55:3.3
                    } else if along>0 {
                        speed=min(speed,max(0,ai.speed+(along-10)*0.72))
                    }
                } else if along>0 && heading<0.38 && abs(lateral)<6 && along<15 {
                    speed=min(speed,max(1,(along-6)*0.85))
                }
            }
            overtake=mix(overtake,pass,min(1,dt*(pass != 0 ? 3.7:2.65)))
            let target=path[i]+right(tangent)*overtake
            let toward=target-p
            let err=angle(yawOf(toward)-g.state.yaw)
            let rate=Float(1.74)/(1+0.00079*v*v)+0.11
            let desired=clamp(2*sin(err)*max(v,6.8)/max(length(toward),3)/rate,-1,1)
            input.steer=clamp(desired*1.05+(desired-g.state.steer)*1.28,-1,1)
            if abs(err)>0.53 {speed=min(speed,10)}
            if stalled>0.9 && point+10<path.count {speed=max(speed,3.6)}
            if abs(err)>0.64 && stalled>1.7 && stalled.truncatingRemainder(dividingBy:3.4)<2.62 && point+8<path.count {
                input.gas = -1;input.steer = -sign(err)*0.82;return input
            }
            if point+10<path.count && abs(err)>0.9 {speed=max(speed,3.7)}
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
        g.state.done.contains(d.id=="antrim" ? 8:9) && reloaded && g.state.car?.id==0 &&
        distance(g.state.pos,g.catalog.site(d.port).p)<15
    }
}
