import Foundation
import simd

// Four independent 16-step tracks. A road book carries the notes, not a
// recording or a reference to a sound file. Every set of bits is playable.
struct RadioCut:Codable,Equatable {
    var kick:UInt16=0x1111
    var snare:UInt16=0x1010
    var bass:UInt16=0x4345
    var keys:UInt16=0x88a2
    // Nil on recordings made in the original four-track studio.
    var field:Bool?
    var iron,bronze:FieldTake?
    static let bpm:Float=116
    var active:Int {[kick,snare,bass,keys].filter{$0 != 0}.count}
    subscript(_ row:Int)->UInt16 {
        get {switch row {case 0:return kick;case 1:return snare;case 2:return bass;default:return keys}}
        set {switch row {case 0:kick=newValue;case 1:snare=newValue;case 2:bass=newValue;default:keys=newValue}}
    }
    func has(_ row:Int,_ tick:Int)->Bool {self[row] & (UInt16(1) << (tick & 15)) != 0}
}
struct RadioDesk {
    var room:String
    var notes:RadioCut
    var original:RadioCut
    var paid:Bool
    var commission=false
    var unlocked=false
    var x=0,y=0
    var time:Float=0
    var error=""
    var playhead:Float {(time*(RadioCut.bpm/15)).truncatingRemainder(dividingBy:16)}
    init(_ name:String,_ existing:RadioCut?) {
        room=name
        let seed=existing ?? (name=="Tide FM" ? RadioCut():RadioCut(kick:0x1941,snare:0x1010,bass:0x4521,keys:0x9228))
        notes=seed;original=seed;paid=existing != nil
    }
    static let grid=V2(446,308)
    static let stride=V2(59,72)
    mutating func hover(_ p:V2)->Bool {
        let q=(p-Self.grid)/Self.stride
        guard q.x>=0,q.y>=0,q.x<16,q.y<4 else {return false}
        x=Int(q.x);y=Int(q.y)
        return true
    }
}
extension Game {
    func openDesk(_ site:Site) {
        guard !state.driving,let room=catalog.studio(state.pos),room.id==site.id,
                room.inside(state.pos),room.atDesk(state.pos) else {say("Walk behind the mixing desk");return}
        guard state.law.level==0 else {say("Lose the patrol before going live");return}
        let booking=state.job?.id==10 && state.job?.bits==3 && room.id=="tideStudio"
        guard state.job==nil || booking else {say("Finish the job before recording");return}
        state.velocity = .zero
        var edit=RadioDesk(room.name,state.cut)
        edit.unlocked=state.done.contains(10)
        if booking {
            edit.commission=true
            // Start with a rehearsal pattern. No stored broadcast changes
            // until the player actually puts both field sources on air.
            var session=edit.notes
            session.field=true;session.snare=0x4141;session.keys=0x0204
            session.iron=state.job?.iron;session.bronze=state.job?.bronze
            edit.notes=session;edit.original=session
        }
        desk=edit
        mode = .desk
        emit("studio entered • "+room.name)
    }
    func deskInput(_ key:String) {
        guard mode == .desk,var edit=desk else {return}
        edit.error=""
        switch key {
        case "escape":
            desk=nil;mode = .street;sound?(.blip)
            say("Back to the studio  /  changes discarded")
            return
        case "left","a":edit.x=(edit.x+15)%16
        case "right","d":edit.x=(edit.x+1)%16
        case "up","w":edit.y=(edit.y+3)%4
        case "down","s":edit.y=(edit.y+1)%4
        case "space":edit.notes[edit.y] ^= UInt16(1)<<edit.x
        case "x":edit.notes[edit.y]=0
        case "z":
            guard edit.unlocked && !edit.commission else {return}
            edit.notes.field=edit.notes.field==true ? nil:true
        case "q","e":
            let bits=edit.notes[edit.y]
            edit.notes[edit.y] = key=="q" ? (bits>>1)|(bits<<15):(bits<<1)|(bits>>15)
        case "return":
            if edit.commission && (edit.notes.snare==0 || edit.notes.keys==0) {edit.error="Use both sounds. Keep Iron and Bronze in the mix."}
            else if edit.commission && edit.original.snare==edit.notes.snare && edit.original.keys==edit.notes.keys {edit.error="Change a step on Iron or Bronze."}
            else if edit.notes.active<2 {edit.error="Bring in at least two tracks."}
            else if !edit.paid && edit.notes==edit.original {edit.error="Change a beat to make it yours."}
            else {
                let first=state.cut==nil
                state.cut=edit.notes;state.station=4
                if state.goal==catalog.studio(state.pos)?.id {state.goal=nil;nav.choice=""}
                let booking=edit.commission
                desk=nil;mode = .street
                if booking,var j=state.job {
                    if first {j.bonus+=250}
                    emit("Tide FM • wheel and bells on 95.7 FM")
                    complete(j)
                    return
                }
                if first {state.cash+=250}
                refresh()
                say(first ? "Your mix is on air  /  +£250":"Broadcast updated  /  Your mix",5)
                emit("radio broadcast • "+edit.room);sound?(.success);store(true)
                return
            }
            sound?(.wrong)
        default:return
        }
        desk=edit
    }
}
