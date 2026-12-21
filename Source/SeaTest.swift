import Foundation
import simd

// An input driver for the QA app and the headless collision checks. No
// path, target, time or steering correction is passed to the simulation.
struct SeaLeg {
    enum Task {
        case steps(V2),helm,make(V2,Float,Float),save,moor,align(Float),press(String),wait(Int)
    }
    let name:String,task:Task
    init(_ id:String,_ action:Task){name=id;task=action}
}
final class SeaTest {
    let g:Game
    var script=[SeaLeg]()
    var cursor=0,frames=0,age=0,changes=0
    var issue:String?
    var maxStep:Float=0,closest:Float=99,high:Float=0
    var said:((String)->Void)?
    var log:[String]=[]
    var finished:Bool {cursor>=script.count}
    var label:String {finished ? "end":script[cursor].name}
    var run:Run {g.state}
    func note(_ line:String) {
        let msg=String(format:"%7.2f   ",Float(frames)/60)+line
        said?(msg);log.append(msg)
    }
    init(_ game:Game,_ port:Jetty.Port) {
        g=game
        g.fresh();g.automatic=false;g.showIntro=0;g.weather = .staged
        guard let dock=g.world.jetty(port) else {issue="missing slip";return}
        g.state.pos=dock.world(-dock.reach-3.88)
        g.state.yaw=yawOf(dock.outward)
        g.state.leftAtTresco=port == .tresco
        g.refresh()
        script=[SeaLeg("01-gangway",.steps(dock.point)),SeaLeg("02-launch",.helm)]
        g.event={ [weak self] line in self?.note(line) }
    }
    func point(_ name:String,_ p:V2,_ speed:Float=18,_ gap:Float=10) {
        script.append(SeaLeg(name,.make(p,speed,gap)))
    }
    func stop(_ name:String,_ p:V2,_ approach:Float=9) {point(name,p,approach,0)}
    func add(_ id:String,_ action:SeaLeg.Task) {script.append(SeaLeg(id,action))}
    func cornwall() {
        guard let port=g.world.jetty(.penryn),let arch=SeaRock.all.first(where:{$0.kind == .seaarch}) else {issue="no window";return}
        point("03-channel",port.boat+port.ahead*38,7.42,4.8)
        point("04-ferry",V2(562,865),11,6)
        point("05-pendennis",V2(574,803),14,7)
        point("06-carrick",V2(627,722),18)
        point("07-falmouth",V2(681,619))
        point("08-sound",V2(698,492),21)
        add("09-reload",.save)
        point("10-bay",V2(639,255),21,18)
        point("11-sheen",V2(427,36),21,18)
        point("12-headland",V2(207,-114),21,17)
        point("13-cliffs",V2(28,-157),20)
        let f=dir(arch.bearing),hole=arch.centre
        stop("14-approach",hole-f*31,12)
        add("15-line",.align(arch.bearing))
        point("16-window",hole-f*5,6.4,1.4)
        point("17-centre",hole+f*5,6,1.4)
        stop("18-through",hole+f*18,5.4)
        add("19-turn",.align(arch.bearing+pi))
        point("20-duck",hole-f*10,6,1.8)
        stop("21-clear",hole-f*30,8)
        add("22-east",.align(1.967))
        point("23-away",V2(19,-151),17)
        point("24-lizard",V2(186,-111),21)
        point("25-reach",V2(420,25),21)
        point("26-tack",V2(631,238),21)
        point("27-north",V2(698,493),21)
        point("28-channel",V2(679,619))
        point("29-harbour",V2(627,722))
        point("30-light",V2(574,803),17,8)
        point("31-basin",V2(562,865),13,6)
        stop("32-pier",port.boat+port.ahead*34,10)
        add("33-align",.align(yawOf(-port.ahead)))
        stop("34-moor",port.boat,4.53)
        add("35-deck",.moor)
        add("36-home",.steps(port.world(-port.reach-3.18)))
    }
    func execute(_ task:SeaLeg.Task)throws->(Control,Bool) {
        let s=run
        switch task {
        case .steps(let p):
            guard !s.motoring else {issue="not on foot";return (Control(),false)}
            let d=p-s.pos
            if length(d)<0.54 {return (Control(),true)}
            return (Control(run:length(d)>3.15,movement:unit(d)),false)
        case .helm:
            g.toggleVehicle()
            if !run.aboard {issue="did not board • "+g.notice}
            return (Control(),true)
        case .save:
            let at=s.pos,v=s.speed,f=s.yaw,h=s.helm
            g.store()
            let book=try g.saves.load()
            g.restore(book)
            if !run.aboard || run.pos != at || run.yaw != f || run.speed != v || run.helm?.hull != h?.hull ||
              run.helm?.turn != h?.turn || run.job?.stage != s.job?.stage || run.parked.map({$0.id}) != s.parked.map({$0.id}) {
                issue="wrong state at reload"
            }
            changes+=1
            return (Control(),true)
        case .moor:
            g.toggleVehicle()
            if run.aboard {issue="could not moor • "+g.notice}
            return (Control(),true)
        case .press(let key):
            if key=="f" {g.toggleVehicle()}
            else if key=="g" {g.target(nil)}
            else {g.action()}
            return (Control(),true)
        case .wait(let n):return (Control(),age>=n)
        case .align(let target):
            guard let h=s.helm else {issue="not in a boat";return (Control(),false)}
            let err=angle(target-s.yaw)
            let str=clamp((err-h.turn*0.225-s.steer*0.047)*5.75,-1,1)
            let done=abs(err)<0.017 && abs(h.turn)<0.051 && abs(s.steer)<0.11
            return (Control(steer:str,brake:true),done)
        case .make(let p,let pace,let gap):
            guard let h=s.helm else {issue="not aboard";return (Control(),false)}
            let delta=p-s.pos,d=length(delta)
            if gap>0 && d<gap {return (Control(),true)}
            if gap==0 && d<0.62 {return (Control(brake:true),abs(s.speed)<0.18)}
            let err=angle(yawOf(delta)-s.yaw)
            let bias=h.turn*0.225+s.steer*0.073
            let wheel=clamp((err-bias)*3.81,-1,1)
            let maximum=gap>0 ? pace:min(pace,sqrt(max(0.48,d-0.18)*20.25))
            let target=maximum*(1-ease(0.21,1.29,abs(err)))
            let thrust=target*(0.096+0.01042*target)/6.81
            let brake=s.speed>target+0.233
            let gas=brake ? 0:clamp(thrust+(target-s.speed)*0.76,0,1)
            return (Control(gas:gas,steer:wheel,brake:brake),false)
        }
    }
    func tick()throws {
        if issue != nil || finished {return}
        let s=run,id=label
        if age==0 {note(id+String(format:"  %+.1f, %+.1f  %.1f kt",s.pos.x,s.pos.y,s.knots))}
        let (control,done)=try execute(script[cursor].task)
        let old=run.pos
        g.step(1/60,control)
        let step=distance(old,run.pos)
        if step>0.55 {issue="unexpected displacement \(step)"}
        frames+=1;age+=1;maxStep=max(maxStep,step);high=max(high,run.knots)
        if run.aboard {
            closest=min(closest,g.world.hullRoom(run.pos,run.direction))
            if closest < -0.004 {issue="grounding"}
        }
        if run.contacts>0 {issue="collision"}
        if age>2100 {issue="stalled"}
        if case .failed(let err)=g.mode {issue=err}
        if let problem=issue {
            issue=problem+" at \(id), \(run.pos), yaw \(run.yaw), speed \(run.speed), \(g.notice)"
        }
        if done {cursor+=1;age=0}
    }
}
