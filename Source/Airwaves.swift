import Foundation
import simd

struct TapeCut:Codable,Equatable {
    let title:String
    let lines:[AirLine]
    var valid:Bool {
        !title.isEmpty && title.utf8.count<=140 && (1...6).contains(lines.count) &&
        lines.allSatisfy{AirLine.cast.contains($0.voice) && !$0.words.isEmpty && $0.words.utf8.count<=360}
    }
}

struct AirStory:Codable {
    var tape=[TapeCut]()
    var heard=Set<String>()
    var consent:Bool?
    var ending:Broadcast?
    var editions=[Broadcast]()
    var pips=0
    var queue=[AirLine]()
    var remaining:Float=0
    var muted=false
    var nextLine:AirLine? {muted ? nil:queue.first}

    // Journal and playback are separate. Timers stop on a relay board or
    // in the atlas. A cut interrupted by another call can always be read.
    mutating func log(_ title:String,_ lines:[AirLine],playFrom:Int,interrupt:Bool) {
        guard !lines.isEmpty else {return}
        let entry=TapeCut(title:title,lines:lines)
        if tape.last != entry {
            tape.append(entry)
            if tape.count>96 {tape.removeFirst(tape.count-96)}
        }
        if interrupt {stop()}
        if muted || playFrom>=lines.count {return}
        queue+=lines.dropFirst(max(0,playFrom)).prefix(max(0,10-queue.count))
        if remaining<=0 {remaining=queue.first?.seconds ?? 0}
    }
    mutating func stop(){queue.removeAll(keepingCapacity:true);remaining=0}
    mutating func advance(_ dt:Float) {
        guard !queue.isEmpty else {return}
        remaining-=dt
        if remaining<=0 {queue.removeFirst();remaining=queue.first?.seconds ?? 0}
    }
    var valid:Bool {
        tape.count<=96 && tape.allSatisfy(\.valid) && heard.count<=160 &&
        heard.allSatisfy{$0.utf8.count<80} && pips>=0 && pips<=1_000_000 &&
        queue.count<=10 && queue.allSatisfy{AirLine.cast.contains($0.voice) && $0.words.utf8.count<=360} &&
        (0...8).contains(remaining) && (queue.isEmpty == (remaining==0)) &&
        editions.count<=3 && Set(editions).count==editions.count && ending.map{editions.contains($0)} != false
    }
}

extension Run {
    var validStory:Bool {
        if let story {
            guard story.valid,story.ending==nil || done.contains(7) else {return false}
        }
        if let job {
            if let answer=job.reply {
                guard (0...1).contains(answer) || (job.id==7 && answer==2 && liveLine) else {return false}
            }
            if let route=job.plan,!(0...1).contains(route) {return false}
        }
        return true
    }
    var liveHint:String {
        if story?.consent != true {return "Ring Mags on foot at a red phone box. Ask her to speak."}
        if !proof {return "Bring proof from Truro, Sheffield or Belfast."}
        return "Mags is ready. Choose her line in Wick."
    }
}

