import Foundation
import simd

// The two cleats take up slack in opposite directions. The physical
// cargo and the HUD sample the same clock, including after a reload.
struct FlowerBox:Codable,Equatable {
    static let job=12
    let east:Bool
    private(set) var straps=0
    private(set) var travelling=false
    private(set) var timer:Float=0
    private(set) var jam:Float=0
    private(set) var lean=V2.zero
    private(set) var spring=V2.zero
    private(set) var stress:Float=0
    var width:Float {straps==0 ? 0.155:0.122}
    var line:Float {straps==0 ? 0.318:0.693}
    var cursor:Float {0.5-0.49*cos(timer*(straps==0 ? 2.97:3.64))}
    var green:Bool {jam<=0 && abs(cursor-line)<=width}
    var secure:Bool {straps>=2}
    init(east:Bool){self.east=east}
    mutating func mount() {travelling=true;timer=0;jam=0;straps=0}
    mutating func release() {
        travelling=false;straps=0;timer=0;jam=0
        stress=0;lean = .zero;spring = .zero
    }
    mutating func tug()->Bool {
        guard travelling && !secure && jam<=0 else {return false}
        if !green {jam=0.474;return false}
        straps+=1;timer=0;jam=0.125
        return true
    }
    // Acceleration is in chassis coordinates, left/right then fore/aft.
    // A latched strap can resist lateral load (roll) and another restrains
    // lengthwise slip. Treat impacts separately in Game.impact.
    mutating func update(_ dt:Float,_ force:V2,_ speed:Float,_ loose:Float)->Float {
        guard travelling else {return 0}
        jam=max(0,jam-dt)
        if abs(speed)<0.86 {timer+=dt}
        let buckle:Float=Float(straps)*0.5
        let forceLimit=V2(straps>0 ? 19.2:5.6,secure ? 27:11.4)
        let load=simd_clamp(force/forceLimit,V2(repeating:-2.4),V2(repeating:2.4))
        let flutter=ease(16,32,abs(speed))*(1-buckle)
        let target=load*(1-0.59*buckle)
        let k=44+92*buckle
        spring+=dt*((target-lean)*k-spring*(7.7+9*buckle))
        lean+=spring*dt
        let stressNow=length(lean)+flutter*0.78+loose*0.74
        stress=mix(stress,stressNow,1-exp(-dt*9))
        let bruise=max(0,stress-0.71)
        let rattle=ease(6,18,abs(speed))*(1-buckle)
        return (bruise*bruise*17+bruise*3.8+rattle*0.72+flutter*3.8)*dt
    }
}

extension Game {
    var securingFlowers:Bool {
        guard state.driving,let box=state.job?.flowers else {return false}
        return box.travelling && !box.secure && abs(state.speed)<0.86
    }
    func fastenStrap(){
        guard var job=state.job,var box=job.flowers,box.jam<=0 else {return}
        if box.tug() {
            sound?(.couple)
            emit("Strap \(box.straps)/2 secured")
            say(box.secure ? "Straps tight • make for the airfield":"One secure • catch the second band",1.48)
        } else {
            say("Slipped • wait for the green band",1.12)
            sound?(.wrong)
        }
        job.flowers=box;state.job=job
    }
    func jostle(_ dt:Float,_ sideways:Float,_ braking:Float,_ bounce:Float){
        guard var task=state.job,task.id==FlowerBox.job,var box=task.flowers else {return}
        let last=box.stress
        let loss=box.update(dt,V2(sideways,braking),state.speed,bounce)
        if last<0.89 && box.stress>=0.89 && noticeClock<=0 {
            say(box.secure ? "Easy on the bends • petals bruising":"Flowers working loose • stop and tie down",1.84)
            sound?(.wrong)
        }
        task.quality=max(0,task.quality-loss)
        task.flowers=box;state.job=task
    }
}
