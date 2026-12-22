import Foundation
import simd

enum LingTests {
    static func check(_ detail:String,_ condition:Bool)throws {
        if !condition {throw GameError.message("Hold the ling • "+detail)}
    }

    /// Reads only the feedback available to the player. The slower steer is
    /// deliberately late and only 64% of a stick, for testing assistance.
    static func steer(_ cue:Ling.Cue,late:Bool=false)->Float {
        if let side=cue.side,
           cue.phase == .leap || (cue.phase == .warning && cue.urgency>(late ? 0.61:0.46)) {
            return -side.sign*(late ? 0.64:0.97)
        }
        if late {return 0}
        return clamp(-0.79*cue.load-0.84*cue.balance-0.57*cue.velocity,-1,1)
    }

    static func play()throws {
        let dt:Float=1/60
        for assist in [false,true] {
            for seed:UInt32 in [0,1,17,26,46,47,63,99,143,UInt32.max] {
                var round=Ling(seed:seed,assisted:assist),events=[Ling.Event](),sides=[Ling.Side]()
                while round.result==nil && round.time<17 {
                    if let signal=round.step(dt,steer:steer(round.cue,late:assist)) {
                        events.append(signal)
                        if signal == .warning,let side=round.cue.side {sides.append(side)}
                    }
                    try check("live feedback is finite",round.valid && abs(round.cue.balance)<=1.28)
                }
                try check("three readable alternating strikes for seed \(seed)",
                          sides.count==3 && sides[0] != sides[1] && sides[0]==sides[2])
                try check("feedback-only win for seed \(seed)",round.result == .held && abs(round.time-round.duration)<0.0001)
                try check("single outcome and all three safe dodges",events.filter{$0 == .miss}.count==3 &&
                          events.filter{$0 == .held}.count==1 && events.first == .landing)
                try check("terminal input is inert",round.step(dt,steer:1)==nil && round.time==round.duration)
            }
        }

        for seed:UInt32 in [46,47] {
            var idle=Ling(seed:seed),edge=Ling(seed:seed)
            var idleEvents=[Ling.Event](),edgeEvents=[Ling.Event]()
            for _ in 0..<920 {
                if let event=idle.step(dt,steer:0) {idleEvents.append(event)}
                if let event=edge.step(dt,steer:seed.isMultiple(of:2) ? -1:1) {edgeEvents.append(event)}
            }
            try check("the gull steals an unattended fish",idle.result == .lost && idleEvents.contains(.snatched))
            try check("one-sided pressure drops the fish",edge.result == .lost && edgeEvents.contains(.slipped))
            try check("loss animation resolves exactly once",idleEvents.filter{$0 == .lost}.count==1 &&
                      edgeEvents.filter{$0 == .lost}.count==1 && idle.bird.hide && edge.bird.hide)
        }

        var recovery=Ling(seed:47)
        while abs(recovery.balance)<0.71 && recovery.time<3 {
            recovery.step(dt,steer:-1)
        }
        try check("player can approach the lip before releasing input",abs(recovery.balance)>=0.71 && recovery.result==nil)
        let bad=abs(recovery.balance)
        var good=bad
        for _ in 0..<830 {
            recovery.step(dt,steer:steer(recovery.cue))
            good=min(good,abs(recovery.balance))
        }
        try check("a real counter-steer recovers the hold",recovery.result == .held && good<0.21)

        // Save on the tell and half a second into a theft. Both the sound
        // events and the fitted fish/gull positions continue deterministically.
        let encoder=JSONEncoder()
        encoder.outputFormatting=[.sortedKeys]
        let decoder=JSONDecoder()
        for failing in [false,true] {
            var original=Ling(seed:47)
            for _ in 0..<(failing ? 298:214) {
                original.step(dt,steer:failing ? 0:steer(original.cue))
            }
            try check("capture occurs inside the requested beat",original.cue.phase == (failing ? .departure:.warning))
            let data=try encoder.encode(original)
            var restored=try decoder.decode(Ling.self,from:data)
            for n in 0..<900 {
                let steer=failing ? 0:steer(original.cue)
                let a=original.step(dt,steer:steer),b=restored.step(dt,steer:steer)
                if n%11==0 {
                    let left=try encoder.encode(original),right=try encoder.encode(restored)
                    try check("saved posture and input state",left==right &&
                              distance(original.bird.p,restored.bird.p)<0.00001 &&
                              distance(original.fish.p,restored.fish.p)<0.00001)
                }
                try check("resuming duplicates no sound or outcome",a==b)
            }
            try check("resume completes the same story route",original.result == (failing ? .lost:.held))
            if !failing {
                var bad=try JSONSerialization.jsonObject(with:data) as! [String:Any]
                bad["balance"]=57
                let broken=try JSONSerialization.data(withJSONObject:bad)
                try check("invalid saves fail validation",(try? decoder.decode(Ling.self,from:broken))==nil)
            }
        }
        var fresh=Ling(seed:46)
        try check("new attempt is neutral",fresh.time==0 && fresh.balance==0 && fresh.cue.phase == .settling)
        try check("invalid input cannot advance time",fresh.step(.nan,steer:1)==nil && fresh.time==0 &&
                  fresh.step(dt,steer:.infinity)==nil && fresh.time==0)
        print("ling • both starts, assistance, three dodges, counter-steer, theft, slip and deterministic replay")
    }
}
