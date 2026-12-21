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
            (.workshop,.south,"return"),(.workshop,.east,"escape"),(.help,.west,"tab"),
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
}
