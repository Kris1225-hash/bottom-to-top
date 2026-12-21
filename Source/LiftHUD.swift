import Foundation
import simd

extension Canvas {
    func pipMark(_ p:V2) {
        disc(p,10,tar,1,16)
        ring(p,8.2,1.5,mint,1,18)
        for offset:Float in [-3,3] {disc(p+V2(offset,0),2.1,mint,1,9)}
    }
    func liftCard(_ g:Game,_ ride:LiftRide) {
        let s=g.visible,entry=ride.lift,site=g.catalog.site(entry.finish)
        let warm=ride.incident ? orange:mint
        let title:String
        switch ride.phase {
        case .walking:title="Here comes "+entry.name
        case .boarding:title="Mind the door"
        case .alighting,.leaving:title=ride.ending ? "Home safe":"Pulling over"
        case .travelling:
            if s.law.level>0 {title="Lose the patrol"}
            else if ride.returning {title="Find a safe kerb"}
            else if g.atLiftEnd {title="Two pips to finish"}
            else {title=site.title.capitalized}
        }
        panel(38,36,360,95,11,tar,0.94)
        box(39,49,5,67,warm)
        airPortrait(entry.voice,54,47,72)
        text("TWO PIPS   /   "+entry.name.uppercased(),140,49,11.8,warm,.black,.left,1,1,0,240)
        text(title,139,69,20.3,parchment,.black,.left,1,-0.32,0.035,245)
        let goal=ride.incident ? "LIFT ONLY":"FREE REPAIR"
        text(metric(g.nav.distance)+"   /   "+goal,140,105,11.1,warm,.bold,.left,1,0.43,0,238)
    }
}
