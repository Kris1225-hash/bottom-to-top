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
    var forecourtCrossing=[(reverse:Bool,stations:ClosedRange<Float>,points:ClosedRange<Int>)]()
    var stand:BusStand?
    var approaches=[JunctionTurn]()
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

    mutating func planForecourtCrossing(_ world:Network,through end:Float) {
        // The recorded drive begins in the Midge. Reserve the parts of
        // each through lane crossed by its nose, sides and rear wheels.
        let model=Vehicle.hatch
        for reverse in [true,false] {
            var first:Int?,last=0,low=Float.infinity,high = -Float.infinity
            for j in path.indices.prefix(50) {
                let hit=world.nearest(path[j],extended:true,onlyMain:true)
                guard let routeStart=world.mainStarts[hit.id] else {break}
                let s=routeStart+hit.along
                if s>end {break}
                let axis=unit(path[min(j+2,path.count-1)]-path[max(j-2,0)])
                let across=right(hit.f)
                let reach=(abs(dot(axis,across))*model.length+abs(dot(right(axis),across))*model.width)*0.5
                let lane=world.roads[hit.id].style.lane*(reverse ? 1:-1)
                if abs(hit.side-lane)>reach+1.65 {continue}
                if first==nil {first=j}
                last=j;low=min(low,s);high=max(high,s)
            }
            if let first {forecourtCrossing.append((reverse,(low-3)...(high+3),first...last))}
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
    case walk(V2,Float),car,action,pips(Bool),lift(Int,Bool),signal,tie(Int),keys([String]),hoist(Bool),drive(Trail),hold(Float),save,load,waitForGuard,inspect,releaseCable,waitForYard,waitForLaw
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
    var saves=0,resumes=0
    func keepersArrived(_ g:Game)->Bool {
        finished && issue==nil && saves==2 && resumes==2 && reloaded && g.state.contacts==0 &&
        g.state.lifts?.home==[0,1,2,3,4] && g.state.lifts?.credits==5 && g.state.ride==nil &&
        g.state.escapes==0 && g.state.reached && g.mode == .arrived && g.atBookOnFoot && g.littleLight==nil
    }
    var footTrack=[V2]()
    var footMark:V2?
    var footTimer:Float=0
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
        case .signal:return "two pips by the lamp"
        case .pips(let home):return home ? "Maz gets out":"Maz gets in"
        case .lift(let i,let home):return Lift.line[i].name+(home ? " gets out":" gets in")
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
        func visit(_ id:String,accept:Bool,via approach:V2?=nil){
            actions += [.car]
            if let approach {actions += [.walk(approach,0.86)]}
            walk(id);actions += [.action,.hold(0.48)]
            if id=="broadcast" && part=="live" {actions += [.keys(["up"])]}
            if accept {actions += [.action]}
            else {actions += [.action]}
            actions += [.walk(V2(repeating:.infinity),2.8),.car]
        }
        let truro=main("truron",80),bodmin=main("tamar",38),mk=main("h8n",55)
        let halfway=main("leeds",44), late=main("wick",28)
        if part=="lift" || part=="keepers" {
            // Roll in from the left lane, pulling onto the existing apron
            // over the last 17 metres. No on-foot, car or passenger staging.
            func apron(_ name:String,_ id:String,_ from:Float,_ to:Float) {
                var t=Trail(name,27)
                t.follow(w,from,to-17)
                let gate=c.site(id).p,f=w.sample(w.main,to).f
                t.append(gate-f*4);t.append(gate+f*2.4)
                trip(t)
            }
            let pickup=main("downs",60),breakAt=main("tamar",90),drop=main("exetern",151)
            actions += [.walk(c.vehicles[0].p,2.75),.car,.hold(0.5)]
            apron("Town to Tin Can","shop0",15,pickup)
            actions += [.pips(false)]
            var tripOut=Trail("Through Truro with Maz",27)
            let gate=c.site("shop0").p,f=w.sample(w.main,pickup).f
            tripOut.append(gate-f*2.3);tripOut.append(gate+f*4)
            tripOut.follow(w,pickup+19,breakAt)
            trip(tripOut)
            actions += [.save,.load]
            apron("Red Soil   /   Exeter","shop1",breakAt,drop)
            actions += [.pips(true),.hold(1.8)]
            if part=="keepers" {
                let route=[("downs",60),("exetern",151),("bicester",-67),("h5n",71),
                           ("sherwood",-152),("wetherby",32),("penrithn",92),("glasgow",103),
                           ("perthn",114),("aviemore",43)]
                func forecourt(_ k:Int)->(V2,V2,Float) {
                    let along=main(route[k].0,Float(route[k].1))
                    return (c.site("shop"+String(k)).p,w.sample(w.main,along).f,along)
                }
                // Sight lines from each apron to the first usable gap in the
                // hedge. Leave room to straighten the car before the footway.
                let exit:[Float] = [22,19,22,14,18,17,18,16,17]
                let approach:[Float] = [31,22,22,14,15,18,15,18,0]
                let outSpeed:[Float] = [40,6.4,6.4,10,11,8.5,40,40,40]
                let inSpeed:[Float] = [6.4,6.4,40,10,11,40,40,40,5.7]
                for k in 2...10 {
                    let (p,f,d)=forecourt(k-1)
                    let end=k==10
                    let name=end ? "The last traveller":Lift.line[k/2].name
                    var leg=Trail(name,33)
                    // Give the passenger room to clear the apron at Penrith.
                    if k==7 {actions.append(.hold(1.8))}
                    leg.append(p-f*2.4)
                    if k==2 {
                        // Pass on the workshop side of the Red Soil paper box.
                        leg.append(p+f*4-right(f)*3.6)
                    } else {
                        leg.append(p+f*(k==3 ? 0.2:4))
                    }
                    let leave=exit[k-2]
                    let target=end ? w.main.meters:forecourt(k).2
                    let reach=approach[k-2]
                    leg.follow(w,d+leave,target-(end ? 13.5:reach))
                    if end {
                        // Pull clear of the turning circle, into the west row.
                        leg.append(c.keeper.point(-1.14,-14.8))
                        leg.append(c.keeper.point(-3.45,-11.48))
                        leg.append(c.keeper.point(-10.96,-10.4))
                    } else {
                        let (q,n,_)=forecourt(k)
                        leg.append(q-n*4);leg.append(q+n*2.4)
                    }
                    leg.plan()
                    for j in leg.pace.indices.prefix(50) {leg.pace[j]=min(leg.pace[j],outSpeed[k-2])}
                    for j in leg.pace.indices.suffix(49) {leg.pace[j]=min(leg.pace[j],inSpeed[k-2])}
                    leg.planForecourtCrossing(w,through:d+leave+4)
                    // Crawl where the workshop apron crosses a footway.
                    // Brake on the carriageway, before reaching the verge.
                    for j in leg.pace.indices.prefix(50) where w.edgeDistance(leg.path[j]) > -1.7 {
                        leg.pace[j]=min(leg.pace[j],6.4)
                    }
                    if !end {
                        for j in leg.pace.indices.dropLast().suffix(100).reversed() {
                            if w.edgeDistance(leg.path[j]) > -1.7 {leg.pace[j]=min(leg.pace[j],6.4)}
                            leg.pace[j]=min(leg.pace[j],sqrt(sq(leg.pace[j+1])+14))
                        }
                    }
                    actions.append(.drive(leg))
                    if end {
                        actions += [.hold(1.4),.signal,.hold(1.1),.car,.hold(0.95),
                                    .walk(c.keeper.point(-5.94,-4.13),1.18)]
                        walk("end");actions += [.hold(1.12),.action]
                    } else {
                        actions += [.lift(k/2,k%2==1),.hold(1.9)]
                        if k==5 {actions += [.save,.load]}
                    }
                }
            }
            return
        }
        if part=="live" {
            walk("call/lizard")
            actions += [.action,.hold(0.6),.action,.hold(0.4)]
        }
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
            // Pull toward the left kerb before stopping for the ledger door.
            let line=returning.path
            let kerbStart=max(1,line.count-32)
            for i in kerbStart..<line.count {
                let f=unit(line[min(line.count-1,i+1)]-line[i-1])
                returning.path[i]-=right(f)*(1.5*ease(0,30,Float(i-kerbStart)))
            }
            trip(returning)
            // Walk up the verge to the door, clear of the driving lane.
            let ledger=c.site("toll")
            visit("toll",accept:true,via:ledger.p-dir(ledger.yaw)*4)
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
        index+=1;elapsedAction=0;point=0;stalled=0;lastPoint=0;overtake=0;passingRight=false;passingSingle=false;footTrack=[];footMark=nil;footTimer=0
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
            // Stopped road users are solid. Walk around a queue instead
            // of pressing straight into the leading car until timeout.
            if let previous=footMark,distance_squared(previous,p)<sq(0.22) {
                footTimer+=dt
            } else {footMark=p;footTimer=0}
            if footTimer>0.23 {
                footTimer=0
                footTrack=footDetour(g,from:p,to:q,within:tolerance)
            }
            while let hop=footTrack.last,distance_squared(p,hop)<sq(0.24) {footTrack.removeLast()}
            if let hop=footTrack.last {
                f=unit(hop-p)
                input.run=distance(p,hop)>1.67
            } else {input.run=true}
            input.movement=f
        case .car:
            let drove=g.state.driving
            g.toggleVehicle()
            if g.state.driving==drove {stop("car action unsuccessful: "+g.notice,g)}
            advance(g)
        case .action:
            let mode=g.mode,previous=g.state.tow?.step,old=g.state.job?.stage,oldBits=g.state.job?.bits,shift=g.state.shift
            g.action()
            if g.mode==mode && g.state.tow?.step==previous && g.state.job?.stage==old && g.state.job?.bits==oldBits && shift==g.state.shift && g.mode == .street {stop("interaction failed: "+g.notice,g)}
            advance(g)
        case .inspect:
            guard let t=g.state.tow,t.step == .choose else {stop("not beside the lorry",g);return input}
            if t.inspected {advance(g)}
            else if elapsedAction>25 {stop("stuck at the carbon copy",g)}
            else if elapsedAction>=Float((t.page ?? -1)+1)*2.9 {g.action()}
        case .releaseCable:
            guard let t=g.state.tow else {stop("no cable",g);return input}
            if t.step == .collect {advance(g)}
            else if t.step == .lower,t.latched,t.inBand {g.action()}
            else if elapsedAction>14 || t.step != .lower {stop("winch stuck",g)}
        case .waitForYard:
            input.brake=true
            if g.state.tow?.step == .choose {advance(g)}
            else if elapsedAction>16 {stop("transporter never stopped",g)}
        case .waitForLaw:
            input.brake=true
            if g.state.law.level==0 {advance(g)}
            else if elapsedAction>15 {stop("still wanted at drop",g)}
        case .pips(let home):
            input.brake=true
            if elapsedAction>15 {stop("passenger did not finish • "+g.notice,g);return input}
            if elapsedAction>0.45 && point==0 {point=1;input.horn=true}
            else if elapsedAction>1.28 && point==1 {point=2;input.horn=true}
            else if point==2 {
                if (home && g.state.lifts?.home.contains(0)==true) || (!home && g.state.ride?.phase == .travelling) {
                    note(home ? "Maz is home":"Maz buckled in")
                    advance(g)
                }
            }
        case .lift(let who,let home):
            input.brake=true
            if elapsedAction>16 {stop("could not board or alight "+Lift.line[who].name+" • "+g.notice,g);return input}
            if elapsedAction>0.50 && point==0 {point=1;input.horn=true}
            else if elapsedAction>1.37 && point==1 {point=2;input.horn=true}
            else if point==2 {
                let finished=home ? g.state.lifts?.home.contains(who)==true:
                    (g.state.ride?.index==who && g.state.ride?.phase == .travelling)
                if finished {
                    note(Lift.line[who].name+(home ? " is home":" buckled in"))
                    advance(g)
                }
            }
        case .signal:
            input.brake=true
            if elapsedAction>19 {stop("no answer from the small light • "+g.notice,g);return input}
            if elapsedAction>0.56 && point==0 {point=1;input.horn=true}
            else if elapsedAction>1.34 && point==1 {point=2;input.horn=true}
            else if point==2,let shot=g.littleLight {
                if shot.replies != [0,1,2,3,4] {stop("missing reply at the light",g);return input}
                point=3;note("five replies due")
            } else if point==3,g.littleLight?.lit==false {point=4;note("the small light goes out")}
            else if point==4,g.littleLight?.lit==true {point=5;note("the light comes back on")}
            else if point==5,g.littleLight==nil {advance(g)}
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
                case .brief(BusShift.job):g.chooseService()
                case .brief(7),.brief(Vane.job):g.replyBy(keys[point]=="up" ? -1:1)
                case .relay:g.relayInput(keys[point])
                case .field:g.fieldInput(keys[point])
                case .desk:g.deskInput(keys[point])
                default:stop("key outside interactive panel",g);return input
                }
                point+=1
            }
            if point==keys.count {advance(g)}
        case .waitForGuard:
            if g.state.shift?.canSignal==true {advance(g)}
            else if elapsedAction>26 {stop("Passengers did not reach the train",g)}
        case .hold(let seconds):
            if elapsedAction>=seconds {advance(g)}
        case .save:
            g.store();saveMark=g.state;saves+=1;advance(g)
        case .load:
            do {
                let a=try g.saves.load()
                if let saved=saveMark {
                    guard a.run.pos==saved.pos && a.run.cash==saved.cash && a.run.car?.id==saved.car?.id && a.run.done==saved.done && a.run.job?.flowers==saved.job?.flowers && a.run.shift==saved.shift && a.run.tow==saved.tow,
                          a.run.lifts?.home==saved.lifts?.home,a.run.lifts?.clean==saved.lifts?.clean,
                          a.run.ride?.index==saved.ride?.index,a.run.ride?.phase==saved.ride?.phase else {stop("save mismatch",g);return input}
                }
                g.restore(a);reloaded=true;resumes+=1;advance(g)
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

            if !trail.forecourtCrossing.isEmpty,point<50,let car=g.state.car {
                let verge=world.nearest(p,extended:true,onlyMain:true)
                let clearance=verge.edge-car.model.length*0.55
                // Only wait where the car can stop completely off the road.
                if clearance>sq(max(0,v))/12 {
                    let pace=clamp(trail.pace[point],3.6,7)
                    let startDelay=0.55*(1-sat(v/pace))
                    let occupied=trail.forecourtCrossing.contains { crossing in
                        let enter=max(0,Float(crossing.points.lowerBound-point)/pace+startDelay-0.85)
                        let clear=max(enter,Float(crossing.points.upperBound-point)/pace+startDelay+1.3)
                        return g.traffic.contains { ai in
                            guard ai.ref.reverse==crossing.reverse,let start=world.mainStarts[ai.ref.id] else {return false}
                            let road=world.roads[ai.ref.id]
                            let station=start+(ai.ref.reverse ? road.meters-ai.s:ai.s)
                            let signed=ai.speed*(ai.ref.reverse ? -1:1)
                            let a=station+signed*enter,b=station+signed*clear
                            let half=ai.model.length*0.5
                            return min(a,b)-half<crossing.stations.upperBound &&
                                max(a,b)+half>crossing.stations.lowerBound
                        }
                    }
                    if occupied {
                        input.gas=v>1.3 ? -1:0
                        input.brake=v<=1.3
                        stalled=0
                        return input
                    }
                }
            }
            let remain=distance(p,path.last!)
            if let stand=trail.stand,point+5>=path.count {
                let kerb=KerbFit(stand,g.state)
                if kerb.ready && (kerb.neat || remain<0.65) && abs(v)<0.16 {
                    note(String(format:"stop • %@ • door offset %.2f m • kerb gap %.2f m • %.1f°",trail.title,kerb.along,kerb.gap,kerb.angleError*180/pi))
                    advance(g);return input
                }
            } else if point+5>=path.count && remain<4.7 && abs(v)<0.75 {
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
                // An offside pass can intersect a right turn even when
                // the leading car has left room near the verge.
                if !dual,(fleeing || stalled>1.7 || passingRight || overtake>0.4),
                   along>0,abs(side)<4,let turn=ai.turn,
                   turn.from.id==lanes.id,turn.yields,!turn.roundabout,
                   dot(turn.line[0].f,axis)>0.72,dot(turn.line.last!.f,right(axis))>0.45 {
                    let turnIn=max(0,turn.start-ai.s)/max(2,ai.speed)
                    let passIn=(along+half+3.2)/max(2,v-lead)
                    if ai.ref != turn.from || turnIn<passIn {
                        fast=min(fast,following)
                        clear=false
                    }
                }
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
            var target=path[i]+right(tangent)*overtake
            if let stand=trail.stand,i==path.count-1 {target+=stand.forward*max(0,5.4-remain)}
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
            if let turn=trail.approaches.first(where:{$0.from.id==lanes.id}),dot(lanes.f,currentAxis)*(turn.from.reverse ? -1:1)>0.45 {
                let road=world.roads[lanes.id]
                let gap=turn.from.reverse ? lanes.along:road.meters-lanes.along
                let toLine=gap-turn.hold
                if toLine > -0.8 && toLine<49 {
                    speed=min(speed,sqrt(23+13*max(0,toLine-1.5)))
                    let through=world.priorityRoads[world.head(turn.from)] ?? []
                    let occupied=g.traffic.contains { car in
                        guard car.ref.id != lanes.id && (through.contains(car.ref.id) || world.roads[car.ref.id].ring) else {return false}
                        let delta=car.p-turn.node
                        if length_squared(delta)<sq(7) {return true}
                        return car.speed>0.35 && dot(delta,dir(car.yaw))<2 &&
                               length_squared(delta)<sq(max(turn.hold+3,car.speed*2.8+8))
                    }
                    if occupied {
                        speed=min(speed,max(0,(toLine-0.15)*1.16))
                        if toLine<2 {stalled=0}
                    }
                }
            }
            if let t=g.state.tow,t.step == .follow,let truck=g.transporter {
                let gap=distance(truck.p,p)
                let left=g.catalog.haul.metres-t.metres
                let separation:Float=left<40 ? 19:47
                speed=min(speed,max(0,t.speed+(gap-separation)*0.59))
                if speed<0.9 {speed=0;stalled=0}
            }
            if crossTraffic {speed=0}
            if let stand=trail.stand {
                if point+14>=path.count {
                    let left=dot(stand.dock-p,stand.forward)
                    speed=min(speed,sqrt(12*max(0,left-0.29)),max(0,(left-0.16)*1.29))
                    if left<0.52 {speed=0}
                }
            } else {
                if point+8>=path.count {speed=min(speed,max(0,(remain-1.85)*1.85))}
                if point+4>=path.count && remain<4.6 {speed=0;input.steer=0}
            }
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
        func link(_ from:String,_ to:String)->LaneRef {
            w.links[from]!.first {w.head($0)==to}!
        }
        func station(_ ref:LaneRef,_ point:V2)->Float {
            let along=w.nearest(point).along
            return ref.reverse ? w.roads[ref.id].meters-along:along
        }
        func road(_ ref:LaneRef)->Route {
            var route=Route()
            route.add(ref,w.roads[ref.id])
            return route
        }
        func join(_ from:LaneRef,_ to:LaneRef,_ model:Vehicle)->JunctionTurn {
            let p=g.carSample(from,0)
            return g.junction(Traffic(ref:from,s:0,speed:0,wanted:1,p:p.p,yaw:yawOf(p.f),
                                      model:model,color:0,lane:0),to)
        }
        func curve(_ trail:inout Trail,_ turn:JunctionTurn,_ outward:Float=0) {
            for pose in turn.line {
                let clear=outward*sin(pi*pose.s/turn.length)
                trail.append(pose.p+right(pose.f)*clear)
            }
        }
        func settle(_ trail:inout Trail,_ turn:JunctionTurn) {
            let road=w.roads[turn.to.id]
            let length:Float=42
            let count=Int(ceil(length-turn.finish))
            for i in 1...count {
                let along=mix(turn.finish,length,Float(i)/Float(count))
                let p=g.carSample(turn.to,along)
                trail.append(p.p,road.style.width*0.217*ease(22,length,along))
            }
            trail.follow(w,w.mainStarts[turn.to.id]!+length,main("leeds",81))
        }
        let street=link("don","work0")
        let north=w.main.lanes[w.main.index(main("don",1))]
        let arrival=w.main.lanes[w.main.index(main("don",-1))]
        let intoRiver=join(arrival,street,.hatch)
        var t=Trail("River Street",19)
        t.follow(w,main("sheffieldn",66),main("don")-w.roads[arrival.id].meters+intoRiver.start)
        curve(&t,intoRiver)
        t.route(w,road(street),intoRiver.finish,w.roads[street.id].meters)
        // Pull off River Street. Leaving the Midge in the westbound lane
        // creates a queue between the yard and the short way up West St.
        t.append(V2(4693,13541));t.append(V2(4689,13547));t.append(V2(4689,13555));t.plan()
        var steps:[DriveAction]=[.drive(t),.car,.walk(MeltShop.door,1.24),.walk(MeltShop.operate,0.62),.action,.hoist(precise),
                                  .save,.load,.walk(MeltShop.door,1.26),.walk(c.vehicles[c.theftID].p,2.7),.car]
        t=Trail(west ? "West Street / A629":"A61 / M1",49)
        t.append(c.vehicles[c.theftID].p)
        if west {
            let exit=station(street,V2(4727,13537))
            let kerb=g.carSample(street,exit).p
            let rack=c.vehicles[c.theftID].p
            let radius=(rack.y-kerb.y)*0.5
            let centre=V2(kerb.x,(rack.y+kerb.y)*0.5)
            t.append(V2(centre.x,rack.y))
            for i in 1...20 {
                t.append(centre-right(dir(pi*(0.5+Float(i)/20)))*radius)
            }
            let ridge=w.branches.first{$0.first=="mill3" && $0.last=="barnsley"}!
            let names=["don","work0","mill2"]+ridge
            var branch=Route()
            for (from,to) in zip(names,names.dropFirst()) {
                let ref=link(from,to)
                branch.add(ref,w.roads[ref.id])
            }
            let junction=branch.lanes.firstIndex{w.head($0)==ridge.first}!
            let ontoA629=join(branch.lanes[junction],branch.lanes[junction+1],.classic)
            t.route(w,branch,exit,branch.starts[junction]+ontoA629.start)
            curve(&t,ontoA629)
            let last=branch.lanes.last!
            let ontoM1=join(last,w.main.lanes[w.main.index(main("barnsley",1))],.classic)
            t.route(w,branch,branch.starts[junction+1]+ontoA629.finish,branch.starts.last!+ontoM1.start)
            curve(&t,ontoM1)
            settle(&t,ontoM1)
        } else {
            let intoA61=join(street.flipped,north,.classic)
            let start=station(street.flipped,V2(4745,13538))
            t.route(w,road(street.flipped),start,intoA61.start)
            curve(&t,intoA61,0.85)
            let before=w.main.lanes[w.main.index(main("steel",-1))]
            let after=w.main.lanes[w.main.index(main("steel",1))]
            let ontoM1=join(before,after,.classic)
            t.follow(w,main("don",intoA61.finish),main("steel")-w.roads[before.id].meters+ontoM1.start)
            curve(&t,ontoM1)
            settle(&t,ontoM1)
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

extension Trail {
    // Follow the lane towards each stand. At both ends the front doors,
    // not the front bumper, must be opposite the passengers.
    static func duty(_ g:Game,_ start:BusStand,_ end:BusStand,_ first:Bool)->Trail {
        let w=g.world
        var path=Route()
        path.add(start.lane,w.roads[start.lane.id])
        let via=w.route(w.head(start.lane),w.tail(end.lane),avoid:[start.lane.id,end.lane.id])!
        for ref in via.lanes {path.add(ref,w.roads[ref.id])}
        let at=path.meters+end.distance
        path.add(end.lane,w.roads[end.lane.id])
        let n=Int(ceil(at-start.distance))
        var trail=Trail(end.title,19.6)
        trail.stand=end
        var exits=[(span:Range<Float>,turn:JunctionTurn)]()
        for k in 1..<path.lanes.count {
            let bus=Traffic(ref:path.lanes[k-1],s:0,speed:0,wanted:1,p:.zero,yaw:0,model:.wren,color:0,lane:0)
            let turn=g.junction(bus,path.lanes[k])
            if turn.yields && !turn.roundabout {trail.approaches.append(turn)}
            if w.roads[turn.from.id].ring && !w.roads[turn.to.id].ring {
                let start=path.starts[k-1]+turn.start
                let end=path.starts[k]+turn.finish
                exits.append((start..<end,turn))
            }
        }
        let a=w.sample(path,start.distance),b=w.sample(path,at)
        let leave=(first ? start.point(-4.575,0):start.dock)-a.p
        for i in 0...n {
            let s=mix(start.distance,at,Float(i)/Float(n))
            var lane=w.sample(path,s)
            // Begin the exit before the radial arm. The Wren's long nose
            // needs room to straighten before it reaches opposing traffic.
            if let exit=exits.first(where:{$0.span.contains(s)}) {
                var turn=exit.turn
                turn.progress=turn.length*(s-exit.span.lowerBound)/(exit.span.upperBound-exit.span.lowerBound)
                lane=turn.sample()
            }
            let outside=leave*(1-ease(1,first ? 27:19,s-start.distance))
            let inside=(end.dock-b.p)*(1-ease(4,33,at-s))
            trail.append(lane.p+outside+inside)
        }
        trail.plan()
        return trail
    }
}
extension RoadTest {
    // The sole fixture is a walk-up start outside the time office. After
    // that, all progress uses the same inputs as street and brief modes.
    static func nightBus(_ g:Game,_ east:Bool)->RoadTest {
        let route=RoadTest(g,part:"intro"),line=g.catalog.steel,stop=line.terminal,d=line.depot
        g.state.pos=d.point(-6.62,-8.23);g.state.yaw=d.yaw
        g.refresh()
        var list:[DriveAction]=[.walk(line.punch,0.36),.action,.hold(0.69)]
        if east {list += [.keys(["right"]),.hold(0.52)]}
        list += [.action,.hold(0.38),.walk(d.point(-6.63,2.58),0.32),.car,.hold(2.34)]
        var shift=BusShift(east:east)
        var prev=d
        for (i,idx) in shift.route.enumerated() {
            shift.index=i
            let next=line.stops[idx]
            list += [.drive(Trail.duty(g,prev,next,i==0)),.hold(0.25),.action]
            if i==2 {
                list += [.hold(2.11),.save,.hold(0.39),.load,.hold(shift.duration-1.66)]
            } else {list.append(.hold(shift.duration+0.43))}
            prev=next
        }
        list += [.car,.hold(2.07),.walk(stop.point(-1.63,2.19),0.43),.walk(stop.point(-1.62,5.83),0.35),
                 .walk(SteelEnd.entrance,0.54),.walk(V2(4780.63,13958.37),0.52),
                 .walk(V2(4779.68,13960.97),0.36),.walk(SteelEnd.release,0.32),.action,
                 .waitForGuard,.hold(0.48),.action,.hold(0.47),.action,.hold(1.2),.action,.hold(12)]
        route.actions=list
        return route
    }
}

extension RoadTest {
    // A local start, before the player approaches Bev. Once the fixture is
    // in place the test only uses the same movement and actions as play.
    static func doubleParked(_ g:Game,_ takeCar:Bool,via:[String]?=nil,pace:Float=39)->RoadTest {
        let via=via ?? (takeCar ? ["v5h8s","park0","park3"]:[])
        g.fresh();g.automatic=false
        let c=g.catalog,w=g.world,bay=c.haul,meet=c.site(Vane.start),finish=c.site(Vane.finish)
        let car=w.place("bicester",-7,-7.34)
        g.state.pos=meet.p+dir(meet.yaw)*1.35
        g.state.yaw=meet.yaw
        g.state.parked[0].p=car.p;g.state.parked[0].yaw=yawOf(car.f)
        g.refresh()
        let driver=RoadTest(g,part:"intro")
        var a=[DriveAction]()
        a += [.action,.hold(0.4)]
        if takeCar {a += [.keys(["down"])]}
        a += [.action,.walk(car.p,2.45),.car,.hold(0.34)]
        var tail=Trail("A4421 • Vane Recovery",22)
        tail.append(car.p)
        tail.follow(w,w.place("bicester",10).s,bay.end-32)
        tail.append(w.place("bottled",106,-5.28).p)
        tail.plan()
        a += [.drive(tail),.waitForYard,.car,.save,.load]
        if takeCar {
            a += [.walk(c.site(Vane.winch).p,1.12),.inspect,.action,.hold(1.19),.save,.load,.releaseCable,
                  .walk(bay.at(2.14,-9.7),0.82),.car,.hold(0.65)]
        } else {
            // The dispatch copy is on the wall side of the lorry. Pass
            // the end of the south fence before turning across the yard,
            // even if Jo has parked a few metres short of the entrance.
            let gate=bay.at(7.8,-13.4),rear=bay.at(-2.65,-5.51)
            a += [.walk(gate,0.9),.walk(rear,0.82),.walk(c.site(Vane.slip).p,1.25),.inspect,.action,
                  .walk(rear,0.82),.walk(gate,0.9),.walk(V2(repeating:.infinity),2.54),.car,.hold(0.45)]
        }
        var exit=Trail(takeCar ? "Duplicate • V6":"Dispatch copy • V6",takeCar ? pace:25)
        if takeCar {
            exit.append(bay.release)
            exit.append(bay.at(2.93,-5.9))
            exit.append(bay.at(7.5,-1.97))
        } else {exit.append(w.place("bottled",103,-5.28).p)}
        let roadStart=bay.end+(takeCar ? 8:-6)
        if via.isEmpty {exit.follow(w,roadStart,w.place("h5n",97).s)}
        else {
            exit.follow(w,roadStart,w.place("mkEntry").s)
            var key="mkEntry"
            for next in via+["h5n"] {
                if let road=w.route(key,next) {exit.route(w,road,0,road.meters)}
                key=next
            }
            exit.follow(w,w.place(key).s,w.place(key,92).s)
        }
        exit.append(finish.p-dir(finish.yaw)*3.6)
        exit.append(finish.p+dir(finish.yaw)*2.4)
        exit.plan()
        a += [.drive(exit),.waitForLaw,.car,.walk(finish.p,3.27),.action,.hold(0.62),.action]
        driver.actions=a
        return driver
    }
}

// A small local route for the test walker, computed only after getting
// held up. The output is a set of target directions for ordinary controls.
// Players, parked cars, traffic and terrain are never repositioned here.
private extension RoadTest {
    func footDetour(_ g:Game,from start:V2,to goal:V2,within tolerance:Float)->[V2] {
        let half=34,side=2*half+1,mid=half*side+half,h:Float=0.395
        let radius:Float=0.49
        var cars=g.traffic.filter{distance_squared($0.p,start)<sq(23)}.map(\.box)
        for v in g.state.parked where distance_squared(v.p,start)<sq(23) {cars.append(v.box)}
        for v in g.state.law.cops where distance_squared(v.p,start)<sq(23) {
            cars.append(OBB(v.p,V2(Vehicle.patrol.width,Vehicle.patrol.length),v.yaw))
        }
        let people=g.people.map(\.p).filter{distance_squared($0,start)<sq(21)}
        let delta=goal-start,f=unit(delta),cross=right(f)
        func pos(_ i:Int)->V2 {start+f*(Float(i%side-half)*h)+cross*(Float(i/side-half)*h)}
        func clear(_ p:V2)->Bool {
            let near=distance_squared(p,start)<sq(0.72)
            let spacing:Float=near ? 0.373:radius
            if cars.contains(where:{$0.distanceTo(p)<spacing}) {return false}
            if people.contains(where:{distance_squared($0,p)<sq(spacing+0.29)}) {return false}
            if !g.catalog.clearForFoot(p,spacing) || !g.cairnSheetFootClear(p,spacing) || g.floorHazard(p) {return false}
            if g.state.cycleObstacle(p)?.distanceTo(p) ?? 10 < spacing {return false}
            return length_squared(g.change.obstacle(p,spacing))<0.0001
        }
        var parent=[Int](repeating:-1,count:side*side)
        var open=[mid],head=0,found=mid,score=distance(start,goal)
        parent[mid]=mid
        while head<open.count {
            let n=open[head],a=pos(n);head+=1
            let d=distance(a,goal)
            if d<score {found=n;score=d}
            if d<tolerance*0.91 {break}
            if n%side==0 || n%side==side-1 || n<side || n>=side*(side-1) {continue}
            for k in [1,1+side,1-side,side,-side,side-1,-side-1,-1] {
                let m=n+k
                if parent[m] != -1 {continue}
                let p=pos(m)
                if !clear(p) {parent[m] = -2;continue}
                if !clear((a+p)*0.5) || g.catalog.contactY(p)-g.catalog.contactY(a)>0.46 {continue}
                parent[m]=n;open.append(m)
            }
        }
        if found==mid {return []}
        var chain=[V2](),n=found
        while n != mid {chain.append(pos(n));n=parent[n]}
        var bent=[V2](),anchor=start
        while let next=chain.last {
            var limit=chain.count-1
            for k in chain.indices {
                let segments=max(1,Int(ceil(distance(anchor,chain[k])/0.16)))
                if (1...segments).allSatisfy({clear(lerp(anchor,chain[k],Float($0)/Float(segments)))}) {limit=k;break}
            }
            anchor=chain[limit]
            if anchor==next && distance_squared(anchor,start)<sq(0.11) {break}
            chain.removeSubrange(limit...)
            bent.append(anchor)
        }
        return bent.reversed()
    }
}
