import Foundation
import simd

extension Canvas {
    func blackbirdCard(_ g: Game, _ ui: Panels) {
        let run = g.visible
        guard let order = run.blackbird?.order else { return }
        let warm = 0xffbc74
        let hot = order.phase != .scouting && run.law.level > 0
        let colour = hot ? coral : warm
        let title: String
        let detail: String
        let pay: String
        switch order.phase {
        case .scouting:
            title = "Collect the " + order.model.name
            detail = order.model.plate(order.vehicle) + "   /   " + metric(g.nav.distance)
            pay = "UP TO " + money(Blackbird.fee(order.model))
        case .evading, .returning:
            if hot {
                title = "Lose the patrol"
                detail = run.law.seen ? "BEV’S FORECOURT IS CLOSED" : "WAIT FOR THE SEARCH TO CLEAR"
            } else if run.car?.id != order.vehicle {
                title = "Return to the " + order.model.name
                detail = order.model.plate(order.vehicle) + "   /   " + metric(g.nav.distance)
            } else {
                title = "Bring it to Bev"
                let garage = g.goal?.title.replacingOccurrences(of: "Bev / ", with: "") ?? ""
                detail = garage + "   /   " + metric(g.nav.distance)
            }
            pay = run.blackbirdCar(order).map { money(Blackbird.payout($0)) } ?? ""
        case .unloading:
            title = "Bev’s taking the keys"
            detail = order.model.plate(order.vehicle)
            pay = run.blackbirdCar(order).map { money(Blackbird.payout($0)) } ?? ""
        }
        panel(38,36,368,90,11,tar,0.94)
        box(39,50,5,62,colour)
        text("BLACKBIRD SALVAGE",59,47,12,colour,.black,.left,1,1)
        text(pay,389,47,12,colour,.mono,.right)
        text(title,58,67,22,parchment,.black,.left,1,-0.32,0.045,331)
        text(detail.uppercased(),59,101,11,parchment,.bold,.left,1,0.62,0,324)
    }

    func blackbirdPin(_ p: V2) {
        let warm = 0xffbc74
        disc(p,10,tar)
        ring(p,8.2,1.8,warm)
        line(p+V2(-3.8,2.8),p+V2(1.8,-3.8),1.8,warm)
        line(p+V2(-0.4,3.5),p+V2(4,-1.4),1.6,warm)
    }
}
