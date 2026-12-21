import Foundation
import simd

// Only --controller-check persists a range report. No event trace or
// controller identifier is stored. Ordinary play keeps the panel in RAM.
final class PadPanel {
    var visible=false
    var current:PadSample?
    var seen=Set<PadButton>()
    var low=V4.zero,high=V4.zero,peak=V2.zero
    var report:URL?
    var hold:Float=0
    var time:Float=0
    var previous=""
    var saveFrame=false
    var motion=false
    var captured=0
    var focused=true
    var title:String {focused ? current?.kind ?? "Waiting for a controller":"Click the game window to test"}
    func sample(_ frame:PadSample?,_ dt:Float) {
        current=frame
        if let pad=frame {
            let v=V4(pad.left.x,pad.left.y,pad.right.x,pad.right.y)
            low=simd_min(v,low);high=simd_max(v,high)
            peak=simd_max(peak,V2(pad.reverse,pad.throttle))
            seen.formUnion(pad.held)
            hold=pad.held.contains(.menu) ? hold+dt:0
            motion=motion || length_squared(v)>0.3
        } else {hold=0}
        if let report,focused {
            time-=dt
            let score=seen.count+(motion ? 1:0)+(peak.x>0.3 ? 1:0)+(peak.y>0.3 ? 1:0)
            if score>captured && time<=0 {saveFrame=true;captured=score}
            if time<=0 || hold>0.86 {
                time=0.45
                let message="""
                Hard Shoulder FM • native GameController input • \(title)
                Left X/Y min \(low.x), \(low.y) max \(high.x), \(high.y)
                Right X/Y min \(low.z), \(low.w) max \(high.z), \(high.w)
                Trigger maximum left \(peak.x) right \(peak.y)
                Buttons \(seen.count) • \(seen.map{String(describing:$0)}.sorted().joined(separator:", "))
                """
                if previous != message {
                    try? message.write(to:report.appendingPathComponent("controller.txt"),atomically:true,encoding:.utf8)
                    previous=message
                }
            }
        }
    }
}

extension Canvas {
    func livePad(_ lab:PadPanel) {
        box(0,0,1600,900,0x0a1923,0.97)
        let ps=lab.current?.sony == true
        text("HARD SHOULDER FM    /    INPUT TEST",76,59,17,mint,.black,.left,1,1.9)
        text(lab.title,73,95,50,parchment,.black,.left,1,-1)
        text(!lab.focused ? "PAUSED":lab.current==nil ? "DISCONNECTED":"LIVE",1525,106,22,lab.current==nil ? coral:mint,.black,.right,1,2)
        let grid=0x385761,ink=0x152e39
        let values=lab.current ?? PadSample()
        func stick(_ x:Float,_ name:String,_ point:V2,_ index:Int) {
            let o=V2(x+215,339)
            panel(x,183,430,364,18,ink)
            text(name,x+24,208,15,mint,.black,.left,1,1.5)
            line(o-V2(108,0),o+V2(108,0),1.5,grid)
            line(o-V2(0,108),o+V2(0,108),1.5,grid)
            ring(o,108,3,grid);ring(o,15.6,1,grid)
            let v=o+V2(point.x,-point.y)*108
            line(o,v,4,mint);disc(v,15,mint)
            let low=lab.low,high=lab.high
            let labels=[("LEFT",low[index] < -0.70),("RIGHT",high[index] > 0.70),("UP",high[index+1] > 0.70),("DOWN",low[index+1] < -0.70)]
            for (k,l) in labels.enumerated() {
                text(l.0,x+70+Float(k)*96,502,13,l.1 ? mint:0x87a2a6,.black,.center)
            }
            text(String(format:"X %+.2f     Y %+.2f",point.x,point.y),x+215,462,19,parchment,.mono,.center)
        }
        stick(75,"LEFT STICK",values.left,0)
        stick(526,"RIGHT STICK",values.right,2)
        panel(977,183,548,364,18,ink)
        text("ANALOGUE TRIGGERS",1004,208,15,mint,.black,.left,1,1.5)
        for i in 0...1 {
            let y=266+Float(i)*127
            let v=i==0 ? values.reverse:values.throttle
            let name=i==0 ? (ps ? "L2  BRAKE":"LT  BRAKE"):(ps ? "R2  THROTTLE":"RT  THROTTLE")
            text(name,1004,y,20,parchment,.black)
            text(String(format:"%.0f%%",v*100),1499,y,21,lemon,.mono,.right)
            box(1004,y+40,494,14,grid)
            box(1004,y+40,494*v,14,lemon)
            box(1004+492*lab.peak[i],y+35,3,24,mint)
            text(String(format:"PEAK   %.0f%%",lab.peak[i]*100),1004,y+70,13,mint,.black,.left,1,1)
        }
        let keys:[(PadButton,String)]=[
            (.south,ps ? "CROSS":"A"),(.east,ps ? "CIRCLE":"B"),(.west,ps ? "SQUARE":"X"),(.north,ps ? "TRIANGLE":"Y"),
            (.l1,ps ? "L1":"LB"),(.r1,ps ? "R1":"RB"),(.l3,"L3"),(.r3,"R3"),
            (.up,"UP"),(.down,"DOWN"),(.left,"LEFT"),(.right,"RIGHT"),(.view,ps ? "CREATE":"VIEW"),(.menu,ps ? "OPTIONS":"MENU")]
        for (i,item) in keys.enumerated() {
            let x=75+Float(i%7)*209,y=575+Float(i/7)*76
            let down=values.held.contains(item.0)
            let ever=lab.seen.contains(item.0)
            panel(x,y,196,63,9,down ? lemon:ever ? 0x21534f:ink)
            disc(V2(x+24,y+31),5,down ? tar:ever ? mint:grid)
            text(item.1,x+104,y+21,16,down ? tar:ever ? mint:parchment,.black,.center,1,0.8)
        }
        text("Spin both sticks, squeeze both triggers and tap each button. Mint marks a reading.",75,753,18,parchment,.bold)
        if ps {
            text("TOUCHPAD CLICK",1520,753,15,lab.seen.contains(.touch) ? mint:grayText,.black,.right,1,1)
        }
        let finish=ps ? "HOLD OPTIONS":"HOLD MENU"
        text(finish+"   /   RETURN     TO CONTINUE",75,817,17,lemon,.black,.left,1,1)
        box(75,852,434,3,grid)
        box(75,852,434*sat(lab.hold/0.92),3,lemon)
        text("F8    INPUT TEST",1520,817,16,mint,.black,.right,1,1.3)
    }
}
