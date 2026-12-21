import Foundation
import simd

// An input driver for the QA app and the headless collision checks. No
// path, target, time or steering correction is passed to the simulation.
struct SeaLeg {
    enum Task {
        case steps(V2),helm,make(V2,Float,Float),save,moor,align(Float),press(String),wait(Int),signal(Int),calibrate(Int)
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
            if run.aboard != s.aboard || run.atScope != s.atScope || run.sounds?.samples != s.sounds?.samples ||
                run.sounds?.channel != s.sounds?.channel || run.pos != at || run.yaw != f || run.speed != v || run.helm?.hull != h?.hull ||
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
        case .signal(let count):
            guard let r=run.sounds,r.reading else {issue="receiver stopped";return (Control(),false)}
            if r.inGate && r.pulse>0.48 && r.muted<=0 {g.action()}
            return (Control(),(run.sounds?.samples ?? 0)>=count)
        case .calibrate(let band):
            guard let r=run.sounds,r.console else {issue="desk offline";return (Control(),false)}
            let adjustment=simd_clamp((r.signal-V2(r.dial,r.phase))*18,V2(repeating:-1),V2(repeating:1))
            if r.hooked {g.action()}
            return (Control(gas:adjustment.y,steer:adjustment.x),(run.sounds?.channel ?? 0)>=band)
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

extension SeaTest {
    func soundings(_ west:Bool) {
        guard let base=g.world.jetty(.hugh),let north=g.world.jetty(.tresco) else {issue="missing sounding piers";return}
        script=[]
        let joss=base.world(-6)
        let o=Scilly.centre
        add("01-caller",.steps(joss))
        add("02-brief",.press("e"));add("03-listen",.press("e"))
        if west {add("04-outer",.press("g"))}
        add("05-deck",.steps(base.point));add("06-cast",.helm)
        point("07-breakwater",o+V2(25,221),10.4,7)
        if west {
            point("08-port",o+V2(-46,276),14,9)
            point("09-islet",o+V2(-244,259),18)
            point("10-roadstead",o+V2(-459,328),21)
            point("11-outer",o+V2(-527,511),18)
            stop("12-yellow",SoundWatch.west+V2(10,-9),15)
        } else {
            point("09-channel",o+V2(67,366),19)
            point("11-inner",o+V2(82,484),17)
            stop("12-yellow",SoundWatch.east+V2(-10,-9),12)
        }
        add("13-respond",.press("e"));add("14-copy",.signal(1))
        add("15-save",.save)
        add("16-rhythm",.signal(2));add("17-finish",.signal(3))
        add("18-clear",.wait(75))
        if west {
            point("19-bryher",o+V2(-514,845),18)
            point("20-cove",o+V2(-452,1057),20)
            stop("21-cable",north.boat-V2(45,0),11)
        } else {
            point("19-inner",o+V2(109,787),18)
            point("20-cove",o+V2(39,994),20)
            point("20-cleat",o+V2(-96,1117),16)
            stop("21-cable",north.boat+V2(47,0),13)
        }
        add("22-align",.align(west ? pi/2:-pi/2))
        stop("23-pier",north.boat,5.1)
        add("24-land",.moor)
        add("25-watch",.steps(SoundWatch.controls))
        add("26-console",.press("e"))
        add("27-carrier",.calibrate(1))
        add("28-switch",.save)
        add("29-log",.calibrate(2))
        add("30-return",.steps(north.point));add("31-board",.helm)
        point("32-east",north.boat+V2(46,0),9,5)
        point("33-headland",o+V2(-76,1118),19)
        point("34-inlet",o+V2(79,968),21)
        point("35-narrows",o+V2(115,742),20)
        point("36-light",o+V2(74,457),20)
        point("37-approach",o+V2(29,291),16)
        stop("38-walls",base.boat+base.ahead*78,12)
        add("39-align",.align(yawOf(-base.ahead)))
        stop("40-tie",base.boat,7.4);add("41-home",.moor)
        add("42-foot",.steps(joss))
        add("43-joss",.press("e"))
    }
}
