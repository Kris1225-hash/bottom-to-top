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
        var transmitter=Mix()
        transmitter.station=7
        let radio=Synth()
        radio.set(transmitter)
        let dance=(0..<48_000).map{_ in radio.sample()}
        guard dance.allSatisfy({$0.x.isFinite && $0.y.isFinite && abs($0.x)<0.55 && abs($0.y)<0.55}),
              dance.contains(where:{abs($0.x-$0.y)>0.003}),
              dance.contains(where:{abs($0.y)>0.036}),!mixes.contains(dance) else {
            throw GameError.message("Breakers sound check")
        }
        for hz:Float in [44_100,48_000] {
            var part=Breakers(bar:79),mid:Float=0,seed:UInt32=493
            var level:Float=0
            for i in 0..<Int(hz*3) {
                seed=seed &* 1664525 &+ 1013904223
                let noise=Float(seed>>9)*(1/4194304)-1
                mid+=(noise-mid)*0.137
                let a=part.sample(1/hz,noise,mid)
                guard a.x.isFinite,a.y.isFinite,abs(a.x)+abs(a.y)<0.6 else {throw GameError.message("Breakers peak")}
                if i>Int(2*hz) {level+=abs(a.x)}
            }
            guard level>200 else {throw GameError.message("Breakers went silent at the loop")}
        }
        print("PASS • Breakers • distinct stereo, 80-bar turnaround at 44.1 and 48 kHz")
        for rate:Float in [44_100,48_000] {
            var winch=YardSound(),seed:UInt32=37,highest:Float=0
            var silent=true,on:Float=0,slip:Float=0,drop:Float=0
            for k in 0..<Int(rate*11) {
                let t=Float(k)/rate
                let dt:Float=1/rate
                let winding=t<1.36 || (t>=2.36 && t<4.26) || (t>=5.26 && t<9.35)
                let payout=min(t,1.36)+clamp(t-2.36,0,1.9)+clamp(t-5.26,0,4.09)
                seed=seed &* 1664525 &+ 1013904223
                let sample=winch.sample(dt,Float(seed>>9)*(1/4194304)-1,t<9.35,winding,payout,
                                        t<2.36 ? 0:t<5.26 ? 1:2,t<1.81 ? 0:1)
                guard sample.isFinite else {throw GameError.message("Nonfinite winch")}
                highest=max(highest,abs(sample))
                if t<0.57 {on+=abs(sample)}
                if t>=1.81 && t<2.1 {slip+=abs(sample)}
                if t>=9.30 && t<9.48 {drop+=abs(sample)}
                if t>10.6 && sample != 0 {silent=false}
            }
            guard highest<0.25,on>40,slip>5,drop>5,silent else {
                throw GameError.message("Winch peak \(highest), motor \(on), skid \(slip), stop \(drop), silent \(silent)")
            }
        }
        print("PASS • winch • motor, pawl slip, tray stow and exact silence")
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
        try patrolAcoustics(c)
        try lastPost(c)
        mix.blue.near=BlueField.Patrol(place:V2(0,8),level:1,pan:0.72,bend:1.08,open:1,rush:1,urge:1)
        mix.blue.far=BlueField.Patrol(place:V2(-2,-7),level:1,pan:0.61,bend:0.93,open:1,rush:1,urge:1)
        mix.station=4;mix.strain=1;mix.horn=1;mix.cue = .crash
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

