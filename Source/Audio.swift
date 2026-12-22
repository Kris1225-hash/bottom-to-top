import Foundation
import AVFoundation
import simd

extension RotorField {
    // Match the sirens. The listener is in the world at Jo's head, with
    // left and right set by the camera including high or banked views.
    init(_ game:Game,_ view:Viewpoint?) {
        self.init()
        guard let k=game.observer,game.passage==nil else {return}
        let s=game.state,forward=s.direction,across=right(forward)
        let offset=view?.seat?.model.eye ?? V3(0,1.56,0)
        let at=s.pos+forward*offset.z+across*offset.x
        let listener=game.catalog.contactY(at)+offset.y
        let delta=k.base+up*2.84-v3(at,listener)
        let d=length(delta)
        guard d<420 else {return}
        let aim=unit(delta)
        let velocity=s.driving ? forward*s.speed+across*s.slide:s.velocity
        let rate=dot(k.velocity-v3(velocity),aim)
        let clear=game.catalog.clearSight(xz(k.base),at,k.base.y+2.84,listener,aerial:true)
        let overhead=sat(pow(38/max(24,d),0.8))
        let fade=ease(0,0.85,k.age)*(1-ease(330,420,d))*(1-ease(10,15,k.leaving ?? 0))
        gain=overhead*fade*(clear ? 1:0.42)
        range=clear ? d:max(230,d)
        pan=dot(aim,view?.horizontal ?? v3(across))*(view?.seat==nil ? 0.9:0.66)
        bend=clamp(343/(343+rate),0.86,1.16)
        load=k.load
    }
}

let stations=["Radio off","Tide FM  /  97.4","Moorland  /  103.2","Relay  /  88.6","Your mix  /  95.7","Flip Side  /  91.8","After Hours  /  89.1","Breakers  /  105.8","Control  /  Police band",SlipwayRadio.label,"Key Money  /  100.2"]
extension PierField {
    init(_ g:Game,_ view:Viewpoint?) {
        self.init()
        let s=g.state,b=s.penny,room=g.change
        serial=room.serial
        if s.car?.id==PennyBank.van,b?.money==true {
            // The sound comes from behind Jo's shoulder in the parcel van.
            gain=0.94;load=room.foley
            pan=dot(view?.horizontal ?? v3(right(s.direction)),v3(-s.direction))*0.55
            return
        }
        let position=s.pos
        guard distance_squared(position,PennyBank.centre)<sq(26) else {return}
        let inShop=PennyBank.inside(position)
        let call=b?.stage == .telephone && (b?.waited ?? 0)>1.51
        let nearCoat=b?.hand==nil
        let origin=nearCoat ? PennyBank.meet:call ? PennyBank.phone:PennyBank.play
        let offset=origin-position,metres=length(offset)
        let coverage=1-ease(1.4,inShop ? 9.5:23,metres)
        gain=inShop ? 0.71+0.29*coverage:coverage*(nearCoat || (b?.waited ?? 5)<1.47 ? 1:0.53)
        if metres>0.08 {pan=dot(v3(offset/metres),view?.horizontal ?? v3(right(s.direction)))*ease(0.25,2.1,metres)}
        event=room.event;spread=room.coinX;count=room.count
        let sea=room.bank
        power=room.current ? 1:0
        hand=room.entry == .hand
        moving=room.entry != nil && (b?.stage == .cabinet || b?.playing==true) && (hand ? sea.crankEngaged:room.current)
        wheel=sea.phase
        phone=call ? 1:0
        if (s.pennyBook?.paid ?? 0)==0 && b?.lockedOut != true && b?.stage != .keys {
            let toss=1-ease(0.12,1.55,b?.waited ?? 4)
            let near=1-ease(1.5,4.7,metres)
            if b?.stage == .cabinet && b?.hand != nil && s.job?.reply==1 {coat=toss}
            else if nearCoat {coat=near*(0.11+0.13*max(0,sin(s.clock*1.88)))}
            else if b?.stage == .telephone {coat=toss*0.62}
        }
    }
}

extension Encore.Field {
    init(_ g:Game,_ view:Viewpoint?,audible:Bool) {
        self.init()
        id=g.hallSerial;events=g.hallBits
        guard audible else {return}
        let s=g.state
        let inside=Platers.inside(s.pos)
        let door=Platers.at(0,8.51)
        let outside=1-ease(1,15,length(door-s.pos))
        guard inside || outside>0 else {return}
        let towards=Platers.at(0,Platers.stageZ)-s.pos
        let across=view?.horizontal ?? v3(right(s.direction))
        let pan=dot(v3(unit(towards)),across)*ease(0.6,3,length(towards))
        audience=inside ? 0.96 : outside*0.32
        stage=V2(0.96,pan)
        if let box=s.boxOffice {
            let panel=box.panel
            let counting=panel.countDown ? (panel.encore ? 288.0:0.0):0
            beat=Float(panel.beat-counting)
            energy=panel.energy
            playing=box.stage == .song && !panel.countDown && !panel.end
        }
    }
}

/// A value-only snapshot of the radio scheduler. The audio callback owns
/// the synth and never has to look in a road book or wait for the game.
struct SlipwayDeck {
    let scene:UInt,revision:UInt32
    let beat:Double,gain:Float
    let parked:Bool
    init(_ show:SlipwayStory,_ scene:UInt,_ paused:Bool) {
        self.scene=scene;revision=show.restart
        beat=Double(show.playhead)*BeatSync.beatsPerSecond
        parked=paused || show.recordGain<=0
        gain=parked ? 0:show.recordGain
    }
}

