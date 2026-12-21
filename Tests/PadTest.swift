import Foundation
import simd

@main struct CheckPad {
    static func main() {
        precondition(PadRouter.stick(V2(0.03,-0.02)) == .zero)
        precondition(abs(length(PadRouter.stick(V2(1,1)))-1)<0.00001)
        var last:Float=0
        for i in 0...100 {
            let value=PadRouter.stick(V2(Float(i)*0.01,0)).x
            precondition(value>=last && value<=1)
            last=value
        }
        precondition(!PadSample(left:V2(0.08,0.04)).active)
        precondition(PadSample(kind:"DualSense",right:V2(0,-0.90)).active)
        precondition(PadSample(kind:"DualShock 4").sony && !PadSample().sony)
        precondition(PadSample(throttle:0.2).active && PadSample(held:[.up]).active)
        var map=PadRouter()
        func send(_ buttons:Set<PadButton>,_ whereTo:PadContext,_ dt:Float=0.016)->PadInput {
            map.decode(PadSample(held:buttons),whereTo,dt)
        }
        let stuck=PadSample(left:V2(0.71,0),throttle:1,held:[.south])
        let muted=map.decode(stuck,.street,0.01)
        precondition(muted.press==nil && muted.left == .zero && muted.gas==0)
        _=send([],.street)
        let drive=map.decode(stuck,.street,0.01)
        precondition(drive.gas==1 && drive.left.x>0.45 && drive.left.x<0.73 && drive.press=="e")
        precondition(send([.south],.dialog).press==nil)
        _=send([],.street)
        let stopped=map.decode(PadSample(reverse:0.63,held:[.west,.east,.l1]),.street,0.01)
        precondition(stopped.gas == -0.63 && stopped.brake && stopped.rear && stopped.horn)
        let disconnected=map.decode(nil,.street,0.016)
        precondition(disconnected.gas==0 && !disconnected.brake && !disconnected.horn)
        let heldAim=send([.right,.r1,.south],.darts)
        precondition(heldAim.left==V2(1,0) && heldAim.run && heldAim.press=="return")
        precondition(send([.right,.r1,.south],.darts).press==nil)
        _=send([],.street)
        checkInterlock()
        let routes:[(PadContext,PadButton,String)]=[
            (.street,.south,"e"),(.street,.north,"f"),(.street,.west,"space"),(.street,.up,"m"),
            (.street,.right,"g"),(.street,.down,"c"),(.street,.left,"t"),(.street,.menu,"escape"),
            (.street,.view,"p"),(.street,.r3,"p"),(.menu,.south,"return"),(.menu,.east,"escape"),
            (.street,.touch,"m"),(.atlas,.touch,"m"),(.atlas,.r3,"g"),
            (.album,.l1,"left"),(.album,.r1,"right"),(.album,.west,"j"),(.album,.south,"return"),
            (.album,.east,"escape"),(.album,.touch,"m"),(.album,.view,"m"),(.atlas,.view,"m"),(.atlas,.l3,"o"),(.album,.down,"down"),
            (.atlas,.north,"space"),(.atlas,.west,"j"),(.atlas,.l1,"-"),(.atlas,.r1,"="),
            (.workshop,.west,"u"),(.workshop,.north,"y"),(.workshop,.up,"up"),(.workshop,.down,"down"),
            (.workshop,.left,"left"),(.workshop,.right,"right"),(.workshop,.l1,"backcam"),(.workshop,.r1,"c"),
            (.workshop,.south,"return"),(.workshop,.east,"escape"),(.help,.west,"tab"),(.help,.north,"f8"),
            (.crane,.south,"return"),(.crane,.east,"escape"),(.crane,.menu,"pause"),(.dialog,.left,"left"),(.dialog,.right,"right"),
            (.relay,.l1,"q"),(.relay,.r1,"e"),(.relay,.south,"return"),(.relay,.right,"right"),
            (.survey,.menu,"pause"),(.survey,.south,"return"),(.survey,.east,"escape"),(.survey,.north,"0"),
            (.photo,.up,"t"),(.photo,.down,"r"),(.photo,.north,"0"),(.photo,.west,"h"),
            (.desk,.south,"space"),(.desk,.north,"return"),(.desk,.east,"escape"),(.desk,.west,"x"),
            (.field,.menu,"pause"),(.desk,.menu,"pause"),(.relay,.menu,"pause"),
            (.field,.south,"return"),(.field,.east,"escape"),(.field,.left,"left"),(.field,.up,"up"),
            (.desk,.r3,"z"),(.desk,.l1,"q"),(.desk,.r1,"e"),(.desk,.left,"left"),(.desk,.down,"down"),
            (.darts,.left,"left"),(.darts,.right,"right"),(.darts,.west,"r"),(.darts,.north,"f"),
            (.darts,.menu,"pause"),(.darts,.south,"return"),(.darts,.east,"escape"),
            (.turntable,.left,"left"),(.turntable,.right,"right"),(.turntable,.l1,"left"),(.turntable,.r1,"right"),
            (.turntable,.north,"f"),(.turntable,.south,"return"),(.turntable,.east,"escape"),(.turntable,.menu,"pause"),
            (.dialog,.up,"up"),(.dialog,.down,"down"),(.dialog,.north,"tab"),(.dialog,.west,"n"),
            (.tapes,.l1,"left"),(.tapes,.r1,"right"),(.tapes,.west,"t"),(.tapes,.south,"return"),
            (.tapes,.east,"escape"),(.tapes,.down,"down"),(.tapes,.up,"up"),
            (.dialog,.east,"escape"),(.dialog,.south,"return")]
        for (screen,button,key) in routes {
            _=send([],screen)
            precondition(send([button],screen).press==key,"\(button) on \(screen)")
            precondition(send([button],screen).press==nil)
        }
        precondition(send([.east,.south],.menu).press=="escape")
        precondition(send([.down],.menu).press=="down")
        precondition(send([.down],.menu,0.23).press==nil)
        precondition(send([.down],.menu,0.17).press=="down")
        precondition(send([.down],.menu,0.15).press=="down")
        print("PASS • \(routes.count) controller actions, monotone deadzone, trigger mixing, hot-plug interlock, button edges and menu repeat")
    }
    static func checkInterlock() {
        for context:PadContext in [.menu,.atlas,.photo,.dialog,.album,.help,.tapes,.field,.relay,.desk,.workshop,.crane,.darts,.survey,.turntable] {
            var router=PadRouter()
            let resting=V2(0.16,0)
            var pad=PadSample(kind:"DualSense",left:resting,throttle:0.046,held:[.south])
            func poll(_ context:PadContext = .street)->PadInput {router.decode(pad,context,1/60)}
            _=poll(context)
            let first=poll()
            precondition(first.gas==0 && first.left == .zero && first.press==nil)
            pad.held=[.menu];pad.right=V2(-0.88,0)
            let pause=poll()
            precondition(pause.press=="escape" && pause.right.x < -0.6)
            pad.held=[.west];pad.left=V2(-0.87,0)
            let corner=poll()
            precondition(corner.brake && corner.left.x < -0.6 && corner.gas==0)
            pad.throttle=0.58
            precondition(poll().gas>0.5)
            // Hold both triggers and horn through the transition. Releasing
            // one must not launch the car on the other one.
            pad=PadSample(throttle:1,reverse:1,held:[.l1,.east])
            _=poll(context)
            let back=poll()
            precondition(!back.horn && !back.rear && back.gas==0)
            pad.reverse=0;pad.held=[.l1,.west];pad.left=V2(0.7,0)
            let slowing=poll()
            precondition(!slowing.horn && slowing.brake && slowing.left.x>0.46 && slowing.gas==0)
            pad.reverse=0.72;pad.held=[]
            precondition(poll().gas < -0.69)
            pad.throttle=0;pad.reverse=0;pad.held=[.l1]
            precondition(poll().horn)
            pad.throttle=1
            precondition(poll().gas==1)
            _=poll(context);_=poll()
            pad.throttle=0.046
            precondition(poll().gas==0)
            pad.throttle=1
            precondition(poll().gas==1)
            // Disconnecting a driving pad should latch hot-plugged inputs.
            _=router.decode(nil,.street,1/60)
            let unplug=poll()
            precondition(!unplug.horn && unplug.gas==0 && unplug.left == .zero)
        }
        print("PASS • 15 controller transitions, stick drift, held triggers, independent rearming and reconnect")
    }
}
