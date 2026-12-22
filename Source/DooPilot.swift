/// An input for a normal Doo.step call. Call is a button press, not a hold.
struct DooPilotInput {
    var steer:Float=0
    var pitch:Float=0
    var call=false
}

/// Follow the same captions the player sees. Delays are separate so the
/// demo can let the wingbeat synchronize before showing the call.
struct DooPilot {
    let react:Float
    let waitForBeat:Float
    private var direction = Doo.Cue.watch
    private var last = Doo.Cue.watch
    private var age:Float=0
    private var called=false

    init(react:Float=0.18,waitForBeat:Float=0.62) {
        self.react=react
        self.waitForBeat=waitForBeat
    }

    mutating func input(_ cue:Doo.Cue,_ dt:Float)->DooPilotInput {
        if cue != last {last=cue;age=0}
        age+=dt
        if age>=react {direction=cue}
        if cue == .call {
            let call = !called && age>=waitForBeat
            if call {called=true}
            return DooPilotInput(call:call)
        }
        if cue == .still || cue == .watch {return DooPilotInput()}
        switch direction {
        case .tighten:return DooPilotInput(steer:-1)
        case .widen:return DooPilotInput(steer:1)
        case .climb:return DooPilotInput(pitch:1)
        case .sink:return DooPilotInput(pitch:-1)
        default:return DooPilotInput()
        }
    }
}
