import Foundation
import simd

extension Quayside.Field {
    init(_ g:Game,_ view:Viewpoint?) {
        self.init()
        let flight=g.loft
        id=flight.serial
        let listener=g.state.pos,watch=flight.round != nil
        guard Canting.near(listener,138) else {return}
        let ears=view?.horizontal ?? v3(right(g.state.direction))
        let basinGap=Canting.pool.distanceTo(listener)
        let envelope=1-ease(3,139,basinGap)
        let indoors=g.slipwaySet != nil
        basin=envelope*(indoors ? 0.064:1)
        events=flight.bits
        func source(_ p:V2,_ close:Float,_ end:Float)->V2 {
            let v=p-listener,d=length(v)
            let gain=(1-ease(close,end,d))*(indoors ? 0.097:1)
            let pan=d<0.01 ? 0:dot(v3(v/d),ears)*ease(0.1,1.4,d)
            return V2(gain,clamp(pan,-1,1))
        }
        boat=source(Canting.centre+Canting.berth,9,123)
        let q=Canting.doocot*(listener.y>Canting.centre.y ? -1:1)
        loft=source(Canting.centre+q,3,31)
        if watch,let race=flight.round {
            func bird(_ b:Doo.Bird)->V2 {
                let near=Canting.centre+xz(b.p)
                var v=source(near,4,88)
                // During the telephoto follow the camera is also listening.
                if let view {
                    let local=v3(near,Canting.deck+b.p.y)-view.eye
                    let d=length(local)
                    v.x=max(v.x,1-ease(1,22,d))
                    if d>0.05 {v.y=dot(local/d,ears)}
                }
                return v
            }
            func wing(_ b:Doo.Bird)->Float {
                max(0,sin(b.phase))*sat(b.amplitude)*(1-b.fold)
            }
            birdA=bird(race.first);birdB=bird(race.second)
            sweep=V2(wing(race.first),wing(race.second))
        }
    }
}