struct Mix {
    var running:Float=1
    var engine:Float=0
    var pitch:Float=65
    var strain:Float=0
    var cabin:Float=0
    var sweep:Float=0
    var rain:Float=0
    var gear:Int=0
    var resonance:Float=0.38
    var speed:Float=0
    var wind:Float=0
    var blue=BlueField()
    var rotor=RotorField()
    var gull=GullMic()
    var pier=PierField()
    var quay=Quayside.Field()
    var mill=MillField()
    var scanner=SquelchField()
    var keeper=LastPostField()
    var slip:Float=0
    var step:Float=0
    var freewheel:Float=0
    var projector:Float=0
    var horn:Float=0
    var station:Int=0
    var slipwaySet:SlipwaySet?
    var slipwayEnd:Double?
    var deck:SlipwayDeck?
    var hall=Encore.Field()
    var fob=Plip.Field()
    var folio=Folio.Field()
    var tram=Turntable.Field()
    var recording=RadioCut()
    var cut:Broadcast = .confession
    var call=0
    var vinyl:Float=1
    var cuts=3
    var cueBand:Int = -1
    var monitoring=false
    var yard=false,winching=false
    var cable:Float=0,locks=0,misses=0
    var listener=ListeningMix()
    var held=false
    var field=SoundField()
    var mic:Microphone?
    var price=PriceBus()
    var pilot=PilotSound.Field()
    var keyScene=6
    var keyGain:Float=0
    var cue:Sound?
    init(){}
    init(_ g:Game,_ ui:Panels,_ view:Viewpoint?=nil) {
        let s=g.state
        if ui.audio {field=SoundField(g,view)}
        let moving=ui.page == .play && g.mode == .street
        fob=Plip.Field(g,view,ui.audio && moving && g.passage==nil)
        if let t=s.tow,t.step == .lower,moving {
            yard=true;winching = !t.latched
            cable=t.payout;locks=t.locks;misses=t.misses
        }
        running=ui.audio ? (moving ? 1:0.32):0
        engine=s.driving ? 1:0
        speed=sat(abs(s.speed)/52)
        if ui.audio && (moving || g.passage != nil) {gull=GullMic(g,view)}
        let motor=MotorReading(s)
        pitch=motor.firing
        gear=motor.selection
        resonance=0.17+(s.car?.model.tone ?? 1)*0.23
        if let seat=view?.seat,moving {
            cabin=1
            sweep=seat.phase
            rain=seat.active ? seat.wet:0
        }
        strain=sat(abs(g.pitch)*17+speed*0.24)
        if ui.audio && moving {blue=BlueField(g,view);rotor=RotorField(g,view)}
        wind=((s.pos.y<500 || s.pos.y>34500 ? 0.67:0.28)+s.rain*0.31)*g.biscuitWindGain
        let rustle=g.paperNoise
        folio.id=rustle.id;folio.events=rustle.events
        if moving && ui.audio && rustle.chippyUntil>s.clock {
            folio.level=0.84;folio.roof=0.92;folio.grease=1;folio.hatch=V2(0.875,0.213)
        }
        if moving && ui.audio,let sheet=g.reader {
            folio.level=sheet.closing==nil ? 0.91:0
            folio.roof=g.catalog.paperPlaces.first(where:{$0.id==sheet.source})?.kind == .kiosk ? 0.65:0
            folio.hatch=V2(0.84,-0.18)
            folio.board=V2(0.91,0.26)
            folio.page=(sheet.turns%8+8)%8;folio.pages=8
            folio.letter=rustle.letter;folio.square=rustle.square
            folio.rain=s.rain;folio.wind=wind
            folio.damp=s.wet*0.74;folio.grease=s.hotChips ? 0.82:0.03
        }
        slip=g.drift
        step=s.motoring ? 0:length(s.velocity)
        if s.cycling {freewheel=abs(s.speed)*(1-sat((s.bike?.effort ?? 0)*1.76))}
        let dial=s.station==SlipwayRadio.dial && !s.canTuneSlipway ? 0:s.station
        station=ui.page == .title ? 1:dial
        if s.station==PoliceBand.dial {
            let receive=ui.audio && moving && ui.showHUD && g.receiverOpen
            scanner=SquelchField(tuned:receive,serial:g.band.serial,unit:g.band.caller,active:receive && g.dispatchLine != nil)
        }
        cut=s.story?.ending ?? .confession
        if moving,let line=s.story?.nextLine,ui.showHUD {
            if let unit=line.radioUnit,line.validUnit {
                let queue=s.story?.queue.count ?? 0
                scanner=SquelchField(tuned:ui.audio,serial:-(8*queue+1+unit),unit:unit,active:true)
                station=0
            } else {call=1+(AirLine.cast.firstIndex(of:line.voice) ?? 0)*512+line.words.utf8.count}
        }
        if moving && ui.audio {
            pier=PierField(g,view)
            quay=Quayside.Field(g,view)
            if PennyBank.inside(s.pos) || s.atBank {station=0;wind*=0.08}
        } else {pier.serial=g.change.serial;quay.id=g.loft.serial}
        if let lamp=s.show,moving {station=0;projector=lamp.started ? lamp.speed:0}
        recording=s.cut ?? RadioCut()
        held=ui.page != .play && (g.desk != nil || g.recorder != nil || g.relay != nil || g.crane != nil)
        if let tape=g.recorder {
            mic=Microphone(tape)
            running=ui.audio ? 1:0
            station=0;wind=0;engine=0;step=0;horn=0;slip=0
        } else if let edit=g.desk {
            monitoring=true;station=4;recording=edit.notes
            running=ui.audio ? 1:0
            wind=0;engine=0;step=0
        } else if MeltShop.inside(s.pos) {
            wind*=0.05;station=0
            if g.crane != nil {running=ui.audio ? 1:0;engine=0;step=0;slip=0}
        } else if g.catalog.studio(s.pos)?.inside(s.pos)==true {
            wind*=0.08
        }
        horn=moving && !s.cycling && g.hornClock>0.21 ? 1:0
        if let helm=s.helm {
            let power=sat(abs(s.speed)/21.5)
            engine=1;gear=0;speed=power
            pitch=41+helm.revs*41+power*113
            strain=0.17+0.64*helm.revs;resonance=0.53
            wind=0.71+power*0.34;step=0;slip=0
        }
        if SoundWatch.inside(s.pos) {wind*=0.12}
        if Coinage.inside(s.pos) && !s.driving {
            station=5;wind*=0.045
            if let disc=s.pressing,disc.onDeck {
                held=ui.page != .play
                cuts=disc.hits
                cueBand=disc.selection
                vinyl=0.64+0.32*disc.drop
            } else {
                let metres=distance(Trader.recordfair.origin,s.pos)
                vinyl=0.58*(1-ease(2,12,metres))
            }
        }
        if s.sounds != nil && moving {
            listener=ListeningMix(s,view.map{xz($0.horizontal)} ?? right(s.direction))
            if s.atScope || s.sounds?.reading==true {station=0}
        }
        if moving,let moment=g.littleLight {
            engine=0;speed=0;wind=2.32;step=0;slip=0
            // Keep the record spinning, including the player's own track.
            // Duck the programme downstream without changing its station.
            if ui.audio {
                keeper=LastPostField(moment)
                field.near=PassingCar();field.far=PassingCar();field.surf=2.67
            }
        }
        if let car=s.car,g.passage==nil {
            // Track the combustion sound from the actual pedal and gearbox.
            // A camera orbit changes the exhaust/intake mix, never the RPM.
            let side=view.map {dot(unit(xz($0.eye)-s.pos),s.direction)} ?? -1
            let hood:Float=cabin>0 ? 0.5:sat(0.5+side*0.5)
            let cairn=car.model == .cairn
            let parked=cairn && (s.quietCairn || ui.page != .play || !ui.audio)
            if parked {engine=0}
            let pull=parked ? 0:g.throttle
            let drag=parked ? 0:(1-ease(0.04,0.21,pull))*ease(3,14,abs(s.speed))
            mill=MillField(model:car.model.rawValue,gear:gear,rpm:motor.rpm,limit:motor.limit,
                           throttle:pull,coast:drag,speed:abs(s.speed),gain:engine,hood:hood)
            if cairn && cabin==0,let view {
                mill.placeCairn(s.pos-xz(view.eye),unit(xz(view.horizontal)))
            }
        }
        if let trip=g.passage {
            engine=1;wind=0.92;pitch=39;strain=0.72;step=0;slip=0;speed=0.27
            running=ui.audio ? 0.92:0;horn=trip.elapsed<0.79 ? 1:0
        }
        if var set=g.slipwaySet,ui.page != .title,!s.motoring,s.ride==nil {
            set.paused=set.paused || !moving || !ui.audio
            slipwaySet=set
            scanner.tuned=false
            if let box=s.boxOffice,box.stage == .song || box.stage == .breaktime {
                slipwayEnd=box.panel.target
            }
        }
        if let b=s.sale,ui.page != .title {
            price=PriceBus(b,s,view,call != 0,moving && ui.audio)
            station=0;scanner.tuned=false
            if SaleRoom.inside(s.pos) {wind*=0.13}
            if b.stage == .darkness {wind=0;step=0}
        }
        if station==ComfortZone.dial {
            if let d=s.demo {
                if s.law.level>0 {keyScene=s.law.seen || s.law.cold<0.9 ? 3:4}
                else {
                    switch d.stage {
                    case .mugs:keyScene=0
                    case .approach,.inspect:keyScene=1
                    case .descent:keyScene=d.silent ? 4:2
                    case .getaway:keyScene=2
                    case .choice,.settle:keyScene=5
                    }
                }
            }
            if moving && ui.audio {
                keyGain = (call==0 ? 0.81:0.59)*(s.quietCairn ? 0.67:1)
            }
        }
        if dial==SlipwayRadio.dial,let station=s.story?.slipway {
            deck=SlipwayDeck(station,g.sceneNumber,!moving)
        }
        if let p=s.morning,moving && ui.audio && s.job==nil && s.sale==nil && !s.aboard {
            pilot=PilotSound.Field(g,p,view)
            if !s.motoring && (!p.openedHUD || p.f>=39 && p.bus.exists && s.station==0) {station=1}
        }
        hall=Encore.Field(g,view,audible:ui.audio && ui.page == .play)
        tram=Turntable.Field(g,view,active:moving && ui.audio)
        if s.boxOffice?.onStage==true && Platers.inside(s.pos) {station=0;wind*=0.12}
    }
}

