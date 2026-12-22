import Foundation
import simd

extension Turntable.Field {
    init(_ g:Game,_ view:Viewpoint?,active:Bool) {
        self.init()
        id=g.tramSerial
        guard active else {return}
        let s=g.state,ear=s.pos,b=s.boxOffice
        let near=TramWorks.yard.distanceTo(ear)
        let ticket=b?.stage == .pages || b?.stage == .passenger
        guard near<56 || ticket else {return}
        let ears=view?.horizontal ?? v3(right(s.direction))
        func source(_ p:V2,_ close:Float,_ end:Float)->V2 {
            let q=p-ear,r=length(q)
            let az=r<0.02 ? 0:dot(ears,v3(q/r))*ease(0.09,1.1,r)
            return V2(1-ease(close,end,r),clamp(az,-1,1))
        }
        yard=ticket ? 1:1-ease(7,56,near)
        // Items which stay with Jo after the drive use only the hand
        // channel. The foundry itself stays on the far side of Ferry Road.
        events=g.tramBits
        guard !ticket else {return}
        let t=b?.travel ?? 0
        let v=b?.sliding==true ? TramWorks.open*6*t*(1-t)/1.938:0
        works=source(TramWorks.at(-34.2,-11.1),6,95)
        table=source(TramWorks.axle,6,95)
        van=source(TramWorks.van+V2(b?.carriage ?? 0,0),4,80)
        let wicket=b?.front==false ? TramWorks.north:TramWorks.south
        let shutter=b?.turned==true || b?.spinning==true ? TramWorks.side:TramWorks.roll
        gate=source(b?.gates==true ? shutter.p:wicket.p,6,85)
        hand=source(b?.gates==true ? ear:wicket.p,2,10)
        guard let b else {return}
        let tip=abs(b.turn-pi/2)
        let speed:Float=b.rotating ? (pi/2-b.turn)*12.8:0.69+0.48*ease(0.21,0.81,tip)
        turn=V2(b.turn,b.spinning ? speed:0)
        push=V2(b.carriage,v)
        lift=V2(b.shutters,b.gates && b.shutters<1 ? 0.447:0)
    }
}
