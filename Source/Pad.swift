import GameController
import simd

// A frame snapshot keeps analogue readings separate from one-shot menu
// actions. No pairing request, controller discovery or input synthesis.
enum PadButton:CaseIterable {
    case south,east,west,north,up,down,left,right,l1,r1,l3,r3,menu,view,touch
}
enum PadContext {case street,menu,tapes,help,atlas,album,photo,survey,relay,desk,field,crane,workshop,dialog,turntable,darts,harbour,paper,rack}
struct PadSample {
    var kind="Gamepad"
    var sony:Bool {kind=="DualSense" || kind=="DualShock 4"}
    var active:Bool {
        !held.isEmpty || max(throttle,reverse)>0.1 || max(length_squared(left),length_squared(right)) > 0.21*0.21
    }
    var left=V2.zero,right=V2.zero
    var throttle:Float=0,reverse:Float=0
    var held=Set<PadButton>()
    static func read()->PadSample? {
        guard let pad=GCController.current?.extendedGamepad ?? GCController.controllers().first(where:{$0.extendedGamepad != nil})?.extendedGamepad else {return nil}
        var frame=PadSample()
        if pad is GCDualSenseGamepad {frame.kind="DualSense"}
        else if pad is GCDualShockGamepad {frame.kind="DualShock 4"}
        frame.left=V2(pad.leftThumbstick.xAxis.value,pad.leftThumbstick.yAxis.value)
        frame.right=V2(pad.rightThumbstick.xAxis.value,pad.rightThumbstick.yAxis.value)
        frame.throttle=pad.rightTrigger.value
        frame.reverse=pad.leftTrigger.value
        func sample(_ key:PadButton,_ input:GCControllerButtonInput?) {
            if input?.isPressed == true {frame.held.insert(key)}
        }
        sample(.south,pad.buttonA);sample(.east,pad.buttonB)
        sample(.west,pad.buttonX);sample(.north,pad.buttonY)
        sample(.l1,pad.leftShoulder);sample(.r1,pad.rightShoulder)
        sample(.l3,pad.leftThumbstickButton);sample(.r3,pad.rightThumbstickButton)
        sample(.menu,pad.buttonMenu);sample(.view,pad.buttonOptions)
        if let ds=pad as? GCDualSenseGamepad {sample(.touch,ds.touchpadButton)}
        if let ds=pad as? GCDualShockGamepad {sample(.touch,ds.touchpadButton)}
        sample(.up,pad.dpad.up);sample(.down,pad.dpad.down)
        sample(.left,pad.dpad.left);sample(.right,pad.dpad.right)
        return frame
    }
}
struct PadInput {
    var left=V2.zero,right=V2.zero
    var gas:Float=0
    var run=false,brake=false,horn=false,rear=false,sprint=false
    var press:String?
}
struct PadRouter {
    private var previous=Set<PadButton>()
    private var last:PadContext?
    // A held input must not leak out of a menu. Each button, stick and
    // trigger returns to service independently, including on reconnect.
    private var latched=Set<PadButton>()
    private var steering=V2.zero
    private var accelerator:Float=0,reverse:Float=0
    private static func trigger(_ sample:Float,_ saved:inout Float)->Float {
        if saved>0 {
            // A trigger with a high resting point can still be squeezed.
            saved=min(saved,sample)
            if sample<0.035 || (saved<0.14 && sample>saved+0.16) {saved=0}
            else {return 0}
        }
        return sample
    }
    private var needsCentre=false
    private var heldDirection:PadButton?
    private var repeating:PadButton?
    private var repeatIn:Float=0
    static func stick(_ raw:V2)->V2 {
        let magnitude=length(raw)
        if magnitude<0.145 {return .zero}
        let extent=sat((magnitude-0.145)/0.855)
        return unit(raw)*(extent*(0.73+0.27*extent))
    }
    mutating func decode(_ pad:PadSample?,_ context:PadContext,_ dt:Float)->PadInput {
        guard var pad else {self=PadRouter();return PadInput()}
        var output=PadInput()
        let changed=context != last
        // A list accepts the D-pad or one stick direction, with hysteresis
        // and the same repeat clock. Walk into a call with the stick held
        // and the first reply stays selected until the stick returns.
        let list=context == .menu || context == .tapes || context == .dialog || context == .rack ||
                 context == .workshop || context == .relay || context == .album
        if changed {needsCentre=true;heldDirection=nil}
        if list {
            let p=pad.left,travel=abs(p).max()
            if travel<0.36 {heldDirection=nil;needsCentre=false}
            let arrows:Set<PadButton>=[.left,.right,.up,.down]
            if pad.held.isDisjoint(with:arrows) && !needsCentre {
                if travel>0.62 {
                    heldDirection=abs(p.y)>=abs(p.x) ? (p.y>0 ? .up:.down):(p.x>0 ? .right:.left)
                }
                if let k=heldDirection {pad.held.insert(k)}
            } else if !pad.held.isDisjoint(with:arrows) {heldDirection=nil}
        }
        var fresh=pad.held.subtracting(previous)
        previous=pad.held
        last=context
        output.left=Self.stick(pad.left)
        output.right=Self.stick(pad.right)
        let difference=pad.throttle-pad.reverse
        output.gas=abs(difference)<0.035 ? 0:clamp(difference,-1,1)
        if changed {
            repeating=nil
            latched=pad.held
            steering=output.left == .zero ? .zero:pad.left
            accelerator=pad.throttle>=0.035 ? pad.throttle:0
            reverse=pad.reverse>=0.035 ? pad.reverse:0
        }
        if context == .street {
            latched.formIntersection(pad.held)
            let held=pad.held.subtracting(latched)
            fresh.subtract(latched)
            if steering != .zero {
                // Moving away from a drifting centre also counts as fresh input.
                if output.left == .zero || distance(pad.left,steering)>0.32 {steering = .zero}
                else {output.left = .zero}
            }
            let gas=Self.trigger(pad.throttle,&accelerator)-Self.trigger(pad.reverse,&reverse)
            output.gas=abs(gas)<0.035 ? 0:clamp(gas,-1,1)
            output.brake=held.contains(.west)
            output.horn=held.contains(.l1) || held.contains(.l3)
            output.rear=held.contains(.east)
            output.sprint=held.contains(.r1)
            output.run=output.sprint || output.gas>0.56
            if fresh.contains(.menu) {output.press="escape"}
            else if !fresh.isDisjoint(with:[.up,.touch]) {output.press=held.contains(.r1) ? "j":"m"}
            else if fresh.contains(.south) {output.press="e"}
            else if fresh.contains(.north) {output.press="f"}
            else if fresh.contains(.west) {output.press="space"}
            else if fresh.contains(.right) {output.press="g"}
            else if fresh.contains(.down) {output.press="c"}
            else if fresh.contains(.left) {output.press="t"}
            else if !fresh.isDisjoint(with:[.view,.r3]) {output.press="p"}
            return output
        }
        if context == .darts || context == .harbour {
            output.run=pad.held.contains(.r1)
            let x:Float=(pad.held.contains(.right) ? 1:0)-(pad.held.contains(.left) ? 1:0)
            let y:Float=(pad.held.contains(.up) ? 1:0)-(pad.held.contains(.down) ? 1:0)
            if x != 0 || y != 0 {output.left=V2(x,y)}
        }
        if fresh.contains(.menu) && (context == .darts || context == .harbour || context == .desk || context == .relay || context == .field || context == .crane || context == .turntable || context == .rack || context == .paper || context == .survey) {
            output.press="pause";return output
        }
        // Back wins if two buttons land in the same display interval.
        if !fresh.isDisjoint(with:[.menu,.east]) {output.press="escape";return output}
        if fresh.contains(.south) {output.press=context == .desk ? "space":"return";return output}
        switch context {
        case .album:
            if fresh.contains(.north) {output.press="p"}
            else if fresh.contains(.l1) {output.press="left"}
            else if fresh.contains(.r1) {output.press="right"}
            else if fresh.contains(.west) {output.press="j"}
            else if !fresh.isDisjoint(with:[.touch,.view]) {output.press="m"}
        case .atlas:
            if fresh.contains(.l3) {output.press="o"}
            else if !fresh.isDisjoint(with:[.touch,.view]) {output.press="m"}
            else if fresh.contains(.r3) {output.press="g"}
            else if fresh.contains(.west) {output.press="j"}
            else if fresh.contains(.north) {output.press="space"}
            else if fresh.contains(.l1) {output.press="-"}
            else if fresh.contains(.r1) {output.press="="}
        case .photo:
            if fresh.contains(.up) {output.press="t"}
            else if fresh.contains(.down) {output.press="r"}
            else if fresh.contains(.west) {output.press="h"}
            else if fresh.contains(.north) {output.press="0"}
            return output
        case .crane:
            var d=V2.zero
            if pad.held.contains(.left) {d.x-=1}
            if pad.held.contains(.right) {d.x+=1}
            if pad.held.contains(.down) {d.y-=1}
            if pad.held.contains(.up) {d.y+=1}
            if d != .zero {output.left=unit(d)*0.37}
            return output
        case .survey:
            if fresh.contains(.north) {output.press="0"}
            return output
        case .field:break
        case .desk:
            if fresh.contains(.r3) {output.press="z"}
            else if fresh.contains(.north) {output.press="return"}
            else if fresh.contains(.west) {output.press="x"}
            else if fresh.contains(.l1) {output.press="q"}
            else if fresh.contains(.r1) {output.press="e"}
        case .relay:
            if fresh.contains(.l1) {output.press="q"}
            else if fresh.contains(.r1) {output.press="e"}
        case .workshop:
            if fresh.contains(.west) {output.press="u"}
            else if fresh.contains(.north) {output.press="y"}
            else if fresh.contains(.r1) {output.press="c"}
            else if fresh.contains(.l1) {output.press="backcam"}
        case .help:
            if fresh.contains(.west) {output.press="tab"}
            else if fresh.contains(.north) {output.press="f8"}
            return output
        case .harbour:
            if fresh.contains(.north) {output.press="f"}
            else if fresh.contains(.west) {output.press="b"}
            else if fresh.contains(.l1) {output.press="g"}
            return output
        case .darts:
            if !fresh.isDisjoint(with:[.left,.up]) {output.press="left"}
            else if !fresh.isDisjoint(with:[.right,.down]) {output.press="right"}
            else if fresh.contains(.north) {output.press="f"}
            else if fresh.contains(.west) {output.press="r"}
            return output
        case .paper:
            if fresh.contains(.l1) {output.press="["}
            else if fresh.contains(.r1) {output.press="]"}
            else if fresh.contains(.west) {output.press="erase"}
            else if fresh.contains(.north) {output.press="hint"}
            else if fresh.contains(.l3) {output.press="check"}
            else if fresh.contains(.r3) {output.press="switch"}
            else if !fresh.isDisjoint(with:[.touch,.view]) {output.press="clue"}
        case .rack:
            if !fresh.isDisjoint(with:[.left,.l1,.up]) {output.press="left"}
            else if !fresh.isDisjoint(with:[.right,.r1,.down]) {output.press="right"}
            else if fresh.contains(.north) {output.press="f"}
            else if fresh.contains(.west) {output.press="t"}
            return output
        case .turntable:
            if !fresh.isDisjoint(with:[.left,.l1,.up]) {output.press="left"}
            else if !fresh.isDisjoint(with:[.right,.r1,.down]) {output.press="right"}
            else if fresh.contains(.north) {output.press="f"}
            return output
        case .dialog:
            if !fresh.isDisjoint(with:[.l1,.l3]) {output.press="b"}
            else if fresh.contains(.north) {output.press="tab"}
            else if fresh.contains(.west) {output.press="n"}
            else if fresh.contains(.left) {output.press="left"}
            else if fresh.contains(.right) {output.press="right"}
            else if fresh.contains(.up) {output.press="up"}
            else if fresh.contains(.down) {output.press="down"}
            return output
        case .tapes:
            if fresh.contains(.west) {output.press="t"}
            else if fresh.contains(.l1) {output.press="left"}
            else if fresh.contains(.r1) {output.press="right"}
        case .street:return output
        case .menu:break
        }
        if output.press==nil {
            let arrows:[(PadButton,String)]=[(.up,"up"),(.down,"down"),(.left,"left"),(.right,"right")]
            if let direction=arrows.first(where:{pad.held.contains($0.0)}) {
                if fresh.contains(direction.0) {
                    repeating=direction.0;repeatIn=0.375;output.press=direction.1
                } else if repeating==direction.0 {
                    repeatIn-=dt
                    if repeatIn<=0 {repeatIn=0.128;output.press=direction.1}
                }
            } else {repeating=nil}
        }
        return output
    }
}