struct SlipwayPosition {
    let ticket:UInt64
    let beat:Double
    let stems:V4
    var paused=false
    var boundaryTime:Double?
}
// All oscillators and sequences are original. The capture path uses the same mixer as AVAudioEngine.
final class Synth {
    var mix=Mix()
    var sampleRate:Float=48000
    var gain:Float=0,engine:Float=0,rev:Float=54,wind:Float=0
    var motorPhase:Float=0,lfo:Float=0
    private var response=BlueNote()
    private var flight=Rotor()
    private var combustion=Mill()
    private var seabird=GullCall()
    private var arcade=PierSound()
    private var docks=Quayside()
    private var openMic:Float=0
    private var scanner=Squelch()
    private var backChannel=BackChannel()
    private var replies=LastPost()
    private var programme:Float=1,hornGain:Float=0
    var pace:Float=0,radio:Float=0,station=0
    var pawl:Float=0,shuttle:Float=0,flywheel:Float=0
    var seed:UInt32=9439
    var low:Float=0,mid:Float=0
    var beat:Float=0,bass:Float=0,pad:Float=0,fifth:Float=0,arp:Float=0
    private var groove=Groove()
    private var inside=CabinSound()
    private var street=StreetSound()
    private var monitor=Headphones()
    private var receiver=SeaTone()
    private var single=MarketSingle()
    private var afterHours=AfterHours()
    private var breakers=Breakers()
    private let band=QuayBand()
    private var pilot=PilotSound()
    private var money=KeyMoney()
    private var keyLevel:Float=0
    private var lastMoney=V2.zero
    private(set) var slipwayRadio=Clyde()
    private var recordTail=V2.zero
    private var liveSlipway=Clyde()
    private var liveTicket:UInt64?
    private var liveLevel:Float=0,liveTail:Float=0
    private var liveLast=V2.zero
    private var liveEnded=false
    private var audience=Encore()
    private var gadget=Plip()
    private var newspaper=Folio()
    private var foundry=Turntable()
    private var afterBand:Encore.Field?
    private var heardHallID=0
    private var winch=YardSound()
    private var link=RadioLink()
    var cueTime:Float=99,cue=Sound.blip
    var cuePhase:Float=0,beepPhase:Float=0
    let scales:[[Float]]=[[110,87.307,130.813,98],[82.407,110,97.999,73.416],[73.416,92.499,82.407,110]]
    let arpSeq:[Float]=[2,3,4,4.756828,3,4,6,5.33936,2,2.378414,4,3,6,4.756828,4,3]
    let melodies:[Float]=[1,1.1892,1.4983,2,2.3784,2,1.4983,1.3348]
    func set(_ m:Mix){
        if m.station==ComfortZone.dial && station != m.station {
            money=KeyMoney(scene:m.keyScene)
            keyLevel=0
        }
        if m.station==7 && station != 7 {breakers=Breakers()}
        if m.station==SlipwayRadio.dial {
            let change=station != m.station || m.deck?.scene != mix.deck?.scene ||
                m.deck?.revision != mix.deck?.revision
            // The record is allowed to free-run. Seek on a load, retune,
            // edit or a gap long enough to have lost the transport.
            let slipped=m.deck.map{!$0.parked && abs($0.beat-slipwayRadio.beat)>1.25} ?? false
            if change || slipped {
                slipwayRadio=Clyde(beat:m.deck?.beat ?? 0,channels:7)
                radio=0;recordTail = .zero
            }
        }
        if let set=m.slipwaySet,set.ticket != liveTicket {
            liveSlipway=Clyde(beat:set.startBeat,channels:set.channels)
            liveTicket=set.ticket
            liveLevel=0;liveTail=0;liveLast = .zero
            liveEnded=m.slipwayEnd.map{set.startBeat >= $0} ?? false
            afterBand=nil
        } else if m.slipwaySet==nil {
            liveLevel=0;liveTail=0;liveLast = .zero
            afterBand=nil
        }
        if m.station==6 && (station != 6 || m.cut != mix.cut) {afterHours=AfterHours()}
        link.set(m.call)
        if m.station==4 && (station != 4 || m.monitoring != mix.monitoring) {groove=Groove()}
        inside.set(m)
        gadget.set(m.fob)
        newspaper.set(m.folio)
        street.set(m.field)
        monitor.set(m.mic)
        docks.set(m.quay)
        setAudience(m)
        foundry.set(m.tram)
        band.set(m.price)
        pilot.set(m.pilot)
        mix=m
        if let note=m.cue {cue=note;cueTime=0;cuePhase=0}
        if station != m.station {station=m.station;radio=0;beat=0}
    }
    var slipwayPosition:SlipwayPosition? {
        guard let set=mix.slipwaySet else {return nil}
        let beat=liveEnded ? (mix.slipwayEnd ?? liveSlipway.beat):liveSlipway.beat
        let paused=set.paused || mix.held
        return SlipwayPosition(ticket:set.ticket,beat:beat,stems:paused || liveEnded ? .zero:liveSlipway.stems,
                               paused:paused)
    }
    private func setAudience(_ m:Mix) {
        var field=m.hall
        if m.slipwayEnd != nil,let set=m.slipwaySet,!set.paused,!liveEnded,field.audience>0 {
            if !field.playing && field.events&(16|32|64) != 0 {afterBand=field}
            field.playing=true;field.beat=Float(liveSlipway.beat)
            if afterBand != nil {
                // Preserve the last delivered id while the end event waits for the band.
                field.id=heardHallID
                field.events=0
            }
        } else {
            afterBand=nil
            if liveEnded && m.slipwayEnd != nil {field.playing=false}
        }
        audience.set(field);heardHallID=field.id
    }
    private func endLiveSet(_ limit:Double) {
        liveEnded=true
        var field=afterBand ?? mix.hall
        afterBand=nil
        field.playing=false;field.beat=Float(limit)
        audience.set(field);heardHallID=field.id
    }
    @inline(__always) private func concert(_ set:SlipwaySet,_ dt:Float,_ noise:Float,_ mid:Float)->V2 {
        if liveEnded {return .zero}
        if set.paused {
            // Briefly release the last sample without moving the transport.
            liveLevel=0
            liveTail=max(0,liveTail-dt*250)
            return liveLast*liveTail
        }
        liveLevel=min(1,liveLevel+dt*125)
        liveTail=1
        let before=liveSlipway.beat
        if let end=mix.slipwayEnd,before>=end {endLiveSet(end);return .zero}
        // Ease the final ~4 ms into silence without rendering from the next bar.
        let tail=mix.slipwayEnd.map {Float(min(1,max(0,($0-before)/(BeatSync.beatsPerSecond*0.004))))} ?? 1
        liveLast=liveSlipway.sample(dt,noise,mid,set.channels&7)*(liveLevel*tail)
        if let end=mix.slipwayEnd,liveSlipway.beat>=end || liveSlipway.beat<before {endLiveSet(end)}
        return liveLast
    }
    @inline(__always) func wave(_ phase:inout Float,_ hz:Float)->Float {
        phase+=hz/sampleRate
        if phase>=1 {phase-=1}
        return sin(tau*phase)
    }
    private var last=V2.zero
    private var presence:Float=1
    @inline(__always) func sample()->V2 {
        if mix.held {presence=max(0,presence-0.005);return last*presence}
        presence=min(1,presence+0.005)
        let dt:Float=1/sampleRate
        gain+=(mix.running-gain)*0.001
        rev+=(mix.pitch-rev)*0.002
        let diesel:Float=mix.mill.gain>0 ? 0:mix.engine
        engine+=(diesel-engine)*0.00068
        wind+=(mix.wind-wind)*0.0002
        seed=seed &* 1664525 &+ 1013904223
        let noise=Float(seed>>9)*(1/4194304)-1
        low+=(noise-low)*0.019;mid+=(noise-mid)*0.137
        let modulation=wave(&lfo,0.723)
        var a=low*(0.057*wind+mix.speed*0.18)+mid*mix.speed*0.036
        if engine>0.001 {
            let fundamental=wave(&motorPhase,rev*(1+low*0.017))
            let harmonic=sin(tau*(motorPhase*2+fundamental*0.07))*mix.resonance+sin(tau*motorPhase*3)*0.18
            a+=(fundamental+harmonic+0.38*low)*engine*(0.038+mix.strain*0.039)
        }
        if mix.engine>0 {
            a+=mix.slip*(mid-noise*0.2)*0.17
        } else if mix.freewheel>0.38 {
            // A short spring tick at each of the hub's 24 ratchet teeth.
            pawl+=mix.freewheel*dt*(24/(tau*Bicycle.radius))
            pawl-=floor(pawl)
            a+=sat(mix.freewheel*0.37)*exp(-pawl*29)*(0.059*mid+0.034*noise)
        } else if mix.step>0.1 {
            pace+=mix.step*dt*0.63
            if pace>1 {pace-=1}
            a+=low*exp(-pace*20)*0.49
        }
        if mix.projector>0 {
            shuttle+=dt*mix.projector
            shuttle-=floor(shuttle)
            let impact=exp(-shuttle*27)+0.44*exp(-abs(shuttle-0.56)*37)
            let motor=wave(&flywheel,mix.projector*5.84)
            a+=impact*(0.041*noise+0.079*mid+0.046*motor)+motor*0.0102
        }
        let siren=response.sample(dt,mix.blue)
        hornGain+=(mix.horn-hornGain)*(mix.horn>0 ? 0.012:0.004)
        if hornGain>0.00001 {a+=hornGain*(0.108*wave(&beepPhase,335)+0.047*sin(beepPhase*tau*1.25))}
        let patrol=V2(siren.x-siren.y,siren.x+siren.y)+flight.sample(dt,mix.rotor)
        let exterior=street.next(mix.field,dt)+patrol+docks.sample(dt,noise,mid)
        let world=exterior+combustion.sample(dt,mix.mill)+seabird.sample(dt,mix.gull)+arcade.sample(dt,mix.pier)
        let yardBed=foundry.sample(dt,noise,mid)
        let fob=gadget.split(dt,noise,mid)
        let roadside=inside.filter(a,world+yardBed+fob.lowHalf,dt,noise,mid,low)
        a=0
        if cueTime<1.7 {
            cueTime+=dt
            let t=cueTime
            switch cue {
            case .airDoor:
                let air=ease(0,0.041,t)*(1-ease(0.123,0.47,t))
                a+=(0.088*mid+0.034*noise)*air
                if t>0.415 {a+=(0.19*low+0.107*sin(tau*t*85))*exp(-(t-0.415)*33)}
            case .fare:
                let f=t<0.073 ? Float(934):1248
                a+=0.074*wave(&cuePhase,f)*ease(0,0.009,t)*(1-ease(0.124,0.168,t))
            case .guardBell:
                let ring=sin(tau*843*t)+0.34*sin(tau*2097*t)+0.18*sin(tau*3237*t)
                a+=0.13*ring*exp(-6*t)+0.084*noise*exp(-t*252)
            case .cycleBell:
                for u:Float in [t,t-0.094] where u>=0 {
                    a+=noise*0.049*exp(-u*231)
                    let chime=sin(u*tau*1243)+0.33*sin(u*tau*1801)+0.14*sin(u*tau*3239)
                    a+=0.093*exp(-u*6.3)*chime
                }
            case .dart:
                let air=max(0,1-abs(t-0.051)*16)
                a+=(0.127*mid+0.017*noise)*air*air
            case .boardHit:
                let cork=0.26*low+0.078*mid+0.151*sin(tau*t*154)
                a+=cork*exp(-t*42)+(0.13*noise+0.047*sin(tau*t*953))*exp(-t*149)
            case .lampDrop:
                // The steel mast rings twice, once at the bumper and again
                // as the unpowered head strikes the road at the hinge stop.
                a+=(low*0.70+noise*0.174)*exp(-t*10.5)
                let bent=sin(tau*t*(346-64*t))+0.3*sin(tau*808*t)
                a+=bent*0.071*exp(-3.98*t)
                if t<0.17 {
                    let arcs=max(0,sin(tau*t*53+2*sin(tau*t*21)))
                    a+=noise*arcs*0.18*exp(-8*t)
                }
                let u=t-LampFall.drop
                if u>=0 {
                    let metal=sin(tau*u*173)+0.63*sin(tau*u*432)+0.48*sin(tau*u*1311)
                    a+=metal*exp(-8.2*u)*0.086+(0.23*noise+0.44*low)*exp(-32*u)
                    if u>0.231 {a+=(noise*0.075+metal*0.049)*exp(-27*(u-0.231))}
                }
            case .crash:a+=(low*0.78+noise*0.155)*exp(-t*9.7)
            case .couple,.uncouple:
                let down=cue == .couple
                let body=wave(&cuePhase,down ? 86:115)
                let ring=0.058*sin(tau*t*427)+0.024*sin(tau*t*736)
                let strike=0.16*noise+0.47*low+0.12*body
                a+=strike*exp(-t*40)+ring*exp(-t*(down ? 8:14))
            case .latch:
                // Spring clicks, followed by the quieter tongue release.
                a+=(mid*0.38+noise*0.067+0.065*sin(t*tau*1691))*exp(-t*129)
                let u=max(0,t-0.051)
                if u>0 {a+=(0.33*low+0.047*noise+0.038*sin(u*tau*703))*exp(-u*91)}
            case .door,.vanDoor:
                let large=cue == .vanDoor
                let panel=wave(&cuePhase,(large ? 82:116)-min(24,t*151))
                a+=(low*0.7+0.134*panel+0.058*mid)*exp(-t*(large ? 17:25))
                a+=(0.079*noise+0.076*sin(t*tau*673))*exp(-t*106)
                if t>0.028 {
                    let u=t-0.028
                    a+=(0.071*mid+0.031*sin(u*tau*408))*exp(-u*44)
                }
            case .wrong:a+=0.094*wave(&cuePhase,t<0.16 ? 248:185)*exp(-t*4)
            case .accept,.pickup,.success,.scan:
                let n=min(7,Int(t*11))
                let freq:Float=cue == .success ? 392:cue == .scan ? 523.25:329.63
                let notes=cue == .success ? 6:3
                if n<notes {
                    let env=exp(-(t*11-Float(n))*2.65)
                    a+=0.099*wave(&cuePhase,freq*melodies[n])*env
                }
            default:a+=0.04*wave(&cuePhase,660)*exp(-t*24)
            }
        }
        // Mix the radio and interface sounds downstream of the closed
        // windows, preserving the recorded stereo field.
        var stereo:Float=0
        var tune=V2.zero
        if let set=mix.slipwaySet {
            let pair=concert(set,dt,noise,mid)
            a+=pair.x;stereo=pair.y
        } else if station==SlipwayRadio.dial {
            if mix.deck?.parked==true {
                // A short tail on the old stereo sample avoids a hard edge
                // without turning the record under a long spoken break.
                recordTail*=max(0,1-1190*dt)
                radio=0
            } else {
                let target=mix.deck?.gain ?? 1
                radio+=(target-radio)*min(1,(target<radio ? 58:13)*dt)
                recordTail=slipwayRadio.sample(dt,noise,mid,7)*radio
            }
            a+=recordTail.x
            stereo=recordTail.y
        } else if station==7 {
            radio+=(1-radio)*0.00025
            let pair=breakers.sample(dt,noise,mid)
            a+=pair.x*radio
            stereo=pair.y*radio
        } else if station==6 {
            radio+=(1-radio)*0.00025
            let pair=afterHours.sample(mix.cut,dt,noise,mid)
            a+=pair.x*radio
            stereo=pair.y*radio
        } else if station==5 {
            radio+=(mix.vinyl-radio)*0.0007
            let pair=single.sample(dt,noise,mid,mix.cuts,mix.cueBand)
            a+=pair.x*radio
            stereo=pair.y*radio
        } else if station==4 {
            radio+=(1-radio)*0.00055
            let pair=groove.sample(mix.recording,sampleRate,noise,mid)
            a+=pair.x*radio
            stereo=pair.y*radio
        } else if station>0 && station<=3 {
            radio+=(1-radio)*0.00022
            let bpm:Float=station==1 ? 111:station==2 ? 87:132
            beat+=dt*bpm/60
            if beat>=32 {beat-=32}
            let beatI=Int(beat),u=beat-Float(beatI)
            let root=scales[station-1][(beatI/4)%4]
            let lowNote=wave(&bass,root*(beatI%4==3 && u>0.5 ? 0.75:0.5))
            let chord=wave(&pad,root)+wave(&fifth,root*1.498307)
            let div=(station==3 ? Float(4):2)
            let k=Int(beat*div)
            let arpeggio=wave(&arp,root*arpSeq[k%16])
            let attack=beat*div-Float(k)
            let tail=exp(-attack*3.6)*min(1,attack*26)
            let hat=noise*exp(-attack*19)*0.021
            let kick=sin(310*u+8*(1-exp(-33*u)))*exp(-u*8)*0.105
            let snare=(beatI%2==1 ? mid*exp(-u*12)*0.13:0)
            let lead=arpeggio*tail*(station==2 ? 0.04:0.066)
            let rhythm=(station==2 ? 0.47:1)*(kick+snare+hat)
            let mono=radio*(lowNote*0.064+chord*0.020+lead+rhythm)
            let side=radio*(0.012*modulation*chord+lead*0.24)
            if station==1 {tune=V2(mono-side,mono+side)} else {a+=mono;stereo=side}
        }
        a+=winch.sample(dt,noise,mix.yard,mix.winching,mix.cable,mix.locks,mix.misses)
        a+=link.sample(dt,noise)
        let m=mix.scanner
        var local=m
        if m.unit>=4 {local.tuned=false}
        let air=scanner.sample(dt,local)+backChannel.sample(dt,m)
        // Make room for the two short key clicks. Keep a little tyre and
        // engine noise under the call. Let it return between exchanges.
        let thistle=m.unit==3 || m.unit==5 || m.unit==6
        let active=m.tuned && m.active && m.serial != 0
        let depth:Float=active ? (thistle ? 0.47:0.24):0
        openMic+=(depth-openMic)*min(1,dt*(depth>openMic ? 146:5.7))
        let ping=receiver.sample(mix.listener,dt)+air*(thistle ? 2.02:1.42)
        let listening=mix.keeper.clock>=0
        programme+=((listening ? 0:1)-programme)*(listening ? 0.00032:0.000166)
        let answer=replies.sample(dt,mix.keeper)
        // Only restart on a retune. Moving between the booth, the car
        // and a pursuit changes the orchestration on the same pulse.
        if station==ComfortZone.dial {
            keyLevel+=(mix.keyGain-keyLevel)*min(1,dt*(mix.keyGain>keyLevel ? 12:28))
            if mix.keyGain>0 || keyLevel>0.0001 {
                lastMoney=money.sample(dt,noise,mix.keyScene)*keyLevel
            } else {lastMoney = .zero}
        } else if lastMoney != .zero {
            lastMoney*=max(0,1-dt*74)
            if abs(lastMoney.x)+abs(lastMoney.y)<1e-7 {lastMoney = .zero}
        }
        let wide=(V2(a-stereo,a+stereo)+lastMoney+band.sample(dt,noise))*programme+answer
        let page=newspaper.sample(dt,noise,mid)
        let speaker=pilot.sample(dt,noise,mid,tune*programme,station==1 ? beat:-1)
        let foreground=wide+audience.sample(dt,noise,mid)+fob.highHalf+page+speaker
        last=(foreground+roadside*(1-openMic)+monitor.next(dt,noise)+ping)*gain
        return last*presence
    }
}
final class AudioBus {
    private let engine=AVAudioEngine()
    private var source:AVAudioSourceNode?
    private let synth=Synth()
    private var pending=Mix()
    private var livePosition:SlipwayPosition?
    private var guardLock=NSLock()
    private var okay=false
    func begin()throws {
        let format=AVAudioFormat(standardFormatWithSampleRate:48000,channels:2)!
        let node=AVAudioSourceNode(format:format){[weak self] _,_,count,list in
            guard let self else{return noErr}
            if self.guardLock.try() {
                self.livePosition=self.synth.slipwayPosition
                self.livePosition?.boundaryTime=ProcessInfo.processInfo.systemUptime
                self.synth.set(self.pending)
                self.pending.cue=nil
                self.guardLock.unlock()
            }
            let buffers=UnsafeMutableAudioBufferListPointer(list)
            let left=buffers[0].mData!.assumingMemoryBound(to:Float.self)
            let right=buffers[1].mData!.assumingMemoryBound(to:Float.self)
            for i in 0..<Int(count){
                let sample=self.synth.sample()
                left[i]=sample.x;right[i]=sample.y
            }
            return noErr
        }
        source=node;engine.attach(node)
        engine.connect(node,to:engine.mainMixerNode,format:format)
        try engine.start()
        okay=true
    }
    func notify(_ cue:Sound) {guardLock.lock();pending.cue=cue;guardLock.unlock()}
    func update(_ g:Game,_ ui:Panels,_ view:Viewpoint) {
        guard okay else {return}
        var m=Mix(g,ui,view)
        guardLock.lock();m.cue=pending.cue;pending=m;guardLock.unlock()
    }
    /// Latest completed audio buffer. A new start or seek invalidates the previous position.
    func slipwayPosition()->SlipwayPosition? {
        guard okay,guardLock.try() else {return nil}
        defer {guardLock.unlock()}
        guard let position=livePosition,position.ticket==pending.slipwaySet?.ticket else {return nil}
        return position
    }
    func end(){engine.stop();okay=false}
}

