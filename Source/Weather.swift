import Foundation
import simd

enum Weather {
    case fronts, staged, fixed

    // All distances are in the compressed game map. The game clock
    // travels in the road book, so stopping and reloading a journey
    // cannot re-roll the storm. No traffic or pedestrian RNG is used.
    static func rainfall(at p:V2,time t:Float)->Float {
        let z=p.y,x=p.x
        func pulse(_ centre:Float,_ period:Float)->Float {
            ease(-0.31,0.63,cos((t-centre)*(tau/period)))
        }
        func front(_ along:Float,_ half:Float,_ reach:Float,_ shift:Float)->Float {
            1-ease(half,half+reach,abs(z-along-shift))
        }
        if Scilly.owns(p) {
            return 0.72*pulse(143+(x-Scilly.centre.x)*0.077-z*0.063,326)
        }
        if x < -11000 {
            return 0.93*pulse(83+x*0.045-z*0.10,274)
        }
        if x < -3500 {
            return 0.87*pulse(216+(x+7400)*0.063+z*0.089,358)
        }
        if z<2300 {
            // The first Cornish shower catches both the direct run
            // from Kynance and the lane through Wendron.
            let centre:Float=1470-0.14*(x-382)
            let band=front(centre,192,339,95*sin(t*0.019-2.9))
            return band*0.96*pulse(128,428)
        }
        if z<4200 {return front(3070,210,458,216*sin(t*0.013))*0.72*pulse(293,366)}
        if z<7500 {return 0}
        if z<10400 {return front(8830,381,540,183*sin(t*0.024))*0.67*pulse(504,476)}
        if z<16000 {return front(13550,377,630,350*sin(t*0.017))*0.78*pulse(172,302)}
        if z<20250 {
            // A longer, more persistent belt along the Pennines.
            return front(17963,446,593,174*sin(t*0.016))*(0.52+0.44*pulse(109,333))
        }
        if z<25300 {return front(22145,467,621,297*sin(t*0.013))*(0.22+0.71*pulse(55,257))}
        if z<30400 {return front(28150,510,677,283*sin(t*0.014))*0.89*pulse(334,426)}
        return front(33850,402,658,522*sin(t*0.009))*0.82*pulse(98,351)
    }
    func advance(_ state:inout Run,_ dt:Float) {
        // Fixed QA weather holds both rain and road film through save/load.
        if self == .fixed {return}
        if self == .staged {
            // Existing photo and A/B benchmark fixtures set an initial
            // rain level and use the original short, scripted fade.
            let z=state.pos.y
            let target:Float=(z>17200 && z<18620) || (z>21400 && z<22900) ? 0.8:0
            state.wet=mix(state.wet,target,dt*0.22)
            state.precipitation=nil
            return
        }
        let target=Self.rainfall(at:state.pos,time:state.clock)
        let rain=mix(state.rain,target,1-exp(-dt*0.63))
        state.precipitation=rain<0.0001 && target==0 ? 0:rain
        // Tarmac reflects the sky after the drops have stopped. Hot
        // roads dry sooner. Grip and spray use water on the road.
        let day=ease(6,9,state.hours)*(1-ease(17,20,state.hours))
        let rate:Float=rain>state.wet ? 0.285:mix(0.042,0.069,day)
        state.wet=mix(state.wet,rain,1-exp(-dt*rate))
        if state.wet<0.0001 {state.wet=0}
    }
}