extension Assemblies {
    static func patrolAcoustics(_ c:Catalog)throws {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/PatrolAudioTests")))
        g.automatic=false;g.fresh()
        let place=c.world.place("truron",56,-2.04),p=place.p,f=place.f,r=right(f)
        g.enter(Parked(id:0,p:p,yaw:yawOf(f),model:.hatch,color:Vehicle.hatch.paint))
        g.state.speed=13
        let look=Viewpoint(eye:v3(p),target:v3(p+f)),rear=Viewpoint(eye:v3(p),target:v3(p-f))
        let a=Police(p:p+f*8+r*4,yaw:yawOf(-f),speed:20)
        let b=Police(p:p-f*35-r*2,yaw:yawOf(f),speed:21)
        g.state.law.cops=[a,b]
        let approach=BlueField(g,look),behind=BlueField(g,rear)
        g.state.law.cops=[Police(p:p-f*9+r*3,yaw:yawOf(-f),speed:17)]
        let gone=BlueField(g,look)
        guard approach.near.place==a.p,approach.far.place==b.p,
              approach.near.pan>0.2,behind.near.pan < -0.2,approach.near.bend>1.03,gone.near.bend<0.97 else {
            throw GameError.message("Siren priority, listener pan or pitch")
        }
        for hz in [44100,48000] {
            var synth=BlueNote(),frame=BlueField()
            var high:Float=0,jump:Float=0,previous=V2.zero,energy=V2.zero,tail:Float=0
            let dt:Float=1/Float(hz)
            for i in 0..<(hz*9) {
                if i==hz {frame=approach;frame.far=BlueField.Patrol()}
                if i==hz*3 {frame=approach}
                if i==hz*4 {swap(&frame.near,&frame.far)}
                if i==hz*5 {frame=gone}
                if i==hz*7 {frame=BlueField()}
                let x=synth.sample(dt,frame)
                let sample=V2(x.x-x.y,x.x+x.y)
                guard sample.x.isFinite,sample.y.isFinite else {throw GameError.message("Non-finite patrol sample")}
                high=max(high,abs(sample).max())
                jump=max(jump,abs(sample-previous).max())
                if i>=hz && i<hz*3 {energy+=sample*sample}
                if i<hz || i>hz*8 {tail=max(tail,abs(sample).max())}
                previous=sample
            }
            guard high>0.02,high<0.145,energy.y>energy.x*1.48,jump<0.044,tail<0.00001 else {
                throw GameError.message("Siren at \(hz) • peak \(high), step \(jump), energy \(energy), tail \(tail)")
            }
            print(String(format:"PASS • two moving crews • %d Hz • peak %.4f • max sample step %.5f • right/left RMS %.2f",
                         hz,high,jump,sqrt(energy.y/energy.x)))
        }
    }
}

extension Assemblies {
    static func lastPost(_ c:Catalog)throws {
        let people=[1,5,0,3,2,4]
        var light=SmallLight(start:c.keeper.post,replies:people,driving:true)
        let address=LastPostField(light)
        guard address.count==6,(0..<6).map(address.who)==people,
              LastPostField(nil).clock<0 else {throw GameError.message("Order of answering horns")}
        for hz in [44_100,48_000] {
            let dt:Float=1/Float(hz)
            var synth=LastPost(),field=LastPostField(),peak:Float=0,previous=V2.zero
            var pairs=[Float](repeating:0,count:6),latch=V2.zero,pan=V2.zero
            var biggest:Float=0
            for i in 0..<(hz*13) {
                let t=Float(i)*dt
                if i%(hz/60)==0 {
                    light.age=t
                    field=LastPostField(t<light.end ? light:nil)
                }
                let x=synth.sample(dt,field)
                guard x.x.isFinite && x.y.isFinite else {throw GameError.message("Nonfinite coast reply")}
                let step=abs(x-previous).max()
                biggest=max(biggest,step);peak=max(peak,abs(x).max());previous=x
                if t>=1.4 && t<6.08 {
                    let k=min(5,Int((t-1.4)/0.78))
                    pairs[k]+=length_squared(x)*dt;pan+=x*x*dt
                }
                if abs(t-light.off)<0.145 {latch.x+=length_squared(x)*dt}
                if abs(t-light.on)<0.145 {latch.y+=length_squared(x)*dt}
                if (t<1.32 || (t>light.off+0.54 && t<light.on-0.19) || t>12.33) && abs(x).max()>0.00001 {
                    throw GameError.message("The silent gap in the reply filled up")
                }
            }
            guard peak<0.20,biggest<0.095,pairs.allSatisfy({$0>0.000004}),latch.min()>0.000001,pan.min()>0.00003 else {
                throw GameError.message("Last post • \(hz)Hz, peak \(peak), max step \(biggest), replies \(pairs), switch \(latch)")
            }
            print("answering horns • \(hz) Hz • peak \(peak) • max step \(biggest) • six calls, two switches")
        }
        // The closing exchange must not retune, mute or restart a record.
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/LightAudio")))
        g.fresh();g.automatic=false
        g.enter(Parked(id:0,p:c.keeper.point(0,-13),yaw:0,model:.hatch,color:Vehicle.hatch.paint))
        g.state.station=3
        var ui=Panels()
        ui.page = .play;ui.audio=true
        let before=Mix(g,ui)
        light.age=0.08;g.littleLight=light;g.hornClock=0.47
        let moment=Mix(g,ui)
        g.littleLight=nil
        let after=Mix(g,ui)
        guard before.engine==1,moment.engine==0,moment.horn>0,after.engine==1,
              moment.station==before.station,after.station==moment.station,
              moment.keeper.count==6,moment.field.surf>before.field.surf,
              before.keeper.clock<0,after.keeper.clock<0 else {throw GameError.message("Radio or surf lost under the light")}
    }
}
