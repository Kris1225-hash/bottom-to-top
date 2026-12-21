import Foundation
import simd

// The two instruments are synthesised inside the game. Store each
// usable transient's microphone settings and bell pitch as performance
// data. The studio can replay the strikes without a PCM file or a mic.
struct FieldTake:Codable,Equatable {
    // At 8 teeth per turn, the wheel can pass at most four teeth in
    // three seconds. The slower pair of bells strikes two or three times.
    private var levels=SIMD4<UInt8>.zero
    private var sides=SIMD4<Int8>.zero
    private var upper:UInt8=0
    private(set) var count:UInt8=0
    mutating func add(_ level:Float,_ pan:Float,_ high:Bool) {
        guard count<4 else {return}
        levels[Int(count)]=UInt8((sat(level)*255).rounded())
        sides[Int(count)]=Int8((clamp(pan,-1,1)*127).rounded())
        if high {upper |= 1<<count}
        count+=1
    }
    func hit(_ index:Int)->(volume:Float,pan:Float,hz:Float) {
        guard count>0 else {return (1,0,293.665)}
        let n=index%min(4,Int(count))
        return (Float(levels[n])/(255*0.69),Float(sides[n])/127,upper&(1<<n)==0 ? 293.665:391.995)
    }
}

// Direction and level affect both the monitor and the accepted take.
struct FieldRecorder {
    let site:Site
    let source:V2
    let aim:Float
    var iron:Bool {site.id=="iron"}
    var bearing=0
    var gain=6
    var age:Float=0
    var elapsed:Float=0
    var valid:Float=0
    var clipped:Float=0
    var feedback=""
    var rolling=false
    var take=FieldTake()
    var side:Float {0.76*sin(error)}
    static let bins=52
    var peaks=[Float](repeating:0,count:bins)
    var faults:UInt64=0
    static let duration:Float=3
    static let increment=pi/36
    static let floor:Float=0.51
    static let ceiling:Float=0.85
    var yaw:Float {Float(bearing)*Self.increment}
    var pose:(position:V2,yaw:Float) {(site.p,yaw)}
    var error:Float {angle(aim-yaw)}
    var centered:Bool {abs(error)<=Self.increment*1.42}
    var focus:Float {0.054+0.946*exp(-sq(error*2.29))}
    var boost:Float {exp((Float(gain)-6)*0.155)}
    var cycle:Float {age*(iron ? Catalog.wheelRate*(8/tau):0.78)}
    var pulse:Int {Int(cycle)}
    var envelope:Float {
        // The peak meter has a long hold for the short clank of the wheel.
        let phase=cycle-Float(pulse)
        return 0.884+0.116*exp(-phase*5)
    }
    var signal:Float {(iron ? 0.54:0.99)*envelope*focus*boost}
    var balanced:Bool {signal>=Self.floor && signal<=Self.ceiling}
    var guidance:String {
        if !centered {return error>0 ? "Turn right towards the source":"Turn left towards the source"}
        if signal<Self.floor {return "Raise the gain"}
        if signal>Self.ceiling {return "Lower the gain"}
        return rolling ? "Hold it there":"In range. Start the take."
    }
    init(_ site:Site,_ walk:HeritageWalk) {
        self.site=site
        let lot=walk.building,front=dir(lot.yaw)
        // The hub and right-hand belfry come from the Blender model pivots.
        let local=walk.close ? V2(-6.5,21.5):V2(5.8,1.6)
        source=lot.p+right(front)*local.x+front*local.y
        aim=angle(yawOf(unit(source-site.p))-site.yaw)
    }
    mutating func start() {
        guard !rolling else {return}
        feedback=""
        take=FieldTake()
        elapsed=0;valid=0;clipped=0;rolling=true;faults=0
        peaks=Array(repeating:0,count:Self.bins)
    }
    mutating func advance(_ dt:Float) {
        let previous=pulse
        let slice=rolling ? min(dt,max(0,Self.duration-elapsed)):dt
        age+=slice
        guard rolling else {return}
        if pulse != previous && centered && balanced {
            take.add(signal,side,pulse&1 != 0)
        }
        let begin=Int(elapsed*Float(Self.bins)/Self.duration)
        elapsed+=slice
        let end=min(Self.bins-1,Int(elapsed*Float(Self.bins)/Self.duration))
        if begin<=end {
            for k in begin...end {
                peaks[k]=max(peaks[k],signal)
                if !centered || !balanced {faults |= 1<<k}
            }
        }
        if centered && balanced {valid+=slice}
        if signal>0.96 {clipped+=slice}
    }
}

