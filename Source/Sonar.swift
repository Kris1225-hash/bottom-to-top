import Foundation
import simd

// Phase and pitch come from the same state as the visual scope. Pan the
// approach ping towards the selected recorder, even in a camera orbit.
struct ListeningMix {
    var pitch:Float=0,target:Float=0,offset:Float=0,level:Float=0,pan:Float=0
    var scope=false
    init() {}
    init(_ s:Run,_ rightward:V2) {
        guard let r=s.sounds else {return}
        if r.console {
            scope=true;pitch=r.frequency;target=r.targetHz;offset=r.phase-r.signal.y
            level=r.hooked ? 0.056:0.068
        } else if s.aboard && !r.recovered {
            let delta=r.target-s.pos
            pan=clamp(dot(rightward,unit(delta)),-1,1)
            if r.reading {
                pitch=r.inGate ? 957:523
                let peak=r.west ? Float(0.106):0.137
                let rise=1-ease(0.01,peak,abs(r.pulse-0.5))
                let low=1-ease(0,0.133,r.pulse)
                level=(r.inGate ? rise*0.144:low*0.052)*(r.muted>0 ? 0.25:1)
            } else {
                let near=1-ease(20,540,length(delta))
                pitch=427+near*277
                let t=s.clock.truncatingRemainder(dividingBy:2.1)
                let rhythm=near>0.7 ? t.truncatingRemainder(dividingBy:0.7):t
                level=(1-ease(0,0.195,rhythm))*(0.063+near*0.037)
            }
        }
    }
}
struct SeaTone {
    private var signal=V2.zero
    private var phase=V2.zero
    private var current:Float=0
    mutating func sample(_ m:ListeningMix,_ dt:Float)->V2 {
        current+=(m.level-current)*min(1,dt*153)
        if current<0.00003 && m.level==0 {phase = .zero;return .zero}
        if m.scope {
            // Each ear also hears the other channel. Near the right
            // frequency a slow beat shrinks away as the pitch locks.
            if abs(m.pitch-m.target)<0.58 {
                phase.y+=(m.target*dt)
                phase.x=phase.y+m.offset
            } else {phase+=V2(m.pitch,m.target)*dt}
            phase-=floor(phase)
            let a=sin(phase.x*tau),b=sin(phase.y*tau)
            signal=V2(a+0.35*b,b+0.35*a)*current
        } else {
            phase.x+=dt*m.pitch;phase.x-=floor(phase.x)
            let a=sin(phase.x*tau)
            signal=V2(1-m.pan*0.81,1+m.pan*0.81)*(a*current)
        }
        return signal
    }
}
extension Canvas {
    func soundHUD(_ g:Game,_ view:Viewpoint,_ ui:Panels,_ r:Sounding) {
        guard let j=g.state.job,let goal=g.goal else {return}
        let s=g.state,d=goal.p-s.pos,range=length(d)
        let next=j.stage==0 ? r.band:j.stage==1 ? "Tresco pier":"Hugh Town pier"
        panel(38,36,386,132,11,tar,0.92)
        box(38,47,5,104,mint)
        text("SOUNDINGS    /    \(r.errors) MISSES",59,54,12,mint,.black,.left,1,1)
        text(duration(j.time),402,50,18,j.time<28 ? coral:lemon,.mono,.right)
        text(next,59,81,22,parchment,.black,.left,1,0,0.07,236)
        let course=g.routeEnabled && g.nav.distance>33 && range>24 && !g.nav.water.isEmpty
        text(metric(course ? g.nav.distance:range),374,84,15,parchment,.mono,.right)
        compass(V2(395,94),11,course ? g.nav.turn:angle(yawOf(d)-s.yaw),lemon)
        let hint:String
        if course && g.nav.tip=="Rejoin channel" {hint=ui.hint("M","↑")+"   Chart    /    Rejoin channel"}
        else if course && r.recovered {hint=ui.hint("M","↑")+"   Pilot chart    /    Follow channel"}
        else if r.recovered {hint="Moor alongside  /  under four knots"}
        else if r.reading {hint="Clock pulse  /  "+String(r.samples)+" of 3 copied"}
        else if range<32 {hint="Stop 4–19 m away  /  below 2.6 knots"}
        else if r.samples>0 {hint="Finish at the same yellow float"}
        else {hint=ui.hint("G","→")+(r.west ? "  Switch east     /     +£625 here":"  Choose west     /     +£625")}
        text(hint,59,121,14,grayText,.bold,.left,1,0,0,349)
        box(58,151,344,3,0x34465a)
        box(58,151,344*sat(j.time/j.contract.seconds),3,mint)
        guard !r.recovered else {return}
        if (range<193 || !course),let q=view.project(v3(r.target,3.64)),abs(q.x)<0.87,q.y<0.633 && q.y > -0.55 {
            let p=V2(800+800*q.x,450-450*q.y)
            let width:Float=range>99 ? 154:130
            panel(p.x-width*0.5,p.y-19,width,32,5,tar,0.86)
            text("REC  /  "+metric(range),p.x,p.y-10,13.6,lemon,.black,.center)
            tri(p+V2(-7,13),p+V2(7,13),p+V2(0,23),lemon)
        }
        if !r.reading {return}
        panel(555,649,490,126,11,tar,0.949)
        text("HYDROPHONE",580,670,14,grayText,.black,.left,1,1.6)
        let fault=r.muted>0 && r.pulse>0.17
        for i in 0..<3 {
            let p=V2(961+Float(i)*24,678)
            disc(p,7,i<r.samples ? mint:0x495a57)
        }
        let width:Float=r.west ? 91.58:118.37
        panel(584,706,432,19,4,0x374a4b)
        box(800-width*0.5,706,width,19,mint,r.inGate ? 1:0.67)
        let marker=584+432*r.pulse
        box(marker-3.35,697,6.7,37,parchment)
        text(fault ? "OFF BEAT  /  \(r.errors) OF 3":r.inGate ? "NOW":"LISTEN",800,744,13.5,fault ? coral:r.inGate ? mint:lemon,.black,.center,1,1.4)
    }

