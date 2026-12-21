import Foundation
import simd

extension Assemblies {
    // Capture through the very same sample path as the live audio unit.
    // The game never needs to acquire an input device or record the Mac.
    static func acoustics(_ c:Catalog)throws {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/SoundTests")))
        g.fresh()
        var mixes=[[V2]]()
        for ending in Broadcast.allCases {
            var m=Mix()
            m.station=6;m.cut=ending
            let synth=Synth()
            synth.set(m)
            let samples=(0..<48_000).map{_ in synth.sample()}
            guard samples.allSatisfy({$0.x.isFinite && $0.y.isFinite && abs($0.x)<1 && abs($0.y)<1}),
                  samples.contains(where:{abs($0.x-$0.y)>0.004}),
                  !mixes.contains(samples) else {throw GameError.message("After Hours mix")}
            mixes.append(samples)
        }
        print("PASS • After Hours • three distinct, finite stereo broadcasts")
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
        g.state.pos=SteelEnd.release
        g.state.railAge=6.49
        mix.field=SoundField(g,view)
        let horn=mix.field.rail
        let toWest=levels(mix)
        mix.field=SoundField(g,reverse)
        let toEast=levels(mix)
        g.state.railAge=37
        mix.field=SoundField(g,view)
        _=levels(mix)
        let pastTunnel=levels(mix)
        g.state.railAge=71
        mix.field=SoundField(g,view)
        let returning=levels(mix)
        g.state.railAge=nil
        print("Pennine • horn",horn.horn,"left",toWest,"right",toEast,"tunnel",pastTunnel,"return",returning)
        guard horn.horn.x>horn.horn.y*3,toWest.x>toWest.y*2,toEast.y>toEast.x*2,
              pastTunnel.max()<0.00001,returning.max()>0.005 else {
            throw GameError.message("Pennine horn pan, tunnel or return")
        }
        g.state.pos=MeltShop.operate
        g.crane=YardCrane();g.mode = .crane
        var ui=Panels();ui.audio=true;ui.page = .play
        let ambient=levels(Mix(g,ui,view),48000)
        g.crane?.trolley=V2(-7,0);g.crane?.velocity=V2(5.42,0)
        let motor=levels(Mix(g,ui,view),48000)
        ui.page = .pause
        let paused=Mix(g,ui,view)
        _=levels(paused,800)
        guard ambient.min()>0.01,motor.x>motor.y*1.45,motor.x>ambient.x*1.45,paused.held,levels(paused,800).max()==0 else {
            throw GameError.message("Travelling crane, furnace or pause • \(ambient) • \(motor)")
        }
        print("Kelham RMS • idle \(ambient) • trolley left \(motor)")
        mix.field=pair;mix.field.rain=1;mix.engine=1;mix.speed=1;mix.slip=1;mix.pitch=142
        mix.station=4;mix.strain=1;mix.siren=1;mix.horn=1;mix.cue = .crash
        _=levels(mix,144000)
        mix.cue=nil;mix.running=0
        _=levels(mix)
        guard levels(mix).max()<0.00001 && peak<0.99 && peak.isFinite else {throw GameError.message("Audio peak or mute • \(peak)")}
        try checkTakes(c)
        print("PASS • \(samples) stereo street frames • \(Int(approaching.pitch.rounded())) → \(Int(leaving.pitch.rounded())) Hz • peak \(peak)")
        print("RMS • left \(left) • right \(right) • wheel \(wheel.x) • chime \(chime.x) • surf \(water.x) • rain \(rain.x)")
    }
}

