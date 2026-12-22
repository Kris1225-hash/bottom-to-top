import Foundation
import simd

/// Game-thread connection between the saved desk clock and either audio producer.
struct HallAudioLink {
    private var mutedTicket:UInt64?

    mutating func update(_ g:Game,audible:Bool,at position:(ticket:UInt64,beat:Double)?=nil,offset:Double=0) {
        guard let box=g.state.boxOffice,!box.panel.countDown,let set=g.slipwaySet,
              box.stage == .song || box.stage == .breaktime else {
            mutedTicket=nil
            return
        }
        if !audible {
            mutedTicket=set.ticket
            g.beatSync.clearAudio()
            return
        }
        if mutedTicket==set.ticket {
            mutedTicket=nil
            g.beatSync.clearAudio()
            if box.stage == .song {g.seekSlipwaySet(to:box.panel.beat)}
            else {g.stopSlipwaySet()}
            return
        }
        guard box.stage == .song,let position,position.ticket==set.ticket else {return}
        g.beatSync.observe(beat:position.beat,ticket:position.ticket,offset:offset)
    }
}

/// Position is in beats of the actual record, including the hidden
/// bridge. Only the encore jumps in the score. The saved desk owns the
/// beat so a disconnected audio device never makes this job unwinnable.
extension Game {
    func hallSound(_ flags:Int) {
        guard flags != 0 else {return}
        hallSerial &+= 1;hallBits=flags
    }
    func resetHall() {
        beatSync.reset();hallBits=0;hallSerial &+= 1
        if let b=state.boxOffice,b.stage == .song,!b.panel.countDown,!b.panel.end {
            startSlipwaySet(at:b.panel.beat,channels:b.panel.channels)
        }
    }
    func openGig() {
        guard state.boxOffice != nil,!state.motoring else {return}
        state.pos=Platers.mix;state.yaw=0;state.velocity = .zero;state.lift=0
        state.airborne=0
        boxChange(.check)
        ticketTalk("desk/first",true);ticketTalk("desk/song")
        refresh();store(true)
    }
    func rollSong(_ encore:Bool) {
        boxChange(.song)
        beatSync.reset();stopSlipwaySet()
        state.job?.boxOffice?.panel=HallDesk(encore:encore)
        state.story?.stop()
        hallSound(1)
        emit(encore ? "Slipway   /   encore":"Slipway   /   Just the Wan")
    }
    func punchDesk(_ index:Int) {
        guard var b=state.boxOffice,b.stage == .song,!b.panel.countDown else {return}
        let old=b.panel.channels
        let correct=b.panel.punch(index)
        let changed=b.panel.channels != old
        state.job?.boxOffice?.panel=b.panel
        slipwaySet?.channels=b.panel.channels
        if correct {hallSound(b.panel.combo==3 ? 20:4)}
        else if changed {hallSound(4)}
    }
    func deskButton(_ key:String) {
        guard let b=state.boxOffice else {return}
        let pick=key=="e" || key=="return" || key=="space"
        switch b.stage {
        case .check:
            if pick {rollSong(false)}
        case .song:
            switch key {
            case "left","a":state.job?.boxOffice?.panel.move(-1)
            case "right","d":state.job?.boxOffice?.panel.move(1)
            case "1","2","3","4":punchDesk((Int(key) ?? 1)-1)
            case "e","return","space","up","down","w","s":punchDesk(b.panel.cursor)
            default:break
            }
        case .breaktime:
            if pick && b.age>0.43 {rollSong(b.firstHits>0)}
        case .decision:
            if key=="left" || key=="a" || key=="1" {state.job?.boxOffice?.snapped=true;sound?(.blip)}
            if key=="right" || key=="d" || key=="2" {state.job?.boxOffice?.snapped=false;sound?(.blip)}
            if pick,b.age>0.22,let choice=b.snapped {makeAnnouncement(choice)}
        case .answer:
            if pick && b.age>0.22 {
                if state.story?.queue.isEmpty==false {
                    state.story?.remaining=0.021
                } else {state.job?.boxOffice?.age=100}
            }
        case .pages:if pick {readTicket()}
        default:break
        }
    }
    func breakForEncore(_ panel:HallDesk) {
        guard let b=state.boxOffice else {return}
        // Let the bounded audio transport render through the last score sample
        // even if the simulation reaches the cutoff one buffer earlier.
        beatSync.reset()
        boxChange(.breaktime)
        if !panel.encore {
            if panel.hits<b.needed {
                let line=b.attempts==0 ? "mix/again":b.attempts==1 ? "mix/again/two":"mix/again/three"
                state.job?.boxOffice?.attempts=min(9999,b.attempts+1)
                ticketTalk(line,true)
                if b.attempts>=2 {ticketTalk("mix/mercy")}
                emit("soundcheck again   /   \(panel.hits) of 7")
            } else {
                state.job?.boxOffice?.firstHits=panel.hits
                state.job?.boxOffice?.firstBeat=panel.onBeat
                hallSound(16+64);ticketTalk("mix/pass",true);ticketTalk("encore/brief")
                emit("floor calls for more   /   \(panel.hits) of 7")
            }
        } else {
            hallSound(32);state.story?.stop()
            emit("end of the set   /   \(panel.hits) of 4")
        }
        refresh();store(true)
    }
    func advanceGig(_ dt:Float) {
        guard let b=state.boxOffice else {return}
        switch b.stage {
        case .song:
            var desk=b.panel
            let counting=desk.countDown
            let position:Double
            if let set=slipwaySet,!counting {
                position=beatSync.advance(beat:desk.beat,dt:dt,ticket:set.ticket)
            } else {position=desk.beat+Double(dt)*HallDesk.tempo}
            let (bits,line)=desk.advance(to:position,dt:dt)
            if let line {ticketTalk(line,true)}
            var sound=bits
            if counting && bits&3 != 0 {
                let last=desk.encore ? 287.0 : -1.0
                sound=(bits & ~3) | (desk.beat>=last ? 2:1)
            }
            if !desk.countDown && !desk.end && slipwaySet==nil {
                let start=counting ? (desk.encore ? 288.0:0.0):desk.beat
                startSlipwaySet(at:start,channels:desk.channels)
                if counting {sound |= 8}
            } else {slipwaySet?.channels=desk.channels}
            state.job?.boxOffice?.panel=desk
            if sound != 0 {hallSound(sound)}
            if desk.end {breakForEncore(desk)}
        case .breaktime:
            if !b.panel.encore {
                // A failed first set waits for the player's restart.
                if b.firstHits>0 && b.age>8.91 && boxQuiet {rollSong(true)}
                return
            }
            if b.age<2 || !boxQuiet {return}
            if boxOnce("encore/donnie") {return}
            if boxOnce("encore/after") {return}
            if b.reunion {
                makeAnnouncement(b.prior.loud ?? false)
            } else {
                if boxOnce("choice") {return}
                stopSlipwaySet()
                boxChange(.decision)
                state.job?.boxOffice?.snapped=nil
                store(true)
            }
        case .decision:
            if b.age>=12 {makeAnnouncement(false)}
            else if b.age>6.12 {boxOnce("choice/wait")}
        case .answer:
            guard boxQuiet else {return}
            if !b.reunion {
                let route=b.front==true ? "front":"back"
                if b.loud==true {
                    if boxOnce("loud/"+route) || boxOnce("loud/door") {return}
                } else if boxOnce("quiet/plan") {return}
            }
            if b.age<2.5 {return}
            boxChange(.window);state.yaw=pi
            refresh();store(true)
        default:break
        }
    }
    func makeAnnouncement(_ loud:Bool) {
        guard let b=state.boxOffice else {return}
        state.job?.boxOffice?.loud=loud
        stopSlipwaySet()
        boxChange(.answer)
        if b.reunion {ticketTalk(b.prior.reprise+"/after",true)}
        else if loud {
            hallSound(128);ticketTalk("loud",true)
        } else {
            ticketTalk(b.front==true ? "quiet/front":"quiet/back",true)
        }
        emit(loud ? "118   /   on the microphone":"118   /   gave her the docket")
        store(true)
    }
    func finishBox() {
        guard var j=state.job,let b=j.boxOffice,let loud=b.loud,b.stage == .window else {return}
        var book=b.prior
        book.intro=false;book.met=true
        book.gigs=min(10_000_000,book.gigs+1)
        book.hits=b.score;book.best=max(b.score,book.best);book.loud=loud
        state.hallBook=book;state.slipwayOpen=true;state.station=SlipwayRadio.dial
        j.bonus+=b.score*25+(b.firstBeat+b.panel.onBeat)*10
        state.parked.removeAll{$0.id==Platers.truckID}
        stopSlipwaySet();beatSync.reset()
        complete(j)
        ticketTalk(b.reunion ? b.prior.reprise+"/after":loud ? "ticket/loud":"ticket/quiet",true)
        hallSound(256)
        say("Slipway 98.5 unlocked   /   \(b.score) cues out of 11",6)
        store(true)
    }
}
