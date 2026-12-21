import Foundation
import simd

extension Assemblies {
    // Capture through the very same sample path as the live audio unit.
    // The game never needs to acquire an input device or record the Mac.
    static func acoustics(_ c:Catalog)throws {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/SoundTests")))
        g.fresh()
        let spot=V2(5520,9922)
        g.state.pos=spot;g.state.yaw=0
        let ref=c.world.main.lanes[0]
        func vehicle(_ offset:V2,_ yaw:Float,_ paint:Int=0x1983ab)->Traffic {
            Traffic(ref:ref,s:12,speed:30,wanted:1,p:spot+offset,yaw:yaw,model:.coupe,color:paint,lane:0)
        }
        let view=Viewpoint(eye:V3(0,1,-5),target:V3(0,1,0))
        let reverse=Viewpoint(eye:V3(0,1,5),target:V3(0,1,0))
        g.traffic=[vehicle(V2(0,9),pi)]
        let approaching=SoundField(g,view).near
        g.traffic[0].yaw=0
        let leaving=SoundField(g,view).near
        g.traffic[0].yaw=pi/2
        let crossing=SoundField(g,view).near
        guard approaching.pitch>crossing.pitch && crossing.pitch>leaving.pitch,
              abs(approaching.pitch/leaving.pitch-373.0/313.0)<0.0005,
              crossing.pitch==SoundField(g,reverse).near.pitch else {throw GameError.message("Doppler or camera pitch")}
        g.state.velocity=V2(0,30);g.traffic[0].yaw=0
        guard abs(SoundField(g,view).near.pitch-crossing.pitch)<0.01 else {throw GameError.message("Two-car Doppler")}
        g.state.velocity = .zero
        g.traffic=[vehicle(V2(4,0),0),vehicle(V2(-28,17),pi,0xf4773b),vehicle(V2(1,146),0,0x55ff33)]
        var mix=Mix()
        let pair=SoundField(g,view)
        guard pair.near.key==crossing.key && pair.far.key != 0 && pair.far.key != pair.near.key else {
            throw GameError.message("Passing engine order")
        }
        g.traffic.removeLast(2)
        let source=Synth()
        var samples=0,peak:Float=0
        func levels(_ frame:Mix,_ count:Int=24000)->V2 {
            source.set(frame)
            var energy=V2.zero
            for _ in 0..<count {
                let s=source.sample()
                energy+=s*s;peak=max(peak,abs(s).max())
            }
            samples+=count
            return V2(sqrt(energy.x/Float(count)),sqrt(energy.y/Float(count)))
        }
        mix.field=SoundField(g,view)
        let right=levels(mix)
        mix.field=SoundField(g,reverse)
        let left=levels(mix)
        guard right.y>right.x*4 && left.x>left.y*3 && right.y>0.025 else {
            throw GameError.message("Stereo orbit • \(right) • \(left)")
        }
        g.traffic=[]
        mix.field=SoundField(g,view)
        _=levels(mix)
        guard levels(mix).max()<0.00001 else {throw GameError.message("Engine failed to fade")}
        g.state.pos=c.windingHouse
        mix.field=SoundField(g,view)
        let quiet=levels(mix,9600)
        g.state.clock+=tau/(Catalog.wheelRate*8)+0.01
        mix.field=SoundField(g,view)
        let wheel=levels(mix,9600)
        guard wheel.min()>quiet.max()*2 else {throw GameError.message("Shaft timing")}
        guard c.bells.count==3 else {throw GameError.message("Missing clock towers")}
        g.state.pos=c.bells.last!;g.state.hours=23.999
        mix.field=SoundField(g,view)
        _=levels(mix,360000)
        g.state.hours=0;mix.field=SoundField(g,view)
        let chime=levels(mix,34000)
        guard chime.min()>0.013 else {throw GameError.message("Midnight strike")}
        mix.field=SoundField()
        _=levels(mix)
        mix.field.surf=1
        let water=levels(mix,96000)
        mix.field.surf=0;mix.field.rain=1
        let rain=levels(mix,96000)
        guard water.min()>0.003 && rain.min()>0.004 else {throw GameError.message("Rain or shoreline absent")}
        mix.field=pair;mix.field.rain=1;mix.engine=1;mix.speed=1;mix.slip=1;mix.pitch=142
        mix.station=4;mix.strain=1;mix.siren=1;mix.horn=1;mix.cue = .crash
        _=levels(mix,144000)
        mix.cue=nil;mix.running=0
        _=levels(mix)
        guard levels(mix).max()<0.00001 && peak<0.99 && peak.isFinite else {throw GameError.message("Audio peak or mute • \(peak)")}
        print("PASS • \(samples) stereo street frames • \(Int(approaching.pitch.rounded())) → \(Int(leaving.pitch.rounded())) Hz • peak \(peak)")
        print("RMS • left \(left) • right \(right) • wheel \(wheel.x) • chime \(chime.x) • surf \(water.x) • rain \(rain.x)")
    }
}