extension Assemblies {
    static func checkTakes(_ c:Catalog)throws {
        var measured=0
        func stream(_ mix:Mix,_ length:Int=11800)->[V2] {
            let source=Synth()
            source.set(mix);measured+=length
            return (0..<length).map{_ in source.sample()}
        }
        func level(_ frames:[V2])->V2 {
            let power=frames.reduce(V2.zero){$0+$1*$1}/Float(frames.count)
            return V2(sqrt(power.x),sqrt(power.y))
        }
        func compare(_ first:[V2],_ second:[V2])->Float {level(zip(first,second).map{$0-$1}).max()}
        var acetate=Mix()
        acetate.station=5;acetate.cuts=0
        var bed=stream(acetate,36000)
        for k in 1...3 {
            acetate.cuts=k
            let next=stream(acetate,36000)
            guard level(next).min()>0.01, compare(next,bed)>0.002 else {throw GameError.message("missing vinyl layer \(k)")}
            bed=next
        }
        let broadcast=stream(acetate,710000)
        guard broadcast.allSatisfy({$0.x.isFinite && $0.y.isFinite && abs($0).max()<=0.98}),
              broadcast.contains(where:{abs($0.x-$0.y)>0.02}) else {throw GameError.message("Flip Side stereo clipping")}
        print("PASS • all three record layers and one full 8-bar stereo loop, RMS \(level(broadcast))")
        for walk in c.walks {
            let iron = !walk.close
            var tape=FieldRecorder(c.site(walk.key),walk)
            let original=tape
            var preview=Mix()
            preview.mic=Microphone(tape)
            let off=level(stream(preview))
            guard (iron ? (off.x>2*off.y):(off.y>2*off.x)) && off.min()>0 else {
                throw GameError.message("Headphone direction • \(walk.key) \(off)")
            }
            tape.bearing=iron ? -10:12;tape.gain=iron ? 8:4
            preview.mic=Microphone(tape)
            let on=level(stream(preview))
            guard on.min()>off.max()*3 && on.min()>0.011 else {throw GameError.message("Microphone focus • \(on)")}
            preview.running=0
            guard level(stream(preview)).max()==0 else {throw GameError.message("Muted recorder")}
            func record(_ bearing:Int,_ gain:Int)->FieldTake {
                var t=original;t.bearing=bearing;t.gain=gain;t.start()
                for _ in 0..<181 {t.advance(1/60)}
                return t.take
            }
            // Bracket the actual shaft or belfry on the five-degree dial.
            let aim=tape.aim/FieldRecorder.increment
            let left=record(Int(ceil(aim)),tape.gain)
            let right=record(Int(floor(aim)),tape.gain)
            let low=record(tape.bearing,tape.gain-1),high=record(tape.bearing,tape.gain)
            let takes=[left,right,low,high]
            guard takes.allSatisfy({$0.count>=2 && $0.count<=4}) else {throw GameError.message("Missing clean strikes • \(takes)")}
            func broadcast(_ hits:FieldTake,_ location:Bool=true)->[V2] {
                var mix=Mix()
                mix.station=4
                var notes=RadioCut(kick:0,snare:iron ? 1:0,bass:0,keys:iron ? 0:1)
                notes.field=location;notes.iron=iron ? hits:nil;notes.bronze=iron ? nil:hits
                mix.recording=notes
                return stream(mix)
            }
            let l=level(broadcast(left)),r=level(broadcast(right))
            let a=broadcast(low),b=broadcast(high)
            let ratio=level(b).x/level(a).x
            guard l.x>l.y*1.01 && r.y>r.x*1.01 && (1.13...1.22).contains(ratio) else {
                throw GameError.message("Saved mic level and stereo • \(walk.key) • \(l), \(r), \(ratio)")
            }
            let data=try JSONEncoder().encode(high)
            let restored=try JSONDecoder().decode(FieldTake.self,from:data)
            guard b==broadcast(restored),compare(b,broadcast(high,false))>0.008 else {
                throw GameError.message("Recording must replay after a road book read and differ from the studio kit")
            }
            if !iron {
                guard high.hit(0).hz != high.hit(1).hz && high.hit(Int(high.count)).hz==high.hit(0).hz else {throw GameError.message("Bell notes lost")}
            }
            print("Microphone • \(walk.key) • RMS off \(off) / on \(on) • gain step ×\(ratio) • \(high.count) strikes • \(data.count) bytes")
        }
        print("PASS • \(measured) stereo location frames • aim, gain, pitch, mute and sample-exact restoration")
    }
}