// A sample-clocked instrument for the two radio desks. The same pattern
// drives the preview and car receiver. Keep the callback allocation free.
struct Groove {
    private var head:Double=0
    private var previous = -1
    private var age=V4(repeating:5)
    private var kick:Float=0,bass:Float=0,key:Float=0
    private var low:Float=55,high:Float=330,pan:Float=0
    private var chorus:Float=0
    private var found=LocationInstrument()
    private var live=false
    private var ironIndex=0,bellIndex=0
    private var ironLevel:Float=1,bellLevel:Float=1,ironPan:Float = -0.12
    static let roots:[Float]=[110,87.307,130.813,97.999,110,146.832,130.813,97.999]
    static let notes:[Float]=[2,2.378414,3,4,4.756828,4,3,2.378414,2,3,4,6,5.33936,4,3,2.378414]
    mutating func sample(_ tape:RadioCut,_ rate:Float,_ noise:Float,_ filtered:Float)->V2 {
        let dt=1/rate
        let tick=Int(head)
        if (tape.field==true) != live {
            live=tape.field==true;found=LocationInstrument()
            ironIndex=0;bellIndex=0;ironLevel=1;bellLevel=1;ironPan = -0.12
        }
        if previous != tick {
            let slot=tick & 15,bar=(tick>>4)&7
            previous=tick
            let root=Self.roots[bar]
            if tape.has(0,slot) {age.x=0;kick=0}
            if tape.has(1,slot) {
                age.y=0
                if live {
                    if let hit=tape.iron?.hit(ironIndex) {
                        ironLevel=hit.volume;ironPan=hit.pan;ironIndex &+= 1
                    }
                    found.iron()
                }
            }
            if tape.has(2,slot) {
                age.z=0;low=root*(slot==14 || slot==7 ? 0.74915:0.5)
            }
            if tape.has(3,slot) {
                age.w=0;high=root*Self.notes[(slot+bar*3)&15]
                pan=(slot&2)==0 ? 0.28:-0.28
                if live {
                    if let hit=tape.bronze?.hit(bellIndex) {
                        bellLevel=hit.volume;pan=hit.pan;bellIndex &+= 1
                        found.bronze(hit.hz)
                    } else {found.bronze(high)}
                }
            }
        }
        head+=Double(RadioCut.bpm/15)/Double(rate)
        if head>=128 {head-=128}
        age+=dt
        kick+=(48+119*exp(-age.x*55))*dt
        bass+=low*dt;key+=high*dt;chorus+=high*1.498307*dt
        if bass>=1 {bass-=1}
        if key>=1 {key-=1}
        if chorus>=1 {chorus-=1}
        let thump=sin(kick*tau)*exp(-age.x*13)*0.212
        let clap=((noise-filtered)*0.081+sin(age.y*1115)*0.047)*exp(-age.y*15)
        let bassTone=sin(bass*tau)+0.21*sin(bass*tau*2)+0.14*sin(bass*tau*3)
        let sub=bassTone*min(age.z*172,1)*exp(-age.z*6.4)*0.111
        let pluck=(sin(key*tau)+sin(chorus*tau)*0.51)*min(age.w*220,1)*exp(-age.w*6.8)*0.071
        let bright=(noise-filtered)*exp(-age.w*74)*0.034
        let hat=(noise-filtered)*exp(-age.z*99)*0.022
        if live {
            let source=found.next(dt)
            let iron=source.x*0.136*ironLevel,bronze=source.y*0.091*bellLevel
            return V2(thump+iron+sub+bronze+hat,bronze*pan+iron*ironPan-hat*0.25)
        }
        return V2(thump+clap+sub+pluck+bright+hat,(pluck+bright)*pan+clap*0.093-hat*0.25)
    }
}