extension Game {
    var conversation:AirScene? {
        switch mode {
        case .brief(let id):return state.pitch(id)
        case .call:return state.callBoxPitch()
        default:return nil
        }
    }
    func replyBy(_ step:Int) {
        guard let scene=conversation else {return}
        airChoice=(airChoice+step+scene.replies.count)%scene.replies.count
        sound?(.blip)
    }
    func logCut(_ title:String,_ lines:[AirLine],_ start:Int=0,interrupt:Bool=false) {
        if state.story==nil {state.story=AirStory()}
        state.story?.log(title,lines,playFrom:start,interrupt:interrupt)
    }
    func onceOnAir(_ token:String,_ title:String,_ line:@autoclosure ()->AirLine) {
        guard state.story?.heard.contains(token) != true else {return}
        logCut(title,[line()])
        state.story?.heard.insert(token)
    }
    func takeCall() {
        guard case .call=mode else {return}
        let scene=state.callBoxPitch(),part=scene.take(airChoice)
        let live=airChoice==0
        let call=[scene.first,AirLine("jo",part.jo),AirLine("mags",part.answer)]
        logCut("Reverse charge call",call,2,interrupt:true)
        state.story?.consent=live
        say(live ? state.liveHint:"Wick   /   Mags stays off air",5)
        if state.goal?.hasPrefix("call/")==true {state.goal=nil;nav=NavPath()}
        airChoice=0;mode = .street;sound?(.accept)
        emit(live ? "Wick call • line one":"Wick call • line two")
        refresh();store(true)
    }
    func startScene(_ id:Int) {
        guard let attempt=state.job,attempt.id==id else {return}
        let entry=state.pitch(id)
        let selected=entry.replies.indices.contains(airChoice) ? airChoice:0
        let part=entry.take(selected)
        state.job?.reply=selected
        if let target=part.via,let index=attempt.goals.firstIndex(of:target) {
            jobChoice=index
            state.job?.plan=index
            if id==Redway.job {state.job?.film?.routeB=index==1}
        }
        let reply=AirLine("jo",part.jo)
        let answer=AirLine(entry.first.voice,part.answer)
        logCut(attempt.contract.name,[entry.first,reply,answer],1,interrupt:true)
        airChoice=0
    }
    func closeScene(_ attempt:ActiveJob) {
        let answer=attempt.reply ?? 0,id=attempt.id
        let last=state.signOff(attempt,answer)
        logCut(attempt.contract.name+"   /   "+(id==7 ? "On air":"Paid"),last,1,interrupt:true)
        if id==7 {
            let cut=Broadcast(rawValue:answer) ?? .confession
            state.story?.ending=cut
            if state.story?.editions.contains(cut) != true {state.story?.editions.append(cut)}
            if state.station != 0 {state.station=6}
            emit("Hard Shoulder FM • "+cut.title)
        }
    }
    func signedBook() {
        guard let coda=state.story?.ending?.coda else {return}
        logCut("Dunnet Head   /   Postscript",[coda],1)
    }
    func airCheckpoint() {
        guard let j=state.job else {return}
        // Only dispatch on meaningful changes. The keys live in the run,
        // so a manual save between a cue and its answer doesn't repeat it.
        switch j.id {
        case 0 where state.driving:
            onceOnAir("midge","Dead air",AirLine("nel","Hard Shoulder’s our midnight show. A driver offers a free lift. Two pips on the horn means they’re home."))
        case 1 where j.stage==1:
            onceOnAir("voss","Coinage Market",AirLine("finn","Voss cut it himself. Music on the outside, a whole meeting in the gaps. Three bands."))
        case 1 where state.law.level>0 && !state.law.seen:
            onceOnAir("ledger","Borrowed time",AirLine("finn","There’s a light on in the lock-up. Hang back till the patrol stops looking."))
        case 2 where j.stage==1:
            onceOnAir("split","Chalk run",AirLine("kit",j.bonus>0 ? "Forest beam’s lit. You’ve just put a pheasant into the top ten.":"River beam’s lit. Keep it going to the Vale."))
        case 3 where j.bits==1 || j.bits==2:
            onceOnAir("meter","Grid failure",AirLine("nel","There’s the carrier. That low hum. Haven’t been so pleased to hear it since we went to FM."))
        case 4 where j.stage==1:
            onceOnAir("chest","Kelham Works",AirLine("ash","Little key with the orange fob. The big one opens the gents. Don’t ask how I know."))
        case 4 where j.stage==2:
            onceOnAir("kestrel","Hot metal",AirLine("ash","You hear that rattle? Your number plates. Try to bring them all the way to Leeds."))
        case 5 where j.stage==1:
            onceOnAir("pumps","High water",AirLine("sol",j.quality<70 ? "If that’s the generator knocking, take the last bit easy.":"We’ve got dry land by the gate. Bring it the rest of the way on foot."))
        case 6 where j.stage==1:
            onceOnAir("deer","The quiet mile",AirLine("iona","Ease off through Blair. When the herd settles, park up and walk the last few steps."))
        case 7 where j.stage==1:
            onceOnAir("fuse","John o’ Groats",AirLine("nel","Fuse is good. At Brough, turn the dial till the whistling stops. That’ll be us."))
        case 7 where j.stage==2:
            onceOnAir("brough\(j.reply ?? 0)","Brough",AirLine(j.reply==2 ? "mags":j.reply==1 ? "mae":"nel",j.reply==2 ? "Hang on, Jo. I’ve put the good teeth in for the radio.":j.reply==1 ? "Press is standing by. Read the warning at the lighthouse.":"I’ve got the first slip in front of me. Just give me a light when you get there."))
        case 8 where j.stage==1:
            onceOnAir("papers","Press run",AirLine("mae","Drop the bundle at Larne. Make sure you can see the front page when you walk away."))
        case 9 where j.stage==1:
            onceOnAir("valve","Between tides",AirLine("rona","Folk are turning up with binoculars. I should never have said she was forty feet long."))
        case 10 where j.bits&3==3:
            onceOnAir("sounds","Iron and bronze",AirLine("nel","Bring both takes right into the studio. I’ve saved you the chair that goes up and down."))
        case 11 where j.stage>=8:
            onceOnAir("lap","Grid fifteen",AirLine("kit","Through H6 again. If you’ve got time to wave, you’re going too slowly."))
        case 12 where j.flowers?.secure==true:
            onceOnAir("blooms","Petal to the metal",AirLine("maz","Got both straps? Take your corners like there’s a full cup of tea on the dash."))
        case 13 where j.stage==2:
            onceOnAir("buoy","Soundings",AirLine("joss","Bring your log back across. I’ve had to draw a map on a pasty bag."))
        case 14 where j.stage==1:
            onceOnAir("film","The long cut",AirLine("ray","They’re stamping their feet now. Ride back to the courtyard and come up to the projector."))
        case 15 where j.stage==1:
            onceOnAir("bus","Clocking off",AirLine("sal","Don’t pull away till the bell. First one's a passenger. Second one’s me."))
        default:break
        }
    }
    func tickAir(_ dt:Float,_ input:Control) {
        guard mode == .street,!state.atDeck,!state.atScope,!state.atOche,!state.projecting,!flightView,lens==nil else {return}
        if state.story?.queue.isEmpty==false {state.story?.advance(dt)}
        if state.job != nil {airCheckpoint()}
        else if showIntro>0 && state.clock>2.5 && !state.firstCar && state.story==nil && distance_squared(state.pos,catalog.start)<sq(30) {
            onceOnAir("intro","The Lizard",AirLine("nel","Jo? It’s Nel at Tide FM. Get over to that tape by the pub. Someone’s been driving your car in Scotland."))
        }
        if let order=state.blackbird?.order {
            let seq=state.blackbird?.sequence ?? 0
            if order.phase == .scouting {
                onceOnAir("bev\(seq%5)","Blackbird Salvage",AirLine("bev",seq%2==1 ? "I’m buying a particular car. Check the plate. You can bring it back dented if you like being paid less.":"I marked it for you. Leave the one next to it alone. That’s my sister’s."))
            } else if order.phase == .evading {
                onceOnAir("bevHot","Blackbird Salvage",AirLine("bev","You can leave it round a corner and walk away. Come back for it when the street cools off."))
            }
        }
        if let pursuit=state.law.getaway,pursuit.blockWarning>0 {
            onceOnAir("block","Control",AirLine("control","Unit three in position. One lane blocked. Watch for a change of vehicle."))
        }
        if state.driving && state.ride==nil && state.law.level==0 && state.story?.ending != nil && state.station==6 {
            let slot=Int(state.clock/82)%6
            if state.story?.queue.isEmpty==true {
                let line=afterHours(slot)
                onceOnAir("late\(slot)","After hours",line)
            }
        }
        pipGap=max(0,pipGap-dt)
        if input.horn && !pipHeld && state.driving && state.mph<=3 && state.job==nil && state.law.level==0 && state.blackbird?.order==nil {
            if pipGap>0 && hornClock>=0.54 {
                pipGap=0
                if signalLift() {pipHeld=input.horn;return}
                let n=state.story?.pips ?? 0
                let response=[
                    AirLine("nel","Two pips received. That’s one home safe. Who else is still on the road?"),
                    AirLine("mags","Heard you. I can turn the hall light off now."),
                    AirLine("sal","Two back from the late shift. Mind how you go."),
                    AirLine("kit","I’m doing two with my lights. The horn’s in the glove box.")
                ]
                logCut("Home safe",[response[n%response.count]])
                state.story?.pips=min(1_000_000,n+1)
            } else if hornClock>=0.54 {pipGap=2.35}
        }
        pipHeld=input.horn
    }
    private func afterHours(_ index:Int)->AirLine {
        switch index {
        case 0:return state.story?.ending?.coda ?? AirLine("nel","Anyone still up?")
        case 1:return AirLine("sal","Quick one for whoever left a plant on the 24. It’s at the depot and it’s flowered.")
        case 2:return AirLine("sol",state.rain>0.3 ? "It’s raining sideways at Eden. If you pass a wheelie bin, give it room. It’s overtaking.":"First dry night at the pumps. I’ve forgotten how quiet it gets.")
        case 3:return AirLine("finn","A listener asks whether a parking ticket’s a business expense. I’m going to need you to stop ringing me, Jo.")
        case 4:return AirLine("kit","Anyone heading onto the grid? A greyhound’s got loose at H6. Mind you, he’s indicating.")
        default:return AirLine("mae","Correction to our earlier bulletin. It was a reasonably priced sofa and it’s gone.")
        }
    }
}
