import Foundation
import simd

// A noisy recorder, a pass under either side of Samson and one live
// transmission. The audio and the moving scope share these settings.
struct Sounding:Codable {
    static let job=13
    static let start="scilly/sound"
    static let eastID="scilly/inner",westID="scilly/outer"
    static let watch="scilly/desk",back="scilly/log"
    var west=false
    var samples=0
    var errors=0
    var pulse:Float=0
    var reading=false
    var muted:Float=0
    var console=false
    var channel=0
    var dial:Float=0.25
    var phase:Float=0.78
    var dwell:Float=0
    var target:V2 {west ? SoundWatch.west:SoundWatch.east}
    var band:String {west ? "Western Channel":"Inner Channel"}
    var speed:Float {west ? 0.589:0.49}
    var inGate:Bool {abs(pulse-0.5)<(west ? 0.106:0.137)}
    var recovered:Bool {samples==3}
    var frequency:Float {200+dial*400}
    var signal:V2 {
        if channel==0 {return west ? V2(0.759,0.274):V2(0.614,0.423)}
        return west ? V2(0.271,0.788):V2(0.351,0.645)
    }
    var targetHz:Float {200+signal.x*400}
    var tuned:Bool {abs(signal.x-dial)<=0.036 && abs(signal.y-phase)<=0.043}
    var hooked:Bool {tuned && dwell>=0.51 && muted<=0}
    func sampleWave(_ t:Float,_ reference:Bool)->Float {
        let d=reference ? signal:V2(dial,phase)
        let q=tau*(t*(1+d.x*2)+d.y-0.5)
        return (sin(q)+0.24*sin(2*q+0.62)+0.093*sin(3*q+1.53))*0.777
    }
    func clear(_ s:Run)->Bool {
        let d=distance(target,s.pos)
        return s.aboard && d>3.38 && d<=19.5 && s.knots<=2.6
    }
    mutating func tune(_ input:Control,_ dt:Float) {
        dial=clamp(dial+input.steer*dt*0.395,0,1)
        phase=clamp(phase+input.gas*dt*0.41,0,1)
        dwell=tuned ? min(dwell+dt,0.85):0
    }
    mutating func next() {
        channel+=1;dwell=0;muted=0.31
    }
}
extension Run {
    var sounds:Sounding? {job?.survey}
    var atScope:Bool {sounds?.console==true}
    var validSounding:Bool {
        guard let j=job,j.id==Sounding.job else {return sounds==nil}
        guard let r=sounds,!driving,inSound,law.level==0,(0...2).contains(j.stage),
              (0...3).contains(r.samples),(0..<3).contains(r.errors),(0...2).contains(r.channel),
              (0...1).contains(r.dial),(0...1).contains(r.phase),(0...1).contains(r.pulse),
              (0...1).contains(r.dwell),(0...1.5).contains(r.muted) else {return false}
        if r.console && (j.stage != 1 || aboard || leftAtTresco != true || distance(pos,SoundWatch.controls)>2.48) {return false}
        if j.stage==0 && (r.channel != 0 || j.bonus != 0) {return false}
        if j.stage>0 && j.bonus != (r.west ? Game.soundFee:0) {return false}
        return r.recovered==(j.stage>0) && (r.channel==2)==(j.stage==2) &&
            (!r.reading || (aboard && j.stage==0))
    }
}
extension Game {
    static let soundFee=625
    var atRemoteStation:Bool {state.leftAtTresco==true && !state.aboard && state.inSound}
    var needsTow:Bool {state.aboard || atRemoteStation}
    var workstationInReach:Bool {
        atRemoteStation && distance(state.pos,SoundWatch.controls)<2.33 && state.pos.y<SoundWatch.cabinet.y-0.49
    }
    func marineSite(_ id:String)->Site? {
        switch id {
        case Sounding.eastID,Sounding.westID:
            let east=id==Sounding.eastID
            return Site(id:id,type:.board,title:east ? "Inner Channel":"Western Channel  +£625",
                        p:east ? SoundWatch.east:SoundWatch.west,yaw:0,story:Sounding.job)
        case Sounding.watch:
            return Site(id:id,type:.board,title:"Sound Watch",p:SoundWatch.controls,yaw:0,story:Sounding.job)
        case Sounding.back:
            guard let j=world.jetty(.hugh) else {return nil}
            return Site(id:id,type:.board,title:"Hand over the log",p:j.world(-6),yaw:0,story:Sounding.job)
        default:return nil
        }
    }
    func launchGoal(_ port:Jetty.Port)->Site? {
        guard let j=world.jetty(port) else {return nil}
        return Site(id:"jetty/"+port.rawValue,type:.board,title:(state.aboard ? "Moor at ":"Pilot boat  /  ")+j.title,
                    p:state.aboard ? j.boat:j.point,yaw:j.yaw,story:-1)
    }
    func seaGoal()->Site? {
        if let r=state.sounds,let j=state.job {
            if state.aboard {
                if j.stage==0 {return marineSite(r.west ? Sounding.westID:Sounding.eastID)}
                return launchGoal(j.stage==1 ? .tresco:.hugh)
            }
            if atRemoteStation {
                return j.stage==1 ? marineSite(Sounding.watch):launchGoal(.tresco)
            }
            return j.stage==2 ? marineSite(Sounding.back):launchGoal(.hugh)
        }
        if state.aboard,let id=state.goal {
            if id==Fairway.archID && !state.inSound {return Fairway.window}
            if let port=Fairway.port(id),state.inSound==(port != .penryn) {return launchGoal(port)}
        }
        if atRemoteStation {return launchGoal(.tresco)}
        return nil
    }
    func pickChannel(_ id:String?) {
        guard var r=state.sounds,state.job?.stage==0 else {return}
        if r.samples != 0 {say("Stay on this receiver to finish the log");return}
        r.west=id.map{$0==Sounding.westID} ?? !r.west
        r.reading=false;r.pulse=0;state.job?.survey=r
        refresh();say(r.band+(r.west ? "  /  +£625":""));sound?(.beep)
    }
    func stepSounding(_ dt:Float,_ i:Control) {
        guard var r=state.sounds else {return}
        r.muted=max(0,r.muted-dt)
        if r.console {
            r.tune(i,dt)
            state.velocity = .zero;state.yaw=0
        }
        if r.reading {
            if !r.clear(state) {
                r.reading=false;r.pulse=0
                say("Receiver off line • stop by the yellow float")
            } else {
                let next=r.pulse+r.speed*dt
                if next>=1 {sound?(.beep)}
                r.pulse=next.truncatingRemainder(dividingBy:1)
            }
        }
        state.job?.survey=r
    }
    func soundAction() {
        guard var j=state.job,var r=j.survey else {return}
        func commit(_ line:String,_ cue:Sound = .scan) {
            j.survey=r;state.job=j
            say(line);emit(line);sound?(cue);refresh()
        }
        func fault(_ line:String) {
            r.errors+=1;r.muted=0.82
            if r.errors>=3 {fail("Three missed readings • the signal is lost");return}
            commit(line+"   /   \(3-r.errors) tries left",.wrong)
        }
        if r.muted>0 {return}
        if r.console {
            guard r.hooked else {fault("The traces are out of sync");return}
            r.next()
            if r.channel==2 {
                r.console=false;j.stage=2
                commit("Tape ready • return the log to Hugh Town",.accept);store(true)
            } else {commit("Carrier locked • tune the second channel")}
            return
        }
        if state.aboard {
            if j.stage != 0 {moor();return}
            if !r.clear(state),mooring != nil {moor();return}
            if !r.clear(state) {
                let other=distance(state.pos,r.west ? SoundWatch.east:SoundWatch.west)
                if r.samples==0 && other<19.5 {pickChannel(nil);return}
                say("Stop 4–19 m from the yellow buoy • below 2.6 knots");return
            }
            if !r.reading {
                r.reading=true;r.pulse=0
                commit("Listen for the high note • tap in the green",.blip)
                return
            }
            guard r.inGate else {fault("Off the beat");return}
            r.samples+=1;r.pulse=0;r.muted=0.32
            if r.recovered {
                r.reading=false;j.stage=1
                j.bonus=r.west ? Self.soundFee:0
                commit("Recorder copied • moor at Tresco",.pickup);store(true)
            } else {commit("Signal  /  \(r.samples) of 3")}
            return
        }
        if j.stage==1 && workstationInReach {
            r.console=true;r.dwell=0
            state.velocity = .zero;state.yaw=0
            commit("Sound Watch receiver online",.accept)
        } else if j.stage==2 && !atRemoteStation,let handover=marineSite(Sounding.back),distance(handover.p,state.pos)<3.17 {
            j.bonus+=max(0,3-r.errors)*80;complete(j);refresh()
        } else if let j=landing {
            boardLaunch(j)
        } else {say(j.stage==1 && atRemoteStation ? "Use the receiver inside Sound Watch":"Follow the marker to the pier")}
    }
}