// Interior perspective and wiper sound use only fixed-size state on the
// audio thread. The controls update at game rate, smoothly interpolated
// at sample rate to avoid clicks when changing views and pausing.
struct CabinSound {
    private var door=V2.zero
    private var panel:Float=0,target:Float=0
    private var direction:Float=0,sweep:Float=0
    private var rain:Float=0,shower:Float=0
    private var thud:Float=0,slap:Float=0
    private var gear=0
    private var previous:Float=0
    mutating func set(_ m:Mix) {
        if m.gear != gear && gear != 0 && m.gear != 0 && m.cabin>0 {thud=1}
        gear=m.gear
        target=m.cabin
        shower=m.rain
        if m.rain>0 && rain>0.004 && previous != m.sweep {
            let delta=m.sweep-previous
            let edge=(previous-0.5)*(m.sweep-0.5)
            if (delta>0 && delta<0.11 && edge<=0) || delta < -0.89 {slap=1}
        }
        previous=m.sweep
        direction=sin(m.sweep*tau)
    }
    @inline(__always) mutating func filter(_ motor:Float,_ street:V2,_ dt:Float,_ noise:Float,_ mid:Float,_ low:Float)->V2 {
        let outside=street+V2(repeating:motor)
        if target==0 && panel<0.0001 {panel=0;door=outside;thud=0;slap=0;rain=0;return outside}
        panel+=(target-panel)*(dt*24)
        door+=(outside-door)*(dt*7300)
        sweep+=(direction-sweep)*(dt*88)
        rain+=(shower-rain)*(dt*18)
        thud*=1-dt*32
        slap*=1-dt*45
        let body=door*0.58+outside*0.154
        let change=thud*(low*0.33+mid*0.024)
        let stroke=(mid*0.061+low*0.117)*abs(sweep)
        let blade=(stroke+slap*(mid*0.083+low*0.18))*rain
        let patter=rain*(noise-mid)*0.0032
        let close=body+V2(1.1,0.9)*change+V2(1.08-sweep*0.23,0.81+sweep*0.23)*blade+V2(repeating:patter)
        return outside+(close-outside)*panel
    }
}

