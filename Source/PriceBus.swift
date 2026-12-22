import Foundation
import simd

/// Only scalar controls cross the sound boundary. The clock continues on
/// one stem through the van, its load and the trip back to the auction.
struct PriceBus {
    var field=TidePrice.Field()
    var seed:UInt32=0
    var beat:Double=0
    var scene=0
    var bell=V2.zero
    var active=false,paused=false,ringing=false
    var level:Float=0
    init() {}
    init(_ b:LotRun,_ s:Run,_ view:Viewpoint?,_ talk:Bool,_ playing:Bool) {
        active=true;paused = !playing;seed=b.seed
        beat=(Double(b.clock)*TidePrice.bpm/60).truncatingRemainder(dividingBy:512)
        field.speed=sat(abs(s.speed)/34)
        field.heat=max(sat(Float(s.law.level)/4),b.chase.actors.isEmpty ? 0:0.41)
        field.charge=b.fork.battery
        field.talk=talk ? 1:0
        level=0.76
        switch b.stage {
        case .phone,.yard,.holding,.admitted:
            field.stage=SaleRoom.inside(s.pos) ? (s.pos.x>431.5 ? 2:1):0
        case .bidding:
            scene=1
        case .bait,.locate,.lift,.strapping:
            scene=2;field.speed=sat(abs(b.fork.speed)/4.5)
        case .darkness,.chance:
            scene=4;field.light=b.stage == .darkness ? 1-ease(3.22,3.85,b.age):b.bung ? 1:0
        case .keys,.van:
            scene=3
        case .count,.speaker:
            scene=5;field.air=sat(b.air/b.countdown)
            field.hand=300*field.air
        case .stop,.open,.breath,.truth,.quiet,.choice:
            scene=6
            if b.stage == .breath {
                field.stage=b.age<1 ? 0:b.age<3.15 ? 1:b.age<5.4 ? 2:3
            } else if b.stage != .open && b.stage != .stop {field.stage=3}
            if b.stage == .quiet {level=0.42}
        case .loaded,.run,.bell,.coach,.camp,.entrance,.lastSale,.name,.curtain:
            switch b.deal {
            case .away:
                scene=7;field.stage=b.stage == .curtain ? 2:b.stage == .coach || b.stage == .bell ? 1:0
            case .saw:
                scene=8;field.stage=b.stage == .curtain ? 2:b.stage == .camp || b.stage == .bell ? 1:0
            case .clock:
                scene=9;field.stage=b.stage == .name || b.stage == .curtain || b.dial.boat && b.dial.lot.press != nil ? 2:b.stage == .lastSale ? 1:0
            case nil:scene=6;field.stage=3
            }
        }
        if b.hammers {
            let d=b.dial
            if d.stage == .falling || d.stage == .reaching {field.hand=d.price}
            if d.hit != nil {
                field.events=d.stage == .lost ? 2:1
                field.id=8*d.number+(d.pounds ? 4:0)+field.events
            }
        }
        ringing=b.ring>0
        if ringing && b.fork.tubs.indices.contains(b.fork.correct) {
            let p=b.fork.tubs[b.fork.correct].p
            let offset=p-(view.map{xz($0.eye)} ?? s.pos)
            let side=view.map{unit(xz($0.horizontal))} ?? right(dir(s.yaw))
            let d=max(0.1,length(offset)),pan=clamp(dot(side,offset)/d,-0.94,0.94)
            bell=V2(sqrt(1-pan),sqrt(1+pan))*(1.37/(1+0.066*d+0.001*d*d))
        }
    }
}

/// The phone is muffled by the fish box. Keep its plastic rattle direct
/// so the player can find it by ear even at the far end of the shed.
final class QuayBand {
    private var score=TidePrice()
    private var phone=TidePrice.Phone()
    private var mix=PriceBus()
    private var signal=V2.zero
    private var position=V2.zero
    private var low:Float=0,gain:Float=0
    private var tail=V2.zero
    func set(_ next:PriceBus) {
        guard next.active else {mix=next;return}
        if !mix.active || mix.seed != next.seed || abs(mix.beat-next.beat)>4 && abs(mix.beat-next.beat)<508 {
            score=TidePrice(beat:next.beat,scene:next.scene)
            phone=TidePrice.Phone();low=0;gain=0;position = .zero
            tail=signal
        }
        mix=next
        if next.paused {return}
        phone.set(next.ringing,score.beat)
        var field=next.field
        field.ring=phone.beat
        score.set(field)
    }
    @inline(__always) func sample(_ dt:Float,_ noise:Float)->V2 {
        if !mix.active || mix.paused {
            if signal == .zero {return signal}
            signal*=max(0,1-dt*63)
            if abs(signal.x)+abs(signal.y)<1e-7 {signal = .zero}
            return signal
        }
        let music=score.sample(dt,noise,mix.scene)
        let ring=phone.sample(dt,noise)
        low+=(ring.x-low)*min(1,dt*6600)
        position+=(mix.bell-position)*min(1,dt*42)
        gain+=(mix.level-gain)*min(1,dt*17)
        tail*=max(0,1-dt*91)
        if abs(tail.x)+abs(tail.y)<1e-7 {tail = .zero}
        signal=music*gain+position*(0.97*low+0.79*ring.y)+tail
        return signal
    }
}
