import Foundation
import simd

// Each relay plate exposes up, right, down, left as the low four bits.
// Energise by tracing from the input socket through reciprocal edges only.
struct Relay {
    let id:String
    let entry:Int
    let output:Int
    var masks:[Int]
    var selected=4
    var feedback:Float=0
    var turns=0
    static let steps=[SIMD2<Int>(0,-1),SIMD2<Int>(1,0),SIMD2<Int>(0,1),SIMD2<Int>(-1,0)]
    static func turn(_ m:Int,_ count:Int)->Int {
        let shift=(count+4)%4
        return ((m<<shift)|(m>>(4-shift)))&15
    }
    init(_ key:String) {
        id=key
        if id=="gridWest" {
            entry=3;output=5
            masks=[6,9,0,9,10,9,0,9,9]
        } else {
            entry=0;output=8
            masks=[10,5,6,9,10,9,3,5,10]
        }
    }
    mutating func move(_ dx:Int,_ dy:Int) {
        selected=((selected/3+dy+3)%3)*3+((selected%3+dx+3)%3)
    }
    mutating func rotate(_ delta:Int) {
        if masks[selected] != 0 {masks[selected]=Self.turn(masks[selected],delta);turns+=1}
        feedback=0
    }
    var active:Int {
        guard masks[entry]&8 != 0 else {return 0}
        var live=0,stack=[entry]
        while let i=stack.popLast() {
            if live&(1<<i) != 0 {continue}
            live|=1<<i
            for k in 0..<4 where masks[i]&(1<<k) != 0 {
                let next=Self.steps[k] &+ SIMD2<Int>(i%3,i/3)
                if next.x<0 || next.x>=3 || next.y<0 || next.y>=3 {continue}
                let j=next.y*3+next.x
                if masks[j]&(1<<((k+2)%4)) != 0 {stack.append(j)}
            }
        }
        return live
    }
    var complete:Bool {
        let circuit=active
        return masks[output]&2 != 0 && circuit&(1<<output) != 0 && masks.filter{$0 != 0}.count==circuit.nonzeroBitCount
    }
}
extension Game {
    func openRelay(_ id:String) {
        guard state.job?.id==3,state.job?.goals.contains(id)==true,!state.driving else {return}
        guard state.law.level==0 else {say("Clear the patrol before opening the cabinet");return}
        relay=Relay(id);mode = .relay;sound?(.beep)
    }
    func tickRelay(_ dt:Float) {
        guard var j=state.job,relay != nil else {relay=nil;mode = .street;return}
        j.time-=dt;state.job=j
        relay?.feedback-=dt
        if j.time<=0 {relay=nil;mode = .street;fail("Out of time at the relay")}
    }
    func relayInput(_ key:String) {
        guard mode == .relay,var board=relay,var j=state.job else {return}
        switch key {
        case "escape":relay=nil;mode = .street;sound?(.blip);return
        case "w","up":board.move(0,-1)
        case "s","down":board.move(0,1)
        case "a","left":board.move(-1,0)
        case "d","right":board.move(1,0)
        case "e":board.rotate(1)
        case "q":board.rotate(-1)
        case "space","return":
            if board.complete {
                j.bits|=(board.id=="gridWest" ? 1:2)
                j.bonus+=((j.fuses ?? 0)==0 ? 150:0)
                state.job=j;mode = .street;relay=nil;jobChoice=0
                say(j.bits==3 ? "Both relays online • return the meter":"Relay live • one to go")
                emit("reconnected "+board.id+" in \(board.turns) turns");sound?(.scan)
                nav.choice="";refresh();store(true);return
            }
            j.fuses=(j.fuses ?? 0)+1;state.job=j
            if (j.fuses ?? 0)>=3 {
                relay=nil;mode = .street;fail("Three blown fuses");return
            }
            board.feedback=1.9;relay=board;sound?(.wrong);return
        default:return
        }
        relay=board;sound?(.blip)
    }
}