// "Time on loan" at 100 bpm. One bar of three beats for every turn of the
// record. The three recovered cuts add the bass, tines and off-beat chops.
// Keep the phases and envelopes live as the needle moves between grooves.
private struct MarketSingle {
    private static let roots:[Float]=[110,110,130.813,130.813,87.307,87.307,97.999,82.407]
    private static let tune:[Float]=[
        329.63,0,392,440,0,293.66, 261.63,0,220,0,0,261.63,
        392,0,329.63,493.88,0,523.25, 392,0,0,329.63,0,293.66,
        261.63,0,220,293.66,0,329.63, 261.63,0,174.61,0,0,261.63,
        246.94,293.66,0,392,369.99,293.66, 329.63,0,246.94,207.65,0,220]
    private var time:Float=0
    private var bass:Float=0,piano:Float=0,third:Float=0,fifth:Float=0
    private var layers=V3.zero
    private var glint:Float=0
    mutating func sample(_ dt:Float,_ noise:Float,_ mid:Float,_ cuts:Int,_ select:Int)->V2 {
        time+=dt*(5/Float(3))
        if time>=24 {time-=24}
        let index=Int(time),bar=index/3,beat=index%3
        let i=Int(time*2),t=time-Float(index),s=time*2-Float(i)
        let pitch=Self.roots[bar]
        let hz=Self.tune[i]
        let flutter=1+0.0028*sin(time*(tau/3))
        bass+=dt*pitch*(beat==2 && t>0.48 ? 0.75:0.5)*flutter
        piano+=dt*max(162,hz)*flutter
        third+=dt*pitch*(bar<=1 ? 2.3784:2.51984)*flutter
        fifth+=dt*pitch*2.99661*flutter
        bass-=floor(bass);piano-=floor(piano);third-=floor(third);fifth-=floor(fifth)
        for k in 0..<3 {
            let weight:Float=k<cuts ? 1:select==k ? 0.51:0.05
            layers[k]+=(weight-layers[k])*0.00058
        }
        let thump=sin(t*169+9*(1-exp(-27*t)))*exp(-t*9)*(beat==0 ? 0.14:0.051)
        let brush=mid*(beat==1 ? 0.24:0.068)*exp(-t*13)
        let tick=noise*exp(-26*s)*(i%2==0 ? 0.018:0.032)
        let dub=layers.x*(sin(tau*bass)+0.20*sin(2*tau*bass))*0.114*min(1,t*32)*exp(-t*1.35)
        let hammer=exp(-s*3.8)*min(1,s*48)
        let tine=sin(tau*piano+0.76*hammer*sin(3*tau*piano))+sin(2*tau*piano)*0.23
        let line=layers.y*hammer*tine*(hz==0 ? 0:0.100)
        let stab=layers.z*hammer*(i%2==1 ? 0.052:0.013)
        let l=sin(tau*third)*stab,r=sin(tau*fifth)*stab
        glint+=(noise-glint)*0.085
        let hiss=(noise-glint)*0.0021+(noise>0.99954 ? 0.047:0)
        let width=(l-r)*0.68+line*0.21*sin(tau*time/12)+tick*0.29
        return V2(thump+brush+tick+dub+line+l+r+hiss,width)
    }
}