    func receiver(_ g:Game,_ ui:Panels,_ r:Sounding) {
        let ready=r.hooked
        let accent=ready ? mint:lemon
        fade(0,0,1600,214,0x06131e,0.84,0)
        fade(0,655,1600,245,0x06131e,0,0.91)
        text("TRESCO    /    SOUND WATCH",68,45,14,mint,.black,.left,1,2)
        text("Match the two traces",66,78,39,parchment,.black,.left,1,-0.67,0.083)
        text("BAND  \(r.channel+1) / 2      •      \(r.errors) MISSES",1532,52,15,parchment,.bold,.right,1,1)
        text(duration(g.state.job?.time ?? 0),1532,81,31,lemon,.mono,.right)
        // The 960 × 540 mm cathode-ray tube occupies this area at the
        // calibrated 0.958 m viewpoint. Draw inside the Blender bezel.
        let left:Float=325,width:Float=950
        for i in 0...16 {
            let x=left+Float(i)*width/16
            box(x,239,1.35,401,mint,i%4==0 ? 0.29:0.128)
        }
        for i in 0...8 {
            let y=239+Float(i)*50
            box(left,y,width,1.43,mint,i%4==0 ? 0.272:0.12)
        }
        for ref in [true,false] {
            let color=ref ? mint:lemon
            var last=V2.zero
            for i in 0...196 {
                let t=Float(i)/196
                let a=V2(left+width*t,439-178*r.sampleWave(t,ref))
                if i>0 {
                    line(last,a,ref ? 10:8,color,0.125)
                    line(last,a,ref ? 4.8:2.5,color)
                }
                last=a
            }
        }
        text("REFERENCE   "+String(format:"%3.0f Hz",r.targetHz),left,202,17,mint,.mono)
        text("RECEIVER   "+String(format:"%3.0f Hz",r.frequency),1275,202,17,lemon,.mono,.right)
        func slide(_ x:Float,_ label:String,_ value:Float,_ goal:Float,_ limit:Float) {
            let matched=abs(value-goal)<=limit
            text(label,x,659,14,matched ? mint:parchment,.black,.left,1,1.04)
            let start=x+113
            box(start,666,290,5,0x5b716e)
            box(start+(goal-limit)*290,660,limit*580,17,mint,0.79)
            disc(V2(start+value*290,668.5),8,lemon)
        }
        slide(left+16,"PITCH",r.dial,r.signal.x,0.036)
        slide(851,"PHASE",r.phase,r.signal.y,0.043)
        panel(454,743,692,53,7,tar,0.91)
        let warning=r.muted>0.32
        let status=warning ? "Off signal  /  \(3-r.errors) tries left":ready ? ui.hint("E","A")+"   Lock channel":r.tuned ? "Hold the match…":"Line up pitch and phase"
        text(status,800,759,18,warning ? coral:accent,.black,.center)
        if !warning && r.tuned {box(456,790,688*sat(r.dwell/0.51),4,mint)}
        let axes=ui.padActive ? "LEFT STICK      L / R   Pitch      U / D   Phase":"A / D   Pitch       W / S   Phase"
        text(axes+"          "+ui.hint("F","Y")+"   Step away",800,827,17,parchment,.bold,.center)
    }
}