extension Game {
    var cuttingIdent:Bool {state.job?.id==10 && state.job?.bits==3 && desk?.commission==true}
    func openRecorder(_ site:Site) {
        guard !state.driving,state.job?.id==10,state.job?.goals.contains(site.id)==true,
              let walk=catalog.walks.first(where:{$0.key==site.id}) else {return}
        guard state.law.level==0 else {say("Lose the patrol before recording");return}
        state.velocity = .zero
        var tape=FieldRecorder(site,walk)
        if tape.iron {tape.age=state.clock}
        recorder=tape
        mode = .field
        emit("field monitor • "+site.title)
    }
    func fieldInput(_ key:String) {
        guard mode == .field,var tape=recorder else {return}
        switch key {
        case "escape":
            recorder=nil;mode = .street;sound?(.blip)
            say("Back on foot  /  take cancelled")
            return
        case "a","left":tape.bearing=max(-13,tape.bearing-1)
        case "d","right":tape.bearing=min(13,tape.bearing+1)
        case "w","up":tape.gain=min(12,tape.gain+1)
        case "s","down":tape.gain=max(0,tape.gain-1)
        case "space","return","e":tape.start()
        default:return
        }
        tape.feedback=""
        recorder=tape
    }
    func tickRecorder(_ raw:Float) {
        guard mode == .field,var tape=recorder,var j=state.job,j.id==10 else {
            mode = .street;recorder=nil;return
        }
        let dt=clamp(raw,0,0.1)
        j.time-=dt;state.job=j
        state.clock+=dt
        weather.advance(&state,dt)
        if j.time<=0 {
            recorder=nil;mode = .street;fail("Out of time on location");return
        }
        tape.advance(dt)
        if tape.rolling && tape.elapsed>=FieldRecorder.duration {
            let clipped=tape.clipped>0.12
            let clean=tape.valid/FieldRecorder.duration
            if !clipped && clean>=0.86 && tape.take.count>0 {
                if tape.iron {j.iron=tape.take} else {j.bronze=tape.take}
                j.bits |= tape.iron ? 1:2
                let bonus=clean>0.985 ? 180:65
                j.bonus+=bonus
                state.job=j;recorder=nil;mode = .street;jobChoice=0
                nav.choice="";refresh()
                sound?(.scan)
                let next=j.bits==3 ? "Mix the ident inside Tide FM":"One more recording to go"
                say("Take saved  /  +£\(bonus) on delivery  •  "+next,5)
                emit("recorded \(tape.site.id) • \(Int((clean*100).rounded()))% in range • \(tape.take.count) strikes")
                store(true)
                return
            }
            j.spoiled=(j.spoiled ?? 0)+1
            state.job=j
            tape.rolling=false
            if (j.spoiled ?? 0)>=3 {
                recorder=nil;mode = .street;fail("Three spoiled takes. The slot went to the shipping forecast.");return
            }
            tape.feedback=clipped ? "Clipped. Lower the gain.":"Signal lost. Keep both meters green."
            sound?(.wrong)
        }
        recorder=tape
    }
    func tickDesk(_ raw:Float) {
        guard mode == .desk else {return}
        desk?.time+=raw
        if cuttingIdent,var j=state.job {
            j.time-=raw;state.job=j
            if j.time<=0 {desk=nil;mode = .street;fail("Missed the broadcast slot")}
        }
    }
}