extension PilotSound.Field {
    init(_ g:Game,_ p:Morning,_ view:Viewpoint?) {
        self.init()
        let s=g.state
        ear=p.cut ? view.map{xz($0.eye)} ?? s.pos:s.pos
        across=view.map{unit(xz($0.horizontal))} ?? right(s.direction)
        let near=p.cut || distance_squared(ear,PipCar.bay)<sq(95)
        level=near ? 1:0
        cabin=(p.title && (3..<5.4).contains(p.clock)) || view?.seat != nil ? 1:0
        if s.car?.id==p.midge {car=s.pos}
        else if let m=s.parked.first(where:{$0.id==p.midge}) {car=m.p}
        lady=p.taken ? car:Morning.stand
        lens=Morning.lens;ladder=Morning.ladder;her=ladder;radio=ladder
        pour=1-ease(1.38,1.68,p.f)
        rock=(1-p.support)*(1-ease(5.71,6.41,p.f))
        hum=ease(4.99,5.48,p.clock)*(1-ease(1.38,1.68,p.f))
        title=ease(7.47,7.97,p.clock)*(p.woke==nil ? 1:1-ease(0,1.25,p.elapsed))
        record=1-ease(24.36,25.82,p.f)*(1-ease(38.42,39.32,p.f))
        talk=p.caption==nil ? 0:1
        if p.f>6.4 {
            her=lerp(Morning.ladder,Morning.lens,ease(6.41,10.8,p.f))
            her=lerp(her,PipMarch.start,ease(20.87,26,p.f))
        }
        if p.f>=PipMarch.begin,let path=g.pipWalk {
            let scene=p.march.frame(on:path,takingLady:!p.taken)
            her=xz(scene.feet.p);radio=xz(scene.radio.p);feet=scene.footfalls
        }
        if let road=g.pipRoad {
            bus=p.bus.pose(on:road).p
            if p.bus.boardAge>1.35 {her=bus;radio=bus}
            aboard=ease(4.23,5.38,p.bus.boardAge)
            if !p.bus.exists {level=0}
        }
        if p.openedHUD && s.motoring {level*=1-ease(12,76,distance(ear,PipCar.bay))}
        if p.clock-p.sfxAt<0.119 {events=p.sfx;id=p.sfxID}
        else {id=p.sfxID}
    }
}
