/// The winch on Blackbird's recovery truck: a small 12 V motor, a sliding tray, and two pieces of metal for everything else to hit.
/// `payout` is the job clock in seconds: tray out until 1.15, holds at 1.36 and 3.26, tray home from 6 to 7.35.
/// Mono and standalone. Call it every sample, at the winch or not: it finishes its own tails, then returns exact zero.
struct YardSound {
    /// One piece of metal as four damped springs. A blow adds speed, never position, so it cannot put a step in the waveform.
    private struct Springs {
        var place=SIMD4<Float>(),speed=SIMD4<Float>()
        /// `step` is how far each mode turns per sample, in radians. `loss` is the share of its speed that goes with it.
        mutating func ring(_ step:SIMD4<Float>,_ loss:SIMD4<Float>)->Float {
            speed-=place*step+speed*loss
            place+=speed*step
            return place.x+place.y+place.z+place.w
        }
    }

    private var frame=Springs(),steel=Springs()     // Truck bed; shackle and pins
    private var spin:Float=0                        // Motor speed, near 1 when running
    private var turn:Float=0,drum:Float=0           // Rotor and cable drum angles, in turns
    private var slide:Float=0,roller:Float=0        // Tray noise level; progress to the next roller knock
    private var bounce:Float=0,wait:Float=0         // Force of the shackle's next landing; seconds until it
    private var skid:Float=0,tooth:Float=0          // How much slip is left; progress to the next ratchet tooth
    private var rumble:Float=0                      // The noise input below about 400 Hz
    private var rest:Float=1                        // Seconds since anything was driven or struck. Asleep at 1
    private var here=false                          // Was the player at the winch last sample?
    private var seenLocks=0,seenMisses=0,seenPayout:Float=0

    init() {}

    mutating func sample(_ dt:Float,_ noise:Float,_ active:Bool,_ moving:Bool,_ payout:Float,_ locks:Int,_ misses:Int)->Float {
        // Events count only if the player was already here, so stepping up to a half-finished job never replays an old one.
        if here {
            if locks>seenLocks {bounce=1;wait=0}
            if misses>seenMisses {skid=1;tooth=1;hit(0.8,0)}
            if passes(1.15,payout) {hit(0.7,0.15)}      // Tray fully out, against its stop
            if passes(7.22,payout) {hit(0.3,0.5)}       // Stow pin drops
            if passes(7.3,payout) {hit(0.95,0.2)}       // Tray home and latched
        }
        here=active
        seenLocks=locks
        seenMisses=misses
        seenPayout=payout

        let running=active&&moving
        if running {rest=0} else if rest<1 {rest+=dt}

        // Release: the shackle lands, then bounces twice, sooner and lighter each time.
        if bounce>0 {
            wait-=dt
            if wait<=0 {
                hit(bounce,0.85)
                bounce=bounce>0.3 ? bounce*0.5 : 0
                wait=bounce*0.1
            }
        }
        // Miss: the pawl clatters over the ratchet, slowing as it goes, then bites.
        if skid>0 {
            skid-=skid*6.5*dt
            tooth+=(11+45*skid)*dt
            if skid<0.1 {
                skid=0
                hit(1.1,0.12)
            } else if tooth>=1 {
                tooth-=1
                hit(0.25+0.4*skid,0.15)
            }
        }
        if rest>=1 {return 0}

        // Tray: rolls out until 1.15 and home from 6, slower and heavier on the way back.
        let out=payout<1.15
        let home=payout>6&&payout<7.3
        let tray:Float=running&&(out||home) ? 1 : 0
        slide+=(tray-slide)*24*dt
        if slide>0.2 {
            roller+=(out ? 15 : 11)*dt
            if roller>=1 {
                roller-=1
                let knock=slide*(0.4+0.6*abs(noise))
                hit(out ? 0.28*knock : 0.38*knock,0.4)
            }
        }

        // Motor: runs light with the tray and labours on the haul. Each turn of the drum drags it down a little and makes it growl.
        let pull:Float=out||payout>6 ? 1.06 : 0.92
        let goal:Float=running ? pull : 0
        spin+=(goal-spin)*(running ? 9 : 14)*dt
        drum+=3.2*spin*dt
        drum-=drum.rounded(.down)
        let lope=Self.wave(drum)
        turn+=132*spin*(1-0.015*lope)*dt
        turn-=turn.rounded(.down)
        rumble+=(noise-rumble)*2600*dt
        let hiss=noise-rumble
        let one=Self.wave(turn)
        let two=Self.wave(turn*2)
        let hum=one*0.3+two*0.34+Self.wave(turn*3)*0.24
        let growl=hum*(0.055+0.008*lope)
        let gears=Self.wave(turn*11)*(0.75+0.25*one)*0.01
        let brushes=hiss*(0.6+0.4*two)*0.01
        let motor=(growl+(gears*spin+brushes)*spin)*spin

        // Friction: the tray on its rails, the pawl on its ratchet.
        let rails=(rumble*0.15+hiss*0.006)*slide
        let scrape=hiss*skid*0.014
        steel.speed+=SIMD4<Float>(repeating:noise*skid*0.0007)

        // Modes in hertz, then losses per second. A mode fades at half its loss, and none sits in the siren's 478 to 1,052 Hz.
        let radian=6.2831853*dt
        let clank=frame.ring(SIMD4<Float>(94,171,388,1310)*radian,SIMD4<Float>(32,44,64,110)*dt)
        let tink=steel.ring(SIMD4<Float>(2290,3610,5230,6900)*radian,SIMD4<Float>(70,95,130,190)*dt)

        // Straight through up to 0.17, then bends over, and cannot pass 0.24.
        let mix=motor+rails+scrape+clank+tink
        let size=abs(mix)
        let over=max(0,size-0.17)
        let level=min(size,0.17)+over*0.07/(over+0.07)
        return mix<0 ? -level : level
    }

    /// One blow. Hardness 0 is all truck bed, 1 is all bright steel.
    private mutating func hit(_ force:Float,_ hardness:Float) {
        frame.speed+=SIMD4<Float>(0.055,0.048,0.028,0.014)*(force*(1-hardness))
        steel.speed+=SIMD4<Float>(0.06,0.05,0.032,0.016)*(force*hardness)
        rest=0
    }

    /// True on the one sample where the pay-out runs past a mark.
    private func passes(_ mark:Float,_ payout:Float)->Bool {payout>=mark&&mark>seenPayout}

    /// Sine of an angle in turns, as a corrected parabola. Good to about 0.1 per cent.
    private static func wave(_ turns:Float)->Float {
        let x=turns-turns.rounded(.down)-0.5
        let bow=x*(8-16*abs(x))
        return -bow*(0.775+0.225*abs(bow))
    }
}
